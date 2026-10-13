-- The Magic Carpet (Shared/ShopItems MagicCarpet, a game pass: player attribute OwnsMagicCarpet, set by
-- Shop.server.luau): a hotbar Tool "Magic Carpet" (no handle) in every life of an owner. Equipped: the carpet
-- (ServerStorage.Art.MagicCarpet) is welded under you, facing the way you face (GameConfig.Carpet.Seat), and your
-- character gets the attribute Flying: your own game flies you (StarterPlayerScripts/Carpet.local.luau) and every
-- client sits you on it (Troll.local's overlay: legs straight out, arms at your sides). Unequip (the key again) to get
-- off: you fall (a big fall goes limp, like letting go of the balloons). Grabbed, grabbing or limp: you get off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local C = GameConfig.Carpet
local TOOL = "Magic Carpet"

local riding: { [Model]: Model } = {} -- character -> its carpet

local function getOff(character: Model)
	local carpet = riding[character]
	if not carpet then
		return
	end
	riding[character] = nil
	carpet:Destroy()
	if character.Parent then
		character:SetAttribute("Flying", nil)
	end
end

local function getOn(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local art = ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild("MagicCarpet")
	if not root or not art or riding[character] then
		return
	end
	local carpet = art:Clone() :: Model
	carpet.Name = "RiddenCarpet"
	-- the art's pivot is the middle of its top, the rider faces its +X: turn +X to the root's front (-Z)
	carpet:PivotTo(root.CFrame * CFrame.new(C.Seat) * CFrame.Angles(0, math.pi / 2, 0))
	for _, part in carpet:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			local weld = Instance.new("Weld")
			weld.Part0 = root
			weld.Part1 = part
			weld.C0 = root.CFrame:ToObjectSpace(part.CFrame)
			weld.Parent = part
		end
	end
	carpet.Parent = character
	riding[character] = carpet
	character:SetAttribute("Flying", true)
end

local function makeTool(): Tool
	local tool = Instance.new("Tool")
	tool.Name = TOOL
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.ToolTip = "Fly (press again to get off)"
	tool.Equipped:Connect(function()
		local character = tool.Parent
		if character and character:IsA("Model") then
			getOn(character)
		end
	end)
	tool.Unequipped:Connect(function()
		for character in riding do
			if not character:FindFirstChild(TOOL) then
				getOff(character) -- (the tool went back to the backpack)
			end
		end
	end)
	return tool
end

local function give(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	if not player:GetAttribute("OwnsMagicCarpet") or not backpack or not character then
		return
	end
	if backpack:FindFirstChild(TOOL) or character:FindFirstChild(TOOL) then
		return
	end
	makeTool().Parent = backpack
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("OwnsMagicCarpet"):Connect(function()
		give(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		player:WaitForChild("Backpack", 10)
		give(player)
	end)
	give(player)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end

RunService.Heartbeat:Connect(function()
	for character in riding do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not humanoid or humanoid.Health <= 0 or not character:FindFirstChild(TOOL) then
			getOff(character)
		elseif character:GetAttribute("Carried") or character:GetAttribute("Carrying") or character:GetAttribute("Ragdolled") then
			humanoid:UnequipTools() -- (grabbed, grabbing or limp: off the carpet; it stays in the hotbar)
			getOff(character)
		end
	end
end)
