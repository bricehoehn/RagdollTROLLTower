-- The outfits room: every mannequin (tag Mannequin, built by Map/Lobby) wears a real catalog outfit picked from
-- Roblox's bestselling paid items each server start (hair, shirt, pants, one accessory), so they're always on sale.
-- Walk up and press E (or click the green BUY sign) to buy the whole outfit in one Roblox purchase prompt; the game
-- earns the in-experience commission. If the catalog can't be read, the mannequins stay blank.
local AvatarEditorService = game:GetService("AvatarEditorService")
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")

local Remotes = require(script.Parent.Remotes)

local Outfits = {}

type Item = { Id: number, Name: string, Price: number, AssetType: string }

local SLOTS = {
	{ Enum.AvatarAssetType.HairAccessory },
	{ Enum.AvatarAssetType.Shirt },
	{ Enum.AvatarAssetType.Pants },
	{ Enum.AvatarAssetType.Hat, Enum.AvatarAssetType.FaceAccessory, Enum.AvatarAssetType.BackAccessory },
}

-- description property for each asset type
local PROPERTY = {
	HairAccessory = "HairAccessory",
	Hat = "HatAccessory",
	FaceAccessory = "FaceAccessory",
	BackAccessory = "BackAccessory",
	Shirt = "Shirt",
	Pants = "Pants",
}

local SKIN = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(234, 184, 146),
	Color3.fromRGB(204, 142, 105),
	Color3.fromRGB(124, 92, 70),
}

local function search(assetTypes: { Enum.AvatarAssetType }): { Item }
	local params = CatalogSearchParams.new()
	params.AssetTypes = assetTypes
	params.SortType = Enum.CatalogSortType.Bestselling
	params.MinPrice = 5
	params.Limit = 60
	local ok, pages = pcall(AvatarEditorService.SearchCatalogAsync, AvatarEditorService, params)
	if not ok then
		warn("[Outfits] catalog search failed: " .. tostring(pages))
		return {}
	end
	local list = {}
	for _, item in pages:GetCurrentPage() do
		local sellable = item.SaleLocationType == nil or item.SaleLocationType == "ShopAndAllExperiences"
		if item.ItemType == "Asset" and sellable and PROPERTY[item.AssetType] and (item.Price or 0) > 0 then
			table.insert(list, { Id = item.Id, Name = item.Name, Price = item.Price, AssetType = item.AssetType })
		end
	end
	return list
end

local outfitOf: { [Model]: { Item } } = {}

local function dress(mannequin: Model, items: { Item }, skin: Color3)
	local desc: any = Instance.new("HumanoidDescription")
	for _, part in { "HeadColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor", "TorsoColor" } do
		desc[part] = skin
	end
	for _, item in items do
		local property = PROPERTY[item.AssetType]
		if property == "Shirt" or property == "Pants" then
			desc[property] = item.Id
		else
			local current = desc[property]
			desc[property] = if current == "" then tostring(item.Id) else current .. "," .. item.Id
		end
	end
	local ok, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, desc, Enum.HumanoidRigType.R15)
	if not ok or not rig then
		warn("[Outfits] couldn't dress a mannequin: " .. tostring(rig))
		return
	end
	local humanoid = rig:FindFirstChildOfClass("Humanoid")
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		rig:Destroy()
		return
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local animate = rig:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	-- stand it where the blank body was: on top of the base, facing the same way
	local base = mannequin:FindFirstChild("Base") :: BasePart?
	if not base then
		rig:Destroy()
		return
	end
	local top = base.CFrame * CFrame.new(0, base.Size.Y / 2, 0)
	rig:PivotTo(top * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
	rig.Name = "Outfit"
	for _, name in { "LeftLeg", "RightLeg", "Torso", "LeftArm", "RightArm", "Head" } do
		local blank = mannequin:FindFirstChild(name)
		if blank then
			blank:Destroy()
		end
	end
	rig.Parent = mannequin
	outfitOf[mannequin] = items
	local total = 0
	for _, item in items do
		total += item.Price
	end
	local prompt = mannequin:FindFirstChild("BuyPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.ObjectText = "R$ " .. total
		prompt.Enabled = true
	end
end

local function buy(player: Player, mannequin: Model)
	local items = outfitOf[mannequin]
	if not items then
		Remotes.notify(player, "This outfit isn't ready yet!")
		return
	end
	local lineItems = {}
	for _, item in items do
		table.insert(lineItems, { Type = Enum.MarketplaceProductType.AvatarAsset, Id = tostring(item.Id) })
	end
	local ok, err = pcall(MarketplaceService.PromptBulkPurchase, MarketplaceService, player, lineItems, {})
	if not ok then
		warn("[Outfits] bulk purchase failed, offering the shirt: " .. tostring(err))
		for _, item in items do
			if item.AssetType == "Shirt" then
				pcall(MarketplaceService.PromptPurchase, MarketplaceService, player, item.Id)
				break
			end
		end
	end
end

function Outfits.Start()
	local mannequins = CollectionService:GetTagged("Mannequin")
	for _, mannequin in mannequins do
		local prompt = mannequin:FindFirstChild("BuyPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				buy(player, mannequin)
			end)
		end
		local click = mannequin:FindFirstChild("BuyClick", true)
		if click and click:IsA("ClickDetector") then
			click.MouseClick:Connect(function(player)
				buy(player, mannequin)
			end)
		end
	end
	task.spawn(function()
		local pools = {}
		for i, types in SLOTS do
			pools[i] = search(types)
		end
		if #pools[2] == 0 or #pools[3] == 0 then
			return -- no catalog: blank mannequins
		end
		local rng = Random.new()
		for _, pool in pools do
			for i = #pool, 2, -1 do
				local j = rng:NextInteger(1, i)
				pool[i], pool[j] = pool[j], pool[i]
			end
		end
		for n, mannequin in mannequins do
			local items = {}
			for _, pool in pools do
				if #pool > 0 then
					table.insert(items, pool[(n - 1) % #pool + 1])
				end
			end
			dress(mannequin, items, SKIN[(n - 1) % #SKIN + 1])
			task.wait(0.2)
		end
	end)
end

return Outfits
