"""Multi-act voice-ducked BGM + timed SFX stereo mixer."""

import argparse
import json
import subprocess
import tempfile
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100


def decode_stereo(path: Path, start_sec: float = 0.0, dur_sec: float | None = None) -> np.ndarray:
    cmd = [FFMPEG, "-hide_banner", "-loglevel", "error"]
    if start_sec > 0:
        cmd += ["-ss", f"{start_sec:.3f}"]
    if dur_sec is not None:
        cmd += ["-t", f"{dur_sec:.3f}"]
    cmd += ["-i", str(path), "-f", "s16le", "-ac", "2", "-ar", str(SR), "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return (np.frombuffer(raw, dtype=np.int16).astype(np.float32) / 32768.0).reshape((-1, 2))


def normalize_rms(audio: np.ndarray, target_rms: float) -> np.ndarray:
    rms = float(np.sqrt(np.mean(audio ** 2))) if len(audio) else 0.0
    return audio * (target_rms / rms) if rms > 1e-6 else audio


def apply_fade(audio: np.ndarray, fade_in_s: float = 0.02, fade_out_s: float = 0.05) -> np.ndarray:
    out = audio.copy()
    fi = min(int(fade_in_s * SR), len(out) // 3)
    fo = min(int(fade_out_s * SR), len(out) // 3)
    if fi > 0:
        out[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    if fo > 0:
        out[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)[:, None]
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description="Mix voice-ducked BGM acts and timed SFX onto video")
    parser.add_argument("--video", required=True, type=Path, help="Input voiced+subtitled MP4")
    parser.add_argument("--manifest", required=True, type=Path, help="Timeline manifest JSON")
    parser.add_argument("--audio-cfg", required=True, type=Path, help="JSON config with bgm_acts and sfx_cues")
    parser.add_argument("--out", required=True, type=Path, help="Final output MP4")
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    cfg = json.loads(args.audio_cfg.read_text(encoding="utf-8"))
    shot_starts = [s["start_s"] for s in manifest["shots"]]
    total_dur = manifest["total_dur_s"]

    voice_stereo = decode_stereo(args.video)
    total_samples = len(voice_stereo)
    voice_mono = voice_stereo.mean(axis=1)
    v_peak = float(np.max(np.abs(voice_stereo)))
    if v_peak > 0:
        voice_stereo = voice_stereo * (0.86 / v_peak)

    win = int(0.26 * SR)
    voice_env = np.convolve(np.abs(voice_mono), np.ones(win, dtype=np.float32) / win, mode="same")
    duck = np.clip((voice_env - 0.012) / 0.045, 0.0, 1.0)[:, None]

    bgm_bus = np.zeros((total_samples, 2), dtype=np.float32)
    acts = cfg.get("bgm_acts", [])
    for i, act in enumerate(acts):
        s_idx = act.get("start_shot", 1) - 1
        t0 = shot_starts[s_idx]
        t1 = shot_starts[acts[i + 1]["start_shot"] - 1] + 0.9 if i + 1 < len(acts) else total_dur + 0.4
        track = normalize_rms(decode_stereo(Path(act["path"]), start_sec=act.get("offset_s", 0.0), dur_sec=max(0.5, t1 - t0)), act.get("rms", 0.14))
        track = apply_fade(track, fade_in_s=act.get("fade_in_s", 0.6), fade_out_s=act.get("fade_out_s", 1.0))
        pos = max(0, round(t0 * SR))
        n = min(len(track), total_samples - pos)
        if n > 0:
            bgm_bus[pos:pos + n] += track[:n] * act.get("gain", 0.44)
    bgm_bus *= (1.0 - 0.56 * duck)

    sfx_bus = np.zeros((total_samples, 2), dtype=np.float32)
    for cue in cfg.get("sfx_cues", []):
        t_pos = shot_starts[cue["shot"] - 1] + cue.get("offset_s", 0.0)
        pos = max(0, round(t_pos * SR))
        sfx = normalize_rms(decode_stereo(Path(cue["path"]), dur_sec=cue.get("max_dur_s", 2.0)), 0.23)
        sfx = apply_fade(sfx, fade_in_s=0.015, fade_out_s=0.12)
        n = min(len(sfx), total_samples - pos)
        if n > 0:
            sfx_bus[pos:pos + n] += sfx[:n] * cue.get("gain", 0.45)

    master = voice_stereo + bgm_bus + sfx_bus
    peak = float(np.max(np.abs(master)))
    if peak > 0.92:
        master = np.tanh(master * (0.95 / max(peak, 0.95))) * 0.94

    args.out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav_path = Path(td) / "master_mix.wav"
        with wave.open(str(wav_path), "wb") as wf:
            wf.setnchannels(2); wf.setsampwidth(2); wf.setframerate(SR)
            wf.writeframes((np.clip(master, -1.0, 1.0) * 32767.0).astype(np.int16).tobytes())

        subprocess.run([
            FFMPEG, "-hide_banner", "-loglevel", "error", "-y",
            "-i", str(args.video), "-i", str(wav_path),
            "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
            "-c:a", "aac", "-b:a", "256k", "-ar", str(SR),
            "-shortest", "-movflags", "+faststart", str(args.out),
        ], check=True)
    print(f"DONE: {args.out}")


if __name__ == "__main__":
    main()
