-- KILL EVERYONE on your screen (Server/Nuke.server.luau sends Fx "Nuke" with the buyer's username and the landing
-- time): a banner "💣 USERNAME NUKED THE SERVER!" and the same line in chat; a 3-2-1 "NUKE INCOMING" warning with the
-- screen edges flashing red (GameConfig.Nuke.Warn); then the giant nuke (ReplicatedStorage.NukeFx, Scale times bigger)
-- falls nose first from the sky onto the tower's middle on server time, trailing smoke and fire, while your camera
-- turns to watch it (Watch; it lets go just before it lands); then an explosion, a light pillar, shockwave rings, a
-- huge ring of smoke rolling out across the whole map, a mushroom cloud, debris, and the screen washed orange and
-- blurred (the flash and camera shake are Troll.local's "Boom"). The buyer gets Fx "NukeReward": a big gold "YOU NUKED
-- n PLAYERS! +n TROLLS". (Brice, 2026-10-14: "make the effects of the boom more dramatic"; 2026-10-16: "<username> has
-- nuked the server", "super cinematic and cool and super rewarding for the buyer".)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

local N = GameConfig.Nuke
local CENTER = Vector3.new(0, 0, 0) -- (the server's blast centre too)
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local RED = Color3.fromRGB(255, 50, 40)
local GOLD = Color3.fromRGB(255, 205, 40)
local player = Players.LocalPlayer

-- the screen layer: top middle and centre, clear of Roblox's chat box (left) and player list (right) on PC (every
-- text at most 42% of the screen wide: 1920 px -> x 557-1363, the chat box ends at 483, the list starts at 1596)
local gui = Instance.new("ScreenGui")
gui.Name = "NukeBanner"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local function text(props: { [string]: any }): (TextLabel, UIStroke)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextScaled = true
	label.TextTransparency = 1
	for key, value in props do
		(label :: any)[key] = value
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(25, 20, 20)
	stroke.Thickness = 4
	stroke.Transparency = 1
	stroke.Parent = label
	label.Parent = gui
	return label, stroke
end

local banner, bannerStroke = text({ Position = UDim2.new(0.5, 0, 0, 175), Size = UDim2.new(0.42, 0, 0, 64), TextColor3 = RED })
local warning, warningStroke = text({ Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(0.42, 0, 0, 80), TextColor3 = RED,
	Text = "☢️ NUKE INCOMING ☢️" })
local count, countStroke = text({ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(220, 220), TextColor3 = Color3.new(1, 1, 1) })
countStroke.Thickness = 6
local reward, rewardStroke = text({ Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0.42, 0, 0, 90), TextColor3 = GOLD })
local rewardSub, rewardSubStroke = text({ Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(0.3, 0, 0, 56),
	TextColor3 = Color3.fromRGB(120, 255, 120) })
rewardStroke.Thickness = 6

-- the red edges: four gradient strips fading in from the screen's sides
local edges: { Frame } = {}
for _, side in { { 0, 0, 1, 0.18, 90 }, { 0, 0.82, 1, 0.18, -90 }, { 0, 0, 0.12, 1, 0 }, { 0.88, 0, 0.12, 1, 180 } } do
	local edge = Instance.new("Frame")
	edge.BorderSizePixel = 0
	edge.BackgroundColor3 = RED
	edge.BackgroundTransparency = 1
	edge.Position = UDim2.fromScale(side[1], side[2])
	edge.Size = UDim2.fromScale(side[3], side[4])
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = side[5]
	gradient.Transparency = NumberSequence.new(0, 1)
	gradient.Parent = edge
	edge.Parent = gui
	table.insert(edges, edge)
end

local function show(label: TextLabel, stroke: UIStroke, value: string?, hold: number, fadeTime: number?)
	if value then
		label.Text = value
	end
	label.TextTransparency = 0
	stroke.Transparency = 0
	local fade = TweenInfo.new(fadeTime or 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, hold)
	TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
end

-- a pop: starts big, settles to its size
local function pop(label: TextLabel, from: number)
	local size = label.Size
	label.Size = UDim2.new(size.X.Scale * from, size.X.Offset * from, size.Y.Scale * from, size.Y.Offset * from)
	TweenService:Create(label, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = size }):Play()
end

local function flashEdges()
	for _, edge in edges do
		edge.BackgroundTransparency = 0.15
		TweenService:Create(edge, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	end
end

-- the line in everyone's chat
local function chatLine(name: string)
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local system = channels and channels:FindFirstChild("RBXSystem")
		if system and system:IsA("TextChannel") then
			system:DisplaySystemMessage(`<font color="#FF3B30"><b>💣 {name} NUKED THE SERVER!</b></font>`)
		end
	end)
end

-- the 3-2-1, one beat a second, ending as the nuke starts to fall
local function countdown(startAt: number)
	task.spawn(function()
		for i = N.Warn, 1, -1 do
			local at = startAt + (N.Warn - i)
			local wait = at - workspace:GetServerTimeNow()
			if wait > 0 then
				task.wait(wait)
			elseif wait < -0.9 then
				continue -- (heard about it late: skip the beats already gone)
			end
			show(count, countStroke, tostring(i), 0.45, 0.4)
			pop(count, 1.8)
			flashEdges()
		end
	end)
	show(warning, warningStroke, nil, math.max(0.5, startAt + N.Warn - workspace:GetServerTimeNow()), 0.4)
	pop(warning, 1.4)
end

-- a look-only part (no collisions, no shadows, never hit by anything), gone after `life` seconds
local function fxPart(name: string, shape: Enum.PartType, color: Color3, material: Enum.Material, life: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material
	part.Color = color
	part.Parent = workspace
	task.delay(life, function()
		part:Destroy()
	end)
	return part
end

local function ring(at: Vector3, wait: number, reach: number, time: number, color: Color3)
	task.delay(wait, function()
		local part = fxPart("NukeShockwave", Enum.PartType.Cylinder, color, Enum.Material.Neon, time + 0.1)
		part.Transparency = 0.15
		part.Size = Vector3.new(1.5, 6, 6)
		part.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
		TweenService:Create(part, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(1.5, reach, reach),
			Transparency = 1,
		}):Play()
	end)
end

-- the mushroom cloud: a stem of smoke balls and a wide cap that boil up from the ground glowing, cool to smoke, then
-- drift up and fade
local SMOKE = Color3.fromRGB(70, 62, 58)
local GLOW = Color3.fromRGB(255, 120, 40)
local function mushroom(at: Vector3)
	local rise = TweenInfo.new(2.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local drift = TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, 2)
	local function puff(height: number, size: number, offset: Vector3, delay: number)
		task.delay(delay, function()
			local ball = fxPart("NukeCloud", Enum.PartType.Ball, GLOW, Enum.Material.SmoothPlastic, 6.5)
			ball.Size = Vector3.one * (size * 0.3)
			ball.Position = at + offset * 0.3
			TweenService:Create(ball, rise, {
				Size = Vector3.one * size,
				Position = at + offset + Vector3.new(0, height, 0),
				Color = SMOKE,
			}):Play()
			TweenService:Create(ball, drift, {
				Position = at + offset + Vector3.new(0, height + 40, 0),
				Size = Vector3.one * size * 1.25,
				Transparency = 1,
			}):Play()
		end)
	end
	for i = 0, 5 do -- the stem
		puff(20 + i * 24, 34 - i * 2, Vector3.zero, i * 0.05)
	end
	for i = 0, 7 do -- the cap: a ring of big balls around the top, and one over the middle
		local a = i / 8 * math.pi * 2
		puff(150, 60, Vector3.new(math.cos(a) * 38, 0, math.sin(a) * 38), 0.25)
	end
	puff(170, 70, Vector3.zero, 0.25)
end

-- the smoke shockwave: a wall of dust and smoke rolling out from the blast across the whole map, low and wide,
-- growing as it goes, thinning out at the edge
local function smokeWave(at: Vector3)
	local PUFFS = 36
	local roll = TweenInfo.new(3.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local fade = TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.6)
	for layer = 0, 1 do
		for i = 0, PUFFS - 1 do
			local a = (i + layer * 0.5) / PUFFS * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local reach = 230 - layer * 60 + math.random(-15, 15)
			local size = 26 + layer * 10 + math.random(0, 10)
			local ball = fxPart("NukeSmokeWave", Enum.PartType.Ball, if layer == 0 then GLOW else SMOKE,
				Enum.Material.SmoothPlastic, 4.2)
			ball.Size = Vector3.one * (size * 0.4)
			ball.Position = at + dir * 6 + Vector3.new(0, 3, 0)
			TweenService:Create(ball, roll, {
				Position = at + dir * reach + Vector3.new(0, size * 0.25, 0),
				Size = Vector3.one * size * 1.6,
				Color = Color3.fromRGB(120, 110, 100),
			}):Play()
			TweenService:Create(ball, fade, { Transparency = 1 }):Play()
		end
	end
end

-- chunks of debris thrown up and out of the blast, tumbling, falling back
local function debris(at: Vector3)
	for _ = 1, 18 do
		local chunk = fxPart("NukeDebris", Enum.PartType.Block, Color3.fromRGB(60, 52, 48), Enum.Material.Slate, 3)
		local s = math.random(20, 45) / 10
		chunk.Size = Vector3.new(s, s * 0.7, s * 1.2)
		local a = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a)) * math.random(40, 110)
		local up = math.random(60, 130)
		local start = at + Vector3.new(0, 4, 0)
		local spin = Vector3.new(math.random(), math.random(), math.random()) * 12
		local born = os.clock()
		local connection: RBXScriptConnection
		connection = RunService.RenderStepped:Connect(function()
			local t = os.clock() - born
			if t > 2.9 or not chunk.Parent then
				connection:Disconnect()
				return
			end
			local y = up * t - 0.5 * workspace.Gravity * 0.5 * t * t
			chunk.CFrame = CFrame.new(start + out * t + Vector3.new(0, math.max(y, -4), 0))
				* CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t)
			chunk.Transparency = math.clamp((t - 2.2) / 0.7, 0, 1)
		end)
	end
end

-- the screen: washed orange and blurred, then back
local function screenHit()
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "NukeTint"
	tint.Brightness = 0.35
	tint.Contrast = 0.2
	tint.Saturation = 0.3
	tint.TintColor = Color3.fromRGB(255, 190, 140)
	tint.Parent = Lighting
	TweenService:Create(tint, TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Brightness = 0,
		Contrast = 0,
		Saturation = 0,
		TintColor = Color3.new(1, 1, 1),
	}):Play()
	local blur = Instance.new("BlurEffect")
	blur.Name = "NukeBlur"
	blur.Size = 20
	blur.Parent = Lighting
	TweenService:Create(blur, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = 0 }):Play()
	task.delay(2.6, function()
		tint:Destroy()
		blur:Destroy()
	end)
end

local function shockwave(at: Vector3)
	ring(at, 0, 260, 1.3, Color3.fromRGB(255, 200, 110))
	ring(at + Vector3.new(0, 3, 0), 0.25, 200, 1.6, Color3.fromRGB(255, 240, 210))
	ring(at + Vector3.new(0, 1, 0), 0.5, 320, 2.2, Color3.fromRGB(255, 150, 70))
	-- a pillar of light shooting up from the blast
	local pillar = fxPart("NukePillar", Enum.PartType.Cylinder, Color3.fromRGB(255, 245, 210), Enum.Material.Neon, 1.6)
	pillar.Size = Vector3.new(30, 14, 14)
	pillar.CFrame = CFrame.new(at + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	TweenService:Create(pillar, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(500, 30, 30),
		CFrame = CFrame.new(at + Vector3.new(0, 250, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	}):Play()
	TweenService:Create(pillar, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), {
		Size = Vector3.new(500, 4, 4),
		Transparency = 1,
	}):Play()
	local ball = fxPart("NukeFireball", Enum.PartType.Ball, Color3.fromRGB(255, 230, 150), Enum.Material.Neon, 2.2)
	ball.Size = Vector3.one * 8
	ball.Position = at
	TweenService:Create(ball, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * 110,
		Color = Color3.fromRGB(255, 110, 30),
	}):Play()
	TweenService:Create(ball, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.5), {
		Size = Vector3.one * 130,
		Color = Color3.fromRGB(150, 30, 10),
		Transparency = 1,
	}):Play()
	local explosion = Instance.new("Explosion") -- (its look only: no push, no harm)
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.BlastRadius = 60
	explosion.Position = at
	explosion.Parent = workspace
	mushroom(at)
	smokeWave(at)
	debris(at)
	screenHit()
end

-- the falling nuke's trail: fire and smoke pouring off its tail
local function trail(model: Model, size: Vector3, life: number)
	local tail = Instance.new("Attachment")
	tail.Name = "NukeTrail"
	local root = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not root then
		return
	end
	-- the tail end (the nose is the pivot's +X), the attachment's up (+Y) turned to point back along the body: the
	-- particles pour out behind it as it falls
	tail.WorldCFrame = model:GetPivot() * CFrame.new(-size.X / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(90))
	tail.Parent = root
	local fire = Instance.new("ParticleEmitter")
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 70, 20))
	fire.LightEmission = 1
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 2) })
	fire.Transparency = NumberSequence.new(0.1, 1)
	fire.Lifetime = NumberRange.new(0.3, 0.6)
	fire.Rate = 120
	fire.Speed = NumberRange.new(20, 40)
	fire.EmissionDirection = Enum.NormalId.Top -- (up: behind a nuke falling nose first)
	fire.SpreadAngle = Vector2.new(12, 12)
	fire.Parent = tail
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(90, 85, 80))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 30) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(1.5, 2.5)
	smoke.Rate = 60
	smoke.Speed = NumberRange.new(4, 10)
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.SpreadAngle = Vector2.new(25, 25)
	smoke.Parent = tail
	task.delay(life, function()
		fire.Enabled = false
		smoke.Enabled = false
	end)
end

-- your camera turns to watch the nuke fall and stays on the blast until everyone it hit has died (KillAfter + a
-- moment: Brice, 2026-10-16: "keep it on the POV of the bomb until everyone dies"; it let go as it landed). From the
-- landing it holds still where it was, follows the fireball up into the mushroom cloud and shakes with the blast. It moves up and back from you, away from the blast, and looks past you at the nuke: turning in place
-- under it showed your own character from below (Brice, 2026-10-16: "the camera is under the character ... stuck
-- seeing my characters ass"). A wall in the way pulls it in. Eases in. Roblox's camera is paused (Scriptable) while
-- it watches: running, it took the look up at the nuke as you turning your view up, swung under your character and
-- stayed there after (measured: 5 studs from the head at floor height, looking up at it). After, the camera is put back
-- where it sat from you before, and Roblox's camera goes on from there.
local WATCH = "NukeWatch"
local WATCH_BACK = 14 -- studs back from your head, away from the blast
local WATCH_UP = 6 -- studs up
local watchRay = RaycastParams.new()
watchRay.FilterType = Enum.RaycastFilterType.Exclude
local function watch(model: Model, landAt: number)
	if not N.Watch then
		return
	end
	local camera = workspace.CurrentCamera
	local started = os.clock()
	local done = false
	local first = camera.CFrame -- where it eases from
	local character0 = player.Character
	local head0 = character0 and (character0:FindFirstChild("Head") or character0:FindFirstChild("HumanoidRootPart")) :: BasePart?
	local before = if head0 then CFrame.new(head0.Position):ToObjectSpace(first) else nil -- your view, from your head
	local typeBefore = camera.CameraType
	local function stop()
		if done then
			return
		end
		done = true
		RunService:UnbindFromRenderStep(WATCH)
		local character = player.Character
		local head = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if before and head then
			camera.CFrame = CFrame.new(head.Position) * before
		end
		if camera.CameraType == Enum.CameraType.Scriptable then
			camera.CameraType = if typeBefore == Enum.CameraType.Scriptable then Enum.CameraType.Custom else typeBefore
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local held: CFrame? = nil -- the camera's spot from the landing on
	local SHAKE = 2.2 -- studs at the boom, dying away over SHAKE_TIME
	local SHAKE_TIME = 1.4
	RunService:BindToRenderStep(WATCH, Enum.RenderPriority.Last.Value + 200, function()
		local now = workspace:GetServerTimeNow()
		local left = landAt - now
		if left <= 0 or not model.Parent then
			-- landed: hold still, look at the blast rising, shake
			held = held or camera.CFrame
			local since = math.max(0, -left)
			local rise = math.clamp(since / 1.6, 0, 1)
			local look = CENTER + Vector3.new(0, 15 + 85 * (1 - (1 - rise) ^ 2), 0)
			local fade = math.clamp(1 - since / SHAKE_TIME, 0, 1)
			local shake = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * SHAKE * fade * fade
			local spot = (held :: CFrame).Position + shake
			camera.CFrame = CFrame.lookAt(spot, look + shake * 0.5)
			return
		end
		local character = player.Character
		local head = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")) :: BasePart?
		if not head then
			return -- (respawning: the camera stays where it is)
		end
		local target = model:GetPivot().Position
		local from = first
		-- back: away from the blast's middle, across the ground (right under it: the way the camera faced, backwards)
		local away = head.Position - CENTER
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 4 then
			local look = from.LookVector
			away = Vector3.new(-look.X, 0, -look.Z)
		end
		away = if away.Magnitude > 0.01 then away.Unit else Vector3.zAxis
		local offset = away * WATCH_BACK + Vector3.new(0, WATCH_UP, 0)
		watchRay.FilterDescendantsInstances = { character :: Instance, model }
		local hit = workspace:Raycast(head.Position, offset, watchRay)
		if hit then
			offset = offset.Unit * math.max(1, (hit.Position - head.Position).Magnitude - 1)
		end
		local spot = CFrame.lookAt(head.Position + offset, target)
		local k = math.clamp((os.clock() - started) / 0.5, 0, 1)
		k = k * k * (3 - 2 * k)
		camera.CFrame = from:Lerp(spot, k)
	end)
	-- let go once everyone it hit has died (the server kills them KillAfter after the landing), a moment after
	task.delay(math.max(0, landAt - workspace:GetServerTimeNow()) + N.KillAfter + 0.7, stop)
end

local function drop(landAt: number)
	local art = ReplicatedStorage:FindFirstChild("NukeFx")
	local start = landAt - N.Fall
	if not art or not art:IsA("Model") or workspace:GetServerTimeNow() >= landAt then
		return
	end
	local model = art:Clone()
	model:ScaleTo(N.Scale)
	local box, size = model:GetBoundingBox()
	model.WorldPivot = box -- (turn and place it by its middle)
	local land = size.X / 2 -- the nose touches the ground
	local turn = math.random() * math.pi * 2
	local nose = CFrame.Angles(0, 0, -math.pi / 2) -- the nose (+X) points down
	local function place(t: number)
		local y = N.From + (land - N.From) * t * t -- falling faster and faster
		model:PivotTo(CFrame.new(CENTER + Vector3.new(0, y, 0)) * CFrame.Angles(0, turn + t * 2.5, 0) * nose)
	end
	place(0)
	-- (waits up in the sky, out of sight, through the warning)
	task.delay(math.max(0, start - workspace:GetServerTimeNow()), function()
		if not model.Parent then
			return
		end
		trail(model, size, N.Fall)
		watch(model, landAt)
	end)
	model.Parent = workspace
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = math.clamp((workspace:GetServerTimeNow() - start) / N.Fall, 0, 1)
		place(t)
		if t >= 1 then
			connection:Disconnect()
			model:Destroy()
			shockwave(CENTER + Vector3.new(0, 2, 0))
		end
	end)
end

-- the buyer's reward, a moment after the boom
local function showReward(hit: number)
	task.wait(0.8)
	local players = if hit == 1 then "PLAYER" else "PLAYERS"
	show(reward, rewardStroke, `💥 YOU NUKED {hit} {players}! 💥`, 3, 0.8)
	pop(reward, 2)
	show(rewardSub, rewardSubStroke, `+{hit} TROLLS`, 3, 0.8)
	pop(rewardSub, 1.6)
end

fxRemote.OnClientEvent:Connect(function(kind: string, _character: Instance?, name: any, landAt: any)
	if kind == "NukeReward" then
		task.spawn(showReward, if typeof(name) == "number" then name else 0)
		return
	end
	if kind ~= "Nuke" or typeof(landAt) ~= "number" then
		return
	end
	local who = if typeof(name) == "string" then name else "Someone"
	show(banner, bannerStroke, "💣 " .. string.upper(who) .. " NUKED THE SERVER!",
		math.max(1, landAt - workspace:GetServerTimeNow() + 1.6), 0.8)
	pop(banner, 1.3)
	chatLine(who)
	countdown(landAt - N.Fall - N.Warn)
	drop(landAt)
end)
