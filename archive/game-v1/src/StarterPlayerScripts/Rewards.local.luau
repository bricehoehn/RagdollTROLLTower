-- Playtime rewards on the client: the board on the playtime wall ("Time Left to Unlock", the countdown, R$ skip
-- and WATCH AD buttons) and each reward's own countdown label. Your own timers only; the server unlocks
-- (Server/Rewards). The board's prompts (E skip, F ad) hide once everything is unlocked.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AdService = game:GetService("AdService")

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyRemote = remotes:WaitForChild("Buy") :: RemoteEvent
local watchAdRemote = remotes:WaitForChild("WatchAd") :: RemoteEvent
local StoreConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Store"))
local prices = ReplicatedStorage:WaitForChild("Prices")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- the same chain as MapConfig.PlaytimeRewards (server-only module): read it off the exhibits
local function rewardList(): { { index: number, name: string, minutes: number, model: Model } }
	local list = {}
	for _, model in CollectionService:GetTagged("PlaytimeExhibit") do
		local index = model:GetAttribute("RewardIndex")
		local sub = model:FindFirstChild("Sub", true)
		local title = model:FindFirstChild("Title", true)
		if typeof(index) == "number" and sub and title then
			local minutes = model:GetAttribute("Minutes")
			if typeof(minutes) ~= "number" then
				local m = tonumber(string.match((sub :: TextLabel).Text, "^(%d+):")) or 0
				model:SetAttribute("Minutes", m)
				minutes = m
			end
			table.insert(list, { index = index, name = (title :: TextLabel).Text, minutes = minutes, model = model })
		end
	end
	table.sort(list, function(a, b)
		return a.index < b.index
	end)
	return list
end

local function played(): number
	local joined = player:GetAttribute("JoinedAt")
	if typeof(joined) ~= "number" then
		return 0
	end
	return workspace:GetServerTimeNow() - joined + (player:GetAttribute("PlaytimeBonus") or 0)
end

local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
	end
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end

local function outlined(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2, stroke: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = pos
	label.Size = size
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.Parent = parent
	local s = Instance.new("UIStroke")
	s.Thickness = stroke
	s.Parent = label
	return label
end

local function chunkyButton(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2, onClick: () -> ()): TextButton
	local button = Instance.new("TextButton")
	button.AutoButtonColor = true
	button.BackgroundColor3 = color
	button.Position = pos
	button.Size = size
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.Text = text
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = button
	local rim = Instance.new("UIStroke")
	rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rim.Thickness = 6
	rim.Color = Color3.fromRGB(30, 30, 40)
	rim.Parent = button
	local textStroke = Instance.new("UIStroke")
	textStroke.Thickness = 3
	textStroke.Parent = button
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.18, 0)
	pad.PaddingBottom = UDim.new(0.18, 0)
	pad.Parent = button
	button.Activated:Connect(onClick)
	return button
end

-- the board -------------------------------------------------------------------------------------------------------
local board: BasePart? = nil
local gui: SurfaceGui? = nil
local nameLabel, timeLabel, headLabel, skipButton, adButton
local adAvailable = false

local function buildBoard(part: BasePart)
	board = part
	if gui then
		gui:Destroy()
	end
	local surface = Instance.new("SurfaceGui")
	surface.Name = "PlaytimeBoardGui"
	surface.Adornee = part
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.LightInfluence = 0
	surface.ResetOnSpawn = false
	surface.Parent = playerGui
	gui = surface
	headLabel = outlined(surface, "Time Left to Unlock:", Color3.fromRGB(120, 255, 120), UDim2.fromScale(0.05, 0.04), UDim2.fromScale(0.9, 0.2), 5)
	nameLabel = outlined(surface, "", Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.2, 0.25), UDim2.fromScale(0.6, 0.13), 4)
	timeLabel = outlined(surface, "00:00", Color3.fromRGB(255, 255, 255), UDim2.fromScale(0.2, 0.39), UDim2.fromScale(0.6, 0.27), 6)
	skipButton = chunkyButton(surface, "R$ 16", Color3.fromRGB(255, 140, 30), UDim2.fromScale(0.06, 0.71), UDim2.fromScale(0.42, 0.24), function()
		buyRemote:FireServer("Product", "SkipPlaytime")
	end)
	adButton = chunkyButton(surface, "WATCH AD", Color3.fromRGB(70, 200, 90), UDim2.fromScale(0.52, 0.71), UDim2.fromScale(0.42, 0.24), function()
		watchAdRemote:FireServer("Playtime")
	end)
end

task.spawn(function()
	while true do
		local ok, result = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
		local usable = StoreConfig.Products.SkipPlaytime.Id ~= 0 or game:GetService("RunService"):IsStudio()
		adAvailable = usable and ok and result ~= nil and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
		task.wait(30)
	end
end)

local function boardPrompts(): { ProximityPrompt }
	local list = {}
	if board and board.Parent then
		local point = board.Parent:FindFirstChild("BoardPromptPoint")
		if point then
			for _, child in point:GetChildren() do
				if child:IsA("ProximityPrompt") then
					table.insert(list, child)
				end
			end
		end
	end
	return list
end

local function refresh()
	if not board or not board.Parent then
		local part = CollectionService:GetTagged("PlaytimeBoard")[1]
		if part and part:IsA("BasePart") then
			buildBoard(part)
		end
	end
	local list = rewardList()
	local t = played()
	local nextOne = nil
	for _, reward in list do
		local sub = reward.model:FindFirstChild("Sub", true) :: TextLabel?
		local got = player:GetAttribute("PlaytimeGot" .. reward.index) == true
		if sub then
			if got then
				sub.Text = "UNLOCKED!"
				sub.TextColor3 = Color3.fromRGB(120, 255, 140)
			else
				sub.Text = clock(reward.minutes * 60 - t)
				sub.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end
		if not got and not nextOne then
			nextOne = reward
		end
	end
	if not gui then
		return
	end
	local live = prices:GetAttribute("Product_SkipPlaytime")
	local skipPrice = if typeof(live) == "number" then live else StoreConfig.Products.SkipPlaytime.Price
	if nextOne then
		headLabel.Text = "Time Left to Unlock:"
		nameLabel.Text = nextOne.name
		timeLabel.Text = clock(nextOne.minutes * 60 - t)
		skipButton.Visible = true
		skipButton.Text = "R$ " .. skipPrice
		adButton.Visible = adAvailable
		skipButton.Position = if adAvailable then UDim2.fromScale(0.06, 0.71) else UDim2.fromScale(0.29, 0.71)
	else
		headLabel.Text = "All rewards unlocked!"
		nameLabel.Text = "Come back next time"
		timeLabel.Text = ":)"
		skipButton.Visible = false
		adButton.Visible = false
	end
	for _, prompt in boardPrompts() do
		if prompt.Name == "AdPrompt" then
			prompt.Enabled = nextOne ~= nil and adAvailable
		else
			prompt.Enabled = nextOne ~= nil
			prompt.ActionText = "Skip  R$ " .. skipPrice
		end
	end
end

while true do
	refresh()
	task.wait(0.25)
end
