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
-- Top middle, under Roblox's top bar: your $Trolls on a gold studded bar (Brice, 2026-10-20: "$Trolls = xx", picked the
-- top centre); press it = the Shop. The pop-ups (StudUI toasts) start under it.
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
local CASH_W, CASH_H = 240, 64 -- (the $Trolls bar, design px like the tiles)
local GOLD = Color3.fromRGB(255, 176, 32) -- ($Trolls, as in the Shop)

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

-- your $Trolls (player attribute Cash, set by the server)
local cashBar = StudUI.bar({
	Name = "Cash",
	Color = GOLD,
	Text = "",
	Aspect = CASH_W / CASH_H,
	OnClick = function()
		toggle(items.Shop)
	end,
})
cashBar.AnchorPoint = Vector2.new(0.5, 0)
cashBar.Parent = gui
do
	local label = (cashBar :: any).Body.Face:FindFirstChild("Label") :: TextLabel?
	local function show()
		if label then
			label.Text = "$Trolls: " .. (player:GetAttribute("Cash") or 0)
		end
	end
	player:GetAttributeChangedSignal("Cash"):Connect(show)
	show()
end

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
	cashBar.Visible = checked()
	local cashScale = SIZE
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
		cashScale = sc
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
		cashScale = sc
	end
	-- the $Trolls bar: top middle under Roblox's top bar (clear of the chat box and the player list on PC); the pop-ups
	-- start under it
	local inset = GuiService:GetGuiInset().Y
	local cashH = math.floor(CASH_H * cashScale + 0.5)
	cashBar.Position = UDim2.fromOffset(math.floor(view.X / 2 + 0.5), inset + 8)
	cashBar.Size = UDim2.fromOffset(math.floor(CASH_W * cashScale + 0.5), cashH)
	StudUI.toastTop(8 + cashH + GAP)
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
