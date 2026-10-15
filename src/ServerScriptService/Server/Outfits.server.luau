-- Outfit podiums (the outfit room: Workspace.Base.OutfitRoom.Podiums, Models tagged OutfitPodium with a Slot
-- attribute): each shows a mannequin wearing Shared/Outfits[Slot] (Brice, 2026-10-13: "clicking them adds the buyable
-- items all in one"). Buy (click the podium or the mannequin, or F / ButtonY at it) opens Roblox's bulk purchase of
-- the outfit: its bundle and every item (MarketplaceService:PromptBulkPurchase: server only, at most 20). Try On (E /
-- ButtonX) puts it on you until you press it again, try another one or press RESET; it stays on when you die and
-- respawn (Brice, 2026-10-14: "when u die u keep ur clothes ur wearing? but u can still use the reset button"): a
-- bundle outfit is its whole look
-- (body, head and all: the bundle's own outfit, AssetService:GetBundleDetailsAsync -> its UserOutfit ->
-- Players:GetHumanoidDescriptionFromOutfitId); an items-only one swaps clothes and accessories (your body, head, face
-- and skin stay). A podium with no outfit shows nothing (its BUY sign is turned off).
-- RESET (Brice, 2026-10-13, his reference's red RESET button: "reset to ur regular roblox character after trying
-- clothes on"): any Model tagged OutfitReset (the pillar in the outfit room's middle, red RESET buttons on its four
-- faces) puts your own look back: click / tap it or E / ButtonX at it.
local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Outfits = require(ReplicatedStorage.Shared.Outfits)
local Analytics = require(script.Parent.Analytics)

local MAX_ITEMS = 20 -- (PromptBulkPurchase's limit)
local IDLE = "rbxassetid://507766666" -- Roblox's R15 idle: the mannequins stand in its pose (a bare rig is a T-pose)
local PROMPT_REACH = 5 -- studs from the prompt (above the podium's middle): the podiums are 4 apart, so only the one
-- you stand in front of answers E / F (at 8 its neighbour's did)

-- item kind (Shared/Outfits) -> HumanoidDescription property
local FIELD = {
	Shirt = "Shirt",
	Pants = "Pants",
	TShirt = "GraphicTShirt",
	Face = "Face",
	HairAccessory = "HairAccessory",
	Hat = "HatAccessory",
	FaceAccessory = "FaceAccessory",
	NeckAccessory = "NeckAccessory",
	ShoulderAccessory = "ShouldersAccessory",
	FrontAccessory = "FrontAccessory",
	BackAccessory = "BackAccessory",
	WaistAccessory = "WaistAccessory",
}
local LISTS = { -- the properties that hold a comma-separated list of ids
	HairAccessory = true,
	HatAccessory = true,
	FaceAccessory = true,
	NeckAccessory = true,
	ShouldersAccessory = true,
	FrontAccessory = true,
	BackAccessory = true,
	WaistAccessory = true,
}

-- a bundle's own look (cached; nil if it has none or the catalog didn't answer)
local looks: { [number]: HumanoidDescription | false } = {}
local function bundleLook(bundleId: number): HumanoidDescription?
	local cached = looks[bundleId]
	if cached ~= nil then
		return if cached then cached else nil
	end
	local found: HumanoidDescription? = nil
	local ok, details = pcall(AssetService.GetBundleDetailsAsync, AssetService, bundleId)
	if ok and typeof(details) == "table" then
		for _, item in details.Items or {} do
			if item.Type == "UserOutfit" then
				local got, d = pcall(Players.GetHumanoidDescriptionFromOutfitId, Players, item.Id)
				if got then
					found = d
				end
				break
			end
		end
	end
	if not found then
		warn("[Outfits] no look for bundle " .. bundleId .. ": " .. tostring(if ok then "no outfit in it" else details))
	end
	looks[bundleId] = found or false
	return found
end

-- the outfit as a description: on top of `base` (a player's own: everything worn is replaced), or a mannequin's
-- (skin colored). A bundle outfit starts from the bundle's own look instead (its body, head, colors).
local function describe(outfit: Outfits.Outfit, base: HumanoidDescription?, skin: Color3?): HumanoidDescription
	local look = if outfit.Bundle then bundleLook(outfit.Bundle) else nil
	if look then
		-- (the outfit's clothes and accessories on the bundle's body: each kind the outfit has replaces the bundle's;
		-- body bundles come plain gray: the player's own skin colors when tried on, else the mannequin's skin)
		local d = look:Clone()
		if outfit.Face then
			d.Head = outfit.Face.Head -- (its own cute face: a face bundle's dynamic head)
		end
		if base then
			d.HeadColor, d.TorsoColor = base.HeadColor, base.TorsoColor
			d.LeftArmColor, d.RightArmColor = base.LeftArmColor, base.RightArmColor
			d.LeftLegColor, d.RightLegColor = base.LeftLegColor, base.RightLegColor
		elseif skin then
			d.HeadColor, d.TorsoColor = skin, skin
			d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin
		end
		local lists: { [string]: { string } } = {}
		for _, item in outfit.Items or {} do
			local field = FIELD[item[2]]
			if field and LISTS[field] then
				lists[field] = lists[field] or {}
				table.insert(lists[field], tostring(item[1]))
			elseif field then
				(d :: any)[field] = item[1]
			end
		end
		for field, ids in lists do
			(d :: any)[field] = table.concat(ids, ",")
		end
		return d
	end
	local d = if base then base:Clone() else Instance.new("HumanoidDescription")
	d:SetAccessories({}, true) -- (layered clothing too)
	d.Shirt, d.Pants, d.GraphicTShirt = 0, 0, 0
	if skin then
		d.HeadColor, d.TorsoColor = skin, skin
		d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin
	end
	local lists: { [string]: { string } } = {}
	for _, item in outfit.Items or {} do
		local field = FIELD[item[2]]
		if field and LISTS[field] then
			lists[field] = lists[field] or {}
			table.insert(lists[field], tostring(item[1]))
		elseif field then
			(d :: any)[field] = item[1]
		end
	end
	for field, ids in lists do
		(d :: any)[field] = table.concat(ids, ",")
	end
	return d
end

local function outfitOf(podium: Instance): (Outfits.Outfit?, number?)
	local slot = podium:GetAttribute("Slot")
	if typeof(slot) ~= "number" then
		return nil
	end
	return Outfits.List[slot], slot
end

-- Buy: every item in one Roblox prompt
local lastBuy: { [Player]: number } = {}
local function buy(player: Player, podium: Instance)
	local outfit = outfitOf(podium)
	if not outfit or os.clock() - (lastBuy[player] or 0) < 1 then
		return
	end
	lastBuy[player] = os.clock()
	local items = {}
	if outfit.Bundle then
		table.insert(items, { Type = Enum.MarketplaceProductType.AvatarBundle, Id = tostring(outfit.Bundle) })
	end
	if outfit.Face then
		table.insert(items, { Type = Enum.MarketplaceProductType.AvatarBundle, Id = tostring(outfit.Face.Bundle) })
	end
	for _, item in outfit.Items or {} do
		if #items < MAX_ITEMS then
			table.insert(items, { Type = Enum.MarketplaceProductType.AvatarAsset, Id = tostring(item[1]) })
		end
	end
	Analytics.action(player, "Outfit buy prompt")
	Analytics.outfit(player, "Outfit buy prompt", outfit.Name)
	local ok, err = pcall(MarketplaceService.PromptBulkPurchase, MarketplaceService, player, items, {})
	if not ok then
		warn("[Outfits] bulk purchase prompt failed: " .. tostring(err))
	end
end

-- a look on a body that may be Admin-sized (Model:ScaleTo): ApplyDescription rebuilds the body at normal size while
-- the model keeps its scale, so the next size press scaled from the wrong base (Brice, 2026-10-14: x2, reset, x2
-- "they are x4"; measured: scale 2 with normal-size parts). Back to x1 first, the look, then the size again (walk
-- speed and jump kept, like Admin's Size)
local function applyLook(character: Model, humanoid: Humanoid, description: HumanoidDescription): (boolean, any)
	local scale = character:GetScale()
	local speed, height, power = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower
	if scale ~= 1 then
		character:ScaleTo(1)
	end
	local ok, err = pcall(humanoid.ApplyDescription, humanoid, description)
	if scale ~= 1 and character.Parent then
		character:ScaleTo(scale)
	end
	humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower = speed, height, power
	return ok, err
end

-- Try On: your own look is kept to put back (taken before your first try-on: every new body comes in your own look)
local own: { [Player]: HumanoidDescription } = {}
local busy: { [Player]: boolean } = {}
local function tryOn(player: Player, podium: Instance)
	local outfit, slot = outfitOf(podium)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not outfit or not character or not humanoid or humanoid.Health <= 0 or busy[player] then
		return
	end
	if character:GetAttribute("Ragdolled") or character:GetAttribute("Carried") or character:GetAttribute("Carrying") then
		return
	end
	busy[player] = true
	local saved = own[player]
	if not saved then
		saved = humanoid:GetAppliedDescription()
		own[player] = saved
	end
	local wearing = player:GetAttribute("TryingOn") == slot
	local description = if wearing then saved else describe(outfit, saved)
	local ok, err = applyLook(character, humanoid, description)
	if ok then
		player:SetAttribute("TryingOn", if wearing then nil else slot)
		if not wearing then
			Analytics.outfit(player, "Outfit tried on", outfit.Name)
		end
	else
		warn("[Outfits] try on failed: " .. tostring(err))
	end
	busy[player] = nil
end

-- stand in the idle's pose: clients didn't show animations on an anchored body (the server played the idle, every
-- screen still showed the T-pose), so the server takes the idle's pose after a few frames and builds it into the
-- joints (child attachment / C1 = itself * pose⁻¹), then sends the mannequin to the clients again
local function standIdle(model: Model, humanoid: Humanoid, podium: Model)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local animation = Instance.new("Animation")
	animation.AnimationId = IDLE
	local ok, track = pcall(animator.LoadAnimation, animator, animation)
	if not ok then
		warn("[Outfits] idle pose failed: " .. tostring(track))
		return
	end
	track:Play(0)
	for _ = 1, 4 do
		RunService.Heartbeat:Wait()
	end
	local poses: { [Instance]: CFrame } = {}
	for _, joint in model:GetDescendants() do
		if (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) and joint.Name ~= "Root" then
			poses[joint] = joint.Transform
		end
	end
	track:Stop(0)
	track:Destroy()
	animator:Destroy()
	for joint, pose in poses do
		if joint:IsA("Motor6D") then
			joint.Transform = CFrame.identity
			joint.C1 *= pose:Inverse()
		elseif joint:IsA("AnimationConstraint") and joint.Attachment1 then
			joint.Transform = CFrame.identity
			joint.Attachment1.CFrame *= pose:Inverse()
		end
	end
	model.Parent = nil
	model.Parent = podium
end

local function mannequin(podium: Model, outfit: Outfits.Outfit, slot: number)
	local base = podium.PrimaryPart
	if not base then
		return
	end
	local skin = outfit.Skin or Outfits.Skins[(slot - 1) % #Outfits.Skins + 1]
	local ok, model =
		pcall(Players.CreateHumanoidModelFromDescription, Players, describe(outfit, nil, skin), Enum.HumanoidRigType.R15)
	if not ok or not podium.Parent then
		warn("[Outfits] mannequin for " .. outfit.Name .. " failed: " .. tostring(model))
		return
	end
	model.Name = "Mannequin"
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.BreakJointsOnDeath = false
	root.Anchored = true
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanTouch = false
		end
	end
	-- standing on the podium, facing the way it faces
	local top = base.Position + Vector3.new(0, base.Size.Y / 2 + humanoid.HipHeight + root.Size.Y / 2, 0)
	local look = base.CFrame.LookVector
	model:PivotTo(CFrame.lookAt(top, top + Vector3.new(look.X, 0, look.Z)))
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.MouseClick:Connect(function(player)
		buy(player, podium)
	end)
	click.Parent = model
	model.Parent = podium
	standIdle(model, humanoid, podium)
end

local function setup(podium: Instance)
	if not podium:IsA("Model") or not podium.PrimaryPart then
		return
	end
	local base = podium.PrimaryPart
	local outfit, slot = outfitOf(podium)
	local sign = base:FindFirstChild("BuySign")
	if sign and sign:IsA("SurfaceGui") then
		sign.Enabled = outfit ~= nil
	end
	if not outfit then
		return
	end
	-- prompts at chest height: Try On (E), Buy (F); clicking the podium or the mannequin buys too
	local at = Instance.new("Attachment")
	at.Name = "PromptPoint"
	at.Position = Vector3.new(0, 3.5, 0)
	at.Parent = base
	local try = Instance.new("ProximityPrompt")
	try.Name = "TryOn"
	try.ActionText = "Try On"
	try.ObjectText = outfit.Name .. (if outfit.Price then "  R$ " .. outfit.Price else "")
	try.KeyboardKeyCode = Enum.KeyCode.E
	try.GamepadKeyCode = Enum.KeyCode.ButtonX
	try.MaxActivationDistance = PROMPT_REACH
	try.RequiresLineOfSight = false
	try.UIOffset = Vector2.new(0, -40)
	try.Triggered:Connect(function(player)
		tryOn(player, podium)
	end)
	try.Parent = at
	local purchase = Instance.new("ProximityPrompt")
	purchase.Name = "Buy"
	purchase.ActionText = "Buy outfit"
	purchase.ObjectText = outfit.Name .. (if outfit.Price then "  R$ " .. outfit.Price else "")
	purchase.KeyboardKeyCode = Enum.KeyCode.F
	purchase.GamepadKeyCode = Enum.KeyCode.ButtonY
	purchase.MaxActivationDistance = PROMPT_REACH
	purchase.RequiresLineOfSight = false
	purchase.UIOffset = Vector2.new(0, 40)
	purchase.Triggered:Connect(function(player)
		buy(player, podium)
	end)
	purchase.Parent = at
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.MouseClick:Connect(function(player)
		buy(player, podium)
	end)
	click.Parent = base
	task.spawn(mannequin, podium, outfit, slot)
end

-- RESET: back to your own look (nothing to do if you aren't trying anything on)
local function reset(player: Player)
	local saved = own[player]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not saved or not humanoid or humanoid.Health <= 0 or busy[player] then
		return
	end
	if player:GetAttribute("TryingOn") == nil then
		return
	end
	busy[player] = true
	local ok, err = applyLook(character, humanoid, saved)
	if ok then
		player:SetAttribute("TryingOn", nil)
	else
		warn("[Outfits] reset failed: " .. tostring(err))
	end
	busy[player] = nil
end

local function setupReset(model: Instance)
	local pillar = model:IsA("Model") and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"))
	if not pillar then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Reset"
	prompt.ObjectText = "Your own look"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Triggered:Connect(reset)
	prompt.Parent = pillar
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 24
	click.MouseClick:Connect(reset)
	click.Parent = model
end

for _, model in CollectionService:GetTagged("OutfitReset") do
	task.spawn(setupReset, model)
end
CollectionService:GetInstanceAddedSignal("OutfitReset"):Connect(setupReset)

-- a new body comes in your own look: the outfit you were trying on goes back on (TryingOn stays set meanwhile)
local function respawned(player: Player, character: Model)
	local slot = player:GetAttribute("TryingOn")
	local outfit = typeof(slot) == "number" and Outfits.List[slot]
	local saved = own[player]
	if not outfit or not saved then
		player:SetAttribute("TryingOn", nil)
		return
	end
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	while humanoid and not character:IsDescendantOf(workspace) and player.Character == character do
		task.wait()
	end
	if not humanoid or player.Character ~= character or busy[player] then
		return
	end
	busy[player] = true
	local ok, err = applyLook(character, humanoid, describe(outfit, saved))
	if not ok then
		player:SetAttribute("TryingOn", nil)
		warn("[Outfits] outfit back on after a respawn failed: " .. tostring(err))
	end
	busy[player] = nil
end
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		respawned(player, character)
	end)
end)
Players.PlayerRemoving:Connect(function(player)
	own[player] = nil
	busy[player] = nil
	lastBuy[player] = nil
end)

for _, podium in CollectionService:GetTagged("OutfitPodium") do
	task.spawn(setup, podium)
end
CollectionService:GetInstanceAddedSignal("OutfitPodium"):Connect(setup)
