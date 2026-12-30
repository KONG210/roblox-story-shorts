"""Pre-render QA Gate (V5): validate render_plan.json & audio_cfg.json against V5 schemas & 103-clip benchmarks."""

import argparse
import json
import re
import statistics
from pathlib import Path

VALID_IMPACT_MODES = {"white", "bw", "invert"}
VALID_TRANSITIONS = {"whip_left", "whip_right", "whip_up", "whip_down", None}
VALID_CAPTION_MODES = {"karaoke", "classic"}
VALID_BADGE_POS = {"top_left", "top_center", "top_right", "mid_top"}


def extract_chunk_text(chunk) -> str:
    if isinstance(chunk, dict):
        segs = chunk.get("segs") or chunk.get("words") or []
        return "".join((s["text"] if isinstance(s, dict) else s[0]) for s in segs).strip()
    return "".join(t for t, _ in chunk).strip()


def validate_plan(plan_path: Path, audio_cfg_path: Path | None = None) -> tuple[list[str], list[str]]:
    errors: list[str] = []
    warnings: list[str] = []

    if not plan_path.exists():
        return [f"Missing plan file: {plan_path}"], []

    plan = json.loads(plan_path.read_text(encoding="utf-8"))
    shots = plan.get("shots", [])
    if not shots:
        errors.append("Plan has 0 shots.")
        return errors, warnings

    # 1. Check font, caption_mode & segments/captures
    font_path = plan.get("font")
    if font_path and not Path(font_path).exists():
        errors.append(f"Missing font file: {font_path}")

    cap_mode = str(plan.get("caption_mode", "karaoke")).lower()
    if cap_mode not in VALID_CAPTION_MODES:
        errors.append(f"Invalid plan caption_mode '{cap_mode}' (expected one of {sorted(VALID_CAPTION_MODES)})")

    for seg in plan.get("segments", []):
        mp4 = Path(seg["mp4"])
        if not mp4.exists():
            errors.append(f"Missing capture MP4: {mp4}")
        if seg.get("pts_json") and not Path(seg["pts_json"]).exists():
            errors.append(f"Missing PTS JSON: {seg['pts_json']}")
        if not seg.get("shot_durations") and not seg.get("windows"):
            errors.append(f"Segment {mp4.name} missing shot_durations or windows")

    # 2. Check optional Title metadata against 103-clip empirical rules (r=-0.469, p=0.003)
    title = plan.get("title")
    if isinstance(title, str) and title.strip():
        hashtags = len(re.findall(r"#\w+", title))
        if hashtags > 1:
            warnings.append(f"Title has {hashtags} hashtags (103-clip Top-25% uses 0-1 hashtags; r=-0.469, p=0.003)")
        if re.search(r"(\.\.\.|!!|\?\?)", title):
            warnings.append("Title uses clickbait punctuation (... / !! / ??) — 103-clip data shows -89.8% view lift (p=0.0004)")

    # 3. Check shot durations, captions, voice files & V5 fields
    durs = []
    v_dir = Path(plan["voice_dir"]) if plan.get("voice_dir") else None
    for idx, sh in enumerate(shots):
        stem = sh.get("stem", f"shot_{idx}")
        md = float(sh.get("min_dur", 1.5))
        durs.append(md)
        if md > 5.0 and idx < len(shots) - 1:
            warnings.append(f"{stem}: min_dur={md:.2f}s > 5.0s (risk of drop-off; consider splitting shot)")

        if "mp4" in sh and not Path(sh["mp4"]).exists():
            errors.append(f"{stem}: missing explicit shot mp4 {sh['mp4']}")

        vpath = sh.get("voice_path")
        if vpath:
            if not Path(vpath).exists():
                errors.append(f"{stem}: missing voice_path {vpath}")
        elif v_dir and sh.get("has_voice", True):
            mp3 = v_dir / f"{stem}.mp3"
            wav = v_dir / f"{stem}.wav"
            if not mp3.exists() and not wav.exists():
                errors.append(f"{stem}: missing voice file in {v_dir}")

        # V5 transition & impact validation
        t_out = sh.get("transition_out")
        if t_out not in VALID_TRANSITIONS:
            errors.append(f"{stem}: invalid transition_out '{t_out}'")

        if "impact_mode" in sh and str(sh["impact_mode"]).lower() not in VALID_IMPACT_MODES:
            errors.append(f"{stem}: invalid impact_mode '{sh['impact_mode']}'")

        for im_i, im in enumerate(sh.get("impact_frames", [])):
            im_mode = str(im.get("mode", "bw")).lower()
            if im_mode not in VALID_IMPACT_MODES:
                errors.append(f"{stem} impact_frames[{im_i}]: invalid mode '{im_mode}'")
            frac = float(im.get("frac", 0.5))
            if not (0.0 <= frac <= 1.0):
                errors.append(f"{stem} impact_frames[{im_i}]: frac={frac} out of [0, 1]")

        # V5 zoom_punch validation
        zp_raw = sh.get("zoom_punch")
        if zp_raw is not None:
            zps = zp_raw if isinstance(zp_raw, list) else [zp_raw]
            for z_i, zp in enumerate(zps):
                if not isinstance(zp, dict):
                    errors.append(f"{stem} zoom_punch[{z_i}] must be an object")
                elif float(zp.get("peak_scale", 1.14)) < 1.0 or float(zp.get("peak_scale", 1.14)) > 1.6:
                    warnings.append(f"{stem} zoom_punch[{z_i}]: peak_scale={zp.get('peak_scale')} outside 1.0-1.6 range")

        # V5 hud_badges TikTok Safe-Box validation
        for b_i, b in enumerate(sh.get("hud_badges", [])):
            pos = b.get("pos", "top_right")
            if isinstance(pos, str):
                if pos not in VALID_BADGE_POS:
                    errors.append(f"{stem} hud_badges[{b_i}]: unknown pos preset '{pos}'")
            elif isinstance(pos, list) and len(pos) == 2:
                bx, by = int(pos[0]), int(pos[1])
                if bx > 860 or bx < 120 or by < 220 or by > 1220:
                    warnings.append(f"{stem} hud_badges[{b_i}]: pos=({bx},{by}) approaches TikTok UI unsafe zone")
            else:
                errors.append(f"{stem} hud_badges[{b_i}]: pos must be preset string or [x, y]")

        chunks = sh.get("chunks", [])
        for c_i, ch in enumerate(chunks):
            txt = extract_chunk_text(ch)
            if len(txt) > 34:
                warnings.append(f"{stem} chunk {c_i}: '{txt}' is {len(txt)} chars (keep <=28-34 chars for mobile readability)")

    # 4. 103-Clip Empirical Pacing Guardrails
    if durs:
        med = statistics.median(durs)
        if med > 2.8:
            warnings.append(f"Median shot min_dur = {med:.2f}s (V5 103-clip viral target: 1.4-2.4s)")
        s0 = shots[0]
        has_hook_punch = bool(s0.get("zoom_punch") or s0.get("impact_frames") or s0.get("flash_frac") is not None)
        if durs[0] > 2.6 and not has_hook_punch:
            warnings.append(f"0-3s Hook Warning: Shot 1 min_dur={durs[0]:.2f}s > 2.6s with no zoom_punch/impact beat (target >=2 beats in 0-3s)")
        est_total = sum(durs)
        if 27.0 <= est_total <= 57.0 and not plan.get("allow_mid_runtime", False):
            warnings.append(f"Estimated runtime {est_total:.1f}s sits in 26-58s dip (103-clip bimodal sweet spots: 15-25s loop or 61-95s story arc)")

    sub_y0 = int(plan.get("sub_y0", 1235))
    if sub_y0 > 1320 or sub_y0 < 980:
        warnings.append(f"sub_y0={sub_y0} may overlap TikTok bottom UI (>1320) or center faces (<980)")

    # 5. Check SFX Keep-Air spacing & files if audio_cfg provided
    if audio_cfg_path and audio_cfg_path.exists():
        acfg = json.loads(audio_cfg_path.read_text(encoding="utf-8"))
        for b_i, act in enumerate(acfg.get("bgm_acts", [])):
            if not Path(act["path"]).exists():
                errors.append(f"BGM act {b_i} missing file: {act['path']}")
        if acfg.get("hero_song") and not Path(acfg["hero_song"]["path"]).exists():
            errors.append(f"Hero song missing: {acfg['hero_song']['path']}")
        for s_i, cue in enumerate(acfg.get("sfx_cues", [])):
            paths = cue.get("variants") or ([cue["path"]] if cue.get("path") else [])
            for p_item in paths:
                if not Path(p_item).exists():
                    errors.append(f"SFX cue {s_i} missing file: {p_item}")

    return errors, warnings


def main() -> None:
    p = argparse.ArgumentParser(description="Pre-render V5 QA validation for render_plan.json")
    p.add_argument("--plan", required=True, type=Path)
    p.add_argument("--audio-cfg", type=Path, default=None)
    args = p.parse_args()

    errs, warns = validate_plan(args.plan, args.audio_cfg)
    for w in warns:
        print(f"WARN: {w}")
    for e in errs:
        print(f"FAIL: {e}")

    if errs:
        print(f"\nPRE-RENDER VALIDATION FAILED ({len(errs)} errors, {len(warns)} warnings)")
        raise SystemExit(1)
    print(f"\nPRE-RENDER VALIDATION PASSED (0 errors, {len(warns)} warnings)")


if __name__ == "__main__":
    main()
