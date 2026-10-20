--!strict
-- The HUD's Settings window (client; StarterPlayerScripts/Hud.local.luau fills it; Brice, 2026-10-14: music, sound
-- effects, the throw's aim line). Each row: a name and a studded ON / OFF bar (the music: a volume slider). The choices
-- live on your own player as attributes (nil = on): SettingSounds (Shared/Sounds' effects and every button click:
-- StudUI and the RBLX_UI kit), SettingAim (Troll.local's aim line), SettingBlur (the far blur, Lighting.DepthOfField,
-- on your screen only; Brice, 2026-10-20: "a button that disables and enables it in settings"). Saved between visits (Brice, 2026-10-14: "add
-- function to remember music options etc"): each change is sent to the server (remote SaveSettings), which writes it
-- in your save and sets the attributes back when you join (Server/Saves).
-- Music volume (Brice, 2026-10-14: "add the music slider", then "remove music button since there is a slider": no
-- Music ON / OFF row, no corner button; 0% = off): a studded slider, 0-100%; attribute SettingMusicVolume 0..1 (nil =
-- 0.5, the volume Brice set: GameConfig.Music.Volume; 100% is twice that; Music.local). Drag or tap along it (mouse /
-- touch).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = script.Parent
local StudUI = require(Shared:WaitForChild("StudUI"))
local UiFx = require(ReplicatedStorage:WaitForChild("RBLX_UI"):WaitForChild("UiFx"))

local player = Players.LocalPlayer
local BOX = 1.85 -- (the window's content box: width per height)
local INK = Color3.fromRGB(40, 42, 54)
local GREEN = Color3.fromRGB(53, 199, 89)
local GRAY = Color3.fromRGB(150, 156, 168)

local ROWS = {
	{ key = "SettingMusicVolume", text = "Music volume", slider = true },
	{ key = "SettingSounds", text = "Sound effects" },
	{ key = "SettingAim", text = "Throw aim line" },
	{ key = "SettingBlur", text = "Distance blur" },
}
local ROW_TOP = 0.073 -- (the rows' top: the four sit centred in the window, measured on a screenshot)
local ROW_PITCH = 0.235
local ROW_H = 0.17

local SettingsUI = {}

-- a change made in the window: sent to the server (once the slider rests: 0.6 s after the last move)
local saveRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SaveSettings") :: RemoteEvent
local saveToken = 0
local function remember()
	saveToken += 1
	local mine = saveToken
	task.delay(0.6, function()
		if mine == saveToken then
			local v = player:GetAttribute("SettingMusicVolume")
			saveRemote:FireServer(
				if typeof(v) == "number" then v else 0.5,
				player:GetAttribute("SettingSounds") ~= false,
				player:GetAttribute("SettingAim") ~= false,
				player:GetAttribute("SettingBlur") ~= false
			)
		end
	end)
end

function SettingsUI.on(key: string): boolean
	return player:GetAttribute(key) ~= false
end

-- the button clicks follow Sound effects
local function applySounds()
	local off = not SettingsUI.on("SettingSounds")
	StudUI.muted = off
	UiFx.setMuted(off)
end
player:GetAttributeChangedSignal("SettingSounds"):Connect(applySounds)
applySounds()

-- the far blur follows Distance blur (the place's Lighting.DepthOfField; turned off here on your screen only)
local function applyBlur()
	local blur = game:GetService("Lighting"):FindFirstChildOfClass("DepthOfFieldEffect")
	if blur then
		blur.Enabled = SettingsUI.on("SettingBlur")
	end
end
player:GetAttributeChangedSignal("SettingBlur"):Connect(applyBlur)
applyBlur()

function SettingsUI.musicVolume(): number
	local v = player:GetAttribute("SettingMusicVolume")
	return if typeof(v) == "number" then math.clamp(v, 0, 1) else 0.5
end

-- the music volume slider at (x, y, w, h) of `content`: a dark studded track, a green studded fill up to the knob,
-- a white knob
local function slider(content: Frame, x: number, y: number, w: number, h: number, label: TextLabel)
	local track = Instance.new("TextButton")
	track.Name = "Slider_SettingMusicVolume"
	track.Text = ""
	track.AutoButtonColor = false
	track.BackgroundColor3 = Color3.fromRGB(70, 74, 90)
	track.Position = UDim2.fromScale(x, y + h * 0.3)
	track.Size = UDim2.fromScale(w, h * 0.4)
	track.ZIndex = 4
	StudUI.round(track, 0.5)
	track.Parent = content
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = GREEN
	fill.ZIndex = 5
	StudUI.round(fill, 0.5)
	fill.Parent = track
	for _, part in { track, fill } do
		local dots = Instance.new("ImageLabel")
		dots.Name = "Studs"
		dots.BackgroundTransparency = 1
		dots.Image = StudUI.STUDS
		dots.ImageTransparency = 0.55
		dots.ScaleType = Enum.ScaleType.Tile
		dots.TileSize = UDim2.fromOffset(16, 16)
		dots.Size = UDim2.fromScale(1, 1)
		dots.ZIndex = part.ZIndex
		StudUI.round(dots, 0.5)
		dots.Parent = part
	end
	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Size = UDim2.fromScale(0.13, 2.1)
	knob.ZIndex = 6
	StudUI.round(knob, 0.3)
	local stroke = Instance.new("UIStroke")
	stroke.Color = StudUI.DARK
	stroke.Thickness = 3
	stroke.Parent = knob
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 0.8
	ratio.Parent = knob
	knob.Parent = track
	local function show()
		local v = SettingsUI.musicVolume()
		fill.Size = UDim2.fromScale(math.max(v, 0.04), 1)
		knob.Position = UDim2.fromScale(v, 0.5)
		label.Text = "Music volume  " .. math.round(v * 100) .. "%"
	end
	local dragging = false
	local function setFrom(screenX: number)
		local v = (screenX - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
		player:SetAttribute("SettingMusicVolume", math.clamp(math.round(v * 20) / 20, 0, 1)) -- (steps of 5%)
		remember()
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	player:GetAttributeChangedSignal("SettingMusicVolume"):Connect(show)
	show()
end

function SettingsUI.fill(content: Frame, _color: Color3)
	for i, row in ROWS do
		local y = ROW_TOP + (i - 1) * ROW_PITCH
		local label = Instance.new("TextLabel")
		label.Name = "Label_" .. row.key
		label.BackgroundTransparency = 1
		label.FontFace = StudUI.FONT
		label.TextScaled = true
		label.TextColor3 = INK
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = row.text
		label.Position = UDim2.fromScale(0.06, y + ROW_H * 0.2)
		label.Size = UDim2.fromScale(0.5, ROW_H * 0.6)
		label.ZIndex = 3
		label.Parent = content
		if row.slider then
			slider(content, 0.6, y, 0.34, ROW_H, label)
			continue
		end
		local button: TextButton? = nil
		local function draw()
			if button then
				button:Destroy()
			end
			local on = SettingsUI.on(row.key)
			local x, w, h = 0.6, 0.34, ROW_H
			local b = StudUI.bar({
				Name = "Toggle_" .. row.key,
				Color = if on then GREEN else GRAY,
				Text = if on then "ON" else "OFF",
				Aspect = w * BOX / h,
				OnClick = function()
					player:SetAttribute(row.key, not SettingsUI.on(row.key))
					remember()
				end,
			})
			b.Position = UDim2.fromScale(x, y)
			b.Size = UDim2.fromScale(w, h)
			b.ZIndex = 4
			b.Parent = content
			button = b
		end
		player:GetAttributeChangedSignal(row.key):Connect(draw)
		draw()
	end
end

return SettingsUI
