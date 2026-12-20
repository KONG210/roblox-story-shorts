"""Check a render plan against the actual recordings before video encoding."""
import argparse
import json
from pathlib import Path

if __package__:
    from .render_9x16_subtitles import caption_ranges, prepare_voice_pcm, timestamps
else:
    from render_9x16_subtitles import caption_ranges, prepare_voice_pcm, timestamps


def validate(plan, voices):
    fps = plan.get("fps", 60)
    if not isinstance(fps, int) or not 1 <= fps <= 120:
        raise ValueError("Invalid fps")
    if plan.get("motion", "auto") not in ("auto", "sample") or not 0 <= plan.get("caption_y", 1365) <= 1710:
        raise ValueError("Invalid motion or caption_y")
    durations = []
    for seg in plan["segments"]:
        if not Path(seg["mp4"]).is_file():
            raise FileNotFoundError(seg["mp4"])
        timestamps(seg)
        durations.extend(seg["shot_durations"])
    if not durations or len(durations) != len(plan["shots"]):
        raise ValueError("Shot count does not match capture plan")
    for shot, duration in zip(plan["shots"], durations):
        stem = shot["stem"]
        pcm = prepare_voice_pcm(voices / (stem + ".mp3"), shot.get("pitch_semitones", 0), shot.get("echo", False))
        seconds = len(pcm) / 44100
        offset, gap = shot.get("audio_offset_s", 0), shot.get("gap_after", 0.14)
        if min(offset, gap) < 0 or not duration > 0:
            raise ValueError(f"{stem}: invalid timing")
        caption_ranges(shot, fps, seconds)
        target = max(18 / fps, shot.get("min_dur", 1.8), offset + seconds + gap)
        if abs(duration - target) > 1 / fps:
            print(f"REVIEW {stem}: capture {duration:.3f}s, edit {target:.3f}s")
    print(f"Checked {len(durations)} shots")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", type=Path)
    parser.add_argument("voices", type=Path)
    args = parser.parse_args()
    validate(json.loads(args.plan.read_text(encoding="utf-8")), args.voices)
