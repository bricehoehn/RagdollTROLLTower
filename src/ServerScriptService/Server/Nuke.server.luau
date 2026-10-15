-- KILL EVERYONE (Shared/ShopItems Nuke, a developer product: Shop.server.luau fires ItemGranted "Nuke"): a giant
-- nuke falls from the sky onto the tower's middle (every client draws it: StarterPlayerScripts/Nuke.local.luau, on
-- server time), and when it lands every other character goes limp, flung up and away from the middle
-- (GameConfig.Nuke). The buyer and anyone in a spawn bubble are spared. The clients get a copy of the nuke's art
-- (ReplicatedStorage.NukeFx) to draw the fall.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)
local Trolls = require(script.Parent.Trolls)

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

local function blast(buyer: Player?)
	local spared = buyer and buyer.Character
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if character == spared or not character:IsA("Model") or character:GetAttribute("Carried") then
			continue -- (someone carried drops limp when their carrier goes limp)
		end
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
	end
end

local function nuke(buyer: Player)
	local landAt = workspace:GetServerTimeNow() + N.Fall
	fx:FireAllClients("Nuke", buyer.Character, buyer.DisplayName, landAt)
	task.delay(N.Fall, function()
		fx:FireAllClients("Boom")
		blast(buyer)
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
