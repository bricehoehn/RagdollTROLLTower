-- Builds the lava sea into Workspace.Lava (Edit, via execute_luau or the command bar; rebuilds from scratch).
-- Brice (2026-10-14): "do lava" (picked over toxic slime, clouds or soft ground), and the dark rock with glowing cracks
-- (Creator Store decal 17893658813 -> image 17893658794: "i like this the best"). Its edges didn't match (straight
-- lines where it repeats) and it looked uniform (Brice: "twist and turn them randomly 45 degrees 90 180"), so the
-- picture is our own copy made from it (uploaded with his OK as image 81966121622783): 3 x 3 pieces of it, each turned
-- 0-315 degrees in 45s or flipped, blended along wavy edges, wrapping so it repeats with no lines, the original's glow
-- (tools/lava_texture.py). 1024 px = 70 studs: the rocks the size they were. One flat sea under the whole map,
-- its top at y = -51: 50 studs under the base, the courses' starts and the arena (their 1-thick floors span y -1..0;
-- first flush under them, then Brice: "drop the lava like 50 studs down"), so a fall into it ragdolls you on the way
-- (Falls.RagdollHeight 40) before it burns. A 3 x 3 grid of the biggest parts Roblox allows (2048 wide), centred
-- on the map, reaching ~3000 studs out: the edge stays past the horizon. Tag Lava: Server/Obby.server.luau burns
-- whoever touches it; StarterPlayerScripts/Lava.local.luau drifts the texture.
local CollectionService = game:GetService("CollectionService")

local IMAGE = "rbxassetid://81966121622783"
local TILE = 70 -- studs per picture
local SIZE = 2048 -- (the largest a part may be)
local TOP = -51
local CENTER = Vector3.new(44, TOP - 2, -156) -- (the map spans x -150..243, z -355..41)

local old = workspace:FindFirstChild("Lava")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "Lava"

for i = -1, 1 do
	for j = -1, 1 do
		local p = Instance.new("Part")
		p.Name = "LavaSea"
		p.Anchored = true
		p.Size = Vector3.new(SIZE, 4, SIZE)
		p.Position = CENTER + Vector3.new(i * SIZE, 0, j * SIZE)
		p.Color = Color3.fromRGB(40, 20, 15) -- (under the picture: what shows while it loads)
		p.Material = Enum.Material.Fabric -- (rough: no sun glare; SmoothPlastic showed a white shine, Brice 2026-10-14:
		-- "remove the shine off lava")
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = false
		local t = Instance.new("Texture")
		t.Name = "LavaTexture"
		t.Face = Enum.NormalId.Top
		t.Texture = IMAGE
		t.StudsPerTileU = TILE
		t.StudsPerTileV = TILE
		t.Parent = p
		CollectionService:AddTag(p, "Lava")
		p.Parent = root
	end
end
root.Parent = workspace
return "built " .. #root:GetChildren() .. " lava parts"
