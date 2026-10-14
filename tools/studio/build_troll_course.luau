-- Builds the troll course into Workspace.TrollCourse (Edit, via execute_luau or the command bar; rebuilds from
-- scratch). Brice (2026-10-13): an outside obby like his reference's, our own layout ("doesn't have to be 1-1 but make
-- it polished, pretty and make sense; the entire thing is to troll others"), ending in a box the size of the tower's
-- top room with the Poor Man's Carpet. It starts where the walkway leaves the lobby's west cutout (Base.CutoutLanding,
-- x -52..-40, z -36..-16, top y 8) and heads west in the air (no floor under it yet: Brice will decide).
-- Sections (s = studs west of x -52, d = studs south of z -36): hop tiles, a long lane with a TROLL button at its far
-- end that drops a boulder onto it (Server/TrollButtons.server.luau), four bubbles to hop across with a TROLL button
-- after them that pops them, a narrow bridge over glowing kill strips (tag Kill), a truss wall to climb, white
-- vanishing stairs (tag Vanish) up to the end box. Walkable tops are whole 4 x 4 checker tiles on the base's 4-stud
-- grid (CLAUDE.md building rules); the box's walls stand outside its floor.
local V = Vector3.new
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local WHITE = Color3.fromRGB(248, 248, 252)
local X0, Z0 = -52, -36 -- s = 0, d = 0

-- sky blue (Brice's reference photos are sky blue; colors and sizes from his photos are fine)
local WALL = Color3.fromRGB(86, 166, 232)
local h, sat, val = WALL:ToHSV()
local PIECE = Color3.fromHSV(h, math.min(1, sat * 1.25), val * 0.95)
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
	p.Material = props.Material or Enum.Material.Plastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color or PIECE
	p.Name = props.Name or "Part"
	if p:IsA("Part") and not props.Smooth then
		for _, f in FACES do
			p[f] = Enum.SurfaceType.Studs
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

local function world(s: number, d: number, y: number): Vector3
	return V(X0 - s, y, Z0 + d)
end

-- a box between two (s, d, y) corners
local function box(name: string, s0, d0, y0, s1, d1, y1, props)
	local a, b = world(s0, d0, y0), world(s1, d1, y1)
	local lo, hi = a:Min(b), a:Max(b)
	props = props or {}
	props.Name = name
	props.Size = hi - lo
	props.CFrame = CFrame.new((lo + hi) / 2)
	return part(props)
end

-- whole-tile slab: s0..s1 west, d0..d1 south (multiples of 4), top at y, t thick; checker per tile
local function slab(name: string, s0, s1, d0, d1, top, t)
	t = t or 2
	for s = s0, s1 - 4, 4 do
		for d = d0, d1 - 4, 4 do
			box(name, s, d, top - t, s + 4, d + 4, top, { Color = if ((s + d) / 4) % 2 == 0 then LIGHT else DARK })
		end
	end
end

local function section(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = root
	parent = m
	return m
end

-- a TROLL button: a dark ring with a big red cap you step on (Server/TrollButtons.server.luau sets it up)
local function trollButton(s, d, top, effect: string, target: string)
	local m = Instance.new("Model")
	m.Name = "TrollButton"
	m:SetAttribute("Effect", effect)
	m:SetAttribute("Target", target)
	local at = world(s, d, top)
	local flat = CFrame.Angles(0, 0, math.pi / 2)
	part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = V(0.6, 7, 7), CFrame = CFrame.new(at + V(0, 0.3, 0)) * flat, Color = Color3.fromRGB(45, 45, 50), Smooth = true, Parent = m })
	local cap = part({ Name = "Cap", Shape = Enum.PartType.Cylinder, Size = V(0.8, 5.2, 5.2), CFrame = CFrame.new(at + V(0, 0.75, 0)) * flat, Color = Color3.fromRGB(235, 40, 45), Smooth = true, Parent = m })
	cap.Material = Enum.Material.SmoothPlastic
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 60, 60)
	glow.Range = 10
	glow.Brightness = 1.2
	glow.Parent = cap
	m:AddTag("TrollButton")
	m.Parent = parent
	return m
end

-- 1. hop tiles off the cutout landing (single 4 x 4 tiles, climbing a little)
section("HopTiles")
slab("Hop", 4, 8, 8, 12, 8)
slab("Hop", 12, 16, 4, 8, 9)
slab("Hop", 20, 24, 12, 16, 10)
slab("Hop", 28, 32, 8, 12, 10)

-- 2. the boulder lane: a 12 x 12 start, a 48-long lane 8 wide, a 12 x 12 end with the TROLL button; the boulder lands
-- on the lane's middle and rolls back east (toward the start) and off
section("BoulderLane")
slab("LaneStart", 36, 48, 4, 16, 10)
slab("Lane", 48, 96, 8, 16, 10)
slab("LaneEnd", 96, 108, 4, 16, 10)
local drop = part({ Name = "BoulderDrop", Size = V(1, 0.2, 1), CFrame = CFrame.new(world(68, 12, 10.1)), Attributes = { Roll = V(1, 0, 0) } })
drop.Transparency = 1
drop.CanCollide, drop.CanQuery, drop.CanTouch = false, false, false
trollButton(103, 7, 10, "Boulder", "BoulderDrop")

-- 3. four bubbles to hop across (tag PopBall, group Bubbles), then a 12 x 12 with the TROLL button that pops them
section("Bubbles")
local BUBBLES = { Color3.fromRGB(255, 120, 190), Color3.fromRGB(255, 220, 80), Color3.fromRGB(110, 230, 170), Color3.fromRGB(180, 140, 255) }
for i, c in BUBBLES do
	local s = 108 + 3 + 2.5 + 7.5 * (i - 1)
	local d = if i % 2 == 0 then 8 else 12
	local b = part({ Name = "Bubble", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = CFrame.new(world(s, d, 7.5)), Color = c, Smooth = true, Tags = { "PopBall" }, Attributes = { Group = "Bubbles" } })
	b.Material = Enum.Material.SmoothPlastic
	b.Reflectance = 0.15
end
slab("BubbleEnd", 140, 152, 4, 16, 10)
trollButton(147, 7, 10, "Pop", "Bubbles")

-- 4. a narrow bridge over glowing kill strips (35% of your health per touch: Server/Obby.server.luau)
section("StripBridge")
slab("Bridge", 152, 184, 8, 12, 10)
for _, s in { 158, 166, 174 } do
	box("KillStrip", s, 8, 10, s + 1, 12, 10.4, { Color = WHITE, Neon = true, Tags = { "Kill" } })
end

-- 5. a truss wall to climb: a plank, the truss, a plank on top 12 higher
section("TrussClimb")
slab("Plank", 184, 196, 4, 16, 10)
for d = 4, 14, 2 do
	box("Truss", 196, d, 10, 198, d + 2, 22, { Class = "TrussPart" })
end
slab("Plank", 198, 210, 4, 16, 22)

-- 6. white vanishing stairs (tag Vanish) up to the end box
section("WhiteStairs")
for i, top in { 24, 26, 28, 30 } do
	local s = 214 + 6 * (i - 1)
	box("WhiteStair", s, 4, top - 1, s + 4, 16, top, { Color = WHITE, Tags = { "Vanish" } })
end

-- 7. the end box: the tower's top room size (28 x 28 floor, 20 high inside), open toward the stairs (east); floor and
-- roof whole tiles, three walls outside the floor from beside it to the roof's top, a plain ceiling sheet inside
section("EndBox")
local FLOOR = 32
local fl, fd = WALL:Lerp(Color3.new(1, 1, 1), 0.08), WALL:Lerp(Color3.new(0, 0, 0), 0.07)
for s = 240, 264, 4 do
	for d = -4, 20, 4 do
		local c = if ((s + d) / 4) % 2 == 0 then fl else fd
		box("Floor", s, d, FLOOR - 1, s + 4, d + 4, FLOOR, { Color = c })
		box("Roof", s, d, FLOOR + 20, s + 4, d + 4, FLOOR + 21, { Color = c })
	end
end
box("WallNorth", 240, -5, FLOOR - 1, 269, -4, FLOOR + 21, { Color = WALL })
box("WallSouth", 240, 24, FLOOR - 1, 269, 25, FLOOR + 21, { Color = WALL })
box("WallWest", 268, -4, FLOOR - 1, 269, 24, FLOOR + 21, { Color = WALL })
local ceiling = box("Ceiling", 240, -4, FLOOR + 19.95, 268, 24, FLOOR + 20, { Color = WALL, Smooth = true })
ceiling.CanCollide, ceiling.CanQuery, ceiling.CanTouch, ceiling.CastShadow = false, false, false, false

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
	local turn = (pedestal :: Model):GetPivot().Rotation
	;(pedestal :: Model):PivotTo(CFrame.new(world(254, 10, FLOOR)) * turn)
end

local n = 0
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return n .. " parts; pedestal " .. tostring(pedestal and (pedestal :: Model):GetPivot().Position)
