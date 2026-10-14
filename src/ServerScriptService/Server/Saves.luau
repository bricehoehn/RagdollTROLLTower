--!strict
-- Saved player data beside playtime (Server/Playtime.server.luau saves Playtime in the same table: DataStore
-- PlayerData_v1, Studio PlayerData_Studio_v1, key u<UserId>; docs/DEVELOPER_NOTES.md "Saves"):
--   Escapes = escapes bought or given and not used yet (player attribute Escapes; Server/Carry spends them),
--   StarterGiven = true once the Starter Pack's escapes were handed out (once ever, whatever server you're on).
-- Like playtime, a save only ADDS what changed (UpdateAsync on the stored table), so two servers can't overwrite each
-- other: the Escapes attribute is watched, its change since the last save is added every few seconds, on leaving and
-- when the server closes.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE = if RunService:IsStudio() then "PlayerData_Studio_v1" else "PlayerData_v1"
local SAVE_EVERY = 10 -- seconds between saves of a change

local Saves = {}

local store: DataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
	if ok then
		store = result
	end
end

local savedEscapes: { [Player]: number } = {} -- the Escapes the save already holds (as this server knows it)
local loaded: { [Player]: boolean } = {}
local busy: { [Player]: boolean } = {}
local sessionStarter: { [Player]: boolean } = {} -- (no saves here: Studio with API access off)

local function key(player: Player): string
	return "u" .. player.UserId
end

local function usable(err: any): boolean
	if string.find(tostring(err), "Studio access to APIs is not allowed", 1, true) then
		store = nil -- (Server/Playtime says so once)
		return false
	end
	return true
end

-- one store call per player at a time
local function exclusive(player: Player, fn: () -> ())
	while busy[player] do
		task.wait()
	end
	busy[player] = true
	local ok, err = pcall(fn)
	busy[player] = nil
	if not ok then
		warn("[Saves] " .. tostring(err))
	end
end

local function load(player: Player)
	if not store then
		loaded[player] = true
		return
	end
	for attempt = 1, 3 do
		local ok, data = pcall((store :: DataStore).GetAsync, store, key(player))
		if ok then
			local saved = if typeof(data) == "table" then tonumber(data.Escapes) or 0 else 0
			if player.Parent then
				-- (any escapes this visit already got stay on top of the saved ones)
				savedEscapes[player] = saved
				player:SetAttribute("Escapes", saved + (player:GetAttribute("Escapes") or 0))
				loaded[player] = true
			end
			return
		elseif not usable(data) then
			break
		end
		task.wait(attempt * 2)
	end
	loaded[player] = true -- (unreadable: changes this visit are still added to the save)
end

-- adds the Escapes change since the last save
local function save(player: Player)
	if not store or not loaded[player] then
		return
	end
	exclusive(player, function()
		local now = player:GetAttribute("Escapes") or 0
		local add = now - (savedEscapes[player] or 0)
		if add == 0 then
			return
		end
		local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
			local data = if typeof(old) == "table" then old else {}
			data.Escapes = math.max(0, (tonumber(data.Escapes) or 0) + add)
			return data
		end)
		if ok then
			savedEscapes[player] = (savedEscapes[player] or 0) + add
		elseif usable(err) then
			warn("[Saves] escapes save failed for " .. player.Name .. ": " .. tostring(err))
		end
	end)
end

-- the Starter Pack's escapes: given once ever (checked and marked in the same store call, so two servers can't both
-- give them); returns whether they were given now
function Saves.giveStarterEscapes(player: Player, count: number): boolean
	while not loaded[player] and player.Parent do
		task.wait(0.2)
	end
	if not player.Parent then
		return false
	end
	local gave = false
	if not store then
		if not sessionStarter[player] then
			sessionStarter[player] = true
			gave = true
		end
	else
		exclusive(player, function()
			local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
				local data = if typeof(old) == "table" then old else {}
				if data.StarterGiven then
					gave = false
					return nil -- (already given: change nothing)
				end
				data.StarterGiven = true
				data.Escapes = (tonumber(data.Escapes) or 0) + count
				gave = true
				return data
			end)
			if not ok then
				gave = false
				warn("[Saves] starter escapes failed for " .. player.Name .. ": " .. tostring(err))
			elseif gave then
				savedEscapes[player] = (savedEscapes[player] or 0) + count -- (already in the save)
			end
		end)
	end
	if gave then
		player:SetAttribute("Escapes", (player:GetAttribute("Escapes") or 0) + count)
	end
	return gave
end

function Saves.start()
	local function joined(player: Player)
		task.spawn(load, player)
	end
	Players.PlayerAdded:Connect(joined)
	for _, player in Players:GetPlayers() do
		joined(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		savedEscapes[player] = nil
		loaded[player] = nil
		sessionStarter[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(SAVE_EVERY)
			for _, player in Players:GetPlayers() do
				task.spawn(save, player)
			end
		end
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
end

return Saves
