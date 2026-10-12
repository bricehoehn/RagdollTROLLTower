-- Pedestal displays (client): every model tagged FloatSpin (made by Server/Shop.server.luau) slowly turns around its
-- middle and bobs up and down, on each client (smooth, no network). Shop notices show as a Roblox notification for
-- now (the real HUD is another chat's job).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local SPIN = math.rad(60) -- degrees a second
local BOB = 0.25 -- studs up and down
local BOB_SPEED = 1.6

local displays: { [Model]: { center: Vector3, offset: CFrame } } = {}

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local center = model:GetAttribute("FloatCenter")
	local pivot = model:GetAttribute("FloatPivot")
	if typeof(center) == "Vector3" and typeof(pivot) == "CFrame" then
		displays[model] = { center = center, offset = CFrame.new(center):ToObjectSpace(pivot) }
	end
end

CollectionService:GetInstanceAddedSignal("FloatSpin"):Connect(add)
CollectionService:GetInstanceRemovedSignal("FloatSpin"):Connect(function(model)
	displays[model :: Model] = nil
end)
for _, model in CollectionService:GetTagged("FloatSpin") do
	add(model)
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local bob = Vector3.new(0, math.sin(t * BOB_SPEED) * BOB, 0)
	for model, d in displays do
		if model.Parent then
			model:PivotTo(CFrame.new(d.center + bob) * CFrame.Angles(0, t * SPIN, 0) * d.offset)
		end
	end
end)

ReplicatedStorage:WaitForChild("ShopNotice").OnClientEvent:Connect(function(text: string)
	pcall(StarterGui.SetCore, StarterGui, "SendNotification", { Title = "Shop", Text = text, Duration = 3 })
end)
