"""Post-Render Automated QA + Visual Contact Sheet Generator (V5).

Checks:
  - Audio stream RMS / Peak / 0 clips
  - Per-shot midpoint RGB brightness (OK if 10 <= mean <= 235)
  - Optional `--check-flicker`: detects alternating-frame lower-third floor Z-fighting flicker (User Law #1!)
  - Generates a multi-panel Contact Sheet JPG with optional TikTok Safe Box overlay (x:120-900, y:240-1260)
"""

import argparse
import json
import math
import subprocess
import tempfile
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()


def check_floor_flicker(video_path: Path, t_start: float, dur_s: float) -> float:
    """Measure alternating-frame lower-third flicker score (detects Z-fighting shimmer)."""
    sample_t = max(0.0, t_start + min(0.25, dur_s * 0.25))
    raw = subprocess.run(
        [FFMPEG, "-hide_banner", "-loglevel", "error", "-ss", f"{sample_t:.3f}", "-i", str(video_path),
         "-frames:v", "12", "-vf", "scale=180:320", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        capture_output=True, check=True,
    ).stdout
    n_fr = len(raw) // (320 * 180 * 3)
    if n_fr < 6:
        return 0.0
    arr = np.frombuffer(raw[:n_fr * 320 * 180 * 3], dtype=np.uint8).reshape((n_fr, 320, 180, 3)).astype(np.float32)
    # Inspect lower-third floor band (y: 66%..95%)
    floor = arr[:, 212:304, :, :].mean(axis=3)
    diffs = np.diff(floor, axis=0)
    # Alternating sign flips between consecutive frames = classic Z-fighting signature
    alt_mask = (diffs[:-1] * diffs[1:]) < -18.0
    return float(alt_mask.mean() * 100.0)


def main() -> None:
    p = argparse.ArgumentParser(description="Post-render V5 QA check + Contact Sheet generator")
    p.add_argument("--video", required=True, type=Path)
    p.add_argument("--manifest", required=True, type=Path)
    p.add_argument("--sheet-out", required=True, type=Path)
    p.add_argument("--safe-box", action="store_true", help="Draw TikTok Safe Box guide onto contact sheet")
    p.add_argument("--check-flicker", action="store_true", help="Check lower-third consecutive frames for Z-fighting flicker")
    args = p.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    shots = manifest["shots"]

    # 1. Audio QA
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_tmp = Path(tf.name)
    try:
        subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", str(args.video),
             "-ac", "2", "-ar", "44100", str(wav_tmp)],
            check=True,
        )
        with wave.open(str(wav_tmp), "rb") as wf:
            pcm = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    finally:
        wav_tmp.unlink(missing_ok=True)

    rms = float(np.sqrt(np.mean(pcm ** 2))) if len(pcm) else 0.0
    peak = float(np.max(np.abs(pcm))) if len(pcm) else 0.0
    clips = int(np.sum(np.abs(pcm) >= 0.999))

    # 2. Per-shot brightness, optional flicker check & frame sampling for Contact Sheet
    ok_shots = 0
    flicker_warns = 0
    thumbs: list[tuple[str, Image.Image, float]] = []
    tw, th = 360, 640
    for sh in shots:
        t_mid = float(sh["start_s"]) + float(sh["dur_s"]) * 0.48
        raw = subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-ss", f"{t_mid:.3f}", "-i", str(args.video),
             "-frames:v", "1", "-vf", f"scale={tw}:{th}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
            capture_output=True, check=True,
        ).stdout
        arr = np.frombuffer(raw, dtype=np.uint8).reshape((th, tw, 3))
        mean_rgb = float(arr.mean())
        status = "OK" if 10.0 <= mean_rgb <= 235.0 else "BAD"
        if status == "OK":
            ok_shots += 1
        flk_txt = ""
        if args.check_flicker:
            flk = check_floor_flicker(args.video, float(sh["start_s"]), float(sh["dur_s"]))
            flk_txt = f" | flicker={flk:4.1f}%"
            if flk > 12.0:
                flicker_warns += 1
                flk_txt += " [Z-FIGHT WARN]"
        print(f"  S{sh['index']:02d} {sh['stem']:26s} t={t_mid:6.2f}s mean={mean_rgb:5.1f} [{status}]{flk_txt}")
        thumbs.append((f"S{sh['index']:02d} ({mean_rgb:.0f})", Image.fromarray(arr), mean_rgb))

    # 3. Assemble contact sheet (all shots up to 24 on 6x4 grid, or sampled 16 if >24)
    if len(thumbs) > 24:
        step = len(thumbs) / 16.0
        panels = [thumbs[int(i * step)] for i in range(16)]
    else:
        panels = thumbs

    cols = min(6 if len(panels) > 12 else 4, max(1, len(panels)))
    rows = math.ceil(len(panels) / cols)
    sheet = Image.new("RGB", (cols * tw, rows * th), (18, 18, 22))
    draw = ImageDraw.Draw(sheet)

    for idx, (label, im, _) in enumerate(panels):
        r, c = divmod(idx, cols)
        x0, y0 = c * tw, r * th
        sheet.paste(im, (x0, y0))
        if args.safe_box:
            sx1, sy1 = x0 + round(120 * tw / 1080), y0 + round(240 * th / 1920)
            sx2, sy2 = x0 + round(900 * tw / 1080), y0 + round(1260 * th / 1920)
            draw.rectangle([sx1, sy1, sx2, sy2], outline=(255, 220, 60), width=2)
        draw.rectangle([x0 + 6, y0 + 6, x0 + 145, y0 + 30], fill=(0, 0, 0))
        draw.text((x0 + 12, y0 + 11), label, fill=(255, 255, 255))

    args.sheet_out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(args.sheet_out, quality=92)
    print(f"QA SUMMARY: shots={ok_shots}/{len(shots)} OK | flicker_warns={flicker_warns} | rms={rms:.4f} | peak={peak:.3f} | clips={clips} | sheet={args.sheet_out}")
    if ok_shots < len(shots) or clips > 0:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
