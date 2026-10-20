-- Playtime (server): when each player joined this server (player attribute JoinedAt, server time). The playtime
-- hall's walls open for them GameConfig.Playtime.Unlocks seconds after it (Shared/Playtime.luau,
-- StarterPlayerScripts/Playtime.local.luau). The next closed wall can be opened sooner (Brice, 2026-10-13, his
-- reference's R$ and WATCH AD buttons), only when its room has an item: remote PlaytimeSkip buys ShopItems PlaytimeSkip
-- (Studio: a free test while its Id is 0), remote WatchAd plays a Roblox rewarded video ad whose reward is that same
-- product (AdService; Roblox grants it through Shop's ProcessReceipt). Either way, once granted: player attribute
-- PlaytimeSkipped = the wall it opened. Leaving the server forgets all of it (a new JoinedAt next time).
-- The player list's Playtime is all-time (Brice, 2026-10-14: "ALL playtime should count not just session"; the walls
-- stay per visit, his pick): saved playtime (DataStore PlayerData_v1, key u<UserId>, field Playtime = seconds; the
-- game's first save) + this visit. Saves only ever ADD the visit's seconds not yet saved (UpdateAsync), so two
-- servers or a retry can't overwrite or lose time: every minute, on leaving and when the server closes. Studio uses its
-- own store (PlayerData_Studio_v1): tests never touch real players' saves.
-- Studio: DevPlaytime = n seconds (Workspace attribute, Server) moves everyone's JoinedAt n seconds earlier (not saved).
local AdService = game:GetService("AdService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Playtime = require(ReplicatedStorage.Shared.Playtime)
local Remotes = require(script.Parent.Remotes)
local ShopItems = require(ReplicatedStorage.Shared.ShopItems)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local ASK_EVERY = 1 -- seconds between one player's skip / ad requests
local AUTOSAVE = 60 -- seconds between saves
local STORE = if RunService:IsStudio() then "PlayerData_Studio_v1" else "PlayerData_v1"

-- saved playtime ---------------------------------------------------------------------------------------------------
local store: DataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
	if ok then
		store = result
	else
		warn("[Playtime] no DataStore (Studio: Game Settings > Security > Enable Studio Access to API Services): " .. tostring(result))
	end
end
local savedVisit: { [Player]: number } = {} -- seconds of this visit already added to the save
local saving: { [Player]: boolean } = {}

-- seconds played this visit (Studio's DevPlaytime shifts aren't play: PlaytimeShift)
local function visitSeconds(player: Player): number
	local at = player:GetAttribute("JoinedAt")
	local shift = player:GetAttribute("PlaytimeShift") or 0
	return if typeof(at) == "number" then math.max(0, workspace:GetServerTimeNow() - at - shift) else 0
end

local function key(player: Player): string
	return "u" .. player.UserId
end

-- Studio with API access off: say so once and stop trying (the list still shows this visit)
local function blocked(err: any): boolean
	if string.find(tostring(err), "Studio access to APIs is not allowed", 1, true) then
		if store then
			warn("[Playtime] saves off in this Studio: Game Settings > Security > Enable Studio Access to API Services")
		end
		store = nil
		return true
	end
	return false
end

-- saved playtime before this visit -> player attribute PlaytimeBefore (the list shows it + this visit)
local function load(player: Player)
	if not store then
		return
	end
	for attempt = 1, 3 do
		local ok, data = pcall((store :: DataStore).GetAsync, store, key(player))
		if ok then
			if player.Parent then
				player:SetAttribute("PlaytimeBefore", if typeof(data) == "table" then tonumber(data.Playtime) or 0 else 0)
			end
			return
		elseif blocked(data) or not store then
			return
		end
		warn("[Playtime] load failed for " .. player.Name .. ": " .. tostring(data))
		task.wait(attempt * 2)
	end
end

-- adds the visit's seconds not saved yet (one save per player at a time: two at once would add them twice)
local function save(player: Player)
	if not store then
		return
	end
	while saving[player] do
		task.wait()
	end
	saving[player] = true
	local now = math.floor(visitSeconds(player))
	local add = now - (savedVisit[player] or 0)
	if add > 0 then
		local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
			local data = if typeof(old) == "table" then old else {}
			data.Playtime = (tonumber(data.Playtime) or 0) + add
			return data
		end)
		if ok then
			savedVisit[player] = now
		elseif not blocked(err) then
			warn("[Playtime] save failed for " .. player.Name .. ": " .. tostring(err))
		end
	end
	saving[player] = nil
end

-- the player list's Playtime column: all the time ever played (saved + this visit) as H:MM:SS (Brice, 2026-10-13:
-- "X:XX:XX EXAMPLE 8:58:12"; it was whole minutes). A StringValue, the FIRST column: Roblox's list ranks players by
-- its first column (Brice, 2026-10-16: "should list them by playtime not by trolls"). It ranks a number as a number
-- and anything else as text, letter by letter (CoreScripts PlayerList PlayerKeys: tonumber(value) or the text), where
-- "9:00:00" beats "10:00:00" ('9' > '1'): so the hours are always two digits ("08:58:12" vs "10:02:33"), right up to
-- 99:59:59. After it, the Trolls column (Brice, 2026-10-14: "ADD A TROLL COUNT(KILLS)"): everyone your trolls ever
-- killed (Trolls.luau adds them; Saves.luau loads and saves the count, Brice: "trolls are remembered between all
-- visits"; dying doesn't reset it, unlike the count over your head).
local function clock(player: Player): string
	local t = math.floor((player:GetAttribute("PlaytimeBefore") or 0) + visitSeconds(player))
	return string.format("%02d:%02d:%02d", t // 3600, t // 60 % 60, t % 60)
end

local function joined(player: Player)
	if player:GetAttribute("JoinedAt") == nil then
		player:SetAttribute("JoinedAt", workspace:GetServerTimeNow())
	end
	if not player:FindFirstChild("leaderstats") then
		local stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local playtime = Instance.new("StringValue") -- (first: the list ranks by it)
		playtime.Name = "Playtime"
		playtime.Value = clock(player)
		-- IsPrimary makes it the first column, the one the list ranks by: making it first wasn't enough (Brice's live
		-- screenshot 2026-10-17: Trolls first and ranked by; Roblox's docs: "IsPrimary takes precedence")
		local primary = Instance.new("BoolValue")
		primary.Name = "IsPrimary"
		primary.Value = true
		primary.Parent = playtime
		playtime.Parent = stats
		local trolls = Instance.new("IntValue")
		trolls.Name = GameConfig.Trolls.Column
		trolls.Parent = stats
		stats.Parent = player
	end
	task.spawn(load, player)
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

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, player in Players:GetPlayers() do
			task.spawn(save, player)
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastAsk[player] = nil
	watching[player] = nil
	save(player)
	savedVisit[player] = nil
end)

game:BindToClose(function()
	local left = 0
	for _, player in Players:GetPlayers() do
		left += 1
		task.spawn(function()
			save(player)
			left -= 1
		end)
	end
	local started = os.clock()
	while left > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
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
			player:SetAttribute("PlaytimeShift", (player:GetAttribute("PlaytimeShift") or 0) + seconds)
		end
	end)
end
