-- The lobby: the tower's bottom floor, with the spawn and its star emblem in the middle. Its rooms (shop pedestals,
-- outfits, playtime rewards) come in roadmap step 5.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local IN = MapConfig.INNER_HALF
local TOP = MapConfig.LOBBY_TOP

local Lobby = {}

local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this lays them flat

-- dark sunburst under the spawn: a ring with long and short rays
local function emblem(parent: Instance)
	local dark = { Color = C.Emblem, Material = Enum.Material.SmoothPlastic, Studs = false, CanCollide = false }
	local function piece(name: string, shape: Enum.PartType?, size: Vector3, cf: CFrame)
		local props = table.clone(dark)
		props.Name, props.Shape, props.Size, props.CFrame, props.Parent = name, shape, size, cf, parent
		return Make.part(props)
	end
	local y = TOP + 0.05
	piece("EmblemRing", Enum.PartType.Cylinder, Vector3.new(0.1, 10, 10), CFrame.new(0, y, 0) * FLAT)
	Make.part({
		Name = "EmblemCenter",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.12, 7.4, 7.4),
		CFrame = CFrame.new(0, y + 0.01, 0) * FLAT,
		Parent = parent,
		Studs = false,
		CanCollide = false,
		Paint = { C.LobbyHue, 0.22, 1 },
	})
	for i = 0, 15 do
		local long = i % 2 == 0
		local len = if long then 9 else 5.5
		local angle = i / 16 * math.pi * 2
		local r = 4.6 + len / 2
		piece(
			"EmblemRay",
			nil,
			Vector3.new(if long then 1.8 else 1.3, 0.1, len),
			CFrame.new(math.sin(angle) * r, y, math.cos(angle) * r) * CFrame.Angles(0, angle, 0)
		)
	end
end

function Lobby.build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder:SetAttribute("Floor", 0) -- standing here shows LOBBY on the floor counter
	folder.Parent = root
	Make.part({
		Name = "LobbyFloor",
		Size = Vector3.new(2 * IN, 14, 2 * IN),
		CFrame = CFrame.new(0, TOP - 7, 0),
		Parent = folder,
		Paint = { C.LobbyHue, 0.25, 1 },
	})
	emblem(folder)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "LobbySpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, TOP + 0.5, 0)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = folder
	spawn:SetAttribute("Floor", 0)
	spawn:AddTag("Checkpoint") -- where lava sends you while you have no other checkpoint
end

return Lobby
