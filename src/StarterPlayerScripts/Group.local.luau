-- Brice's group on the client (Server/Group.server.luau): the group room's see-through wall (parts tagged GroupWall)
-- lets your own character through when you're in his group (player attribute InGroup; Brice: joining "unlocks that
-- wall for that specific character") and disappears from your screen with its sign (Brice: "once you join the group
-- the iridescent wall and words should disappear"): everything in the wall's model is hidden for you only. Otherwise
-- bumping it opens Roblox's join prompt (the server can ask for it too: GroupPrompt), and joining unlocks it at once.
-- Stuck inside without being in the group (thrown or yanked in; Brice, 2026-10-14: "allow someone to also join the
-- group from INSIDE the balloons box, so if someone thrown in there they can get out by joining"): the door's sign
-- shows on its inside face too, and bumping any of the room's walls from inside opens the join prompt.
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

-- inside the room (its parts' box, a little in from its walls)?
local function insideRoom(room: Instance): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), -Vector3.new(math.huge, math.huge, math.huge)
	for _, d in room:GetDescendants() do
		if d:IsA("BasePart") then
			lo = lo:Min(d.Position - d.Size / 2)
			hi = hi:Max(d.Position + d.Size / 2)
		end
	end
	local p = root.Position
	return p.X > lo.X + 1 and p.X < hi.X - 1 and p.Z > lo.Z + 1 and p.Z < hi.Z - 1 and p.Y > lo.Y and p.Y < hi.Y
end

-- from inside: the door's sign on the door's inside face (this client's own copy, in the door: hidden for members
-- like the rest of it), and every wall of the room asks you to join when you bump it
local rooms: { [Instance]: boolean } = {}
local function insideSign(door: Model, wall: BasePart)
	local sign = door:FindFirstChild("GroupSign")
	if sign and sign:IsA("BasePart") and not door:FindFirstChild("GroupSignInside") then
		local copy = sign:Clone()
		copy.Name = "GroupSignInside"
		-- (mirrored across the wall: the original sits outside its outer face, the copy just off its inner face)
		local outward = (sign.Position - wall.Position) * Vector3.new(1, 0, 1)
		copy.CFrame = sign.CFrame - outward * 2
		for _, gui in copy:GetDescendants() do
			if gui:IsA("TextLabel") then
				gui.Text = string.gsub(gui.Text, "get in", "get out") -- ("Join ... to get out")
			elseif gui:IsA("SurfaceGui") then
				gui.Face = if gui.Face == Enum.NormalId.Left
					then Enum.NormalId.Right
					elseif gui.Face == Enum.NormalId.Right then Enum.NormalId.Left
					elseif gui.Face == Enum.NormalId.Front then Enum.NormalId.Back
					elseif gui.Face == Enum.NormalId.Back then Enum.NormalId.Front
					else gui.Face
			end
		end
		copy.Parent = door
	end
end
local function watchRoom(door: Model, wall: BasePart)
	local room = door.Parent
	if not room or rooms[room] then
		return
	end
	rooms[room] = true
	-- (the map streams in: the sign and the walls may come after the door's blocker)
	insideSign(door, wall)
	door.ChildAdded:Connect(function(child)
		if child.Name == "GroupSign" then
			insideSign(door, wall)
		end
	end)
	local function bumpToJoin(part: Instance)
		if part:IsA("BasePart") then
			part.Touched:Connect(function(hit)
				local character = player.Character
				if character and hit:IsDescendantOf(character) and not inGroup() and insideRoom(room) then
					task.spawn(promptJoin)
				end
			end)
		end
	end
	for _, part in room:GetChildren() do
		bumpToJoin(part)
	end
	room.ChildAdded:Connect(bumpToJoin)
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
		watchRoom(door, wall)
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
