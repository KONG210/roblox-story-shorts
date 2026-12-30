"""Universal V4 Audio Master: Multi-act BGM, Auto-Peak Hero Drop, Silence Drop, Keep-Air SFX & Pitch Jitter.

Features:
  - Automatic 0.5s RMS peak detector for hero_song (or explicit peak_src_s) aligned to target_shot + target_frac
  - Breath-hold silence drop right before climax impact frame
  - Smooth sidechain voice ducking (-10 to -12 dB equivalent)
  - Multi-take SFX variant rotation + +-6% pitch jitter (+/-1 semitone)
  - Keep-Air 0.18s SFX conflict resolver (prioritizes high-rank impacts over subtle ticks)
  - Safety limiter keeping peak <= 0.88 and 0 clips
"""

import argparse
import json
import random
import subprocess
import tempfile
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100


def decode_stereo(path: Path, pitch_st: float = 0.0, dur_sec: float | None = None) -> np.ndarray:
    cmd = [FFMPEG, "-hide_banner", "-loglevel", "error"]
    if dur_sec is not None:
        cmd += ["-t", f"{dur_sec:.3f}"]
    cmd += ["-i", str(path)]
    if abs(pitch_st) > 0.05:
        r = 2.0 ** (pitch_st / 12.0)
        cmd += ["-af", f"asetrate={SR}*{r:.5f},atempo={1.0/r:.5f},aresample={SR}"]
    cmd += ["-f", "s16le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return (np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0).reshape((-1, 2))


def find_top_energy_peaks(audio: np.ndarray, bin_s: float = 0.5, top_k: int = 5) -> list[tuple[float, float]]:
    """Measure 0.5s RMS energy bins to locate real chorus drop timestamps (never guess!)."""
    step = max(1, int(bin_s * SR))
    mono = audio.mean(axis=1)
    bins = []
    for i in range(0, len(mono) - step, step):
        rms = float(np.sqrt(np.mean(mono[i:i + step] ** 2)))
        bins.append((i / SR, rms))
    bins.sort(key=lambda x: x[1], reverse=True)
    picked = []
    for t_s, rms in bins:
        if all(abs(t_s - pt) >= 6.0 for pt, _ in picked):
            picked.append((round(t_s, 2), round(rms, 4)))
            if len(picked) >= top_k:
                break
    return picked


def place_looped(buf: np.ndarray, src: np.ndarray, t0: float, t1: float, gain: float, fi_s: float = 0.8, fo_s: float = 1.2) -> None:
    if len(src) == 0:
        return
    i0, i1 = max(0, int(t0 * SR)), min(len(buf), int(t1 * SR))
    n = i1 - i0
    if n <= 0:
        return
    seg = np.tile(src, ((n // len(src)) + 1, 1))[:n].copy()
    fi, fo = min(int(fi_s * SR), n // 2), min(int(fo_s * SR), n // 2)
    if fi > 0:
        seg[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    if fo > 0:
        seg[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    buf[i0:i1] += seg * gain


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
    fi, fo = min(int(0.015 * SR), n // 3), min(int(0.06 * SR), n // 3)
    if fi > 0:
        seg[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    if fo > 0:
        seg[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    buf[i0:i0 + n] += seg * gain


def resolve_keep_air(cues: list[dict], shot_starts: list[float], shot_durs: list[float], min_gap_s: float = 0.18) -> list[dict]:
    """Resolve SFX collisions closer than min_gap_s by keeping higher-rank cues."""
    enriched = []
    for idx, c in enumerate(cues):
        s_idx = int(c["shot"]) - 1
        t_pos = shot_starts[s_idx] + float(c.get("offset_s", 0.0))
        if "frac" in c:
            t_pos = shot_starts[s_idx] + shot_durs[s_idx] * float(c["frac"]) + float(c.get("offset_s", 0.0))
        enriched.append({**c, "_t": max(0.0, t_pos), "_rank": int(c.get("rank", 2)), "_idx": idx})
    enriched.sort(key=lambda x: x["_t"])

    kept: list[dict] = []
    for cur in enriched:
        if kept and (cur["_t"] - kept[-1]["_t"]) < min_gap_s:
            if cur["_rank"] > kept[-1]["_rank"]:
                kept[-1] = cur
        else:
            kept.append(cur)
    return kept


def main() -> None:
    p = argparse.ArgumentParser(description="Universal V4 Audio Master")
    p.add_argument("--video", required=True, type=Path, help="Input voiced+subtitled MP4")
    p.add_argument("--manifest", required=True, type=Path, help="Timeline manifest JSON")
    p.add_argument("--audio-cfg", required=True, type=Path, help="Audio config JSON")
    p.add_argument("--out", required=True, type=Path, help="Final mastered MP4")
    args = p.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    cfg = json.loads(args.audio_cfg.read_text(encoding="utf-8"))
    shots = manifest["shots"]
    shot_starts = [float(s["start_s"]) for s in shots]
    shot_durs = [float(s["dur_s"]) for s in shots]
    total_dur = float(manifest["total_dur_s"])

    voice = decode_stereo(args.video)
    total_n = len(voice)
    v_peak = float(np.max(np.abs(voice)))
    if v_peak > 0.88:
        voice *= (0.86 / v_peak)

    bgm = np.zeros((total_n, 2), dtype=np.float32)
    for i, act in enumerate(cfg.get("bgm_acts", [])):
        s_i = int(act.get("start_shot", 1)) - 1
        t0 = max(0.0, shot_starts[s_i] + float(act.get("lead_s", -0.2)))
        if "end_shot" in act:
            e_i = int(act["end_shot"]) - 1
            t1 = shot_starts[e_i] + shot_durs[e_i] + float(act.get("tail_s", 0.5))
        elif i + 1 < len(cfg.get("bgm_acts", [])):
            n_i = int(cfg["bgm_acts"][i + 1].get("start_shot", 1)) - 1
            t1 = shot_starts[n_i] + 0.6
        else:
            t1 = total_dur + 0.2
        src = decode_stereo(Path(act["path"]))
        rms = float(np.sqrt(np.mean(src ** 2))) + 1e-6
        src = src * (float(act.get("target_rms", 0.14)) / rms)
        place_looped(bgm, src, t0, t1, float(act.get("gain", 0.36)), float(act.get("fade_in_s", 0.6)), float(act.get("fade_out_s", 1.0)))

    hs = cfg.get("hero_song")
    if hs:
        song = decode_stereo(Path(hs["path"]))
        s_rms = float(np.sqrt(np.mean(song ** 2))) + 1e-6
        song = song * (float(hs.get("target_rms", 0.145)) / s_rms)
        peaks = find_top_energy_peaks(song)
        print(f"Hero song top energy peaks (s, rms): {peaks}")
        peak_src = float(hs["peak_src_s"]) if "peak_src_s" in hs else (peaks[0][0] if peaks else 0.0)
        t_shot = int(hs.get("target_shot", len(shots))) - 1
        drop_t = shot_starts[t_shot] + shot_durs[t_shot] * float(hs.get("target_frac", 0.25))
        in_shot = int(hs.get("enter_shot", max(1, t_shot))) - 1
        song_in = max(0.0, shot_starts[in_shot] + float(hs.get("enter_offset_s", -0.8)))
        song_src = max(0.0, peak_src - (drop_t - song_in))
        s0_i, d0_i = int(song_src * SR), int(song_in * SR)
        sn = min(total_n - d0_i, len(song) - s0_i)
        if sn > 0:
            seg = song[s0_i:s0_i + sn].copy() * float(hs.get("gain", 1.0))
            fi = min(int(float(hs.get("fade_in_s", 2.0)) * SR), sn // 2)
            fo = min(int(float(hs.get("fade_out_s", 2.0)) * SR), sn // 2)
            if fi > 0:
                seg[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
            if fo > 0:
                seg[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
            bgm[d0_i:d0_i + sn] += seg

    sd = cfg.get("silence_drop")
    if sd:
        t_shot = int(sd["target_shot"]) - 1
        drop_t = shot_starts[t_shot] + shot_durs[t_shot] * float(sd.get("target_frac", 0.25))
        pre_s = float(sd.get("pre_s", 0.32))
        floor_v = float(sd.get("floor", 0.06))
        si0, si1 = max(0, int((drop_t - pre_s) * SR)), min(total_n, int((drop_t + 0.03) * SR))
        if si1 > si0:
            L = si1 - si0
            bgm[si0:si1] *= np.concatenate([np.linspace(1.0, floor_v, L // 2), np.linspace(floor_v, 1.16, L - L // 2)])[:, None]

    # Smooth sidechain voice ducking
    mv = np.abs(voice).mean(axis=1)
    win = int(0.12 * SR)
    env = np.convolve(mv, np.ones(win, dtype=np.float32) / win, mode="same")
    bgm *= (1.0 - float(cfg.get("duck_depth", 0.46)) * np.clip(env / 0.058, 0.0, 1.0))[:, None]

    # Keep-Air SFX + Multi-Take Rotation + Pitch Jitter
    rng = random.Random(int(cfg.get("seed", 42)))
    sfx = np.zeros((total_n, 2), dtype=np.float32)
    kept_cues = resolve_keep_air(cfg.get("sfx_cues", []), shot_starts, shot_durs, float(cfg.get("keep_air_s", 0.18)))
    last_variant: dict[str, int] = {}
    for cue in kept_cues:
        variants = cue.get("variants") or [cue["path"]]
        key = str(variants)
        idx = rng.randrange(len(variants))
        if len(variants) > 1 and last_variant.get(key) == idx:
            idx = (idx + 1) % len(variants)
        last_variant[key] = idx

        jitter = float(cue.get("jitter_semitones", 0.8))
        pitch_st = float(cue.get("pitch_st", 0.0)) + (rng.uniform(-jitter, jitter) if jitter > 0 else 0.0)
        src = decode_stereo(Path(variants[idx]), pitch_st=pitch_st, dur_sec=cue.get("max_dur_s"))
        s_rms = float(np.sqrt(np.mean(src ** 2))) + 1e-6
        src = src * (float(cue.get("target_rms", 0.22)) / s_rms)
        place_stereo(sfx, src, cue["_t"], float(cue.get("gain", 0.65)))

    mix = voice * float(cfg.get("voice_gain", 0.92)) + bgm * float(cfg.get("bgm_gain", 0.86)) + sfx * float(cfg.get("sfx_gain", 0.62))
    pk = float(np.max(np.abs(mix)))
    if pk > 0.88:
        mix *= (0.86 / pk)
    rms = float(np.sqrt(np.mean(mix ** 2)))
    clips = int(np.sum(np.abs(mix) >= 0.999))

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav_path = Path(td) / "master_v4.wav"
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR)
            wf.writeframes((np.clip(mix, -1.0, 1.0) * 32767.0).astype(np.int16).tobytes())

        subprocess.run([
            FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
            "-i", str(args.video), "-i", str(wav_path),
            "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
            "-c:a", "aac", "-b:a", "256k", "-ar", str(SR),
            "-shortest", "-movflags", "+faststart", str(args.out),
        ], check=True)
    print(f"DONE V4 AUDIO: {args.out} | cues={len(kept_cues)}/{len(cfg.get('sfx_cues', []))} | rms={rms:.4f} | peak={float(np.max(np.abs(mix))):.3f} | clips={clips}")


if __name__ == "__main__":
    main()
