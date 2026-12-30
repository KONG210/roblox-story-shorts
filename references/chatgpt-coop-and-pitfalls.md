# ChatGPT/Codex Scene Co-Op & Battle-Tested Pitfalls

## 1. ChatGPT / Codex Co-Op Prompt Template (Safe Scene & Lighting Polish)
When handing `Place1` to ChatGPT/Codex for extra prop, architecture, or character polish, ALWAYS include these guardrails so it never breaks `CutsceneDirector`:

```text
Upgrade visual detail across [Zone names] and hero models in the open Roblox Studio place.
STRICT RULES:
1. Keep ALL existing Model names, HumanoidRootPart names, Attachments, Beam names (e.g. WebBeam_Z3, MagBeam_Z3), and ReplicatedStorage templates intact — do NOT rename or delete them.
2. Do NOT add or edit any Lighting / Atmosphere / ColorCorrection script (especially PortraitLighting) — CutsceneDirector is the SINGLE owner of global Lighting & Act presets.
3. Enclose all 9:16 sightlines (no gaps leaking into distant zones!). Keep all hero rigs facing -Z natively (R6 default).
4. Keep ZERO `CartoonOutline` `Highlight` instances anywhere (Law #4); keep `FacePlate` `SurfaceGui` at `1024×1024` `FixedSize` (`LightInfluence = 0.22`) or `rbxasset://textures/` PNG face sheets.
5. Purge stray lights inside imported Creator Store props (`purgeStrayLights`) and verify `CastShadow = false` on lamp shades/light fixture meshes.
6. Check 0 Console Errors and test all shot indices after editing. Report exact part counts & saved status.
```

## 2. Our Hard-Won Pitfalls & Instant Fixes
| Symptom | Root Cause | Exact Fix |
|---|---|---|
| **Lighting pops in 0.3–0.6s AFTER cutting to a new zone/shot ("แสงยังไม่มาแล้วค่อยโหลด")** | Teleporting `800+` studs or changing `ClockTime` on Frame 0 gives Roblox's ShadowMap/Voxel GI/Auto-Exposure zero bake time! | **V5.1 Law #6:** In `cutscene_director_v5.luau`, apply lighting + snap Frame-0 camera under `#000000` `blackFade` for **`0.70s`** before revealing each shot; `render_v5_universal.py` splits each settled non-black run 1-to-1! |
| **Play mode blows out to nuclear white even though Edit mode looked perfect** | `EditQualityLevel = Level21` does NOT carry into Playtest Client (`QualityLevel = Automatic` low Voxel lighting) + imported Creator Store props hide 40–50 stacked `SpotLight`s! | **V5.1 Law #7:** Run `pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)` in **Client** AND run `purgeStrayLights()` on imported props; set `V3_Bloom.Threshold >= 1.80`, `Intensity <= 0.12`. |
| **Studio `screen_capture` comes out tiny (`496×141`) after unminimizing** | `ShowWindow(hwnd, 4)` (`SW_SHOWNOACTIVATE`) restores a previously maximized window to its tiny non-maximized rect | Use `ShowWindow(hwnd, 9)` (`SW_RESTORE`) + `ShowWindow(hwnd, 3)` (`SW_MAXIMIZE`) and verify `ViewportSize` >= `1280` wide before filming! |
| **Pill badge text renders tiny even with `TextScaled = true`** | Roblox `TextScaled` caps font size at `100px` — on a `1024×512` `SurfaceGui`, `100px` is only 19% height! | Set pill `SurfaceGui.CanvasSize = Vector2.new(340, 144)` (`460×150` on wide headers) so `100px` fills ~67% height cleanly! |
| **Solid gray/white frames during `screen_capture` or `video_capture`** | Roblox Studio window minimized (`IsIconic == True`) pauses Windows 3D rendering! | Check `IsIconic` and call `ShowWindow(hwnd, 9)` + `ShowWindow(hwnd, 3)` (`SW_MAXIMIZE`); never minimize during capture! |
| **Lighting/sky mysteriously turns wrong color or pops mid-act** | Hidden second script (e.g. `PortraitLighting`) listening to `CurrentShotIndex` and overwriting `Atmosphere`/`Brightness`/`Exposure`! | Grep ALL `LuaSourceContainer`s for `Atmosphere`, `ClockTime`, `ExposureCompensation`! Disable competing `grade(i)` calls so `CutsceneDirector` is sole owner. |
| **Sky looks teal-blue during orange sunset scene** | All `SkyPresets` share default `sky512_*.tex` — sunset color comes from `Atmosphere`! | Lock `DoomOrange` `Atmosphere.Density = 0.35`, `Haze = 4.6`, warm orange `Color/Decay`, `ClockTime = 17.85`. |
| **Distant zone skyscrapers leak into background** | Zone spacing/enclosure gap along a fight camera sightline | Shift camera yaw/distance inside the street canyon OR add tall backing skyline walls. |
| **Hero missing from an action shot** | Visibility toggle table (`showList`) hid the hero 1 shot too early (e.g. `i <= 9` instead of `i <= 10`) | Audit every shot's visibility list explicitly against the storyboard action! |
| **Characters spawn facing backwards** | Extra `180°` Y rotation added on R6 rigs | R6 faces **`-Z` natively** — remove redundant `math.rad(180)`. |
| **Studio user can't right-drag camera in Edit mode** | `screen_capture` / previews leave `CameraType = Scriptable` | Restore `workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed` (`FOV = 70`) via `task.delay(1.5, ...)` after finishing captures. |
| **Rendered `9:16` looks stretched or blurry** | Scaling before cropping, or capturing landscape center strip (`414×736`) | Use `Rotate90HD = true` + `transpose=2` + **crop-before-scale** (`min(iw, ih*9/16)` -> `1080×1920`). |
| **Python video composite takes 8–10+ mins / times out** | Full-frame `float32` vignette + alpha blend across all `1080×1920` rows | Apply FFmpeg native `vignette=angle=PI/4.2` in parallel per-shot encodes (`veryfast` CRF 16) and composite **`uint16` subtitles on the `290px` band only** (~2× faster!). |
| **`Kanit-ExtraBold` Thai tone marks clipped or tiny on phones** | `LeelaUIb 72px` too small/thin; bottom placement overlaps TikTok UI | Use **`Kanit-ExtraBold.ttf` (`108px`, `stroke=12`, blurred shadow, 4-frame pop-in)** at **`y=1265`**. |
| **Magneto / sci-fi SFX sounds annoying like a buzzer** | `6.5 Hz` FM wobble on sine oscillators | Replace with smooth sub-bass swell (`58→34 Hz`) + low-pass wind + hall reverb OR real Creator Store / recorded audio! |
| **ELEVENLABS `402 paid_plan_required`** | Using Community Library voices on Free Tier | Use **Premade Voices** (`JBFqnCBsd6RMkjVDRZzb` George, `TX3LPaxmHKxFdv7VOQHJ` Liam, `N2lVS1w4EtoT3dr4eOWO` Callum, `pNInz6obpgDQGcFmaJgB` Adam) with `model_id = "eleven_v4"`. |
| **`yt-dlp` audio download fails postprocess** | `ffmpeg` not on system `PATH` | Download raw `.webm`/`.m4a` and convert with Python `imageio_ffmpeg.get_ffmpeg_exe()`. |
| **Stalled/unsaved place loses ChatGPT polish** | `Place1` has `persistedToCloud: false` | Always remind user to press **`Ctrl+S`** before heavy edits or restarts! |
