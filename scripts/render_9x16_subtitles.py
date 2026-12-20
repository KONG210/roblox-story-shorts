"""Render 1080x1920 vertical Shorts with multi-voice audio and pop-up stroke captions.

Reads a JSON shot plan specifying source batch MP4 segments + pts.json files (from Roblox
Studio video_capture), trims non-black ranges cleanly, center-crops 9:16, applies motion
interpolation on low-FPS shots (while preserving native 30fps shots), composites bold
1-3 word pop-up captions, and outputs a timeline manifest JSON for audio mixing.
"""

import argparse
import concurrent.futures
import json
import os
import subprocess
import tempfile
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()


def detect_segment_shot_windows(segments: list[dict]) -> list[tuple[Path, float, float, bool]]:
    """Return [(mp4_path, t_in, t_out, is_native_30fps), ...] from black-bracketed captures."""
    windows: list[tuple[Path, float, float, bool]] = []
    for seg in segments:
        mp4 = Path(seg["mp4"])
        pts = [float(x["pts"]) / 90000.0 for x in json.loads(Path(seg["pts_json"]).read_text(encoding="utf-8"))]
        raw = subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-i", str(mp4), "-fps_mode", "passthrough",
             "-vf", "scale=89:132", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
            capture_output=True, check=True,
        ).stdout
        frames = np.frombuffer(raw, dtype=np.uint8).reshape((-1, 132, 89, 3))
        is_blk = frames.mean(axis=(1, 2, 3)) < 1.5
        runs, in_seg, s0 = [], False, 0
        for i, b in enumerate(is_blk):
            if not b and not in_seg:
                in_seg, s0 = True, i
            elif b and in_seg:
                in_seg = False
                runs.append((s0, i - 1))
        if in_seg:
            runs.append((s0, len(frames) - 1))
        clean = [r for r in runs if (r[1] - r[0] + 1) > 25][-1]
        t_start = pts[clean[0]] + 0.06
        t_end = pts[clean[1]] - 0.06
        span = max(0.3, t_end - t_start)
        fps_approx = (clean[1] - clean[0] + 1) / span
        is_native_30 = fps_approx >= 22.0

        durs = seg["shot_durations"]
        exp_sum = sum(durs)
        acc = 0.0
        for j, d in enumerate(durs):
            w0 = t_start + (acc / exp_sum) * span + (0.04 if j > 0 else 0.0)
            acc += d
            w1 = t_start + (acc / exp_sum) * span - (0.04 if j + 1 < len(durs) else 0.0)
            windows.append((mp4, w0, w1, is_native_30))
    return windows


def prepare_voice_pcm(mp3_path: Path, pitch_semitones: float = 0.0, echo: bool = False, sr: int = 44100) -> np.ndarray:
    filters = ["highpass=f=75"]
    if abs(pitch_semitones) > 0.05:
        ratio = 2.0 ** (pitch_semitones / 12.0)
        filters.append(f"asetrate={sr}*{ratio:.5f},atempo={1.0/ratio:.5f},aresample={sr}")
    if echo:
        filters.append("aecho=0.88:0.88:26:0.15,lowshelf=f=180:g=3")

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_tmp = Path(tf.name)
    try:
        subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", str(mp3_path),
             "-af", ",".join(filters), "-ac", "1", "-ar", str(sr), str(wav_tmp)],
            check=True,
        )
        with wave.open(str(wav_tmp), "rb") as wf:
            pcm = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    finally:
        wav_tmp.unlink(missing_ok=True)

    idx = np.where(np.abs(pcm) > 0.012)[0]
    if len(idx) > 0:
        pad = int(0.03 * sr)
        pcm = pcm[max(0, int(idx[0]) - pad):min(len(pcm), int(idx[-1]) + pad)]
    rms = float(np.sqrt(np.mean(pcm ** 2))) if len(pcm) else 0.0
    if rms > 1e-4:
        pcm = pcm * (0.19 / rms)
    pcm = np.clip(pcm, -0.95, 0.95)
    fade = min(int(0.01 * sr), len(pcm) // 4)
    if fade > 0:
        pcm[:fade] *= np.linspace(0.0, 1.0, fade)
        pcm[-fade:] *= np.linspace(1.0, 0.0, fade)
    return pcm


def render_chunk_rgba(segs: list[list[str]], font_path: Path, palette: dict, width: int = 1080, height: int = 210, font_size: int = 72) -> Image.Image:
    overlay = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    font = ImageFont.truetype(str(font_path), font_size)
    stroke = 8

    def measure(fnt):
        widths, tot = [], 0
        for txt, ckey in segs:
            bbox = draw.textbbox((0, 0), txt, font=fnt, stroke_width=stroke)
            w = bbox[2] - bbox[0]
            widths.append((txt, tuple(palette.get(ckey, [255, 255, 255, 255])), w))
            tot += w
        return tot, widths

    total_w, seg_widths = measure(font)
    while total_w > width - 84 and font_size > 46:
        font_size -= 4
        font = ImageFont.truetype(str(font_path), font_size)
        total_w, seg_widths = measure(font)

    cur_x = (width - total_w) // 2
    cy = height // 2 - 44
    sx = cur_x
    for txt, _, w in seg_widths:
        draw.text((sx + 4, cy + 5), txt, font=font, fill=(0, 0, 0, 190), stroke_width=stroke, stroke_fill=(0, 0, 0, 190))
        sx += w
    for txt, color, w in seg_widths:
        draw.text((cur_x, cy), txt, font=font, fill=color, stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
        cur_x += w
    return overlay


def chunk_frame_counts(chunks: list, audio_frames: int, total_frames: int) -> list[int]:
    weights = [max(3, sum(len(t.strip()) for t, _ in c)) for c in chunks]
    wsum = sum(weights)
    counts = [max(4, round(audio_frames * w / wsum)) for w in weights]
    counts[-1] = max(4, counts[-1] + (total_frames - sum(counts)))
    return counts


def main() -> None:
    parser = argparse.ArgumentParser(description="Render 9:16 Roblox Short with pop-up subtitles")
    parser.add_argument("--plan", required=True, type=Path, help="JSON plan with segments, palette, shots")
    parser.add_argument("--voices-dir", required=True, type=Path, help="Folder of per-shot .mp3 voice clips")
    parser.add_argument("--font", required=True, type=Path, help="Path to bold .ttf display font")
    parser.add_argument("--out", required=True, type=Path, help="Output MP4 path")
    parser.add_argument("--manifest-out", required=True, type=Path, help="Output timeline manifest JSON")
    args = parser.parse_args()

    plan = json.loads(args.plan.read_text(encoding="utf-8"))
    palette = plan.get("palette", {"W": [255, 255, 255, 255], "G": [255, 224, 66, 255]})
    windows = detect_segment_shot_windows(plan["segments"])
    shots = plan["shots"]
    assert len(windows) == len(shots), f"Segment shot count ({len(windows)}) != plan shots ({len(shots)})"

    sr, W, H, sub_y0 = 44100, 1080, 1920, 1365
    fps = int(plan.get("fps", 60))
    rotate90 = bool(plan.get("rotate90", False))
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.manifest_out.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        seg_files = [tmp / f"shot_{i:02d}.mp4" for i in range(len(shots))]
        audio_tracks, shot_overlays, shot_meta, jobs = [], [], [], []
        cur_frame = 0

        for idx, shot in enumerate(shots):
            pcm = prepare_voice_pcm(
                args.voices_dir / f"{shot['stem']}.mp3",
                pitch_semitones=shot.get("pitch_semitones", 0.0),
                echo=shot.get("echo", False),
                sr=sr,
            )
            audio_dur = len(pcm) / sr
            shot_dur = max(shot.get("min_dur", 1.8), audio_dur + shot.get("gap_after", 0.14))
            n_frames = max(18, round(shot_dur * fps))
            exact_dur = n_frames / fps

            padded = np.zeros(round(exact_dur * sr), dtype=np.float32)
            off_s = int(shot.get("audio_offset_s", 0.0) * sr)
            copy_n = min(len(pcm), len(padded) - off_s)
            padded[off_s:off_s + copy_n] = pcm[:copy_n]
            audio_tracks.append(padded)

            src_mp4, t_in, t_out, is_30 = windows[idx]
            src_dur = max(0.2, t_out - t_in)
            speed_factor = exact_dur / src_dur
            if fps > 30:
                interp = f"framerate=fps={fps}:interp_start=0:interp_end=255:scene=8.2"
            elif is_30:
                interp = f"fps={fps}"
            else:
                speed_factor = (exact_dur + 0.28) / src_dur
                interp = f"minterpolate=fps={fps}:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1:scd=none"

            rot_prefix = "transpose=2," if rotate90 else ""
            vf = (
                f"{rot_prefix}"
                f"crop=min(iw\\,round(ih*9/16)):min(ih\\,round(iw*16/9)):(iw-min(iw\\,round(ih*9/16)))/2:(ih-min(ih\\,round(iw*16/9)))/2,"
                f"setpts={speed_factor:.6f}*(PTS-STARTPTS),{interp},"
                f"scale={W}:{H}:flags=lanczos,setsar=1,"
                f"unsharp=3:3:0.32:3:3:0.0,eq=contrast=1.02:saturation=1.04,"
                f"tpad=stop_mode=clone:stop_duration=0.4"
            )
            cmd = [
                FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
                "-ss", f"{t_in:.3f}", "-to", f"{t_out:.3f}", "-i", str(src_mp4),
                "-an", "-vf", vf, "-frames:v", str(n_frames),
                "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p",
                str(seg_files[idx]),
            ]
            c_counts = chunk_frame_counts(shot["chunks"], min(n_frames - 2, round(audio_dur * fps)), n_frames)
            seg_ov = []
            for chunk, nf in zip(shot["chunks"], c_counts):
                arr = np.array(render_chunk_rgba(chunk, args.font, palette), dtype=np.float32)
                for _ in range(nf):
                    seg_ov.append(arr)
            shot_overlays.append((idx, n_frames, shot.get("flash_impact", False), seg_ov))
            shot_meta.append({"index": idx + 1, "stem": shot["stem"], "start_s": round(cur_frame / fps, 3), "dur_s": round(exact_dur, 3), "n_frames": n_frames})
            cur_frame += n_frames
            jobs.append(cmd)

        with concurrent.futures.ThreadPoolExecutor(max_workers=min(6, os.cpu_count() or 4)) as ex:
            list(ex.map(lambda c: subprocess.run(c, check=True), jobs))

        full_pcm = np.concatenate(audio_tracks)
        peak = float(np.max(np.abs(full_pcm)))
        if peak > 0:
            full_pcm = full_pcm * (0.89 / peak)
        wav_path = tmp / "master_voice.wav"
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(1); wf.setsampwidth(2); wf.setframerate(sr)
            wf.writeframes((np.clip(full_pcm, -1.0, 1.0) * 32767.0).astype(np.int16).tobytes())

        proc = subprocess.Popen([
            FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
            "-f", "rawvideo", "-vcodec", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(fps), "-i", "-",
            "-i", str(wav_path), "-map", "0:v", "-map", "1:a",
            "-c:v", "libx264", "-preset", "medium", "-crf", "16", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k", "-ar", str(sr), "-movflags", "+faststart", str(args.out),
        ], stdin=subprocess.PIPE)

        fi = 0
        for idx, n_frames, flash_imp, seg_ov in shot_overlays:
            reader = imageio_ffmpeg.read_frames(str(seg_files[idx]))
            next(reader)
            rc, last_raw = 0, None
            for rf in reader:
                if rc >= n_frames:
                    break
                last_raw = rf
                fr = np.frombuffer(rf, dtype=np.uint8).reshape((H, W, 3)).astype(np.float32)
                if flash_imp and rc < 4:
                    af = (0.42, 0.28, 0.16, 0.07)[rc]
                    fr = fr * (1.0 - af) + 255.0 * af
                ov = seg_ov[rc]
                sa = ov[:, :, 3:4] / 255.0
                fr[sub_y0:sub_y0 + ov.shape[0], :, :] = fr[sub_y0:sub_y0 + ov.shape[0], :, :] * (1.0 - sa) + ov[:, :, :3] * sa
                proc.stdin.write(np.clip(fr, 0, 255).astype(np.uint8).tobytes())
                rc += 1; fi += 1
            while rc < n_frames and last_raw is not None:
                fr = np.frombuffer(last_raw, dtype=np.uint8).reshape((H, W, 3)).astype(np.float32)
                ov = seg_ov[rc]
                sa = ov[:, :, 3:4] / 255.0
                fr[sub_y0:sub_y0 + ov.shape[0], :, :] = fr[sub_y0:sub_y0 + ov.shape[0], :, :] * (1.0 - sa) + ov[:, :, :3] * sa
                proc.stdin.write(np.clip(fr, 0, 255).astype(np.uint8).tobytes())
                rc += 1; fi += 1
        proc.stdin.close()
        assert proc.wait() == 0

    args.manifest_out.write_text(json.dumps({"fps": fps, "total_frames": fi, "total_dur_s": round(fi / fps, 3), "shots": shot_meta}, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"DONE: {fi} frames ({fi/fps:.2f}s) -> {args.out}")


if __name__ == "__main__":
    main()
