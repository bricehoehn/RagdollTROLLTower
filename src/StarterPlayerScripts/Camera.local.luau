--!strict
-- The camera (Brice, 2026-10-14): he tried lens looks from 50 mm down to 20 mm (Roblox's default view, 70 degrees top
-- to bottom, is about a 17 mm lens), then an 80 degree view with the camera 16.8 studs back ("nice"), then a 30 mm look
-- pulled back to frame him the same (35.2 studs: "too strong"), then "try 32 ... change the degrees to match": the
-- camera starts 32 studs from your head (Roblox's 12.5) and the view widens until you're the same size on screen as in
-- the 80 degree view (47.5 degrees, about a 27 mm lens). Zoom-out limit: the place's, times START / 12.5.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local START = 32 -- (studs from the camera to your head when you spawn)
local LIKE_FOV, LIKE_START = 80, 16.8 -- (the view he liked: you stay this size on screen)
local FOV = 2 * math.deg(math.atan(LIKE_START * math.tan(math.rad(LIKE_FOV / 2)) / START)) -- (degrees top to bottom: 47.5)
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
