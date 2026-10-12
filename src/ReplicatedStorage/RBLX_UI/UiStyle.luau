--!strict
-- Midnight construction helpers: FredokaOne, ink outlines, two-tone surfaces, gloss and four-pixel button lips.
-- Create controls in your own root, then call UiStyle.start(root) for scoped gamepad-selection handling.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent:WaitForChild("Theme"))

local UiStyle = {}

function UiStyle.usingGamepad(): boolean
	return string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
end
local POINTER_INPUT = {
	[Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.MouseButton2] = true, [Enum.UserInputType.MouseButton3] = true,
	[Enum.UserInputType.MouseMovement] = true, [Enum.UserInputType.MouseWheel] = true, [Enum.UserInputType.Touch] = true,
}
local roots: { [Instance]: any } = {}
local pointerConnection: RBXScriptConnection? = nil
-- Idempotent per root. Returned controller releases its scoped input watcher with :Destroy().
function UiStyle.start(root: Instance): any
	assert(typeof(root) == "Instance", "UiStyle.start requires a UI root")
	if roots[root] then return roots[root] end
	local controller = {}
	local destroyed = false
	local destroying: RBXScriptConnection? = nil
	function controller:Destroy()
		if destroyed then return end
		destroyed = true
		if destroying then destroying:Disconnect() end
		roots[root] = nil
		local selected = GuiService.SelectedObject
		if selected and (selected == root or selected:IsDescendantOf(root)) then GuiService.SelectedObject = nil end
		if not next(roots) and pointerConnection then pointerConnection:Disconnect(); pointerConnection = nil end
	end
	roots[root] = controller
	destroying = root.Destroying:Connect(function() controller:Destroy() end)
	if not pointerConnection then
		pointerConnection = UserInputService.LastInputTypeChanged:Connect(function(t)
			if not POINTER_INPUT[t] then return end
			local selected = GuiService.SelectedObject
			if not selected then return end
			for ownRoot in roots do
				if selected == ownRoot or selected:IsDescendantOf(ownRoot) then GuiService.SelectedObject = nil; return end
			end
		end)
	end
	return controller
end

-- Shared callback/effect gate, including hidden ancestors and disabled ScreenGuis.
function UiStyle.isEnabled(b: GuiButton): boolean
	if not b.Parent or not b.Active or not b.Interactable then return false end
	local node: Instance? = b
	while node do
		if node:IsA("GuiObject") and not node.Visible then return false end
		if node:IsA("LayerCollector") and not node.Enabled then return false end
		node = node.Parent
	end
	return true
end

function UiStyle.setEnabled(b: GuiButton, enabled: boolean)
	b.Active = enabled
	b.Interactable = enabled
	b.Selectable = enabled
end

UiStyle.TitleFont = Enum.Font.FredokaOne
UiStyle.Body = Font.fromEnum(Enum.Font.FredokaOne)
UiStyle.BodyStrong = Font.fromEnum(Enum.Font.FredokaOne)
UiStyle.BodyFont = Enum.Font.GothamBold
UiStyle.Rim = Color3.fromRGB(12, 19, 36)
UiStyle.Navy = Color3.fromRGB(40, 56, 86)
UiStyle.NavyDeep = Color3.fromRGB(25, 35, 56)
UiStyle.Card = Color3.fromRGB(50, 70, 106)
UiStyle.Gold = Color3.fromRGB(255, 196, 44)
UiStyle.USER_SCALE_MIN, UiStyle.USER_SCALE_MAX = 0.75, 1.25
UiStyle.USER_SCALE_BASE = 0.75
UiStyle.userScale = 1
local scaleListeners: { [() -> ()]: boolean } = {}
-- Returns an idempotent unsubscribe function.
function UiStyle.onUserScale(cb: () -> ()): () -> ()
	local active = true
	local function invoke() if active then cb() end end
	scaleListeners[invoke] = true
	return function() active = false; scaleListeners[invoke] = nil end
end
function UiStyle.setUserScale(v: number)
	if v ~= v or math.abs(v) == math.huge then return end
	v = math.clamp(v, UiStyle.USER_SCALE_MIN, UiStyle.USER_SCALE_MAX)
	if v == UiStyle.userScale then return end
	UiStyle.userScale = v
	for cb in scaleListeners do cb() end
end

UiStyle.PHONE_SHORT_SIDE = 600
UiStyle.PHONE_MIN_SCALE = 0.62
UiStyle.PHONE_WINDOW_GROW = 1.6
UiStyle.PHONE_SMALL_BUTTON_H = 64
function UiStyle.isPhoneScreen(viewport: Vector2): boolean
	return viewport.X > 0 and viewport.Y > 0 and math.min(viewport.X, viewport.Y) < UiStyle.PHONE_SHORT_SIDE
end
function UiStyle.phone(): boolean
	local camera = workspace.CurrentCamera
	return camera ~= nil and UiStyle.isPhoneScreen(camera.ViewportSize)
end

-- Original 1100 x 640 fitting rules, with larger readable controls on small screens.
function UiStyle.hudScale(viewport: Vector2): number
	local fit = math.min(viewport.X / 1100, viewport.Y / 640)
	if UiStyle.isPhoneScreen(viewport) then
		return math.clamp(fit, UiStyle.PHONE_MIN_SCALE, 1.4) * UiStyle.userScale
	end
	return math.clamp(fit, 0.6, 1.4) * UiStyle.USER_SCALE_BASE * UiStyle.userScale
end

function UiStyle.inputKind(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then return "touch" end
	if string.find(tostring(last), "Gamepad") then return "gamepad" end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then return "touch" end
	return "keyboard"
end
UiStyle.ScrollBar = Color3.fromRGB(118, 150, 208)
UiStyle.Accent = Color3.fromRGB(86, 156, 255)
UiStyle.Text = Color3.fromRGB(240, 244, 252)
UiStyle.SubText = Color3.fromRGB(186, 202, 230)

UiStyle.Colors = {} :: { [string]: { Color3 } }
for _, name in { "blue", "purple", "gold", "red", "sky", "header", "equip", "grey", "tab", "tabOff" } do
	UiStyle.Colors[name] = { Theme.dark("btn_" .. name .. "_top"), Theme.dark("btn_" .. name .. "_bottom"), Theme.dark("btn_" .. name .. "_text") }
end

local AUTO_EDGE: { [string]: { any } } = {
	row = { UiStyle.Rim, 2 }, revealRow = { UiStyle.Rim, 1.5 }, popup = { UiStyle.Rim, 3 }, deep = { UiStyle.Rim, 2 },
	inner = { "stroke", 2 }, pill = { "stroke", 1.5 },
}
local function autoEdge(inst: Instance, edge: { any })
	if not inst.Parent then return end
	for _, c in inst:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then return end
	end
	local s = Instance.new("UIStroke")
	s.Name = "Edge"
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = edge[2]
	if type(edge[1]) == "string" then Theme.paint(s, "Color", edge[1]) else s.Color = edge[1] end
	s.Parent = inst
end

local COLOR_PROPS = { BackgroundColor3 = true, TextColor3 = true, Color = true, ScrollBarImageColor3 = true, PlaceholderColor3 = true,
	ImageColor3 = true, BorderColor3 = true }
-- Constructor accepting theme roles for colour properties and ThSmall for text contrast.
function UiStyle.new(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	local roles: { [string]: string }? = nil
	if props.ThSmall ~= nil then inst:SetAttribute("ThSmall", props.ThSmall == true) end
	for k, v in props do
		if k == "ThSmall" then continue end
		if k ~= "Parent" then
			if type(v) == "string" and COLOR_PROPS[k] then
				local r = roles or {}
				roles = r
				r[k] = v
			else
				(inst :: any)[k] = v
			end
		end
	end
	for _, c in children or {} do c.Parent = inst end
	if props.Parent then inst.Parent = props.Parent end
	if roles then
		for k, v in roles do Theme.paint(inst, k, v) end
		local edge = AUTO_EDGE[roles.BackgroundColor3 or ""]
		if edge and inst:IsA("GuiObject") then task.defer(autoEdge, inst, edge) end
	end
	return inst
end
local new = UiStyle.new

function UiStyle.corner(parent: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r), Parent = parent })
end

UiStyle.OpticalTop = { [Enum.Font.LuckiestGuy] = 0.17, [Enum.Font.FredokaOne] = 0 }
function UiStyle.opticalCenter(label: TextLabel)
	local old = label:FindFirstChild("OpticalCenter")
	if old then old:Destroy() end
	local top = UiStyle.OpticalTop[label.Font]
	if top then new("UIPadding", { Name = "OpticalCenter", PaddingTop = UDim.new(top, 0), Parent = label }) end
end

function UiStyle.rim(parent: Instance, thickness: number?)
	new("UIStroke", { Color = UiStyle.Rim, Thickness = thickness or 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent })
end

UiStyle.TEXT_OUTLINE = 2
-- Idempotent two-pixel ink outline. Disable Roblox built-in TextStroke to avoid double outlines.
function UiStyle.textOutline(label: Instance, thickness: number?)
	local stroke: UIStroke? = nil
	for _, c in label:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then stroke = c; break end
	end
	local s = stroke or new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = label })
	s.Color = UiStyle.Rim
	s.Thickness = thickness or UiStyle.TEXT_OUTLINE
	s.LineJoinMode = Enum.LineJoinMode.Round
	s:SetAttribute("TextStyle", true)
	if label:GetAttribute("ThRing") == false then s.Enabled = false end
	if label:IsA("TextLabel") or label:IsA("TextButton") or label:IsA("TextBox") then (label :: any).TextStrokeTransparency = 1 end
end

function UiStyle.gradient(parent: Instance, top: Color3 | string, bottom: Color3 | string)
	if type(top) == "string" and type(bottom) == "string" then
		new("UIGradient", { Rotation = 90, Color = top .. "|" .. bottom, Parent = parent })
	else
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(top :: Color3, bottom :: Color3), Parent = parent })
	end
end

UiStyle.PanelTop = Color3.fromRGB(40, 56, 86)
UiStyle.PanelBottom = Color3.fromRGB(25, 35, 56)
function UiStyle.panelFill(frame: GuiObject)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	UiStyle.gradient(frame, "panelTop", "panelBottom")
end

function UiStyle.cardFill(frame: GuiObject)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	UiStyle.gradient(frame, "row", "panelTop")
end

UiStyle.HEADER_EDGE = 3
-- Rounded top, square bottom, azure face and lower ink edge matching the original headers.
function UiStyle.headerBar(parent: Instance, height: number, radius: number, top: Color3?, bottom: Color3?): Frame
	local custom = top ~= nil and bottom ~= nil
	local base = new("Frame", { Name = "HeaderBase", Position = UDim2.fromOffset(0, height - radius), Size = UDim2.new(1, 0, 0, radius),
		BackgroundColor3 = if custom then bottom else "btn_header_bottom", BorderSizePixel = 0, Parent = parent })
	if not custom then
		new("Frame", { Name = "Lip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = "btn_header_lip",
			BorderSizePixel = 0, Parent = base })
	end
	local h = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent })
	UiStyle.corner(h, radius)
	if custom then UiStyle.gradient(h, top :: Color3, bottom :: Color3) else UiStyle.gradient(h, "btn_header_top", "btn_header_bottom") end
	if not custom then UiStyle.lip(h, radius, 4, "btn_header_lip") end
	UiStyle.gloss(h, math.max(4, radius - 6), 2)
	new("Frame", { Name = "HeaderEdge", Position = UDim2.fromOffset(0, height), Size = UDim2.new(1, 0, 0, UiStyle.HEADER_EDGE), BackgroundColor3 = UiStyle.Rim,
		BorderSizePixel = 0, Parent = parent })
	return h
end

-- Bottom depth band; role can be a theme role or fixed Color3. Replaces an existing Lip3D.
function UiStyle.lip(frame: Instance, radius: number, depth: number, role: string | Color3): Frame
	local old = frame:FindFirstChild("Lip3D")
	if old then old:Destroy() end
	local h = radius + depth
	local cut = math.clamp(radius / h, 0.01, 0.98)
	local band = new("Frame", { Name = "Lip3D", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = role, BorderSizePixel = 0, ZIndex = 0, Parent = frame })
	UiStyle.corner(band, radius)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(cut, 1),
		NumberSequenceKeypoint.new(math.min(cut + 0.01, 0.99), 0), NumberSequenceKeypoint.new(1, 0) }), Parent = band })
	task.defer(UiStyle.rimOnTop, frame)
	return band
end

-- Elevate the rim above the lip; padded or layout-driven containers retain their own border.
function UiStyle.rimOnTop(frame: Instance)
	if not (frame.Parent and frame:IsA("GuiObject")) or frame:FindFirstChild("RimTop") then return end
	if frame:FindFirstChildOfClass("UIPadding") or frame:FindFirstChildWhichIsA("UIGridStyleLayout") then return end
	local stroke: UIStroke? = nil
	for _, c in frame:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
			stroke = c
			break
		end
	end
	if not stroke then return end
	local top = new("Frame", { Name = "RimTop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9, Parent = frame })
	local corner = frame:FindFirstChildOfClass("UICorner")
	if corner then new("UICorner", { CornerRadius = corner.CornerRadius, Parent = top }) end
	stroke.Parent = top
end

local shadowSync: { [Instance]: () -> () } = setmetatable({} :: any, { __mode = "k" })
local shadows: { [Instance]: Frame } = setmetatable({}, { __mode = "k" }) :: any
-- Sibling shadow follows the frame and its own UIScale; both destruction paths release listeners.
function UiStyle.dropShadow(frame: GuiObject, radius: number, offset: number?): Frame?
	local parent = frame.Parent
	if not (parent and parent:IsA("GuiBase2d")) then return nil end
	local old = shadows[frame]
	if old then old:Destroy() end
	local off = offset or 6
	local rim = 0
	for _, holder in { frame, frame:FindFirstChild("RimTop") } do
		for _, c in (holder :: Instance):GetChildren() do
			if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then rim = math.max(rim, c.Thickness) end
		end
	end
	local grow = math.max(0, rim * 2 - 2)
	local sh = new("Frame", { Name = frame.Name .. "_Shadow", BackgroundColor3 = UiStyle.Rim, BackgroundTransparency = 0.55, BorderSizePixel = 0,
		ZIndex = math.max(0, frame.ZIndex - 1), Parent = parent })
	UiStyle.corner(sh, radius + grow / 2)
	local scale = frame:FindFirstChildOfClass("UIScale")
	local own: UIScale? = if scale then new("UIScale", { Scale = scale.Scale, Parent = sh }) else nil
	local function sync()
		local w, h = frame.Size.X.Offset, frame.Size.Y.Offset
		local a = frame.AnchorPoint
		sh.AnchorPoint = Vector2.new((a.X * w + grow / 2) / math.max(1, w + grow), (a.Y * h + grow / 2 - off) / math.max(1, h + grow))
		sh.Position = frame.Position
		sh.Size = frame.Size + UDim2.fromOffset(grow, grow)
		sh.Visible = frame.Visible
		if own and scale and own.Scale ~= scale.Scale then own.Scale = scale.Scale end
	end
	sync()
	shadowSync[frame] = sync
	shadows[frame] = sh
	local conns: { RBXScriptConnection } = {}
	local function own(c: RBXScriptConnection) table.insert(conns, c) end
	for _, prop in { "Position", "Size", "Visible", "AnchorPoint" } do own(frame:GetPropertyChangedSignal(prop):Connect(sync)) end
	if scale then own(scale:GetPropertyChangedSignal("Scale"):Connect(sync)) end
	own(sh:GetPropertyChangedSignal("Visible"):Connect(function()
		if sh.Visible ~= frame.Visible then sh.Visible = frame.Visible end
	end))
	own(frame.Destroying:Connect(function() sh:Destroy() end))
	own(sh.Destroying:Connect(function()
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		if shadows[frame] == sh then shadowSync[frame] = nil; shadows[frame] = nil end
	end))
	return sh
end
function UiStyle.syncShadow(frame: Instance)
	local sync = shadowSync[frame]
	if sync then sync() end
end

-- Scale capped text with motion without remeasuring or changing its resting size. skip excludes nested looks.
function UiStyle.setCaps(root: Instance, r: number, skip: { Instance }?)
	local function visit(o: Instance)
		for _, c in o:GetChildren() do
			if c:IsA("UITextSizeConstraint") then
				local base = c:GetAttribute("CapBase")
				if type(base) ~= "number" then
					base = c.MaxTextSize
					c:SetAttribute("CapBase", base)
				end
				local want = math.max(1, math.floor((base :: number) * r + 0.5))
				if c.MaxTextSize ~= want then c.MaxTextSize = want end
			elseif not (skip and table.find(skip, c)) then
				visit(c)
			end
		end
	end
	visit(root)
end
-- Follow a motion scale; returned stop function restores caps and releases listeners.
function UiStyle.capsFollow(scale: UIScale, root: Instance, rest: number, skip: { Instance }?): () -> ()
	local function update()
		UiStyle.setCaps(root, if rest > 0 then scale.Scale / rest else 1, skip)
	end
	update()
	local active = true
	local conns: { RBXScriptConnection } = {}
	local function stop()
		if not active then return end
		active = false
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		UiStyle.setCaps(root, 1, skip)
	end
	table.insert(conns, scale:GetPropertyChangedSignal("Scale"):Connect(update))
	table.insert(conns, root.Destroying:Connect(stop))
	if root ~= scale then table.insert(conns, scale.Destroying:Connect(stop)) end
	return stop
end

function UiStyle.lipShade(c: Color3): Color3
	return c:Lerp(Color3.fromRGB(8, 12, 30), 0.42)
end

UiStyle.BADGE_RED = Color3.fromRGB(240, 56, 70)
UiStyle.BADGE_LIP = UiStyle.lipShade(UiStyle.BADGE_RED)
function UiStyle.badge3d(badge: GuiObject, radius: number)
	UiStyle.lip(badge, radius, 3, UiStyle.BADGE_LIP)
	local g = UiStyle.gloss(badge, math.max(4, radius - 4), 2)
	g.Size = UDim2.new(1, -8, 0.36, 0)
	g.Position = UDim2.new(0.5, 0, 0, 2)
end

-- Bottom-edge fade for a scrolling list. Reserve height pixels of bottom padding for full visibility.
function UiStyle.scrollFade(list: ScrollingFrame, height: number, role: string)
	local fade = new("Frame", { Name = list.Name .. "_Fade", AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = role, BorderSizePixel = 0,
		Active = false, ZIndex = list.ZIndex + 3, Parent = list.Parent })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.7, 0.25),
		NumberSequenceKeypoint.new(1, 0) }), Parent = fade })
	local function place()
		local p, sz = list.Position, list.Size
		fade.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale + sz.Y.Scale, p.Y.Offset + sz.Y.Offset)
		fade.Size = UDim2.new(sz.X.Scale, sz.X.Offset - list.ScrollBarThickness - 4, 0, height)
		fade.Visible = list.Visible
	end
	place()
	local conns: { RBXScriptConnection } = {}
	for _, prop in { "Position", "Size", "Visible", "ScrollBarThickness" } do table.insert(conns, list:GetPropertyChangedSignal(prop):Connect(place)) end
	table.insert(conns, list.Destroying:Connect(function() fade:Destroy() end))
	table.insert(conns, fade.Destroying:Connect(function()
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
	end))
	return fade
end

function UiStyle.gloss(parent: Instance, radius: number, zIndex: number?): Frame
	local g = new("Frame", { Name = "Gloss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(1, -10, 0.4, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = zIndex or 2, Parent = parent })
	UiStyle.corner(g, radius)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.1, 0.85), Parent = g })
	return g
end

-- Original 0.26-second Back/Out notification scale animation.
function UiStyle.popIn(root: GuiObject, from: number)
	local scale = new("UIScale", { Name = "PopIn", Scale = from, Parent = root })
	local stop = UiStyle.capsFollow(scale, root, 1)
	local t = TweenService:Create(scale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
	local done: RBXScriptConnection? = nil
	local destroying: RBXScriptConnection? = nil
	local function finish()
		if done then done:Disconnect() end
		if destroying then destroying:Disconnect() end
		stop()
		t:Destroy()
	end
	done = t.Completed:Connect(finish)
	destroying = root.Destroying:Connect(finish)
	t:Play()
end
-- Fade and destroy after seconds; returned cancellation function stops owned tweens and timer.
function UiStyle.fadeOut(root: GuiObject, seconds: number): () -> ()
	seconds = math.max(0, seconds)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tweens: { Tween } = {}
	local active = true
	local destroying: RBXScriptConnection? = nil
	local delayed: thread? = nil
	local function stop()
		if not active then return end
		active = false
		if destroying then destroying:Disconnect(); destroying = nil end
		if delayed then task.cancel(delayed); delayed = nil end
		for _, tween in tweens do tween:Cancel(); tween:Destroy() end
		table.clear(tweens)
	end
	local function fade(d: Instance)
		local props: any = nil
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then props = { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 }
		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then props = { ImageTransparency = 1, BackgroundTransparency = 1 }
		elseif d:IsA("Frame") or d:IsA("ScrollingFrame") then props = { BackgroundTransparency = 1 }
		elseif d:IsA("UIStroke") then props = { Transparency = 1 } end
		if props then
			local tween = TweenService:Create(d, info, props)
			table.insert(tweens, tween)
			tween:Play()
		end
	end
	fade(root)
	for _, d in root:GetDescendants() do fade(d) end
	destroying = root.Destroying:Connect(stop)
	delayed = task.delay(seconds, function()
		delayed = nil
		if not active then return end
		stop()
		root:Destroy()
	end)
	return stop
end

-- Buttons keep their appearance inside a centered Visual layer to avoid moving layout neighbours.
function UiStyle.content(b: Instance): Instance
	return b:FindFirstChild("Visual") or b
end
function UiStyle.part(b: Instance, name: string): Instance?
	local c = b:FindFirstChild("Visual")
	return (c and c:FindFirstChild(name)) or b:FindFirstChild(name)
end
function UiStyle.rimOf(b: Instance): UIStroke?
	local root = UiStyle.content(b)
	for _, holder in { root, root:FindFirstChild("RimTop") } do
		for _, c in (holder :: Instance):GetChildren() do
			if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then return c end
		end
	end
	return nil
end
function UiStyle.visual(b: Instance, r: number?): Frame
	local v = b:FindFirstChild("Visual")
	if v and v:IsA("Frame") then return v end
	local made = new("Frame", { Name = "Visual", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1, BorderSizePixel = 0, Parent = b })
	if r then UiStyle.corner(made, r) end
	new("UIScale", { Name = "Fx", Parent = made })
	return made
end

local function paintButton(b: Instance, color: string)
	if not UiStyle.Colors[color] then color = "blue" end
	b:SetAttribute("BtnColor", color)
	local fixed = b:GetAttribute("FixedTheme") == true
	local fill = UiStyle.part(b, "Fill")
	local g = fill and fill:FindFirstChildOfClass("UIGradient")
	local l = UiStyle.part(b, "Label")
	local lip = UiStyle.part(b, "Lip")
	local spec = "btn_" .. color .. "_top|btn_" .. color .. "_bottom"
	local paint = if fixed then Theme.paintFixed else Theme.paint
	if g then paint(g, "Color", spec) end
	if lip then paint(lip, "BackgroundColor3", "btn_" .. color .. "_lip") end
	if l and l:IsA("TextLabel") then paint(l, "TextColor3", "btn_" .. color .. "_text") end
end

UiStyle.LIP = 4
local LIP = UiStyle.LIP
local function sink(b: Instance, down: boolean)
	if (b:GetAttribute("Sunk") == true) == down then return end
	b:SetAttribute("Sunk", down)
	local dy = if down then LIP - 1 else -(LIP - 1)
	local root = UiStyle.content(b)
	for _, name in { "Fill", "Gloss", "Label", "Icon", "Chip" } do
		local c = root:FindFirstChild(name)
		if c and c:IsA("GuiObject") then c.Position += UDim2.fromOffset(0, dy) end
	end
end
UiStyle.sink = sink
-- Chunky button with original lip, gloss and face press. UiFx adds scale motion and audio when attached.
function UiStyle.button(text: string, color: string, onClick: () -> (), props: { [string]: any }?): TextButton
	local b = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromOffset(150, 48) })
	UiStyle.corner(b, 12)
	local v = UiStyle.visual(b, 12)
	UiStyle.rim(v, 3)
	local lip = new("Frame", { Name = "Lip", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 1, Parent = v })
	UiStyle.corner(lip, 12)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.new(1, 0, 1, -LIP), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1, Parent = v })
	UiStyle.corner(fill, 12)
	new("UIGradient", { Rotation = 90, Parent = fill })
	local gloss = new("Frame", { Name = "Gloss", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 3), Size = UDim2.new(1, -10, 0.36, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 2, Parent = v })
	UiStyle.corner(gloss, 8)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.05, 0.9), Parent = gloss })
	local label = new("TextLabel", { Name = "Label", Text = text, Font = UiStyle.TitleFont, TextScaled = true,
		BackgroundTransparency = 1, Size = UDim2.new(1, -16, 1, -8 - LIP), Position = UDim2.fromOffset(8, 4), ZIndex = 3, Parent = v })
	UiStyle.textOutline(label)
	UiStyle.opticalCenter(label)
	if props and props.FixedTheme then b:SetAttribute("FixedTheme", true) end
	paintButton(b, color)
	for k, v2 in props or {} do if k ~= "FixedTheme" then (b :: any)[k] = v2 end end
	local alive = true
	local pulse = 0
	local held: InputObject? = nil
	local heldConnection: RBXScriptConnection? = nil
	local ancestorConns: { RBXScriptConnection } = {}
	local hovered, focused = false, false
	local conns: { RBXScriptConnection } = {}
	local function bind(signal: RBXScriptSignal, callback: any)
		table.insert(conns, signal:Connect(callback))
	end
	local function release()
		if heldConnection then heldConnection:Disconnect(); heldConnection = nil end
		held = nil
		if not alive then return end
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
		sink(b, false)
	end
	local function press()
		if not alive or not UiStyle.isEnabled(b) then return end
		fill.BackgroundColor3 = Color3.fromRGB(222, 226, 236)
		sink(b, true)
	end
	local function shine()
		gloss.BackgroundTransparency = if UiStyle.isEnabled(b) and (hovered or focused) then 0.66 else 0.8
	end
	local function stateChanged()
		if not UiStyle.isEnabled(b) then held = nil; hovered = false; focused = false; pulse += 1; release() end
		shine()
	end
	bind(b.InputBegan, function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA then
			if not UiStyle.isEnabled(b) then return end
			release()
			held = input
			heldConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then release() end
			end)
			press()
		end
	end)
	bind(b.InputEnded, function(input: InputObject)
		if input == held then held = nil; release() end
	end)
	bind(b.Activated, function()
		if not alive or not UiStyle.isEnabled(b) then return end
		pulse += 1
		local token = pulse
		press()
		task.delay(0.07, function() if alive and pulse == token then release() end end)
		onClick()
	end)
	bind(b.MouseEnter, function() hovered = true; shine() end)
	bind(b.MouseLeave, function() hovered = false; held = nil; release(); shine() end)
	bind(b.SelectionGained, function() focused = true; shine() end)
	bind(b.SelectionLost, function() focused = false; held = nil; release(); shine() end)
	for _, prop in { "Visible", "Active", "Interactable" } do bind(b:GetPropertyChangedSignal(prop), stateChanged) end
	local function watchAncestors()
		for _, c in ancestorConns do c:Disconnect() end
		table.clear(ancestorConns)
		local ancestor: Instance? = b.Parent
		while ancestor do
			if ancestor:IsA("GuiObject") then
				table.insert(ancestorConns, ancestor:GetPropertyChangedSignal("Visible"):Connect(stateChanged))
			elseif ancestor:IsA("LayerCollector") then
				table.insert(ancestorConns, ancestor:GetPropertyChangedSignal("Enabled"):Connect(stateChanged))
			end
			ancestor = ancestor.Parent
		end
		stateChanged()
	end
	bind(b.AncestryChanged, watchAncestors)
	watchAncestors()
	bind(b.Destroying, function()
		release()
		for _, c in ancestorConns do c:Disconnect() end
		table.clear(ancestorConns)
		alive = false
		pulse += 1
		for _, connection in conns do connection:Disconnect() end
		table.clear(conns)
	end)
	return b
end

-- Repaint face, lip and label using a named button palette.
function UiStyle.setColor(b: Instance, color: string)
	paintButton(b, color)
end

function UiStyle.setFont(b: Instance, font: Enum.Font)
	local label = UiStyle.part(b, "Label")
	if label and label:IsA("TextLabel") then
		label.Font = font
		UiStyle.opticalCenter(label)
	end
end

-- Image URI or emoji in a separate slot beside the button label.
function UiStyle.setIcon(b: Instance, icon: string, size: number)
	local label = UiStyle.part(b, "Label")
	if not (label and label:IsA("TextLabel")) then return end
	local root = UiStyle.content(b)
	local old = root:FindFirstChild("Icon")
	if old then old:Destroy() end
	local sunk = if b:GetAttribute("Sunk") == true then LIP - 1 else 0
	local isImage = string.find(icon, "^rbx") ~= nil
	if isImage then
		new("ImageLabel", { Name = "Icon", Image = icon, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0.5, -LIP / 2 + sunk), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = root })
	else
		new("TextLabel", { Name = "Icon", Text = icon, TextScaled = true, Font = Enum.Font.GothamBold, BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 2 - LIP / 2 + sunk), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = root })
	end
	label.Position = UDim2.fromOffset(14 + size, 4 + sunk)
	label.Size = UDim2.new(1, -(22 + size), 1, -8 - LIP)
end

-- Replace the label with a centered image.
function UiStyle.iconOnly(b: Instance, image: string, size: number)
	local label = UiStyle.part(b, "Label")
	if label and label:IsA("GuiObject") then label.Visible = false end
	local root = UiStyle.content(b)
	local old = root:FindFirstChild("Icon")
	if old then old:Destroy() end
	local sunk = if b:GetAttribute("Sunk") == true then LIP - 1 else 0
	new("ImageLabel", { Name = "Icon", Image = image, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -LIP / 2 + sunk), Size = UDim2.fromOffset(size, size), ZIndex = 3, Parent = root })
end

function UiStyle.insetText(b: Instance, px: number)
	local label = UiStyle.part(b, "Label")
	if not (label and label:IsA("TextLabel")) then return end
	local sunk = if b:GetAttribute("Sunk") == true then LIP - 1 else 0
	label.Position = UDim2.fromOffset(8 + px, 4 + px + sunk)
	label.Size = UDim2.new(1, -(16 + 2 * px), 1, -(8 + 2 * px) - LIP)
end

function UiStyle.setText(b: Instance, text: string)
	local label = UiStyle.part(b, "Label")
	if label and label:IsA("TextLabel") then label.Text = text end
end

return UiStyle
