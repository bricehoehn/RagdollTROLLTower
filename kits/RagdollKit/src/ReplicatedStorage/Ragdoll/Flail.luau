-- Flailing: a limp body flying through the air (faster than Config.Flail.MinSpeed) flails like someone scared out of
-- their wits (without it a falling body keeps its standing pose: nothing bends a body in free fall): arms flung up and
-- windmilling, legs kicking, head back. Each limb is pulled toward that moving pose by a soft
-- AlignOrientation between its two rig attachments (child part "FlailAlign", parent part "FlailTarget<joint>";
-- Config.Flail.Torque: enough to swing the limb, not enough to beat a hit or the joint's limits), so it stays a ragdoll.
-- Slower than Config.Flail.RelaxSpeed (landed, rolling to a stop): fully limp again (Flail.relax).
-- R15 with Roblox's joint upgrade (AnimationConstraint joints, the default); other rigs get spin waves instead.
-- Whoever simulates the body flails it: the server (RagdollServer) every limp body it simulates, your own game
-- (RagdollClient) your body while you're limp from your own fall (character attribute RagdollSelf).
local Config = require(script.Parent.Config)

local Flail = {}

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

-- joint angles in degrees { x, y, z } (x forward / up, z out to the side) -> joint name -> Transform CFrame
local function transforms(angles: { [string]: { number } }): { [string]: CFrame }
	local out = {}
	for joint, a in angles do
		out[joint] = CFrame.fromEulerAnglesYXZ(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
	end
	return out
end

-- the scared pose at wave time `t`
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
	local F = Config.Flail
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

-- back to fully limp (landed, got up, or someone else simulates the body now)
function Flail.relax(character: Model)
	for _, partName in JOINTS do
		local part = character:FindFirstChild(partName)
		local align = part and part:FindFirstChild("FlailAlign")
		if align and align:IsA("AlignOrientation") and align.Enabled then
			align.Enabled = false
		end
	end
end

-- one frame (call every Heartbeat while the body is limp; `phase` keeps each body's flailing its own)
function Flail.step(character: Model, phase: number, dt: number)
	local F = Config.Flail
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
	if not flailing then
		Flail.relax(character)
		return
	end
	if not character:FindFirstChild("UpperTorso") then
		spin(character, phase, dt)
		return
	end
	local pose = transforms(scared(os.clock() * F.Speed + phase))
	for name, partName in JOINTS do
		local limbAlign, a0, target = alignFor(character, name, partName)
		if limbAlign and a0 and target then
			target.CFrame = a0.CFrame * pose[name]
			limbAlign.MaxTorque = F.Torque
			limbAlign.Responsiveness = F.Response
			limbAlign.Enabled = true
		end
	end
end

return Flail
