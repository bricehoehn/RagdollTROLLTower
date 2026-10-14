-- The coil course's troll pieces on each client (Server/TrollButtons.server.luau owns what they do): every sweeper's
-- bar (Model tagged Sweeper: its Bar turns around its Hub by the model's Spin attribute "angle time rate", in step
-- with the server's hit checks: server time) and every conveyor belt (Model tagged Belt: its tiles named Belt carry
-- whoever stands on them at the model's signed Speed along its Arrows part's front, like the swings: velocity set
-- before physics). Smooth, no network per frame.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

type Sweeper = { hub: BasePart, bar: BasePart, height: number, angle: number, time: number, rate: number }
local sweepers: { [Model]: Sweeper } = {}

local function readSpin(model: Model, sweeper: Sweeper)
	local spin = model:GetAttribute("Spin")
	if typeof(spin) == "string" then
		local a, t, r = string.match(spin, "^(%S+) (%S+) (%S+)$")
		sweeper.angle, sweeper.time, sweeper.rate = tonumber(a) or 0, tonumber(t) or 0, tonumber(r) or 0
	end
end

local function addSweeper(model: Instance)
	if not model:IsA("Model") or sweepers[model] then
		return
	end
	local hub, bar = model:WaitForChild("Hub", 10), model:WaitForChild("Bar", 10)
	if not hub or not bar or not hub:IsA("BasePart") or not bar:IsA("BasePart") then
		return
	end
	local sweeper: Sweeper = { hub = hub, bar = bar, height = bar.Position.Y, angle = 0, time = 0, rate = 0 }
	readSpin(model, sweeper)
	model:GetAttributeChangedSignal("Spin"):Connect(function()
		readSpin(model, sweeper)
	end)
	sweepers[model] = sweeper
end

CollectionService:GetInstanceAddedSignal("Sweeper"):Connect(addSweeper)
CollectionService:GetInstanceRemovedSignal("Sweeper"):Connect(function(model)
	sweepers[model :: Model] = nil
end)
for _, model in CollectionService:GetTagged("Sweeper") do
	task.spawn(addSweeper, model)
end

RunService.PreSimulation:Connect(function()
	local t = workspace:GetServerTimeNow()
	for model, s in sweepers do
		if not model.Parent then
			sweepers[model] = nil
			continue
		end
		local a = s.angle + s.rate * (t - s.time)
		local center = s.hub.Position
		s.bar.CFrame = CFrame.new(center.X, s.height, center.Z) * CFrame.Angles(0, a, 0)
	end
	for _, belt in CollectionService:GetTagged("Belt") do
		local arrows = belt:FindFirstChild("Arrows")
		local speed = belt:GetAttribute("Speed")
		if arrows and arrows:IsA("BasePart") and typeof(speed) == "number" then
			local v = arrows.CFrame.LookVector * speed
			for _, part in belt:GetChildren() do
				if part:IsA("BasePart") and part.Name == "Belt" then
					part.AssemblyLinearVelocity = v
				end
			end
		end
	end
end)
