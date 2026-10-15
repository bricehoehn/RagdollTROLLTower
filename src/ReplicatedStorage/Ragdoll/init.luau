--!strict
-- Ragdoll: a reusable, server-owned ragdoll for Roblox characters (players and NPCs).
--
-- Copy this folder (ReplicatedStorage/Ragdoll) into any game. Works with:
--   * R15 avatars with Roblox's joint upgrade (AnimationConstraint + BallSocketConstraint joints, the default now)
--   * classic Motor6D rigs, R15 and R6 (ball sockets are made on first use)
--
-- Server:
--   Ragdoll.start(character, options?)   go limp. options:
--       Duration = n        stand up after n seconds
--       Settle = true       get up once the body has come to rest (after MinTime) and stayed still GetUpDelay more:
--                           NPCs stand up then; players (Settings.JumpToGetUp) stay limp until they jump (the
--                           character gets CanGetUp = true; the client's jump asks the server) or, with
--                           Settings.AutoGetUp, stand up by themselves that long after going limp. MaxTime: ready to
--                           get up by then even if the body never settles.
--       MinTime, MaxTime    for Settle (defaults 1.2 / 8)
--       Floppiness = 0..1   how loose the joints are (default Ragdoll.Settings.Floppiness)
--       Owner = player      the body's own player keeps simulating it while limp (their own fall: no mid-air pause
--                           while the server takes the body over). Only counts when it starts the ragdoll: a later
--                           Ragdoll.start without Owner (a throw, a knock) takes the body to the server.
--     With neither Duration nor Settle the body stays limp until Ragdoll.stop.
--   Ragdoll.stop(character)               stand back up (upright on the ground under the body)
--   Ragdoll.fling(character, velocity, spin?)  launch every body part (velocity in studs/s, spin in rad/s); right
--       after a weld or joint change, fling again on the next Heartbeat (Roblox may hand a player's body back to
--       them for that frame; Ragdoll.start claims it back)
--   Ragdoll.isRagdolled(character)        also works on clients (reads the "Ragdolled" attribute)
--   Ragdoll.Changed:Connect(fn(character, on))  server signal
-- Client (one LocalScript): Ragdoll.startClient() sends your jump as a get-up request (RemoteEvent GetUp, made in
-- this folder by the server), helps your character get up cleanly, keeps your camera smooth while you're limp (it
-- follows a smoothed point: the server's body reaches your screen in uneven steps), and redraws every body's limbs
-- the moment it gets up (a client doesn't re-pose a body it doesn't simulate: an NPC kept its limp arms ~0.5 s).
--
-- While limp, the server simulates the whole body (network owner = server), so every player sees the same fall and
-- a client can't wriggle out of it (except with Owner). With Settings.HandBack, a player's body goes back to them once
-- it has landed and nearly stopped (their own screen then shows it smooth instead of in network steps). The
-- character model gets the attribute Ragdolled = true and the tag Ragdolled; RagdollSelf = true while its own player
-- simulates it (Owner, HandBack): limb velocities the server sets (flailing) didn't reach a body it doesn't simulate,
-- so that player's game waves its own limbs.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ragdoll = {}

Ragdoll.Settings = {
	Floppiness = 0.6, -- 0 = Roblox's stiff joints, 1 = no joint friction at all
	SettleSpeed = 4, -- studs/s: below this the body counts as resting
	SettleHold = 0.5, -- seconds it must stay below SettleSpeed
	GetUpDelay = 0, -- then this much longer still before you can get up (TROLL: 0, Brice 2026-10-13: "like 2 seconds"
	-- in all; the game's MinTime covers it)
	JumpToGetUp = true, -- players stay limp until they jump (NPCs get up by themselves)...
	AutoGetUp = 10, -- ...or until this many seconds after going limp, once ready (nil: until they jump; TROLL, Brice
	-- 2026-10-14: "auto stand up from ragdoll after 10 seconds")
	-- a player's limp body the server simulates (a throw, a knock) goes back to its own player once it has landed and
	-- all but stopped: slower than HandBackBelow with ground within HandBackGround under the torso, two checks in a
	-- row (0.2 s apart). The flight and the slide stay the server's; on their own screen the body then lies still
	-- (TROLL, Brice 2026-10-13: "it doesnt stay at rest when ur ragdolled": in the server's network steps a body nearly
	-- at rest still jiggled up to 6-16 degrees a frame; handed back, 2-5). Not sooner: at the hand-back the body jumps
	-- on its own screen by about its speed x 0.1-0.3 s (12 studs/s: 3.9 studs, 6: 0.5-0.9; one check at 2 caught bounces)
	HandBack = true,
	HandBackBelow = 2, -- studs/s
	HandBackGround = 3.5, -- studs
}

-- ball socket limits for classic Motor6D rigs (joint upgrade rigs bring their own): cone angle, twist range
local LIMITS: { [string]: { number } } = {
	Neck = { 40, -40, 40 },
	Waist = { 30, -30, 30 },
	Shoulder = { 100, -80, 80 },
	Elbow = { 75, -10, 10 },
	Wrist = { 30, -10, 10 },
	Hip = { 65, -30, 30 },
	Knee = { 75, -10, 10 },
	Ankle = { 25, -10, 10 },
}

local function limitsFor(jointName: string): { number }
	for key, limit in LIMITS do
		if string.find(jointName, key) then
			return limit
		end
	end
	return { 45, -30, 30 }
end

local changedEvent = Instance.new("BindableEvent")
Ragdoll.Changed = changedEvent.Event

type State = {
	token: number,
	parts: { [BasePart]: boolean }, -- CanCollide before the ragdoll
	sockets: { [BallSocketConstraint]: number }, -- friction before the ragdoll
	joints: { Instance }, -- what got disabled
	requiresNeck: boolean,
	autoOwner: boolean, -- an NPC whose network owner Roblox picked (players always get their own body back)
	owner: Player?, -- who simulates the limp body: its own player (Owner, or HandBack once landed), else the server
	slow: number, -- HandBack: checks in a row it has been all but still on the ground
	ancestry: RBXScriptConnection?, -- forgets the state if the character is removed while limp
	vital: { RBXScriptConnection }, -- kills the body if it loses its head, torso or root while limp
}

local active: { [Model]: State } = {}

-- parts a body can't live without (RequiresNeck is off while limp, so Roblox doesn't check them then)
local VITAL = { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }

local function isRoot(joint: Instance): boolean
	return joint.Name == "Root" or joint.Name == "RootJoint"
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

-- the world direction a limb hangs from its joint in the current (standing) pose
local function limbAxes(part0: BasePart, part1: BasePart, jointWorld: CFrame): (Vector3, Vector3)
	local along = part1.Position - jointWorld.Position
	if along.Magnitude < 0.05 then
		along = -part1.CFrame.UpVector
	end
	along = along.Unit
	local side = part1.CFrame.RightVector
	if math.abs(side:Dot(along)) > 0.9 then
		side = part1.CFrame.LookVector
	end
	side = (side - along * side:Dot(along)).Unit
	return along, side
end

-- classic rigs: one disabled ball socket per Motor6D, made once and reused
local function socketFor(motor: Motor6D): BallSocketConstraint?
	local existing = motor:FindFirstChild("RagdollSocket")
	if existing then
		return existing :: BallSocketConstraint
	end
	local part0, part1 = motor.Part0, motor.Part1
	if not part0 or not part1 then
		return nil
	end
	local jointWorld = part0.CFrame * motor.C0
	local along, side = limbAxes(part0, part1, jointWorld)
	local a0 = Instance.new("Attachment")
	a0.Name = "RagdollAttachment0"
	a0.Position = part0.CFrame:PointToObjectSpace(jointWorld.Position)
	a0.Axis = part0.CFrame:VectorToObjectSpace(along)
	a0.SecondaryAxis = part0.CFrame:VectorToObjectSpace(side)
	a0.Parent = part0
	local a1 = Instance.new("Attachment")
	a1.Name = "RagdollAttachment1"
	a1.Position = part1.CFrame:PointToObjectSpace(jointWorld.Position)
	a1.Axis = part1.CFrame:VectorToObjectSpace(along)
	a1.SecondaryAxis = part1.CFrame:VectorToObjectSpace(side)
	a1.Parent = part1
	local limit = limitsFor(motor.Name)
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = "RagdollSocket"
	socket.Attachment0 = a0
	socket.Attachment1 = a1
	socket.LimitsEnabled = true
	socket.UpperAngle = limit[1]
	socket.TwistLimitsEnabled = true
	socket.TwistLowerAngle = limit[2]
	socket.TwistUpperAngle = limit[3]
	socket.MaxFrictionTorque = 20
	socket.Enabled = false
	socket.Parent = motor
	local noCollide = Instance.new("NoCollisionConstraint")
	noCollide.Name = "RagdollNoCollide"
	noCollide.Part0 = part0
	noCollide.Part1 = part1
	noCollide.Parent = motor
	return socket
end

local function setOwner(character: Model, player: Player?)
	for _, part in bodyParts(character) do
		if not part.Anchored then
			pcall(part.SetNetworkOwner, part, player)
		end
	end
end

local function speedOf(character: Model): number
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if torso and torso:IsA("BasePart") then
		return torso.AssemblyLinearVelocity.Magnitude
	end
	return 0
end

-- slow, with ground just under the torso (HandBack)
local landedParams = RaycastParams.new()
landedParams.FilterType = Enum.RaycastFilterType.Exclude
local function landed(character: Model): boolean
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") or speedOf(character) >= Ragdoll.Settings.HandBackBelow then
		return false
	end
	landedParams.FilterDescendantsInstances = { character }
	return workspace:Raycast(torso.Position, Vector3.new(0, -Ragdoll.Settings.HandBackGround, 0), landedParams) ~= nil
end

-- give the limp body to whoever simulates it (state.owner, or the server), now and again on the next frame
local function own(character: Model, state: State)
	setOwner(character, state.owner)
	character:SetAttribute("RagdollSelf", if state.owner then true else nil)
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if active[character] == state then
			setOwner(character, state.owner)
		end
	end)
end

-- Roblox hands a player's body back to them when its assemblies change (a weld or joint goes away), at the end of
-- that frame: claim it again on the next frame, and keep checking while it's limp (bodies their player simulates
-- are left alone)
local watching = false
local function watchOwners()
	if watching then
		return
	end
	watching = true
	task.spawn(function()
		while true do
			task.wait(0.2)
			for character, state in active do
				local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not state.owner and root and root:GetNetworkOwner() ~= nil then
					setOwner(character, nil)
				end
				local player = Players:GetPlayerFromCharacter(character)
				if not state.owner and player and Ragdoll.Settings.HandBack then
					state.slow = if landed(character) then state.slow + 1 else 0
					if state.slow >= 2 then
						state.owner = player -- (landed: theirs from here; a new throw or knock takes it back)
						own(character, state)
					end
				end
			end
		end
	end)
end

-- a limp body's humanoid stays in Physics. In any other state (Running, Freefall, PlatformStanding...) it stands the
-- body up and walks it with its joints still off: every screen shows the limbs hanging (and Falls.local's flail while
-- it moves fast) while the player walks, and later hits only fling a body that keeps standing (Brice, 2026-10-15:
-- after a swatter hit someone was "ragdolled and look like theyre falling, even though theyre walking around", and
-- the swatter then did nothing to them). Physics was set once, when the body went limp; the body moves between the
-- server and its player as welds change while it's limp (a tool taken out of the hand, a carpet), and a state from
-- the other side can come with it (suspected: not seen in Studio, where there's no network delay). So whoever
-- simulates the body puts Physics back every frame: the server here, the player's own game in Ragdoll.startClient.
local function keepPhysics(humanoid: Humanoid)
	local current = humanoid:GetState()
	if current ~= Enum.HumanoidStateType.Physics and current ~= Enum.HumanoidStateType.Dead and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
end

local keeping = false
local function keepLimp()
	if keeping then
		return
	end
	keeping = true
	RunService.Heartbeat:Connect(function()
		for character, state in active do
			local humanoid = if state.owner then nil else character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				keepPhysics(humanoid)
			end
		end
	end)
end

-- drop a state's connections (stood up, or the character is gone)
local function forget(state: State)
	if state.ancestry then
		state.ancestry:Disconnect()
	end
	for _, connection in state.vital do
		connection:Disconnect()
	end
	table.clear(state.vital)
end

function Ragdoll.isRagdolled(character: Model?): boolean
	return character ~= nil and character:GetAttribute("Ragdolled") == true
end

function Ragdoll.start(character: Model, options: { [string]: any }?)
	assert(RunService:IsServer(), "Ragdoll.start runs on the server")
	local opts = options or {}
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local state = active[character]
	if not state then
		state = {
			token = 0,
			parts = {},
			sockets = {},
			joints = {},
			requiresNeck = humanoid.RequiresNeck,
			autoOwner = (select(2, pcall(root.GetNetworkOwnershipAuto, root))) == true,
			owner = if opts.Owner and Players:GetPlayerFromCharacter(character) == opts.Owner then opts.Owner else nil,
			slow = 0,
			vital = {},
		}
		active[character] = state
		humanoid.RequiresNeck = false
		setOwner(character, state.owner)
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		local floppy = math.clamp(opts.Floppiness or Ragdoll.Settings.Floppiness, 0, 1)
		for _, d in character:GetDescendants() do
			if d:IsA("AnimationConstraint") and not isRoot(d) and d.Enabled then
				d.Enabled = false
				table.insert(state.joints, d)
			elseif d:IsA("Motor6D") and not isRoot(d) and d.Enabled and d.Parent and d.Parent:IsA("BasePart") then
				local part1 = d.Part1
				if part1 and part1.Parent == character then
					local socket = socketFor(d)
					if socket then
						d.Enabled = false
						socket.Enabled = true
						table.insert(state.joints, d)
					end
				end
			end
		end
		for _, d in character:GetDescendants() do
			if d:IsA("BallSocketConstraint") and d.Enabled then
				state.sockets[d] = d.MaxFrictionTorque
				d.MaxFrictionTorque *= 1 - floppy
			end
		end
		for _, part in bodyParts(character) do
			state.parts[part] = part.CanCollide
			part.CanCollide = part ~= root
		end
		character:SetAttribute("Ragdolled", true)
		character:AddTag("Ragdolled")
		watchOwners()
		keepLimp()
		own(character, state)
		changedEvent:Fire(character, true)
		state.ancestry = character.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				forget(state)
				if active[character] == state then
					active[character] = nil
				end
			end
		end)
		-- RequiresNeck is off while limp (the neck joint lets go), so Roblox didn't kill a limp body that fell out of
		-- the world: its parts were destroyed below FallenPartsDestroyHeight and it lay there with no body, no
		-- respawn, and the reset button didn't help. Losing the head, torso or root while limp kills it.
		for _, name in VITAL do
			local part = character:FindFirstChild(name)
			if part then
				table.insert(state.vital, part.AncestryChanged:Connect(function()
					if active[character] == state and character.Parent and not part:IsDescendantOf(character) then
						humanoid.Health = 0
					end
				end))
			end
		end
	elseif state.owner and not opts.Owner then
		-- limp from their own fall, now thrown or knocked: the server takes the body over
		state.owner = nil
		own(character, state)
	end
	state.token += 1
	state.slow = 0
	local token = state.token
	character:SetAttribute("CanGetUp", nil)
	if opts.Duration then
		task.delay(opts.Duration, function()
			if active[character] == state and state.token == token then
				Ragdoll.stop(character)
			end
		end)
	elseif opts.Settle then
		local minTime = opts.MinTime or 1.2
		local maxTime = opts.MaxTime or 8
		local byJump = Ragdoll.Settings.JumpToGetUp and Players:GetPlayerFromCharacter(character) ~= nil
		task.spawn(function()
			local started = os.clock()
			local still = 0
			task.wait(minTime)
			while active[character] == state and state.token == token do
				local dt = task.wait(0.1)
				if active[character] ~= state or state.token ~= token then
					break -- (up, or limp again, during the wait: CanGetUp came back on after getting up)
				end
				if speedOf(character) < Ragdoll.Settings.SettleSpeed then
					still += dt
				else
					still = 0 -- moving again (hit, slid, fell): wait for it to rest again
				end
				local ready = still >= Ragdoll.Settings.SettleHold + Ragdoll.Settings.GetUpDelay
					or os.clock() - started >= maxTime
				if not byJump then
					-- (an NPC with the attribute StayLimp stays limp at least that many seconds: the Studio test dummies)
					if ready and os.clock() - started >= (character:GetAttribute("StayLimp") or 0) then
						Ragdoll.stop(character)
						break
					end
				elseif ready ~= (character:GetAttribute("CanGetUp") == true) then
					character:SetAttribute("CanGetUp", if ready then true else nil)
				end
				local auto = Ragdoll.Settings.AutoGetUp
				if byJump and ready and auto and os.clock() - started >= auto then
					Ragdoll.stop(character) -- (never jumped: up by themselves)
					break
				end
			end
		end)
	end
end

-- where to stand: the ground under the body, facing the way the torso faces
local function standUpCFrame(character: Model, humanoid: Humanoid, root: BasePart): CFrame
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or root) :: BasePart
	local at = torso.Position
	local look = torso.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.2 then
		local up = torso.CFrame.UpVector
		flat = Vector3.new(up.X, 0, up.Z) -- lying flat: face where the head points
	end
	if flat.Magnitude < 0.05 then
		flat = Vector3.zAxis
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local height = humanoid.HipHeight + root.Size.Y / 2
	if humanoid.RigType == Enum.HumanoidRigType.R6 then
		height = 3
	end
	local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
	local y = if hit then hit.Position.Y + height + 0.05 else at.Y + 1
	local pos = Vector3.new(at.X, y, at.Z)
	return CFrame.lookAt(pos, pos + flat.Unit)
end

function Ragdoll.stop(character: Model)
	assert(RunService:IsServer(), "Ragdoll.stop runs on the server")
	local state = active[character]
	if not state then
		return
	end
	active[character] = nil
	forget(state)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	for socket, friction in state.sockets do
		socket.MaxFrictionTorque = friction
	end
	for _, joint in state.joints do
		if joint:IsA("Motor6D") then
			local socket = joint:FindFirstChild("RagdollSocket")
			if socket then
				(socket :: BallSocketConstraint).Enabled = false
			end
		end
		(joint :: any).Enabled = true
	end
	for part, canCollide in state.parts do
		part.CanCollide = canCollide
	end
	character:SetAttribute("Ragdolled", nil)
	character:SetAttribute("CanGetUp", nil)
	character:SetAttribute("RagdollSelf", nil)
	character:RemoveTag("Ragdolled")
	if humanoid and root and humanoid.Health > 0 then
		humanoid.RequiresNeck = state.requiresNeck
		root.CFrame = standUpCFrame(character, humanoid, root)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			setOwner(character, player)
		else
			-- an NPC gets up while the server still simulates it; then Roblox may hand it to a nearby player again
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
			if state.autoOwner then
				task.delay(0.5, function()
					if not active[character] and character.Parent then
						for _, part in bodyParts(character) do
							pcall(part.SetNetworkOwnershipAuto, part)
						end
					end
				end)
			end
		end
	end
	changedEvent:Fire(character, false)
end

-- make sure the server simulates this body now (Ragdoll.start does this itself)
function Ragdoll.claim(character: Model)
	local state = active[character]
	if state then
		state.owner = nil
		own(character, state)
	else
		setOwner(character, nil)
	end
end

function Ragdoll.fling(character: Model, velocity: Vector3, spin: Vector3?)
	for _, part in bodyParts(character) do
		part.AssemblyLinearVelocity = velocity
		if spin then
			part.AssemblyAngularVelocity = spin
		end
	end
end

-- server: a player's jump while they lie limp and CanGetUp is true stands them up
if RunService:IsServer() then
	local getUp = Instance.new("RemoteEvent")
	getUp.Name = "GetUp"
	getUp.Parent = script
	getUp.OnServerEvent:Connect(function(player)
		local character = player.Character
		if character and active[character] and character:GetAttribute("CanGetUp") == true then
			Ragdoll.stop(character)
		end
	end)
end

-- a client doesn't re-pose the limbs of a body it doesn't simulate when its joints come back on: set every joint a
-- hair off for one frame, then back. (A Transform reads back rounded: 0.001 radians came back 0.000977, so an exact
-- compare left the nudge on; compared by angle instead.)
local NUDGE = CFrame.Angles(0.001, 0, 0)
local function near(a: CFrame, b: CFrame): boolean
	local _, angle = a:ToObjectSpace(b):ToAxisAngle()
	return angle < 0.0003
end
local function redraw(character: Instance)
	local joints = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) and not isRoot(d) then
			local joint = d :: any
			if near(joint.Transform, CFrame.identity) then
				joint.Transform = NUDGE
				table.insert(joints, joint)
			end
		end
	end
	RunService.PreSimulation:Once(function()
		for _, joint in joints do
			if near(joint.Transform, NUDGE) then
				joint.Transform = CFrame.identity
			end
		end
	end)
end

-- client: while you're limp the camera follows a smoothed point instead of your torso. A body the server simulates
-- reaches your screen in steps (Studio: ~15 a second), each one correcting the guess in between: at a steady 50
-- studs/s the torso moved 0.05-0.6 studs a frame, and it turned up to 21 degrees in one frame while sliding to a stop.
-- The point moves on at the body's reported speed (that only changes at each step) and closes in on the torso
-- gently, so the steps don't shake the view, but never gets ahead of the torso along its motion: landing from a fall,
-- a point still carried on by the fall's speed went 3.4 studs into the floor and the camera dipped under the map for a
-- moment (Brice). Getting up, it glides to where Roblox's camera follows a standing character, then hands the camera
-- back (switching at once jumped the view ~2 studs up).
local CAMERA_FOLLOW = 6 -- 1/s: how fast the point closes in on the torso
local CAMERA_HANDBACK = 0.5 -- seconds of the glide after getting up
local R15_HEAD = Vector3.new(0, 1.5, 0) -- (Roblox's camera follows this far above a scaled R15 character's root part)

local function smoothCamera(player: Player)
	local focus: Part? = nil
	local pos, vel = Vector3.zero, Vector3.zero
	local upAt: number? = nil -- got up at (gliding back)
	local upFrom = Vector3.zero
	RunService:BindToRenderStep("RagdollCamera", Enum.RenderPriority.Camera.Value - 1, function(dt: number)
		local camera = workspace.CurrentCamera
		local character = player.Character
		local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and torso and torso:IsA("BasePart") and Ragdoll.isRagdolled(character) then
			if not focus then
				local part = Instance.new("Part")
				part.Name = "RagdollCameraFocus"
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.Transparency = 1
				part.Size = Vector3.one * 0.2
				part.Parent = camera
				focus = part
				pos, vel = torso.Position, torso.AssemblyLinearVelocity
				camera.CameraSubject = part
			end
			upAt = nil
			local step = math.clamp(dt, 1 / 240, 0.1)
			vel = torso.AssemblyLinearVelocity
			local ahead = pos + vel * step
			local speed = vel.Magnitude
			if speed > 0.1 then
				local past = (ahead - torso.Position):Dot(vel / speed)
				if past > 0 then
					ahead -= vel / speed * past -- (not past the torso)
				end
			end
			pos = ahead:Lerp(torso.Position, 1 - math.exp(-CAMERA_FOLLOW * step))
			if (torso.Position - pos).Magnitude > 20 then
				pos, vel = torso.Position, torso.AssemblyLinearVelocity -- (teleported: catch up at once)
			end
			(focus :: Part).CFrame = CFrame.new(pos)
		elseif focus then
			if humanoid and root and root:IsA("BasePart") and humanoid.Health > 0 then
				if not upAt then
					upAt = os.clock()
					upFrom = pos
				end
				local k = (os.clock() - (upAt :: number)) / CAMERA_HANDBACK
				if k < 1 then
					local target = root.CFrame:PointToWorldSpace(R15_HEAD + humanoid.CameraOffset)
					pos = upFrom:Lerp(target, k * k * (3 - 2 * k))
					focus.CFrame = CFrame.new(pos)
					return
				end
			end
			focus:Destroy()
			focus = nil
			upAt = nil
			if humanoid then
				camera.CameraSubject = humanoid
			end
		end
	end)
end

-- client: your jump asks to get up (when the server says you can); when the server hands the body back, make the
-- local humanoid get up from wherever its state was; a smooth camera while limp; redraw every body that gets up
function Ragdoll.startClient()
	local player = Players.LocalPlayer
	smoothCamera(player)
	local getUp = script:WaitForChild("GetUp") :: RemoteEvent
	local lastAsk = 0
	UserInputService.JumpRequest:Connect(function()
		local character = player.Character
		if character and Ragdoll.isRagdolled(character) and character:GetAttribute("CanGetUp") == true then
			if os.clock() - lastAsk > 0.3 then
				lastAsk = os.clock()
				getUp:FireServer()
			end
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Ragdolled"):Connect(function(character)
		RunService.PreSimulation:Wait()
		if character.Parent then
			redraw(character)
		end
	end)
	local function watch(character: Model)
		character:GetAttributeChangedSignal("Ragdolled"):Connect(function()
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and Ragdoll.isRagdolled(character) then
				-- your humanoid lets go too: while your game simulates the limp body (Owner) it otherwise went
				-- Landed / Running mid-air (braking the fall from 90 to 30 studs/s), then FallingDown on the ground
				humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			elseif humanoid then
				task.delay(0.1, function()
					if humanoid.Parent and not Ragdoll.isRagdolled(character) then
						humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
					end
				end)
			end
		end)
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	-- your limp body's humanoid stays in Physics (keepPhysics: the server does the same while it simulates the body)
	RunService.PreSimulation:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and Ragdoll.isRagdolled(character) then
			keepPhysics(humanoid)
		end
	end)
end

return Ragdoll
