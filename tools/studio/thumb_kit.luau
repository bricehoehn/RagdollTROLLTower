-- Thumbnail photo kit (Edit only, never shipped): posed, anchored characters for staging reference photos.
-- Paste into a ModuleScript under ServerStorage.ThumbnailSets, require a :Clone() of it from execute_luau, build
-- each set with Kit.set, show it with Kit.show for the shot, and delete the whole folder when done.
-- Recipe + lessons: marketing/thumbnail-prompts.md and Vault/work/thumbnails.md.
local Players = game:GetService("Players")
local Kit = {}

Kit.FACES = {
	troll = "rbxassetid://7120897383", -- Creator Store decal 7120897394
	worried = "rbxassetid://76552048509612", -- decal 70488808181815
	crying = "rbxassetid://87296127405163", -- decal 82389533714051
	sad = "rbxassetid://125905886338008", -- decal 127774857965151
	smile = "rbxasset://textures/face.png",
	smug = "rbxassetid://16722237139", -- decal 16722237162 (the bacon's smirk in Brice's Hug Tower references)
	-- official Roblox faces (fan decals often carry a grey box behind the face: Brice saw it, use these)
	rawr = "rbxassetid://7076211", -- face 7076224 RAWR! (angry)
	glee = "rbxassetid://7074712", -- face 7074729 Glee (eyes shut, happy)
	joy = "rbxassetid://209713384", -- face 209995366 Joyful Smile
}

local NOOB = {
	Head = Color3.fromRGB(245, 205, 48),
	Torso = Color3.fromRGB(13, 105, 172),
	Legs = Color3.fromRGB(164, 189, 71),
}

function Kit.A(x, y, z)
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end

local function finish(rig, name, face)
	rig.Name = name
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	if face then
		-- (every face decal off first: a rig from a description can carry Roblox's default smile too, and it showed
		-- through under the trollface: Brice, 2026-10-14)
		for _, old in rig.Head:GetChildren() do
			if old:IsA("Decal") then
				old:Destroy()
			end
		end
		local decal = Instance.new("Decal")
		decal.Name = "face"
		decal.Face = Enum.NormalId.Front
		decal.Texture = Kit.FACES[face] or face
		decal.Parent = rig.Head
	end
	return rig
end

-- Brice's own avatar (his bacon outfit). The Man head 86498048 instead of his default head: that one has a baked
-- face, and a face decal smears over it.
function Kit.bacon(name, face)
	local d = Players:GetHumanoidDescriptionFromUserId(24843474)
	d.Head = 86498048
	d.Face = 0
	return finish(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), name, face)
end

-- the classic noob (the game's test noob colours), same plain head
function Kit.noob(name, face)
	local d = Instance.new("HumanoidDescription")
	d.HeadColor = NOOB.Head
	d.LeftArmColor = NOOB.Head
	d.RightArmColor = NOOB.Head
	d.TorsoColor = NOOB.Torso
	d.LeftLegColor = NOOB.Legs
	d.RightLegColor = NOOB.Legs
	d.Head = 86498048
	return finish(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), name, face)
end

-- Hug Tower style cast (Brice, 2026-10-14: "no r6 or r15 they should use the man and women body!!!!")
-- the bacon: Brice's own avatar on the Man body (Man head 86498048 so a face decal shows)
function Kit.baconMan(name, face)
	local d = Players:GetHumanoidDescriptionFromUserId(24843474)
	d.Head = 86498048
	d.Face = 0
	d.BodyTypeScale = 0
	d.ProportionScale = 0
	return finish(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), name, face)
end

-- a girl on the Woman body (bundle 239 parts): look = { Hair, Shirt, Pants, Skin, Torso, Legs }
-- clothes: InsertService:LoadAsset(shirt / pants id) and parent the Shirt / Pants into the rig works in Edit too
function Kit.woman(name, face, look)
	local d = Instance.new("HumanoidDescription")
	d.Torso, d.RightArm, d.LeftArm, d.LeftLeg, d.RightLeg = 86499666, 86499698, 86499716, 86499753, 86499793
	d.Head = 86498048
	d.BodyTypeScale = 0
	d.ProportionScale = 0
	local skin = look.Skin or Color3.fromRGB(234, 184, 146)
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	d.TorsoColor = look.Torso or skin
	d.LeftLegColor, d.RightLegColor = look.Legs or skin, look.Legs or skin
	if look.Hair then
		d.HairAccessory = tostring(look.Hair)
	end
	if look.Shirt then
		d.Shirt = look.Shirt
	end
	if look.Pants then
		d.Pants = look.Pants
	end
	return finish(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), name, face)
end

-- places every part out from the root through the rig's joints; rot[jointName] = a rotation in that joint's frame
-- (Root, Waist, Neck, Left/RightShoulder, Elbow, Wrist, Left/RightHip, Knee, Ankle); anchors everything
function Kit.pose(rig, rootCF, rot)
	rot = rot or {}
	local root = rig:FindFirstChild("HumanoidRootPart")
	root.CFrame = rootCF
	local joints = {}
	for _, j in rig:GetDescendants() do
		if j:IsA("AnimationConstraint") or j:IsA("Motor6D") then
			table.insert(joints, j)
		end
	end
	local placed = { [root] = true }
	local progress = true
	while progress do
		progress = false
		for _, j in joints do
			if j:IsA("AnimationConstraint") then
				local a0, a1 = j.Attachment0, j.Attachment1
				local p0, p1 = a0.Parent, a1.Parent
				if placed[p0] and not placed[p1] then
					p1.CFrame = p0.CFrame * a0.CFrame * (rot[j.Name] or CFrame.identity) * a1.CFrame:Inverse()
					placed[p1] = true
					progress = true
				end
			else
				local p0, p1 = j.Part0, j.Part1
				if placed[p0] and not placed[p1] then
					p1.CFrame = p0.CFrame * j.C0 * (rot[j.Name] or CFrame.identity) * j.C1:Inverse()
					placed[p1] = true
					progress = true
				end
			end
		end
	end
	for _, acc in rig:GetChildren() do
		if acc:IsA("Accessory") then
			local handle = acc:FindFirstChild("Handle")
			if handle then
				for _, att in handle:GetChildren() do
					if att:IsA("Attachment") then
						local body = nil
						for _, bp in rig:GetChildren() do
							if bp:IsA("BasePart") and bp:FindFirstChild(att.Name) then
								body = bp[att.Name]
							end
						end
						if body then
							handle.CFrame = body.Parent.CFrame * body.CFrame * att.CFrame:Inverse()
							break
						end
					end
				end
			end
		end
	end
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		end
	end
end

-- moves the whole posed rig so its part `partName` lands on `target` (keeps the pose)
function Kit.pin(rig, partName, target)
	local part = rig:FindFirstChild(partName, true)
	local delta = target * part.CFrame:Inverse()
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = delta * p.CFrame
		end
	end
end

-- lifts / drops a standing rig so its lowest foot corner sits on floorY (R15 feet or R6 legs)
function Kit.ground(rig, floorY)
	local low = math.huge
	for _, n in { "LeftFoot", "RightFoot", "Left Leg", "Right Leg" } do
		local f = rig:FindFirstChild(n)
		if not f then
			continue
		end
		local cf, s = f.CFrame, f.Size
		for _, dx in { -1, 1 } do
			for _, dy in { -1, 1 } do
				for _, dz in { -1, 1 } do
					low = math.min(low, (cf * Vector3.new(dx * s.X / 2, dy * s.Y / 2, dz * s.Z / 2)).Y)
				end
			end
		end
	end
	local d = floorY - low
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = p.CFrame + Vector3.new(0, d, 0)
		end
	end
	return d
end

-- a fresh set folder in ServerStorage.ThumbnailSets (replaces one of the same name)
function Kit.set(name)
	local sets = game:GetService("ServerStorage").ThumbnailSets
	local old = sets:FindFirstChild(name) or workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = sets
	return f
end

-- puts any shown set back in ServerStorage, then shows `name` in Workspace (a name that doesn't exist = hide all)
function Kit.show(name)
	local sets = game:GetService("ServerStorage").ThumbnailSets
	for _, f in workspace:GetChildren() do
		if f:GetAttribute("ThumbSet") then
			f.Parent = sets
		end
	end
	local f = sets:FindFirstChild(name)
	if f then
		f:SetAttribute("ThumbSet", true)
		f.Parent = workspace
	end
end

function Kit.part(parent, size, cf, color, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color or Color3.new(1, 1, 1)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

return Kit
