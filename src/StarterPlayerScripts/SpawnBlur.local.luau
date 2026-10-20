-- Spawning, on your own screen (Brice, 2026-10-20: "when u spawn there is a SECOND or so where the screen is super
-- blurry and fades into clearness about a second in, so it fades clear as ur falling"): every new body starts the
-- screen at GameConfig.Spawn.Blur, holds it BlurHold, then clears it over BlurFade while you drop in from the top
-- (Server/Carry dropIn). The blur sits in the camera, so only you see it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local S = GameConfig.Spawn
local player = Players.LocalPlayer

local function blurIn()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local old = camera:FindFirstChild("SpawnBlur")
	if old then
		old:Destroy()
	end
	local blur = Instance.new("BlurEffect")
	blur.Name = "SpawnBlur"
	blur.Size = S.Blur
	blur.Parent = camera
	task.delay(S.BlurHold, function()
		local fade = TweenService:Create(blur, TweenInfo.new(S.BlurFade, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = 0 })
		fade.Completed:Connect(function()
			blur:Destroy()
		end)
		fade:Play()
	end)
end

player.CharacterAdded:Connect(blurIn)
if player.Character then
	blurIn()
end
