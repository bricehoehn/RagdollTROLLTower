-- KILL EVERYONE on your screen (Server/Nuke.server.luau sends Fx "Nuke" with the buyer and the landing time): a banner
-- "💣 NAME NUKED EVERYONE!", the giant nuke (ReplicatedStorage.NukeFx, GameConfig.Nuke.Scale times bigger) falling
-- nose first from the sky onto the tower's middle on server time, then an explosion and a shockwave where it lands
-- (the flash and camera shake are Troll.local's "Boom"). More dramatic (Brice, 2026-10-14: "make the effects of the
-- boom more dramatic"): a bigger fireball that cools from orange to red, two shockwave rings across the whole lobby,
-- a mushroom cloud rising over the tower (a smoke stem and cap from plain parts) that drifts up and fades over ~6 s,
-- and the screen washed orange and blurred for a moment (a ColorCorrection and a Blur in Lighting).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

local N = GameConfig.Nuke
local CENTER = Vector3.new(0, 0, 0) -- (the server's blast centre too)
local player = Players.LocalPlayer

-- the banner: top middle, clear of Roblox's chat box (left) and player list (right) on PC
local gui = Instance.new("ScreenGui")
gui.Name = "NukeBanner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
local banner = Instance.new("TextLabel")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 70)
banner.Size = UDim2.new(0.4, 0, 0, 64)
banner.BackgroundTransparency = 1
banner.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
banner.TextScaled = true
banner.TextColor3 = Color3.fromRGB(255, 70, 60)
banner.TextTransparency = 1
banner.Parent = gui
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(25, 20, 20)
stroke.Thickness = 4
stroke.Transparency = 1
stroke.Parent = banner
gui.Parent = player:WaitForChild("PlayerGui")

local function showBanner(name: string)
	banner.Text = "💣 " .. string.upper(name) .. " NUKED EVERYONE!"
	banner.TextTransparency = 0
	stroke.Transparency = 0
	local fade = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, N.Fall + 1.6)
	TweenService:Create(banner, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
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
	for i = 0, 5 do -- dust rolling out along the ground
		local a = i / 6 * math.pi * 2 + 0.3
		puff(6, 30, Vector3.new(math.cos(a) * 55, 0, math.sin(a) * 55), 0.1)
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
	screenHit()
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
	model:PivotTo(CFrame.new(CENTER + Vector3.new(0, N.From, 0)) * CFrame.Angles(0, turn, 0) * nose)
	model.Parent = workspace
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = math.clamp((workspace:GetServerTimeNow() - start) / N.Fall, 0, 1)
		local y = N.From + (land - N.From) * t * t -- falling faster and faster
		model:PivotTo(CFrame.new(CENTER + Vector3.new(0, y, 0)) * CFrame.Angles(0, turn + t * 2.5, 0) * nose)
		if t >= 1 then
			connection:Disconnect()
			model:Destroy()
			shockwave(CENTER + Vector3.new(0, 2, 0))
		end
	end)
end

fxRemote.OnClientEvent:Connect(function(kind: string, _character: Instance?, name: string?, landAt: number?)
	if kind ~= "Nuke" or typeof(landAt) ~= "number" then
		return
	end
	showBanner(if typeof(name) == "string" then name else "Someone")
	drop(landAt)
end)
