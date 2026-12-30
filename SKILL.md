---
name: roblox-story-shorts
description: >-
  V5.1 ("100-Clip Empirical Pro Engine + Zero-Pop Lighting Settle") end-to-end production skill for
  viral vertical 9:16 (1080x1920 60fps) Roblox Studio animated story Shorts, TikToks, and cinematic
  anime/movie tributes. Grounded in 103-clip empirical telemetry + 30-exemplar visual/acting
  reverse-engineering (up to 94.06M Global / 11.32M Thai views) and 7 non-negotiable Quality Laws:
  zero floor Z-fighting, dense 360° high-detail backgrounds, Cinema Lighting + Post-FX (+238% deep
  shadows + live DoF rack-focus), zero jagged CartoonOutline Highlights, high-art 1024x1024 anime/PNG
  faces, zero cut-in lighting pop-in (0.70s pre-shot black-slate lighting settle + exact run splitting),
  and Play-mode QualityLevel.Level21 + stray prop-light purge. Integrated with companion skills for
  maps (roblox-map), VFX (roblox-vfx, intelfy-vfx), animation (roblox-animation, roblox-animations),
  3D props (roblox-3d-model, tripo-3d), textures (roblox-texture-gen), cutscenes (roblox-cutscene),
  SFX (roblox-sfx), and thumbnails (roblox-thumbnails). Use whenever creating, brainstorming,
  directing, animating, voicing, scoring, fixing, or editing a vertical Roblox story / anime Short.
---

# Roblox Story Shorts — V5.1 ("100-Clip Empirical Pro Engine + Zero-Pop Settle")

Synthesizes **103-clip empirical viral telemetry + 30-exemplar frame-by-frame craft analysis** (up to **94.06M Global / 11.32M Thai views**) + our battle-tested Studio/capture pipeline + **`SyphoDev-yt/roblox-ai-skills`** (`roblox-map`, `roblox-vfx`, `roblox-animation`, `roblox-cutscene`, `roblox-3d-model`, `roblox-texture-gen`, `roblox-sfx`) + **`Intelfy-Co/virality-skills`** (`intelfy-vfx`, `roblox-animations`, `roblox-thumbnails`) + **`laSenu/roblox-in-this-town`** + **`Tripo 3D`** + local **`Blender 5.3` / FFmpeg** into one zero-compromise workflow.

---

## The 7 Mandatory V5.1 Quality Laws (Non-Negotiable — Zero Exceptions!)

Every Roblox Studio build, still check, capture, and render MUST enforce all 7 laws:

1. **ZERO Floor Z-Fighting / Flicker:** Sink/remove `Workspace.Baseplate` to `Y = -40` (or `-88`) and delete any flat ground pads inside inserted Creator Store models. Enforce strict `>= +0.12–0.16` stud vertical clearance: Subfloor `0.00` → Floor/Tile `+0.12` → Sidewalk/Rug/Stage `+0.26` → 3D Slate/Basalt Cracks `+0.40 + 0.008 * idx` (stagger sibling shards, set `Transparency = 1` when off-shot!).
2. **Dense 360° High-Detail Backgrounds & Dressing:** Delegate complex set blockouts & environmental dressing to **`roblox-map`** + **`roblox-building`** + **`roblox-3d-model`** / **`tripo-3d`** + **`roblox-texture-gen`**. Seal 100% of every `9:16` camera sightline with multi-height skylines, layered trees/hedges, `Terrain.Clouds`, opened real-glass windows showing 3D exterior trees, and rich interior props. ZERO empty horizon voids or bare cube walls.
3. **Cinema Lighting & Post-FX (`+238%` Deep Shadows Signal):** Empirical #1 viral differentiator (`14.92%` vs `4.41%` deep shadows, `p=0.0018`; median shot luma `~106–112`). Lock `GlobalShadows = true`, `ColorCorrectionEffect`, `BloomEffect` (`Threshold >= 1.80`, `Intensity <= 0.12` under `Level21` so clothes never clip white!), `SunRaysEffect`, `Atmosphere`, unobstructed practical lights (`CastShadow = false` on lamp shades/fixtures), and live **`DepthOfFieldEffect` rack-focus** (wrap any `Lighting.Technology` access in `pcall`).
4. **ZERO Jagged Character Outlines:** **0/30** top viral 3D Roblox exemplars use `CartoonOutline` (`Highlight`) borders. Permanently **purge all `CartoonOutline` `Highlight` instances** (`purgeCartoonOutlines()`); separate characters with shallow DoF bokeh + rim light + real shadows.
5. **High-Art `1024×1024` Redesigned Anime/Roblox Faces:** Prefer **Tier A — 8× supersampled Python/Pillow transparent `1024×1024` PNG expression sets** (curved Bézier lashes, layered irises, expressive mouths, 15–25 emotions + `talk_a/b/c` lip-sync, via `roblox-cutscene/scripts/faces.py` or `roblox-in-this-town`) loaded onto `FacePlate` `SurfaceGui` via `rbxasset://textures/<cast>/<expr>.png` (zero upload friction, zero blur, way cleaner than blocky UI `Frame` shapes!). Use `studio_r6_face_v5.luau` vector UI only as rapid prototype fallback.
6. **ZERO Cut-In Lighting Pop-In (`0.70s` Pre-Shot Black-Slate Settle):** NEVER cut straight into a new zone (`800+` studs away) or new `ClockTime` lighting preset on Frame 0 — Roblox's ShadowMap, Voxel GI, Reflection Probes, and Auto-Exposure need `~0.4–0.6s` to bake, causing an ugly dark-then-bright flash at shot start! In `cutscene_director_v5.luau` (`isBatchMode`), ALWAYS snap lighting + camera to Frame 0 under an opaque `#000000` `blackFade` slate for **`0.70s`** before revealing the shot, and let `render_v5_universal.py` automatically split each non-black run 1-to-1!
7. **Play-Mode `QualityLevel.Level21` Lock + Stray Prop-Light Purge:** Setting `EditQualityLevel = Level21` in Edit mode does **NOT** carry into Playtest Client (which defaults to `Automatic`/low Voxel lighting!). ALWAYS run `pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)` inside the **Client** script AND call `purgeStrayLights()` on imported Creator Store models (which often hide dozens of stacked `SpotLight`s that cause nuclear white blowout in Play mode!). Also ensure Studio window is **maximized** (`ShowWindow(h, 3)`) and `IsIconic == false` before every capture.

---

## Core Mindset: Zero-Ego Co-Director

1. **Brainstorm before executing.** Push back creatively if a hook is flat, a shot exceeds `2.6s` with static acting, or audio sounds synthetic. Propose 2–3 bold alternatives before building.
2. **Judge every frame on retention, emotion, lighting contrast, and sound-OFF clarity** — never "script ran with 0 errors."
3. **Inspect empirically before filming:** Always run a **Stills Gate** (including **ECU Face Close-Up**, **Low-Angle Floor Z-Fight Check**, and every zone wide) before recording 60fps capture batches.

---

## 7-Phase V5 Production Workflow

### Phase 1: Empirical Viral Concept, Bimodal Runtime & 0–3s Hook
Read [references/v5-100clip-benchmark.md](./references/v5-100clip-benchmark.md) & [references/viral-hooks-and-directing.md](./references/viral-hooks-and-directing.md).
- **Bimodal Runtime Sweet-Spot:** Deliberately build either a **`15–25s` viral loop** (#1 views: `830.9K` med; `1.94M` Global / `619.4K` Thai) OR a **`61–95s` full story arc** (#2 views: `694.6K` med; #1 Like Rate `3.29%` for `In-This-Town`). Avoid meandering `26–58s` middles!
- **2-Beat 0–3s Visual Hook (Sound-OFF Test):** NEVER open with a calm static `3.5s` shot. Pack **`>= 2` visual beats inside `0.0–3.0s`** (2 quick cuts OR 1 shot + `crashZoom`/`zoom_punch`) with a **3-plane depth stack** (foreground edge prop + expressive hero face + background threat/rule).
- **Clean Packaging (103-Clip Law):** Keep titles clean (**`0–1` hashtags**, zero `...`/`!!`/`??` or emoji clutter; `r=-0.469, p=0.003`).
- **Storyboard Approval BEFORE Building:** Table with per-shot time, lens/move, multi-beat acting & face/sticker, lighting/DoF/badge, J-cut/riser/SFX, and karaoke stress word.

### Phase 2: Real Roblox World Building, 360° Sets & Zero-Z-Fight Setup
Read [references/house-style.md](./references/house-style.md).
- **ZERO-SLOP REAL ASSETS:** Dress R6 cast with real Roblox Catalog IDs (`HumanoidDescription` via `catalog_avatar_finder.py`) and build sets from visually verified **Creator Store free models** (strip all scripts/`ClickDetector`/`ProximityPrompt`/`Sound`/`Tool`/`Seat`, anchor every part, delete any flat `Y=0` ground slabs inside buildings).
- **Enforce Laws #1–#5 Immediately:** Run **`scripts/studio_r6_face_v5.luau`** in Edit mode to sink `Baseplate` (`Y=-40`), purge all `CartoonOutline` Highlights, and install `1024×1024 FixedSize` anime faces on all R6 rigs.
- **Retire Ugly UI & Neon Cracks:** Never bolt giant opaque black 3D boxes in midair or flat neon X-bar floor cracks! Use `createBadge()` translucent glowing pills (or 2D `hud_badges`) and `spawnRubbleCrater()` staggered 3D `Slate`/`Basalt` debris + non-emissive dust.
- **Single-Source Lighting Lock:** `cutscene_director_v5.luau` (`applyLightingV5`) is the SOLE owner of `Lighting` and all Post-FX (`DaylightCinema`, `BedroomNight`, `CrisisStorm`, `GoldenSunset`, `HorrorLantern`, `ComedyBright`). Audit for competing scripts; force `QualityLevel = Level21`.

### Phase 3: Living Multi-Beat Acting, `1024px` Faces & Blender 5.3 Option
Read [references/r6-slide-animation.md](./references/r6-slide-animation.md) & `scripts/cutscene_director_v5.luau`.
- **Kill Static Mannequin Poses:** Never hold one rigid pose for `>0.8s`! Use **`tweenPoseR6(char, poseA, poseB, a, curve, dt)`** with 5 physical curves (`snap_overshoot`, `anticipation_hit`, `heavy_settle`, `smooth_drama`, `linear`) layered over **`applyLivingIdle()`** (breathing + micro head-drift) and **`applyTalkGesture()`** (asymmetric forearm gestures + cadence nods).
- **Inward Functional Arm Grip & Honest Pelvis:** Use R6 shoulder socket slides (`arm <= 1.0`, `leg <= 1.5`, `head <= 0.15` studs) and `35%` pelvis follow (`100%` airborne). Use `applyImpactKnockback(..., "stagger" | "slam_squash")` for hits/falls.
- **Expressive `1024px` Faces (`setFaceV5`):** 10 emotions (`Neutral`, `Happy`, `Smug`, `Determined`, `Angry`, `Shocked`, `PanicAsym` `o_O`, `Deadpan`, `SadCry`, `ClosedPeaceful`), automatic squash-stretch blinks, eye-dart saccades, `setMouth()` lip-sync (or `setTalking()` procedural cadence), and 6 animated stickers (`SweatDrop`, `AngerVein`, `GloomLines`, `TearStream`, `SparkleStar`, `ShockPop`).
- **Blender 5.3 Headless Option:** For showcase fights, author FK JSON pose specs (`ARM_IK_FK = 0`), inspect dual-angle grey contact sheets, export `KeyframeSequence` (`sypho-roblox-animation`).

### Phase 4: Pro Camera Grammar, Live DoF & `90° HD` Capture
- **Median shot `1.4–2.4s`**, camera moving **`82–96%`** of runtime, theatre `45°` staging.
- **Pro Camera Primitives (`cutscene_director_v5.luau`):** `crashZoom`, `whipPan`, `dutchTilt` (`8–14°`), `handheldNoise`, `fovPunch`, `frameForegroundOTS`, and live **`focusOnCharacter()` / `setRackFocus()`** (`FarIntensity = 0.35–0.50` on CU/MS; `0.12–0.20` on wides).
- **Lens Contrast:** Wide-lens comedy ECU (`FOV 64–72` + Dutch tilt) vs Telephoto dramatic ECU (`FOV 32–40` + shallow DoF).
- **Reliable `90° HD` Batch Capture:** `Rotate90HD = true`, `AutoBatchStart = 0` wait-for-jump, `BatchDone = false` before `CutsceneJump`, **`IsIconic == false`** (`SW_SHOWNOACTIVATE` — minimized Studio produces blank white/gray frames!). Audit every batch MP4 immediately; restore `CameraType = Fixed` (`FOV = 70`) in Edit mode when done.

### Phase 5: Multi-Voice Acting, Lip-Sync, Real SFX & Pre-Lap Audio Design
Read [references/sound-design-and-vfx.md](./references/sound-design-and-vfx.md).
- **Voice & Lip-Sync:** ElevenLabs `eleven_v4` (`ELEVENLABS_API_KEY` env var — never hardcode!) + `mouth_sync.py` -> `setMouth()`. Zero dead air between lines.
- **Real SFX + Pre-Lap Grammar (`mix_v4_audio.py`):** Verified Creator Store audio (`sypho-roblox-sfx`: `IsLoaded == true` + measured `TimeLength`) or real CC0 WAVs, **2–3 takes per one-shot** + `±6%` pitch jitter, `0.18s` Keep-Air, J-cuts (`0.3–1.2s` early), risers (`1.5–2.0s` before Act turns), breath-hold silence drop (`0.25–0.7s`) slamming into measured `#1` energy peak downbeat, `-10 to -12 dB` voice ducking.

### Phase 6: V5 `uint16` `1080×1920 60fps` Render + Karaoke Captions & Impact FX
1. **Pre-Render Gate:** `python scripts/plan_validator.py --plan render_plan.json --audio-cfg audio_cfg.json` (validates V5 fields, TikTok safe bounds, 0–3s hook beats, bimodal runtime, and clean title rules).
2. **Render V5:** `python scripts/render_v5_universal.py --plan render_plan.json --out voiced_subtitled.mp4 --manifest timeline_manifest.json`
   - Supports **active-word karaoke bounce captions** (`caption_mode: "karaoke"`, `Kanit-ExtraBold 96–108px`, `1.14×` active pop, Gold/Crimson/Cyan highlight, 2-line safe wrap at `y=1235–1310px`), **native 2D pop-in counter/sticker pill badges** (`hud_badges`), **anime impact frames** (`impact_frames` / `impact_mode`: `"bw"`, `"invert"`, `"white"`), **optical `zoom_punch`**, **4-frame directional whip-pan blur** (`transition_out`: `"whip_left"`/`"whip_right"`/`"whip_up"`/`"whip_down"`), and 100% V4 plan backward compatibility!
3. **Audio Master:** `python scripts/mix_v4_audio.py --video voiced_subtitled.mp4 --manifest timeline_manifest.json --audio-cfg audio_cfg.json --out final.mp4`.

### Phase 7: Mandatory Verification (`post_render_qa.py`) & Publishing Package
1. **Automated QA + Z-Fight Flicker Audit + Contact Sheet:**
   `python scripts/post_render_qa.py --video final.mp4 --manifest timeline_manifest.json --sheet-out qa_sheet.jpg --safe-box --check-flicker`
   Verifies every shot brightness (`10 <= mean <= 235`), lower-third floor flicker (`flicker_warns = 0`), `rms ~0.10–0.13`, `peak <= 0.88`, `clips = 0`.
2. **Visual Inspection:** Inspect `qa_sheet.jpg` via `read_file` across ALL shots — verify TikTok Safe Box (`x: 120–900, y: 240–1260`), sharp `1024px` faces, zero `CartoonOutline`, rich shadows/DoF, crisp karaoke captions & 2D badges, and zero horizon leaks.
3. Remind user to **`Ctrl+S`** save `Place1`; deliver **Thailand prime window (`18:30–20:30 GMT+7`), 3 clean hook titles (`0–1` hashtags on YT), pinned comment CTA, and platform tags**.

---

## V5 Script & Reference Directory
- **Scripts (`scripts/`):** `cutscene_director_v5.luau`, `studio_r6_face_v5.luau`, `render_v5_universal.py`, `plan_validator.py`, `post_render_qa.py`, `mix_v4_audio.py`, `mouth_sync.py`, `elevenlabs_batch_tts.py`, `catalog_avatar_finder.py` (V4 scripts preserved for legacy projects).
- **References (`references/`):**
  - [v5-100clip-benchmark.md](./references/v5-100clip-benchmark.md) — 103-clip telemetry, Top-25% vs Bot-25% drivers, Thai vs Global lighting moat, 30-exemplar playbook
  - [viral-hooks-and-directing.md](./references/viral-hooks-and-directing.md) — Bimodal runtime, 0–3s 3-plane hook, lens contrast, pacing & safe box
  - [house-style.md](./references/house-style.md) — 5 Quality Laws, 1024px face spec, Zero-Z-Fight Y-stack, 6 Cinema Lighting presets
  - [r6-slide-animation.md](./references/r6-slide-animation.md) — R6 slide budgets, 35% Honest Pelvis, Blender 5.3 FK workflow
  - [sound-design-and-vfx.md](./references/sound-design-and-vfx.md) — Real SFX sourcing, J-cut/L-cut/risers, beat-drop sync, VFX Rule Zero
  - [chatgpt-coop-and-pitfalls.md](./references/chatgpt-coop-and-pitfalls.md) — Safe scene-polish co-op prompt & solved pitfalls
  - [youtube-shorts-craft.md](./references/youtube-shorts-craft.md) — Shorts packaging & metadata

## Companion Skills & Upstream Credits
- **Maps, Dressing & 3D Props:** `roblox-map` (SyphoDev), `roblox-building`, `roblox-3d-model` (SyphoDev), `roblox-texture-gen` (SyphoDev), `tripo-3d` (Tripo 3D plugin)
- **VFX & Action Effects:** `roblox-vfx` (SyphoDev), `intelfy-vfx` (Intelfy), `roblox-animation-vfx`
- **Character Animation & Cutscenes:** `roblox-animation` (SyphoDev Blender FK), `roblox-animations` (Intelfy), `roblox-cutscene` (SyphoDev DSL/Faces/Fracture), `roblox-camera`, `roblox-characters`
- **Audio, Packaging & Post:** `roblox-sfx` (SyphoDev), `roblox-audio`, `roblox-thumbnails` (Intelfy), `roblox-in-this-town`, `beat-sync-video-editing`, `ffmpeg-skill`
- **Credits:** `SyphoDev-yt/roblox-ai-skills`, `Intelfy-Co/virality-skills`, `laSenu/roblox-in-this-town`, `yuzhang-zhong/roblox-style-video`, and original `roblox-story-shorts` pipeline by **KONG210**.
