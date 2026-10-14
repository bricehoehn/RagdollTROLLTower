--!strict
-- The HUD's Settings window (client; StarterPlayerScripts/Hud.local.luau fills it; Brice, 2026-10-14: music, sound
-- effects, the throw's aim line). Each row: a name and a studded ON / OFF bar. The choices live on your own player
-- as attributes only your game sees (nil = on): SettingMusic (Music.local; its corner button flips the same one),
-- SettingSounds (Shared/Sounds' effects and every button click: StudUI and the RBLX_UI kit), SettingAim (Troll.local's
-- aim line). This visit only: not saved.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = script.Parent
local StudUI = require(Shared:WaitForChild("StudUI"))
local UiFx = require(ReplicatedStorage:WaitForChild("RBLX_UI"):WaitForChild("UiFx"))

local player = Players.LocalPlayer
local BOX = 1.85 -- (the window's content box: width per height)
local INK = Color3.fromRGB(40, 42, 54)
local GREEN = Color3.fromRGB(53, 199, 89)
local GRAY = Color3.fromRGB(150, 156, 168)

local ROWS = {
	{ key = "SettingMusic", text = "Music" },
	{ key = "SettingSounds", text = "Sound effects" },
	{ key = "SettingAim", text = "Throw aim line" },
}

local SettingsUI = {}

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

function SettingsUI.fill(content: Frame, _color: Color3)
	for i, row in ROWS do
		local y = 0.06 + (i - 1) * 0.31
		local label = Instance.new("TextLabel")
		label.Name = "Label_" .. row.key
		label.BackgroundTransparency = 1
		label.FontFace = StudUI.FONT
		label.TextScaled = true
		label.TextColor3 = INK
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = row.text
		label.Position = UDim2.fromScale(0.06, y + 0.04)
		label.Size = UDim2.fromScale(0.5, 0.14)
		label.ZIndex = 3
		label.Parent = content
		local button: TextButton? = nil
		local function draw()
			if button then
				button:Destroy()
			end
			local on = SettingsUI.on(row.key)
			local x, w, h = 0.6, 0.34, 0.2
			local b = StudUI.bar({
				Name = "Toggle_" .. row.key,
				Color = if on then GREEN else GRAY,
				Text = if on then "ON" else "OFF",
				Aspect = w * BOX / h,
				OnClick = function()
					player:SetAttribute(row.key, not SettingsUI.on(row.key))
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
