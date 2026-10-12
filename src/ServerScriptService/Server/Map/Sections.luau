-- The climb: 20 sections up the inside walls around an open middle. Section n runs along one wall from corner
-- landing n to corner landing n + 1, climbing SECTION_HEIGHT: segment A, a rest ledge, segment B. Every piece sticks
-- out of the wall (at most ROUTE_DEPTH), so a fall drops you onto a lower section or back into the lobby.
-- A solid staircase in the lobby leads up to the first landing.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local FLOORS = MapConfig.FLOORS
local FACE = MapConfig.INNER_HALF - MapConfig.SKIN -- inner wall surface, measured from the center
local LAND = MapConfig.LANDING
local LEDGE = MapConfig.LEDGE
local RUN = 2 * FACE - 2 * LAND -- wall length between two corner landings
local SEG = (RUN - LEDGE.Y) / 2 -- each segment's length along the wall
local RISE = MapConfig.SECTION_HEIGHT / 2 -- each segment's climb

local Sections = {}

local WHITE = Color3.fromRGB(246, 248, 255)

-- A wall lane: s along the wall, x out from the wall face, y up from the segment's start.
-- Parts built here have X pointing out of the wall, Y up, Z along the wall. A free-standing lane (the lava run)
-- passes inward = up x fwd, and puts x = 0 at its left edge. info.Length / info.Rise default to a segment's.
local function lane(origin: Vector3, fwd: Vector3, inward: Vector3, info)
	local L = {
		length = info.Length or SEG,
		rise = info.Rise or RISE,
		parent = info.Parent,
		hue = info.Hue,
		d = info.Difficulty,
		rng = info.Rng,
		fwd = fwd,
	}
	function L.pos(s, x, y)
		return origin + fwd * s + inward * x + Vector3.new(0, y, 0)
	end
	function L.cf(s, x, y)
		return CFrame.fromMatrix(L.pos(s, x, y), inward, Vector3.yAxis)
	end
	local function finish(props)
		props.Parent = props.Parent or L.parent
		if props.Paint == nil and props.Color == nil then
			props.Paint = { L.hue }
		end
		return Make.part(props)
	end
	-- block with its top-surface center at (s, x, top): depth out from the wall, h tall, len along the wall
	function L.block(depth, h, len, s, x, top, props)
		props = props or {}
		props.Size = Vector3.new(depth, h, len)
		props.CFrame = L.cf(s, x, top - h / 2)
		return finish(props)
	end
	-- plank whose top surface runs straight from lane point a to b ({s, x, y}); w is its width
	function L.span(a, b, w, h, props)
		props = props or {}
		local pa, pb = L.pos(a[1], a[2], a[3]), L.pos(b[1], b[2], b[3])
		props.Size = Vector3.new(w, h, (pb - pa).Magnitude)
		props.CFrame = CFrame.lookAt((pa + pb) / 2, pb) * CFrame.new(0, -h / 2, 0)
		return finish(props)
	end
	-- thin part lying across a span's top surface, `frac` of the way along it
	function L.onSpan(plank, frac, w, len, props)
		props.Size = Vector3.new(w, 0.4, len)
		props.CFrame = plank.CFrame * CFrame.new(0, plank.Size.Y / 2 + 0.15, plank.Size.Z * (0.5 - frac))
		return finish(props)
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

local Kinds = {}

-- blocks sticking out of the wall, stepping up
function Kinds.Blocks(L)
	local k = 5
	local seg = L.length / k
	local gap = 2 + 2.5 * L.d
	for i = 1, k do
		local depth = L.rng:NextNumber(6, 9) - 2 * L.d
		local h = L.rng:NextInteger(2, 5)
		L.block(depth, h, seg - gap, (i - 0.5) * seg, depth / 2, L.rise * i / (k + 1), { Name = "Block" })
	end
end

-- round pegs sticking straight out of the wall: jump along their tops
function Kinds.Pegs(L)
	local k = 5
	local dia = 4 - 1 * L.d -- round tops are hard to stick a landing on: wide at first
	local len = 8 - 2 * L.d
	for i = 1, k do
		L.block(len, dia, dia, i * L.length / (k + 1), len / 2, L.rise * i / (k + 1), {
			Name = "Peg",
			Shape = Enum.PartType.Cylinder, -- a cylinder's axis is its X: straight out of the wall
		})
	end
end

-- balls to hop across
function Kinds.Balls(L)
	local k = 5
	local dia = 5 - 1.2 * L.d
	for i = 1, k do
		local x = 4 + (if i % 2 == 0 then 2 else 0) * (0.5 + L.d)
		L.block(dia, dia, dia, i * L.length / (k + 1), x, L.rise * i / (k + 1), {
			Name = "Ball",
			Shape = Enum.PartType.Ball,
		})
	end
end

-- white stairs that vanish shortly after you step on them: keep moving or fall through (Server/Mechanisms)
function Kinds.WhiteStairs(L)
	local k = 8
	local len = L.length / k
	local depth = 9 - 2 * L.d
	for i = 1, k do
		L.block(depth, 1, len, (i - 0.5) * len, depth / 2, L.rise * i / k, {
			Name = "WhiteStair",
			Color = WHITE,
			Tags = { "Vanish" },
		})
	end
end

-- climb a truss wall (as wide as the plank, so walking into it starts the climb), then jump a lava strip
function Kinds.Truss(L)
	L.block(10, 2, 14, 7, 5, 0, { Name = "Plank" })
	for x = 1, 9, 2 do -- a truss is 2 thick: five side by side
		Make.part({
			ClassName = "TrussPart",
			Name = "Truss",
			Size = Vector3.new(2, 18, 2),
			CFrame = L.cf(15, x, L.rise / 2),
			Parent = L.parent,
			Paint = { L.hue, 0.25, 0.95 },
		})
	end
	local upper = L.block(10, 2, L.length - 16, (16 + L.length) / 2, 5, L.rise, { Name = "Plank" })
	local lava = lavaProps()
	lava.Size = Vector3.new(10, 0.4, 2 + 1.5 * L.d)
	lava.CFrame = upper.CFrame * CFrame.new(0, 1.15, 0)
	lava.Parent = L.parent
	Make.part(lava)
end

-- platforms hanging on ropes from brackets in the wall: they swing when you land on them
function Kinds.Hanging(L)
	local tops = { 4, 8, 12 }
	local x = 5.5
	for i = 1, 3 do
		local s = 7 + (i - 1) * 12
		local plat = L.block(7, 1, 7, s, x, tops[i], {
			Name = "HangingPlatform",
			Anchored = false,
			Tags = { "ServerOwned" },
		})
		-- high enough that a jump from the platform never hits it
		local bracket = L.block(9.5, 1, 7, s, 4.75, tops[i] + 14, {
			Name = "Bracket",
			Paint = { L.hue, 0.45, 0.8 },
		})
		for _, c in { Vector2.new(-3, -3), Vector2.new(3, -3), Vector2.new(-3, 3), Vector2.new(3, 3) } do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(x - 4.75 + c.X, -0.5, c.Y)
			a0.Parent = bracket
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

-- a ramp along the wall with lava strips to jump over
function Kinds.LavaLedge(L)
	local ramp = L.span({ 0, 5, 0 }, { L.length, 5, L.rise }, 10, 1.5, { Name = "Ramp" })
	for _, frac in { 0.25, 0.5, 0.75 } do
		L.onSpan(ramp, frac, 10, 2 + 2 * L.d, lavaProps())
	end
end

-- a shiny, slippery ice ramp
function Kinds.Ice(L)
	L.span({ 0, 5, 0 }, { L.length, 5, L.rise }, 10, 1.5, {
		Name = "Ice",
		Color = Color3.fromRGB(150, 215, 255),
		Material = Enum.Material.Ice,
		Studs = false,
		CustomPhysicalProperties = PhysicalProperties.new(0.9, 0, 0, 100, 1),
	})
end

-- narrow beams zig-zagging along the wall, small pads at the turns
function Kinds.Beams(L)
	local w = math.max(1.1, 2.2 - 1.1 * L.d)
	local pts = {
		{ 0, 3, 0 },
		{ L.length / 3, 11, L.rise / 3 },
		{ 2 * L.length / 3, 3, 2 * L.rise / 3 },
		{ L.length, 6, L.rise },
	}
	for i = 1, 3 do
		L.span(pts[i], pts[i + 1], w, 1, { Name = "Beam" })
	end
	for i = 2, 3 do
		L.block(4, 1, 4, pts[i][1], pts[i][2], pts[i][3], { Name = "Pad" })
	end
end

-- a ramp that pushes you back down
function Kinds.Conveyor(L)
	local ramp = L.span({ 0, 5, 0 }, { L.length, 5, L.rise }, 10, 1.5, { Name = "Conveyor" })
	ramp.AssemblyLinearVelocity = (L.pos(0, 5, 0) - L.pos(L.length, 5, L.rise)).Unit * (5 + 5 * L.d)
	for i = 1, 5 do
		L.onSpan(ramp, i / 6, 10, 1, {
			Name = "Stripe",
			CanCollide = false,
			CanQuery = false,
			Studs = false,
			Paint = { L.hue, 0.7, 0.6 },
		})
	end
end

-- first sections use these in this order (easy -> harder), then the order is shuffled per round
local INTRO = {
	"Blocks",
	"WhiteStairs",
	"Balls",
	"Truss",
	"Pegs",
	"LavaLedge",
	"Hanging",
	"WhiteStairs",
	"Conveyor",
	"Beams",
	"Ice",
}

-- the kind for every segment (2 per section), deterministic from the seed, never the same twice in a row
local function plan(count: number, seed: number): { string }
	local rng = Random.new(seed)
	local list = table.clone(INTRO)
	while #list < count do
		local round = table.clone(INTRO)
		for i = #round, 2, -1 do
			local j = rng:NextInteger(1, i)
			round[i], round[j] = round[j], round[i]
		end
		if round[1] == list[#list] then
			round[1], round[#round] = round[#round], round[1]
		end
		table.move(round, 1, #round, #list + 1, list)
	end
	return list
end

local function v3(c: Vector2): Vector3
	return Vector3.new(c.X, 0, c.Y)
end

local function corner(k: number): Vector3
	return v3(MapConfig.CORNERS[(k - 1) % 4 + 1])
end

local function landing(folder: Instance, k: number)
	local hue = MapConfig.floorHue(math.min(k, FLOORS))
	local c = corner(k) * (FACE - LAND / 2)
	Make.part({
		Name = "Landing",
		Size = Vector3.new(LAND, 2, LAND),
		CFrame = CFrame.new(c.X, MapConfig.sectionBottom(k) - 1, c.Z),
		Parent = folder,
		Paint = { hue, 0.3, 1 },
	})
end

-- the solid staircase from the lobby floor up the wall to the first landing
local function warmUp(lobby: Instance)
	local from, to = corner(0), corner(1)
	local fwd = (to - from).Unit
	local inward = -(from + to).Unit
	local origin = from * FACE + fwd * LAND + Vector3.new(0, MapConfig.LOBBY_TOP, 0)
	local L = lane(origin, fwd, inward, { Parent = lobby, Hue = C.LobbyHue, Difficulty = 0, Rng = Random.new(0) })
	local steps = 20
	local climb = MapConfig.sectionBottom(1) - MapConfig.LOBBY_TOP
	for i = 1, steps do
		local top = climb * i / steps
		L.block(12, top, RUN / steps, (i - 0.5) * RUN / steps, 6, top, { Name = "Stair", Paint = { C.LobbyHue, 0.3, 1 } })
	end
end

function Sections.build(root: Instance)
	local kinds = plan(FLOORS * 2, MapConfig.SEED)
	for n = 1, FLOORS do
		local folder = Instance.new("Folder")
		folder.Name = string.format("Section%02d", n)
		folder:SetAttribute("Floor", n)
		folder.Parent = root
		landing(folder, n)
		local from, to = corner(n), corner(n + 1)
		local fwd = (to - from).Unit
		local inward = -(from + to).Unit
		local info = {
			Parent = folder,
			Hue = MapConfig.floorHue(n),
			Difficulty = (n - 1) / math.max(1, FLOORS - 1),
			Rng = Random.new(MapConfig.SEED * 100 + n),
		}
		local y = MapConfig.sectionBottom(n)
		local originA = from * FACE + fwd * LAND + Vector3.new(0, y, 0)
		local A = lane(originA, fwd, inward, info)
		Kinds[kinds[2 * n - 1]](A)
		A.block(LEDGE.X, 2, LEDGE.Y, SEG + LEDGE.Y / 2, LEDGE.X / 2, RISE, { Name = "RestLedge", Paint = { info.Hue, 0.3, 1 } })
		local B = lane(originA + fwd * (SEG + LEDGE.Y) + Vector3.new(0, RISE, 0), fwd, inward, info)
		Kinds[kinds[2 * n]](B)
	end
	-- the last landing is the top (roadmap step 3 adds the sky room above it)
	local top = Instance.new("Folder")
	top.Name = "Top"
	top:SetAttribute("Floor", FLOORS + 1)
	top.Parent = root
	landing(top, FLOORS + 1)
	local lobby = root:FindFirstChild("Lobby")
	if lobby then
		warmUp(lobby)
	end
end

Sections.Kinds = Kinds
Sections.lane = lane
Sections.plan = plan

return Sections
