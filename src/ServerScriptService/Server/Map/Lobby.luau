-- The lobby: the tower's bottom floor, with the spawn and its star emblem in the middle; store pedestals along the
-- south wall (either side of the lava run door), the playtime rewards along the north wall, the group reward in the
-- north-east corner and the outfits room on the east side. Looks only: buying and rewards are roadmap steps 13-16.
local MapConfig = require(script.Parent.MapConfig)
local Make = require(script.Parent.Make)
local ItemModels = require(script.Parent.ItemModels)
local Prizes = require(script.Parent.Prizes)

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

local FACE = IN - MapConfig.SKIN -- inner wall surface

-- the display model for a lobby item
local function display(kind: string, cf: CFrame, parent: Instance): Model
	local model
	if kind == "Bomb" then
		model = ItemModels.bomb(cf, parent)
	elseif kind == "Carpet" or kind == "GoldCarpet" then
		local colors = if kind == "GoldCarpet" then Prizes.GOLD else Prizes.RAINBOW
		model = Prizes.carpet(parent, cf * CFrame.Angles(math.rad(15), 0, 0), colors, "")
		model.PrimaryPart:FindFirstChildOfClass("BillboardGui"):Destroy() -- the pedestal gets its own label
	elseif kind == "Hammer" then
		model = ItemModels.hammer(cf, Color3.fromRGB(60, 90, 200), parent)
	elseif kind == "Hook" then
		model = ItemModels.hook(cf, parent)
	elseif kind == "SpeedCoil" then
		model = ItemModels.coil(cf, { Color3.fromRGB(235, 50, 60) }, parent)
	elseif kind == "JumpCoil" then
		model = ItemModels.coil(cf, { Color3.fromRGB(60, 140, 255) }, parent)
	elseif kind == "RainbowCoil" then
		model = ItemModels.coil(cf, Prizes.RAINBOW, parent)
	elseif kind == "Glove" then
		model = ItemModels.glove(cf, Color3.fromRGB(250, 250, 255), false, parent)
	elseif kind == "FireGlove" then
		model = ItemModels.glove(cf, Color3.fromRGB(255, 120, 40), true, parent)
	else
		error("unknown lobby display: " .. kind)
	end
	model:AddTag("Spin")
	return model
end

-- pedestal + spinning item + floating name and second line; `floor` is the floor point under the pedestal. Items
-- with a Store entry get a Buy prompt (E) and the tag StorePedestal (Server/Store handles them and the price label).
function Lobby.exhibit(parent: Instance, floor: Vector3, item, sub: string, subColor: Color3?): Model
	Prizes.pedestal(parent, floor)
	local model = display(item.Model, CFrame.new(floor + Vector3.new(0, 5, 0)), parent)
	Prizes.label(model.PrimaryPart, item.Name, item.Colors or { Color3.new(1, 1, 1) }, sub, subColor)
	if item.Store then
		local anchor = Make.part({
			Name = "BuyPoint",
			Size = Vector3.new(1, 1, 1),
			CFrame = CFrame.new(floor + Vector3.new(0, 3, 0)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			Studs = false,
			Parent = model,
		})
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "BuyPrompt"
		prompt.ActionText = "Buy"
		prompt.ObjectText = item.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("RBLX_UI", true)
		prompt.Parent = anchor
		model:SetAttribute("StoreKind", item.Store[1])
		model:SetAttribute("StoreKey", item.Store[2])
		model:AddTag("StorePedestal")
	end
	return model
end
local exhibit = Lobby.exhibit

local function shop(folder: Instance)
	local z = FACE - 13
	for i, item in MapConfig.LobbyShop do
		local x = ({ -42, -30, -18, 18, 30, 42 })[i]
		if x then
			exhibit(folder, Vector3.new(x, TOP, z), item, "R$ " .. item.Price)
		end
	end
end

local function playtime(folder: Instance)
	local wall = -FACE + 0.3
	local title = Vector3.new(0, TOP + 20, wall)
	Make.sign(folder, CFrame.lookAt(title, title + Vector3.zAxis), Vector2.new(44, 7), "PLAYTIME REWARDS", { Board = false })
	local note = Vector3.new(0, TOP + 25.5, wall)
	Make.sign(folder, CFrame.lookAt(note, note + Vector3.zAxis), Vector2.new(18, 3), "(lost on leave)", {
		Board = false,
		TextColor = Color3.fromRGB(255, 160, 60),
		Stroke = 3,
	})
	local rewards = MapConfig.PlaytimeRewards
	local z = -FACE + 12
	for i, item in rewards do
		local x = (i - (#rewards + 1) / 2) * 18
		local model = exhibit(folder, Vector3.new(x, TOP, z), item, string.format("%d:00", item.Minutes), Color3.fromRGB(120, 255, 140))
		model:SetAttribute("RewardIndex", i) -- each client counts its own time down on the label
		model:SetAttribute("Minutes", item.Minutes)
		model:AddTag("PlaytimeExhibit")
		if i < #rewards then
			local arrow = Vector3.new(x + 9, TOP + 5, z)
			Make.sign(folder, CFrame.lookAt(arrow, arrow + Vector3.zAxis), Vector2.new(4, 4), ">", { Board = false, Stroke = 4 })
		end
	end
end

local function groupReward(folder: Instance)
	local floor = Vector3.new(FACE - 13, TOP, -FACE + 13)
	Prizes.pedestal(folder, floor)
	local model = ItemModels.balloons(CFrame.new(floor + Vector3.new(0, 5.5, 0)), folder)
	model:AddTag("Spin")
	Prizes.label(model.PrimaryPart, "LIKE THE GAME", { Color3.fromRGB(110, 255, 120) }, "& JOIN GROUP", Color3.fromRGB(255, 110, 200))
	local anchor = Make.part({
		Name = "ClaimPoint",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(floor + Vector3.new(0, 3, 0)),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Studs = false,
		Parent = model,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ClaimPrompt"
	prompt.ActionText = "Claim"
	prompt.ObjectText = "Balloons"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("RBLX_UI", true)
	prompt.Parent = anchor
	model:AddTag("GroupReward")
end

-- the board on the playtime wall: each client draws its own countdown and skip / ad buttons on it
local function playtimeBoard(folder: Instance)
	local wall = -FACE + 0.35
	local board = Make.part({
		Name = "PlaytimeBoard",
		Size = Vector3.new(23, 11, 0.4),
		CFrame = CFrame.lookAt(Vector3.new(-44.5, TOP + 12.5, wall), Vector3.new(-44.5, TOP + 12.5, wall + 1)),
		Parent = folder,
		Studs = false,
		Material = Enum.Material.SmoothPlastic,
		Paint = { C.LobbyHue, 0.18, 1 },
	})
	board:AddTag("PlaytimeBoard")
	local anchor = Make.part({
		Name = "BoardPromptPoint",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(-44, TOP + 3, wall + 6),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Studs = false,
		Parent = folder,
	})
	for _, spec in { { "SkipPrompt", "Skip", Enum.KeyCode.E, Enum.KeyCode.ButtonX }, { "AdPrompt", "Watch Ad", Enum.KeyCode.F, Enum.KeyCode.ButtonY } } do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = spec[1]
		prompt.ActionText = spec[2]
		prompt.ObjectText = "Playtime Reward"
		prompt.KeyboardKeyCode = spec[3]
		prompt.GamepadKeyCode = spec[4]
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = if spec[1] == "AdPrompt" then Vector2.new(0, 80) else Vector2.zero
		prompt:SetAttribute("RBLX_UI", true)
		prompt.Parent = anchor
	end
end

-- the outfits room: partition walls and a roof on the east side, mannequins along its walls
local function outfits(folder: Instance)
	local paint = { C.LobbyHue, C.WallSaturation, C.WallValue }
	local x0, z1, h = 34, 30, 18 -- partition line, half-width, wall height
	local door = 14
	local function box(name, minV: Vector3, maxV: Vector3, props)
		props = props or {}
		props.Name, props.Size, props.CFrame, props.Parent = name, maxV - minV, CFrame.new((minV + maxV) / 2), folder
		if props.Color == nil then
			props.Paint = props.Paint or paint
		end
		return Make.part(props)
	end
	box("OutfitsWall", Vector3.new(x0, TOP, -z1), Vector3.new(x0 + 2, TOP + h, -door / 2))
	box("OutfitsWall", Vector3.new(x0, TOP, door / 2), Vector3.new(x0 + 2, TOP + h, z1))
	box("OutfitsWall", Vector3.new(x0, TOP + h - 4, -door / 2), Vector3.new(x0 + 2, TOP + h, door / 2))
	box("OutfitsWall", Vector3.new(x0 + 2, TOP, -z1), Vector3.new(FACE, TOP + h, -z1 + 2))
	box("OutfitsWall", Vector3.new(x0 + 2, TOP, z1 - 2), Vector3.new(FACE, TOP + h, z1))
	box("OutfitsRoof", Vector3.new(x0, TOP + h, -z1), Vector3.new(FACE, TOP + h + 2, z1))
	local lamp = box("Lamp", Vector3.new(x0 + 6, TOP + h - 0.4, -12), Vector3.new(FACE - 6, TOP + h, 12), {
		Color = Color3.fromRGB(255, 252, 240),
		Material = Enum.Material.Neon,
		Studs = false,
		CanCollide = false,
	})
	local light = Instance.new("SurfaceLight")
	light.Face = Enum.NormalId.Bottom
	light.Range = 22
	light.Brightness = 1.2
	light.Parent = lamp
	local sign = Vector3.new(x0 - 0.3, TOP + h - 2, 0)
	Make.sign(folder, CFrame.lookAt(sign, sign - Vector3.xAxis), Vector2.new(16, 3.5), "OUTFITS", { Board = false, Stroke = 4 })
	-- mannequins along the back wall (facing the door) and both side walls (facing each other)
	for z = -24, 24, 8 do
		ItemModels.mannequin(CFrame.lookAt(Vector3.new(FACE - 5, TOP, z), Vector3.new(0, TOP, z)), folder)
	end
	for _, x in { x0 + 7, x0 + 14 } do
		ItemModels.mannequin(CFrame.lookAt(Vector3.new(x, TOP, -z1 + 5), Vector3.new(x, TOP, 0)), folder)
		ItemModels.mannequin(CFrame.lookAt(Vector3.new(x, TOP, z1 - 5), Vector3.new(x, TOP, 0)), folder)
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
	shop(folder)
	playtime(folder)
	playtimeBoard(folder)
	groupReward(folder)
	outfits(folder)
end

return Lobby
