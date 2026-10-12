-- Free rewards and carry poses (server side):
--   * playtime rewards (MapConfig.PlaytimeRewards): items unlock after minutes played in this server (lost on leave);
--     the SkipPlaytime product or a rewarded ad unlocks the next one now
--   * timed carry poses (CarryPoses.Unlock Kind Playtime): the same, skipped with SkipAnimation / an ad
--   * the like & join group reward (Balloons) on the pedestal tagged GroupReward
--   * equipping a carry pose you own (remote EquipPose)
-- Player attributes: PlaytimeGot<i> (reward i unlocked), PlaytimeBonus / PoseBonus (seconds skipped), OwnsPose<Name>,
-- EquippedPose.
local AdService = game:GetService("AdService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CarryPoses = require(ReplicatedStorage.Shared.CarryPoses)
local StoreConfig = require(ReplicatedStorage.Shared.Store)
local MapConfig = require(script.Parent.Map.MapConfig)
local Remotes = require(script.Parent.Remotes)
local Items = require(script.Parent.Items)
local Playtime = require(script.Parent.Playtime)
local Store = require(script.Parent.Store)

local Rewards = {}

local REWARDS = MapConfig.PlaytimeRewards

local function played(player: Player, bonus: string): number
	return Playtime.session(player) + (player:GetAttribute(bonus) or 0)
end

-- timed poses in unlock order
local TIMED = {}
for _, name in CarryPoses.Order do
	local unlock = CarryPoses.Unlock[name]
	if unlock and unlock.Kind == "Playtime" then
		table.insert(TIMED, { name = name, seconds = unlock.Minutes * 60 })
	end
end

local function nextReward(player: Player): (number?, number?)
	for i, reward in REWARDS do
		if not player:GetAttribute("PlaytimeGot" .. i) then
			return i, reward.Minutes * 60
		end
	end
	return nil, nil
end

local function nextPose(player: Player): (string?, number?)
	for _, timed in TIMED do
		if not player:GetAttribute("OwnsPose" .. timed.name) then
			return timed.name, timed.seconds
		end
	end
	return nil, nil
end

-- make the next playtime reward (what = "Playtime") or timed pose ("Pose") due right now
local function skip(player: Player, what: string)
	local bonus = if what == "Pose" then "PoseBonus" else "PlaytimeBonus"
	local due = if what == "Pose" then select(2, nextPose(player)) else select(2, nextReward(player))
	if due then
		local missing = due - played(player, bonus)
		if missing > 0 then
			player:SetAttribute(bonus, (player:GetAttribute(bonus) or 0) + missing + 0.5)
		end
	end
end

local function tick(player: Player)
	local rewardTime = played(player, "PlaytimeBonus")
	for i, reward in REWARDS do
		if not player:GetAttribute("PlaytimeGot" .. i) and rewardTime >= reward.Minutes * 60 then
			player:SetAttribute("PlaytimeGot" .. i, true)
			Items.give(player, reward.Name, "Playtime")
			Remotes.notify(player, "Playtime reward unlocked: " .. reward.Name .. "!")
		end
	end
	local poseTime = played(player, "PoseBonus")
	for _, timed in TIMED do
		if not player:GetAttribute("OwnsPose" .. timed.name) and poseTime >= timed.seconds then
			player:SetAttribute("OwnsPose" .. timed.name, true)
			Remotes.notify(player, "New carry animation unlocked: " .. timed.name .. "!")
		end
	end
end

function Rewards.ownsPose(player: Player, name: string): boolean
	local unlock = CarryPoses.Unlock[name]
	if not unlock then
		return false
	end
	return unlock.Kind == "Free" or player:GetAttribute("OwnsPose" .. name) == true
end

local function claimGroup(player: Player)
	if Items.has(player, "Balloons") then
		Remotes.notify(player, "You already have the Balloons!")
		return
	end
	local groupId = StoreConfig.GroupId
	if groupId ~= 0 then
		local ok, inGroup = pcall(player.IsInGroup, player, groupId)
		if not ok or not inGroup then
			Remotes.notify(player, "Join our group first, then come back for your Balloons!")
			return
		end
	end
	Items.give(player, "Balloons", "Group")
	Remotes.notify(player, "Thanks for the support! Balloons unlocked: hold them for floaty jumps!")
end

function Rewards.Start()
	Store.onProduct("SkipPlaytime", function(player)
		skip(player, "Playtime")
		tick(player)
	end)
	Store.onProduct("SkipAnimation", function(player)
		skip(player, "Pose")
		tick(player)
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				tick(player)
			end
		end
	end)

	Remotes.event("EquipPose").OnServerEvent:Connect(function(player, name)
		if typeof(name) == "string" and Rewards.ownsPose(player, name) then
			player:SetAttribute("EquippedPose", name)
		end
	end)

	-- rewarded video ads: the reward is the skip product itself (Store's receipt handler grants it)
	local lastAd: { [Player]: number } = {}
	local function watchAd(player: Player, what: any)
		if what ~= "Playtime" and what ~= "Pose" then
			return
		end
		local t = os.clock()
		if t - (lastAd[player] or 0) < 5 then
			return
		end
		lastAd[player] = t
		local product = StoreConfig.Products[if what == "Pose" then "SkipAnimation" else "SkipPlaytime"]
		if product.Id == 0 then
			if RunService:IsStudio() then
				Remotes.notify(player, "(Studio test) Ad watched")
				skip(player, what)
				tick(player)
			end
			return
		end
		local ok, err = pcall(function()
			local reward = AdService:CreateAdRewardFromDevProductId(product.Id)
			AdService:ShowRewardedVideoAdAsync(player, reward)
		end)
		if not ok then
			warn("[Rewards] ad failed: " .. tostring(err))
			Remotes.notify(player, "No ad available right now, try again later!")
		end
	end
	Remotes.event("WatchAd").OnServerEvent:Connect(watchAd)
	Players.PlayerRemoving:Connect(function(player)
		lastAd[player] = nil
	end)

	-- the playtime board's prompts (gamepad and keyboard; the board's buttons do the same with the mouse / touch)
	local map = workspace:FindFirstChild("Map")
	for _, d in (if map then map:GetDescendants() else {}) do
		if d:IsA("ProximityPrompt") and d.Name == "SkipPrompt" then
			d.Triggered:Connect(function(player)
				if nextReward(player) then
					Store.buy(player, "Product", "SkipPlaytime")
				end
			end)
		elseif d:IsA("ProximityPrompt") and d.Name == "AdPrompt" then
			d.Triggered:Connect(function(player)
				if nextReward(player) then
					watchAd(player, "Playtime")
				end
			end)
		end
	end

	local function hookGroup(model: Instance)
		local prompt = model:FindFirstChild("ClaimPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(claimGroup)
		end
	end
	for _, model in CollectionService:GetTagged("GroupReward") do
		hookGroup(model)
	end
	CollectionService:GetInstanceAddedSignal("GroupReward"):Connect(hookGroup)
end

return Rewards
