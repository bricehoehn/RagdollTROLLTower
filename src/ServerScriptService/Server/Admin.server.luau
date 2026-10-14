-- The Admin pass (Brice, 2026-10-14; ShopItems Admin, R$ 799): its owner's HUD ADMIN window (Shared/AdminUI.luau)
-- asks for powers through remote AdminUse(power, who, value); this checks the pass (player attribute OwnsAdmin), the
-- power's own cooldown (GameConfig.Admin.Cooldown) and the target, then does it. Targets: any player in the server,
-- yourself too, but never someone in a spawn bubble or held / holding someone. An admin who is being held can't use any
-- power (time of day too) until they're let go (Brice, 2026-10-14). Powers (Brice's picks):
--   Rocket: straight up, limp (Throw.fly, "ROCKET!").      Ragdoll: collapses limp where they stand ("FLOP!").
--   Jail: a cage drops around them for JailTime (10 s).    Spin: they spin for SpinTime, then go limp ("DIZZY!").
--   Explode: an explosion throws them limp ("BOOM!").      Size: x0.5 / 0.75 / 1 / 1.5 / 2 until they die.
--   Time: the map's time of day for everyone, back to normal when the admin who set it leaves.
-- Throws count as the admin's Trolls (Throw.fly blames them). The answer: (power, readyAt server time) back on the
-- same remote when done or still cooling down; a refusal is a toast (Remotes.notify).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)

local A = GameConfig.Admin
local remote = Remotes.event("AdminUse")
local rng = Random.new()

local NORMAL_CLOCK = Lighting.ClockTime
local timeSetBy: Player? = nil
local used: { [Player]: { [string]: number } } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

-- the target's character, or nil and why not
local function targetOf(who: any): (Model?, string?)
	if typeof(who) ~= "Instance" or not who:IsA("Player") or who.Parent ~= Players then
		return nil, "Pick a player"
	end
	local character = who.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not character:FindFirstChild("HumanoidRootPart") then
		return nil, "They're not spawned in"
	end
	if (character:GetAttribute("ProtectedUntil") or 0) > now() or character:FindFirstChildOfClass("ForceField") then
		return nil, "They're in a spawn bubble"
	end
	if character:GetAttribute("Carried") or character:GetAttribute("Carrying") then
		return nil, "They're being held"
	end
	return character, nil
end

local function sideways(): Vector3
	local a = rng:NextNumber(0, 2 * math.pi)
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function jail(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local scale = character:GetScale()
	local w, h = 6 * scale, 8 * scale
	local floorY = root.Position.Y - 3 * scale
	local center = Vector3.new(root.Position.X, floorY + h / 2, root.Position.Z)
	local cage = Instance.new("Model")
	cage.Name = "AdminJail"
	local function bar(size: Vector3, at: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = CFrame.new(at)
		p.Color = Color3.fromRGB(60, 62, 70)
		p.Material = Enum.Material.Metal
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Studs
		p.Parent = cage
	end
	local t = 0.4 * scale
	bar(Vector3.new(w, t, w), center + Vector3.new(0, -h / 2, 0)) -- floor
	bar(Vector3.new(w, t, w), center + Vector3.new(0, h / 2, 0)) -- roof
	for i = 0, 3 do -- bars along each side
		local along = -w / 2 + (i + 0.5) * w / 4
		for _, side in { Vector3.new(along, 0, -w / 2), Vector3.new(along, 0, w / 2), Vector3.new(-w / 2, 0, along), Vector3.new(w / 2, 0, along) } do
			bar(Vector3.new(t, h, t), center + side)
		end
	end
	cage.Parent = workspace
	character:SetAttribute("Jailed", true)
	Remotes.event("Fx"):FireAllClients("AdminJail", character) -- (the slam: Sfx.local)
	task.delay(A.JailTime, function()
		cage:Destroy()
		if character.Parent then
			character:SetAttribute("Jailed", nil)
		end
	end)
end

local function spin(character: Model, by: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local at = Instance.new("Attachment")
	at.Name = "AdminSpin"
	at.Parent = root
	local motor = Instance.new("AngularVelocity")
	motor.Name = "AdminSpin"
	motor.Attachment0 = at
	motor.RelativeTo = Enum.ActuatorRelativeTo.World
	motor.AngularVelocity = Vector3.new(0, A.SpinRate, 0)
	motor.MaxTorque = math.huge
	motor.Parent = root -- (their own game moves their body: the constraint spins it there)
	Remotes.event("Fx"):FireAllClients("AdminSpin", character, A.SpinTime) -- (the spinning sound: Sfx.local)
	task.delay(A.SpinTime, function()
		at:Destroy()
		motor:Destroy()
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if character.Parent and humanoid and humanoid.Health > 0 and not character:GetAttribute("Carried") then
			Throw.fly(character, sideways() * 8 + Vector3.new(0, 12, 0), by, { Fx = "Hit", Text = "DIZZY!", Spin = 10 })
		end
	end)
end

local function explode(character: Model, by: Model)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	local boom = Instance.new("Explosion")
	boom.Position = root.Position
	boom.BlastPressure = 0 -- (looks only: the throw below does the pushing)
	boom.BlastRadius = 6
	boom.DestroyJointRadiusPercent = 0
	boom.Parent = workspace
	Throw.fly(character, sideways() * A.ExplodePush + Vector3.new(0, A.ExplodeUp, 0), by, { Fx = "Hit", Text = "BOOM!", Fire = true, Spin = 12 })
end

local function setTime(player: Player, clock: number)
	timeSetBy = player
	TweenService:Create(Lighting, TweenInfo.new(2, Enum.EasingStyle.Sine), { ClockTime = clock }):Play()
end

-- returns nil when done, else why not
local function use(player: Player, power: string, who: any, value: any): string?
	local me = player.Character
	if not me then
		return "Spawn in first"
	end
	if me:GetAttribute("Carried") then
		return "You can't use admin while you're being held" -- (Brice, 2026-10-14: until they let go)
	end
	if power == "Time" then
		for _, option in A.Times do
			if option.Name == value then
				setTime(player, option.Clock)
				return nil
			end
		end
		return "Pick a time"
	end
	local character, why = targetOf(who)
	if not character then
		return why
	end
	if power == "Size" then
		if typeof(value) ~= "number" or not table.find(A.Sizes, value) then
			return "Pick a size"
		end
		if Ragdoll.isRagdolled(character) then
			return "Wait until they're up"
		end
		-- the same walking speed and jump at any size (Brice, 2026-10-14: "1/2 is same speed as 2x and 1x"; "ur jump and
		-- speed should all be the same"): ScaleTo scales WalkSpeed and the jump with the body (x0.5 walked at 8, x2 at
		-- 32), so put them back
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local speed, height, power
		if humanoid then
			speed, height, power = humanoid.WalkSpeed, humanoid.JumpHeight, humanoid.JumpPower
		end
		character:ScaleTo(value)
		if humanoid then
			humanoid.WalkSpeed = speed
			humanoid.JumpHeight = height
			humanoid.JumpPower = power
		end
	elseif power == "Rocket" then
		Throw.fly(character, sideways() * 6 + Vector3.new(0, A.RocketUp, 0), me, { Fx = "Hit", Text = "ROCKET!", Fire = true, Spin = 4 })
	elseif power == "Ragdoll" then
		Throw.fly(character, Vector3.new(0, 6, 0), me, { Fx = "Hit", Text = "FLOP!", Spin = 1 })
	elseif power == "Jail" then
		if character:GetAttribute("Jailed") then
			return "Already jailed"
		end
		jail(character)
	elseif power == "Spin" then
		if Ragdoll.isRagdolled(character) then
			return "Wait until they're up"
		end
		spin(character, me)
	elseif power == "Explode" then
		explode(character, me)
	else
		return "?"
	end
	return nil
end

remote.OnServerEvent:Connect(function(player, power, who, value)
	if typeof(power) ~= "string" or not A.Cooldown[power] then
		return
	end
	if player:GetAttribute("OwnsAdmin") ~= true then
		Remotes.notify(player, "Admin pass only", "error")
		return
	end
	local mine = used[player] or {}
	used[player] = mine
	local readyAt = (mine[power] or 0) + A.Cooldown[power]
	if now() < readyAt then
		remote:FireClient(player, power, readyAt, nil) -- (still cooling down: here's when)
		return
	end
	local why = use(player, power, who, value)
	if why then
		Remotes.notify(player, why, "error")
		return
	end
	mine[power] = now()
	remote:FireClient(player, power, now() + A.Cooldown[power], nil)
end)

Players.PlayerRemoving:Connect(function(player)
	used[player] = nil
	if timeSetBy == player then
		timeSetBy = nil
		TweenService:Create(Lighting, TweenInfo.new(2, Enum.EasingStyle.Sine), { ClockTime = NORMAL_CLOCK }):Play()
	end
end)
