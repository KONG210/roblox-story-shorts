# R6 Slide Animation & Headless Blender 5.3 Guide

Synthesized from `SyphoDev-yt/roblox-ai-skills` (`roblox-animation` + `r6-force.md`) + `laSenu/roblox-in-this-town` (`animation_and_effects.md`).

## 1. The R6 Breakthrough: Limb Slides (`Pose.CFrame` / `Motor6D.C0` Position)
R6 limbs have no elbows or knees — **sliding a limb a short way out of its socket IS R6's elbow, knee, and shoulder blade**:
- **Arm punch:** Slide shoulder **forward `0.6–0.9` studs** along the punch line (rotations-only jab reaches `2.47` studs @ `40°`; slide jab reaches **`3.33` studs @ `52°`**!).
- **Guard:** Pull raised arm **back/in `0.15–0.2` studs** so the fist sits at the chin instead of sticking straight out.
- **Crouch / Landing:** Front leg rides **up into torso** (up to `1.0` stud); back leg stays long stretched at `acos(1 - drop/2)`.

| Part | Max Slide Budget | Notes |
|---|---|---|
| Arm | **1.0 stud** | Along motion only (sideways looks dislocated!) |
| Leg | **1.5 studs** | Up into torso on drop; `0.5` out on high kicks |
| Head | **0.15 stud** | Effectively rotation only |

## 2. Commit the Body (No Timid Combat!)
At strike contact:
- **Torso turn:** **`40°–60°`** into the punch (`≥ 40°` minimum!)
- **Torso lean:** **`20°–28°`** forward (`~30°` per stud of drop)
- **Fist reach in front of HRP:** **`≥ 2.8 studs`** (aim swing through the bow: `swing ≈ 90° + bow + 10°`!)
- **Body drop / lunge:** `0.4–0.6` studs
- **Head nods back up** against the lean so the face looks slightly down, not at the floor.

## 3. Honest Pelvis (Prevent Crossed-X Legs!)
Because R6's Torso is chest + pelvis in one block, twisting it `50°` swings hips around and crosses the legs into an X:
- Put legs on a virtual pelvis taking **only `35%` of torso turn**: give each hip `twist = -0.65 * torsoTurn` + offset socket slide so hips stay aligned.
- Grounded soles sit flush at **`y = HRP.Y - 3.0`** (never float or sink feet!).
- On **airborne flips**, switch pelvis follow to **`100%` (`hips = 1`)** and use `linear` easing through `0° → 360°` so legs don't whip at `180°`!

## 4. Timing: Hang, Then Snap (NEVER Smoothstep Into Strikes!)
- **Load / Anticipation:** `4–6` frames (`60 fps`), creeping *opposite* the strike (never dead frozen).
- **Strike release:** **`2–3` frames** (`3–5` for heavy moves) with **`ease = "in"`** (accelerates INTO impact — smoothstep decelerates and reads mushy!).
- **Contact + Hit-Stop:** `10–20%` overshoot + settle; **hit-stop `60–75 ms`** (`jab`) up to **`120 ms`** (`finisher`).
- **Hold:** `6–10` frames creeping (keys need `4–6` frames to read!).
- **Snap home to guard:** `6–8` frames (slow drift throws power away).
- **Slow *beats*, never slow *motion*:** Action stays `0.08–0.22s`; put extra time into emotional holds.
- **Reactions start `6–8` frames after impact:** head snaps first, body follows `3–6` frames later.

## 5. Headless Blender 5.3 Workflow (Best for Hero Fights!)
Installed locally: `C:\Program Files\Blender Foundation\Blender 5.3`.
1. **Use FK, NOT IK** (IK leaves blocky R6/R15 roll ambiguous and pops between branches!):
   - Force rig FK switches: `ARM_IK_FK.L/R = 0.0`, `LEG_IK_FK.L/R = 0.0` (and key them!).
2. **Rest-Pose Action Trap:** Many rigs ship a rest-pose Action that overwrites poses on render. **Insert keyframes into that SAME Action**, never clear it.
3. **Preview plain grey first** (`320×240`, dual angle: `side` + `three-quarter`), tile into a contact sheet, **visually inspect against reference**, then export `KeyframeSequence` (`sypho-roblox-animation/scripts/to_roblox.py`).
4. **Always verify on Roblox's REAL R6/R15 rig in Studio** (never judge only on a fake box replica!).
5. Coordinate conversion: **Roblox `+Y up / −Z forward`** ↔ **Blender `+Z up / −Y forward`**.

## 6. Smear Frames & Classic R6 Animation IDs
- **Smear frames:** On the fastest `1/30s` frame of a punch/kick/slash, swap in a stretch/ghost/arc smear (`SmearFX.luau` in `sypho-roblox-animation`).
- **Built-in R6 Core IDs** (for deterministic `Animator:StepAnimations(0)` background/simple loops):
  `walk: 180426354` | `idle: 180435571` | `idle2: 180435792` | `wave: 128777973` | `point: 128853357` | `laugh: 129423131` | `cheer: 129423030` | `jump: 125750702` | `sit: 178130996`.
- **Never pose arms directly on top of a running walk track** (they fight!) and stop unused tracks explicitly.
