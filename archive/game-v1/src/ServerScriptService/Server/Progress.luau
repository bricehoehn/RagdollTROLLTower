-- Floors, checkpoints and lava. Player attributes (replicated, read by the client HUD):
--   Floor          the floor the player last stood on (0 = lobby, FLOORS + 1 = the top, OUTSIDE_FLOOR = lava run)
--   Checkpoint     tower floor lava sends them to: raised by checkpoint pads, lowered when they stand on a lower
--                  floor (there are no pads inside the tower: the lobby spawn is floor 0's)
--   RunCheckpoint  lava run stage lava sends them to while they're out there (raised by its green pads)
--   BestFloor      highest floor reached this session; ReachedTop / ReachedRunEnd once they get there
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapConfig = require(script.Parent.Map.MapConfig)
local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Ragdolls = require(script.Parent.Ragdolls)

local Progress = {}

local root: Folder
local pads: { [number]: BasePart } = {} -- floor -> checkpoint pad (0 = the lobby spawn)
local runPads: { [number]: BasePart } = {} -- lava run stage -> pad (0 = the start spot on the porch)
local OUTSIDE = MapConfig.OUTSIDE_FLOOR
local lastSent: { [Player]: number } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

local function floorOf(part: Instance): number?
	local p: Instance? = part
	while p and p ~= root do
		local f = p:GetAttribute("Floor")
		if f ~= nil then
			return f
		end
		p = p.Parent
	end
	return nil
end

local function setFloor(player: Player, floor: number)
	player:SetAttribute("Floor", floor)
	if floor == OUTSIDE then
		return -- the lava run has its own checkpoints and doesn't count as a floor
	end
	if floor > (player:GetAttribute("BestFloor") or 0) then
		player:SetAttribute("BestFloor", floor)
	end
	if player:GetAttribute("DataLoaded") and floor > (player:GetAttribute("BestFloorEver") or 0) then
		player:SetAttribute("BestFloorEver", floor) -- saved (Data)
	end
	if floor < (player:GetAttribute("Checkpoint") or 0) then
		player:SetAttribute("Checkpoint", floor)
	end
end

-- put a player's character on their checkpoint (or the lava run start)
function Progress.sendToCheckpoint(player: Player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local now = os.clock()
	if now - (lastSent[player] or 0) < 0.4 then
		return
	end
	lastSent[player] = now
	if Ragdoll.isRagdolled(char) then
		Ragdoll.stop(char)
	end
	if player:GetAttribute("Floor") == OUTSIDE then
		local pad = runPads[player:GetAttribute("RunCheckpoint") or 0] or runPads[0]
		if pad then
			char:PivotTo(pad.CFrame + Vector3.new(0, 4, 0))
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			return
		end
	end
	local floor = player:GetAttribute("Checkpoint") or 0
	if MapConfig.LAVA_SENDS_TO == "Ground" then
		floor = 0
		player:SetAttribute("Checkpoint", 0)
	end
	local pad = pads[floor] or pads[0]
	if not pad then
		return
	end
	char:PivotTo(pad.CFrame + Vector3.new(0, 4, 0))
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	player:SetAttribute("Floor", floor)
end

-- lava throws you up limp and on fire, then puts you on your checkpoint
local function burn(player: Player)
	Ragdolls.burn(player, function()
		Progress.sendToCheckpoint(player)
	end)
end

local function onLavaTouched(hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if player then
		burn(player)
	end
end

local function onPadTouched(pad: BasePart, hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player then
		return
	end
	local floor = pad:GetAttribute("Floor") or 0
	if floor > (player:GetAttribute("Checkpoint") or 0) then
		player:SetAttribute("Checkpoint", floor)
	end
	setFloor(player, floor)
end

local function onRunPadTouched(pad: BasePart, hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if not player then
		return
	end
	local stage = pad:GetAttribute("Stage") or 0
	if stage > (player:GetAttribute("RunCheckpoint") or 0) then
		player:SetAttribute("RunCheckpoint", stage)
	end
	setFloor(player, OUTSIDE)
end

-- the first time (this session) a player touches a tagged part, set an attribute on them and count it (saved)
local function markOnTouch(tag: string, attribute: string, counter: string)
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsDescendantOf(root) then
			part.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if player and not player:GetAttribute(attribute) then
					player:SetAttribute(attribute, true)
					player:SetAttribute(counter, (player:GetAttribute(counter) or 0) + 1)
				end
			end)
		end
	end
end

local function onPlayer(player: Player)
	player:SetAttribute("Floor", 0)
	player:SetAttribute("Checkpoint", 0)
	player:SetAttribute("RunCheckpoint", 0)
	player:SetAttribute("BestFloor", 0)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("HumanoidRootPart", 10)
		task.wait() -- let the default spawn finish first
		if (player:GetAttribute("Checkpoint") or 0) > 0 then
			lastSent[player] = nil
			Progress.sendToCheckpoint(player)
		end
	end)
end

-- every few frames: who stands on which floor, and who sank into the lava sea
local function watch()
	while true do
		task.wait(0.2)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hum and hrp and hum.Health > 0 then
				if hrp.Position.Y < MapConfig.LAVA_Y + 1 then
					burn(player)
				elseif hum.FloorMaterial ~= Enum.Material.Air then
					local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -8, 0), rayParams)
					local floor = hit and floorOf(hit.Instance)
					if floor and floor ~= player:GetAttribute("Floor") then
						setFloor(player, floor)
					end
				end
			end
		end
	end
end

function Progress.Start(mapRoot: Folder)
	root = mapRoot
	rayParams.FilterDescendantsInstances = { root }
	for _, pad in CollectionService:GetTagged("Checkpoint") do
		if pad:IsDescendantOf(root) then
			local floor = pad:GetAttribute("Floor") or 0
			pads[floor] = pad
			pad.Touched:Connect(function(hit)
				onPadTouched(pad, hit)
			end)
		end
	end
	for _, lava in CollectionService:GetTagged("Lava") do
		if lava:IsDescendantOf(root) then
			lava.Touched:Connect(onLavaTouched)
		end
	end
	for _, pad in CollectionService:GetTagged("RunCheckpoint") do
		if pad:IsDescendantOf(root) then
			runPads[pad:GetAttribute("Stage") or 0] = pad
			pad.Touched:Connect(function(hit)
				onRunPadTouched(pad, hit)
			end)
		end
	end
	markOnTouch("Summit", "ReachedTop", "Wins") -- Items gives the prizes
	markOnTouch("RunEnd", "ReachedRunEnd", "RunWins")
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastSent[player] = nil
	end)
	task.spawn(watch)
end

return Progress
