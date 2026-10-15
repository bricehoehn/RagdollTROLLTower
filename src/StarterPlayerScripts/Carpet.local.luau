-- Flying the magic carpet (Server/Carpet.server.luau sets the character attribute Flying while you're on it): your
-- own game flies your body (it simulates your character), so the controls answer at once. Move (WASD, thumbstick,
-- touch stick) to fly toward where the camera looks: look up to climb, down to dive, sideways to slide; hold jump to
-- rise straight up; let go of everything to hover: the carpet slowly lifts and settles back (Carpet.Bob, only above
-- where you stopped, so never into the floor). A LinearVelocity carries you (GameConfig.Carpet), an
-- AlignOrientation turns you and the carpet the way the camera looks, tipped up or down with it (at most
-- Carpet.Pitch), PlatformStand stops the humanoid
-- walking and balancing while you sit. Diving stops just above the floor (the carpet went into it). Getting off puts
-- it all back and you fall. Every carpet's smoke trail (tag RiddenCarpet: Server/Carpet.server.luau) puffs as fast
-- as that carpet flies (Carpet.Smoke at full speed, none while hovering), set on each screen. Nobody on a carpet
-- makes walking sounds (Brice, 2026-10-14: "remove walking sound when flying a carpet"): Roblox's character sounds
-- (RbxCharacterSounds, on every screen for every character) don't stop the running loop when the humanoid goes
-- PlatformStanding and keep playing it while the body moves, so each screen mutes the Running sound of every
-- character with Flying, and puts its volume back after.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local C = GameConfig.Carpet
local player = Players.LocalPlayer

type Flight = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	attachment: Attachment,
	velocity: LinearVelocity,
	turn: AlignOrientation,
	restY: number?, -- hovering: the height you stopped at, and when
	restAt: number,
}
local flight: Flight? = nil
local ground = RaycastParams.new()
ground.FilterType = Enum.RaycastFilterType.Exclude

local function stop()
	local f = flight
	if not f then
		return
	end
	flight = nil
	f.velocity:Destroy()
	f.turn:Destroy()
	f.attachment:Destroy()
	if f.humanoid.Parent and f.humanoid.Health > 0 then
		f.humanoid.PlatformStand = false
		if not f.character:GetAttribute("Ragdolled") then -- (knocked off limp: the ragdoll keeps its Physics state)
			f.humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end
end

local function start(character: Model): Flight?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "CarpetFlight"
	attachment.Parent = root
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "CarpetFlight"
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	velocity.VectorVelocity = Vector3.zero
	velocity.MaxForce = C.Force
	velocity.Parent = root
	local turn = Instance.new("AlignOrientation")
	turn.Name = "CarpetFlight"
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Attachment0 = attachment
	turn.MaxTorque = C.Force
	turn.Responsiveness = C.Turn
	turn.CFrame = CFrame.lookAt(Vector3.zero, root.CFrame.LookVector * Vector3.new(1, 0, 1))
	turn.Parent = root
	humanoid.PlatformStand = true
	return {
		character = character,
		humanoid = humanoid,
		root = root,
		attachment = attachment,
		velocity = velocity,
		turn = turn,
		restAt = 0,
	}
end

RunService.PreSimulation:Connect(function()
	local character = player.Character
	local flying = character ~= nil and character:GetAttribute("Flying") == true
	if flight and (not flying or flight.character ~= character) then
		stop()
	end
	if flying and not flight then
		flight = start(character :: Model)
	end
	local f = flight
	if not f then
		return
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else (f.root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local right = flat:Cross(Vector3.yAxis)
	local move = f.humanoid.MoveDirection -- (already turned to the camera by Roblox's controls)
	local scale = f.character:GetAttribute("FlyScale")
	scale = if typeof(scale) == "number" then scale else 1 -- (the Poor Man's Carpet: Carpet.PoorScale)
	local velocity = (look * move:Dot(flat) + right * move:Dot(right)) * C.Speed * scale
	if f.humanoid.Jump then
		velocity += Vector3.yAxis * C.Rise * scale
	end
	if move.Magnitude > 0.05 or f.humanoid.Jump then
		f.restY = nil
	else
		-- at rest: lift Bob over BobTime and settle back to where you stopped, again and again
		local clock = os.clock()
		if not f.restY then
			f.restY = f.root.Position.Y
			f.restAt = clock
		end
		local phase = (clock - f.restAt) / C.BobTime * 2 * math.pi
		local height = (f.restY :: number) + C.Bob * (1 - math.cos(phase)) / 2
		local bob = C.Bob * math.pi / C.BobTime * math.sin(phase) -- (its own up / down speed right now)
		velocity = Vector3.yAxis * (bob + (height - f.root.Position.Y) * 8)
	end
	-- no diving through the floor: going down slows to a stop a little above whatever is under the carpet (looking
	-- further ahead the faster you dive: at 120 studs/s a frame is 2 studs)
	if velocity.Y < 0 then
		ground.FilterDescendantsInstances = { f.character }
		local clearance = -C.Seat.Y + 0.4
		local hit = workspace:Raycast(f.root.Position, Vector3.new(0, -(clearance - velocity.Y / 12), 0), ground)
		if hit then
			local room = math.max(0, f.root.Position.Y - hit.Position.Y - clearance)
			velocity = Vector3.new(velocity.X, math.max(velocity.Y, -room * 12), velocity.Z)
		end
	end
	f.velocity.VectorVelocity = velocity
	local pitch = math.clamp(math.deg(math.asin(math.clamp(look.Y, -1, 1))), -C.Pitch, C.Pitch)
	f.turn.CFrame = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(math.rad(pitch), 0, 0)
	f.humanoid.PlatformStand = true
end)

-- no running sound on a carpet: each flying character's Running sound muted (its own volume kept in an attribute)
local muted: { [Sound]: boolean } = {}
local function runningSound(character: Model?): Sound?
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local sound = root and root:FindFirstChild("Running")
	return if sound and sound:IsA("Sound") then sound else nil
end
RunService.Heartbeat:Connect(function()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local sound = runningSound(character)
		if sound and character and character:GetAttribute("Flying") == true and not muted[sound] then
			sound:SetAttribute("CarpetVolume", sound.Volume)
			sound.Volume = 0
			muted[sound] = true
		end
	end
	for sound in muted do
		local character = sound.Parent and sound.Parent.Parent
		local flying = character ~= nil and character:GetAttribute("Flying") == true
		if not sound.Parent or not flying then
			if sound.Parent then
				sound.Volume = sound:GetAttribute("CarpetVolume") or sound.Volume
				sound:SetAttribute("CarpetVolume", nil)
			end
			muted[sound] = nil
		end
	end
end)

-- the smoke trails: puffs with the speed (a hovering carpet doesn't smoke)
RunService.Heartbeat:Connect(function()
	for _, carpet in CollectionService:GetTagged("RiddenCarpet") do
		local smoke = carpet:FindFirstChild("CarpetSmoke", true)
		local part = smoke and smoke.Parent and smoke.Parent.Parent
		if smoke and smoke:IsA("ParticleEmitter") and part and part:IsA("BasePart") then
			local speed = part.AssemblyLinearVelocity.Magnitude
			local rate = if speed > 4 then math.clamp(speed / C.Speed, 0.25, 1.5) * C.Smoke else 0
			if math.abs(smoke.Rate - rate) > 1 or (rate == 0 and smoke.Rate ~= 0) then
				smoke.Rate = rate
			end
		end
	end
end)
