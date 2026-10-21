--!strict
-- What's inside the HUD's Shop and Starter Pack windows (client; StarterPlayerScripts/Hud.local.luau fills them).
--   StoreUI.shop(content): a scrolling grid of cards, one per Shared/Store.Order item: its 3D model (the server's
--     ReplicatedStorage.StorePreviews copy), name, one line (Store.Blurb) and a studded R$ button. A pass you own
--     says OWNED; an item with no id yet says SOON in the live game (Studio: free tests, like the pedestals).
--   StoreUI.starterPack(content): what's in the pack (both coils, 3 Escapes), what that's worth one by one, and
--     the R$ button (OWNED once you have it).
-- Buying: remote ShopBuy(key) (Server/Shop.server.luau checks it and opens Roblox's purchase prompt). The Escape card's
-- button is split in two the same size (Brice, 2026-10-19): R$ and Cash (remote Escape("Cash"): Server/Carry
-- checks and spends the balance); so are the coils', swatter's and pan's (GameConfig.Trolls.CashItems, remote
-- CashBuy: Server/Shop), whose Cash half says UNTIL DEATH; a pass you own for good = one OWNED button (Brice,
-- 2026-10-21). The shop's top line shows your Cash the way the HUD does: the money noob + "$3,200".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")

local Shared = script.Parent
local ShopItems = require(Shared:WaitForChild("ShopItems"))
local Store = require(Shared:WaitForChild("Store"))
local StudUI = require(Shared:WaitForChild("StudUI"))
local Prices = require(Shared:WaitForChild("Prices"))

local player = Players.LocalPlayer
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ShopBuy") :: RemoteEvent
local escapeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Escape") :: RemoteEvent
local cashBuyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CashBuy") :: RemoteEvent
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Money = require(Shared:WaitForChild("Money"))

local STUDIO = RunService:IsStudio()
local ROBUX = "rbxasset://textures/ui/common/robux.png"
local GREEN = Color3.fromRGB(53, 199, 89)
local GRAY = Color3.fromRGB(150, 156, 168)
local RED = Color3.fromRGB(235, 70, 70)
local GOLD = Color3.fromRGB(255, 176, 32) -- (Cash)
local INK = Color3.fromRGB(40, 42, 54)
local SOFT_INK = Color3.fromRGB(96, 100, 116)
local FONT = StudUI.FONT
local CARD_TALL = 1.3 -- (a card's height, of its width)

local StoreUI = {}

local function plain(parent: Instance, text: string, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = text
	for k, v in props do
		(label :: any)[k] = v
	end
	label.Parent = parent
	return label
end

-- a card's thin outline (no backing shape beside it, unlike StudUI.outline: in a grid that would be a cell of its own)
local function edgeLine(frame: GuiObject, ratio: number, color: Color3)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Parent = frame
	local function fit()
		stroke.Thickness = math.max(1, math.floor(frame.AbsoluteSize.X * ratio + 0.5))
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- the item's model in a little 3D view, turned a bit toward you
local function preview(parent: GuiObject, key: string): ViewportFrame?
	local folder = ReplicatedStorage:WaitForChild("StorePreviews", 10)
	local source = folder and folder:FindFirstChild(key)
	if not source or not source:IsA("Model") then
		return nil
	end
	local model = source:Clone()
	local view = Instance.new("ViewportFrame")
	view.Name = "Preview"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(190, 190, 200)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.6, -1, -0.8)
	view.ZIndex = parent.ZIndex + 1
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	local cf, size = model:GetBoundingBox()
	model:PivotTo(model:GetPivot() - cf.Position) -- (its middle at the origin)
	local radius = size.Magnitude / 2
	local distance = radius / math.tan(math.rad(camera.FieldOfView / 2)) * 1.02
	camera.CFrame = CFrame.lookAt(Vector3.new(0.55, 0.35, 0.76).Unit * distance, Vector3.zero)
	model.Parent = view
	view.Parent = parent
	return view
end

-- a red tile standing in for the Escape (it has no model): big text, "x3" in the Starter Pack
local function escapeTile(parent: GuiObject, big: string, small: string)
	local tile = Instance.new("Frame")
	tile.Name = "EscapeTile"
	tile.AnchorPoint = Vector2.new(0.5, 0.5)
	tile.Position = UDim2.fromScale(0.5, 0.5)
	tile.Size = UDim2.fromScale(0.62, 0.62)
	tile.SizeConstraint = Enum.SizeConstraint.RelativeYY
	tile.BackgroundColor3 = RED
	tile.ZIndex = parent.ZIndex + 1
	StudUI.round(tile, 0.16)
	tile.Parent = parent
	StudUI.outline(tile, tile, 0.04, RED:Lerp(Color3.new(0, 0, 0), 0.62))
	StudUI.text(tile, big, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.14),
		Size = UDim2.fromScale(0.86, 0.46),
		ZIndex = tile.ZIndex + 1,
	}, 0.1)
	StudUI.text(tile, small, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.62),
		Size = UDim2.fromScale(0.86, 0.22),
		ZIndex = tile.ZIndex + 1,
	}, 0.1)
end

-- the studded R$ button in `slot` for `key`, kept up to date (OWNED once a pass is yours; SOON live with no id; the
-- price this player pays: Shared/Prices)
local function buyButton(slot: GuiObject, key: string, aspect: number)
	local item = ShopItems[key]
	local current: GuiObject? = nil
	local shown = ""
	local function refresh()
		local owned = item.Kind == "Pass" and player:GetAttribute("Owns" .. key) == true
		local soon = item.Id == 0 and not STUDIO
		local state = if owned then "owned" elseif soon then "soon" else "buy"
		local price = Prices.text(key)
		if state .. price == shown then
			return
		end
		shown = state .. price
		if current then
			current:Destroy()
		end
		local button = StudUI.bar({
			Name = "Buy",
			Color = if state == "buy" then GREEN else GRAY,
			Text = if state == "owned" then "OWNED" elseif state == "soon" then "SOON" else price,
			Icon = if state == "buy" then ROBUX else nil,
			Aspect = aspect,
			OnClick = function()
				if state == "buy" then
					buyRemote:FireServer(key)
				end
			end,
		})
		button.Size = UDim2.fromScale(1, 1)
		button.ZIndex = slot.ZIndex + 1
		button.Parent = slot
		current = button
	end
	player:GetAttributeChangedSignal("Owns" .. key):Connect(refresh)
	Prices.Changed:Connect(refresh)
	refresh()
end

-- the Cash half of a card's button: grey while you can't afford it (a press still says why); `sub` = a second line
local function cashButton(slot: GuiObject, aspect: number, cost: number, onClick: () -> (), sub: string?)
	local current: GuiObject? = nil
	local shown: boolean? = nil
	local function refresh()
		local afford = (player:GetAttribute("Cash") or 0) >= cost
		if afford == shown then
			return
		end
		shown = afford
		if current then
			current:Destroy()
		end
		local button = StudUI.bar({
			Name = "BuyCash",
			Color = if afford then GOLD else GRAY,
			Text = Money.text(cost) .. (if sub then "\n" .. sub else ""),
			Aspect = aspect,
			OnClick = onClick,
		})
		button.Size = UDim2.fromScale(1, 1)
		button.ZIndex = slot.ZIndex + 1
		button.Parent = slot
		current = button
	end
	player:GetAttributeChangedSignal("Cash"):Connect(refresh)
	refresh()
end

-- one shop card; returns its title and line (the grid sets their text sizes: one size for every card)
local function card(parent: Instance, key: string, order: number, edge: Color3): (TextLabel, TextLabel)
	local item = ShopItems[key]
	local frame = Instance.new("Frame")
	frame.Name = "Card_" .. key
	frame.LayoutOrder = order
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.ZIndex = 3
	StudUI.round(frame, 0.07)
	frame.Parent = parent
	edgeLine(frame, 0.012, edge)
	local art = Instance.new("Frame")
	art.Name = "Art"
	art.Position = UDim2.fromScale(0.07, 0.05)
	art.Size = UDim2.fromScale(0.86, 0.47)
	art.BackgroundColor3 = Color3.fromRGB(236, 243, 252)
	art.ZIndex = 4
	StudUI.round(art, 0.08)
	art.Parent = frame
	if key == "Escape" then
		escapeTile(art, "ESCAPE", "BREAK FREE")
	elseif key == "Escape20" then
		escapeTile(art, "x20", "ESCAPES")
	elseif item.Icon then
		local icon = Instance.new("ImageLabel") -- (a pass's own icon: ShopItems Icon)
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.92, 0.92)
		icon.ScaleType = Enum.ScaleType.Stretch
		icon.Image = "rbxassetid://" .. item.Icon
		-- (cropped to its circle: the 150 x 150 icon's middle 132 px, rounded; Brice: "crop all the circle icons")
		icon.ImageRectOffset = Vector2.new(9, 9)
		icon.ImageRectSize = Vector2.new(132, 132)
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.Parent = icon
		StudUI.round(icon, 0.5)
		icon.ZIndex = 5
		icon.Parent = art
	elseif not preview(art, key) then
		plain(art, item.Name, { Size = UDim2.fromScale(1, 1), TextColor3 = SOFT_INK, ZIndex = 5 })
	end
	local title = plain(frame, item.Name, {
		Name = "Title",
		Position = UDim2.fromScale(0.07, 0.54),
		Size = UDim2.fromScale(0.86, 0.11),
		TextScaled = false,
		ZIndex = 4,
	})
	local blurb = plain(frame, Store.Blurb[key] or "", {
		Name = "Blurb",
		Position = UDim2.fromScale(0.07, 0.655),
		Size = UDim2.fromScale(0.86, 0.13),
		TextColor3 = SOFT_INK,
		TextScaled = false,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 4,
	})
	if key == "Escape" then
		-- (how many you have saved up)
		local function count()
			local n = player:GetAttribute("Escapes") or 0
			blurb.Text = Store.Blurb.Escape .. (if n > 0 then " You have " .. n .. "." else "")
		end
		player:GetAttributeChangedSignal("Escapes"):Connect(count)
		count()
	end
	local slot = Instance.new("Frame")
	slot.Name = "BuySlot"
	slot.BackgroundTransparency = 1
	slot.Position = UDim2.fromScale(0.07, 0.8)
	slot.Size = UDim2.fromScale(0.86, 0.15)
	slot.ZIndex = 4
	slot.Parent = frame
	local aspect = 0.86 / (0.15 * CARD_TALL)
	-- two halves the same size, a small gap between: R$ | Cash
	local function split(cost: number, onClick: () -> (), sub: string?)
		for i, fill in { function(half) buyButton(half, key, aspect * 0.48) end, function(half) cashButton(half, aspect * 0.48, cost, onClick, sub) end } do
			local half = Instance.new("Frame")
			half.Name = if i == 1 then "Robux" else "Cash"
			half.BackgroundTransparency = 1
			half.Position = UDim2.fromScale(if i == 1 then 0 else 0.52, 0)
			half.Size = UDim2.fromScale(0.48, 1)
			half.ZIndex = slot.ZIndex
			half.Parent = slot
			fill(half)
		end
	end
	local lifeCost = GameConfig.Trolls.CashItems[key]
	if key == "Escape" then
		split(GameConfig.Trolls.EscapeCash, function()
			escapeRemote:FireServer("Cash")
		end)
	elseif lifeCost then
		-- (owned for good = one OWNED button; else R$ for good | Cash until death)
		local shownOwned: boolean? = nil
		local function fill()
			local owned = player:GetAttribute("Owns" .. key) == true
			if owned == shownOwned then
				return
			end
			shownOwned = owned
			slot:ClearAllChildren()
			if owned then
				buyButton(slot, key, aspect)
			else
				split(lifeCost, function()
					cashBuyRemote:FireServer(key)
				end, "UNTIL DEATH")
			end
		end
		player:GetAttributeChangedSignal("Owns" .. key):Connect(fill)
		fill()
	else
		buyButton(slot, key, aspect)
	end
	return title, blurb
end

-- a frame's width without the windows' pop-up animation (their UIScale): AbsoluteSize shrinks and grows with it, and
-- pixel sizes set inside it are scaled again (Brice, 2026-10-14: the shop showed 2 cards a row, then 3, while the
-- window popped open, overshooting to ~1.1); nil while it's nearly closed
local function unscaledWidth(gui: GuiObject): number?
	local scale = 1
	local node: Instance? = gui
	while node and not node:IsA("LayerCollector") do
		local uiScale = node:FindFirstChildOfClass("UIScale")
		if uiScale then
			scale *= uiScale.Scale
		end
		node = node.Parent
	end
	return if scale > 0.05 then gui.AbsoluteSize.X / scale else nil
end

function StoreUI.shop(content: Frame, color: Color3)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Items"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(0, 40)
	scroll.Size = UDim2.new(1, 0, 1, -40)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = color:Lerp(Color3.new(0, 0, 0), 0.4)
	scroll.ZIndex = 3
	scroll.Parent = content
	-- your Cash, centred over the cards, the way the HUD shows it (Brice, 2026-10-21: the gold "Cash: $200" pill
	-- "doesnt exactly match the ui vibe"): the money noob + outlined white "$200", the pair centred together
	local BAL_H, BAL_TEXT, BAL_GAP = 36, 26, 6 -- (px: the picture's height, the words' size, the gap between)
	local balance = Instance.new("Frame")
	balance.Name = "Balance"
	balance.AnchorPoint = Vector2.new(0.5, 0)
	balance.Position = UDim2.new(0.5, 0, 0, 2)
	balance.Size = UDim2.fromOffset(BAL_H, BAL_H)
	balance.BackgroundTransparency = 1
	balance.ZIndex = 3
	balance.Parent = content
	local noob = Instance.new("ImageLabel")
	noob.Name = "Icon"
	noob.Image = StudUI.Icons.Cash
	noob.BackgroundTransparency = 1
	noob.Size = UDim2.fromOffset(BAL_H, BAL_H)
	noob.ZIndex = 4
	noob.Parent = balance
	local balanceText = StudUI.text(balance, "", {
		Name = "Text",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, BAL_H + BAL_GAP, 0.5, 0),
		Size = UDim2.fromOffset(0, BAL_TEXT + 6),
		TextScaled = false,
		TextWrapped = false, -- (StudUI.text's TextScaled had turned it on)
		TextSize = BAL_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 4,
	})
	-- (the words' box fits the words, so the pair stays centred as the number grows; measured by TextService, since
	-- TextBounds shrinks and grows with the window's pop-up UIScale)
	local measure = Instance.new("GetTextBoundsParams")
	measure.Font = balanceText.FontFace
	measure.Size = BAL_TEXT
	local function showBalance()
		local text = Money.text(player:GetAttribute("Cash") or 0)
		measure.Text = text
		local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, measure)
		local wide = math.ceil(if ok then bounds.X else #text * BAL_TEXT * 0.6) + 4
		balanceText.Text = text
		balanceText.Size = UDim2.fromOffset(wide, BAL_TEXT + 6)
		balance.Size = UDim2.fromOffset(BAL_H + BAL_GAP + wide, BAL_H)
	end
	player:GetAttributeChangedSignal("Cash"):Connect(showBalance)
	task.spawn(showBalance) -- (it waits on TextService)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 10)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = scroll
	local grid = Instance.new("UIGridLayout")
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirectionMaxCells = 3
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = scroll
	local texts: { { TextLabel } } = {}
	local lastWidth = 0
	local function fit()
		local full = unscaledWidth(scroll)
		if not full or math.abs(full - lastWidth) < 1 then
			return
		end
		lastWidth = full
		local width = full - 18
		local gap = math.max(6, math.floor(width * 0.03))
		local cell = math.floor((width - gap * 2) / 3)
		grid.CellPadding = UDim2.fromOffset(gap, gap)
		grid.CellSize = UDim2.fromOffset(cell, math.floor(cell * CARD_TALL))
		-- (one title size and one line size on every card: the longest title, KILL EVERYONE, still fits)
		for _, pair in texts do
			pair[1].TextSize = math.max(8, math.floor(cell * 0.11))
			pair[2].TextSize = math.max(7, math.floor(cell * 0.068))
		end
	end
	local edge = color:Lerp(Color3.new(0, 0, 0), 0.55)
	for i, key in Store.Order do
		if ShopItems[key] then
			local title, blurb = card(scroll, key, i, edge)
			table.insert(texts, { title, blurb })
		end
	end
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

function StoreUI.starterPack(content: Frame, color: Color3)
	local pack = ShopItems.StarterPack
	local edge = color:Lerp(Color3.new(0, 0, 0), 0.55)
	local slots = {}
	for _, key in pack.Includes do
		table.insert(slots, { key = key, name = ShopItems[key].Name })
	end
	table.insert(slots, { key = "Escape", name = pack.Escapes .. " Escapes" })
	local width = 0.28
	local gap = (1 - #slots * width) / (#slots + 1)
	for i, slot in slots do
		local frame = Instance.new("Frame")
		frame.Name = "Has_" .. slot.key
		frame.Position = UDim2.fromScale(gap + (i - 1) * (width + gap), 0.02)
		frame.Size = UDim2.fromScale(width, 0.6)
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frame.ZIndex = 3
		StudUI.round(frame, 0.07)
		frame.Parent = content
		edgeLine(frame, 0.012, edge)
		local art = Instance.new("Frame")
		art.Name = "Art"
		art.Position = UDim2.fromScale(0.08, 0.06)
		art.Size = UDim2.fromScale(0.84, 0.68)
		art.BackgroundColor3 = Color3.fromRGB(236, 243, 252)
		art.ZIndex = 4
		StudUI.round(art, 0.08)
		art.Parent = frame
		if slot.key == "Escape" then
			escapeTile(art, "x" .. pack.Escapes, "ESCAPES")
		else
			preview(art, slot.key)
		end
		plain(frame, slot.name, {
			Name = "Title",
			Position = UDim2.fromScale(0.06, 0.78),
			Size = UDim2.fromScale(0.88, 0.16),
			ZIndex = 4,
		})
	end
	local worth = Store.packWorth(ShopItems)
	plain(content, "Worth <s>R$ " .. worth .. "</s> on their own!", {
		Name = "Worth",
		RichText = true,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.65),
		Size = UDim2.fromScale(0.8, 0.09),
		TextColor3 = SOFT_INK,
		ZIndex = 3,
	})
	local slot = Instance.new("Frame")
	slot.Name = "BuySlot"
	slot.BackgroundTransparency = 1
	slot.AnchorPoint = Vector2.new(0.5, 0)
	slot.Position = UDim2.fromScale(0.5, 0.78)
	slot.Size = UDim2.fromScale(0.46, 0.17)
	slot.ZIndex = 3
	slot.Parent = content
	-- (the content box is ~1.85 wide per tall: the button's shape on screen)
	buyButton(slot, "StarterPack", 0.46 * 1.85 / 0.17)
end

-- the Starter Pack button's tag: how much less the pack costs than its things one by one ("27% OFF": worth R$ 40 for
-- R$ 29; Brice, 2026-10-14: "x1 VALUE" was no selling point)
function StoreUI.packTag(): string
	local off = math.floor((1 - ShopItems.StarterPack.Price / Store.packWorth(ShopItems)) * 100)
	return off .. "% OFF"
end

return StoreUI
