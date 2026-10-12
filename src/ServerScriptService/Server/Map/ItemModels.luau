-- Display models built from parts (no uploads) for the lobby: store items, playtime rewards, the group reward and
-- mannequins. Each builder returns a Model with an invisible PrimaryPart "Core" at `cf`, about 3-5 studs big;
-- spinning displays get tag Spin (the client turns them). Real tools come with the items (roadmap steps 10-12).
local Make = require(script.Parent.Make)

local ItemModels = {}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders run along X; this stands them up

local function newModel(name: string, cf: CFrame, parent: Instance?): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = name
	local core = Make.part({
		Name = "Core",
		Size = Vector3.new(1, 1, 1),
		CFrame = cf,
		Transparency = 1,
		CanCollide = false,
		Studs = false,
		Parent = model,
	})
	model.PrimaryPart = core
	model.Parent = parent
	return model, core
end

-- a non-colliding smooth part inside a display model
local function bit(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, props)
	props = props or {}
	props.Name = name
	props.Size = size
	props.CFrame = cf
	props.Color = color
	props.Material = props.Material or Enum.Material.SmoothPlastic
	props.Studs = false
	props.CanCollide = false
	props.CanQuery = false
	props.Parent = model
	return Make.part(props)
end

function ItemModels.bomb(cf: CFrame, parent: Instance?): Model
	local model = newModel("Bomb", cf, parent)
	bit(model, "Body", Vector3.new(3, 3, 3), cf, Color3.fromRGB(35, 35, 45), { Shape = Enum.PartType.Ball })
	bit(model, "Cap", Vector3.new(0.6, 1.2, 1.2), cf * CFrame.new(0, 1.5, 0) * UPRIGHT, Color3.fromRGB(90, 90, 100), {
		Shape = Enum.PartType.Cylinder,
	})
	bit(model, "Fuse", Vector3.new(1.2, 0.3, 0.3), cf * CFrame.new(0.3, 2.3, 0) * CFrame.Angles(0, 0, math.rad(60)), Color3.fromRGB(150, 120, 80), {
		Shape = Enum.PartType.Cylinder,
	})
	local spark = bit(model, "Spark", Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0.6, 2.85, 0), Color3.fromRGB(255, 170, 40), {
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
	})
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 200, 80)
	sparkles.Parent = spark
	return model
end

function ItemModels.hammer(cf: CFrame, color: Color3, parent: Instance?): Model
	local model = newModel("Hammer", cf, parent)
	local tilt = cf * CFrame.Angles(0, 0, math.rad(25))
	bit(model, "Handle", Vector3.new(5, 0.5, 0.5), tilt * UPRIGHT, Color3.fromRGB(120, 85, 55), { Shape = Enum.PartType.Cylinder })
	bit(model, "Head", Vector3.new(3, 1.7, 1.7), tilt * CFrame.new(0, 2.6, 0), color)
	bit(model, "Band", Vector3.new(0.4, 1.8, 1.8), tilt * CFrame.new(-1.1, 2.6, 0), Color3.fromRGB(220, 220, 235))
	bit(model, "Band", Vector3.new(0.4, 1.8, 1.8), tilt * CFrame.new(1.1, 2.6, 0), Color3.fromRGB(220, 220, 235))
	return model
end

function ItemModels.hook(cf: CFrame, parent: Instance?): Model
	local model = newModel("Hook", cf, parent)
	local dark = Color3.fromRGB(45, 45, 55)
	bit(model, "Shaft", Vector3.new(4, 0.6, 0.6), cf * CFrame.new(0, -0.5, 0) * UPRIGHT, dark, { Shape = Enum.PartType.Cylinder })
	bit(model, "Ring", Vector3.new(0.4, 1.6, 1.6), cf * CFrame.new(0, 1.6, 0) * UPRIGHT, Color3.fromRGB(150, 150, 165), {
		Shape = Enum.PartType.Cylinder,
	})
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		bit(model, "Claw", Vector3.new(0.4, 1.8, 0.4), cf * CFrame.Angles(0, a, 0) * CFrame.new(0, 2.3, 0.6) * CFrame.Angles(math.rad(35), 0, 0), dark)
	end
	return model
end

-- a spring: small balls along a helix
function ItemModels.coil(cf: CFrame, colors: { Color3 }, parent: Instance?): Model
	local model = newModel("Coil", cf, parent)
	local count, turns, radius, height = 22, 3.5, 1.2, 3.4
	for i = 0, count - 1 do
		local t = i / (count - 1)
		local a = t * turns * math.pi * 2
		bit(
			model,
			"Loop",
			Vector3.new(0.8, 0.8, 0.8),
			cf * CFrame.new(math.cos(a) * radius, -height / 2 + t * height, math.sin(a) * radius),
			colors[math.floor(t * (#colors - 0.001)) + 1],
			{ Shape = Enum.PartType.Ball }
		)
	end
	return model
end

-- a slap glove; `fire` adds flames
function ItemModels.glove(cf: CFrame, color: Color3, fire: boolean, parent: Instance?): Model
	local model = newModel(if fire then "FireGlove" else "Glove", cf, parent)
	local palm = bit(model, "Palm", Vector3.new(1.8, 2, 0.7), cf, color)
	for i = 0, 3 do
		bit(model, "Finger", Vector3.new(0.38, 1.3, 0.6), cf * CFrame.new(-0.66 + i * 0.44, 1.6, 0), color)
	end
	bit(model, "Thumb", Vector3.new(0.45, 1.1, 0.6), cf * CFrame.new(1.15, 0.3, 0) * CFrame.Angles(0, 0, math.rad(-40)), color)
	bit(model, "Cuff", Vector3.new(0.8, 1.6, 1.6), cf * CFrame.new(0, -1.4, 0) * UPRIGHT, Color3.fromRGB(240, 240, 248), {
		Shape = Enum.PartType.Cylinder,
	})
	if fire then
		local flames = Instance.new("Fire")
		flames.Size = 4
		flames.Heat = 6
		flames.Parent = palm
	end
	return model
end

function ItemModels.balloons(cf: CFrame, parent: Instance?): Model
	local model = newModel("Balloons", cf, parent)
	local tie = cf * CFrame.new(0, -2.5, 0)
	for i, spec in {
		{ Color3.fromRGB(255, 90, 110), Vector3.new(-1.1, 1.2, 0) },
		{ Color3.fromRGB(255, 220, 80), Vector3.new(1.1, 1.6, 0.3) },
		{ Color3.fromRGB(90, 170, 255), Vector3.new(0, 2.4, -0.4) },
	} do
		local pos = (cf * CFrame.new(spec[2])).Position
		bit(model, "Balloon", Vector3.new(2, 2.3, 2), CFrame.new(pos), spec[1], { Shape = Enum.PartType.Ball })
		local from, to = tie.Position, pos - Vector3.new(0, 1.1, 0)
		bit(model, "String", Vector3.new(0.08, 0.08, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), Color3.fromRGB(240, 240, 240))
		if i == 1 then
			bit(model, "Knot", Vector3.new(0.3, 0.3, 0.3), tie, Color3.fromRGB(240, 240, 240), { Shape = Enum.PartType.Ball })
		end
	end
	return model
end

-- a blank blocky mannequin on a brown base with a green BUY sign; `cf` = floor point, facing its look vector.
-- Tagged Mannequin: Server/Outfits dresses it in a real catalog outfit and enables its Buy prompt / sign click.
function ItemModels.mannequin(cf: CFrame, parent: Instance?): Model
	local model = newModel("Mannequin", cf * CFrame.new(0, 5, 0), parent)
	local gray = Color3.fromRGB(205, 205, 212)
	local base = cf * CFrame.new(0, 0.6, 0)
	local basePart = Make.part({
		Name = "Base",
		Size = Vector3.new(4, 1.2, 4),
		CFrame = base,
		Color = Color3.fromRGB(125, 80, 55),
		Parent = model,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "BuyPrompt"
	prompt.ActionText = "Buy Outfit"
	prompt.ObjectText = ""
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt:SetAttribute("RBLX_UI", true)
	prompt.Parent = basePart
	model:AddTag("Mannequin")
	local sign = Make.part({
		Name = "BuySign",
		Size = Vector3.new(3, 0.9, 0.1),
		CFrame = base * CFrame.new(0, 0, -2.06),
		Color = Color3.fromRGB(70, 200, 90),
		Material = Enum.Material.SmoothPlastic,
		Studs = false,
		CanCollide = false,
		Parent = model,
	})
	local click = Instance.new("ClickDetector")
	click.Name = "BuyClick"
	click.MaxActivationDistance = 40
	click.Parent = sign
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "BUY"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Parent = label
	local body = cf * CFrame.new(0, 1.2, 0)
	bit(model, "LeftLeg", Vector3.new(1, 2, 1), body * CFrame.new(-0.5, 1, 0), gray)
	bit(model, "RightLeg", Vector3.new(1, 2, 1), body * CFrame.new(0.5, 1, 0), gray)
	bit(model, "Torso", Vector3.new(2, 2, 1), body * CFrame.new(0, 3, 0), gray)
	bit(model, "LeftArm", Vector3.new(1, 2, 1), body * CFrame.new(-1.5, 3, 0), gray)
	bit(model, "RightArm", Vector3.new(1, 2, 1), body * CFrame.new(1.5, 3, 0), gray)
	bit(model, "Head", Vector3.new(1.2, 1.2, 1.2), body * CFrame.new(0, 4.6, 0), gray)
	return model
end

return ItemModels
