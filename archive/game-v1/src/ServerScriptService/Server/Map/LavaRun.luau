-- The lava run: a side obby over the lava, out of the lobby's south door. Legs of piece-kit segments (Sections),
-- each leg ending on a checkpoint platform with a green pad, then a prize room. Everything here is floor
-- OUTSIDE_FLOOR: lava sends you back to your last pad here, not into the tower (Server/Progress).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Sections = require(script.Parent.Sections)
local Prizes = require(script.Parent.Prizes)

local C = MapConfig.Colors
local LR = MapConfig.LavaRun
local OUTER = MapConfig.INNER_HALF + MapConfig.WALL

local LavaRun = {}

-- a flat block whose top-surface center is `top`, oriented along `fwd` (size: across, thickness, along)
local function slab(folder: Instance, name: string, top: Vector3, fwd: Vector3, size: Vector3, paint)
	local center = top - Vector3.new(0, size.Y / 2, 0)
	return Make.part({
		Name = name,
		Size = size,
		CFrame = CFrame.lookAt(center, center + fwd),
		Parent = folder,
		Paint = paint,
	})
end

-- green pad (stage >= 1) or the invisible start spot (stage 0); lava sends you to your highest stage's pad
local function runPad(folder: Instance, top: Vector3, facing: Vector3, stage: number)
	local pos = top + Vector3.new(0, 0.2, 0)
	local visible = stage > 0
	return Make.part({
		Name = "RunCheckpoint",
		Size = Vector3.new(8, 0.4, 8),
		CFrame = CFrame.lookAt(pos, pos + facing),
		Parent = folder,
		Color = C.Checkpoint,
		Material = Enum.Material.Neon,
		Transparency = if visible then 0 else 1,
		CanCollide = visible,
		Studs = false,
		Tags = { "RunCheckpoint" },
		Attributes = { Stage = stage },
	})
end

function LavaRun.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LavaRun"
	folder:SetAttribute("Floor", MapConfig.OUTSIDE_FLOOR)
	folder.Parent = root
	local light = { LR.Color, C.LandingTone }
	-- porch outside the door, and the run's start spot on it
	local porch = Vector3.new(0, MapConfig.LOBBY_TOP, OUTER + 8)
	slab(folder, "Porch", porch, Vector3.zAxis, Vector3.new(16, 2, 16), light)
	runPad(folder, porch, Vector3.zAxis, 0)
	local Lobby = require(script.Parent.Lobby)
	local shopItem = MapConfig.PorchShop
	Lobby.exhibit(folder, porch + Vector3.new(-5.5, 0, -3), shopItem, "R$ " .. shopItem.Price)
	local signPos = Vector3.new(0, MapConfig.LOBBY_TOP + 12, OUTER + 15)
	Make.sign(folder, CFrame.lookAt(signPos, signPos - Vector3.zAxis), Vector2.new(20, 5), "LAVA RUN", { Board = false })

	local rng = Random.new(MapConfig.SEED + 77)
	local p = porch + Vector3.new(0, 0, 8) -- the next segment starts here (top surface, lane middle)
	local fwd = Vector3.zAxis
	local platform = porch
	for legIndex, leg in LR.Legs do
		fwd = leg.Dir
		local color = leg.Color
		for i, kind in leg.Kinds do
			local inward = Vector3.yAxis:Cross(fwd)
			local L = Sections.lane(p - inward * 5, fwd, inward, {
				Parent = folder,
				Color = color,
				Difficulty = 0.15 * legIndex,
				Rng = rng,
				Length = LR.Length,
				Rise = LR.Rise,
			})
			Sections.Kinds[kind](L)
			p += fwd * LR.Length + Vector3.new(0, LR.Rise, 0)
			if i < #leg.Kinds then
				slab(folder, "Rest", p + fwd * 3, fwd, Vector3.new(10, 2, 6), { color, C.LandingTone })
				p += fwd * 6
			end
		end
		-- checkpoint platform at the end of the leg; the next leg leaves from its edge in its own direction
		platform = p + fwd * 7
		slab(folder, "Platform", platform, fwd, Vector3.new(14, 2, 14), { color, C.LandingTone })
		local nextLeg = LR.Legs[legIndex + 1]
		runPad(folder, platform, if nextLeg then nextLeg.Dir else fwd, legIndex)
		if nextLeg then
			p = platform + nextLeg.Dir * 7
		end
	end
	-- the prize room right after the last platform, open toward it
	local size = LR.Room
	local center = platform + fwd * (7 + size.Z / 2)
	local frame = Prizes.room(folder, center, size, -fwd, { LR.Color, C.WallTone }, {
		Paint = { LR.Color, C.FloorTone },
		Tags = { "RunEnd" },
	})
	Prizes.furnish(folder, frame, size, Prizes.GOLD, LR.Prize, "NICE RUN!")
end

return LavaRun
