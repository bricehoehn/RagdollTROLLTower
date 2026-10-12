-- Throwing a carried player: a tumbling, bouncy, flailing ragdoll with a rainbow trail. While it flies it knocks
-- over anyone it hits, and hard hits BONK (stars around the head, drawn by the clients). Every throw adds one to
-- the thrower's throw count (player attribute Throws, shown above their head).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)

local T = GameConfig.Throw
local G = GameConfig.Grab

local Throw = {}

local fx = Remotes.event("Fx")
local rng = Random.new()

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 220, 80)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 235, 120)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(90, 170, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 255)),
})

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

local function bodyParts(character: Model): { BasePart }
	local list = {}
	for _, child in character:GetChildren() do
		if child:IsA("BasePart") then
			table.insert(list, child)
		end
	end
	return list
end

local function trailOn(torso: BasePart): { Instance }
	local top = Instance.new("Attachment")
	top.Name = "ThrowTrailTop"
	top.Position = Vector3.new(0, 0.8, 0)
	top.Parent = torso
	local bottom = Instance.new("Attachment")
	bottom.Name = "ThrowTrailBottom"
	bottom.Position = Vector3.new(0, -0.8, 0)
	bottom.Parent = torso
	local trail = Instance.new("Trail")
	trail.Name = "ThrowTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Color = RAINBOW
	trail.Lifetime = 0.45
	trail.LightEmission = 0.4
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.FaceCamera = true
	trail.Parent = torso
	return { top, bottom, trail }
end

-- knock over every other character this flying body passes close to
local function knockNear(target: Model, thrower: Model?, velocity: Vector3, sinceThrow: number)
	local torso = torsoOf(target)
	if not torso then
		return
	end
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other ~= target and other:IsA("Model") and not Ragdoll.isRagdolled(other) and not other:GetAttribute("Carried") then
			if other == thrower and sinceThrow < 0.6 then
				continue
			end
			if (other:GetAttribute("ProtectedUntil") or 0) > workspace:GetServerTimeNow() then
				continue
			end
			local root = other:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = other:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and (root.Position - torso.Position).Magnitude < T.KnockRadius then
				local push = Vector3.new(velocity.X, 0, velocity.Z)
				push = if push.Magnitude > 1 then push.Unit else Vector3.zero
				Ragdoll.start(other, { Settle = true, MinTime = 1, MaxTime = 5 })
				Ragdoll.fling(other, push * T.KnockFling + Vector3.new(0, 28, 0), rng:NextUnitVector() * 6)
				fx:FireAllClients("Knock", other)
			end
		end
	end
end

-- launch `target` (already let go of) from `thrower` toward `aim` (a unit vector, or the thrower's facing)
function Throw.launch(target: Model, thrower: Model?, aim: Vector3?)
	local torso = torsoOf(target)
	local throwerRoot = thrower and thrower:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not torso then
		return
	end
	local dir = aim or (throwerRoot and throwerRoot.CFrame.LookVector) or Vector3.zAxis
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.zAxis
	local lift = math.clamp(dir.Y, -0.2, 0.8)
	local super = rng:NextNumber() < T.SuperChance
	local scale = if super then T.SuperScale else 1
	local velocity = (flat * T.Speed + Vector3.new(0, T.Up + lift * 35, 0)) * scale
	if throwerRoot then
		velocity += throwerRoot.AssemblyLinearVelocity * 0.5
	end

	Ragdoll.start(target, { Settle = true, MinTime = T.MinTime, MaxTime = T.MaxTime, Floppiness = 0.85 })
	local spin = rng:NextUnitVector() * T.Spin
	Ragdoll.fling(target, velocity, spin)
	task.spawn(function()
		-- the carry weld just went away: the body is the server's again only from the next frame
		RunService.Heartbeat:Wait()
		if Ragdoll.isRagdolled(target) then
			Ragdoll.claim(target)
			Ragdoll.fling(target, velocity, spin)
		end
	end)
	target:SetAttribute("Thrown", true)

	-- bouncy until they get up
	local physical: { [BasePart]: PhysicalProperties? } = {}
	for _, part in bodyParts(target) do
		physical[part] = part.CustomPhysicalProperties
		local current = part.CurrentPhysicalProperties
		part.CustomPhysicalProperties = PhysicalProperties.new(current.Density, 0.3, T.Bounce, 1, 60)
	end
	local trail = trailOn(torso)

	local player = thrower and Players:GetPlayerFromCharacter(thrower)
	if player then
		player:SetAttribute("Throws", (player:GetAttribute("Throws") or 0) + 1)
	end
	fx:FireAllClients(if super then "SuperThrow" else "Throw", target)

	local started = os.clock()
	local lastSpeed = velocity.Magnitude
	local bonks = 0
	local lastBonk = 0
	local beat
	local changed
	local function finish()
		beat:Disconnect()
		changed:Disconnect()
		for part, props in physical do
			if part.Parent then
				part.CustomPhysicalProperties = props
			end
		end
		for _, inst in trail do
			inst:Destroy()
		end
		if target.Parent then
			target:SetAttribute("Thrown", nil)
			target:SetAttribute("ImmuneUntil", workspace:GetServerTimeNow() + G.Immunity)
		end
	end
	beat = RunService.Heartbeat:Connect(function()
		if not torso.Parent then
			finish()
			return
		end
		local v = torso.AssemblyLinearVelocity
		local speed = v.Magnitude
		local now = os.clock()
		if lastSpeed - speed > T.BonkDrop and bonks < 3 and now - lastBonk > 0.6 then
			bonks += 1
			lastBonk = now
			fx:FireAllClients("Bonk", target)
		end
		lastSpeed = speed
		if speed > T.KnockSpeed then
			knockNear(target, thrower, v, now - started)
		end
	end)
	changed = Ragdoll.Changed:Connect(function(character, on)
		if character == target and not on then
			finish()
		end
	end)
	target.AncestryChanged:Once(function()
		if beat.Connected then
			finish()
		end
	end)
end

return Throw
