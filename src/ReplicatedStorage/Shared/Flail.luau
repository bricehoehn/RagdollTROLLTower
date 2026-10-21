-- Flailing: a limp body flying through the air (faster than Flail.MinSpeed) flails like someone scared out of their
-- wits (Brice, 2026-10-13: "the arms and legs kind of swing like someone naturally would do as they fall ... while
-- also being ragdoll state"; before, a falling body kept its standing pose: nothing bends a body in free fall): arms
-- flung up and windmilling, legs kicking, head back. Each limb is pulled toward that moving pose by a soft
-- AlignOrientation between its two rig attachments (child part "FlailAlign", parent part "FlailTarget<joint>";
-- Flail.Torque: enough to swing the limb, not enough to beat a hit or the joint's limits), so it stays a ragdoll.
-- Slower than Flail.RelaxSpeed (landed, rolling to a stop): fully limp again (Flail.relax).
-- R15 with Roblox's joint upgrade (AnimationConstraint joints, the default); other rigs get spin waves instead.
-- Whoever simulates the body flails it: the server (Server/Ragdolls.luau) every limp body it simulates, your own game
-- (Falls.local.luau) your body while you're limp from your own fall (Ragdoll RagdollSelf).
local CarryPoses = require(script.Parent.CarryPoses)
local GameConfig = require(script.Parent.GameConfig)

local Flail = {}

local isStudio = game:GetService("RunService"):IsStudio()

-- which look (GameConfig.Flail.Style; Studio: workspace attribute DevFlail overrides it, to compare live)
local function styleOf(): string
	local dev = if isStudio then workspace:GetAttribute("DevFlail") else nil
	return if typeof(dev) == "string" then dev else GameConfig.Flail.Style
end

-- Wind: how much air each part catches (the torso none: it takes the push back)
local DRAG = {
	LeftHand = 1, RightHand = 1, LeftFoot = 1, RightFoot = 1,
	LeftLowerArm = 0.8, RightLowerArm = 0.8, LeftLowerLeg = 0.8, RightLowerLeg = 0.8,
	LeftUpperArm = 0.6, RightUpperArm = 0.6, LeftUpperLeg = 0.6, RightUpperLeg = 0.6,
	Head = 0.3,
}

-- joint -> the part it moves (the joint upgrade puts each AnimationConstraint in that part, named like the joint)
local JOINTS = {
	LeftShoulder = "LeftUpperArm",
	RightShoulder = "RightUpperArm",
	LeftElbow = "LeftLowerArm",
	RightElbow = "RightLowerArm",
	LeftHip = "LeftUpperLeg",
	RightHip = "RightUpperLeg",
	LeftKnee = "LeftLowerLeg",
	RightKnee = "RightLowerLeg",
	Neck = "Head",
	Waist = "UpperTorso",
}

-- (other rigs: each limb's spin eased toward a wave)
local LIMBS = { "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

-- the scared pose at wave time `t` (joint angles as in Shared/CarryPoses: x forward / up, z out to the side)
local function scared(t: number): { [string]: { number } }
	local s = math.sin
	return {
		LeftShoulder = { 115 + 45 * s(t), 0, -35 + 25 * s(t * 1.3 + 1) },
		RightShoulder = { 115 + 45 * s(t + 2.6), 0, 35 - 25 * s(t * 1.3 + 2.9) },
		LeftElbow = { 30 + 25 * s(t * 1.7), 0, 0 },
		RightElbow = { 30 + 25 * s(t * 1.7 + 1.1), 0, 0 },
		LeftHip = { 25 + 35 * s(t * 1.2 + 0.8), 0, -12 },
		RightHip = { 25 - 35 * s(t * 1.2 + 0.8), 0, 12 },
		LeftKnee = { -35 - 25 * s(t * 1.2 + 2), 0, 0 },
		RightKnee = { -35 + 25 * s(t * 1.2 + 2), 0, 0 },
		Neck = { 20, 0, 0 }, -- (head back)
		Waist = { 6 * s(t * 0.9), 0, 0 },
	}
end

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

-- the limb's pull toward the pose (made the first time, then switched on and off)
local function alignFor(character: Model, name: string, partName: string): (AlignOrientation?, Attachment?, Attachment?)
	local part = character:FindFirstChild(partName)
	local joint = part and part:FindFirstChild(name)
	if not joint or not joint:IsA("AnimationConstraint") then
		return nil
	end
	local a0, a1 = joint.Attachment0, joint.Attachment1
	local parent = a0 and a0.Parent
	if not a0 or not a1 or not parent or not parent:IsA("BasePart") then
		return nil
	end
	local align = (part :: BasePart):FindFirstChild("FlailAlign") :: AlignOrientation?
	local target = parent:FindFirstChild("FlailTarget" .. name) :: Attachment?
	if not align or not target then
		target = Instance.new("Attachment")
		target.Name = "FlailTarget" .. name
		target.CFrame = a0.CFrame
		target.Parent = parent
		align = Instance.new("AlignOrientation")
		align.Name = "FlailAlign"
		align.Mode = Enum.OrientationAlignmentMode.TwoAttachment
		align.Attachment0 = a1
		align.Attachment1 = target
		align.ReactionTorqueEnabled = true -- (the parent takes the push back: the body doesn't spin itself)
		align.Enabled = false
		align.Parent = part
	end
	return align, a0, target
end

-- other rigs: each limb's spin eased toward a wave
local function spin(character: Model, phase: number, dt: number)
	local F = GameConfig.Flail
	local t = os.clock()
	local ease = 1 - math.exp(-dt * 6)
	for i, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local p = phase + i * 1.7
			local wave = Vector3.new(math.sin(t * 7 + p), math.sin(t * 9 + p * 1.3), math.sin(t * 8 + p * 0.7))
			limb.AssemblyAngularVelocity = limb.AssemblyAngularVelocity:Lerp(wave * F.Spin, ease)
		end
	end
end

-- Wind: the air pushes on each limb against its own motion (speed squared), so arms and legs trail up behind a
-- falling body and flutter; the torso gets the same push back, so the body falls exactly as fast as without it. The
-- push back lands where the air pushes on average (the pushes are near enough parallel), so the air can't turn the body
-- either: at the torso's middle the legs out-caught the head and arms and every drop turned head first (Brice,
-- 2026-10-21: "wind looked better beside it making it turn head first")
local function isLeg(name: string): boolean
	return string.find(name, "Leg") ~= nil or string.find(name, "Foot") ~= nil
end

local function wind(character: Model, phase: number, dt: number, legShare: number?, cap: number?)
	local F = GameConfig.Flail
	local torso = torsoOf(character)
	if not torso then
		return
	end
	local total = Vector3.zero
	local at, weight = Vector3.zero, 0
	local t = os.clock()
	for name, share in DRAG do
		local part = character:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			local v = part.AssemblyLinearVelocity
			local speed = v.Magnitude
			if speed > 1 then
				local dir = v / speed
				local side = dir:Cross(Vector3.yAxis)
				if side.Magnitude < 0.1 then
					side = dir:Cross(Vector3.xAxis)
				end
				side = side.Unit * math.sin(t * 11 + phase + share * 7)
				local s = if legShare and isLeg(name) then share * legShare else share
				local felt = math.min(speed, cap or math.huge)
				local push = (-dir + side * F.Wobble) * (F.Drag * s * felt * felt * part:GetMass() * dt)
				part:ApplyImpulse(push)
				total += push
				local m = push.Magnitude
				at += part.Position * m
				weight += m
			end
		end
	end
	if weight > 0 then
		torso:ApplyImpulseAtPosition(-total, at / weight)
	end
end

-- Natural: the joints almost loose while flying (each socket's own friction kept in attribute FlailFriction and put
-- back on landing, unless something else changed it meanwhile, e.g. the ragdoll ending)
local function loosen(character: Model, on: boolean)
	local F = GameConfig.Flail
	for _, d in character:GetDescendants() do
		if d:IsA("BallSocketConstraint") then
			local kept = d:GetAttribute("FlailFriction")
			local loose = if d.Parent and isLeg(d.Parent.Name) then F.LegFriction else F.Friction
			if on and kept == nil then
				d:SetAttribute("FlailFriction", d.MaxFrictionTorque)
				d.MaxFrictionTorque = loose
			elseif not on and kept ~= nil then
				if d.MaxFrictionTorque == loose then
					d.MaxFrictionTorque = kept
				end
				d:SetAttribute("FlailFriction", nil)
			end
		end
	end
end

-- Natural: the body turns over slowly, on an axis that drifts, the limbs swinging after it
local function tumble(character: Model, phase: number, dt: number)
	local F = GameConfig.Flail
	local torso = torsoOf(character)
	if not torso then
		return
	end
	local t = os.clock() * 0.6 + phase
	local axis = Vector3.new(math.sin(t), math.sin(t * 0.8 + 2.1), math.sin(t * 0.7 + 4.2))
	if axis.Magnitude < 0.2 then
		return
	end
	local want = axis.Unit * F.Tumble
	torso.AssemblyAngularVelocity = torso.AssemblyAngularVelocity:Lerp(want, 1 - math.exp(-F.TumbleEase * dt))
end

-- Natural: each flying body's last speed and when it last hit something (gone with the body). A hit = suddenly
-- slower along the way it was going (a throw or a knock speeds it up instead)
local hits: { [Model]: { velocity: Vector3, seen: number, at: number } } = {}

local function hitSomething(character: Model, torso: BasePart): boolean
	local F = GameConfig.Flail
	local v = torso.AssemblyLinearVelocity
	local hit = hits[character]
	if not hit then
		hit = { velocity = v, seen = os.clock(), at = -math.huge }
		hits[character] = hit
		character.Destroying:Once(function()
			hits[character] = nil
		end)
	end
	local before = hit.velocity
	if os.clock() - hit.seen < 0.2 and before.Magnitude > F.Impact and (v - before):Dot(before.Unit) < -F.Impact then
		hit.at = os.clock()
	end
	hit.velocity = v
	hit.seen = os.clock()
	return os.clock() - hit.at < F.ImpactHold
end

-- back to fully limp (landed, got up, or someone else simulates the body now)
function Flail.relax(character: Model)
	for _, partName in JOINTS do
		local part = character:FindFirstChild(partName)
		local align = part and part:FindFirstChild("FlailAlign")
		if align and align:IsA("AlignOrientation") and align.Enabled then
			align.Enabled = false
		end
	end
	local head = character:FindFirstChild("Head")
	local neck = head and head:FindFirstChild("NeckBallSocket")
	if neck and neck:GetAttribute("FlailFriction") ~= nil then
		loosen(character, false)
	end
end

-- one frame (call every Heartbeat while the body is limp; `phase` keeps each body's flailing its own)
function Flail.step(character: Model, phase: number, dt: number)
	local F = GameConfig.Flail
	local torso = torsoOf(character)
	if not torso then
		return
	end
	local speed = torso.AssemblyLinearVelocity.Magnitude
	local head = character:FindFirstChild("Head")
	local align = head and head:FindFirstChild("FlailAlign")
	local flailing = align ~= nil and (align :: AlignOrientation).Enabled
	if speed > F.MinSpeed then
		flailing = true
	elseif speed < F.RelaxSpeed then
		flailing = false
	end
	local style = styleOf()
	if style == "Natural" then
		local neck = head and head:FindFirstChild("NeckBallSocket")
		local loose = neck ~= nil and neck:GetAttribute("FlailFriction") ~= nil
		if speed > F.MinSpeed then
			loose = true
		elseif speed < F.RelaxSpeed then
			loose = false
		end
		if hitSomething(character, torso) then
			loose = false
		end
		wind(character, phase, dt, F.LegDrag, F.DragCap) -- (always: at a crawl the air does next to nothing)
		if loose and neck then
			if neck:GetAttribute("FlailFriction") == nil then
				loosen(character, true)
			end
			tumble(character, phase, dt)
		else
			Flail.relax(character)
		end
		return
	end
	if style == "Wind" then
		Flail.relax(character)
		wind(character, phase, dt) -- (always: at a crawl the air does next to nothing)
		return
	end
	if not flailing then
		Flail.relax(character)
		return
	end
	if not character:FindFirstChild("UpperTorso") then
		spin(character, phase, dt)
		return
	end
	local loose = style == "Loose"
	local pose = CarryPoses.transforms(scared(os.clock() * (if loose then F.LooseSpeed else F.Speed) + phase))
	for name, partName in JOINTS do
		local limbAlign, a0, target = alignFor(character, name, partName)
		if limbAlign and a0 and target then
			target.CFrame = a0.CFrame * pose[name]
			limbAlign.MaxTorque = if loose then F.LooseTorque else F.Torque
			limbAlign.Responsiveness = if loose then F.LooseResponse else F.Response
			limbAlign.Enabled = true
		end
	end
end

return Flail
