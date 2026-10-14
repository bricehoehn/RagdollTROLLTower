-- Playtime (server): when each player joined this server (player attribute JoinedAt, server time). The playtime
-- hall's walls open for them GameConfig.Playtime.Unlocks seconds after it (Shared/Playtime.luau,
-- StarterPlayerScripts/Playtime.local.luau). The next closed wall can be opened sooner (Brice, 2026-10-13, his
-- reference's R$ and WATCH AD buttons), only when its room has an item: remote PlaytimeSkip buys ShopItems PlaytimeSkip
-- (Studio: a free test while its Id is 0), remote WatchAd plays a Roblox rewarded video ad whose reward is that same
-- product (AdService; Roblox grants it through Shop's ProcessReceipt). Either way, once granted: player attribute
-- PlaytimeSkipped = the wall it opened. Leaving the server forgets all of it (a new JoinedAt next time).
-- Studio: DevPlaytime = n seconds (Workspace attribute, Server) moves everyone's JoinedAt n seconds earlier.
local AdService = game:GetService("AdService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Playtime = require(ReplicatedStorage.Shared.Playtime)
local Remotes = require(script.Parent.Remotes)
local ShopItems = require(ReplicatedStorage.Shared.ShopItems)

local ASK_EVERY = 1 -- seconds between one player's skip / ad requests

-- the player list's Playtime column: time played this visit as H:MM:SS (Brice, 2026-10-13: "X:XX:XX EXAMPLE
-- 8:58:12"; it was whole minutes). Kept the first leaderstats value (Roblox's list sorts by it; Brice asked for
-- highest at the top). A StringValue: Roblox ranks text as text, which Brice chose knowing it may not rank by time.
local function clock(player: Player): string
	local at = player:GetAttribute("JoinedAt")
	local t = if typeof(at) == "number" then math.max(0, math.floor(workspace:GetServerTimeNow() - at)) else 0
	return string.format("%d:%02d:%02d", t // 3600, t // 60 % 60, t % 60)
end

local function joined(player: Player)
	if player:GetAttribute("JoinedAt") == nil then
		player:SetAttribute("JoinedAt", workspace:GetServerTimeNow())
	end
	if not player:FindFirstChild("leaderstats") then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local playtime = Instance.new("StringValue")
		playtime.Name = "Playtime"
		playtime.Value = clock(player)
		playtime.Parent = stats
		stats.Parent = player
	end
end

Players.PlayerAdded:Connect(joined)
for _, player in Players:GetPlayers() do
	joined(player)
end

task.spawn(function()
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local stats = player:FindFirstChild("leaderstats")
			local playtime = stats and stats:FindFirstChild("Playtime")
			if playtime and playtime:IsA("StringValue") then
				playtime.Value = clock(player)
			end
		end
	end
end)

-- the wall a skip would open for `player` now: the next closed one, if its room has an item (an empty room isn't sold)
local function skippable(player: Player): number?
	local step = Playtime.nextClosed(player)
	return if step and Playtime.itemFor(step) then step else nil
end

local lastAsk: { [Player]: number } = {}
local function throttled(player: Player): boolean
	local now = os.clock()
	if now - (lastAsk[player] or -math.huge) < ASK_EVERY then
		return true
	end
	lastAsk[player] = now
	return false
end

Remotes.event("PlaytimeSkip").OnServerEvent:Connect(function(player)
	if throttled(player) or not skippable(player) then
		return
	end
	local shopUse = ServerStorage:WaitForChild("ShopUse", 5) :: BindableEvent?
	if shopUse then
		shopUse:Fire(player, "PlaytimeSkip")
	end
end)

local watching: { [Player]: boolean } = {}
Remotes.event("WatchAd").OnServerEvent:Connect(function(player)
	local id = ShopItems.PlaytimeSkip.Id
	if throttled(player) or watching[player] or id == 0 or not skippable(player) then
		return
	end
	watching[player] = true
	local ok, result = pcall(function()
		return AdService:ShowRewardedVideoAdAsync(player, AdService:CreateAdRewardFromDevProductId(id))
	end)
	watching[player] = nil
	if not ok then
		warn("[Playtime] rewarded ad failed: " .. tostring(result))
	end
	if player.Parent then
		Remotes.event("WatchAd"):FireClient(player, ok and result == Enum.ShowAdResult.ShowCompleted)
	end
end)

task.spawn(function()
	local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
	granted.Event:Connect(function(player: Player, key: string)
		if key == "PlaytimeSkip" then
			local step = Playtime.nextClosed(player)
			if step then
				player:SetAttribute("PlaytimeSkipped", step)
			end
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastAsk[player] = nil
	watching[player] = nil
end)

if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevPlaytime"):Connect(function()
		local seconds = workspace:GetAttribute("DevPlaytime")
		if typeof(seconds) ~= "number" then
			return
		end
		workspace:SetAttribute("DevPlaytime", nil)
		for _, player in Players:GetPlayers() do
			player:SetAttribute("JoinedAt", (player:GetAttribute("JoinedAt") or workspace:GetServerTimeNow()) - seconds)
		end
	end)
end
