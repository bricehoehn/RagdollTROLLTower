-- Map layout and look. Every map number lives here. Units: studs, seconds.
-- The client reads the few values it needs from attributes on Workspace.Map (set by MapBuilder).
local MapConfig = {}

MapConfig.SEED = 7 -- section order and small random offsets; same seed = same tower

-- The tower: a hollow square shaft standing in a lava sea. The lobby is its bottom floor (spawn in the middle);
-- above the lobby, sections climb the inside walls around an open middle (docs/DEVELOPER_NOTES.md "Map layout").
MapConfig.FLOORS = 20 -- sections; the top (sky room) comes after the last one
MapConfig.LAVA_Y = 0 -- top of the lava sea
MapConfig.INNER_HALF = 60 -- half the shaft's width, inside the walls
MapConfig.WALL = 4 -- outer wall (one color outside)
MapConfig.SKIN = 0.6 -- inner wall facing, colored per section
MapConfig.LOBBY_TOP = 4 -- top of the lobby floor
MapConfig.LOBBY_HEIGHT = 32 -- the lobby's wall band, below section 1
MapConfig.SECTION_HEIGHT = 32
MapConfig.PARAPET = 4 -- wall height above the last section's band
MapConfig.DOOR = Vector2.new(14, 16) -- the lobby's door out to the lava run, in the south wall (width, height)
MapConfig.OUTSIDE_FLOOR = -1 -- the Floor value of the lava run (it isn't a tower floor)

-- The climb (Sections): corner landings at every section boundary, the route running along one wall per section
-- (S, E, N, W, repeating), counter-clockwise seen from above. Between two landings: segment A, a small rest ledge,
-- segment B; each segment climbs half a section.
MapConfig.LANDING = 18 -- corner landing (square)
MapConfig.ROUTE_DEPTH = 18 -- pieces stick out from the wall at most this far; the middle stays open
MapConfig.LEDGE = Vector2.new(10, 6) -- rest ledge between the two segments (depth from the wall, length)
-- corners in climbing order, as (x, z) signs; section n runs along the wall from CORNERS[n] to CORNERS[n + 1]
MapConfig.CORNERS = { Vector2.new(-1, 1), Vector2.new(1, 1), Vector2.new(1, -1), Vector2.new(-1, -1) }

-- The top (SkyRoom): floating platforms from the last landing to a room floating above the tower's middle.
MapConfig.SkyRoom = {
	FloorTop = 700, -- 20 above the walls' top
	Size = Vector3.new(36, 18, 28), -- inside width, wall height, depth; open toward +z (the platforms)
	Prize = "Rainbow Carpet", -- the reference's top prize; Brice can swap it
}

-- The lobby's store pedestals (south wall, either side of the door; walk up and press E to buy) and playtime
-- rewards (north wall). Store = which pass / product (Shared/Store) a pedestal sells; Price is the label until the
-- real price is read from Roblox. Names, prices and unlock times are the reference's: Brice sets ours.
MapConfig.LobbyShop = {
	{
		Name = "RAGDOLL EVERYONE",
		Price = 99,
		Model = "Bomb",
		Colors = { Color3.fromRGB(255, 80, 80) },
		Store = { "Product", "RagdollEveryone" },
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
	},
	{
		Name = "BAN HAMMER",
		Price = 199,
		Model = "Hammer",
		Colors = { Color3.fromRGB(110, 150, 255) },
		Store = { "Pass", "BanHammer" },
	},
	{
		Name = "Grapple Hook",
		Price = 299,
		Model = "Hook",
		Colors = { Color3.fromRGB(235, 235, 245) },
		Store = { "Pass", "GrappleHook" },
	},
	{
		Name = "Speed Coil",
		Price = 8,
		Model = "SpeedCoil",
		Colors = { Color3.fromRGB(255, 80, 80) },
		Store = { "Pass", "SpeedCoil" },
	},
	{
		Name = "2x Golden Carpet",
		Price = 39,
		Model = "GoldCarpet",
		Colors = { Color3.fromRGB(255, 215, 70), Color3.fromRGB(255, 160, 40) },
		Store = { "Pass", "GoldenCarpet" },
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
	Hue = 0.57, -- baby-blue paths over the orange lava, like the reference
	Length = 34, -- per segment
	Rise = 5, -- per segment
	Legs = {
		{ Dir = Vector3.new(0, 0, 1), Kinds = { "WhiteStairs", "Balls" } },
		{ Dir = Vector3.new(1, 0, 0), Kinds = { "Blocks", "Beams" } },
		{ Dir = Vector3.new(0, 0, 1), Kinds = { "Pegs", "WhiteStairs" } },
	},
	Room = Vector3.new(28, 16, 24), -- width, wall height, depth
}

-- Where lava sends you: "Checkpoint" (your checkpoint pad; standing on a lower floor lowers it) or "Ground" (the
-- lobby). Brice (2026-10-12): no checkpoints inside the tower, like the reference, so falls inside the tower land
-- wherever they land; lava (outside) sends you to the lobby until the outside obby's pads exist.
MapConfig.LAVA_SENDS_TO = "Checkpoint"

MapConfig.Colors = {
	-- pastel, a clearly different color per section: section n hue = HueStart + (n - 1) * HueStep
	HueStart = 0.42, -- mint, then baby blue, lavender, salmon, butter yellow...
	HueStep = 0.19,
	Saturation = 0.4, -- platforms
	Value = 0.98,
	WallSaturation = 0.32, -- inner walls: a touch softer and darker than the platforms on them
	WallValue = 0.9,
	LobbyHue = 0.57, -- baby blue lobby, like the tower's outside
	OutsideSaturation = 0.42,
	OutsideValue = 0.95,
	CycleSeconds = 150, -- the whole map's colors go once around the color wheel in this time (client)
	UpdateSeconds = 0.15, -- how often the client re-colors
	Lava = Color3.fromRGB(255, 110, 15),
	LavaCrust = Color3.fromRGB(255, 200, 70),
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

function MapConfig.towerTop(): number
	return MapConfig.sectionBottom(MapConfig.FLOORS + 1) + MapConfig.PARAPET
end

function MapConfig.floorHue(n: number): number
	return (MapConfig.Colors.HueStart + (n - 1) * MapConfig.Colors.HueStep) % 1
end

MapConfig.SIDES = {
	Vector3.new(0, 0, 1), -- south
	Vector3.new(1, 0, 0), -- east
	Vector3.new(0, 0, -1), -- north
	Vector3.new(-1, 0, 0), -- west
}

return MapConfig
