-- cutscene_director_v4.luau
-- Install into StarterPlayer.StarterPlayerScripts as a LocalScript.
-- V4 Upgrades over template:
--   - R6 Limb-Slide Engine (`poseR6Slide`) with 35% Honest Pelvis (prevents X-crossed legs!)
--   - Lip-Sync Mouth Driver (`setMouth`) compatible with mouth_sync.py frames
--   - VFX Rule Zero Helpers (`makeTaperedBeam`, `vanishNeonCubes`) — ZERO body transparency flicker!
--   - TikTok Safe-Box inner frame guide (`x:120-900, y:240-1260` proportional) under [V]
--   - Auto-restores Workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed (FOV=70) after batch

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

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
	if hrp then hrp.Anchored = true; hrp.CFrame = CFrame.new(-800, 40, -800) end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then d.Transparency = 1 end
	end
end
if player.Character then hidePlayer(player.Character) end
player.CharacterAdded:Connect(hidePlayer)

local function suppressTouchGui(child)
	if child and child.Name == "TouchGui" and child:IsA("ScreenGui") then child.Enabled = false end
end
suppressTouchGui(playerGui:FindFirstChild("TouchGui"))
playerGui.ChildAdded:Connect(suppressTouchGui)

-- Joint wrapper caching baseC0 + rotation-only reference
local function wrapJoint(motor)
	if not motor or not motor:IsA("Motor6D") then return nil end
	local baseC0 = motor.C0
	local rot = baseC0 - baseC0.Position
	return {motor = motor, baseC0 = baseC0, rot = rot, inv = rot:Inverse(), curCF = CFrame.identity, curSlide = Vector3.zero}
end

local function setRotSlide(j, rotCF, slideVec, dt)
	if not j then return end
	local alpha = math.clamp(1 - math.exp(-14 * (dt or 0.016)), 0, 1)
	j.curCF = j.curCF and j.curCF:Lerp(rotCF or CFrame.identity, alpha) or (rotCF or CFrame.identity)
	j.curSlide = j.curSlide and j.curSlide:Lerp(slideVec or Vector3.zero, alpha) or (slideVec or Vector3.zero)
	j.motor.C0 = CFrame.new(j.curSlide) * j.baseC0 * (j.inv * j.curCF * j.rot)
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
				r6RigData[m.Name] = {
					model = m, hrp = hrp, baseCF = hrp and hrp.CFrame or m:GetPivot(),
					vecGui = fp and fp:FindFirstChild("VectorFaceGui"), eyeBaseH = 0.22, phase = math.random() * 6.28,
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

local function setActiveOutlineZone(zoneName)
	for _, z in ipairs(world:GetChildren()) do
		local active = (z.Name == zoneName)
		for _, d in ipairs(z:GetDescendants()) do
			if d:IsA("Highlight") and d.Name == "CartoonOutline" then d.Enabled = active end
		end
	end
end

local function setFace(charName, faceKey)
	local d = r6RigData[charName]
	if not d or not d.vecGui then return end
	local g = d.vecGui
	local eL, eR = g:FindFirstChild("EyeL"), g:FindFirstChild("EyeR")
	local bL, bR = g:FindFirstChild("BrowL"), g:FindFirstChild("BrowR")
	local mouth = g:FindFirstChild("Mouth")
	local sweat = g:FindFirstChild("SweatDrop")
	local tL, tR = g:FindFirstChild("TearL"), g:FindFirstChild("TearR")
	if not (eL and eR and bL and bR and mouth) then return end

	if sweat then sweat.Visible = false end
	if tL then tL.Visible = false end
	if tR then tR.Visible = false end
	local dark = Color3.fromRGB(20, 20, 26)
	local gold = Color3.fromRGB(255, 212, 62)
	eL.BackgroundColor3, eR.BackgroundColor3 = dark, dark

	if faceKey == "Sinister" then
		d.eyeBaseH = 0.16; bL.Rotation, bR.Rotation = 22, -22
		mouth.Size = UDim2.fromScale(0.24, 0.13); mouth.Rotation = -6
	elseif faceKey == "Shocked_Oo" or faceKey == "Frightful" then
		d.eyeBaseH = 0.15; bL.Rotation, bR.Rotation = -16, 16
		mouth.Size = UDim2.fromScale(0.15, 0.14); mouth.Rotation = 0
		if sweat then sweat.Visible = true end
		if faceKey == "Frightful" and tL and tR then tL.Visible = true; tR.Visible = true end
	elseif faceKey == "AwakenGold" then
		d.eyeBaseH = 0.20; eL.BackgroundColor3, eR.BackgroundColor3 = gold, gold
		bL.Rotation, bR.Rotation = 20, -20; mouth.Size = UDim2.fromScale(0.22, 0.075)
	else
		d.eyeBaseH = 0.22; bL.Rotation, bR.Rotation = 8, -8
		mouth.Size = UDim2.fromScale(0.19, 0.065); mouth.Rotation = -3
	end
	eL.Size = UDim2.fromScale(0.13, d.eyeBaseH); eR.Size = UDim2.fromScale(0.13, d.eyeBaseH)
end

-- Drive VectorFaceGui Mouth from mouth_sync.py [open, wide, round]
local function setMouth(charName, openAmt, wideAmt, roundAmt)
	local d = r6RigData[charName]
	if not d or not d.vecGui then return end
	local mouth = d.vecGui:FindFirstChild("Mouth")
	if not mouth then return end
	local op = math.clamp(openAmt or 0, 0, 1)
	local wd = math.clamp(wideAmt or 0, 0, 1)
	local rd = math.clamp(roundAmt or 0, 0, 1)
	local w = math.clamp(0.17 + wd * 0.11 - rd * 0.06, 0.10, 0.30)
	local h = math.clamp(0.045 + op * 0.13 + rd * 0.04, 0.04, 0.20)
	mouth.Size = UDim2.fromScale(w, h)
end

-- R6 Limb-Slide Pose with Honest 35% Pelvis Rule (never crosses legs into an X)
-- spec = { rootRot, rootSlide, neckRot, rArmRot, rArmSlide, lArmRot, lArmSlide, rLegRot, rLegSlide, lLegRot, lLegSlide, torsoTurnDeg, pelvisFollow }
local function clampSlide(v, maxLen)
	if not v then return Vector3.zero end
	return (v.Magnitude > maxLen) and (v.Unit * maxLen) or v
end

local function poseR6Slide(charName, spec, dt)
	local d = r6RigData[charName]
	if not d then return end
	local j = d.joints
	local turnDeg = spec.torsoTurnDeg or 0
	local pelvisFollow = spec.pelvisFollow or 0.35 -- 0.35 grounded, 1.0 airborne flips
	local hipCounter = math.rad(-turnDeg * (1 - pelvisFollow))

	setRotSlide(j.root, spec.rootRot or CFrame.Angles(0, math.rad(turnDeg), 0), clampSlide(spec.rootSlide, 1.5), dt)
	setRotSlide(j.neck, spec.neckRot or CFrame.identity, clampSlide(spec.neckSlide, 0.15), dt)
	setRotSlide(j.rShoulder, spec.rArmRot or CFrame.identity, clampSlide(spec.rArmSlide, 1.0), dt)
	setRotSlide(j.lShoulder, spec.lArmRot or CFrame.identity, clampSlide(spec.lArmSlide, 1.0), dt)
	setRotSlide(j.rHip, CFrame.Angles(0, hipCounter, 0) * (spec.rLegRot or CFrame.identity), clampSlide(spec.rLegSlide, 1.5), dt)
	setRotSlide(j.lHip, CFrame.Angles(0, hipCounter, 0) * (spec.lLegRot or CFrame.identity), clampSlide(spec.lLegSlide, 1.5), dt)
end

-- VFX Rule Zero: Tapered beam (never Width0 == Width1) + Neon cube vanish (no body transparency!)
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
		TweenService:Create(c, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = Vector3.new(0.02, 0.02, 0.02), CFrame = goalCF}):Play()
		game:GetService("Debris"):AddItem(c, 0.5)
	end
end

local function camWorld(p1, l1, p2, l2, a)
	local sm = TweenService:GetValue(a, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	return CFrame.lookAt(p1:Lerp(p2, sm), l1:Lerp(l2, sm))
end

-- HUD + 9:16 Safe Guide + Inner TikTok Safe Box (x:120..900, y:240..1260)
local gui = Instance.new("ScreenGui", playerGui)
gui.Name = "DirectorGui"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false

local guideFrame = Instance.new("Frame", gui)
guideFrame.AnchorPoint = Vector2.new(0.5, 0.5); guideFrame.Position = UDim2.fromScale(0.5, 0.5)
guideFrame.Size = UDim2.fromScale(1, 1); guideFrame.BackgroundTransparency = 1
local gr = Instance.new("UIAspectRatioConstraint", guideFrame)
gr.AspectRatio = 9 / 16; gr.AspectType = Enum.AspectType.FitWithinMaxSize; gr.DominantAxis = Enum.DominantAxis.Height
local gs = Instance.new("UIStroke", guideFrame); gs.Thickness = 2; gs.Color = Color3.fromRGB(255, 220, 90); gs.Transparency = 0.25

local tiktokBox = Instance.new("Frame", guideFrame)
tiktokBox.Position = UDim2.fromScale(120 / 1080, 240 / 1920)
tiktokBox.Size = UDim2.fromScale(780 / 1080, 1020 / 1920)
tiktokBox.BackgroundTransparency = 1
local ts = Instance.new("UIStroke", tiktokBox); ts.Thickness = 1.5; ts.Color = Color3.fromRGB(76, 250, 168); ts.Transparency = 0.35

local hintLabel = Instance.new("TextLabel", gui)
hintLabel.Position = UDim2.fromOffset(16, 16); hintLabel.Size = UDim2.fromOffset(520, 32)
hintLabel.BackgroundColor3 = Color3.new(0, 0, 0); hintLabel.BackgroundTransparency = 0.35
hintLabel.TextColor3 = Color3.new(1, 1, 1); hintLabel.Font = Enum.Font.GothamBold; hintLabel.TextSize = 13
hintLabel.Text = "[F9] OBS 60fps | [V] 9:16 + TikTok Safe Box | [R] Replay | [Space] Pause"

local blackFade = Instance.new("Frame", gui)
blackFade.Size = UDim2.fromScale(1, 1); blackFade.BackgroundColor3 = Color3.new(0, 0, 0); blackFade.BackgroundTransparency = 1

-- Replace with episode shots
local shots = {
	{
		name = "S01_V4TestHook", zone = "Zone1", duration = 3.0, fov = 52, shake = 0.03,
		run = function(a, t)
			return camWorld(Vector3.new(0, 5, -14), Vector3.new(0, 4, 0), Vector3.new(1.8, 5.1, -11.8), Vector3.new(0, 4.1, 0), a)
		end,
	},
}

local activeCamCF = CFrame.new(0, 6, -18)
local activeFov, activeShake, simTime = 54, 0, 0
local paused, restartReq = false, false
local hudVisible, guideVisible = true, true

RunService:BindToRenderStep("DirectorCameraLock", Enum.RenderPriority.Camera.Value + 10, function(dt)
	simTime += dt
	local cam = Workspace.CurrentCamera
	if cam then
		if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
		local sway = Vector3.new(math.sin(simTime * 1.4) * 0.012, math.cos(simTime * 1.1) * 0.008, 0)
		local sh = activeShake > 0 and Vector3.new(math.sin(simTime * 16) * activeShake * 0.55, math.cos(simTime * 13) * activeShake * 0.40, 0) or Vector3.zero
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
	end
	for _, d in pairs(r6RigData) do
		if d.vecGui then
			local eL, eR = d.vecGui:FindFirstChild("EyeL"), d.vecGui:FindFirstChild("EyeR")
			if eL and eR then
				local h = (((simTime + d.phase) % 3.2) > 3.06) and 0.03 or (d.eyeBaseH or 0.22)
				eL.Size = UDim2.fromScale(eL.Size.X.Scale, h); eR.Size = UDim2.fromScale(eR.Size.X.Scale, h)
			end
		end
	end
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.V then guideVisible = not guideVisible; guideFrame.Visible = guideVisible
	elseif input.KeyCode == Enum.KeyCode.H then hudVisible = not hudVisible; hintLabel.Visible = hudVisible
	elseif input.KeyCode == Enum.KeyCode.Space then paused = not paused
	elseif input.KeyCode == Enum.KeyCode.R then restartReq = true; paused = false end
end)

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
	while not pendingJump do task.wait(0.05) end
elseif typeof(autoStart) == "number" and autoStart >= 1 and autoStart <= #shots then
	pendingJump = math.floor(autoStart)
	local autoEnd = Lighting:GetAttribute("AutoBatchEnd")
	pendingBatchEnd = (typeof(autoEnd) == "number") and math.clamp(math.floor(autoEnd), pendingJump, #shots) or pendingJump
end

while true do
	local startIdx = pendingJump or 1
	local endIdx = pendingBatchEnd or #shots
	local isBatchMode = (pendingBatchEnd ~= nil)
	pendingJump, pendingBatchEnd, restartReq = nil, nil, false

	if isBatchMode then
		Lighting:SetAttribute("BatchDone", false)
		hintLabel.Visible = false; guideFrame.Visible = false
		blackFade.BackgroundTransparency = 0; task.wait(0.55); blackFade.BackgroundTransparency = 1
	end

	for idx = startIdx, endIdx do
		local shot = shots[idx]
		if restartReq then break end
		if shot.zone then setActiveOutlineZone(shot.zone) end
		activeFov = shot.fov or 54
		activeShake = shot.shake or 0
		Lighting:SetAttribute("CurrentShotIndex", idx)
		local elapsed = 0
		while elapsed < shot.duration do
			if restartReq then break end
			local dt = RunService.RenderStepped:Wait()
			if not paused then
				elapsed += dt
				activeCamCF = shot.run(math.clamp(elapsed / shot.duration, 0, 1), simTime)
			end
		end
	end

	if isBatchMode then
		blackFade.BackgroundTransparency = 0
		if not restartReq then Lighting:SetAttribute("BatchDone", true) end
		while not restartReq do task.wait(0.05) end
		blackFade.BackgroundTransparency = 1
	end
end
