-- Flailing: a limp body flying faster than Flail.MinSpeed waves its arms and legs. Each limb's spin is eased toward a
-- smooth wave every frame (each limb and each body its own phase): sudden kicks made the limbs twitch and the network
-- snap them. Whoever simulates the body waves it: the server (Server/Ragdolls.luau) every limp body it simulates, your
-- own game (Falls.local.luau) your body while you're limp from your own fall (Ragdoll RagdollSelf): limb speeds the
-- server set didn't reach a body it doesn't simulate.
local GameConfig = require(script.Parent.GameConfig)

local Flail = {}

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

-- one frame of waving (call every Heartbeat while the body is limp)
function Flail.step(character: Model, phase: number, dt: number)
	local F = GameConfig.Flail
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") or torso.AssemblyLinearVelocity.Magnitude <= F.MinSpeed then
		return
	end
	local t = os.clock()
	local ease = 1 - math.exp(-dt * F.Response)
	for i, name in LIMBS do
		local limb = character:FindFirstChild(name)
		if limb and limb:IsA("BasePart") then
			local p = phase + i * 1.7
			local wave = Vector3.new(math.sin(t * 7 + p), math.sin(t * 9 + p * 1.3), math.sin(t * 8 + p * 0.7))
			limb.AssemblyAngularVelocity = limb.AssemblyAngularVelocity:Lerp(wave * F.Strength, ease)
		end
	end
end

return Flail
