-- Saved player data. One DataStore entry per player, with a session lock so two servers never overwrite each other.
-- While a player is in the game their saved values live as player attributes (Data.KEYS): the game changes the
-- attribute, Data saves it (every AUTOSAVE seconds, on leave, on shutdown). Receipts of developer products are kept
-- so a purchase is never granted twice (Store). Studio uses its own store name, so tests never touch real saves;
-- without Studio API access it plays without saving.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Data = {}

local STORE_NAME = if RunService:IsStudio() then "Studio_Players_v1" else "Players_v1"
local VERSION = 1
local AUTOSAVE = 90
local LOCK_TIMEOUT = 600 -- a lock older than this is from a crashed server

-- saved attribute -> default
Data.KEYS = {
	Throws = 0, -- players thrown, ever (shown above your head)
	Escapes = 0, -- escapes left (Starter Pack, Escape product)
	Wins = 0, -- times reached the top
	RunWins = 0, -- times finished the lava run
	BestFloorEver = 0,
	PlaytimeTotal = 0, -- seconds, all sessions
	StarterGiven = false, -- the Starter Pack's escapes were handed out
}

type Profile = { [string]: any }

local profiles: { [Player]: Profile } = {}
local loaded: { [Player]: BindableEvent } = {}
local store: DataStore? = nil

do
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		warn("[Data] no DataStore access, playing without saves: " .. tostring(result))
	end
end

local function keyFor(player: Player): string
	return "u" .. player.UserId
end

local function fresh(): Profile
	local p: Profile = { Version = VERSION, Receipts = {} }
	for key, default in Data.KEYS do
		p[key] = default
	end
	return p
end

-- fill missing keys (older saves) without dropping anything
local function migrate(p: Profile): Profile
	for key, default in Data.KEYS do
		if p[key] == nil then
			p[key] = default
		end
	end
	p.Receipts = p.Receipts or {}
	p.Version = VERSION
	return p
end

local function retry<T>(fn: () -> T, tries: number): (boolean, T | string)
	local lastErr
	for i = 1, tries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		local message = tostring(result)
		if string.find(message, "StudioAccessToApisNotAllowed") or string.find(message, "API access is not enabled") then
			-- Studio without "Enable Studio Access to API Services": play on defaults, don't keep trying
			store = nil
			warn("[Data] Studio has no API access: playing without saves (Game Settings > Security to test saves)")
			break
		end
		task.wait(1.5 * i)
	end
	return false, lastErr
end

local function load(player: Player): Profile?
	if not store then
		return fresh()
	end
	local key = keyFor(player)
	for attempt = 1, 5 do
		if not store then
			return fresh()
		end
		if not player.Parent then
			return nil -- left while we waited: take no lock
		end
		local stolen = attempt == 5
		local ok, result = retry(function()
			return (store :: DataStore):UpdateAsync(key, function(old)
				local p = if old then migrate(old) else fresh()
				local lock = p.Lock
				if lock and lock.Job ~= game.JobId and os.time() - (lock.Time or 0) < LOCK_TIMEOUT and not stolen then
					return nil -- someone else holds it: don't write, try again shortly
				end
				p.Lock = { Job = game.JobId, Time = os.time() }
				return p
			end)
		end, 3)
		if not ok then
			warn("[Data] load failed for " .. player.Name .. ": " .. tostring(result))
			return nil
		end
		if result and (result :: Profile).Lock and (result :: Profile).Lock.Job == game.JobId then
			return result :: Profile
		end
		task.wait(3)
	end
	return nil
end

local function snapshot(player: Player, p: Profile)
	for key in Data.KEYS do
		local value = player:GetAttribute(key)
		if value ~= nil then
			p[key] = value
		end
	end
end

-- write `player`'s data now; release = drop the session lock (they're leaving)
function Data.save(player: Player, release: boolean?): boolean
	local p = profiles[player]
	if not p or not store or p.NoSave then
		return false
	end
	snapshot(player, p)
	local ok, err = retry(function()
		return (store :: DataStore):UpdateAsync(keyFor(player), function(old)
			if old and old.Lock and old.Lock.Job ~= game.JobId then
				return nil -- another server took over: never overwrite its newer data
			end
			local out = table.clone(p)
			out.NoSave = nil
			out.Lock = if release then nil else { Job = game.JobId, Time = os.time() }
			return out
		end)
	end, 3)
	if not ok then
		warn("[Data] save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok
end

-- the profile table (nil until loaded); Store uses Receipts
function Data.get(player: Player): Profile?
	return profiles[player]
end

-- wait until `player`'s data is loaded (or they left); true if loaded
function Data.ready(player: Player): boolean
	if profiles[player] then
		return true
	end
	local event = loaded[player]
	if not event then
		return false
	end
	event.Event:Wait()
	return profiles[player] ~= nil
end

local function onPlayer(player: Player)
	local event = Instance.new("BindableEvent")
	loaded[player] = event
	local p = load(player)
	if not player.Parent then
		if p and p.Lock and p.Lock.Job == game.JobId then
			-- they left while it loaded: give the lock back right away
			profiles[player] = p
			Data.save(player, true)
			profiles[player] = nil
		end
		return
	end
	if not p then
		p = fresh()
		p.NoSave = true -- couldn't load: play on defaults, never overwrite the real save
		warn("[Data] " .. player.Name .. " plays without saving this session")
	end
	profiles[player] = p
	for key in Data.KEYS do
		player:SetAttribute(key, p[key])
	end
	player:SetAttribute("DataLoaded", true)
	event:Fire()
end

function Data.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		Data.save(player, true)
		profiles[player] = nil
		local event = loaded[player]
		loaded[player] = nil
		if event then
			event:Fire()
			event:Destroy()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in profiles do
				task.spawn(Data.save, player)
			end
		end
	end)
	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				Data.save(player, true)
				pending -= 1
			end)
		end
		local started = os.clock()
		while pending > 0 and os.clock() - started < 25 do
			task.wait(0.2)
		end
	end)
end

return Data
