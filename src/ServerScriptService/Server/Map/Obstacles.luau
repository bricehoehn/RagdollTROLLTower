-- Obstacle legs. A leg runs along a straight lane from its start (s = 0, top surface y = 0) to its end
-- (s = Length, y = Rise); the solid platforms at both ends belong to the tower. Lane coordinates:
-- s along the lane, x sideways (stay within +-LANE_HALF), y up.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local OB = MapConfig.Obstacles
local HALF = MapConfig.LANE_HALF

local Obstacles = {}

-- info: Origin (Vector3, lane start on the top surface), Fwd (unit, flat), Length, Rise, Parent, Hue,
-- Difficulty (0 = first floor, 1 = last), Rng (Random)
function Obstacles.lane(info)
	local o, f = info.Origin, info.Fwd
	local r = f:Cross(Vector3.yAxis)
	local L = {
		fwd = f,
		length = info.Length,
		rise = info.Rise,
		parent = info.Parent,
		hue = info.Hue,
		d = info.Difficulty,
		rng = info.Rng,
	}
	function L.pos(s, x, y)
		return o + f * s + r * x + Vector3.new(0, y, 0)
	end
	-- lane-aligned frame at a lane point (part Z runs along the lane)
	function L.cf(s, x, y)
		return CFrame.fromMatrix(L.pos(s, x, y), r, Vector3.yAxis)
	end
	-- block whose top-surface center is at (s, x, top): w across, h tall, len along the lane
	function L.block(w, h, len, s, x, top, props)
		props = props or {}
		props.Size = Vector3.new(w, h, len)
		props.CFrame = L.cf(s, x, top - h / 2)
		props.Parent = props.Parent or L.parent
		if props.Paint == nil and props.Color == nil then
			props.Paint = { L.hue }
		end
		return Make.part(props)
	end
	-- plank whose top surface runs straight from lane point a to b ({s, x, y})
	function L.span(a, b, w, h, props)
		props = props or {}
		local pa, pb = L.pos(a[1], a[2], a[3]), L.pos(b[1], b[2], b[3])
		local cf = CFrame.lookAt((pa + pb) / 2, pb)
		props.Size = Vector3.new(w, h, (pb - pa).Magnitude)
		props.CFrame = cf * CFrame.new(0, -h / 2, 0)
		props.Parent = props.Parent or L.parent
		if props.Paint == nil and props.Color == nil then
			props.Paint = { L.hue }
		end
		return Make.part(props)
	end
	-- thin part lying on a span's top surface at lane distance s (stripes, lava strips)
	function L.onSpan(plank, s, w, len, props)
		local t = s / L.length * plank.Size.Z
		props = props or {}
		props.Size = Vector3.new(w, 0.4, len)
		props.CFrame = plank.CFrame * CFrame.new(0, plank.Size.Y / 2 + 0.15, plank.Size.Z / 2 - t)
		props.Parent = props.Parent or L.parent
		return Make.part(props)
	end
	return L
end

local function lavaProps()
	return {
		Name = "Lava",
		Color = C.Lava,
		Material = Enum.Material.Neon,
		Studs = false,
		CanCollide = false,
		Tags = { "Lava" },
	}
end

local function attach(part, worldCF)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldCF)
	a.Parent = part
	return a
end

-- a bar spinning flat above a platform (top = the platform's top); pushes players off
local function spinner(L, s, x, top, radius, speed)
	local barY = top + 1.6
	local post = L.block(1.4, 1.6, 1.4, s, x, top + 1.6, {
		Name = "SpinnerPost",
		Shape = Enum.PartType.Block,
		CanCollide = false,
		Color = C.Danger,
		Studs = false,
	})
	local bar = Make.part({
		Name = "Spinner",
		Size = Vector3.new(radius * 2, 1.4, 1.4),
		CFrame = L.cf(s, x, barY),
		Anchored = false,
		Studs = false,
		Material = Enum.Material.SmoothPlastic,
		Color = C.Danger,
		Parent = L.parent,
		Tags = { "ServerOwned" },
	})
	-- hinge axis (an attachment's X axis) points straight up through the bar's center
	local axis = CFrame.fromMatrix(L.pos(s, x, barY), Vector3.yAxis, Vector3.xAxis)
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(post, axis)
	hinge.Attachment1 = attach(bar, axis)
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.AngularVelocity = speed
	hinge.MotorMaxTorque = OB.SpinnerTorque
	hinge.MotorMaxAcceleration = math.huge
	hinge.Parent = bar
end

local Kinds = {}

-- separate blocks climbing up, zig-zagging sideways
function Kinds.Steps(L)
	local k = 6
	local seg = L.length / k
	local gap = 2.5 + 3 * L.d
	local w = 8 - 3 * L.d
	for i = 1, k do
		local side = if i % 2 == 0 then 1 else -1
		local x = side * L.rng:NextNumber(0.3, 1) * (HALF - w / 2)
		L.block(w, 2, seg - gap, (i - 0.5) * seg, x, L.rise * i / (k + 1))
	end
end

-- balls to hop across
function Kinds.Balls(L)
	local k = 6 + math.round(L.d)
	local dia = 6 - 1.5 * L.d
	for i = 1, k do
		local x = (if i % 2 == 0 then 1 else -1) * 1.5 * L.d
		L.block(dia, dia, dia, i * L.length / (k + 1), x, L.rise * i / (k + 1), { Shape = Enum.PartType.Ball })
	end
end

-- narrow zig-zag beams with small pads at the turns
function Kinds.Beams(L)
	local w = math.max(1.1, 2.4 - 1.3 * L.d)
	local pts = {
		{ 0, -3, 0 },
		{ L.length / 3, 3, L.rise / 3 },
		{ 2 * L.length / 3, -3, 2 * L.rise / 3 },
		{ L.length, 3, L.rise },
	}
	for i = 1, 3 do
		L.span(pts[i], pts[i + 1], w, 1)
	end
	for i = 2, 3 do
		L.block(4, 1, 4, pts[i][1], pts[i][2], pts[i][3])
	end
end

-- two platforms, each swept by a spinning bar: jump over it
function Kinds.Spinner(L)
	local speed = 1.6 + 1.8 * L.d
	L.block(12, 2, 24, 13, 0, 5)
	L.block(12, 2, 24, 41, 0, 11)
	spinner(L, 13, 0, 5, HALF + 1, speed)
	spinner(L, 41, 0, 11, HALF + 1, -speed * 1.15)
end

-- tiles that fade away shortly after someone steps on them (Server/Mechanisms)
function Kinds.Vanish(L)
	for i = 1, 5 do
		local x = if i % 2 == 0 then 2 else -2
		L.block(7, 1, 7, i * L.length / 6, x, L.rise * i / 6, {
			Name = "VanishTile",
			Paint = { L.hue, 0.35, 1 },
			Tags = { "Vanish" },
		})
	end
end

-- a bounce pad launches you up to a platform you can't jump to (pads run on the client: MapClient)
function Kinds.Bounce(L)
	L.block(8, 1, 8, 7, 0, 0.5, {
		Name = "BouncePad",
		Color = C.Bounce,
		Material = Enum.Material.Neon,
		Studs = false,
		Tags = { "Bounce" },
		Attributes = { BounceSpeed = OB.BounceSpeed },
	})
	L.block(12, 2, 22, 24, 0, 12) -- starts 2 studs past the pad: a bounce while walking lands here
	L.block(8, 2, 6, 45, 0, 14)
end

-- climb a truss, then jump a lava strip
function Kinds.Truss(L)
	L.block(10, 2, 14, 7, 0, 0)
	Make.part({
		ClassName = "TrussPart",
		Name = "Truss",
		Size = Vector3.new(2, 18, 2),
		CFrame = L.cf(15, 0, 8),
		Parent = L.parent,
		Paint = { L.hue, 0.4, 0.95 },
	})
	L.block(10, 2, 14, 23, 0, L.rise)
	local last = L.block(10, 2, 20, 44, 0, L.rise)
	local lava = lavaProps()
	lava.Size = Vector3.new(10, 0.4, 2 + 2 * L.d)
	lava.CFrame = last.CFrame * CFrame.new(0, 1.15, 0)
	lava.Parent = L.parent
	Make.part(lava)
end

-- platforms hanging on ropes: they swing when you land on them
function Kinds.Hanging(L)
	local tops = { 2, 6, 10, 13 }
	for i = 1, 4 do
		local s = 9 + (i - 1) * 12
		local x = (if i % 2 == 0 then 1 else -1) * 1.5
		local plat = L.block(7, 1, 7, s, x, tops[i], {
			Name = "HangingPlatform",
			Anchored = false,
			Tags = { "ServerOwned" },
		})
		local hook = L.block(7, 0.4, 7, s, x, tops[i] + 10, {
			Name = "Hook",
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Studs = false,
			Color = C.Rope,
		})
		for _, c in { Vector2.new(-3, -3), Vector2.new(3, -3), Vector2.new(-3, 3), Vector2.new(3, 3) } do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(c.X, -0.2, c.Y)
			a0.Parent = hook
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(c.X, 0.5, c.Y)
			a1.Parent = plat
			local rope = Instance.new("RopeConstraint")
			rope.Attachment0 = a0
			rope.Attachment1 = a1
			rope.Length = (a0.WorldPosition - a1.WorldPosition).Magnitude
			rope.Visible = true
			rope.Thickness = 0.12
			rope.Color = BrickColor.new(C.Rope)
			rope.Parent = plat
		end
	end
end

-- a ramp that pushes you back down
function Kinds.Conveyor(L)
	local speed = 5 + 6 * L.d -- walking is 16: at most 11 against you
	local ramp = L.span({ 0, 0, 0 }, { L.length, 0, L.rise }, 10, 2, { Name = "Conveyor" })
	ramp.AssemblyLinearVelocity = (L.pos(0, 0, 0) - L.pos(L.length, 0, L.rise)).Unit * speed
	for i = 1, 6 do
		L.onSpan(ramp, i * L.length / 7, 10, 1, {
			Name = "Stripe",
			CanCollide = false,
			CanQuery = false,
			Studs = false,
			Paint = { L.hue, 0.9, 0.55 },
		})
	end
end

-- a platform sliding back and forth over a gap (Server/Mechanisms drives it)
function Kinds.Shuttle(L)
	local range = 23
	L.block(10, 2, 8, 5, 0, 4)
	local plat = L.block(8, 1, 8, 14, 0, 8, {
		Name = "Shuttle",
		Anchored = false,
		Tags = { "ServerOwned", "Shuttle" },
		Attributes = { ShuttleRange = range },
	})
	local anchor = L.block(1, 1, 1, 14, 0, 4, {
		Name = "ShuttleAnchor",
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Studs = false,
		Color = C.Rope,
	})
	-- slide axis (attachment X) runs along the lane
	local axis = CFrame.fromMatrix(L.pos(14, 0, 7.5), L.fwd, Vector3.yAxis)
	local slider = Instance.new("PrismaticConstraint")
	slider.Attachment0 = attach(anchor, axis)
	slider.Attachment1 = attach(plat, axis)
	slider.ActuatorType = Enum.ActuatorType.Servo
	slider.Speed = 6 + 4 * L.d
	slider.ServoMaxForce = 1e7
	slider.TargetPosition = 0
	slider.Parent = plat
	L.block(10, 2, 12, 48, 0, 12)
end

-- a ramp with lava strips to jump over
function Kinds.LavaRamp(L)
	local ramp = L.span({ 0, 0, 0 }, { L.length, 0, L.rise }, 10, 2, { Name = "Ramp" })
	for _, s in { 14, 28, 42 } do
		L.onSpan(ramp, s, 10, 2 + 2 * L.d, lavaProps())
	end
end

Obstacles.Kinds = Kinds
-- first floors use these in this order (easy -> harder), then the order is shuffled per round
Obstacles.INTRO = {
	"Steps",
	"Truss",
	"Balls",
	"LavaRamp",
	"Bounce",
	"Vanish",
	"Conveyor",
	"Beams",
	"Hanging",
	"Spinner",
	"Shuttle",
}

-- the kind for every leg (2 per floor), deterministic from the seed, never the same twice in a row
function Obstacles.plan(count: number, seed: number): { string }
	local rng = Random.new(seed)
	local plan = table.clone(Obstacles.INTRO)
	while #plan < count do
		local round = table.clone(Obstacles.INTRO)
		for i = #round, 2, -1 do
			local j = rng:NextInteger(1, i)
			round[i], round[j] = round[j], round[i]
		end
		if round[1] == plan[#plan] then
			round[1], round[#round] = round[#round], round[1]
		end
		table.move(round, 1, #round, #plan + 1, plan)
	end
	return plan
end

return Obstacles
