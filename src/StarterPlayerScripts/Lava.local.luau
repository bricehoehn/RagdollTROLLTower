-- The lava sea's surface slowly drifts (looks only, on each client): every Texture on a part tagged Lava slides
-- GameConfig.Lava.Drift studs a second, a little sideways too, all in step (tools/studio/build_lava.luau builds it).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local SIDEWAYS = 0.35 -- the V drift, as a part of the U drift

local textures: { Texture } = {}

local function add(part: Instance)
	for _, t in part:GetChildren() do
		if t:IsA("Texture") then
			table.insert(textures, t)
		end
	end
end

CollectionService:GetInstanceAddedSignal("Lava"):Connect(add)
for _, part in CollectionService:GetTagged("Lava") do
	add(part)
end

RunService.Heartbeat:Connect(function()
	local moved = os.clock() * GameConfig.Lava.Drift
	for i = #textures, 1, -1 do
		local t = textures[i]
		if t.Parent then
			t.OffsetStudsU = moved % t.StudsPerTileU
			t.OffsetStudsV = (moved * SIDEWAYS) % t.StudsPerTileV
		else
			table.remove(textures, i)
		end
	end
end)
