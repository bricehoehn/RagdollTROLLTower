-- Smooth flying bodies on your screen (Brice, 2026-10-21: a thrown body looked "suuuper jitery" live; picked "3", the
-- smooth copy, behind a switch). A limp body your game doesn't simulate reaches your screen in network steps: it
-- stands still for a few frames, then jumps (measured in Studio with the noob: ~0.25 s still, a 4.8-stud jump, then
-- ~16 Hz pulses). While one flies faster than GameConfig.Smooth.StartSpeed your game hides it and shows a look-alike
-- copy (anchored, collides with nothing, only on your screen) that moves every frame: between updates it carries on
-- along the body's arc (its last speed and spin, plus gravity; meeting a wall or the floor it slides along it, never
-- through: stopping there instead, a body sliding along the ground stood still and then jumped, Brice), and each update
-- only eases it over (Follow). Arms and legs take the body's pose, eased (Pose). Head tags, stars and pop-ups move
-- onto it, and your camera follows it while it's your own body. Once the body is all but still (EndSpeed for
-- EndHold) the copy settles onto it over Blend and the real body shows again. A throw (remote Launch: the torso's
-- place, velocity and spin as the server launched it) starts the copy at once on that exact arc, and updates are
-- ignored until the body has left the launch spot on your screen (Brice, 2026-10-21: "they get thrown, fall, then
-- randomly fling again": the body still sat in the thrower's arms here, the copy stalled there, then caught up).
-- Updates from your own game's physics (torso ReceiveAge 0: the thrower's game still moving a body it just let go
-- of) never count. The server still decides everything:
-- the copy is only a picture. GameConfig.Smooth.On; Studio: workspace attribute DevSmooth = false shows the real ones.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local S = GameConfig.Smooth
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local isStudio = RunService:IsStudio()

local folder = Instance.new("Folder")
folder.Name = "BodyCopies"
folder.Parent = workspace

type Piece = { real: BasePart, copy: BasePart, rel: CFrame }
type Copy = {
	character: Model,
	model: Model,
	torso: BasePart, -- (the real one)
	copyTorso: BasePart,
	pieces: { Piece },
	decals: { Decal },
	cf: CFrame, -- the copy torso's place...
	vel: Vector3, -- ...and how it moves
	spin: Vector3,
	sample: { cf: CFrame, vel: Vector3, spin: Vector3, at: number, ahead: number },
	launch: { at: number, from: Vector3 }?, -- (waiting for the body to leave the launch spot on this screen)
	slow: number, -- seconds all but still
	endAt: number?, -- settling onto the body since
	tags: { [BillboardGui]: Instance }, -- tags moved onto the copy -> their real part
	pointer: ObjectValue?, -- (your own body: the camera follows the copy)
}
local copies: { [Model]: Copy } = {}

local function on(): boolean
	local dev = if isStudio then workspace:GetAttribute("DevSmooth") else nil
	if typeof(dev) == "boolean" then
		return dev
	end
	return S.On == true
end

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

-- your game simulates this body itself (your own fall, the spawn drop): already smooth
local function mine(character: Model): boolean
	return character == player.Character and character:GetAttribute("RagdollSelf") == true
end

-- what a copy may not keep: anything that runs, sounds, moves or shows on its own
local STRIP = { "LuaSourceContainer", "Sound", "JointInstance", "Constraint", "ParticleEmitter", "Fire", "Smoke",
	"Sparkles", "Trail", "Beam", "BillboardGui", "ProximityPrompt", "ForceField", "Highlight", "WeldConstraint",
	"Animator", "AnimationController" }

local function strip(model: Model)
	for _, d in model:GetDescendants() do
		for _, class in STRIP do
			if d:IsA(class) then
				d:Destroy()
				break
			end
		end
	end
end

local function start(character: Model, torso: BasePart): Copy?
	-- every part and decal gets a number (on this screen only) so its twin in the copy can be found
	local reals: { BasePart } = {}
	local decals: { Decal } = {}
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(reals, d)
			d:SetAttribute("CopyIndex", #reals)
		end
	end
	local archivable = character.Archivable
	character.Archivable = true
	local ok, model = pcall(character.Clone, character)
	character.Archivable = archivable
	for _, part in reals do
		part:SetAttribute("CopyIndex", nil)
	end
	if not ok or not model then
		return nil
	end
	strip(model)
	local twins: { [number]: BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local index = d:GetAttribute("CopyIndex")
			d:SetAttribute("CopyIndex", nil)
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = true
			if typeof(index) == "number" then
				twins[index] = d
			end
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false
	end
	local pieces: { Piece } = {}
	local copyTorso: BasePart? = nil
	for index, real in reals do
		local twin = twins[index]
		if twin then
			table.insert(pieces, { real = real, copy = twin, rel = torso.CFrame:ToObjectSpace(real.CFrame) })
			if real == torso then
				copyTorso = twin
			end
		end
	end
	if not copyTorso then
		model:Destroy()
		return nil
	end
	for _, d in character:GetDescendants() do
		if d:IsA("Decal") then
			table.insert(decals, d)
		end
	end
	model.Name = "BodyCopy"
	model.Parent = folder
	local now = os.clock()
	local copy: Copy = {
		character = character,
		model = model,
		torso = torso,
		copyTorso = copyTorso,
		pieces = pieces,
		decals = decals,
		cf = torso.CFrame,
		vel = torso.AssemblyLinearVelocity,
		spin = torso.AssemblyAngularVelocity,
		sample = { cf = torso.CFrame, vel = torso.AssemblyLinearVelocity, spin = torso.AssemblyAngularVelocity, at = now, ahead = S.Ahead },
		launch = nil,
		slow = 0,
		endAt = nil,
		tags = {},
		pointer = nil,
	}
	if character == player.Character then
		local pointer = Instance.new("ObjectValue")
		pointer.Name = "SmoothTorso" -- (Ragdoll's camera follows this while it's there)
		pointer.Value = copyTorso
		pointer.Archivable = false
		pointer.Parent = character
		copy.pointer = pointer
	end
	return copy
end

local function finish(copy: Copy)
	copies[copy.character] = nil
	for _, piece in copy.pieces do
		piece.real.LocalTransparencyModifier = 0
	end
	for _, decal in copy.decals do
		decal.LocalTransparencyModifier = 0
	end
	for gui, real in copy.tags do
		if gui.Adornee and gui.Adornee:IsDescendantOf(copy.model) then
			gui.Adornee = if real.Parent then real else nil
		end
	end
	if copy.pointer then
		copy.pointer:Destroy()
	end
	copy.model:Destroy()
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

-- where the body should be now: the last update carried on along its arc; meeting something solid it slides along it
-- (as far from it as the body was, at most Clearance), and stops moving into it
local function predicted(copy: Copy, now: number): (Vector3, CFrame, Vector3)
	local sample = copy.sample
	local age = math.min(now - sample.at, sample.ahead)
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	local from = sample.cf.Position
	local to = from + sample.vel * age + gravity * (0.5 * age * age)
	local vel = sample.vel + gravity * age
	local move = to - from
	if move.Magnitude > 0.05 then
		rayParams.FilterDescendantsInstances = { copy.character, folder }
		local hit = workspace:Raycast(from, move, rayParams)
		if hit then
			local normal = hit.Normal
			local gap = math.clamp((from - hit.Position):Dot(normal), 0, S.Clearance)
			local rest = to - hit.Position
			local along = rest - normal * rest:Dot(normal)
			local slideFrom = hit.Position + normal * gap
			to = slideFrom + along
			if along.Magnitude > 0.05 then
				local wall = workspace:Raycast(slideFrom, along, rayParams)
				if wall then
					to = wall.Position + wall.Normal * math.min(S.Clearance, 0.5)
				end
			end
			local into = vel:Dot(normal)
			if into < 0 then
				vel -= normal * into
			end
		end
	end
	local spin = sample.spin
	local turn = if spin.Magnitude > 1e-3 then CFrame.fromAxisAngle(spin.Unit, spin.Magnitude * age) else CFrame.identity
	local rotation = turn * sample.cf.Rotation
	return to, rotation, vel
end

local function step(copy: Copy, dt: number, now: number)
	local torso = copy.torso
	local real = torso.CFrame
	local launch = copy.launch
	if launch and ((real.Position - launch.from).Magnitude > S.LaunchWait or now - launch.at > S.LaunchHold) then
		copy.launch = nil -- (the body has left the thrower's arms on this screen: its updates count again)
		launch = nil
	end
	-- a new update from the network: the body moved on this screen
	if not launch and torso.ReceiveAge > 0 and ((real.Position - copy.sample.cf.Position).Magnitude > 1e-4
		or not real.Rotation:FuzzyEq(copy.sample.cf.Rotation, 1e-5)) then
		copy.sample = { cf = real, vel = torso.AssemblyLinearVelocity, spin = torso.AssemblyAngularVelocity, at = now, ahead = S.Ahead }
	end
	local speed = if launch then copy.sample.vel.Magnitude else torso.AssemblyLinearVelocity.Magnitude
	copy.slow = if speed < S.EndSpeed then copy.slow + dt else 0
	if not copy.endAt and copy.slow >= S.EndHold then
		copy.endAt = now
	elseif copy.endAt and speed > S.StartSpeed then
		copy.endAt = nil -- (sent flying again)
	end
	local settling = if copy.endAt then math.clamp((now - copy.endAt) / S.Blend, 0, 1) else 0
	if settling >= 1 then
		finish(copy)
		return
	end
	local targetPos, targetRot, targetVel = predicted(copy, now)
	-- carry on as it was moving, then ease toward where the body should be (faster while settling onto it)
	local follow = S.Follow + settling * 40
	local ease = 1 - math.exp(-follow * dt)
	local pos = copy.cf.Position + copy.vel * dt
	local rot = copy.cf.Rotation
	if copy.spin.Magnitude > 1e-3 then
		rot = CFrame.fromAxisAngle(copy.spin.Unit, copy.spin.Magnitude * dt) * rot
	end
	pos = pos:Lerp(targetPos, ease)
	rot = rot:Lerp(targetRot, ease)
	copy.vel = copy.vel:Lerp(targetVel, ease)
	copy.spin = copy.spin:Lerp(copy.sample.spin, ease)
	if (pos - targetPos).Magnitude > S.MaxGap then
		pos, rot = targetPos, targetRot -- (teleported: jump there)
		copy.vel = targetVel
	end
	if settling > 0 then
		-- the last stretch lands exactly on the body
		pos = pos:Lerp(real.Position, settling)
		rot = rot:Lerp(real.Rotation, settling)
	end
	copy.cf = CFrame.new(pos) * rot
	-- arms, legs and the rest: the body's own pose around its torso, eased
	local poseEase = 1 - math.exp(-(S.Pose + settling * 40) * dt)
	local parts, frames = {}, {}
	for _, piece in copy.pieces do
		if piece.real.Parent then
			piece.rel = piece.rel:Lerp(real:ToObjectSpace(piece.real.CFrame), poseEase)
			table.insert(parts, piece.copy)
			table.insert(frames, copy.cf * piece.rel)
		end
		piece.real.LocalTransparencyModifier = 1
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, decal in copy.decals do
		decal.LocalTransparencyModifier = 1
	end
end

-- tags, stars and pop-ups pinned to the body (on this screen) go on the copy while it's there
local function moveTags()
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("BillboardGui") and gui.Adornee then
			local adornee = gui.Adornee
			local character = adornee.Parent
			local copy = character and copies[character :: Model]
			if copy and adornee:IsA("BasePart") then
				for _, piece in copy.pieces do
					if piece.real == adornee then
						copy.tags[gui] = adornee
						gui.Adornee = piece.copy
						break
					end
				end
			end
		end
	end
end

-- a throw: fly its exact arc at once (a new copy, or the one already flying)
ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Launch").OnClientEvent:Connect(function(character, cf, velocity, spin)
	if typeof(character) ~= "Instance" or not character:IsA("Model") or typeof(cf) ~= "CFrame"
		or typeof(velocity) ~= "Vector3" or typeof(spin) ~= "Vector3" or not on() or mine(character) then
		return
	end
	local copy = copies[character]
	if not copy then
		local torso = torsoOf(character)
		copy = torso and start(character, torso) or nil
		if not copy then
			return
		end
		copies[character] = copy
	end
	local now = os.clock()
	copy.sample = { cf = cf, vel = velocity, spin = spin, at = now, ahead = S.LaunchAhead }
	copy.launch = { at = now, from = copy.torso.Position }
	copy.endAt = nil
	copy.slow = 0
end)

RunService:BindToRenderStep("BodyCopy", Enum.RenderPriority.Camera.Value - 2, function(dt: number)
	local now = os.clock()
	local enabled = on()
	for character, copy in copies do
		if not enabled or not character.Parent or not copy.torso.Parent or not character:GetAttribute("Ragdolled")
			or mine(character) or character:GetAttribute("Carried") then
			finish(copy)
		end
	end
	if not enabled then
		return
	end
	for _, character in CollectionService:GetTagged("Ragdolled") do
		if character:IsA("Model") and not copies[character] and character:IsDescendantOf(workspace)
			and not mine(character) and not character:GetAttribute("Carried") then
			local torso = torsoOf(character)
			if torso and not torso.Anchored and torso.AssemblyLinearVelocity.Magnitude > S.StartSpeed then
				local copy = start(character, torso)
				if copy then
					copies[character] = copy
				end
			end
		end
	end
	for _, copy in copies do
		step(copy, dt, now)
	end
	moveTags()
end)
