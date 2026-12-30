# Viral Hooks, Pacing & Directing (V5 103-Clip Empirical Rules)

Synthesized from our **103-clip empirical telemetry + 30-exemplar visual audit (up to 94.06M Global / 11.32M Thai views)** + `laSenu/roblox-in-this-town` + `SyphoDev/roblox-cutscene`. See [v5-100clip-benchmark.md](./v5-100clip-benchmark.md) for full statistical tables.

---

## 1. Story, Runtime Sweet-Spot & Packaging Rules

### Bimodal Runtime Rule (103-Clip + 298-Pool Verified)
Design every script deliberately for ONE of the two winning buckets:
1. **Viral Micro-Loop (`15–25s`)** — **#1 overall median views (`830.9K`; `1.94M` Global / `619.4K` Thai)**. Best for visual gags, punchline skits, instant twists, and seamless start-to-end loops.
2. **Full Story Arc (`61–95s`)** — **#2 overall median views (`694.6K`; `1.33M` Global / `166.5K` Thai)** and **#1 Like Rate (`3.29%`)** for `In-This-Town Narrated`. Best for 3-act world rules, betrayal/revenge twists, and emotional callbacks.
- *Avoid the `26–58s` mushy middle* unless packed with relentless 10–12s re-hooks!

### 4 Proven Viral Archetypes
1. **Narrated World / Rule Story (`In-This-Town`, `Noobified`, `AuraRoblox`, `JingBlox` — #1 Like Rate `3.29%`, #1 Velocity `46.5K/day`):**
   - **0:00–0:08s 3-Beat Hook:**
     1. *Visible World Rule:* `"In this world, [strange visible rule]."` (shown visually on Frame 0!)
     2. *Underdog Handicap:* `"I'm 13, and [my weird weakness / secret exception]."`
     3. *Ticking Deadline:* `"Today, [the ceremony / judgment / collapse hits]."`
   - **Ending:** Quiet emotional callback with ZERO preachy moral + rule-tied comment bait.
2. **R6/R15 Dialogue Comedy & Misunderstanding (`BonkieDoge`, `MemeBlock`, `R6Rants` — `670.6K` med, up to `73.2M`):**
   - `15–40s`, crisp 1–3 word punchline beats, wide-lens low-angle comedy ECUs (`FOV 64–72` + `8°` Dutch tilt) + `Deadpan` / `PanicAsym` (`o_O`) faces.
3. **0-WPM Global Visual Action / Horror Gag (`Jeny_Punker 94M`, `Mashles 88M`, `GH'S 11.9M`):**
   - `15–36s` (Top-25% = `16s`!), zero language barrier — pure silhouette acting, deep shadows (`Brightness ~40–98`), specular reflections, B&W impact frames, and crisp SFX.
4. **Thai Roblox Story (`Tatchai 11.3M`, `10Y 2.27M`, `Tomaz ZabZa 999K`, `NJChicky 870K`):**
   - Huge visual moat: Thai feed averages flat washed-out brightness (`137.4`) with weak shadows (`4.6%`). Applying **V5 Cinema Lighting (`+238%` deep shadows + warm/cool practicals + DoF)** + `Kanit-ExtraBold` active-word karaoke captions immediately leaps ahead of the Thai feed!

### Title & Packaging Law (103-Clip Significant Correlations)
- **Clean titles beat spam:** Top-25% uses **`0` hashtags** vs Bottom-25% `2.0` (`r = -0.469, p = 0.003`; `In-This-Town r = -0.94`). Keep YouTube Shorts titles to **`0–1` hashtags** (put discovery hashtags in description/pinned comment on YT, or clean 5–8 tags on TikTok).
- **Kill clickbait clutter:** Avoid excessive `...`, `!!`, `??` (`-89.8%` view lift, `p = 0.0004`) and emoji spam (`-68.2%`, `p = 0.036`). Lead with a crystal-clear, intriguing premise in `30–45` chars.

---

## 2. The 0–3s Visual Hook Blueprint (Sound-OFF Test)
- **NEVER** open on a single static `3.5s` shot or a calm standing narrator explaining lore.
- **2-Beat 0–3s Rule:** Deliver **>= 2 visual beats inside `0.0–3.0s`** (either 2 quick cuts `0.0–1.2s` + `1.2–2.6s`, OR 1 shot with an optical `crashZoom` / `zoom_punch` + expression snap at `1.0s`).
- **3-Plane Depth Hook:** Stack an immediate **Foreground edge prop/action** (outer `10–18%` frame, never blocking center!) + **Midground hero face with high-contrast expression** (`Shocked` / `PanicAsym`) + **Background world rule / threat**.
- **Re-Hooks every 10–15s:** Escalation, ticking counter jump, betrayal, silence drop, or B&W impact frame.

---

## 3. Measured Camera, Lens & Pacing Targets

| Metric | V5 Viral Target | Weak Video Trap |
|---|---|---|
| **Median shot length** | **1.4 – 2.4 s** (action `0.4–1.1s` bursts vs `2.0–2.8s` held beats) | Flat `3.5–4.5s` uniform shots |
| **0–3s Hook beats** | **>= 2 cuts** (or 1 cut + crash-zoom / impact snap) | 1 slow drifting shot for `3.8s` |
| **Camera moving** | **82 – 96%** of runtime (organic `handheldNoise`, `crashZoom`, `whipPan`) | Identical monotone `Cubic InOut` drift on every shot |
| **Lens contrast** | Comedy ECU: **`FOV 64–72`** + `6–10°` Dutch tilt; Drama ECU: **`FOV 32–40`** + shallow DoF | Same `FOV 52` flat lens on every shot |
| **Depth of Field (`DoF`)** | `FarIntensity = 0.35–0.50` on CU/MS (live rack-focus to hero head); `0.12–0.20` on wides | Zero DoF blur (`FarIntensity = 0`) |
| **Same-place cuts** | **49 – 83%** revisit same zone from new angles (respect `30°` rule & collocation) | Random teleport cuts without whip-pan bridge |

---

## 4. Directing, Acting & UI Craft Rules
- **Theatre `45°` staging:** Open speakers ~45° toward the lens so `1024px` `VectorFaceV5` stays fully readable; use `focusOnCharacter` rack-focus when cutting between speaker and listener.
- **Multi-beat acting per shot:** Every shot runs `tweenPoseR6` (`Anticipation -> Snap/Overshoot -> Settle`) layered over `applyLivingIdle` + `applyTalkGesture` — NEVER frozen single-pose mannequins!
- **Retire black 3D slabs & neon X-bars:** Display counters/labels with sleek **translucent glowing pill badges** (`createBadge`/`popBadge` camera-facing `512×192` `SurfaceGui` OR native 2D `hud_badges` in `render_v5_universal.py`). Build floor cracks from staggered 3D `Slate`/`Basalt` shards + rubble + non-emissive dust.
- **Active-word karaoke bounce captions:** Highlight the active/stressed word in Gold `#FFD43B` (or Crimson/Cyan) with `1.14×` 4-frame pop; keep EN to `1–3` words/beat and Thai to `1–2` tight lines (`8–18` chars/chunk).
- **Ration impact frames & whip cuts:** Use `impact_mode: "bw"` or `"invert"` + `zoom_punch` (`1.12–1.16×`) on **3–5 signature hits per minute**, and `whip_left`/`whip_right`/`whip_up` 4-frame directional blur to bridge fast zone/angle swaps.

---

## 5. TikTok / Shorts `1080×1920` Safe Box
- **Faces & key action:** **`x: 120–900 px`**, **`y: 240–1260 px`**.
- **2D HUD badges / counters:** Safe top zone **`x: 110–880 px`**, **`y: 250–440 px`**.
- **Active-word `Kanit-ExtraBold` captions:** Lock band at **`y = 1235–1310 px`** (`96–108px`, `11–12px` black stroke + blurred shadow) — clears bottom UI (`1260–1920px`) and right icon rail (`900–1080px`).

## 6. Storyboard Checkpoint Table (Required Before Building!)
```
| # | Time | Shot Size/Lens/Move | Multi-Beat Acting & Face/Sticker | Lighting / DoF / Badge | Audio (J-Cut / Riser / SFX) | Caption (Karaoke Accent) |
```
Ask before building: *Is every beat 100% readable with sound OFF? Do the first 3 seconds pack >=2 visual beats? Does every frame obey all 5 V5 Quality Laws?*
