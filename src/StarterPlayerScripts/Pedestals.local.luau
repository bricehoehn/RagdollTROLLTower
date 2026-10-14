-- Pedestal displays (client): every model tagged FloatSpin (made by Server/Shop.server.luau) slowly turns around its
-- middle and bobs up and down, on each client (smooth, no network). A held item you own (Shared/ShopItems Equip):
-- its pedestal's prompt says Take (into your hotbar) and its price says OWNED, on your screen only. Shop notices show
-- as a studded pop-up at the top (Shared/StudUI.toast).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShopItems = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopItems"))
local StudUI = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudUI"))
local player = Players.LocalPlayer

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
	-- (a studded pop-up at the top like every message: green when you got something)
	local got = string.find(text, "^Bought ") ~= nil or string.find(text, "^Got ") ~= nil
	StudUI.toast(text, { Color = if got then StudUI.TOAST_GREEN else nil, Duration = 3 })
end)

-- Buy -> Take once you own it: a press puts it in your hotbar (Server/Shop; the prompt's part: tag ShopPrompt,
-- attribute Item; made by Server/Shop.server.luau)
local function relabel(point: Instance)
	local key = point:GetAttribute("Item")
	local item = ShopItems[key]
	local prompt = point:FindFirstChildOfClass("ProximityPrompt")
	if not item or not item.Equip or item.Kind == "Free" or not prompt then
		return -- (free items always say Take / FREE)
	end
	local owned = player:GetAttribute("Owns" .. key) == true
	prompt.ActionText = if owned then "Take" else "Buy"
	local label = point:FindFirstChild("Label")
	local price = label and label:FindFirstChild("Price")
	local permanent = label and label:FindFirstChild("Permanent")
	if price and price:IsA("TextLabel") then
		price.Text = if owned then "OWNED" else "R$ " .. item.Price
		price.TextColor3 = if owned then Color3.fromRGB(110, 255, 120) else Color3.fromRGB(255, 225, 80)
		if permanent and permanent:IsA("TextLabel") then
			-- (owned: PERMANENT goes, OWNED moves up under the name)
			permanent.Visible = not owned
			price.Position = if owned then permanent.Position else permanent.Position + UDim2.fromScale(0, permanent.Size.Y.Scale)
		end
	end
end

local function relabelAll()
	for _, point in CollectionService:GetTagged("ShopPrompt") do
		relabel(point)
	end
end

CollectionService:GetInstanceAddedSignal("ShopPrompt"):Connect(function(point)
	task.defer(relabel, point) -- (its prompt and label are parented right after)
end)
for key, item in ShopItems do
	if item.Equip then
		player:GetAttributeChangedSignal("Owns" .. key):Connect(relabelAll)
	end
end
relabelAll()
