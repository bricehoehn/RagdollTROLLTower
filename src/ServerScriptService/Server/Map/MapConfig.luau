-- Map layout and look. Every map number lives here. Units: studs, seconds.
-- The client reads the few values it needs from attributes on Workspace.Map (set by MapBuilder).
local MapConfig = {}

MapConfig.SEED = 7 -- obstacle order and small random offsets; same seed = same tower

MapConfig.FLOORS = 20 -- climbing floors; floor FLOORS + 1 is the summit
MapConfig.FLOOR_HEIGHT = 32 -- studs between one floor's landing and the next
MapConfig.BASE_Y = 8 -- top of floor 1's landing
MapConfig.LAVA_Y = 0 -- top of the lava sea (also fills the bottom of the shaft)

-- Tower: a hollow square shaft. Each floor = a landing on one wall (checkpoint), a leg to the center
-- hub, a leg out to the next floor's landing on the next wall. The floors spiral S -> E -> N -> W.
MapConfig.INNER_HALF = 88 -- half the shaft's width, inside the walls
MapConfig.WALL = 4
MapConfig.LANDING_DEPTH = 24
MapConfig.LANDING_WIDTH = 28
MapConfig.HUB = 20 -- center rest platform (square)
MapConfig.LANE_OFFSET = 7 -- each leg runs this far to the side of its arm's middle line
MapConfig.LANE_HALF = 6 -- obstacles stay within this distance of their lane line
MapConfig.PARAPET = 4 -- wall height above the summit
MapConfig.DOOR = Vector3.new(14, 14, 0) -- entrance hole in the south wall (width, height)

-- Where lava sends you: "Checkpoint" (your checkpoint; standing on a lower floor lowers it) or
-- "Ground" (the start of the lava run). Brice: checkpoints, like the reference game (2026-10-12).
MapConfig.LAVA_SENDS_TO = "Checkpoint"

MapConfig.Lobby = {
	Center = Vector3.new(0, 0, 214), -- the tower's south wall is at z = 92; the lava run fills the gap
	Size = Vector3.new(100, 22, 84), -- outside, without the roof
	FloorTop = 4,
	Wall = 2,
}

MapConfig.Colors = {
	-- floor n hue = HueStart + (n - 1) * HueStep, so the tower climbs through the rainbow
	HueStart = 0.0,
	HueStep = 0.045,
	Saturation = 0.8, -- platforms: bright...
	Value = 1,
	WallSaturation = 0.5, -- ...walls: softer and darker, so platforms stand out against them
	WallValue = 0.72,
	LobbyHue = 0.58,
	CycleSeconds = 150, -- the whole map's colors go once around the color wheel in this time (client)
	UpdateSeconds = 0.15, -- how often the client re-colors
	Lava = Color3.fromRGB(240, 85, 10),
	LavaCrust = Color3.fromRGB(255, 120, 30),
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
	VanishDelay = 0.45, -- a vanishing tile starts fading this long after someone steps on it
	VanishTime = 2.5, -- ...and stays gone this long
	ShuttlePause = 1.2, -- moving platforms wait this long at each end
}

function MapConfig.floorY(n: number): number
	return MapConfig.BASE_Y + (n - 1) * MapConfig.FLOOR_HEIGHT
end

function MapConfig.floorHue(n: number): number
	return (MapConfig.Colors.HueStart + (n - 1) * MapConfig.Colors.HueStep) % 1
end

MapConfig.SIDES = {
	Vector3.new(0, 0, 1), -- south (toward the lobby)
	Vector3.new(1, 0, 0), -- east
	Vector3.new(0, 0, -1), -- north
	Vector3.new(-1, 0, 0), -- west
}

-- the wall floor n's landing sits on
function MapConfig.side(n: number): Vector3
	return MapConfig.SIDES[(n - 1) % 4 + 1]
end

return MapConfig
