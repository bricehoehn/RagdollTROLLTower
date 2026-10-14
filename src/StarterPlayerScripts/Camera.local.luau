--!strict
-- The camera (Brice, 2026-10-14): he tried lens looks from 50 mm down to 20 mm (Roblox's default view, 70 degrees top
-- to bottom, is about a 17 mm lens), then "what if we did 23 with a 80 degree view": the 23 mm try's distance (the
-- camera starts 16.8 studs from your head; Roblox's is 12.5) with a wider 80 degree view. Zoom-out limit: the place's,
-- times START / 12.5.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local FOV = 80 -- (degrees, top to bottom)
local START = 16.8 -- (studs from the camera to your head when you spawn)
local ROBLOX_START = 12.5

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = math.floor(player.CameraMaxZoomDistance * START / ROBLOX_START + 0.5)

local function distance(): number
	local camera = Workspace.CurrentCamera
	if not camera then
		return START
	end
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

-- Roblox's camera has no "start distance": clamping the zoom to START (closest and farthest) moves the camera there,
-- then the old limits come back and the camera stays where it was put
local function zoomTo(far: boolean)
	local closest, farthest = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
	player.CameraMinZoomDistance = START
	if far then
		player.CameraMaxZoomDistance = START -- (also pulls in a camera that starts farther out)
	end
	task.wait(0.1)
	player.CameraMinZoomDistance = closest
	player.CameraMaxZoomDistance = farthest
end

local first = true
local function onCharacter()
	task.wait(0.2) -- (the camera follows the new body first)
	if first then
		first = false
		zoomTo(true) -- (joining: exactly START)
	elseif distance() < START - 2 then
		zoomTo(false) -- (a new body with the camera back in close: out to START; a player zoomed out farther keeps it)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter)
end

local function lens()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = FOV
		camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
			if camera.FieldOfView ~= FOV then
				camera.FieldOfView = FOV -- (Roblox's camera scripts can set it back)
			end
		end)
	end
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(lens)
lens()
