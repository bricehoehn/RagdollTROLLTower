-- Grab and carry (server-owned). A click swings both arms (Grab remote, with the nearest player the client saw, or
-- none): the server grabs that player if they're close and free (range, cooldowns, both players' state), else it's
-- just a swing. The carried player is welded to the carrier in the carrier's equipped carry pose (Shared/CarryPoses)
-- for up to GameConfig.Grab.MaxSeconds, then let go; the only other way out is the Escape product (19 R$; Studio: a
-- free test) and they can't reset meanwhile (the client turns the reset button off). The carrier throws (Carry.throw:
-- a short swing, then Throw.launch) or sets them down on their feet (Carry.setDown: the body glides from the arms to
-- standing in front, not limp). After a hold those two can't grab each other for PairCooldown (SetDownPairCooldown after
-- a set down; none after an Escape).
-- Remotes: Grab(target Model?), Throw(power 0..1: how long the click was held), SetDown(), Escape(). Attributes:
-- carrier character Carrying = target name, CarryPose, GrabAt / ThrowAt / SetDownAt (server time: every client draws
-- the grab swing / throw swing / set-down glide; SetDownAt on the carried body too: its pose eases to standing);
-- carried character Carried = true, CarriedPose, CarriedUntil (server time); CarryWeld From / Hold / Down (its C0
-- where the grab started / in the arms / standing in front: the clients glide the body); characters ProtectedUntil (server time);
-- player Escapes (bought, not used yet), EquippedPose (the carry pose they use; default Classic).
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local CarryPoses = require(ReplicatedStorage.Shared.CarryPoses)
local Money = require(ReplicatedStorage.Shared.Money)
local Saves = require(script.Parent.Saves)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)
local Ragdolls = require(script.Parent.Ragdolls)
local Trolls = require(script.Parent.Trolls)

local G = GameConfig.Grab
local T = GameConfig.Throw
local S = GameConfig.Spawn
local F = GameConfig.Falls
local CARRIED_GROUP = "Carried"

local Carry = {}

type Saved = {
	parts: { [BasePart]: { any } }, -- Massless, CollisionGroup, CanTouch before the grab
	hip: number?, -- carrier HipHeight before a pose that raises it
	weld: Weld,
	hold: CFrame, -- the weld's C0 with the body in the arms
	pose: string,
	joints: { [string]: any }, -- the carried body's joints, posed on the server too
	throwing: boolean?, -- the throw swing has started
	downAt: number?, -- server time the set-down glide started
	token: number,
}

local carrying: { [Model]: Model } = {} -- carrier -> carried
local carriedBy: { [Model]: Model } = {} -- carried -> carrier
local saved: { [Model]: Saved } = {} -- carried -> what to put back
local lastLetGo: { [Model]: number } = {} -- carrier -> os.clock() of their last throw / let-go
local lastSwing: { [Model]: number } = {} -- os.clock() of a character's last grab swing
local apart: { [Model]: { [Model]: number } } = {} -- two who just held / were held: os.clock() until they can again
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
-- a body just let go can't touch whoever let it go for a moment (G.ReleaseApart): it leaves the arms (or the shoulder,
-- in the poses that hold it against you) overlapping you, and the push between the two moved the thrower along with
-- it, most in the air where nothing holds you (Brice, 2026-10-15). Every part on both sides, the root parts too: a
-- walking player's HumanoidRootPart is solid (CanCollide), and it was left out until 2026-10-16 (Brice's live clip:
-- throwing while walking and jumping, "i get lifted with the character")
local function keepBodiesApart(a: Model, b: Model)
	local folder = Instance.new("Folder")
	folder.Name = "ReleaseApart"
	for _, pa in a:GetChildren() do
		if pa:IsA("BasePart") then
			for _, pb in b:GetChildren() do
				if pb:IsA("BasePart") then
					local constraint = Instance.new("NoCollisionConstraint")
					constraint.Part0 = pa
					constraint.Part1 = pb
					constraint.Parent = folder
				end
			end
		end
	end
	folder.Parent = b
	task.delay(G.ReleaseApart, function()
		folder:Destroy()
	end)
end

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

-- the carried body's joints by name (AnimationConstraint or Motor6D), except the root joint
local function jointsOf(character: Model): { [string]: any }
	local joints = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) and d.Name ~= "Root" and d.Name ~= "RootJoint" then
			joints[d.Name] = d
		end
	end
	return joints
end

-- where a let-go body stands: in front of the carrier (SetDownAhead, x their size), facing them, feet on the ground
-- the carrier stands on (hip: the carrier's HipHeight before a pose raised it)
local function standSpot(carrier: Model, target: Model, hip: number?): CFrame
	local carrierRoot = rootOf(carrier)
	local targetRoot = rootOf(target)
	local carrierHumanoid = carrier:FindFirstChildOfClass("Humanoid")
	local targetHumanoid = target:FindFirstChildOfClass("Humanoid")
	local ground = carrierRoot.Position.Y
		- ((hip or (carrierHumanoid and carrierHumanoid.HipHeight) or 2) + carrierRoot.Size.Y / 2)
	local y = ground + (if targetHumanoid then targetHumanoid.HipHeight else 2) + targetRoot.Size.Y / 2
	local spot = carrierRoot.CFrame * CFrame.new(0, 0, -G.SetDownAhead * carrier:GetScale())
	local at = Vector3.new(spot.Position.X, y, spot.Position.Z)
	return CFrame.lookAt(at, Vector3.new(carrierRoot.Position.X, y, carrierRoot.Position.Z))
end

local function unpose(entry: Saved)
	for _, joint in entry.joints do
		if joint.Parent then
			joint.Transform = CFrame.identity
		end
	end
end

-- the part a carried body is welded to, and the weld's C0 for the hold: the carrier's UpperTorso for poses held in the
-- arms (CarryPoses Torso = true: the body moves with the arms when the walk animation bobs the torso), else the
-- HumanoidRootPart. The pose's offset is for a normal-size carrier: it grows / shrinks with the carrier's scale (Admin
-- Size), so the body stays in the hands (Brice, 2026-10-14: "when enlarged ... they dont appear in ur hand")
local function holdFrame(carrier: Model, pose: any): (BasePart, CFrame)
	local root = rootOf(carrier)
	local lower = carrier:FindFirstChild("LowerTorso")
	local upper = carrier:FindFirstChild("UpperTorso")
	local offset = pose.Offset.Rotation + pose.Offset.Position * carrier:GetScale()
	if pose.Torso and lower and upper and upper:IsA("BasePart") then
		local a = root:FindFirstChild("RootRigAttachment") :: Attachment?
		local b = lower:FindFirstChild("RootRigAttachment") :: Attachment?
		local c = lower:FindFirstChild("WaistRigAttachment") :: Attachment?
		local d = upper:FindFirstChild("WaistRigAttachment") :: Attachment?
		if a and b and c and d then
			-- where the upper torso sits from the root part when standing still (every joint at rest)
			local rest = a.CFrame * b.CFrame:Inverse() * c.CFrame * d.CFrame:Inverse()
			return upper, rest:Inverse() * offset
		end
	end
	return root, offset
end

-- after a hold, those two can't grab each other for a moment (Brice: "only between those 2")
local function keepApart(a: Model, b: Model, seconds: number)
	local untilTime = os.clock() + seconds
	apart[a] = apart[a] or {}
	apart[a][b] = untilTime
	apart[b] = apart[b] or {}
	apart[b][a] = untilTime
end

local function keptApart(a: Model, b: Model): boolean
	local untilTime = apart[a] and apart[a][b]
	return untilTime ~= nil and os.clock() < untilTime
end

local function forgetApart(character: Model)
	apart[character] = nil
	for _, others in apart do
		others[character] = nil
	end
end
Carry.forgetApart = forgetApart -- (Studio tests)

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
		return "busy" -- burning in the lava: about to die
	end
	if os.clock() - (lastLetGo[carrier] or -math.huge) < G.Cooldown then
		return "cooldown"
	end
	if (target:GetAttribute("ProtectedUntil") or 0) > now() or target:FindFirstChildOfClass("ForceField") then
		return "protected" -- (the spawn bubble: G.SpawnProtection)
	end
	if keptApart(carrier, target) then
		return "apart"
	end
	-- (Admin Size: the same reach rule as the client's, roots compared as if on one floor, a big carrier reaches farther)
	local carrierScale = carrier:GetScale()
	local gap = rootOf(target).Position - rootOf(carrier).Position + Vector3.new(0, 3 * (carrierScale - target:GetScale()), 0)
	if gap.Magnitude > G.ServerRange * math.max(1, carrierScale) then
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
	local part0, hold = holdFrame(carrier, pose)
	local entry: Saved = {
		parts = {},
		weld = nil :: any,
		hold = hold,
		pose = poseName,
		joints = jointsOf(target),
		token = token,
	}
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
		carrierHumanoid.HipHeight += pose.CarrierHip * carrier:GetScale()
	end
	-- the weld starts where the target stands: the clients glide the body into the arms (GrabAt), the server puts it
	-- there for good after PullIn
	local from = part0.CFrame:ToObjectSpace(targetRoot.CFrame)
	local weld = Instance.new("Weld")
	weld.Name = "CarryWeld"
	weld.Part0 = part0
	weld.Part1 = targetRoot
	weld.C0 = from
	weld:SetAttribute("From", from)
	weld:SetAttribute("Hold", hold)
	weld.Parent = part0
	entry.weld = weld
	local carrierPlayer = Players:GetPlayerFromCharacter(carrier)
	pcall(carrierRoot.SetNetworkOwner, carrierRoot, carrierPlayer)

	carrying[carrier] = target
	carriedBy[target] = carrier
	saved[target] = entry
	carrier:SetAttribute("Carrying", target.Name)
	carrier:SetAttribute("CarryPose", poseName)
	carrier:SetAttribute("GrabAt", now())
	target:SetAttribute("Carried", true)
	target:SetAttribute("CarriedPose", poseName)
	target:SetAttribute("CarriedUntil", now() + G.MaxSeconds)
	fx:FireAllClients("Grab", target)
	grabbedEvent:Fire(carrier, target)
	Trolls.blame(target, carrier) -- (dying in your arms, or dropped onto something deadly, is a Troll for you)

	local mine = token
	task.delay(G.PullIn, function()
		if saved[target] == entry and not entry.throwing and not entry.downAt then
			weld.C0 = hold
		end
	end)
	task.delay(G.MaxSeconds, function()
		local s = saved[target]
		if s and s.token == mine then
			Carry.letGo(carrier, "Timeout")
		end
	end)
	return true
end

-- let go of whoever `carrier` carries. how: "Throw" (right away, at `power` 0..1; nil = the farthest; players throw
-- with Carry.throw), "Drop" (carrier fell / got hit: the carried player drops limp), "SetDown" (Carry.setDown: on
-- their feet in front, like "Escape" / "Timeout" without the extras), "Escape", "Timeout", "Gone"
-- (someone left or died)
function Carry.letGo(carrier: Model, how: string, power: number?)
	local poseName = carrier:GetAttribute("CarryPose")
	local target = carrying[carrier]
	if not target then
		return
	end
	local entry = saved[target]
	carrying[carrier] = nil
	carriedBy[target] = nil
	saved[target] = nil
	lastLetGo[carrier] = os.clock()
	if how ~= "Escape" then
		-- (not after an Escape: you can grab them back at once for payback, Brice 2026-10-15; they can't grab you
		-- anyway while you're protected)
		keepApart(carrier, target, if how == "SetDown" then G.SetDownPairCooldown else G.PairCooldown)
	end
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
	carrier:SetAttribute("SetDownAt", nil)
	target:SetAttribute("SetDownAt", nil)
	target:SetAttribute("Carried", nil)
	target:SetAttribute("CarriedPose", nil)
	target:SetAttribute("CarriedUntil", nil)
	local targetHumanoid = target:FindFirstChildOfClass("Humanoid")
	if not alive(target) or not targetHumanoid then
		if entry then
			unpose(entry)
		end
		return
	end
	targetHumanoid.PlatformStand = false

	-- a throw or a drop goes limp from the pose the body was carried in: the joints let go before the pose is cleared
	if how == "Throw" and alive(carrier) then
		keepBodiesApart(carrier, target)
		-- the weld goes now, the flight starts on the next frame: every screen has the body loose before it moves off
		-- (flung in the same frame, the thrower's own game could still have it welded on while it flew away)
		task.spawn(function()
			RunService.Heartbeat:Wait()
			if target.Parent and not carriedBy[target] then
				Throw.launch(target, carrier, power, CarryPoses.get(poseName).Lead)
			end
			if entry then
				unpose(entry)
			end
		end)
		return
	end
	if how == "Drop" then
		keepBodiesApart(carrier, target)
		Ragdoll.start(target, { Settle = true, MinTime = GameConfig.Falls.MinTime, MaxTime = 6 })
		launch(target, Vector3.new(0, 20, 0))
		if entry then
			unpose(entry)
		end
		return
	end
	if entry then
		unpose(entry)
	end
	-- put them back on their feet in front of the carrier, facing them
	local targetRoot = rootOf(target)
	if alive(carrier) then
		targetRoot.CFrame = standSpot(carrier, target, entry and entry.hip)
	end
	targetRoot.AssemblyLinearVelocity = Vector3.zero
	targetRoot.AssemblyAngularVelocity = Vector3.zero
	giveBody(target)
	Trolls.freed(target) -- (back on their feet)
	if how == "Escape" then
		-- safe for a while (G.EscapeProtection): set before the Fx, which pops the locks around them
		local safeUntil = now() + G.EscapeProtection
		target:SetAttribute("ProtectedUntil", math.max(target:GetAttribute("ProtectedUntil") or 0, safeUntil))
		fx:FireAllClients("Escape", target)
		-- (the carrier stays on their feet, so you can get payback on them: Brice, 2026-10-15; it knocked them over before)
	end
end

-- throw what `carrier` carries: a short swing first (the arms and the body swing up and forward: every client draws
-- ThrowAt, the server moves the body to where the swing ends), then the body flies from there. power 0..1 = how long
-- the button was held (nil = the farthest throw)
function Carry.throw(carrier: Model, power: number?)
	local target = carrying[carrier]
	local entry = target and saved[target]
	if not target or not entry or entry.throwing or entry.downAt then
		return
	end
	entry.throwing = true
	carrier:SetAttribute("ThrowAt", now())
	entry.weld.C0 = CFrame.new(T.SwingMove * carrier:GetScale()) * entry.hold
	task.delay(T.Swing, function()
		if saved[target] == entry then
			Carry.letGo(carrier, "Throw", power)
		end
	end)
end

-- SET DOWN: what `carrier` carries glides from the arms to standing in front of them (every client draws it from
-- SetDownAt and the weld's Down: Troll.local holdBody), then it's let go on its feet, not limp
function Carry.setDown(carrier: Model)
	local target = carrying[carrier]
	local entry = target and saved[target]
	if not target or not entry or entry.throwing or entry.downAt or not alive(carrier) then
		return
	end
	local part0 = entry.weld.Part0
	if not part0 then
		return
	end
	local at = now()
	entry.downAt = at
	local down = part0.CFrame:ToObjectSpace(standSpot(carrier, target, entry.hip))
	entry.weld:SetAttribute("Down", down)
	carrier:SetAttribute("SetDownAt", at)
	target:SetAttribute("SetDownAt", at)
	task.delay(G.SetDown + 0.03, function() -- (+ a moment: every client's glide ends before the body lets go; was + 0.1)
		if saved[target] == entry then
			entry.weld.C0 = down
			Carry.letGo(carrier, "SetDown")
		end
	end)
end

-- let go of `character` if someone carries them (before something else moves or ragdolls them)
function Carry.free(character: Model, how: string?)
	local carrier = carriedBy[character]
	if carrier then
		Carry.letGo(carrier, how or "Drop")
	end
end

-- a held player uses one of their escapes (bought) to get out; false if they aren't held or have none
local function spendEscape(player: Player): boolean
	local character = player.Character
	local carrier = character and carriedBy[character]
	local escapes = player:GetAttribute("Escapes") or 0
	if not carrier or escapes <= 0 then
		return false
	end
	player:SetAttribute("Escapes", escapes - 1)
	Carry.letGo(carrier, "Escape")
	return true
end

local function throttled(player: Player): boolean
	local t = os.clock()
	if t - (lastRequest[player] or 0) < 0.15 then
		return true
	end
	lastRequest[player] = t
	return false
end

-- the spawn bubble (a ForceField + ProtectedUntil): a player dropped in from the top stays safe while limp from the
-- drop and S.SafeAfterUp after standing up (S.SafeMax at most); a dummy, or a drop that never went limp, G.SpawnProtection
local function protectSpawn(character: Model, dropped: boolean)
	local bubble = Instance.new("ForceField")
	bubble.Name = "SpawnBubble"
	bubble.Visible = false -- (it still protects; Brice, 2026-10-20: "make it disappear, but still function ... dont wanna
	-- see the ugly blue")
	bubble.Parent = character
	local function endIn(seconds: number)
		character:SetAttribute("ProtectedUntil", now() + seconds)
		task.delay(seconds, function()
			bubble:Destroy()
		end)
	end
	if not dropped then
		endIn(G.SpawnProtection)
		return
	end
	character:SetAttribute("ProtectedUntil", now() + S.SafeMax)
	task.spawn(function()
		local started = os.clock()
		local wasLimp = false
		while bubble.Parent and character.Parent and os.clock() - started < S.SafeMax do
			if Ragdoll.isRagdolled(character) then
				wasLimp = true
			elseif wasLimp then
				endIn(S.SafeAfterUp) -- (stood up)
				return
			elseif os.clock() - started > 3 then
				endIn(G.SpawnProtection) -- (the drop never went limp)
				return
			end
			task.wait(0.1)
		end
		bubble:Destroy()
	end)
end

-- every spawn drops in limp from just under the top room, down the middle of the tower, onto the SpawnLocation
local function dropIn(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	while root and not character:IsDescendantOf(workspace) and player.Character == character do
		task.wait()
	end
	local base = workspace:FindFirstChild("Base")
	local spawn = base and base:FindFirstChild("SpawnLocation")
	if not root or player.Character ~= character or not (spawn and spawn:IsA("BasePart")) then
		return
	end
	local angle, reach = math.random() * 2 * math.pi, math.sqrt(math.random()) * S.Spread
	local at = Vector3.new(spawn.Position.X + math.cos(angle) * reach, S.DropHeight, spawn.Position.Z + math.sin(angle) * reach)
	character:PivotTo(CFrame.new(at) * CFrame.Angles(0, math.random() * 2 * math.pi, 0))
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait()
	if player.Character == character then
		Ragdoll.start(character, { Settle = true, MinTime = F.MinTime, MaxTime = F.MaxTime, Owner = player })
	end
end

local function onCharacter(character: Model)
	character:AddTag("TrollCharacter")
	local player = Players:GetPlayerFromCharacter(character)
	protectSpawn(character, player ~= nil and S.Drop)
	if player and S.Drop then
		task.spawn(dropIn, player, character)
	end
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
			lastSwing[character] = nil
			forgetApart(character)
		end
	end)
end

-- Studio tests: dummies are characters too
function Carry.addDummy(model: Model)
	model:AddTag("Dummy")
	onCharacter(model)
	Carry.unprotect(model)
end

-- Studio tests: no spawn bubble, so they can be grabbed right away
function Carry.unprotect(character: Model)
	character:SetAttribute("ProtectedUntil", nil)
	for _, child in character:GetChildren() do
		if child:IsA("ForceField") then
			child:Destroy()
		end
	end
end

-- a held body is welded to its carrier, so the carrier's game moves both (needed: the carrier walks them to the edge).
-- An exploiter's game could teleport the pair anywhere (code review 2026-10-18), so the server watches every carrier:
-- moving sideways faster than TELEPORT_SPEED (over a TELEPORT_CHECK window; the magic carpet flies 80) drops the body
-- where the carrier was a moment ago.
local TELEPORT_SPEED = 150
local TELEPORT_CHECK = 0.25
local function watchCarriers()
	local last: { [Model]: { at: number, pos: Vector3 } } = {}
	while true do
		task.wait(TELEPORT_CHECK)
		local now = os.clock()
		for carrier in last do
			if not carrying[carrier] then
				last[carrier] = nil
			end
		end
		for carrier in carrying do
			local root = carrier:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				local was = last[carrier]
				if was then
					local moved = (root.Position - was.pos) * Vector3.new(1, 0, 1)
					if moved.Magnitude / math.max(now - was.at, 1e-3) > TELEPORT_SPEED then
						local target = carrying[carrier]
						Carry.letGo(carrier, "Drop")
						if target and target.Parent then
							target:PivotTo(CFrame.new(was.pos) * target:GetPivot().Rotation)
						end
						last[carrier] = nil
						continue
					end
				end
				last[carrier] = { at = now, pos = root.Position }
			end
		end
	end
end

function Carry.Start()
	task.spawn(watchCarriers)
	-- one spawn bubble, ours (G.SpawnProtection): a SpawnLocation's own lasts its Duration (it was 10 s while the
	-- protection was 4 s: grabbable inside the bubble)
	for _, d in workspace:GetDescendants() do
		if d:IsA("SpawnLocation") then
			d.Duration = 0
		end
	end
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

	-- the server poses carried bodies too (the clients' pose on the same server-time clock): a throw or a drop then
	-- goes limp from the pose everyone saw instead of snapping out of the standing pose
	RunService.PreSimulation:Connect(function()
		local t = now()
		for target in carriedBy do
			local entry = saved[target]
			if entry then
				-- (setting down: the held pose eases to standing over SetDown)
				local out = if entry.downAt then math.clamp((t - entry.downAt) / G.SetDown, 0, 1) else 0
				for name, cf in CarryPoses.transforms(CarryPoses.get(entry.pose).Target(t)) do
					local joint = entry.joints[name]
					if joint and joint.Parent then
						joint.Transform = if out > 0 then cf:Lerp(CFrame.identity, out) else cf
					end
				end
			end
		end
	end)

	-- a click: both arms swing out (GrabAt); `target` (the nearest player the client saw, or nil) is grabbed if allowed
	Remotes.event("Grab").OnServerEvent:Connect(function(player, target)
		local character = player.Character
		if not character or not alive(character) or carrying[character] or carriedBy[character] then
			return
		end
		if Ragdoll.isRagdolled(character) or os.clock() - (lastSwing[character] or 0) < G.SwingCooldown * 0.8 then
			return
		end
		local tool = character:FindFirstChildOfClass("Tool")
		if character:GetAttribute("Balloons") or (tool and not tool:GetAttribute("CanGrab")) then
			return -- (hands full: floating on the group room's balloons, riding the carpet, or holding the swatter;
			-- the grapple hook and the coils leave a hand free: Brice, 2026-10-13)
		end
		lastSwing[character] = os.clock()
		if typeof(target) == "Instance" and target:IsA("Model") then
			local why = refusal(character, target)
			if why == nil then
				Carry.grab(character, target)
				return
			elseif why == "apart" then
				Remotes.notify(player, "Wait a moment before grabbing them again!", "error")
			end
		end
		character:SetAttribute("GrabAt", now()) -- a swing at nobody
	end)

	Remotes.event("Throw").OnServerEvent:Connect(function(player, power)
		if throttled(player) then
			return
		end
		local character = player.Character
		if not character or not carrying[character] then
			return
		end
		-- the client says how long the button was held; the throw goes where the character faces (the server's view)
		local p = if typeof(power) == "number" and power == power then math.clamp(power, 0, 1) else 1
		Carry.throw(character, p)
	end)

	-- SET DOWN (E / ButtonX / the phone button): back on their feet in front of you, not limp
	Remotes.event("SetDown").OnServerEvent:Connect(function(player)
		if throttled(player) then
			return
		end
		local character = player.Character
		if character and carrying[character] and not Ragdoll.isRagdolled(character) then
			Carry.setDown(character)
		end
	end)

	-- the ESCAPE button: an escape bought earlier, else buy one (Shared/ShopItems Escape, 19 R$; Studio: a free test
	-- while the product Id is 0); it's used as soon as it's granted
	-- how = "Cash": pay with $Trolls instead (GameConfig.Trolls.EscapeCash; Brice, 2026-10-19), from the held button or
	-- the Shop (not held: kept for later). Server only: the balance is the player attribute Cash, set only here and by
	-- Server/Trolls; never before the save has loaded.
	Remotes.event("Escape").OnServerEvent:Connect(function(player, how)
		if throttled(player) then
			return
		end
		local character = player.Character
		local held = character ~= nil and carriedBy[character] ~= nil
		if how == "Cash" then
			if held and spendEscape(player) then
				return -- (one saved up already: that one first)
			end
			local cost = GameConfig.Trolls.EscapeCash
			local cash = player:GetAttribute("Cash") or 0
			if not Saves.isLoaded(player) or cash < cost then
				Remotes.notify(player, "Need " .. Money.text(cost - cash) .. " more", "error")
				return
			end
			player:SetAttribute("Cash", cash - cost)
			player:SetAttribute("Escapes", (player:GetAttribute("Escapes") or 0) + 1)
			if not (held and spendEscape(player)) then
				Remotes.notify(player, "Bought an Escape for " .. Money.text(cost) .. "!")
			end
			return
		end
		if not held or spendEscape(player) then
			return
		end
		local shopUse = ServerStorage:WaitForChild("ShopUse", 5) :: BindableEvent?
		if shopUse then
			shopUse:Fire(player, "Escape")
		end
	end)
	task.spawn(function()
		local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
		granted.Event:Connect(function(player: Player, key: string, item, credited: boolean?)
			if item and item.Kind == "Product" and item.Escapes then -- (Escape, Escape20)
				if not credited then -- (a bought one is already added and saved: Saves.creditPurchase)
					player:SetAttribute("Escapes", (player:GetAttribute("Escapes") or 0) + item.Escapes)
				end
				if key == "Escape" then
					spendEscape(player) -- (still held: out now; else it's kept for next time)
				end
			end
		end)
	end)
end

return Carry
