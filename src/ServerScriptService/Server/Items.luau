-- Who owns which item, their tools, and what using one does (server side). Items come from passes (forever),
-- prizes and playtime (this server only, "lost on leave"), admin or Studio tests; `Items.give` records the source.
-- Every owned item is a Tool in the Backpack after each spawn. Using one: the client fires UseItem(name, data);
-- the server checks the tool is held and the cooldown, then acts:
--   Hit (Slap, Fire Slap, Ban Hammer): the nearest character in front within Range flies (Throw.fly)
--   Grapple: data = the point clicked; the server checks range + line of sight, then sets GrappleTo / GrappleAt on
--            the character (every client draws the rope; the owner's client pulls itself there)
-- Holding a Coil changes WalkSpeed / JumpHeight; holding a Carpet sets the character's Flying attribute (the client
-- flies) and puts a carpet under you; Balloons set Floating (the client lightens you).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local ItemsConfig = require(ReplicatedStorage.Shared.Items)
local Remotes = require(script.Parent.Remotes)
local ItemTools = require(script.Parent.ItemTools)
local Throw = require(script.Parent.Throw)
local Carry = require(script.Parent.Carry)

local Items = {}

local owned: { [Player]: { [string]: string } } = {} -- item -> source
local lastUse: { [Player]: { [string]: number } } = {}

local changedEvent = Instance.new("BindableEvent")
Items.Changed = changedEvent.Event -- (player, itemName)

local BASE_SPEED = StarterPlayer.CharacterWalkSpeed
local BASE_JUMP = StarterPlayer.CharacterJumpHeight

local function now(): number
	return workspace:GetServerTimeNow()
end

function Items.has(player: Player, name: string): boolean
	local mine = owned[player]
	return mine ~= nil and mine[name] ~= nil
end

function Items.owned(player: Player): { [string]: string }
	return owned[player] or {}
end

-- set the tool's grip so its handle sits where it should on this character's right hand
local function fitGrip(tool: Tool, character: Model)
	local frame = tool:GetAttribute("HandFrame")
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local grip = hand and hand:FindFirstChild("RightGripAttachment")
	if typeof(frame) == "CFrame" and grip and grip:IsA("Attachment") then
		tool.Grip = frame:Inverse() * grip.CFrame
	end
end

local function hasTool(player: Player, name: string): boolean
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	return (backpack ~= nil and backpack:FindFirstChild(name) ~= nil) or (character ~= nil and character:FindFirstChild(name) ~= nil)
end

local function giveTool(player: Player, name: string)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not backpack or hasTool(player, name) then
		return
	end
	local tool = ItemTools.make(name)
	if tool then
		fitGrip(tool, character)
		tool.Parent = backpack
	end
end

-- give `player` an item ("Pass", "Prize", "Playtime", "Group", "Admin", "Studio"); passes outrank the rest
function Items.give(player: Player, name: string, source: string)
	if not ItemsConfig.List[name] then
		return
	end
	local mine = owned[player]
	if not mine then
		mine = {}
		owned[player] = mine
	end
	if mine[name] == "Pass" then
		return
	end
	local new = mine[name] == nil
	mine[name] = source
	player:SetAttribute("Owns" .. name:gsub(" ", ""), true)
	if new then
		changedEvent:Fire(player, name)
	end
	-- hotbar order: re-give every tool that should come after this one, so the new one slots in place
	giveTool(player, name)
end

-- put every owned tool in the backpack, in hotbar order (after a spawn)
local function stock(player: Player)
	local mine = owned[player]
	if not mine then
		return
	end
	for _, name in ItemsConfig.Order do
		if mine[name] then
			giveTool(player, name)
		end
	end
end

-- equip effects -------------------------------------------------------------------------------------------------
local function rootOf(character: Model): BasePart?
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onEquipped(character: Model, tool: Tool)
	local def = ItemsConfig.List[tool.Name]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not def or not humanoid then
		return
	end
	if def.Kind == "Coil" then
		humanoid.WalkSpeed = def.WalkSpeed or BASE_SPEED
		humanoid.JumpHeight = def.JumpHeight or BASE_JUMP
	elseif def.Kind == "Carpet" then
		local root = rootOf(character)
		if root then
			local carpet = ItemTools.carpet(tool.Name)
			carpet:PivotTo(root.CFrame * CFrame.new(0, -1.1, -0.6)) -- under you, sitting cross-legged (client pose)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = carpet.PrimaryPart
			weld.Parent = carpet
			carpet.Parent = character
		end
		character:SetAttribute("Flying", tool.Name)
	elseif def.Kind == "Float" then
		character:SetAttribute("Floating", true)
	end
end

local function onUnequipped(character: Model, tool: Tool)
	local def = ItemsConfig.List[tool.Name]
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not def or not humanoid then
		return
	end
	if def.Kind == "Coil" then
		humanoid.WalkSpeed = BASE_SPEED
		humanoid.JumpHeight = BASE_JUMP
	elseif def.Kind == "Carpet" then
		local carpet = character:FindFirstChild("FlyingCarpet")
		if carpet then
			carpet:Destroy()
		end
		character:SetAttribute("Flying", nil)
	elseif def.Kind == "Float" then
		character:SetAttribute("Floating", nil)
	end
end

local function watchCharacter(player: Player, character: Model)
	character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			onEquipped(character, child)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then
			onUnequipped(character, child)
		end
	end)
	task.defer(stock, player)
end

-- using items -----------------------------------------------------------------------------------------------------
local function cooledDown(player: Player, name: string, cooldown: number): boolean
	local uses = lastUse[player]
	if not uses then
		uses = {}
		lastUse[player] = uses
	end
	local t = os.clock()
	if t - (uses[name] or -math.huge) < cooldown then
		return false
	end
	uses[name] = t
	return true
end

-- the best target in front of `character` within `range`
local function victimFor(character: Model, range: number): Model?
	local root = rootOf(character)
	if not root then
		return nil
	end
	local look = root.CFrame.LookVector
	local best, bestScore = nil, math.huge
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other == character or not other:IsA("Model") or other:GetAttribute("Carried") then
			continue
		end
		if (other:GetAttribute("ProtectedUntil") or 0) > now() then
			continue
		end
		local humanoid = other:FindFirstChildOfClass("Humanoid")
		local otherRoot = rootOf(other)
		if not humanoid or humanoid.Health <= 0 or not otherRoot then
			continue
		end
		local offset = otherRoot.Position - root.Position
		local distance = offset.Magnitude
		if distance > range then
			continue
		end
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local facing = if flat.Magnitude > 0.1 then look:Dot(flat.Unit) else 1
		if facing < 0.15 then
			continue
		end
		local score = distance * (2 - facing)
		if score < bestScore then
			best, bestScore = other, score
		end
	end
	return best
end

local function hit(player: Player, character: Model, name: string, def)
	character:SetAttribute("SwingAt", now())
	character:SetAttribute("SwingKind", if def.Big then "Hammer" else "Slap")
	local victim = victimFor(character, def.Range)
	if not victim then
		return
	end
	local root = rootOf(character) :: BasePart
	local victimRoot = rootOf(victim) :: BasePart
	local away = victimRoot.Position - root.Position
	away = Vector3.new(away.X, 0, away.Z)
	away = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
	if Carry.isCarried(victim) then
		return
	end
	Throw.fly(victim, away * def.Power + Vector3.new(0, def.Up, 0), character, {
		Fx = if def.Big then "Hammer" else "Hit",
		Text = def.Pop,
		Fire = def.Fire,
		Spin = if def.Big then 16 else 10,
	})
end

local function grapple(player: Player, character: Model, def, point: any)
	if typeof(point) ~= "Vector3" or point.Magnitude ~= point.Magnitude then
		return
	end
	local root = rootOf(character)
	if not root or (point - root.Position).Magnitude > def.Range + 8 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local dir = point - root.Position
	local result = workspace:Raycast(root.Position, dir.Unit * (dir.Magnitude + 2), params)
	if not result or (result.Position - point).Magnitude > 4 then
		return
	end
	character:SetAttribute("GrappleTo", result.Position)
	character:SetAttribute("GrappleAt", now())
end

function Items.Start()
	-- the obby prizes (this server only): the top's carpet, the lava run's carpet
	local PRIZES = { ReachedTop = "Rainbow Carpet", ReachedRunEnd = "Golden Carpet" }
	local function onPlayer(player: Player)
		owned[player] = owned[player] or {}
		for attribute, item in PRIZES do
			player:GetAttributeChangedSignal(attribute):Connect(function()
				if player:GetAttribute(attribute) and not Items.has(player, item) then
					Items.give(player, item, "Prize")
					Remotes.notify(player, "You won the " .. item .. "! Hold it to fly.")
				end
			end)
		end
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, character)
		end)
		if player.Character then
			watchCharacter(player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		lastUse[player] = nil
	end)

	-- ragdolled or grabbed: let go of whatever you hold
	Ragdoll.Changed:Connect(function(character, on)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if on and humanoid then
			humanoid:UnequipTools()
		end
	end)
	Carry.Grabbed:Connect(function(carrier, target)
		for _, character in { carrier, target } do
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:UnequipTools()
			end
		end
	end)

	Remotes.event("UseItem").OnServerEvent:Connect(function(player, name, data)
		if typeof(name) ~= "string" then
			return
		end
		local def = ItemsConfig.List[name]
		local character = player.Character
		if not def or not character or not character:FindFirstChild(name) or not Items.has(player, name) then
			return
		end
		if Ragdoll.isRagdolled(character) or character:GetAttribute("Carried") or character:GetAttribute("Carrying") then
			return
		end
		if not cooledDown(player, name, def.Cooldown or 0.5) then
			return
		end
		if def.Kind == "Hit" then
			hit(player, character, name, def)
		elseif def.Kind == "Grapple" then
			grapple(player, character, def, data)
		end
	end)
end

return Items
