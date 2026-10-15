-- Held items on your screen (Server/Items.server.luau owns them): the fly swatter and the grapple hook. Their Tools
-- activate only from the game's click / tap / R2 (Troll.local calls Activate instead of grabbing).
-- Swatter: tells the server and swings your arm at once (SwingAt: the time the server uses too); every
-- Swatter.Cooldown, hit or miss; the one you just hit is skipped until the Tool's LastHitSafeUntil (the server's: until
-- they could get up, plus a second). The whole swatter hits,
-- handle and net (Brice, 2026-10-14): during the sweep (Swatter.HitWindow) your game checks the Tool's HitBox (along all of it) where your
-- swinging arm really has it, after each physics step, and reports the first player inside it; the server checks it.
-- The frying pan the same, slammed down from overhead (Tool attribute Swing "Slam"), from its HitFrom to HitUntil.
-- Grapple: aims where you click / tap (gamepad: the screen's middle), GameConfig.Grapple.Range from you. A player on
-- that line: the server yanks them to you, limp. Else the first solid thing on the way: the hook catches it and your
-- own game pulls you there (it simulates your body, like the carpet), stopping just off it (standing on top of a floor
-- you aimed at), with a hop up at the end. Nothing in range: the hook flies out and back. Every client draws
-- everyone's hook flying out on its rope (the gun's own hook hides meanwhile) from the server's Fx "Grapple"; yours is
-- drawn at once.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Sounds = require(ReplicatedStorage.Shared:WaitForChild("Sounds"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local useRemote = remotes:WaitForChild("UseItem") :: RemoteEvent
local fxRemote = remotes:WaitForChild("Fx") :: RemoteEvent

local S = GameConfig.Swatter
local R = GameConfig.Grapple
local BACK = 0.15 -- seconds for the hook to fly back to the gun
local ROPE_COLOR = Color3.fromRGB(40, 34, 30)
local player = Players.LocalPlayer

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function rootOf(character: Instance): BasePart?
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- aiming ------------------------------------------------------------------------------------------------------------
-- where you aim: the mouse, your last tap, or the screen's middle on a gamepad
local lastTap: Vector3? = nil
UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.Touch and not processed then
		lastTap = input.Position
	end
end)

local function aimRay(): Ray
	local camera = workspace.CurrentCamera
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch and lastTap then
		return camera:ScreenPointToRay(lastTap.X, lastTap.Y)
	elseif string.find(last.Name, "Gamepad") then
		local size = camera.ViewportSize
		return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	end
	local mouse = UserInputService:GetMouseLocation()
	return camera:ViewportPointToRay(mouse.X, mouse.Y)
end

-- someone the hook can catch (the server checks again): alive, not held, no spawn bubble
local function catchable(other: Instance, me: Model): boolean
	if other == me or not other:IsA("Model") or other:GetAttribute("Carried") or other:FindFirstChildOfClass("ForceField") then
		return false
	end
	if (other:GetAttribute("ProtectedUntil") or 0) > serverNow() then
		return false
	end
	local humanoid = other:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and rootOf(other) ~= nil
end

-- every hook out on its rope ----------------------------------------------------------------------------------------
type Shot = {
	muzzle: Attachment,
	gunHook: BasePart,
	hook: BasePart,
	turn: CFrame,
	point: Vector3,
	victim: Model?,
	at: number,
	travel: number,
	hold: number,
}
local shots: { [Model]: Shot } = {}

local function clearShot(character: Model)
	local shot = shots[character]
	if not shot then
		return
	end
	shots[character] = nil
	shot.hook:Destroy()
	shot.gunHook.Transparency = 0
end

local function grappleTool(character: Model): Tool?
	local tool = character:FindFirstChildOfClass("Tool")
	return if tool and tool:GetAttribute("Use") == "Grapple" then tool else nil
end

-- the hook leaves `character`'s gun at server time `at`, reaches `point` (or `victim`), stays `hold` seconds, comes back
local function shoot(character: Model, point: Vector3, victim: Model?, at: number, hold: number)
	clearShot(character)
	local tool = grappleTool(character)
	local handle = tool and tool:FindFirstChild("Handle")
	local muzzle = handle and handle:FindFirstChild("Muzzle")
	local gunHook = tool and tool:FindFirstChild("Grapple_Hook")
	if not tool or not handle or not muzzle or not muzzle:IsA("Attachment") or not gunHook or not gunHook:IsA("BasePart") then
		return
	end
	local hook = gunHook:Clone()
	hook:ClearAllChildren()
	hook.Name = "FlyingGrappleHook"
	hook.Anchored = true
	hook.CanCollide = false
	hook.CanQuery = false
	hook.CanTouch = false
	hook.Transparency = 0
	local ropeEnd = Instance.new("Attachment")
	ropeEnd.Parent = hook
	local rope = Instance.new("Beam")
	rope.Attachment0 = muzzle
	rope.Attachment1 = ropeEnd
	rope.Width0 = 0.14
	rope.Width1 = 0.14
	rope.FaceCamera = true
	rope.Segments = 1
	rope.Color = ColorSequence.new(ROPE_COLOR)
	rope.Parent = hook
	-- the hook's turn from the way the gun points (the model's front, -Z: Server/Items' Grip)
	local turn = ((handle :: BasePart).CFrame * tool.Grip):ToObjectSpace(gunHook.CFrame).Rotation
	hook.CFrame = gunHook.CFrame
	hook.Parent = workspace
	gunHook.Transparency = 1
	shots[character] = {
		muzzle = muzzle,
		gunHook = gunHook,
		hook = hook,
		turn = turn,
		point = point,
		victim = victim,
		at = at,
		travel = (point - muzzle.WorldPosition).Magnitude / R.HookSpeed,
		hold = hold,
	}
	-- the shot's whoosh, and a zip when it catches something (a wall / floor or a player: it holds on)
	Sounds.play("GrappleShot", muzzle)
	if hold > 0 then
		local shot = shots[character]
		task.delay(math.max(0, at + shot.travel - serverNow()), function()
			if shots[character] == shot then
				Sounds.play("GrappleZip", hook)
			end
		end)
	end
end

RunService.RenderStepped:Connect(function()
	local t = serverNow()
	for character, shot in shots do
		if not character.Parent or not shot.muzzle:IsDescendantOf(character) then
			clearShot(character) -- (dead, or the gun put away)
			continue
		end
		local from = shot.muzzle.WorldPosition
		local target = shot.point
		local victim = shot.victim
		if victim then
			local torso = victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("Torso") or rootOf(victim)
			if torso and torso:IsA("BasePart") then
				target = torso.Position
			end
		end
		local age = t - shot.at
		local position
		if age < shot.travel then
			position = from:Lerp(target, math.max(age, 0) / shot.travel)
		elseif age < shot.travel + shot.hold then
			position = target
		elseif age < shot.travel + shot.hold + BACK then
			position = target:Lerp(from, (age - shot.travel - shot.hold) / BACK)
		else
			clearShot(character)
			continue
		end
		local direction = target - from
		local facing = if direction.Magnitude > 0.1 then CFrame.lookAt(position, position + direction) else CFrame.new(position)
		shot.hook.CFrame = facing * shot.turn
	end
end)

fxRemote.OnClientEvent:Connect(function(kind: string, character: Instance?, _how: any, point: any, victim: any, at: any, hold: any)
	if kind ~= "Grapple" or typeof(character) ~= "Instance" or not character:IsA("Model") or character == player.Character then
		return -- (yours is drawn as you shoot)
	end
	if typeof(point) ~= "Vector3" or typeof(at) ~= "number" or typeof(hold) ~= "number" then
		return
	end
	shoot(character, point, if typeof(victim) == "Instance" and victim:IsA("Model") then victim else nil, at, hold)
end)

-- your pull to a wall or floor --------------------------------------------------------------------------------------
type Pull = {
	character: Model,
	humanoid: Humanoid,
	root: BasePart,
	target: Vector3,
	from: number, -- server time the hook catches
	hold: number,
	limp: boolean, -- fired while limp: the server gets you up when it catches; wait a moment for that
	attachment: Attachment?,
	velocity: LinearVelocity?,
}
local pull: Pull? = nil

local function endPull(arrived: boolean)
	local p = pull
	if not p then
		return
	end
	pull = nil
	if p.velocity then
		p.velocity:Destroy()
	end
	if p.attachment then
		p.attachment:Destroy()
	end
	if p.character.Parent then
		p.character:SetAttribute("GrapplePull", nil)
	end
	local shot = shots[p.character]
	if shot then
		shot.hold = math.min(shot.hold, math.max(0, serverNow() - shot.at - shot.travel)) -- the hook lets go now
	end
	if arrived and p.root.Parent then
		p.root.AssemblyLinearVelocity = p.root.AssemblyLinearVelocity * 0.3 + Vector3.new(0, R.Hop, 0)
	end
end

RunService.PreSimulation:Connect(function()
	local p = pull
	if not p then
		return
	end
	local character = p.character
	if
		character ~= player.Character
		or not character.Parent
		or p.humanoid.Health <= 0
		or character:GetAttribute("Carried")
	then
		endPull(false)
		return
	end
	local t = serverNow()
	if Ragdoll.isRagdolled(character) then
		if p.limp and t < p.from + 0.8 then
			return -- (still limp: the server's getting you up)
		end
		endPull(false)
		return
	end
	if t < p.from then
		return -- the hook is still flying out
	end
	local velocity = p.velocity
	if not velocity then
		local attachment = Instance.new("Attachment")
		attachment.Name = "GrapplePull"
		attachment.Parent = p.root
		velocity = Instance.new("LinearVelocity")
		velocity.Name = "GrapplePull"
		velocity.Attachment0 = attachment
		velocity.RelativeTo = Enum.ActuatorRelativeTo.World
		velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		velocity.MaxForce = R.Force
		velocity.Parent = p.root
		p.attachment, p.velocity = attachment, velocity
		p.humanoid:ChangeState(Enum.HumanoidStateType.Freefall) -- (off the ground)
	end
	local offset = p.target - p.root.Position
	if offset.Magnitude < 2 or t > p.from + p.hold then
		endPull(true)
		return
	end
	velocity.VectorVelocity = offset.Unit * math.min(R.Pull, offset.Magnitude * 12) -- (easing in over the last studs)
end)

-- using them ----------------------------------------------------------------------------------------------------------
local lastUse = 0
local lastWait = 0 -- (what the last grapple shot makes you wait: a miss the normal Cooldown, a catch the tool's own)

local swing: { tool: Tool, at: number }? = nil

local function swat(tool: Tool, me: Model)
	if os.clock() - lastUse < S.Cooldown then
		return
	end
	lastUse = os.clock()
	local at = serverNow()
	me:SetAttribute("SwingAt", at) -- (your arm swings now; the server sets the same time for everyone)
	me:SetAttribute("SwingKind", tool:GetAttribute("Swing") or "Swat") -- (the frying pan: "Slam")
	useRemote:FireServer(tool.Name, at)
	swing = { tool = tool, at = at }
end

-- the swatter during the sweep: the first player inside its HitBox (the arm's swing is posed before physics:
-- Troll.local, PreSimulation, so after it the box is where the swing put it)
local inBox = OverlapParams.new()
inBox.FilterType = Enum.RaycastFilterType.Include
local function characterOf(part: Instance): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model and not CollectionService:HasTag(model, "TrollCharacter") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	return model
end
RunService.PostSimulation:Connect(function()
	local current = swing
	if not current then
		return
	end
	local me = player.Character
	local box = current.tool:FindFirstChild("HitBox")
	local untilAt = current.at + (current.tool:GetAttribute("HitUntil") or S.HitWindow) -- (the frying pan's own)
	if not me or current.tool.Parent ~= me or not box or not box:IsA("BasePart") or serverNow() > untilAt then
		swing = nil
		return
	end
	if serverNow() < current.at + (current.tool:GetAttribute("HitFrom") or 0) then
		return -- (the frying pan going up: it only hits on the way down)
	end
	local others = {}
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if character ~= me then
			table.insert(others, character)
		end
	end
	inBox.FilterDescendantsInstances = others
	for _, part in workspace:GetPartBoundsInBox(box.CFrame, box.Size, inBox) do
		local victim = characterOf(part)
		local safe = victim ~= nil
			and current.tool:GetAttribute("LastHit") == victim.Name
			and serverNow() < (current.tool:GetAttribute("LastHitSafeUntil") or 0)
		if victim and not safe and catchable(victim, me) then
			swing = nil
			useRemote:FireServer(current.tool.Name, current.at, "Hit", nil, victim)
			-- its sound now, not after the server's answer (Sounds.hit; Sfx.local then skips the server's)
			victim:SetAttribute("HitHeardAt", os.clock())
			Sounds.hit(current.tool:GetAttribute("HitText"),
				victim:FindFirstChild("UpperTorso") or victim:FindFirstChild("Torso") or victim:FindFirstChild("HumanoidRootPart"))
			return
		end
	end
end)

local solid = RaycastParams.new()
solid.FilterType = Enum.RaycastFilterType.Exclude
solid.RespectCanCollide = true

local function grapple(tool: Tool, me: Model, root: BasePart, humanoid: Humanoid)
	-- (a tool can carry its own reach and wait: the playtime hall's rusty grapple, Tool attributes Range / Cooldown)
	local range = tool:GetAttribute("Range") or R.Range
	if os.clock() - lastUse < lastWait or pull then
		return
	end
	local limp = Ragdoll.isRagdolled(me) -- (limp: walls and floors only, no yanking players)
	local ray = aimRay()
	local characters = CollectionService:GetTagged("TrollCharacter")
	solid.FilterDescendantsInstances = characters -- (players never block the hook; you're one of them)
	-- what you aim at: the first solid thing along the aim
	local reach = range + (ray.Origin - root.Position).Magnitude
	local seen = workspace:Raycast(ray.Origin, ray.Direction * reach, solid)
	local aim = if seen then seen.Position else ray.Origin + ray.Direction * reach
	-- a player on (close to) the aim line, before that, in range and in sight of you
	local victim: Model? = nil
	local nearest = if seen then seen.Distance + 2 else reach
	for _, other in characters do
		if limp or not catchable(other, me) then
			continue
		end
		local position = (rootOf(other) :: BasePart).Position
		local along = (position - ray.Origin):Dot(ray.Direction)
		local off = (ray.Origin + ray.Direction * along - position).Magnitude
		if along > 0 and along < nearest and off < 3.5 and (position - root.Position).Magnitude <= range then
			if not workspace:Raycast(root.Position, position - root.Position, solid) then
				victim, nearest = other :: Model, along
			end
		end
	end
	local kind, point, normal = "Miss", Vector3.zero, Vector3.yAxis
	if victim then
		kind, point = "Player", (rootOf(victim) :: BasePart).Position
	else
		local direction = aim - root.Position
		if direction.Magnitude < 0.5 then
			return
		end
		local hit = workspace:Raycast(root.Position, direction.Unit * range, solid)
		if hit then
			kind, point, normal = "Wall", hit.Position, hit.Normal
		else
			point = root.Position + direction.Unit * range
		end
	end
	lastUse = os.clock()
	-- (the rusty grapple's 5 s only after it caught something; a miss: the normal wait. Brice, 2026-10-14)
	lastWait = if kind == "Miss" then R.Cooldown else (tool:GetAttribute("Cooldown") or R.Cooldown)
	local at = serverNow()
	local offset = point - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	if flat.Magnitude > 0.5 and not limp then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat) -- face it
	end
	local travel = offset.Magnitude / R.HookSpeed
	local hold = 0
	if kind == "Player" then
		hold = R.YankTime + flat.Magnitude / R.YankSpeed
	elseif kind == "Wall" then
		hold = math.min(offset.Magnitude / R.Pull + 0.3, R.MaxPull)
	end
	me:SetAttribute("GrappleAt", at) -- (your arm points at it now; the server sets the same for everyone)
	me:SetAttribute("GrappleTo", point)
	me:SetAttribute("GrappleFor", travel + hold)
	useRemote:FireServer(tool.Name, at, kind, point, victim)
	shoot(me, point, victim, at, hold)
	if kind == "Wall" then
		-- stop just off what it caught: standing on top of a floor, else a little out from the wall
		local target = if normal.Y > 0.6 then point + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.2, 0) else point + normal * 2
		me:SetAttribute("GrapplePull", true) -- (not a fall: Falls.local)
		pull = { character = me, humanoid = humanoid, root = root, target = target, from = at + travel, hold = hold, limp = limp }
	end
end

local function hookTool(tool: Instance)
	if not tool:IsA("Tool") or not tool:GetAttribute("Use") or tool:GetAttribute("Hooked") then
		return
	end
	tool:SetAttribute("Hooked", true) -- (on this client only)
	tool.Activated:Connect(function()
		local me = player.Character
		local humanoid = me and me:FindFirstChildOfClass("Humanoid")
		local root = me and rootOf(me)
		if not me or tool.Parent ~= me or not humanoid or humanoid.Health <= 0 or not root then
			return
		end
		if me:GetAttribute("Carried") or me:GetAttribute("Carrying") then
			return
		end
		if Ragdoll.isRagdolled(me) and tool:GetAttribute("Use") ~= "Grapple" then
			return -- (limp: only a grapple works, to save yourself)
		end
		if tool:GetAttribute("Use") == "Swat" then
			swat(tool, me)
		else
			grapple(tool, me, root, humanoid)
		end
	end)
end

local function watch(container: Instance)
	for _, child in container:GetChildren() do
		hookTool(child)
	end
	container.ChildAdded:Connect(hookTool)
end

player.CharacterAdded:Connect(function(character)
	endPull(false)
	watch(character)
end)
if player.Character then
	watch(player.Character)
end
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then
		watch(child)
	end
end)
local backpack = player:FindFirstChildOfClass("Backpack")
if backpack then
	watch(backpack)
end
