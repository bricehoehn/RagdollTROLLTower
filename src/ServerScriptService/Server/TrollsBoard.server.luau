-- The all-time leaderboard on the lobby's north wall (Brice, 2026-10-15: "a leaderboard to show everyones trolls" from
-- every server ever; "top 25 and scrollable"; at its bottom, your own place, playtime and trolls). Ranked by playtime,
-- Trolls still shown (Brice, same day: "rank them on playtime not troll count, but still display troll count"; it
-- ranked by Trolls in TrollsBoard_v1 until then, left unused).
-- An OrderedDataStore (PlaytimeBoard_v1, Studio PlaytimeBoard_Studio_v1), key u<UserId>, value Playtime seconds *
-- TROLLS + Trolls: sorted by playtime (ties: more trolls first), and one read gives both columns. Both only ever go up,
-- so a post keeps the higher of old and new (UpdateAsync): a stale or half-loaded total can't push anyone down.
-- Each player's total is posted every Board.WriteEvery seconds and on leaving, once both their saves have loaded
-- (attributes TrollsLoaded, Server/Saves, and PlaytimeBefore, Server/Playtime). Everyone who played before the board
-- was posted once from their save (tools/studio/backfill_board.luau). GameConfig.Board.Hidden players are never
-- posted or shown.
-- Every Board.ReadEvery seconds the top Board.RankPages x 100 are read; every Board.UpdateEvery seconds this server's
-- players are merged in live and the top Board.Shown are published to every client (ReplicatedStorage attribute
-- TrollsBoard: JSON [{ u = UserId, n = username, t = Trolls, p = Playtime }]), and each player gets attribute
-- BoardRank ("12", "1000+"; nil = not on it). StarterPlayerScripts/TrollsBoard.local.luau draws it.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local B = GameConfig.Board
local STORE = if RunService:IsStudio() then "PlaytimeBoard_Studio_v1" else "PlaytimeBoard_v1"
local TROLLS = 1e7 -- (Trolls are capped just under this; playtime under 9e8 s, so the value stays a whole number)

local store: OrderedDataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, STORE)
	if ok then
		store = result
	end
end

local function offline(err: any): boolean
	if string.find(tostring(err), "Studio access to APIs is not allowed", 1, true) then
		store = nil -- (Server/Playtime says so once)
		return true
	end
	return false
end

-- a player's total now: Trolls (the player list's column) and all-time playtime (saved + this visit, like the list's)
local function total(player: Player): (number, number)
	local stats = player:FindFirstChild("leaderstats")
	local column = stats and stats:FindFirstChild("Trolls")
	local trolls = if column and column:IsA("IntValue") then column.Value else 0
	local at = player:GetAttribute("JoinedAt")
	local visit = if typeof(at) == "number"
		then workspace:GetServerTimeNow() - at - (player:GetAttribute("PlaytimeShift") or 0)
		else 0
	return trolls, math.floor((player:GetAttribute("PlaytimeBefore") or 0) + math.max(0, visit))
end

local function encode(trolls: number, playtime: number): number
	return math.clamp(playtime, 0, 9e8 - 1) * TROLLS + math.clamp(trolls, 0, TROLLS - 1)
end

local function postable(player: Player): number?
	if B.Hidden[player.UserId] or not player:GetAttribute("TrollsLoaded") or player:GetAttribute("PlaytimeBefore") == nil then
		return nil
	end
	local trolls, playtime = total(player)
	return if playtime > 0 then encode(trolls, playtime) else nil
end

local function post(player: Player)
	local value = postable(player)
	if not store or not value then
		return
	end
	local ok, err = pcall((store :: OrderedDataStore).UpdateAsync, store, "u" .. player.UserId, function(old)
		return if typeof(old) == "number" and old >= value then nil else value
	end)
	if not ok and not offline(err) then
		warn("[TrollsBoard] post failed for " .. player.Name .. ": " .. tostring(err))
	end
end

-- the store's top (Board.RankPages x 100), best first
local stored: { { id: number, value: number } } = {}
local more = false -- (the store holds more than was read)

local function read()
	if not store then
		return
	end
	local ok, err = pcall(function()
		local list = {}
		local pages = (store :: OrderedDataStore):GetSortedAsync(false, 100)
		for page = 1, B.RankPages do
			for _, entry in pages:GetCurrentPage() do
				local id = tonumber(string.match(entry.key, "^u(%d+)$"))
				if id and not B.Hidden[id] and typeof(entry.value) == "number" then
					table.insert(list, { id = id, value = entry.value })
				end
			end
			if pages.IsFinished or page == B.RankPages then
				break
			end
			pages:AdvanceToNextPageAsync()
		end
		stored = list
		more = not pages.IsFinished
	end)
	if not ok and not offline(err) then
		warn("[TrollsBoard] read failed: " .. tostring(err))
	end
end

-- usernames, not display names (Brice, 2026-10-15: "names should be listed by their actual username on roblox not
-- nickname"): this server's players by their own, everyone else asked once (several at a time)
local names: { [number]: string } = {}
local function nameAll(ids: { number })
	local missing = {}
	for _, id in ids do
		local here = Players:GetPlayerByUserId(id)
		if here then
			names[id] = here.Name
		elseif not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
	if ok and typeof(infos) == "table" then
		for _, info in infos do
			names[info.Id] = info.Username
		end
	end
	for _, id in missing do
		if not names[id] then
			local got, name = pcall(Players.GetNameFromUserIdAsync, Players, id)
			names[id] = if got then name else "Player"
		end
	end
end

local published = ""
local function update()
	-- the store's top, with this server's players as they are right now
	local best: { [number]: number } = {}
	for _, entry in stored do
		best[entry.id] = entry.value
	end
	local lowest = if #stored > 0 then stored[#stored].value else 0
	for _, player in Players:GetPlayers() do
		local value = postable(player)
		if value and value > (best[player.UserId] or 0) then
			best[player.UserId] = value
		end
	end
	local order = {}
	for id, value in best do
		table.insert(order, { id = id, value = value })
	end
	table.sort(order, function(a, b)
		return if a.value == b.value then a.id < b.id else a.value > b.value
	end)

	local top = {}
	for i = 1, math.min(B.Shown, #order) do
		top[i] = order[i].id
	end
	nameAll(top)
	local rows = {}
	for i, id in top do
		local value = order[i].value
		rows[i] = { u = id, n = names[id] or "Player", t = value % TROLLS, p = value // TROLLS }
	end
	local json = HttpService:JSONEncode(rows)
	if json ~= published then
		published = json
		ReplicatedStorage:SetAttribute("TrollsBoard", json)
	end

	for i, entry in order do
		local player = Players:GetPlayerByUserId(entry.id)
		if player then
			-- (below everyone read, with more in the store: somewhere past them)
			local rank = if more and entry.value < lowest then #stored .. "+" else tostring(i)
			if player:GetAttribute("BoardRank") ~= rank then
				player:SetAttribute("BoardRank", rank)
			end
		end
	end
	for _, player in Players:GetPlayers() do
		if not best[player.UserId] and player:GetAttribute("BoardRank") ~= nil then
			player:SetAttribute("BoardRank", nil)
		end
	end
end

task.spawn(function()
	local readAt = -math.huge
	while true do
		if os.clock() - readAt >= B.ReadEvery then
			readAt = os.clock()
			read()
		end
		update()
		task.wait(B.UpdateEvery)
	end
end)

task.spawn(function()
	while true do
		task.wait(B.WriteEvery)
		for _, player in Players:GetPlayers() do
			task.spawn(post, player)
		end
	end
end)

Players.PlayerRemoving:Connect(post)

game:BindToClose(function()
	local left = 0
	for _, player in Players:GetPlayers() do
		left += 1
		task.spawn(function()
			post(player)
			left -= 1
		end)
	end
	local started = os.clock()
	while left > 0 and os.clock() - started < 25 do
		task.wait(0.1)
	end
end)
