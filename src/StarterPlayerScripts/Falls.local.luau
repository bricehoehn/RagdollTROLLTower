-- Big falls, on your own screen (Server/Ragdolls.luau decides): your game knows your fall exactly, so it spots the
-- moment you've dropped Falls.RagdollHeight studs below your highest point since your feet left the ground (falling
-- faster than Falls.FallingSpeed) and asks the server to ragdoll you right there, with where you are and how fast you
-- fall. (The server's view of you lags: on its own it caught a fall ~16 studs late.) Standing, climbing, swimming,
-- sitting, being carried, flying, floating on balloons, being pulled by your grapple hook (Items.local: GrapplePull),
-- holding the grapple hook (its Tool has SafeFall: Brice, 2026-10-13: "if u fall with it in hand u can still use it to
-- click and save yourself") or being limp start the count again.
-- While you're limp from your own fall your game simulates your body (Ragdoll RagdollSelf), so it also flails your arms
-- and legs (Shared/Flail): the server's pull didn't reach a body it doesn't simulate.
-- Thrown, your game flies your body too (Server/Throw, GameConfig.Throw.SelfFly): remote ThrowSelf(token, velocity,
-- spin) hands it over; once your game simulates it (RagdollSelf, and the torso gets no network updates) it launches it
-- from where you see it, answers ThrowSelf(token), and keeps the held end leading (the server's ThrowLead).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Flail = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Flail"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local fallRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("FallRagdoll") :: RemoteEvent
local throwRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ThrowSelf") :: RemoteEvent

local F = GameConfig.Falls
local player = Players.LocalPlayer

local RESTING_STATES = {
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

-- holding an item that keeps you from going limp in a fall (the grapple hook)
local function safeFall(character: Model): boolean
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("SafeFall") == true
end

local tracked: Model? = nil
local flailing: Model? = nil -- (your body while your game flails it)
local peak = 0
local lastY = 0
local phase = Random.new():NextNumber(0, 100) -- your limbs' wave

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

local launch: { token: number, velocity: Vector3, spin: Vector3, character: Model, at: number }? = nil
throwRemote.OnClientEvent:Connect(function(token, velocity, spin)
	local character = player.Character
	if character and typeof(token) == "number" and typeof(velocity) == "Vector3" and typeof(spin) == "Vector3" then
		launch = { token = token, velocity = velocity, spin = spin, character = character, at = os.clock() }
	end
end)

-- the throw starts on your screen once your game simulates the body (before that, the server's copy would win)
RunService.PreSimulation:Connect(function()
	local l = launch
	if not l then
		return
	end
	local torso = torsoOf(l.character)
	if not torso or not l.character.Parent or os.clock() - l.at > 2 then
		launch = nil
		return
	end
	if l.character:GetAttribute("RagdollSelf") and torso.ReceiveAge == 0 then
		launch = nil
		for _, part in l.character:GetChildren() do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = l.velocity
				part.AssemblyAngularVelocity = l.spin
			end
		end
		throwRemote:FireServer(l.token)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		tracked = nil
		return
	end
	if character:GetAttribute("RagdollSelf") then
		Flail.step(character, phase, dt)
		flailing = character
		local torso = torsoOf(character)
		local lead = torso and torso:FindFirstChild("ThrowLead")
		if torso and lead and lead:IsA("AlignOrientation") and torso.AssemblyLinearVelocity.Magnitude > 1 then
			lead.PrimaryAxis = torso.AssemblyLinearVelocity.Unit -- (the held end leads the flight)
		end
	elseif flailing == character then
		Flail.relax(character) -- (up again, or the server took the body over)
		flailing = nil
	end
	local y = root.Position.Y
	if tracked ~= character then
		tracked, peak, lastY = character, y, y
	end
	local resting = humanoid.FloorMaterial ~= Enum.Material.Air
		or RESTING_STATES[humanoid:GetState()]
		or character:GetAttribute("Ragdolled")
		or character:GetAttribute("Carried")
		or character:GetAttribute("Flying")
		or character:GetAttribute("Balloons")
		or character:GetAttribute("GrapplePull")
		or safeFall(character)
		or math.abs(y - lastY) > 40 -- teleported
	lastY = y
	if resting then
		peak = y
		return
	end
	peak = math.max(peak, y)
	if peak - y > F.RagdollHeight and root.AssemblyLinearVelocity.Y < -F.FallingSpeed then
		peak = y
		fallRemote:FireServer(root.CFrame, root.AssemblyLinearVelocity)
	end
end)
