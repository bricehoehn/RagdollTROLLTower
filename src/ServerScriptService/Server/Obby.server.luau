-- Obby pieces that react (server): glowing white strips (tag Kill) kill whoever touches them; white stairs (tag
-- Vanish) disappear completely a moment after someone steps on them (invisible, can't be stood on) and come back
-- a few seconds later. The pieces are built into the place (tools/studio/build_tower_obby.luau).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local VANISH_DELAY = 0.35 -- after the first touch
local FADE = 0.2
local GONE = 3 -- seconds fully gone

local function humanoidOf(hit: BasePart): Humanoid?
	local model = hit:FindFirstAncestorOfClass("Model")
	return model and model:FindFirstChildOfClass("Humanoid")
end

local function addKill(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	part.Touched:Connect(function(hit)
		local hum = humanoidOf(hit)
		if hum and hum.Health > 0 and Players:GetPlayerFromCharacter(hum.Parent) then
			hum.Health = 0
		end
	end)
end

local function addVanish(part: Instance)
	if not part:IsA("BasePart") then
		return
	end
	local busy = false
	local shown = part.Transparency
	part.Touched:Connect(function(hit)
		if busy then
			return
		end
		local hum = humanoidOf(hit)
		if not hum or not Players:GetPlayerFromCharacter(hum.Parent) then
			return
		end
		busy = true
		task.wait(VANISH_DELAY)
		TweenService:Create(part, TweenInfo.new(FADE), { Transparency = 1 }):Play()
		task.wait(FADE)
		part.CanCollide = false
		task.wait(GONE)
		part.CanCollide = true
		TweenService:Create(part, TweenInfo.new(0.3), { Transparency = shown }):Play()
		task.wait(0.3)
		busy = false
	end)
end

for tag, fn in { Kill = addKill, Vanish = addVanish } do
	CollectionService:GetInstanceAddedSignal(tag):Connect(fn)
	for _, part in CollectionService:GetTagged(tag) do
		fn(part)
	end
end
