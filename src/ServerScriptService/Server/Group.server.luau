-- Brice's group (GameConfig.Group, bbrriicceeWorks): joining it unlocks the group room (its see-through wall, a part
-- tagged GroupWall: each client lets its own character through, StarterPlayerScripts/Group.local.luau) and the balloons
-- on its pedestal (Shared/ShopItems Balloons, Kind "Group"; Brice: "basically a way to get them to join my group").
-- Player attribute InGroup: checked on join, and again fresh from Roblox when the client says it just joined with the
-- in-game join prompt (IsInGroup keeps its first answer for the whole session).
-- Balloons: a hotbar Tool from the pedestal (lost when you die). Equipped, you float up at Balloons.Rise to
-- Balloons.TopY (the top room's floor level) and hang there; unequip to drop. Grabbed, grabbing or limp: you let go.
-- Character attribute Balloons = true while floating (every client poses you holding them up).
-- Remotes: GroupJoined() (client -> server), GroupPrompt (server -> client: show the join prompt).
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)

local GROUP = GameConfig.Group
local B = GameConfig.Balloons

-- the group check --------------------------------------------------------------------------------------------------
local lastCheck: { [Player]: number } = {}

local function checkGroup(player: Player, fresh: boolean)
	local inGroup: boolean? = nil
	if fresh then
		local ok, groups = pcall(GroupService.GetGroupsAsync, GroupService, player.UserId)
		if ok and typeof(groups) == "table" then
			inGroup = false
			for _, group in groups do
				if group.Id == GROUP.Id then
					inGroup = true
				end
			end
		end
	else
		local ok, result = pcall(player.IsInGroup, player, GROUP.Id)
		if ok then
			inGroup = result == true
		end
	end
	if inGroup ~= nil and player.Parent then
		player:SetAttribute("InGroup", inGroup)
	end
end

Players.PlayerAdded:Connect(function(player)
	checkGroup(player, false)
end)
for _, player in Players:GetPlayers() do
	task.spawn(checkGroup, player, false)
end
Players.PlayerRemoving:Connect(function(player)
	lastCheck[player] = nil
end)

Remotes.event("GroupJoined").OnServerEvent:Connect(function(player)
	if os.clock() - (lastCheck[player] or 0) < 3 then
		return
	end
	lastCheck[player] = os.clock()
	checkGroup(player, true)
end)

-- the balloons -----------------------------------------------------------------------------------------------------
-- A Tool in your hotbar (Brice: "press 1 to use the balloons and press 1 again to fall"; gone when you die: take
-- them again in the group room). Equipped, every client raises your right arm straight up with the bunch on top and
-- hangs your body straight under it (Troll.local.luau, character attribute Balloons); the server lifts you.
local CollectionService = game:GetService("CollectionService")

-- the bunch of balloons as a Tool: the strings are the Handle, the balloons welded to them; the grip holds it upside
-- down in the hand, which the raised arm turns right way up
local function makeTool(character: Model): Tool?
	local art = ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild("Balloons")
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	local gripAt = hand and hand:FindFirstChild("RightGripAttachment")
	if not art or not hand or not gripAt or not gripAt:IsA("Attachment") then
		return nil
	end
	local model = art:Clone() :: Model
	local handle = model:FindFirstChild("Balloons_Strings") or model:FindFirstChildWhichIsA("BasePart")
	if not handle or not handle:IsA("BasePart") then
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = "Balloons"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "Float up (press again to drop)"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if d ~= handle then
				-- a Weld with its offset written down (a WeldConstraint records it only when it turns on)
				local glue = Instance.new("Weld")
				glue.Part0 = handle
				glue.Part1 = d
				glue.C0 = handle.CFrame:ToObjectSpace(d.CFrame)
				glue.Parent = d
			end
		end
	end
	-- where the strings sit in the hand: their knot (the model's origin: the strings meet there, short tails hang below
	-- it) in the fist, the bunch along the arm (upside down in the hand's frame). Brice, 2026-10-14: "this aint lined
	-- up right its too far": the tails' ends were put at the fingertips, which left the knot a stud above the hand.
	-- Roblox puts the Handle at hand * RightGripAttachment * Grip:Inverse()
	local knot = model:GetPivot()
	local inHand = CFrame.new(0, -0.1, 0) * CFrame.Angles(math.pi, 0, 0) * knot:ToObjectSpace(handle.CFrame)
	tool.Grip = inHand:Inverse() * (gripAt :: Attachment).CFrame
	for _, d in model:GetChildren() do
		d.Parent = tool
	end
	handle.Name = "Handle"
	model:Destroy()
	return tool
end

local function hasBalloons(player: Player): boolean
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	return (backpack ~= nil and backpack:FindFirstChild("Balloons") ~= nil)
		or (character ~= nil and character:FindFirstChild("Balloons") ~= nil)
end

-- floating: a LinearVelocity holds your up-down speed (you still steer), an AlignOrientation keeps you upright; under
-- something, you drift sideways to the nearest open sky (Brice: don't get stuck), then rise again
type Float = {
	attachment: Attachment,
	lift: LinearVelocity,
	upright: AlignOrientation,
	nextCheck: number,
	driftTo: Vector3?,
}
local floating: { [Model]: Float } = {}

local function stopFloating(character: Model)
	local f = floating[character]
	if not f then
		return
	end
	floating[character] = nil
	f.lift:Destroy()
	f.upright:Destroy()
	f.attachment:Destroy()
	if character.Parent then
		character:SetAttribute("Balloons", nil)
	end
end

local function startFloating(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or floating[character] then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "BalloonLift"
	attachment.Axis = Vector3.yAxis -- (the attachment's main axis: the body's up, kept pointing up)
	attachment.SecondaryAxis = -Vector3.zAxis
	attachment.Parent = root
	local lift = Instance.new("LinearVelocity")
	lift.Name = "BalloonLift"
	lift.Attachment0 = attachment
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
	lift.LineDirection = Vector3.yAxis
	lift.LineVelocity = B.Rise
	lift.MaxForce = B.Lift
	lift.Parent = root
	local upright = Instance.new("AlignOrientation")
	upright.Name = "BalloonUpright"
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = attachment
	upright.AlignType = Enum.AlignType.PrimaryAxisParallel
	upright.PrimaryAxis = Vector3.yAxis
	upright.MaxTorque = B.Lift
	upright.Responsiveness = 20
	upright.Parent = root
	floating[character] = { attachment = attachment, lift = lift, upright = upright, nextCheck = 0 }
	character:SetAttribute("Balloons", true)
end

local function watchTool(tool: Instance)
	if not tool:IsA("Tool") or tool.Name ~= "Balloons" or tool:GetAttribute("Watched") then
		return
	end
	tool:SetAttribute("Watched", true)
	tool.Equipped:Connect(function()
		local character = tool.Parent
		if character and character:IsA("Model") then
			startFloating(character)
		end
	end)
	tool.Unequipped:Connect(function()
		for character in floating do
			if not character:FindFirstChild("Balloons") then
				stopFloating(character) -- (the tool went back to the backpack)
			end
		end
	end)
end

local function give(player: Player)
	local character = player.Character
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not character or not backpack or hasBalloons(player) then
		return
	end
	local tool = makeTool(character)
	if tool then
		watchTool(tool)
		tool.Parent = backpack
	end
end

task.spawn(function()
	local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
	granted.Event:Connect(function(player: Player, key: string)
		if key == "Balloons" then
			give(player)
		end
	end)
end)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local DIRECTIONS = {}
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(DIRECTIONS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

-- the nearest spot around `from` with open sky above it that you can drift to in a straight line
local function openSky(from: Vector3): Vector3?
	for _, distance in { 6, 12, 18, 24, 30 } do
		for _, dir in DIRECTIONS do
			local spot = from + dir * distance
			if not workspace:Raycast(from, spot - from, rayParams) and not workspace:Raycast(spot, Vector3.new(0, 30, 0), rayParams) then
				return spot
			end
		end
	end
	return nil
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for character, f in floating do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if
			not character.Parent
			or not humanoid
			or humanoid.Health <= 0
			or not root
			or not character:FindFirstChild("Balloons")
		then
			stopFloating(character)
			continue
		end
		if character:GetAttribute("Carried") or character:GetAttribute("Carrying") or character:GetAttribute("Ragdolled") then
			humanoid:UnequipTools() -- (grabbed, grabbing or limp: you let go; they stay in your hotbar)
			stopFloating(character)
			continue
		end
		if now >= f.nextCheck then
			f.nextCheck = now + 0.1
			local exclude: { Instance } = { character }
			local player = Players:GetPlayerFromCharacter(character)
			if player and player:GetAttribute("InGroup") then
				for _, wall in CollectionService:GetTagged("GroupWall") do
					table.insert(exclude, wall) -- (a member's own client lets them through the group room's wall)
				end
			end
			rayParams.FilterDescendantsInstances = exclude
			local head = root.Position + Vector3.new(0, 2.5, 0)
			local blocked = root.Position.Y < B.TopY - 1 and workspace:Raycast(head, Vector3.new(0, 4, 0), rayParams) ~= nil
			if not blocked then
				f.driftTo = nil
			elseif not f.driftTo or (Vector3.new(f.driftTo.X, 0, f.driftTo.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude < 1 then
				f.driftTo = openSky(root.Position)
				if not f.driftTo then
					humanoid:UnequipTools() -- nowhere to go: let go
					stopFloating(character)
					continue
				end
			end
		end
		local target = f.driftTo
		if target then
			-- slide sideways out from under it
			local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
			f.lift.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
			f.lift.VectorVelocity = if flat.Magnitude > 0.1 then flat.Unit * B.Drift else Vector3.zero
		else
			-- rise, slowing into TopY and holding there
			f.lift.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
			f.lift.LineVelocity = math.clamp((B.TopY - root.Position.Y) * 2, -B.Rise, B.Rise)
		end
	end
end)
