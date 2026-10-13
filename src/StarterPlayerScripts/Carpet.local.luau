-- Flying the magic carpet (Server/Carpet.server.luau sets the character attribute Flying while you're on it): your
-- own game flies your body (it simulates your character), so the controls answer at once. Move (WASD, thumbstick,
-- touch stick) to fly toward where the camera looks: look up to climb, down to dive, sideways to slide; hold jump to
-- rise straight up; let go of everything to hover. A LinearVelocity carries you (GameConfig.Carpet), an
-- AlignOrientation turns you and the carpet the way the camera looks, tipped up or down with it (at most
-- Carpet.Pitch), PlatformStand stops the humanoid
-- walking and balancing while you sit. Diving stops just above the floor (the carpet went into it). Getting off puts
-- it all back and you fall.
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
	local velocity = (look * move:Dot(flat) + right * move:Dot(right)) * C.Speed
	if f.humanoid.Jump then
		velocity += Vector3.yAxis * C.Rise
	end
	-- no diving through the floor: stop going down a little above whatever is under the carpet
	ground.FilterDescendantsInstances = { f.character }
	local below = -C.Seat.Y + 0.4
	if velocity.Y < 0 and workspace:Raycast(f.root.Position, Vector3.new(0, -below, 0), ground) then
		velocity = Vector3.new(velocity.X, 0, velocity.Z)
	end
	f.velocity.VectorVelocity = velocity
	local pitch = math.clamp(math.deg(math.asin(math.clamp(look.Y, -1, 1))), -C.Pitch, C.Pitch)
	f.turn.CFrame = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(math.rad(pitch), 0, 0)
	f.humanoid.PlatformStand = true
end)
