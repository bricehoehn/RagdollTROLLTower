-- The top: floating platforms from the last landing up over the open shaft to a sky room above the tower's middle,
-- with the top prize on a pedestal (a spinning display for now: carpets are roadmap step 12) and confetti.
-- Everything here is floor FLOORS + 1 (folder Top); stepping into the room sets ReachedTop (Server/Progress).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Prizes = require(script.Parent.Prizes)

local C = MapConfig.Colors
local SR = MapConfig.SkyRoom
local FACE = MapConfig.INNER_HALF - MapConfig.SKIN

local SkyRoom = {}

function SkyRoom.build(top: Instance)
	local size = SR.Size
	local hue = MapConfig.floorHue(MapConfig.FLOORS) + 0.1
	-- floating platforms from the last landing's inner corner to the room's open front (+z side)
	local landing = MapConfig.CORNERS[MapConfig.FLOORS % 4 + 1]
	local inner = FACE - MapConfig.LANDING
	local from = Vector3.new(landing.X * inner, MapConfig.sectionBottom(MapConfig.FLOORS + 1), landing.Y * inner)
	local to = Vector3.new(0, SR.FloorTop - 4, size.Z / 2 + 4)
	local steps = 5
	for i = 1, steps do
		local p = from:Lerp(to, i / steps)
		Make.part({
			Name = "SkyStep",
			Size = Vector3.new(7, 1.5, 7),
			CFrame = CFrame.new(p.X, p.Y - 0.75, p.Z),
			Parent = top,
			Paint = { hue + i * 0.04, 0.35, 1 },
		})
	end
	local frame = Prizes.room(top, Vector3.new(0, SR.FloorTop, 0), size, Vector3.zAxis, {
		C.LobbyHue,
		C.WallSaturation,
		C.WallValue,
	}, { Paint = { C.LobbyHue, 0.25, 1 }, Tags = { "Summit" } })
	Prizes.furnish(top, frame, size, Prizes.RAINBOW, SR.Prize, "YOU MADE IT!")
end

return SkyRoom
