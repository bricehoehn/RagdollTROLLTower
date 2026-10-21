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
local selfRemote = Remotes.event("ThrowSelf")
local launchRemote = Remotes.event("Launch") -- (every screen: the launch, so its smooth copy flies it at once)
local rng = Random.new()

-- a thrown player's own game flies their body (T.SelfFly; Brice OK'd it, 2026-10-21: in the server's network steps
-- the flight was "super studdery" on their screen, worst at high ping). The server still decides every throw (range,
-- cooldown, the target's state, the launch) and hands the body over with remote ThrowSelf(token, velocity, spin);
-- their game launches it from where it sees it (no jump) and answers ThrowSelf(token). Until it answers the flight
-- knocks nobody; no answer in SelfTimeout = the server flies it. While self-flown it knocks people only on a path a
-- throw could take (SelfSlack), else the server takes it back: a cheater can steer only their own flight.
type Flight = { token: number, at: Vector3, speed: number, started: number, taken: boolean }
local flights: { [Model]: Flight } = {}
local nextToken = 0

-- the flight still looks like a throw: no farther from its launch, no faster, than gravity allows (plus the slack)
local function plausible(flight: Flight, torso: BasePart): boolean
	local t = os.clock() - flight.started
	local g = workspace.Gravity
	local reach = flight.speed * t + 0.5 * g * t * t + T.SelfSlack
	local fastest = flight.speed + g * t + T.SelfSlack
	return (torso.Position - flight.at).Magnitude <= reach and torso.AssemblyLinearVelocity.Magnitude <= fastest
end

selfRemote.OnServerEvent:Connect(function(player, token)
	local character = player.Character
	local flight = character and flights[character]
	if flight and flight.token == token then
		flight.taken = true
	end
end)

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
-- bit), Spin (rad/s, default T.Spin), SpareBy (it never knocks `by` over: the grapple pulls bodies to their hitter),
-- Lead (a body part's name: that end swings round and leads the flight instead of a random tumble, until the body
-- hits something or lands). Already flying: just pushed again.
function Throw.fly(target: Model, velocity: Vector3, by: Model?, opts: { [string]: any }?)
	local o = opts or {}
	local torso = torsoOf(target)
	if not torso then
		return
	end
	local spin = rng:NextUnitVector() * (o.Spin or T.Spin)
	local lead = if typeof(o.Lead) == "string" then target:FindFirstChild(o.Lead) else nil
	local leadAxis: Vector3? = nil -- (the lead part's direction from the torso, in the torso's frame)
	if lead and lead:IsA("BasePart") and lead ~= torso and velocity.Magnitude > 1 then
		local out = lead.Position - torso.Position
		if out.Magnitude > 0.1 then
			leadAxis = torso.CFrame:VectorToObjectSpace(out.Unit)
			-- turn the held end toward the flight: about the axis from it to the velocity, fast enough to get there in
			-- LeadTurn (the AlignOrientation below catches it)
			local from, to = out.Unit, velocity.Unit
			local axis = from:Cross(to)
			local angle = math.acos(math.clamp(from:Dot(to), -1, 1))
			spin = if axis.Magnitude > 1e-3 then axis.Unit * (angle / T.LeadTurn) else Vector3.zero
		end
	end
	local already = target:GetAttribute("Thrown") == true
	Trolls.blame(target, by) -- (if this kills them, it's a Troll for `by`)
	Ragdoll.start(target, { Settle = true, MinTime = T.MinTime, MaxTime = T.MaxTime, Floppiness = T.Floppiness })
	Ragdoll.fling(target, velocity, spin)
	local owner = if T.SelfFly then Players:GetPlayerFromCharacter(target) else nil
	local flight: Flight? = nil
	if owner then
		nextToken += 1
		flight = { token = nextToken, at = torso.Position, speed = velocity.Magnitude, started = os.clock(), taken = false }
		flights[target] = flight
	else
		flights[target] = nil
	end
	task.spawn(function()
		-- a weld may just have gone away: the body is the server's again only from the next frame
		RunService.Heartbeat:Wait()
		if not Ragdoll.isRagdolled(target) then
			return
		end
		if owner and flight and flights[target] == flight then
			Ragdoll.giveTo(target, owner)
			selfRemote:FireClient(owner, flight.token, velocity, spin)
			task.wait(T.SelfTimeout)
			if flights[target] == flight and not flight.taken and Ragdoll.isRagdolled(target) then
				flights[target] = nil -- (their game never took it: the server flies it from where it is)
				Ragdoll.claim(target)
				Ragdoll.fling(target, velocity, spin)
			end
		else
			Ragdoll.claim(target)
			Ragdoll.fling(target, velocity, spin)
		end
	end)
	fx:FireAllClients(o.Fx or "Throw", target, o.Text)
	launchRemote:FireAllClients(target, torso.CFrame, velocity, spin)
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

	-- the held end keeps leading: an AlignOrientation turns the torso so that end points along the flight, steered
	-- each frame by the velocity (up the arc, then diving), gone at the first hit or landing
	local steer: AlignOrientation? = nil
	local steerAt: Attachment? = nil
	if leadAxis then
		local at = Instance.new("Attachment")
		at.Name = "ThrowLead"
		at.Axis = leadAxis
		at.SecondaryAxis = if math.abs(leadAxis.Y) < 0.9 then Vector3.yAxis:Cross(leadAxis).Unit else Vector3.xAxis
		at.Parent = torso
		local align = Instance.new("AlignOrientation")
		align.Name = "ThrowLead"
		align.Mode = Enum.OrientationAlignmentMode.OneAttachment
		align.AlignType = Enum.AlignType.PrimaryAxisParallel
		align.Attachment0 = at
		align.PrimaryAxis = velocity.Unit
		align.MaxTorque = T.LeadTorque
		align.Responsiveness = 25
		align.Parent = torso
		steer, steerAt = align, at
	end
	local function unsteer()
		if steer then
			steer:Destroy()
			steer = nil
		end
		if steerAt then
			steerAt:Destroy()
			steerAt = nil
		end
	end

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
		unsteer()
		if pass then
			pass:Destroy()
		end
		if target.Parent then
			target:SetAttribute("Thrown", nil)
		end
		flights[target] = nil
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
		local flight = flights[target]
		if flight and flight.taken and not plausible(flight, torso) then
			flights[target] = nil -- (not a path a throw takes: the server flies it from here)
			flight = nil
			Ragdoll.claim(target)
		end
		if steer then
			-- off at the first hit (losing speed fast) or once it has all but stopped; else follow the flight (a
			-- self-flown body: its own game steers it, Falls.local)
			if lastSpeed - speed > 6 or speed < T.LandSpeed * 2 or now - started > 4 then
				unsteer()
			elseif speed > 1 and not flight then
				steer.PrimaryAxis = v.Unit
			end
		end
		if lastSpeed - speed > T.BonkDrop and bonks < 3 and now - lastBonk > 0.6 then
			bonks += 1
			lastBonk = now
			fx:FireAllClients("Bonk", target)
		end
		lastSpeed = speed
		if speed > T.KnockSpeed and (not flight or flight.taken) then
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
function Throw.launch(target: Model, thrower: Model?, power: number?, lead: string?)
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
	Throw.fly(target, velocity, thrower, { Fx = if super then "SuperThrow" else "Throw", Lead = lead })
end

-- one more throw for `player` (kept for saves; not shown)
function Throw.counted(player: Player)
	player:SetAttribute("Throws", (player:GetAttribute("Throws") or 0) + 1)
end

return Throw
