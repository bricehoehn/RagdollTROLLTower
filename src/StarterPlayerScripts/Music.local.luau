-- Background music (GameConfig.Music; Brice, 2026-10-14: "very slight, turn offable, fun energetic, won't get old"):
-- his three picks in turn, round and round, quiet (Music.Volume). LobbyOnly: full while you're in the lobby
-- (Music.LobbyMin / LobbyMax: Workspace.Base's box), faded out on the tower and the courses. A small studded button
-- bottom right turns it off and on for you (this visit only: not saved). PC: the screen's corner; phones: right above
-- Roblox's jump button. On / off is your player's attribute SettingMusic (false = off), the same one the Settings
-- window's Music row flips (Shared/SettingsUI).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local StudUI = require(Shared:WaitForChild("StudUI"))

local M = GameConfig.Music
local player = Players.LocalPlayer

-- the tracks ----------------------------------------------------------------------------------------------------------
local music = Instance.new("Sound")
music.Name = "Music"
music.Volume = 0
music.Parent = SoundService
local index = 0
local function nextTrack()
	index = index % #M.Tracks + 1
	music.SoundId = "rbxassetid://" .. M.Tracks[index]
	music.TimePosition = 0
	music:Play()
	local id = music.SoundId
	task.delay(15, function()
		if music.SoundId == id and not music.IsLoaded then
			nextTrack() -- (a track that won't load: skip it)
		end
	end)
end
music.Ended:Connect(nextTrack)
nextTrack()

local function isMuted(): boolean
	return player:GetAttribute("SettingMusic") == false
end
local function inLobby(): boolean
	if not M.LobbyOnly then
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return true -- (spawning: you spawn in the lobby)
	end
	local p = root.Position
	local lo, hi = M.LobbyMin, M.LobbyMax
	return p.X >= lo.X and p.X <= hi.X and p.Y >= lo.Y and p.Y <= hi.Y and p.Z >= lo.Z and p.Z <= hi.Z
end
RunService.Heartbeat:Connect(function(dt)
	local target = if isMuted() or not inLobby() then 0 else M.Volume
	local step = M.Volume / M.Fade * dt
	music.Volume = if music.Volume < target then math.min(target, music.Volume + step) else math.max(target, music.Volume - step)
end)

-- the button ----------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "Music"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")

local slash: Frame? = nil
local props = {
	Name = "MusicButton",
	Color = Color3.fromRGB(58, 160, 255),
	Center = "♪", -- (a music note in the HUD's white outlined text; emoji drew faint and gray here)
	Studs = 3,
	OnClick = function()
		player:SetAttribute("SettingMusic", isMuted())
	end,
}
local button = StudUI.button(props :: any)
local holder = button.Holder
holder.Parent = gui
local center = holder:FindFirstChild("Center", true) :: TextLabel?
if center then
	center.Size = UDim2.fromScale(0.86, 0.66) -- (one picture: as big as a short word)
	-- muted: a red slash across the note
	local line = Instance.new("Frame")
	line.Name = "Muted"
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Size = UDim2.fromScale(0.95, 0.13)
	line.Rotation = -45
	line.BackgroundColor3 = StudUI.RED
	line.BorderSizePixel = 0
	line.ZIndex = 4
	line.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = line
	local stroke = Instance.new("UIStroke")
	stroke.Color = StudUI.DARK
	stroke.Thickness = 2
	stroke.Parent = line
	line.Parent = center.Parent
	slash = line
end

player:GetAttributeChangedSignal("SettingMusic"):Connect(function()
	if slash then
		slash.Visible = isMuted()
	end
end)

local function layout()
	local view = (Workspace.CurrentCamera :: Camera).ViewportSize
	local touch = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		or (RunService:IsStudio() and Workspace:GetAttribute("DevTouchUI") == true)
	local s = math.clamp(view.Y / 1080, 0.6, 1.3)
	local size = math.floor(72 * s + 0.5)
	local height = math.floor(StudUI.buttonHeight(size, props :: any) + 0.5)
	local edge, bottom
	if touch then
		-- (Roblox's jump button: 70 px with its top 90 px up on a small screen, else 120 px with its top 210 px up)
		local small = math.min(view.X, view.Y) <= 500
		edge = 16
		bottom = view.Y - (if small then 90 else 210) - 10
	else
		edge = math.floor(20 * s + 0.5)
		bottom = view.Y - edge
	end
	holder.Position = UDim2.fromOffset(view.X - edge - size, bottom - height)
	holder.Size = UDim2.fromOffset(size, height)
end
local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	layout()
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()
