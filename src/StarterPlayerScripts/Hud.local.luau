-- The HUD, built with Brice's RBLX_UI kit (ReplicatedStorage/RBLX_UI, light theme): Starter Pack on the left;
-- Admin, Animations and Music on the right; each opens a kit window. Looks only: nothing here buys, grants or
-- saves anything yet (roadmap steps 13-15 connect them to the server).
-- PC layout keeps clear of Roblox's chat (left, y 62-424 at 1080p) and player list (right, y 62-390); phones put
-- the right column at the top, clear of the jump button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage:WaitForChild("RBLX_UI"))

local app = UI.new({ Name = "Hud", Theme = "light", DisplayOrder = 10 })

local function comingSoon()
	app:Notify({ Text = "Buying opens in a later update!", Icon = UI.Icons.ui.lock })
end

-- windows -------------------------------------------------------------------------------------------------------

local starterWindow = app:Window({ Title = "Starter Pack", Icon = UI.Icons.ui.gift, Size = Vector2.new(560, 380) })
do
	local rows = app:List(starterWindow.Content, { Spacing = 12 })
	for i, line in {
		{ UI.Icons.ui.unlock, "x3 Escapes", Color3.fromRGB(242, 148, 22) },
		{ UI.Icons.ui.sparkle, "Exclusive Animation", Color3.fromRGB(120, 100, 200) },
	} do
		local card = app:Card(rows, { LayoutOrder = i, Size = UDim2.new(1, -12, 0, 84), Accent = line[3] })
		UI.Icons.image("gift", {
			Image = line[1],
			Position = UDim2.fromOffset(14, 12),
			Size = UDim2.fromOffset(60, 60),
			Parent = card,
		})
		app:Label(card, {
			Text = line[2],
			TextSize = 30,
			Position = UDim2.fromOffset(90, 22),
			Size = UDim2.new(1, -104, 0, 40),
		})
	end
	app:Button(rows, { Text = "R$ 48", Color = "equip", LayoutOrder = 3, Size = UDim2.fromOffset(200, 56), OnActivated = comingSoon })
end

local adminWindow = app:Window({ Title = "Admin", Icon = UI.Icons.ui.bolt, Size = Vector2.new(560, 360) })
do
	local rows = app:List(adminWindow.Content, { Spacing = 12 })
	app:Label(rows, {
		Text = "Troll the whole server with admin commands!",
		TextSize = 26,
		LayoutOrder = 1,
		Size = UDim2.new(1, -12, 0, 64),
	})
	for i, pass in { { "Admin", "R$ 1499", "gold" }, { "Mini Admin", "R$ 599", "sky" } } do
		local card = app:Card(rows, { LayoutOrder = i + 1, Size = UDim2.new(1, -12, 0, 72) })
		app:Label(card, { Text = pass[1], TextSize = 30, Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -200, 0, 40) })
		app:Button(card, {
			Text = pass[2],
			Color = pass[3],
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, -2),
			Size = UDim2.fromOffset(160, 50),
			OnActivated = comingSoon,
		})
	end
end

-- carry poses: equipped / bought with R$ / unlocked by playing (names and prices are the reference's for now)
local ANIMATIONS = {
	{ "Classic", "Equipped", "equip" },
	{ "Drag", "R$ 99", "gold" },
	{ "Barrel", "R$ 99", "gold" },
	{ "Overhead", "R$ 99", "gold" },
	{ "Hoverboard", "25:00", "purple" },
	{ "Pizza", "2:25:00", "purple" },
}
local animationsWindow = app:Window({ Title = "Animations", Icon = UI.Icons.ui.sparkle, Size = Vector2.new(620, 460) })
do
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, -12, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.Parent = animationsWindow.Content
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(180, 150)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i, anim in ANIMATIONS do
		local card = app:Card(grid, { LayoutOrder = i })
		app:Label(card, {
			Text = anim[1],
			TextSize = 26,
			Alignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(8, 24),
			Size = UDim2.new(1, -16, 0, 40),
		})
		app:Button(card, {
			Text = anim[2],
			Color = anim[3],
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -14),
			Size = UDim2.new(1, -24, 0, 46),
			OnActivated = if anim[2] == "Equipped" then nil else comingSoon,
		})
	end
end

-- HUD columns ---------------------------------------------------------------------------------------------------

-- a column of big icon buttons with outlined names under them, scaled to the screen
local function column(name: string): (Frame, UIScale)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AutomaticSize = Enum.AutomaticSize.XY
	frame.Parent = app.Gui
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	return frame, scale
end

local function hudButton(parent: Frame, order: number, text: string, icon: string, color: string, onClick: () -> ())
	local cell = Instance.new("Frame")
	cell.Name = text
	cell.BackgroundTransparency = 1
	cell.Size = UDim2.fromOffset(104, 132)
	cell.LayoutOrder = order
	cell.Parent = parent
	local button = app:Button(cell, {
		Text = "",
		Color = color,
		Size = UDim2.fromOffset(96, 96),
		Position = UDim2.fromOffset(4, 0),
		OnActivated = onClick,
	})
	UI.Style.iconOnly(button, icon, 64)
	app:Label(cell, {
		Text = text,
		TextScaled = true,
		Alignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(-14, 98),
		Size = UDim2.fromOffset(132, 32),
	})
	return button
end

local left, leftScale = column("Left")
local valueTag = app:Label(left, {
	Text = "x3 Value",
	TextScaled = true,
	Color = Color3.fromRGB(110, 230, 90),
	Alignment = Enum.TextXAlignment.Center,
	LayoutOrder = 0,
	Size = UDim2.fromOffset(110, 30),
})
valueTag.Rotation = -6
hudButton(left, 1, "Starter Pack", UI.Icons.ui.gift, "gold", function()
	starterWindow:Open()
end)

local right, rightScale = column("Right")
hudButton(right, 1, "Admin", UI.Icons.ui.bolt, "blue", function()
	adminWindow:Open()
end)
hudButton(right, 2, "Animations", UI.Icons.ui.sparkle, "purple", function()
	animationsWindow:Open()
end)
local musicOn = true
local musicButton
musicButton = hudButton(right, 3, "Music", UI.Icons.ui.play, "equip", function()
	musicOn = not musicOn -- there is no music yet (roadmap step 18): this only remembers the choice
	musicButton:SetAttribute("MusicOn", musicOn)
	app:Notify({ Text = if musicOn then "Music on" else "Music off", Duration = 1.5 })
end)

local function layout()
	local size = app.Gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local phone = math.min(size.X, size.Y) < 600
	local fit = math.clamp(math.min(size.X / 1100, size.Y / 640), 0.6, 1.4)
	local scale = if phone then fit * 0.8 else fit * 0.75
	leftScale.Scale = scale
	rightScale.Scale = scale
	left.AnchorPoint = Vector2.new(0, 0.5)
	left.Position = UDim2.new(0, 16, if phone then 0.45 else 0.6, 0)
	if phone then
		right.AnchorPoint = Vector2.new(1, 0)
		right.Position = UDim2.new(1, -40, 0, 6)
	else
		right.AnchorPoint = Vector2.new(1, 0.5)
		right.Position = UDim2.new(1, -46, 0.66, 0) -- left of the floor side bar
	end
end
app.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

Players.LocalPlayer.CharacterAdded:Connect(function()
	layout()
end)
