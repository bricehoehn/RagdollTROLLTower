-- Sound effects from what this game already sees (Shared/Sounds has the sounds; Brice, 2026-10-14):
--   the nuke announced and falling (Fx "Nuke"): a quiet siren and the falling rumble, everywhere; landing (Fx
--   "Boom"): the big boom, everywhere; the fly swatter's hit (Fx "Hit" with "SWAT!"): a whip crack; the frying pan's
--   (Fx "Hit" with "BONK!"): Pan1 or Pan2 at random each hit (Brice, 2026-10-15: "randomly, not back and forth");
--   both via Sounds.hit, skipped for a hit your own game already played (Items.local, attribute HitHeardAt)
--   on the one hit; a limp body slamming into something (any player's, yours too): a heavy body fall, always at full
--   volume (Brice, 2026-10-14: softer hits played quieter, he didn't want that). A slam, in one frame: falling faster
--   than LAND_FROM and LAND_LOST of that fall stopped (hitting the ground, even at a slant), or faster than LAND_FROM
--   overall and more than half of it and LAND_LOST gone (hitting a wall).
-- Round 2 (Brice's picks): Fx "Throw" / "SuperThrow" -> Throw on the one thrown; "Grab" -> Grab on the one grabbed;
-- "Escape" -> Escape; "Hit" with "ROCKET!" (admin) -> Rocket; "AdminSpin" (character, seconds) -> Spin, looped that
-- long; "AdminJail" -> Jail; "TrollPress" (the pad's cap) -> TrollPress; "Bought" (only the buyer gets it: Shop) -> Bought, everywhere.
-- The grapple's sounds play with its hook (Items.local). A swing of the fly swatter or the frying pan (character
-- attributes SwingAt / SwingKind, everyone's): a quiet whoosh, hit or miss, loudest on the fast part (SWING_PEAK).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

Sounds.preload() -- (a clip played from partway in must be loaded first, or it starts at its beginning)

local LAND_FROM = 28 -- studs/s: slower than this before the hit, no sound (a limp body sliding or rolling)
local LAND_LOST = 24 -- studs/s it must lose in one frame
local LAND_GAP = 0.35 -- seconds between two slams of the same body (bounces)

local function bodyOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

fxRemote.OnClientEvent:Connect(function(kind: string, thing: Instance?, extra: any, landAt: any)
	if kind == "Boom" then
		Sounds.play("Boom")
		task.delay(0.7, function()
			Sounds.play("Boom", nil, 0.6) -- (a second, softer rumble rolling after it)
		end)
		return
	elseif kind == "Nuke" then
		-- the siren through the 3-2-1 warning and the fall, the falling rumble once it drops (GameConfig.Nuke)
		local N = GameConfig.Nuke
		local left = if typeof(landAt) == "number" then landAt - workspace:GetServerTimeNow() else N.Warn + N.Fall
		Sounds.play("NukeSiren", nil, 1, math.max(0.5, left))
		task.delay(math.max(0, left - N.Fall), function()
			Sounds.play("NukeFall")
		end)
		return
	elseif kind == "NukeReward" then
		Sounds.play("Bought") -- (only the buyer gets it)
		return
	elseif kind == "Bought" then
		Sounds.play("Bought")
		return
	end
	if typeof(thing) ~= "Instance" then
		return
	end
	if kind == "TrollPress" then
		Sounds.play("TrollPress", thing)
		return
	end
	if not thing:IsA("Model") then
		return
	end
	local body = bodyOf(thing)
	if kind == "Hit" and (extra == "SWAT!" or extra == "BONK!") then
		if os.clock() - (thing:GetAttribute("HitHeardAt") or 0) > 1 then
			Sounds.hit(extra, body) -- (your own hit: your game played it already, Items.local)
		end
	elseif kind == "Hit" and extra == "ROCKET!" then
		Sounds.play("Rocket", body)
	elseif kind == "Throw" or kind == "SuperThrow" then
		Sounds.play("Throw", body)
	elseif kind == "Grab" then
		Sounds.play("Grab", body)
	elseif kind == "Escape" then
		Sounds.play("Escape", body)
	elseif kind == "AdminJail" then
		Sounds.play("Jail", body)
	elseif kind == "AdminSpin" and typeof(extra) == "number" then
		Sounds.play("Spin", body, 1, extra)
	end
end)

-- a swing's whoosh (Brice, 2026-10-15), timed so it's loudest on the fast part of the swing: the swatter's sweep
-- across (Troll.local SWAT_KEYS: 0.15-0.30 s), the pan's slam down (0.30-0.40 s, before the clank)
local SWING_PEAK = { Swat = 0.23, Slam = 0.35 }
local swingHeard: { [Model]: number } = {}
local function onSwing(character: Model)
	local at = character:GetAttribute("SwingAt")
	local peak = SWING_PEAK[character:GetAttribute("SwingKind") :: any]
	if typeof(at) ~= "number" or not peak or math.abs(at - (swingHeard[character] or -1)) < 0.25 then
		return -- (your own swing: your game set SwingAt, then the server's copy of it arrives)
	end
	swingHeard[character] = at
	local wait = at + peak - Sounds.WHOOSH_PEAK - workspace:GetServerTimeNow()
	if wait < -0.15 then
		return -- (heard about it too late)
	end
	task.delay(math.max(0, wait), function()
		local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
		if character.Parent and hand then
			Sounds.whoosh(hand)
		end
	end)
end
local function watchSwings(character: Instance)
	if character:IsA("Model") then
		character:GetAttributeChangedSignal("SwingAt"):Connect(function()
			onSwing(character)
		end)
	end
end
for _, character in CollectionService:GetTagged("TrollCharacter") do
	watchSwings(character)
end
CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(watchSwings)

-- limp bodies landing
local last: { [Model]: { speed: Vector3, at: number } } = {}
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if not character:IsA("Model") or not Ragdoll.isRagdolled(character) then
			last[character] = nil
			continue
		end
		local body = bodyOf(character)
		if not body then
			continue
		end
		local speed = body.AssemblyLinearVelocity
		local was = last[character]
		if not was then
			last[character] = { speed = speed, at = 0 }
			continue
		end
		local before = was.speed.Magnitude
		local lost = before - speed.Magnitude
		local floor = was.speed.Y < -LAND_FROM and speed.Y - was.speed.Y > LAND_LOST
		local wall = before > LAND_FROM and lost > LAND_LOST and speed.Magnitude < before * 0.5
		if (floor or wall) and t - was.at > LAND_GAP then
			was.at = t
			Sounds.play("Land", body)
		end
		was.speed = speed
	end
end)
CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	last[character :: Model] = nil
	swingHeard[character :: Model] = nil
end)
