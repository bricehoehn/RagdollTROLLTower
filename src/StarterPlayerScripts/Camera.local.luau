--!strict
-- The camera's lens (Brice, 2026-10-14: "make it 50mm or 55mm view", then after trying 50 mm: "way too strong try
-- 35mm", then 30 mm, then "try 23"): a 23 mm lens on a full-frame camera sees 55 degrees top to bottom (Roblox's
-- default 70 is about a 17 mm lens). To keep your character the same size on screen the camera starts PULL_BACK times
-- farther back than Roblox's 12.5 studs, and may zoom PULL_BACK times farther out than the place's limit. Change the
-- lens: LENS_MM.
-- Zoomed all the way in (first person) the view widens back to Roblox's 70 (a long lens there feels like binoculars).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LENS_MM = 23
local FOV = math.deg(2 * math.atan(12 / LENS_MM)) -- (a 24 mm tall frame behind the lens: 23 mm = 55.1 degrees)
local FIRST_PERSON_FOV = 70
local PULL_BACK = math.tan(math.rad(70 / 2)) / math.tan(math.rad(FOV / 2)) -- (1.34: same size on screen)
local START = 12.5 * PULL_BACK -- (studs from the camera to your head when you spawn: 16.8)

local player = Players.LocalPlayer
player.CameraMaxZoomDistance = math.floor(player.CameraMaxZoomDistance * PULL_BACK + 0.5)

local function distance(): number
	local camera = Workspace.CurrentCamera
	if not camera then
		return START
	end
	return (camera.CFrame.Position - camera.Focus.Position).Magnitude
end

-- Roblox's camera has no "start distance": pushing the closest zoom out moves the camera out with it, then the old
-- closest zoom comes back (the camera stays where it was pushed)
local function pullBack()
	local closest = player.CameraMinZoomDistance
	player.CameraMinZoomDistance = START
	task.wait(0.1)
	player.CameraMinZoomDistance = closest
end

local function onCharacter()
	task.wait(0.2) -- (the camera follows the new body first)
	if distance() < START - 4 then
		pullBack() -- (a new body: Roblox put the camera back at 12.5; a player zoomed out farther keeps their zoom)
	end
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter)
end

-- First person = Roblox hides your head (LocalTransparencyModifier 1); measured from the head, not the camera's
-- distance, which shrinks whenever a wall pushes the camera in (the view would breathe in and out along walls)
local fov = FOV
RunService.RenderStepped:Connect(function(dt)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local target = if head and head:IsA("BasePart") and head.LocalTransparencyModifier > 0.95 then FIRST_PERSON_FOV else FOV
	fov += (target - fov) * math.min(1, dt * 12)
	if math.abs(camera.FieldOfView - fov) > 0.01 then
		camera.FieldOfView = fov
	end
end)
