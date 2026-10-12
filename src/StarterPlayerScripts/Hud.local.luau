-- The HUD, built with Brice's RBLX_UI kit (ReplicatedStorage/RBLX_UI, light theme): Starter Pack on the left;
-- Admin, Animations and Music on the right; each opens a kit window. Buying goes through the server (remote Buy:
-- Server/Store); carry poses are equipped with EquipPose (Server/Rewards). Prices come from ReplicatedStorage.Prices
-- (live) or Shared/Store (fallback).
-- PC layout keeps clear of Roblox's chat (left, y 62-424 at 1080p) and player list (right, y 62-390); phones put
-- the right column at the top, clear of the jump button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UI = require(ReplicatedStorage:WaitForChild("RBLX_UI"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoreConfig = require(Shared:WaitForChild("Store"))
local CarryPoses = require(Shared:WaitForChild("CarryPoses"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local equipRemote = remotes:WaitForChild("EquipPose") :: RemoteEvent
local watchAdRemote = remotes:WaitForChild("WatchAd") :: RemoteEvent
local adminRemote = remotes:WaitForChild("AdminCommand") :: RemoteEvent
local prices = ReplicatedStorage:WaitForChild("Prices")

local player = Players.LocalPlayer
-- phones and tablets stay in landscape (the HUD and the tower are laid out for it)
player:WaitForChild("PlayerGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local app = UI.new({ Name = "Hud", Theme = "light", DisplayOrder = 10 })

local function price(kind: string, key: string): number
	local live = prices:GetAttribute(kind .. "_" .. key)
	if typeof(live) == "number" then
		return live
	end
	local list = if kind == "Pass" then StoreConfig.Passes else StoreConfig.Products
	return list[key] and list[key].Price or 0
end

local function ownsPass(key: string): boolean
	return player:GetAttribute("OwnsPass" .. key) == true
end

local function buy(kind: string, key: string)
	buyRemote:FireServer(kind, key)
end

-- a kit button that shows a price, or "Owned" once bought
local refreshers: { () -> () } = {}
local function passButton(parent: Instance, key: string, color: string, props: { [string]: any })
	props.Text = "R$ " .. price("Pass", key)
	props.Color = color
	props.OnActivated = function()
		if not ownsPass(key) then
			buy("Pass", key)
		end
	end
	local button = app:Button(parent, props)
	table.insert(refreshers, function()
		if ownsPass(key) then
			UI.Style.setText(button, "Owned")
			UI.Style.setColor(button, "equip")
		else
			UI.Style.setText(button, "R$ " .. price("Pass", key))
			UI.Style.setColor(button, color)
		end
	end)
	return button
end

-- windows -------------------------------------------------------------------------------------------------------

local starterWindow = app:Window({ Title = "Starter Pack", Icon = UI.Icons.ui.gift, Size = Vector2.new(560, 380) })
do
	local rows = app:List(starterWindow.Content, { Spacing = 12 })
	for i, line in {
		{ UI.Icons.ui.unlock, "x3 Escapes", Color3.fromRGB(242, 148, 22) },
		{ UI.Icons.ui.sparkle, "Exclusive Piggyback Animation", Color3.fromRGB(120, 100, 200) },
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
			TextSize = 28,
			Position = UDim2.fromOffset(90, 22),
			Size = UDim2.new(1, -104, 0, 40),
		})
	end
	passButton(rows, "StarterPack", "equip", { LayoutOrder = 3, Size = UDim2.fromOffset(200, 56) })
end

local adminWindow = app:Window({ Title = "Admin", Icon = UI.Icons.ui.bolt, Size = Vector2.new(560, 420) })
local openAdminPanel = Instance.new("BindableEvent")
openAdminPanel.Name = "OpenAdminPanel"
openAdminPanel.Parent = script
do
	local rows = app:List(adminWindow.Content, { Spacing = 12 })
	app:Label(rows, {
		Text = "Troll the whole server with admin commands!",
		TextSize = 26,
		LayoutOrder = 1,
		Size = UDim2.new(1, -12, 0, 64),
	})
	for i, pass in { { "Admin", "Admin", "gold", "Everyone + 12 commands" }, { "Mini Admin", "MiniAdmin", "sky", "One player + 6 commands" } } do
		local card = app:Card(rows, { LayoutOrder = i + 1, Size = UDim2.new(1, -12, 0, 84) })
		app:Label(card, { Text = pass[1], TextSize = 30, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -200, 0, 38) })
		app:Label(card, {
			Text = pass[4],
			TextSize = 20,
			Color = "subText",
			Position = UDim2.fromOffset(16, 44),
			Size = UDim2.new(1, -200, 0, 28),
		})
		passButton(card, pass[2], pass[3], {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, -2),
			Size = UDim2.fromOffset(160, 50),
		})
	end
	local panelButton = app:Button(rows, {
		Text = "Open Admin Panel",
		Color = "purple",
		LayoutOrder = 9,
		Size = UDim2.fromOffset(260, 56),
		OnActivated = function()
			adminWindow:Close()
			openAdminPanel:Fire()
		end,
	})
	table.insert(refreshers, function()
		panelButton.Visible = player:GetAttribute("Admin") == true or player:GetAttribute("MiniAdmin") == true
	end)
end

-- the admin panel: pick a target (everyone, Admin only) and a command
local ADMIN_COMMANDS = { "Ragdoll", "Fling", "Freeze", "Tiny", "Spin", "Disco", "Giant", "Rocket", "Jail", "Bring", "Explode", "Invisible" }
local MINI_COMMANDS = { Ragdoll = true, Fling = true, Freeze = true, Tiny = true, Spin = true, Disco = true }
local panelWindow = app:Window({ Title = "Admin Panel", Icon = UI.Icons.ui.bolt, Size = Vector2.new(640, 560) })
do
	local rows = app:List(panelWindow.Content, { Spacing = 12 })
	local targetIndex = 1 -- 1 = everyone (Admin) or the first player
	local function targets(): { Player? }
		local list: { Player? } = {}
		if player:GetAttribute("Admin") then
			table.insert(list, false :: any) -- everyone
		end
		for _, other in Players:GetPlayers() do
			table.insert(list, other)
		end
		return list
	end
	local function current(): Player?
		local list = targets()
		targetIndex = math.clamp(targetIndex, 1, math.max(#list, 1))
		local t = list[targetIndex]
		return if t then t else nil
	end
	local bar = Instance.new("Frame")
	bar.Name = "TargetBar"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(1, -12, 0, 56)
	bar.LayoutOrder = 1
	bar.Parent = rows
	local targetLabel = app:Label(bar, {
		Text = "Everyone",
		TextSize = 28,
		Alignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(0, 70, 0, 8),
		Size = UDim2.new(1, -140, 0, 40),
	})
	app:Button(bar, {
		Text = "<",
		Color = "sky",
		Size = UDim2.fromOffset(60, 52),
		OnActivated = function()
			local list = targets()
			targetIndex = (targetIndex - 2) % math.max(#list, 1) + 1
		end,
	})
	app:Button(bar, {
		Text = ">",
		Color = "sky",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(60, 52),
		OnActivated = function()
			local list = targets()
			targetIndex = targetIndex % math.max(#list, 1) + 1
		end,
	})
	local grid = Instance.new("Frame")
	grid.Name = "Commands"
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, -12, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 2
	grid.Parent = rows
	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(190, 56)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = grid
	local commandButtons = {}
	for i, name in ADMIN_COMMANDS do
		local button = app:Button(grid, {
			Text = name,
			Color = if MINI_COMMANDS[name] then "blue" else "purple",
			LayoutOrder = i,
			OnActivated = function()
				local target = current()
				adminRemote:FireServer(name, if target then target.UserId else 0)
			end,
		})
		commandButtons[name] = button
	end
	table.insert(refreshers, function()
		local target = current()
		targetLabel.Text = if target then target.DisplayName else "EVERYONE"
		local full = player:GetAttribute("Admin") == true
		for name, button in commandButtons do
			button.Visible = full or MINI_COMMANDS[name] == true
		end
	end)
	openAdminPanel.Event:Connect(function()
		panelWindow:Open()
	end)
end

-- carry poses: Equipped / Equip / R$ (pass) / Starter Pack / playtime timer + SKIP
local animationsWindow = app:Window({ Title = "Animations", Icon = UI.Icons.ui.sparkle, Size = Vector2.new(640, 520) })
-- the timed pose a SKIP unlocks (the server skips them in order)
local function nextTimedPose(): string?
	for _, name in CarryPoses.Order do
		local unlock = CarryPoses.Unlock[name]
		if unlock.Kind == "Playtime" and player:GetAttribute("OwnsPose" .. name) ~= true then
			return name
		end
	end
	return nil
end
do
	local rows = app:List(animationsWindow.Content, { Spacing = 12 })
	local grid = Instance.new("Frame")
	grid.Name = "Grid"
	grid.BackgroundTransparency = 1
	grid.Size = UDim2.new(1, -12, 0, 0)
	grid.AutomaticSize = Enum.AutomaticSize.Y
	grid.LayoutOrder = 1
	grid.Parent = rows
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.fromOffset(186, 160)
	layout.CellPadding = UDim2.fromOffset(12, 12)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for i, name in CarryPoses.Order do
		local unlock = CarryPoses.Unlock[name]
		local card = app:Card(grid, { LayoutOrder = i })
		app:Label(card, {
			Text = name,
			TextSize = 26,
			Alignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(8, 14),
			Size = UDim2.new(1, -16, 0, 36),
		})
		local timer = app:Label(card, {
			Text = "",
			TextSize = 24,
			Color = Color3.fromRGB(150, 110, 230),
			Alignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(8, 54),
			Size = UDim2.new(1, -16, 0, 30),
		})
		local passKey = StoreConfig.passForPose(name)
		local button
		button = app:Button(card, {
			Text = "",
			Color = "blue",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.new(1, -24, 0, 48),
			OnActivated = function()
				local owned = unlock.Kind == "Free" or player:GetAttribute("OwnsPose" .. name) == true
				if owned then
					equipRemote:FireServer(name)
				elseif passKey == "StarterPack" then
					animationsWindow:Close()
					starterWindow:Open()
				elseif passKey then
					buy("Pass", passKey)
				elseif unlock.Kind == "Playtime" and nextTimedPose() == name then
					buy("Product", "SkipAnimation")
				end
			end,
		})
		table.insert(refreshers, function()
			local owned = unlock.Kind == "Free" or player:GetAttribute("OwnsPose" .. name) == true
			local equipped = (player:GetAttribute("EquippedPose") or "Classic") == name
			timer.Text = ""
			if equipped then
				UI.Style.setText(button, "Equipped")
				UI.Style.setColor(button, "equip")
			elseif owned then
				UI.Style.setText(button, "Equip")
				UI.Style.setColor(button, "blue")
			elseif passKey == "StarterPack" then
				UI.Style.setText(button, "Starter Pack")
				UI.Style.setColor(button, "gold")
			elseif passKey then
				UI.Style.setText(button, "R$ " .. price("Pass", passKey))
				UI.Style.setColor(button, "gold")
			elseif unlock.Kind == "Playtime" then
				local joined = player:GetAttribute("JoinedAt") or workspace:GetServerTimeNow()
				local played = workspace:GetServerTimeNow() - joined + (player:GetAttribute("PoseBonus") or 0)
				local left = math.max(0, math.ceil(unlock.Minutes * 60 - played))
				timer.Text = string.format("%d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
				if left < 3600 then
					timer.Text = string.format("%d:%02d", left // 60, left % 60)
				end
				if nextTimedPose() == name then
					UI.Style.setText(button, "SKIP  R$ " .. price("Product", "SkipAnimation"))
					UI.Style.setColor(button, "purple")
				else
					UI.Style.setText(button, "Locked")
					UI.Style.setColor(button, "grey")
				end
			end
		end)
	end
	local adRow = app:Button(rows, {
		Text = "WATCH AD: skip a timer",
		Color = "equip",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(300, 50),
		OnActivated = function()
			watchAdRemote:FireServer("Pose")
		end,
	})
	adRow.Visible = false
	task.spawn(function()
		local AdService = game:GetService("AdService")
		while true do
			local ok, result = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
			local usable = StoreConfig.Products.SkipAnimation.Id ~= 0 or game:GetService("RunService"):IsStudio()
			adRow.Visible = usable and ok and result and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable or false
			task.wait(30)
		end
	end)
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
	return button, cell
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
local _, starterCell = hudButton(left, 1, "Starter Pack", UI.Icons.ui.gift, "gold", function()
	starterWindow:Open()
end)
table.insert(refreshers, function()
	-- bought: the Starter Pack button steps aside
	local owned = ownsPass("StarterPack")
	starterCell.Visible = not owned
	valueTag.Visible = not owned
end)

local right, rightScale = column("Right")
hudButton(right, 1, "Admin", UI.Icons.ui.bolt, "blue", function()
	adminWindow:Open()
end)
hudButton(right, 2, "Animations", UI.Icons.ui.sparkle, "purple", function()
	animationsWindow:Open()
end)
local musicButton
musicButton = hudButton(right, 3, "Music", UI.Icons.ui.play, "equip", function()
	local on = not (player:GetAttribute("MusicOn") ~= false)
	player:SetAttribute("MusicOn", on) -- local only: Music.local plays or stops
	UI.Style.setColor(musicButton, if on then "equip" else "grey")
	app:Notify({ Text = if on then "Music on" else "Music off", Duration = 1.5 })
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

task.spawn(function()
	while true do
		for _, refresh in refreshers do
			refresh()
		end
		task.wait(0.5)
	end
end)
