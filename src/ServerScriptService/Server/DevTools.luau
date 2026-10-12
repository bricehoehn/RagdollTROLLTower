-- Studio-only test switches (harmless if published: nothing runs outside Studio). Set an attribute on Workspace
-- during Play (Server); each switch clears itself:
--   DevDummies = n          spawn n R15 dummies around the lobby spawn (grab them with E, throw with Q)
--   DevDummyGrab = "Dummy1" that dummy grabs you (test being carried, the escape button, the timer)
--   DevDummyThrow = "Dummy1" that dummy throws whoever it carries
--   DevEscapes = n          sets your Escapes
--   DevPlayerGrab = "Dummy1" you grab that dummy (in your EquippedPose), wherever it is
--   DevPlayerLetGo = how     you let go ("Throw", "Drop", "Timeout")
--   DevGive = "Slap" / "All"  gives you that item (or every item) for this session
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Carry = require(script.Parent.Carry)
local Items = require(script.Parent.Items)
local ItemsConfig = require(game:GetService("ReplicatedStorage").Shared.Items)

local DevTools = {}

local PASTELS = {
	Color3.fromRGB(255, 170, 170),
	Color3.fromRGB(170, 230, 255),
	Color3.fromRGB(190, 255, 190),
	Color3.fromRGB(255, 230, 160),
	Color3.fromRGB(220, 190, 255),
}

local function spawnDummies(count: number)
	local folder = workspace:FindFirstChild("DevDummies") or Instance.new("Folder")
	folder.Name = "DevDummies"
	folder.Parent = workspace
	for i = 1, count do
		local desc = Instance.new("HumanoidDescription")
		local color = PASTELS[(i - 1) % #PASTELS + 1]
		desc.HeadColor = Color3.fromRGB(255, 220, 180)
		desc.TorsoColor = color
		desc.LeftArmColor = Color3.fromRGB(255, 220, 180)
		desc.RightArmColor = Color3.fromRGB(255, 220, 180)
		desc.LeftLegColor = color:Lerp(Color3.new(0, 0, 0), 0.3)
		desc.RightLegColor = color:Lerp(Color3.new(0, 0, 0), 0.3)
		local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		model.Name = "Dummy" .. (#folder:GetChildren() + 1)
		local angle = (i / count) * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * 12, 8, -10 + math.sin(angle) * 8)
		model:PivotTo(CFrame.lookAt(pos, Vector3.new(0, 8, 0)))
		model.Parent = folder
		Carry.addDummy(model)
	end
end

function DevTools.Start()
	if not RunService:IsStudio() then
		return
	end
	workspace:GetAttributeChangedSignal("DevDummies"):Connect(function()
		local n = workspace:GetAttribute("DevDummies")
		if typeof(n) == "number" and n > 0 then
			workspace:SetAttribute("DevDummies", nil)
			spawnDummies(math.min(n, 12))
		end
	end)
	workspace:GetAttributeChangedSignal("DevDummyGrab"):Connect(function()
		local name = workspace:GetAttribute("DevDummyGrab")
		if typeof(name) ~= "string" then
			return
		end
		workspace:SetAttribute("DevDummyGrab", nil)
		local folder = workspace:FindFirstChild("DevDummies")
		local dummy = folder and folder:FindFirstChild(name)
		local player = Players:GetPlayers()[1]
		local character = player and player.Character
		if dummy and character then
			character:SetAttribute("ProtectedUntil", nil)
			character:SetAttribute("ImmuneUntil", nil)
			dummy:PivotTo(character:GetPivot() * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0))
			workspace:SetAttribute("DevResult", tostring(Carry.grab(dummy, character)))
		end
	end)
	workspace:GetAttributeChangedSignal("DevDummyThrow"):Connect(function()
		local name = workspace:GetAttribute("DevDummyThrow")
		if typeof(name) ~= "string" then
			return
		end
		workspace:SetAttribute("DevDummyThrow", nil)
		local folder = workspace:FindFirstChild("DevDummies")
		local dummy = folder and folder:FindFirstChild(name)
		if dummy then
			Carry.letGo(dummy, "Throw")
		end
	end)
	workspace:GetAttributeChangedSignal("DevPlayerGrab"):Connect(function()
		local name = workspace:GetAttribute("DevPlayerGrab")
		if typeof(name) ~= "string" then
			return
		end
		workspace:SetAttribute("DevPlayerGrab", nil)
		local folder = workspace:FindFirstChild("DevDummies")
		local dummy = folder and folder:FindFirstChild(name)
		local player = Players:GetPlayers()[1]
		local character = player and player.Character
		if dummy and character then
			dummy:SetAttribute("ImmuneUntil", nil)
			dummy:SetAttribute("ProtectedUntil", nil)
			dummy:PivotTo(character:GetPivot() * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.pi, 0))
			workspace:SetAttribute("DevResult", tostring(Carry.grab(character, dummy)))
		end
	end)
	workspace:GetAttributeChangedSignal("DevPlayerLetGo"):Connect(function()
		local how = workspace:GetAttribute("DevPlayerLetGo")
		if typeof(how) ~= "string" then
			return
		end
		workspace:SetAttribute("DevPlayerLetGo", nil)
		local player = Players:GetPlayers()[1]
		if player and player.Character then
			Carry.letGo(player.Character, how)
		end
	end)
	workspace:GetAttributeChangedSignal("DevGive"):Connect(function()
		local name = workspace:GetAttribute("DevGive")
		if typeof(name) ~= "string" then
			return
		end
		workspace:SetAttribute("DevGive", nil)
		for _, player in Players:GetPlayers() do
			if name == "All" then
				for _, item in ItemsConfig.Order do
					Items.give(player, item, "Studio")
				end
			else
				Items.give(player, name, "Studio")
			end
		end
	end)
	workspace:GetAttributeChangedSignal("DevEscapes"):Connect(function()
		local n = workspace:GetAttribute("DevEscapes")
		if typeof(n) == "number" then
			workspace:SetAttribute("DevEscapes", nil)
			for _, player in Players:GetPlayers() do
				player:SetAttribute("Escapes", n)
			end
		end
	end)
end

return DevTools
