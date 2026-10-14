-- Builds the gladiator arena into Workspace.Arena (Edit, via execute_luau or the command bar; rebuilds from scratch).
-- Brice (2026-10-13, drawn on a screenshot): "a gladiator arena, where people will fight ... a circle ... where ppl can
-- 1v1 fighting to throw each other off ... small enough where 2-3-4 people can fight on it and throw someone off but
-- not too large". North of the base: a green walkway (the exit path's two shades, 1 thick, 16 wide) from the coil
-- course's start platform (x 20..36, z -96) straight north to a round floor, no rail (off the edge = the void). Agent's
-- picks: 36 across, then 72 (Brice: x2) (a full throw flies ~49, a tap ~15: from the middle a tap keeps you on, near the edge it doesn't),
-- the walkway's green (sand at first: Brice, "the sand stands out its kinda ugly") with a red ring around the edge, an arch over the walkway's end saying ARENA. Grab / throw do the fighting.
local V = Vector3.new
local FACES = { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" }
local GREEN_L, GREEN_D = Color3.fromRGB(134, 227, 152), Color3.fromRGB(116, 211, 135)
local RING = Color3.fromRGB(205, 55, 50)
local STONE = Color3.fromRGB(196, 186, 170)

local RADIUS = 36 -- (18 at first; Brice, same day: "lets make it x2 as large")
local CENTER = V(28, 0, -96 - 64 - RADIUS) -- (the walkway: 64 long; the floor's top at y 0, level with it)

local old = workspace:FindFirstChild("Arena")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "Arena"

local function part(props): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = props.Material or Enum.Material.Plastic
	if props.Shape then
		p.Shape = props.Shape
	end
	p.Size = props.Size
	p.CFrame = props.CFrame
	p.Color = props.Color
	p.Name = props.Name
	if not props.Smooth then
		for _, f in FACES do
			pcall(function()
				(p :: any)[f] = Enum.SurfaceType.Studs
			end)
		end
	end
	p.Parent = props.Parent or root
	return p
end

-- the walkway: whole 4 x 4 tiles, 1 thick, x 20..36, from z -96 north to 4 into the ring (that last row 0.01 lower, so
-- the ring covers it without flicker and no gap shows where the round edge curves away from the square end)
local walk = Instance.new("Model")
walk.Name = "Walkway"
walk.Parent = root
local last = CENTER.Z + RADIUS - 4 -- (the last row's north edge)
for z = -100, last, -4 do -- (z = each row's north edge)
	for x = 20, 32, 4 do
		local even = (math.floor(x / 4 + 0.5) + math.floor(z / 4 + 0.5)) % 2 == 0
		local top = if z == last then -0.01 else 0
		part({ Name = "Tile", Size = V(4, 1, 4), CFrame = CFrame.new(x + 2, top - 0.5, z + 2), Color = if even then GREEN_L else GREEN_D, Parent = walk })
	end
end

-- the floor: a green disc, a red ring around its edge (both 1 thick, tops at 0), a darker center mark
local up = CFrame.Angles(0, 0, math.pi / 2) -- (a cylinder's axis is its X: stand it up)
part({ Name = "Ring", Shape = Enum.PartType.Cylinder, Size = V(1, RADIUS * 2, RADIUS * 2), CFrame = CFrame.new(CENTER + V(0, -0.5, 0)) * up, Color = RING })
-- (the sand and the mark are thin, sitting in the ring's top: no face shares the ring's bottom, so no flicker from below)
part({ Name = "Floor", Shape = Enum.PartType.Cylinder, Size = V(0.5, RADIUS * 2 - 8, RADIUS * 2 - 8), CFrame = CFrame.new(CENTER + V(0, -0.21, 0)) * up, Color = GREEN_D })
part({ Name = "Mark", Shape = Enum.PartType.Cylinder, Size = V(0.3, 12, 12), CFrame = CFrame.new(CENTER + V(0, -0.07, 0)) * up, Color = RING, Smooth = true })

-- studs on top (round parts show no stud surfaces; Brice, 2026-10-13: "can u make the top studded"): a Texture of a
-- 1 x 1 stud image (Creator Store decal 7447638611 "Stud Texture", image 7447638591), tinted the part's color
for _, name in { "Ring", "Floor", "Mark" } do
	local p = root:FindFirstChild(name) :: BasePart
	local t = Instance.new("Texture")
	t.Name = "Studs"
	t.Texture = "rbxassetid://7447638591"
	t.Face = Enum.NormalId.Right -- (a stood-up cylinder's top)
	t.StudsPerTileU, t.StudsPerTileV = 1, 1
	t.Color3 = p.Color
	t.Parent = p
end

-- the arch where the walkway meets the ring: two stone posts on its edges, a beam, ARENA on both faces
local gate = CENTER.Z + RADIUS + 1
part({ Name = "Post", Size = V(2, 14, 2), CFrame = CFrame.new(21, 7, gate), Color = STONE })
part({ Name = "Post", Size = V(2, 14, 2), CFrame = CFrame.new(35, 7, gate), Color = STONE })
local beam = part({ Name = "Beam", Size = V(16, 3, 2), CFrame = CFrame.new(28, 15.5, gate), Color = STONE })
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	text.TextScaled = true
	text.Text = "ARENA"
	text.TextColor3 = RING
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(40, 30, 25)
	stroke.Parent = text
	text.Parent = gui
	gui.Parent = beam
end

root.Parent = workspace
return string.format("arena center %s, radius %d, walkway z -96..%d", tostring(CENTER), RADIUS, last)
