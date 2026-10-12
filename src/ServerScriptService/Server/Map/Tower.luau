-- The tower: rainbow wall bands, then per floor a landing (checkpoint + sign), a leg to the center
-- hub and a leg out to the next floor's landing; the summit with the crown on top.
-- Every floor's folder carries a Floor attribute (Server/Progress reads it to know where players stand).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Obstacles = require(script.Parent.Obstacles)

local C = MapConfig.Colors
local IN = MapConfig.INNER_HALF
local WALL = MapConfig.WALL
local FLOORS = MapConfig.FLOORS
local LEG_LENGTH = IN - MapConfig.LANDING_DEPTH - MapConfig.HUB / 2
local LEG_RISE = MapConfig.FLOOR_HEIGHT / 2

local Tower = {}

-- sideways axis of the arm pointing toward side d (lanes sit at +-LANE_OFFSET along it)
local function across(d: Vector3): Vector3
	return d:Cross(Vector3.yAxis)
end

local function floorFolder(root: Instance, n: number): Folder
	local folder = Instance.new("Folder")
	folder.Name = string.format("Floor%02d", n)
	folder:SetAttribute("Floor", n)
	folder.Parent = root
	return folder
end

-- one wall slab between two heights, on side d; the south wall's first band gets the entrance hole
local function wallBand(parent: Instance, d: Vector3, y0: number, y1: number, hue: number, door: boolean)
	local paint = { hue, C.WallSaturation, C.WallValue }
	local h = y1 - y0
	local center = d * (IN + WALL / 2) + Vector3.new(0, (y0 + y1) / 2, 0)
	local long = 2 * (IN + WALL) -- south/north walls cover the corners
	local alongX = d.X == 0
	local function slab(width: number, height: number, offset: number, cy: number)
		local size = if alongX then Vector3.new(width, height, WALL) else Vector3.new(WALL, height, width)
		local shift = if alongX then Vector3.new(offset, 0, 0) else Vector3.new(0, 0, offset)
		Make.part({
			Name = "Wall",
			Size = size,
			CFrame = CFrame.new(Vector3.new(center.X, cy, center.Z) + shift),
			Parent = parent,
			Paint = paint,
		})
	end
	local width = if alongX then long else 2 * IN
	if not door then
		slab(width, h, 0, center.Y)
		return
	end
	local dw, dh = MapConfig.DOOR.X, MapConfig.DOOR.Y
	local doorBottom = MapConfig.floorY(1)
	local side = (width - dw) / 2
	slab(side, h, -(dw + side) / 2, center.Y)
	slab(side, h, (dw + side) / 2, center.Y)
	slab(dw, doorBottom - 2 - y0, 0, (y0 + doorBottom - 2) / 2) -- the lava run's threshold fills the last 2 studs
	slab(dw, y1 - (doorBottom + dh), 0, (doorBottom + dh + y1) / 2)
end

local function walls(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Walls"
	folder.Parent = root
	local summit = FLOORS + 1
	for n = 1, summit do
		local y0 = if n == 1 then MapConfig.LAVA_Y - 10 else MapConfig.floorY(n) - 8
		local y1 = if n == summit then MapConfig.floorY(n) + MapConfig.PARAPET else MapConfig.floorY(n) + 24
		for i, d in MapConfig.SIDES do
			wallBand(folder, d, y0, y1, MapConfig.floorHue(n), n == 1 and i == 1)
		end
	end
	-- the game's name on the outside of the south wall, above the entrance
	local south = MapConfig.SIDES[1]
	local pos = south * (IN + WALL + 0.3) + Vector3.new(0, 60, 0)
	Make.sign(folder, CFrame.lookAt(pos, pos + south), Vector2.new(170, 50), "TROLL RAGDOLL TOWER", {
		Board = false,
		Stroke = 10,
	})
end

-- landing on side d at height y: checkpoint pad + floor sign; returns the pad
local function landing(folder: Instance, n: number, label: string)
	local d = MapConfig.side(n)
	local y = MapConfig.floorY(n)
	local hue = MapConfig.floorHue(n)
	local depth, width = MapConfig.LANDING_DEPTH, MapConfig.LANDING_WIDTH
	local size = if d.X == 0 then Vector3.new(width, 2, depth) else Vector3.new(depth, 2, width)
	Make.part({
		Name = "Landing",
		Size = size,
		CFrame = CFrame.new(d * (IN - depth / 2) + Vector3.new(0, y - 1, 0)),
		Parent = folder,
		Paint = { hue },
	})
	local padPos = d * (IN - 8) + Vector3.new(0, y + 0.2, 0)
	local pad = Make.part({
		Name = "Checkpoint",
		Size = Vector3.new(8, 0.4, 8),
		CFrame = CFrame.lookAt(padPos, padPos - d), -- faces into the tower (respawns face this way)
		Parent = folder,
		Color = C.Checkpoint,
		Material = Enum.Material.Neon,
		Studs = false,
		Tags = { "Checkpoint" },
		Attributes = { Floor = n },
	})
	-- floor 1's sign goes above the entrance door, which opens onto its landing
	local signY = if n == 1 then MapConfig.DOOR.Y + 6 else 11
	local signPos = d * (IN - 0.3) + Vector3.new(0, y + signY, 0)
	Make.sign(folder, CFrame.lookAt(signPos, signPos - d), Vector2.new(22, 8), label, { Paint = { hue, 0.85, 0.5 } })
	return pad
end

local function leg(folder: Instance, n: number, kind: string, origin: Vector3, fwd: Vector3, rng: Random)
	local L = Obstacles.lane({
		Origin = origin,
		Fwd = fwd,
		Length = LEG_LENGTH,
		Rise = LEG_RISE,
		Parent = folder,
		Hue = MapConfig.floorHue(n),
		Difficulty = (n - 1) / math.max(1, FLOORS - 1),
		Rng = rng,
	})
	Obstacles.Kinds[kind](L)
end

-- two ledges per floor in the empty corners of the shaft (clear of the legs, which run along the
-- middle lines): falling players can land on them, and they fill the shaft. Each corner gets one
-- every second floor.
local CORNERS = { Vector2.new(1, 1), Vector2.new(1, -1), Vector2.new(-1, -1), Vector2.new(-1, 1) }
local function ledges(folder: Instance, n: number, rng: Random)
	for _, q in { n % 4, (n + 2) % 4 } do
		local corner = CORNERS[q + 1]
		local size = rng:NextNumber(10, 14)
		local x = corner.X * rng:NextNumber(22 + size / 2, IN - 6 - size / 2)
		local z = corner.Y * rng:NextNumber(22 + size / 2, IN - 6 - size / 2)
		local top = MapConfig.floorY(n) + rng:NextNumber(4, 26)
		Make.part({
			Name = "Ledge",
			Size = Vector3.new(size, 2, size),
			CFrame = CFrame.new(x, top - 1, z),
			Parent = folder,
			Paint = { MapConfig.floorHue(n) + 0.08, 0.6 },
		})
	end
end

local function summit(root: Instance)
	local n = FLOORS + 1
	local folder = floorFolder(root, n)
	landing(folder, n, "THE TOP!")
	local d = MapConfig.side(n)
	local y = MapConfig.floorY(n)
	local hue = MapConfig.floorHue(n)
	-- wide steps from the landing up to the crown platform (on the side away from the last leg)
	local steps = Obstacles.lane({
		Origin = d * (IN - MapConfig.LANDING_DEPTH) + across(d) * MapConfig.LANE_OFFSET + Vector3.new(0, y, 0),
		Fwd = -d,
		Length = 49,
		Rise = 8,
		Parent = folder,
		Hue = hue,
		Difficulty = 0,
		Rng = Random.new(0),
	})
	for i = 1, 5 do
		steps.block(12, 2, 9.8, (i - 0.5) * 9.8, 0, 8 * i / 5)
	end
	local top = y + 8
	Make.part({
		Name = "CrownPlatform",
		Size = Vector3.new(30, 2, 30),
		CFrame = CFrame.new(0, top - 1, 0),
		Parent = folder,
		Paint = { hue + 0.1 },
		Tags = { "Summit" },
	})
	-- the crown: gold pedestal, ring, five points, a gem
	local gold = { Color = C.Gold, Material = Enum.Material.Metal, Studs = false, Parent = folder }
	local function goldPart(name, shape, size, cf)
		local props = table.clone(gold)
		props.Name, props.Shape, props.Size, props.CFrame = name, shape, size, cf
		return Make.part(props)
	end
	local up = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this stands them up
	goldPart("Pedestal", Enum.PartType.Cylinder, Vector3.new(4, 8, 8), CFrame.new(0, top + 2, 0) * up)
	goldPart("CrownRing", Enum.PartType.Cylinder, Vector3.new(3, 9, 9), CFrame.new(0, top + 5.5, 0) * up)
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2
		goldPart(
			"CrownPoint",
			Enum.PartType.Block,
			Vector3.new(1.6, 4, 1.6),
			CFrame.new(math.cos(a) * 3.6, top + 8.5, math.sin(a) * 3.6) * CFrame.Angles(0, -a, math.rad(10))
		)
	end
	Make.part({
		Name = "Gem",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.6, 2.6, 2.6),
		CFrame = CFrame.new(0, top + 7.8, 0),
		Parent = folder,
		Color = Color3.fromRGB(255, 40, 90),
		Material = Enum.Material.Neon,
		Studs = false,
	})
	local signPos = Vector3.new(0, top + 16, 0)
	Make.sign(folder, CFrame.lookAt(signPos, signPos + d), Vector2.new(30, 7), "YOU MADE IT!", { Board = false })
end

function Tower.build(root: Instance)
	walls(root)
	local plan = Obstacles.plan(FLOORS * 2, MapConfig.SEED)
	for n = 1, FLOORS do
		local folder = floorFolder(root, n)
		landing(folder, n, "FLOOR " .. n)
		local d = MapConfig.side(n)
		local y = MapConfig.floorY(n)
		local rng = Random.new(MapConfig.SEED * 100 + n)
		-- leg A: from this landing in to the hub, on the +across side of the arm
		leg(
			folder,
			n,
			plan[2 * n - 1],
			d * (IN - MapConfig.LANDING_DEPTH) + across(d) * MapConfig.LANE_OFFSET + Vector3.new(0, y, 0),
			-d,
			rng
		)
		Make.part({
			Name = "Hub",
			Size = Vector3.new(MapConfig.HUB, 2, MapConfig.HUB),
			CFrame = CFrame.new(0, y + LEG_RISE - 1, 0),
			Parent = folder,
			Paint = { MapConfig.floorHue(n) + 0.04 },
		})
		-- leg B: from the hub out to the next floor's landing, on the -across side of that arm
		local dn = MapConfig.side(n + 1)
		leg(
			folder,
			n,
			plan[2 * n],
			dn * (MapConfig.HUB / 2) - across(dn) * MapConfig.LANE_OFFSET + Vector3.new(0, y + LEG_RISE, 0),
			dn,
			rng
		)
		ledges(folder, n, rng)
	end
	summit(root)
end

return Tower
