# House Style & Technical Reference: Roblox Story Shorts (V5 Pro Standard)

Engineering standards for visual clarity, framing, rigs, cinema lighting, zero-Z-fight architecture, smooth 60fps capture, and audio across serialized Roblox `9:16` Shorts.

---

## 1. Clean 3D R6 Characters & `1024×1024` Anime Faces (User Laws #4 & #5)

### ZERO Jagged Character Outlines (User Law #4 — Permanent Retirement of `CartoonOutline`)
- **NEVER attach `CartoonOutline` (`Highlight`) borders to characters or props.**
- 0/30 top viral 3D Roblox exemplars use `Highlight` outlines — jagged outline aliasing degrades perceived production quality immediately.
- Separate characters from backgrounds the cinematic way: **shallow `DepthOfFieldEffect` bokeh + rim backlight + real `GlobalShadows`**!
- Run `studio_r6_face_v5.luau` (or `purgeCartoonOutlines()` in `cutscene_director_v5.luau`) on any legacy place to strip all existing `CartoonOutline` `Highlight` instances cleanly.

### High-Art `1024×1024` Anime/Roblox Faces (User Law #5 — 3-Tier Standard)
- **Tier A (Recommended for Production — Redesigned Hand-Drawn/Pillow PNG Faces):**
  - Generate crisp **`1024×1024` transparent PNG** expression sheets at `8×` supersampling via Python Pillow (using `roblox-cutscene/scripts/faces.py` or `roblox-in-this-town/references/characters_and_faces.md`: true Bézier curved upper/lower lashes, layered iris gradients, sculpted anime mouths, blush/tears/sweat, 15–25 expressions + `talk_a/b/c` lip-sync).
  - Copy PNGs into `<Roblox Studio>/content/textures/<cast>/` and display on `FacePlate` (`SurfaceGui`, `PixelsPerStud = 400` or `FixedSize 1024×1024`, `LightInfluence = 0.22`) via `rbxasset://textures/<cast>/<expr>.png` (zero upload friction, zero blur, way higher visual artistry than UI `Frame` shapes!). Pre-stack Decals/ImageLabels and toggle `Visible` instead of swapping `Image` mid-shot to avoid texture streaming pop.
- **Tier B (User-Supplied Expression Grid Sheet):** Cut a user-provided expression sheet with `roblox-cutscene/scripts/cut_sheet.py`.
- **Tier C (Rapid Prototype Fallback — `FacePlate` + `VectorFaceGui`):**
  - Weld massless invisible `FacePlate` (`1.08 × 0.98 × 0.02`) at **`head.CFrame * CFrame.new(0, 0.02, -0.635)`** (`+0.05` studs proud of Head front — 0% Z-fighting!).
  - `SurfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize`, `CanvasSize = Vector2.new(1024, 1024)`, `LightInfluence = 0.22`, `Brightness = 1.0`, `ZIndexBehavior = Enum.ZIndexBehavior.Sibling`.
- **Anime Eye & Expression Craft:** White sclera + colored iris + dark pupil core + curved upper lash arch + **dual white catchlights** + lower lid crease + sculpted brows + soft blush + expressive mouths (smile, open shock with teeth & tongue, determined clenched teeth, quiver).
- **10 Built-In Emotions (`setFaceV5`):** `Neutral`, `Happy`, `Smug`, `Determined`, `Angry`, `Shocked`, `PanicAsym` (`o_O`), `Deadpan`, `SadCry`, `ClosedPeaceful`.
- **Micro-Life:** Squash-stretch blink (`1.0 → 0.06 → 1.08 → 1.0` every `2.8–3.8s`), subtle eye-dart saccades (`±0.025`), lip-sync (`setMouth`), and 6 anime stickers (`SweatDrop`, `AngerVein`, `GloomLines`, `TearStream`, `SparkleStar`, `ShockPop`).
- **Held Prop Weld Rule:** Always destroy old `WeldConstraint` before repositioning a welded prop, then create a fresh `WeldConstraint`.

### Articulated `17-Motor6D` Blocky Creatures
- Build giant beasts from `Part` + `WedgePart` + `AnimationController` + `Animator` + `17 Motor6D` joints; drive via damped `Lerp` around cached `baseC0`. No `Highlight` outlines.

---

## 2. Zero-Z-Fight Architecture & 360° High-Detail Sets (User Laws #1 & #2)

### Strict Non-Overlapping `Y` Elevation Stack (User Law #1)
- **Remove or sink `Workspace.Baseplate`** to `Y = -40` (or destroy it) so it NEVER coplanar-fights any zone floor.
- Also audit inserted Creator Store buildings and delete/sink any built-in flat ground-plane pads that share `Y = 0`!
- Enforce **`>= +0.10–0.14` studs vertical clearance** between every stacked horizontal layer:
  - `Y = 0.00`: Base ground / subfloor top
  - `Y = +0.12`: Cobblestones / hardwood planks / hallway tile top
  - `Y = +0.26`: Raised sidewalks / stage step / rugs top
  - `Y = +0.40 + 0.008 * idx`: Floor crack shards (each sibling shard staggered vertically by `0.008 * idx` so intersecting shards NEVER Z-fight each other!).
- **Ban Neon X-Bar Cracks:** Build impact craters with dark jagged `Slate`/`Basalt` shards + tilted rubble chunks + 1-shot non-emissive dust ring (`spawnRubbleCrater`).

### 360° Background & Set Density (User Law #2)
- Space independent zones `600–800+` studs apart (`Workspace.StreamingEnabled = false`, `FogEnd = 220–320`).
- Seal 100% of every `9:16` camera sightline across **Foreground / Midground / Background**: multi-height European/urban skylines, lush trees/hedges filling every alley seam, `Terrain.Clouds`, exterior night/day trees visible through bedroom windows, and real interior ceiling lights/doors/posters.

---

## 3. Cinema Lighting & Post-FX Presets (User Law #3 — `+238%` Deep Shadows Signal)

- **Single-Source Lighting Lock:** `cutscene_director_v5.luau` (`applyLightingV5`) is the SOLE owner of `Lighting`, `Atmosphere`, `ColorCorrectionEffect`, `BloomEffect`, `DepthOfFieldEffect`, and `SunRaysEffect`. Wrap any `Lighting.Technology` access in `pcall` (Studio `execute_luau` lacks `RobloxScript` capability for `Technology`).
- **Force Quality & Shadows:** `settings().Rendering.QualityLevel = Enum.QualityLevel.Level21`, `Lighting.GlobalShadows = true`, `EnvironmentDiffuseScale = 0.45`, `EnvironmentSpecularScale = 0.65`.
- **Pre-Shot Black-Slate Lighting Settle (User Law #6 — Zero Cut-In Lighting Pop-In):** Whenever cutting to a new zone (`800+` studs) or new lighting preset in batch filming, hold opaque `#000000` `blackFade` for **`0.70s`** while snapping lighting + Frame-0 camera so Roblox's ShadowMap, Voxel GI, Reflection Probes, and Auto-Exposure finish baking 100% BEFORE Frame 1 is revealed. `render_v5_universal.py` splits each settled non-black run 1-to-1 automatically!
- **Play-Mode `Level21` & Light-Stack Guard (User Law #7):** Enforce `settings().Rendering.QualityLevel = Enum.QualityLevel.Level21` in **Client** (not just Edit mode!) and run `purgeStrayLights()` on imported Creator Store models; set `Bloom.Threshold >= 1.80`, `Bloom.Intensity <= 0.12` so clothes and cobblestones never blow out to white.
- **Pill Badge CanvasSize Cap:** Roblox `TextScaled` caps font size at `100px`. Use `CanvasSize = Vector2.new(340, 144)` (`460×150` for wide headers) on 3D `SurfaceGui` pills so badge text fills ~67% height cleanly on phones!
- **6 Calibrated V5 Presets (`applyLightingV5`):**
  - `DaylightCinema` (`ClockTime=15.8`, `Brightness=2.1`, `Cont=0.14`, `Sat=0.10`, `DoF Far=0.38`)
  - `BedroomNight` (`ClockTime=21.5`, `Brightness=0.45`, `Cont=0.22`, warm amber desk lamp vs cool blue window spot, `DoF Far=0.45`)
  - `CrisisStorm` (`ClockTime=17.3`, `Brightness=1.15`, `Cont=0.24`, dense `Atmosphere`, `DoF Far=0.32`)
  - `GoldenSunset` (`ClockTime=17.85`, `Brightness=2.4`, `Cont=0.18`, `Sat=0.18`, `SunRays Int=0.22`, `DoF Far=0.45`)
  - `HorrorLantern` (`ClockTime=0.5`, `Brightness=0.25`, `Cont=0.30`, single shadow-casting tungsten lamp + glossy floor `Reflectance=0.12`, `DoF Far=0.48`)
  - `ComedyBright` (`ClockTime=13.5`, `Brightness=1.85`, `Cont=0.12`, `Sat=0.14`, `DoF Far=0.30`)
- **Rain Orientation:** Always `Enum.ParticleOrientation.VelocityParallel` so rain stays vertical under `Rotate90HD`.

---

## 4. Sleek UI Badges, `90° HD` Capture, Captions & Audio

- **Sleek Translucent Pill Badges:** Permanently retire opaque black 3D slabs. Use `createBadge`/`popBadge`/`updateCounter` (camera-facing `512×192 FixedSize` dark-translucent rounded `SurfaceGui` pills with glowing `UIStroke` and spring scale `0.2→1.15→1.0`) OR native 2D `hud_badges` in `render_v5_universal.py`.
- **`90° Rotated HD` Capture (`Rotate90HD`):** Rotating camera `+90°` around Z with vertical FOV conversion captures `3.3×–3.7×` sharper vertical pixels; restore via FFmpeg `transpose=2` + crop-before-scale. Keep Studio unminimized (`IsIconic == false`) during capture.
- **Active-Word Karaoke Bounce Captions:** `Kanit-ExtraBold 96–108px`, `11–12px` black stroke + blurred drop shadow at `y = 1235–1310px`, active word highlighted in Gold `#FFD43B` (or Crimson/Cyan) with `1.14×` 4-frame pop.
- **Audio Master (`mix_v4_audio.py`):** Clean ElevenLabs `eleven_v4` (`echo: false`), 2–3 verified Creator Store / CC0 SFX takes with `±6%` pitch jitter, `0.18s` Keep-Air, smooth sidechain ducking (`-10 to -12 dB`), `rms ≈ 0.10–0.13`, `peak ≤ 0.88`, **`0` clips**.
