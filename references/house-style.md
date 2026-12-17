# House Style & Technical Reference: Roblox Story Shorts

Engineering standards for visual clarity, framing, rigs, lighting, and audio across serialized Roblox `9:16` Shorts.

---

## 1. Cel-Style R6 Characters & Blocky Creatures

### Cartoon Outlines (`Highlight`)
- Attach a `Highlight` named `CartoonOutline` to every R6 character, beast rig, and hero prop:
  - `FillTransparency = 1`
  - `OutlineColor = Color3.fromRGB(14, 14, 20)`
  - `OutlineTransparency = 0.08`
  - `DepthMode = Enum.HighlightDepthMode.Occluded`
- **Critical Roblox Limit:** Roblox caps simultaneous active `Highlight` instances at `31`. Keep `Enabled = false` by default and have the runtime director enable `CartoonOutline` **only for the active shot's zone** (`<= 8` highlights per frame).

### Welded 2D Vector Faces (`FacePlate` + `VectorFaceGui`)
- Standard Roblox R6 `Head` meshes protrude forward to `Z = -0.625`; placing a `SurfaceGui` directly on `Head` causes Z-clipping.
- Always weld a massless invisible `FacePlate` (`1.06 x 0.96 x 0.03`) at `head.CFrame * CFrame.new(0, 0.02, -0.615)` with a `FixedSize` `256x256` `SurfaceGui` (`LightInfluence = 0.2`).
- Animate natural eye blinks every `3.2s` (`EyeL`/`EyeR` height `-> 0.03` for `~0.14s`) and drive expression presets cleanly:
  - `Fearless` (default)
  - `Sinister` (steep inward brows, narrowed eyes, smirk)
  - `Shocked_Oo` (small pupils, high arched brows, O-mouth, `SweatDrop`)
  - `Frightful` (`Shocked_Oo` + `TearL`/`TearR`)
  - `Daring` (asymmetric smirk brow)
  - `AwakenGold` (bright gold eyes `RGB(255, 212, 62)` for power-up reveals)

### Articulated `17-Motor6D` Blocky Creatures
- Build giant beasts from `Part` + `WedgePart` + `AnimationController` + `Animator` + `17 Motor6D` joints:
  - `WaistMotor`, `NeckMotor`, `HeadMotor`, `JawMotor`, `EarLMotor`, `EarRMotor`
  - `HipFL/FR/BL/BR` + `KneeFL/FR/BL/BR`
  - `Tail1Motor`, `Tail2Motor`, `Tail3Motor` (curl upward via `-22°, -20°, -16°` base `C0` pitch for natural wolf/lion tails)
- Drive joints via `motor.Transform = invBaseRot * desiredCF * baseRot` every frame (`idle`, `roar`, `crouchSnarl`, `clawSwipe`, `gallop`, `bow`).

---

## 2. Lighting, Scene Depth & Multi-Layer VFX

### Readable Lighting Every Frame
- **Daylight / Climax:** Use low-angle warm directional sunlight (`ClockTime` around golden hour `17.2–17.85` or crisp morning `9.0–10.5`) to cast long directional shadows against a pale atmospheric sky + `BloomEffect` (`Intensity = 0.24`, `Size = 16`, `Threshold = 1.05`).
- **Night Floor (Never Crush Characters Into Black):**
  - Never set `Ambient` darker than `Color3.fromRGB(110, 125, 165)` or `Brightness < 1.45` in night zones.
  - Place practical light pools (streetlights, torches, rune circles) and warm/cool **rim `PointLight`s** near dark-haired/dark-clothed actors so faces and silhouettes stay 100% crisp against dark distant backgrounds.
  - For night interiors, keep room colors well-lit and communicate nighttime via dark starry window panes and glowing lamps.

### 3-Layer Set Architecture & Zone Separation
- Space independent zones `600–800+` studs apart (`FogEnd = 140–250`) so distant sets stay hidden.
- Enclose every `9:16` camera sightline with 3 layers:
  1. **Foreground:** porch pillars, archways, or foliage edges framing depth.
  2. **Midground:** textured ground, paths, props, crowd NPCs.
  3. **Background Horizon:** city walls, storefronts, trees, cliffs, or pale low-poly mountains—never exposed flat baseplate edges.

### Multi-Layer VFX (No Flat Neon Slabs)
- Layer combat & magic beats using:
  - Expanding `16`-segment shockwave rings (inner core + outer wave),
  - `Beam` / `Trail` curved blade smears & lightning arcs,
  - `ParticleEmitter` sparks, embers, or shadow smoke (prefer particle bursts over half-transparent parts, which flicker in Roblox),
  - Floating stone debris / ground crack parts.

### Diegetic Props & Localized Text Inserts
- Include `2–3` close-up insert shots per episode (`SurfaceGui` ancient scrolls, royal seals, illuminated badges, floating power counters) rotated via `CFrame.lookAt(propPos, camPos)` so `Enum.NormalId.Front` (`-Z`) faces square toward the camera inside `9:16`.

---

## 3. Camera Grammar & Audio Mixing

- **Zero-Occlusion Verification:** Inspect both `alpha = 0.0` and `alpha = 1.0` of every shot to ensure beams, creature limbs, and props never cover speakers or clip during movement.
- **Pop-up Subtitles:** Large bold sans-serif (`~72px` on `1080x1920`), **zero dark background box**, heavy black outline (`stroke = 8`) + drop shadow, positioned in the lower third (`y ≈ 1365`) clear of platform UI, split into `1–3` word rhythmic chunks color-coded by speaker.
- **Audio Master:** RMS-normalize utterances across speakers, apply smooth speech-envelope BGM ducking (`~260ms` moving average, `-55%` dip under speech), place SFX cues on exact visual beats, and soft-limit peaks safely below `-0.5 dB`.
