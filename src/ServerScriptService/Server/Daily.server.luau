-- The Daily Rewards wheel (Brice, 2026-10-14; GameConfig.Daily, the work order docs/DAILY_WHEEL_PROMPT.md). The
-- server owns every number: the HUD's Daily window (Shared/DailyUI.luau) only asks through remote Daily:
--   "Claim": the free spins, once Daily.Every (24 h) after your last claim, as many as your streak's day (1-7;
--     Saves.claimDaily checks and writes it in one store call). Answer: ("Claimed", spins given) or a toast.
--   "Spin": costs one of your Spins (player attribute, saved). The server rolls the prize first (Daily.Prizes'
--     Chance, Random), tells you ("Result", slice number) so your wheel turns to it for Daily.SpinTime, then gives it:
--     Forever = owned for good (Saves.markWon; already owned: Daily.Duplicate spins instead), Life = in your hand
--     until you die (ItemTake free), Grant = as if bought (ItemGranted, Count times: escapes, a playtime room, the
--     nuke), Spin = more spins. A prize at Daily.Rare % or less is told to everyone.
-- Spins also come from the Spins1 / Spins5 products (Shop's grant fires ItemGranted). Studio only: workspace attribute
-- DevDailyReady = true lets you claim again now (the 24 h is skipped once).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local ShopItems = require(ReplicatedStorage.Shared.ShopItems)
local Remotes = require(script.Parent.Remotes)
local Saves = require(script.Parent.Saves)

local D = GameConfig.Daily
local remote = Remotes.event("Daily")
local rng = Random.new()
local isStudio = RunService:IsStudio()
local spinning: { [Player]: boolean } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function pick(): number
	local total = 0
	for _, prize in D.Prizes do
		total += prize.Chance
	end
	local roll = rng:NextNumber(0, total)
	for i, prize in D.Prizes do
		roll -= prize.Chance
		if roll <= 0 then
			return i
		end
	end
	return #D.Prizes
end

local function addSpins(player: Player, count: number)
	player:SetAttribute("Spins", (player:GetAttribute("Spins") or 0) + count)
end

-- gives the prize; returns a line to tell the player once the wheel has stopped (or nil)
local function give(player: Player, prize: any): string?
	if prize.Kind == "Forever" then
		if player:GetAttribute("Owns" .. prize.Item) then
			addSpins(player, D.Duplicate)
			return "You already own it: +" .. D.Duplicate .. " spins!"
		else
			Saves.markWon(player, prize.Item)
		end
	elseif prize.Kind == "Life" then
		if prize.Item == "MagicCarpetTop" then
			player:SetAttribute("OwnsMagicCarpetTop", true) -- (the top room's free carpet: Carpet.server gives it)
		end
		local take = ServerStorage:FindFirstChild("ItemTake") :: BindableEvent?
		if take then
			take:Fire(player, prize.Item, true)
		end
	elseif prize.Kind == "Grant" then
		local granted = ServerStorage:FindFirstChild("ItemGranted") :: BindableEvent?
		if granted then
			for _ = 1, prize.Count or 1 do
				granted:Fire(player, prize.Item, ShopItems[prize.Item])
			end
		end
	elseif prize.Kind == "Spin" then
		addSpins(player, prize.Count or 1)
	end
	return nil
end

-- a rare prize is told to the whole server
local function announce(player: Player, prize: any)
	if prize.Chance <= D.Rare then
		local text = player.DisplayName .. " won " .. prize.Name .. (if prize.Sub then " " .. prize.Sub else "") .. " from the daily wheel!"
		for _, other in Players:GetPlayers() do
			Remotes.notify(other, text)
		end
	end
end

-- (code review 2026-10-18: Claim had no throttle, so spamming it queued a store call each time: one per player
-- every CLAIM_GAP seconds, and none while the attribute DailyAt says it isn't ready yet)
local CLAIM_GAP = 2
local lastClaim: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(player)
	lastClaim[player] = nil
end)

remote.OnServerEvent:Connect(function(player, action)
	if action == "Claim" then
		local clock = os.clock()
		if clock - (lastClaim[player] or 0) < CLAIM_GAP then
			return
		end
		lastClaim[player] = clock
		local t = now()
		local every = D.Every
		if isStudio and workspace:GetAttribute("DevDailyReady") == true then
			workspace:SetAttribute("DevDailyReady", nil)
			every = 0
		end
		local at = player:GetAttribute("DailyAt")
		if typeof(at) == "number" and at > 0 and t - at < every then
			Remotes.notify(player, "Your free spins aren't ready yet", "error")
			return
		end
		local given = Saves.claimDaily(player, t, every, D.Grace, D.Days)
		if given > 0 then
			remote:FireClient(player, "Claimed", given)
		else
			Remotes.notify(player, "Your free spins aren't ready yet", "error")
		end
	elseif action == "Spin" then
		if spinning[player] or (player:GetAttribute("Spins") or 0) < 1 then
			return
		end
		spinning[player] = true
		addSpins(player, -1)
		local index = pick()
		local prize = D.Prizes[index]
		remote:FireClient(player, "Result", index)
		-- (a forever item or spins: given now, so leaving mid-spin can't lose them; the rest once the wheel stops)
		local early = prize.Kind == "Forever" or prize.Kind == "Spin"
		local line = if early then give(player, prize) else nil
		task.delay(D.SpinTime + 0.2, function()
			spinning[player] = nil
			if player.Parent then
				if not early then
					line = give(player, prize)
				end
				if line then
					Remotes.notify(player, line, "success")
				end
				announce(player, prize)
			end
		end)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	spinning[player] = nil
end)

-- bought spins
task.spawn(function()
	local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
	granted.Event:Connect(function(player: Player, key: string, _item, credited: boolean?)
		local item = ShopItems[key]
		if item and item.Spins and not credited then -- (bought ones are already added and saved: Saves.creditPurchase)
			addSpins(player, item.Spins)
		end
	end)
end)
