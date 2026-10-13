-- Brice's group (GameConfig.Group, bbrriicceeWorks): joining it unlocks the group room (its see-through wall, a part
-- tagged GroupWall: each client lets its own character through, StarterPlayerScripts/Group.local.luau) and the balloons
-- on its pedestal (Shared/ShopItems Balloons, Kind "Group"; Brice: "basically a way to get them to join my group").
-- Player attribute InGroup: checked on join, and again fresh from Roblox when the client says it just joined with the
-- in-game join prompt (IsInGroup keeps its first answer for the whole session).
-- Balloons: you hold a bunch over your head and float up at Balloons.Rise to Balloons.TopY (the top room's floor
-- level), held there Balloons.Hover seconds; they pop when you land up there, jump (let go), get grabbed, grab
-- someone, go limp or die. Character attribute Balloons = true while you have them (every client raises your arm).
-- Remotes: GroupJoined() (client -> server), GroupPrompt (server -> client: show the join prompt), BalloonsLetGo().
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
type Held = {
	model: Model,
	weld: Weld,
	lift: LinearVelocity,
	attachment: Attachment,
	since: number,
	topAt: number?,
}
local held: { [Model]: Held } = {}
local fx = Remotes.event("Fx")

local function pop(character: Model)
	local h = held[character]
	if not h then
		return
	end
	held[character] = nil
	h.model:Destroy()
	h.lift:Destroy()
	h.attachment:Destroy()
	if character.Parent then
		character:SetAttribute("Balloons", nil)
		fx:FireAllClients("Pop", character)
	end
end

local function give(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")) :: BasePart?
	local art = ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild("Balloons")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not hand or not art or held[character] then
		return
	end
	if character:GetAttribute("Carried") or character:GetAttribute("Carrying") or character:GetAttribute("Ragdolled") then
		return
	end
	local model = art:Clone() :: Model
	model.Name = "HeldBalloons"
	local strings = model:FindFirstChild("Balloons_Strings") :: BasePart?
	local anchor = strings or model:FindFirstChildWhichIsA("BasePart") :: BasePart
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if d ~= anchor then
				-- a Weld with its offset written down (a WeldConstraint records it when it turns on, which can be after
				-- the grip has moved the strings: one balloon was left 45 studs behind)
				local glue = Instance.new("Weld")
				glue.Part0 = anchor
				glue.Part1 = d
				glue.C0 = anchor.CFrame:ToObjectSpace(d.CFrame)
				glue.Parent = d
			end
		end
	end
	-- the strings' bottom in the hand; every client raises that arm straight up (Troll.local.luau), which turns the
	-- hand upside down, so the bunch is held upside down in the hand's own frame: it then floats upright overhead
	local cf, size = model:GetBoundingBox()
	local bottom = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	local weld = Instance.new("Weld")
	weld.Name = "BalloonGrip"
	weld.Part0 = hand
	weld.Part1 = anchor
	weld.C0 = CFrame.new(0, -0.45, 0) * CFrame.Angles(math.pi, 0, 0) * bottom:ToObjectSpace(anchor.CFrame)
	weld.Parent = anchor
	model.Parent = character

	-- the lift: only the up-down speed is held (you can still steer)
	local attachment = Instance.new("Attachment")
	attachment.Name = "BalloonLift"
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

	held[character] = { model = model, weld = weld, lift = lift, attachment = attachment, since = os.clock() }
	character:SetAttribute("Balloons", true)
end

task.spawn(function()
	local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
	granted.Event:Connect(function(player: Player, key: string)
		if key == "Balloons" then
			give(player)
		end
	end)
end)

Remotes.event("BalloonsLetGo").OnServerEvent:Connect(function(player)
	local character = player.Character
	if character and held[character] then
		pop(character)
	end
end)

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for character, h in held do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if
			not character.Parent
			or not humanoid
			or humanoid.Health <= 0
			or not root
			or not h.model.Parent
			or character:GetAttribute("Carried")
			or character:GetAttribute("Carrying")
			or character:GetAttribute("Ragdolled")
			or now - h.since > B.MaxTime
		then
			pop(character)
			continue
		end
		-- rise, slowing into TopY and holding there
		h.lift.LineVelocity = math.clamp((B.TopY - root.Position.Y) * 2, -B.Rise, B.Rise)
		if not h.topAt and root.Position.Y >= B.TopY - 1 then
			h.topAt = now
		end
		if h.topAt and (humanoid.FloorMaterial ~= Enum.Material.Air or now - h.topAt > B.Hover) then
			pop(character) -- landed up top (or held there long enough)
		end
	end
end)
