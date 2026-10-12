--!strict
-- Original Midnight button feel: centered growth, word caps, lip press, hover ticks and click sounds.
-- Start explicitly for a package-owned root. Destroy the controller to release every owned resource.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Audio = require(script.Parent:WaitForChild("AudioConfig"))
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))

local UiFx = {}
UiFx.HOVER_SCALE = 1.045
UiFx.PRESS_SCALE = 0.93
local HOVER_INFO = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS_INFO = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RELEASE_INFO = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local GAPS: { [string]: number } = { hover = 0.06 }
local config: { [string]: any } = {}
for kind, def in Audio.Ui do config[kind] = table.clone(def) end
local sounds: { [string]: Sound } = {}
local last: { [string]: number } = {}
local muted = false
local roots: { [Instance]: any } = {}
local attachments: { [Instance]: any } = {}
local lifts: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function UiFx.destroyAudio()
	for _, sound in sounds do sound:Destroy() end
	table.clear(sounds)
	table.clear(last)
end

-- Supply the direct map or { Ui = map }. Omitted kinds keep their defaults; false disables one kind.
function UiFx.configureAudio(overrides: { [string]: any })
	local map = overrides.Ui or overrides
	for kind, def in map do
		assert(type(kind) == "string", "Sound names must be strings")
		if def == false then
			config[kind] = nil
		else
			assert(type(def) == "table", "Sound settings must be a table or false")
			local nextDef = table.clone(config[kind] or { volume = 0.2, speed = 1 })
			for k, v in def do nextDef[k] = v end
			assert(type(nextDef.id) == "number" or type(nextDef.id) == "string", "Sound id must be an asset id or URI")
			assert(type(nextDef.volume) == "number" and nextDef.volume == nextDef.volume, "Invalid sound volume")
			assert(type(nextDef.speed) == "number" and nextDef.speed == nextDef.speed, "Invalid sound speed")
			nextDef.volume = math.clamp(nextDef.volume, 0, 10)
			nextDef.speed = math.clamp(nextDef.speed, 0.05, 20)
			config[kind] = nextDef
		end
	end
	UiFx.destroyAudio()
end

function UiFx.setMuted(value: boolean)
	muted = value == true
	if muted then for _, sound in sounds do sound:Stop() end end
end
function UiFx.isMuted(): boolean return muted end

local function soundFor(kind: string): Sound?
	if sounds[kind] then return sounds[kind] end
	local def = config[kind]
	if not def then return nil end
	local s = Instance.new("Sound")
	s.Name = "RBLX_UI_" .. kind
	local id = tostring(def.id)
	s.SoundId = if string.find(id, "://", 1, true) then id else "rbxassetid://" .. id
	s.Volume = def.volume
	s.PlaybackSpeed = def.speed or 1
	s.Parent = SoundService
	sounds[kind] = s
	return s
end

function UiFx.play(kind: string)
	if muted then return end
	local gap = GAPS[kind]
	local now = os.clock()
	if gap and last[kind] and now - last[kind] < gap then return end
	last[kind] = now
	local sound = soundFor(kind)
	if sound then sound.TimePosition = 0; sound:Play() end
end

local function tooBig(b: GuiButton): boolean
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local v, a = cam.ViewportSize, b.AbsoluteSize
	return a.X > v.X * 0.45 or a.Y > v.Y * 0.45
end
local function hasLayout(parent: Instance?): boolean
	return parent ~= nil and parent:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
end
local function centreAnchor(g: GuiObject)
	local a, size, p = g.AnchorPoint, g.Size, g.Position
	if a.X == 0.5 and a.Y == 0.5 then return end
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.new(p.X.Scale + (0.5 - a.X) * size.X.Scale, p.X.Offset + (0.5 - a.X) * size.X.Offset,
		p.Y.Scale + (0.5 - a.Y) * size.Y.Scale, p.Y.Offset + (0.5 - a.Y) * size.Y.Offset)
end
local function inRoot(root: Instance, node: Instance): boolean
	return node == root or node:IsDescendantOf(root)
end
local function nestedLooks(look: GuiObject): { Instance }
	local list = {}
	for _, d in look:GetDescendants() do
		if d:IsA("UIScale") and d.Name == "Fx" and d.Parent and d.Parent ~= look then table.insert(list, d.Parent) end
	end
	return list
end

local function attach(root: Instance, b: GuiButton): (() -> ())?
	if attachments[b] or not inRoot(root, b) then return nil end
	local holder: GuiObject = b
	local parent = b.Parent
	if b.BackgroundTransparency >= 1 and b.Size == UDim2.fromScale(1, 1) and parent and parent:IsA("GuiObject")
		and parent ~= root and not b:FindFirstChild("Visual") and #b:GetChildren() <= 2 then holder = parent end
	local visual = holder:FindFirstChild("Visual")
	local target: GuiObject? = nil
	local free = false
	if visual and visual:IsA("GuiObject") then target = visual
	elseif not hasLayout(holder.Parent) then target = holder; free = true end
	local fx: UIScale? = nil
	local ownsFx = false
	if target then
		local own = target:FindFirstChildOfClass("UIScale")
		if not own then
			local made = Instance.new("UIScale")
			made.Name = "Fx"
			made.Parent = target
			fx = made
			ownsFx = true
		elseif own.Name == "Fx" then fx = own end
	end
	local alive = true
	local hovered, focused, pressed = false, false, false
	local generation = 0
	local tween: Tween? = nil
	local completion: RBXScriptConnection? = nil
	local heldConnection: RBXScriptConnection? = nil
	local conns: { RBXScriptConnection } = {}
	local lifted: { GuiObject } = {}
	local function bind(signal: RBXScriptSignal, callback: any) table.insert(conns, signal:Connect(callback)) end
	local function permitted(): boolean
		return alive and inRoot(root, b) and UiStyle.isEnabled(b) and b:GetAttribute("NoFx") ~= true
	end
	local function lift(on: boolean)
		if on and #lifted == 0 then
			local node: Instance? = holder
			for _ = 1, 4 do
				if not node or node == root or not node:IsA("GuiObject") or node:IsA("ScrollingFrame") or node:GetAttribute("RBLX_UINoLift") == true then break end
				local p = node.Parent
				if not p or p:IsA("LayerCollector") then break end
				local record = lifts[node]
				if not record then record = { count = 0, base = node.ZIndex }; lifts[node] = record end
				record.count += 1
				node.ZIndex = record.base + 6
				table.insert(lifted, node)
				node = p
			end
		elseif not on then
			for _, node in lifted do
				local record = lifts[node]
				if record then
					record.count -= 1
					if record.count == 0 then node.ZIndex = record.base; lifts[node] = nil end
				end
			end
			table.clear(lifted)
		end
	end
	local function cancelTween()
		if completion then completion:Disconnect(); completion = nil end
		if tween then tween:Cancel(); tween:Destroy(); tween = nil end
	end
	local function go(scale: number, info: TweenInfo)
		if not alive or not fx then return end
		if scale ~= 1 and not permitted() then return end
		if free and target then centreAnchor(target) end
		if scale ~= 1 then lift(true) end
		cancelTween()
		local t = TweenService:Create(fx, info, { Scale = scale })
		tween = t
		completion = t.Completed:Connect(function(state)
			if tween ~= t then return end
			if completion then completion:Disconnect(); completion = nil end
			tween = nil
			if state == Enum.PlaybackState.Completed and scale == 1 then lift(false) end
			t:Destroy()
		end)
		t:Play()
	end
	local function releaseHeld()
		if heldConnection then heldConnection:Disconnect(); heldConnection = nil end
	end
	local function rest()
		if not alive then return end
		pressed = false
		releaseHeld()
		go(if permitted() and (hovered or focused) and not tooBig(b) then UiFx.HOVER_SCALE else 1, RELEASE_INFO)
	end
	local function reset()
		generation += 1
		hovered, focused, pressed = false, false, false
		releaseHeld()
		cancelTween()
		if fx then fx.Scale = 1 end
		if target then UiStyle.setCaps(target, 1, nestedLooks(target)) end
		UiStyle.sink(b, false)
		lift(false)
	end
	if fx and target then
		local motion, look = fx, target
		bind(motion:GetPropertyChangedSignal("Scale"), function()
			if alive then UiStyle.setCaps(look, motion.Scale, nestedLooks(look)) end
		end)
	end
	bind(b.MouseEnter, function()
		if UserInputService:GetLastInputType() == Enum.UserInputType.Touch or not permitted() or tooBig(b) then return end
		hovered = true
		if not pressed then go(UiFx.HOVER_SCALE, HOVER_INFO) end
		UiFx.play("hover")
	end)
	bind(b.MouseLeave, function() hovered = false; rest() end)
	bind(b.SelectionGained, function()
		if not permitted() or tooBig(b) then return end
		focused = true
		if not pressed then go(UiFx.HOVER_SCALE, HOVER_INFO) end
	end)
	bind(b.SelectionLost, function() focused = false; rest() end)
	bind(b.InputBegan, function(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch
			and input.KeyCode ~= Enum.KeyCode.ButtonA then return end
		if not permitted() or tooBig(b) then return end
		generation += 1
		pressed = true
		releaseHeld()
		heldConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then rest() end
		end)
		go(UiFx.PRESS_SCALE, PRESS_INFO)
	end)
	bind(b.InputEnded, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then rest() end
	end)
	bind(b.Activated, function()
		if not permitted() then return end
		UiFx.play("click")
		if tooBig(b) then return end
		generation += 1
		local token = generation
		go(UiFx.PRESS_SCALE, PRESS_INFO)
		task.delay(0.07, function() if alive and token == generation then rest() end end)
	end)
	for _, prop in { "Active", "Interactable", "Visible" } do
		bind(b:GetPropertyChangedSignal(prop), function() if not permitted() then reset() end end)
	end
	bind(b:GetAttributeChangedSignal("NoFx"), function() if not permitted() then reset() end end)
	local ancestor: Instance? = b.Parent
	while ancestor and inRoot(root, ancestor) do
		local a = ancestor
		if a:IsA("GuiObject") then bind(a:GetPropertyChangedSignal("Visible"), function() if not a.Visible then reset() end end)
		elseif a:IsA("LayerCollector") then bind(a:GetPropertyChangedSignal("Enabled"), function() if not a.Enabled then reset() end end) end
		if a == root then break end
		ancestor = a.Parent
	end
	local function destroy()
		if not alive then return end
		-- Relinquish ownership before any visual restoration can invoke deferred signals.
		alive = false
		attachments[b] = nil
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		local resetOk, resetProblem = pcall(reset)
		if ownsFx and fx then fx:Destroy() end
		if not resetOk then warn("RBLX_UI button cleanup: " .. tostring(resetProblem)) end
	end
	attachments[b] = { root = root, destroy = destroy }
	bind(b.Destroying, destroy)
	return destroy
end

function UiFx.start(root: Instance): any
	assert(typeof(root) == "Instance", "UiFx.start requires an explicit UI root")
	if roots[root] then return roots[root] end
	local controller = {}
	local alive = true
	local conns: { RBXScriptConnection } = {}
	local function bindButton(node: Instance)
		if alive and inRoot(root, node) and node:IsA("GuiButton") then attach(root, node) end
	end
	function controller:Destroy()
		if not alive then return end
		alive = false
		-- The root no longer owns the shared sound cache even if a damaged widget's
		-- cleanup fails. Dispose all remaining widgets before reporting a problem.
		roots[root] = nil
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		local pending = {}
		for _, record in attachments do if record.root == root then table.insert(pending, record.destroy) end end
		for _, destroy in pending do
			local ok, problem = pcall(destroy)
			if not ok then warn("RBLX_UI effects cleanup: " .. tostring(problem)) end
		end
		if not next(roots) then UiFx.destroyAudio() end
	end
	roots[root] = controller
	bindButton(root)
	for _, node in root:GetDescendants() do bindButton(node) end
	table.insert(conns, root.DescendantAdded:Connect(function(node) task.defer(bindButton, node) end))
	table.insert(conns, root.DescendantRemoving:Connect(function(node)
		local record = attachments[node]
		if record and record.root == root then record.destroy() end
	end))
	table.insert(conns, root.Destroying:Connect(function() controller:Destroy() end))
	for kind in config do soundFor(kind) end
	return controller
end

return UiFx
