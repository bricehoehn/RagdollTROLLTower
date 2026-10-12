-- The tower shell: walls standing in the lava, banded in the palette inside and out (the lobby band, then one band per
-- section, like the reference), a white rim on top, and the game's name outside. The lobby floor and spawn: Lobby.
-- The climb: Sections.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local IN = MapConfig.INNER_HALF
local WALL = MapConfig.WALL
local FLOORS = MapConfig.FLOORS
local OUTER = IN + WALL

local Tower = {}

-- a wall slab on side d between heights y0 and y1, starting `inset` studs in from the tower's outer face and
-- `depth` thick; south and north slabs run the full width so they cover the corners
local function slab(parent: Instance, d: Vector3, y0: number, y1: number, inset: number, depth: number, props)
	local alongX = d.X == 0
	local span = if alongX then 2 * (OUTER - inset) else 2 * (OUTER - inset - depth)
	local center = d * (OUTER - inset - depth / 2) + Vector3.new(0, (y0 + y1) / 2, 0)
	props.Size = if alongX then Vector3.new(span, y1 - y0, depth) else Vector3.new(depth, y1 - y0, span)
	props.CFrame = CFrame.new(center)
	props.Parent = parent
	return Make.part(props)
end

-- the same slab with a door hole (centered, DOOR wide, from the lobby floor up DOOR tall); south/north walls only
local function slabWithDoor(parent: Instance, d: Vector3, y0: number, y1: number, inset: number, depth: number, props)
	local half = OUTER - inset
	local z = d.Z * (OUTER - inset - depth / 2)
	local w, holeBottom = MapConfig.DOOR.X, MapConfig.LOBBY_TOP
	local holeTop = holeBottom + MapConfig.DOOR.Y
	local function piece(xa: number, xb: number, ya: number, yb: number)
		if xb > xa and yb > ya then
			local p = table.clone(props)
			p.Size = Vector3.new(xb - xa, yb - ya, depth)
			p.CFrame = CFrame.new((xa + xb) / 2, (ya + yb) / 2, z)
			p.Parent = parent
			Make.part(p)
		end
	end
	piece(-half, -w / 2, y0, y1)
	piece(w / 2, half, y0, y1)
	piece(-w / 2, w / 2, y0, holeBottom)
	piece(-w / 2, w / 2, holeTop, y1)
end

function Tower.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Walls"
	folder.Parent = root
	local top = MapConfig.towerTop()
	for i, d in MapConfig.SIDES do
		local wall = if i == 1 then slabWithDoor else slab -- the south wall has the door out to the lava run
		wall(folder, d, MapConfig.LAVA_Y - 10, MapConfig.sectionBottom(1), 0, WALL, {
			Name = "LobbyWall",
			Paint = { C.Lobby, C.WallTone },
		})
		for n = 1, FLOORS do
			local y1 = if n == FLOORS then top else MapConfig.sectionBottom(n + 1)
			slab(folder, d, MapConfig.sectionBottom(n), y1, 0, WALL, {
				Name = "SectionWall",
				Paint = { MapConfig.floorColor(n), C.WallTone },
			})
		end
		-- white rim along the top, overhanging both faces a little
		slab(folder, d, top, top + 1, -0.5, WALL + 1, {
			Name = "Rim",
			Color = Color3.fromRGB(250, 250, 255),
		})
	end
	local south = MapConfig.SIDES[1]
	-- white frame around the door, outside
	local face = OUTER + 0.4
	local dw, dh, y0 = MapConfig.DOOR.X, MapConfig.DOOR.Y, MapConfig.LOBBY_TOP
	local white = Color3.fromRGB(250, 250, 255)
	for _, frame in {
		{ Vector3.new(1.2, dh + 1.2, 0.8), Vector3.new(-dw / 2 - 0.6, y0 + (dh + 1.2) / 2, face) },
		{ Vector3.new(1.2, dh + 1.2, 0.8), Vector3.new(dw / 2 + 0.6, y0 + (dh + 1.2) / 2, face) },
		{ Vector3.new(dw + 2.4, 1.2, 0.8), Vector3.new(0, y0 + dh + 0.6, face) },
	} do
		Make.part({ Name = "DoorFrame", Size = frame[1], CFrame = CFrame.new(frame[2]), Parent = folder, Color = white })
	end
	-- sign over the door on the lobby side
	local inside = south * (IN - 0.3) + Vector3.new(0, y0 + dh + 2.5, 0)
	Make.sign(folder, CFrame.lookAt(inside, inside - south), Vector2.new(dw, 3.5), "LAVA RUN", { Board = false })
	-- the game's name on the outside of the south wall
	local pos = south * (OUTER + 0.3) + Vector3.new(0, 44, 0)
	Make.sign(folder, CFrame.lookAt(pos, pos + south), Vector2.new(2 * OUTER - 6, 26), "TROLL RAGDOLL TOWER", {
		Board = false,
		Stroke = 10,
	})
end

return Tower
