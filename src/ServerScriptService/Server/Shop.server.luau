-- Item pedestals (server): every Model tagged ItemPedestal with an Item attribute (a key of Shared/ShopItems) gets a
-- floating copy of the item's model (child "Display", tag FloatSpin: the client turns and bobs it), a Buy / Take
-- prompt and a name + price label. Changing a pedestal's Item attribute swaps what it shows.
-- Getting an item: player attribute Owns<Key> = true (Free and Pass items) and ServerStorage.ItemGranted fires
-- (player, key, item) for gameplay code to hook into (products too). This script owns MarketplaceService.ProcessReceipt.
-- Other server code buys / takes an item the same way by firing ServerStorage.ShopUse (player, key).
-- Equip items (held items: ShopItems Equip): ServerStorage.ItemTake fires (player, key, free, stow) and the item's own
-- script makes the Tool (into the hand; stow = true: only into the hotbar). An owned pass's item: its owner takes it
-- from its pedestal (Take) into the hotbar, never into the hand (Brice, 2026-10-14: "walk up to it and put it in ur
-- inventory rather than immediately equipping"); one bought during the visit goes into the hotbar at once. Each
-- client relabels the prompt Take and the price OWNED for its owner (StarterPlayerScripts/Pedestals.local.luau: the
-- prompt's part is tagged ShopPrompt with the Item attribute).
-- Playtime items (ShopItems Kind "Playtime"): Take works once that room's wall is open for you (Shared/Playtime.luau,
-- checked here), then it's like an owned held item for Gives (ItemTake fires with free = true).
-- The HUD's Shop and Starter Pack windows (Shared/StoreUI.luau) buy through remote ShopBuy(key): any item in
-- Shared/Store.Order or the Starter Pack, the same way as a pedestal's Buy (an owned pass: nothing). The Starter Pack
-- (ShopItems StarterPack, a pass) makes you own its Includes (both coils) and hands out its Escapes once ever
-- (Server/Saves); owning it is checked on join like every pass.
local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local ShopItems = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopItems"))
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Playtime = require(ReplicatedStorage.Shared.Playtime)
local Analytics = require(script.Parent.Analytics)
local Remotes = require(script.Parent.Remotes)
local Saves = require(script.Parent.Saves)
local Store = require(ReplicatedStorage.Shared.Store)
local Money = require(ReplicatedStorage.Shared.Money)

local FLOAT = 1.2 -- gap between the pedestal's top and the item's bottom
local PROMPT_RANGE = 10
local COOLDOWN = 1 -- seconds between one player's prompt uses
local STUDIO = RunService:IsStudio()

local notice = Instance.new("RemoteEvent")
notice.Name = "ShopNotice"
notice.Parent = ReplicatedStorage

local granted = Instance.new("BindableEvent")
granted.Name = "ItemGranted"
granted.Parent = ServerStorage

local take = Instance.new("BindableEvent")
take.Name = "ItemTake"
take.Parent = ServerStorage

local lastUse: { [Player]: number } = {}

local function tell(player: Player, text: string)
	notice:FireClient(player, text)
end

-- owning a pass that includes others (the Starter Pack): own those too, and its escapes once ever
local function bundle(player: Player, key: string)
	local item = ShopItems[key]
	for _, included in item.Includes or {} do
		player:SetAttribute("Owns" .. included, true)
	end
	if item.Escapes then
		task.spawn(Saves.giveStarterEscapes, player, item.Escapes)
	end
end

-- credited = true: the count (Escapes / Spins) is already saved and added (Saves.creditPurchase): listeners of
-- ItemGranted mustn't add it again
local function grant(player: Player, key: string, credited: boolean?)
	local item = ShopItems[key]
	if item.Kind ~= "Product" and item.Kind ~= "Group" then
		player:SetAttribute("Owns" .. key, true)
		bundle(player, key)
	end
	granted:Fire(player, key, item, credited == true)
	if item.Kind == "Pass" then
		-- bought now: its held item (the Starter Pack's coils too) into the hotbar, not the hand; owned from before:
		-- taken from its pedestal (Brice, 2026-10-14: "walk up to it and put it in ur inventory")
		for _, held in { key, table.unpack(item.Includes or {}) } do
			if ShopItems[held] and ShopItems[held].Kind == "Pass" and ShopItems[held].Equip then
				take:Fire(player, held, false, true) -- (the item's script skips it if it's already there)
			end
		end
	end
	if item.Kind == "Pass" or item.Kind == "Product" then
		Remotes.event("Fx"):FireClient(player, "Bought") -- (a ka-ching for the buyer: Sfx.local)
	end
	tell(player, (if item.Kind == "Free" or item.Kind == "Group" then "Got " else "Bought ") .. item.Name .. "!")
end

-- an owner takes a held item from its pedestal into their hand (in it already: nothing happens); free = not owned
-- (a playtime room's item); stow = into the hotbar only (an owned pass's: nothing if it's there already)
local function equip(player: Player, key: string, free: boolean?, stow: boolean?)
	local item = ShopItems[key]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not humanoid or humanoid.Health <= 0 or not backpack or character:FindFirstChild(item.Name) then
		return
	end
	local tool = backpack:FindFirstChild(item.Name)
	if tool and tool:IsA("Tool") then
		if not stow then
			humanoid:EquipTool(tool)
		end
	else
		take:Fire(player, key, free == true, stow == true)
	end
end

local function use(player: Player, key: string)
	local now = os.clock()
	if now - (lastUse[player] or 0) < COOLDOWN then
		return
	end
	lastUse[player] = now
	local item = ShopItems[key]
	if not item then
		return
	end
	if item.Kind == "Group" then
		-- Brice's group only (Server/Group.server.luau keeps the player's InGroup attribute); others get the join prompt
		local character = player.Character
		if not player:GetAttribute("InGroup") then
			tell(player, "Join " .. GameConfig.Group.Name .. " to use the " .. item.Name .. "!")
			Remotes.event("GroupPrompt"):FireClient(player)
		elseif
			(character and character:FindFirstChild(item.Name))
			or (player:FindFirstChildOfClass("Backpack") and player.Backpack:FindFirstChild(item.Name))
		then
			tell(player, "You already have " .. item.Name) -- (a hotbar item: kept until you die)
		else
			grant(player, key)
		end
	elseif item.Kind == "Playtime" then
		local left = Playtime.timeLeft(player, item.Step)
		if Playtime.isOpen(player, item.Step) then
			equip(player, item.Gives, true)
		else
			tell(player, item.Name .. " unlocks in " .. (if left < math.huge then Playtime.clock(left) else "a bit"))
		end
	elseif item.Kind == "Free" and item.Gives then
		equip(player, item.Gives, true) -- (a free copy of a held item: in your hand until you die, never owned)
	elseif item.Equip and player:GetAttribute("Owns" .. key) then
		equip(player, key, false, item.Kind == "Pass") -- (a pass's item: into the hotbar, not the hand)
	elseif item.Kind ~= "Product" and player:GetAttribute("Owns" .. key) then
		tell(player, "You already have " .. item.Name)
	elseif item.Kind == "Free" then
		grant(player, key)
		if item.Equip then
			equip(player, key) -- (a free held item goes straight into your hand)
		end
	elseif item.Id == 0 then
		if STUDIO then
			grant(player, key) -- no pass / product yet: a free test in Studio only
		else
			tell(player, item.Name .. ": coming soon")
		end
	elseif item.Kind == "Pass" then
		Analytics.shopPrompted(player, key)
		MarketplaceService:PromptGamePassPurchase(player, item.Id)
	else
		Analytics.shopPrompted(player, key)
		MarketplaceService:PromptProductPurchase(player, item.Id)
	end
end

local useEvent = Instance.new("BindableEvent")
useEvent.Name = "ShopUse"
useEvent.Event:Connect(use)
useEvent.Parent = ServerStorage

-- the HUD's windows: buy an item from the Shop's list or the Starter Pack (an owned pass: nothing)
local sold: { [string]: boolean } = { StarterPack = true, Admin = true, Spins1 = true, Spins5 = true } -- (Admin: the HUD's
-- ADMIN window; Spins: the Daily wheel's buy bars)
for _, key in Store.Order do
	sold[key] = true
end

-- their cards' 3D previews: copies of the items' models where every client has them (the lobby's pedestals can be
-- streamed out far up the tower)
do
	local previews = Instance.new("Folder")
	previews.Name = "StorePreviews"
	local art = ServerStorage:FindFirstChild("Art")
	local keys = table.clone(Store.Order)
	for _, included in ShopItems.StarterPack.Includes do
		table.insert(keys, included)
	end
	for _, key in keys do
		local item = ShopItems[key]
		local model = art and item and item.Art and art:FindFirstChild(item.Art)
		if model and not previews:FindFirstChild(key) then
			local copy = model:Clone()
			copy.Name = key
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				elseif d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			if item.Tilt then
				copy:PivotTo(copy:GetPivot() * CFrame.Angles(math.rad(item.Tilt), 0, 0))
			end
			copy.Parent = previews
		end
	end
	previews.Parent = ReplicatedStorage
end
Remotes.event("ShopBuy").OnServerEvent:Connect(function(player, key)
	if typeof(key) ~= "string" or not sold[key] or not ShopItems[key] then
		return
	end
	if ShopItems[key].Kind == "Pass" and player:GetAttribute("Owns" .. key) then
		return
	end
	if ShopItems[key].PaidRandom then
		-- (paid random items: not sold where the player's country restricts them)
		local ok, policy = pcall(game:GetService("PolicyService").GetPolicyInfoForPlayerAsync, game:GetService("PolicyService"), player)
		local restricted = if ok and typeof(policy) == "table" then policy.ArePaidRandomItemsRestricted == true else not STUDIO
		if restricted then
			tell(player, "Spins can't be bought here")
			return
		end
	end
	use(player, key)
end)

-- a held item for Cash, until death (GameConfig.Trolls.CashItems; the Shop's gold button): the Cash is spent only
-- when the item can be handed over (save loaded, not owned for good, not already held this life, alive)
local cashBuyAt: { [Player]: number } = {}
Remotes.event("CashBuy").OnServerEvent:Connect(function(player, key)
	local cost = typeof(key) == "string" and GameConfig.Trolls.CashItems[key]
	local item = cost and ShopItems[key]
	if not cost or not item or os.clock() - (cashBuyAt[player] or 0) < COOLDOWN then
		return
	end
	cashBuyAt[player] = os.clock()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	if player:GetAttribute("Owns" .. key) or not Saves.isLoaded(player) or not humanoid or humanoid.Health <= 0 or not backpack then
		return
	end
	if backpack:FindFirstChild(item.Name) or (character :: Model):FindFirstChild(item.Name) then
		tell(player, "You already have the " .. item.Name)
		return
	end
	local cash = player:GetAttribute("Cash") or 0
	if cash < cost then
		Remotes.notify(player, "Need " .. Money.text(cost - cash) .. " more", "error")
		return
	end
	player:SetAttribute("Cash", cash - cost)
	take:Fire(player, key, true, true) -- (free = paid for in Cash: kept until death; into the hotbar)
	Analytics.cashBought(player, key)
	Remotes.notify(player, item.Name .. " until death: in your hotbar!")
end)
Players.PlayerRemoving:Connect(function(player)
	cashBuyAt[player] = nil
end)

local function label(parent: Instance, adornee: Attachment, item)
	-- a pass says PERMANENT in red between its name and price until you own it (Brice, 2026-10-14; the client's
	-- Pedestals.local hides it and shows OWNED)
	local pass = item.Kind == "Pass"
	local tall = if pass then 3.4 else 2.6
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Adornee = adornee
	gui.Size = UDim2.fromScale(8, tall) -- in studs
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = parent
	local function line(name: string, text: string, y: number, h: number, color: Color3)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		l.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Parent = l
	end
	-- (heights in studs: the name 1.56, PERMANENT 0.8, the price 1.04)
	line("Title", item.Name, 0, 1.56 / tall, Color3.new(1, 1, 1))
	local priceY = 1.56 / tall
	if pass then
		line("Permanent", "PERMANENT", priceY, 0.8 / tall, Color3.fromRGB(255, 70, 70))
		priceY = 2.36 / tall
	end
	if item.Kind == "Free" or item.Kind == "Playtime" then
		line("Price", "FREE", priceY, 1.04 / tall, Color3.fromRGB(110, 255, 120))
	elseif item.Kind == "Group" then
		line("Price", "GROUP", priceY, 1.04 / tall, Color3.fromRGB(255, 210, 60))
	else
		line("Price", "R$ " .. item.Price, priceY, 1.04 / tall, Color3.fromRGB(255, 225, 80))
	end
end

local function setup(pedestal: Instance)
	if not pedestal:IsA("Model") then
		return
	end
	for _, name in { "Display", "PromptPoint" } do
		local old = pedestal:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local key = pedestal:GetAttribute("Item")
	if key == nil then
		return -- an empty pedestal, waiting for its item
	end
	local item = ShopItems[key]
	local art = item and ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild(item.Art)
	if not art then
		warn("[Shop] pedestal " .. pedestal:GetFullName() .. ": no item / art for Item = " .. tostring(key))
		return
	end
	local pcf, psize = pedestal:GetBoundingBox()
	local top = pcf.Position.Y + psize.Y / 2
	local display = art:Clone()
	display.Name = "Display"
	for _, d in display:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	if item.Tilt then
		display:PivotTo(display:GetPivot() * CFrame.Angles(math.rad(item.Tilt), 0, 0))
	end
	local cf, size = display:GetBoundingBox()
	local center = Vector3.new(pcf.Position.X, top + FLOAT + size.Y / 2, pcf.Position.Z)
	display:PivotTo(display:GetPivot() + (center - cf.Position))
	display:SetAttribute("FloatCenter", center)
	display:SetAttribute("FloatPivot", display:GetPivot())
	display:AddTag("FloatSpin")
	display.Parent = pedestal

	local point = Instance.new("Part")
	point.Name = "PromptPoint"
	point.Anchored = true
	point.CanCollide = false
	point.CanQuery = false
	point.CanTouch = false
	point.Transparency = 1
	point.Size = Vector3.new(1, 1, 1)
	point.CFrame = CFrame.new(pcf.Position.X, top + 2, pcf.Position.Z)
	point:SetAttribute("Item", key)
	point:AddTag("ShopPrompt")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if item.Kind == "Free" or item.Kind == "Group" or item.Kind == "Playtime" then "Take" else "Buy"
	prompt.ObjectText = item.Name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = PROMPT_RANGE
	prompt.RequiresLineOfSight = false
	prompt.Parent = point
	prompt.Triggered:Connect(function(player)
		use(player, key)
	end)
	local labelAt = Instance.new("Attachment")
	labelAt.Name = "LabelPoint"
	labelAt.Parent = point
	labelAt.WorldPosition = Vector3.new(pcf.Position.X, top + FLOAT + size.Y + 1.6, pcf.Position.Z)
	label(point, labelAt, item)
	point.Parent = pedestal -- (last: clients see it with its prompt and label)
end

local function watch(pedestal: Instance)
	setup(pedestal)
	pedestal:GetAttributeChangedSignal("Item"):Connect(function()
		setup(pedestal)
	end)
end

CollectionService:GetInstanceAddedSignal("ItemPedestal"):Connect(watch)
for _, pedestal in CollectionService:GetTagged("ItemPedestal") do
	task.spawn(watch, pedestal)
end

-- passes: owned ones on join, bought ones when the purchase finishes (re-checked with Roblox)
local function checkPasses(player: Player)
	for key, item in ShopItems do
		if item.Kind == "Pass" and item.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, item.Id)
			if ok and owns then
				player:SetAttribute("Owns" .. key, true)
				bundle(player, key)
			end
		end
	end
	for _, key in GameConfig.Gifts[player.UserId] or {} do
		if ShopItems[key] and ShopItems[key].Kind == "Pass" then
			player:SetAttribute("Owns" .. key, true) -- (a pass Brice gave them: GameConfig.Gifts)
			bundle(player, key)
		end
	end
	player:SetAttribute("PassesChecked", true) -- (the HUD shows its buttons from now: no Starter Pack flash for owners)
end
Players.PlayerAdded:Connect(checkPasses)
for _, player in Players:GetPlayers() do
	task.spawn(checkPasses, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	for key, item in ShopItems do
		if item.Kind == "Pass" and item.Id == passId then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
			if ok and owns then
				grant(player, key)
			end
		end
	end
end)

-- products: granted once per receipt (Roblox re-sends a receipt until it's acknowledged). One that adds to a saved
-- count (Escapes, Spins) is written to the save with its receipt id first (Saves.creditPurchase; code review
-- 2026-10-18: granted before saving, a server crash within ~10 s lost a paid buy): acknowledged only once saved, and
-- never given twice. The rest (the nuke, Unlock Now) act at once and last only this visit.
local function savedCount(item): (string?, number)
	if item.Spins then
		return "Spins", item.Spins
	elseif item.Escapes then
		return "Escapes", item.Escapes
	end
	return nil, 0
end
local function processReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for key, item in ShopItems do
		if item.Kind == "Product" and item.Id == receipt.ProductId then
			local field, count = savedCount(item)
			if field then
				local result = Saves.creditPurchase(player, tostring(receipt.PurchaseId), field, count)
				if result == "later" then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				elseif result == "already" then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
				grant(player, key, result == "granted")
			else
				grant(player, key)
			end
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
MarketplaceService.ProcessReceipt = processReceipt
-- Studio only: workspace attribute DevReceipt = "<ProductId>:<PurchaseId>" runs a fake receipt for the first player
-- through the same code; the decision lands in DevReceiptResult
if game:GetService("RunService"):IsStudio() then
	workspace:GetAttributeChangedSignal("DevReceipt"):Connect(function()
		local v = workspace:GetAttribute("DevReceipt")
		if typeof(v) ~= "string" then
			return
		end
		workspace:SetAttribute("DevReceipt", nil)
		local productId, purchaseId = string.match(v, "^(%d+):(.+)$")
		local player = Players:GetPlayers()[1]
		if productId and player then
			local decision = processReceipt({ PlayerId = player.UserId, ProductId = tonumber(productId), PurchaseId = purchaseId })
			workspace:SetAttribute("DevReceiptResult", decision.Name)
		end
	end)
end
