-- KILL EVERYONE on your screen (Server/Nuke.server.luau sends Fx "Nuke" with the buyer and the landing time): a banner
-- "💣 NAME NUKED EVERYONE!", the giant nuke (ReplicatedStorage.NukeFx, GameConfig.Nuke.Scale times bigger) falling
-- nose first from the sky onto the tower's middle on server time, then an explosion and a shockwave where it lands
-- (the flash and camera shake are Troll.local's "Boom").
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

local function shockwave(at: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "NukeShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 190, 90)
	ring.Transparency = 0.2
	ring.Size = Vector3.new(1, 4, 4)
	ring.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(1, 150, 150),
		Transparency = 1,
	}):Play()
	local ball = Instance.new("Part")
	ball.Name = "NukeFireball"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.Material = Enum.Material.Neon
	ball.Color = Color3.fromRGB(255, 120, 40)
	ball.Size = Vector3.one * 6
	ball.Position = at
	ball.Parent = workspace
	TweenService:Create(ball, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * 60,
		Transparency = 1,
	}):Play()
	local explosion = Instance.new("Explosion") -- (its look and boom only: no push, no harm)
	explosion.BlastPressure = 0
	explosion.DestroyJointRadiusPercent = 0
	explosion.BlastRadius = 40
	explosion.Position = at
	explosion.Parent = workspace
	task.delay(1.3, function()
		ring:Destroy()
		ball:Destroy()
	end)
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
