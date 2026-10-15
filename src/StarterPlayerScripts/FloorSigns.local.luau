-- The lobby's floor signs (built into the place by tools/studio/build_floor_signs.luau: the free Poor Man's Carpet and
-- coils, each with a red arrow to the way there). Each item picture is a ViewportFrame, which draws nothing in a
-- SurfaceGui left on its part (measured 2026-10-14: the arrow showed, the item didn't) and has no camera (cameras don't
-- replicate). So on your own screen each sign's SurfaceGui is copied into your PlayerGui, adorned to its part (there
-- the item draws), the part's own one is switched off, and each picture gets its camera from its attributes
-- CameraCFrame / CameraFOV.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function camera(view: Instance)
	if not view:IsA("ViewportFrame") or view.CurrentCamera then
		return
	end
	local cf = view:GetAttribute("CameraCFrame")
	if typeof(cf) ~= "CFrame" then
		return
	end
	local cam = Instance.new("Camera")
	cam.CFrame = cf
	cam.FieldOfView = view:GetAttribute("CameraFOV") or 30
	cam.Parent = view
	view.CurrentCamera = cam
end

local shown: { [BasePart]: SurfaceGui } = {}

local function show(part: Instance)
	if not part:IsA("BasePart") or shown[part] then
		return
	end
	local gui = part:FindFirstChildOfClass("SurfaceGui") or part:WaitForChild("Sign", 10)
	if not gui or not gui:IsA("SurfaceGui") then
		return
	end
	local copy = gui:Clone()
	copy.Name = "FloorSign_" .. part.Name
	copy.Adornee = part
	copy.ResetOnSpawn = false
	copy.Enabled = true
	for _, d in copy:GetDescendants() do
		camera(d)
	end
	copy.Parent = playerGui
	gui.Enabled = false
	shown[part] = copy
	part.AncestryChanged:Connect(function(_, parent)
		if parent == nil and shown[part] then
			shown[part]:Destroy()
			shown[part] = nil
		end
	end)
end

local base = Workspace:WaitForChild("Base")
local function watch(signs: Instance)
	for _, part in signs:GetChildren() do
		task.spawn(show, part)
	end
	signs.ChildAdded:Connect(show) -- (streamed in later)
end
local signs = base:FindFirstChild("FloorSigns")
if signs then
	watch(signs)
end
base.ChildAdded:Connect(function(child)
	if child.Name == "FloorSigns" then
		watch(child)
	end
end)
