<h1 align="center">Roblox Story Shorts</h1>

<p align="center">An AI agent skill for turning a story outline into a vertical animated short.<br />
Stage and film scenes in Roblox Studio, then use Python and FFmpeg to add voices, captions and music.</p>

<p align="center">
  <img width="31%" src="./assets/showcase-classroom.jpg" alt="A student holds up a paper in front of the classroom board" />
  <img width="31%" src="./assets/showcase-rain.jpg" alt="A student walks alone through the courtyard at night, with Thai subtitles" />
  <img width="31%" src="./assets/showcase-rooftop.jpg" alt="The two students meet on the rooftop at sunset" />
  <br />
  <sub>Three frames from one Thai-language episode · Classroom → Courtyard → Rooftop</sub>
</p>

## v3 · Direct an episode

Start with [three possible openings](references/youtube-shorts-craft.md). Record the dialogue before capture, then [cue a listener reaction and animate the speaker’s mouth](references/direction.md). Use [the example plan](examples/render_plan.json) and [editing guide](references/editing.md) for timed Thai captions and frame sampling. Carry [episode state](templates/episode.json) into the next script and [review audience data](references/review.md) when available.

**Upgrading from v2** — Integer PTS files now require an explicit segment time base or ffprobe on PATH. Captions clear during pauses. Existing shots without acting tracks still use their run callback. Run `python -m unittest discover -s tests` after installing the Python dependencies.

## How it works

1. **Plan the shots.** Give your agent a story outline, dialogue and a target length. Use the [story guide](references/youtube-shorts-craft.md) to break the episode into scenes.
2. **Direct the action in Studio.** Use the Luau templates to pose R6 characters, change expressions and time camera moves. With Studio MCP enabled, your agent can help run the scenes and capture short takes.
3. **Finish the edit.** The Python scripts rotate the footage upright, time captions to the dialogue and lower the music under speech. Export a **1080 × 1920** video at **60 fps** using frame interpolation.

<details>
  <summary>How portrait capture works</summary>

On a landscape display, cropping the center of the viewport discards much of the image. The [cutscene director](scripts/cutscene_director_template.luau) can roll the camera 90° so the long side of the viewport captures the height of the shot. The [render script](scripts/render_9x16_subtitles.py) turns the footage upright. The detail you capture depends on your viewport size.

</details>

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
├── assets/                                   # Episode stills and promotional artwork
├── SKILL.md                                  # Complete 7-phase HD 60fps workflow for AI agents
├── references/
│   ├── house-style.md                        # Anime lighting, soft CartoonOutline, VectorFaceGui, 90° HD & audio rules
│   └── youtube-shorts-craft.md               # Opening choices, payoff and framing
└── scripts/
    ├── studio_r6_face_outline.luau           # Adds per-zone soft CartoonOutline + welded FacePlate VectorFaceGui
    ├── blocky_beast_rig_template.luau        # Generates 17-Motor6D blocky quadruped rigs + pose library
    ├── cutscene_director_template.luau       # Client director with Smooth Lerp, Rotate90HD, [F9] OBS & MCP batch hooks
    ├── elevenlabs_batch_tts.py               # Multi-character ElevenLabs v4 batch TTS generator (uses env var)
    ├── render_9x16_subtitles.py              # PTS-synced 90° HD crop, 60fps smooth interpolation & Pillow pop-up captions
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
- **Display Font:** Any bold `.ttf` font supporting your language (e.g., Windows `Leelawadee UI Bold` or Google Fonts **Kanit-ExtraBold** for Thai/Latin).

### 2. Example Agent Prompt
Once installed, just ask your AI agent:
> *"Use the `roblox-story-shorts` skill to storyboard a 5-act school romance Short, build 3 anime-lit zones in Roblox Studio, upgrade R6 faces/outlines, capture clean 90° HD batches, and render a final 1080×1920 60fps Short with multi-character ElevenLabs voices and pop-up subtitles."*

---

## Security Note
- Zero API keys, personal file paths, or copyrighted media assets are included in this repository.
- Scripts read `ELEVENLABS_API_KEY` from environment variables only.

## License
MIT © [KONG210](https://github.com/KONG210)
