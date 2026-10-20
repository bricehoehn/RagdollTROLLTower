-- Girl ad batch helpers (thumbnail copy of the place only): require a :Clone() from a ModuleScript
-- ServerStorage.ThumbnailSets.GirlKit. Recipe: Vault/work/thumbnails.md.
-- Girl ad batch helpers (thumbnail file only)
local Players = game:GetService("Players")
local AssetService = game:GetService("AssetService")
local K = {}
function K.A(x, y, z) return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0)) end
K.TROLLFACE = "rbxassetid://7120897383"

function K.pose(rig, rootCF, rot)
	rot = rot or {}
	local root = rig.HumanoidRootPart
	root.CFrame = rootCF
	local joints = {}
	for _, j in rig:GetDescendants() do
		if j:IsA("AnimationConstraint") or j:IsA("Motor6D") then table.insert(joints, j) end
	end
	local placed = { [root] = true }
	local progress = true
	while progress do
		progress = false
		for _, j in joints do
			local p0, p1, c0, c1
			if j:IsA("AnimationConstraint") then
				p0, p1, c0, c1 = j.Attachment0.Parent, j.Attachment1.Parent, j.Attachment0.CFrame, j.Attachment1.CFrame
			else
				p0, p1, c0, c1 = j.Part0, j.Part1, j.C0, j.C1
			end
			if placed[p0] and not placed[p1] then
				p1.CFrame = p0.CFrame * c0 * (rot[j.Name] or CFrame.identity) * c1:Inverse()
				placed[p1] = true
				progress = true
			end
		end
	end
	K.fixAcc(rig)
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end
	end
end

function K.fixAcc(rig)
	for _, acc in rig:GetChildren() do
		if acc:IsA("Accessory") and acc:FindFirstChild("Handle") then
			for _, att in acc.Handle:GetChildren() do
				if att:IsA("Attachment") then
					local body
					for _, bp in rig:GetChildren() do
						if bp:IsA("BasePart") and bp:FindFirstChild(att.Name) then body = bp[att.Name] end
					end
					if body then acc.Handle.CFrame = body.Parent.CFrame * body.CFrame * att.CFrame:Inverse() break end
				end
			end
		end
	end
end

-- moves every part of a rig by cf (applied in world space)
function K.xform(rig, cf)
	for _, p in rig:GetDescendants() do if p:IsA("BasePart") then p.CFrame = cf * p.CFrame end end
end
function K.move(rig, d) K.xform(rig, CFrame.new(d)) end
-- rotate a rig so its point `pivot` goes to `target`, turned by rot (world axes)
function K.pinRot(rig, pivot, target, rot)
	K.xform(rig, CFrame.new(target) * rot * CFrame.new(-pivot))
end

local function quiet(rig, name)
	rig.Name = name
	rig.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	rig.Humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	return rig
end

-- the bacon: Man body, Pal Hair, motorcycle shirt, green jeans; head = false (first person), or trollface
function K.bacon(head)
	local d = Instance.new("HumanoidDescription")
	d.Torso, d.RightArm, d.LeftArm, d.LeftLeg, d.RightLeg = 86500008, 86500036, 86500054, 86500064, 86500078
	d.Head = 86498048
	d.Shirt, d.Pants = 144076358, 144076760
	if head then d.HairAccessory = "63690008" end
	local s = Color3.fromRGB(232, 232, 232)
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = s, s, s, s, s, s
	local rig = quiet(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), "Troll")
	if head then
		for _, c in rig.Head:GetChildren() do if c:IsA("Decal") then c:Destroy() end end
		local f = Instance.new("Decal") f.Name = "face" f.Texture = K.TROLLFACE f.Parent = rig.Head
	else
		rig.Head:Destroy()
	end
	return rig
end

local FIELD = { Shirt = "Shirt", Pants = "Pants", TShirt = "GraphicTShirt", Face = "Face", HairAccessory = "HairAccessory",
	Hat = "HatAccessory", FaceAccessory = "FaceAccessory", NeckAccessory = "NeckAccessory", ShoulderAccessory = "ShouldersAccessory",
	FrontAccessory = "FrontAccessory", BackAccessory = "BackAccessory", WaistAccessory = "WaistAccessory" }
-- a girl from the outfit room (Shared/Outfits), built the way the mannequins are
function K.girl(name)
	local Outfits = require(game.ReplicatedStorage.Shared.Outfits:Clone())
	local o
	for _, x in Outfits.List do if x.Name == name then o = x end end
	local d
	local ok, det = pcall(AssetService.GetBundleDetailsAsync, AssetService, o.Bundle)
	if ok then
		for _, it in det.Items do
			if it.Type == "UserOutfit" then d = Players:GetHumanoidDescriptionFromOutfitId(it.Id) break end
		end
	end
	d = d or Instance.new("HumanoidDescription")
	if o.Face then d.Head = o.Face.Head end
	local s = o.Skin
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = s, s, s, s, s, s
	local lists = {}
	for _, it in o.Items do
		local f = FIELD[it[2]]
		if f and f:find("Accessory") then
			lists[f] = lists[f] or {}
			table.insert(lists[f], tostring(it[1]))
		elseif f then
			d[f] = it[1]
		end
	end
	for f, ids in lists do d[f] = table.concat(ids, ",") end
	return quiet(Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15), "Girl")
end

function K.set(name)
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
	local f = Instance.new("Folder")
	f.Name = name
	f:SetAttribute("ThumbSet", true)
	f.Parent = workspace
	return f
end

-- parts of rig touching anything outside `set` (names)
function K.hits(rig, set)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { set }
	local l = {}
	for _, p in rig:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and #workspace:GetPartsInPart(p, params) > 0 then
			table.insert(l, p.Name)
		end
	end
	return l
end

-- how well a head faces the camera (1 = straight at it)
function K.faceDot(rig, cam)
	local h = rig.Head.CFrame
	return h.LookVector:Dot((cam - h.Position).Unit)
end

return K
