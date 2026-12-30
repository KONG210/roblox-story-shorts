# V5 103-Clip Viral Roblox Story Shorts — Empirical Benchmark & Visual Playbook

> **Dataset**: **103 verified pure Roblox Story Shorts** (`63` Global EN + `40` Thai across **71 distinct creators**, validated on a **298-clip robustness pool**), spanning **4.4K – 94.06M views** (Global max `94.06M`, Thai max `11.32M`). Quantitative metadata + static cover/progression frame telemetry (`i.ytimg.com`) paired with deep frame-by-frame reverse-engineering of the **Top 30 stratified exemplars** (120 story-progression frames + 10 zoomed masterworks) and a full-motion baseline gap audit of V4 (`EP01_VisualDraft_V2_9x16_60fps.mp4`).

---

## 1. The 5 Mandatory User V5 Quality Laws (Non-Negotiable Engineering Floor)

Every V5 production, Studio build, and render MUST pass all 5 laws before shipping:

| Law | Rule | Empirical Backing (103-Clip + 30-Exemplar Audit) | Concrete Implementation |
|---|---|---|---|
| **1** | **ZERO Floor Z-Fighting / Flicker** | 0/30 viral exemplars show coplanar shimmer. | Drop/remove `Workspace.Baseplate` to `Y = -40`. Enforce `>= +0.10–0.14` stud vertical layers: Subfloor `0.00` -> Floor `+0.12` -> Rug/Stage/Sidewalk `+0.26` -> Cracks `+0.40 + 0.008 * idx` (stagger sibling shards). |
| **2** | **Dense 360° High-Detail Backgrounds** | Top clips (`g016`, `g013`, `t017`, `g001`) enclose 100% of sightlines with depth props, practical fixtures, and greenery outside windows. | Seal all 360° horizon voids (multi-height skyline, layered trees/hedges, fences, overhead string lights, `Terrain.Clouds`, window exterior yard, interior ceiling lights/doors). Zero bare cubes or sky leaks. |
| **3** | **Cinema Lighting & Post-FX** | **#1 Visual Viral Signal**: Top-25% has **+238% Deep Shadows** (`14.92%` vs `4.41%`, `p=0.0018`), **-22% lower flat brightness** (`106.9` vs `137.0`, `p=0.0157`), and **+66.5% Contrast Ratio** (`9.65` vs `5.79`). | `GlobalShadows = true`, calibrated `EnvironmentDiffuseScale/SpecularScale`, `ColorCorrectionEffect`, `BloomEffect`, dynamic per-shot `DepthOfFieldEffect` rack-focus, `SunRaysEffect`, `Atmosphere`, practical lights. Always apply atomically pre-shot! |
| **4** | **ZERO Jagged Character Outlines** | **0/30** top viral 3D Roblox exemplars use Roblox `Highlight` (`CartoonOutline`) borders! Subjects pop via shallow DoF bokeh + rim light + real shadows. | Permanently **retire and delete `CartoonOutline` (`Highlight`)** from all rigs and director scripts. |
| **5** | **Razor-Sharp `1024×1024 FixedSize` Faces** | Top ECU clips (`g051`, `g006`, `g017`, `g014`) have razor-sharp anime eyes, dual catchlights, lashes, and sculpted brows with zero mipmap blur. | `FacePlate` welded **`+0.05` studs proud** (`CFrame.new(0, 0.02, -0.635)`), `SurfaceGui.SizingMode = FixedSize`, `CanvasSize = (1024, 1024)`, `LightInfluence = 0.22`, `Brightness = 1.0`, `ZIndexBehavior = Sibling`. |

---

## 2. Headline 103-Clip Corpus Statistics & Top-25% vs Bottom-25% Drivers

- **Corpus**: `103` verified clips (`63` Global EN med `941.1K` views; `40` Thai med `71.6K` views) across `71` creators. Overall median **575.3K views** (IQR `65.0K – 2.19M`), median duration **41.0s** (IQR `25.5–55.0s`), median Like Rate **1.54%**, median Viral Velocity **4,035 views/day**.
- **Top-25% (`n=25`, med `7.92M` views) vs Bottom-25% (`n=25`, med `23.9K` views)**:

| Metric | Top-25% Med | Bot-25% Med | Diff % | Effect `r` | MW `p` | Actionable Takeaway |
|---|---:|---:|---:|---:|---:|---|
| **Deep Shadows (%)** | **14.92%** | 4.41% | **+238.3%** | `+0.514` | **0.0018** | Kill flat washed-out ambient; anchor every scene with real shadows & practical key lights. |
| **Cover Brightness (0–255)** | **106.9** | 137.0 | **-22.0%** | `-0.398` | **0.0157** | Target dramatic mid-tone exposure (`95–125` mean luma), never overexposed flat daylight. |
| **Contrast Ratio (P95/P5)** | **9.65** | 5.79 | **+66.5%** | `+0.302` | `0.0667` (`Sp p=0.015`) | Pair warm practical highlights against cool dark shadows (`ColorCorrection.Contrast = 0.14–0.30`). |
| **HSV Saturation (by Velocity)** | **0.403** | 0.278 | **+45.0%** | `+0.363` | **0.0276** | Fast-growing hits pop with rich saturation (`ColorCorrection.Saturation = 0.10–0.18`). |
| **Hashtag Count** | **0.0** | 2.0 | **-100.0%** | `-0.469` | **0.0030** | Keep YouTube Shorts titles clean (`0–1` hashtags max; In-This-Town `r = -0.94`). |
| **Cliffhanger Punctuation / Emoji** | Clean | Cluttered | **-89.8% / -68.2%** | `-0.441 / -0.251` | **0.0004 / 0.036** | Avoid clickbait `... / !! / ??` and emoji spam in titles; let the clear premise speak. |
| **Duration (s)** | **36.0s** | 49.0s | **-26.5%** | `-0.254` | `0.1226` | Tighter pacing wins sharply in Action (`16s vs 50s, r=-0.84`) and Thai (`23.5s vs 49s, r=-0.65`). |
| **Like Rate (%)** | **2.26%** | 1.72% | **+31.6%** | `+0.235` | `0.1538` | `In-This-Town Narrated` leads ALL clusters in Like Rate (**3.29%**) & Velocity (**46.5K/day**). |

---

## 3. Bimodal Duration Sweet-Spot (Confirmed in Both 103-Clip & 298-Clip Pools)

| Duration Bucket | 103-Clip N | Overall Med Views | Global Med Views | Thai Med Views | Strategic Format |
|---|---:|---:|---:|---:|---|
| **`15–25s`** | 26 (25.2%) | **830.9K** (#1) | **1.94M** | **619.4K** | **Viral Loop / High-Punch Micro-Story** (highest completion & replay rate) |
| `26–40s` | 25 (24.3%) | 251.4K | 907.0K | 47.7K | **Mushy Middle Dip** — too long to auto-loop, too short for deep payoff |
| `41–60s` | 36 (35.0%) | 238.6K | 1.06M | 45.2K | **Mushy Middle Dip** — requires elite hook + rapid re-hooks to break out |
| **`61–95s`** | 16 (15.5%) | **694.6K** (#2) | **1.33M** | **166.5K** | **Full Narrated Story Arc** (3-act stakes + twist + quiet emotional payoff) |

> **Rule**: Design intentionally for either **`15–25s`** (micro-loop / comedy / visual gag) OR **`61–95s`** (complete narrated story arc). Avoid meandering `30–55s` scripts unless every 12s packs a hard twist!

---

## 4. Global EN vs Thai Competitive Opportunity (The Lighting Moat)

| Metric | Global EN (`n=63`) | Thai (`n=40`) | MW `p` | V5 Opportunity |
|---|---:|---:|---:|---|
| Median Views | **941.1K** | 71.6K (max 11.32M) | — | Thai market has massive room for studio-grade production lift. |
| **Cover Brightness** | **106.0** | **137.4** (washed out!) | **0.0016** | Thai creators default to flat bright Roblox Studio lighting. |
| **Deep Shadows (%)** | **12.74%** | **4.62%** | **0.0039** | Applying V5 Cinema Lighting + DoF gives instant Top-1% visual differentiation in Thailand! |
| **Contrast Ratio (P95/P5)** | **9.50** | **5.30** | **0.0242** | Warm practical lamps + cool shadow fill immediately separates V5 Thai clips from feed noise. |

### Cluster Performance Medians
- **Horror/Twist** (`n=10`): Med **2.18M** views | `57s` | Brightness `98` | Contrast RMS high (`76.4` in Top-25%)
- **0-WPM Action/Gag** (`n=20`): Med **1.94M** views | `36.5s` (Top-25%: `16s`) | Brightness `96` | Sat `0.43` | Zero language barrier
- **Emotional/Drama** (`n=5`): Med **672.9K** views | `22s` | Velocity `18.1K/day`
- **R6/R15 Dialogue Comedy** (`n=16`): Med **670.6K** views | `38s` | Like% `1.78%`
- **In-This-Town Narrated** (`n=12`): Med **443.7K** views | `50s` | **#1 Like Rate `3.29%`** & **#1 Velocity `46.5K/day`**
- **Thai Sub-Genres** (`n=40`): `thai_animation_cartoon` (**1.76M** med, `24s`, `2.12%` like), `thai_comedy_meme` (`259.2K`, `33.5s`), `thai_in_this_town` (`60.0K`, `48s`), `thai_horror_mystery` (`37.0K`), `thai_skit_drama` (`35.3K`, `1.99%` like).

---

## 5. 30-Exemplar Visual, Acting, Camera & UI Craft Synthesis

### Body Acting (Killing the Plastic Mannequin)
- **Multi-beat progression inside every shot**: Never freeze one pose for `>0.8s`. Break every `1.6–2.6s` shot into **Anticipation (`0–20%`) -> Snap/Peak w/ `12–18%` Overshoot (`20–45%`) -> Settle + Living Breath (`45–100%`)**.
- **Inward functional arm convergence**: Slide R6 shoulders inward (`rArmSlide = (-0.35, -0.05, -0.45)`) to hold props or clutch chest instead of splaying arms sideways.
- **Committed torso silhouettes**: Lean torso `20°–28°` forward on dread/slam or arch back `22°–25°` on shock/triumph (`g001`, `g011`).
- **Always-on living idle + asymmetric talk gestures**: Subtle breathing vertical bob (`±0.045` studs), head micro-drift, cadence down-nods, and asymmetric dominant/secondary arm gestures.

### Face & Emotion Craft (`1024×1024 FixedSize`)
- **Layered anime eyes**: White sclera + deep colored iris + pupil core + thick curved upper eyelash arch + **dual white catchlights** + lower eyelid crease.
- **10 essential emotions**: `Neutral`, `Happy`, `Smug`, `Determined`, `Angry`, `Shocked` (pinpoint pupils + teeth/tongue open mouth), `PanicAsym` (`o_O` asymmetric pupils/sclera), `Deadpan` (half-lidded + under-eye lines), `SadCry` (lower tear pool + falling teardrop), `ClosedPeaceful` (curved lash arcs).
- **Micro-life**: Squash-stretch blink (`1.0 -> 0.06 -> 1.08 -> 1.0`), eye-dart saccades every `1.2–2.4s`, lip-sync (or procedural syllable cadence), and 6 anime stickers (`SweatDrop`, `AngerVein`, `GloomLines`, `TearStream`, `SparkleStar`, `ShockPop`).

### Camera, Lighting, UI & Captions
- **0–3s Visual Hook**: 3-plane depth stack (Foreground prop/action edge + Midground hero face + Background rule/threat) with **>= 2 visual beats (cut or crash-zoom) inside `0–3.0s`**.
- **Lens contrast**: Wide-lens comedy ECU (`FOV 64–72` + `6°–10°` Dutch tilt) vs Telephoto drama ECU (`FOV 32–40` + `DepthOfFieldEffect FarIntensity = 0.35–0.50`).
- **Retire black 3D slabs & neon X-bar cracks**: Replace chunky black 3D signs with translucent rounded dark-pill badges (`UIStroke` glow + spring pop-in, camera-facing `512×192` `SurfaceGui` OR native 2D `hud_badges` in `render_v5_universal.py`). Replace flat neon X-bars with staggered 3D `Slate`/`Basalt` shards + rubble + dust ring.
- **Active-word karaoke bounce captions**: Highlight active word in Gold `#FFD43B` (or Crimson/Cyan) with **`1.14×` 4-frame pop**, `Kanit-ExtraBold 96–108px`, `11–12px` stroke + soft shadow at `y = 1235–1310px`.
- **Anime Impact Frames & Whip Cuts**: Use 2–3 frame high-contrast **B&W** or **Invert** impact frames + 6-frame `1.12–1.14×` `zoom_punch` + 4-frame directional `whip_left`/`whip_right`/`whip_up` blur transitions on climax beats.
