-- Troll buttons (Brice, 2026-10-13, the trend from his reference's outside course): small studded pads on the troll
-- course (Workspace.TrollCourse, tools/studio/build_troll_course.luau) that you step on to troll whoever is behind
-- you; green, red while they wait (Brice: "smaller and green, only turning red when u step on it ... sleek and
-- studded"). A Model tagged TrollButton with a Cap part (the part you step on) and attributes Effect and Target:
--   "Boulder": a giant studded boulder drops onto the ramp at the part named Target (a red circle marks the spot
--   while it falls; Target's up = the ramp's) and rolls down it (Brice: "see the ramp to make the ball fall"). Whoever
--   it hits loses TrollButtons.BoulderDamage of their max health and is knocked limp (Throw.fly, blamed on the
--   presser: a death from it is a Troll for them). On landing it's pushed along Target's Roll attribute.
--   "Pop": the parts tagged TrollPop with attribute Group = Target (the bubbles, a plank bridge) vanish for
--   TrollButtons.PopTime; whoever stood on them falls (blamed on the presser).
--   "Belt" (the coil course, Workspace.CoilCourse): the conveyor belt Target (a Model tagged Belt: tiles named Belt, a
--   ChevronPath part named Arrows whose front is the belt's way) runs backward at BeltTroll for BeltTime, sweeping
--   everyone on it off its start (blamed on the presser); otherwise it carries you forward at BeltSpeed. Its Speed
--   attribute (signed) is what clients use (StarterPlayerScripts/TrollButtons.local.luau, Chevrons.local).
--   "Sweeper" (the coil course): the sweeper Target (a Model tagged Sweeper: a Hub post in the middle of a square
--   floor, a Bar that turns around it) spins at SweepTroll for SweepTime instead of SweepSpin. Its bar knocks whoever
--   it reaches limp (Throw.fly along its way, "SWEPT!"; blamed on the presser while trolled): checked here every
--   frame from the same turn the clients draw (attribute Spin = "angle time rate": angle(t) = angle + rate * (t -
--   time), the bar along (cos, 0, -sin)); jump over it.
-- After a press a button waits TrollButtons.Cooldown: its cap turns red and sinks a little, and its sign says who
-- pressed it and the seconds left.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)
local Trolls = require(script.Parent.Trolls)

local B = GameConfig.TrollButtons
local READY_COLOR = Color3.fromRGB(70, 205, 90)
local USED_COLOR = Color3.fromRGB(225, 45, 45)
local SIGN_RED = Color3.fromRGB(235, 40, 45)
local SINK = 0.15 -- studs the cap goes down while the button waits

local function now(): number
	return workspace:GetServerTimeNow()
end

-- the living player character a touching part belongs to
local function characterOf(part: BasePart): Model?
	local model = part:FindFirstAncestorOfClass("Model")
	while model and not model:FindFirstChildOfClass("Humanoid") do
		model = model:FindFirstAncestorOfClass("Model")
	end
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if model and humanoid and humanoid.Health > 0 and model:HasTag("TrollCharacter") then
		return model
	end
	return nil
end

-- the sign over a button: TROLL, then READY or who pressed it and the seconds left
local function sign(button: Model, cap: BasePart): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Adornee = cap
	gui.Size = UDim2.fromScale(4.5, 1.6) -- (studs)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	local function line(name: string, y: number, h: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, y)
		label.Size = UDim2.fromScale(1, h)
		label.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
		label.TextScaled = true
		label.TextColor3 = color
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(25, 25, 25)
		stroke.Parent = label
		label.Parent = gui
		return label
	end
	line("Title", 0, 0.58, SIGN_RED).Text = "TROLL"
	local status = line("Status", 0.6, 0.4, Color3.new(1, 1, 1))
	status.Text = "STEP ON ME"
	gui.Parent = button
	return status
end

-- a boulder onto `target` (a part on the ramp's top, its up = the ramp's), blamed on `by`
local function boulder(target: BasePart, by: Model)
	local spot = target.Position
	local roll = target:GetAttribute("Roll")
	roll = if typeof(roll) == "Vector3" and roll.Magnitude > 0 then roll.Unit else Vector3.xAxis
	local folder = target.Parent
	-- the warning circle on the lane while it falls
	local mark = Instance.new("Part")
	mark.Name = "BoulderMark"
	mark.Shape = Enum.PartType.Cylinder
	mark.Size = Vector3.new(0.1, B.BoulderSize, B.BoulderSize)
	mark.CFrame = target.CFrame * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2)
	mark.Anchored = true
	mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow = false, false, false, false
	mark.Material = Enum.Material.Neon
	mark.Color = SIGN_RED
	mark.Transparency = 0.5
	mark.Parent = folder
	TweenService:Create(mark, TweenInfo.new(0.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.8 }):Play()

	local ball = Instance.new("Part")
	ball.Name = "TrollBoulder"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * B.BoulderSize
	ball.Material = Enum.Material.Plastic
	ball.Color = Color3.fromRGB(120, 120, 128)
	for _, face in { "TopSurface", "BottomSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface" } do
		(ball :: any)[face] = Enum.SurfaceType.Studs
	end
	ball.CustomPhysicalProperties = PhysicalProperties.new(3, 0.5, 0.1)
	ball.CFrame = CFrame.new(spot + Vector3.new(0, B.BoulderHeight + B.BoulderSize / 2, 0))
	ball.Parent = folder
	pcall(ball.SetNetworkOwner, ball, nil)
	local hit: { [Model]: boolean } = {}
	local landed = false
	ball.Touched:Connect(function(other: BasePart)
		local victim = characterOf(other)
		if victim then
			if hit[victim] then
				return
			end
			hit[victim] = true
			Trolls.blame(victim, by) -- (before the damage: if it kills them, it's a Troll for the presser)
			local humanoid = victim:FindFirstChildOfClass("Humanoid") :: Humanoid
			humanoid:TakeDamage(humanoid.MaxHealth * B.BoulderDamage)
			if humanoid.Health > 0 then
				local root = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
				local away = if root then root.Position - ball.Position else roll
				away = Vector3.new(away.X, 0, away.Z)
				away = if away.Magnitude > 0.1 then away.Unit else roll
				Throw.fly(victim, away * B.BoulderPush + Vector3.new(0, B.BoulderUp, 0), by, { Fx = "Hit", Text = "CRUSHED!", Spin = 6 })
			end
		elseif not landed and other.Anchored and not other:IsDescendantOf(ball) then
			landed = true -- (it hit the lane: roll on)
			mark:Destroy()
			ball.AssemblyLinearVelocity = roll * B.BoulderRoll + Vector3.new(0, ball.AssemblyLinearVelocity.Y * 0.2, 0)
		end
	end)
	task.delay(B.BoulderLife, function()
		ball:Destroy()
		if mark.Parent then
			mark:Destroy()
		end
	end)
end

-- a body on a belt (over its tiles, up to a jump above them)
local function onBelt(belt: Model, character: Model): boolean
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local cf, size = belt:GetBoundingBox()
	local p = cf:PointToObjectSpace(root.Position)
	return math.abs(p.X) < size.X / 2 and math.abs(p.Z) < size.Z / 2 and p.Y > -size.Y / 2 and p.Y < size.Y / 2 + 8
end

local function setBelt(belt: Model, speed: number)
	local arrows = belt:FindFirstChild("Arrows")
	if not arrows or not arrows:IsA("BasePart") then
		return
	end
	belt:SetAttribute("Speed", speed)
	arrows:SetAttribute("Speed", speed)
	for _, part in belt:GetChildren() do
		if part:IsA("BasePart") and part.Name == "Belt" then
			part.AssemblyLinearVelocity = arrows.CFrame.LookVector * speed
		end
	end
end

-- the belt runs backward for BeltTime; whoever is on it meanwhile is blamed on `by`
local function reverse(belt: Model, by: Model)
	local untilTime = now() + B.BeltTime
	belt:SetAttribute("TrollUntil", untilTime)
	setBelt(belt, -B.BeltTroll)
	task.spawn(function()
		while now() < untilTime and belt.Parent do
			for _, character in CollectionService:GetTagged("TrollCharacter") do
				if character:IsA("Model") and onBelt(belt, character) then
					Trolls.blame(character, by)
				end
			end
			task.wait(0.2)
		end
		if belt:GetAttribute("TrollUntil") == untilTime then
			setBelt(belt, B.BeltSpeed)
		end
	end)
end

type Sweep = { hub: BasePart, angle: number, time: number, rate: number, by: Model?, trollUntil: number, last: number?, hit: { [Model]: number } }
local sweeps: { [Model]: Sweep } = {}

local function sweepAngle(sweep: Sweep, t: number): number
	return sweep.angle + sweep.rate * (t - sweep.time)
end

-- from now on the bar turns at `rate` (carrying on from where it is)
local function spin(model: Model, sweep: Sweep, rate: number)
	local t = now()
	sweep.angle = sweepAngle(sweep, t) % (2 * math.pi)
	sweep.time = t
	sweep.rate = rate
	sweep.last = nil
	model:SetAttribute("Spin", string.format("%.6f %.4f %.6f", sweep.angle, sweep.time, sweep.rate))
end

local function addSweeper(model: Instance)
	local hub = model:IsA("Model") and model:WaitForChild("Hub", 5)
	if not hub or not hub:IsA("BasePart") or sweeps[model :: Model] then
		return
	end
	local sweep: Sweep = { hub = hub, angle = 0, time = now(), rate = B.SweepSpin, trollUntil = 0, hit = {} }
	sweeps[model :: Model] = sweep
	spin(model :: Model, sweep, B.SweepSpin)
end

local function trollSweeper(model: Model, by: Model)
	local sweep = sweeps[model]
	if not sweep then
		return
	end
	local untilTime = now() + B.SweepTime
	sweep.by = by
	sweep.trollUntil = untilTime
	spin(model, sweep, B.SweepTroll)
	task.delay(B.SweepTime, function()
		if sweep.trollUntil == untilTime and model.Parent then
			spin(model, sweep, B.SweepSpin)
		end
	end)
end

-- every frame: has a bar swept over anyone since the last frame?
RunService.Heartbeat:Connect(function()
	local t = now()
	for model, sweep in sweeps do
		if not model.Parent then
			sweeps[model] = nil
			continue
		end
		local bar = model:FindFirstChild("Bar") :: BasePart?
		local a = sweepAngle(sweep, t)
		local from = sweep.last or a
		sweep.last = a
		if not bar then
			continue
		end
		local reach = bar.Size.X / 2
		local center = sweep.hub.Position
		local floor = center.Y - sweep.hub.Size.Y / 2
		local trolled = t < sweep.trollUntil
		for _, character in CollectionService:GetTagged("TrollCharacter") do
			local root = character:IsA("Model") and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or Ragdoll.isRagdolled(character) or character:GetAttribute("Carried") or t - (sweep.hit[character] or 0) < 1 then
				continue
			end
			local rel = root.Position - center
			local r = Vector2.new(rel.X, rel.Z).Magnitude
			local height = root.Position.Y - floor
			if r < 1 or r > reach + 0.5 or height < 0 or height > 5 then
				continue -- (over the bar: your feet clear its top once your root is 5 above the floor)
			end
			-- the body's angle on the floor vs the bar's (either half: mod pi), swept from `from` to `a`
			local body = math.atan2(-rel.Z, rel.X)
			local width = math.atan2(1.3, r)
			local d = (body - from) % math.pi
			local swept = math.min(a - from, math.pi)
			if d <= swept + width or d >= math.pi - width then
				sweep.hit[character] = t
				local by = if trolled then sweep.by else nil
				local along = Vector3.new(-math.sin(body), 0, -math.cos(body)) -- the bar's way at the body
				local out = Vector3.new(rel.X, 0, rel.Z).Unit
				Throw.fly(character :: Model, (along + out * 0.4).Unit * B.SweepPush + Vector3.new(0, B.SweepUp, 0), by, { Fx = "Hit", Text = "SWEPT!", Spin = 8 })
			end
		end
	end
end)

-- the parts of group `target` vanish for PopTime; whoever stands on one falls (blamed on `by`)
local function pop(target: string, by: Model)
	for _, ball in CollectionService:GetTagged("TrollPop") do
		if not ball:IsA("BasePart") or ball:GetAttribute("Group") ~= target then
			continue
		end
		local reach = ball.Size.Magnitude / 2 + 3
		for _, character in CollectionService:GetTagged("TrollCharacter") do
			local root = character:IsA("Model") and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and (root.Position - ball.Position).Magnitude < reach and root.Position.Y > ball.Position.Y then
				Trolls.blame(character :: Model, by)
			end
		end
		local burst = Instance.new("Attachment")
		burst.Parent = ball
		local bits = Instance.new("ParticleEmitter")
		bits.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		bits.Color = ColorSequence.new(ball.Color)
		bits.Size = NumberSequence.new(0.8, 0)
		bits.Lifetime = NumberRange.new(0.4, 0.7)
		bits.Speed = NumberRange.new(10, 18)
		bits.SpreadAngle = Vector2.new(180, 180)
		bits.Rate = 0
		bits.Parent = burst
		bits:Emit(24)
		ball.CanCollide = false
		ball.CanQuery = false
		TweenService:Create(ball, TweenInfo.new(0.12), { Transparency = 1 }):Play()
		task.delay(B.PopTime, function()
			ball.CanCollide = true
			ball.CanQuery = true
			TweenService:Create(ball, TweenInfo.new(0.3), { Transparency = 0 }):Play()
			burst:Destroy()
		end)
	end
end

local function setup(button: Instance)
	if not button:IsA("Model") then
		return
	end
	local cap = button:WaitForChild("Cap", 5)
	if not cap or not cap:IsA("BasePart") then
		return
	end
	local rest = cap.CFrame
	local status = sign(button, cap)
	local readyAt = 0
	cap.Color = READY_COLOR
	cap.Touched:Connect(function(other: BasePart)
		if now() < readyAt then
			return
		end
		local character = characterOf(other)
		if not character or Ragdoll.isRagdolled(character) or character:GetAttribute("Carried") then
			return
		end
		local player = Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		readyAt = now() + B.Cooldown
		Remotes.event("Fx"):FireAllClients("TrollPress", cap) -- (the press sound: Sfx.local)
		local effect, target = button:GetAttribute("Effect"), button:GetAttribute("Target")
		if effect == "Boulder" and typeof(target) == "string" then
			local spot = button.Parent and button.Parent:FindFirstChild(target, true)
			if spot and spot:IsA("BasePart") then
				boulder(spot, character)
			end
		elseif effect == "Pop" and typeof(target) == "string" then
			pop(target, character)
		elseif (effect == "Belt" or effect == "Sweeper") and typeof(target) == "string" then
			local thing = button.Parent and button.Parent:FindFirstChild(target, true)
			if thing and thing:IsA("Model") then
				if effect == "Belt" then
					reverse(thing, character)
				else
					trollSweeper(thing, character)
				end
			end
		end
		-- pressed: down and dim, the sign names the troll and counts down
		cap.CFrame = rest - Vector3.new(0, SINK, 0)
		cap.Color = USED_COLOR
		local mine = readyAt
		task.spawn(function()
			while now() < mine and button.Parent do
				status.Text = player.DisplayName .. " trolled! " .. math.ceil(mine - now())
				task.wait(0.25)
			end
			if readyAt == mine then
				cap.CFrame = rest
				cap.Color = READY_COLOR
				status.Text = "STEP ON ME"
			end
		end)
	end)
end

CollectionService:GetInstanceAddedSignal("TrollButton"):Connect(setup)
for _, button in CollectionService:GetTagged("TrollButton") do
	task.spawn(setup, button)
end
CollectionService:GetInstanceAddedSignal("Sweeper"):Connect(addSweeper)
for _, model in CollectionService:GetTagged("Sweeper") do
	task.spawn(addSweeper, model)
end
for _, belt in CollectionService:GetTagged("Belt") do
	if belt:IsA("Model") then
		setBelt(belt, B.BeltSpeed)
	end
end
