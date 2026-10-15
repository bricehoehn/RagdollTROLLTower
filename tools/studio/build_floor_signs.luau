-- Builds the lobby's floor signs into Workspace.Base.FloorSigns (Edit, via execute_luau or the command bar; rebuilds
-- from scratch). Brice (2026-10-14, circled on a screenshot): "a gui/ui thingy that shows the poor mans magic carpet
-- on the ground with a red arrow pointing outside to the left. same with the coils to the right". Each sign lies flat
-- on the floor (a see-through part with a SurfaceGui on top): the free item's own 3D model (ServerStorage.Art, in a
-- ViewportFrame) and, ahead of it, a chunky red arrow with a dark outline pointing at the way there. A floor
-- SurfaceGui's left-to-right runs along the part's length: the item on the left half, the arrow on the right pointing
-- right (the part faces its arrow's way). A ViewportFrame draws nothing in a SurfaceGui left on its part, and cameras
-- don't replicate: StarterPlayerScripts/FloorSigns.local.luau shows each sign from your PlayerGui (adorned to the
-- part) and gives the picture its camera from the ViewportFrame's attributes CameraCFrame / CameraFOV.
--   * Carpet: on the west steps' top landing, pointing west out the wall's opening onto the troll course (the Poor
--     Man's Carpet waits at its end).
--   * Coils: on the lobby floor just in front of the north-east doorway (x 21..35), pointing through it onto the coil
--     course (the free Speed and Jump Coils wait at its end).
--   * Magic Carpet: on the lobby floor south of the spawn, the carpet and "UP" (it's free at the top of the tower)
--     instead of an arrow, in the arrows' look (Brice, same day, a box drawn on a screenshot: "make the magic carpet
--     say UP with bold lines just as thick as the ones on the arrows"); it reads from the south, looking north.
-- Arrow picture: Creator Store decal 16704091830 (image 16704091749, a chunky white arrow pointing up on a see-through
-- background; decal 101947548550467's rounded one has a solid black background), turned to point right and tinted
-- red; 8 dark copies nudged around it make the outline.
local ServerStorage = game:GetService("ServerStorage")

local ARROW = "rbxassetid://16704091749"
local RED = Color3.fromRGB(235, 60, 60)
local DARK = Color3.fromRGB(25, 25, 25)
local PX = 40 -- SurfaceGui pixels per stud
local ROLL = 90 -- the item picture's turn (degrees)
local FOV = 30 -- the item picture's camera
local FILL = 0.9 -- how close to the picture's edges the items come (1 = touching)

local SIGNS = {
	-- (Brice, 2026-10-14, boxes drawn on a screenshot: "make them smaller and be in this placement": both on the lobby
	-- floor just north of the spawn, the carpet's left of it, the coils' right of it; first they were 9 x 11 on the west
	-- steps' landing and 9 x 14 at (14, 0, -18))
	-- (moved again, Brice same day, circles on a screenshot: the carpet's up on the west steps' top landing by the wall
	-- opening, the coils' on the floor just in front of the coil course's doorway)
	{ Name = "CarpetSign", At = Vector3.new(-34, 8, -30), Toward = Vector3.new(-46, 8, -30), Length = 10, Width = 7,
		Items = { "PoorCarpet" } },
	{ Name = "CoilsSign", At = Vector3.new(28, 0, -31), Toward = Vector3.new(28, 0, -40), Length = 10, Width = 7,
		Items = { "SpeedCoil", "JumpCoil" } },
	-- (Text instead of an arrow; Toward east so the gui's left-to-right runs west to east for someone south of it;
	-- Roll / TextTurn turn the picture and the text to read from there)
	{ Name = "MagicCarpetSign", At = Vector3.new(0, 0, -14), Toward = Vector3.new(10, 0, -14), Length = 14, Width = 9,
		Items = { "MagicCarpet" }, Text = "UP", Roll = 0, TextTurn = 0, PX = 20 },
}

local base = workspace:WaitForChild("Base")
local old = base:FindFirstChild("FloorSigns")
if old then
	old:Destroy()
end
local root = Instance.new("Model")
root.Name = "FloorSigns"
-- (sent whole and never streamed out: with streaming, one coil of the picture hadn't arrived yet when your game copied
-- the sign, and it showed only the other)
root.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

-- the items' 3D models in a ViewportFrame filling `frame`, seen from the front and a little above
local function picture(frame: Frame, names: { string }, frameW: number, frameH: number, roll: number)
	local view = Instance.new("ViewportFrame")
	view.Name = "Picture"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(200, 200, 200)
	view.LightColor = Color3.fromRGB(255, 255, 255)
	view.LightDirection = Vector3.new(-0.5, -1, -0.6)
	view.Parent = frame
	local world = Instance.new("Model")
	world.Name = "Items"
	local x = 0
	local widths = {}
	local models = {}
	for _, name in names do
		local art = ServerStorage:WaitForChild("Art"):FindFirstChild(name)
		if art then
			local copy = art:Clone()
			for _, d in copy:GetDescendants() do
				if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Sound") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local _, size = copy:GetBoundingBox()
			table.insert(models, copy)
			table.insert(widths, math.max(size.X, size.Z))
		end
	end
	local gap = 0.6
	local total = -gap
	for _, w in widths do
		total += w + gap
	end
	x = -total / 2
	for i, copy in models do
		local w = widths[i]
		local cf, size = copy:GetBoundingBox()
		-- (as it stands in Art, its middle moved to (x + w/2, height/2, 0))
		copy:PivotTo(copy:GetPivot() + (Vector3.new(x + w / 2, size.Y / 2, 0) - cf.Position))
		copy.Parent = world
		x += w + gap
	end
	world.Parent = view
	local cf, size = world:GetBoundingBox()
	-- the camera looks down at the items (from the front, a little above), rolled ROLL degrees so they stand upright for
	-- someone looking the arrow's way; it backs off just far enough that every corner of the items' box stays inside
	-- the frame, FILL of the way to its edges (Brice, 2026-10-14: the coils were cut off at both sides, then too small)
	local look = CFrame.lookAt(Vector3.new(0, 0.55, 1).Unit, Vector3.zero) * CFrame.Angles(0, 0, math.rad(roll))
	local tanV = math.tan(math.rad(FOV / 2)) * FILL -- (a ViewportFrame's FOV covers its height)
	local tanH = tanV * frameW / frameH
	local d = 0
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			for _, z in { -1, 1 } do
				local corner = Vector3.new(x * size.X, y * size.Y, z * size.Z) / 2
				local ahead = corner:Dot(look.LookVector) -- (further from the camera than the middle: +)
				d = math.max(d, math.abs(corner:Dot(look.UpVector)) / tanV - ahead,
					math.abs(corner:Dot(look.RightVector)) / tanH - ahead)
			end
		end
	end
	view:SetAttribute("CameraCFrame", CFrame.new(cf.Position - look.LookVector * d) * look.Rotation)
	view:SetAttribute("CameraFOV", FOV)
	return #models
end

-- the red arrow pointing to the right of `frame` (a dark outline from copies nudged around it)
local function arrow(frame: Frame)
	local box = Instance.new("Frame")
	box.Name = "Arrow"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.95, 0.95)
	box.Parent = frame
	local fit = Instance.new("UIAspectRatioConstraint")
	fit.AspectRatio = 1
	fit.Parent = box
	local function image(color: Color3, offset: Vector2, z: number)
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Image = ARROW
		img.ImageColor3 = color
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
		img.Size = UDim2.fromScale(1, 1)
		img.Rotation = 90 -- (it points up: now right)
		img.ZIndex = z
		img.Parent = box
		return img
	end
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		image(DARK, Vector2.new(math.cos(a), math.sin(a)) * 7, 1).Name = "Outline"
	end
	image(RED, Vector2.zero, 2).Name = "Red"
end

-- big red words with the arrows' dark outline (copies as far out in studs as the arrow's 7 px at PX), `turn` degrees.
-- Scaled text stops at 100 px, 2.5 studs at PX ("UP" came out small; a UIScale doesn't get past it): a sign with words
-- uses its own lower PX (spec.PX) so the words can be bigger.
local function words(frame: Frame, text: string, turn: number, px: number)
	local box = Instance.new("Frame")
	box.Name = "Words"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromScale(0.9, 0.9)
	box.Rotation = turn
	box.Parent = frame
	local function label(color: Color3, offset: Vector2, z: number)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
		t.Text = text
		t.TextScaled = true
		t.TextColor3 = color
		t.AnchorPoint = Vector2.new(0.5, 0.5)
		t.Position = UDim2.new(0.5, offset.X, 0.5, offset.Y)
		t.Size = UDim2.fromScale(1, 1)
		t.ZIndex = z
		t.Parent = box
		return t
	end
	for i = 0, 7 do
		local a = i / 8 * 2 * math.pi
		local out = math.round(7 * px / PX) -- (whole pixels: an offset of 3.5 drew at 3)
		label(DARK, Vector2.new(math.cos(a), math.sin(a)) * out, 1).Name = "Outline"
	end
	label(RED, Vector2.zero, 2).Name = "Red"
end

for _, spec in SIGNS do
	local dir = Vector3.new(spec.Toward.X - spec.At.X, 0, spec.Toward.Z - spec.At.Z).Unit
	local part = Instance.new("Part")
	part.Name = spec.Name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(spec.Width, 0.05, spec.Length)
	part.CFrame = CFrame.lookAt(spec.At + Vector3.new(0, 0.03, 0), spec.At + Vector3.new(0, 0.03, 0) + dir)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = spec.PX or PX
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Parent = part
	-- the item at the tail (left), the arrow ahead of it (right: the part's front, toward the way out)
	local tail = Instance.new("Frame")
	tail.Name = "Item"
	tail.BackgroundTransparency = 1
	tail.Position = UDim2.fromScale(0, 0)
	tail.Size = UDim2.fromScale(0.5, 1)
	tail.Parent = gui
	picture(tail, spec.Items, spec.Length / 2, spec.Width, spec.Roll or ROLL)
	local head = Instance.new("Frame")
	head.Name = "Ahead"
	head.BackgroundTransparency = 1
	head.Position = UDim2.fromScale(0.5, 0)
	head.Size = UDim2.fromScale(0.5, 1)
	head.Parent = gui
	if spec.Text then
		words(head, spec.Text, spec.TextTurn or 0, spec.PX or PX)
	else
		arrow(head)
	end
	part.Parent = root
end
root.Parent = base
return "built " .. #root:GetChildren() .. " floor signs"
