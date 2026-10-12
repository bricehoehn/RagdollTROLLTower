-- The top: floating platforms from the last landing up over the open shaft to a sky room above the tower's middle,
-- with the top prize on a pedestal (a spinning display for now: carpets are roadmap step 12) and confetti.
-- Everything here is floor FLOORS + 1 (folder Top); stepping into the room sets ReachedTop (Server/Progress).
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)

local C = MapConfig.Colors
local SR = MapConfig.SkyRoom
local FACE = MapConfig.INNER_HALF - MapConfig.SKIN

local SkyRoom = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this stands them up

local RAINBOW = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 170, 70),
	Color3.fromRGB(255, 235, 90),
	Color3.fromRGB(110, 230, 120),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(180, 120, 255),
}

-- a flat rainbow carpet with white tassels, as a Model the client spins (tag Spin)
local function carpet(parent: Instance, center: CFrame)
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
	local stripe = width / #RAINBOW
	for i, color in RAINBOW do
		local x = -width / 2 + (i - 0.5) * stripe
		Make.part({
			Name = "Stripe",
			Size = Vector3.new(stripe, 0.3, length),
			-- a gentle wave across the width
			CFrame = center * CFrame.new(x, math.sin(i / #RAINBOW * math.pi) * 0.35, 0),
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
	-- the name floating above it, like the lobby's item signs
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromOffset(240, 50)
	board.StudsOffset = Vector3.new(0, 4.5, 0)
	board.MaxDistance = 120
	board.Parent = core
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = SR.Prize
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = board
	local gradient = Instance.new("UIGradient")
	local keys = {}
	for i, color in RAINBOW do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#RAINBOW - 1), color))
	end
	gradient.Color = ColorSequence.new(keys)
	gradient.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = label
	model.Parent = parent
	return model
end

local function confetti(parent: Instance, pos: Vector3)
	local spot = Make.part({
		Name = "Confetti",
		Size = Vector3.new(SR.Size.X - 6, 0.2, SR.Size.Z - 8),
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
	local keys = {}
	for i, color in RAINBOW do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#RAINBOW - 1), color))
	end
	emitter.Color = ColorSequence.new(keys)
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
	emitter.Parent = spot
end

function SkyRoom.build(top: Instance)
	local floorY = SR.FloorTop
	local size = SR.Size
	local hue = MapConfig.floorHue(MapConfig.FLOORS) + 0.1
	-- floating platforms from the last landing's inner corner to the room's open front (+z side)
	local landing = MapConfig.CORNERS[MapConfig.FLOORS % 4 + 1]
	local inner = FACE - MapConfig.LANDING
	local from = Vector3.new(landing.X * inner, MapConfig.sectionBottom(MapConfig.FLOORS + 1), landing.Y * inner)
	local to = Vector3.new(0, floorY - 4, size.Z / 2 + 4)
	local steps = 5
	for i = 1, steps do
		local p = from:Lerp(to, i / steps)
		Make.part({
			Name = "SkyStep",
			Size = Vector3.new(7, 1.5, 7),
			CFrame = CFrame.new(p.X, p.Y - 0.75, p.Z),
			Parent = top,
			Paint = { hue + i * 0.04, 0.35, 1 },
		})
	end
	-- the room: floor, three walls and a roof; open toward the steps
	local paint = { C.LobbyHue, C.WallSaturation, C.WallValue }
	local x0, x1, z0, z1 = -size.X / 2, size.X / 2, -size.Z / 2, size.Z / 2
	local function box(name, minV: Vector3, maxV: Vector3, props)
		props = props or {}
		props.Name, props.Size, props.CFrame, props.Parent = name, maxV - minV, CFrame.new((minV + maxV) / 2), top
		props.Paint = props.Paint or paint
		return Make.part(props)
	end
	box("RoomFloor", Vector3.new(x0, floorY - 2, z0), Vector3.new(x1, floorY, z1), {
		Paint = { C.LobbyHue, 0.25, 1 },
		Tags = { "Summit" },
	})
	box("RoomWall", Vector3.new(x0, floorY, z0), Vector3.new(x1, floorY + size.Y, z0 + 2))
	box("RoomWall", Vector3.new(x0, floorY, z0 + 2), Vector3.new(x0 + 2, floorY + size.Y, z1))
	box("RoomWall", Vector3.new(x1 - 2, floorY, z0 + 2), Vector3.new(x1, floorY + size.Y, z1))
	box("RoomRoof", Vector3.new(x0, floorY + size.Y, z0), Vector3.new(x1, floorY + size.Y + 2, z1))
	-- pedestal + prize at the back, sign above it, confetti from the ceiling
	local pedestal = Vector3.new(0, floorY, z0 + 9)
	Make.part({
		Name = "Pedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 9, 9),
		CFrame = CFrame.new(pedestal + Vector3.new(0, 0.7, 0)) * UPRIGHT,
		Parent = top,
		Color = Color3.fromRGB(245, 245, 255),
		Material = Enum.Material.SmoothPlastic,
		Studs = false,
	})
	Make.part({
		Name = "PedestalGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 9.8, 9.8),
		CFrame = CFrame.new(pedestal + Vector3.new(0, 0.15, 0)) * UPRIGHT,
		Parent = top,
		Color = Color3.fromRGB(255, 255, 255),
		Material = Enum.Material.Neon,
		Studs = false,
		CanCollide = false,
	})
	carpet(top, CFrame.new(pedestal + Vector3.new(0, 4.5, 0)) * CFrame.Angles(math.rad(-15), 0, 0))
	local signPos = Vector3.new(0, floorY + size.Y - 4, z0 + 2.3)
	Make.sign(top, CFrame.lookAt(signPos, signPos + Vector3.zAxis), Vector2.new(24, 5), "YOU MADE IT!", { Board = false })
	confetti(top, Vector3.new(0, floorY + size.Y - 1, 0))
end

return SkyRoom
