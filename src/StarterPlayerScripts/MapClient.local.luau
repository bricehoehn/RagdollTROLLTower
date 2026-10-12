-- Client side of the map: slowly cycles every painted part's color, spins prize displays, launches you off
-- bounce pads, and shows the floor counter + the side bar with every player's floor.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Palette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Palette"))

local player = Players.LocalPlayer
local map = workspace:WaitForChild("Map")
local FLOORS = map:GetAttribute("Floors") or 20

-- color cycling ---------------------------------------------------------------------------------
-- each painted part keeps its palette index and tone (PaintIndex, PaintTone); every Palette.STEP_SECONDS the whole
-- map moves one color along the palette, blending over Palette.BLEND_SECONDS. Same colors on every client (server
-- time); no work between blends.
local painted: { [BasePart]: { number } } = {}

local function paintNow(): (number, number)
	local t = workspace:GetServerTimeNow() / Palette.STEP_SECONDS
	local step = math.floor(t)
	local blendFrom = 1 - Palette.BLEND_SECONDS / Palette.STEP_SECONDS
	local alpha = math.clamp((t - step - blendFrom) / (1 - blendFrom), 0, 1)
	return step, alpha * alpha * (3 - 2 * alpha) -- smoothstep
end

local function colorOf(paint: { number }, step: number, alpha: number): Color3
	local from = Palette.color(paint[1], paint[2], step)
	if alpha <= 0 then
		return from
	end
	return from:Lerp(Palette.color(paint[1], paint[2], step + 1), alpha)
end

local function addPaint(part: Instance)
	if part:IsA("BasePart") then
		local paint = { part:GetAttribute("PaintIndex") or 1, part:GetAttribute("PaintTone") or 0 }
		painted[part] = paint
		part.Color = colorOf(paint, paintNow())
	end
end
CollectionService:GetInstanceAddedSignal("Paint"):Connect(addPaint)
CollectionService:GetInstanceRemovedSignal("Paint"):Connect(function(part)
	painted[part] = nil
end)
for _, part in CollectionService:GetTagged("Paint") do
	addPaint(part)
end

task.spawn(function()
	local shownStep, shownAlpha = paintNow()
	while true do
		local step, alpha = paintNow()
		if step ~= shownStep or alpha ~= shownAlpha then
			shownStep, shownAlpha = step, alpha
			for part, paint in painted do
				part.Color = colorOf(paint, step, alpha)
			end
		end
		task.wait(if alpha > 0 then 0.05 else 0.5)
	end
end)

-- prize displays (tag Spin on a Model): turn slowly around the world's up axis, keeping their tilt ----------
local SPIN_SPEED = math.rad(45) -- degrees per second
RunService.RenderStepped:Connect(function(dt)
	for _, model in CollectionService:GetTagged("Spin") do
		if model:IsA("Model") and model.PrimaryPart then
			local pivot = model:GetPivot()
			model:PivotTo(CFrame.new(pivot.Position) * CFrame.Angles(0, SPIN_SPEED * dt, 0) * pivot.Rotation)
		end
	end
end)

-- bounce pads -----------------------------------------------------------------------------------
local lastBounce = 0

local function addBounce(pad: Instance)
	if not pad:IsA("BasePart") then
		return
	end
	pad.Touched:Connect(function(hit)
		local char = player.Character
		if not char or not hit:IsDescendantOf(char) then
			return
		end
		local now = os.clock()
		if now - lastBounce < 0.3 then
			return
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			lastBounce = now
			local v = hrp.AssemblyLinearVelocity
			hrp.AssemblyLinearVelocity = Vector3.new(v.X, pad:GetAttribute("BounceSpeed") or 88, v.Z)
		end
	end)
end
CollectionService:GetInstanceAddedSignal("Bounce"):Connect(addBounce)
for _, pad in CollectionService:GetTagged("Bounce") do
	addBounce(pad)
end

-- floor counter + side bar ------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "FloorHud"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function outlined(label: TextLabel, thickness: number)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = thickness
	stroke.Parent = label
end

local counter = Instance.new("TextLabel")
counter.Name = "Floor"
counter.AnchorPoint = Vector2.new(0.5, 0)
counter.Position = UDim2.new(0.5, 0, 0, 6)
counter.Size = UDim2.fromOffset(260, 48)
outlined(counter, 3)
counter.Parent = gui

-- the side bar sits on the right edge: below Roblox's player list on big screens, clear of the
-- jump button on phones
local track = Instance.new("Frame")
track.Name = "Track"
track.AnchorPoint = Vector2.new(1, 0)
track.BackgroundColor3 = Color3.new(0, 0, 0)
track.BackgroundTransparency = 0.55
track.BorderSizePixel = 0
track.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = track
local topLabel = Instance.new("TextLabel")
topLabel.AnchorPoint = Vector2.new(0.5, 1)
topLabel.Position = UDim2.new(0.5, 0, 0, -2)
topLabel.Size = UDim2.fromOffset(44, 18)
topLabel.Text = "TOP"
outlined(topLabel, 2)
topLabel.Parent = track

local function layoutTrack()
	local h = gui.AbsoluteSize.Y
	local top = if h >= 600 then 360 else 40
	local bottom = if h >= 600 then 60 else 150
	track.Position = UDim2.new(1, -22, 0, top)
	track.Size = UDim2.new(0, 8, 1, -(top + bottom))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutTrack)
layoutTrack()

local markers: { [Player]: ImageLabel } = {}

local function marker(p: Player): ImageLabel
	local m = markers[p]
	if m then
		return m
	end
	local mine = p == player
	local size = if mine then 34 else 24
	m = Instance.new("ImageLabel")
	m.Name = p.Name
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.Size = UDim2.fromOffset(size, size)
	m.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	m.ZIndex = if mine then 3 else 2
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = m
	local ring = Instance.new("UIStroke")
	ring.Thickness = if mine then 3 else 1.5
	ring.Color = if mine then Color3.new(1, 1, 1) else Color3.fromRGB(20, 20, 20)
	ring.Parent = m
	m.Parent = track
	markers[p] = m
	task.spawn(function()
		local ok, image = pcall(
			Players.GetUserThumbnailAsync,
			Players,
			p.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size48x48
		)
		if ok and m.Parent then
			m.Image = image
		end
	end)
	return m
end

Players.PlayerRemoving:Connect(function(p)
	if markers[p] then
		markers[p]:Destroy()
		markers[p] = nil
	end
end)

local function floorText(floor: number): string
	if floor < 0 then
		return "LAVA RUN"
	elseif floor == 0 then
		return "LOBBY"
	elseif floor > FLOORS then
		return "THE TOP!"
	end
	return "FLOOR " .. floor .. " / " .. FLOORS
end

while true do
	counter.Text = floorText(player:GetAttribute("Floor") or 0)
	for _, p in Players:GetPlayers() do
		local floor = math.clamp(p:GetAttribute("Floor") or 0, 0, FLOORS + 1)
		marker(p).Position = UDim2.fromScale(0.5, 1 - floor / (FLOORS + 1))
	end
	task.wait(0.2)
end
