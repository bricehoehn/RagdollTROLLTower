-- Ragdoll Kit, client (one LocalScript):
--   * Ragdoll.startClient(): your jump asks to get up, the smooth camera while you're limp, limbs redrawn on getting up.
--   * big falls on your own screen: your game knows your fall exactly, so it spots the moment you've dropped
--     Config.Falls.RagdollHeight studs below your highest point since your feet left the ground (falling faster than
--     Falls.FallingSpeed) and asks the server (RagdollServer) to ragdoll you right there. Standing, climbing, swimming,
--     sitting, being limp, a teleport, the character attribute NoFallRagdoll or a Tool with SafeFall start the count
--     again.
--   * while you're limp from your own fall your game simulates your body (RagdollSelf), so it flails your arms and legs
--     too (Flail): the server's pull doesn't reach a body it doesn't simulate.
--   * getting up looks smooth on every screen: the server stands a body up in one step (root part upright on the
--     ground, joints back on), so each joint is blended from how the body lay (its last limp frame) to its pose now
--     over Config.Falls.StandBlend. The root joint blends in the world, from where the lower torso lay to where it
--     stands: the body rises off the ground instead of popping up.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Config = require(ReplicatedStorage.Ragdoll:WaitForChild("Config"))
local Flail = require(ReplicatedStorage.Ragdoll:WaitForChild("Flail"))
local fallRemote = ReplicatedStorage.Ragdoll:WaitForChild("FallRagdoll") :: RemoteEvent

local F = Config.Falls
local player = Players.LocalPlayer

Ragdoll.startClient()

-- big falls ---------------------------------------------------------------------------------------------------------
local RESTING_STATES = {
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
	[Enum.HumanoidStateType.Seated] = true,
	[Enum.HumanoidStateType.Physics] = true,
	[Enum.HumanoidStateType.Dead] = true,
}

local function exempt(character: Model): boolean
	if character:GetAttribute("NoFallRagdoll") == true then
		return true
	end
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:GetAttribute("SafeFall") == true
end

local tracked: Model? = nil
local flailing: Model? = nil -- (your body while your game flails it)
local peak = 0
local lastY = 0
local phase = Random.new():NextNumber(0, 100) -- your limbs' wave

RunService.Heartbeat:Connect(function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not root or humanoid.Health <= 0 then
		tracked = nil
		return
	end
	if character:GetAttribute("RagdollSelf") and not character:GetAttribute("NoFlail") then
		Flail.step(character, phase, dt)
		flailing = character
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
		or Ragdoll.isRagdolled(character)
		or exempt(character)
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

-- getting up, smoothly, on every screen -----------------------------------------------------------------------------
type Standing = { from: { [string]: CFrame }, start: number, axis: Vector3? }
local lying: { [Model]: { [string]: CFrame } } = {} -- each limp body's parts, as they lay last frame
local standing: { [Model]: Standing } = {}
local jointCache: { [Model]: { [string]: any } } = {}

local function jointsOf(character: Model): { [string]: any }
	local cache = jointCache[character]
	if cache then
		return cache
	end
	cache = {}
	for _, d in character:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			cache[d.Name] = d
		end
	end
	jointCache[character] = cache
	return cache
end

-- a body with no animation playing (an NPC with no Animate, or one just getting up) ends at its rest pose
local function animated(character: Model): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	return animator ~= nil and #animator:GetPlayingAnimationTracks() > 0
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- a joint's two parts and its frame on each (part1 * f1 = part0 * f0 * Transform: an AnimationConstraint's
-- attachments, a Motor6D's C0 / C1)
local function jointFrames(joint: any): (BasePart?, CFrame, BasePart?, CFrame)
	if joint:IsA("Motor6D") then
		return joint.Part0, joint.C0, joint.Part1, joint.C1
	end
	local a0, a1 = joint.Attachment0, joint.Attachment1
	if not a0 or not a1 then
		return nil, CFrame.identity, nil, CFrame.identity
	end
	return a0.Parent, a0.CFrame, a1.Parent, a1.CFrame
end

-- k of the way from a to b, turning about the same axis every frame (hint: last frame's; CFrame:Lerp takes the
-- shortest way round, and a body lying face down turns ~180 degrees to stand: the shortest way flipped sides between
-- two frames, an 80-degree jump)
local function turnLerp(a: CFrame, b: CFrame, k: number, hint: Vector3?): (CFrame, Vector3)
	local axis, angle = (a:Inverse() * b):ToAxisAngle()
	if hint and angle > math.pi / 2 and axis:Dot(hint) < 0 then
		axis, angle = -axis, 2 * math.pi - angle -- (the same turn, the other way round; a small turn's axis can wobble)
	end
	return CFrame.new(a.Position:Lerp(b.Position, k)) * a.Rotation * CFrame.fromAxisAngle(axis, angle * k), axis
end

-- one frame of the blend; false once it's done
local function standStep(character: Model, s: Standing, clock: number): boolean
	local p = (clock - s.start) / F.StandBlend
	local k = smooth(p)
	local still = not animated(character)
	for name, joint in jointsOf(character) do
		if not joint.Parent then
			continue
		end
		local part0, f0, part1, f1 = jointFrames(joint)
		local lay0 = part0 and s.from[part0.Name]
		local lay1 = part1 and s.from[part1.Name]
		if not part0 or not part1 or not lay0 or not lay1 then
			continue
		end
		local target = if still then CFrame.identity else joint.Transform
		if name == "Root" or name == "RootJoint" then
			local stand = part0.CFrame * f0 * target * f1:Inverse()
			local world, axis = turnLerp(lay1, stand, k, s.axis)
			s.axis = axis
			joint.Transform = (part0.CFrame * f0):Inverse() * world * f1
		else
			joint.Transform = ((lay0 * f0):Inverse() * (lay1 * f1)):Lerp(target, k)
		end
	end
	return p < 1
end

RunService.PreSimulation:Connect(function()
	local clock = os.clock()
	-- remember how each limp body lies
	for _, character in CollectionService:GetTagged("Ragdolled") do
		if character:IsA("Model") then
			local snap = lying[character] or {}
			for _, part in character:GetChildren() do
				if part:IsA("BasePart") then
					snap[part.Name] = part.CFrame
				end
			end
			lying[character] = snap
			standing[character] = nil
		end
	end
	-- the ones up since last frame start blending from there
	for character, snap in lying do
		if not character.Parent then
			lying[character] = nil -- (gone while limp: a respawn)
		elseif not character:HasTag("Ragdolled") then
			lying[character] = nil
			if character.Parent and not character:GetAttribute("NoStandBlend") then
				standing[character] = { from = snap, start = clock, axis = nil }
			end
		end
	end
	for character, s in standing do
		if not character.Parent or not standStep(character, s, clock) then
			standing[character] = nil
			jointCache[character] = nil -- (look the joints up again next time: a respawn or rig change)
		end
	end
end)
