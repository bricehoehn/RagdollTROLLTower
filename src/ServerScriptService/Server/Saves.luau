--!strict
-- Saved player data beside playtime (Server/Playtime.server.luau saves Playtime in the same table: DataStore
-- PlayerData_v1, Studio PlayerData_Studio_v1, key u<UserId>; docs/DEVELOPER_NOTES.md "Saves"):
--   Escapes = escapes bought or given and not used yet (player attribute Escapes; Server/Carry spends them),
--   StarterGiven = true once the Starter Pack's escapes were handed out (once ever, whatever server you're on).
--   The daily wheel (Server/Daily.server.luau; Brice, 2026-10-14; fields added, nothing renamed):
--   Spins = wheel spins not used yet (player attribute Spins), DailyAt = server time of the last free-spin claim,
--   Streak = days in a row claimed (1-7; player attributes DailyAt / Streak), Won = { [key] = true } for forever items
--   won on the wheel (each makes player attribute Owns<key> true on join, like a pass).
--   Trolls = every death ever credited to you (Brice, 2026-10-14: "trolls are remembered between all visits"): the
--   player list's Trolls column (leaderstats.Trolls, Server/Trolls.luau adds to it) starts at the saved count.
--   Cash = $Trolls not spent yet (Brice, 2026-10-19: the currency; player attribute Cash, Server/Trolls.luau pays it,
--   Shop spends it); added like Escapes, starts at 0.
--   Receipts = { [PurchaseId] = os.time() }: the last RECEIPTS_KEPT product purchases already credited (2026-10-19:
--   a bought Escape / spins are written with their receipt before Roblox is told it's granted: Saves.creditPurchase).
--   Settings = { Music = 0..1, Sounds = bool, Aim = bool, Blur = bool (2026-10-20) }: the Settings window's choices (Brice, 2026-10-14: "add
--   function to remember music options etc"): set back on the player on join (attributes SettingMusicVolume /
--   SettingSounds / SettingAim, the ones Shared/SettingsUI reads); the client sends a change with remote
--   SaveSettings(music, sounds, aim) and it's written with the next save (the last choice wins, not added up).
-- Like playtime, a save only ADDS what changed (UpdateAsync on the stored table), so two servers can't overwrite each
-- other: the Escapes and Spins attributes and the Trolls column are watched, their change since the last save is added
-- every few seconds, on leaving and when the server closes. A daily claim and a forever win are written at once, checked inside the same
-- store call (claimDaily / markWon).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Remotes = require(script.Parent.Remotes)

local COLUMN = require(game:GetService("ReplicatedStorage").Shared.GameConfig).Trolls.Column -- (leaderstats)
local STORE = if RunService:IsStudio() then "PlayerData_Studio_v1" else "PlayerData_v1"
local SAVE_EVERY = 10 -- seconds between saves of a change
local RECEIPTS_KEPT = 50 -- product receipts remembered per player (Roblox re-sends one until it's acknowledged)

local Saves = {}

local store: DataStore? = nil
do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE)
	if ok then
		store = result
	end
end

local savedEscapes: { [Player]: number } = {} -- the Escapes the save already holds (as this server knows it)
local savedSpins: { [Player]: number } = {} -- the same for Spins
local savedTrolls: { [Player]: number } = {} -- and for the Trolls column
local savedCash: { [Player]: number } = {} -- and for $Trolls (player attribute Cash)
local newSettings: { [Player]: { Music: number, Sounds: boolean, Aim: boolean, Blur: boolean } } = {} -- changed, not saved yet
local lastSettings: { [Player]: number } = {}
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

-- the player list's Trolls column (made on join by Server/Playtime.server.luau)
local function trollsColumn(player: Player, wait: boolean?): IntValue?
	local stats = if wait then player:WaitForChild("leaderstats", 10) else player:FindFirstChild("leaderstats")
	local column = if not stats then nil elseif wait then stats:WaitForChild(COLUMN, 10) else stats:FindFirstChild(COLUMN)
	return if column and column:IsA("IntValue") then column else nil
end

local function load(player: Player)
	if not store then
		loaded[player] = true
		return
	end
	trollsColumn(player, true)
	for attempt = 1, 3 do
		local ok, data = pcall((store :: DataStore).GetAsync, store, key(player))
		if ok then
			local t = if typeof(data) == "table" then data else {}
			local saved = tonumber(t.Escapes) or 0
			if player.Parent then
				-- (any escapes or spins this visit already got stay on top of the saved ones)
				savedEscapes[player] = saved
				player:SetAttribute("Escapes", saved + (player:GetAttribute("Escapes") or 0))
				local spins = tonumber(t.Spins) or 0
				savedSpins[player] = spins
				player:SetAttribute("Spins", spins + (player:GetAttribute("Spins") or 0))
				local cash = tonumber(t.Cash) or 0
				savedCash[player] = cash
				player:SetAttribute("Cash", cash + (player:GetAttribute("Cash") or 0))
				local trolls = tonumber(t.Trolls) or 0
				savedTrolls[player] = trolls
				local column = trollsColumn(player)
				if column then
					column.Value += trolls
				end
				local s = t.Settings
				if typeof(s) == "table" and not newSettings[player] then
					if typeof(s.Music) == "number" and s.Music == s.Music then
						player:SetAttribute("SettingMusicVolume", math.clamp(s.Music, 0, 1))
					end
					if s.Sounds == false then
						player:SetAttribute("SettingSounds", false) -- (nil = on)
					end
					if s.Aim == false then
						player:SetAttribute("SettingAim", false)
					end
					if s.Blur == false then
						player:SetAttribute("SettingBlur", false)
					end
				end
				player:SetAttribute("DailyAt", tonumber(t.DailyAt) or 0)
				player:SetAttribute("Streak", tonumber(t.Streak) or 0)
				if typeof(t.Won) == "table" then
					for won, yes in t.Won do
						if typeof(won) == "string" and yes == true then
							player:SetAttribute("Owns" .. won, true)
						end
					end
				end
				player:SetAttribute("TrollsLoaded", true) -- (the column holds the saved count: Server/TrollsBoard may post it)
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

-- adds the Escapes, Spins and Trolls changes since the last save
local function save(player: Player)
	if not store or not loaded[player] then
		return
	end
	exclusive(player, function()
		local add = (player:GetAttribute("Escapes") or 0) - (savedEscapes[player] or 0)
		local addSpins = (player:GetAttribute("Spins") or 0) - (savedSpins[player] or 0)
		local column = trollsColumn(player)
		local addTrolls = if column then column.Value - (savedTrolls[player] or 0) else 0
		local addCash = (player:GetAttribute("Cash") or 0) - (savedCash[player] or 0)
		local settings = newSettings[player]
		if add == 0 and addSpins == 0 and addTrolls == 0 and addCash == 0 and not settings then
			return
		end
		local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
			local data = if typeof(old) == "table" then old else {}
			data.Escapes = math.max(0, (tonumber(data.Escapes) or 0) + add)
			data.Spins = math.max(0, (tonumber(data.Spins) or 0) + addSpins)
			data.Trolls = math.max(0, (tonumber(data.Trolls) or 0) + addTrolls)
			data.Cash = math.max(0, (tonumber(data.Cash) or 0) + addCash)
			if settings then
				data.Settings = { Music = settings.Music, Sounds = settings.Sounds, Aim = settings.Aim, Blur = settings.Blur }
			end
			return data
		end)
		if ok then
			if settings and newSettings[player] == settings then
				newSettings[player] = nil -- (saved; a newer change waits for the next save)
			end
			savedEscapes[player] = (savedEscapes[player] or 0) + add
			savedSpins[player] = (savedSpins[player] or 0) + addSpins
			savedTrolls[player] = (savedTrolls[player] or 0) + addTrolls
			savedCash[player] = (savedCash[player] or 0) + addCash
		elseif usable(err) then
			warn("[Saves] escapes / spins / trolls save failed for " .. player.Name .. ": " .. tostring(err))
		end
	end)
end

-- a bought product that adds to a saved count (Escapes or Spins): written to the save together with its receipt id
-- BEFORE the purchase is acknowledged, so a server crash can't lose it and a re-sent receipt can't give it twice.
-- "granted" (in the save now, and on the player's attribute), "already" (that receipt was credited before),
-- "later" (not loaded yet or the store failed: Roblox sends it again), "nostore" (Studio without API access: the
-- caller grants it the old way)
function Saves.creditPurchase(player: Player, purchaseId: string, field: string, count: number): string
	if not store then
		return "nostore"
	end
	if not loaded[player] then
		return "later"
	end
	local result = "later"
	exclusive(player, function()
		local dupe = false
		local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
			local data = if typeof(old) == "table" then old else {}
			local receipts = if typeof(data.Receipts) == "table" then data.Receipts else {}
			if receipts[purchaseId] then
				dupe = true
				return nil -- (no write)
			end
			dupe = false
			data[field] = math.max(0, (tonumber(data[field]) or 0) + count)
			receipts[purchaseId] = os.time()
			local ids = {}
			for id in receipts do
				table.insert(ids, id)
			end
			if #ids > RECEIPTS_KEPT then
				table.sort(ids, function(a, b)
					return (tonumber(receipts[a]) or 0) < (tonumber(receipts[b]) or 0)
				end)
				for i = 1, #ids - RECEIPTS_KEPT do
					receipts[ids[i]] = nil
				end
			end
			data.Receipts = receipts
			return data
		end)
		if not ok then
			if usable(err) then
				warn("[Saves] purchase credit failed for " .. player.Name .. ": " .. tostring(err))
			end
			return
		end
		if dupe then
			result = "already"
			return
		end
		-- the save holds it already: count it as saved, so the next save doesn't add it again
		if field == "Escapes" then
			savedEscapes[player] = (savedEscapes[player] or 0) + count
		elseif field == "Spins" then
			savedSpins[player] = (savedSpins[player] or 0) + count
		end
		player:SetAttribute(field, (player:GetAttribute(field) or 0) + count)
		result = "granted"
	end)
	return result
end

-- true once the player's save has been read (so a purchase never spends $Trolls the save may not hold yet)
function Saves.isLoaded(player: Player): boolean
	return loaded[player] == true
end

local function waitLoaded(player: Player): boolean
	while not loaded[player] and player.Parent do
		task.wait(0.2)
	end
	return player.Parent ~= nil
end

-- the next streak day after one claimed at `at` (day `streak`), claimed now: one more while it's within `grace`
-- seconds and under `days`, else day 1
function Saves.nextStreak(at: number, streak: number, now: number, grace: number, days: number): number
	if at > 0 and now - at <= grace and streak >= 1 and streak < days then
		return streak + 1
	end
	return 1
end

-- the daily free spins: once `every` seconds since the last claim, as many as the streak's day (checked and written in
-- one store call, so two servers can't both give them). Returns the spins given (0 = not ready yet).
function Saves.claimDaily(player: Player, now: number, every: number, grace: number, days: number): number
	if not waitLoaded(player) then
		return 0
	end
	local given, at, streak = 0, 0, 0
	local function decide(lastAt: number, lastStreak: number): boolean
		if lastAt > 0 and now < lastAt + every then
			return false
		end
		streak = Saves.nextStreak(lastAt, lastStreak, now, grace, days)
		given, at = streak, now
		return true
	end
	if not store then
		decide(player:GetAttribute("DailyAt") or 0, player:GetAttribute("Streak") or 0)
	else
		exclusive(player, function()
			local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
				local data = if typeof(old) == "table" then old else {}
				given = 0
				if not decide(tonumber(data.DailyAt) or 0, tonumber(data.Streak) or 0) then
					return nil -- (not yet: change nothing)
				end
				data.DailyAt = at
				data.Streak = streak
				data.Spins = (tonumber(data.Spins) or 0) + given
				return data
			end)
			if not ok then
				given = 0
				warn("[Saves] daily claim failed for " .. player.Name .. ": " .. tostring(err))
			elseif given > 0 then
				savedSpins[player] = (savedSpins[player] or 0) + given -- (already in the save)
			end
		end)
	end
	if given > 0 then
		player:SetAttribute("DailyAt", at)
		player:SetAttribute("Streak", streak)
		player:SetAttribute("Spins", (player:GetAttribute("Spins") or 0) + given)
	end
	return given
end

-- a forever item won on the wheel: saved now (Won[key] = true) and owned from now on
function Saves.markWon(player: Player, won: string)
	player:SetAttribute("Owns" .. won, true)
	if not store or not waitLoaded(player) then
		return
	end
	exclusive(player, function()
		local ok, err = pcall((store :: DataStore).UpdateAsync, store, key(player), function(old)
			local data = if typeof(old) == "table" then old else {}
			data.Won = if typeof(data.Won) == "table" then data.Won else {}
			data.Won[won] = true
			return data
		end)
		if not ok then
			warn("[Saves] wheel win save failed for " .. player.Name .. ": " .. tostring(err))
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
	-- the Settings window's choices (Shared/SettingsUI): kept until the next save writes them
	Remotes.event("SaveSettings").OnServerEvent:Connect(function(player, music, sounds, aim, blur)
		if typeof(music) ~= "number" or music ~= music or typeof(sounds) ~= "boolean" or typeof(aim) ~= "boolean" then
			return
		end
		if typeof(blur) ~= "boolean" then
			blur = true
		end
		local t = os.clock()
		if t - (lastSettings[player] or 0) < 0.25 then
			return
		end
		lastSettings[player] = t
		newSettings[player] = { Music = math.clamp(math.round(music * 20) / 20, 0, 1), Sounds = sounds, Aim = aim, Blur = blur }
	end)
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
		savedSpins[player] = nil
		savedTrolls[player] = nil
		savedCash[player] = nil
		newSettings[player] = nil
		lastSettings[player] = nil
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
