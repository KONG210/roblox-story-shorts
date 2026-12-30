"""Generate per-frame lip-sync envelope [open, wide, round] from speech audio.

Ported conceptually from Fukuiz's formant-band approach (low 200-900 Hz vs high 2200-5500 Hz)
into pure Python + NumPy + imageio_ffmpeg. No AI model required.

Outputs JSON:
{
  "fps": 60,
  "frames": [[open, wide, round], ...]  // values 0.0 .. 1.0
}
"""

import argparse
import json
import math
import subprocess
from pathlib import Path

import imageio_ffmpeg
import numpy as np

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 16000


def biquad_filter(x: np.ndarray, ftype: str, freq: float, sr: int = SR, q: float = 0.707) -> np.ndarray:
    w = (2.0 * math.pi * freq) / sr
    al = math.sin(w) / (2.0 * q)
    c = math.cos(w)
    a0 = 1.0 + al
    if ftype == "lp":
        b0, b1, b2 = (1.0 - c) / 2.0, 1.0 - c, (1.0 - c) / 2.0
    else:
        b0, b1, b2 = (1.0 + c) / 2.0, -(1.0 + c), (1.0 + c) / 2.0
    a1, a2 = -2.0 * c, 1.0 - al

    # Direct form I vectorized via chunk or simple fast loop on 16kHz (1-2s = 32k samples -> ~8ms)
    y = np.empty_like(x, dtype=np.float32)
    x1 = x2 = y1 = y2 = 0.0
    b0 /= a0; b1 /= a0; b2 /= a0; a1 /= a0; a2 /= a0
    for i in range(len(x)):
        v = float(x[i])
        o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, o
        y[i] = o
    return y


def analyze_audio(audio_path: Path, fps: int = 60) -> dict:
    raw = subprocess.run(
        [FFMPEG, "-hide_banner", "-loglevel", "error", "-i", str(audio_path),
         "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
        capture_output=True, check=True,
    ).stdout
    x = np.frombuffer(raw, dtype=np.float32)
    if len(x) == 0:
        return {"fps": fps, "frames": [[0.0, 0.0, 0.0]]}

    low = biquad_filter(biquad_filter(x, "hp", 200.0), "lp", 900.0)
    high = biquad_filter(biquad_filter(x, "hp", 2200.0), "lp", 5500.0)

    hop = SR / float(fps)
    n_frames = max(1, math.ceil(len(x) / hop))
    rms = np.zeros(n_frames, dtype=np.float32)
    lo_e = np.zeros(n_frames, dtype=np.float32)
    hi_e = np.zeros(n_frames, dtype=np.float32)

    for f in range(n_frames):
        s = int(f * hop)
        e = min(len(x), int(s + hop * 1.5))
        if e <= s:
            continue
        rms[f] = float(np.sqrt(np.mean(x[s:e] ** 2)))
        lo_e[f] = float(np.sqrt(np.mean(low[s:e] ** 2)))
        hi_e[f] = float(np.sqrt(np.mean(high[s:e] ** 2)))

    top = float(np.percentile(rms, 97)) or 1.0
    floor = float(np.percentile(rms, 30)) * 1.5
    denom = max(1e-6, top - floor)

    frames: list[list[float]] = []
    jaw = 0.0
    for f in range(n_frames):
        v = max(0.0, (float(rms[f]) - floor) / denom)
        target = min(1.0, v ** 0.8)
        jaw += (target - jaw) * (0.70 if target > jaw else 0.45)
        bright = float(hi_e[f]) / max(1e-6, float(lo_e[f]) + float(hi_e[f]))
        rnd = jaw * max(0.0, 0.5 - bright) * 1.4
        if jaw > 0.06:
            op = round(min(1.0, max(0.0, jaw * 0.88 + jaw * (1.0 - bright) * 0.45 + rnd * 0.3 + min(1.0, v) * 0.55)), 2)
            wd = round(min(1.0, max(0.0, min(1.0, bright * 1.6) * jaw)), 2)
            rd = round(min(1.0, max(0.0, rnd)), 2)
            frames.append([op, wd, rd])
        else:
            frames.append([0.0, 0.0, 0.0])

    return {"fps": fps, "frames": frames}


def main() -> None:
    p = argparse.ArgumentParser(description="Generate mouth.json lip-sync frames from speech audio")
    p.add_argument("--input", required=True, type=Path, help="Speech audio (.mp3/.wav) or directory of shot voices")
    p.add_argument("--out", required=True, type=Path, help="Output mouth.json path")
    p.add_argument("--fps", type=int, default=60, help="Target FPS (default 60)")
    args = p.parse_args()

    if args.input.is_dir():
        clips = sorted([f for f in args.input.iterdir() if f.suffix.lower() in (".mp3", ".wav")])
        bundle = {c.stem: analyze_audio(c, args.fps) for c in clips}
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(bundle, separators=(",", ":")), encoding="utf-8")
        print(f"DONE mouth bundle: {len(bundle)} clips -> {args.out}")
    else:
        data = analyze_audio(args.input, args.fps)
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_text(json.dumps(data, separators=(",", ":")), encoding="utf-8")
        print(f"DONE mouth sync: {len(data['frames'])} frames @ {args.fps}fps -> {args.out}")


if __name__ == "__main__":
    main()
