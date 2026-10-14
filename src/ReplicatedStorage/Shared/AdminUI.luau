--!strict
-- The HUD's Admin window (client; StarterPlayerScripts/Hud.local.luau fills it; Brice, 2026-10-14). Without the pass:
-- what it gives and a studded R$ 799 bar (remote ShopBuy "Admin"). With it: the panel. Pick a player in the top row
-- (YOU first, then everyone else), then a power (ROCKET, FLOP, JAIL, SPIN, BOOM), a size (x0.5 ... x2: you or them)
-- or the map's time of day (everyone sees it). Each power dims with its own countdown while it cools down. The server
-- checks and does everything (Server/Admin.server.luau, remote AdminUse); a refusal shows as a toast.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = script.Parent
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopItems = require(Shared:WaitForChild("ShopItems"))
local StudUI = require(Shared:WaitForChild("StudUI"))

local A = GameConfig.Admin
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local useRemote = remotes:WaitForChild("AdminUse") :: RemoteEvent
local buyRemote = remotes:WaitForChild("ShopBuy") :: RemoteEvent

local ROBUX = "rbxasset://textures/ui/common/robux.png"
local BOX = 1.85 -- (the window's content box: width per height)
local INK = Color3.fromRGB(40, 42, 54)
local GREEN = Color3.fromRGB(53, 199, 89)
local GRAY = Color3.fromRGB(150, 156, 168)
local POWERS = {
	{ key = "Rocket", text = "ROCKET", color = Color3.fromRGB(255, 120, 40) },
	{ key = "Ragdoll", text = "FLOP", color = Color3.fromRGB(58, 160, 255) },
	{ key = "Jail", text = "JAIL", color = Color3.fromRGB(110, 114, 128) },
	{ key = "Spin", text = "SPIN", color = Color3.fromRGB(166, 107, 255) },
	{ key = "Explode", text = "BOOM", color = Color3.fromRGB(235, 70, 70) },
}

local AdminUI = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function plain(parent: Instance, text: string, x: number, y: number, w: number, h: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = StudUI.FONT
	label.TextScaled = true
	label.TextColor3 = INK
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Position = UDim2.fromScale(x, y)
	label.Size = UDim2.fromScale(w, h)
	label.ZIndex = 3
	label.Parent = parent
	return label
end

-- a studded bar at (x, y, w, h) of `parent` (whose width per height is `box`)
local function bar(parent: Instance, name: string, text: string, color: Color3, box: number, x: number, y: number, w: number, h: number, onClick: () -> (), icon: string?): TextButton
	local button = StudUI.bar({ Name = name, Color = color, Text = text, Icon = icon, Aspect = w * box / h, OnClick = onClick })
	button.Position = UDim2.fromScale(x, y)
	button.Size = UDim2.fromScale(w, h)
	button.ZIndex = 4
	button.Parent = parent
	return button
end

-- what the pass gives, and the buy bar
local function pitch(content: Frame)
	plain(content, "Troll anyone in the server:", 0.06, 0.04, 0.88, 0.1)
	local lines = {
		"ROCKET them into the sky",
		"FLOP them over limp",
		"JAIL them for 10 seconds",
		"SPIN them till they drop",
		"BOOM: blow them up",
		"Shrink or grow anyone (you too) up to x2",
		"Day or night for the whole server",
		"A rainbow ADMIN tag",
	}
	for i, line in lines do
		local label = plain(content, "• " .. line, 0.1, 0.15 + (i - 1) * 0.077, 0.8, 0.068)
		label.TextColor3 = Color3.fromRGB(70, 74, 90)
	end
	local item = ShopItems.Admin
	local soon = item.Id == 0 and not game:GetService("RunService"):IsStudio()
	bar(content, "Buy", if soon then "SOON" else tostring(item.Price), if soon then GRAY else GREEN, BOX, 0.3, 0.79, 0.4, 0.16, function()
		if not soon then
			buyRemote:FireServer("Admin")
		end
	end, if soon then nil else ROBUX)
end

local function panel(content: Frame)
	local target: Player = player
	local readyAt: { [string]: number } = {}
	local waits: { [string]: { frame: Frame, label: TextLabel, button: TextButton, word: GuiObject? } } = {}

	-- the players: YOU, then everyone else by name
	plain(content, "PICK A PLAYER", 0.02, 0.0, 0.5, 0.075)
	local list = Instance.new("ScrollingFrame")
	list.Name = "Players"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromScale(0.02, 0.085)
	list.Size = UDim2.fromScale(0.96, 0.16)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.X
	list.ScrollingDirection = Enum.ScrollingDirection.X
	list.ScrollBarThickness = 4
	list.ZIndex = 3
	list.Parent = content
	-- (room inside the list's clipping edge for a button growing under the mouse: Brice, 2026-10-14, YOU's edges
	-- were cut off on hover)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0.07, 0)
	pad.Parent = list
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0.015, 0)
	layout.Parent = list
	local listBox = 0.96 * BOX / 0.16 -- (the list's width per height)
	local function rebuild()
		for _, child in list:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		if target.Parent ~= Players then
			target = player
		end
		local everyone = Players:GetPlayers()
		table.sort(everyone, function(a, b)
			if a == player or b == player then
				return a == player
			end
			return a.DisplayName:lower() < b.DisplayName:lower()
		end)
		for i, who in everyone do
			local button = bar(list, "Pick_" .. who.UserId, if who == player then "YOU" else who.DisplayName,
				if who == target then GREEN else GRAY, listBox, 0, 0, 0.22, 0.86, function()
					target = who
					rebuild()
				end)
			button.LayoutOrder = i
		end
	end
	Players.PlayerAdded:Connect(rebuild)
	Players.PlayerRemoving:Connect(function()
		task.defer(rebuild)
	end)
	rebuild()

	-- a power's countdown cover over its whole bar; the bar is off meanwhile (no grow, no click: Brice, 2026-10-14)
	local function cover(key: string, button: TextButton)
		local frame = StudUI.cover(button) -- (dark enough that the power's word under it doesn't show through)
		frame.Name = "Wait"
		local label = StudUI.text(frame, "", { Size = UDim2.fromScale(1, 0.62), Position = UDim2.fromScale(0, 0.14), ZIndex = 9 })
		local face = button:FindFirstChild("Body") and (button :: any).Body:FindFirstChild("Face")
		local word = face and face:FindFirstChild("Label") -- (hidden under the countdown: it showed through)
		waits[key .. "#" .. button.Name] = { frame = frame, label = label, button = button, word = word } -- (time bars share one)
	end

	local function ask(power: string, value: any?)
		if (readyAt[power] or 0) > now() then
			return
		end
		useRemote:FireServer(power, if power == "Time" then nil else target, value)
	end

	-- powers
	plain(content, "TROLL THEM", 0.02, 0.27, 0.5, 0.075)
	for i, power in POWERS do
		local x = 0.02 + (i - 1) * 0.195
		local button = bar(content, power.key, power.text, power.color, BOX, x, 0.355, 0.18, 0.15, function()
			ask(power.key)
		end)
		cover(power.key, button)
	end
	-- sizes (no countdown on them: Brice, 2026-10-14)
	plain(content, "SIZE", 0.02, 0.555, 0.14, 0.075)
	for i, size in A.Sizes do
		local text = if size == 0.5 then "x½" elseif size == 0.75 then "x¾" elseif size == 1.5 then "x1½" else "x" .. size
		bar(content, "Size_" .. i, text, Color3.fromRGB(255, 197, 49), BOX, 0.17 + (i - 1) * 0.165, 0.535, 0.15, 0.13, function()
			ask("Size", size)
		end)
	end
	-- time of day
	plain(content, "TIME", 0.02, 0.77, 0.14, 0.075)
	for i, option in A.Times do
		local button = bar(content, "Time_" .. option.Name, option.Name:upper(), Color3.fromRGB(40, 44, 70), BOX, 0.17 + (i - 1) * 0.205, 0.75, 0.19, 0.13, function()
			ask("Time", option.Name)
		end)
		cover("Time", button)
	end

	-- the server's answer: when each power is ready again
	useRemote.OnClientEvent:Connect(function(power: string, ready: number?)
		if typeof(power) == "string" and typeof(ready) == "number" then
			readyAt[power] = ready
		end
	end)
	task.spawn(function()
		while content.Parent do
			local t = now()
			for id, wait in waits do
				local power = string.split(id, "#")[1]
				local left = (readyAt[power] or 0) - t
				wait.frame.Visible = left > 0
				wait.button:SetAttribute("Disabled", if left > 0 then true else nil)
				if wait.word then
					wait.word.Visible = left <= 0
				end
				if left > 0 then
					wait.label.Text = tostring(math.ceil(left))
				end
			end
			task.wait(0.2)
		end
	end)
end

function AdminUI.fill(content: Frame, _color: Color3)
	local shown: Frame? = nil
	local function show()
		if shown then
			shown:Destroy()
		end
		local holder = Instance.new("Frame")
		holder.Name = "Admin"
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 1)
		holder.ZIndex = 3
		holder.Parent = content
		shown = holder
		if player:GetAttribute("OwnsAdmin") == true then
			panel(holder)
		else
			pitch(holder)
		end
	end
	player:GetAttributeChangedSignal("OwnsAdmin"):Connect(show)
	show()
end

return AdminUI
