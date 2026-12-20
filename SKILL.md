---
name: roblox-story-shorts
description: >-
  End-to-end production workflow for vertical 9:16 (1080x1920 60fps) Roblox Studio animated
  story Shorts (anime romance, school drama, fantasy battles, lore reveals, and narrative Shorts)
  using Roblox Studio MCP, cel-style R6 VectorFaceGui + soft CartoonOutline rigs, articulated
  Motor6D blocky creatures, cinema/anime lighting, 90-degree rotated HD portrait capture,
  smooth joint Lerp damping, OBS [F9] / MCP video capture, multi-voice ElevenLabs TTS,
  and automated 60fps FFmpeg/Pillow pop-up subtitles with voice-ducked BGM and SFX.
  Use when the user asks to create, direct, upgrade, capture, voice, or edit a vertical
  Roblox animated story or YouTube Short / TikTok in Roblox Studio.
---

# Roblox Story Shorts Production Skill

Build high-retention `1080x1920` (`9:16`, `60 fps`) animated storytelling Shorts directly inside **Roblox Studio** with expressive R6 characters, articulated blocky creatures, cinema/anime lighting, smooth damped camera & joint motion, `90°`-rotated HD capture on single 1080p monitors, multi-character voiceovers, and dynamic pop-up captions.

---

## Prerequisites & Safety

- **Roblox Studio** connected via MCP (`Roblox_Studio` tools: `execute_luau`, `screen_capture`, `start_stop_play`, `video_capture`, `get_console_output`, `save_place`).
- **Python 3.10+** with `numpy`, `pillow`, and `imageio-ffmpeg`.
- **Optional TTS/SFX:** Set `ELEVENLABS_API_KEY` in your environment (`never` hardcode API keys into scripts or prompts). On the ElevenLabs Free tier, use **Premade Voices** with `model_id = "eleven_v4"` (Community Library voices return `402 paid_plan_required`).
- **Optional Bold Font:** Use a bold display font for your target language (e.g., Windows `Leelawadee UI Bold` / `LeelaUIb.ttf` or [Kanit](https://fonts.google.com/specimen/Kanit) for Thai/Latin) and pass `--font /path/to/font.ttf`.

---

## v3 production workflow

For a partial task, run only the relevant steps. Writing, analytics and planning need no Studio session. Keep project records outside the installed skill.

### Phase 1 — Story and continuity
Read the latest episode record before writing a sequel. Follow [story direction](references/youtube-shorts-craft.md) to compare three distinct openings, select one, and map each beat to a visible change. Respect a supplied opening or locked script. Choose runtime from the story and user brief. Record the ending as standalone or serial. Copy [the episode template](templates/episode.json) into the project and replace the sample data.

### Phase 2 — Voice and timing lock
Use supplied voice clips or generate per-shot MP3s with [batch TTS](scripts/elevenlabs_batch_tts.py) when requested. Check names, Thai tone and pauses by listening. Measure the finished line, including any preprocessing. Set the director duration to the maximum of the minimum shot length (default 1.8 s), 18 frames, and voice delay + audio length + trailing beat (default 0.14 s). Use the same order and durations in the capture plan. For silent beats use a silent MP3 of the intended length and empty chunks. Prepare mouth tracks now using [performance notes](references/direction.md).

### Phase 3: World Building & Anime Lighting (Zero Overexposure / Zero Mud)
Read [references/house-style.md](./references/house-style.md) and [references/youtube-shorts-craft.md](./references/youtube-shorts-craft.md) before writing world Luau:
1. **Separate zones cleanly:** Space distinct story locations `600–800+` studs apart (`FogEnd = 165–280`) and swap `SkyPresets` per zone so distant zones never photobomb the horizon.
2. **Enclose every `9:16` sightline in 3 layers:** Foreground arch/pillars (`Foreground`) -> action stage (`Midground`) -> walls, trees, buildings, or low-poly distant skyline (`Background`). Never leave exposed flat baseplate edges.
3. **Max Studio Quality:** Force `settings().Rendering.QualityLevel = Enum.QualityLevel.Level21` for crisp shadows and anti-aliasing.
4. **Lighting rules (No Blown-Out White Faces!):**
   - **Avoid Light Stacking:** Keep interior ceiling fill `PointLight`s low (`0.14–0.35`) paired with one directional key/window light (`Brightness = 0.85, Shadows = true`).
   - **Balanced Shadows:** Use `Ambient` / `OutdoorAmbient` in `RGB(58–86)` with `ExposureCompensation = -0.10` to `-0.15` and `Bloom.Threshold = 1.65` (`Intensity = 0.08`) so skin tones never clip to pure white while dark outfits remain 100% readable.
   - **Night / Rainy scenes:** Add localized warm street/lamp pools (`0.45–0.95`) and set rain `ParticleEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel` so streaks always fall vertically in 3D world space (even in `Rotate90HD` mode).

### Character setup — R6 Cel Characters, Articulated Beasts & Multi-Layer VFX
1. Run [scripts/studio_r6_face_outline.luau](./scripts/studio_r6_face_outline.luau) to attach:
   - `CartoonOutline` (`Highlight`, `FillTransparency = 1`, soft anime rim `OutlineColor = Color3.fromRGB(48, 36, 60)`, `OutlineTransparency = 0.72`, `Enabled = false` by default so the director enables `<= 8` outlines per active zone and stays under Roblox's 31-`Highlight` engine limit).
   - `FacePlate` (`1.06 x 0.96 x 0.03` welded at `head.CFrame * CFrame.new(0, 0.02, -0.615)`) + `VectorFaceGui` (`256x256` crisp animated eyes, brows, blush, sweat/tears, automatic `3.2s` blinks). **Critical:** Set `VectorFaceGui.LightInfluence = 0.85, Brightness = 0.92` so faces receive natural scene shading instead of glowing pure white!
2. **Weld Safety:** Always destroy an existing `WeldConstraint` before changing a held prop's `CFrame`, then create a fresh `WeldConstraint`, so you never twist the parent R6 rig.
3. Use [scripts/blocky_beast_rig_template.luau](./scripts/blocky_beast_rig_template.luau) for `17-Motor6D` blocky quadrupeds driven by `Transform` poses (`idle`, `roar`, `crouchSnarl`, `clawSwipe`, `gallop`, `bow`).
4. **Multi-layer VFX:** Combine expanding shockwave rings (`16+` segments), `Beam`/`Trail` slashes, `ParticleEmitter` sparks/rain/hearts, and `DepthOfFieldEffect` (`FarIntensity = 0.08–0.16`, `NearIntensity = 0`).

### Phase 4 — Direct and preview
Plan lens position, screen direction and listener cues with [the shot guide](references/direction.md). Preview the opening, the strongest reaction and the final reveal at phone size, muted and with sound. Check camera clearance along the path, eyelines, facial legibility, subtitle space and prop continuity. Fix and repeat failed beats before final recording.

### Capture — Smooth Camera Direction, 90° HD Capture & QC
1. Install [scripts/cutscene_director_template.luau](./scripts/cutscene_director_template.luau) into `StarterPlayerScripts`.
2. **Silky Smooth Motion:**
   - Drive R6 joints via **exponential Lerp damping** (`alpha = 1 - exp(-11 * dt)`) instead of snapping poses instantly.
   - Use **Cubic InOut** camera easing + subtle organic handheld breathing sway (`0.012` studs) + damped impact sway instead of harsh high-frequency jitter.
3. **90° Rotated HD Portrait Capture (`Rotate90HD` — 3.3×–3.7× Sharper on 1080p Monitors!):**
   - On a landscape `1920x1080` screen, cropping center `9:16` only yields `~414x736`.
   - Set `Lighting:SetAttribute("Rotate90HD", true)` during capture: the director rotates `cam.CFrame * CFrame.Angles(0, 0, math.rad(90))` and converts vertical FOV via `deg(2 * atan(tan(rad(fov/2)) * 9/16))`, filling **`747x1328`–`800x1422` real pixels**! Setting `"rotate90": true` in `render_plan.json` applies `transpose=2` automatically during render.
4. **Reliable MCP `video_capture` Protocol:**
   - Close dockable panels (`Explorer`, `Properties`, `Output`) for maximum viewport size, **never** enable `WindowManagement | FullScreen` (can break D3D composition), and **never minimize Studio** (`IsIconic == 1` pauses Windows 3D rendering and records solid white frames!).
   - Keep each batch between **`5–13 seconds`** (`1–3` shots) so black lead-in + batch never exceeds the `30s` rolling buffer.
   - Reset `BatchDone = false` *before* setting `CutsceneJump`, wait `0.8s` before polling `BatchDone == true`, and check every batch MP4 immediately for zero white frames and exact span match.
   - Restore Studio panels (`Explorer`, `Properties`, `Output`) after capture finishes.

### Phase 5 — Edit and subtitle
Run [preflight and render](references/editing.md). Match the capture rotation and supply time-coded phrases where available. Check Thai vowel and tone marks, pauses, UI overlap and face occlusion. Compare sample mode against interpolation on fast gestures. Use the cleaner version.

### Phase 6: 3-Act BGM Ducking, SFX & Mandatory Visual Verification
1. Mix voiceover + voice-ducked multi-act BGM + timed SFX cues with [scripts/mix_bgm_sfx.py](./scripts/mix_bgm_sfx.py).
2. **Always verify before delivering:**
   - Probe streams (`1080x1920`, requested frame rate, stereo AAC, `clips == 0`).
   - Run an automated brightness scan across **every shot** in the final MP4 confirming zero solid white (`mean > 245, std < 15`) and zero solid black (`mean < 8`) frames.
   - Extract and visually inspect `6–8` frames across all acts to verify lighting, text readability, and framing end-to-end.

### Phase 7 — Handoff and learning
Save the updated episode record with what each character actually knows, unresolved questions and the next opening state. Distinguish completed checks from skipped ones. When the creator supplies results, use [the review guide](references/review.md) and propose one controlled change for the next episode. Never fabricate analytics.
