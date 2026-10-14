-- Swings (client; Brice, 2026-10-13: "swinging parts like this ... make sure bars are suspending them"): every model
-- tagged Swing (built into the place by tools/studio/build_troll_course.luau) swings from its bar on each client:
-- smooth (no network) and in step on every screen (server time). Attributes: Pivot (a point on the bar's line),
-- Axis (the bar's direction), Phase (0..1 of a swing). Its parts named Rope turn about the bar; every other part
-- (the board) stays level, follows the ropes' ends and carries whoever stands on it (its velocity is set, like a
-- conveyor's). GameConfig.Swings: how far and how fast. The server's copy hangs still.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local S = GameConfig.Swings

type Swing = { pivot: Vector3, axis: Vector3, phase: number, rest: { [BasePart]: CFrame } }
local swings: { [Model]: Swing } = {}

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local pivot, axis = model:GetAttribute("Pivot"), model:GetAttribute("Axis")
	if typeof(pivot) ~= "Vector3" or typeof(axis) ~= "Vector3" or axis.Magnitude < 0.01 then
		return
	end
	local rest = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			rest[part] = part.CFrame -- (the server never moves it: this is where it hangs still)
		end
	end
	local phase = model:GetAttribute("Phase")
	swings[model] = { pivot = pivot, axis = axis.Unit, phase = if typeof(phase) == "number" then phase else 0, rest = rest }
end

CollectionService:GetInstanceAddedSignal("Swing"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Swing"):Connect(function(model)
	swings[model :: Model] = nil
end)
for _, model in CollectionService:GetTagged("Swing") do
	add(model)
end

-- before physics, so whoever stands on a board moves with it this step
RunService.PreSimulation:Connect(function()
	local speed = 2 * math.pi / S.Period
	local reach = math.rad(S.Angle)
	local t = workspace:GetServerTimeNow()
	for model, swing in swings do
		if not model.Parent then
			swings[model] = nil
			continue
		end
		local a = speed * t + 2 * math.pi * swing.phase
		local spin = swing.axis * (reach * speed * math.cos(a)) -- rad/s about the bar
		local turn = CFrame.new(swing.pivot) * CFrame.fromAxisAngle(swing.axis, reach * math.sin(a)) * CFrame.new(-swing.pivot)
		for part, rest in swing.rest do
			if part.Name == "Rope" then
				part.CFrame = turn * rest
			else
				local at = turn * rest.Position
				part.CFrame = rest + (at - rest.Position)
				part.AssemblyLinearVelocity = spin:Cross(at - swing.pivot)
			end
		end
	end
end)
