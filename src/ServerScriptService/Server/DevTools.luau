-- Studio-only test tools (harmless if published: nothing runs outside Studio).
-- A test noob stands by the spawn whenever you Play in Studio: click it to grab it, hold and let go to throw it. It
-- gets back up 3.5 s after a throw or hit (StayLimp) and comes back by the spawn if it dies or falls out of the map.
-- Switches: set an attribute on Workspace during Play (Server); each one clears itself:
--   DevDummies = n          spawn n more R15 dummies around the spawn
--   DevDummyGrab = "Noob"   that dummy grabs you (test being carried, the escape button, the timer)
--   DevDummyThrow = "Noob"  that dummy throws whoever it carries
--   DevEscapes = n          sets your Escapes (bought escapes not used yet)
--   DevGroup = "in" / "out" sets your InGroup (test the group room's wall and balloons as a non-member)
--   DevPlayerGrab = "Noob"  you grab that dummy, wherever it is
--   DevPlayerLetGo = how    you let go ("Throw", "Drop", "Timeout")
--   DevSwatMe = "Noob"      that dummy swats you: the same knock a real fly swatter hit gives (Throw.fly, "SWAT!")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Carry = require(script.Parent.Carry)
local Throw = require(script.Parent.Throw)
local GameConfig = require(game:GetService("ReplicatedStorage").Shared.GameConfig)

local DevTools = {}

local NOOB_SPOT = CFrame.lookAt(Vector3.new(0, 3, 10), Vector3.new(0, 3, 0)) -- south of the spawn, facing it
local NOOB = { -- the classic noob colours
	Head = Color3.fromRGB(245, 205, 48),
	Arms = Color3.fromRGB(245, 205, 48),
	Torso = Color3.fromRGB(13, 105, 172),
	Legs = Color3.fromRGB(164, 189, 71),
}
local PASTELS = {
	Color3.fromRGB(255, 170, 170),
	Color3.fromRGB(170, 230, 255),
	Color3.fromRGB(190, 255, 190),
	Color3.fromRGB(255, 230, 160),
	Color3.fromRGB(220, 190, 255),
}

local function folder(): Folder
	local f = workspace:FindFirstChild("DevDummies")
	if not f then
		f = Instance.new("Folder")
		f.Name = "DevDummies"
		f.Parent = workspace
	end
	return f :: Folder
end

local function dummy(name: string, head: Color3, arms: Color3, torso: Color3, legs: Color3, at: CFrame): Model
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = head
	desc.LeftArmColor = arms
	desc.RightArmColor = arms
	desc.TorsoColor = torso
	desc.LeftLegColor = legs
	desc.RightLegColor = legs
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	model.Name = name
	model:SetAttribute("StayLimp", 3.5) -- (knocked over, it lies there a moment before getting up: Brice, 2026-10-15)
	model:PivotTo(at)
	model.Parent = folder()
	Carry.addDummy(model)
	return model
end

-- the test noob: one at a time, back by the spawn when it dies or falls out of the map
local function keepNoob()
	local noob: Model? = nil
	while true do
		local humanoid = noob and noob:FindFirstChildOfClass("Humanoid")
		local root = noob and noob:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 and root.Position.Y < -60 then
			humanoid.Health = 0 -- (fell out of the map: dies, so whoever knocked it off gets the Troll)
		end
		local gone = not noob or not noob.Parent or not humanoid or humanoid.Health <= 0 or not root or root.Position.Y < -60
		if gone then
			if noob then
				task.wait(2)
				noob:Destroy()
			end
			noob = dummy("Noob", NOOB.Head, NOOB.Arms, NOOB.Torso, NOOB.Legs, NOOB_SPOT)
		end
		task.wait(1)
	end
end

local function spawnDummies(count: number)
	for i = 1, count do
		local color = PASTELS[(i - 1) % #PASTELS + 1]
		local skin = Color3.fromRGB(255, 220, 180)
		local angle = (i / count) * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * 12, 4, math.sin(angle) * 12)
		local name = "Dummy" .. (#folder():GetChildren() + 1)
		dummy(name, skin, skin, color, color:Lerp(Color3.new(0, 0, 0), 0.3), CFrame.lookAt(pos, Vector3.new(0, 4, 0)))
	end
end

local function findDummy(name: string): Model?
	local f = workspace:FindFirstChild("DevDummies")
	local m = f and f:FindFirstChild(name)
	return if m and m:IsA("Model") then m else nil
end

-- one switch: read and clear a Workspace attribute of the given type, then run `fn` with it
local function switch(name: string, kind: string, fn: (any) -> ())
	workspace:GetAttributeChangedSignal(name):Connect(function()
		local value = workspace:GetAttribute(name)
		if typeof(value) ~= kind then
			return
		end
		workspace:SetAttribute(name, nil)
		fn(value)
	end)
end

function DevTools.Start()
	if not RunService:IsStudio() then
		return
	end
	task.spawn(keepNoob)
	switch("DevDummies", "number", function(n)
		if n > 0 then
			spawnDummies(math.min(n, 12))
		end
	end)
	switch("DevDummyGrab", "string", function(name)
		local d = findDummy(name)
		local player = Players:GetPlayers()[1]
		local character = player and player.Character
		if d and character then
			Carry.unprotect(character)
			Carry.forgetApart(character)
			d:PivotTo(character:GetPivot() * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0))
			workspace:SetAttribute("DevResult", tostring(Carry.grab(d, character)))
		end
	end)
	switch("DevDummyThrow", "string", function(name)
		local d = findDummy(name)
		if d then
			Carry.throw(d, 1)
		end
	end)
	switch("DevPlayerGrab", "string", function(name)
		local d = findDummy(name)
		local player = Players:GetPlayers()[1]
		local character = player and player.Character
		if d and character then
			Carry.unprotect(d)
			Carry.forgetApart(d)
			d:PivotTo(character:GetPivot() * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0))
			workspace:SetAttribute("DevResult", tostring(Carry.grab(character, d)))
		end
	end)
	switch("DevPlayerLetGo", "string", function(how)
		local player = Players:GetPlayers()[1]
		if player and player.Character then
			if how == "Throw" then
				Carry.throw(player.Character, 1) -- the farthest throw, with the swing
			else
				Carry.letGo(player.Character, how)
			end
		end
	end)
	switch("DevSwatMe", "string", function(name)
		local d = findDummy(name)
		local player = Players:GetPlayers()[1]
		local character = player and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if d and root then
			-- (Items.server swatHit's knock: away from the swinger and to its left, a few studs, limp)
			local S = GameConfig.Swatter
			local from = d:GetPivot()
			local flat = Vector3.new(root.Position.X - from.Position.X, 0, root.Position.Z - from.Position.Z)
			local away = if flat.Magnitude > 0.1 then flat.Unit else from.LookVector
			local push = away - from.RightVector
			push = if push.Magnitude > 0.1 then push.Unit else away
			Throw.fly(character, push * S.Push + Vector3.new(0, S.Up, 0), d, { Fx = "Hit", Text = "SWAT!", Spin = 8, SpareBy = true })
		end
	end)
	switch("DevGroup", "string", function(state)
		for _, player in Players:GetPlayers() do
			player:SetAttribute("InGroup", state == "in")
		end
	end)
	switch("DevEscapes", "number", function(n)
		for _, player in Players:GetPlayers() do
			player:SetAttribute("Escapes", n)
		end
	end)
end

return DevTools
