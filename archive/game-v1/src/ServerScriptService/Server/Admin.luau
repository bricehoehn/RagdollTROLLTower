-- Admin / Mini Admin commands (server side). Owners of the Admin pass (attribute Admin) can use every command on one
-- player or on everyone; Mini Admin (attribute MiniAdmin) has the commands marked Mini, on one player at a time.
-- The game's creator always has Admin. Every effect wears off by itself. Remote: AdminCommand(command, targetUserId)
-- (0 = everyone); the server checks the rank, the command, the target and a cooldown.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Remotes = require(script.Parent.Remotes)
local Throw = require(script.Parent.Throw)
local Carry = require(script.Parent.Carry)

local Admin = {}

local CREATOR_ID = 24843474 -- bbrriiccee
local COOLDOWN = 2
local EVERYONE_COOLDOWN = 6

local rng = Random.new()
local fx = Remotes.event("Fx")
local busy: { [Model]: { [string]: boolean } } = {} -- character -> effects running on it
local lastUse: { [Player]: number } = {}

local function rootOf(character: Model): BasePart?
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function mark(character: Model, effect: string): boolean
	local running = busy[character]
	if not running then
		running = {}
		busy[character] = running
		character.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				busy[character] = nil
			end
		end)
	end
	if running[effect] then
		return false
	end
	running[effect] = true
	return true
end

local function unmark(character: Model, effect: string)
	local running = busy[character]
	if running then
		running[effect] = nil
	end
end

local function pop(character: Model, text: string)
	fx:FireAllClients("Hit", character, text)
end

local function scale(character: Model, factor: number, seconds: number, effect: string)
	if not mark(character, "Size") then
		return
	end
	local before = character:GetScale()
	character:ScaleTo(before * factor)
	pop(character, effect)
	task.delay(seconds, function()
		if character.Parent then
			character:ScaleTo(before)
		end
		unmark(character, "Size")
	end)
end

local function part(props: { [string]: any }): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

-- command name -> { Mini = usable with Mini Admin, Run = function(target character, admin character) }
Admin.Commands = {
	Ragdoll = {
		Mini = true,
		Run = function(target: Model)
			Throw.fly(target, Vector3.new(0, 40, 0), nil, { Fx = "Hit", Text = "RAGDOLL!" })
		end,
	},
	Fling = {
		Mini = true,
		Run = function(target: Model)
			local dir = rng:NextUnitVector()
			Throw.fly(target, Vector3.new(dir.X, 0, dir.Z).Unit * 130 + Vector3.new(0, 110, 0), nil, { Fx = "Hit", Text = "FLUNG!", Spin = 18 })
		end,
	},
	Freeze = {
		Mini = true,
		Run = function(target: Model)
			local root = rootOf(target)
			if not root or not mark(target, "Freeze") then
				return
			end
			if Ragdoll.isRagdolled(target) then
				Ragdoll.stop(target)
			end
			root.Anchored = true
			local ice = part({
				Name = "AdminIce",
				Size = Vector3.new(5, 7, 5),
				CFrame = root.CFrame,
				Color = Color3.fromRGB(150, 220, 255),
				Material = Enum.Material.Ice,
				Transparency = 0.45,
				CanCollide = false,
				Parent = workspace,
			})
			pop(target, "FROZEN!")
			task.delay(6, function()
				ice:Destroy()
				if root.Parent then
					root.Anchored = false
				end
				unmark(target, "Freeze")
			end)
		end,
	},
	Tiny = {
		Mini = true,
		Run = function(target: Model)
			scale(target, 0.4, 20, "TINY!")
		end,
	},
	Spin = {
		Mini = true,
		Run = function(target: Model)
			local root = rootOf(target)
			if not root or not mark(target, "Spin") then
				return
			end
			local attachment = Instance.new("Attachment")
			attachment.Name = "AdminSpin"
			attachment.Parent = root
			local spin = Instance.new("AngularVelocity")
			spin.Attachment0 = attachment
			spin.AngularVelocity = Vector3.new(0, 30, 0)
			spin.MaxTorque = math.huge
			spin.RelativeTo = Enum.ActuatorRelativeTo.World
			spin.Parent = root
			pop(target, "SPIN!")
			task.delay(6, function()
				spin:Destroy()
				attachment:Destroy()
				unmark(target, "Spin")
			end)
		end,
	},
	Disco = {
		Mini = true,
		Run = function(target: Model)
			if not mark(target, "Disco") then
				return
			end
			local light = Instance.new("Highlight")
			light.Name = "AdminDisco"
			light.FillTransparency = 0.25
			light.OutlineTransparency = 0
			light.Parent = target
			pop(target, "DISCO!")
			task.spawn(function()
				local started = os.clock()
				while os.clock() - started < 10 and light.Parent do
					local color = Color3.fromHSV((os.clock() * 1.5) % 1, 0.8, 1)
					light.FillColor = color
					light.OutlineColor = Color3.fromHSV((os.clock() * 1.5 + 0.5) % 1, 0.8, 1)
					task.wait(0.1)
				end
				light:Destroy()
				unmark(target, "Disco")
			end)
		end,
	},
	Giant = {
		Run = function(target: Model)
			scale(target, 2.2, 20, "GIANT!")
		end,
	},
	Rocket = {
		Run = function(target: Model)
			local torso = target:FindFirstChild("UpperTorso") or target:FindFirstChild("Torso")
			Throw.fly(target, Vector3.new(0, 260, 0), nil, { Fx = "Hit", Text = "ROCKET!", Fire = true, Spin = 6 })
			if torso then
				local smoke = Instance.new("Smoke")
				smoke.Color = Color3.fromRGB(230, 230, 230)
				smoke.Size = 3
				smoke.RiseVelocity = 0
				smoke.Parent = torso
				task.delay(3, function()
					smoke:Destroy()
				end)
			end
		end,
	},
	Jail = {
		Run = function(target: Model)
			local root = rootOf(target)
			if not root or not mark(target, "Jail") then
				return
			end
			if Ragdoll.isRagdolled(target) then
				Ragdoll.stop(target)
			end
			local base = CFrame.new(root.Position - Vector3.new(0, 2.5, 0))
			local cage = Instance.new("Model")
			cage.Name = "AdminJail"
			local bar = { Color = Color3.fromRGB(40, 40, 50), Material = Enum.Material.Metal, Parent = cage }
			for i = 0, 11 do
				local a = i / 12 * math.pi * 2
				local props = table.clone(bar)
				props.Size = Vector3.new(0.4, 8, 0.4)
				props.CFrame = base * CFrame.new(math.cos(a) * 3.5, 4, math.sin(a) * 3.5)
				part(props)
			end
			local roof = table.clone(bar)
			roof.Shape = Enum.PartType.Cylinder
			roof.Size = Vector3.new(0.6, 8, 8)
			roof.CFrame = base * CFrame.new(0, 8.2, 0) * CFrame.Angles(0, 0, math.rad(90))
			part(roof)
			local floor = table.clone(bar)
			floor.Shape = Enum.PartType.Cylinder
			floor.Size = Vector3.new(0.6, 8, 8)
			floor.CFrame = base * CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0, math.rad(90))
			part(floor)
			cage.Parent = workspace
			root.CFrame = base * CFrame.new(0, 3.2, 0)
			pop(target, "JAILED!")
			task.delay(12, function()
				cage:Destroy()
				unmark(target, "Jail")
			end)
		end,
	},
	Bring = {
		Run = function(target: Model, admin: Model)
			local adminRoot = rootOf(admin)
			if not adminRoot then
				return
			end
			if Ragdoll.isRagdolled(target) then
				Ragdoll.stop(target)
			end
			target:PivotTo(adminRoot.CFrame * CFrame.new(math.random(-4, 4), 0, -5) * CFrame.Angles(0, math.pi, 0))
			pop(target, "BROUGHT!")
		end,
	},
	Explode = {
		Run = function(target: Model)
			local root = rootOf(target)
			if not root then
				return
			end
			local center = root.Position
			local blast = Instance.new("Explosion")
			blast.Position = center
			blast.BlastPressure = 0
			blast.DestroyJointRadiusPercent = 0
			blast.BlastRadius = 14
			blast.Parent = workspace
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local otherRoot = character and rootOf(character)
				if character and otherRoot and (otherRoot.Position - center).Magnitude < 16 then
					Carry.free(character)
					local away = otherRoot.Position - center
					away = if away.Magnitude > 0.5 then away.Unit else rng:NextUnitVector()
					Throw.fly(character, away * 90 + Vector3.new(0, 90, 0), nil, { Fx = "Hit", Text = "KABOOM!", Spin = 16 })
				end
			end
		end,
	},
	Invisible = {
		Run = function(target: Model)
			if not mark(target, "Invisible") then
				return
			end
			local before: { [BasePart]: number } = {}
			for _, d in target:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					before[d] = d.Transparency
					d.Transparency = 1
				end
			end
			pop(target, "POOF!")
			task.delay(10, function()
				for inst, t in before do
					if inst.Parent then
						inst.Transparency = t
					end
				end
				unmark(target, "Invisible")
			end)
		end,
	},
}

-- the order the panel shows them in
Admin.Order = { "Ragdoll", "Fling", "Freeze", "Tiny", "Spin", "Disco", "Giant", "Rocket", "Jail", "Bring", "Explode", "Invisible" }

local function rank(player: Player): string?
	if player:GetAttribute("Admin") then
		return "Admin"
	elseif player:GetAttribute("MiniAdmin") then
		return "MiniAdmin"
	end
	return nil
end

local function run(admin: Player, name: string, target: Player)
	local character = target.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	Carry.letGo(character, "Drop")
	Carry.free(character)
	local ok, err = pcall(Admin.Commands[name].Run, character, admin.Character)
	if not ok then
		warn("[Admin] " .. name .. " failed: " .. tostring(err))
	end
	if target ~= admin then
		Remotes.notify(target, admin.DisplayName .. " used " .. name .. " on you!")
	end
end

function Admin.Start()
	local function onPlayer(player: Player)
		if player.UserId == CREATOR_ID or player.UserId == game.CreatorId then
			player:SetAttribute("Admin", true)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)

	Remotes.event("AdminCommand").OnServerEvent:Connect(function(admin, name, targetId)
		local level = rank(admin)
		local command = typeof(name) == "string" and Admin.Commands[name]
		if not level or not command or typeof(targetId) ~= "number" then
			return
		end
		if level == "MiniAdmin" and (not command.Mini or targetId == 0) then
			return
		end
		local everyone = targetId == 0
		local t = os.clock()
		if t - (lastUse[admin] or -math.huge) < (if everyone then EVERYONE_COOLDOWN else COOLDOWN) then
			Remotes.notify(admin, "Slow down! Try again in a moment.")
			return
		end
		lastUse[admin] = t
		if everyone then
			for _, player in Players:GetPlayers() do
				if player ~= admin then
					task.spawn(run, admin, name, player)
				end
			end
		else
			local target = Players:GetPlayerByUserId(targetId)
			if target then
				run(admin, name, target)
			end
		end
	end)
end

return Admin
