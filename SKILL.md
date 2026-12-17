---
name: roblox-story-shorts
description: >-
  End-to-end production workflow for vertical 9:16 Roblox Studio animated story Shorts
  (anime/fantasy battles, lore reveals, and narrative Shorts) using Roblox Studio MCP,
  cel-style R6 VectorFaceGui + CartoonOutline rigs, articulated Motor6D blocky creatures,
  readable night/golden-hour lighting, OBS [F9] / MCP video capture, multi-voice ElevenLabs TTS,
  and automated FFmpeg/Pillow pop-up subtitles with voice-ducked BGM and SFX.
  Use when the user asks to create, direct, upgrade, capture, voice, or edit a vertical
  Roblox animated story or YouTube Short / TikTok in Roblox Studio.
---

# Roblox Story Shorts Production Skill

Build high-retention `1080x1920` (`9:16`) animated storytelling Shorts directly inside **Roblox Studio** with expressive R6 characters, articulated blocky creatures, readable lighting, clean capture hooks, multi-character voiceovers, and dynamic pop-up captions.

---

## Prerequisites & Safety

- **Roblox Studio** connected via MCP (`Roblox_Studio` tools: `execute_luau`, `screen_capture`, `start_stop_play`, `video_capture`, `get_console_output`, `save_place`).
- **Python 3.10+** with `numpy`, `pillow`, and `imageio-ffmpeg`.
- **Optional TTS/SFX:** Set `ELEVENLABS_API_KEY` in your environment (`never` hardcode API keys into scripts or prompts).
- **Optional Bold Font:** Download a bold display font for your target language (e.g., [Kanit](https://fonts.google.com/specimen/Kanit) for Thai/Latin) and pass `--font /path/to/font.ttf`.

---

## 6-Phase Production Workflow

### Phase 1: Storyboard & Viral Pacing
1. Structure `14–24` shots (`1.5–5.5s` each) around clear narrative beats and distinct characters.
2. **First-frame hook rule:** Shot 1 Frame 0 must immediately open on an expressive face, confrontation, or action—never an empty wide landscape.
3. **Diegetic clarity:** Include `2–3` in-world readable props or floating status badges (`SurfaceGui` / `BillboardGui` scrolls, seals, power halos) so muted viewers immediately grasp stakes.
4. Keep voice scripts punchy and broken into `1–3` word popup caption chunks per shot.

### Phase 2: World Building & Lighting (Avoid Flat or Muddy Scenes)
Read [references/house-style.md](./references/house-style.md) and [references/youtube-shorts-craft.md](./references/youtube-shorts-craft.md) before writing world Luau:
1. **Separate zones cleanly:** Space distinct story locations `600–800+` studs apart (`FogEnd = 140–250`) so distant zones never photobomb the horizon.
2. **Enclose every `9:16` sightline in 3 layers:** Foreground arch/pillars (`Foreground`) -> action stage (`Midground`) -> walls, trees, buildings, or low-poly distant mountains (`Background`). Never leave exposed flat baseplate edges.
3. **Lighting rules:**
   - **Day / Climax:** Low warm directional sun (`ClockTime` golden hour) for long shadows + pale sky + `BloomEffect`.
   - **Night / Dark scenes (`Night Floor`):** Keep `Ambient >= Color3.fromRGB(110, 125, 165)` and `Brightness >= 1.45` with cool rim/street/torch `PointLight`s around characters so dark hair and outfits stay 100% readable while only far backgrounds darken.

### Phase 3: R6 Cel Characters, Articulated Beasts & Multi-Layer VFX
1. Run [scripts/studio_r6_face_outline.luau](./scripts/studio_r6_face_outline.luau) to attach:
   - `CartoonOutline` (`Highlight`, `FillTransparency = 1`, `Enabled = false` by default so the director enables `<= 8` outlines per active zone and stays under Roblox's 31-`Highlight` engine limit).
   - `FacePlate` (`1.06 x 0.96 x 0.03` welded at `head.CFrame * CFrame.new(0, 0.02, -0.615)`) + `VectorFaceGui` (`256x256` crisp animated eyes, brows, blush, sweat/tears, automatic `3.2s` blinks, and expression presets).
2. Use [scripts/blocky_beast_rig_template.luau](./scripts/blocky_beast_rig_template.luau) to generate `17-Motor6D` blocky quadrupeds (`Waist`, `Neck`, `Head`, `Jaw`, `EarL/R`, `4x Hip/Knee`, `Tail1/2/3`) driven by `Transform` poses (`idle`, `roar`, `crouchSnarl`, `clawSwipe`, `gallop`, `bow`).
3. **Multi-layer VFX:** Combine expanding shockwave rings (`16+` segments), `Beam`/`Trail` sword slashes or lightning arcs, `ParticleEmitter` sparks/smoke, and floating debris—never a single flat neon slab.

### Phase 4: Camera Direction, OC/Collision QC & Studio Capture
1. Install [scripts/cutscene_director_template.luau](./scripts/cutscene_director_template.luau) into `StarterPlayerScripts`.
2. **Occlusion check:** Verify both `alpha = 0.0` and `alpha = 1.0` of every shot (`screen_capture` or playtest frames) to confirm zero beams, pillars, foliage, or creature limbs block characters, and charge paths never clip geometry.
3. **Motion grammar:** Keep nearly every shot moving (`Push-in`, `Snap-zoom`, `Dutch tilt`, or elevated `15–25°` player-camera two-shots).
4. **Two capture modes built into the director:**
   - **Manual 60fps OBS / `Win+G` (`[F9]`):** Press `Play (F5)` -> press `[F9]` -> hides HUD & `9:16` guide (`[V]`), runs `3-2-1` countdown, flashes a 2-frame top-left sync square, plays all shots cleanly, holds 1s black end-slate.
   - **Automated MCP `video_capture` Batch Mode:** Set `Lighting` attributes `CutsceneBatchEnd` & `CutsceneJump` in groups of `3–4` shots (`11–18s` per batch, safely inside the `30s` rolling buffer), yielding `0.55s` black lead-in and solid black tail for exact `pts.json` slicing.

### Phase 5: Multi-Character Voiceover & `9:16` Subtitle Render
1. Generate normalized per-shot character audio using [scripts/elevenlabs_batch_tts.py](./scripts/elevenlabs_batch_tts.py) (`ELEVENLABS_API_KEY` env var required). Give beasts subtle chest-pitch depth (`-1.2` semitones + faint hall echo) in post-processing.
2. Sync shot durations in the Cutscene Director to match `audio_duration + 0.14s` pause before final capture.
3. Run [scripts/render_9x16_subtitles.py](./scripts/render_9x16_subtitles.py) to center-crop captures to `1080x1920`, smoothly interpolate `10fps` captures (`minterpolate`) while keeping native `30fps` captures sharp, flash 2-frame impacts on hit beats, and composite `1–3` word stroke-outlined pop-up captions.

### Phase 6: 3-Act BGM Ducking, SFX & Final Verification
1. Mix voiceover + voice-ducked multi-act BGM + timed SFX cues with [scripts/mix_bgm_sfx.py](./scripts/mix_bgm_sfx.py).
2. Always probe streams (`1080x1920`, `30fps`, stereo AAC) and watch rendered slices end-to-end before publishing.
