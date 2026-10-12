-- Troll gameplay on the client: Grab prompts on other players, the big THROW button ("Press Q", changes color)
-- that turns into ESCAPE while you're carried, carry poses on every carrying / carried body, throw counts above
-- heads, and the BONK / YEET pop-ups. The server decides everything (Server/Carry, Server/Throw).
local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local CarryPoses = require(Shared:WaitForChild("CarryPoses"))
local UI = require(ReplicatedStorage:WaitForChild("RBLX_UI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local grabRemote = remotes:WaitForChild("Grab") :: RemoteEvent
local throwRemote = remotes:WaitForChild("Throw") :: RemoteEvent
local escapeRemote = remotes:WaitForChild("Escape") :: RemoteEvent
local fxRemote = remotes:WaitForChild("Fx") :: RemoteEvent
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent
local needEscapeRemote = remotes:WaitForChild("NeedEscape") :: RemoteEvent

local G = GameConfig.Grab
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Ragdoll.startClient()

local app = UI.new({ Name = "Troll", Theme = "light", DisplayOrder = 9 })
app:EnablePrompts({ Root = workspace })

notifyRemote.OnClientEvent:Connect(function(text: string)
	if typeof(text) == "string" then
		app:Notify({ Text = text, Duration = 2.5 })
	end
end)

-- out of escapes: offer the Escape product (used at once when bought)
needEscapeRemote.OnClientEvent:Connect(function()
	remotes:WaitForChild("Buy"):FireServer("Product", "Escape")
end)

local prices = ReplicatedStorage:WaitForChild("Prices")
local StoreConfig = require(Shared:WaitForChild("Store"))
local function escapePrice(): number
	local live = prices:GetAttribute("Product_Escape")
	return if typeof(live) == "number" then live else StoreConfig.Products.Escape.Price
end

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function myCharacter(): Model?
	return player.Character
end

-- carry poses ----------------------------------------------------------------------------------------------------
-- Every client poses every carrying / carried body itself, after Roblox's animations each frame.
local jointCache: { [Model]: { [string]: any } } = {}
local posed: { [Model]: { [string]: boolean } } = {}

local function jointsOf(character: Model): { [string]: any }
	local cache = jointCache[character]
	if cache then
		return cache
	end
	cache = {}
	for _, d in character:GetDescendants() do
		if (d:IsA("AnimationConstraint") or d:IsA("Motor6D")) and d.Name ~= "Root" and d.Name ~= "RootJoint" then
			cache[d.Name] = d
		end
	end
	jointCache[character] = cache
	return cache
end

local function unpose(character: Model)
	local wrote = posed[character]
	if wrote then
		local joints = jointsOf(character)
		for name in wrote do
			local joint = joints[name]
			if joint and joint.Parent then
				joint.Transform = CFrame.identity
			end
		end
		posed[character] = nil
	end
end

-- short code animations on top of everything: item swings, sitting on a flying carpet, aiming the grapple
local SWING_TIME = 0.4
local function overlay(character: Model, angles: { [string]: { number } }?): { [string]: { number } }?
	local out = angles
	local swingAt = character:GetAttribute("SwingAt")
	if typeof(swingAt) == "number" then
		local age = serverNow() - swingAt
		if age >= -0.05 and age < SWING_TIME then
			out = out or {}
			local p = math.clamp(age / SWING_TIME, 0, 1)
			if character:GetAttribute("SwingKind") == "Hammer" then
				-- raise the hammer high, then smash it down
				local a = if p < 0.35 then 90 + (p / 0.35) * 85 else 175 - ((p - 0.35) / 0.65) * 145
				out.RightShoulder = { a, 0, 8 }
				out.RightElbow = { 8, 0, 0 }
			else
				-- a big sideways swipe across the body
				local sweep = if p < 0.3 then 55 + (p / 0.3) * 20 else 75 - ((p - 0.3) / 0.7) * 140
				out.RightShoulder = { 88, sweep, 0 }
				out.RightElbow = { 12, 0, 0 }
			end
		end
	end
	if character:GetAttribute("Flying") then
		out = out or {}
		out.LeftHip = { 88, 0, -28 }
		out.RightHip = { 88, 0, 28 }
		out.LeftKnee = { -105, 0, 0 }
		out.RightKnee = { -105, 0, 0 }
		out.LeftShoulder = out.LeftShoulder or { 25, 0, -30 }
		out.RightShoulder = out.RightShoulder or { 25, 0, 30 }
	end
	local grappleAt = character:GetAttribute("GrappleAt")
	if typeof(grappleAt) == "number" and serverNow() - grappleAt < 1.2 then
		out = out or {}
		out.RightShoulder = { 160, 0, 10 }
		out.RightElbow = { 0, 0, 0 }
	end
	return out
end

RunService.PreSimulation:Connect(function()
	local t = os.clock()
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		if not character:IsA("Model") then
			continue
		end
		local poseName = character:GetAttribute("CarryPose")
		local role = "Carrier"
		if not poseName then
			poseName = character:GetAttribute("CarriedPose")
			role = "Target"
		end
		local angles = nil
		if not Ragdoll.isRagdolled(character) then
			if poseName then
				angles = CarryPoses.get(poseName)[role](t)
			end
			angles = overlay(character, angles)
		end
		if angles then
			local joints = jointsOf(character)
			local now = {}
			for name, cf in CarryPoses.transforms(angles) do
				local joint = joints[name]
				if joint and joint.Parent then
					joint.Transform = cf
					now[name] = true
				end
			end
			local wrote = posed[character]
			if wrote then
				for name in wrote do
					if not now[name] and joints[name] then
						joints[name].Transform = CFrame.identity
					end
				end
			end
			posed[character] = now
		elseif posed[character] then
			unpose(character)
		end
	end
end)

CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	jointCache[character] = nil
	posed[character] = nil
end)

-- grab prompts ---------------------------------------------------------------------------------------------------
local prompts: { [Model]: ProximityPrompt } = {}

local function canGrab(target: Model): boolean
	local me = myCharacter()
	if not me or me == target or Ragdoll.isRagdolled(me) or me:GetAttribute("Carrying") or me:GetAttribute("Carried") then
		return false
	end
	if target:GetAttribute("Carried") or target:GetAttribute("Carrying") or target:GetAttribute("Thrown") then
		return false
	end
	local now = serverNow()
	if (target:GetAttribute("ProtectedUntil") or 0) > now or (target:GetAttribute("ImmuneUntil") or 0) > now then
		return false
	end
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

local function displayName(character: Model): string
	local owner = Players:GetPlayerFromCharacter(character)
	return if owner then owner.DisplayName else character.Name
end

local function addPrompt(character: Instance)
	if not character:IsA("Model") or character == myCharacter() or prompts[character] then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not character.Parent or character == myCharacter() then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GrabPrompt"
	prompt.ActionText = "Grab"
	prompt.ObjectText = displayName(character)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = G.PromptRange
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt:SetAttribute("RBLX_UI", true)
	prompt.Parent = root
	prompt.Triggered:Connect(function()
		if canGrab(character) then
			grabRemote:FireServer(character)
		end
	end)
	prompts[character] = prompt
end

CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(function(character)
	task.spawn(addPrompt, character)
end)
CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	local prompt = prompts[character]
	if prompt then
		prompt:Destroy()
		prompts[character] = nil
	end
end)
for _, character in CollectionService:GetTagged("TrollCharacter") do
	task.spawn(addPrompt, character)
end

task.spawn(function()
	while true do
		task.wait(0.2)
		for character, prompt in prompts do
			if not character.Parent then
				prompt:Destroy()
				prompts[character] = nil
			else
				prompt.Enabled = canGrab(character)
			end
		end
	end
end)

-- THROW / ESCAPE button -----------------------------------------------------------------------------------------
local THROW_COLORS = { "blue", "gold", "red", "purple", "equip", "sky" }

local holder = Instance.new("Frame")
holder.Name = "ThrowHolder"
holder.BackgroundTransparency = 1
holder.AnchorPoint = Vector2.new(0.5, 1)
holder.Position = UDim2.new(0.5, 0, 1, -18)
holder.Size = UDim2.fromOffset(300, 150)
holder.Parent = app.Gui
local holderScale = Instance.new("UIScale")
holderScale.Parent = holder

local timerLabel = app:Label(holder, {
	Text = "",
	TextScaled = true,
	Alignment = Enum.TextXAlignment.Center,
	Color = Color3.fromRGB(255, 255, 255),
	Position = UDim2.fromOffset(0, -34),
	Size = UDim2.new(1, 0, 0, 30),
	Visible = false,
})
local hint = app:Label(holder, {
	Text = "Press Q",
	TextScaled = true,
	Alignment = Enum.TextXAlignment.Center,
	Color = Color3.fromRGB(110, 235, 90),
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, 40),
})

local mode = "throw" -- or "escape"
local lastNudge = 0

local function throw()
	local me = myCharacter()
	if mode == "escape" then
		escapeRemote:FireServer()
		return
	end
	if me and me:GetAttribute("Carrying") then
		throwRemote:FireServer(workspace.CurrentCamera.CFrame.LookVector)
	elseif os.clock() - lastNudge > 3 then
		lastNudge = os.clock()
		app:Notify({ Text = "Grab someone first: walk up to a player and press E!", Duration = 2.5 })
	end
end

local button = app:Button(holder, {
	Text = "THROW",
	Color = "blue",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.fromOffset(300, 104),
	OnActivated = throw,
})
UI.Style.setFont(button, Enum.Font.FredokaOne)
local buttonLabel = UI.Style.part(button, "Label")
if buttonLabel and buttonLabel:IsA("TextLabel") then
	buttonLabel.TextScaled = true
end

ContextActionService:BindAction("TrollThrow", function(_, state)
	if state == Enum.UserInputState.Begin and mode == "throw" then
		throw()
		return Enum.ContextActionResult.Sink
	end
	return Enum.ContextActionResult.Pass
end, false, G.ThrowKey, G.ThrowPad)

local escapeBound = false
local function bindEscape(on: boolean)
	if on == escapeBound then
		return
	end
	escapeBound = on
	if on then
		ContextActionService:BindAction("TrollEscape", function(_, state)
			if state == Enum.UserInputState.Begin then
				escapeRemote:FireServer()
				return Enum.ContextActionResult.Sink
			end
			return Enum.ContextActionResult.Pass
		end, false, G.EscapeKey, G.EscapePad)
	else
		ContextActionService:UnbindAction("TrollEscape")
	end
end

local function keyText(keyboard: string, pad: string): string
	local kind = UI.Style.inputKind()
	if kind == "gamepad" then
		return "Press " .. pad
	elseif kind == "touch" then
		return ""
	end
	return "Press " .. keyboard
end

local colorIndex = 1
local lastColor = 0
local function refresh()
	local me = myCharacter()
	local carried = me ~= nil and me:GetAttribute("Carried") == true
	local carrying = me ~= nil and me:GetAttribute("Carrying") ~= nil
	local newMode = if carried then "escape" else "throw"
	if newMode ~= mode then
		mode = newMode
		bindEscape(mode == "escape")
		if mode == "escape" then
			UI.Style.setColor(button, "red")
		else
			UI.Style.setColor(button, THROW_COLORS[colorIndex])
		end
	end
	if mode == "escape" then
		local left = player:GetAttribute("Escapes") or 0
		UI.Style.setText(button, "ESCAPE")
		local keys = keyText("E", "X")
		local extra = if left > 0 then "(" .. left .. " left)" else "R$ " .. escapePrice()
		hint.Text = keys .. (if keys ~= "" then "  " else "") .. extra
	else
		UI.Style.setText(button, "THROW")
		hint.Text = keyText("Q", "R2")
		if os.clock() - lastColor > (if carrying then 0.35 else 1.6) then
			lastColor = os.clock()
			colorIndex = colorIndex % #THROW_COLORS + 1
			UI.Style.setColor(button, THROW_COLORS[colorIndex])
		end
	end
	local holderOf = if carried then me else nil
	if carrying and me then
		local target = nil
		for _, c in CollectionService:GetTagged("TrollCharacter") do
			if c.Name == me:GetAttribute("Carrying") and c:GetAttribute("Carried") then
				target = c
			end
		end
		holderOf = target
	end
	local untilTime = holderOf and holderOf:GetAttribute("CarriedUntil")
	if untilTime then
		local left = math.max(0, math.ceil(untilTime - serverNow()))
		timerLabel.Text = string.format(if carried then "Free in %d:%02d" else "%d:%02d left", left // 60, left % 60)
		timerLabel.Visible = true
	else
		timerLabel.Visible = false
	end
	hint.Visible = hint.Text ~= ""
end

local function layout()
	local size = app.Gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local phone = math.min(size.X, size.Y) < 600
	local fit = math.clamp(math.min(size.X / 1100, size.Y / 640), 0.55, 1.3)
	holderScale.Scale = if phone then fit * 0.62 else fit * 0.8
	holder.Position = if phone then UDim2.new(0.5, 0, 1, -8) else UDim2.new(0.5, 0, 1, -18)
end
app.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

RunService.Heartbeat:Connect(refresh)

-- aim arc: while you carry someone, dots show where a (normal) throw would fly, the same math as Server/Throw
local T = GameConfig.Throw
local DOTS = 18
local dots: { BasePart } = {}
local arcFolder = Instance.new("Folder")
arcFolder.Name = "ThrowArc"
arcFolder.Parent = workspace
for i = 1, DOTS do
	local dot = Instance.new("Part")
	dot.Name = "Dot"
	dot.Shape = Enum.PartType.Ball
	dot.Anchored = true
	dot.CanCollide = false
	dot.CanQuery = false
	dot.CanTouch = false
	dot.CastShadow = false
	dot.Material = Enum.Material.Neon
	dot.Size = Vector3.one * (1.6 - i * 0.04)
	dot.Transparency = 1
	dot.Parent = arcFolder
	dots[i] = dot
end
local arcParams = RaycastParams.new()
arcParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.RenderStepped:Connect(function()
	local me = myCharacter()
	local root = me and me:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not me or not root or not me:GetAttribute("Carrying") then
		for _, dot in dots do
			dot.Transparency = 1
		end
		return
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else root.CFrame.LookVector
	local lift = math.clamp(look.Y, -0.2, 0.8)
	local velocity = flat * T.Speed + Vector3.new(0, T.Up + lift * 35, 0) + root.AssemblyLinearVelocity * 0.5
	local gravity = Vector3.new(0, -workspace.Gravity, 0)
	local start = root.Position + Vector3.new(0, 2, 0)
	local ignore: { Instance } = { me, arcFolder }
	for _, other in CollectionService:GetTagged("TrollCharacter") do
		if other:GetAttribute("Carried") then
			table.insert(ignore, other) -- the body in your arms
		end
	end
	arcParams.FilterDescendantsInstances = ignore
	local hidden = false
	local last = start
	local hue = (os.clock() * 0.4) % 1
	for i, dot in dots do
		local t = i * 0.07
		local point = start + velocity * t + 0.5 * gravity * t * t
		if not hidden then
			local hit = workspace:Raycast(last, point - last, arcParams)
			if hit then
				point = hit.Position
				hidden = true -- dots stop where the throw would land
				dot.Position = point
				dot.Transparency = 0.1
				dot.Color = Color3.fromRGB(255, 255, 255)
				last = point
				continue
			end
		end
		dot.Position = point
		dot.Transparency = if hidden then 1 else 0.25
		dot.Color = Color3.fromHSV((hue + i * 0.04) % 1, 0.55, 1)
		last = point
	end
end)

-- throw counts above heads -------------------------------------------------------------------------------------
local counters: { [Model]: BillboardGui } = {}

local function tierColor(n: number): Color3
	if n >= 500 then
		return Color3.fromHSV((os.clock() * 0.25) % 1, 0.6, 1)
	elseif n >= 100 then
		return Color3.fromRGB(205, 140, 255)
	elseif n >= 50 then
		return Color3.fromRGB(110, 190, 255)
	elseif n >= 10 then
		return Color3.fromRGB(120, 240, 120)
	end
	return Color3.fromRGB(255, 255, 255)
end

local function addCounter(character: Instance)
	if not character:IsA("Model") or counters[character] then
		return
	end
	local owner = Players:GetPlayerFromCharacter(character)
	if not owner then
		return
	end
	local head = character:WaitForChild("Head", 10)
	if not head or not character.Parent then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "ThrowCount"
	gui.Adornee = head
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(4.4, 0.9)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2.85, 0)
	gui.MaxDistance = 90
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	label.Parent = gui
	local function update()
		local n = owner:GetAttribute("Throws") or 0
		label.Text = n .. (if n == 1 then " Throw" else " Throws")
		label.TextColor3 = tierColor(n)
	end
	update()
	local conn = owner:GetAttributeChangedSignal("Throws"):Connect(update)
	gui.Destroying:Connect(function()
		conn:Disconnect()
	end)
	gui.Parent = playerGui
	counters[character] = gui
end

CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(function(character)
	task.spawn(addCounter, character)
end)
CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	local gui = counters[character]
	if gui then
		gui:Destroy()
		counters[character] = nil
	end
end)
for _, character in CollectionService:GetTagged("TrollCharacter") do
	task.spawn(addCounter, character)
end

-- pop-ups: YEET, SUPER THROW, BONK + stars, OOF, ESCAPED -----------------------------------------------------------
local function headOf(character: Instance): BasePart?
	local head = character:FindFirstChild("Head")
	return if head and head:IsA("BasePart") then head else nil
end

local function popText(character: Instance, text: string, color: Color3, size: number)
	local head = headOf(character)
	if not head then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "TrollPop"
	gui.Adornee = head
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(size, size * 0.3)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
	gui.MaxDistance = 160
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.fromRGB(20, 20, 30)
	label.Rotation = math.random(-12, 12)
	label.Parent = gui
	gui.Parent = playerGui
	local info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(gui, info, { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(label, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.6), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.2, function()
		gui:Destroy()
	end)
end

local stars: { [Instance]: { gui: BillboardGui, labels: { TextLabel }, untilTime: number } } = {}

local function addStars(character: Instance)
	local head = headOf(character)
	if not head then
		return
	end
	local existing = stars[character]
	if existing then
		existing.untilTime = os.clock() + 2.6
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "BonkStars"
	gui.Adornee = head
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(4, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.1, 0)
	local labels = {}
	for i = 1, 5 do
		local star = Instance.new("TextLabel")
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Size = UDim2.fromScale(0.22, 0.44)
		star.Font = Enum.Font.FredokaOne
		star.TextScaled = true
		star.Text = "★"
		star.TextColor3 = Color3.fromRGB(255, 225, 60)
		star.TextStrokeTransparency = 0
		star.TextStrokeColor3 = Color3.fromRGB(120, 80, 0)
		star.Parent = gui
		labels[i] = star
	end
	gui.Parent = playerGui
	stars[character] = { gui = gui, labels = labels, untilTime = os.clock() + 2.6 }
end

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for character, s in stars do
		if t > s.untilTime or not character.Parent then
			s.gui:Destroy()
			stars[character] = nil
		else
			for i, star in s.labels do
				local a = t * 5 + i * (math.pi * 2 / #s.labels)
				star.Position = UDim2.fromScale(0.5 + math.cos(a) * 0.38, 0.5 + math.sin(a) * 0.18)
				star.ZIndex = if math.sin(a) > 0 then 2 else 1
			end
		end
	end
end)

local YEETS = { "YEET!", "BYE!", "WHEEE!", "SEE YA!", "YEET!" }

-- a ring that grows and fades where the hammer lands
local function shockwave(character: Instance)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local ring = Instance.new("Part")
	ring.Name = "Shockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(140, 180, 255)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.3, 2, 2)
	ring.CFrame = CFrame.new(torso.Position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, 22, 22),
		Transparency = 1,
	}):Play()
	task.delay(0.5, function()
		ring:Destroy()
	end)
end

-- a white flash and a camera shake (Ragdoll Everyone)
local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.Size = UDim2.fromScale(1, 1)
flash.ZIndex = 50
flash.Parent = app.Gui
local function boom()
	flash.BackgroundTransparency = 0.15
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	local camera = workspace.CurrentCamera
	local started = os.clock()
	local name = "TrollShake"
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local age = os.clock() - started
		if age > 0.6 then
			RunService:UnbindFromRenderStep(name)
			return
		end
		local power = (1 - age / 0.6) * 0.6
		camera.CFrame *= CFrame.new(math.random() * power - power / 2, math.random() * power - power / 2, 0)
	end)
end

fxRemote.OnClientEvent:Connect(function(kind: string, character: Instance, text: string?)
	if kind == "Boom" then
		boom()
		return
	end
	if typeof(character) ~= "Instance" then
		return
	end
	if kind == "Hit" then
		popText(character, if typeof(text) == "string" then text else "SLAP!", Color3.fromRGB(255, 235, 120), 5)
	elseif kind == "Hammer" then
		popText(character, if typeof(text) == "string" then text else "BANNED!", Color3.fromRGB(255, 80, 80), 8)
		shockwave(character)
		addStars(character)
	elseif kind == "Throw" then
		popText(character, YEETS[math.random(#YEETS)], Color3.fromRGB(255, 255, 255), 5)
	elseif kind == "SuperThrow" then
		popText(character, "SUPER THROW!", Color3.fromRGB(255, 210, 60), 8)
	elseif kind == "Bonk" then
		popText(character, "BONK!", Color3.fromRGB(255, 120, 90), 5)
		addStars(character)
	elseif kind == "Knock" then
		popText(character, "OOF!", Color3.fromRGB(150, 210, 255), 4)
	elseif kind == "Escape" then
		popText(character, "ESCAPED!", Color3.fromRGB(120, 255, 140), 6)
	elseif kind == "Grab" then
		popText(character, "GOTCHA!", Color3.fromRGB(255, 170, 230), 4.5)
	elseif kind == "Burn" then
		popText(character, "HOT HOT HOT!", Color3.fromRGB(255, 140, 40), 6)
	end
end)
