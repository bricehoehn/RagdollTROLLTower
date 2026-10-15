-- Builds the all-time Trolls leaderboard's part into the place and makes the lobby's north wall solid (Edit, via
-- execute_luau or the command bar; safe to run again). Brice, 2026-10-15: "make the first level wall not see thru"
-- (the lobby's WallNorth parts; the tower levels above keep their see-through north walls) and "put the board there
-- centeed iun between the levels below and above it and centered to the middle": Workspace.Base.TrollsBoard, 26 x 16
-- studs, on the north wall's inner face at x 0, its middle at y 42.5, halfway between the level 1 obby pieces'
-- tops (~30.5 under it) and the level 2 pieces' bottoms (~54 over it). The part is invisible: the board is a SurfaceGui
-- on its front that StarterPlayerScripts/TrollsBoard.local.luau draws from each player's PlayerGui.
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
board.Size = Vector3.new(26, 16, 0.2)
-- (front face toward the lobby, +z, half a stud off the wall's inner face at z = -40: 0.2 off, it z-fought the
-- see-through wall behind it, Brice 2026-10-15)
board.CFrame = CFrame.new(0, 42.5, -39.6) * CFrame.Angles(0, math.pi, 0)
board.Transparency = 1
board.CanCollide = false
board.CanTouch = false
board.CanQuery = true
board.CastShadow = false
board.Parent = base
return "ok"
