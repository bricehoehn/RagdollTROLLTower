-- Brice's group on the client (Server/Group.server.luau): the group room's see-through wall (parts tagged GroupWall)
-- lets your own character through when you're in his group (player attribute InGroup; Brice: joining "unlocks that
-- wall for that specific character") and disappears from your screen with its sign (Brice: "once you join the group
-- the iridescent wall and words should disappear"): everything in the wall's model is hidden for you only. Otherwise
-- bumping it opens Roblox's join prompt (the server can ask for it too: GroupPrompt), and joining unlocks it at once.
local CollectionService = game:GetService("CollectionService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local joinedRemote = remotes:WaitForChild("GroupJoined") :: RemoteEvent
local promptRemote = remotes:WaitForChild("GroupPrompt") :: RemoteEvent

local player = Players.LocalPlayer

local function inGroup(): boolean
	return player:GetAttribute("InGroup") == true
end

-- the door around a wall (Workspace.Base.GroupRoom.Door: the glass, the invisible blocker, the sign): hidden on your
-- screen while you're in the group
local doors: { [Instance]: boolean } = {}
local function look(d: Instance)
	if d:IsA("BasePart") then
		d.LocalTransparencyModifier = if inGroup() then 1 else 0
	elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
		d.Enabled = not inGroup()
	end
end
local function showDoor(door: Instance)
	for _, d in door:GetDescendants() do
		look(d)
	end
end

-- each client changes the wall for itself only: its own character walks through, everyone else's still bumps it
local function refreshWalls()
	for _, wall in CollectionService:GetTagged("GroupWall") do
		if wall:IsA("BasePart") then
			wall.CanCollide = not inGroup()
		end
	end
	for door in doors do
		showDoor(door)
	end
end

local prompting = false
local lastPrompt = -math.huge
local function promptJoin()
	if prompting or inGroup() or os.clock() - lastPrompt < 8 then
		return
	end
	prompting = true
	lastPrompt = os.clock()
	local ok, status = pcall(GroupService.PromptJoinAsync, GroupService, GameConfig.Group.Id)
	prompting = false
	if
		ok
		and (status == Enum.GroupMembershipStatus.Joined or status == Enum.GroupMembershipStatus.AlreadyMember)
	then
		joinedRemote:FireServer() -- the server checks with Roblox and sets InGroup
	end
end

local function watchWall(wall: Instance)
	if not wall:IsA("BasePart") then
		return
	end
	wall.CanCollide = not inGroup()
	local door = wall.Parent
	if door and door:IsA("Model") and not doors[door] then
		doors[door] = true
		door.DescendantAdded:Connect(look) -- (parts stream in one by one)
		showDoor(door)
	end
	wall.Touched:Connect(function(hit)
		local character = player.Character
		if character and hit:IsDescendantOf(character) and not inGroup() then
			task.spawn(promptJoin)
		end
	end)
end

CollectionService:GetInstanceAddedSignal("GroupWall"):Connect(watchWall)
for _, wall in CollectionService:GetTagged("GroupWall") do
	watchWall(wall)
end
player:GetAttributeChangedSignal("InGroup"):Connect(refreshWalls)
promptRemote.OnClientEvent:Connect(function()
	task.spawn(promptJoin)
end)
