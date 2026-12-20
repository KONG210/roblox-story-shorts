# Story direction

## Pick an opening
Write three one-line alternatives for the same promise. Show the first image, the question it raises and where the answer lands. Score each 0–2 for muted clarity, personal stakes and an honest payoff. Break ties by choosing the simplest shot to stage. Treat scores as editorial judgment.

| Opening | First image | What must be resolved? |
| --- | --- | --- |
| Evidence | A zero circled on a paper bearing the wrong name | Who owns the paper? |
| Confrontation | A friend blocks the teacher from posting a grade | Why interfere? |
| Consequence | A student returns a tutoring medal in the rain | What did winning cost? |

The first second is a useful test, drawn from [YouTube’s interview with Jenny Hoyos](https://blog.youtube/creator-and-artist-stories/youtube-shorts-deep-dive/). It is no guarantee of reach.

## Build the scene
For each beat write desire → obstacle → choice → visible consequence. Cut repeated exposition. A gag can end on the reaction. A standalone drama should resolve the central question. A series can leave a new question open after resolving the current promise. Avoid automatic requests for part two.

For Thai dialogue, read lines aloud in character. Keep pronouns consistent with the relationship. Break on phrases such as “ดูชื่อก่อน” / “นั่นมันกระดาษของเรา”. Let an insert reveal a name before anyone explains it. Check that a muted viewer can identify who lost what and why the final choice matters.

## Camera & Motion Smoothness
- **"One Set, Seven Angles":** Build 2–3 richly dressed zones and shoot varied angles across them (over-the-shoulder two-shots, tight reaction closeups, diegetic prop inserts, dynamic tracking runs, elevated sunset wides).
- **Silky 60fps Feel:** Combine exponential joint Lerp damping, Cubic InOut camera glides, gentle handheld breathing sway, and `60 fps` smooth frame-blended rendering so every pan and character gesture feels fluid rather than stiff or choppy.
- **Foreground Anchors:** Framing the left or right edge of `9:16` with a doorway, desk edge, locker, railing, or sakura branch creates instant cinematic depth.

## 3. Lighting & Sharpness That Look Expensive
- **True Portrait Pixels (`Rotate90HD`):** Cropping `9:16` from a small docked viewport (`< 450px` wide) destroys sharpness and causes jagged outlines. Capture at `Level21` using `90°`-rotated portrait framing (`747×1328`–`800×1422` real pixels on a 1080p screen) or a native portrait display (`1440×2560`).
- **Warm Key + Cool Shadow Contrast:** Restrained interior fills + directional warm window/sunset key light + `VectorFaceGui.LightInfluence = 0.85` keep skin tones soft and cinematic rather than flat or blown-out white.
- **Audio-Visual Peak Sync:** Align damped 4-frame (at 60fps) impact flashes, gentle camera pulses, and particle bursts directly to SFX and emotional reveal beats.
