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

## v5.1 · 100-Clip Empirical Pro Engine + Zero-Pop Lighting Settle

Upgraded from empirical telemetry of **103 viral Roblox Story Shorts** (63 Global + 40 Thai, up to 94.06M Global / 11.32M Thai views) + 30-exemplar visual/acting reverse-engineering and **7 Non-Negotiable Quality Laws**:

1. **Zero Floor Z-Fighting:** Baseplate sunk, `>= 0.12–0.16` stud layer separation, staggered 3D `Slate`/`Basalt` debris craters, and automated `--check-flicker` QA.
2. **Dense 360° Backgrounds:** Real Creator Store models, opened real-glass windows revealing 3D exteriors, and zero empty horizon voids.
3. **Cinema Lighting & Post-FX (`+238%` Deep Shadows):** 6 calibrated lighting presets, live `DepthOfFieldEffect` rack-focus, and anti-blowout Bloom tuning (`Threshold >= 1.80`).
4. **Zero Jagged Character Outlines:** Permanently removes `CartoonOutline` (`Highlight`) borders.
5. **High-Art `1024×1024` Anime/PNG Faces:** 8× supersampled transparent PNG expression sheets (`rbxasset://textures/`) + `1024×1024 FixedSize` fallback.
6. **Zero Cut-In Lighting Pop-In (`v5.1`):** `0.70s` pre-shot black-slate lighting settle in `cutscene_director_v5.luau` + exact 1-to-1 non-black run splitting in `render_v5_universal.py` so ShadowMap/GI/Auto-Exposure finish baking before Frame 1.
7. **Play-Mode `QualityLevel.Level21` & Light-Stack Guard (`v5.1`):** Forces `QualityLevel.Level21` in Client and purges stray imported prop lights (`purgeStrayLights`) to prevent Play-mode blowout.

Run `python -m unittest discover -s tests` after installing Python dependencies.

## Companion Skills Ecosystem
Works seamlessly alongside `SyphoDev-yt/roblox-ai-skills` (`roblox-map`, `roblox-vfx`, `roblox-animation`, `roblox-cutscene`, `roblox-3d-model`, `roblox-texture-gen`, `roblox-sfx`), `Intelfy-Co/virality-skills` (`intelfy-vfx`, `roblox-animations`, `roblox-thumbnails`), `laSenu/roblox-in-this-town`, and `Tripo 3D`.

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
