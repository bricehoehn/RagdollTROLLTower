-- Prize displays shared by the sky room and the lava run's prize room: a glowing pedestal, a carpet that the
-- client spins (tag Spin) with its name floating above it, and confetti falling from a ceiling.
local Make = require(script.Parent.Make)

local Prizes = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this stands them up

Prizes.RAINBOW = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 170, 70),
	Color3.fromRGB(255, 235, 90),
	Color3.fromRGB(110, 230, 120),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(180, 120, 255),
}

Prizes.GOLD = {
	Color3.fromRGB(255, 214, 90),
	Color3.fromRGB(255, 190, 40),
	Color3.fromRGB(235, 160, 25),
	Color3.fromRGB(255, 225, 120),
	Color3.fromRGB(255, 190, 40),
	Color3.fromRGB(235, 160, 25),
}

local function sequence(colors: { Color3 }): ColorSequence
	local keys = {}
	for i, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(keys)
end

-- white pedestal with a glowing rim; `pos` is the floor point under its middle
function Prizes.pedestal(parent: Instance, pos: Vector3)
	Make.part({
		Name = "Pedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 9, 9),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.7, 0)) * UPRIGHT,
		Parent = parent,
		Color = Color3.fromRGB(245, 245, 255),
		Material = Enum.Material.SmoothPlastic,
		Studs = false,
	})
	Make.part({
		Name = "PedestalGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 9.8, 9.8),
		CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * UPRIGHT,
		Parent = parent,
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.Neon,
		Studs = false,
		CanCollide = false,
	})
end

-- a flat striped carpet with white tassels and its name above it, as a Model the client spins
function Prizes.carpet(parent: Instance, center: CFrame, colors: { Color3 }, name: string)
	local model = Instance.new("Model")
	model.Name = "Prize"
	local core = Make.part({
		Name = "Core",
		Size = Vector3.new(1, 1, 1),
		CFrame = center,
		Transparency = 1,
		CanCollide = false,
		Studs = false,
		Parent = model,
	})
	local width, length = 5.4, 8
	local stripe = width / #colors
	for i, color in colors do
		Make.part({
			Name = "Stripe",
			Size = Vector3.new(stripe, 0.3, length),
			-- a gentle wave across the width
			CFrame = center * CFrame.new(-width / 2 + (i - 0.5) * stripe, math.sin(i / #colors * math.pi) * 0.35, 0),
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			Studs = false,
			CanCollide = false,
			Parent = model,
		})
	end
	for _, z in { -length / 2 - 0.3, length / 2 + 0.3 } do
		for i = 0, 4 do
			Make.part({
				Name = "Tassel",
				Size = Vector3.new(0.35, 0.35, 0.6),
				CFrame = center * CFrame.new(-width / 2 + 0.5 + i * (width - 1) / 4, 0, z),
				Color = Color3.fromRGB(255, 255, 255),
				Material = Enum.Material.SmoothPlastic,
				Studs = false,
				CanCollide = false,
				Parent = model,
			})
		end
	end
	model.PrimaryPart = core
	model:AddTag("Spin")
	Prizes.label(core, name, colors)
	model.Parent = parent
	return model
end

-- a floating name above `core` in chunky outlined letters (a gradient when given several colors), with an
-- optional smaller second line (a price, a timer)
function Prizes.label(core: BasePart, title: string, colors: { Color3 }, sub: string?, subColor: Color3?)
	local board = Instance.new("BillboardGui")
	-- sized in studs (scale), so neighbouring labels never grow into each other from far away
	board.Size = UDim2.fromScale(11, if sub then 3.6 else 2.3)
	board.StudsOffset = Vector3.new(0, 4.5, 0)
	board.MaxDistance = 120
	board.Parent = core
	local function line(text: string, y: number, h: number, color: Color3)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, h)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.Text = text
		label.TextColor3 = color
		label.Parent = board
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Parent = label
		return label
	end
	local titleLabel = line(title, 0, if sub then 0.6 else 1, if #colors == 1 then colors[1] else Color3.new(1, 1, 1))
	titleLabel.Name = "Title"
	if #colors > 1 then
		local gradient = Instance.new("UIGradient")
		gradient.Color = sequence(colors)
		gradient.Parent = titleLabel
	end
	if sub then
		line(sub, 0.6, 0.4, subColor or Color3.fromRGB(255, 230, 90)).Name = "Sub"
	end
	return board
end

-- confetti drifting down from an invisible sheet of the given size at `pos`
function Prizes.confetti(parent: Instance, pos: Vector3, size: Vector2, colors: { Color3 })
	local sheet = Make.part({
		Name = "Confetti",
		Size = Vector3.new(size.X, 0.2, size.Y),
		CFrame = CFrame.new(pos),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Studs = false,
		Parent = parent,
	})
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = sequence(colors)
	emitter.Size = NumberSequence.new(0.5)
	emitter.Lifetime = NumberRange.new(2.5, 3.5)
	emitter.Rate = 18
	emitter.Speed = NumberRange.new(1, 3)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Acceleration = Vector3.new(0, -3, 0)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.LightEmission = 0.3
	emitter.Parent = sheet
end

-- a box room with an open front: floor (with `floorProps` merged in), back wall, side walls, roof.
-- `front` is the open side's direction (flat); `center` is the floor's top middle; size = width, wall height,
-- depth. Returns the room's frame: X across, Y up, +Z toward the back wall.
function Prizes.room(parent: Instance, center: Vector3, size: Vector3, front: Vector3, paint, floorProps)
	local frame = CFrame.fromMatrix(center, front:Cross(Vector3.yAxis), Vector3.yAxis)
	local w, h, d = size.X, size.Y, size.Z
	local function box(name, minV: Vector3, maxV: Vector3, extra)
		local props = extra or {}
		props.Name = name
		props.Size = maxV - minV
		props.CFrame = frame * CFrame.new((minV + maxV) / 2)
		props.Parent = parent
		props.Paint = props.Paint or paint
		return Make.part(props)
	end
	box("RoomFloor", Vector3.new(-w / 2, -2, -d / 2), Vector3.new(w / 2, 0, d / 2), floorProps)
	box("RoomWall", Vector3.new(-w / 2, 0, d / 2 - 2), Vector3.new(w / 2, h, d / 2))
	box("RoomWall", Vector3.new(-w / 2, 0, -d / 2), Vector3.new(-w / 2 + 2, h, d / 2 - 2))
	box("RoomWall", Vector3.new(w / 2 - 2, 0, -d / 2), Vector3.new(w / 2, h, d / 2 - 2))
	box("RoomRoof", Vector3.new(-w / 2, h, -d / 2), Vector3.new(w / 2, h + 2, d / 2))
	return frame
end

-- inside a room from Prizes.room: the pedestal and spinning prize at the back, a title on the back wall,
-- confetti from the ceiling
function Prizes.furnish(parent: Instance, frame: CFrame, size: Vector3, colors: { Color3 }, name: string, title: string)
	local back = size.Z / 2 - 9
	Prizes.pedestal(parent, (frame * CFrame.new(0, 0, back)).Position)
	Prizes.carpet(parent, frame * CFrame.new(0, 4.5, back) * CFrame.Angles(math.rad(15), 0, 0), colors, name)
	local signPos = (frame * CFrame.new(0, size.Y - 4, size.Z / 2 - 2.3)).Position
	Make.sign(parent, CFrame.lookAt(signPos, signPos + frame.LookVector), Vector2.new(size.X - 12, 5), title, {
		Board = false,
	})
	Prizes.confetti(parent, (frame * CFrame.new(0, size.Y - 1, 0)).Position, Vector2.new(size.X - 6, size.Z - 8), colors)
end

return Prizes
