-- blocky_beast_rig_template.luau
-- Builds an articulated 17-Motor6D blocky quadruped creature into ReplicatedStorage.StoryAssets.
-- Joints created: WaistMotor, NeckMotor, HeadMotor, JawMotor, EarLMotor, EarRMotor,
--                 4x Hip/Knee motors (FL/FR/BL/BR), and Tail1/Tail2/Tail3 motors.

local RS = game:GetService("ReplicatedStorage")

local function makePart(parent, className, name, size, cf, color, material, transparency)
	local p = Instance.new(className or "Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.Anchored = false
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weldTo(part, targetBone)
	local w = Instance.new("WeldConstraint")
	w.Part0 = targetBone
	w.Part1 = part
	w.Parent = part
	return w
end

local function createMotor(name, part0, part1, jointWorldCF)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = part0.CFrame:ToObjectSpace(jointWorldCF)
	m.C1 = part1.CFrame:ToObjectSpace(jointWorldCF)
	m.Parent = part0
	return m
end

-- Forward is -Z, Up is +Y, Right is +X
local function buildBlockyQuadruped(name, originCF, palette)
	local pal = palette or {}
	local C_MAIN = pal.main or Color3.fromRGB(236, 240, 250)
	local C_SEC = pal.secondary or Color3.fromRGB(205, 212, 232)
	local C_ACCENT = pal.accent or Color3.fromRGB(52, 46, 98)
	local C_DARK = pal.dark or Color3.fromRGB(28, 26, 46)
	local C_EYE = pal.eye or Color3.fromRGB(255, 206, 56)
	local C_ENERGY = pal.energy or Color3.fromRGB(178, 92, 255)

	local model = Instance.new("Model")
	model.Name = name or "BlockyBeast_Rig"

	local root = makePart(model, "Part", "HumanoidRootPart", Vector3.new(2, 2, 2), originCF * CFrame.new(0, 7.5, 0), C_MAIN, Enum.Material.SmoothPlastic, 1)
	root.Anchored = true
	model.PrimaryPart = root

	local torso = makePart(model, "Part", "Torso", Vector3.new(6.8, 5.4, 11.4), originCF * CFrame.new(0, 7.6, 0), C_MAIN)
	createMotor("WaistMotor", root, torso, originCF * CFrame.new(0, 7.5, 0))

	weldTo(makePart(model, "Part", "ChestArmor", Vector3.new(7.4, 5.6, 5.4), torso.CFrame * CFrame.new(0, 0.4, -3.1), C_ACCENT), torso)
	weldTo(makePart(model, "WedgePart", "ChestFluff", Vector3.new(5.2, 3.4, 2.8), torso.CFrame * CFrame.new(0, -0.6, -5.6) * CFrame.Angles(math.rad(16), 0, 0), C_MAIN), torso)
	weldTo(makePart(model, "Part", "BackRidge", Vector3.new(3.2, 1.4, 9.6), torso.CFrame * CFrame.new(0, 2.8, 0.5), C_ACCENT), torso)

	for i, zOff in ipairs({-2.8, -0.4, 2.0, 4.2}) do
		weldTo(makePart(model, "WedgePart", "DorsalCrystal" .. i, Vector3.new(1.0, 2.2 - i * 0.22, 1.6), torso.CFrame * CFrame.new(0, 3.9 - i * 0.1, zOff) * CFrame.Angles(math.rad(-22), 0, 0), C_ENERGY, Enum.Material.Neon), torso)
	end

	local neck = makePart(model, "Part", "Neck", Vector3.new(4.8, 4.8, 4.6), torso.CFrame * CFrame.new(0, 2.6, -5.2) * CFrame.Angles(math.rad(28), 0, 0), C_ACCENT)
	createMotor("NeckMotor", torso, neck, torso.CFrame * CFrame.new(0, 1.8, -4.4))

	local headCF = originCF * CFrame.new(0, 12.2, -7.8)
	local head = makePart(model, "Part", "Head", Vector3.new(5.4, 4.4, 5.4), headCF, C_MAIN)
	createMotor("HeadMotor", neck, head, headCF * CFrame.new(0, -1.2, 1.5))

	weldTo(makePart(model, "Part", "BrowPlate", Vector3.new(5.6, 1.5, 4.4), headCF * CFrame.new(0, 1.6, -0.6), C_ACCENT), head)
	weldTo(makePart(model, "Part", "UpperSnout", Vector3.new(3.2, 2.0, 3.8), headCF * CFrame.new(0, -0.2, -4.0), C_MAIN), head)
	weldTo(makePart(model, "Part", "Nose", Vector3.new(1.6, 1.1, 1.1), headCF * CFrame.new(0, 0.2, -5.8), C_DARK), head)

	for _, s in ipairs({-1, 1}) do
		weldTo(makePart(model, "Part", s < 0 and "EyeL" or "EyeR", Vector3.new(0.95, 0.85, 0.7), headCF * CFrame.new(s * 1.7, 0.75, -2.6) * CFrame.Angles(0, s * math.rad(-14), s * math.rad(-12)), C_EYE, Enum.Material.Neon), head)
		weldTo(makePart(model, "WedgePart", s < 0 and "UpperFangL" or "UpperFangR", Vector3.new(0.45, 0.9, 0.55), headCF * CFrame.new(s * 1.1, -1.45, -5.0) * CFrame.Angles(math.rad(180), 0, 0), C_MAIN), head)
	end

	local jaw = makePart(model, "Part", "LowerJaw", Vector3.new(2.8, 1.1, 4.2), headCF * CFrame.new(0, -1.65, -3.3), C_SEC)
	createMotor("JawMotor", head, jaw, headCF * CFrame.new(0, -1.25, -1.3))

	for _, s in ipairs({-1, 1}) do
		local ear = makePart(model, "WedgePart", s < 0 and "EarL" or "EarR", Vector3.new(1.5, 3.0, 2.0), headCF * CFrame.new(s * 1.8, 3.2, 1.0) * CFrame.Angles(math.rad(10), s * math.rad(-12), s * math.rad(-10)), C_MAIN)
		createMotor(s < 0 and "EarLMotor" or "EarRMotor", head, ear, headCF * CFrame.new(s * 1.7, 2.0, 1.0))
	end

	for _, ls in ipairs({{"FL", -2.9, -3.6, true}, {"FR", 2.9, -3.6, true}, {"BL", -2.8, 4.0, false}, {"BR", 2.8, 4.0, false}}) do
		local tag, lx, lz, isFront = ls[1], ls[2], ls[3], ls[4]
		local hipCF = originCF * CFrame.new(lx, 6.2, lz)
		local upper = makePart(model, "Part", "UpperLeg" .. tag, Vector3.new(2.2, 3.8, 2.5), hipCF * CFrame.new(0, -1.6, 0) * CFrame.Angles(math.rad(isFront and -6 or 12), 0, 0), isFront and C_ACCENT or C_SEC)
		createMotor("Hip" .. tag .. "Motor", torso, upper, hipCF)

		local kneeCF = upper.CFrame * CFrame.new(0, -1.8, 0)
		local lower = makePart(model, "Part", "LowerLeg" .. tag, Vector3.new(1.9, 3.5, 2.1), kneeCF * CFrame.new(0, -1.5, -0.1), C_MAIN)
		createMotor("Knee" .. tag .. "Motor", upper, lower, kneeCF)

		local paw = makePart(model, "Part", "Paw" .. tag, Vector3.new(2.3, 1.1, 3.0), lower.CFrame * CFrame.new(0, -1.9, -0.45), C_ACCENT)
		weldTo(paw, lower)
		for cx = -0.65, 0.65, 0.65 do
			weldTo(makePart(model, "WedgePart", "Claw", Vector3.new(0.35, 0.6, 0.8), paw.CFrame * CFrame.new(cx, -0.25, -1.7), C_DARK), paw)
		end
	end

	-- 3-segment upward-curling tail (-22, -22, -16 deg pitch)
	local t1CF = torso.CFrame * CFrame.new(0, 1.5, 5.7)
	local tail1 = makePart(model, "Part", "Tail1", Vector3.new(2.3, 2.2, 4.0), t1CF * CFrame.new(0, 0.7, 1.7) * CFrame.Angles(math.rad(-22), 0, 0), C_ACCENT)
	createMotor("Tail1Motor", torso, tail1, t1CF)

	local t2CF = tail1.CFrame * CFrame.new(0, 0, 1.9)
	local tail2 = makePart(model, "Part", "Tail2", Vector3.new(2.0, 2.0, 3.8), t2CF * CFrame.new(0, 0.6, 1.7) * CFrame.Angles(math.rad(-22), 0, 0), C_MAIN)
	createMotor("Tail2Motor", tail1, tail2, t2CF)

	local t3CF = tail2.CFrame * CFrame.new(0, 0, 1.8)
	local tail3 = makePart(model, "WedgePart", "Tail3", Vector3.new(2.2, 2.5, 3.8), t3CF * CFrame.new(0, 0.7, 1.7) * CFrame.Angles(math.rad(-16), 0, 0), C_ENERGY, Enum.Material.Neon)
	createMotor("Tail3Motor", tail2, tail3, t3CF)

	local aura = Instance.new("ParticleEmitter", torso)
	aura.Name = "BeastAura"
	aura.Color = ColorSequence.new(C_ENERGY, C_EYE)
	aura.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0)})
	aura.Rate = 18
	aura.Lifetime = NumberRange.new(1.0, 1.8)
	aura.Speed = NumberRange.new(1.5, 3.5)

	local animCtrl = Instance.new("AnimationController", model)
	Instance.new("Animator", animCtrl)
	return model
end

local assets = RS:FindFirstChild("StoryAssets") or Instance.new("Folder", RS)
assets.Name = "StoryAssets"
if assets:FindFirstChild("TemplateBeast_BlockyRig") then assets.TemplateBeast_BlockyRig:Destroy() end
local rig = buildBlockyQuadruped("TemplateBeast_BlockyRig", CFrame.new(0, 0, 0))
rig.Parent = assets
return "Built TemplateBeast_BlockyRig (17 Motor6Ds) in ReplicatedStorage.StoryAssets"
