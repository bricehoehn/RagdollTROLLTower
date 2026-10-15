-- The held items sold on pedestals (Shared/ShopItems FlySwatter, FryingPan, GrappleHook, SpeedCoil, JumpCoil: passes, Equip): an
-- owner has each in their hotbar every life (the shop fires ServerStorage.ItemTake with stow on each spawn:
-- Server/Shop), a Tool kept until they die; a free one (playtime room, daily wheel) goes straight into the hand. The
-- Tools are made from their models (ServerStorage.Art: origin = where the hand holds it) and only activate from the game's own click / tap / R2 (ManualActivationOnly: Troll.local calls Activate instead of grabbing).
-- Using one: the client fires UseItem(toolName, at, ...); the server checks the Tool is held, owned, and the cooldown:
--   Swat (GameConfig.Swatter): every client swings your arm in a slap from right to left (SwingAt / SwingKind "Swat");
--     the whole swatter hits, handle and net (Brice, 2026-10-14: "make the entire thing slap not just the top"; it was
--     only the net before): the Tool's invisible HitBox along all of it; your own game watches it during the sweep (HitWindow) and reports the first player it
--     touches (UseItem(name, at, "Hit", nil, victim)); the server checks that swing, the time, Range and that they're
--     in front or beside you, then knocks them a few studs away and to your left, limp (Throw.fly; "SWAT!"). You
--     keep swinging (Swatter.Cooldown), but the one you just hit is safe from your swatter until they could get up +
--     Swatter.AfterGetUp (Tool attributes LastHit = their name, LastHitSafeUntil = server time; Brice, 2026-10-14:
--     "u can still hit, it just doesnt affect the person u last hit ... so they have about a second to get up and
--     respond"; it was every slap locked out). Not the grapple's yank (Brice took that back).
--     The Frying Pan hits the same way ("BONK!"), but slams down from overhead (Tool attribute Swing = "Slam": the arm
--     lifts it up, then brings it down on their head; Brice, 2026-10-15: "swinging it up and down rather than a slap
--     like the fly swatter"), knocks them straight away twice as hard (GameConfig.FryingPan.Force), and also takes
--     GameConfig.FryingPan.Damage health: only from a
--     swing that lands ("just touching someone does no dmg"). It counts hits only on the way down (HitFrom).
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
-- Grabbed, grabbing or limp: the item goes back to your hotbar, except a worn coil while you hold someone (Brice,
-- 2026-10-14: "allow grabbing with the speed and jump coil. even when holding someone it stays equipped"), and a
-- grapple while you're limp (Brice,
-- 2026-10-14: "you should be able to use grapple hook if ur ragdolled so even if someone throws u u can shoot it to
-- save urself"): limp, it fires at walls and floors only (no yanking players), and when it catches you get up at once
-- (Ragdoll.stop: you're yours again) and it pulls you there.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Playtime = require(ReplicatedStorage.Shared.Playtime)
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
-- turn from "front -Z along where the arm points, top +Y up"; the swatter points along the arm, a little down, with
-- its flat side facing sideways, so the slap hits flat)
local ITEMS = {
	FlySwatter = {
		Handle = "Swatter_Body",
		Use = "Swat",
		Tip = "Slap players away",
		-- (Brice, 2026-10-14: "it needs aimed down more": held up at 45 degrees its head passed over people's heads; at
		-- -100 it pointed level, its head 1.2 below your face; then "point upwards a lil more even with the face")
		Hold = CFrame.Angles(math.rad(-70), 0, 0) * CFrame.Angles(0, math.rad(90), 0),
		-- the part that hits: the whole swatter, handle and net (model space from its origin in the hand: it runs up +Y
		-- to 3; Brice: "make the entire thing slap"), thick along the sweep so a fast swing can't pass someone between two
		-- frames (was the net only: At 0, 2.3, 0, Size 1.3, 1.5, 1.2)
		HitBox = { At = Vector3.new(0, 1.55, 0), Size = Vector3.new(1.3, 3.1, 1.2) },
		-- held low at the side now (Troll.local SWAT_HOLD), pointing forward: someone close is already inside the box,
		-- so it counts only once the arm is up and swinging (it hit at 0.005 s, before any slap), until the sweep ends
		HitFrom = 0.1,
		HitUntil = 0.34,
	},
	-- the playtime hall's room 3 (Brice, 2026-10-15): "work just like the fly swatter", plus damage, swung overhead and
	-- slammed down (Troll.local's "Slam"); carried on the shoulder (Troll.local PAN_HOLD), the pan 10 degrees below
	-- the hand's line (at 20 up, held out in front, "its damn near pointing in the air"): its bottom (the model's -Z)
	-- faces down when the arm is out, so it lands flat on their head
	FryingPan = {
		Handle = "FryingPan_Body",
		Use = "Swat",
		Swing = "Slam",
		HitFrom = 0.28, -- seconds into the swing it can hit from (not on the way up) and until (Troll.local SLAM_KEYS:
		HitUntil = 0.5, -- the slam 0.30-0.40 s, the bounce to 0.46)
		Tip = "Bonk players on the head",
		Hold = CFrame.Angles(math.rad(-100), 0, 0), -- (10 degrees below the arm; -70 was 20 above)
		-- the whole pan, handle and pan (model space: the grip at 0, the pan's middle 1.94 up and 2 across, the top at
		-- 2.94), thick along the sweep like the swatter's
		HitBox = { At = Vector3.new(0, 1.25, -0.1), Size = Vector3.new(2.1, 3.4, 1.2) },
		Text = "BONK!", -- (Sfx.local plays a pan clank for it)
		Damage = GameConfig.FryingPan.Damage,
		Force = GameConfig.FryingPan.Force,
	},
	-- the playtime hall's room 4 (Brice, 2026-10-14): "a rusty grapple hook that only goes 50 studs and has a 5 second
	-- cooldown"; the 5 s only after it caught something (Brice, 2026-10-14: "only have the delay when it successfully
	-- grapples someone or something but if it misses u can click it as many times as you regularly would": a miss
	-- waits GameConfig.Grapple.Cooldown); its own rusty model (ServerStorage.Art.RustyGrapple: the grapple hook
	-- recolored)
	RustyGrapple = {
		Handle = "Grapple_Body",
		Use = "Grapple",
		Tip = "Hook a wall or a player (rusty: 70 studs, 5 s to reload after a catch)",
		CanGrab = true,
		SafeFall = true,
		Range = 70, -- (50 until Brice, 2026-10-14: "increase rusty grapple to 70 studs"; the real one reaches 125)
		Cooldown = 5,
	},
	GrappleHook = {
		Handle = "Grapple_Body",
		Use = "Grapple",
		Tip = "Hook a wall to fly to it, or a player to pull them in",
		CanGrab = true, -- (a click near someone grabs them instead: Troll.local, Carry)
		SafeFall = true, -- (holding it, a big fall doesn't make you limp: grapple out of it; Brice, 2026-10-13)
	},
	SpeedCoil = { Handle = "Coil_Handle", Tip = "Run faster", CanGrab = true, Boost = "SpeedCoil", Wear = true },
	-- (out, a big fall doesn't make you limp: Brice, 2026-10-14, "when jumpcoil is equipped ragdolling from falling
	-- shouldn't happen"; throws and hits still do)
	JumpCoil = { Handle = "Coil_Handle", Tip = "Jump higher", CanGrab = true, Boost = "JumpCoil", Wear = true, SafeFall = true },
}

local fx = Remotes.event("Fx")
-- how long until someone you hit can get up at the earliest (limp at least Throw.MinTime, then still for SettleHold +
-- GetUpDelay)
local GET_UP = GameConfig.Throw.MinTime + Ragdoll.Settings.SettleHold + Ragdoll.Settings.GetUpDelay
local lastUse: { [Player]: number } = {}
local lastWait: { [Player]: number } = {} -- (what that use makes you wait: a grapple's miss waits less than a catch)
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

-- holding someone, and nothing else (not limp, not held): a worn coil stays on
local function holdingOnly(character: Model): boolean
	return character:GetAttribute("Carrying") ~= nil
		and character:GetAttribute("Carried") == nil
		and not Ragdoll.isRagdolled(character)
end

-- limp, but not held or holding: a grapple still works
local function limpOnly(character: Model): boolean
	return Ragdoll.isRagdolled(character)
		and character:GetAttribute("Carried") == nil
		and character:GetAttribute("Carrying") == nil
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
	tool:SetAttribute("Wear", def.Wear) -- (a worn coil: stays on while you hold someone)
	tool:SetAttribute("Range", def.Range) -- (a grapple's own reach and wait, else GameConfig.Grapple's)
	tool:SetAttribute("Cooldown", def.Cooldown)
	tool:SetAttribute("Swing", def.Swing) -- (the frying pan's overhead slam; else the swatter's slap)
	tool:SetAttribute("HitFrom", def.HitFrom)
	tool:SetAttribute("HitUntil", def.HitUntil) -- (else Swatter.HitWindow)
	tool:SetAttribute("HitText", if def.Use == "Swat" then def.Text or "SWAT!" else nil) -- (its sound: Sounds.hit)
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
	if def.HitBox then
		local box = Instance.new("Part")
		box.Name = "HitBox"
		box.Transparency = 1
		box.CanCollide = false
		box.CanQuery = false
		box.CanTouch = false
		box.Massless = true
		box.Size = def.HitBox.Size
		box.CFrame = model:GetPivot() * CFrame.new(def.HitBox.At)
		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = box
		weld.C0 = handle.CFrame:ToObjectSpace(box.CFrame)
		weld.Parent = box
		box.Parent = model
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

-- taken from the pedestal: into the hand (the shop checked it's owned and not already in the hotbar); stow = into the
-- hotbar only (an owned pass's, on spawn)
local function give(player: Player, key: string, free: boolean, stow: boolean)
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
		if free then
			tool:SetAttribute("Free", true) -- (a playtime room's: it works like a bought one until you die)
		end
		tool.Parent = backpack
		if not stow then
			humanoid:EquipTool(tool)
		end
	end
end

task.spawn(function()
	local take = ServerStorage:WaitForChild("ItemTake") :: BindableEvent
	take.Event:Connect(function(player: Player, key: string, free: boolean?, stow: boolean?)
		if ITEMS[key] then
			give(player, key, free == true, stow == true) -- (free: a playtime room's item, Shop checked the wall)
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

-- a hit landed: the one hit is safe from this Tool until they could get up, plus a moment (others can be hit)
local function hitLanded(tool: Tool, victim: Model)
	tool:SetAttribute("LastHit", victim.Name)
	tool:SetAttribute("LastHitSafeUntil", now() + GET_UP + S.AfterGetUp)
end

local function safeFrom(tool: Tool, victim: Model): boolean
	return tool:GetAttribute("LastHit") == victim.Name and now() < (tool:GetAttribute("LastHitSafeUntil") or 0)
end

-- each player's last swing (the one a "Hit" report belongs to)
local swings: { [Player]: { at: number, tool: Tool, hit: boolean } } = {}
local LAG = 0.4 -- seconds a hit report may arrive after the sweep ends (+ the swinger's ping)

-- how far back the swinger's screen showed the world when they saw the hit: their ping plus Roblox's smoothing of
-- other players' movement (~0.1 s, on any connection), at most 0.25 s (Brice, 2026-10-15: "laggy players shouldnt be
-- rewarded": normal internet is covered, a worse one gets nothing extra; 0.5 at first)
local MAX_LAG = 0.25
local function lagOf(player: Player): number
	local ok, ping = pcall(player.GetNetworkPing, player)
	return math.clamp((if ok and typeof(ping) == "number" then ping else 0.1) + 0.1, 0.1, MAX_LAG)
end

local function swat(player: Player, tool: Tool, character: Model, at: number)
	character:SetAttribute("SwingAt", at)
	character:SetAttribute("SwingKind", tool:GetAttribute("Swing") or "Swat")
	swings[player] = { at = at, tool = tool, hit = false }
end

-- the swinging player's game saw the swatter (or pan) touch `victim`: check it could have, then knock them away
local function swatHit(player: Player, tool: Tool, character: Model, victim: any, def: { [string]: any })
	local swing = swings[player]
	local lag = lagOf(player)
	if not swing or swing.hit or swing.tool ~= tool or now() > swing.at + (tool:GetAttribute("HitUntil") or S.HitWindow) + LAG + lag then
		return
	end
	if typeof(victim) ~= "Instance" or not victim:IsA("Model") or not CollectionService:HasTag(victim, "TrollCharacter") then
		return
	end
	local root = rootOf(character)
	if not root or not hittable(victim, character) or safeFrom(tool, victim) then
		return
	end
	-- where they were on the swinger's screen: someone running or flying (thrown) is already further on by the time the
	-- report arrives (Brice, 2026-10-15: the clank played "but they wont knock out even tho it appeared i hit them";
	-- measured with 0.2 s of lag: a noob running at 32 studs/s was 4 studs in front on the swinger's screen and 7.9 on
	-- the server's, against the 9 allowed). So the closest point along their last `lag` seconds counts
	local victimRoot = rootOf(victim) :: BasePart
	local offset = victimRoot.Position - root.Position
	local back = victimRoot.AssemblyLinearVelocity * lag
	for i = 1, 4 do
		local earlier = victimRoot.Position - back * (i / 4) - root.Position
		if earlier.Magnitude < offset.Magnitude then
			offset = earlier
		end
	end
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local facing = if flat.Magnitude > 0.1 then root.CFrame.LookVector:Dot(flat.Unit) else 1
	if offset.Magnitude > S.Range or facing < -0.3 then
		return -- (too far, or behind you)
	end
	flat = Vector3.new(victimRoot.Position.X - root.Position.X, 0, victimRoot.Position.Z - root.Position.Z) -- (pushed away from where they are now)
	swing.hit = true
	local away = if flat.Magnitude > 0.1 then flat.Unit else root.CFrame.LookVector
	local push = if def.Swing == "Slam" then away else away - root.CFrame.RightVector -- (away, and with a slap: to your left)
	push = if push.Magnitude > 0.1 then push.Unit else root.CFrame.LookVector
	hitLanded(tool, victim)
	local force = def.Force or 1 -- (the pan knocks twice as hard)
	Throw.fly(victim, (push * S.Push + Vector3.new(0, S.Up, 0)) * force, character, { Fx = "Hit", Text = def.Text or "SWAT!", Spin = 8, SpareBy = true })
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	if def.Damage and humanoid then
		humanoid:TakeDamage(def.Damage) -- (after the knock: Throw.fly blamed you, so a knock-out is your Troll)
	end
end

-- the yank's arc from `from` (their root): its starting velocity and how long it flies; below you also when it tops
-- out and the velocity it drops with from there. Level with you or above: it lands just in front of you. Below you: up
-- over your head to its top YankPast behind you, then straight down there. Rising all the way to you, the arc stays
-- above the line the hook flew along (nothing solid was on it), so it clears the ledge you stand on.
local function yankArc(root: BasePart, from: Vector3): (Vector3, number, number?, Vector3?)
	local g = workspace.Gravity
	local you = root.Position
	if from.Y < you.Y - R.YankBelow then
		local flat = Vector3.new(you.X - from.X, 0, you.Z - from.Z)
		local back = if flat.Magnitude > 0.1 then flat.Unit else -root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local top = you.Y + R.YankOver
		local up = math.sqrt(2 * (top - from.Y) / g)
		local toTop = flat + back * R.YankPast
		return toTop / up + Vector3.new(0, g * up, 0), up + math.sqrt(2 * R.YankOver / g), up, back * R.YankDrop
	end
	local offset = you + root.CFrame.LookVector * R.YankLand - from
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local time = R.YankTime + flat.Magnitude / R.YankSpeed
	return flat / time + Vector3.new(0, offset.Y / time + g * time / 2, 0), time
end

-- the yank: limp, along yankArc
local function yank(character: Model, victim: Model)
	local root, victimRoot = rootOf(character), rootOf(victim)
	if not root or not victimRoot or not character.Parent or busy(character) or not hittable(victim, character) then
		return
	end
	local velocity, _, topAt, drop = yankArc(root, victimRoot.Position)
	Throw.fly(victim, velocity, character, { Fx = "Hit", Text = "YOINK!", Spin = 6, SpareBy = true })
	if topAt and drop then
		task.delay(topAt, function()
			if victim.Parent and Ragdoll.isRagdolled(victim) then
				Ragdoll.fling(victim, drop) -- (over your head: stop going forward, drop behind you)
			end
		end)
	end
end

local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Exclude
sight.RespectCanCollide = true

-- what the hook's sight check looks past for `player`: every character, and the walls open for them only (the group
-- room's for a member, the playtime hall's they've unlocked: each client makes those non-solid for itself, so on the
-- shooter's screen the way is clear; the server's copy stays solid). Brice, 2026-10-14: through the group wall "my
-- grapple stops working" (the yank was refused here while his screen showed the hook flying)
local function seeThrough(player: Player): { Instance }
	local list: { Instance } = CollectionService:GetTagged("TrollCharacter")
	if player:GetAttribute("InGroup") then
		for _, wall in CollectionService:GetTagged("GroupWall") do
			table.insert(list, wall)
		end
	end
	for _, wall in CollectionService:GetTagged("PlaytimeWall") do
		local step = wall:GetAttribute("Step")
		if typeof(step) == "number" and Playtime.isOpen(player, step) then
			table.insert(list, wall)
		end
	end
	return list
end

local function finite(v: any): boolean
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e6
end

local function grapple(tool: Tool, character: Model, at: number, kind: any, point: any, victim: any)
	local range = tool:GetAttribute("Range") or R.Range -- (the rusty grapple's is shorter)
	local root = rootOf(character)
	if not root or not finite(point) or (kind ~= "Wall" and kind ~= "Miss" and kind ~= "Player") then
		return
	end
	local offset = point - root.Position
	if offset.Magnitude > range + 8 then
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
		if toVictim.Magnitude > range + 8 then
			return
		end
		-- nothing solid between you (players don't block, nor walls open for you)
		local player = Players:GetPlayerFromCharacter(character)
		sight.FilterDescendantsInstances = if player then seeThrough(player) else CollectionService:GetTagged("TrollCharacter")
		if workspace:Raycast(root.Position, toVictim, sight) then
			return
		end
		point = victimRoot.Position
		travel = toVictim.Magnitude / R.HookSpeed
		hold = select(2, yankArc(root, victimRoot.Position))
		task.delay(math.max(0, at + travel - now()), yank, character, victim)
	elseif kind == "Wall" then
		hold = math.min(offset.Magnitude / R.Pull + 0.3, R.MaxPull)
		if Ragdoll.isRagdolled(character) then
			Ragdoll.stop(character) -- (fired while limp: up at once and yours again, so your game can pull you)
		end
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
	local owned = def ~= nil and (player:GetAttribute("Owns" .. key) or (tool :: Tool):GetAttribute("Free")) -- (Free: a playtime room's)
	if not character or not def or not owned or not humanoid or humanoid.Health <= 0 then
		return
	end
	if busy(character) and not (def.Use == "Grapple" and limpOnly(character) and (kind == "Wall" or kind == "Miss")) then
		return
	end
	if def.Use == "Swat" and kind == "Hit" then
		swatHit(player, tool :: Tool, character, victim, def)
		return
	end
	if def.Use == "Swat" then
		-- swings are spaced by when the player clicked (their `at`, at most half a second old), not by when the requests
		-- arrived: a lag spike bunched two normal swings together, the server dropped the second one, and the swinger's
		-- screen still swung (and clanked on a hit) with nothing happening (suspected cause of "it will make the sound but
		-- they wont knock out"). Their own game holds them Swatter.Cooldown apart.
		local stamp = math.clamp(at, now() - 0.5, now())
		local last = swings[player]
		if last and stamp - last.at < S.Cooldown * 0.85 then
			return
		end
	elseif os.clock() - (lastUse[player] or 0) < (lastWait[player] or 0) * 0.8 then -- (a little slack for lag)
		return
	end
	lastUse[player] = os.clock()
	-- (a grapple's own wait, the rusty one's 5 s, only after it caught a wall or a player: a miss waits the normal one)
	lastWait[player] = if def.Use == "Swat"
		then S.Cooldown
		elseif kind == "Miss" then R.Cooldown
		else ((tool :: Tool):GetAttribute("Cooldown") or R.Cooldown)
	at = math.clamp(at, now() - 0.5, now()) -- (when the client used it: its swing and hook stay in step with ours)
	if def.Use == "Swat" then
		swat(player, tool :: Tool, character, at)
	else
		grapple(tool :: Tool, character, at, kind, point, victim)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastUse[player] = nil
	lastWait[player] = nil
	swings[player] = nil
end)

-- grabbed, grabbing or limp: hands empty (the item stays in the hotbar); a grapple put away because you were grabbed
-- comes back into your hand once you're thrown (limp, not held), so you can save yourself mid-air
local reEquip: { [Player]: Tool } = {}
Players.PlayerRemoving:Connect(function(player)
	reEquip[player] = nil
end)
RunService.Heartbeat:Connect(function()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid then
			reEquip[player] = nil
			continue
		end
		local tool = character:FindFirstChildOfClass("Tool")
		local grapple = tool and tool:GetAttribute("Use") == "Grapple"
		local worn = tool and tool:GetAttribute("Wear") == true
		if tool and tool:GetAttribute("Item") and busy(character) and not (grapple and limpOnly(character))
			and not (worn and holdingOnly(character)) then
			if grapple then
				reEquip[player] = tool :: Tool
			end
			humanoid:UnequipTools()
		elseif reEquip[player] and not tool and limpOnly(character) then
			local back = reEquip[player]
			reEquip[player] = nil
			if back.Parent == player:FindFirstChildOfClass("Backpack") and humanoid.Health > 0 then
				humanoid:EquipTool(back)
			end
		elseif reEquip[player] and not busy(character) then
			reEquip[player] = nil -- (let go without a throw: it stays in the hotbar)
		end
	end
	for character in grappleToken do
		if not character.Parent then
			grappleToken[character] = nil
		end
	end
end)
