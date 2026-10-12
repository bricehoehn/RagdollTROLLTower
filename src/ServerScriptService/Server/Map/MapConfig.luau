-- Map layout and look. Every map number lives here. Units: studs, seconds. Colors: Shared/Palette.
-- The client reads the few values it needs from attributes on Workspace.Map (set by MapBuilder).
local Palette = require(game:GetService("ReplicatedStorage").Shared.Palette)

local MapConfig = {}

MapConfig.SEED = 7 -- section order and small random offsets; same seed = same tower

-- The tower: a hollow square shaft standing in a lava sea. The lobby is its bottom floor (spawn in the middle);
-- above the lobby, sections climb the inside walls around an open middle (docs/DEVELOPER_NOTES.md "Map layout").
-- Size from Brice's reference screenshots (2026-10-12): ~80 studs across inside.
MapConfig.FLOORS = 20 -- sections; the top (sky room) comes after the last one
MapConfig.LAVA_Y = 0 -- top of the lava sea
MapConfig.INNER_HALF = 42 -- half the shaft's width, inside the walls
MapConfig.WALL = 4 -- wall thickness; inside and outside colored per band (lobby, then one band per section)
MapConfig.SKIN = 0 -- (no separate inner facing: the walls themselves are banded)
MapConfig.LOBBY_TOP = 4 -- top of the lobby floor
MapConfig.LOBBY_HEIGHT = 32 -- the lobby's wall band, below section 1
MapConfig.SECTION_HEIGHT = 24 -- two wall runs of 12
MapConfig.PARAPET = 4 -- wall height above the last section's band
MapConfig.DOOR = Vector2.new(14, 16) -- the lobby's door out to the lava run, in the south wall (width, height)
MapConfig.OUTSIDE_FLOOR = -1 -- the Floor value of the lava run (it isn't a tower floor)

-- The climb (Sections): a corner landing at every corner, the route running along one wall between two landings
-- (a wall run: S, E, N, W, repeating, counter-clockwise seen from above), two wall runs per section (half a lap).
-- Pieces on a run are spread with equal gaps from landing edge to landing edge; the gap grows with the floor.
MapConfig.LANDING = 10 -- corner landing (square)
MapConfig.ROUTE_DEPTH = 12 -- pieces stick out from the wall at most about this far; the middle stays open
-- the usual gap between pieces at floor 1 and at the last floor. A jump covers ~8 studs going up 2: in a Studio jump
-- test (jumping 1 stud before the edge) 6.2 made it, 6.8 didn't
MapConfig.Gap = { Easy = 4, Hard = 6.2 }
-- corners in climbing order, as (x, z) signs; landing k sits at CORNERS[k], wall run k goes to the next corner
MapConfig.CORNERS = { Vector2.new(-1, 1), Vector2.new(1, 1), Vector2.new(1, -1), Vector2.new(-1, -1) }

-- The top (SkyRoom): floating steps from the last landing to a room floating above the tower's middle.
MapConfig.SkyRoom = {
	FloorTop = 0, -- set below: 16 above the walls' top
	Center = Vector2.new(0, -12), -- the room's floor middle (x, z)
	Size = Vector3.new(36, 18, 28), -- inside width, wall height, depth; open toward +z (the steps)
	Steps = 5,
	StepSize = 5,
	Prize = "Rainbow Carpet", -- the reference's top prize; Brice can swap it
}

-- The lobby's store pedestals (a ring around the spawn; walk up and press E to buy) and playtime rewards (north
-- wall). Angle = where on the ring, in degrees from south (+z) toward east (+x): the door (south) and the way to the
-- warm-up stairs (north-west, 225) stay open; players spawn facing north (180). Store = which pass / product
-- (Shared/Store) a pedestal sells; Price is the label until the real price is read from Roblox. Names, prices and
-- unlock times are the reference's: Brice sets ours.
MapConfig.ShopRing = 22 -- ring radius around the spawn
MapConfig.LobbyShop = {
	{
		Name = "RAGDOLL EVERYONE",
		Price = 99,
		Model = "Bomb",
		Colors = { Color3.fromRGB(255, 80, 80) },
		Store = { "Product", "RagdollEveryone" },
		Angle = 195,
	},
	{
		Store = { "Pass", "RainbowCarpet" },
		Name = "Rainbow Carpet",
		Price = 399,
		Model = "Carpet",
		Colors = {
			Color3.fromRGB(255, 90, 90),
			Color3.fromRGB(255, 235, 90),
			Color3.fromRGB(90, 170, 255),
			Color3.fromRGB(180, 120, 255),
		},
		Angle = 135,
	},
	{
		Name = "BAN HAMMER",
		Price = 199,
		Model = "Hammer",
		Colors = { Color3.fromRGB(110, 150, 255) },
		Store = { "Pass", "BanHammer" },
		Angle = 270,
	},
	{
		Name = "Grapple Hook",
		Price = 299,
		Model = "Hook",
		Colors = { Color3.fromRGB(235, 235, 245) },
		Store = { "Pass", "GrappleHook" },
		Angle = 90,
	},
	{
		Name = "Speed Coil",
		Price = 8,
		Model = "SpeedCoil",
		Colors = { Color3.fromRGB(255, 80, 80) },
		Store = { "Pass", "SpeedCoil" },
		Angle = 315,
	},
	{
		Name = "2x Golden Carpet",
		Price = 39,
		Model = "GoldCarpet",
		Colors = { Color3.fromRGB(255, 215, 70), Color3.fromRGB(255, 160, 40) },
		Store = { "Pass", "GoldenCarpet" },
		Angle = 45,
	},
}
-- outside, on the lava run's porch (like the reference's Jump Coil by the tower)
MapConfig.PorchShop = {
	Name = "JUMP COIL",
	Price = 99,
	Model = "JumpCoil",
	Colors = { Color3.fromRGB(90, 160, 255) },
	Store = { "Pass", "JumpCoil" },
}
MapConfig.PlaytimeRewards = {
	{ Name = "Slap", Minutes = 3, Model = "Glove" },
	{ Name = "Rainbow Coil", Minutes = 9, Model = "RainbowCoil" },
	{ Name = "Fire Slap", Minutes = 15, Model = "FireGlove", Colors = { Color3.fromRGB(255, 150, 60) } },
	{ Name = "Ban Hammer", Minutes = 21, Model = "Hammer", Colors = { Color3.fromRGB(110, 150, 255) } },
}

-- The lava run (LavaRun): out of the lobby's south door, legs of two piece-kit segments over the lava, each leg
-- ending on a checkpoint platform (green pad), then a prize room.
MapConfig.LavaRun = {
	Prize = "Golden Carpet", -- the reference's side prize; Brice can swap it
	Color = Palette.LOBBY, -- baby-blue porch and prize room over the orange lava, like the reference
	Length = 40, -- per segment
	Rise = 6, -- per segment
	Legs = {
		{ Dir = Vector3.new(0, 0, 1), Color = 6, Kinds = { "WhiteStairs", "Balls" } },
		{ Dir = Vector3.new(1, 0, 0), Color = 10, Kinds = { "Pads", "Beams" } },
		{ Dir = Vector3.new(0, 0, 1), Color = 4, Kinds = { "Pegs", "WhiteStairs" } },
	},
	Room = Vector3.new(28, 16, 24), -- width, wall height, depth
}

-- Where lava sends you: "Checkpoint" (your checkpoint pad; standing on a lower floor lowers it) or "Ground" (the
-- lobby). Brice (2026-10-12): no checkpoints inside the tower, like the reference, so falls inside the tower land
-- wherever they land; lava (outside) sends you to the lobby until the outside obby's pads exist.
MapConfig.LAVA_SENDS_TO = "Checkpoint"

MapConfig.Colors = {
	-- painted parts: a palette index (Shared/Palette: the lobby baby blue, then one color per section) and a tone
	-- (> 0 lighter, < 0 darker), so pieces stand out from the wall of the same color
	Lobby = Palette.LOBBY, -- the lobby, its walls, the sky room
	WallTone = -0.12,
	LandingTone = 0.3,
	FloorTone = 0.05, -- the lobby floor
	Lava = Color3.fromRGB(255, 110, 15),
	LavaCrust = Color3.fromRGB(255, 170, 60),
	Emblem = Color3.fromRGB(25, 25, 35),
	Checkpoint = Color3.fromRGB(70, 255, 120),
	Bounce = Color3.fromRGB(255, 70, 210),
	Danger = Color3.fromRGB(255, 55, 70),
	Gold = Color3.fromRGB(255, 196, 40),
	Rope = Color3.fromRGB(25, 25, 30),
	Text = Color3.fromRGB(255, 255, 255),
}

MapConfig.Obstacles = {
	BounceSpeed = 88, -- upward speed a bounce pad gives (~19 studs high)
	SpinnerTorque = 1e7,
	VanishDelay = 0.45, -- a white stair starts fading this long after someone steps on it
	VanishTime = 2.5, -- ...and stays gone (fall-through) this long
	ShuttlePause = 1.2, -- moving platforms wait this long at each end
}

-- bottom of section n's wall band (section n's pieces climb from here to sectionBottom(n + 1))
function MapConfig.sectionBottom(n: number): number
	return MapConfig.LOBBY_TOP + MapConfig.LOBBY_HEIGHT + (n - 1) * MapConfig.SECTION_HEIGHT
end

-- top of landing k (= where wall run k starts); runs 2n - 1 and 2n belong to section n
function MapConfig.runBottom(k: number): number
	return MapConfig.sectionBottom(1) + (k - 1) * MapConfig.SECTION_HEIGHT / 2
end

function MapConfig.towerTop(): number
	return MapConfig.sectionBottom(MapConfig.FLOORS + 1) + MapConfig.PARAPET
end

-- section n's palette index
function MapConfig.floorColor(n: number): number
	return Palette.section(n)
end

MapConfig.SkyRoom.FloorTop = MapConfig.towerTop() + 16

MapConfig.SIDES = {
	Vector3.new(0, 0, 1), -- south
	Vector3.new(1, 0, 0), -- east
	Vector3.new(0, 0, -1), -- north
	Vector3.new(-1, 0, 0), -- west
}

return MapConfig
