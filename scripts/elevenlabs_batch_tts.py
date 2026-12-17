"""Multi-character ElevenLabs batch TTS generator.

Reads ELEVENLABS_API_KEY from the environment (never hardcode keys).
Expects a JSON config like:
{
  "model_id": "eleven_v4",
  "language_code": "th",
  "voices": {
    "Kim": {"voice_id": "TX3LPaxmHKxFdv7VOQHJ", "stability": 0.44, "similarity_boost": 0.78}
  },
  "shots": [
    {"stem": "01_S01_Hook", "speaker": "Kim", "text": "Your line here"}
  ]
}
"""

import argparse
import json
import os
import sys
import urllib.request
from pathlib import Path


def tts_request(
    api_key: str,
    voice_id: str,
    model_id: str,
    language_code: str,
    text: str,
    stability: float,
    similarity_boost: float,
    prev_t: str | None = None,
    next_t: str | None = None,
) -> bytes:
    payload: dict = {
        "text": text,
        "model_id": model_id,
        "language_code": language_code,
        "voice_settings": {
            "stability": stability,
            "similarity_boost": similarity_boost,
        },
    }
    if prev_t:
        payload["previous_text"] = prev_t
    if next_t:
        payload["next_text"] = next_t

    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}",
        data=json.dumps(payload).encode("utf-8"),
        method="POST",
        headers={
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
            "User-Agent": "curl/8.0",
        },
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        return resp.read()


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate per-shot character voiceovers via ElevenLabs")
    parser.add_argument("--config", required=True, type=Path, help="Path to JSON voices + shots manifest")
    parser.add_argument("--out-dir", required=True, type=Path, help="Directory for output .mp3 files")
    parser.add_argument("--force", action="store_true", help="Overwrite existing clips")
    args = parser.parse_args()

    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        print("ERROR: ELEVENLABS_API_KEY environment variable is not set.", file=sys.stderr)
        sys.exit(1)

    cfg = json.loads(args.config.read_text(encoding="utf-8"))
    model_id = cfg.get("model_id", "eleven_v4")
    lang = cfg.get("language_code", "th")
    voices = cfg["voices"]
    shots = cfg["shots"]

    args.out_dir.mkdir(parents=True, exist_ok=True)
    for idx, shot in enumerate(shots):
        stem = shot["stem"]
        speaker = shot["speaker"]
        text = shot["text"]
        out_path = args.out_dir / f"{stem}.mp3"
        if out_path.exists() and out_path.stat().st_size > 2000 and not args.force:
            print(f"SKIP (exists) {out_path.name}")
            continue

        vcfg = voices[speaker]
        prev_t = shots[idx - 1]["text"] if idx > 0 and shots[idx - 1]["speaker"] == speaker else None
        next_t = shots[idx + 1]["text"] if idx + 1 < len(shots) and shots[idx + 1]["speaker"] == speaker else None
        audio = tts_request(
            api_key=api_key,
            voice_id=vcfg["voice_id"],
            model_id=model_id,
            language_code=lang,
            text=text,
            stability=vcfg.get("stability", 0.45),
            similarity_boost=vcfg.get("similarity_boost", 0.78),
            prev_t=prev_t,
            next_t=next_t,
        )
        out_path.write_bytes(audio)
        print(f"OK {out_path.name} [{speaker}] -> {len(audio)} bytes")


if __name__ == "__main__":
    main()
