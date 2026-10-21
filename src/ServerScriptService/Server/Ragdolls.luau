-- This game's uses of the reusable ragdoll (ReplicatedStorage/Ragdoll):
--   * big falls: dropping Falls.RagdollHeight studs turns you into a ragdoll mid-air; you get up wherever you land
--   * lava: it throws you up limp and on fire, then you die (Ragdolls.burn; the lava sea: Server/Obby.server.luau)
--   * flail: ragdolls flying through the air flail their arms and legs, scared (falls, lava, throws)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Flail = require(ReplicatedStorage.Shared.Flail)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)

local Ragdolls = {}

local burning: { [Player | Model]: boolean } = {} -- (players; Studio test dummies by their model)
local limp: { [Model]: number } = {} -- every ragdolled character (players and Studio dummies) -> its wave's phase

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

-- every flying ragdoll the server simulates flails its arms and legs (Shared/Flail; your own game flails your body
-- while you're limp from your own fall)
local function flailLoop()
	RunService.Heartbeat:Connect(function(dt)
		for character, phase in limp do
			if not character.Parent then
				limp[character] = nil
			elseif character:GetAttribute("Carried") or character:GetAttribute("RagdollSelf") then
				Flail.relax(character)
			else
				Flail.step(character, phase, dt)
			end
		end
	end)
end

-- falling: go limp in the air once you've dropped Falls.RagdollHeight studs below the highest point since your feet
-- left the ground (Brice: a fall of a certain height always ragdolls you, e.g. letting go of the balloons up high).
-- Standing (a short ray down from the root), sitting, being carried, flying, floating on balloons, being pulled by
-- the grapple hook (Server/Items.server.luau: Grappling), holding it (its Tool has SafeFall) or a teleport (a big jump
-- between two frames) start the count again. It only counts while you really fall (faster than Falls.FallingSpeed): climbing down or walking down steps
-- never gets there. (The server can't use the humanoid's state: for a player's character it read "Climbing" all the
-- way down a fall.)
-- holding an item that keeps you from going limp in a fall (the grapple hook: you can grapple out of it)
local function safeFall(character: Model): boolean
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("SafeFall") == true
end

local function fallLoop()
	local F = GameConfig.Falls
	local tracks: { [Player]: { character: Model, peak: number, lastY: number } } = {}
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	Players.PlayerRemoving:Connect(function(player)
		tracks[player] = nil
	end)

	-- your own game asks at the right height (StarterPlayerScripts/Falls.local.luau): checked against the server's view,
	-- then limp. Your own game keeps simulating your body while you're limp from your own fall (Ragdoll Owner; Brice
	-- OK'd it): no mid-air pause while the server takes it over. A throw or knock while you lie there takes it back.
	local lastAsk: { [Player]: number } = {}
	Remotes.event("FallRagdoll").OnServerEvent:Connect(function(player, cf, velocity)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if typeof(cf) ~= "CFrame" or typeof(velocity) ~= "Vector3" or not character or not humanoid or not root then
			return
		end
		if humanoid.Health <= 0 or Ragdoll.isRagdolled(character) or burning[player] or os.clock() - (lastAsk[player] or 0) < 1 then
			return
		end
		if character:GetAttribute("Carried") or character:GetAttribute("Flying") or character:GetAttribute("Balloons") then
			return
		end
		if character:GetAttribute("Grappling") or safeFall(character) then
			return
		end
		if (cf.Position - root.Position).Magnitude > 40 or velocity.Y > -F.FallingSpeed * 0.5 or velocity.Magnitude > 400 then
			return
		end
		lastAsk[player] = os.clock()
		Ragdoll.start(character, { Settle = true, MinTime = F.MinTime, MaxTime = F.MaxTime, Owner = player })
	end)
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not character or not humanoid or not root or humanoid.Health <= 0 then
				tracks[player] = nil
				continue
			end
			local y = root.Position.Y
			local track = tracks[player]
			if not track or track.character ~= character then
				track = { character = character, peak = y, lastY = y }
				tracks[player] = track
			end
			params.FilterDescendantsInstances = { character }
			local reach = humanoid.HipHeight + root.Size.Y / 2 + 1.5
			local standing = workspace:Raycast(root.Position, Vector3.new(0, -reach, 0), params) ~= nil
			local resting = standing
				or humanoid.Sit
				or burning[player]
				or Ragdoll.isRagdolled(character)
				or character:GetAttribute("Carried")
				or character:GetAttribute("Flying")
				or character:GetAttribute("Balloons")
				or character:GetAttribute("Grappling")
				or safeFall(character)
				or math.abs(y - track.lastY) > 40 -- teleported
			track.lastY = y
			if resting then
				track.peak = y
			else
				track.peak = math.max(track.peak, y)
				if track.peak - y > F.RagdollHeight and root.AssemblyLinearVelocity.Y < -F.FallingSpeed then
					track.peak = y
					Ragdoll.start(character, { Settle = true, MinTime = F.MinTime, MaxTime = F.MaxTime, Owner = player })
				end
			end
		end
	end)
end

-- lava: launch up limp with fire, then dead (still limp: a death a throw caused counts as a Troll for the thrower,
-- Server/Trolls.luau) and back in the lobby after Players.RespawnTime
local function burnBody(character: Model?, key: Player | Model)
	local torso = character and torsoOf(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if burning[key] or not character or not torso or not humanoid or humanoid.Health <= 0 then
		return
	end
	if character:GetAttribute("Carried") then
		return -- (whoever holds them is over the lava: they burn first and drop them)
	end
	burning[key] = true
	Remotes.event("Fx"):FireAllClients("Burn", character, "HOT!")
	local L = GameConfig.Lava
	Ragdoll.start(character)
	local rng = Random.new()
	Ragdoll.fling(character, Vector3.new(rng:NextNumber(-12, 12), L.Launch, rng:NextNumber(-12, 12)), rng:NextUnitVector() * 8)
	local fire = Instance.new("Fire")
	fire.Name = "LavaFire"
	fire.Size = 6
	fire.Heat = 12
	fire.Parent = torso
	local smoke = Instance.new("Smoke")
	smoke.Name = "LavaSmoke"
	smoke.Color = Color3.fromRGB(60, 60, 60)
	smoke.Opacity = 0.25
	smoke.RiseVelocity = 6
	smoke.Parent = torso
	task.delay(L.Time, function()
		burning[key] = nil
		if character.Parent then
			humanoid.Health = 0 -- (not TakeDamage: a spawn bubble doesn't save you from lava)
		end
	end)
end

function Ragdolls.burn(player: Player)
	burnBody(player.Character, player)
end

-- a Studio test dummy (the noob) in the lava burns like a player, so knocking it in counts as a Troll
function Ragdolls.burnDummy(model: Model)
	burnBody(model, model)
end

function Ragdolls.isBurning(player: Player): boolean
	return burning[player] == true
end

function Ragdolls.Start()
	Players.PlayerRemoving:Connect(function(player)
		burning[player] = nil
	end)
	local rng = Random.new()
	Ragdoll.Changed:Connect(function(character, on)
		limp[character] = if on then rng:NextNumber(0, 100) else nil
		if not on then
			Flail.relax(character) -- (up again: no pull left on the limbs)
		end
	end)
	flailLoop()
	fallLoop()
end

return Ragdolls
