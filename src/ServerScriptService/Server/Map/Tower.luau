-- The tower shell: one-color outer walls standing in the lava, inner wall facings colored per band (the lobby band,
-- then one band per section), a white rim on top, and the game's name outside. The lobby floor and spawn: Lobby.
-- Sections go in folders SectionNN carrying a Floor attribute (Server/Progress reads it).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local IN = MapConfig.INNER_HALF
local WALL = MapConfig.WALL
local SKIN = MapConfig.SKIN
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

function Tower.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Walls"
	folder.Parent = root
	local top = MapConfig.towerTop()
	local outside = { C.LobbyHue, C.OutsideSaturation, C.OutsideValue }
	for _, d in MapConfig.SIDES do
		slab(folder, d, MapConfig.LAVA_Y - 10, top, 0, WALL, { Name = "Wall", Paint = outside })
		-- inner facings: the lobby band, then one band per section
		slab(folder, d, MapConfig.LOBBY_TOP, MapConfig.sectionBottom(1), WALL, SKIN, {
			Name = "LobbyWall",
			Paint = { C.LobbyHue, C.WallSaturation, C.WallValue },
		})
		for n = 1, FLOORS do
			slab(folder, d, MapConfig.sectionBottom(n), MapConfig.sectionBottom(n + 1), WALL, SKIN, {
				Name = "SectionWall",
				Paint = { MapConfig.floorHue(n), C.WallSaturation, C.WallValue },
			})
		end
		-- white rim along the top, overhanging both faces a little
		slab(folder, d, top, top + 1, -0.5, WALL + 1, {
			Name = "Rim",
			Color = Color3.fromRGB(250, 250, 255),
		})
	end
	-- the game's name on the outside of the south wall
	local south = MapConfig.SIDES[1]
	local pos = south * (OUTER + 0.3) + Vector3.new(0, 46, 0)
	Make.sign(folder, CFrame.lookAt(pos, pos + south), Vector2.new(110, 34), "TROLL RAGDOLL TOWER", {
		Board = false,
		Stroke = 10,
	})
	-- empty section folders for now (roadmap step 2 fills them)
	for n = 1, FLOORS do
		local section = Instance.new("Folder")
		section.Name = string.format("Section%02d", n)
		section:SetAttribute("Floor", n)
		section.Parent = root
	end
end

return Tower
