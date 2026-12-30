"""Universal V5 1080x1920 @ 60fps Short Renderer (100-Clip Empirical Pro Engine).

Full backward compatibility with V4 render_plan.json + V5 Upgrades:
  - Active-word karaoke bounce captions (Thai + EN Kanit-ExtraBold, 1.14x active pop, Gold/Crimson/Cyan highlight, 2-line safe wrap)
  - Native 2D pop-in HUD counter & sticker pill badges (`hud_badges`: spring entrance + animated live counter ticks)
  - Anime impact frames (`impact_mode` / `impact_frames`: stark thresholded "bw", negative "invert", or classic "white")
  - Optical crash-zoom punch (`zoom_punch`: 6-10 frame 1.0 -> 1.14 -> 1.0 zoom kick synced to hits)
  - Whip-pan directional motion-blur cut transitions (`transition_out`: "whip_left" | "whip_right" | "whip_up" | "whip_down")
  - Preserves V4 Rotate90HD auto black-slate detection, silent visual shots (`has_voice: false`), parallel FFmpeg transcoding,
    vignette, outer-perimeter 2D anime speed lines, and fast band-only uint16 compositing.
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
SUB_H = 320

DEFAULT_PALETTE = {
    "W": [255, 255, 255, 255],
    "G": [255, 212, 59, 255],
    "R": [255, 82, 74, 255],
    "B": [110, 206, 255, 255],
    "E": [76, 250, 168, 255],
    "P": [218, 138, 255, 255],
    "C": [76, 250, 240, 255],
}

BADGE_POS_PRESETS = {
    "top_left": (340, 315),
    "top_center": (510, 305),
    "top_right": (685, 315),
    "mid_top": (510, 415),
}


def parse_color(val, palette: dict, default=(255, 212, 59, 255)) -> tuple[int, int, int, int]:
    if val is None:
        return default
    if isinstance(val, (list, tuple)) and len(val) >= 3:
        return (int(val[0]), int(val[1]), int(val[2]), int(val[3]) if len(val) > 3 else 255)
    if isinstance(val, str):
        if val in palette:
            c = palette[val]
            return (int(c[0]), int(c[1]), int(c[2]), int(c[3]) if len(c) > 3 else 255)
        s = val.lstrip("#")
        if len(s) == 6:
            return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)
        if len(s) == 8:
            return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), int(s[6:8], 16))
    return default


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
        clean_runs = [r for r in runs if (r[1] - r[0] + 1) > 15]
        # V5.1 Per-Shot Black-Slate Lighting Settle Mode:
        # When each shot in the batch was bounded by its own 0.45-0.70s black settle slate,
        # clean_runs matches len(durs) 1-to-1 -> exact frame-accurate windows with ZERO lighting pop-in!
        if len(clean_runs) == len(durs):
            pre_rolls = seg.get("pre_roll_sec", [0.0] * len(durs))
            for j, r in enumerate(clean_runs):
                pr = float(pre_rolls[j]) if isinstance(pre_rolls, list) else float(pre_rolls)
                w0 = pts[r[0]] + 0.04 + pr
                w1 = max(w0 + 0.25, pts[r[1]] - 0.04)
                windows.append((mp4, w0, w1, rot90))
            continue

        # Legacy V4/V5 single-run batch fallback (proportional slice + optional per-shot pre_roll_sec)
        clean = clean_runs[-1] if clean_runs else (0, len(fr) - 1)
        t0, t1 = pts[clean[0]] + 0.06, pts[clean[1]] - 0.06
        span = max(0.3, t1 - t0)
        pre_rolls = seg.get("pre_roll_sec", [0.0] * len(durs))
        pr_list = [float(pre_rolls[j]) for j in range(len(durs))] if isinstance(pre_rolls, list) else [float(pre_rolls)] * len(durs)
        tot = sum(d + pr for d, pr in zip(durs, pr_list))
        acc = 0.0
        for j, (d, pr) in enumerate(zip(durs, pr_list)):
            w0 = t0 + ((acc + pr) / tot) * span + (0.03 if j > 0 else 0.0)
            acc += d + pr
            w1 = t0 + (acc / tot) * span - (0.03 if j + 1 < len(durs) else 0.0)
            windows.append((mp4, w0, max(w0 + 0.25, w1), rot90))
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


def normalize_chunk(chunk_raw, default_karaoke: bool, default_accent: str):
    """Accept both V4 list-of-pairs chunks and V5 dict chunks."""
    if isinstance(chunk_raw, dict):
        raw_segs = chunk_raw.get("segs") or chunk_raw.get("words") or []
        segs = []
        for s in raw_segs:
            if isinstance(s, dict):
                segs.append((str(s["text"]), str(s.get("color", "W")), s.get("accent")))
            else:
                segs.append((str(s[0]), str(s[1]) if len(s) > 1 else "W", None))
        return {
            "segs": segs,
            "karaoke": bool(chunk_raw.get("karaoke", default_karaoke)),
            "accent": chunk_raw.get("accent", default_accent),
        }
    # V4 format: [["text", "W"], ...]
    segs = [(str(s[0]), str(s[1]) if len(s) > 1 else "W", None) for s in chunk_raw]
    # If single segment with spaces in karaoke mode, split into space-preserving tokens
    if default_karaoke and len(segs) == 1 and " " in segs[0][0].strip():
        txt, ck, _ = segs[0]
        parts = txt.split(" ")
        segs = [(p + (" " if i + 1 < len(parts) else ""), ck, None) for i, p in enumerate(parts) if p]
    return {"segs": segs, "karaoke": default_karaoke, "accent": default_accent}


def render_caption_v5(
    segs: list[tuple[str, str, str | None]],
    font_path: Path,
    palette: dict,
    font_size: int = 104,
    active_idx: int | None = None,
    active_scale: float = 1.14,
    default_accent: str = "G",
) -> Image.Image:
    """Render crisp Thai/EN caption band (1080x320) with optional active-word karaoke bounce."""
    base = Image.new("RGBA", (W, SUB_H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(base)
    stroke = 11 if font_size <= 104 else 12
    max_w = W - 104

    sz = font_size
    lines: list[list[tuple[int, str, str, str | None, int]]] = []
    fnt = ImageFont.truetype(str(font_path), sz)

    while True:
        fnt = ImageFont.truetype(str(font_path), sz)
        measured = []
        tot = 0
        for i, (txt, ck, acc) in enumerate(segs):
            bb = draw.textbbox((0, 0), txt, font=fnt, stroke_width=stroke)
            w = max(1, bb[2] - bb[0])
            measured.append((i, txt, ck, acc, w))
            tot += w
        if tot <= max_w:
            lines = [measured]
            break
        if len(measured) >= 2 and sz <= max(76, font_size - 14):
            # Greedy balanced 2-line wrap
            best_split, best_max = 1, 10**9
            for sp in range(1, len(measured)):
                w1 = sum(x[4] for x in measured[:sp])
                w2 = sum(x[4] for x in measured[sp:])
                if max(w1, w2) < best_max:
                    best_max = max(w1, w2)
                    best_split = sp
            if best_max <= max_w or sz <= 62:
                lines = [measured[:best_split], measured[best_split:]]
                break
        if sz <= 62:
            lines = [measured]
            break
        sz -= 4

    line_gap = int(sz * 1.18)
    total_h = sz + (len(lines) - 1) * line_gap
    y0 = (SUB_H - total_h) // 2 - 14

    # 1. Soft drop shadow layer
    sh = Image.new("RGBA", (W, SUB_H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    for l_idx, line in enumerate(lines):
        lw = sum(x[4] for x in line)
        cx = (W - lw) // 2
        cy = y0 + l_idx * line_gap
        sx = cx
        for _, txt, _, _, w in line:
            sd.text((sx + 2, cy + 9), txt, font=fnt, fill=(0, 0, 0, 220), stroke_width=stroke + 3, stroke_fill=(0, 0, 0, 220))
            sx += w
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6)))

    # 2. Foreground pass (non-active segments first, then active popped segment on top)
    fd = ImageDraw.Draw(base)
    active_job = None
    for l_idx, line in enumerate(lines):
        lw = sum(x[4] for x in line)
        cx = (W - lw) // 2
        cy = y0 + l_idx * line_gap
        tx = cx
        for seg_i, txt, ck, acc, w in line:
            if active_idx is not None and seg_i == active_idx:
                col_key = acc if acc else (default_accent if ck == "W" else ck)
                col = parse_color(col_key, palette, default=(255, 212, 59, 255))
                active_job = (txt, col, tx, cy, w)
            else:
                col = parse_color(ck, palette, default=(255, 255, 255, 255))
                fd.text((tx, cy), txt, font=fnt, fill=col, stroke_width=stroke, stroke_fill=(0, 0, 0, 255))
            tx += w

    if active_job is not None:
        txt, col, tx, cy, w = active_job
        pop_sz = max(sz + 2, round(sz * active_scale))
        pop_fnt = ImageFont.truetype(str(font_path), pop_sz)
        pop_stroke = stroke + 2
        pbb = fd.textbbox((0, 0), txt, font=pop_fnt, stroke_width=pop_stroke)
        pw = pbb[2] - pbb[0]
        ph = pbb[3] - pbb[1]
        base_bb = fd.textbbox((0, 0), txt, font=fnt, stroke_width=stroke)
        bh = base_bb[3] - base_bb[1]
        px = tx - (pw - w) // 2
        py = cy - (ph - bh) // 2
        fd.text((px, py), txt, font=pop_fnt, fill=col, stroke_width=pop_stroke, stroke_fill=(0, 0, 0, 255))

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


def render_hud_badge(text: str, subtext: str, font_path: Path, accent_rgba: tuple[int, int, int, int]) -> Image.Image:
    """Render a sleek translucent rounded pill badge with glowing border & crisp text."""
    fnt = ImageFont.truetype(str(font_path), 54)
    sub_fnt = ImageFont.truetype(str(font_path), 30) if subtext else None
    tmp = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    bb = td.textbbox((0, 0), text, font=fnt, stroke_width=5)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    sw, sh = (0, 0)
    if subtext and sub_fnt:
        sbb = td.textbbox((0, 0), subtext, font=sub_fnt, stroke_width=3)
        sw, sh = sbb[2] - sbb[0], sbb[3] - sbb[1]

    pad_x, pad_y = 38, 22
    pw = max(tw, sw) + pad_x * 2
    ph = th + (sh + 10 if subtext else 0) + pad_y * 2
    margin = 26
    cw, ch = pw + margin * 2, ph + margin * 2

    # Soft outer colored glow
    glow = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = min(ph // 2, 42)
    gd.rounded_rectangle(
        [margin, margin, margin + pw, margin + ph],
        radius=r,
        outline=(accent_rgba[0], accent_rgba[1], accent_rgba[2], 190),
        width=12,
    )
    img = glow.filter(ImageFilter.GaussianBlur(10))

    d = ImageDraw.Draw(img)
    d.rounded_rectangle(
        [margin, margin, margin + pw, margin + ph],
        radius=r,
        fill=(16, 18, 28, 212),
        outline=(accent_rgba[0], accent_rgba[1], accent_rgba[2], 255),
        width=5,
    )

    tx = margin + (pw - tw) // 2 - bb[0]
    ty = margin + pad_y - bb[1]
    d.text((tx, ty), text, font=fnt, fill=(255, 255, 255, 255), stroke_width=5, stroke_fill=(0, 0, 0, 255))
    if subtext and sub_fnt:
        sbb = d.textbbox((0, 0), subtext, font=sub_fnt, stroke_width=3)
        sx = margin + (pw - sw) // 2 - sbb[0]
        sy = margin + pad_y + th + 8 - sbb[1]
        d.text((sx, sy), subtext, font=sub_fnt, fill=accent_rgba, stroke_width=3, stroke_fill=(0, 0, 0, 255))
    return img


def composite_rgba_centered(fr: np.ndarray, ov_u16: np.ndarray, cx: int, cy: int) -> np.ndarray:
    if not fr.flags.writeable:
        fr = fr.copy()
    oh, ow = ov_u16.shape[0], ov_u16.shape[1]
    x0 = cx - ow // 2
    y0 = cy - oh // 2
    x1, y1 = x0 + ow, y0 + oh

    fx0, fy0 = max(0, x0), max(0, y0)
    fx1, fy1 = min(W, x1), min(H, y1)
    if fx1 <= fx0 or fy1 <= fy0:
        return fr
    ox0, oy0 = fx0 - x0, fy0 - y0
    ox1, oy1 = ox0 + (fx1 - fx0), oy0 + (fy1 - fy0)

    sub_ov = ov_u16[oy0:oy1, ox0:ox1]
    sa = sub_ov[:, :, 3:4]
    region = fr[fy0:fy1, fx0:fx1, :].astype(np.uint16)
    fr[fy0:fy1, fx0:fx1, :] = ((region * (255 - sa) + sub_ov[:, :, :3] * sa) // 255).astype(np.uint8)
    return fr


def apply_zoom_punch(fr: np.ndarray, scale: float, cx_frac: float = 0.5, cy_frac: float = 0.45) -> np.ndarray:
    if scale <= 1.002:
        return fr
    cw = max(64, round(W / scale))
    ch = max(64, round(H / scale))
    cx = int(W * cx_frac)
    cy = int(H * cy_frac)
    x0 = max(0, min(W - cw, cx - cw // 2))
    y0 = max(0, min(H - ch, cy - ch // 2))
    crop = Image.fromarray(fr[y0:y0 + ch, x0:x0 + cw, :])
    return np.array(crop.resize((W, H), Image.Resampling.BILINEAR), dtype=np.uint8, copy=True)


def apply_whip_blur(fr: np.ndarray, direction: str, span_px: int) -> np.ndarray:
    """Fast vectorized 9-tap directional motion blur for whip-pan cuts."""
    if span_px <= 1:
        return fr
    acc = np.zeros_like(fr, dtype=np.uint16)
    offsets = np.linspace(-span_px, span_px, 9).astype(int)
    axis = 1 if direction in ("whip_left", "whip_right") else 0
    for off in offsets:
        acc += np.roll(fr, int(off), axis=axis)
    return (acc // len(offsets)).astype(np.uint8)


def apply_impact_frame(fr: np.ndarray, mode: str, rel_f: int, dur_f: int, thresh: int = 128) -> np.ndarray:
    """Apply anime impact frame: 'bw' (threshold manga), 'invert' (negative), or 'white'."""
    if mode == "bw":
        if rel_f < max(1, dur_f - 1):
            luma = (fr[:, :, 0].astype(np.uint16) * 77 + fr[:, :, 1].astype(np.uint16) * 150 + fr[:, :, 2].astype(np.uint16) * 29) >> 8
            bw = np.where(luma > thresh, 255, 0).astype(np.uint8)
            if rel_f % 2 == 1 and dur_f >= 3:
                bw = 255 - bw
            return np.stack([bw, bw, bw], axis=2)
        af = 120
        return ((fr.astype(np.uint16) * (255 - af) + 255 * af) // 255).astype(np.uint8)
    if mode == "invert":
        if rel_f < max(1, dur_f - 1):
            inv = 255 - fr
            return np.clip((inv.astype(np.int16) - 128) * 1.25 + 128, 0, 255).astype(np.uint8)
        af = 95
        return ((fr.astype(np.uint16) * (255 - af) + 255 * af) // 255).astype(np.uint8)
    # Classic V4 white flash
    alphas = (145, 92, 46, 20)
    af = alphas[min(rel_f, len(alphas) - 1)]
    return ((fr.astype(np.uint16) * (255 - af) + 255 * af) // 255).astype(np.uint8)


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
    p = argparse.ArgumentParser(description="Universal V5 1080x1920 60fps Pro Renderer")
    p.add_argument("--plan", required=True, type=Path, help="Path to render_plan.json")
    p.add_argument("--out", required=True, type=Path, help="Output voiced+subtitled MP4")
    p.add_argument("--manifest", required=True, type=Path, help="Output timeline_manifest.json")
    p.add_argument("--workers", type=int, default=6, help="Parallel FFmpeg shot workers")
    args = p.parse_args()

    plan = json.loads(args.plan.read_text(encoding="utf-8"))
    palette = {**DEFAULT_PALETTE, **plan.get("palette", {})}
    sub_y0 = min(H - SUB_H, max(0, int(plan.get("sub_y0", 1235))))
    font_size = int(plan.get("font_size", 104))
    font = Path(plan["font"])
    v_dir = Path(plan["voice_dir"]) if plan.get("voice_dir") else None
    global_rot90 = bool(plan.get("rotate90", True))
    default_caption_mode = str(plan.get("caption_mode", "karaoke")).lower()
    default_accent = str(plan.get("karaoke_accent", "G"))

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
            if sh.get("pre_roll_sec"):
                t0 += float(sh["pre_roll_sec"])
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

        # Normalize impact_frames (V5 list OR V4 flash_frac + optional impact_mode)
        impacts = list(sh.get("impact_frames", []))
        if sh.get("flash_frac") is not None:
            imode = str(sh.get("impact_mode", "white")).lower()
            impacts.append({
                "frac": float(sh["flash_frac"]),
                "mode": imode,
                "dur_f": int(sh.get("impact_dur_f", 3 if imode in ("bw", "invert") else 4)),
                "thresh": int(sh.get("impact_thresh", 128)),
            })

        zp_raw = sh.get("zoom_punch")
        zoom_punches = zp_raw if isinstance(zp_raw, list) else ([zp_raw] if isinstance(zp_raw, dict) else [])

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
            "impacts": impacts,
            "zoom_punches": zoom_punches,
            "hud_badges": list(sh.get("hud_badges", [])),
            "transition_out": sh.get("transition_out"),
            "caption_mode": str(sh.get("caption_mode", default_caption_mode)).lower(),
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
            resolved_impacts = [
                {
                    "frame": round(nf * float(im["frac"])),
                    "mode": str(im.get("mode", "bw")).lower(),
                    "dur_f": int(im.get("dur_f", 3)),
                    "thresh": int(im.get("thresh", 128)),
                }
                for im in e["impacts"]
            ]
            resolved_punches = [
                {
                    "frame": round(nf * float(zp.get("frac", 0.35))),
                    "peak_scale": float(zp.get("peak_scale", 1.14)),
                    "dur_f": max(4, int(zp.get("dur_f", 8))),
                    "cx": float(zp.get("cx", 0.50)),
                    "cy": float(zp.get("cy", 0.45)),
                }
                for zp in e["zoom_punches"]
            ]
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
                "impacts": resolved_impacts,
                "zoom_punches": resolved_punches,
                "hud_badges": e["hud_badges"],
                "transition_out": e["transition_out"],
                "transition_in": entries[idx - 1]["transition_out"] if idx > 0 else None,
                "caption_mode": e["caption_mode"],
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
        badge_spring = (0.25, 0.58, 0.88, 1.09, 1.15, 1.11, 1.05, 1.02, 1.00)
        badge_cache: dict[tuple, Image.Image] = {}

        def get_badge_img(txt: str, sub: str, col: tuple) -> Image.Image:
            key = (txt, sub, col)
            if key not in badge_cache:
                badge_cache[key] = render_hud_badge(txt, sub, font, col)
            return badge_cache[key]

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
            use_karaoke = (m["caption_mode"] == "karaoke")
            chs = [normalize_chunk(c, use_karaoke, default_accent) for c in m["chunks"]]

            # Build per-frame caption timeline
            ov_list = []
            if chs:
                weights = [max(3, sum(len(t.strip()) for t, _, _ in c["segs"])) for c in chs]
                wsum = sum(weights)
                aud_f = min(nf - 2, round(m["aud_d"] * FPS)) if m["aud_d"] > 0 else nf
                counts = [max(6, round(aud_f * w / wsum)) for w in weights]
                counts[-1] = max(6, counts[-1] + (nf - sum(counts)))
                for ch, cn in zip(chs, counts):
                    segs = ch["segs"]
                    if ch["karaoke"] and len(segs) >= 2:
                        # Distribute chunk frames across active words
                        sw = [max(2, len(t.strip())) for t, _, _ in segs]
                        sw_sum = sum(sw)
                        s_counts = [max(3, round(cn * w / sw_sum)) for w in sw]
                        s_counts[-1] = max(3, s_counts[-1] + (cn - sum(s_counts)))
                        word_states = []
                        for si, scn in enumerate(s_counts):
                            im_peak = render_caption_v5(segs, font, palette, font_size, active_idx=si, active_scale=1.15, default_accent=ch["accent"])
                            im_hold = render_caption_v5(segs, font, palette, font_size, active_idx=si, active_scale=1.10, default_accent=ch["accent"])
                            word_states.append((scn, np.array(im_peak, dtype=np.uint16), np.array(im_hold, dtype=np.uint16)))
                        im_first = render_caption_v5(segs, font, palette, font_size, active_idx=0, active_scale=1.14, default_accent=ch["accent"])
                        ov_list.append(("karaoke", cn, [scale_pop(im_first, sc) for sc in pop_sc], word_states))
                    else:
                        act = 0 if (ch["karaoke"] and len(segs) == 1) else None
                        im = render_caption_v5(segs, font, palette, font_size, active_idx=act, active_scale=1.08, default_accent=ch["accent"])
                        ov_list.append(("classic", cn, [scale_pop(im, sc) for sc in pop_sc], np.array(im, dtype=np.uint16)))

            # Pre-resolve 2D HUD badges for this shot
            shot_badges = []
            for b in m["hud_badges"]:
                pos = b.get("pos", "top_right")
                if isinstance(pos, str):
                    bx, by = BADGE_POS_PRESETS.get(pos, (710, 315))
                else:
                    bx, by = int(pos[0]), int(pos[1])
                shot_badges.append({
                    "text": str(b.get("text", "")),
                    "subtext": str(b.get("subtext", "")),
                    "bx": bx,
                    "by": by,
                    "clamp_safe": isinstance(pos, str),
                    "col": parse_color(b.get("color", "G"), palette),
                    "f0": round(nf * float(b.get("pop_frac", 0.08))),
                    "f1": round(nf * float(b.get("end_frac", 0.98))),
                    "count_from": b.get("count_from"),
                    "count_to": b.get("count_to"),
                    "count_dur_f": max(4, round(nf * float(b.get("count_dur_frac", 0.45)))),
                    "prefix": str(b.get("prefix", "")),
                    "suffix": str(b.get("suffix", "")),
                })

            c_idx, c_rem, c_pos = 0, (ov_list[0][1] if ov_list else nf), 0
            reader = imageio_ffmpeg.read_frames(str(seg_files[idx]))
            next(reader)
            rc, last_b = 0, None

            def emit(rb):
                nonlocal c_idx, c_rem, c_pos, rc, fi
                fr = np.frombuffer(rb, dtype=np.uint8).reshape((H, W, 3)).copy()

                # 1. Optical Crash-Zoom Punch
                for zp in m["zoom_punches"]:
                    rel = rc - zp["frame"]
                    if 0 <= rel < zp["dur_f"]:
                        u = rel / zp["dur_f"]
                        env = (u / 0.25) if u < 0.25 else math.exp(-5.0 * (u - 0.25))
                        sc = 1.0 + (zp["peak_scale"] - 1.0) * env
                        fr = apply_zoom_punch(fr, sc, zp["cx"], zp["cy"])

                # 2. Whip-Pan Directional Motion-Blur Transitions (2 frames in / 2 frames out)
                t_in = m["transition_in"]
                if t_in in ("whip_left", "whip_right", "whip_up", "whip_down") and rc < 2:
                    fr = apply_whip_blur(fr, t_in, 44 if rc == 0 else 22)
                t_out = m["transition_out"]
                if t_out in ("whip_left", "whip_right", "whip_up", "whip_down") and rc >= nf - 2:
                    fr = apply_whip_blur(fr, t_out, 44 if rc == nf - 1 else 22)

                # 3. Outer-Perimeter Anime Speed Lines
                if m["speed_lines"]:
                    sl = sl_frames[(rc // 3) % len(sl_frames)]
                    sa = sl[:, :, 3:4]
                    fr = ((fr.astype(np.uint16) * (255 - sa) + sl[:, :, :3] * sa) // 255).astype(np.uint8)

                # 4. Anime Impact Frames (B&W / Invert / White)
                for im in m["impacts"]:
                    rel = rc - im["frame"]
                    if 0 <= rel < im["dur_f"]:
                        fr = apply_impact_frame(fr, im["mode"], rel, im["dur_f"], im["thresh"])

                # 5. Native 2D Pop-In HUD Counter & Sticker Badges
                for sb in shot_badges:
                    if sb["f0"] <= rc <= sb["f1"]:
                        age = rc - sb["f0"]
                        sc = badge_spring[age] if age < len(badge_spring) else 1.0
                        txt = sb["text"]
                        if sb["count_from"] is not None and sb["count_to"] is not None:
                            u = min(1.0, age / sb["count_dur_f"])
                            ease_u = 1.0 - (1.0 - u) ** 2
                            val = round(float(sb["count_from"]) + (float(sb["count_to"]) - float(sb["count_from"])) * ease_u)
                            txt = f"{sb['prefix']}{val}{sb['suffix']}"
                            if u < 1.0 and age % 4 == 0:
                                sc *= 1.06
                        b_img = get_badge_img(txt, sb["subtext"], sb["col"])
                        if abs(sc - 1.0) > 0.01:
                            nw, nh = max(4, round(b_img.width * sc)), max(4, round(b_img.height * sc))
                            b_arr = np.array(b_img.resize((nw, nh), Image.Resampling.BILINEAR), dtype=np.uint16)
                        else:
                            b_arr = np.array(b_img, dtype=np.uint16)
                        bx_use = sb["bx"]
                        if sb.get("clamp_safe"):
                            half_w = b_arr.shape[1] // 2
                            bx_use = max(122 + half_w, min(898 - half_w, bx_use))
                        fr = composite_rgba_centered(fr, b_arr, bx_use, sb["by"])

                # 6. Active-Word Karaoke / Classic Pop-In Captions (Band-Only uint16)
                if ov_list:
                    kind, _, pops, payload = ov_list[c_idx]
                    if c_pos < len(pops):
                        ov = pops[c_pos]
                    elif kind == "karaoke":
                        acc_f = 0
                        ov = payload[-1][2]
                        for scn, pk_arr, hd_arr in payload:
                            if c_pos < acc_f + scn:
                                ov = pk_arr if (c_pos - acc_f) < 3 else hd_arr
                                break
                            acc_f += scn
                    else:
                        ov = payload
                    sa = ov[:, :, 3:4]
                    band = fr[sub_y0:sub_y0 + SUB_H, :, :].astype(np.uint16)
                    fr[sub_y0:sub_y0 + SUB_H, :, :] = ((band * (255 - sa) + ov[:, :, :3] * sa) // 255).astype(np.uint8)
                    c_pos += 1; c_rem -= 1
                    if c_rem <= 0 and c_idx + 1 < len(ov_list):
                        c_idx += 1; c_rem = ov_list[c_idx][1]; c_pos = 0

                # Final shot clean fade-out
                if idx == len(meta) - 1 and rc >= nf - 45:
                    fr = (fr.astype(np.float32) * max(0.0, (nf - rc) / 45.0)).astype(np.uint8)

                proc.stdin.write(fr.tobytes())
                rc += 1; fi += 1

            try:
                for rf in reader:
                    if rc >= nf:
                        break
                    last_b = rf
                    emit(rf)
                while rc < nf and last_b is not None:
                    emit(last_b)
            finally:
                reader.close()

        proc.stdin.close()
        assert proc.wait() == 0

    manifest_data = {
        "engine": "V5",
        "fps": FPS,
        "width": W,
        "height": H,
        "total_dur_s": round(t_cur, 4),
        "shots": [
            {k: v for k, v in m.items() if k not in ("voice", "chunks", "hud_badges")}
            for m in meta
        ],
    }
    args.manifest.write_text(json.dumps(manifest_data, ensure_ascii=False, indent=2), encoding="utf-8")
    size_mb = args.out.stat().st_size / (1024 * 1024)
    print(f"DONE V5 RENDER: {args.out} | {size_mb:.1f} MB | {fi} frames ({fi/FPS:.2f}s) | shots={len(meta)}")


if __name__ == "__main__":
    main()
