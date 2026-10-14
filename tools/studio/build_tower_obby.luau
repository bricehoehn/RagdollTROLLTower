-- Builds the tower obby into Workspace.Obby (Edit, via execute_luau or the command bar; rebuilds from scratch).
-- One lap per level up the inside walls, counter-clockwise from the north-west corner (level 1, the lobby band: from
-- a start block in the south-west corner). A 12 x 12 landing in every corner; between two landings a 56-stud wall
-- run of pieces sticking out up to 12 from the wall, each run climbing 8 (level 1: 3 runs from 2 to 32). Pieces are
-- the level's wall color, stronger; walkable tops are whole 4 x 4 tiles in two shades (CLAUDE.md building rules).
-- White stairs (tag Vanish) and glowing white strips (tag Kill) work through Server/Obby.server.luau.
local WALL_AT = 40 -- inner wall faces at +-40
local LEVEL_H = 32
local RUN = 56

local function levelColor(k: number): Color3
	local m = if k == 1 then workspace.Base else workspace:FindFirstChild(string.format("Level%02d", k))
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name:match("^Wall") and p.Transparency == 0 then
			return p.Color
		end
	end
	return Color3.new(1, 1, 1)
end

-- (the same step darkened the whole tower once, 2026-10-13: Brice, "darken the pastels a little, but still keep
-- the contrast": every wall / floor took its pieces' old color, the pieces one step more)
local function pieceColor(wall: Color3): Color3
	local h, s, v = wall:ToHSV()
	return Color3.fromHSV(h, math.min(1, s * 1.5), v * 0.93)
end

local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local WHITE = Color3.fromRGB(248, 248, 252)
local V = Vector3.new

local root = workspace:FindFirstChild("Obby")
if root then
	root:Destroy()
end
root = Instance.new("Model")
root.Name = "Obby"

local parent: Instance = root
local color = Color3.new(1, 1, 1)
local light, dark = color, color

local function part(props): BasePart
	local p = Instance.new(props.Class or "Part")
	p.Anchored = true
	p.Material = Enum.Material.Plastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color or color
	p.Name = props.Name or "Part"
	if p:IsA("Part") then
		for _, f in FACES do
			p[f] = Enum.SurfaceType.Studs
		end
	end
	for _, tag in props.Tags or {} do
		p:AddTag(tag)
	end
	if props.Neon then
		p.Material = Enum.Material.Neon
		p.CanCollide = false
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

-- a lane along one wall: s along the wall (0 = end of the start landing), d out from the wall face, y up
local function lane(origin: Vector3, fwd: Vector3, inward: Vector3)
	local L = {}
	function L.pos(s, d, y)
		return origin + fwd * s + inward * d + V(0, y, 0)
	end
	-- whole-tile slab: s0..s0+ls along, d0..d0+ld out, top at y, t thick; checker per tile
	function L.slab(s0, ls, d0, ld, y, t, name)
		local first
		for i = 0, ls / 4 - 1 do
			for j = 0, ld / 4 - 1 do
				local a = L.pos(s0 + 4 * i, d0 + 4 * j, y - t)
				local b = L.pos(s0 + 4 * (i + 1), d0 + 4 * (j + 1), y)
				local lo, hi = a:Min(b), a:Max(b)
				local p = part({ Name = name or "Tile", Size = hi - lo, CFrame = CFrame.new((lo + hi) / 2), Color = if (i + j) % 2 == 0 then light else dark })
				first = first or p
			end
		end
		return first
	end
	function L.cf(s, d, y)
		return CFrame.fromMatrix(L.pos(s, d, y), inward, Vector3.yAxis)
	end
	-- n pieces evenly in s0..s1 (a cell each, piece centered, snapped to the 2-stud grid); returns {s = start, top}
	function L.spread(s0, s1, y0, y1, len, gap)
		local n = math.max(1, math.floor((s1 - s0) / (len + gap) + 0.5))
		local pitch = (s1 - s0) / n
		local out = {}
		for i = 1, n do
			local start = 2 * math.floor((s0 + pitch * (i - 0.5) - len / 2) / 2 + 0.5)
			out[i] = { s = start, top = math.floor((y0 + (y1 - y0) * i / n) * 2 + 0.5) / 2 }
		end
		return out
	end
	return L
end

local K = {}
function K.Blocks(L, s0, s1, y0, y1, dif)
	for _, p in L.spread(s0, s1, y0, y1, 8, 3.5 + 2 * dif) do
		L.slab(p.s, 8, 0, 12, p.top, 4, "Block")
	end
end
function K.Pads(L, s0, s1, y0, y1, dif)
	for i, p in L.spread(s0, s1, y0, y1, 8, 3.5 + 2 * dif) do
		L.slab(p.s, 8, if i % 2 == 0 then 4 else 0, 8, p.top, 2, "Pad")
	end
end
function K.Tiny(L, s0, s1, y0, y1, dif)
	local ds = { 0, 4, 8, 4 }
	for i, p in L.spread(s0, s1, y0, y1, 4, 3.5 + 1.5 * dif) do
		L.slab(p.s, 4, ds[(i - 1) % 4 + 1], 4, p.top, 2, "Cube")
	end
end
function K.Pegs(L, s0, s1, y0, y1, dif)
	for _, p in L.spread(s0, s1, y0, y1, 4, 3 + 1.5 * dif) do
		part({ Name = "Peg", Shape = Enum.PartType.Cylinder, Size = V(12, 4, 4), CFrame = L.cf(p.s + 2, 6, p.top - 2), Color = dark })
	end
end
function K.Balls(L, s0, s1, y0, y1, dif)
	for i, p in L.spread(s0, s1, y0, y1, 5, 2.5 + 1.5 * dif) do
		part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = L.cf(p.s + 2.5, if i % 2 == 0 then 8 else 4, p.top - 2.5), Color = dark })
	end
end
function K.WhiteStairs(L, s0, s1, y0, y1, dif)
	for _, p in L.spread(s0, s1, y0, y1, 4, 2 + dif) do
		local a, b = L.pos(p.s, 0, p.top - 1), L.pos(p.s + 4, 12, p.top)
		part({ Name = "WhiteStair", Size = (b - a):Abs(), CFrame = CFrame.new((a + b) / 2), Color = WHITE, Tags = { "Vanish" } })
	end
end
-- stepped slabs with glowing kill strips across them
function K.KillLane(L, s0, s1, y0, y1, dif)
	local n = math.floor((s1 - s0 - 4) / 8)
	local start = s0 + 2
	for i = 1, n do
		local top = math.floor((y0 + (y1 - y0) * i / n) * 2 + 0.5) / 2
		L.slab(start + 8 * (i - 1), 8, 0, 12, top, 2, "KillLaneTile")
		if i % 2 == 1 or dif > 0.5 then
			local a, b = L.pos(start + 8 * (i - 1) + 3.5, 0, top), L.pos(start + 8 * (i - 1) + 4.5, 12, top + 0.4)
			part({ Name = "KillStrip", Size = (b - a):Abs(), CFrame = CFrame.new((a + b) / 2), Color = WHITE, Neon = true, Tags = { "Kill" } })
		end
	end
end
-- a plank, a truss to climb, a plank on top; the rest of the span in pads at the top height
function K.Truss(L, s0, s1, y0, y1, dif)
	local rise = 2 * math.floor((y1 - y0) / 2 + 0.5)
	L.slab(s0 + 2, 4, 0, 12, y0, 2, "Plank")
	local width = if dif > 0.4 then 6 else 12
	for d = 0, width - 2, 2 do
		local a, b = L.pos(s0 + 6, d, y0), L.pos(s0 + 8, d + 2, y0 + rise)
		part({ Class = "TrussPart", Name = "Truss", Size = (b - a):Abs(), CFrame = CFrame.new((a + b) / 2) })
	end
	L.slab(s0 + 8, 8, 0, 12, y0 + rise, 2, "Plank")
	if s1 - (s0 + 16) >= 10 then
		K.Pads(L, s0 + 16, s1, y0 + rise, y1, dif)
	end
end
-- 8 x 8 ledges attached to the wall (Brice: no bars or ropes, connected to the wall)
function K.Ledges(L, s0, s1, y0, y1, dif)
	for _, p in L.spread(s0, s1, y0, y1, 8, 3.5 + 1.5 * dif) do
		L.slab(p.s, 8, 0, 8, p.top, 2, "Ledge")
	end
end
-- a 4-wide tile path snaking across the 12-stud depth
function K.Zigzag(L, s0, s1, y0, y1, dif)
	local cols = math.floor((s1 - s0 - 4) / 4)
	local cells, d, dir = {}, 0, 1
	for c = 0, cols - 1 do
		table.insert(cells, { c, d })
		if c % 2 == 0 then
			for _ = 1, 2 do
				d += 4 * dir
				table.insert(cells, { c, d })
			end
			dir = -dir
		end
	end
	for i, cell in cells do
		if not (dif > 0.5 and i % 5 == 0) then
			L.slab(s0 + 2 + 4 * cell[1], 4, cell[2], 4, y0 + (y1 - y0) * i / #cells, 2, "Zigzag")
		end
	end
end

-- wall runs: origin (s = 0 at the start landing's edge), along, out
local RUNS = {
	W = { V(-40, 0, -28), V(0, 0, 1), V(1, 0, 0) },
	S = { V(-28, 0, 40), V(1, 0, 0), V(0, 0, -1) },
	E = { V(40, 0, 28), V(0, 0, -1), V(-1, 0, 0) },
	N = { V(28, 0, -40), V(-1, 0, 0), V(0, 0, 1) },
}
local LANDINGS = { NW = V(-40, 0, -40), SW = V(-40, 0, 28), SE = V(28, 0, 28), NE = V(28, 0, -40) }
local ORDER = { "W", "S", "E", "N" }
local AFTER = { W = "SW", S = "SE", E = "NE", N = "NW" }

-- each level: per run, segments {kind, length, rise}; lengths sum to 56, rises to 8 (level 1: S 8, E 14, N 8)
local PLAN = {
	{ S = { { "Blocks", 28, 4 }, { "Pads", 28, 4 } }, E = { { "Truss", 16, 12 }, { "Ledges", 40, 2 } }, N = { { "WhiteStairs", 28, 4 }, { "KillLane", 28, 4 } } },
	{ W = { { "Pads", 28, 4 }, { "Tiny", 28, 4 } }, S = { { "Balls", 28, 2 }, { "Truss", 28, 6 } }, E = { { "WhiteStairs", 56, 8 } }, N = { { "Pegs", 28, 4 }, { "KillLane", 28, 4 } } },
	{ W = { { "Zigzag", 28, 4 }, { "WhiteStairs", 28, 4 } }, S = { { "Ledges", 56, 8 } }, E = { { "KillLane", 28, 4 }, { "Balls", 28, 4 } }, N = { { "Truss", 24, 6 }, { "Tiny", 32, 2 } } },
	{ W = { { "Pegs", 28, 4 }, { "Pads", 28, 4 } }, S = { { "WhiteStairs", 28, 4 }, { "Zigzag", 28, 4 } }, E = { { "Truss", 28, 6 }, { "Balls", 28, 2 } }, N = { { "Ledges", 28, 4 }, { "KillLane", 28, 4 } } },
	{ W = { { "Tiny", 28, 4 }, { "WhiteStairs", 28, 4 } }, S = { { "KillLane", 56, 8 } }, E = { { "Pegs", 28, 4 }, { "Ledges", 28, 4 } }, N = { { "Balls", 28, 2 }, { "Truss", 28, 6 } } },
	{ W = { { "Truss", 24, 6 }, { "Zigzag", 32, 2 } }, S = { { "Balls", 28, 4 }, { "WhiteStairs", 28, 4 } }, E = { { "Tiny", 28, 4 }, { "KillLane", 28, 4 } }, N = { { "Pegs", 28, 4 }, { "Pads", 28, 4 } } },
	{ W = { { "Ledges", 28, 4 }, { "Pegs", 28, 4 } }, S = { { "Truss", 28, 6 }, { "Tiny", 28, 2 } }, E = { { "WhiteStairs", 28, 4 }, { "Balls", 28, 4 } }, N = { { "KillLane", 28, 4 }, { "Zigzag", 28, 4 } } },
	{ W = { { "WhiteStairs", 56, 8 } }, S = { { "Pegs", 28, 4 }, { "Ledges", 28, 4 } }, E = { { "Zigzag", 28, 2 }, { "Truss", 28, 6 } }, N = { { "Balls", 28, 4 }, { "KillLane", 28, 4 } } },
	{ W = { { "Tiny", 28, 4 }, { "Balls", 28, 4 } }, S = { { "KillLane", 28, 4 }, { "Pegs", 28, 4 } }, E = { { "Ledges", 28, 4 }, { "WhiteStairs", 28, 4 } }, N = { { "Truss", 24, 6 }, { "Tiny", 32, 2 } } },
	{ W = { { "Pegs", 28, 4 }, { "WhiteStairs", 28, 4 } }, S = { { "Balls", 28, 4 }, { "KillLane", 28, 4 } }, E = { { "Tiny", 28, 4 }, { "Ledges", 28, 4 } }, N = { { "WhiteStairs", 28, 4 }, { "Pegs", 28, 4 } } },
}

local function landing(corner: Vector3, top: number, name: string)
	local L = lane(corner, V(1, 0, 0), V(0, 0, 1))
	L.slab(0, 12, 0, 12, top, 2, name)
end

local counts = {}
for k, plan in PLAN do
	local folder = Instance.new("Model")
	folder.Name = string.format("Level%02d", k)
	folder.Parent = root
	parent = folder
	color = pieceColor(levelColor(k))
	light, dark = color:Lerp(Color3.new(1, 1, 1), 0.1), color:Lerp(Color3.new(0, 0, 0), 0.06)
	local base = LEVEL_H * (k - 1)
	local bandTop = base + LEVEL_H
	local y
	if k == 1 then
		landing(LANDINGS.SW, 2, "StartBlock")
		y = 2
	else
		landing(LANDINGS.NW, base, "Landing")
		y = base
	end
	for _, side in ORDER do
		local segs = plan[side]
		if segs then
			local r = RUNS[side]
			local L = lane(r[1], r[2], r[3])
			local s = 0
			local dif = (k - 1) / 9
			for _, seg in segs do
				K[seg[1]](L, s, s + seg[2], y, y + seg[3], dif, bandTop)
				s += seg[2]
				y += seg[3]
			end
			local after = AFTER[side]
			if after ~= "NW" then
				landing(LANDINGS[after], y, "Landing")
			end
		end
	end
	counts[k] = string.format("L%d end %d", k, y)
end
-- the top: the last north-west landing, level with the walls' top
parent = root.Level10
landing(LANDINGS.NW, LEVEL_H * 10, "TopLanding")

-- above the top: a spiral of 4 x 4 steps from the top landing, one and a quarter turns up around a column of air at
-- (-26, -10) (clear of the wall bands' last pieces and the room), to a 28 x 28 room centered over the tower, open
-- toward the spiral (west), in the color after green (level 2's aqua). Floor and roof: whole tiles, three walls
-- outside the floor reaching from beside it to the roof's top, a plain ceiling sheet inside.
do
	local topModel = Instance.new("Model")
	topModel.Name = "Top"
	topModel.Parent = root
	parent = topModel
	local wallColor = levelColor(2)
	color = pieceColor(wallColor)
	light, dark = color:Lerp(Color3.new(1, 1, 1), 0.1), color:Lerp(Color3.new(0, 0, 0), 0.06)
	local Y0 = LEVEL_H * 10 -- the top landing's top
	local FLOOR = Y0 + 26 -- the room's floor top
	local function step(pos: Vector3, look: Vector3, top: number, i: number)
		local c = pos + V(0, top - 1, 0)
		part({ Name = "SpiralStep", Size = V(4, 2, 4), CFrame = CFrame.lookAt(c, c + look), Color = if i % 2 == 0 then light else dark })
	end
	step(V(-30, 0, -24), V(0, 0, 1), Y0 + 2, 0) -- off the landing's south edge
	local axis, R, N = V(-26, 0, -10), 8, 9
	for i = 1, N do
		local a = math.rad(270 + 450 * (i - 1) / (N - 1)) -- from north of the axis round to west of the room
		local pos = axis + V(math.cos(a), 0, math.sin(a)) * R
		step(pos, axis - pos, Y0 + 4 + 2.5 * (i - 1), i) -- the last one 2 below the floor, 2 from its edge
	end
	-- one more beside the last one, in front of the middle of the doorway (Brice)
	step(V(-18, 0, 0), V(1, 0, 0), Y0 + 4 + 2.5 * (N - 1), N + 1)
	local room = Instance.new("Model")
	room.Name = "TopRoom"
	room.Parent = topModel
	parent = room
	local fl, fd = wallColor:Lerp(Color3.new(1, 1, 1), 0.08), wallColor:Lerp(Color3.new(0, 0, 0), 0.07)
	local function box(name, a: Vector3, b: Vector3, c: Color3)
		return part({ Name = name, Size = b - a, CFrame = CFrame.new((a + b) / 2), Color = c })
	end
	for x = -14, 10, 4 do
		for z = -14, 10, 4 do
			local c = if ((x + 14) / 4 + (z + 14) / 4) % 2 == 0 then fl else fd
			box("Floor", V(x, FLOOR - 1, z), V(x + 4, FLOOR, z + 4), c)
			box("Roof", V(x, FLOOR + 20, z), V(x + 4, FLOOR + 21, z + 4), c)
		end
	end
	-- side walls end flush with the floor's open edge (x = -14): no lip at the doorway
	box("WallNorth", V(-14, FLOOR - 1, -15), V(15, FLOOR + 21, -14), wallColor)
	box("WallSouth", V(-14, FLOOR - 1, 14), V(15, FLOOR + 21, 15), wallColor)
	box("WallEast", V(14, FLOOR - 1, -14), V(15, FLOOR + 21, 14), wallColor)
	local ceiling = box("Ceiling", V(-14, FLOOR + 19.95, -14), V(14, FLOOR + 20, 14), wallColor)
	ceiling.CanCollide, ceiling.CanQuery, ceiling.CanTouch, ceiling.CastShadow = false, false, false, false
	-- two confetti throwers: 1 x 1 x 2 nozzles in the doorway's top corners against the side walls, small colored paper
	-- bits out of the tip that drift down to about the floor's level, then fade (white square image
	-- rbxassetid://241685484, from Creator Store decal 241685485, tinted per emitter)
	local CONFETTI = {
		Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 230, 60),
		Color3.fromRGB(80, 220, 100), Color3.fromRGB(60, 150, 255), Color3.fromRGB(180, 90, 255),
		Color3.fromRGB(60, 225, 230),
	}
	for _, side in { -1, 1 } do
		local at = V(-14.2, FLOOR + 19.2, 13.3 * side)
		local aim = (V(-1, 0.3, -0.2 * side)).Unit
		local thrower = part({ Name = "ConfettiThrower", Size = V(1, 1, 2), CFrame = CFrame.lookAt(at, at + aim), Color = color })
		thrower.CanCollide, thrower.CanQuery, thrower.CanTouch, thrower.CastShadow = false, false, false, false
		local tip = Instance.new("Attachment")
		tip.Name = "Tip"
		tip.Position = V(0, 0, -1)
		tip.Parent = thrower
		for _, c in CONFETTI do
			local e = Instance.new("ParticleEmitter")
			e.Name = "Confetti"
			e.Texture = "rbxassetid://241685484"
			e.Color = ColorSequence.new(c)
			e.EmissionDirection = Enum.NormalId.Front
			e.Rate = 1
			e.Lifetime = NumberRange.new(2.6, 3)
			e.Speed = NumberRange.new(8, 14)
			e.SpreadAngle = Vector2.new(22, 22)
			e.Acceleration = V(0, -10, 0)
			e.Drag = 1
			e.Size = NumberSequence.new(0.22)
			e.Squash = NumberSequence.new(1)
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-320, 320)
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })
			e.LightInfluence = 0.3
			e.Parent = tip
		end
	end
end
root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return n .. " parts; " .. table.concat(counts, ", ")
