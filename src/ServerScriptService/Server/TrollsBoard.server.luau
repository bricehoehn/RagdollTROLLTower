-- The all-time leaderboard on the lobby's north wall (Brice, 2026-10-15: "a leaderboard to show everyones trolls" from
-- every server ever; "top 25 and scrollable"; at its bottom, your own place, playtime and trolls). Two lists, each
-- player picks which one the board shows (Brice, same day: "be able to lsit it top down by both trolls and time"):
--   Playtime: OrderedDataStore PlaytimeBoard_v1 (Studio PlaytimeBoard_Studio_v1), value Playtime seconds * 1e7 +
--     Trolls (ties: more trolls first); everyone who has played.
--   Trolls: OrderedDataStore TrollsBoard_v1 (Studio TrollsBoard_Studio_v1), value Trolls * 1e8 + Playtime (ties: more
--     playtime first); everyone with a troll. (The board's first hour live ranked by this one alone.)
-- Key u<UserId>; one read gives both columns. Both numbers only ever go up, so a post keeps the higher of old and new
-- (UpdateAsync): a stale or half-loaded total can't push anyone down. Each player's total is posted to both every
-- Board.WriteEvery seconds and on leaving, once both their saves have loaded (attributes TrollsLoaded, Server/Saves,
-- and PlaytimeBefore, Server/Playtime). Everyone who played before the board was posted once from their save
-- (tools/studio/backfill_board.luau). GameConfig.Board.Hidden players are never posted or shown.
-- Every Board.ReadEvery seconds the top Board.RankPages x 100 of each are read; every Board.UpdateEvery seconds this
-- server's players are merged in live and each list's top Board.Shown is published to every client (ReplicatedStorage
-- attributes BoardPlaytime / BoardTrolls: JSON [{ u = UserId, n = username, t = Trolls, p = Playtime }]), and each
-- player gets attributes BoardRankPlaytime / BoardRankTrolls ("12", "500+"; nil = not on it).
-- StarterPlayerScripts/TrollsBoard.local.luau draws it.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local B = GameConfig.Board
local STUDIO = RunService:IsStudio()

type Board = {
	name: string, -- (the attributes' suffix)
	store: OrderedDataStore?,
	encode: (trolls: number, playtime: number) -> number?, -- nil: not on this list
	decode: (value: number) -> (number, number), -- trolls, playtime
	stored: { { id: number, value: number } }, -- the store's top, best first
	more: boolean, -- (the store holds more than was read)
	published: string,
}

local function board(name: string, store: string, encode: (number, number) -> number?, decode: (number) -> (number, number)): Board
	local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, store .. (if STUDIO then "_Studio_v1" else "_v1"))
	return {
		name = name,
		store = if ok then result else nil,
		encode = encode,
		decode = decode,
		stored = {},
		more = false,
		published = "",
	}
end

local BOARDS: { Board } = {
	board("Playtime", "PlaytimeBoard", function(trolls, playtime)
		-- (Trolls capped under 1e7, playtime under 9e8 s: the value stays a whole number)
		return if playtime > 0 then math.clamp(playtime, 0, 9e8 - 1) * 1e7 + math.clamp(trolls, 0, 1e7 - 1) else nil
	end, function(value)
		return value % 1e7, value // 1e7
	end),
	board("Trolls", "TrollsBoard", function(trolls, playtime)
		return if trolls > 0 then trolls * 1e8 + math.clamp(playtime, 0, 1e8 - 1) else nil
	end, function(value)
		return value // 1e8, value % 1e8
	end),
}

local function offline(b: Board, err: any): boolean
	if string.find(tostring(err), "Studio access to APIs is not allowed", 1, true) then
		b.store = nil -- (Server/Playtime says so once)
		return true
	end
	return false
end

-- a player's total now: Trolls (the player list's column) and all-time playtime (saved + this visit, like the list's);
-- nil until both saves have loaded
local function total(player: Player): (number?, number?)
	if B.Hidden[player.UserId] or not player:GetAttribute("TrollsLoaded") or player:GetAttribute("PlaytimeBefore") == nil then
		return nil, nil
	end
	local stats = player:FindFirstChild("leaderstats")
	local column = stats and stats:FindFirstChild(GameConfig.Trolls.Column)
	local trolls = if column and column:IsA("IntValue") then column.Value else 0
	local at = player:GetAttribute("JoinedAt")
	local visit = if typeof(at) == "number"
		then workspace:GetServerTimeNow() - at - (player:GetAttribute("PlaytimeShift") or 0)
		else 0
	return trolls, math.floor((player:GetAttribute("PlaytimeBefore") or 0) + math.max(0, visit))
end

local function value(b: Board, player: Player): number?
	local trolls, playtime = total(player)
	return if trolls and playtime then b.encode(trolls, playtime) else nil
end

local function post(player: Player)
	for _, b in BOARDS do
		local v = value(b, player)
		local store = b.store
		if store and v then
			local ok, err = pcall(store.UpdateAsync, store, "u" .. player.UserId, function(old)
				return if typeof(old) == "number" and old >= v then nil else v
			end)
			if not ok and not offline(b, err) then
				warn("[TrollsBoard] " .. b.name .. " post failed for " .. player.Name .. ": " .. tostring(err))
			end
		end
	end
end

local function read(b: Board)
	local store = b.store
	if not store then
		return
	end
	local ok, err = pcall(function()
		local list = {}
		local pages = store:GetSortedAsync(false, 100)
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
		b.stored = list
		b.more = not pages.IsFinished
	end)
	if not ok and not offline(b, err) then
		warn("[TrollsBoard] " .. b.name .. " read failed: " .. tostring(err))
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

local function update(b: Board)
	-- the store's top, with this server's players as they are right now
	local best: { [number]: number } = {}
	for _, entry in b.stored do
		best[entry.id] = entry.value
	end
	local lowest = if #b.stored > 0 then b.stored[#b.stored].value else 0
	for _, player in Players:GetPlayers() do
		local v = value(b, player)
		if v and v > (best[player.UserId] or 0) then
			best[player.UserId] = v
		end
	end
	local order = {}
	for id, v in best do
		table.insert(order, { id = id, value = v })
	end
	table.sort(order, function(x, y)
		return if x.value == y.value then x.id < y.id else x.value > y.value
	end)

	local top = {}
	for i = 1, math.min(B.Shown, #order) do
		top[i] = order[i].id
	end
	nameAll(top)
	local rows = {}
	for i, id in top do
		local trolls, playtime = b.decode(order[i].value)
		rows[i] = { u = id, n = names[id] or "Player", t = trolls, p = playtime }
	end
	local json = HttpService:JSONEncode(rows)
	if json ~= b.published then
		b.published = json
		ReplicatedStorage:SetAttribute("Board" .. b.name, json)
	end

	local attribute = "BoardRank" .. b.name
	for i, entry in order do
		local player = Players:GetPlayerByUserId(entry.id)
		if player then
			-- (below everyone read, with more in the store: somewhere past them)
			local rank = if b.more and entry.value < lowest then #b.stored .. "+" else tostring(i)
			if player:GetAttribute(attribute) ~= rank then
				player:SetAttribute(attribute, rank)
			end
		end
	end
	for _, player in Players:GetPlayers() do
		if not best[player.UserId] and player:GetAttribute(attribute) ~= nil then
			player:SetAttribute(attribute, nil)
		end
	end
end

task.spawn(function()
	local readAt = -math.huge
	while true do
		local reading = os.clock() - readAt >= B.ReadEvery
		if reading then
			readAt = os.clock()
		end
		for _, b in BOARDS do
			if reading then
				read(b)
			end
			update(b)
		end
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
