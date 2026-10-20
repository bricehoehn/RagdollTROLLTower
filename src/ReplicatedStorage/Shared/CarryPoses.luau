-- Carry poses, made in code (no uploaded animations). Each pose says where the carried player sits relative to the
-- carrier (the server welds them there) and how both bodies' joints bend over time (every client applies this to
-- every character, after Roblox's own animations, on server time so all players see the same moment; the server
-- poses the carried body too, so a throw starts from the pose everyone saw). R15 only; R6 bodies are carried in
-- their default pose.
-- Offset: the carried body's root relative to the carrier's HumanoidRootPart (standing pose). Torso = true: the body
-- is welded to the carrier's UpperTorso instead, so it moves with the arms when the walk animation bobs the torso.
-- Joint angles: degrees, applied as CFrame.fromEulerAnglesYXZ(x, y, z) in the joint's parent frame:
--   x > 0 swings a limb forward (arms up in front, legs up in front); elbows x > 0 curl the forearm, knees x < 0
--   bend the knee; z swings sideways (left arm out = negative z, right arm out = positive z); y twists / yaws.
--   Torso joints (Root, Waist, Neck): x > 0 leans back / tips the head back, x < 0 leans forward.
--   An optional 4th-6th number moves the joint (studs, the parent part's axes): e.g. Root { x, 0, 0, 0, -0.3, 0 } drops
--   the hips 0.3.
-- Lead: the carried body's part the hands hold; a throw pushes it first, so the body flies that end first (Server/Throw;
-- Brice, 2026-10-19: "thrown from where the hands are actually holding the player"). No Lead = a random tumble.
local CarryPoses = {}

-- the order the Animations menu lists them in; Classic is everyone's free default
CarryPoses.Order = { "Classic", "Piggyback", "Drag", "Barrel", "Overhead", "Hoverboard", "Pizza" }

-- how each pose is unlocked: Free, Pass (Shared/Store passes with Pose = name; Piggyback comes with the Starter
-- Pack) or Playtime (minutes played in this server; lost on leave; the SkipAnimation product unlocks the next one)
CarryPoses.Unlock = {
	Classic = { Kind = "Free" },
	Piggyback = { Kind = "Pass" },
	Drag = { Kind = "Pass" },
	Barrel = { Kind = "Pass" },
	Overhead = { Kind = "Pass" },
	Hoverboard = { Kind = "Playtime", Minutes = 25 },
	Pizza = { Kind = "Playtime", Minutes = 145 },
}

local rad = math.rad
local sin = math.sin

-- a frame at `pos` whose head points along `up` and whose face points along `look`
local function frame(pos: Vector3, up: Vector3, look: Vector3): CFrame
	local back = -look
	local right = up:Cross(back)
	return CFrame.fromMatrix(pos, right, up, back)
end

local function legsKick(t: number, speed: number, swing: number, base: number?)
	local b = base or 10
	return {
		LeftHip = { b + sin(t * speed) * swing, 0, -6 },
		RightHip = { b - sin(t * speed) * swing, 0, 6 },
		LeftKnee = { -25 - sin(t * speed + 1) * 20, 0, 0 },
		RightKnee = { -25 + sin(t * speed + 1) * 20, 0, 0 },
	}
end

local function merge(...: { [string]: { number } }): { [string]: { number } }
	local out = {}
	for _, part in { ... } do
		for k, v in part do
			out[k] = v
		end
	end
	return out
end

-- waving arms (both up, flapping)
local function armsFlail(t: number, speed: number)
	return {
		LeftShoulder = { 150 + sin(t * speed) * 25, 0, -25 + sin(t * speed * 0.7) * 15 },
		RightShoulder = { 150 - sin(t * speed) * 25, 0, 25 - sin(t * speed * 0.7) * 15 },
		LeftElbow = { 20 + sin(t * speed * 1.3) * 20, 0, 0 },
		RightElbow = { 20 - sin(t * speed * 1.3) * 20, 0, 0 },
	}
end

CarryPoses.Poses = {
	-- a big hug: lifted off the ground facing the carrier, kicking and waving
	Classic = {
		Torso = true,
		Lead = "Head", -- (held by the shoulders: head and shoulders first)
		Offset = frame(Vector3.new(0, 0.7, -1.75), Vector3.yAxis, Vector3.zAxis),
		Carrier = function(_t: number)
			return {
				LeftShoulder = { 78, -28, 0 },
				RightShoulder = { 78, 28, 0 },
				LeftElbow = { 35, 0, 0 },
				RightElbow = { 35, 0, 0 },
			}
		end,
		Target = function(t: number)
			return merge(armsFlail(t, 9), legsKick(t, 11, 30))
		end,
	},
	-- riding on the carrier's back, arms around their neck (the Starter Pack's exclusive)
	Piggyback = {
		Torso = true,
		Offset = frame(Vector3.new(0, 0.95, 1.25), Vector3.yAxis, -Vector3.zAxis),
		Carrier = function(_t: number)
			return {
				LeftShoulder = { -20, 0, -20 },
				RightShoulder = { -20, 0, 20 },
				LeftElbow = { 75, 0, 0 },
				RightElbow = { 75, 0, 0 },
			}
		end,
		Target = function(t: number)
			local bounce = sin(t * 9) * 6
			return {
				LeftShoulder = { 95 + bounce, 30, 0 },
				RightShoulder = { 95 - bounce, -30, 0 },
				LeftElbow = { 70, 0, 0 },
				RightElbow = { 70, 0, 0 },
				LeftHip = { 70, 0, -35 },
				RightHip = { 70, 0, 35 },
				LeftKnee = { -80 + bounce, 0, 0 },
				RightKnee = { -80 - bounce, 0, 0 },
				Neck = { 10, sin(t * 2) * 20, 0 },
			}
		end,
	},
	-- dragged on their back behind the carrier by the arms
	Drag = {
		Offset = frame(Vector3.new(0.7, -2.15, 3.35), Vector3.new(0, 0.42, -0.91).Unit, Vector3.new(0, 0.91, 0.42).Unit),
		Carrier = function(_t: number)
			return {
				RightShoulder = { -38, 0, 12 },
				RightElbow = { 5, 0, 0 },
			}
		end,
		Target = function(t: number)
			return merge({
				LeftShoulder = { 172, 0, -8 },
				RightShoulder = { 172, 0, 8 },
				LeftElbow = { 5, 0, 0 },
				RightElbow = { 5, 0, 0 },
				Neck = { -15 + sin(t * 3) * 10, sin(t * 2) * 25, 0 },
			}, legsKick(t, 7, 12, 0))
		end,
	},
	-- curled up in a ball and carried in front like a barrel
	Barrel = {
		Torso = true,
		Offset = frame(Vector3.new(0, 0.3, -2.2), Vector3.new(0, 0.5, 0.866).Unit, Vector3.new(0, 0.866, -0.5).Unit),
		Carrier = function(_t: number)
			return {
				LeftShoulder = { 62, -22, 0 },
				RightShoulder = { 62, 22, 0 },
				LeftElbow = { 55, 0, 0 },
				RightElbow = { 55, 0, 0 },
			}
		end,
		Target = function(t: number)
			local wiggle = sin(t * 10) * 8
			return {
				Waist = { -30, 0, 0 },
				Neck = { -25, 0, 0 },
				LeftHip = { 115 + wiggle, 0, -10 },
				RightHip = { 115 - wiggle, 0, 10 },
				LeftKnee = { -135, 0, 0 },
				RightKnee = { -135, 0, 0 },
				LeftShoulder = { 70, 0, 25 },
				RightShoulder = { 70, 0, -25 },
				LeftElbow = { 60 + wiggle, 0, 0 },
				RightElbow = { 60 - wiggle, 0, 0 },
			}
		end,
	},
	-- held flat above the carrier's head
	Overhead = {
		Torso = true,
		Offset = frame(Vector3.new(0, 4.1, 0), Vector3.xAxis, Vector3.yAxis),
		Carrier = function(_t: number)
			return {
				LeftShoulder = { 172, 0, -10 },
				RightShoulder = { 172, 0, 10 },
				LeftElbow = { 10, 0, 0 },
				RightElbow = { 10, 0, 0 },
			}
		end,
		Target = function(t: number)
			return merge(armsFlail(t, 12), legsKick(t, 13, 35, 0))
		end,
	},
	-- the carrier rides the carried player like a hoverboard
	Hoverboard = {
		Offset = frame(Vector3.new(0, -3.75, -0.2), -Vector3.zAxis, -Vector3.yAxis),
		CarrierHip = 1,
		Carrier = function(t: number)
			return {
				LeftShoulder = { 0, 0, -80 + sin(t * 4) * 8 },
				RightShoulder = { 0, 0, 80 + sin(t * 4 + 1) * 8 },
				Waist = { 0, 25, 0 },
			}
		end,
		Target = function(t: number)
			return {
				LeftShoulder = { 175, 0, -12 },
				RightShoulder = { 175, 0, 12 },
				LeftHip = { sin(t * 6) * 10, 0, -4 },
				RightHip = { -sin(t * 6) * 10, 0, 4 },
				Neck = { -35, 0, 0 },
			}
		end,
	},
	-- balanced flat on one hand like a pizza
	Pizza = {
		Torso = true,
		Offset = frame(Vector3.new(1.5, 4.3, 0.2), -Vector3.zAxis, Vector3.yAxis),
		Carrier = function(_t: number)
			return {
				RightShoulder = { 172, 0, 18 },
				RightElbow = { 15, 0, 0 },
				LeftShoulder = { 20, 0, -35 },
				LeftElbow = { 80, 0, 0 },
			}
		end,
		Target = function(t: number)
			return merge(armsFlail(t, 8), legsKick(t, 9, 25, 0))
		end,
	},
}

-- joint name -> CFrame for this moment
function CarryPoses.transforms(angles: { [string]: { number } }): { [string]: CFrame }
	local out = {}
	for joint, a in angles do
		local turn = CFrame.fromEulerAnglesYXZ(rad(a[1]), rad(a[2]), rad(a[3]))
		out[joint] = if a[4] then CFrame.new(a[4], a[5] or 0, a[6] or 0) * turn else turn
	end
	return out
end

function CarryPoses.get(name: string?)
	return CarryPoses.Poses[name or "Classic"] or CarryPoses.Poses.Classic
end

return CarryPoses
