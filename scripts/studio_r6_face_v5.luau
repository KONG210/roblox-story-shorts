-- studio_r6_face_v5.luau
-- Edit-mode Studio setup script implementing V5 User Laws #1, #4, #5:
--   1. Drops Workspace.Baseplate to Y = -40 (eliminates floor Z-fighting!)
--   2. Permanently PURGES all jagged CartoonOutline Highlight instances across StoryWorld
--   3. Installs razor-sharp 1024x1024 FixedSize Anime VectorFaceGui on every R6 character
--      (+0.05 studs proud of Head at Z=-0.635, LightInfluence=0.22, Brightness=1.0,
--       dual catchlights, curved lashes, iris gradient, teeth/tongue mouth, 6 anime stickers)

local Workspace = game:GetService("Workspace")
local WORLD_NAME = "StoryWorld"
local world = Workspace:WaitForChild(WORLD_NAME)

-- Law #1: Sink Baseplate so it never coplanar-fights Zone floors
local baseplate = Workspace:FindFirstChild("Baseplate")
if baseplate and baseplate:IsA("BasePart") then
	baseplate.CFrame = CFrame.new(baseplate.Position.X, -40, baseplate.Position.Z)
	baseplate.Transparency = 1
	baseplate.CanCollide = false
end

-- Law #4: Purge ALL legacy CartoonOutline Highlights
local purgedOutlines = 0
for _, d in ipairs(world:GetDescendants()) do
	if d:IsA("Highlight") and (d.Name == "CartoonOutline" or string.find(d.Name, "Outline")) then
		d:Destroy()
		purgedOutlines += 1
	end
end

local function mkUI(parent, name, pos, size, color, rot, radiusScale, zIdx, visible)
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

-- Law #5: Razor-Sharp 1024x1024 FixedSize Anime Face
local function buildVectorFaceV5(char, irisColor, lightBrow)
	local head = char:FindFirstChild("Head")
	if not head then return end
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
	fp.CFrame = head.CFrame * CFrame.new(0, 0.02, -0.635)
	fp.Parent = head
	local wc = Instance.new("WeldConstraint", fp)
	wc.Part0, wc.Part1 = head, fp

	local sg = Instance.new("SurfaceGui", fp)
	sg.Name = "VectorFaceGui"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(1024, 1024)
	sg.LightInfluence = 0.22
	sg.Brightness = 1.0
	sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local ink = Color3.fromRGB(18, 16, 24)
	local browColor = lightBrow and Color3.fromRGB(220, 224, 236) or Color3.fromRGB(28, 24, 34)
	local eyeTint = irisColor or Color3.fromRGB(48, 62, 104)

	local cL = mkUI(sg, "CheekL", UDim2.fromScale(0.22, 0.62), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(240, 146, 134), 0, 0.5, 2, true)
	local cR = mkUI(sg, "CheekR", UDim2.fromScale(0.78, 0.62), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(240, 146, 134), 0, 0.5, 2, true)
	cL.BackgroundTransparency, cR.BackgroundTransparency = 0.45, 0.45

	local function buildEye(side, cx)
		local cont = mkUI(sg, "Eye" .. side, UDim2.fromScale(cx, 0.47), UDim2.fromScale(0.21, 0.24), Color3.fromRGB(248, 250, 255), 0, 0.42, 4, true)
		cont.ClipsDescendants = true
		local st = Instance.new("UIStroke", cont); st.Thickness = 10; st.Color = ink

		local iris = mkUI(cont, "Iris", UDim2.fromScale(0.50, 0.52), UDim2.fromScale(0.68, 0.78), eyeTint, 0, 0.48, 5, true)
		local ig = Instance.new("UIGradient", iris); ig.Rotation = 90
		ig.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 28, 44)),
			ColorSequenceKeypoint.new(0.55, eyeTint),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 206, 255)),
		})
		mkUI(iris, "Pupil", UDim2.fromScale(0.50, 0.48), UDim2.fromScale(0.50, 0.50), ink, 0, 0.5, 6, true)
		mkUI(iris, "CatchBig", UDim2.fromScale(0.32, 0.28), UDim2.fromScale(0.28, 0.28), Color3.new(1, 1, 1), 0, 0.5, 7, true)
		mkUI(iris, "CatchSmall", UDim2.fromScale(0.70, 0.72), UDim2.fromScale(0.14, 0.14), Color3.new(1, 1, 1), 0, 0.5, 7, true)
		mkUI(cont, "UpperLash", UDim2.fromScale(0.50, 0.08), UDim2.fromScale(1.06, 0.20), ink, 0, 0.4, 8, true)
		local lid = mkUI(cont, "HalfLid", UDim2.fromScale(0.50, 0.16), UDim2.fromScale(1.10, 0.42), Color3.fromRGB(224, 198, 178), 0, 0.1, 9, false)
		mkUI(lid, "LidInk", UDim2.fromScale(0.50, 0.94), UDim2.fromScale(1.0, 0.18), ink, 0, 0, 10, true)

		mkUI(sg, "ClosedEye" .. side, UDim2.fromScale(cx, 0.49), UDim2.fromScale(0.20, 0.036), ink, (side == "L") and -6 or 6, 0.5, 11, false)
		local bag = mkUI(sg, "StressBag" .. side, UDim2.fromScale(cx, 0.61), UDim2.fromScale(0.15, 0.016), Color3.fromRGB(92, 82, 108), 0, 0.5, 3, false)
		bag.BackgroundTransparency = 0.25
	end
	buildEye("L", 0.31)
	buildEye("R", 0.69)

	mkUI(sg, "BrowL", UDim2.fromScale(0.30, 0.26), UDim2.fromScale(0.24, 0.052), browColor, 4, 0.45, 12, true)
	mkUI(sg, "BrowR", UDim2.fromScale(0.70, 0.26), UDim2.fromScale(0.24, 0.052), browColor, -4, 0.45, 12, true)

	local mouth = mkUI(sg, "Mouth", UDim2.fromScale(0.50, 0.75), UDim2.fromScale(0.20, 0.055), Color3.fromRGB(48, 20, 28), -2, 0.45, 12, true)
	mouth.ClipsDescendants = true
	local ms = Instance.new("UIStroke", mouth); ms.Thickness = 8; ms.Color = ink
	mkUI(mouth, "TeethTop", UDim2.fromScale(0.50, 0.14), UDim2.fromScale(0.92, 0.28), Color3.fromRGB(252, 252, 255), 0, 0.2, 13, false)
	mkUI(mouth, "Tongue", UDim2.fromScale(0.50, 0.86), UDim2.fromScale(0.66, 0.44), Color3.fromRGB(232, 106, 118), 0, 0.5, 13, false)

	local sweat = mkUI(sg, "SweatDrop", UDim2.fromScale(0.86, 0.22), UDim2.fromScale(0.085, 0.145), Color3.fromRGB(96, 208, 255), 6, 0.5, 15, false)
	local swSt = Instance.new("UIStroke", sweat); swSt.Thickness = 6; swSt.Color = Color3.fromRGB(26, 78, 128)
	mkUI(sweat, "SweatSpec", UDim2.fromScale(0.36, 0.34), UDim2.fromScale(0.28, 0.32), Color3.new(1, 1, 1), 0, 0.5, 16, true)

	local anger = Instance.new("Frame", sg)
	anger.Name = "AngerVein"; anger.AnchorPoint = Vector2.new(0.5, 0.5); anger.Position = UDim2.fromScale(0.84, 0.18)
	anger.Size = UDim2.fromScale(0.14, 0.14); anger.BackgroundTransparency = 1; anger.ZIndex = 16; anger.Visible = false
	mkUI(anger, "Bar1", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.82, 0.22), Color3.fromRGB(255, 58, 76), 45, 0.3, 17, true)
	mkUI(anger, "Bar2", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.82, 0.22), Color3.fromRGB(255, 58, 76), -45, 0.3, 17, true)

	local gloom = mkUI(sg, "GloomLines", UDim2.fromScale(0.5, 0.18), UDim2.fromScale(0.88, 0.32), Color3.fromRGB(28, 32, 68), 0, 0, 14, false)
	gloom.BackgroundTransparency = 0.45
	local gg = Instance.new("UIGradient", gloom); gg.Rotation = 90
	gg.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
	for k = 1, 7 do
		mkUI(gloom, "GL" .. k, UDim2.fromScale(k / 8, 0.45), UDim2.fromScale(0.018, 0.85), Color3.fromRGB(16, 18, 42), 0, 0, 15, true)
	end

	local tearStream = Instance.new("Frame", sg)
	tearStream.Name = "TearStream"; tearStream.Size = UDim2.fromScale(1, 1); tearStream.BackgroundTransparency = 1; tearStream.ZIndex = 15; tearStream.Visible = false
	mkUI(tearStream, "TearPoolL", UDim2.fromScale(0.31, 0.57), UDim2.fromScale(0.16, 0.055), Color3.fromRGB(122, 224, 255), 0, 0.5, 15, true)
	mkUI(tearStream, "TearPoolR", UDim2.fromScale(0.69, 0.57), UDim2.fromScale(0.16, 0.055), Color3.fromRGB(122, 224, 255), 0, 0.5, 15, true)
	mkUI(tearStream, "DropL", UDim2.fromScale(0.27, 0.68), UDim2.fromScale(0.048, 0.095), Color3.fromRGB(130, 228, 255), 0, 0.5, 16, true)
	mkUI(tearStream, "DropR", UDim2.fromScale(0.73, 0.70), UDim2.fromScale(0.048, 0.095), Color3.fromRGB(130, 228, 255), 0, 0.5, 16, true)

	local sparkle = Instance.new("Frame", sg)
	sparkle.Name = "SparkleStar"; sparkle.AnchorPoint = Vector2.new(0.5, 0.5); sparkle.Position = UDim2.fromScale(0.14, 0.20)
	sparkle.Size = UDim2.fromScale(0.14, 0.14); sparkle.BackgroundTransparency = 1; sparkle.ZIndex = 16; sparkle.Visible = false
	mkUI(sparkle, "SpH", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.95, 0.22), Color3.fromRGB(255, 220, 72), 0, 0.5, 17, true)
	mkUI(sparkle, "SpV", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.22, 0.95), Color3.fromRGB(255, 220, 72), 0, 0.5, 17, true)

	local shockPop = Instance.new("Frame", sg)
	shockPop.Name = "ShockPop"; shockPop.AnchorPoint = Vector2.new(0.5, 0.5); shockPop.Position = UDim2.fromScale(0.87, 0.18)
	shockPop.Size = UDim2.fromScale(0.16, 0.18); shockPop.BackgroundTransparency = 1; shockPop.ZIndex = 16; shockPop.Visible = false
	mkUI(shockPop, "Sh1", UDim2.fromScale(0.30, 0.50), UDim2.fromScale(0.16, 0.80), Color3.fromRGB(255, 232, 76), -18, 0.3, 17, true)
	mkUI(shockPop, "Sh2", UDim2.fromScale(0.66, 0.44), UDim2.fromScale(0.16, 0.86), Color3.fromRGB(255, 86, 78), 14, 0.3, 17, true)
end

local r6Count = 0
for _, zone in ipairs(world:GetChildren()) do
	for _, m in ipairs(zone:GetChildren()) do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("Head") then
			local isElder = string.find(m.Name, "Elder") ~= nil or string.find(m.Name, "Mayor") ~= nil
			buildVectorFaceV5(m, Color3.fromRGB(48, 62, 104), isElder)
			r6Count += 1
		end
	end
end

return string.format("V5_FACE_SETUP_OK: upgraded %d R6 faces to 1024x1024 FixedSize, purged %d CartoonOutlines, Baseplate sunk.", r6Count, purgedOutlines)
