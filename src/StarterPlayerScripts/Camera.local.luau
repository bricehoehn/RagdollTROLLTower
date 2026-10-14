--!strict
-- The camera (Brice, 2026-10-14): he tried lens looks from 50 mm down to 20 mm (Roblox's default view, 70 degrees top
-- to bottom, is about a 17 mm lens), liked an 80 degree view with the camera 16.8 studs back ("nice"), tried 30 mm and
-- 27 mm looks pulled back to frame him the same, then "do 23mm": a 23 mm lens look (55.1 degrees) with the camera
-- pulled back until you're the same size on screen as in that 80 degree view (27 studs; Roblox's start is 12.5).
-- Change the look: LENS_MM (the distance follows). Zoom-out limit: the place's, times START / 12.5.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LENS_MM = 23
local FOV = math.deg(2 * math.atan(12 / LENS_MM)) -- (degrees top to bottom: a 24 mm tall frame behind the lens)
local LIKE_FOV, LIKE_START = 80, 16.8 -- (the view he liked: you stay this size on screen)
local START = LIKE_START * math.tan(math.rad(LIKE_FOV / 2)) / math.tan(math.rad(FOV / 2)) -- (studs from the camera to
-- your head when you spawn: 27)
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
			if math.abs(camera.FieldOfView - FOV) > 0.01 then -- (FieldOfView keeps fewer digits than FOV)
				camera.FieldOfView = FOV -- (Roblox's camera scripts can set it back)
			end
		end)
	end
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(lens)
lens()
