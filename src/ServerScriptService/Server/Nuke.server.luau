-- KILL EVERYONE (Shared/ShopItems Nuke, a developer product: Shop.server.luau fires ItemGranted "Nuke"): a 3-2-1
-- "NUKE INCOMING" warning (GameConfig.Nuke.Warn), then a giant nuke falls from the sky onto the tower's middle (every
-- client draws both: StarterPlayerScripts/Nuke.local.luau, on server time), and when it lands every other character
-- goes limp, flung up and away from the middle, and dies KillAfter later in the air: each one a Troll for the buyer
-- (Trolls.blame; Brice, 2026-10-16: "kill everyone, +1 Troll each"). Someone held is let go first. The buyer and anyone
-- in a spawn bubble are spared. Fx to everyone: "Nuke" (buyer's character, USERNAME, landing time), "Boom"; to the
-- buyer: "NukeReward" (nil, how many it hit). The clients get a copy of the nuke's art (ReplicatedStorage.NukeFx).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)
local Trolls = require(script.Parent.Trolls)
local Carry = require(script.Parent.Carry)

local N = GameConfig.Nuke
local fx = Remotes.event("Fx")
local rng = Random.new()
local CENTER = Vector3.new(0, 0, 0) -- the lobby's middle, under the tower's open shaft

-- the art the clients draw
task.spawn(function()
	local art = ServerStorage:WaitForChild("Art", 10)
	local nuke = art and art:WaitForChild("Nuke", 10)
	if nuke and not ReplicatedStorage:FindFirstChild("NukeFx") then
		local copy = nuke:Clone()
		copy.Name = "NukeFx"
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
			end
		end
		copy.Parent = ReplicatedStorage
	end
end)

-- everyone it hits, flung and then killed; returns how many
local function blast(buyer: Player?): number
	local spared = buyer and buyer.Character
	local hit = 0
	if spared then
		Carry.letGo(spared, "Drop") -- (whoever the buyer holds gets it too)
	end
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if character == spared or not character:IsA("Model") then
			continue
		end
		Carry.free(character, "Drop") -- (held: let go first)
		if character:FindFirstChildOfClass("ForceField") then
			continue -- (the spawn bubble)
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not humanoid or humanoid.Health <= 0 or not root then
			continue
		end
		local away = root.Position - CENTER
		away = Vector3.new(away.X, 0, away.Z)
		away = if away.Magnitude > 1 then away.Unit else rng:NextUnitVector() * Vector3.new(1, 0, 1)
		local velocity = away * N.Out + Vector3.new(0, N.Up, 0)
		local spin = rng:NextUnitVector() * 8
		Trolls.blame(character, spared) -- (everyone it kills is a Troll for the buyer)
		Ragdoll.start(character, { Settle = true, MinTime = GameConfig.Falls.MinTime, MaxTime = 7, Floppiness = GameConfig.Throw.Floppiness })
		Ragdoll.fling(character, velocity, spin)
		task.spawn(function()
			-- (Roblox may hand a player's body back to them for a frame right after the joints change)
			RunService.Heartbeat:Wait()
			if Ragdoll.isRagdolled(character) then
				Ragdoll.claim(character)
				Ragdoll.fling(character, velocity, spin)
			end
		end)
		fx:FireAllClients("Knock", character)
		hit += 1
		task.delay(N.KillAfter, function()
			if humanoid.Parent and humanoid.Health > 0 then
				humanoid.Health = 0 -- (not TakeDamage: a spawn bubble picked up since doesn't save you)
			end
		end)
	end
	return hit
end

local function nuke(buyer: Player)
	local landAt = workspace:GetServerTimeNow() + N.Warn + N.Fall
	fx:FireAllClients("Nuke", buyer.Character, buyer.Name, landAt) -- (the username: Brice, 2026-10-16)
	task.delay(N.Warn + N.Fall, function()
		fx:FireAllClients("Boom")
		local hit = blast(buyer)
		if buyer.Parent then
			fx:FireClient(buyer, "NukeReward", nil, hit)
		end
	end)
end

task.spawn(function()
	local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
	granted.Event:Connect(function(player: Player, key: string)
		if key == "Nuke" then
			nuke(player)
		end
	end)
end)
