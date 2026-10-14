-- The playtime hall on your screen (Workspace.Base.PlaytimeRoom.Walls.Wall1-4: a Glass + a Blocker tagged
-- PlaytimeWall with Step 1-4): each wall opens when Shared/Playtime.luau says it's open for you (playtime this visit,
-- or skipped). The next closed wall shows, on the side you come from (the ones behind it stay plain glass: their text
-- showed through and overlapped), "Time Left to Unlock:", its room's item and the time left, and when that room has an
-- item (Brice, 2026-10-13, his reference's buttons): an R$ button (buys ShopItems PlaytimeSkip: remote PlaytimeSkip;
-- shown while the product has an Id, or in Studio as a free test) and WATCH AD (a Roblox rewarded video ad: remote
-- WatchAd; shown only when Roblox says an ad is ready for you, never in Studio). Click / tap the buttons, or the
-- prompts at the wall (F / ButtonY: R$, E / ButtonX: ad). An open wall's glass and blocker go away for you only.
local AdService = game:GetService("AdService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Playtime = require(Shared:WaitForChild("Playtime"))
local ShopItems = require(Shared:WaitForChild("ShopItems"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local skipRemote = remotes:WaitForChild("PlaytimeSkip") :: RemoteEvent
local adRemote = remotes:WaitForChild("WatchAd") :: RemoteEvent

local STUDIO = RunService:IsStudio()
local SKIP = ShopItems.PlaytimeSkip
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local AD_CHECK_EVERY = 30 -- seconds between asking Roblox whether an ad is ready (only near a wall with an item)
local AD_NEAR = 40 -- studs from the wall

local function text(parent: Instance, name: string, y: number, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = color
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(25, 25, 25)
	stroke.Thickness = 5
	stroke.Parent = label
	return label
end

local function button(parent: Instance, name: string, label: string, color: Color3, onClick: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Size = UDim2.fromScale(0.36, 0.085)
	b.BackgroundColor3 = color
	b.AutoButtonColor = true
	b.FontFace = FONT
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = label
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.25, 0)
	corner.Parent = b
	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = Color3.fromRGB(25, 25, 25)
	outline.Thickness = 4
	outline.Parent = b
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(25, 25, 25)
	stroke.Thickness = 3
	stroke.Parent = b
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.18, 0)
	pad.PaddingBottom = UDim.new(0.18, 0)
	pad.Parent = b
	b.Activated:Connect(onClick)
	b.Parent = parent
	return b
end

local function skip()
	skipRemote:FireServer()
end

local adReady = false
local adChecking = false
local adCheckedAt = -math.huge

local function watchAd()
	if adReady then
		adReady = false -- (one availability answer covers one ad)
		adRemote:FireServer()
	end
end

adRemote.OnClientEvent:Connect(function()
	adCheckedAt = -math.huge -- (ask again for the next one)
end)

-- asks Roblox whether a rewarded ad can play for you now (it yields: in its own thread)
local function checkAd()
	if adChecking or STUDIO or SKIP.Id == 0 or os.clock() - adCheckedAt < AD_CHECK_EVERY then
		return
	end
	adChecking = true
	task.spawn(function()
		local ok, result = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
		adReady = ok and result ~= nil and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
		adCheckedAt = os.clock()
		adChecking = false
	end)
end

type Sign = { gui: SurfaceGui, name: TextLabel, time: TextLabel, buy: TextButton, ad: TextButton,
	buyPrompt: ProximityPrompt, adPrompt: ProximityPrompt }
local signs: { [BasePart]: Sign } = {}

-- the countdown and buttons on a wall, and its prompts (made on your screen only; the gui sits in PlayerGui so its
-- buttons take clicks and taps, and on the blocker: it fills the same space as the glass and catches the click's ray
-- first, the glass is never hit)
local function signFor(glass: BasePart, blocker: BasePart): Sign
	local sign = signs[glass]
	if sign then
		return sign
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "PlaytimeCountdown"
	gui.Adornee = blocker
	gui.Face = Enum.NormalId.Left -- (the lobby side: you walk in along +x)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Enabled = false
	text(gui, "Title", 0.3, 0.075, Color3.fromRGB(120, 230, 60)).Text = "Time Left to Unlock:"
	local name = text(gui, "Item", 0.38, 0.065, Color3.new(1, 1, 1))
	local time = text(gui, "Time", 0.45, 0.13, Color3.new(1, 1, 1))
	local buy = button(gui, "Buy", "R$ " .. SKIP.Price, Color3.fromRGB(255, 140, 20), skip)
	local ad = button(gui, "WatchAd", "WATCH AD", Color3.fromRGB(40, 190, 60), watchAd)
	gui.Parent = player:WaitForChild("PlayerGui")

	local at = Instance.new("Attachment")
	at.Name = "PlaytimePrompts"
	at.Parent = glass
	at.WorldPosition = Vector3.new(glass.Position.X - glass.Size.X / 2 - 1, glass.Position.Y - glass.Size.Y / 2 + 3, glass.Position.Z)
	local function prompt(action: string, key: Enum.KeyCode, pad: Enum.KeyCode, onTrigger: () -> ()): ProximityPrompt
		local p = Instance.new("ProximityPrompt")
		p.ActionText = action
		p.KeyboardKeyCode = key
		p.GamepadKeyCode = pad
		p.HoldDuration = 0
		p.MaxActivationDistance = 10
		p.RequiresLineOfSight = false
		p.Enabled = false
		p.Triggered:Connect(onTrigger)
		p.Parent = at
		return p
	end
	local buyPrompt = prompt("Unlock now", Enum.KeyCode.F, Enum.KeyCode.ButtonY, skip)
	buyPrompt.ObjectText = "R$ " .. SKIP.Price
	local adPrompt = prompt("Watch ad to unlock", Enum.KeyCode.E, Enum.KeyCode.ButtonX, watchAd)

	sign = { gui = gui, name = name, time = time, buy = buy, ad = ad, buyPrompt = buyPrompt, adPrompt = adPrompt }
	signs[glass] = sign
	return sign
end

while true do
	local nextStep = Playtime.nextClosed(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for _, blocker in CollectionService:GetTagged("PlaytimeWall") do
		local step = blocker:GetAttribute("Step")
		if not blocker:IsA("BasePart") or typeof(step) ~= "number" then
			continue
		end
		local open = Playtime.isOpen(player, step)
		blocker.CanCollide = not open
		local glass = blocker.Parent and blocker.Parent:FindFirstChild("Glass")
		if not glass or not glass:IsA("BasePart") then
			continue
		end
		glass.LocalTransparencyModifier = if open then 1 else 0
		local sign = signFor(glass, blocker)
		local showing = step == nextStep
		sign.gui.Enabled = showing
		local key = showing and Playtime.itemFor(step)
		local item = key and ShopItems[key]
		local canBuy = item ~= nil and (STUDIO or SKIP.Id ~= 0)
		if showing then
			sign.name.Text = if item then item.Name else ""
			sign.time.Text = Playtime.clock(Playtime.timeLeft(player, step))
			if item and root and (root.Position - glass.Position).Magnitude < AD_NEAR then
				checkAd()
			end
		end
		local canAd = item ~= nil and adReady
		sign.buy.Visible = canBuy
		sign.ad.Visible = canAd
		-- one button in the middle, two side by side
		sign.buy.Position = UDim2.fromScale(if canAd then 0.29 else 0.5, 0.6)
		sign.ad.Position = UDim2.fromScale(if canBuy then 0.71 else 0.5, 0.6)
		sign.buyPrompt.Enabled = canBuy
		sign.adPrompt.Enabled = canAd
	end
	task.wait(0.2)
end
