"""Render 1080x1920 60fps Doomsday V2 Short with BIG viral Kanit-ExtraBold pop-in subtitles + tighter editing cues."""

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
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()


def detect_segment_shot_windows(segments: list[dict]) -> list[tuple[Path, float, float, bool]]:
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
        is_native_30 = ((clean[1] - clean[0] + 1) / span) >= 22.0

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
        filters.append("aecho=0.88:0.88:28:0.18,lowshelf=f=180:g=3.5")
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
        pcm = pcm * (0.195 / rms)
    pcm = np.clip(pcm, -0.95, 0.95)
    fade = min(int(0.01 * sr), len(pcm) // 4)
    if fade > 0:
        pcm[:fade] *= np.linspace(0.0, 1.0, fade)
        pcm[-fade:] *= np.linspace(1.0, 0.0, fade)
    return pcm


def render_viral_chunk_rgba(segs: list[list[str]], font_path: Path, palette: dict, width: int = 1080, height: int = 290, font_size: int = 108) -> Image.Image:
    """BIG viral TikTok Thai caption (Kanit-ExtraBold 108px, 12px black stroke + blurred drop shadow)."""
    base = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(base)
    stroke = 12

    def measure(sz: int):
        fnt = ImageFont.truetype(str(font_path), sz)
        ws, tot = [], 0
        for txt, ckey in segs:
            bb = draw.textbbox((0, 0), txt, font=fnt, stroke_width=stroke)
            w = bb[2] - bb[0]
            ws.append((txt, tuple(palette.get(ckey, [255, 255, 255, 255])), w))
            tot += w
        return fnt, tot, ws

    cur_sz = font_size
    fnt, total_w, seg_ws = measure(cur_sz)
    while total_w > width - 86 and cur_sz > 64:
        cur_sz -= 4
        fnt, total_w, seg_ws = measure(cur_sz)

    cur_x = (width - total_w) // 2
    cy = (height - cur_sz) // 2 - 22

    # Soft dark drop-shadow layer for effortless mobile readability
    sh = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sx = cur_x
    for txt, _, w in seg_ws:
        sd.text((sx + 5, cy + 9), txt, font=fnt, fill=(0, 0, 0, 225), stroke_width=stroke + 4, stroke_fill=(0, 0, 0, 225))
        sx += w
    sh = sh.filter(ImageFilter.GaussianBlur(6))
    base.alpha_composite(sh)

    fd = ImageDraw.Draw(base)
    tx = cur_x
    for txt, color, w in seg_ws:
        fd.text((tx, cy), txt, font=fnt, fill=color, stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
        tx += w
    return base


def scale_overlay_for_pop(img: Image.Image, scale: float) -> np.ndarray:
    if abs(scale - 1.0) < 0.004:
        return np.array(img, dtype=np.float32)
    W, H = img.size
    nw, nh = max(2, round(W * scale)), max(2, round(H * scale))
    resized = img.resize((nw, nh), Image.Resampling.BILINEAR)
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ox, oy = (W - nw) // 2, (H - nh) // 2
    if scale <= 1.0:
        canvas.paste(resized, (ox, oy))
    else:
        crop = resized.crop((-ox, -oy, -ox + W, -oy + H))
        canvas.paste(crop, (0, 0))
    return np.array(canvas, dtype=np.float32)


def make_vignette_mask(W: int, H: int, strength: float = 0.36) -> np.ndarray:
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    nx = (xx - W * 0.5) / (W * 0.52)
    ny = (yy - H * 0.48) / (H * 0.58)
    r2 = nx * nx + ny * ny
    v = np.clip((r2 - 0.55) / 1.15, 0.0, 1.0)
    return (1.0 - strength * (v ** 1.4))[:, :, None].astype(np.float32)


def chunk_frame_counts(chunks: list, audio_frames: int, total_frames: int) -> list[int]:
    weights = [max(3, sum(len(t.strip()) for t, _ in c)) for c in chunks]
    wsum = sum(weights)
    counts = [max(6, round(audio_frames * w / wsum)) for w in weights]
    counts[-1] = max(6, counts[-1] + (total_frames - sum(counts)))
    return counts


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--plan", required=True, type=Path)
    parser.add_argument("--voices-dir", required=True, type=Path)
    parser.add_argument("--font", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--manifest-out", required=True, type=Path)
    args = parser.parse_args()

    plan = json.loads(args.plan.read_text(encoding="utf-8"))
    palette = plan["palette"]
    windows = detect_segment_shot_windows(plan["segments"])
    shots = plan["shots"]
    assert len(windows) == len(shots)

    sr, W, H, fps = 44100, 1080, 1920, int(plan.get("fps", 60))
    sub_y0 = 1265  # Higher TikTok safe-zone (above buttons/captions bar!)
    rotate90 = bool(plan.get("rotate90", True))
    pop_scales = (0.86, 0.96, 1.05, 1.02)  # crisp 4-frame TikTok pop-in spring!

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        seg_files = [tmp / f"shot_{i:02d}.mp4" for i in range(len(shots))]
        audio_tracks, shot_overlays, shot_meta, jobs = [], [], [], []
        cur_frame = 0

        for idx, shot in enumerate(shots):
            s_num = idx + 1
            pcm = prepare_voice_pcm(
                args.voices_dir / f"{shot['stem']}.mp3",
                pitch_semitones=shot.get("pitch_semitones", 0.0),
                echo=shot.get("echo", False),
                sr=sr,
            )
            audio_dur = len(pcm) / sr
            shot_dur = max(shot.get("min_dur", 2.0), audio_dur + shot.get("gap_after", 0.16))
            n_frames = max(18, round(shot_dur * fps))
            exact_dur = n_frames / fps

            padded = np.zeros(round(exact_dur * sr), dtype=np.float32)
            off_s = int(shot.get("audio_offset_s", 0.0) * sr)
            copy_n = min(len(pcm), len(padded) - off_s)
            padded[off_s:off_s + copy_n] = pcm[:copy_n]
            audio_tracks.append(padded)

            src_mp4, t_in, t_out, _ = windows[idx]
            src_dur = max(0.2, t_out - t_in)
            speed_factor = exact_dur / src_dur
            interp = f"framerate=fps={fps}:interp_start=0:interp_end=255:scene=8.2"
            rot_prefix = "transpose=2," if rotate90 else ""
            vig_mode = "sad" if s_num in (15, 16, 17, 18) else ("dramatic" if s_num >= 4 else "none")
            vig_filter = ",vignette=angle=PI/4.2" if vig_mode == "sad" else (",vignette=angle=PI/5.2" if vig_mode == "dramatic" else "")

            vf = (
                f"{rot_prefix}"
                f"crop=min(iw\\,round(ih*9/16)):min(ih\\,round(iw*16/9)):(iw-min(iw\\,round(ih*9/16)))/2:(ih-min(ih\\,round(iw*16/9)))/2,"
                f"setpts={speed_factor:.6f}*(PTS-STARTPTS),{interp},"
                f"scale={W}:{H}:flags=lanczos,setsar=1,"
                f"unsharp=3:3:0.35:3:3:0.0,eq=contrast=1.03:saturation=1.06"
                f"{vig_filter},"
                f"tpad=stop_mode=clone:stop_duration=0.4"
            )
            jobs.append([
                FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
                "-ss", f"{t_in:.3f}", "-to", f"{t_out:.3f}", "-i", str(src_mp4),
                "-an", "-vf", vf, "-frames:v", str(n_frames),
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p",
                str(seg_files[idx]),
            ])

            # Pre-render each chunk once + its 4 pop-in frames (uint8 RGB + alpha*255/256)
            c_counts = chunk_frame_counts(shot["chunks"], min(n_frames - 2, round(audio_dur * fps)), n_frames)
            chunk_specs = []
            for chunk, nf in zip(shot["chunks"], c_counts):
                img = render_viral_chunk_rgba(chunk, args.font, palette)
                pops = [np.clip(scale_overlay_for_pop(img, sc), 0, 255).astype(np.uint16) for sc in pop_scales]
                steady = np.array(img, dtype=np.uint16)
                chunk_specs.append((nf, pops, steady))

            # Impact flash frame offsets (exact S10 bomb smash & S16 web snap!)
            flash_at = None
            if s_num == 10:
                flash_at = round(n_frames * 0.30)
            elif s_num == 16:
                flash_at = round(n_frames * 0.28)
            elif s_num == 19:
                flash_at = 0

            shot_overlays.append((idx, n_frames, flash_at, chunk_specs))
            shot_meta.append({"index": s_num, "stem": shot["stem"], "start_s": round(cur_frame / fps, 3), "dur_s": round(exact_dur, 3), "n_frames": n_frames})
            cur_frame += n_frames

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
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k", "-ar", str(sr), "-movflags", "+faststart", str(args.out),
        ], stdin=subprocess.PIPE)

        fi = 0
        for idx, n_frames, flash_at, chunk_specs in shot_overlays:
            c_idx, c_rem, c_pos = 0, chunk_specs[0][0], 0
            reader = imageio_ffmpeg.read_frames(str(seg_files[idx]))
            next(reader)
            rc, last_raw = 0, None

            def write_frame(raw_bytes):
                nonlocal c_idx, c_rem, c_pos, rc, fi
                fr = np.frombuffer(raw_bytes, dtype=np.uint8).reshape((H, W, 3)).copy()
                if flash_at is not None and 0 <= (rc - flash_at) < 4:
                    af = (148, 92, 46, 20)[rc - flash_at]
                    fr = (((fr.astype(np.uint16) * (255 - af)) + (255 * af)) // 255).astype(np.uint8)
                _, pops, steady = chunk_specs[c_idx]
                ov = pops[c_pos] if c_pos < len(pops) else steady
                h_ov = ov.shape[0]
                sa = ov[:, :, 3:4]
                band = fr[sub_y0:sub_y0 + h_ov, :, :].astype(np.uint16)
                fr[sub_y0:sub_y0 + h_ov, :, :] = ((band * (255 - sa) + ov[:, :, :3] * sa) // 255).astype(np.uint8)
                proc.stdin.write(fr.tobytes())
                c_pos += 1
                c_rem -= 1
                if c_rem <= 0 and c_idx + 1 < len(chunk_specs):
                    c_idx += 1
                    c_rem = chunk_specs[c_idx][0]
                    c_pos = 0
                rc += 1
                fi += 1

            for rf in reader:
                if rc >= n_frames:
                    break
                last_raw = rf
                write_frame(rf)
            while rc < n_frames and last_raw is not None:
                write_frame(last_raw)

        proc.stdin.close()
        assert proc.wait() == 0

    args.manifest_out.write_text(json.dumps({"fps": fps, "total_frames": fi, "total_dur_s": round(fi / fps, 3), "shots": shot_meta}, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"DONE V2: {fi} frames ({fi/fps:.2f}s) -> {args.out}")


if __name__ == "__main__":
    main()
