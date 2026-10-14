--!strict
-- The HUD (Brice, 2026-10-13, work order docs/archive/HUD_PROMPT.md, design: the Figma file "TROLL Ragdoll Tower UI"): studded
-- buttons on the left (Starter Pack with its value tag, Shop, Daily, Settings) and on the right (Admin, Animations);
-- each opens its own window, empty for now ("coming soon"). Look and feel (hover / press / sounds / pop-up windows):
-- Shared/StudUI.
-- Layout: PC and console (Roblox-Core rule, measured at 1920 x 1080): the left column starts under Roblox's chat box
-- (y 436), the right one under the player list (y 402), 20 px from the edges, scaled with the screen's height (on a
-- short screen the left four become a 2 x 2 grid). Phones and tablets: the 2 x 2 grid top left under Roblox's top bar
-- and the right pair top right, above the thumbstick and the jump button.
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local StudUI = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudUI"))
local StoreUI = require(ReplicatedStorage.Shared:WaitForChild("StoreUI"))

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
	label: string?,
	center: string?,
	color: Color3,
	tag: string?,
	size: number, -- (the tile's width in the 1920 x 1080 column)
	labelPx: number?, -- (the label's height there)
	fill: ((content: Frame, color: Color3) -> ())?, -- (what goes in its window; else "coming soon")
}
type Item = { spec: Spec, props: StudUI.ButtonProps, button: StudUI.Button, window: StudUI.Window? }

local LEFT: { Spec } = {
	{ key = "StarterPack", title = "Starter Pack", label = "Starter Pack", color = Color3.fromRGB(255, 197, 49),
		tag = StoreUI.packTag(), size = 116, labelPx = 31, fill = StoreUI.starterPack },
	{ key = "Shop", title = "Shop", label = "Shop", color = Color3.fromRGB(53, 199, 89), size = 80, labelPx = 29,
		fill = StoreUI.shop },
	{ key = "Daily", title = "Daily Rewards", label = "Daily", color = Color3.fromRGB(58, 160, 255), size = 80, labelPx = 29 },
	{ key = "Settings", title = "Settings", label = "Settings", color = Color3.fromRGB(140, 150, 168), size = 80, labelPx = 29 },
}
local RIGHT: { Spec } = {
	{ key = "Admin", title = "Admin", center = "ADMIN", color = Color3.fromRGB(38, 38, 44), size = 104 },
	{ key = "Animations", title = "Animations", label = "Animations", color = Color3.fromRGB(166, 107, 255), size = 104,
		labelPx = 31 },
}

local CHAT_BOTTOM = 436 -- (Roblox's chat box ends at y 424 on PC, + 12)
local LIST_BOTTOM = 402 -- (the player list ends at y 390, + 12)
local EDGE = 20
local GAP = 12
local TAG_ABOVE = 0.34 -- (the value tag pokes this far above its tile, of the tile's width)
local GRID_TILE = 100 -- (the 2 x 2 grid's tiles, all one size)
local GRID_PITCH = 156 -- (tile to tile across the grid: room for the labels)
local LABEL_TEXT = 25 -- (every label's text size in the column; the grid scales it with its tiles: one size for all)

local items: { [string]: Item } = {}

local function fitWindow(window: StudUI.Window)
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	local inset = GuiService:GetGuiInset().Y
	local s = math.min(1, (view.X - 40) / 800, (view.Y - inset - 60) / 560)
	window:setSize(760 * s)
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
		fitWindow(w)
		w:open()
	end
end

local ALL: { Spec } = table.clone(LEFT)
table.move(RIGHT, 1, #RIGHT, #ALL + 1, ALL)
for _, spec in ALL do
	local item = {} :: Item
	item.spec = spec
	item.props = {
		Name = spec.key,
		Color = spec.color,
		Icon = StudUI.Icons[spec.key],
		Center = spec.center,
		Label = spec.label,
		LabelHeight = if spec.labelPx then spec.labelPx / spec.size else nil,
		Tag = spec.tag,
		OnClick = function()
			toggle(item)
		end,
	}
	item.button = StudUI.button(item.props)
	item.button.Holder.Parent = gui
	local label = item.button.Body:FindFirstChild("Label")
	if label then
		Instance.new("UITextSizeConstraint").Parent = label
	end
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

-- layout -------------------------------------------------------------------------------------------------------------
local function put(key: string, x: number, y: number, size: number)
	local item = items[key]
	local holder = item.button.Holder
	holder.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
	holder.Size = UDim2.fromOffset(math.floor(size + 0.5), math.floor(StudUI.buttonHeight(size, item.props) + 0.5))
end

local function height(spec: Spec, size: number): number
	return size * (1 + StudUI.LIP) + (if spec.labelPx then spec.labelPx * size / spec.size else 0)
end

-- the left four in one column (design px at s = 1, from the column's top = the tag's top)
local function columnHeight(): number
	local y = LEFT[1].size * TAG_ABOVE
	for i, spec in LEFT do
		y += height(spec, spec.size) + (if i < #LEFT then GAP else 0)
	end
	return y
end
local function gridHeight(): number
	return GRID_TILE * TAG_ABOVE + 2 * math.max(height(LEFT[1], GRID_TILE), height(LEFT[2], GRID_TILE)) + GAP
end
local function rightHeight(): number
	return height(RIGHT[1], RIGHT[1].size) + GAP + height(RIGHT[2], RIGHT[2].size)
end

local function layout()
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	-- (Studio's phone emulator still reports a keyboard: the Studio-only workspace attribute DevTouchUI = true tests
	-- the phone layout)
	local touch = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		or (RunService:IsStudio() and Workspace:GetAttribute("DevTouchUI") == true)
	local s, grid, leftTop, rightTop, edge
	if touch then
		-- (a phone / tablet: no chat box to dodge; keep clear of the thumbstick (lower left) and jump (lower right))
		edge = 16
		leftTop = GuiService:GetGuiInset().Y + 8
		rightTop = leftTop
		grid = true
		s = math.min(1, (view.Y * 0.66 - leftTop) / gridHeight(), view.X * 0.4 / (GRID_PITCH + GRID_TILE))
	else
		edge = EDGE
		leftTop = CHAT_BOTTOM
		rightTop = LIST_BOTTOM
		local room = view.Y - CHAT_BOTTOM - 16
		s = math.min(view.Y / 1080, room / columnHeight(), 1.3)
		grid = s < 0.8
		if grid then
			s = math.min(view.Y / 1080, room / gridHeight(), 1)
		end
		s = math.min(s, (view.Y - LIST_BOTTOM - 16) / rightHeight())
	end
	s = math.max(s, 0.35)
	local e = edge * s
	if grid then
		local t = GRID_TILE * s
		local top = leftTop + GRID_TILE * TAG_ABOVE * s
		local rowH = math.max(height(LEFT[1], GRID_TILE), height(LEFT[2], GRID_TILE)) * s + GAP * s
		for i, spec in LEFT do
			local col, row = (i - 1) % 2, (i - 1) // 2
			put(spec.key, e + col * GRID_PITCH * s, top + row * rowH, t)
		end
	else
		local x0 = e
		local y = leftTop + LEFT[1].size * TAG_ABOVE * s
		local widest = LEFT[1].size * s
		for _, spec in LEFT do
			local t = spec.size * s
			put(spec.key, x0 + (widest - t) / 2, y, t)
			y += height(spec, spec.size) * s + GAP * s
		end
	end
	local y = rightTop
	for _, spec in RIGHT do
		local t = spec.size * s
		put(spec.key, view.X - e - t, y, t)
		y += height(spec, spec.size) * s + GAP * s
	end
	local textSize = math.max(8, math.floor(LABEL_TEXT * s * (if grid then GRID_TILE / LEFT[1].size else 1)))
	for _, item in items do
		local label = item.button.Body:FindFirstChild("Label")
		local cap = label and label:FindFirstChildOfClass("UITextSizeConstraint")
		if cap then
			cap.MaxTextSize = textSize
		end
		if item.window then
			fitWindow(item.window)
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
watchCamera()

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
