-- Floors, checkpoints and lava. Player attributes (replicated, read by the client HUD):
--   Floor      the floor the player last stood on (0 = lava run, FLOORS + 1 = summit)
--   Checkpoint where lava sends them: raised by checkpoint pads, lowered when they stand on a lower floor
--   BestFloor  highest floor reached this session
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local MapConfig = require(script.Parent.Map.MapConfig)

local Progress = {}

local root: Folder
local pads: { [number]: BasePart } = {} -- floor -> checkpoint pad (0 = lava run start)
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
	if floor > (player:GetAttribute("BestFloor") or 0) then
		player:SetAttribute("BestFloor", floor)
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

local function onLavaTouched(hit: BasePart)
	local player = Players:GetPlayerFromCharacter(hit.Parent)
	if player then
		Progress.sendToCheckpoint(player)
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

local function onPlayer(player: Player)
	player:SetAttribute("Floor", 0)
	player:SetAttribute("Checkpoint", 0)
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
					Progress.sendToCheckpoint(player)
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
	for _, summit in CollectionService:GetTagged("Summit") do
		if summit:IsDescendantOf(root) then
			summit.Touched:Connect(function(hit)
				local player = Players:GetPlayerFromCharacter(hit.Parent)
				if player and not player:GetAttribute("ReachedTop") then
					player:SetAttribute("ReachedTop", true) -- the prize at the top is still to be decided
				end
			end)
		end
	end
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
