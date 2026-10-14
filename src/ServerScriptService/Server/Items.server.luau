-- The held items sold on pedestals (Shared/ShopItems FlySwatter, GrappleHook, SpeedCoil, JumpCoil: passes, Equip): an
-- owner takes
-- one from its pedestal (the shop fires ServerStorage.ItemTake) straight into their hand, a hotbar Tool kept until they
-- die. The Tools are made from their models (ServerStorage.Art: origin = where the hand holds it) and only activate
-- from the game's own click / tap / R2 (ManualActivationOnly: Troll.local calls Activate instead of grabbing).
-- Using one: the client fires UseItem(toolName, at, ...); the server checks the Tool is held, owned, and the cooldown:
--   Swat (GameConfig.Swatter): every client swings your arm in a slap from right to left (SwingAt / SwingKind "Swat");
--     as it sweeps across, whoever is closest in front or beside you within Range is knocked a few studs away and to
--     your left, limp (Throw.fly; "SWAT!"). A hit: no more slaps until they could get up + Swatter.AfterGetUp (Tool
--     attribute HitReadyAt, server time; Brice: not abused by it). Not the grapple's yank (Brice took that back).
--   Grapple (GameConfig.Grapple; UseItem(name, at, kind, point, victim)): kind "Wall" (the hook caught something
--     solid: your own game pulls you there; the server only marks you Grappling so falls don't count, and shows it to
--     everyone), "Miss" (nothing in range: out and back) or "Player" (checked here: in range, in sight, not bubbled or
--     held; when the hook reaches them they fly limp to land in front of you: Throw.fly). Every client draws the hook
--     and rope (Fx "Grapple"; StarterPlayerScripts/Items.local.luau); character attributes GrappleAt / GrappleTo /
--     GrappleFor point your arm at it (Troll.local).
--   Speed Coil / Jump Coil (GameConfig.SpeedCoil / JumpCoil; Roblox's classic coil mesh, red / blue): worn around
--     your right arm (Brice, 2026-10-13: "the coil should cover the entire arm like the arm is wearing it not hold
--     it"): a Tool with no Handle (so no arm-out hold pose), its coil a sleeve on the upper arm and one on the lower
--     arm + hand (it bends at the elbow); out, you run faster / jump higher; put away, back to normal. Clicks grab.
-- Grabbed, grabbing or limp: the item goes back to your hotbar.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local ShopItems = require(ReplicatedStorage.Shared.ShopItems)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)

local S = GameConfig.Swatter
local StarterPlayer = game:GetService("StarterPlayer")
-- a coil's boost while it's in your hand: humanoid property -> value (GameConfig), and the normal value it goes back to
local BOOSTS = {
	SpeedCoil = { WalkSpeed = { GameConfig.SpeedCoil.WalkSpeed, StarterPlayer.CharacterWalkSpeed } },
	JumpCoil = { JumpHeight = { GameConfig.JumpCoil.JumpHeight, StarterPlayer.CharacterJumpHeight } },
}
local R = GameConfig.Grapple

-- each item: its model's main part (the Tool's Handle), how it's used, and how the model sits in the hand (Hold: its
-- turn from "front -Z along where the arm points, top +Y up"; the swatter is held out at 45 degrees with its flat side
-- facing sideways, so the slap hits flat and reaches further)
local ITEMS = {
	FlySwatter = {
		Handle = "Swatter_Body",
		Use = "Swat",
		Tip = "Slap players away",
		Hold = CFrame.Angles(math.rad(-45), 0, 0) * CFrame.Angles(0, math.rad(90), 0),
	},
	GrappleHook = {
		Handle = "Grapple_Body",
		Use = "Grapple",
		Tip = "Hook a wall to fly to it, or a player to pull them in",
		CanGrab = true, -- (a click near someone grabs them instead: Troll.local, Carry)
		SafeFall = true, -- (holding it, a big fall doesn't make you limp: grapple out of it; Brice, 2026-10-13)
	},
	SpeedCoil = { Handle = "Coil_Handle", Tip = "Run faster", CanGrab = true, Boost = "SpeedCoil", Wear = true },
	JumpCoil = { Handle = "Coil_Handle", Tip = "Jump higher", CanGrab = true, Boost = "JumpCoil", Wear = true },
}

local fx = Remotes.event("Fx")
-- how long until someone you hit can get up at the earliest (limp at least Throw.MinTime, then still for SettleHold +
-- GetUpDelay)
local GET_UP = GameConfig.Throw.MinTime + Ragdoll.Settings.SettleHold + Ragdoll.Settings.GetUpDelay
local lastUse: { [Player]: number } = {}
local grappleToken: { [Model]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function rootOf(character: Model): BasePart?
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function busy(character: Model): boolean
	return Ragdoll.isRagdolled(character)
		or character:GetAttribute("Carried") ~= nil
		or character:GetAttribute("Carrying") ~= nil
end

-- a worn coil: its main part (a classic coil mesh, its length along Z) cloned into a sleeve around each piece of the
-- right arm, welded on (R15: the upper arm, then the lower arm + hand; R6: the whole arm). Made on the first equip;
-- the sleeves stay in the Tool (they go to the hotbar with it and come back on the arm).
local function wear(tool: Tool, coil: BasePart, character: Model)
	if tool:FindFirstChild("Sleeve") then
		return
	end
	local upper = character:FindFirstChild("RightUpperArm") :: BasePart?
	local lower = character:FindFirstChild("RightLowerArm") :: BasePart?
	local hand = character:FindFirstChild("RightHand") :: BasePart?
	local whole = character:FindFirstChild("Right Arm") :: BasePart?
	-- each sleeve: the arm part it's on, its length, its middle's offset along the part (+Y = toward the shoulder)
	local pieces = {}
	if upper and lower then
		table.insert(pieces, { upper, upper.Size.Y, 0 })
		local reach = if hand then hand.Size.Y else 0
		table.insert(pieces, { lower, lower.Size.Y + reach, -reach / 2 })
	elseif whole then
		table.insert(pieces, { whole, whole.Size.Y, 0 })
	end
	local mesh = coil:FindFirstChildOfClass("SpecialMesh")
	for _, piece in pieces do
		local arm, length, offset = piece[1], piece[2], piece[3]
		local across = math.max(arm.Size.X, arm.Size.Z) * 1.55 -- (wide enough that the arm's corners stay inside)
		local sleeve = coil:Clone()
		sleeve.Name = "Sleeve"
		sleeve.Size = Vector3.new(across, across, length)
		local m = sleeve:FindFirstChildOfClass("SpecialMesh")
		if m and mesh then
			m.Scale = Vector3.new(mesh.Scale.X * across / coil.Size.X, mesh.Scale.Y * across / coil.Size.Y, mesh.Scale.Z * length / coil.Size.Z)
		end
		sleeve.CFrame = arm.CFrame * CFrame.new(0, offset, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		local weld = Instance.new("Weld")
		weld.Part0 = arm
		weld.Part1 = sleeve
		weld.C0 = CFrame.new(0, offset, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		weld.Parent = sleeve
		sleeve.Parent = tool
	end
end

-- the Tool, from the item's model: every piece welded to the main part, held where the model's origin is
local function makeTool(key: string): Tool?
	local item, def = ShopItems[key], ITEMS[key]
	local art = ServerStorage:FindFirstChild("Art") and ServerStorage.Art:FindFirstChild(item.Art)
	if not art then
		warn("[Items] no ServerStorage.Art." .. item.Art)
		return nil
	end
	local model = art:Clone() :: Model
	local handle = model:FindFirstChild(def.Handle)
	if not handle or not handle:IsA("BasePart") then
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = item.Name
	tool.CanBeDropped = false
	tool.RequiresHandle = not def.Wear
	tool.ManualActivationOnly = true
	tool.ToolTip = def.Tip
	tool:SetAttribute("Item", key)
	tool:SetAttribute("Use", def.Use)
	tool:SetAttribute("CanGrab", def.CanGrab)
	tool:SetAttribute("SafeFall", def.SafeFall) -- (Falls.local and Server/Ragdolls skip fall ragdolls)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			if part ~= handle then
				local weld = Instance.new("Weld") -- (its offset written down: a WeldConstraint records it only when it turns on)
				weld.Part0 = handle
				weld.Part1 = part
				weld.C0 = handle.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
			end
		end
	end
	-- Roblox puts the Handle at RightGripAttachment * Grip:Inverse(): the model's origin goes in the hand, its front
	-- (-Z) where the arm points, its top (+Y) up (the hold animation holds the arm out in front), turned by Hold
	tool.Grip = ((def.Hold or CFrame.identity) * model:GetPivot():ToObjectSpace(handle.CFrame)):Inverse()
	local hook = model:FindFirstChild("Grapple_Hook")
	if hook and hook:IsA("BasePart") then
		local muzzle = Instance.new("Attachment") -- the rope leaves from here (where the hook sits)
		muzzle.Name = "Muzzle"
		muzzle.CFrame = handle.CFrame:ToObjectSpace(hook.CFrame)
		muzzle.Parent = handle
	end
	if def.Wear then
		-- worn, not held: no Handle; the coil goes on the arm when it comes out
		handle.Parent = nil
		model:Destroy()
		tool.Equipped:Connect(function()
			local character = tool.Parent
			if character and character:IsA("Model") then
				wear(tool, handle, character)
			end
		end)
	else
		for _, child in model:GetChildren() do
			child.Parent = tool
		end
		handle.Name = "Handle"
		model:Destroy()
	end
	local boost = def.Boost and BOOSTS[def.Boost]
	if boost then
		-- a coil: its boost while it's in your hand
		tool.Equipped:Connect(function()
			local humanoid = tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid")
			if humanoid then
				for property, values in boost do
					(humanoid :: any)[property] = values[1]
				end
			end
		end)
		tool.Unequipped:Connect(function()
			local backpack = tool.Parent
			local player = backpack and backpack:IsA("Backpack") and backpack.Parent
			local character = player and player:IsA("Player") and player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				for property, values in boost do
					(humanoid :: any)[property] = values[2]
				end
			end
		end)
	end
	return tool
end

-- taken from the pedestal: into the hand (the shop checked it's owned and not already in the hotbar)
local function give(player: Player, key: string, free: boolean)
	local item = ShopItems[key]
	local backpack = player:FindFirstChildOfClass("Backpack")
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (free or player:GetAttribute("Owns" .. key)) or not backpack or not humanoid or humanoid.Health <= 0 then
		return
	end
	if backpack:FindFirstChild(item.Name) or (character :: Model):FindFirstChild(item.Name) then
		return
	end
	local tool = makeTool(key)
	if tool then
		tool.Parent = backpack
		humanoid:EquipTool(tool)
	end
end

task.spawn(function()
	local take = ServerStorage:WaitForChild("ItemTake") :: BindableEvent
	take.Event:Connect(function(player: Player, key: string, free: boolean?)
		if ITEMS[key] then
			give(player, key, free == true) -- (free: a playtime room's item, Shop checked the wall)
		end
	end)
end)

-- a character that can be hit / hooked: alive, not held, not limp from being held, no spawn bubble
local function hittable(other: Instance, me: Model): boolean
	if other == me or not other:IsA("Model") or not other:HasTag("TrollCharacter") or other:GetAttribute("Carried") then
		return false
	end
	if (other:GetAttribute("ProtectedUntil") or 0) > now() or other:FindFirstChildOfClass("ForceField") then
		return false -- (the spawn bubble)
	end
	local humanoid = other:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and rootOf(other :: Model) ~= nil
end

-- the swatter: whoever is closest in front of you or beside you within Range (the slap sweeps from your right to your
-- left)
local function swatTarget(character: Model): Model?
	local root = rootOf(character)
	if not root then
		return nil
	end
	local look = root.CFrame.LookVector
	local best, bestScore = nil, math.huge
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if not hittable(other, character) then
			continue
		end
		local offset = (rootOf(other) :: BasePart).Position - root.Position
		local distance = offset.Magnitude
		local flat = Vector3.new(offset.X, 0, offset.Z)
		local facing = if flat.Magnitude > 0.1 then look:Dot(flat.Unit) else 1
		if distance > S.Range or facing < -0.2 then
			continue
		end
		local score = distance * (2 - facing)
		if score < bestScore then
			best, bestScore = other, score
		end
	end
	return best
end

-- a hit landed: no more hits with this Tool until the one hit could get up, plus a moment
local function hitLanded(tool: Tool)
	tool:SetAttribute("HitReadyAt", now() + GET_UP + S.AfterGetUp)
end

local function swat(tool: Tool, character: Model, at: number)
	character:SetAttribute("SwingAt", at)
	character:SetAttribute("SwingKind", "Swat")
	task.delay(math.max(0, at + S.HitDelay - now()), function()
		local root = rootOf(character)
		if not character.Parent or not root or busy(character) then
			return
		end
		local victim = swatTarget(character)
		if not victim then
			return
		end
		local away = (rootOf(victim) :: BasePart).Position - root.Position
		away = Vector3.new(away.X, 0, away.Z)
		away = if away.Magnitude > 0.1 then away.Unit else root.CFrame.LookVector
		local push = away - root.CFrame.RightVector -- (away, and along with the slap: to your left)
		push = if push.Magnitude > 0.1 then push.Unit else root.CFrame.LookVector
		hitLanded(tool)
		Throw.fly(victim, push * S.Push + Vector3.new(0, S.Up, 0), character, { Fx = "Hit", Text = "SWAT!", Spin = 8, SpareBy = true })
	end)
end

-- the yank: limp, in an arc that lands just in front of the hooker
local function yank(character: Model, victim: Model)
	local root, victimRoot = rootOf(character), rootOf(victim)
	if not root or not victimRoot or not character.Parent or busy(character) or not hittable(victim, character) then
		return
	end
	local land = root.Position + root.CFrame.LookVector * R.YankLand
	local offset = land - victimRoot.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local time = R.YankTime + flat.Magnitude / R.YankSpeed
	local velocity = flat / time + Vector3.new(0, offset.Y / time + workspace.Gravity * time / 2, 0)
	Throw.fly(victim, velocity, character, { Fx = "Hit", Text = "YOINK!", Spin = 6, SpareBy = true })
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true

local function finite(v: any): boolean
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e6
end

local function grapple(character: Model, at: number, kind: any, point: any, victim: any)
	local root = rootOf(character)
	if not root or not finite(point) or (kind ~= "Wall" and kind ~= "Miss" and kind ~= "Player") then
		return
	end
	local offset = point - root.Position
	if offset.Magnitude > R.Range + 8 then
		return
	end
	local travel = offset.Magnitude / R.HookSpeed
	local hold = 0
	if kind == "Player" then
		if typeof(victim) ~= "Instance" or not hittable(victim, character) then
			return
		end
		local victimRoot = rootOf(victim) :: BasePart
		local toVictim = victimRoot.Position - root.Position
		if toVictim.Magnitude > R.Range + 8 then
			return
		end
		-- nothing solid between you (players don't block)
		sight.FilterDescendantsInstances = CollectionService:GetTagged("TrollCharacter")
		if workspace:Raycast(root.Position, toVictim, sight) then
			return
		end
		point = victimRoot.Position
		travel = toVictim.Magnitude / R.HookSpeed
		hold = R.YankTime + Vector3.new(toVictim.X, 0, toVictim.Z).Magnitude / R.YankSpeed
		task.delay(math.max(0, at + travel - now()), yank, character, victim)
	elseif kind == "Wall" then
		hold = math.min(offset.Magnitude / R.Pull + 0.3, R.MaxPull)
		-- pulled through the air: not a fall (Server/Ragdolls)
		local token = (grappleToken[character] or 0) + 1
		grappleToken[character] = token
		character:SetAttribute("Grappling", true)
		task.delay(math.max(0, at + travel - now()) + hold + 0.3, function()
			if grappleToken[character] == token then
				grappleToken[character] = nil
				if character.Parent then
					character:SetAttribute("Grappling", nil)
				end
			end
		end)
	end
	character:SetAttribute("GrappleAt", at)
	character:SetAttribute("GrappleTo", point)
	character:SetAttribute("GrappleFor", travel + hold)
	fx:FireAllClients("Grapple", character, kind, point, if kind == "Player" then victim else nil, at, hold)
end

Remotes.event("UseItem").OnServerEvent:Connect(function(player, name, at, kind, point, victim)
	if typeof(name) ~= "string" or typeof(at) ~= "number" or at ~= at then
		return
	end
	local character = player.Character
	local tool = character and character:FindFirstChild(name)
	local key = tool and tool:IsA("Tool") and tool:GetAttribute("Item")
	local def = key and ITEMS[key]
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not def or not player:GetAttribute("Owns" .. key) or not humanoid or humanoid.Health <= 0 then
		return
	end
	if busy(character) then
		return
	end
	local cooldown = if def.Use == "Swat" then S.Cooldown else R.Cooldown
	if os.clock() - (lastUse[player] or 0) < cooldown * 0.8 then -- (a little slack for lag)
		return
	end
	lastUse[player] = os.clock()
	at = math.clamp(at, now() - 0.5, now()) -- (when the client used it: its swing and hook stay in step with ours)
	if def.Use == "Swat" then
		if now() < (tool:GetAttribute("HitReadyAt") or 0) then
			return -- (just hit someone)
		end
		swat(tool :: Tool, character, at)
	else
		grapple(character, at, kind, point, victim)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
end)

-- grabbed, grabbing or limp: hands empty (the item stays in the hotbar)
RunService.Heartbeat:Connect(function()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local tool = character and character:FindFirstChildOfClass("Tool")
		if tool and tool:GetAttribute("Item") and busy(character :: Model) then
			local humanoid = (character :: Model):FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:UnequipTools()
			end
		end
	end
	for character in grappleToken do
		if not character.Parent then
			grappleToken[character] = nil
		end
	end
end)
