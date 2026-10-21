--!strict
-- The HUD (Brice, 2026-10-13, work order docs/archive/HUD_PROMPT.md, design: the Figma file "TROLL Ragdoll Tower UI"): studded
-- buttons on the left (Starter Pack with its value tag, Shop, Daily, Settings) and on the right (Admin, Animations);
-- each opens its own window, empty for now ("coming soon"). Pictures only, no words under them (Brice, 2026-10-14:
-- "remove the words"). Look and feel (hover / press / sounds / pop-up windows): Shared/StudUI.
-- Layout: PC and console (Roblox-Core rule, measured at 1920 x 1080): the left column starts under Roblox's chat box
-- (y 436), the right pair in the screen's bottom quarter (Roblox's player list covers anything higher in a full server), scaled with the screen's height (on a
-- short screen the left four become a 2 x 2 grid). Phones and tablets: one column down the left side, all one size,
-- centred a little above the middle between Roblox's top bar and the thumbstick, the right pair level with it. Everywhere a quarter smaller than the design
-- and close to the screen's sides (Brice, 2026-10-17: "the buttons are huge ... near the edge of left. same w 2 buttons
-- on the right, moved to the right. and make em a bit smaller"): SIZE, EDGE; on phones the gui ignores the device's
-- safe area (ScreenInsets None: it kept them ~65 points in from each side) and keeps EDGE_TOUCH from the sides.
-- Bottom left: your Trolls and Cash (below), and the pop that flies into them for every Troll.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local StudUI = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudUI"))
local GameConfig = require(ReplicatedStorage.Shared:WaitForChild("GameConfig"))
local StoreUI = require(ReplicatedStorage.Shared:WaitForChild("StoreUI"))
local AdminUI = require(ReplicatedStorage.Shared:WaitForChild("AdminUI"))
local SettingsUI = require(ReplicatedStorage.Shared:WaitForChild("SettingsUI"))
local DailyUI = require(ReplicatedStorage.Shared:WaitForChild("DailyUI"))

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Hud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true -- (screen pixels, like the chat box and player list measurements)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 8 -- (under the grab / throw HUD, 9: its ESCAPE button stays on top)
gui.Parent = player:WaitForChild("PlayerGui")

local layer = StudUI.windows(gui)

type Spec = {
	key: string,
	title: string,
	center: string?,
	color: Color3, -- (its window's title bar)
	top: Color3, -- the button: two-tone, top to bottom (Brice, 2026-10-15: "the shine and two tone really nice adds depth")
	bottom: Color3,
	tag: string?,
	size: number, -- (the tile's width in the 1920 x 1080 column)
	fill: ((content: Frame, color: Color3) -> ())?, -- (what goes in its window; else "coming soon")
	width: number?, -- (its window's width on a big screen; 760 when not set)
}
type Item = { spec: Spec, props: StudUI.ButtonProps, button: StudUI.Button, window: StudUI.Window? }

local LEFT: { Spec } = {
	{ key = "StarterPack", title = "Starter Pack", color = Color3.fromRGB(255, 197, 49), top = Color3.fromRGB(255, 226, 92),
		bottom = Color3.fromRGB(255, 146, 28), tag = StoreUI.packTag(), size = 116, fill = StoreUI.starterPack },
	{ key = "Shop", title = "Shop", color = Color3.fromRGB(53, 199, 89), top = Color3.fromRGB(132, 232, 84),
		bottom = Color3.fromRGB(22, 164, 84), size = 80, fill = StoreUI.shop },
	{ key = "Daily", title = "Daily Rewards", color = Color3.fromRGB(58, 160, 255), top = Color3.fromRGB(96, 206, 255),
		bottom = Color3.fromRGB(38, 104, 238), size = 80, fill = DailyUI.fill, width = 960 },
	{ key = "Settings", title = "Settings", color = Color3.fromRGB(140, 150, 168), top = Color3.fromRGB(186, 196, 212),
		bottom = Color3.fromRGB(100, 110, 132), size = 80, fill = SettingsUI.fill },
}
local RIGHT: { Spec } = {
	{ key = "Admin", title = "Admin", center = "ADMIN", color = Color3.fromRGB(38, 38, 44), top = Color3.fromRGB(78, 78, 92),
		bottom = Color3.fromRGB(18, 18, 24), size = 104, fill = AdminUI.fill },
	{ key = "Animations", title = "Animations", color = Color3.fromRGB(166, 107, 255), top = Color3.fromRGB(222, 136, 255),
		bottom = Color3.fromRGB(124, 66, 240), size = 104 },
}

local CHAT_BOTTOM = 436 -- (Roblox's chat box ends at y 424 on PC, + 12)
local LIST_BOTTOM = 402 -- (the player list ends at y 390, + 12)
local EDGE = 12 -- px from the screen's sides on PC / console (was 20, scaled)
local EDGE_TOUCH = 10 -- points from the sides on phones / tablets
local SIZE = 0.75 -- every button this share of its design size (Brice, 2026-10-17: smaller)
local PC_BIGGER = 1.25 -- PC / console: buttons and windows a quarter bigger (Brice, 2026-10-19: "ui is too small on pc";
-- phones keep SIZE)
local GAP = 12
local TAG_ABOVE = 0.34 -- (the value tag pokes this far above its tile, of the tile's width)
local GRID_TILE = 100 -- (the 2 x 2 grid's tiles, all one size)
local GRID_PITCH = GRID_TILE + GAP -- (tile to tile across the grid)

local items: { [string]: Item } = {}

-- `width`: the window's width on a big screen (760; the Daily wheel's is wider: spec.width), shrunk to fit smaller ones
local function fitWindow(window: StudUI.Window, width: number?)
	local w = width or 760
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	local inset = GuiService:GetGuiInset().Y
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local s = math.min(if touch then 1 else PC_BIGGER, (view.X - 40) / (w + 40), (view.Y - inset - 60) / (w * 560 / 760))
	window:setSize(w * s)
end

local function toggle(item: Item)
	local window = item.window
	if not window then
		window = StudUI.window(layer, {
			Name = item.spec.key,
			Title = item.spec.title,
			Color = item.spec.color,
			Icon = StudUI.Icons[item.spec.key],
		}, item.button.Holder)
		item.window = window
		local fill = item.spec.fill
		if fill then
			local soon = window.Content:FindFirstChild("ComingSoon")
			if soon then
				soon:Destroy()
			end
			fill(window.Content, item.spec.color)
		end
	end
	local w = window :: StudUI.Window
	if w:isOpen() then
		w:close()
	else
		fitWindow(w, item.spec.width)
		w:open()
		-- (Server/Analytics: which windows players open; never waits on it, the HUD works without it)
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local opened = remotes and remotes:FindFirstChild("UiOpened")
		if opened and opened:IsA("RemoteEvent") then
			opened:FireServer(item.spec.key)
		end
	end
end

local ALL: { Spec } = table.clone(LEFT)
table.move(RIGHT, 1, #RIGHT, #ALL + 1, ALL)
for i, spec in ALL do
	local item = {} :: Item
	item.spec = spec
	item.props = {
		Name = spec.key,
		Color = spec.top,
		Bottom = spec.bottom,
		Shine = 1 + (i - 1) * 0.37, -- (each a little after the one before)
		Icon = StudUI.Icons[spec.key],
		Center = spec.center,
		Tag = spec.tag,
		Studs = if spec.size >= 100 then 4 else 3, -- (Brice, 2026-10-14: 4 x 4 on the big ones, 3 x 3 on the small)
		OnClick = function()
			toggle(item)
		end,
	}
	item.button = StudUI.button(item.props)
	item.button.Holder.Parent = gui
	items[spec.key] = item
end

-- the value tag pulses now and then
do
	local tag = items.StarterPack.button.Tag
	if tag then
		local pulse = Instance.new("UIScale")
		pulse.Parent = tag
		TweenService:Create(pulse, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, 1.6),
			{ Scale = 1.12 }):Play()
	end
end

-- a red dot on Daily while a reward waits there: the free claim is ready, or spins are left (Brice, 2026-10-15)
do
	local setDot = StudUI.dot(items.Daily.button)
	local function refresh()
		local at = player:GetAttribute("DailyAt") or 0
		local claim = at <= 0 or Workspace:GetServerTimeNow() >= at + GameConfig.Daily.Every
		setDot((player:GetAttribute("Spins") or 0) + (if claim then 1 else 0))
	end
	for _, name in { "Spins", "DailyAt" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	task.spawn(function()
		while true do -- (the claim comes ready by the clock)
			refresh()
			task.wait(1)
		end
	end)
end

-- your Trolls and Cash, bottom left (Brice, 2026-10-20, his reference: a troll face + "14 Kills" over a cash stack +
-- "3,200"; "just have trolls and cash and each troll is 100 cash"): lifetime Trolls (the player list's column, never
-- goes down) over your Cash (Shared/Money: $100 a Troll; spent in the Shop). Press the cash row = the Shop.
local Money = require(ReplicatedStorage.Shared:WaitForChild("Money"))
local Sounds = require(ReplicatedStorage.Shared:WaitForChild("Sounds"))
-- (design px, scaled like the tiles; the gap keeps the two pictures, 1.3 x a row tall, apart: Brice, 2026-10-20,
-- "theyre touching" at 6)
local STATS_W, ROW_H, ROW_GAP = 300, 60, 26
local stats = Instance.new("Frame")
stats.Name = "Stats"
stats.BackgroundTransparency = 1
stats.Parent = gui
local function statRow(name: string, icon: string, order: number): (TextButton, TextLabel, UIScale, ImageLabel)
	local row = Instance.new("TextButton")
	row.Name = name
	row.Text = ""
	row.AutoButtonColor = false
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromScale(0, (order - 1) * (ROW_H + ROW_GAP) / (2 * ROW_H + ROW_GAP))
	row.Size = UDim2.fromScale(1, ROW_H / (2 * ROW_H + ROW_GAP))
	row.Parent = stats
	local scale = Instance.new("UIScale")
	scale.Parent = row
	local pic = Instance.new("ImageLabel")
	pic.Name = "Icon"
	pic.Image = icon
	pic.BackgroundTransparency = 1
	pic.AnchorPoint = Vector2.new(0, 0.5)
	pic.Position = UDim2.fromScale(0, 0.5)
	pic.Size = UDim2.fromScale(1.3, 1.3) -- (a little taller than the row: the pictures have room around them)
	pic.SizeConstraint = Enum.SizeConstraint.RelativeYY
	pic.ZIndex = 2
	pic.Parent = row
	local label = StudUI.text(row, "", {
		Name = "Value",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(ROW_H / STATS_W * 1.35, 0.5),
		Size = UDim2.fromScale(1 - ROW_H / STATS_W * 1.35, 0.82),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 2,
	})
	return row, label, scale, pic
end
local trollRow, trollText, trollScale, trollIcon = statRow("Trolls", StudUI.Icons.Trolls, 1)
local cashRow, cashText, cashScale, cashIcon = statRow("Cash", StudUI.Icons.Cash, 2)
cashRow.Activated:Connect(function()
	toggle(items.Shop)
end)
local function bump(scale: UIScale)
	scale.Scale = 1.18
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end
-- lifetime Trolls: the leaderstats column (Shared/GameConfig.Trolls.Column)
do
	local leaderstats = player:WaitForChild("leaderstats", 30)
	local column = leaderstats and leaderstats:WaitForChild(GameConfig.Trolls.Column, 30)
	local last: number? = nil
	local function show()
		local n = if column and column:IsA("IntValue") then column.Value else 0
		trollText.Text = Money.commas(n) .. (if n == 1 then " Troll" else " Trolls")
		if last and n > last then
			bump(trollScale)
		end
		last = n
	end
	if column then
		(column :: IntValue).Changed:Connect(show)
	end
	show()
end
-- Cash: counts up when a pop lands (below); straight to the balance otherwise (a buy, joining)
local shownCash = Instance.new("NumberValue")
shownCash.Value = player:GetAttribute("Cash") or 0
local pops = 0 -- pops still flying: the number waits for them
local function showCash()
	cashText.Text = Money.text(math.floor(shownCash.Value + 0.5))
end
shownCash.Changed:Connect(showCash)
showCash()
player:GetAttributeChangedSignal("Cash"):Connect(function()
	-- (a Troll's new balance can arrive just before its pop: wait a moment, the pop then counts it up when it lands)
	task.delay(0.3, function()
		if pops == 0 then
			shownCash.Value = player:GetAttribute("Cash") or 0
		end
	end)
end)

-- every Troll you get (remote Trolled from Server/Trolls, with the Cash it paid): a pop in the middle of the screen,
-- a little above it so it never covers your character (the camera looks at you from behind, a bit low), the devil face + "+$100"
-- (or "+1 TROLL" when it paid nothing); it springs in, waits a beat, then flies into the cash row (the troll row when
-- nothing was paid), which bounces and counts up (Brice, 2026-10-20: "an animation should pop up in middle of screen
-- and then go into the money sign animating into it smoothly")
local POP_W, POP_H = 420, 120 -- (design px)
local popScale = 1
local function trolled(cash: number)
	local target = if cash > 0 then cashIcon else trollIcon
	pops += 1
	local pop = Instance.new("Frame")
	pop.Name = "TrollPop"
	pop.BackgroundTransparency = 1
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Position = UDim2.fromScale(0.5, -1) -- (off screen for one frame while the words are measured)
	pop.Size = UDim2.fromOffset(POP_W * popScale, POP_H * popScale)
	pop.ZIndex = 20
	pop.Parent = gui
	local size = Instance.new("UIScale")
	size.Parent = pop
	local face = Instance.new("ImageLabel")
	face.Name = "Icon"
	-- (money paid = the cash stack, which lands on the money noob; nothing paid = the devil face; Brice, 2026-10-20)
	face.Image = if cash > 0 then StudUI.Icons.CashStack else StudUI.Icons.Trolls
	face.BackgroundTransparency = 1
	face.Size = UDim2.fromScale(1, 1)
	face.SizeConstraint = Enum.SizeConstraint.RelativeYY
	face.ZIndex = 21
	face.Parent = pop
	local words = StudUI.text(pop, if cash > 0 then "+" .. Money.text(cash) else "+1 TROLL", {
		Name = "Words",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(POP_H / POP_W * 1.08, 0.5),
		Size = UDim2.fromScale(1 - POP_H / POP_W * 1.08, 0.8),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if cash > 0 then Color3.fromRGB(120, 255, 120) else StudUI.WHITE,
		ZIndex = 21,
	})
	-- shrink the box to the face + words so the pair is centred on the screen
	task.wait()
	local gap = words.AbsolutePosition.X - pop.AbsolutePosition.X
	local wide = gap + words.TextBounds.X
	words.Position = UDim2.new(0, gap, 0.5, 0)
	pop.Size = UDim2.fromOffset(math.min(wide, pop.AbsoluteSize.X), pop.AbsoluteSize.Y)
	words.Size = UDim2.new(0, words.TextBounds.X + 4, 0.8, 0)
	pop.Position = UDim2.fromScale(0.5, 0.34)
	size.Scale = 0
	if cash > 0 then
		Sounds.play("TrollCash") -- (the cha-ching)
	end
	TweenService:Create(size, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.8, function()
		-- fly into the row's icon, shrinking to its size and fading at the very end
		local from = pop.AbsolutePosition + pop.AbsoluteSize / 2
		local to = target.AbsolutePosition + target.AbsoluteSize / 2
		local shrink = math.clamp(target.AbsoluteSize.Y / math.max(pop.AbsoluteSize.Y, 1), 0.15, 1)
		local fly = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		pop.Position = UDim2.fromOffset(from.X - gui.AbsolutePosition.X, from.Y - gui.AbsolutePosition.Y)
		TweenService:Create(pop, fly, { Position = UDim2.fromOffset(to.X - gui.AbsolutePosition.X, to.Y - gui.AbsolutePosition.Y) }):Play()
		TweenService:Create(size, fly, { Scale = shrink }):Play()
		TweenService:Create(words, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25),
			{ TextTransparency = 1 }):Play()
		task.wait(0.55)
		pop:Destroy()
		pops -= 1
		Sounds.play("TrollTing") -- (the coin landing)
		if cash > 0 then
			bump(cashScale)
			TweenService:Create(shownCash, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Value = player:GetAttribute("Cash") or 0 }):Play()
		end
	end)
end
local trolledRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Trolled") :: RemoteEvent
trolledRemote.OnClientEvent:Connect(function(cash: number)
	if typeof(cash) == "number" then
		trolled(cash)
	end
end)

-- layout -------------------------------------------------------------------------------------------------------------
local function put(key: string, x: number, y: number, size: number)
	local item = items[key]
	local holder = item.button.Holder
	holder.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
	holder.Size = UDim2.fromOffset(math.floor(size + 0.5), math.floor(StudUI.buttonHeight(size, item.props) + 0.5))
end

local function height(size: number): number
	return size * (1 + StudUI.LIP)
end

-- the Starter Pack is gone once you own it (Brice, 2026-10-14: "when u purchase the starter pack the button goes away
-- and u dont see it again"; the creator owns every pass: the Studio-only workspace attribute DevShowStarterPack = true
-- shows it anyway)
-- the buttons wait for the server's pass check (player attribute PassesChecked, Server/Shop): before it, an owner's
-- Starter Pack showed for a moment on spawn and then hid itself (Brice, 2026-10-14); they all appear together once it's in
local function checked(): boolean
	return player:GetAttribute("PassesChecked") == true
end
local function packGone(): boolean
	local show = if RunService:IsStudio() then Workspace:GetAttribute("DevShowStarterPack") else nil
	return player:GetAttribute("OwnsStarterPack") == true and show ~= true
end
local function leftShown(): { Spec }
	local list = {}
	for _, spec in LEFT do
		if not (spec.key == "StarterPack" and packGone()) then
			table.insert(list, spec)
		end
	end
	return list
end
-- room above the column for the first button's tag
local function tagRoom(left: { Spec }, size: number): number
	return if left[1] and left[1].tag then size * TAG_ABOVE else 0
end

-- the left ones in one column (design px at s = 1, from the column's top = the tag's top)
local function columnHeight(left: { Spec }): number
	local y = tagRoom(left, left[1].size)
	for i, spec in left do
		y += height(spec.size) + (if i < #left then GAP else 0)
	end
	return y
end
local function gridHeight(left: { Spec }): number
	return tagRoom(left, GRID_TILE) + math.ceil(#left / 2) * height(GRID_TILE) + GAP
end
local function rightHeight(): number
	return height(RIGHT[1].size) + GAP + height(RIGHT[2].size)
end

local function layout()
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	-- (Studio's phone emulator still reports a keyboard: the Studio-only workspace attribute DevTouchUI = true tests
	-- the phone layout)
	local touch = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		or (RunService:IsStudio() and Workspace:GetAttribute("DevTouchUI") == true)
	local left = leftShown()
	for _, spec in LEFT do
		items[spec.key].button.Holder.Visible = checked() and table.find(left, spec) ~= nil
	end
	for _, spec in RIGHT do
		items[spec.key].button.Holder.Visible = checked()
	end
	stats.Visible = checked()
	-- your Trolls and Cash: x, bottom edge, scale
	local function placeStats(x: number, bottom: number, sc: number)
		local h = (2 * ROW_H + ROW_GAP) * sc
		stats.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(bottom - h + 0.5))
		stats.Size = UDim2.fromOffset(math.floor(STATS_W * sc + 0.5), math.floor(h + 0.5))
		popScale = math.max(sc / SIZE, 0.6)
	end
	gui.ScreenInsets = if touch then Enum.ScreenInsets.None else Enum.ScreenInsets.DeviceSafeInsets
	-- every phone / PC layout: the left ones in one column down the left side, the right pair level with its middle
	-- (Brice, 2026-10-17: "centered, maybe slightly upwards but not too high, lined up on the left side of the screen
	-- and the other 2 admin n stuff on the right")
	local function column(specs: { Spec }, x0: number, top: number, sc: number, uniform: number?)
		local y = top + (if specs[1] and specs[1].tag then (uniform or specs[1].size) * TAG_ABOVE * sc else 0)
		for _, spec in specs do
			local size = uniform or spec.size
			put(spec.key, x0, y, size * sc)
			y += (height(size) + GAP) * sc
		end
	end
	local function columnH(specs: { Spec }, uniform: number?): number -- (design px)
		local h = if specs[1] and specs[1].tag then (uniform or specs[1].size) * TAG_ABOVE else 0
		for i, spec in specs do
			h += height(uniform or spec.size) + (if i < #specs then GAP else 0)
		end
		return h
	end
	local function placeRight(sc: number, middle: number, lo: number, hi: number)
		local h = rightHeight() * sc
		local top = math.clamp(middle - h / 2, lo, math.max(lo, hi - h))
		for _, spec in RIGHT do
			local t = spec.size * sc
			put(spec.key, view.X - (if touch then EDGE_TOUCH else EDGE) - t, top, t)
			top += (height(spec.size) + GAP) * sc
		end
	end
	if touch then
		-- (a phone / tablet: no chat box to dodge. All one size, between Roblox's top bar and the thumbstick (lower
		-- left), centred a little above the middle (MIDDLE); the right pair level with it, above the jump button)
		local top = GuiService:GetGuiInset().Y + 8
		local bottom = view.Y * 0.72
		local h = columnH(left, GRID_TILE)
		local sc = math.max(math.min(SIZE, (bottom - top) / h), 0.3)
		local middle = view.Y * 0.45
		local colTop = math.clamp(middle - h * sc / 2, top, math.max(top, bottom - h * sc))
		column(left, EDGE_TOUCH, colTop, sc, GRID_TILE)
		-- (under the column, above the thumbstick's corner)
		placeStats(EDGE_TOUCH, colTop + h * sc + GAP * sc + (2 * ROW_H + ROW_GAP) * sc, sc)
		placeRight(sc, colTop + h * sc / 2, top, view.Y * 0.62)
	else
		-- (PC / console: the column starts under Roblox's chat box (it can't go higher), the right pair level with its
		-- middle but under the player list; a short screen gets the 2 x 2 grid)
		local room = view.Y - CHAT_BOTTOM - 16
		local sc = math.min(view.Y / 1080, room / columnHeight(left), 1.3)
		local grid = sc < 0.8
		if grid then
			sc = math.min(view.Y / 1080, room / gridHeight(left), 1)
		end
		sc = math.min(sc, (view.Y - LIST_BOTTOM - 16) / rightHeight())
		sc = math.max(sc * SIZE * PC_BIGGER, 0.3)
		local leftH
		if grid then
			local t = GRID_TILE * sc
			local top = CHAT_BOTTOM + tagRoom(left, GRID_TILE) * sc
			local rowH = height(GRID_TILE) * sc + GAP * sc
			for i, spec in left do
				local col, row = (i - 1) % 2, (i - 1) // 2
				put(spec.key, EDGE + col * GRID_PITCH * sc, top + row * rowH, t)
			end
			leftH = gridHeight(left) * sc
		else
			column(left, EDGE, CHAT_BOTTOM, sc)
			leftH = columnH(left) * sc
		end
		-- (the right pair in the bottom quarter of the screen: Roblox's player list grows down over anything higher in a
		-- full server and can't be shortened; Brice, 2026-10-20: "lower them ... to the lower 25 percent of the right side")
		-- (centred at 84%: at 87.5% they sat too close to the bottom, Brice: "raise them slightly")
		placeRight(sc, view.Y * 0.84, view.Y * 0.7, view.Y - 16)
		placeStats(EDGE, view.Y - 16, sc)
	end
	for _, item in items do
		if item.window then
			fitWindow(item.window, item.spec.width)
		end
	end
end

local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	layout()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout) -- (Roblox's top bar: its height is 0 for a moment on join)
watchCamera()

-- bought the Starter Pack: a moment to see it OWNED, then its window closes and its button goes
local function packChanged()
	task.delay(if packGone() then 0.8 else 0, function()
		local window = items.StarterPack.window
		if packGone() and window and window:isOpen() then
			window:close()
		end
		layout()
	end)
end
player:GetAttributeChangedSignal("OwnsStarterPack"):Connect(packChanged)
player:GetAttributeChangedSignal("PassesChecked"):Connect(layout)
if RunService:IsStudio() then
	Workspace:GetAttributeChangedSignal("DevShowStarterPack"):Connect(packChanged)
end

-- load the pictures and sounds now, so the first hover / click / window doesn't wait for them
task.spawn(function()
	local assets: { any } = {}
	for _, id in StudUI.Icons do
		table.insert(assets, id)
	end
	for _, def in StudUI.Sounds do
		table.insert(assets, "rbxassetid://" .. def.id)
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, assets)
end)
