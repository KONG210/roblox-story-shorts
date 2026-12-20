-- cutscene_director_template.luau
-- Install into StarterPlayer.StarterPlayerScripts as a LocalScript.
-- Features:
--   - Center 9:16 Safe Guide ([V] toggle), Subtitle Preview ([H] toggle), Replay ([R]), Pause ([Space])
--   - [F9] OBS 60fps clean recording mode (hides HUD + guide, 3-2-1 countdown, 2-frame sync flash, 1s black end-slate)
--   - MCP Batch capture hooks via Lighting attributes: AutoBatchStart/AutoBatchEnd or CutsceneJump/CutsceneBatchEnd -> BatchDone
--   - Rotate90HD mode via Lighting:SetAttribute("Rotate90HD", true) for 3.3x-3.7x sharper portrait capture on 1080p screens
--   - Exponential joint Lerp damping + Cubic camera easing + smooth handheld sway
--   - Per-zone CartoonOutline toggle to stay well below Roblox's 31-Highlight limit
--   - Live VectorFaceGui blinking & expression presets

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local WORLD_NAME = "StoryWorld" -- Match your Studio world folder name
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

-- Joint helpers (with smooth exponential Lerp damping)
local function wrapJoint(motor)
	if not motor or not motor:IsA("Motor6D") then return nil end
	local baseC0 = motor.C0
	local rot = baseC0 - baseC0.Position
	return {motor = motor, baseC0 = baseC0, rot = rot, inv = rot:Inverse(), curCF = CFrame.identity}
end

local function setRot(j, cf, dt)
	if not j then return end
	local alpha = math.clamp(1 - math.exp(-11 * (dt or 0.016)), 0, 1)
	j.curCF = j.curCF and j.curCF:Lerp(cf, alpha) or cf
	j.motor.C0 = j.baseC0 * (j.inv * j.curCF * j.rot)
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
	d.lastFace = faceKey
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

local function applyR6Pose(charName, poseName, t, offset, yawDeg)
	local d = r6RigData[charName]
	if not d then return end
	local j, s = d.joints, t + d.phase
	if d.hrp then
		d.hrp.CFrame = d.baseCF * CFrame.new(offset or Vector3.zero) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	end
	if poseName == "listen" or poseName == "shy" or poseName == "sad" or poseName == "startled" then
		local shy, sad, startled = poseName == "shy", poseName == "sad", poseName == "startled"
		local breath = math.sin(s * 2.2) * 0.025
		local shift = math.sin(s * 1.25) * 0.035
		setRot(j.root, CFrame.Angles((startled and 0.17 or sad and -0.12 or 0) + breath, shift, shift))
		setRot(j.neck, CFrame.Angles(sad and -0.28 or shy and -0.14 or breath, shy and -0.38 or shift, shy and 0.11 or 0))
		local lift = startled and 0.72 or shy and 0.27 or 0
		setRot(j.rShoulder, CFrame.Angles(lift + breath, 0, startled and 0.3 or 0.06))
		setRot(j.lShoulder, CFrame.Angles(lift - breath, 0, startled and -0.3 or -0.06))
	elseif poseName == "swordReady" then
		setRot(j.root, CFrame.Angles(math.rad(-8), math.rad(14), 0))
		setRot(j.rShoulder, CFrame.Angles(math.rad(36) + math.sin(s * 3) * 0.05, 0, math.rad(16)))
		setRot(j.lShoulder, CFrame.Angles(math.rad(-14), 0, math.rad(-18)))
	elseif poseName == "commandRaise" then
		setRot(j.root, CFrame.Angles(math.rad(-6), math.rad(10), 0))
		setRot(j.rShoulder, CFrame.Angles(math.rad(108), 0, math.rad(14)))
	else
		local br = math.sin(s * 2.3) * 0.04
		setRot(j.root, CFrame.identity)
		setRot(j.rShoulder, CFrame.Angles(br, 0, math.rad(5)))
		setRot(j.lShoulder, CFrame.Angles(-br, 0, math.rad(-5)))
		setRot(j.neck, CFrame.Angles(0, math.sin(s * 1.1) * 0.1, 0))
	end
end

-- Optional shot.acting tracks use shot-local seconds and 25 Hz mouth samples.
local function perform(tracks, elapsed, simTime)
	for name, track in pairs(tracks) do
		local pose, face = track.pose or "listen", track.face or "Neutral"
		for _, cue in ipairs(track.cues or {}) do
			if elapsed < cue.at then break end
			pose, face = cue.pose or pose, cue.face or face
		end
		applyR6Pose(name, pose, simTime, track.offset, track.yaw)
		local rig = r6RigData[name]
		if rig and (rig.lastFace ~= face or rig.lastTrack ~= track) then
			setFace(name, face)
			rig.lastTrack = track
		end
		local mouth = rig and rig.vecGui and rig.vecGui:FindFirstChild("Mouth")
		if mouth and track.mouth then
			local i = math.floor((elapsed - (track.voiceAt or 0)) * 25) + 1
			local level = math.clamp(track.mouth[i] or 0, 0, 1)
			mouth.Size = UDim2.fromScale(mouth.Size.X.Scale, 0.035 + 0.12 * level)
		end
	end
end

local function camWorld(p1, l1, p2, l2, a)
	local sm = TweenService:GetValue(a, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
	return CFrame.lookAt(p1:Lerp(p2, sm), l1:Lerp(l2, sm))
end

-- HUD + 9:16 Safe Guide + Black Sync/End Slate
local gui = Instance.new("ScreenGui", playerGui)
gui.Name = "DirectorGui"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false

local guideFrame = Instance.new("Frame", gui)
guideFrame.AnchorPoint = Vector2.new(0.5, 0.5); guideFrame.Position = UDim2.fromScale(0.5, 0.5)
guideFrame.Size = UDim2.fromScale(1, 1); guideFrame.BackgroundTransparency = 1
local gr = Instance.new("UIAspectRatioConstraint", guideFrame)
gr.AspectRatio = 9 / 16; gr.AspectType = Enum.AspectType.FitWithinMaxSize; gr.DominantAxis = Enum.DominantAxis.Height
local gs = Instance.new("UIStroke", guideFrame); gs.Thickness = 2; gs.Color = Color3.fromRGB(255, 220, 90); gs.Transparency = 0.25

local hintLabel = Instance.new("TextLabel", gui)
hintLabel.Position = UDim2.fromOffset(16, 16); hintLabel.Size = UDim2.fromOffset(480, 32)
hintLabel.BackgroundColor3 = Color3.new(0, 0, 0); hintLabel.BackgroundTransparency = 0.35
hintLabel.TextColor3 = Color3.new(1, 1, 1); hintLabel.Font = Enum.Font.GothamBold; hintLabel.TextSize = 13
hintLabel.Text = "[F9] OBS 60fps Clean Mode | [V] 9:16 Guide | [R] Replay | [Space] Pause"

local countdownLabel = Instance.new("TextLabel", gui)
countdownLabel.AnchorPoint = Vector2.new(0.5, 0.5); countdownLabel.Position = UDim2.fromScale(0.5, 0.5)
countdownLabel.Size = UDim2.fromOffset(220, 120); countdownLabel.BackgroundTransparency = 1
countdownLabel.Font = Enum.Font.GothamBlack; countdownLabel.TextSize = 72; countdownLabel.TextColor3 = Color3.fromRGB(255, 224, 66)
countdownLabel.Visible = false

local syncSquare = Instance.new("Frame", gui)
syncSquare.Size = UDim2.fromOffset(36, 36); syncSquare.BackgroundColor3 = Color3.new(1, 1, 1)
syncSquare.BorderSizePixel = 0; syncSquare.Visible = false

local blackFade = Instance.new("Frame", gui)
blackFade.Size = UDim2.fromScale(1, 1); blackFade.BackgroundColor3 = Color3.new(0, 0, 0); blackFade.BackgroundTransparency = 1

-- Replace with your episode shots
local shots = {
	{
		name = "S01_ExampleHook", zone = "Zone1", duration = 3.0, fov = 52, shake = 0.04,
		run = function(a, t)
			-- Add character animations & camera glide here
			return camWorld(Vector3.new(0, 5, -14), Vector3.new(0, 4, 0), Vector3.new(2, 5.2, -12), Vector3.new(0, 4.2, 0), a)
		end,
	},
}

local activeCamCF = CFrame.new(0, 6, -18)
local activeFov, activeShake, simTime = 54, 0, 0
local paused, restartReq, recModeReq = false, false, false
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
	elseif input.KeyCode == Enum.KeyCode.R then restartReq = true; paused = false
	elseif input.KeyCode == Enum.KeyCode.F9 then recModeReq = true; restartReq = true; paused = false end
end)

local pendingJump, pendingBatchEnd = nil, nil
local autoStart = Lighting:GetAttribute("AutoBatchStart")
if typeof(autoStart) == "number" and autoStart >= 1 and autoStart <= #shots then
	pendingJump = math.floor(autoStart)
	local autoEnd = Lighting:GetAttribute("AutoBatchEnd")
	pendingBatchEnd = (typeof(autoEnd) == "number") and math.clamp(math.floor(autoEnd), pendingJump, #shots) or pendingJump
end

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

while true do
	local startIdx = pendingJump or 1
	local endIdx = pendingBatchEnd or #shots
	local isBatchMode = (pendingBatchEnd ~= nil)
	pendingJump, pendingBatchEnd, restartReq = nil, nil, false

	if isBatchMode then
		Lighting:SetAttribute("BatchDone", false)
		hintLabel.Visible = false; guideFrame.Visible = false
		blackFade.BackgroundTransparency = 0; task.wait(0.55); blackFade.BackgroundTransparency = 1
	elseif recModeReq then
		recModeReq = false; hintLabel.Visible = false; guideFrame.Visible = false
		countdownLabel.Visible = true
		for _, num in ipairs({"3", "2", "1"}) do countdownLabel.Text = num; task.wait(0.75) end
		countdownLabel.Visible = false
		syncSquare.Visible = true; RunService.RenderStepped:Wait(); RunService.RenderStepped:Wait(); syncSquare.Visible = false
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
				if shot.acting then perform(shot.acting, elapsed, simTime) end
				activeCamCF = shot.run(math.clamp(elapsed / shot.duration, 0, 1), simTime)
			end
		end
	end

	if isBatchMode then
		blackFade.BackgroundTransparency = 0
		if not restartReq then Lighting:SetAttribute("BatchDone", true) end
		while not restartReq do task.wait(0.05) end
		blackFade.BackgroundTransparency = 1
	elseif not restartReq and not hudVisible then
		blackFade.BackgroundTransparency = 0; task.wait(1.0); blackFade.BackgroundTransparency = 1
	end
end
