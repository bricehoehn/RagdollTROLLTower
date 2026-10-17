-- Throwing a carried player: a tumbling, bouncy, flailing ragdoll (no trail: Brice). While it flies it knocks
-- over anyone it hits, and hard hits BONK (stars around the head, drawn by the clients). Every throw adds one to
-- the thrower's throw count (player attribute Throws; heads show Trolls now: Server/Trolls.luau).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local ThrowPath = require(ReplicatedStorage.Shared.ThrowPath)
local Playtime = require(ReplicatedStorage.Shared.Playtime)
local Remotes = require(script.Parent.Remotes)
local Trolls = require(script.Parent.Trolls)

local T = GameConfig.Throw

local Throw = {}

local fx = Remotes.event("Fx")
local rng = Random.new()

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

-- knock over every other character this flying body passes close to (the thrower only after a moment, or never when
-- `spare`)
local function knockNear(target: Model, thrower: Model?, velocity: Vector3, sinceThrow: number, spare: boolean)
	local torso = torsoOf(target)
	if not torso then
		return
	end
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other ~= target and other:IsA("Model") and not Ragdoll.isRagdolled(other) and not other:GetAttribute("Carried") then
			if other == thrower and (spare or sinceThrow < 0.6) then
				continue
			end
			if (other:GetAttribute("ProtectedUntil") or 0) > workspace:GetServerTimeNow() or other:FindFirstChildOfClass("ForceField") then
				continue -- (the spawn bubble)
			end
			local root = other:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = other:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and (root.Position - torso.Position).Magnitude < T.KnockRadius then
				local push = Vector3.new(velocity.X, 0, velocity.Z)
				push = if push.Magnitude > 1 then push.Unit else Vector3.zero
				Trolls.blame(other, thrower) -- (a death from this counts for whoever threw the body)
				Ragdoll.start(other, { Settle = true, MinTime = GameConfig.Falls.MinTime, MaxTime = 5 })
				Ragdoll.fling(other, push * T.KnockFling + Vector3.new(0, 28, 0), rng:NextUnitVector() * 6)
				fx:FireAllClients("Knock", other)
			end
		end
	end
end

-- a flying body goes through the walls its player can walk through, and only those (Brice, 2026-10-16: "throw people
-- thru walls that theyre able to walk thru but not thru ones they cant"): the group room's wall (tag GroupWall) if
-- they're in the group (player attribute InGroup), each playtime hall wall (tag PlaytimeWall, attribute Step) they've
-- opened (Shared/Playtime.isOpen). Those walls stay solid on the server (each client opens them for its own
-- character only: Group.local / Playtime.local), and the server simulates a thrown body. NoCollisionConstraints
-- between the body and those walls, while it flies (finish takes them away); nil when there's none.
local function passWalls(target: Model): Folder?
	local player = Players:GetPlayerFromCharacter(target)
	if not player then
		return nil
	end
	local walls: { BasePart } = {}
	if player:GetAttribute("InGroup") == true then
		for _, wall in CollectionService:GetTagged("GroupWall") do
			if wall:IsA("BasePart") then
				table.insert(walls, wall)
			end
		end
	end
	for _, wall in CollectionService:GetTagged("PlaytimeWall") do
		local step = wall:GetAttribute("Step")
		if wall:IsA("BasePart") and typeof(step) == "number" and Playtime.isOpen(player, step) then
			table.insert(walls, wall)
		end
	end
	if #walls == 0 then
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = "PassWalls"
	for _, part in bodyParts(target) do
		for _, wall in walls do
			local constraint = Instance.new("NoCollisionConstraint")
			constraint.Part0 = part
			constraint.Part1 = wall
			constraint.Parent = folder
		end
	end
	folder.Parent = target
	return folder
end

-- send `target` flying as a funny ragdoll (throws, slaps, the hammer, products): tumbling, flailing, bouncy, BONK
-- on hard hits, knocking over whoever it hits. `by` (the thrower / hitter) can't be knocked over
-- in the first moment. opts: Fx (pop-up kind for the clients, default "Throw"), Text (pop-up text), Fire (burn for a
-- bit), Spin (rad/s, default T.Spin), SpareBy (it never knocks `by` over: the grapple pulls bodies to their hitter).
-- Already flying: just pushed again.
function Throw.fly(target: Model, velocity: Vector3, by: Model?, opts: { [string]: any }?)
	local o = opts or {}
	local torso = torsoOf(target)
	if not torso then
		return
	end
	local spin = rng:NextUnitVector() * (o.Spin or T.Spin)
	local already = target:GetAttribute("Thrown") == true
	Trolls.blame(target, by) -- (if this kills them, it's a Troll for `by`)
	Ragdoll.start(target, { Settle = true, MinTime = T.MinTime, MaxTime = T.MaxTime, Floppiness = T.Floppiness })
	Ragdoll.fling(target, velocity, spin)
	task.spawn(function()
		-- a weld may just have gone away: the body is the server's again only from the next frame
		RunService.Heartbeat:Wait()
		if Ragdoll.isRagdolled(target) then
			Ragdoll.claim(target)
			Ragdoll.fling(target, velocity, spin)
		end
	end)
	fx:FireAllClients(o.Fx or "Throw", target, o.Text)
	if o.Fire then
		local fire = Instance.new("Fire")
		fire.Name = "SlapFire"
		fire.Size = 5
		fire.Heat = 10
		fire.Parent = torso
		task.delay(2.5, function()
			fire:Destroy()
		end)
	end
	if already then
		return
	end
	target:SetAttribute("Thrown", true)
	local pass = passWalls(target)

	-- bouncy while it flies and tumbles, back to normal once it has landed (T.LandSpeed for T.LandHold: a bouncy body
	-- lying on the ground never quite settles), bouncy again if it's sent flying (T.Rebounce)
	local physical: { [BasePart]: PhysicalProperties? } = {}
	local springy: { [BasePart]: PhysicalProperties } = {}
	for _, part in bodyParts(target) do
		physical[part] = part.CustomPhysicalProperties
		local current = part.CurrentPhysicalProperties
		springy[part] = PhysicalProperties.new(current.Density, 0.3, T.Bounce, 1, 60)
		part.CustomPhysicalProperties = springy[part]
	end
	local bouncy = true
	local landedFor = 0
	-- (each part's own properties are in `physical`, nil for Roblox's defaults: a nil value leaves no key, so go over
	-- `springy`, which has every part; going over `physical` restored nothing, and a thrown body stayed bouncy until it
	-- respawned)
	local function setBouncy(on: boolean)
		bouncy = on
		for part, props in springy do
			if part.Parent then
				part.CustomPhysicalProperties = if on then props else physical[part]
			end
		end
	end

	local started = os.clock()
	local lastSpeed = velocity.Magnitude
	local bonks = 0
	local lastBonk = 0
	local beat
	local changed
	local removed
	local function finish()
		beat:Disconnect()
		changed:Disconnect()
		if removed then
			removed:Disconnect()
		end
		setBouncy(false)
		if pass then
			pass:Destroy()
		end
		if target.Parent then
			target:SetAttribute("Thrown", nil)
		end
	end
	beat = RunService.Heartbeat:Connect(function(dt)
		if not torso.Parent then
			finish()
			return
		end
		local v = torso.AssemblyLinearVelocity
		local speed = v.Magnitude
		if bouncy then
			landedFor = if speed < T.LandSpeed then landedFor + dt else 0
			if landedFor >= T.LandHold then
				setBouncy(false)
			end
		elseif speed > T.Rebounce then
			landedFor = 0
			setBouncy(true)
		end
		local now = os.clock()
		if lastSpeed - speed > T.BonkDrop and bonks < 3 and now - lastBonk > 0.6 then
			bonks += 1
			lastBonk = now
			fx:FireAllClients("Bonk", target)
		end
		lastSpeed = speed
		if speed > T.KnockSpeed then
			knockNear(target, by, v, now - started, o.SpareBy == true)
		end
	end)
	changed = Ragdoll.Changed:Connect(function(character, on)
		if character == target and not on then
			finish()
		end
	end)
	removed = target.AncestryChanged:Connect(function(_, parent)
		if parent == nil and beat.Connected then
			finish()
		end
	end)
end

-- throw `target` (already let go of) from `thrower` the way the thrower's character faces, at `power` 0..1 (how long
-- they held the button; nil = the farthest throw); counts toward the thrower's Throws
function Throw.launch(target: Model, thrower: Model?, power: number?)
	local throwerRoot = thrower and thrower:FindFirstChild("HumanoidRootPart") :: BasePart?
	local facing = if throwerRoot then throwerRoot.CFrame.LookVector else Vector3.zAxis
	local super = rng:NextNumber() < T.SuperChance
	local player = thrower and Players:GetPlayerFromCharacter(thrower)
	local velocity = ThrowPath.velocity(
		facing,
		power or 1,
		throwerRoot and throwerRoot.AssemblyLinearVelocity,
		(if super then T.SuperScale else 1) * ThrowPath.strength(player) -- (the x2 Throw pass)
	)
	if player then
		Throw.counted(player)
	end
	Throw.fly(target, velocity, thrower, { Fx = if super then "SuperThrow" else "Throw" })
end

-- one more throw for `player` (kept for saves; not shown)
function Throw.counted(player: Player)
	player:SetAttribute("Throws", (player:GetAttribute("Throws") or 0) + 1)
end

return Throw
