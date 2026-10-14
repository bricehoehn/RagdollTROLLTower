-- Builds the coil course into Workspace.CoilCourse (Edit, via execute_luau or the command bar; rebuilds from scratch)
-- and puts the free coils' pedestals (Workspace.Shop.SpeedCoilFreePedestal / JumpCoilFreePedestal) in its end box.
-- Brice (2026-10-13, drawn on a screenshot): "another line of obbys" out of the base the other way, an L like the troll
-- course but not ending too close to it, "2 troll buttons ... be creative, something different", a free speed coil and
-- jump coil at the end. From the end of Base.ExitPath (the north exit's path, x 20..36, z -84..-40, top y 0): east
-- along z -96..-84 (a start platform, hop tiles, a conveyor belt with a TROLL pad that runs it backward, tiny cubes,
-- studded balls, a corner), then north (a sweeper: a bar turning around a post on a 28 x 28 floor, with a TROLL pad
-- that spins it fast; pads; white vanishing stairs; the end box). Light purple (agent's pick). Pieces' code:
-- Server/TrollButtons.server.luau, StarterPlayerScripts/TrollButtons.local.luau. Walkable tops are whole 4 x 4
-- checker tiles on the 4-stud grid, 2 thick; the box's walls stand outside its floor (CLAUDE.md building rules).
local V = Vector3.new
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local WHITE = Color3.fromRGB(248, 248, 252)

local WALL = Color3.fromRGB(170, 130, 235)
local hue, sat, val = WALL:ToHSV()
local PIECE = Color3.fromHSV(hue, math.min(1, sat * 1.25), val * 0.95)
local LIGHT, DARK = PIECE:Lerp(Color3.new(1, 1, 1), 0.1), PIECE:Lerp(Color3.new(0, 0, 0), 0.06)
local BELT_L, BELT_D = Color3.fromRGB(78, 74, 92), Color3.fromRGB(62, 58, 74)

local root = workspace:FindFirstChild("CoilCourse")
if root then
	root:Destroy()
end
root = Instance.new("Model")
root.Name = "CoilCourse"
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
	if not props.Smooth then
		for _, f in FACES do
			pcall(function()
				(p :: any)[f] = Enum.SurfaceType.Studs
			end)
		end
	end
	for _, tag in props.Tags or {} do
		p:AddTag(tag)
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
		local even = (math.floor(lo.X / 4 + 0.5) + math.floor(lo.Z / 4 + 0.5)) % 2 == 0
		props.Color = if even then (props.Light or LIGHT) else (props.Dark or DARK)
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

-- e = studs east of x 36 (the exit path's east edge), s = studs south of z -96 (the course is s 0..12), y up
local function at(e: number, s: number, y: number): Vector3
	return V(36 + e, y, -96 + s)
end
-- whole tiles e0..e1, s0..s1 (multiples of 4), top at y, t thick
local function slab(name: string, e0, e1, s0, s1, top, t, props)
	t = t or 2
	for e = e0, e1 - 4, 4 do
		for s = s0, s1 - 4, 4 do
			local p = {}
			for k, v in props or {} do
				p[k] = v
			end
			cube(name, at(e, s, top - t), at(e + 4, s + 4, top), p)
		end
	end
end

-- a TROLL pad (Server/TrollButtons): a thin dark studded frame, a green studded cap
local function trollPad(e, s, top, effect: string, target: string)
	local m = Instance.new("Model")
	m.Name = "TrollButton"
	m:SetAttribute("Effect", effect)
	m:SetAttribute("Target", target)
	local c = at(e, s, top)
	part({ Name = "Frame", Size = V(3.6, 0.3, 3.6), CFrame = CFrame.new(c + V(0, 0.15, 0)), Color = Color3.fromRGB(52, 54, 60), Parent = m })
	part({ Name = "Cap", Size = V(2.8, 0.3, 2.8), CFrame = CFrame.new(c + V(0, 0.45, 0)), Color = Color3.fromRGB(70, 205, 90), Parent = m })
	m:AddTag("TrollButton")
	m.Parent = parent
end

-- 1. the start: 16 x 12 off the exit path's end (x 20..36), then three hop tiles stepping up
section("Start")
-- (green and 1 thick like the exit path it carries on from: Brice, 2026-10-13)
slab("Start", -16, 0, 0, 12, 0, 1, { Light = Color3.fromRGB(134, 227, 152), Dark = Color3.fromRGB(116, 211, 135) })
-- (the last one off to the side: a body the trolled belt throws back off its start misses it and falls)
for i, t in { { 4, 4, 1 }, { 12, 0, 2 }, { 20, 8, 3 } } do
	slab("Hop", t[1], t[1] + 4, t[2], t[2] + 4, t[3])
end
local e, y = 24, 4

-- 2. the conveyor belt (40 long, carries you forward) onto a 12 x 12 with the TROLL pad that runs it backward
section("Treadmill")
do
	local belt = Instance.new("Model")
	belt.Name = "Conveyor"
	slab("Belt", e + 4, e + 44, 0, 12, y, 2, { Parent = belt, Light = BELT_L, Dark = BELT_D })
	local mid = at(e + 24, 6, y + 0.025)
	local arrows = part({ Name = "Arrows", Size = V(8, 0.05, 40), CFrame = CFrame.lookAt(mid, mid + V(1, 0, 0)), Smooth = true, Parent = belt, Tags = { "ChevronPath" } })
	arrows.Transparency = 1
	arrows.CanCollide, arrows.CanQuery, arrows.CanTouch, arrows.CastShadow = false, false, false, false
	arrows:SetAttribute("Speed", 6)
	arrows:SetAttribute("Spacing", 6)
	belt:SetAttribute("Speed", 6)
	belt.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	belt:AddTag("Belt")
	belt.Parent = parent
	e += 44
	slab("BeltEnd", e, e + 12, 0, 12, y)
	trollPad(e + 8, 10, y, "Belt", "Conveyor")
	e += 12
end

-- 3. tiny cubes: single 4 x 4 tiles side to side, climbing
section("Tiny")
for i, s in { 0, 8, 4, 0, 8, 4 } do
	slab("Cube", e + 4, e + 8, s, s + 4, y + math.floor(i / 2))
	e += 8
end
y += 3

-- 4. studded balls to hop across
section("Balls")
for i = 1, 4 do
	part({ Name = "Ball", Shape = Enum.PartType.Ball, Size = V(5, 5, 5), CFrame = CFrame.new(at(e + 5.5 + 7.5 * (i - 1), if i % 2 == 0 then 4 else 8, y - 2.5)), Color = if i % 2 == 0 then LIGHT else DARK })
end
e += 32
y += 1

-- 5. the corner: everything after it is built going east, then turned a quarter about its middle to go north
section("Corner")
slab("Corner", e + 4, e + 16, 0, 12, y)
local corner = at(e + 10, 6, 0)
e += 16

-- 6. the sweeper: a 28 x 28 floor, a post in the middle, a bar 28 long turning around it (corners are safe), then a
-- 12 x 12 with the TROLL pad that spins it fast
section("Sweep")
y += 2
do
	local m = Instance.new("Model")
	m.Name = "Sweeper"
	slab("Floor", e + 4, e + 32, -8, 20, y, 2, { Parent = m })
	local c = at(e + 18, 6, y)
	part({ Name = "Hub", Size = V(2, 6, 2), CFrame = CFrame.new(c + V(0, 3, 0)), Color = Color3.fromRGB(52, 54, 60), Parent = m })
	local bar = part({ Name = "Bar", Size = V(28, 1.6, 1.6), CFrame = CFrame.new(c + V(0, 1.2, 0)), Color = Color3.fromRGB(225, 45, 45), Parent = m })
	bar.CanCollide, bar.CanQuery = false, false -- (the server knocks you limp when it reaches you: no shove)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m:AddTag("Sweeper")
	m.Parent = parent
	e += 32
	slab("SweepEnd", e + 4, e + 16, 0, 12, y)
	trollPad(e + 12, 10, y, "Sweeper", "Sweeper")
	e += 16
end

-- 7. pads: three 8 x 8 pads side to side, climbing
section("Pads")
for i = 1, 3 do
	local s = if i % 2 == 1 then 4 else 0
	slab("Pad", e + 4, e + 12, s, s + 8, y + i)
	e += 12
end
y += 3

-- 8. white vanishing stairs (tag Vanish: Server/Obby) up to the end box
section("WhiteStairs")
for i = 1, 4 do
	cube("WhiteStair", at(e + 2 + 6 * (i - 1), 0, y + 2 * i - 1), at(e + 6 + 6 * (i - 1), 12, y + 2 * i), { Color = WHITE, Tags = { "Vanish" } })
end
e += 28
y += 10

-- 9. the end box: the tower's top room size (28 x 28 floor, 20 high inside), open toward the course; floor and roof
-- whole tiles, three walls outside the floor, a plain ceiling sheet inside; the two coils' pedestals in it
section("EndBox")
local fl, fd = WALL:Lerp(Color3.new(1, 1, 1), 0.08), WALL:Lerp(Color3.new(0, 0, 0), 0.07)
for ee = e, e + 24, 4 do
	for s = -8, 16, 4 do
		local shade = if ((ee + s) / 4) % 2 == 0 then fl else fd
		cube("Floor", at(ee, s, y - 1), at(ee + 4, s + 4, y), { Color = shade })
		cube("Roof", at(ee, s, y + 20), at(ee + 4, s + 4, y + 21), { Color = shade })
	end
end
cube("WallLeft", at(e, -9, y - 1), at(e + 29, -8, y + 21), { Color = WALL })
cube("WallRight", at(e, 20, y - 1), at(e + 29, 21, y + 21), { Color = WALL })
cube("WallBack", at(e + 28, -8, y - 1), at(e + 29, 20, y + 21), { Color = WALL })
local ceiling = cube("Ceiling", at(e, -8, y + 19.95), at(e + 28, 20, y + 20), { Color = WALL, Smooth = true })
ceiling.CanCollide, ceiling.CanQuery, ceiling.CanTouch, ceiling.CastShadow = false, false, false, false
local prizes = { SpeedCoilFree = at(e + 16, 0, y), JumpCoilFree = at(e + 16, 12, y) }

-- the turn north
local turn = CFrame.new(corner) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(-corner)
for _, name in { "Sweep", "Pads", "WhiteStairs", "EndBox" } do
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

root.Parent = workspace

-- the prizes: pedestals like the top room's (Workspace.Shop.<Item>Pedestal), facing the way you come in (south)
local shop = workspace:FindFirstChild("Shop")
local template = shop and shop:FindFirstChild("MagicCarpetTopPedestal")
local placed = {}
for item, spot in prizes do
	local name = item .. "Pedestal"
	local pedestal = shop and shop:FindFirstChild(name)
	if shop and template and not pedestal then
		pedestal = template:Clone()
		for _, old in { "Display", "PromptPoint", "Label" } do
			local o = (pedestal :: Model):FindFirstChild(old)
			if o then
				o:Destroy()
			end
		end
		pedestal.Name = name
		pedestal:SetAttribute("Item", item)
		pedestal.Parent = shop
	end
	if pedestal then
		local where = turn * spot
		;(pedestal :: Model):PivotTo(CFrame.lookAt(where, where + turn:VectorToWorldSpace(V(-1, 0, 0))))
		table.insert(placed, name .. " " .. tostring(where))
	end
end

local n = 0
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return string.format("%d parts; end box floor y %d; %s", n, y, table.concat(placed, "; "))
