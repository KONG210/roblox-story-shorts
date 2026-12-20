# House Style & Technical Reference: Roblox Story Shorts

Engineering standards for visual clarity, framing, rigs, lighting, smooth 60fps capture, and audio across serialized Roblox `9:16` Shorts.

---

## 1. Cel-Style R6 Characters & Blocky Creatures

### Soft Anime Outlines (`Highlight`)
- Attach a `Highlight` named `CartoonOutline` to every hero R6 character and beast rig:
  - `FillTransparency = 1`
  - `OutlineColor = Color3.fromRGB(48, 36, 60)` (soft dark plum/slate ink — never harsh pure black!)
  - `OutlineTransparency = 0.72` (sleek rim definition without jagged low-res aliasing)
  - `DepthMode = Enum.HighlightDepthMode.Occluded`
- **Critical Roblox Limit:** Roblox caps simultaneous active `Highlight` instances at `31`. Keep `Enabled = false` by default and have the runtime director enable `CartoonOutline` **only for the active shot's zone** (`<= 8` highlights per frame).

### Welded 2D Vector Faces (`FacePlate` + `VectorFaceGui`)
- Standard Roblox R6 `Head` meshes protrude forward to `Z = -0.625`; placing a `SurfaceGui` directly on `Head` causes Z-clipping.
- Always weld a massless invisible `FacePlate` (`1.06 x 0.96 x 0.03`) at `head.CFrame * CFrame.new(0, 0.02, -0.615)` with a `FixedSize` `256x256` `SurfaceGui`.
- **Anti-Glow Rule (Critical!):** Always set `VectorFaceGui.LightInfluence = 0.85` and `Brightness = 0.92`. Low `LightInfluence` (`0.15–0.20`) causes faces to self-illuminate and clip to blown-out pure white!
- Animate natural eye blinks every `3.2s` (`EyeL`/`EyeR` height `-> 0.03` for `~0.14s`) and drive expression presets cleanly (`Default`, `TsundereAngry`, `Smirk`, `Shocked`, `BlushShy`, `GentleSmile`, `Touched`, `AwakenGold`).
- **Held Prop Weld Rule:** When repositioning a welded accessory/prop (`HeldUmbrella`, `HeldMilkBox`, sword), always destroy the `WeldConstraint` first, update the prop's `CFrame`, and create a fresh `WeldConstraint` — mutating `CFrame` while welded twists the parent R6 assembly.

### Articulated `17-Motor6D` Blocky Creatures
- Build giant beasts from `Part` + `WedgePart` + `AnimationController` + `Animator` + `17 Motor6D` joints (`Waist`, `Neck`, `Head`, `Jaw`, `EarL/R`, `4x Hip/Knee`, `Tail1/2/3`).
- Drive joints via damped `Lerp` around cached `baseC0` / `Transform` every frame (`idle`, `roar`, `crouchSnarl`, `clawSwipe`, `gallop`, `bow`).

---

## 2. Cinema/Anime Lighting, Scene Depth & Multi-Layer VFX

### Balanced 3-Zone Lighting (Makoto Shinkai Style)
- **Force Maximum Studio Quality:** Set `settings().Rendering.QualityLevel = Enum.QualityLevel.Level21`.
- **Day / Afternoon Interior (`Zone1`):**
  - `ClockTime = 16.25`, `Brightness = 1.25`, `ExposureCompensation = -0.12`, `ShadowSoftness = 0.38`
  - `Ambient = RGB(68, 70, 92)`, `OutdoorAmbient = RGB(76, 80, 106)` (creates warm sun vs. cool shadow contrast)
  - One window key `PointLight` (`Brightness = 0.85, Shadows = true`) + restrained ceiling fills (`0.14–0.22`) — **never stack 6+ bright point lights**, which washes out shadows and blows out skin tones.
- **Rainy Dusk / Night (`Zone2`):**
  - `ClockTime = 17.60`, `Brightness = 1.05`, `ExposureCompensation = -0.10`, `Ambient = RGB(72, 88, 120)`
  - Localized warm streetlamps (`SpotLight 0.95` + `PointLight 0.48`) create wet glistening pools on stone/marble without blinding faces.
  - Set rain `ParticleEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel` so rain streaks always fall straight down in 3D world space even when using `Rotate90HD`.
- **Golden Hour Sunset Finale (`Zone3`):**
  - `ClockTime = 17.80`, `Brightness = 1.35`, `ExposureCompensation = -0.10`, `Ambient = RGB(82, 68, 102)`
  - `Atmosphere` warm peach/violet glow + `SunRays` (`Intensity = 0.09, Spread = 0.60`) + `Bloom` (`Intensity = 0.08, Size = 18, Threshold = 1.65`) + dynamic `DepthOfFieldEffect` (`FarIntensity = 0.08–0.14`, `NearIntensity = 0`).

### 3-Layer Set Architecture & Zone Separation
- Space independent zones `600–800+` studs apart (`FogEnd = 165–280`) and swap `SkyPresets` per zone.
- Enclose every `9:16` camera sightline with 3 layers: **Foreground** (pillars/arches/foliage), **Midground** (stage/props/NPCs), and **Background Horizon** (skyline/walls/trees — never exposed baseplate edges).
- **Diegetic Props (`SurfaceGui`):** For flat tabletop props (`Top` face `SurfaceGui`), rotate `-90°` around Y as needed so text reads right-side-up toward `+Z`, and use explicit `TextSize` + `ZIndex = 5` on vertical scoreboards so text stays razor-sharp.

---

## 3. Smooth Camera, 90° HD Capture & Audio Master

- **Smooth Joint & Camera Damping:** Apply exponential joint `Lerp` (`1 - exp(-11 * dt)`), Cubic InOut camera moves, subtle organic breathing sway (`0.012` studs), and damped shake (`sin(t*16) * 0.55`) — never snap joints or use harsh high-frequency jitter (`sin(t*46)`).
- **90° Rotated HD Capture (`Rotate90HD`):** On a `1920x1080` landscape display, rotating the camera `+90°` around Z with `FieldOfView = deg(2 * atan(tan(rad(fov/2)) * 9/16))` captures **`747x1328`–`800x1422`** real vertical pixels (`3.3×–3.7×` sharper than cropping `414x736`!). Restore upright via FFmpeg `transpose=2`.
- **Studio Window Stability:** Never minimize Roblox Studio (`IsIconic == 1`) or toggle `WindowManagement | FullScreen` during `video_capture` — both can cause Windows DWM/D3D to capture solid white frames. Keep Studio unminimized (e.g. `SW_SHOWNOACTIVATE`) with `Explorer`/`Properties`/`Output` closed instead.
- **Pop-up Subtitles:** Large bold sans-serif (`~72px` on `1080x1920`), zero dark background box, heavy black outline (`stroke = 8`) + drop shadow, lower third (`y ≈ 1365`) clear of platform UI, color-coded `1–3` word rhythmic chunks.
- **Audio Master:** Clean ElevenLabs `eleven_v4` (`echo: false` for natural dialogue), RMS-normalized speakers, smooth speech-envelope BGM ducking (`~260ms` window, `-55%` dip), soft-limited peaks `< -0.5 dB` (`0` clipping).
