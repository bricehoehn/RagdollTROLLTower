-- Buying (server side): pedestal Buy prompts (tag StorePedestal), the HUD's buy buttons (remote Buy), what each
-- pass and product gives, receipts (Data keeps them so a product is never granted twice) and live prices.
-- Passes and products are listed in Shared/Store; Id 0 = not created yet (Studio: a free test buy; live: "Coming
-- soon"). Other modules add product effects with Store.onProduct(key, fn).
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Store)
local Remotes = require(script.Parent.Remotes)
local Data = require(script.Parent.Data)
local Items = require(script.Parent.Items)
local Carry = require(script.Parent.Carry)
local Throw = require(script.Parent.Throw)

local Store = {}

local productHandlers: { [string]: (Player) -> () } = {}
local passById: { [number]: string } = {}
local productById: { [number]: string } = {}

-- live prices for the clients: ReplicatedStorage.Prices attributes Pass_<key> / Product_<key>
local prices = Instance.new("Folder")
prices.Name = "Prices"
prices.Parent = ReplicatedStorage

function Store.onProduct(key: string, fn: (Player) -> ())
	productHandlers[key] = fn
end

function Store.ownsPass(player: Player, key: string): boolean
	return player:GetAttribute("OwnsPass" .. key) == true
end

-- what a pass gives (run once per session per owner)
local function grantPass(player: Player, key: string)
	local pass = Config.Passes[key]
	if not pass or Store.ownsPass(player, key) then
		return
	end
	player:SetAttribute("OwnsPass" .. key, true)
	if pass.Item then
		Items.give(player, pass.Item, "Pass")
	end
	if pass.Pose then
		player:SetAttribute("OwnsPose" .. pass.Pose, true)
	end
	if pass.Admin then
		player:SetAttribute(pass.Admin, true)
	end
	if pass.Escapes then
		task.spawn(function()
			if Data.ready(player) and not player:GetAttribute("StarterGiven") then
				player:SetAttribute("StarterGiven", true)
				player:SetAttribute("Escapes", (player:GetAttribute("Escapes") or 0) + pass.Escapes)
				Data.save(player)
			end
		end)
	end
end

local function priceOf(kind: string, key: string): number
	local live = prices:GetAttribute(kind .. "_" .. key)
	if typeof(live) == "number" then
		return live
	end
	local entry = if kind == "Pass" then Config.Passes[key] else Config.Products[key]
	return entry and entry.Price or 0
end

-- start buying a pass or product for `player`
function Store.buy(player: Player, kind: string, key: string)
	local entry = if kind == "Pass" then Config.Passes[key] elseif kind == "Product" then Config.Products[key] else nil
	if not entry then
		return
	end
	if kind == "Pass" and Store.ownsPass(player, key) then
		Remotes.notify(player, "You already own " .. entry.Name .. "!")
		return
	end
	if entry.Id ~= 0 then
		if kind == "Pass" then
			MarketplaceService:PromptGamePassPurchase(player, entry.Id)
		else
			MarketplaceService:PromptProductPurchase(player, entry.Id)
		end
	elseif RunService:IsStudio() then
		Remotes.notify(player, "(Studio test) Bought " .. entry.Name .. " for free")
		if kind == "Pass" then
			grantPass(player, key)
		else
			local handler = productHandlers[key]
			if handler then
				handler(player)
			end
		end
	else
		Remotes.notify(player, entry.Name .. " is coming soon!")
	end
end

-- built-in products ---------------------------------------------------------------------------------------------
local rng = Random.new()

Store.onProduct("RagdollEveryone", function(buyer: Player)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if player ~= buyer and character and humanoid and humanoid.Health > 0 then
			Carry.letGo(character, "Drop")
			Carry.free(character)
			local dir = rng:NextUnitVector()
			Throw.fly(character, Vector3.new(dir.X, 0, dir.Z).Unit * 55 + Vector3.new(0, 95, 0), nil, {
				Fx = "Hit",
				Text = "RAGDOLLED!",
				Spin = 14,
			})
		end
	end
	for _, player in Players:GetPlayers() do
		Remotes.notify(player, buyer.DisplayName .. " RAGDOLLED EVERYONE!")
	end
	Remotes.event("Fx"):FireAllClients("Boom", buyer.Character)
end)

Store.onProduct("Escape", function(player: Player)
	player:SetAttribute("Escapes", (player:GetAttribute("Escapes") or 0) + Config.Products.Escape.Escapes)
	local character = player.Character
	if character and Carry.isCarried(character) then
		player:SetAttribute("Escapes", player:GetAttribute("Escapes") - 1)
		Carry.free(character, "Escape")
	end
end)

-- receipts --------------------------------------------------------------------------------------------------------
local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not Data.ready(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local profile = Data.get(player)
	if not profile then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(profile.Receipts, info.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key = productById[info.ProductId]
	local handler = key and productHandlers[key]
	if not handler then
		warn("[Store] no handler for product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, err = pcall(handler, player)
	if not ok then
		warn("[Store] product " .. key .. " failed: " .. tostring(err))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(profile.Receipts, info.PurchaseId)
	while #profile.Receipts > 60 do
		table.remove(profile.Receipts, 1)
	end
	Data.save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- live prices and the pedestal labels ---------------------------------------------------------------------------
local function refreshPrices()
	for kind, list in { Pass = Config.Passes, Product = Config.Products } do
		for key, entry in list do
			if entry.Id ~= 0 then
				local ok, info = pcall(
					MarketplaceService.GetProductInfo,
					MarketplaceService,
					entry.Id,
					if kind == "Pass" then Enum.InfoType.GamePass else Enum.InfoType.Product
				)
				if ok and info and typeof(info.PriceInRobux) == "number" then
					prices:SetAttribute(kind .. "_" .. key, info.PriceInRobux)
				end
			end
		end
	end
	for _, model in CollectionService:GetTagged("StorePedestal") do
		local kind, key = model:GetAttribute("StoreKind"), model:GetAttribute("StoreKey")
		local sub = model:FindFirstChild("Sub", true)
		if sub and sub:IsA("TextLabel") and kind and key then
			sub.Text = "R$ " .. priceOf(kind, key)
		end
	end
end

function Store.Start()
	for key, pass in Config.Passes do
		if pass.Id ~= 0 then
			passById[pass.Id] = key
		end
	end
	for key, product in Config.Products do
		if product.Id ~= 0 then
			productById[product.Id] = key
		end
	end
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = passById[passId]
		if purchased and key then
			-- ask Roblox again before granting (never trust the signal alone, e.g. for Admin)
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
			if ok and owns then
				grantPass(player, key)
				Remotes.notify(player, "Thanks! You got " .. Config.Passes[key].Name .. "!")
			end
		end
	end)

	local function onPlayer(player: Player)
		for key, pass in Config.Passes do
			if pass.Id ~= 0 then
				task.spawn(function()
					local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
					if ok and owns then
						grantPass(player, key)
					end
				end)
			end
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end

	local function hookPedestal(model: Instance)
		local prompt = model:FindFirstChild("BuyPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				local kind, key = model:GetAttribute("StoreKind"), model:GetAttribute("StoreKey")
				if typeof(kind) == "string" and typeof(key) == "string" then
					Store.buy(player, kind, key)
				end
			end)
		end
	end
	for _, model in CollectionService:GetTagged("StorePedestal") do
		hookPedestal(model)
	end
	CollectionService:GetInstanceAddedSignal("StorePedestal"):Connect(hookPedestal)

	local lastBuy: { [Player]: number } = {}
	Remotes.event("Buy").OnServerEvent:Connect(function(player, kind, key)
		if typeof(kind) ~= "string" or typeof(key) ~= "string" then
			return
		end
		local t = os.clock()
		if t - (lastBuy[player] or 0) < 0.5 then
			return
		end
		lastBuy[player] = t
		Store.buy(player, kind, key)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastBuy[player] = nil
	end)

	task.spawn(refreshPrices)
end

return Store
