-- Sound effects from what this game already sees (Shared/Sounds has the sounds; Brice, 2026-10-14):
--   the nuke landing (Fx "Boom"): the big boom, everywhere; the fly swatter's hit (Fx "Hit" with "SWAT!"): a whip crack
--   on the one hit; a limp body slamming into something (any player's, yours too): a heavy body fall, always at full
--   volume (Brice, 2026-10-14: softer hits played quieter, he didn't want that). A slam, in one frame: falling faster
--   than LAND_FROM and LAND_LOST of that fall stopped (hitting the ground, even at a slant), or faster than LAND_FROM
--   overall and more than half of it and LAND_LOST gone (hitting a wall).
-- The grapple's sounds play with its hook (Items.local).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

Sounds.preload() -- (a clip played from partway in must be loaded first, or it starts at its beginning)

local LAND_FROM = 28 -- studs/s: slower than this before the hit, no sound (a limp body sliding or rolling)
local LAND_LOST = 24 -- studs/s it must lose in one frame
local LAND_GAP = 0.35 -- seconds between two slams of the same body (bounces)

local function bodyOf(character: Model): BasePart?
	return (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

fxRemote.OnClientEvent:Connect(function(kind: string, character: Instance?, text: any)
	if kind == "Boom" then
		Sounds.play("Boom")
	elseif kind == "Hit" and text == "SWAT!" and typeof(character) == "Instance" and character:IsA("Model") then
		Sounds.play("Swat", bodyOf(character))
	end
end)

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
end)
