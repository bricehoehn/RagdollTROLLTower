-- The Magic Carpet (Shared/ShopItems MagicCarpet, a game pass: player attribute OwnsMagicCarpet, set by
-- Shop.server.luau): a hotbar Tool "Magic Carpet" (no handle) in an owner's hotbar every life (the shop fires
-- ServerStorage.ItemTake with stow on each spawn); kept until they die. Free from the top room's pedestal too
-- (ShopItems MagicCarpetTop: OwnsMagicCarpetTop). Equipped: the carpet
-- (ServerStorage.Art.MagicCarpet) is welded under you, facing the way you face (GameConfig.Carpet.Seat), and your
-- character gets the attribute Flying: your own game flies you (StarterPlayerScripts/Carpet.local.luau) and every
-- client sits you on it (Troll.local's overlay: legs straight out, arms at your sides). Unequip (the key again) to get
-- off: you fall (a big fall goes limp, like letting go of the balloons). No grabbing while flying (the Tool has no
-- CanGrab: Troll.local and Carry refuse), but someone you already hold stays in your arms when you get on, and you can
-- throw them from the carpet (Brice, 2026-10-13). Grabbed or limp: you get off. A little smoke trail puffs out behind it
-- (ParticleEmitter CarpetSmoke on its back edge; the carpet is tagged RiddenCarpet and every client sets the puffs
-- to its speed: Carpet.local).
-- The Poor Man's Carpet (ShopItems PoorCarpet, free in the box at the troll course's end; Brice, 2026-10-13) is the
-- same thing as its own Tool and model (ServerStorage.Art.PoorCarpet: brown, worn, patched, dusty smoke), flying at
-- Carpet.PoorScale (character attribute FlyScale, read by Carpet.local).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local C = GameConfig.Carpet

-- the carpets: Tool name, model (ServerStorage.Art), speed share, smoke color
type Kind = { Tool: string, Art: string, Scale: number, Smoke: Color3 }
local MAGIC: Kind = { Tool = "Magic Carpet", Art = "MagicCarpet", Scale = 1, Smoke = Color3.fromRGB(235, 232, 245) }
local POOR: Kind = { Tool = "Poor Man's Carpet", Art = "PoorCarpet", Scale = C.PoorScale, Smoke = Color3.fromRGB(150, 128, 104) }
local KINDS: { [string]: Kind } = { MagicCarpet = MAGIC, MagicCarpetTop = MAGIC, PoorCarpet = POOR }

local riding: { [Model]: { carpet: Model, tool: string } } = {} -- character -> its carpet and the Tool's name

local function getOff(character: Model)
	local ride = riding[character]
	if not ride then
		return
	end
	riding[character] = nil
	ride.carpet:Destroy()
	if character.Parent then
		character:SetAttribute("Flying", nil)
		character:SetAttribute("FlyScale", nil)
	end
end

local function getOn(character: Model, kind: Kind)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local art = ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild(kind.Art)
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
	-- the smoke trail: soft grey puffs left behind from the back edge, growing and fading
	local main = carpet:FindFirstChild("Carpet_Body") or carpet:FindFirstChildWhichIsA("BasePart")
	if main and main:IsA("BasePart") then
		local back = Instance.new("Attachment")
		back.Name = "CarpetSmokeAt"
		back.Parent = main
		back.WorldCFrame = carpet:GetPivot() * CFrame.new(-2.4, -0.3, 0)
		local smoke = Instance.new("ParticleEmitter")
		smoke.Name = "CarpetSmoke"
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(kind.Smoke)
		smoke.LightEmission = 0.2
		smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 2.8) })
		smoke.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.6, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		smoke.Lifetime = NumberRange.new(0.8, 1.3)
		smoke.Speed = NumberRange.new(0.5, 1.5)
		smoke.SpreadAngle = Vector2.new(25, 70)
		smoke.Acceleration = Vector3.new(0, 1.5, 0)
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.RotSpeed = NumberRange.new(-40, 40)
		smoke.Rate = 0 -- (each client sets it to the carpet's speed)
		smoke.Parent = back
	end
	carpet:AddTag("RiddenCarpet")
	carpet.Parent = character
	riding[character] = { carpet = carpet, tool = kind.Tool }
	character:SetAttribute("FlyScale", if kind.Scale ~= 1 then kind.Scale else nil)
	character:SetAttribute("Flying", true)
end

local function makeTool(kind: Kind): Tool
	local tool = Instance.new("Tool")
	tool.Name = kind.Tool
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.ToolTip = "Fly (press again to get off)"
	tool.Equipped:Connect(function()
		local character = tool.Parent
		if character and character:IsA("Model") then
			getOn(character, kind)
		end
	end)
	tool.Unequipped:Connect(function()
		for character, ride in riding do
			if not character:FindFirstChild(ride.tool) then
				getOff(character) -- (the tool went back to the backpack)
			end
		end
	end)
	return tool
end

-- taken from a pedestal (`key`: the lobby's pass or the top's free one): into the hand; stow = into the hotbar only
-- (the pass's, on spawn: Server/Shop)
local function give(player: Player, key: string, stow: boolean?)
	local kind = KINDS[key]
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not kind or not player:GetAttribute("Owns" .. key) or not backpack or not humanoid then
		return
	end
	if backpack:FindFirstChild(kind.Tool) or (character :: Model):FindFirstChild(kind.Tool) then
		return
	end
	local tool = makeTool(kind)
	tool.Parent = backpack
	if not stow then
		humanoid:EquipTool(tool)
	end
end

task.spawn(function()
	local take = ServerStorage:WaitForChild("ItemTake") :: BindableEvent
	take.Event:Connect(function(player: Player, key: string, _free: boolean?, stow: boolean?)
		if KINDS[key] then
			give(player, key, stow == true)
		end
	end)
end)

RunService.Heartbeat:Connect(function()
	for character, ride in riding do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not humanoid or humanoid.Health <= 0 or not character:FindFirstChild(ride.tool) then
			getOff(character)
		elseif character:GetAttribute("Carried") or character:GetAttribute("Ragdolled") then
			humanoid:UnequipTools() -- (grabbed or limp: off the carpet; it stays in the hotbar)
			getOff(character)
		end
	end
end)
