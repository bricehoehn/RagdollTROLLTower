-- The lobby (spawn hall + shop, playtime-rewards and outfits rooms, filled in later phases) and the
-- lava run: a short obby over the lava from the lobby door to the tower entrance (floor 0).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local Obstacles = require(script.Parent.Obstacles)

local C = MapConfig.Colors
local LB = MapConfig.Lobby

local Lobby = {}

local function lavaRun(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LavaRun"
	folder:SetAttribute("Floor", 0)
	folder.Parent = root
	local front = LB.Center.Z - LB.Size.Z / 2 -- lobby's front wall (faces the tower)
	local towerOuter = MapConfig.INNER_HALF + MapConfig.WALL
	local length = front - towerOuter
	local L = Obstacles.lane({
		Origin = Vector3.new(0, LB.FloorTop, front),
		Fwd = Vector3.new(0, 0, -1),
		Length = length,
		Rise = MapConfig.floorY(1) - LB.FloorTop,
		Parent = folder,
		Hue = C.LobbyHue + 0.05,
		Difficulty = 0,
		Rng = Random.new(MapConfig.SEED),
	})
	local base = 0 -- lane heights are relative to the lobby floor (the lane origin)
	L.block(14, 2, 8, 4, 0, base) -- porch
	L.block(8, 2, 6, 15, -2, base + 1)
	L.block(5, 5, 5, 23, 1.5, base + 1.5, { Shape = Enum.PartType.Ball })
	L.block(5, 5, 5, 30, -1.5, base + 2, { Shape = Enum.PartType.Ball })
	L.block(12, 2, 12, 41, 0, base + 2.5)
	L.block(8, 2, 6, 53, 2, base + 3)
	L.block(8, 2, 6, 62, -2, base + 3.5)
	-- threshold through the tower door, up to floor 1's landing
	local thresholdEnd = length + MapConfig.WALL
	L.block(MapConfig.DOOR.X, 2, thresholdEnd - 66, (66 + thresholdEnd) / 2, 0, L.rise)
	local start = Make.part({
		Name = "RunStart", -- floor 0's respawn point
		Size = Vector3.new(4, 0.4, 4),
		CFrame = CFrame.lookAt(L.pos(4, 0, base + 0.2), L.pos(10, 0, base + 0.2)),
		Parent = folder,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Studs = false,
		Attributes = { Floor = 0 },
		Tags = { "Checkpoint" },
	})
	return start
end

local function room(folder: Instance, center: Vector3, size: Vector3, hue: number, name: string)
	-- a lighter floor tile marks each room
	Make.part({
		Name = name .. "Floor",
		Size = Vector3.new(size.X - 0.2, 0.2, size.Z - 0.2),
		CFrame = CFrame.new(center.X, LB.FloorTop + 0.1, center.Z),
		Parent = folder,
		Paint = { hue, 0.35, 1 },
	})
end

function Lobby.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby" -- no Floor attribute: standing here never lowers a checkpoint
	folder.Parent = root
	local c, s, top, w = LB.Center, LB.Size, LB.FloorTop, LB.Wall
	local hue = C.LobbyHue
	local wallPaint = { hue, C.WallSaturation, C.WallValue }
	local x0, x1 = c.X - s.X / 2, c.X + s.X / 2
	local z0, z1 = c.Z - s.Z / 2, c.Z + s.Z / 2
	local yTop = top + s.Y

	local function box(name, minV: Vector3, maxV: Vector3, paint)
		return Make.part({
			Name = name,
			Size = maxV - minV,
			CFrame = CFrame.new((minV + maxV) / 2),
			Parent = folder,
			Paint = paint,
		})
	end

	box("Foundation", Vector3.new(x0, MapConfig.LAVA_Y - 6, z0), Vector3.new(x1, top, z1), { hue, 0.5, 0.9 })
	box("Roof", Vector3.new(x0, yTop, z0), Vector3.new(x1, yTop + 2, z1), wallPaint)
	-- outer walls; the front (tower side) has the door
	box("Wall", Vector3.new(x0, top, z1 - w), Vector3.new(x1, yTop, z1), wallPaint)
	box("Wall", Vector3.new(x0, top, z0), Vector3.new(x0 + w, yTop, z1), wallPaint)
	box("Wall", Vector3.new(x1 - w, top, z0), Vector3.new(x1, yTop, z1), wallPaint)
	local door = 16
	box("Wall", Vector3.new(x0, top, z0), Vector3.new(c.X - door / 2, yTop, z0 + w), wallPaint)
	box("Wall", Vector3.new(c.X + door / 2, top, z0), Vector3.new(x1, yTop, z0 + w), wallPaint)
	box("Wall", Vector3.new(c.X - door / 2, top + 14, z0), Vector3.new(c.X + door / 2, yTop, z0 + w), wallPaint)

	-- inside: hall in the middle, shop on the west, playtime rewards + outfits on the east
	local split = 18
	local gap = 18
	box("Wall", Vector3.new(c.X - split - 1, top, z0 + w), Vector3.new(c.X - split + 1, yTop, c.Z - gap / 2), wallPaint)
	box("Wall", Vector3.new(c.X - split - 1, top, c.Z + gap / 2), Vector3.new(c.X - split + 1, yTop, z1 - w), wallPaint)
	box("Wall", Vector3.new(c.X + split - 1, top, z0 + w), Vector3.new(c.X + split + 1, yTop, z0 + 8), wallPaint)
	box("Wall", Vector3.new(c.X + split - 1, top, z0 + 8 + gap), Vector3.new(c.X + split + 1, yTop, z1 - 8 - gap), wallPaint)
	box("Wall", Vector3.new(c.X + split - 1, top, z1 - 8), Vector3.new(c.X + split + 1, yTop, z1 - w), wallPaint)
	box("Wall", Vector3.new(c.X + split + 1, top, c.Z - 1), Vector3.new(x1 - w, yTop, c.Z + 1), wallPaint)
	-- beams over the three doorways (the room signs hang on them)
	box("Header", Vector3.new(c.X - split - 1, top + 14, c.Z - gap / 2), Vector3.new(c.X - split + 1, yTop, c.Z + gap / 2), wallPaint)
	box("Header", Vector3.new(c.X + split - 1, top + 14, z0 + 8), Vector3.new(c.X + split + 1, yTop, z0 + 8 + gap), wallPaint)
	box("Header", Vector3.new(c.X + split - 1, top + 14, z1 - 8 - gap), Vector3.new(c.X + split + 1, yTop, z1 - 8), wallPaint)

	local westW = (x0 + w + c.X - split - 1) / 2
	local eastW = (x1 - w + c.X + split + 1) / 2
	room(folder, Vector3.new(westW, 0, c.Z), Vector3.new(c.X - split - 1 - x0 - w, 0, s.Z - 2 * w), 0.12, "Shop")
	room(folder, Vector3.new(eastW, 0, (z0 + w + c.Z - 1) / 2), Vector3.new(x1 - w - c.X - split - 1, 0, c.Z - 1 - z0 - w), 0.33, "Playtime")
	room(folder, Vector3.new(eastW, 0, (c.Z + 1 + z1 - w) / 2), Vector3.new(x1 - w - c.X - split - 1, 0, z1 - w - c.Z - 1), 0.83, "Outfits")

	-- room signs, readable from the hall
	local signY = top + 17
	local function hallSign(x, z, text, facing)
		local pos = Vector3.new(x, signY, z)
		Make.sign(folder, CFrame.lookAt(pos, pos + facing), Vector2.new(16, 4), text, { Board = false, Stroke = 4 })
	end
	hallSign(c.X - split + 1.3, c.Z, "SHOP", Vector3.xAxis)
	hallSign(c.X + split - 1.3, z0 + 8 + gap / 2, "PLAYTIME", -Vector3.xAxis)
	hallSign(c.X + split - 1.3, z1 - 8 - gap / 2, "OUTFITS", -Vector3.xAxis)
	local exitPos = Vector3.new(c.X, top + 17, z0 + w + 0.3)
	Make.sign(folder, CFrame.lookAt(exitPos, exitPos + Vector3.zAxis), Vector2.new(22, 5), "TO THE TOWER", { Board = false, Stroke = 4 })

	-- shop pedestals (items arrive in phase 4)
	for i = 0, 5 do
		local px = westW + (if i % 2 == 0 then -7 else 7)
		local pz = z0 + 18 + math.floor(i / 2) * 22
		Make.part({
			Name = "Pedestal",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.2, 7, 7),
			CFrame = CFrame.new(px, top + 0.6, pz) * CFrame.Angles(0, 0, math.rad(90)),
			Parent = folder,
			Color = Color3.fromRGB(245, 245, 255),
			Material = Enum.Material.SmoothPlastic,
			Studs = false,
		})
		Make.part({
			Name = "PedestalGlow",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 7.6, 7.6),
			CFrame = CFrame.new(px, top + 0.2, pz) * CFrame.Angles(0, 0, math.rad(90)),
			Parent = folder,
			Color = Color3.fromRGB(120, 255, 170),
			Material = Enum.Material.Neon,
			Studs = false,
			CanCollide = false,
		})
	end

	-- ceiling lights (the roof would leave the inside dark)
	for _, p in { Vector3.new(c.X, 0, c.Z - 20), Vector3.new(c.X, 0, c.Z + 20), Vector3.new(westW, 0, c.Z), Vector3.new(eastW, 0, c.Z) } do
		local lamp = Make.part({
			Name = "Lamp",
			Size = Vector3.new(6, 0.4, 6),
			CFrame = CFrame.new(p.X, yTop - 0.2, p.Z),
			Parent = folder,
			Color = Color3.fromRGB(255, 250, 235),
			Material = Enum.Material.Neon,
			Studs = false,
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Range = 45
		light.Brightness = 1.4
		light.Parent = lamp
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.lookAt(Vector3.new(c.X, top + 0.5, z1 - 16), Vector3.new(c.X, top + 0.5, z0))
	spawn.Material = Enum.Material.Neon
	spawn.Color = C.Checkpoint
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = folder

	lavaRun(root)
end

return Lobby
