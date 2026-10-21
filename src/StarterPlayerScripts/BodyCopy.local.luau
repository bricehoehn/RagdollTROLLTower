-- Smooth limp bodies on your screen (Brice, 2026-10-21: a thrown body looked "suuuper jitery" live; picked "3", the
-- smooth copy; then "what is the best way to make both the viewer and the person being ragdolled have the best
-- experience ... no jitter, clean ragdolling": "sure do it"). A limp body your game doesn't simulate reaches your
-- screen in network steps: it stands still for a few frames, then jumps (measured in Studio with the noob: ~0.25 s
-- still, a 4.8-stud jump, then ~16 Hz pulses; lying still it wobbles). So while any body is limp and your game doesn't
-- simulate it (every thrown or knocked body, your own included: the server keeps those until they get up; anyone
-- else's own fall), your game hides it and shows a look-alike copy (anchored, collides with nothing, only on your
-- screen) that plays the body's updates back a little late (Delay), gliding between them instead of guessing ahead:
-- each update is placed on a timeline by how far the body moved and how fast it was going (updates come in bursts,
-- so when they arrive says little), and the copy's clock runs at that pace, a little faster or slower to keep Delay
-- behind the newest one (CatchUp). Past the newest update (a long gap) it carries on along the body's arc (its speed
-- and spin, plus gravity; meeting a wall or the floor it slides along it, never through) for at most Ahead. Arms and
-- legs play the body's pose the same way, eased (Pose). Head tags, stars and pop-ups move onto it, and your camera
-- follows it while it's your own body. Once the body is frozen at rest (Ragdoll RestFreeze: the server anchors it,
-- the same still pose on every screen) the copy settles onto it over Blend and the real body shows again. A throw
-- (remote Launch: the torso's place, velocity and spin as the server launched it) starts the timeline at once on that
-- exact arc, and updates are ignored until the body has left the launch spot on your screen (Brice, 2026-10-21:
-- "they get thrown, fall, then randomly fling again": the body still sat in the thrower's arms here). Updates from
-- your own game's physics (torso ReceiveAge 0: the thrower's game still moving a body it just let go of) never count.
-- The server still decides everything: the copy is only a picture. GameConfig.Smooth.On; Studio: workspace attribute
-- DevSmooth = false shows the real ones.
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
type Sample = { t: number, cf: CFrame, vel: Vector3, spin: Vector3, rels: { CFrame } }
type Copy = {
	character: Model,
	model: Model,
	torso: BasePart, -- (the real one)
	copyTorso: BasePart,
	pieces: { Piece },
	decals: { Decal },
	samples: { Sample }, -- the body's updates on their timeline (oldest first)
	count: number, -- updates since the start or the launch
	clock: number, -- where on that timeline the copy shows the body
	arrived: number, -- when the last update came (os.clock)
	began: number, -- when the timeline's 0 was (os.clock: the start or the launch)
	seen: CFrame, -- the torso as this screen last had it
	launch: { at: number, from: Vector3 }?, -- (waiting for the body to leave the launch spot on this screen)
	launched: boolean, -- the timeline started at a launch: its clock runs in real time until updates come
	cf: CFrame, -- the copy torso's place...
	vel: Vector3, -- ...and how it moves
	spin: Vector3,
	endAt: number?, -- settling onto the frozen body since
	tags: { [BillboardGui]: Instance }, -- tags moved onto the copy -> their real part
	pointer: ObjectValue?, -- (your own body: the camera follows the copy)
	shown: { humanoid: Humanoid, copy: Humanoid, name: Enum.HumanoidDisplayDistanceType,
		health: Enum.HumanoidHealthDisplayType }?,
	-- the real body's name and health bar, moved onto the copy (put back at the end)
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

-- every piece's place around the torso, as the body has it now
local function relsOf(pieces: { Piece }, torsoCf: CFrame): { CFrame }
	local rels = {}
	for i, piece in pieces do
		rels[i] = torsoCf:ToObjectSpace(piece.real.CFrame)
	end
	return rels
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
	-- Roblox's name and health bar over the head go on the copy: on the hidden body the name stayed at the thrower's
	-- arms, then hopped about the flying copy in network steps (Brice's live clip, 2026-10-21: "a flicker as u throw
	-- them"). Never your own (Roblox doesn't show it to you; on the copy it would)
	local realHumanoid = character:FindFirstChildOfClass("Humanoid")
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local shown = nil
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false
		if realHumanoid and character ~= player.Character then
			shown = { humanoid = realHumanoid, copy = humanoid, name = realHumanoid.DisplayDistanceType,
				health = realHumanoid.HealthDisplayType }
			humanoid.DisplayDistanceType = realHumanoid.DisplayDistanceType
			humanoid.HealthDisplayType = realHumanoid.HealthDisplayType
			realHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			realHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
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
	local first: Sample = { t = 0, cf = torso.CFrame, vel = torso.AssemblyLinearVelocity,
		spin = torso.AssemblyAngularVelocity, rels = relsOf(pieces, torso.CFrame) }
	local copy: Copy = {
		character = character,
		model = model,
		torso = torso,
		copyTorso = copyTorso,
		pieces = pieces,
		decals = decals,
		samples = { first },
		count = 1,
		clock = -S.Delay, -- (holds this first look for Delay while updates gather)
		arrived = now,
		began = now,
		seen = torso.CFrame,
		launch = nil,
		launched = false,
		cf = torso.CFrame,
		vel = first.vel,
		spin = first.spin,
		endAt = nil,
		tags = {},
		pointer = nil,
		shown = shown,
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
	local shown = copy.shown
	if shown and shown.humanoid.Parent then
		shown.humanoid.DisplayDistanceType = shown.name
		shown.humanoid.HealthDisplayType = shown.health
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

-- a new update: on the timeline after the last one, by how far the body moved at the faster of its two speeds (when
-- it arrived says little: updates come in bursts; hitting the floor, the body covered that stretch at the speed it
-- came in with: the average made landings drift down in slow motion); slow, by when it arrived. Each one also nudges
-- the timeline toward real time (Drift), or a body sliding along a wall, its speed saying little about how far it
-- went, fell up to ~0.35 s behind
local function addSample(copy: Copy, cf: CFrame, vel: Vector3, spin: Vector3, now: number)
	local samples = copy.samples
	local last = samples[#samples]
	local speed = math.max(last.vel.Magnitude, vel.Magnitude)
	local gap = if speed > S.TimeBySpeed
		then (cf.Position - last.cf.Position).Magnitude / speed
		else now - copy.arrived
	gap += ((now - copy.began) - last.t) * S.Drift
	table.insert(samples, { t = last.t + math.clamp(gap, 1 / 240, 0.5), cf = cf, vel = vel, spin = spin,
		rels = relsOf(copy.pieces, cf) })
	copy.arrived = now
	copy.count += 1
	-- forget what the copy has passed (one stays behind it to glide from)
	while #samples > 2 and samples[2].t <= copy.clock do
		table.remove(samples, 1)
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

-- past the newest update: carried on along its arc for `age`; meeting something solid it slides along it (as far
-- from it as the body was, at most Clearance), and stops moving into it
local function predict(copy: Copy, sample: Sample, age: number): (Vector3, CFrame, Vector3)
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
	return to, turn * sample.cf.Rotation, vel
end

-- the body at `clock` on its timeline: between two updates it glides (a curve through both with their speeds, which
-- follows a throw's arc), past the newest one it carries on (predict)
local function stateAt(copy: Copy, clock: number): (Vector3, CFrame, Vector3, Vector3, { CFrame })
	local samples = copy.samples
	local first = samples[1]
	if clock <= first.t then
		return first.cf.Position, first.cf.Rotation, Vector3.zero, Vector3.zero, first.rels -- (held there: still)
	end
	for i = 1, #samples - 1 do
		local a, b = samples[i], samples[i + 1]
		if clock < b.t then
			local span = b.t - a.t
			local s = (clock - a.t) / span
			local pos
			if math.max(a.vel.Magnitude, b.vel.Magnitude) > S.TimeBySpeed then
				local s2, s3 = s * s, s * s * s
				pos = a.cf.Position * (2 * s3 - 3 * s2 + 1) + a.vel * (span * (s3 - 2 * s2 + s))
					+ b.cf.Position * (3 * s2 - 2 * s3) + b.vel * (span * (s3 - s2))
			else
				pos = a.cf.Position:Lerp(b.cf.Position, s)
			end
			local rels = {}
			for k, rel in a.rels do
				rels[k] = rel:Lerp(b.rels[k] or rel, s)
			end
			return pos, a.cf.Rotation:Lerp(b.cf.Rotation, s), a.vel:Lerp(b.vel, s), a.spin:Lerp(b.spin, s), rels
		end
	end
	local last = samples[#samples]
	local ahead = if copy.launched and copy.count == 1 then S.LaunchAhead else S.Ahead
	local pos, rot, vel = predict(copy, last, math.min(clock - last.t, ahead))
	return pos, rot, vel, last.spin, last.rels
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
	if torso.ReceiveAge > 0 and not launch and not torso.Anchored
		and ((real.Position - copy.seen.Position).Magnitude > 1e-4 or not real.Rotation:FuzzyEq(copy.seen.Rotation, 1e-5)) then
		addSample(copy, real, torso.AssemblyLinearVelocity, torso.AssemblyAngularVelocity, now)
	end
	copy.seen = real
	-- frozen at rest (the same still pose on every screen): settle onto it; moving again: play on
	if torso.Anchored and not copy.endAt then
		copy.endAt = now
	elseif not torso.Anchored and copy.endAt then
		copy.endAt = nil
	end
	local settling = if copy.endAt then math.clamp((now - copy.endAt) / S.Blend, 0, 1) else 0
	if settling >= 1 then
		finish(copy)
		return
	end
	-- the clock: Delay behind the newest update, a little faster or slower to stay there (from a launch: real time
	-- until updates come); far behind (a burst after a long gap): jump to it
	local newest = copy.samples[#copy.samples].t
	local rate = 1
	if not copy.launched or copy.count >= 3 then
		local behind = newest - S.Delay - copy.clock
		if behind > S.MaxBehind then
			copy.clock = newest - S.Delay
			behind = 0
		end
		rate = 1 + math.clamp(behind * S.CatchUp, -S.Slower, S.Faster)
	end
	copy.clock += dt * rate
	local targetPos, targetRot, targetVel, targetSpin, rels = stateAt(copy, copy.clock)
	if settling > 0 then
		-- the last stretch lands exactly on the frozen body
		targetPos = targetPos:Lerp(real.Position, settling)
		targetRot = targetRot:Lerp(real.Rotation, settling)
	end
	-- move as the timeline moves, then ease onto its place (gently once slow: a body lying there arrives with network
	-- wobble). Its own momentum would carry it on past a wall the timeline stopped at, then pull it back
	local speed = math.max(targetVel.Magnitude, copy.vel.Magnitude)
	local follow = S.FollowSlow + (S.Follow - S.FollowSlow) * math.clamp(speed / S.FastSpeed, 0, 1)
	local ease = 1 - math.exp(-(follow + settling * 40) * dt)
	local pos = copy.cf.Position + targetVel * dt
	local rot = copy.cf.Rotation
	if targetSpin.Magnitude > 1e-3 then
		rot = CFrame.fromAxisAngle(targetSpin.Unit, targetSpin.Magnitude * dt) * rot
	end
	pos = pos:Lerp(targetPos, ease)
	rot = rot:Lerp(targetRot, ease)
	copy.vel = targetVel
	copy.spin = targetSpin
	if (pos - targetPos).Magnitude > S.MaxGap then
		pos, rot = targetPos, targetRot -- (teleported: jump there)
		copy.vel = targetVel
	end
	copy.cf = CFrame.new(pos) * rot
	-- arms, legs and the rest: the timeline's pose around the torso, eased
	local poseEase = 1 - math.exp(-(S.Pose + settling * 40) * dt)
	local parts, frames = {}, {}
	for i, piece in copy.pieces do
		if piece.real.Parent then
			local rel = rels[i] or piece.rel
			if settling > 0 then
				rel = rel:Lerp(real:ToObjectSpace(piece.real.CFrame), settling)
			end
			piece.rel = piece.rel:Lerp(rel, poseEase)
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

-- a throw: its exact arc starts the timeline at once (a new copy, or the one already showing the body)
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
	copy.samples = { { t = 0, cf = cf, vel = velocity, spin = spin, rels = relsOf(copy.pieces, copy.torso.CFrame) } }
	copy.count = 1
	copy.clock = 0 -- (not Delay behind: it would sit still in the thrower's arms that long)
	copy.launched = true
	copy.arrived = now
	copy.began = now
	copy.launch = { at = now, from = copy.torso.Position }
	copy.endAt = nil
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
			if torso and not torso.Anchored then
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

-- the real body stays hidden behind its copy: Roblox's camera script sets your own body's see-through each time its
-- parts change (the frame you're thrown it showed both), after the step above
RunService:BindToRenderStep("BodyCopyHide", Enum.RenderPriority.Camera.Value + 1, function()
	for _, copy in copies do
		for _, piece in copy.pieces do
			piece.real.LocalTransparencyModifier = 1
		end
		for _, decal in copy.decals do
			decal.LocalTransparencyModifier = 1
		end
		local shown = copy.shown
		if shown then
			shown.copy.MaxHealth = shown.humanoid.MaxHealth -- (its health bar, lava and all)
			shown.copy.Health = shown.humanoid.Health
		end
	end
end)
