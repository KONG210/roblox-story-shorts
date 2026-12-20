-- studio_r6_face_outline.luau
-- Upgrades all R6 characters & articulated beast rigs inside Workspace.StoryWorld
-- with:
--   1. Per-zone CartoonOutline Highlight (toggled per active zone to stay under Roblox's 31-Highlight limit)
--   2. Welded FacePlate + VectorFaceGui on R6 heads (avoids Head SpecialMesh Z-clipping at -0.625)
--   3. Helper example for a readable SurfaceGui Diegetic Prop Insert facing -Z toward camera

local WS = game:GetService("Workspace")
local WORLD_NAME = "StoryWorld" -- Change to your world Folder name if different
local world = WS:WaitForChild(WORLD_NAME)

local function addOutline(model, color)
	local old = model:FindFirstChild("CartoonOutline")
	if old then old:Destroy() end
	local hl = Instance.new("Highlight")
	hl.Name = "CartoonOutline"
	hl.FillTransparency = 1
	hl.OutlineColor = color or Color3.fromRGB(48, 36, 60)
	hl.OutlineTransparency = 0.72
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Enabled = false -- Director enables only active zone (<= 8 highlights per frame)
	hl.Parent = model
end

local function mkUI(parent, name, pos, size, color, rot, radiusScale, visible)
	local f = Instance.new("Frame", parent)
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Visible = (visible == nil) and true or visible
	if radiusScale then
		local c = Instance.new("UICorner", f)
		c.CornerRadius = UDim.new(radiusScale, 0)
	end
	return f
end

local function buildVectorFace(char, lightBrow)
	local head = char:FindFirstChild("Head")
	if not head then return end
	for _, d in ipairs(head:GetChildren()) do
		if d:IsA("Decal") or d.Name == "FacePlate" then d:Destroy() end
	end

	local fp = Instance.new("Part")
	fp.Name = "FacePlate"
	fp.Size = Vector3.new(1.06, 0.96, 0.03)
	fp.Transparency = 1
	fp.Anchored = false
	fp.CanCollide = false
	fp.Massless = true
	fp.CFrame = head.CFrame * CFrame.new(0, 0.02, -0.615)
	fp.Parent = head
	local wc = Instance.new("WeldConstraint", fp)
	wc.Part0, wc.Part1 = head, fp

	local sg = Instance.new("SurfaceGui", fp)
	sg.Name = "VectorFaceGui"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.CanvasSize = Vector2.new(256, 256)
	sg.LightInfluence = 0.85
	sg.Brightness = 0.92

	local browColor = lightBrow and Color3.fromRGB(235, 238, 245) or Color3.fromRGB(22, 22, 28)
	mkUI(sg, "CheekL", UDim2.fromScale(0.23, 0.61), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(224, 150, 128), 0, 0.5, true)
	mkUI(sg, "CheekR", UDim2.fromScale(0.77, 0.61), UDim2.fromScale(0.16, 0.075), Color3.fromRGB(224, 150, 128), 0, 0.5, true)
	mkUI(sg, "EyeL", UDim2.fromScale(0.32, 0.46), UDim2.fromScale(0.13, 0.22), Color3.fromRGB(20, 20, 26), 0, 0.5, true)
	mkUI(sg, "EyeR", UDim2.fromScale(0.68, 0.46), UDim2.fromScale(0.13, 0.22), Color3.fromRGB(20, 20, 26), 0, 0.5, true)
	mkUI(sg, "SparkL", UDim2.fromScale(0.34, 0.40), UDim2.fromScale(0.05, 0.06), Color3.new(1, 1, 1), 0, 0.5, true)
	mkUI(sg, "SparkR", UDim2.fromScale(0.70, 0.40), UDim2.fromScale(0.05, 0.06), Color3.new(1, 1, 1), 0, 0.5, true)
	mkUI(sg, "BrowL", UDim2.fromScale(0.31, 0.26), UDim2.fromScale(0.22, 0.065), browColor, 10, 0.4, true)
	mkUI(sg, "BrowR", UDim2.fromScale(0.69, 0.26), UDim2.fromScale(0.22, 0.065), browColor, -10, 0.4, true)
	mkUI(sg, "Mouth", UDim2.fromScale(0.50, 0.74), UDim2.fromScale(0.20, 0.065), Color3.fromRGB(26, 22, 26), -4, 0.5, true)
	mkUI(sg, "SweatDrop", UDim2.fromScale(0.84, 0.22), UDim2.fromScale(0.08, 0.14), Color3.fromRGB(108, 212, 255), 8, 0.5, false)
	mkUI(sg, "TearL", UDim2.fromScale(0.30, 0.58), UDim2.fromScale(0.06, 0.10), Color3.fromRGB(105, 208, 255), 0, 0.5, false)
	mkUI(sg, "TearR", UDim2.fromScale(0.70, 0.58), UDim2.fromScale(0.06, 0.10), Color3.fromRGB(105, 208, 255), 0, 0.5, false)
end

local r6Count, beastCount = 0, 0
for _, zone in ipairs(world:GetChildren()) do
	for _, m in ipairs(zone:GetChildren()) do
		if m:IsA("Model") then
			if m:FindFirstChildOfClass("Humanoid") and m:FindFirstChild("Head") then
				addOutline(m, Color3.fromRGB(48, 36, 60))
				local isElder = string.find(m.Name, "Elder") ~= nil
				buildVectorFace(m, isElder)
				r6Count += 1
			elseif m:FindFirstChildOfClass("AnimationController") then
				addOutline(m, Color3.fromRGB(16, 14, 26))
				beastCount += 1
			end
		end
	end
end

return string.format("Upgraded %d R6 characters and %d Beast rigs in %s", r6Count, beastCount, WORLD_NAME)
