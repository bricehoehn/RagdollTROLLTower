-- Builds the all-time Trolls leaderboard's part into the place and makes the lobby's north wall solid (Edit, via
-- execute_luau or the command bar; safe to run again). Brice, 2026-10-15: "make the first level wall not see thru"
-- (the lobby's WallNorth parts; the tower levels above keep their see-through north walls) and "put the board there
-- centeed iun between the levels below and above it and centered to the middle": Workspace.Base.TrollsBoard, 26 x 18
-- studs, on the north wall's inner face at x 0, its middle at y 42.5, halfway between the level 1 obby pieces'
-- tops (~30.5 under it) and the level 2 pieces' bottoms (~54 over it). The part is invisible: the board is a SurfaceGui
-- on its front that StarterPlayerScripts/TrollsBoard.local.luau draws from each player's PlayerGui. The part is a
-- solid dark slab, not invisible: a SurfaceGui doesn't hide what's behind it, so the see-through wall drew over the
-- board from some angles (Brice, 2026-10-15: "ITS z FIGHTING the wall", then his screenshot with the wall's studs
-- over the rows); the slab hides the wall behind it. Its color is the board's outline color.
local base = workspace:WaitForChild("Base")

-- the lobby's north wall: solid like the south one (the invisible WallNorthBlockers in the same spots stay, harmless)
for _, part in base:GetChildren() do
	if part.Name == "WallNorth" and part:IsA("BasePart") then
		part.Transparency = 0
		part.CanCollide = true
		part.CanQuery = true
		part.CanTouch = true
	end
end

local board = base:FindFirstChild("TrollsBoard") or Instance.new("Part")
board.Name = "TrollsBoard"
board.Anchored = true
board.Size = Vector3.new(26, 18, 0.4) -- (16 tall until the PLAYTIME / TROLLS tabs, 2026-10-15)
-- (front face toward the lobby, +z, at z = -39.5; its back 0.1 off the wall's inner face at z = -40)
board.CFrame = CFrame.new(0, 42.5, -39.7) * CFrame.Angles(0, math.pi, 0)
board.Transparency = 0
board.Color = Color3.fromRGB(15, 16, 24)
board.Material = Enum.Material.SmoothPlastic
board.CanCollide = false
board.CanTouch = false
board.CanQuery = true
board.CastShadow = false
board.Parent = base
return "ok"
