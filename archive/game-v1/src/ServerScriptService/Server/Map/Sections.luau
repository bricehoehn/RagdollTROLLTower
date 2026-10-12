-- The climb: 20 sections up the inside walls around an open middle, counter-clockwise seen from above. A corner
-- landing at every corner (landing k at corner k, top = runBottom(k)); wall run k goes along one wall from landing k to
-- landing k + 1, climbing half a section with one kind of pieces from the kit. Section n = runs 2n - 1 and 2n (half a
-- lap). Pieces are spread with equal gaps from landing edge to landing edge, the gap growing with the floor
-- (MapConfig.Gap), and stick out of the wall at most ~12, so a fall drops you onto a lower run (the same wall is
-- climbed again 48 higher) or into the lobby. A solid staircase in the lobby leads up to the first landing.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local G = MapConfig.Gap
local FLOORS = MapConfig.FLOORS
local FACE = MapConfig.INNER_HALF - MapConfig.SKIN -- inner wall surface, measured from the center
local LAND = MapConfig.LANDING
local RUN = 2 * FACE - 2 * LAND -- wall length between two corner landings
local RISE = MapConfig.SECTION_HEIGHT / 2 -- each wall run's climb
local RUNS = 2 * FLOORS

local Sections = {}

local WHITE = Color3.fromRGB(246, 248, 255)
local ICE = Color3.fromRGB(150, 215, 255)

-- A wall lane: s along the wall, x out from the wall face, y up from the run's start (the landing's top).
-- Parts built here have X pointing out of the wall, Y up, Z along the wall. A free-standing lane (the lava run)
-- passes inward = up x fwd, and puts x = 0 at its left edge. info.Length / info.Rise default to a wall run's.
local function lane(origin: Vector3, fwd: Vector3, inward: Vector3, info)
	local L = {
		length = info.Length or RUN,
		rise = info.Rise or RISE,
		parent = info.Parent,
		color = info.Color, -- palette index
		d = info.Difficulty, -- 0 (floor 1) to 1 (the last floor)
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
			props.Paint = { L.color }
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
	-- the usual gap between pieces on this floor, times `scale` (round or tiny tops get less)
	function L.gap(scale: number?): number
		return (G.Easy + (G.Hard - G.Easy) * L.d) * (scale or 1)
	end
	-- pieces `piece` long between s0 and s1 with equal gaps of about `gap` (before the first, between them, after
	-- the last); each spot = the piece's center s and its top, climbing evenly from y0 to y1
	function L.row(s0, s1, y0, y1, piece, gap)
		local span = s1 - s0
		local k = math.max(1, math.floor((span - gap) / (piece + gap) + 0.5))
		local g = (span - k * piece) / (k + 1)
		local spots = {}
		for i = 1, k do
			spots[i] = { s = s0 + g * i + piece * (i - 0.5), top = y0 + (y1 - y0) * i / (k + 1) }
		end
		return spots
	end
	-- the same over the whole lane, landing edge to landing edge
	function L.spread(piece, gap)
		return L.row(0, L.length, 0, L.rise, piece, gap)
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

-- cubes sticking out of the wall, stepping up
function Kinds.Blocks(L)
	local size = 5 - L.d
	for _, spot in L.spread(size, L.gap()) do
		local depth = size + L.rng:NextNumber(0, 2)
		L.block(depth, size, size, spot.s, depth / 2, spot.top, { Name = "Block" })
	end
end

-- small cubes on the wall: little to land on
function Kinds.Tiny(L)
	local size = 2.6 - 0.4 * L.d
	for _, spot in L.spread(size, L.gap(0.75)) do
		L.block(3, size, size, spot.s, 1.5, spot.top, { Name = "Cube" })
	end
end

-- round pegs sticking straight out of the wall: jump along their tops
function Kinds.Pegs(L)
	local dia = 3.6 - 0.8 * L.d
	local len = 7 - 1.5 * L.d
	for _, spot in L.spread(dia, L.gap(0.85)) do
		L.block(len, dia, dia, spot.s, len / 2, spot.top, {
			Name = "Peg",
			Shape = Enum.PartType.Cylinder, -- a cylinder's axis is its X: straight out of the wall
		})
	end
end

-- balls to hop across, zig-zagging away from the wall and back
function Kinds.Balls(L)
	local dia = 5 - L.d
	for i, spot in L.spread(dia, L.gap(0.8)) do
		L.block(dia, dia, dia, spot.s, if i % 2 == 0 then 7 else 4, spot.top, {
			Name = "Ball",
			Shape = Enum.PartType.Ball,
		})
	end
end

-- floating squares off the wall, zig-zagging (the zig-zag makes each jump longer: smaller gaps along the wall)
function Kinds.Pads(L)
	local size = 5.5 - L.d
	for i, spot in L.spread(size, L.gap(0.85)) do
		L.block(size, 1.5, size, spot.s, if i % 2 == 0 then 7.5 else 4.5, spot.top, { Name = "Pad" })
	end
end

-- white stair slats with gaps that vanish shortly after you step on them: keep moving or fall through
-- (Server/Mechanisms)
function Kinds.WhiteStairs(L)
	local depth = 8 - 2 * L.d
	for _, spot in L.spread(2.6, 1.2 + 1.6 * L.d) do
		L.block(depth, 1, 2.6, spot.s, depth / 2, spot.top, {
			Name = "WhiteStair",
			Color = WHITE,
			Tags = { "Vanish" },
		})
	end
end

-- a plank, a truss wall to climb (as wide as the plank, so walking into it starts the climb), a plank with a lava
-- strip on top, then blocks with gaps up to the next landing
function Kinds.Truss(L)
	local w, plank = 8, 8
	local s0 = L.gap(0.8)
	local height = 2 * math.floor((L.rise * 0.6 + 1) / 2) -- trusses come in 2-stud segments
	local climb = height - 1 -- the upper plank's top: the truss sticks out 1 above it
	L.block(w, 2, plank, s0 + plank / 2, w / 2, 0, { Name = "Plank" })
	for x = 1, w - 1, 2 do -- a truss is 2 thick: side by side
		Make.part({
			ClassName = "TrussPart",
			Name = "Truss",
			Size = Vector3.new(2, height, 2),
			CFrame = L.cf(s0 + plank + 1, x, height / 2),
			Parent = L.parent,
			Paint = { L.color, 0.15 },
		})
	end
	local s1 = s0 + plank + 2
	local upper = L.block(w, 2, 10, s1 + 5, w / 2, climb, { Name = "Plank" })
	local lava = lavaProps()
	lava.Size = Vector3.new(w, 0.4, 2 + 1.5 * L.d)
	lava.CFrame = upper.CFrame * CFrame.new(0, 1.15, 0)
	lava.Parent = L.parent
	Make.part(lava)
	local size = 4.5 - L.d
	for _, spot in L.row(s1 + 10, L.length, climb, L.rise, size, L.gap()) do
		L.block(size + 1, size, size, spot.s, (size + 1) / 2, spot.top, { Name = "Block" })
	end
end

-- platforms hanging on ropes from brackets in the wall: they swing when you land on them
function Kinds.Hanging(L)
	local size = 6 - L.d
	local x = 2 + size / 2 -- 2 studs off the wall, so a swing never scrapes it
	local reach = x + size / 2 + 1 -- the bracket sticks out this far
	for _, spot in L.spread(size, L.gap(0.8)) do
		local plat = L.block(size, 1, size, spot.s, x, spot.top, {
			Name = "HangingPlatform",
			Anchored = false,
			Tags = { "ServerOwned" },
		})
		-- high enough that a jump from the platform never hits it
		local bracket = L.block(reach, 1, size, spot.s, reach / 2, spot.top + 14, {
			Name = "Bracket",
			Paint = { L.color, -0.25 },
		})
		local c = size / 2 - 0.5
		for _, corner in { Vector2.new(-c, -c), Vector2.new(c, -c), Vector2.new(-c, c), Vector2.new(c, c) } do
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(x + corner.X - reach / 2, -0.5, corner.Y)
			a0.Parent = bracket
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(corner.X, 0.5, corner.Y)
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
	local w = 7
	local ramp = L.span({ 0, w / 2, 0 }, { L.length, w / 2, L.rise }, w, 1.5, { Name = "Ramp" })
	local strips = math.max(2, math.floor(L.length / 13))
	for i = 1, strips do
		L.onSpan(ramp, i / (strips + 1), w, 2.5 + 2 * L.d, lavaProps())
	end
end

-- shiny, slippery ice slabs with gaps between them
function Kinds.Ice(L)
	local len = 12 - 2 * L.d
	for _, spot in L.spread(len, L.gap(0.7)) do
		L.block(7, 1.2, len, spot.s, 3.5, spot.top, {
			Name = "Ice",
			Color = ICE,
			Material = Enum.Material.Ice,
			Studs = false,
			CustomPhysicalProperties = PhysicalProperties.new(0.9, 0, 0, 100, 1),
		})
	end
end

-- narrow beams zig-zagging along the wall, small pads at the turns
function Kinds.Beams(L)
	local w = math.max(1.2, 2 - 0.8 * L.d)
	local legs = 4
	local pts = {}
	for i = 0, legs do
		local x = if i == 0 or i == legs then 3.5 elseif i % 2 == 1 then 10 else 2.5
		pts[i + 1] = { L.length * i / legs, x, L.rise * i / legs }
	end
	for i = 1, legs do
		L.span(pts[i], pts[i + 1], w, 1, { Name = "Beam" })
	end
	for i = 2, legs do
		L.block(3.5, 1, 3.5, pts[i][1], pts[i][2], pts[i][3], { Name = "Pad" })
	end
end

-- two ramps that push you back down, a jump between them
function Kinds.Conveyor(L)
	local w = 7
	local gap = L.gap(0.6)
	local half = (L.length - gap) / 2
	local function belt(s0, s1, y0, y1)
		local ramp = L.span({ s0, w / 2, y0 }, { s1, w / 2, y1 }, w, 1.5, { Name = "Conveyor" })
		ramp.AssemblyLinearVelocity = (L.pos(s0, 0, y0) - L.pos(s1, 0, y1)).Unit * (6 + 5 * L.d)
		for i = 1, 4 do
			L.onSpan(ramp, i / 5, w, 1, {
				Name = "Stripe",
				CanCollide = false,
				CanQuery = false,
				Studs = false,
				Paint = { L.color, -0.35 },
			})
		end
	end
	belt(0, half, 0, L.rise / 2 - 1)
	belt(half + gap, L.length, L.rise / 2 + 1, L.rise)
end

-- the first runs use these in this order (easy -> harder), then the order is shuffled per round
local INTRO = {
	"Blocks",
	"WhiteStairs",
	"Pads",
	"Balls",
	"Truss",
	"Pegs",
	"LavaLedge",
	"Hanging",
	"Tiny",
	"Conveyor",
	"Beams",
	"Ice",
}

-- the kind for every wall run, deterministic from the seed, never the same twice in a row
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

-- landing k: the section it starts or splits, lighter than that section's pieces
local function landing(folder: Instance, k: number)
	local n = math.min(math.ceil(k / 2), FLOORS)
	local c = corner(k) * (FACE - LAND / 2)
	Make.part({
		Name = "Landing",
		Size = Vector3.new(LAND, 2, LAND),
		CFrame = CFrame.new(c.X, MapConfig.runBottom(k) - 1, c.Z),
		Parent = folder,
		Paint = { MapConfig.floorColor(n), C.LandingTone },
	})
end

-- the lane of wall run k (from landing k to landing k + 1), or of the lobby's staircase (k = 0, from the lobby floor)
local function runLane(k: number, folder: Instance, info)
	local from, to = corner(k), corner(k + 1)
	local fwd = (to - from).Unit
	local inward = -(from + to).Unit
	local y = if k == 0 then MapConfig.LOBBY_TOP else MapConfig.runBottom(k)
	info.Parent = folder
	return lane(from * FACE + fwd * LAND + Vector3.new(0, y, 0), fwd, inward, info)
end

-- the solid staircase from the lobby floor up the west wall to the first landing
local function warmUp(lobby: Instance)
	local L = runLane(0, lobby, { Color = C.Lobby, Difficulty = 0, Rng = Random.new(0) })
	local steps = 20
	local climb = MapConfig.sectionBottom(1) - MapConfig.LOBBY_TOP
	for i = 1, steps do
		local top = climb * i / steps
		L.block(10, top, RUN / steps, (i - 0.5) * RUN / steps, 5, top, {
			Name = "Stair",
			Paint = { C.Lobby, C.LandingTone },
		})
	end
end

function Sections.build(root: Instance)
	local kinds = plan(RUNS, MapConfig.SEED)
	for n = 1, FLOORS do
		local folder = Instance.new("Folder")
		folder.Name = string.format("Section%02d", n)
		folder:SetAttribute("Floor", n)
		folder.Parent = root
		for k = 2 * n - 1, 2 * n do
			landing(folder, k)
			local L = runLane(k, folder, {
				Color = MapConfig.floorColor(n),
				Difficulty = (k - 1) / (RUNS - 1),
				Rng = Random.new(MapConfig.SEED * 100 + k),
			})
			Kinds[kinds[k]](L)
		end
	end
	-- the last landing is the top (the sky room's steps start there)
	local top = Instance.new("Folder")
	top.Name = "Top"
	top:SetAttribute("Floor", FLOORS + 1)
	top.Parent = root
	landing(top, RUNS + 1)
	local lobby = root:FindFirstChild("Lobby")
	if lobby then
		warmUp(lobby)
	end
end

Sections.Kinds = Kinds
Sections.lane = lane
Sections.plan = plan
Sections.corner = corner

return Sections
