# roblox-story-shorts

An open-source AI agent skill & production toolkit for creating **vertical `9:16` animated Roblox story Shorts** (YouTube Shorts & TikTok) directly inside **Roblox Studio**.

Built from real multi-episode production workflows combining Roblox Studio MCP automation, cel-style R6 characters, articulated blocky creatures, readable lighting rules, multi-voice ElevenLabs TTS, pop-up captions, and dynamic BGM/SFX mixing.

---

## Install as an AI Agent Skill

### Option 1: Skills CLI (recommended)
```bash
npx skills add KONG210/roblox-story-shorts
```

### Option 2: Manual install (Antigravity / Claude Code / Codex / OpenCode)
Clone into your global or project skills folder:
```bash
git clone https://github.com/KONG210/roblox-story-shorts.git ~/.agents/skills/roblox-story-shorts
```
Or per-project inside `.agents/skills/roblox-story-shorts/`.

---

## What's Inside

```text
roblox-story-shorts/
├── SKILL.md                                  # Complete 6-phase workflow for AI agents
├── references/
│   ├── house-style.md                        # Lighting floor, CartoonOutline, VectorFaceGui, VFX & audio rules
│   └── youtube-shorts-craft.md               # Viral Shorts framing, pacing, night-lighting & hook learnings
└── scripts/
    ├── studio_r6_face_outline.luau           # Adds per-zone CartoonOutline + welded FacePlate VectorFaceGui
    ├── blocky_beast_rig_template.luau        # Generates 17-Motor6D blocky quadruped rigs + pose library
    ├── cutscene_director_template.luau       # Client cutscene director with [F9] OBS mode & MCP batch hooks
    ├── elevenlabs_batch_tts.py               # Multi-character ElevenLabs batch TTS generator (uses env var)
    ├── render_9x16_subtitles.py              # PTS-synced 9:16 crop/interpolation + Pillow pop-up captions
    └── mix_bgm_sfx.py                        # Multi-act BGM voice-ducking + timed SFX stereo master mixer
```

---

## Quick Usage

### 1. Environment Requirements
- **Roblox Studio** (with Studio MCP enabled if driving builds via an AI agent)
- **Python 3.10+**
  ```bash
  pip install pillow numpy imageio-ffmpeg
  ```
- **ElevenLabs API Key** (for voiceover generation — never hardcode in files):
  ```bash
  export ELEVENLABS_API_KEY="your_key_here"
  # Windows PowerShell:
  $env:ELEVENLABS_API_KEY="your_key_here"
  ```
- **Display Font:** Any bold `.ttf` font supporting your script (for Thai/Latin Shorts, Google Fonts **Kanit-ExtraBold** works great).

### 2. Example Agent Prompt
Once installed, just ask your AI agent:
> *"Use the `roblox-story-shorts` skill to storyboard, build a 3-zone fantasy battle in Roblox Studio, upgrade faces/outlines, capture clean 9:16 shots, and render a final Short with multi-character voices and pop-up subtitles."*

---

## Security Note
- Zero API keys, personal file paths, or copyrighted media assets are included in this repository.
- Scripts read `ELEVENLABS_API_KEY` from environment variables only.

## License
MIT © [KONG210](https://github.com/KONG210)
