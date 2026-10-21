-- Obby pieces that react (server): glowing white strips (tag Kill) hurt whoever touches them, Obby.StripDamage of
-- their full health (Brice, 2026-10-13: a third, not all of it; three touches kill), at most once per
-- Obby.StripEvery seconds per body (character attribute StripHitAt, os.clock; a spawn bubble blocks it); white
-- stairs (tag Vanish) disappear completely a moment after someone steps on them (invisible, can't be stood on) and
-- come back a few seconds later. The pieces are built into the place (tools/studio/build_tower_obby.luau).
-- The lava sea under the whole map (tag Lava, Brice, 2026-10-14: "do lava"; tools/studio/build_lava.luau): touching it
-- launches you up limp and on fire, then you die and respawn in the lobby (Ragdolls.burn).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Ragdolls = require(script.Parent.Ragdolls)

local O = GameConfig.Obby

local VANISH_DELAY = 0.35 -- after the first touch
local FADE = 0.2
local GONE = 3 -- seconds fully gone

local function humanoidOf(hit: BasePart): Humanoid?
	local model = hit:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function addKill(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	part.Touched:Connect(function(hit)
		local hum = humanoidOf(hit)
		local character = hum and hum.Parent
		if not hum or hum.Health <= 0 or not character or not Players:GetPlayerFromCharacter(character) then
			return
		end
		local now = os.clock()
		if now - (character:GetAttribute("StripHitAt") or -math.huge) < O.StripEvery then
			return
		end
		character:SetAttribute("StripHitAt", now)
		hum:TakeDamage(hum.MaxHealth * O.StripDamage) -- (a spawn bubble takes none)
	end)
end

local function addVanish(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local busy = false
	local shown = part.Transparency
	part.Touched:Connect(function(hit)
		if busy then
			return
		end
		local hum = humanoidOf(hit)
		if not hum or not Players:GetPlayerFromCharacter(hum.Parent) then
			return
		end
		busy = true
		task.wait(VANISH_DELAY)
		TweenService:Create(part, TweenInfo.new(FADE), { Transparency = 1 }):Play()
		task.wait(FADE)
		part.CanCollide = false
		task.wait(GONE)
		part.CanCollide = true
		TweenService:Create(part, TweenInfo.new(0.3), { Transparency = shown }):Play()
		task.wait(0.3)
		busy = false
	end)
end

local function addLava(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	part.Touched:Connect(function(hit)
		local hum = humanoidOf(hit)
		local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
		if player and hum.Health > 0 then
			Ragdolls.burn(player)
		elseif hum and hum.Health > 0 and RunService:IsStudio() and hum.Parent.Parent == workspace:FindFirstChild("DevDummies") then
			Ragdolls.burnDummy(hum.Parent :: Model) -- (Studio's test noob: Server/DevTools)
		end
	end)
end

for tag, fn in { Kill = addKill, Vanish = addVanish, Lava = addLava } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, part in CollectionService:GetTagged(tag) do
		fn(part)
	end
end
