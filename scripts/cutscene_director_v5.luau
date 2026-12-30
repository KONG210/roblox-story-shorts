-- cutscene_director_v5.luau
-- Install into StarterPlayer.StarterPlayerScripts as a LocalScript.
-- V5.1 ("100-Clip Empirical Pro Engine + Zero-Pop Lighting Settle") Upgrades:
--   1. Multi-Beat Pose-to-Pose Acting Engine (`tweenPoseR6`, 5 physical easing curves, `applyLivingIdle`,
--      `applyTalkGesture`, `applyImpactKnockback`, `poseR6Slide` w/ 35% Honest Pelvis & slide budgets)
--   2. Pro Camera Grammar (`crashZoom`, `whipPan`, `dutchTilt`, `handheldNoise`, `fovPunch`,
--      `frameForegroundOTS`, dynamic `DepthOfFieldEffect` rack-focus via `setRackFocus`/`focusOnCharacter`)
--   3. Cinema Lighting & Post-FX Presets (`applyLightingV5`: DaylightCinema, BedroomNight, CrisisStorm,
--      GoldenSunset, HorrorLantern, ComedyBright) + V5.1 Pre-Shot Black-Slate Lighting Settle (`0.70s`
--      3D ShadowMap/GI/Auto-Exposure warm-up BEFORE Frame 1 -> ZERO cut-in lighting pop-in!)
--   4. Client `QualityLevel.Level21` Lock + `purgeStrayLights()` (prevents Play-mode white blowout)
--   5. Sleek Animated Overhead Pill Badges & Diegetic Counters (`createBadge`, `popBadge`, `updateCounter`)
--   6. Razor-Sharp 1024x1024 Anime Faces (PNG `rbxasset://textures/` recommended, plus `buildVectorFaceV5` fallback)
--   7. Permanently retires jagged `CartoonOutline` Highlights (`purgeCartoonOutlines`) + 3D Rubble Crater VFX

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local WORLD_NAME = "StoryWorld"
local world = Workspace:WaitForChild(WORLD_NAME)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

local function hidePlayer(char)
	if not char then return end
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	if hrp then
		hrp.Anchored = true
		hrp.CFrame = CFrame.new(-800, 40, -800)
	end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.Transparency = 1
		end
	end
end
if player.Character then hidePlayer(player.Character) end
player.CharacterAdded:Connect(hidePlayer)

local function suppressTouchGui(child)
	if child and child.Name == "TouchGui" and child:IsA("ScreenGui") then
		child.Enabled = false
	end
end
suppressTouchGui(playerGui:FindFirstChild("TouchGui"))
playerGui.ChildAdded:Connect(suppressTouchGui)

-- User Law #4: Permanently purge jagged CartoonOutline Highlights
local function purgeCartoonOutlines(rootObj)
	local target = rootObj or world
	for _, d in ipairs(target:GetDescendants()) do
		if d:IsA("Highlight") and (d.Name == "CartoonOutline" or string.find(d.Name, "Outline")) then
			d:Destroy()
		end
	end
end
purgeCartoonOutlines(world)

-- User Law #7: Purge stray stacked lights inside imported Creator Store props (prevents Play-mode white blowout)
local function purgeStrayLights(container, keepParentNames)
	if not container then return 0 end
	local keep = keepParentNames or {}
	local removed = 0
	for _, d in ipairs(container:GetDescendants()) do
		if d:IsA("Light") then
			local pn = d.Parent and d.Parent.Name or ""
			if not keep[pn] then
				d:Destroy()
				removed += 1
			end
		end
	end
	return removed
end

-- Enforce Play-mode Client Level21 immediately on startup (EditQualityLevel does NOT carry into Playtest Client!)
pcall(function()
	settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
end)

-- ============================================================================
-- 1. CINEMA LIGHTING & POST-FX PRESET ENGINE (User Law #3: +238% Deep Shadows)
-- ============================================================================
local function ensurePostFx(className, name)
	local inst = Lighting:FindFirstChild(name)
	if inst and inst:IsA(className) then return inst end
	if inst then inst:Destroy() end
	inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst
end

local ccFx = ensurePostFx("ColorCorrectionEffect", "V5_ColorCorrection")
local bloomFx = ensurePostFx("BloomEffect", "V5_Bloom")
local dofFx = ensurePostFx("DepthOfFieldEffect", "V5_DepthOfField")
local sunRaysFx = ensurePostFx("SunRaysEffect", "V5_SunRays")
local atmoFx = Lighting:FindFirstChildOfClass("Atmosphere") or ensurePostFx("Atmosphere", "V5_Atmosphere")

local LIGHTING_PRESETS = {
	DaylightCinema = {
		clockTime = 15.8, brightness = 2.1, exposure = -0.05, shadowSoftness = 0.25,
		ambient = Color3.fromRGB(52, 58, 76), outdoor = Color3.fromRGB(88, 98, 122),
		envDiffuse = 0.45, envSpecular = 0.65,
		cc = {b = 0.00, c = 0.14, s = 0.10, tint = Color3.fromRGB(255, 250, 242)},
		bloom = {i = 0.22, sz = 18, th = 1.15},
		sun = {i = 0.10, sp = 0.60},
		atmo = {density = 0.24, offset = 0.22, haze = 1.4, color = Color3.fromRGB(205, 218, 240), decay = Color3.fromRGB(115, 130, 160)},
		dof = {focus = 14, radius = 8, far = 0.38, near = 0.0},
	},
	BedroomNight = {
		clockTime = 21.5, brightness = 0.45, exposure = -0.08, shadowSoftness = 0.30,
		ambient = Color3.fromRGB(24, 28, 46), outdoor = Color3.fromRGB(30, 38, 64),
		envDiffuse = 0.35, envSpecular = 0.60,
		cc = {b = -0.04, c = 0.22, s = 0.12, tint = Color3.fromRGB(224, 234, 255)},
		bloom = {i = 0.35, sz = 22, th = 0.95},
		sun = {i = 0.02, sp = 0.40},
		atmo = {density = 0.34, offset = 0.15, haze = 2.2, color = Color3.fromRGB(48, 64, 102), decay = Color3.fromRGB(24, 30, 52)},
		dof = {focus = 11, radius = 7, far = 0.45, near = 0.0},
	},
	CrisisStorm = {
		clockTime = 17.3, brightness = 1.15, exposure = -0.10, shadowSoftness = 0.22,
		ambient = Color3.fromRGB(42, 48, 68), outdoor = Color3.fromRGB(62, 72, 98),
		envDiffuse = 0.40, envSpecular = 0.65,
		cc = {b = -0.03, c = 0.24, s = 0.08, tint = Color3.fromRGB(220, 232, 255)},
		bloom = {i = 0.30, sz = 24, th = 1.05},
		sun = {i = 0.06, sp = 0.50},
		atmo = {density = 0.38, offset = 0.10, haze = 3.2, color = Color3.fromRGB(110, 126, 158), decay = Color3.fromRGB(58, 68, 92)},
		dof = {focus = 14, radius = 8, far = 0.32, near = 0.0},
	},
	GoldenSunset = {
		clockTime = 17.85, brightness = 2.4, exposure = -0.06, shadowSoftness = 0.28,
		ambient = Color3.fromRGB(64, 46, 68), outdoor = Color3.fromRGB(96, 68, 86),
		envDiffuse = 0.50, envSpecular = 0.70,
		cc = {b = 0.02, c = 0.18, s = 0.18, tint = Color3.fromRGB(255, 228, 196)},
		bloom = {i = 0.42, sz = 26, th = 0.92},
		sun = {i = 0.22, sp = 0.75},
		atmo = {density = 0.34, offset = 0.25, haze = 3.8, color = Color3.fromRGB(255, 178, 122), decay = Color3.fromRGB(180, 92, 74)},
		dof = {focus = 13, radius = 7, far = 0.45, near = 0.0},
	},
	HorrorLantern = {
		clockTime = 0.5, brightness = 0.25, exposure = -0.14, shadowSoftness = 0.18,
		ambient = Color3.fromRGB(16, 14, 22), outdoor = Color3.fromRGB(20, 18, 30),
		envDiffuse = 0.28, envSpecular = 0.75,
		cc = {b = -0.08, c = 0.30, s = 0.14, tint = Color3.fromRGB(238, 225, 212)},
		bloom = {i = 0.48, sz = 28, th = 0.85},
		sun = {i = 0.0, sp = 0.30},
		atmo = {density = 0.44, offset = 0.05, haze = 3.6, color = Color3.fromRGB(28, 24, 38), decay = Color3.fromRGB(14, 12, 20)},
		dof = {focus = 10, radius = 6, far = 0.48, near = 0.0},
	},
	ComedyBright = {
		clockTime = 13.5, brightness = 1.85, exposure = -0.02, shadowSoftness = 0.34,
		ambient = Color3.fromRGB(78, 80, 88), outdoor = Color3.fromRGB(108, 112, 124),
		envDiffuse = 0.55, envSpecular = 0.55,
		cc = {b = 0.02, c = 0.12, s = 0.14, tint = Color3.fromRGB(255, 253, 248)},
		bloom = {i = 0.18, sz = 16, th = 1.25},
		sun = {i = 0.08, sp = 0.55},
		atmo = {density = 0.20, offset = 0.28, haze = 1.0, color = Color3.fromRGB(218, 228, 246), decay = Color3.fromRGB(130, 146, 175)},
		dof = {focus = 14, radius = 9, far = 0.30, near = 0.0},
	},
}

local currentLightingPreset = nil
local function applyLightingV5(presetName, overrides)
	local p = LIGHTING_PRESETS[presetName]
	if not p then return end
	currentLightingPreset = presetName
	pcall(function()
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
	end)
	Lighting.GlobalShadows = true
	Lighting.ClockTime = (overrides and overrides.clockTime) or p.clockTime
	Lighting.Brightness = (overrides and overrides.brightness) or p.brightness
	Lighting.ExposureCompensation = (overrides and overrides.exposure) or p.exposure
	Lighting.ShadowSoftness = (overrides and overrides.shadowSoftness) or p.shadowSoftness
	Lighting.Ambient = (overrides and overrides.ambient) or p.ambient
	Lighting.OutdoorAmbient = (overrides and overrides.outdoor) or p.outdoor
	Lighting.EnvironmentDiffuseScale = p.envDiffuse
	Lighting.EnvironmentSpecularScale = p.envSpecular

	ccFx.Enabled = true
	ccFx.Brightness = p.cc.b
	ccFx.Contrast = p.cc.c
	ccFx.Saturation = p.cc.s
	ccFx.TintColor = p.cc.tint

	bloomFx.Enabled = true
	bloomFx.Intensity = p.bloom.i
	bloomFx.Size = p.bloom.sz
	bloomFx.Threshold = p.bloom.th

	sunRaysFx.Enabled = p.sun.i > 0.001
	sunRaysFx.Intensity = p.sun.i
	sunRaysFx.Spread = p.sun.sp

	atmoFx.Density = p.atmo.density
	atmoFx.Offset = p.atmo.offset
	atmoFx.Haze = p.atmo.haze
	atmoFx.Color = p.atmo.color
	atmoFx.Decay = p.atmo.decay

	dofFx.Enabled = true
	dofFx.FocusDistance = p.dof.focus
	dofFx.InFocusRadius = p.dof.radius
	dofFx.FarIntensity = p.dof.far
	dofFx.NearIntensity = p.dof.near
end

local function setRackFocus(focusDist, inFocusRadius, farIntensity, nearIntensity, dt)
	dofFx.Enabled = true
	local a = dt and math.clamp(1 - math.exp(-10 * dt), 0, 1) or 1
	dofFx.FocusDistance = dofFx.FocusDistance + ((focusDist or 12) - dofFx.FocusDistance) * a
	dofFx.InFocusRadius = dofFx.InFocusRadius + ((inFocusRadius or 8) - dofFx.InFocusRadius) * a
	dofFx.FarIntensity = dofFx.FarIntensity + ((farIntensity or 0.38) - dofFx.FarIntensity) * a
	dofFx.NearIntensity = dofFx.NearIntensity + ((nearIntensity or 0.0) - dofFx.NearIntensity) * a
end

-- ============================================================================
-- 2. 1024x1024 FIXEDSIZE ANIME FACE & STICKER SYSTEM (User Law #5)
-- ============================================================================
local function mkFaceFrame(parent, name, pos, size, color, rot, radiusScale, zIdx, visible)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.ZIndex = zIdx or 2
	f.Visible = (visible == nil) and true or visible
	if radiusScale and radiusScale > 0 then
		local c = Instance.new("UICorner", f)
		c.CornerRadius = UDim.new(radiusScale, 0)
	end
	f.Parent = parent
	return f
end

local function buildVectorFaceV5(char, opts)
	local head = char:FindFirstChild("Head")
	if not head then return nil end
	for _, d in ipairs(head:GetChildren()) do
		if d:IsA("Decal") or d.Name == "FacePlate" then d:Destroy() end
	end

	local fp = Instance.new("Part")
	fp.Name = "FacePlate"
	fp.Size = Vector3.new(1.08, 0.98, 0.02)
	fp.Transparency = 1
	fp.Anchored = false
	fp.CanCollide = false
	fp.Massless = true
	-- +0.05 studs proud of R6 Head front (-0.625) to guarantee 0% Z-fighting
	fp.CFrame = head.CFrame * CFrame.new(0, 0.02, -0.635)
	fp.Parent = head
	local wc = Instance.new("WeldConstraint", fp)
	wc.Part0, wc.Part1 = head, fp

	local sg = Instance.new("SurfaceGui")
	sg.Name = "VectorFaceGui"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(1024, 1024)
	sg.LightInfluence = 0.22
	sg.Brightness = 1.0
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	sg.Parent = fp

	local irisColor = (opts and opts.irisColor) or Color3.fromRGB(48, 62, 104)
	local browColor = (opts and opts.browColor) or Color3.fromRGB(28, 24, 34)
	local ink = Color3.fromRGB(18, 16, 24)

	-- Soft cheeks
	local cL = mkFaceFrame(sg, "CheekL", UDim2.fromScale(0.22, 0.62), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(240, 146, 134), 0, 0.5, 2, true)
	local cR = mkFaceFrame(sg, "CheekR", UDim2.fromScale(0.78, 0.62), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(240, 146, 134), 0, 0.5, 2, true)
	cL.BackgroundTransparency = 0.45
	cR.BackgroundTransparency = 0.45

	-- Layered Anime Eyes (Sclera -> Iris -> Pupil -> Dual Catchlights -> Upper Lash -> Lower Crease -> Closed Arc)
	local function buildEye(side, cx)
		local cont = Instance.new("Frame")
		cont.Name = "Eye" .. side
		cont.AnchorPoint = Vector2.new(0.5, 0.5)
		cont.Position = UDim2.fromScale(cx, 0.47)
		cont.Size = UDim2.fromScale(0.21, 0.24)
		cont.BackgroundColor3 = Color3.fromRGB(248, 250, 255)
		cont.BorderSizePixel = 0
		cont.ClipsDescendants = true
		cont.ZIndex = 4
		cont.Parent = sg
		local cr = Instance.new("UICorner", cont); cr.CornerRadius = UDim.new(0.42, 0)
		local st = Instance.new("UIStroke", cont); st.Thickness = 10; st.Color = ink

		local iris = mkFaceFrame(cont, "Iris", UDim2.fromScale(0.50, 0.52), UDim2.fromScale(0.68, 0.78), irisColor, 0, 0.48, 5, true)
		local ig = Instance.new("UIGradient", iris)
		ig.Rotation = 90
		ig.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 28, 44)),
			ColorSequenceKeypoint.new(0.55, irisColor),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 206, 255)),
		})
		mkFaceFrame(iris, "Pupil", UDim2.fromScale(0.50, 0.48), UDim2.fromScale(0.50, 0.50), ink, 0, 0.5, 6, true)
		-- Dual crisp white catchlights
		mkFaceFrame(iris, "CatchBig", UDim2.fromScale(0.32, 0.28), UDim2.fromScale(0.28, 0.28), Color3.new(1, 1, 1), 0, 0.5, 7, true)
		mkFaceFrame(iris, "CatchSmall", UDim2.fromScale(0.70, 0.72), UDim2.fromScale(0.14, 0.14), Color3.new(1, 1, 1), 0, 0.5, 7, true)

		-- Thick curved upper lash arch + deadpan eyelid shade
		mkFaceFrame(cont, "UpperLash", UDim2.fromScale(0.50, 0.08), UDim2.fromScale(1.06, 0.20), ink, 0, 0.4, 8, true)
		local lid = mkFaceFrame(cont, "HalfLid", UDim2.fromScale(0.50, 0.16), UDim2.fromScale(1.10, 0.42), Color3.fromRGB(224, 198, 178), 0, 0.1, 9, false)
		local lidLine = mkFaceFrame(lid, "LidInk", UDim2.fromScale(0.50, 0.94), UDim2.fromScale(1.0, 0.18), ink, 0, 0, 10, true)
		lidLine.BorderSizePixel = 0

		-- Closed peaceful eye arc (shown on ClosedPeaceful / Happy squint)
		local closed = mkFaceFrame(sg, "ClosedEye" .. side, UDim2.fromScale(cx, 0.49), UDim2.fromScale(0.20, 0.036), ink, (side == "L") and -6 or 6, 0.5, 11, false)
		local bag = mkFaceFrame(sg, "StressBag" .. side, UDim2.fromScale(cx, 0.61), UDim2.fromScale(0.15, 0.016), Color3.fromRGB(92, 82, 108), 0, 0.5, 3, false)
		bag.BackgroundTransparency = 0.25
		return cont, closed
	end

	buildEye("L", 0.31)
	buildEye("R", 0.69)

	-- Sculpted Brows
	mkFaceFrame(sg, "BrowL", UDim2.fromScale(0.30, 0.26), UDim2.fromScale(0.24, 0.052), browColor, 6, 0.45, 12, true)
	mkFaceFrame(sg, "BrowR", UDim2.fromScale(0.70, 0.26), UDim2.fromScale(0.24, 0.052), browColor, -6, 0.45, 12, true)

	-- Expressive Mouth with oral cavity + teeth + tongue
	local mouth = mkFaceFrame(sg, "Mouth", UDim2.fromScale(0.50, 0.75), UDim2.fromScale(0.22, 0.058), Color3.fromRGB(48, 20, 28), -2, 0.45, 12, true)
	mouth.ClipsDescendants = true
	local ms = Instance.new("UIStroke", mouth); ms.Thickness = 8; ms.Color = ink
	mkFaceFrame(mouth, "TeethTop", UDim2.fromScale(0.50, 0.14), UDim2.fromScale(0.92, 0.28), Color3.fromRGB(252, 252, 255), 0, 0.2, 13, false)
	mkFaceFrame(mouth, "Tongue", UDim2.fromScale(0.50, 0.86), UDim2.fromScale(0.66, 0.44), Color3.fromRGB(232, 106, 118), 0, 0.5, 13, false)

	-- 6 Anime Reaction Overlay Stickers
	local sweat = mkFaceFrame(sg, "SweatDrop", UDim2.fromScale(0.86, 0.22), UDim2.fromScale(0.085, 0.145), Color3.fromRGB(96, 208, 255), 6, 0.5, 15, false)
	local swSt = Instance.new("UIStroke", sweat); swSt.Thickness = 6; swSt.Color = Color3.fromRGB(26, 78, 128)
	mkFaceFrame(sweat, "SweatSpec", UDim2.fromScale(0.36, 0.34), UDim2.fromScale(0.28, 0.32), Color3.new(1, 1, 1), 0, 0.5, 16, true)

	local anger = Instance.new("Frame", sg)
	anger.Name = "AngerVein"; anger.AnchorPoint = Vector2.new(0.5, 0.5); anger.Position = UDim2.fromScale(0.84, 0.18)
	anger.Size = UDim2.fromScale(0.14, 0.14); anger.BackgroundTransparency = 1; anger.ZIndex = 16; anger.Visible = false
	mkFaceFrame(anger, "Bar1", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.82, 0.22), Color3.fromRGB(255, 58, 76), 45, 0.3, 17, true)
	mkFaceFrame(anger, "Bar2", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.82, 0.22), Color3.fromRGB(255, 58, 76), -45, 0.3, 17, true)

	local gloom = Instance.new("Frame", sg)
	gloom.Name = "GloomLines"; gloom.AnchorPoint = Vector2.new(0.5, 0); gloom.Position = UDim2.fromScale(0.5, 0.02)
	gloom.Size = UDim2.fromScale(0.88, 0.32); gloom.BackgroundColor3 = Color3.fromRGB(28, 32, 68); gloom.BackgroundTransparency = 0.45
	gloom.BorderSizePixel = 0; gloom.ZIndex = 14; gloom.Visible = false
	local gg = Instance.new("UIGradient", gloom); gg.Rotation = 90
	gg.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
	for k = 1, 7 do
		mkFaceFrame(gloom, "GL" .. k, UDim2.fromScale(k / 8, 0.45), UDim2.fromScale(0.018, 0.85), Color3.fromRGB(16, 18, 42), 0, 0, 15, true)
	end

	local tearStream = Instance.new("Frame", sg)
	tearStream.Name = "TearStream"; tearStream.Size = UDim2.fromScale(1, 1); tearStream.BackgroundTransparency = 1; tearStream.ZIndex = 15; tearStream.Visible = false
	mkFaceFrame(tearStream, "TearPoolL", UDim2.fromScale(0.31, 0.57), UDim2.fromScale(0.16, 0.055), Color3.fromRGB(122, 224, 255), 0, 0.5, 15, true)
	mkFaceFrame(tearStream, "TearPoolR", UDim2.fromScale(0.69, 0.57), UDim2.fromScale(0.16, 0.055), Color3.fromRGB(122, 224, 255), 0, 0.5, 15, true)
	mkFaceFrame(tearStream, "DropL", UDim2.fromScale(0.27, 0.68), UDim2.fromScale(0.048, 0.095), Color3.fromRGB(130, 228, 255), 0, 0.5, 16, true)
	mkFaceFrame(tearStream, "DropR", UDim2.fromScale(0.73, 0.70), UDim2.fromScale(0.048, 0.095), Color3.fromRGB(130, 228, 255), 0, 0.5, 16, true)

	local sparkle = Instance.new("Frame", sg)
	sparkle.Name = "SparkleStar"; sparkle.AnchorPoint = Vector2.new(0.5, 0.5); sparkle.Position = UDim2.fromScale(0.14, 0.20)
	sparkle.Size = UDim2.fromScale(0.14, 0.14); sparkle.BackgroundTransparency = 1; sparkle.ZIndex = 16; sparkle.Visible = false
	mkFaceFrame(sparkle, "SpH", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.95, 0.22), Color3.fromRGB(255, 220, 72), 0, 0.5, 17, true)
	mkFaceFrame(sparkle, "SpV", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.22, 0.95), Color3.fromRGB(255, 220, 72), 0, 0.5, 17, true)

	local shockPop = Instance.new("Frame", sg)
	shockPop.Name = "ShockPop"; shockPop.AnchorPoint = Vector2.new(0.5, 0.5); shockPop.Position = UDim2.fromScale(0.87, 0.18)
	shockPop.Size = UDim2.fromScale(0.16, 0.18); shockPop.BackgroundTransparency = 1; shockPop.ZIndex = 16; shockPop.Visible = false
	mkFaceFrame(shockPop, "Sh1", UDim2.fromScale(0.30, 0.50), UDim2.fromScale(0.16, 0.80), Color3.fromRGB(255, 232, 76), -18, 0.3, 17, true)
	mkFaceFrame(shockPop, "Sh2", UDim2.fromScale(0.66, 0.44), UDim2.fromScale(0.16, 0.86), Color3.fromRGB(255, 86, 78), 14, 0.3, 17, true)

	return sg
end

-- ============================================================================
-- 3. RIG REGISTRY + SMOOTH POSE-TO-POSE ACTING ENGINE
-- ============================================================================
local function wrapJoint(motor)
	if not motor or not motor:IsA("Motor6D") then return nil end
	local baseC0 = motor.C0
	local rot = baseC0 - baseC0.Position
	return {
		motor = motor, baseC0 = baseC0, rot = rot, inv = rot:Inverse(),
		curCF = CFrame.identity, curSlide = Vector3.zero,
		addCF = CFrame.identity, addSlide = Vector3.zero,
	}
end

local function applyJointFinal(j)
	if not j then return end
	local finalSlide = j.curSlide + j.addSlide
	local finalCF = j.curCF * j.addCF
	j.motor.C0 = CFrame.new(finalSlide) * j.baseC0 * (j.inv * finalCF * j.rot)
end

local function setRotSlide(j, rotCF, slideVec, dt, speed)
	if not j then return end
	local targetCF = rotCF or CFrame.identity
	local targetSlide = slideVec or Vector3.zero
	if dt == nil or dt <= 0 then
		j.curCF = targetCF
		j.curSlide = targetSlide
	else
		local alpha = math.clamp(1 - math.exp(-(speed or 14) * dt), 0, 1)
		j.curCF = j.curCF:Lerp(targetCF, alpha)
		j.curSlide = j.curSlide:Lerp(targetSlide, alpha)
	end
	applyJointFinal(j)
end

local r6RigData, beastRigData = {}, {}
for _, zone in ipairs(world:GetChildren()) do
	for _, m in ipairs(zone:GetChildren()) do
		if m:IsA("Model") then
			if m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("Torso") then
				local hrp = m:FindFirstChild("HumanoidRootPart")
				local t = m.Torso
				local head = m:FindFirstChild("Head")
				local fp = head and head:FindFirstChild("FacePlate")
				local vg = fp and fp:FindFirstChild("VectorFaceGui")
				if not vg or vg.CanvasSize.X < 512 then
					vg = buildVectorFaceV5(m)
				end
				r6RigData[m.Name] = {
					model = m, hrp = hrp, head = head,
					baseCF = hrp and hrp.CFrame or m:GetPivot(),
					vecGui = vg,
					eyeBaseHL = 0.24, eyeBaseHR = 0.24,
					eyeClosed = false,
					eyeDartOffset = Vector2.zero, nextDartT = 1.2 + math.random() * 1.4,
					blinkPeriod = 2.8 + math.random() * 1.1,
					phase = math.random() * 6.28,
					speaking = false, speakEnergy = 0.8,
					joints = {
						root = hrp and wrapJoint(hrp:FindFirstChild("RootJoint")),
						neck = wrapJoint(t:FindFirstChild("Neck")),
						rShoulder = wrapJoint(t:FindFirstChild("Right Shoulder")),
						lShoulder = wrapJoint(t:FindFirstChild("Left Shoulder")),
						rHip = wrapJoint(t:FindFirstChild("Right Hip")),
						lHip = wrapJoint(t:FindFirstChild("Left Hip")),
					},
				}
			elseif m:FindFirstChildOfClass("AnimationController") and m.PrimaryPart then
				local motors = {}
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("Motor6D") then motors[d.Name] = wrapJoint(d) end
				end
				beastRigData[m.Name] = {model = m, baseCF = m:GetPivot(), motors = motors, phase = math.random() * 6.28}
			end
		end
	end
end

-- Emotion Controller (10 V5 States + V4 Aliases)
local function setSticker(charName, stickerName, visible)
	local d = r6RigData[charName]
	if not d or not d.vecGui then return end
	local st = d.vecGui:FindFirstChild(stickerName)
	if st then st.Visible = visible and true or false end
end

local function setFaceV5(charName, emotion)
	local d = r6RigData[charName]
	if not d or not d.vecGui then return end
	local g = d.vecGui
	local eL, eR = g:FindFirstChild("EyeL"), g:FindFirstChild("EyeR")
	local cL, cR = g:FindFirstChild("ClosedEyeL"), g:FindFirstChild("ClosedEyeR")
	local bL, bR = g:FindFirstChild("BrowL"), g:FindFirstChild("BrowR")
	local bagL, bagR = g:FindFirstChild("StressBagL"), g:FindFirstChild("StressBagR")
	local mouth = g:FindFirstChild("Mouth")
	if not (eL and eR and bL and bR and mouth) then return end

	-- Backward-compatible V4 aliases
	local key = emotion
	if key == "Sinister" then key = "Smug"
	elseif key == "Shocked_Oo" then key = "Shocked"
	elseif key == "Frightful" then key = "PanicAsym"
	elseif key == "AwakenGold" then key = "Determined" end

	local irisL, irisR = eL:FindFirstChild("Iris"), eR:FindFirstChild("Iris")
	local pupilL = irisL and irisL:FindFirstChild("Pupil")
	local pupilR = irisR and irisR:FindFirstChild("Pupil")
	local lidL, lidR = eL:FindFirstChild("HalfLid"), eR:FindFirstChild("HalfLid")
	local teeth, tongue = mouth:FindFirstChild("TeethTop"), mouth:FindFirstChild("Tongue")

	-- Reset defaults
	d.eyeClosed = false
	d.eyeBaseHL, d.eyeBaseHR = 0.24, 0.24
	eL.Visible, eR.Visible = true, true
	if cL then cL.Visible = false end
	if cR then cR.Visible = false end
	if lidL then lidL.Visible = false end
	if lidR then lidR.Visible = false end
	if bagL then bagL.Visible = false end
	if bagR then bagR.Visible = false end
	if teeth then teeth.Visible = false end
	if tongue then tongue.Visible = false end
	if irisL then irisL.Size = UDim2.fromScale(0.68, 0.78) end
	if irisR then irisR.Size = UDim2.fromScale(0.68, 0.78) end
	if pupilL then pupilL.Size = UDim2.fromScale(0.50, 0.50) end
	if pupilR then pupilR.Size = UDim2.fromScale(0.50, 0.50) end
	for _, sName in ipairs({"SweatDrop", "AngerVein", "GloomLines", "TearStream", "SparkleStar", "ShockPop"}) do
		local st = g:FindFirstChild(sName)
		if st then st.Visible = false end
	end

	eL.Size = UDim2.fromScale(0.21, 0.24)
	eR.Size = UDim2.fromScale(0.21, 0.24)
	bL.Position, bR.Position = UDim2.fromScale(0.30, 0.26), UDim2.fromScale(0.70, 0.26)
	bL.Rotation, bR.Rotation = 4, -4
	mouth.Size = UDim2.fromScale(0.20, 0.055)
	mouth.Rotation = -2

	if key == "Happy" then
		bL.Rotation, bR.Rotation = -8, 8
		mouth.Size = UDim2.fromScale(0.28, 0.13); mouth.Rotation = 0
		if teeth then teeth.Visible = true end
		if tongue then tongue.Visible = true end
	elseif key == "Smug" then
		d.eyeBaseHL, d.eyeBaseHR = 0.18, 0.18
		if lidL then lidL.Visible = true end
		if lidR then lidR.Visible = true end
		bL.Rotation, bR.Rotation = 16, -10
		mouth.Size = UDim2.fromScale(0.24, 0.065); mouth.Rotation = -9
	elseif key == "Determined" then
		d.eyeBaseHL, d.eyeBaseHR = 0.20, 0.20
		bL.Rotation, bR.Rotation = 22, -22
		bL.Position, bR.Position = UDim2.fromScale(0.31, 0.29), UDim2.fromScale(0.69, 0.29)
		mouth.Size = UDim2.fromScale(0.24, 0.085); mouth.Rotation = 0
		if teeth then teeth.Visible = true end
	elseif key == "Angry" then
		d.eyeBaseHL, d.eyeBaseHR = 0.19, 0.19
		bL.Rotation, bR.Rotation = 28, -28
		bL.Position, bR.Position = UDim2.fromScale(0.32, 0.30), UDim2.fromScale(0.68, 0.30)
		mouth.Size = UDim2.fromScale(0.28, 0.15); mouth.Rotation = 0
		if teeth then teeth.Visible = true end
		if tongue then tongue.Visible = true end
		setSticker(charName, "AngerVein", true)
	elseif key == "Shocked" then
		d.eyeBaseHL, d.eyeBaseHR = 0.27, 0.27
		if irisL then irisL.Size = UDim2.fromScale(0.38, 0.44) end
		if irisR then irisR.Size = UDim2.fromScale(0.38, 0.44) end
		if pupilL then pupilL.Size = UDim2.fromScale(0.34, 0.34) end
		if pupilR then pupilR.Size = UDim2.fromScale(0.34, 0.34) end
		bL.Rotation, bR.Rotation = -18, 18
		bL.Position, bR.Position = UDim2.fromScale(0.30, 0.21), UDim2.fromScale(0.70, 0.21)
		mouth.Size = UDim2.fromScale(0.20, 0.18); mouth.Rotation = 0
		if teeth then teeth.Visible = true end
		if tongue then tongue.Visible = true end
		setSticker(charName, "ShockPop", true)
	elseif key == "PanicAsym" then
		-- Viral o_O asymmetric panic eyes
		d.eyeBaseHL, d.eyeBaseHR = 0.29, 0.21
		eL.Size = UDim2.fromScale(0.24, 0.29)
		eR.Size = UDim2.fromScale(0.19, 0.21)
		if irisL then irisL.Size = UDim2.fromScale(0.28, 0.32) end
		if irisR then irisR.Size = UDim2.fromScale(0.32, 0.36) end
		bL.Rotation, bR.Rotation = -24, 16
		bL.Position, bR.Position = UDim2.fromScale(0.30, 0.20), UDim2.fromScale(0.70, 0.25)
		mouth.Size = UDim2.fromScale(0.24, 0.16); mouth.Rotation = 6
		if teeth then teeth.Visible = true end
		setSticker(charName, "SweatDrop", true)
	elseif key == "Deadpan" then
		d.eyeBaseHL, d.eyeBaseHR = 0.18, 0.18
		if lidL then lidL.Visible = true end
		if lidR then lidR.Visible = true end
		if bagL then bagL.Visible = true end
		if bagR then bagR.Visible = true end
		bL.Rotation, bR.Rotation = 0, 0
		mouth.Size = UDim2.fromScale(0.18, 0.036); mouth.Rotation = 0
	elseif key == "SadCry" then
		d.eyeBaseHL, d.eyeBaseHR = 0.22, 0.22
		bL.Rotation, bR.Rotation = -20, 20
		bL.Position, bR.Position = UDim2.fromScale(0.31, 0.24), UDim2.fromScale(0.69, 0.24)
		mouth.Size = UDim2.fromScale(0.17, 0.085); mouth.Rotation = 6
		setSticker(charName, "TearStream", true)
	elseif key == "ClosedPeaceful" then
		d.eyeClosed = true
		eL.Visible, eR.Visible = false, false
		if cL then cL.Visible = true end
		if cR then cR.Visible = true end
		bL.Rotation, bR.Rotation = -8, 8
		mouth.Size = UDim2.fromScale(0.20, 0.048); mouth.Rotation = -4
	end
	eL.Size = UDim2.fromScale(eL.Size.X.Scale, d.eyeBaseHL)
	eR.Size = UDim2.fromScale(eR.Size.X.Scale, d.eyeBaseHR)
end
local setFace = setFaceV5 -- V4 alias

local function setMouth(charName, openAmt, wideAmt, roundAmt)
	local d = r6RigData[charName]
	if not d or not d.vecGui then return end
	local mouth = d.vecGui:FindFirstChild("Mouth")
	if not mouth then return end
	local op = math.clamp(openAmt or 0, 0, 1)
	local wd = math.clamp(wideAmt or 0, 0, 1)
	local rd = math.clamp(roundAmt or 0, 0, 1)
	local w = math.clamp(0.18 + wd * 0.12 - rd * 0.06, 0.11, 0.32)
	local h = math.clamp(0.045 + op * 0.14 + rd * 0.04, 0.04, 0.21)
	mouth.Size = UDim2.fromScale(w, h)
	local teeth = mouth:FindFirstChild("TeethTop")
	if teeth then teeth.Visible = op > 0.35 end
end

local function setTalking(charName, isSpeaking, energy)
	local d = r6RigData[charName]
	if not d then return end
	d.speaking = isSpeaking and true or false
	d.speakEnergy = energy or 0.85
end

-- R6 Slide Budgets + Honest 35% Pelvis Rule
local function clampSlide(v, maxLen)
	if not v then return Vector3.zero end
	return (v.Magnitude > maxLen) and (v.Unit * maxLen) or v
end

local function poseR6Slide(charName, spec, dt)
	local d = r6RigData[charName]
	if not d then return end
	local j = d.joints
	local turnDeg = spec.torsoTurnDeg or 0
	local pelvisFollow = spec.pelvisFollow or 0.35
	local hipCounter = math.rad(-turnDeg * (1 - pelvisFollow))

	setRotSlide(j.root, spec.rootRot or CFrame.Angles(0, math.rad(turnDeg), 0), clampSlide(spec.rootSlide, 1.5), dt)
	setRotSlide(j.neck, spec.neckRot or CFrame.identity, clampSlide(spec.neckSlide, 0.15), dt)
	setRotSlide(j.rShoulder, spec.rArmRot or CFrame.identity, clampSlide(spec.rArmSlide, 1.0), dt)
	setRotSlide(j.lShoulder, spec.lArmRot or CFrame.identity, clampSlide(spec.lArmSlide, 1.0), dt)
	setRotSlide(j.rHip, CFrame.Angles(0, hipCounter, 0) * (spec.rLegRot or CFrame.identity), clampSlide(spec.rLegSlide, 1.5), dt)
	setRotSlide(j.lHip, CFrame.Angles(0, hipCounter, 0) * (spec.lLegRot or CFrame.identity), clampSlide(spec.lLegSlide, 1.5), dt)
end

local function snapPoseR6(charName, spec)
	poseR6Slide(charName, spec, nil)
end

-- Physical Acting Easing Curves (allows true anticipation < 0 and overshoot > 1!)
local function evalActingCurve(a, curveName)
	a = math.clamp(a, 0, 1)
	if curveName == "snap_overshoot" then
		-- Fast snap into 1.14 overshoot at a~0.72 then crisp settle
		local s = 1.95
		local t = a - 1
		return 1 + (s + 1) * (t * t * t) + s * (t * t)
	elseif curveName == "anticipation_hit" then
		-- Pull back -0.16 over [0..0.22], explode forward [0.22..0.58], micro-recoil settle [0.58..1]
		if a < 0.22 then
			local u = a / 0.22
			return -0.16 * math.sin(u * math.pi * 0.5)
		elseif a < 0.58 then
			local u = (a - 0.22) / 0.36
			return -0.16 + 1.28 * (u * u * u)
		else
			local u = (a - 0.58) / 0.42
			return 1.12 - 0.12 * (1 - (1 - u) * (1 - u))
		end
	elseif curveName == "heavy_settle" then
		local base = 1 - (1 - a) ^ 3.2
		local bounce = math.sin(a * math.pi * 2.5) * math.exp(-4.0 * a) * 0.08
		return base + bounce
	elseif curveName == "smooth_drama" then
		return TweenService:GetValue(a, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	end
	return a
end

-- Unclamped CFrame rotation interpolation supporting true anticipation/overshoot!
local function slerpCFrameUnclamped(cfA, cfB, t)
	local aCF = cfA or CFrame.identity
	local bCF = cfB or CFrame.identity
	local delta = aCF:Inverse() * bCF
	local axis, angle = delta:ToAxisAngle()
	if math.abs(angle) < 1e-5 then return aCF end
	return aCF * CFrame.fromAxisAngle(axis, angle * t)
end

local function lerpVecUnclamped(vA, vB, t)
	local a = vA or Vector3.zero
	local b = vB or Vector3.zero
	return a + (b - a) * t
end

local function tweenPoseR6(charName, poseA, poseB, alpha, curveName, dt)
	local t = evalActingCurve(alpha, curveName or "snap_overshoot")
	local turnA, turnB = poseA.torsoTurnDeg or 0, poseB.torsoTurnDeg or 0
	local pelvA, pelvB = poseA.pelvisFollow or 0.35, poseB.pelvisFollow or 0.35
	local blended = {
		torsoTurnDeg = turnA + (turnB - turnA) * t,
		pelvisFollow = math.clamp(pelvA + (pelvB - pelvA) * math.clamp(alpha, 0, 1), 0, 1),
		rootRot = slerpCFrameUnclamped(poseA.rootRot or CFrame.Angles(0, math.rad(turnA), 0), poseB.rootRot or CFrame.Angles(0, math.rad(turnB), 0), t),
		rootSlide = lerpVecUnclamped(poseA.rootSlide, poseB.rootSlide, t),
		neckRot = slerpCFrameUnclamped(poseA.neckRot, poseB.neckRot, t),
		neckSlide = lerpVecUnclamped(poseA.neckSlide, poseB.neckSlide, t),
		rArmRot = slerpCFrameUnclamped(poseA.rArmRot, poseB.rArmRot, t),
		rArmSlide = lerpVecUnclamped(poseA.rArmSlide, poseB.rArmSlide, t),
		lArmRot = slerpCFrameUnclamped(poseA.lArmRot, poseB.lArmRot, t),
		lArmSlide = lerpVecUnclamped(poseA.lArmSlide, poseB.lArmSlide, t),
		rLegRot = slerpCFrameUnclamped(poseA.rLegRot, poseB.rLegRot, t),
		rLegSlide = lerpVecUnclamped(poseA.rLegSlide, poseB.rLegSlide, t),
		lLegRot = slerpCFrameUnclamped(poseA.lLegRot, poseB.lLegRot, t),
		lLegSlide = lerpVecUnclamped(poseA.lLegSlide, poseB.lLegSlide, t),
	}
	poseR6Slide(charName, blended, dt)
end

-- Always-On Additive Living Idle + Asymmetric Talking Gestures
local function clearAdditiveRig(charName)
	local d = r6RigData[charName]
	if not d then return end
	for _, j in pairs(d.joints) do
		j.addCF = CFrame.identity
		j.addSlide = Vector3.zero
		applyJointFinal(j)
	end
end

local function applyLivingIdle(charName, tNow, intensity)
	local d = r6RigData[charName]
	if not d then return end
	local k = intensity or 1.0
	local ph = d.phase
	local j = d.joints
	if j.root then
		j.root.addSlide = Vector3.new(0, math.sin(tNow * 2.4 + ph) * 0.045 * k, 0)
		j.root.addCF = CFrame.Angles(0, 0, math.rad(math.sin(tNow * 1.2 + ph) * 1.2 * k))
		applyJointFinal(j.root)
	end
	if j.neck then
		j.neck.addCF = CFrame.Angles(math.rad(math.sin(tNow * 1.5 + ph) * 1.6 * k), math.rad(math.sin(tNow * 1.1 + ph) * 2.5 * k), 0)
		applyJointFinal(j.neck)
	end
	local sRoll = math.rad(1.8 * math.sin(tNow * 2.4 + ph - 0.5) * k)
	if j.rShoulder then j.rShoulder.addCF = CFrame.Angles(0, 0, sRoll); applyJointFinal(j.rShoulder) end
	if j.lShoulder then j.lShoulder.addCF = CFrame.Angles(0, 0, -sRoll); applyJointFinal(j.lShoulder) end
end

local function applyTalkGesture(charName, tNow, energy, speakingBool)
	local d = r6RigData[charName]
	if not d then return end
	d.speaking = speakingBool and true or false
	if not speakingBool then return end
	local e = energy or 1.0
	local ph = d.phase
	local j = d.joints
	-- Asymmetric cadence down-nod + dominant/secondary forearm gesture with inward slide
	local nodRaw = math.sin(tNow * 6.8 + ph)
	local nod = (nodRaw > 0 and (nodRaw * nodRaw) or (nodRaw * 0.45)) * math.rad(7.5 * e)
	if j.neck then
		j.neck.addCF = j.neck.addCF * CFrame.Angles(-nod, math.rad(math.sin(tNow * 2.7 + ph) * 4.0 * e), 0)
		applyJointFinal(j.neck)
	end
	local domWave = math.max(0, math.sin(tNow * 3.8 + ph))
	local secWave = math.max(0, math.sin(tNow * 3.8 + ph + 1.4)) * 0.45
	if j.rShoulder then
		j.rShoulder.addCF = j.rShoulder.addCF * CFrame.Angles(math.rad(36 * domWave * e), math.rad(-14 * domWave * e), math.rad(-10 * domWave * e))
		j.rShoulder.addSlide = Vector3.new(-0.22 * domWave * e, 0.04 * domWave * e, -0.28 * domWave * e)
		applyJointFinal(j.rShoulder)
	end
	if j.lShoulder then
		j.lShoulder.addCF = j.lShoulder.addCF * CFrame.Angles(math.rad(28 * secWave * e), math.rad(12 * secWave * e), math.rad(8 * secWave * e))
		j.lShoulder.addSlide = Vector3.new(0.18 * secWave * e, 0.02 * secWave * e, -0.20 * secWave * e)
		applyJointFinal(j.lShoulder)
	end
end

local function applyImpactKnockback(charName, dirVec, alpha, style, dt)
	local a = math.clamp(alpha, 0, 1)
	local mode = style or "stagger"
	if mode == "slam_squash" then
		local drop = (a < 0.25) and (a / 0.25) or (a < 0.42 and 1.0 or (1.0 - 0.65 * ((a - 0.42) / 0.58)))
		poseR6Slide(charName, {
			rootRot = CFrame.Angles(math.rad(-26 * drop), 0, 0),
			rootSlide = Vector3.new(0, -0.85 * drop, 0),
			neckRot = CFrame.Angles(math.rad(18 * drop), 0, 0),
			rArmRot = CFrame.Angles(math.rad(45 * drop), 0, math.rad(28 * drop)),
			lArmRot = CFrame.Angles(math.rad(45 * drop), 0, math.rad(-28 * drop)),
			rLegRot = CFrame.Angles(math.rad(28 * drop), 0, 0),
			rLegSlide = Vector3.new(0, 0.72 * drop, -0.22 * drop),
			lLegRot = CFrame.Angles(math.rad(-22 * drop), 0, 0),
			lLegSlide = Vector3.new(0, 0.45 * drop, 0.25 * drop),
		}, dt)
	else
		-- Stagger: head snaps back first, torso pitches back & skids, knee-drop recovery
		local headSnap = math.sin(math.clamp(a / 0.35, 0, 1) * math.pi)
		local bodyWave = math.sin(math.clamp((a - 0.08) / 0.65, 0, 1) * math.pi)
		local push = (dirVec and dirVec.Magnitude > 0) and dirVec.Unit or Vector3.new(0, 0, 1)
		poseR6Slide(charName, {
			rootRot = CFrame.Angles(math.rad(28 * bodyWave), math.rad(-16 * bodyWave), 0),
			rootSlide = clampSlide(push * (1.25 * bodyWave) + Vector3.new(0, -0.45 * math.clamp((a - 0.45) / 0.55, 0, 1), 0), 1.5),
			neckRot = CFrame.Angles(math.rad(34 * headSnap), 0, 0),
			rArmRot = CFrame.Angles(math.rad(115 * bodyWave), 0, math.rad(38 * bodyWave)),
			lArmRot = CFrame.Angles(math.rad(95 * bodyWave), 0, math.rad(-42 * bodyWave)),
			rLegRot = CFrame.Angles(math.rad(-24 * bodyWave), 0, 0),
			lLegRot = CFrame.Angles(math.rad(32 * bodyWave), 0, 0),
		}, dt)
	end
end

-- ============================================================================
-- 4. PRO CAMERA GRAMMAR ENGINE
-- ============================================================================
local function camWorld(p1, l1, p2, l2, a)
	local sm = TweenService:GetValue(math.clamp(a, 0, 1), Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	return CFrame.lookAt(p1:Lerp(p2, sm), l1:Lerp(l2, sm))
end

local function dutchTilt(cf, deg)
	return cf * CFrame.Angles(0, 0, math.rad(deg or 0))
end

local function handheldNoise(tNow, amp, freq)
	local a = amp or 0.035
	local f = freq or 1.0
	local nx = (math.sin(tNow * 1.7 * f) + 0.5 * math.sin(tNow * 3.9 * f)) * a
	local ny = (math.cos(tNow * 1.3 * f) + 0.45 * math.cos(tNow * 3.1 * f)) * a * 0.72
	return Vector3.new(nx, ny, 0)
end

local function crashZoom(baseCF, baseFov, targetFov, a, hitFrac)
	local hf = hitFrac or 0.35
	if a < hf then return baseCF, baseFov, 0 end
	local u = math.clamp((a - hf) / 0.14, 0, 1)
	local snap = 1 - (1 - u) ^ 4
	local fov = baseFov + (targetFov - baseFov) * snap
	local shake = 0.22 * math.exp(-14 * math.max(0, a - hf))
	return baseCF, fov, shake
end

local function fovPunch(baseFov, deltaFov, a, hitFrac, durFrac)
	local hf = hitFrac or 0.30
	local df = durFrac or 0.25
	if a < hf or a > hf + df then return baseFov end
	local u = (a - hf) / df
	local env = (u < 0.22) and (u / 0.22) or math.exp(-5.5 * (u - 0.22))
	return baseFov + deltaFov * env
end

local function whipPan(cfA, cfB, a, startFrac, durFrac)
	local sf = startFrac or 0.42
	local df = durFrac or 0.14
	if a <= sf then return cfA end
	if a >= sf + df then return cfB end
	local u = TweenService:GetValue((a - sf) / df, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	return cfA:Lerp(cfB, u)
end

local function frameForegroundOTS(subjectPos, shoulderPos, backDist, sideOffset, heightOffset)
	local dir = (subjectPos - shoulderPos)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	local fwd = (flat.Magnitude > 0.01) and flat.Unit or Vector3.new(0, 0, -1)
	local right = fwd:Cross(Vector3.yAxis).Unit
	local camPos = shoulderPos - fwd * (backDist or 4.5) + right * (sideOffset or 1.45) + Vector3.new(0, heightOffset or 0.65, 0)
	return CFrame.lookAt(camPos, subjectPos + Vector3.new(0, 0.25, 0))
end

local function focusOnCharacter(charName, camCF, inFocusRadius, farIntensity, dt)
	local d = r6RigData[charName]
	if not d or not d.head then return end
	local dist = (camCF.Position - d.head.Position).Magnitude
	setRackFocus(dist, inFocusRadius or 7.5, farIntensity or 0.40, 0.0, dt)
end

-- ============================================================================
-- 5. SLEEK ANIMATED OVERHEAD PILL BADGES & DIEGETIC COUNTERS (No Black Slabs!)
-- ============================================================================
local BADGE_COLORS = {
	blue = Color3.fromRGB(92, 196, 255),
	gold = Color3.fromRGB(255, 214, 72),
	danger = Color3.fromRGB(255, 82, 74),
	pass = Color3.fromRGB(76, 250, 168),
	purple = Color3.fromRGB(206, 134, 255),
}

local badgeFolder = Workspace:FindFirstChild("V5_Badges") or Instance.new("Folder", Workspace)
badgeFolder.Name = "V5_Badges"
local badges = {}

local function createBadge(id, targetOrPos, text, opts)
	if badges[id] and badges[id].part then badges[id].part:Destroy() end
	local o = opts or {}
	local accent = (typeof(o.color) == "Color3") and o.color or (BADGE_COLORS[o.color or "gold"] or BADGE_COLORS.gold)
	local baseW, baseH = o.width or 3.6, o.height or 1.35

	local part = Instance.new("Part")
	part.Name = "PillBadge_" .. id
	part.Size = Vector3.new(baseW, baseH, 0.04)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.Parent = badgeFolder

	local container
	if o.useBillboard == true then
		local bb = Instance.new("BillboardGui", part)
		bb.Name = "BadgeGui"
		bb.Size = UDim2.fromOffset(o.pxW or 260, o.pxH or 96)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		container = bb
	else
		-- Camera-facing FixedSize SurfaceGui (100% reliable in MCP screen_capture & video_capture!)
		local sg = Instance.new("SurfaceGui", part)
		sg.Name = "BadgeGui"
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.CanvasSize = Vector2.new(512, 192)
		sg.LightInfluence = 0
		sg.Brightness = 1.0
		sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		container = sg
	end

	local pill = Instance.new("Frame", container)
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.fromScale(0.92, 0.84)
	pill.BackgroundColor3 = Color3.fromRGB(16, 18, 28)
	pill.BackgroundTransparency = 0.24
	pill.BorderSizePixel = 0
	local corner = Instance.new("UICorner", pill); corner.CornerRadius = UDim.new(0.45, 0)
	local stroke = Instance.new("UIStroke", pill); stroke.Thickness = 8; stroke.Color = accent; stroke.Transparency = 0.05
	local grad = Instance.new("UIGradient", pill); grad.Rotation = 90
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 36, 56)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 14, 22)),
	})

	local lbl = Instance.new("TextLabel", pill)
	lbl.Name = "Label"
	lbl.Size = UDim2.fromScale(0.92, 0.86)
	lbl.Position = UDim2.fromScale(0.04, 0.07)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextStrokeTransparency = 0.15
	lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
	lbl.Text = text or ""

	local sc = Instance.new("UIScale", pill)
	sc.Scale = (o.visible == false) and 0.001 or 1.0

	badges[id] = {
		part = part, pill = pill, stroke = stroke, label = lbl, uiScale = sc,
		target = targetOrPos, offset = o.offset or Vector3.new(0, 2.35, 0),
		visible = (o.visible ~= false),
		popStart = -10, popDur = 0.22, bumpStart = -10,
		counter = nil,
	}
	pill.Visible = badges[id].visible
	return badges[id]
end

local function popBadge(id, newText, colorKey)
	local b = badges[id]
	if not b then return end
	if newText ~= nil then b.label.Text = tostring(newText) end
	if colorKey then
		b.stroke.Color = (typeof(colorKey) == "Color3") and colorKey or (BADGE_COLORS[colorKey] or b.stroke.Color)
	end
	b.visible = true
	b.pill.Visible = true
	b.popStart = os.clock()
end

local function hideBadge(id)
	local b = badges[id]
	if not b then return end
	b.visible = false
	b.pill.Visible = false
end

local function updateCounter(id, fromVal, toVal, duration, prefix, suffix, colorKey)
	local b = badges[id]
	if not b then return end
	if colorKey then
		b.stroke.Color = (typeof(colorKey) == "Color3") and colorKey or (BADGE_COLORS[colorKey] or b.stroke.Color)
	end
	b.visible = true
	b.pill.Visible = true
	b.counter = {
		t0 = os.clock(), dur = math.max(0.05, duration or 0.6),
		v0 = fromVal or 0, v1 = toVal or 0,
		prefix = prefix or "", suffix = suffix or "",
		lastInt = math.floor((fromVal or 0) + 0.5),
	}
end

-- ============================================================================
-- 6. VFX RULE ZERO + 3D RUBBLE CRATER (Retiring Flat Neon X-Bars!)
-- ============================================================================
local function makeTaperedBeam(parent, p0, p1, w0, w1, color)
	local a0 = Instance.new("Attachment", parent); a0.WorldPosition = p0
	local a1 = Instance.new("Attachment", parent); a1.WorldPosition = p1
	local b = Instance.new("Beam", parent)
	b.Attachment0, b.Attachment1 = a0, a1
	b.Width0, b.Width1 = w0 or 0.28, w1 or 0.08
	b.Color = ColorSequence.new(color or Color3.fromRGB(255, 255, 255))
	b.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.35)})
	return b, a0, a1
end

local function vanishNeonCubes(model, count, color)
	if not model then return end
	local cf = model:GetPivot()
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then p.Transparency = 1 end
	end
	for i = 1, (count or 14) do
		local c = Instance.new("Part")
		c.Anchored, c.CanCollide = true, false
		c.Material = Enum.Material.Neon
		c.Color = color or Color3.fromRGB(255, 210, 75)
		c.Size = Vector3.new(0.65, 0.65, 0.65)
		c.CFrame = cf * CFrame.new(math.random(-2, 2), math.random(-2, 3), math.random(-2, 2))
		c.Parent = Workspace
		local goalCF = c.CFrame * CFrame.new(0, math.random(2, 5), 0) * CFrame.Angles(math.random(), math.random(), 0)
		TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.02, 0.02, 0.02), CFrame = goalCF,
		}):Play()
		Debris:AddItem(c, 0.5)
	end
end

-- User Law #1 + Playbook: Zero-Z-Fight staggered 3D Slate/Basalt rubble crater + dust burst
local function spawnRubbleCrater(centerPos, floorTopY, radius, shardCount)
	local folder = Instance.new("Folder", Workspace)
	folder.Name = "V5_Crater"
	local n = shardCount or 10
	local rad = radius or 3.2
	local baseY = (floorTopY or centerPos.Y) + 0.12

	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + (math.random() - 0.5) * 0.25
		local len = rad * (0.65 + math.random() * 0.45)
		local shard = Instance.new("Part")
		shard.Name = "CrackShard_" .. i
		shard.Anchored, shard.CanCollide = true, false
		shard.Material = Enum.Material.Slate
		shard.Color = Color3.fromRGB(36, 38, 44)
		shard.Size = Vector3.new(0.24 + math.random() * 0.22, 0.08, len)
		-- Stagger sibling Y by 0.008 * i so intersecting shards NEVER Z-fight!
		local yStagger = baseY + 0.008 * i
		shard.CFrame = CFrame.new(centerPos.X, yStagger, centerPos.Z) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -len * 0.45)
		shard.Parent = folder

		local rubble = Instance.new("Part")
		rubble.Name = "Rubble_" .. i
		rubble.Anchored, rubble.CanCollide = true, false
		rubble.Material = Enum.Material.Basalt
		rubble.Color = Color3.fromRGB(64, 66, 74)
		local rs = 0.28 + math.random() * 0.42
		rubble.Size = Vector3.new(rs * 1.3, rs * 0.75, rs)
		local d = rad * (0.55 + math.random() * 0.5)
		rubble.CFrame = CFrame.new(centerPos.X + math.cos(ang) * d, baseY + rs * 0.35, centerPos.Z + math.sin(ang) * d)
			* CFrame.Angles(math.random(-30, 30) * 0.017, ang, math.random(-25, 25) * 0.017)
		rubble.Parent = folder
	end

	-- One-shot non-emissive toon dust ring (VFX Rule Zero: LightEmission = 0!)
	local emitterPart = Instance.new("Part")
	emitterPart.Anchored, emitterPart.CanCollide, emitterPart.Transparency = true, false, 1
	emitterPart.Size = Vector3.new(0.4, 0.4, 0.4)
	emitterPart.CFrame = CFrame.new(centerPos.X, baseY + 0.2, centerPos.Z)
	emitterPart.Parent = folder
	local dust = Instance.new("ParticleEmitter", emitterPart)
	dust.LightEmission = 0
	dust.Color = ColorSequence.new(Color3.fromRGB(165, 162, 158))
	dust.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 2.8)})
	dust.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1)})
	dust.Lifetime = NumberRange.new(0.45, 0.85)
	dust.Speed = NumberRange.new(6, 13)
	dust.SpreadAngle = Vector2.new(85, 85)
	dust.Drag = 4
	dust.Rate = 0
	dust:Emit(22)
	return folder
end

-- ============================================================================
-- 7. HUD + 9:16 SAFE GUIDE + TIKTOK SAFE BOX (x:120..900, y:240..1260)
-- ============================================================================
local gui = Instance.new("ScreenGui", playerGui)
gui.Name = "DirectorGuiV5"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false

local guideFrame = Instance.new("Frame", gui)
guideFrame.AnchorPoint = Vector2.new(0.5, 0.5); guideFrame.Position = UDim2.fromScale(0.5, 0.5)
guideFrame.Size = UDim2.fromScale(1, 1); guideFrame.BackgroundTransparency = 1
local gr = Instance.new("UIAspectRatioConstraint", guideFrame)
gr.AspectRatio = 9 / 16
gr.AspectType = Enum.AspectType.FitWithinMaxSize
gr.DominantAxis = Enum.DominantAxis.Height
local gs = Instance.new("UIStroke", guideFrame); gs.Thickness = 2; gs.Color = Color3.fromRGB(255, 220, 90); gs.Transparency = 0.25

local tiktokBox = Instance.new("Frame", guideFrame)
tiktokBox.Position = UDim2.fromScale(120 / 1080, 240 / 1920)
tiktokBox.Size = UDim2.fromScale(780 / 1080, 1020 / 1920)
tiktokBox.BackgroundTransparency = 1
local ts = Instance.new("UIStroke", tiktokBox); ts.Thickness = 1.5; ts.Color = Color3.fromRGB(76, 250, 168); ts.Transparency = 0.35

local hintLabel = Instance.new("TextLabel", gui)
hintLabel.Position = UDim2.fromOffset(16, 16); hintLabel.Size = UDim2.fromOffset(560, 32)
hintLabel.BackgroundColor3 = Color3.new(0, 0, 0); hintLabel.BackgroundTransparency = 0.35
hintLabel.TextColor3 = Color3.new(1, 1, 1); hintLabel.Font = Enum.Font.GothamBold; hintLabel.TextSize = 13
hintLabel.Text = "V5 Engine | [V] 9:16 + TikTok Safe Box | [H] HUD | [R] Replay | [Space] Pause"

local blackFade = Instance.new("Frame", gui)
blackFade.Size = UDim2.fromScale(1, 1); blackFade.BackgroundColor3 = Color3.new(0, 0, 0); blackFade.BackgroundTransparency = 1

-- ============================================================================
-- 8. EXAMPLE SHOTS TABLE (Replace with episode shots)
-- ============================================================================
local shots = {
	{
		name = "S01_V5ProHook", zone = "Zone1", lighting = "DaylightCinema",
		duration = 2.0, fov = 54, shake = 0.02, handheld = 0.028,
		onStart = function()
			-- Atomic pre-shot pose/face/badge setup runs BEFORE frame 1!
		end,
		run = function(a, t, dt)
			local baseCF = camWorld(Vector3.new(0, 5.2, -13.5), Vector3.new(0, 4.1, 0), Vector3.new(1.4, 5.0, -10.8), Vector3.new(0, 4.1, 0), a)
			local cf, fov, sh = crashZoom(dutchTilt(baseCF, 4 * a), 54, 38, a, 0.55)
			return cf, fov, sh
		end,
	},
}

-- ============================================================================
-- 9. RENDERSTEPPED LOOP: CAMERA LOCK + MICRO-LIFE FACES + PILL BADGES
-- ============================================================================
local activeCamCF = CFrame.new(0, 6, -18)
local activeFov, activeShake, activeHandheld, simTime = 54, 0, 0.02, 0
local paused, restartReq = false, false
local hudVisible, guideVisible = true, true

RunService:BindToRenderStep("DirectorCameraLockV5", Enum.RenderPriority.Camera.Value + 10, function(dt)
	simTime += dt
	local cam = Workspace.CurrentCamera
	if cam then
		if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
		local sway = handheldNoise(simTime, activeHandheld, 1.0)
		local sh = activeShake > 0 and Vector3.new(math.sin(simTime * 19) * activeShake * 0.58, math.cos(simTime * 15) * activeShake * 0.42, 0) or Vector3.zero
		local finalCF = activeCamCF * CFrame.new(sway + sh)
		if Lighting:GetAttribute("Rotate90HD") == true then
			cam.CFrame = finalCF * CFrame.Angles(0, 0, math.rad(90))
			cam.Focus = finalCF
			cam.FieldOfView = math.deg(2 * math.atan(math.tan(math.rad(activeFov * 0.5)) * (9 / 16)))
		else
			cam.CFrame = finalCF
			cam.Focus = finalCF
			cam.FieldOfView = activeFov
		end

		-- Update camera-facing translucent Pill Badges + Spring Scale + Live Counters
		local now = os.clock()
		for _, b in pairs(badges) do
			if b.visible and b.part then
				local worldPos
				if typeof(b.target) == "Vector3" then
					worldPos = b.target + b.offset
				elseif typeof(b.target) == "Instance" then
					if b.target:IsA("BasePart") then worldPos = b.target.Position + b.offset
					elseif b.target:IsA("Model") then worldPos = b.target:GetPivot().Position + b.offset end
				elseif typeof(b.target) == "string" and r6RigData[b.target] and r6RigData[b.target].head then
					worldPos = r6RigData[b.target].head.Position + b.offset
				end
				if worldPos then
					b.part.CFrame = CFrame.lookAt(worldPos, finalCF.Position)
				end

				-- Spring scale entrance (0.2 -> 1.15 -> 1.0)
				local sc = 1.0
				local pAge = now - b.popStart
				if pAge >= 0 and pAge < b.popDur then
					local u = pAge / b.popDur
					sc = 0.2 + 0.8 * evalActingCurve(u, "snap_overshoot")
				end
				-- Counter tick + 1.12x bump
				if b.counter then
					local c = b.counter
					local u = math.clamp((now - c.t0) / c.dur, 0, 1)
					local val = math.floor(c.v0 + (c.v1 - c.v0) * TweenService:GetValue(u, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) + 0.5)
					if val ~= c.lastInt then
						c.lastInt = val
						b.bumpStart = now
					end
					b.label.Text = c.prefix .. tostring(val) .. c.suffix
					if u >= 1 then b.counter = nil end
				end
				local bAge = now - b.bumpStart
				if bAge >= 0 and bAge < 0.10 then
					sc *= (1.0 + 0.12 * math.sin((bAge / 0.10) * math.pi))
				end
				b.uiScale.Scale = math.max(0.01, sc)
			end
		end
	end

	-- Micro-Life Face Engine: Squash-Stretch Blink + Eye-Dart Saccades + Sticker Motion + Procedural Speech
	for _, d in pairs(r6RigData) do
		if d.vecGui then
			local eL, eR = d.vecGui:FindFirstChild("EyeL"), d.vecGui:FindFirstChild("EyeR")
			if eL and eR and not d.eyeClosed then
				local cyc = (simTime + d.phase) % d.blinkPeriod
				local mult = 1.0
				if cyc > d.blinkPeriod - 0.14 then
					local u = (cyc - (d.blinkPeriod - 0.14)) / 0.14
					if u < 0.42 then mult = 1.0 - 0.94 * (u / 0.42)
					elseif u < 0.78 then mult = 0.06 + 1.02 * ((u - 0.42) / 0.36)
					else mult = 1.08 - 0.08 * ((u - 0.78) / 0.22) end
				end
				eL.Size = UDim2.fromScale(eL.Size.X.Scale, (d.eyeBaseHL or 0.24) * mult)
				eR.Size = UDim2.fromScale(eR.Size.X.Scale, (d.eyeBaseHR or 0.24) * mult)

				-- Subtle Eye-Dart Saccades every 1.2-2.4s
				if simTime >= d.nextDartT then
					d.nextDartT = simTime + 1.2 + math.random() * 1.2
					d.eyeDartOffset = Vector2.new((math.random() - 0.5) * 0.05, (math.random() - 0.5) * 0.03)
				end
				local irisL, irisR = eL:FindFirstChild("Iris"), eR:FindFirstChild("Iris")
				if irisL and irisR then
					local pGoal = UDim2.fromScale(0.50 + d.eyeDartOffset.X, 0.52 + d.eyeDartOffset.Y)
					irisL.Position = irisL.Position:Lerp(pGoal, math.clamp(dt * 12, 0, 1))
					irisR.Position = irisR.Position:Lerp(pGoal, math.clamp(dt * 12, 0, 1))
				end
			end

			-- Animate active anime stickers
			local sweat = d.vecGui:FindFirstChild("SweatDrop")
			if sweat and sweat.Visible then
				sweat.Position = UDim2.fromScale(0.86, 0.20 + ((simTime * 0.14) % 0.08))
			end
			local anger = d.vecGui:FindFirstChild("AngerVein")
			if anger and anger.Visible then
				local p = 0.14 * (1.0 + 0.15 * math.sin(simTime * 14))
				anger.Size = UDim2.fromScale(p, p)
			end
			local sparkle = d.vecGui:FindFirstChild("SparkleStar")
			if sparkle and sparkle.Visible then
				sparkle.Rotation = (simTime * 90) % 360
			end
			if d.speaking then
				local openAmt = math.abs(math.sin(simTime * 14 + d.phase) * math.cos(simTime * 5.3)) * (d.speakEnergy or 0.85)
				setMouth(d.model.Name, openAmt, openAmt * 0.4, 0.1)
			end
		end
	end
end)

-- ============================================================================
-- 10. CONTROLS + BATCH CAPTURE PROTOCOL (All V4 Safeguards Preserved!)
-- ============================================================================
UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.V then guideVisible = not guideVisible; guideFrame.Visible = guideVisible
	elseif input.KeyCode == Enum.KeyCode.H then hudVisible = not hudVisible; hintLabel.Visible = hudVisible
	elseif input.KeyCode == Enum.KeyCode.Space then paused = not paused
	elseif input.KeyCode == Enum.KeyCode.R then restartReq = true; paused = false end
end)

-- Connect CutsceneJump EARLY before AutoBatchStart check so triggers never miss!
local pendingJump, pendingBatchEnd = nil, nil
Lighting:GetAttributeChangedSignal("CutsceneJump"):Connect(function()
	local idx = Lighting:GetAttribute("CutsceneJump")
	if typeof(idx) == "number" and idx >= 1 and idx <= #shots then
		pendingJump = math.floor(idx)
		local bEnd = Lighting:GetAttribute("CutsceneBatchEnd")
		pendingBatchEnd = (typeof(bEnd) == "number") and math.clamp(math.floor(bEnd), pendingJump, #shots) or nil
		Lighting:SetAttribute("BatchDone", false)
		restartReq = true; paused = false
		Lighting:SetAttribute("CutsceneJump", nil)
	end
end)

local autoStart = Lighting:GetAttribute("AutoBatchStart")
if autoStart == 0 then
	blackFade.BackgroundTransparency = 0
	guideFrame.Visible = false
	hintLabel.Visible = false
	while not pendingJump do task.wait(0.05) end
elseif typeof(autoStart) == "number" and autoStart >= 1 and autoStart <= #shots then
	pendingJump = math.floor(autoStart)
	local autoEnd = Lighting:GetAttribute("AutoBatchEnd")
	pendingBatchEnd = (typeof(autoEnd) == "number") and math.clamp(math.floor(autoEnd), pendingJump, #shots) or pendingJump
end

local DEFAULT_SETTLE_SEC = 0.70 -- User Law #6: 3D ShadowMap/GI/Auto-Exposure warm-up under black slate before Frame 1!
local currentZone = nil

while true do
	local startIdx = pendingJump or 1
	local endIdx = pendingBatchEnd or #shots
	local isBatchMode = (pendingBatchEnd ~= nil)
	pendingJump, pendingBatchEnd, restartReq = nil, nil, false

	if isBatchMode then
		Lighting:SetAttribute("BatchDone", false)
		hintLabel.Visible = false; guideFrame.Visible = false
		blackFade.BackgroundTransparency = 0
		pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level21 end)
	end

	for idx = startIdx, endIdx do
		local shot = shots[idx]
		if restartReq then break end

		-- V5.1 Law #6: Pre-Shot Lighting & Zone Settle (eliminates cut-in dark/bright lighting pop-in!)
		local needsSettle = isBatchMode and (shot.settleSec ~= 0)
		local lightChanged = (shot.lighting ~= nil and shot.lighting ~= currentLightingPreset)
		local zoneChanged = (shot.zone ~= nil and shot.zone ~= currentZone)
		if needsSettle then
			blackFade.BackgroundTransparency = 0
		end
		if shot.lighting and (lightChanged or idx == startIdx) then
			applyLightingV5(shot.lighting, shot.lightingOverrides)
		end
		currentZone = shot.zone or currentZone
		activeFov = shot.fov or 54
		activeShake = shot.shake or 0
		activeHandheld = (shot.handheld ~= nil) and shot.handheld or 0.02
		if shot.onStart then shot.onStart() end
		Lighting:SetAttribute("CurrentShotIndex", idx)

		-- Snap camera & pose to Frame 0 BEFORE revealing the shot, then bake 3D lighting under black slate!
		local initCF, initFov, initShake = shot.run(0, simTime, 0)
		if initCF then activeCamCF = initCF end
		if initFov then activeFov = initFov end
		if initShake ~= nil then activeShake = (shot.shake or 0) + initShake end

		if needsSettle then
			local settleDur = shot.settleSec or ((lightChanged or zoneChanged or idx == startIdx) and DEFAULT_SETTLE_SEC or 0.45)
			local settled = 0
			while settled < settleDur do
				if restartReq then break end
				local dt = RunService.RenderStepped:Wait()
				settled += dt
				-- Keep Frame-0 camera/pose locked while Roblox ShadowMap + Voxel GI + Exposure settle 100%
				local sCF, sFov = shot.run(0, simTime, 0)
				if sCF then activeCamCF = sCF end
				if sFov then activeFov = sFov end
			end
			if restartReq then break end
			blackFade.BackgroundTransparency = 1
		end

		local elapsed = 0
		while elapsed < shot.duration do
			if restartReq then break end
			local dt = RunService.RenderStepped:Wait()
			if not paused then
				elapsed += dt
				local a = math.clamp(elapsed / shot.duration, 0, 1)
				local cf, optFov, optShake = shot.run(a, simTime, dt)
				if cf then activeCamCF = cf end
				if optFov then activeFov = optFov end
				if optShake ~= nil then activeShake = (shot.shake or 0) + optShake end
			end
		end

		if isBatchMode then
			blackFade.BackgroundTransparency = 0
		end
	end

	if isBatchMode then
		blackFade.BackgroundTransparency = 0
		if not restartReq then Lighting:SetAttribute("BatchDone", true) end
		while not restartReq do task.wait(0.05) end
		blackFade.BackgroundTransparency = 1
	end
end
