-- The top: floating steps with gaps from the last landing up over the open shaft to a sky room above the tower's
-- middle, with the top prize on a pedestal and confetti. Everything here is floor FLOORS + 1 (folder Top); stepping
-- into the room sets ReachedTop (Server/Progress).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Prizes = require(script.Parent.Prizes)
local Palette = require(game:GetService("ReplicatedStorage").Shared.Palette)

local C = MapConfig.Colors
local SR = MapConfig.SkyRoom
local FACE = MapConfig.INNER_HALF - MapConfig.SKIN

local SkyRoom = {}

function SkyRoom.build(top: Instance)
	local size = SR.Size
	local last = 2 * MapConfig.FLOORS + 1 -- the top landing
	local corner = MapConfig.CORNERS[(last - 1) % 4 + 1]
	local inner = FACE - MapConfig.LANDING
	local from = Vector3.new(corner.X * inner, MapConfig.runBottom(last), corner.Y * inner)
	local center = Vector3.new(SR.Center.X, SR.FloorTop, SR.Center.Y)
	-- steps evenly between the landing's inner corner and the middle of the room's open side (+z), climbing evenly
	local to = center + Vector3.new(0, 0, size.Z / 2)
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	for i = 1, SR.Steps do
		local p = from:Lerp(to, i / (SR.Steps + 1))
		Make.part({
			Name = "SkyStep",
			Size = Vector3.new(SR.StepSize, 1.5, SR.StepSize),
			CFrame = CFrame.lookAt(p - Vector3.new(0, 0.75, 0), p - Vector3.new(0, 0.75, 0) + flat),
			Parent = top,
			Paint = { Palette.section(MapConfig.FLOORS + i), C.LandingTone },
		})
	end
	local frame = Prizes.room(top, center, size, Vector3.zAxis, { C.Lobby, C.WallTone }, {
		Paint = { C.Lobby, C.FloorTone },
		Tags = { "Summit" },
	})
	Prizes.furnish(top, frame, size, Prizes.RAINBOW, SR.Prize, "YOU MADE IT!")
end

return SkyRoom
