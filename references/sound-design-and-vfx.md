# Sound Design, Pre-Lap Editing & VFX Rule Zero

Synthesized from `SyphoDev-yt/roblox-ai-skills` (`roblox-sfx`, `roblox-vfx`) + our own *Doomsday* V2/V3 audio lessons + short-form J-cut/L-cut editing craft.

## 1. Real SFX Over Cheap Oscillators
- **STOP synthesizing hero SFX (metal groans, swords, crowds, explosions) with bare `np.sin()` + wobble.** A `6.5 Hz` FM wobble sounds like a cheap sci-fi buzzer — users immediately notice and hate it!
- **Best sources in order:**
  1. **Creator Store Free Audio (`sypho-roblox-sfx`)** — works in unpublished `Place1` with NO API key, NO quota, NO upload wait! Always verify in Studio in **2 separate calls**: `IsLoaded == true` AND measured `Sound.TimeLength` (toolbox listed durations are often wrong!).
  2. **Real recorded royalty-free / CC0 WAV SFX** for offline FFmpeg mixing.
  3. **Fallback sub-bass synth (ONLY for deep booms/swells):** Pure smooth descending sine (`58 → 34 Hz`) + very low-pass wind (`alpha ≈ 0.022`) + cathedral multi-tap reverb. **ZERO rapid FM wobble!**
- **Multi-Take Rotation Rule:** Never repeat the exact same one-shot back to back. Keep **2–3 verified takes per role** and apply **`±6%` pitch jitter (`~±1 semitone`) + `±1.5 dB` level wobble**!

## 2. Pre-Lap, J-Cut, L-Cut & Beat-Drop Architecture
Flat block-by-block music (`Act 1 | Act 2 | Act 3`) kills immersion. Glue every transition:
- **J-Cut (Audio leads video):** Start the next scene's line, gasp, siren, or wind **`0.3–1.2s` BEFORE** the visual cut!
- **L-Cut (Video leads audio):** Let the previous speaker's tail ring over the listener's silent reaction face!
- **Riser before every Act turn:** Swell a clean sub-riser or reversed cymbal **`1.5–2.0s` BEFORE** major cuts.
- **Silence Drop before the Twist/Climax:** Pull music down to **`8–30%` volume for `0.25–0.7s`** right before the web snap / betrayal / big reveal, then **slam the track's measured #1 energy peak downbeat RIGHT on the impact frame!**
- **Measure real track energy curves first** (0.5s RMS bins) to align chorus drops within `0.15s` — never guess timestamps!
- **Voice-Ducking Defaults:** `-10 to -12 dB` duck on Music under speech, **`attack = 0.08s`**, **`release = 0.40s`**, final mix `rms ≈ 0.10–0.13`, `peak ≤ 0.88`, **`0` clips** (`-14 to -16 LUFS`).
- **Voice-over pacing:** Zero dead air between sentences (`3.5–4.7` words/s target for energetic narration; deliberate slow holds only on heartbreak beats).
- **Copyright honesty:** If the user supplies a commercial YouTube song, warn them clearly about TikTok/YouTube Content ID monetization flags so they can optionally swap to the platform's native audio library.

## 3. VFX Rule Zero & Polish Checklist
From `sypho-roblox-ai-skills/skills/roblox-vfx` + `laSenu/roblox-in-this-town`:
1. **Born from a point, never a straight bar:** Every beam, web, slash, flame, or trail starts thin/from a source burst (never `Width0 == Width1`!). Taper `WebBeam` cleanly (`0.24 → 0.11`) with subtle tip transparency fade.
2. **One motif & color ramp per move:** Don't stack random unrelated layers/hues.
3. **Toon smoke `LightEmission = 0`:** Emissive smoke blooms into ugly white mush!
4. **NO half-transparency on body parts:** Roblox sorts semi-transparent limbs/hair badly, causing frame flicker and missing hair layers. For vanishes/disintegrations, blink `Highlight` -> burst opaque neon cubes that shrink by **`Size`**, never `Transparency`!
5. **Ration anime impact frames:** Hit-stop + 4-frame white flash + FOV punch (`-8 to -11°`) on only **3–4 signature moments per minute** so impacts actually feel special.
6. **Particle rain orientation:** Always `Enum.ParticleOrientation.VelocityParallel` so rain streaks stay vertical in world space even under `Rotate90HD`.
