-- This game's uses of the reusable ragdoll (ReplicatedStorage/Ragdoll):
--   * big falls: falling fast turns you into a ragdoll mid-air; you get up wherever you land
--   * lava: it throws you up limp and on fire, then you're back on your checkpoint (Progress calls Ragdolls.burn)
--   * flail: flying ragdolls kick their arms and legs (falls, lava, throws)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)

local Ragdolls = {}

local LIMBS = {
	"LeftUpperArm",
	"RightUpperArm",
	"LeftLowerArm",
	"RightLowerArm",
	"LeftUpperLeg",
	"RightUpperLeg",
	"LeftLowerLeg",
	"RightLowerLeg",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}

local burning: { [Player]: boolean } = {}
local limp: { [Model]: boolean } = {} -- every ragdolled character (players and Studio dummies)

local function torsoOf(character: Model): BasePart?
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if torso and torso:IsA("BasePart") then torso else nil
end

-- kick every limb of every flying ragdoll in a random direction
local function flailLoop()
	local rng = Random.new()
	local F = GameConfig.Flail
	while true do
		task.wait(F.Every)
		for character in limp do
			if not character.Parent then
				limp[character] = nil
			elseif not character:GetAttribute("Carried") then
				local torso = torsoOf(character)
				if torso and torso.AssemblyLinearVelocity.Magnitude > F.MinSpeed then
					for _, name in LIMBS do
						local limb = character:FindFirstChild(name)
						if limb and limb:IsA("BasePart") then
							limb.AssemblyAngularVelocity += rng:NextUnitVector() * F.Strength
						end
					end
				end
			end
		end
	end
end

-- falling fast: go limp in the air
local function fallLoop()
	local F = GameConfig.Falls
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if
				humanoid
				and root
				and humanoid.Health > 0
				and not burning[player]
				and not Ragdoll.isRagdolled(character)
				and not character:GetAttribute("Carried")
				and not character:GetAttribute("Flying")
				and root.AssemblyLinearVelocity.Y < -F.RagdollSpeed
			then
				Ragdoll.start(character, { Settle = true, MinTime = F.MinTime, MaxTime = F.MaxTime })
			end
		end
	end)
end

-- lava: launch up limp with fire, then call `respawn` (Progress puts them on their checkpoint)
function Ragdolls.burn(player: Player, respawn: () -> ())
	local character = player.Character
	local torso = character and torsoOf(character)
	if burning[player] or not character or not torso or character:GetAttribute("Carried") then
		return
	end
	burning[player] = true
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
		burning[player] = nil
		fire:Destroy()
		smoke:Destroy()
		if character.Parent then
			Ragdoll.stop(character)
			respawn()
		end
	end)
end

function Ragdolls.isBurning(player: Player): boolean
	return burning[player] == true
end

function Ragdolls.Start()
	Players.PlayerRemoving:Connect(function(player)
		burning[player] = nil
	end)
	Ragdoll.Changed:Connect(function(character, on)
		limp[character] = if on then true else nil
	end)
	task.spawn(flailLoop)
	fallLoop()
end

return Ragdolls
