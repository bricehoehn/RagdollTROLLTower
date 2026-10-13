-- Grab and carry (server-owned). A player walks up to another and grabs them (the client's Grab prompt asks; the
-- server checks range, cooldowns and both players' state). The carried player is welded to the carrier in the
-- carrier's equipped carry pose (Shared/CarryPoses) for up to GameConfig.Grab.MaxSeconds, then let go. The carrier
-- throws (Throw.launch); the carried player can spend an escape. Remotes: Grab(target Model), Throw(aim Vector3?),
-- Escape(). Attributes: carrier character Carrying = target name, CarryPose; carried character Carried = true,
-- CarriedPose, CarriedUntil (server time); characters ProtectedUntil / ImmuneUntil (server time); player Escapes,
-- EquippedPose (the carry pose they use; default Classic).
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local CarryPoses = require(ReplicatedStorage.Shared.CarryPoses)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)
local Ragdolls = require(script.Parent.Ragdolls)

local G = GameConfig.Grab
local CARRIED_GROUP = "Carried"

local Carry = {}

type Saved = {
	parts: { [BasePart]: { any } }, -- Massless, CollisionGroup, CanTouch before the grab
	hip: number?, -- carrier HipHeight before a pose that raises it
	weld: Weld,
	token: number,
}

local carrying: { [Model]: Model } = {} -- carrier -> carried
local carriedBy: { [Model]: Model } = {} -- carried -> carrier
local saved: { [Model]: Saved } = {} -- carried -> what to put back
local lastLetGo: { [Model]: number } = {} -- carrier -> os.clock() of their last throw / let-go
local lastRequest: { [Player]: number } = {}
local token = 0

local fx = Remotes.event("Fx")
local grabbedEvent = Instance.new("BindableEvent")
Carry.Grabbed = grabbedEvent.Event -- (carrier, target)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function alive(character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") ~= nil
end

-- players, plus Studio test dummies
local function isCharacter(model: Model): boolean
	if Players:GetPlayerFromCharacter(model) then
		return true
	end
	return RunService:IsStudio() and model:HasTag("Dummy")
end

local function rootOf(character: Model): BasePart
	return character:FindFirstChild("HumanoidRootPart") :: BasePart
end

local function poseNameFor(carrier: Model): string
	local player = Players:GetPlayerFromCharacter(carrier)
	local name = (player and player:GetAttribute("EquippedPose")) or carrier:GetAttribute("DevPose") or "Classic"
	return if CarryPoses.Poses[name] then name else "Classic"
end

local function giveBody(character: Model)
	local player = Players:GetPlayerFromCharacter(character)
	local root = rootOf(character)
	if player then
		pcall(root.SetNetworkOwner, root, player)
	else
		pcall(root.SetNetworkOwnershipAuto, root)
	end
end

-- fling a body that was just ragdolled right after the carry weld went away (see Ragdoll.fling)
local function launch(character: Model, velocity: Vector3)
	Ragdoll.fling(character, velocity)
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if Ragdoll.isRagdolled(character) then
			Ragdoll.claim(character)
			Ragdoll.fling(character, velocity)
		end
	end)
end

function Carry.isCarrying(character: Model): boolean
	return carrying[character] ~= nil
end

function Carry.isCarried(character: Model): boolean
	return carriedBy[character] ~= nil
end

-- why `carrier` can't grab `target` right now (nil = they can)
local function refusal(carrier: Model, target: Model): string?
	if carrier == target or not isCharacter(carrier) or not isCharacter(target) then
		return "invalid"
	end
	if not alive(carrier) or not alive(target) then
		return "invalid"
	end
	if carrying[carrier] or carriedBy[carrier] or Ragdoll.isRagdolled(carrier) then
		return "busy"
	end
	if carrying[target] or carriedBy[target] or target:GetAttribute("Thrown") then
		return "busy"
	end
	local targetPlayer = Players:GetPlayerFromCharacter(target)
	if targetPlayer and Ragdolls.isBurning(targetPlayer) then
		return "busy" -- lava is about to put them back on their checkpoint
	end
	if os.clock() - (lastLetGo[carrier] or -math.huge) < G.Cooldown then
		return "cooldown"
	end
	if (target:GetAttribute("ProtectedUntil") or 0) > now() or (target:GetAttribute("ImmuneUntil") or 0) > now() then
		return "protected"
	end
	if (rootOf(carrier).Position - rootOf(target).Position).Magnitude > G.ServerRange then
		return "far"
	end
	return nil
end

function Carry.grab(carrier: Model, target: Model): boolean
	if refusal(carrier, target) then
		return false
	end
	if Ragdoll.isRagdolled(target) then
		Ragdoll.stop(target)
	end
	local poseName = poseNameFor(carrier)
	local pose = CarryPoses.get(poseName)
	local carrierRoot = rootOf(carrier)
	local targetRoot = rootOf(target)
	local targetHumanoid = target:FindFirstChildOfClass("Humanoid") :: Humanoid
	local carrierHumanoid = carrier:FindFirstChildOfClass("Humanoid") :: Humanoid

	token += 1
	local entry: Saved = { parts = {}, weld = nil :: any, token = token }
	for _, d in target:GetDescendants() do
		if d:IsA("BasePart") then
			entry.parts[d] = { d.Massless, d.CollisionGroup, d.CanTouch }
			d.Massless = true
			d.CollisionGroup = CARRIED_GROUP
			d.CanTouch = false
		end
	end
	targetHumanoid.PlatformStand = true
	if pose.CarrierHip then
		entry.hip = carrierHumanoid.HipHeight
		carrierHumanoid.HipHeight += pose.CarrierHip
	end
	targetRoot.CFrame = carrierRoot.CFrame * pose.Offset
	local weld = Instance.new("Weld")
	weld.Name = "CarryWeld"
	weld.Part0 = carrierRoot
	weld.Part1 = targetRoot
	weld.C0 = pose.Offset
	weld.Parent = carrierRoot
	entry.weld = weld
	local carrierPlayer = Players:GetPlayerFromCharacter(carrier)
	pcall(carrierRoot.SetNetworkOwner, carrierRoot, carrierPlayer)

	carrying[carrier] = target
	carriedBy[target] = carrier
	saved[target] = entry
	carrier:SetAttribute("Carrying", target.Name)
	carrier:SetAttribute("CarryPose", poseName)
	target:SetAttribute("Carried", true)
	target:SetAttribute("CarriedPose", poseName)
	target:SetAttribute("CarriedUntil", now() + G.MaxSeconds)
	fx:FireAllClients("Grab", target)
	grabbedEvent:Fire(carrier, target)

	local mine = token
	task.delay(G.MaxSeconds, function()
		local s = saved[target]
		if s and s.token == mine then
			Carry.letGo(carrier, "Timeout")
		end
	end)
	return true
end

-- let go of whoever `carrier` carries. how: "Throw" (aim = unit vector), "Drop" (carrier fell / got hit: the
-- carried player drops limp), "Escape", "Timeout", "Gone" (someone left or died)
function Carry.letGo(carrier: Model, how: string, aim: Vector3?)
	local target = carrying[carrier]
	if not target then
		return
	end
	local entry = saved[target]
	carrying[carrier] = nil
	carriedBy[target] = nil
	saved[target] = nil
	lastLetGo[carrier] = os.clock()
	if entry then
		entry.weld:Destroy()
		for part, old in entry.parts do
			if part.Parent then
				part.Massless = old[1]
				part.CollisionGroup = old[2]
				part.CanTouch = old[3]
			end
		end
	end
	local carrierHumanoid = carrier:FindFirstChildOfClass("Humanoid")
	if entry and entry.hip and carrierHumanoid then
		carrierHumanoid.HipHeight = entry.hip
	end
	carrier:SetAttribute("Carrying", nil)
	carrier:SetAttribute("CarryPose", nil)
	target:SetAttribute("Carried", nil)
	target:SetAttribute("CarriedPose", nil)
	target:SetAttribute("CarriedUntil", nil)
	local targetHumanoid = target:FindFirstChildOfClass("Humanoid")
	if not alive(target) or not targetHumanoid then
		return
	end
	targetHumanoid.PlatformStand = false

	if how == "Throw" and alive(carrier) then
		Throw.launch(target, carrier, aim)
		return
	end
	if how == "Drop" then
		Ragdoll.start(target, { Settle = true, MinTime = 1, MaxTime = 6 })
		launch(target, Vector3.new(0, 20, 0))
		target:SetAttribute("ImmuneUntil", now() + G.Immunity + 2)
		return
	end
	-- put them back on their feet in front of the carrier, facing them
	local targetRoot = rootOf(target)
	if alive(carrier) then
		local carrierRoot = rootOf(carrier)
		local spot = carrierRoot.CFrame * CFrame.new(0, 0, -3.5)
		targetRoot.CFrame = CFrame.lookAt(spot.Position, carrierRoot.Position * Vector3.new(1, 0, 1) + Vector3.new(0, spot.Position.Y, 0))
	end
	targetRoot.AssemblyLinearVelocity = Vector3.zero
	targetRoot.AssemblyAngularVelocity = Vector3.zero
	giveBody(target)
	target:SetAttribute("ImmuneUntil", now() + G.Immunity)
	if how == "Escape" then
		fx:FireAllClients("Escape", target)
		if alive(carrier) then
			-- the escape knocks the carrier over
			local carrierRoot = rootOf(carrier)
			Ragdoll.start(carrier, { Duration = 1.6 })
			launch(carrier, -carrierRoot.CFrame.LookVector * 30 + Vector3.new(0, 25, 0))
		end
	end
end

-- let go of `character` if someone carries them (before something else moves or ragdolls them)
function Carry.free(character: Model, how: string?)
	local carrier = carriedBy[character]
	if carrier then
		Carry.letGo(carrier, how or "Drop")
	end
end

local function throttled(player: Player): boolean
	local t = os.clock()
	if t - (lastRequest[player] or 0) < 0.15 then
		return true
	end
	lastRequest[player] = t
	return false
end

local function onCharacter(character: Model)
	character:AddTag("TrollCharacter")
	character:SetAttribute("ProtectedUntil", now() + G.SpawnProtection)
	local bubble = Instance.new("ForceField")
	bubble.Name = "SpawnBubble"
	bubble.Parent = character
	task.delay(G.SpawnProtection, function()
		bubble:Destroy()
	end)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Connect(function()
			Carry.letGo(character, "Gone")
			Carry.free(character, "Gone")
		end)
	end
	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			Carry.letGo(character, "Gone")
			Carry.free(character, "Gone")
			lastLetGo[character] = nil
		end
	end)
end

-- Studio tests: dummies are characters too
function Carry.addDummy(model: Model)
	model:AddTag("Dummy")
	onCharacter(model)
	model:SetAttribute("ProtectedUntil", nil)
end

function Carry.Start()
	pcall(PhysicsService.RegisterCollisionGroup, PhysicsService, CARRIED_GROUP)
	for _, group in PhysicsService:GetRegisteredCollisionGroups() do
		PhysicsService:CollisionGroupSetCollidable(CARRIED_GROUP, group.name, false)
	end

	local function onPlayer(player: Player)
		player:SetAttribute("Escapes", player:GetAttribute("Escapes") or 0)
		player:SetAttribute("Throws", player:GetAttribute("Throws") or 0)
		player.CharacterAdded:Connect(onCharacter)
		if player.Character then
			onCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastRequest[player] = nil
	end)

	-- a carrier who goes limp (fall, lava, slap) drops what they carry; someone ragdolled while carried is let go
	Ragdoll.Changed:Connect(function(character, on)
		if on then
			if carrying[character] then
				Carry.letGo(character, "Drop")
			end
		end
	end)

	Remotes.event("Grab").OnServerEvent:Connect(function(player, target)
		if throttled(player) or typeof(target) ~= "Instance" or not target:IsA("Model") then
			return
		end
		local character = player.Character
		if not character then
			return
		end
		local why = refusal(character, target)
		if why == "protected" then
			Remotes.notify(player, "They're protected for a moment!")
		elseif why == "cooldown" then
			return
		elseif why == nil then
			Carry.grab(character, target)
		end
	end)

	Remotes.event("Throw").OnServerEvent:Connect(function(player, aim)
		if throttled(player) then
			return
		end
		local character = player.Character
		if not character or not carrying[character] then
			return
		end
		local dir: Vector3? = nil
		if typeof(aim) == "Vector3" and aim.Magnitude == aim.Magnitude and aim.Magnitude > 0.5 and aim.Magnitude < 1.5 then
			dir = aim.Unit
		end
		Carry.letGo(character, "Throw", dir)
	end)

	Remotes.event("Escape").OnServerEvent:Connect(function(player)
		if throttled(player) then
			return
		end
		local character = player.Character
		local carrier = character and carriedBy[character]
		if not carrier then
			return
		end
		local escapes = player:GetAttribute("Escapes") or 0
		if escapes > 0 then
			player:SetAttribute("Escapes", escapes - 1)
			Carry.letGo(carrier, "Escape")
		else
			Remotes.event("NeedEscape"):FireClient(player) -- the client offers the Escape product
		end
	end)

end

return Carry
