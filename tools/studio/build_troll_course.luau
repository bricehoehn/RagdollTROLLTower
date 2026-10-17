-- Builds the troll course into Workspace.TrollCourse (Edit, via execute_luau or the command bar; rebuilds from
-- scratch) and puts Workspace.Shop.PoorCarpetPedestal in its end box. Brice (2026-10-13): an outside obby with the
-- trend of his reference's (our own layout: "doesn't have to be 1-1 but make it polished, pretty and make sense; the
-- entire thing is to troll others"), then "turn and go straight", the boulder rolling down a ramp, small green studded
-- TROLL pads, studded balls, "roughly triple the length". In the air for now (Brice decides the floor later).
-- Out of the lobby's west cutout (Base.CutoutLanding, x -52..-40, z -36..-16, top y 8): hop tiles west, a corner
-- landing, then north (-z), turning east at the plank bridge (Brice: "L shaped"): blocks, the boulder ramp (TROLL pad at the top drops a boulder that rolls down
-- it), pads, four bubbles (TROLL pad after them pops them), a kill-strip lane, a zigzag, a truss climb, pegs, a white
-- plank bridge (TROLL pad after it pops it), tiny cubes, studded balls, big blocks, white vanishing stairs, and the end
-- box: the tower's top room's size, open toward the course, with the Poor Man's Carpet. TROLL pads: tag TrollButton,
-- Server/TrollButtons.server.luau. Walkable tops are whole 4 x 4 checker tiles on the base's 4-stud grid (the ramp's
-- are 4 x 4 along its slope); the box's walls stand outside its floor (CLAUDE.md building rules). Blocks and slabs are
-- 2 thick at most (Brice, 2026-10-13: "make any 4 stud thickness areas here 2 studs", tops kept, bottoms shaved).
local V = Vector3.new
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local WHITE = Color3.fromRGB(248, 248, 252)

-- sky blue (Brice's reference photos; colors from his photos are fine)
local WALL = Color3.fromRGB(86, 166, 232)
local hue, sat, val = WALL:ToHSV()
local PIECE = Color3.fromHSV(hue, math.min(1, sat * 1.25), val * 0.95)
local LIGHT, DARK = PIECE:Lerp(Color3.new(1, 1, 1), 0.1), PIECE:Lerp(Color3.new(0, 0, 0), 0.06)

local root = workspace:FindFirstChild("TrollCourse")
if root then
	root:Destroy()
end
root = Instance.new("Model")
root.Name = "TrollCourse"
local parent: Instance = root

local function part(props): BasePart
	local p = Instance.new(props.Class or "Part")
	p.Anchored = true
	p.Material = Enum.Material.Plastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color or PIECE
	p.Name = props.Name or "Part"
	if p:IsA("BasePart") and not props.Smooth then
		for _, f in FACES do
			pcall(function()
				(p :: any)[f] = Enum.SurfaceType.Studs
			end)
		end
	end
	for _, tag in props.Tags or {} do
		p:AddTag(tag)
	end
	for k, v in props.Attributes or {} do
		p:SetAttribute(k, v)
	end
	if props.Neon then
		p.Material = Enum.Material.Neon
		p.CanCollide = false
		p.CastShadow = false
	end
	p.Parent = props.Parent or parent
	return p
end

-- an axis-aligned box between two world corners, checker shade from its corner on the 4-stud grid
local function cube(name: string, a: Vector3, b: Vector3, props)
	local lo, hi = a:Min(b), a:Max(b)
	props = props or {}
	props.Name = name
	props.Size = hi - lo
	props.CFrame = CFrame.new((lo + hi) / 2)
	if not props.Color then
		props.Color = if (math.floor(lo.X / 4 + 0.5) + math.floor(lo.Z / 4 + 0.5)) % 2 == 0 then LIGHT else DARK
	end
	return part(props)
end

local function section(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = root
	parent = m
	return m
end

-- the north leg: f = studs north of z -32, w = studs east of x -92 (the course is w 0..12), y up
local function at(f: number, w: number, y: number): Vector3
	return V(-92 + w, y, -32 - f)
end
-- whole tiles f0..f1, w0..w1 (multiples of 4), top at y, t thick
local function slab(name: string, f0, f1, w0, w1, top, t)
	t = t or 2
	for f = f0, f1 - 4, 4 do
		for w = w0, w1 - 4, 4 do
			cube(name, at(f, w, top - t), at(f + 4, w + 4, top))
		end
	end
end

-- a TROLL pad: a thin dark studded frame with a green studded cap (red while it waits: Server/TrollButtons)
local function trollPad(f, w, top, effect: string, target: string)
	local m = Instance.new("Model")
	m.Name = "TrollButton"
	m:SetAttribute("Effect", effect)
	m:SetAttribute("Target", target)
	local c = at(f, w, top)
	part({ Name = "Frame", Size = V(3.6, 0.3, 3.6), CFrame = CFrame.new(c + V(0, 0.15, 0)), Color = Color3.fromRGB(52, 54, 60), Parent = m })
	part({ Name = "Cap", Size = V(2.8, 0.3, 2.8), CFrame = CFrame.new(c + V(0, 0.45, 0)), Color = Color3.fromRGB(70, 205, 90), Parent = m })
	m:AddTag("TrollButton")
	m.Parent = parent
end

-- 1. hop tiles west out of the cutout landing (single 4 x 4 tiles), to the corner landing
section("HopTiles")
for _, t in { { -56, -32, 8 }, { -64, -28, 9 }, { -72, -32, 10 } } do
	cube("Hop", V(t[1] - 4, t[3] - 2, t[2] - 4), V(t[1], t[3], t[2]))
end
section("Corner")
slab("Corner", -12, 0, 0, 12, 10) -- (x -92..-80, z -32..-20: where it turns north)

local f, y = 0, 10 -- the cursor: where the next section starts, and the height there

-- 2. blocks: three 8 x 8 blocks, stepping up
section("Blocks")
for i = 1, 3 do
	local w = if i % 2 == 1 then 0 else 4
	slab("Block", f + 4, f + 12, w, w + 8, y + i)
	f += 12
end
y += 3

-- 3. the boulder ramp: a 12 x 12 landing, a ramp 12 wide climbing 20 over 48 (52 along the slope: 13 whole tiles,
-- ~23 degrees) on a solid wedge, a 12 x 12 top with the TROLL pad; the boulder lands near the ramp's top and rolls
-- down it onto whoever is climbing
section("BoulderRamp")
slab("RampFoot", f + 4, f + 16, 0, 12, y)
f += 16
do
	local run, rise, t = 48, 20, 2
	local fwd = V(0, 0, -1)
	local side = V(1, 0, 0)
	local up = (fwd * run + V(0, rise, 0)).Unit -- along the slope
	local normal = side:Cross(up) -- (out of the ramp's top)
	if normal.Y < 0 then
		normal = -normal
	end
	local foot = at(f, 0, y) -- the ramp's low edge, west corner, on its top
	for i = 0, 12 do
		for j = 0, 2 do
			local center = foot + up * (4 * i + 2) + side * (4 * j + 2) - normal * (t / 2)
			part({ Name = "Ramp", Size = V(4, t, 4), CFrame = CFrame.fromMatrix(center, side, normal), Color = if (i + j) % 2 == 0 then LIGHT else DARK })
		end
	end
	-- the solid body under it: a wedge from the tiles' underside, high end north
	local a = foot + side * 6 - normal * t
	local b = a + up * 52
	local wedge = part({ Class = "WedgePart", Name = "RampBody", Size = V(12, rise, run), CFrame = CFrame.lookAt((a + b) / 2, (a + b) / 2 - fwd), Color = WALL })
	wedge.CFrame = CFrame.lookAt((a + b) / 2, (a + b) / 2 - fwd)
	-- where the boulder lands: 10 from the top, the ramp's up as its up
	local landAt = foot + up * 40 + side * 6 + normal * 0.05
	local drop = part({ Name = "BoulderDrop", Size = V(1, 0.1, 1), CFrame = CFrame.fromMatrix(landAt, side, normal), Attributes = { Roll = V(0, 0, 1) } })
	drop.Transparency = 1
	drop.CanCollide, drop.CanQuery, drop.CanTouch = false, false, false
	f += run
	y += rise
end
slab("RampTop", f, f + 12, 0, 12, y)
trollPad(f + 8, 10, y, "Boulder", "BoulderDrop")
f += 12

-- 4. pads: five 8 x 8 pads, 2 thick, side to side, climbing 2
section("Pads")
for i = 1, 5 do
	local w = if i % 2 == 1 then 4 else 0
	slab("Pad", f + 4, f + 12, w, w + 8, y + (if i > 3 then 1 else 0), 2)
	f += 12
end
y += 1

-- 5. four studded bubbles to hop across (tag TrollPop, group Bubbles), then a 12 x 12 with the TROLL pad that pops them
section("Bubbles")
local BUBBLES = { Color3.fromRGB(255, 120, 190), Color3.fromRGB(255, 220, 80), Color3.fromRGB(110, 230, 170), Color3.fromRGB(180, 140, 255) }
for i, c in BUBBLES do
	local w = if i % 2 == 0 then 4 else 8
	part({ Name = "Bubble", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = CFrame.new(at(f + 5.5 + 7.5 * (i - 1), w, y - 2.5)), Color = c, Tags = { "TrollPop" }, Attributes = { Group = "Bubbles" } })
end
f += 32
slab("BubbleEnd", f, f + 12, 0, 12, y)
trollPad(f + 8, 10, y, "Pop", "Bubbles")
f += 12

-- 6. a kill-strip lane: four 8-long slabs stepping up, a glowing strip across each (35% of your health per touch)
section("StripLane")
for i = 1, 4 do
	slab("StripTile", f, f + 8, 0, 12, y + i, 2)
	cube("KillStrip", at(f + 3.5, 0, y + i), at(f + 4.5, 12, y + i + 0.4), { Color = WHITE, Neon = true, Tags = { "Kill" } })
	f += 8
end
y += 4

-- 7. a zigzag: a 4-wide path snaking across the 12
section("Zigzag")
local d, dir = 0, 1
for c = 0, 9 do
	slab("Zigzag", f + 4 * c, f + 4 * c + 4, d, d + 4, y, 2)
	if c % 2 == 0 and c < 9 then
		for _ = 1, 2 do
			d += 4 * dir
			slab("Zigzag", f + 4 * c, f + 4 * c + 4, d, d + 4, y, 2)
		end
		dir = -dir
	end
end
f += 44

-- 8. a truss climb: a plank, a 12-high truss block (4 deep: its top is walkable) against it, a plank on top
section("TrussClimb")
slab("Plank", f, f + 12, 0, 12, y)
for w = 0, 10, 2 do
	for k = 0, 1 do
		part({ Class = "TrussPart", Name = "Truss", Size = V(2, 12, 2), CFrame = CFrame.new(at(f + 13 + 2 * k, w + 1, y + 6)) })
	end
end
y += 12
slab("Plank", f + 16, f + 28, 0, 12, y)
f += 28

-- 9. swings (Brice, 2026-10-13: "swinging parts like this ... make sure bars are suspending them", in place of four of
-- five pegs): a peg across the path, then three 8 x 12 boards hanging on two ropes each, 16 below a frame (four posts
-- on the truss climb's top plank and the bridge's first platform, a beam along each edge, a bar over each board).
-- Each board's model is tagged Swing (StarterPlayerScripts/Swings.local.luau swings it on each client; boards a sixth
-- of a swing apart; GameConfig.Swings).
section("Swings")
part({ Name = "Peg", Shape = Enum.PartType.Cylinder, Size = V(12, 4, 4), CFrame = CFrame.new(at(f + 5, 6, y - 2)), Color = DARK })
do
	local top = y + 17 -- the frame's top; the bars' undersides (where the ropes hang from) are 16 above the boards
	local f0, f1 = f - 1, f + 41 -- (the posts: the truss plank's north corners, the bridge platform's south ones)
	for _, ff in { f0, f1 - 1 } do
		for _, w in { 0, 11 } do
			cube("Post", at(ff, w, y), at(ff + 1, w + 1, top - 1), { Color = WALL })
		end
		cube("Bar", at(ff, 1, top - 1), at(ff + 1, 11, top), { Color = WALL })
	end
	for _, w in { 0, 11 } do
		cube("Beam", at(f0, w, top - 1), at(f1, w + 1, top), { Color = WALL })
	end
	-- (boards 8 deep, the path's full 12 wide, 2.25 apart at rest, peg to bridge; Brice, 2026-10-17: half of players
	-- quit here with 4-deep boards 5.25 apart)
	for i, c in { 13.25, 23.5, 33.75 } do
		cube("Bar", at(f + c - 0.5, 1, top - 1), at(f + c + 0.5, 11, top), { Color = WALL })
		local m = Instance.new("Model")
		m.Name = "Swing"
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		for j, w in { 0, 4, 8 } do
			for k, d in { -4, 0 } do
				cube("Board", at(f + c + d, w, y - 1), at(f + c + d + 4, w + 4, y), { Color = if (i + j + k) % 2 == 0 then LIGHT else DARK, Parent = m })
			end
		end
		for _, w in { 1.5, 10.5 } do
			local rope = part({ Name = "Rope", Shape = Enum.PartType.Cylinder, Size = V(16, 0.3, 0.3), CFrame = CFrame.new(at(f + c, w, y + 8)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(70, 74, 82), Smooth = true, Parent = m })
			rope.Material = Enum.Material.SmoothPlastic
			rope.CanCollide, rope.CanQuery, rope.CanTouch = false, false, false
		end
		m:SetAttribute("Pivot", at(f + c, 6, top - 1))
		m:SetAttribute("Axis", V(1, 0, 0))
		m:SetAttribute("Phase", (i - 1) / 6)
		m:AddTag("Swing")
		m.Parent = parent
	end
end
f += 40

-- 10. the plank bridge: a 12 x 12, six white planks 4 deep with 3-stud gaps to jump (Brice: "spread these out"; tag
-- TrollPop, group Planks), a 12 x 12 with the TROLL pad that pops them
section("PlankBridge")
slab("BridgeStart", f, f + 12, 0, 12, y)
-- the course turns right here (Brice, 2026-10-13: "have the entire thing turn ... L shaped like shown"): everything
-- from this platform on is built going north as before, then turned a quarter about its middle to go east (below)
local corner = at(f + 6, 6, 0)
f += 12
for i = 0, 5 do
	cube("Plank", at(f + 3 + 7 * i, 2, y - 1), at(f + 7 + 7 * i, 10, y), { Color = WHITE, Tags = { "TrollPop" }, Attributes = { Group = "Planks" } })
end
f += 44
slab("BridgeEnd", f, f + 12, 0, 12, y)
trollPad(f + 8, 10, y, "Pop", "Planks")
f += 12

-- 11. tiny cubes: single 4 x 4 tiles side to side, climbing
section("Tiny")
for i, w in { 0, 8, 4, 0, 8, 4 } do
	slab("Cube", f + 4, f + 8, w, w + 4, y + math.floor(i / 2), 2)
	f += 8
end
y += 3

-- 12. studded balls to hop across
section("Balls")
for i = 1, 5 do
	part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = CFrame.new(at(f + 5.5 + 7.5 * (i - 1), if i % 2 == 0 then 4 else 8, y - 2.5)), Color = if i % 2 == 0 then LIGHT else DARK })
end
f += 44
slab("BallsEnd", f, f + 12, 0, 12, y)
f += 12

-- 13. big blocks: four 8 x 8 blocks stepping up 2 each
section("BigBlocks")
for i = 1, 4 do
	local w = if i % 2 == 1 then 4 else 0
	slab("Block", f + 4, f + 12, w, w + 8, y + 2 * i)
	f += 12
end
y += 8

-- 14. white vanishing stairs (tag Vanish) up to the end box
section("WhiteStairs")
for i = 1, 4 do
	cube("WhiteStair", at(f + 2 + 6 * (i - 1), 0, y + 2 * i - 1), at(f + 6 + 6 * (i - 1), 12, y + 2 * i), { Color = WHITE, Tags = { "Vanish" } })
end
f += 28
y += 10

-- 15. the end box: the tower's top room size (28 x 28 floor, 20 high inside), open toward the course (south); floor
-- and roof whole tiles, three walls outside the floor from beside it to the roof's top, a plain ceiling sheet inside
section("EndBox")
local fl, fd = WALL:Lerp(Color3.new(1, 1, 1), 0.08), WALL:Lerp(Color3.new(0, 0, 0), 0.07)
for ff = f, f + 24, 4 do
	for w = -8, 16, 4 do
		local shade = if ((ff + w) / 4) % 2 == 0 then fl else fd
		cube("Floor", at(ff, w, y - 1), at(ff + 4, w + 4, y), { Color = shade })
		cube("Roof", at(ff, w, y + 20), at(ff + 4, w + 4, y + 21), { Color = shade })
	end
end
cube("WallWest", at(f, -9, y - 1), at(f + 29, -8, y + 21), { Color = WALL })
cube("WallEast", at(f, 20, y - 1), at(f + 29, 21, y + 21), { Color = WALL })
cube("WallNorth", at(f + 28, -8, y - 1), at(f + 29, 20, y + 21), { Color = WALL })
local ceiling = cube("Ceiling", at(f, -8, y + 19.95), at(f + 28, 20, y + 20), { Color = WALL, Smooth = true })
ceiling.CanCollide, ceiling.CanQuery, ceiling.CanTouch, ceiling.CastShadow = false, false, false, false

-- the turn (see the bridge): everything from the bridge's first platform on goes east instead of north
local turn = CFrame.new(corner) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.new(-corner)
for _, name in { "PlankBridge", "Tiny", "Balls", "BigBlocks", "WhiteStairs", "EndBox" } do
	local m = root:FindFirstChild(name) :: Model
	m:PivotTo(turn * m:GetPivot())
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then -- (back onto exact numbers: the quarter turn leaves ~0.00003 errors)
			local c = { p.CFrame:GetComponents() }
			for k, v in c do
				c[k] = if k <= 3 then math.round(v * 1000) / 1000 else math.round(v * 1e6) / 1e6
			end
			p.CFrame = CFrame.new(table.unpack(c))
		end
	end
end
local prize = turn * at(f + 14, 6, y)

root.Parent = workspace

-- the prize: a pedestal in the box's middle (Workspace.Shop.PoorCarpetPedestal, a copy of the top room's)
local shop = workspace:FindFirstChild("Shop")
local pedestal = shop and shop:FindFirstChild("PoorCarpetPedestal")
if shop and not pedestal then
	local top = shop:FindFirstChild("MagicCarpetTopPedestal")
	if top then
		pedestal = top:Clone()
		for _, old in { "Display", "PromptPoint" } do
			local o = (pedestal :: Model):FindFirstChild(old)
			if o then
				o:Destroy()
			end
		end
		pedestal.Name = "PoorCarpetPedestal"
		pedestal:SetAttribute("Item", "PoorCarpet")
		pedestal.Parent = shop
	end
end
if pedestal then
	-- facing the way you come in (west, since the turn)
	;(pedestal :: Model):PivotTo(CFrame.lookAt(prize, prize + turn:VectorToWorldSpace(V(0, 0, 1))))
end

local n = 0
for _, dd in root:GetDescendants() do
	if dd:IsA("BasePart") then
		n += 1
	end
end
return string.format("%d parts; course %d studs long, end box floor y %d; pedestal %s", n, f + 28, y, tostring(prize))
