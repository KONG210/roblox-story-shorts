"""Universal V4 1080x1920 @ 60fps Short Renderer (config-driven via render_plan.json).

Features:
  - Supports Rotate90HD Studio batch MP4s (auto black-slate detection via pts_json) OR explicit window_s [t0, t1]
  - Supports both narrated/voiced shots AND zero-speech visual action shots (has_voice: false)
  - Parallel per-shot FFmpeg transcoding with transpose=2, crop-before-scale, framerate interp, and per-shot vignette
  - Band-only uint16 Kanit-ExtraBold 108px pop-in captions inside TikTok Safe Box (SUB_Y0=1235)
  - Outer-perimeter 2D anime radial speed lines + 4-frame white impact flashes
  - Outputs voiced_subtitled.mp4 + timeline_manifest.json
"""

import argparse
import concurrent.futures
import json
import math
import subprocess
import tempfile
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100
W, H, FPS = 1080, 1920, 60

DEFAULT_PALETTE = {
    "W": [255, 255, 255, 255],
    "G": [255, 214, 72, 255],
    "R": [255, 82, 74, 255],
    "B": [128, 206, 255, 255],
    "E": [76, 250, 168, 255],
    "P": [218, 138, 255, 255],
}


def detect_segment_windows(segments: list[dict]) -> list[tuple[Path, float, float, bool]]:
    """Map segment batches into per-shot (mp4_path, t0, t1, rotate90) tuples."""
    windows: list[tuple[Path, float, float, bool]] = []
    for seg in segments:
        mp4 = Path(seg["mp4"])
        rot90 = bool(seg.get("rotate90", True))

        if "windows" in seg:
            for w0, w1 in seg["windows"]:
                windows.append((mp4, float(w0), float(w1), rot90))
            continue

        durs = [float(d) for d in seg["shot_durations"]]
        if not seg.get("pts_json"):
            acc = 0.0
            for j, d in enumerate(durs):
                w0 = acc + (0.03 if j > 0 else 0.0)
                acc += d
                w1 = acc - (0.03 if j + 1 < len(durs) else 0.0)
                windows.append((mp4, w0, w1, rot90))
            continue

        pts = [float(x["pts"]) / 90000.0 for x in json.loads(Path(seg["pts_json"]).read_text(encoding="utf-8"))]
        raw = subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-i", str(mp4), "-fps_mode", "passthrough",
             "-vf", "scale=89:132", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
            capture_output=True, check=True,
        ).stdout
        fr = np.frombuffer(raw, dtype=np.uint8).reshape((-1, 132, 89, 3))
        is_blk = fr.mean(axis=(1, 2, 3)) < 1.5
        runs, in_s, s0 = [], False, 0
        for i, b in enumerate(is_blk):
            if not b and not in_s:
                in_s, s0 = True, i
            elif b and in_s:
                in_s = False
                runs.append((s0, i - 1))
        if in_s:
            runs.append((s0, len(fr) - 1))
        clean_runs = [r for r in runs if (r[1] - r[0] + 1) > 20]
        clean = clean_runs[-1] if clean_runs else (0, len(fr) - 1)
        t0, t1 = pts[clean[0]] + 0.06, pts[clean[1]] - 0.06
        span = max(0.3, t1 - t0)
        tot = sum(durs)
        acc = 0.0
        for j, d in enumerate(durs):
            w0 = t0 + (acc / tot) * span + (0.03 if j > 0 else 0.0)
            acc += d
            w1 = t0 + (acc / tot) * span - (0.03 if j + 1 < len(durs) else 0.0)
            windows.append((mp4, w0, w1, rot90))
    return windows


def load_voice(path: Path, pitch_st: float = 0.0, echo: bool = False) -> np.ndarray:
    filters = ["highpass=f=75"]
    if abs(pitch_st) > 0.05:
        r = 2.0 ** (pitch_st / 12.0)
        filters.append(f"asetrate={SR}*{r:.5f},atempo={1.0/r:.5f},aresample={SR}")
    if echo:
        filters.append("aecho=0.88:0.88:28:0.18,lowshelf=f=180:g=3.5")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp = Path(tf.name)
    try:
        subprocess.run(
            [FFMPEG, "-hide_banner", "-loglevel", "error", "-y", "-i", str(path),
             "-af", ",".join(filters), "-ac", "1", "-ar", str(SR), str(tmp)],
            check=True,
        )
        with wave.open(str(tmp), "rb") as wf:
            pcm = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    finally:
        tmp.unlink(missing_ok=True)
    nz = np.where(np.abs(pcm) > 0.012)[0]
    if len(nz):
        pcm = pcm[max(0, int(nz[0]) - int(0.028 * SR)):min(len(pcm), int(nz[-1]) + int(0.028 * SR))]
    rms = float(np.sqrt(np.mean(pcm ** 2))) + 1e-6
    pcm = np.clip(pcm * (0.195 / rms), -0.95, 0.95)
    fade = min(int(0.01 * SR), len(pcm) // 4)
    if fade > 0:
        pcm[:fade] *= np.linspace(0.0, 1.0, fade)
        pcm[-fade:] *= np.linspace(1.0, 0.0, fade)
    return np.stack([pcm, pcm], axis=1)


def place_stereo(buf: np.ndarray, src: np.ndarray, t_s: float, gain: float = 1.0) -> None:
    if len(src) == 0:
        return
    i0 = max(0, int(t_s * SR))
    if i0 >= len(buf):
        return
    n = min(len(src), len(buf) - i0)
    if n <= 0:
        return
    seg = src[:n].copy()
    fi, fo = min(int(0.015 * SR), n // 3), min(int(0.035 * SR), n // 3)
    if fi > 0:
        seg[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    if fo > 0:
        seg[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    buf[i0:i0 + n] += seg * gain


def render_caption(segs: list[list[str]], font_path: Path, palette: dict, font_size: int = 108) -> Image.Image:
    base = Image.new("RGBA", (W, 290), (0, 0, 0, 0))
    draw = ImageDraw.Draw(base)
    stroke = 12
    sz = font_size
    while True:
        fnt = ImageFont.truetype(str(font_path), sz)
        ws, tot = [], 0
        for txt, ck in segs:
            bb = draw.textbbox((0, 0), txt, font=fnt, stroke_width=stroke)
            w = bb[2] - bb[0]
            ws.append((txt, tuple(palette.get(ck, [255, 255, 255, 255])), w))
            tot += w
        if tot <= W - 84 or sz <= 64:
            break
        sz -= 4
    cx = (W - tot) // 2
    cy = (290 - sz) // 2 - 22
    sh = Image.new("RGBA", (W, 290), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sx = cx
    for txt, _, w in ws:
        sd.text((sx + 5, cy + 9), txt, font=fnt, fill=(0, 0, 0, 225), stroke_width=stroke + 4, stroke_fill=(0, 0, 0, 225))
        sx += w
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6)))
    fd = ImageDraw.Draw(base)
    tx = cx
    for txt, col, w in ws:
        fd.text((tx, cy), txt, font=fnt, fill=col, stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
        tx += w
    return base


def scale_pop(img: Image.Image, sc: float) -> np.ndarray:
    nw, nh = max(2, round(img.width * sc)), max(2, round(img.height * sc))
    rz = img.resize((nw, nh), Image.Resampling.BILINEAR)
    c = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ox, oy = (img.width - nw) // 2, (img.height - nh) // 2
    if sc <= 1.0:
        c.paste(rz, (ox, oy))
    else:
        c.paste(rz.crop((-ox, -oy, -ox + img.width, -oy + img.height)), (0, 0))
    return np.array(c, dtype=np.uint16)


def make_speed_lines_rgba(seed: int) -> np.ndarray:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = np.random.default_rng(seed)
    cx, cy = W * 0.50, H * 0.44
    for _ in range(28):
        ang = rng.uniform(0, 2 * math.pi)
        r_in, r_out = rng.uniform(430, 630), 1280
        hw = rng.uniform(0.012, 0.029)
        pts = [
            (cx + r_in * math.cos(ang), cy + r_in * math.sin(ang)),
            (cx + r_out * math.cos(ang - hw), cy + r_out * math.sin(ang - hw)),
            (cx + r_out * math.cos(ang + hw), cy + r_out * math.sin(ang + hw)),
        ]
        d.polygon(pts, fill=(255, 255, 255, int(rng.integers(115, 210))))
    return np.array(img, dtype=np.uint16)


def main() -> None:
    p = argparse.ArgumentParser(description="Universal V4 1080x1920 60fps Renderer")
    p.add_argument("--plan", required=True, type=Path, help="Path to render_plan.json")
    p.add_argument("--out", required=True, type=Path, help="Output voiced+subtitled MP4")
    p.add_argument("--manifest", required=True, type=Path, help="Output timeline_manifest.json")
    p.add_argument("--workers", type=int, default=6, help="Parallel FFmpeg shot workers")
    args = p.parse_args()

    plan = json.loads(args.plan.read_text(encoding="utf-8"))
    palette = plan.get("palette", DEFAULT_PALETTE)
    sub_y0 = int(plan.get("sub_y0", 1235))
    font_size = int(plan.get("font_size", 108))
    font = Path(plan["font"])
    v_dir = Path(plan["voice_dir"]) if plan.get("voice_dir") else None
    global_rot90 = bool(plan.get("rotate90", True))

    src_windows = detect_segment_windows(plan.get("segments", []))

    entries = []
    for idx, sh in enumerate(plan["shots"]):
        stem = sh.get("stem", f"S{idx + 1:02d}")
        if "mp4" in sh and "window_s" in sh:
            mp4 = Path(sh["mp4"])
            t0, t1 = float(sh["window_s"][0]), float(sh["window_s"][1])
            rot90 = bool(sh.get("rotate90", global_rot90))
        else:
            win_idx = int(sh.get("window_index", idx))
            mp4, t0, t1, rot90 = src_windows[win_idx]
            if "trim_offset" in sh:
                t0 += float(sh["trim_offset"][0])
                t1 = t0 + float(sh["trim_offset"][1])

        v_pcm = np.zeros((0, 2), dtype=np.float32)
        if sh.get("has_voice", True):
            vpath = Path(sh["voice_path"]) if sh.get("voice_path") else (v_dir / f"{stem}.mp3" if v_dir else None)
            if vpath and not vpath.exists() and vpath.with_suffix(".wav").exists():
                vpath = vpath.with_suffix(".wav")
            if vpath and vpath.exists():
                v_pcm = load_voice(vpath, float(sh.get("pitch_semitones", 0.0)), bool(sh.get("echo", False)))

        entries.append({
            "index": idx + 1,
            "stem": stem,
            "mp4": mp4,
            "t0": t0,
            "t1": t1,
            "rot90": rot90,
            "voice": v_pcm,
            "min_dur": float(sh.get("min_dur", 1.5)),
            "gap": float(sh.get("gap_after", 0.14)),
            "audio_off": float(sh.get("audio_offset_s", 0.04)),
            "speed_lines": bool(sh.get("speed_lines", False)),
            "flash_frac": sh.get("flash_frac"),
            "vig": sh.get("vig", "none"),
            "chunks": sh.get("chunks", []),
        })

    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.manifest.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        jobs, seg_files, meta = [], [], []
        t_cur = 0.0
        for idx, e in enumerate(entries):
            aud_d = len(e["voice"]) / SR
            dur = max(e["min_dur"], (aud_d + e["gap"]) if aud_d > 0 else e["min_dur"])
            nf = max(18, round(dur * FPS))
            ex_d = nf / FPS
            sp = ex_d / max(0.2, e["t1"] - e["t0"])
            vig_f = ",vignette=angle=PI/4.2" if e["vig"] == "sad" else (",vignette=angle=PI/5.2" if e["vig"] == "dramatic" else "")
            trans = "transpose=2," if e["rot90"] else ""
            vf = (
                f"{trans}"
                f"crop=min(iw\\,round(ih*9/16)):min(ih\\,round(iw*16/9)):(iw-min(iw\\,round(ih*9/16)))/2:(ih-min(ih\\,round(iw*16/9)))/2,"
                f"setpts={sp:.6f}*(PTS-STARTPTS),framerate=fps={FPS}:interp_start=0:interp_end=255:scene=8.2,"
                f"scale={W}:{H}:flags=lanczos,setsar=1,"
                f"unsharp=3:3:0.35:3:3:0.0,eq=contrast=1.03:saturation=1.07{vig_f},"
                f"tpad=stop_mode=clone:stop_duration=0.4"
            )
            sf = tmp / f"seg_{idx:03d}.mp4"
            seg_files.append(sf)
            jobs.append([
                FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
                "-ss", f"{e['t0']:.3f}", "-to", f"{e['t1']:.3f}", "-i", str(e["mp4"]),
                "-an", "-vf", vf, "-frames:v", str(nf),
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p", str(sf),
            ])
            meta.append({
                "index": e["index"],
                "stem": e["stem"],
                "start_s": round(t_cur, 4),
                "dur_s": round(ex_d, 4),
                "nf": nf,
                "aud_d": round(aud_d, 4),
                "audio_off": e["audio_off"],
                "voice": e["voice"],
                "speed_lines": e["speed_lines"],
                "flash": None if e["flash_frac"] is None else round(nf * float(e["flash_frac"])),
                "chunks": e["chunks"],
            })
            t_cur += ex_d

        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.workers)) as ex:
            list(ex.map(lambda c: subprocess.run(c, check=True), jobs))

        total_n = round(t_cur * SR)
        voice_buf = np.zeros((total_n, 2), dtype=np.float32)
        for m in meta:
            place_stereo(voice_buf, m["voice"], m["start_s"] + m["audio_off"], gain=0.92)

        wav_path = tmp / "voiced.wav"
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR)
            wf.writeframes((np.clip(voice_buf, -1.0, 1.0) * 32767.0).astype(np.int16).tobytes())

        sl_frames = [make_speed_lines_rgba(k) for k in range(4)]
        pop_sc = (0.86, 0.96, 1.05, 1.02)
        proc = subprocess.Popen([
            FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
            "-f", "rawvideo", "-vcodec", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
            "-i", str(wav_path), "-map", "0:v", "-map", "1:a",
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p",
            "-c:a", "aac", "-b:a", "192k", "-ar", str(SR), "-movflags", "+faststart", str(args.out),
        ], stdin=subprocess.PIPE)

        fi = 0
        for idx, m in enumerate(meta):
            nf = m["nf"]
            chs = m["chunks"]
            ov_list = []
            if chs:
                weights = [max(3, sum(len(t.strip()) for t, _ in c)) for c in chs]
                wsum = sum(weights)
                aud_f = min(nf - 2, round(m["aud_d"] * FPS)) if m["aud_d"] > 0 else nf
                counts = [max(6, round(aud_f * w / wsum)) for w in weights]
                counts[-1] = max(6, counts[-1] + (nf - sum(counts)))
                for ch, cn in zip(chs, counts):
                    im = render_caption(ch, font, palette, font_size)
                    ov_list.append((cn, [scale_pop(im, sc) for sc in pop_sc], np.array(im, dtype=np.uint16)))
            c_idx, c_rem, c_pos = 0, (ov_list[0][0] if ov_list else nf), 0

            reader = imageio_ffmpeg.read_frames(str(seg_files[idx]))
            next(reader)
            rc, last_b = 0, None

            def emit(rb):
                nonlocal c_idx, c_rem, c_pos, rc, fi
                fr = np.frombuffer(rb, dtype=np.uint8).reshape((H, W, 3)).copy()
                if m["speed_lines"]:
                    sl = sl_frames[(rc // 3) % len(sl_frames)]
                    sa = sl[:, :, 3:4]
                    fr = ((fr.astype(np.uint16) * (255 - sa) + sl[:, :, :3] * sa) // 255).astype(np.uint8)
                fl = m["flash"]
                if fl is not None and 0 <= (rc - fl) < 4:
                    af = (145, 92, 46, 20)[rc - fl]
                    fr = ((fr.astype(np.uint16) * (255 - af) + 255 * af) // 255).astype(np.uint8)
                if ov_list:
                    _, pops, st = ov_list[c_idx]
                    ov = pops[c_pos] if c_pos < len(pops) else st
                    sa = ov[:, :, 3:4]
                    band = fr[sub_y0:sub_y0 + 290, :, :].astype(np.uint16)
                    fr[sub_y0:sub_y0 + 290, :, :] = ((band * (255 - sa) + ov[:, :, :3] * sa) // 255).astype(np.uint8)
                    c_pos += 1; c_rem -= 1
                    if c_rem <= 0 and c_idx + 1 < len(ov_list):
                        c_idx += 1; c_rem = ov_list[c_idx][0]; c_pos = 0
                if idx == len(meta) - 1 and rc >= nf - 45:
                    fr = (fr.astype(np.float32) * max(0.0, (nf - rc) / 45.0)).astype(np.uint8)
                proc.stdin.write(fr.tobytes())
                rc += 1; fi += 1

            for rf in reader:
                if rc >= nf:
                    break
                last_b = rf
                emit(rf)
            while rc < nf and last_b is not None:
                emit(last_b)

        proc.stdin.close()
        assert proc.wait() == 0

    manifest_data = {
        "fps": FPS,
        "width": W,
        "height": H,
        "total_dur_s": round(t_cur, 4),
        "shots": [
            {k: v for k, v in m.items() if k not in ("voice", "chunks")}
            for m in meta
        ],
    }
    args.manifest.write_text(json.dumps(manifest_data, ensure_ascii=False, indent=2), encoding="utf-8")
    size_mb = args.out.stat().st_size / (1024 * 1024)
    print(f"DONE V4 RENDER: {args.out} | {size_mb:.1f} MB | {fi} frames ({fi/FPS:.2f}s) | shots={len(meta)}")


if __name__ == "__main__":
    main()
