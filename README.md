<p align="center">
  <img src="./assets/promo-banner.jpg" alt="Roblox Story Shorts — Open-Source AI Agent Skill" width="100%" />
</p>

<h1 align="center">roblox-story-shorts</h1>

<p align="center">
  <strong>Open-source AI agent skill & production toolkit for vertical <code>1080×1920</code> (<code>9:16</code>, <code>60 fps</code>) animated Roblox story Shorts directly inside Roblox Studio.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Roblox%20Studio-MCP%20Automated-00A2FF?style=for-the-badge&logo=roblox" alt="Roblox Studio MCP" />
  <img src="https://img.shields.io/badge/Output-1080x1920%2060fps-FF4B6E?style=for-the-badge" alt="1080x1920 60fps" />
  <img src="https://img.shields.io/badge/Voice-ElevenLabs%20v4-6C47FF?style=for-the-badge" alt="ElevenLabs v4" />
  <img src="https://img.shields.io/badge/License-MIT-22C55E?style=for-the-badge" alt="MIT License" />
</p>

---

Built from real multi-episode production workflows combining **Roblox Studio MCP** automation, cel-style R6 characters (`VectorFaceGui` + soft `CartoonOutline`), articulated `17-Motor6D` blocky creatures, anime/cinema 3-zone lighting, **`90°`-rotated HD portrait capture**, exponential joint Lerp damping, multi-voice ElevenLabs TTS, **`60 fps` smooth motion rendering**, pop-up captions, and voice-ducked multi-act BGM/SFX mixing.

---

## Real Production Showcase (`1080×1920` · `60 fps` · Rendered Directly from Roblox Studio)

Frames below were captured directly from Roblox Studio (`Level21` + `Rotate90HD`) and rendered through this exact pipeline with localized pop-up captions and 3-zone anime lighting:

<table>
  <tr>
    <td align="center" width="33%">
      <img src="./assets/showcase-classroom.jpg" alt="Zone 1: Anime Classroom Golden Afternoon" width="100%" />
      <br />
      <sub><strong>Act 1 — Classroom Afternoon</strong><br />Warm window key light + soft face shading</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/showcase-rain.jpg" alt="Zone 2: Rainy Courtyard Night" width="100%" />
      <br />
      <sub><strong>Act 3 — Rainy Courtyard</strong><br />Wet cobblestone reflections + world-aligned rain</sub>
    </td>
    <td align="center" width="33%">
      <img src="./assets/showcase-rooftop.jpg" alt="Zone 3: Golden-Hour Rooftop Finale" width="100%" />
      <br />
      <sub><strong>Act 5 — Sunset Rooftop Finale</strong><br />Twilight skyline + glowing sakura + 60fps pop-up subs</sub>
    </td>
  </tr>
</table>

<details>
  <summary><strong>Bonus: Matching Character Promo / Channel GFX Artwork</strong></summary>
  <p align="center">
    <br />
    <img src="./assets/showcase-gfx-duo.jpg" alt="Matching Roblox GFX Character Promo Art" width="420" />
    <br />
    <sub>Matching stylized Roblox GFX profile / channel branding generated alongside the Roblox Studio episode.</sub>
  </p>
</details>

---

## Key Upgrades in v2 (`HD 60fps` Production Pipeline)

- **`Rotate90HD` Portrait Capture (`3.3×–3.7×` Sharper on 1080p Screens):** Rotates the Studio camera `90°` with exact vertical-to-horizontal FOV conversion (`deg(2 * atan(tan(rad(fov/2)) * 9/16))`) to record `747×1328`–`800×1422` real portrait pixels instead of cropping a blurry `414×736` strip, then auto-rotates upright (`transpose=2`) during render.
- **Silky `60 fps` Smooth Motion:** Exponential `Lerp` joint damping (`1 - exp(-11 * dt)`) on every R6 `Motor6D`, Cubic InOut camera gliding with organic handheld breathing sway, plus FFmpeg `60 fps` smooth frame-blended output (`framerate=fps=60`).
- **Makoto Shinkai–Style Anime Lighting:** Fixes blown-out white faces by setting `VectorFaceGui.LightInfluence = 0.85, Brightness = 0.92`, balances interior fills + directional `Shadows = true` key lights, softens `CartoonOutline` (`OutlineTransparency = 0.72`), and forces `RenderQuality = Level21`.
- **Bulletproof MCP Batch Capture & Verification:** Short `5–13s` black-bracketed batches cleanly fit inside Studio's `30s` rolling buffer with automated brightness checks (`0` white frames, `0` black frames, `0` audio clipping).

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
├── assets/                                   # Promo banner & 1080x1920 60fps real showcase stills
├── SKILL.md                                  # Complete 6-phase HD 60fps workflow for AI agents
├── references/
│   ├── house-style.md                        # Anime lighting, soft CartoonOutline, VectorFaceGui, 90° HD & audio rules
│   └── youtube-shorts-craft.md               # Viral Shorts framing, pacing, multi-act retention & lighting craft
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
