# Viral Roblox Shorts Craft (Reference Distillation)

Synthesized visual & structural patterns observed from high-performing Roblox Shorts and serialized story case studies (`100K–140K+` views and `12M–13M` viral benchmarks).

---

## 1. Retention & Hook Structure
- **First-Frame Hook Rule:** Open Frame `0` on a high-curiosity visual—an expressive face, immediate confrontation, or a flash-forward secret prop reveal—never an empty aerial establishing pan on `0:00`.
- **Story Depth & Runtime:** Short `45–55s` skits work for quick gags, while serialized romance/drama Shorts perform far stronger at **`1:30–2:35` (`20–30` shots, 5 acts)** with a mid-story twist, an emotional turning point, and an explicit EP.2 comment CTA (`"Comment 'Part 2'!"`).
- **Show Stakes Visually (Muted-Viewer Test):** Place readable scoreboards, exam papers, secret notebook pages, or glowing halos directly in-frame so someone watching without sound grasps the conflict in 1 second.

## 2. Camera & Motion Smoothness
- **"One Set, Seven Angles":** Build 2–3 richly dressed zones and shoot varied angles across them (over-the-shoulder two-shots, tight reaction closeups, diegetic prop inserts, dynamic tracking runs, elevated sunset wides).
- **Silky 60fps Feel:** Combine exponential joint Lerp damping, Cubic InOut camera glides, gentle handheld breathing sway, and `60 fps` smooth frame-blended rendering so every pan and character gesture feels fluid rather than stiff or choppy.
- **Foreground Anchors:** Framing the left or right edge of `9:16` with a doorway, desk edge, locker, railing, or sakura branch creates instant cinematic depth.

## 3. Lighting & Sharpness That Look Expensive
- **True Portrait Pixels (`Rotate90HD`):** Cropping `9:16` from a small docked viewport (`< 450px` wide) destroys sharpness and causes jagged outlines. Capture at `Level21` using `90°`-rotated portrait framing (`747×1328`–`800×1422` real pixels on a 1080p screen) or a native portrait display (`1440×2560`).
- **Warm Key + Cool Shadow Contrast:** Restrained interior fills + directional warm window/sunset key light + `VectorFaceGui.LightInfluence = 0.85` keep skin tones soft and cinematic rather than flat or blown-out white.
- **Audio-Visual Peak Sync:** Align damped 4-frame (at 60fps) impact flashes, gentle camera pulses, and particle bursts directly to SFX and emotional reveal beats.
