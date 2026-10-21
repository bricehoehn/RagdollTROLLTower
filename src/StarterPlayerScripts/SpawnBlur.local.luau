-- Dying and spawning, on your own screen.
-- Death fade (Brice, 2026-10-20: "when u die, ur screen fades black, then when u spawn, ur screen is black and fades
-- back into the view ... a seamless fade in and out"): when you die the screen goes black over GameConfig.Spawn.FadeOut,
-- timed to be fully black just before Roblox gives you a new body (Players.RespawnTime); the new body starts black and
-- fades back in over FadeIn.
-- Spawn blur (Brice, 2026-10-20: "a SECOND or so where the screen is super blurry and fades into clearness about a
-- second in, so it fades clear as ur falling"): every new body also starts the screen at Spawn.Blur, holds it
-- BlurHold, then clears it over BlurFade while you drop in from the top (Server/Carry dropIn). The blur sits in the
-- camera and the black in this player's own gui, so only you see them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local S = GameConfig.Spawn
local player = Players.LocalPlayer

-- the black cover: over everything (the HUD, pop-ups), never in the way of a click
local gui = Instance.new("ScreenGui")
gui.Name = "DeathFade"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 100
local cover = Instance.new("Frame")
cover.Name = "Black"
cover.BackgroundColor3 = Color3.new(0, 0, 0)
cover.BackgroundTransparency = 1
cover.BorderSizePixel = 0
cover.Size = UDim2.fromScale(1, 1)
cover.Active = false
cover.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local fading: Tween? = nil
local function fadeTo(transparency: number, seconds: number)
	if fading then
		fading:Cancel()
	end
	fading = TweenService:Create(cover, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
		{ BackgroundTransparency = transparency })
	;(fading :: Tween):Play()
end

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

local life = 0
local function spawned(character: Model)
	life += 1
	local mine = life
	-- black (it already is after a death), then back into view
	if fading then
		fading:Cancel()
	end
	cover.BackgroundTransparency = 0
	fadeTo(1, S.FadeIn)
	blurIn()
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			local wait = math.max(Players.RespawnTime - S.FadeOut - 0.1, 0)
			task.delay(wait, function()
				if life == mine then -- (not respawned meanwhile)
					fadeTo(0, S.FadeOut)
				end
			end)
		end)
	end
end

player.CharacterAdded:Connect(spawned)
if player.Character then
	spawned(player.Character)
end
