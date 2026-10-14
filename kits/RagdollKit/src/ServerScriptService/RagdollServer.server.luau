-- Ragdoll Kit, server: big falls ragdoll you mid-air, and limp bodies flying through the air flail (ReplicatedStorage
-- Ragdoll, its Config and Flail). Knocks, throws and hits are the game's own: Ragdoll.start + Ragdoll.fling (README).
--   * falls: you go limp in the air once you've dropped Config.Falls.RagdollHeight studs below your highest point
--     since your feet left the ground, while really falling (faster than Falls.FallingSpeed: climbing down or walking
--     down steps never gets there); you get up wherever you land. Your own game spots the moment (RagdollClient asks
--     through the RemoteEvent FallRagdoll, made here: the server's view of you lags, on its own it caught a fall ~16
--     studs late); the server checks the ask against its own view, and also watches by itself as a fallback. Your own
--     game then simulates your limp body (Owner: no mid-air pause while the server takes it over).
--   * standing (a short ray down from the root), sitting, being limp, a teleport (a big jump between two frames), the
--     character attribute NoFallRagdoll = true (set it while carried, flying, on a grapple...) or holding a Tool with
--     the attribute SafeFall = true start the count again.
--   * flailing: every limp body the server simulates waves its arms and legs while it flies (Flail); a body its own
--     player simulates (RagdollSelf) is flailed by that player's game. The character attribute NoFlail = true keeps a
--     limp body still (one held in someone's arms, say).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Config = require(ReplicatedStorage.Ragdoll:WaitForChild("Config"))
local Flail = require(ReplicatedStorage.Ragdoll:WaitForChild("Flail"))

local F = Config.Falls

local fallRemote = Instance.new("RemoteEvent")
fallRemote.Name = "FallRagdoll"
fallRemote.Parent = ReplicatedStorage.Ragdoll

local limp: { [Model]: number } = {} -- every ragdolled character (players and NPCs) -> its wave's phase

local function exempt(character: Model): boolean
	if character:GetAttribute("NoFallRagdoll") == true then
		return true
	end
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("SafeFall") == true
end

local function fallOptions(player: Player)
	return { Settle = true, MinTime = F.MinTime, MaxTime = F.MaxTime, Owner = player }
end

-- your own game asks at the right height: checked against the server's view, then limp
local lastAsk: { [Player]: number } = {}
fallRemote.OnServerEvent:Connect(function(player, cf, velocity)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if typeof(cf) ~= "CFrame" or typeof(velocity) ~= "Vector3" or not character or not humanoid or not root then
		return
	end
	if humanoid.Health <= 0 or Ragdoll.isRagdolled(character) or exempt(character) or os.clock() - (lastAsk[player] or 0) < 1 then
		return
	end
	-- (where it says it is must be near the server's view, and falling for real)
	if (cf.Position - root.Position).Magnitude > 40 or velocity.Y > -F.FallingSpeed * 0.5 or velocity.Magnitude > 400 then
		return
	end
	lastAsk[player] = os.clock()
	Ragdoll.start(character, fallOptions(player))
end)

-- the server's own watch (the fallback when an ask never comes)
local tracks: { [Player]: { character: Model, peak: number, lastY: number } } = {}
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
Players.PlayerRemoving:Connect(function(player)
	tracks[player] = nil
	lastAsk[player] = nil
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
			or Ragdoll.isRagdolled(character)
			or exempt(character)
			or math.abs(y - track.lastY) > 40 -- teleported
		track.lastY = y
		if resting then
			track.peak = y
		else
			track.peak = math.max(track.peak, y)
			if track.peak - y > F.RagdollHeight and root.AssemblyLinearVelocity.Y < -F.FallingSpeed then
				track.peak = y
				Ragdoll.start(character, fallOptions(player))
			end
		end
	end
end)

-- flailing: every limp body the server simulates (its own player's game flails a body it simulates)
local rng = Random.new()
Ragdoll.Changed:Connect(function(character, on)
	limp[character] = if on then rng:NextNumber(0, 100) else nil
	if not on then
		Flail.relax(character) -- (up again: no pull left on the limbs)
	end
end)
RunService.Heartbeat:Connect(function(dt)
	for character, phase in limp do
		if not character.Parent then
			limp[character] = nil
		elseif character:GetAttribute("RagdollSelf") or character:GetAttribute("NoFlail") then
			Flail.relax(character)
		else
			Flail.step(character, phase, dt)
		end
	end
end)
