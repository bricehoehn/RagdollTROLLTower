-- Photo spots for thumbnails (Play mode, run in the Client context via execute_luau or the command bar while
-- playing). Hides every screen GUI and holds the camera on one shot; run with SPOT = nil to give everything back.
-- Shots: marketing/STORE_TEXT.md.
local SPOT = "Tower" -- "Tower", "Shaft", "Lobby", "Top", or nil to restore

local SPOTS = {
	Tower = { Vector3.new(200, 140, 230), Vector3.new(0, 230, 0) }, -- outside, lava sea + clouds
	Shaft = { Vector3.new(8, 300, 22), Vector3.new(0, 120, -10) }, -- above the lobby, looking down the colored bands
	Lobby = { Vector3.new(0, 18, 38), Vector3.new(0, 10, -40) }, -- spawn, shop ring, playtime wall
	Top = { Vector3.new(0, 548, 26), Vector3.new(0, 538, -12) }, -- the sky room and its prize
}

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local camera = workspace.CurrentCamera
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

pcall(RunService.UnbindFromRenderStep, RunService, "PhotoSpot")
for _, gui in playerGui:GetChildren() do
	if gui:IsA("ScreenGui") then
		gui.Enabled = SPOT == nil
	end
end
if SPOT and SPOTS[SPOT] then
	local from, to = SPOTS[SPOT][1], SPOTS[SPOT][2]
	RunService:BindToRenderStep("PhotoSpot", Enum.RenderPriority.Last.Value + 100, function()
		camera.CFrame = CFrame.lookAt(from, to)
	end)
	return "photo spot " .. SPOT
end
camera.CameraType = Enum.CameraType.Custom
return "camera and GUI restored"
