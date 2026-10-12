--!strict
-- A reusable Midnight window. Supply your own children in Content; this module owns presentation only.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))
local UiFx = require(script.Parent:WaitForChild("UiFx"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local WindowMotion = require(script.Parent:WaitForChild("WindowMotion"))
local PanelFit = require(script.Parent:WaitForChild("PanelFit"))

local Window = {}
Window.MODAL_Z = 40
local scopes: { [ScreenGui]: any } = {}

local function scopeFor(gui: ScreenGui): any
	if not scopes[gui] then
		scopes[gui] = { active = nil, count = 0, blur = WindowMotion.newBlur("RBLX_UI_Blur_" .. HttpService:GenerateGUID(false)) }
	end
	return scopes[gui]
end

local function canSelect(object: GuiObject?): boolean
	if not object or not object.Parent or not object.Selectable then return false end
	if object:IsA("GuiButton") and (not object.Active or not object.Interactable) then return false end
	local cursor: Instance? = object
	while cursor do
		if cursor:IsA("GuiObject") and not cursor.Visible then return false end
		if cursor:IsA("ScreenGui") then return cursor.Enabled end
		cursor = cursor.Parent
	end
	return false
end

local function text(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = 1
	props.Font = UiStyle.TitleFont
	props.TextColor3 = props.TextColor3 or "text"
	props.TextStrokeTransparency = 1
	props.TextScaled = true
	props.RichText = false
	local label = UiStyle.new("TextLabel", props)
	UiStyle.new("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 30, Parent = label })
	UiStyle.textOutline(label, 3)
	return label
end

export type Options = {
	Title: string?, Icon: string?, Size: Vector2?, OnClose: (() -> ())?, Blur: boolean?,
	CloseOnBackdrop: boolean?,
}

function Window.new(gui: ScreenGui, options: Options?): any
	assert(gui and gui:IsA("ScreenGui"), "Window.new expects the package ScreenGui")
	local o = options or {}
	local size = o.Size or Vector2.new(640, 460)
	assert(size.X == size.X and size.Y == size.Y and size.X >= 240 and size.Y >= 140 and size.X < math.huge and size.Y < math.huge,
		"Window Size must be a finite Vector2 of at least 240 x 140")
	local scope = scopeFor(gui)
	scope.count += 1
	local new = UiStyle.new
	local self: any = {}
	local dead, opened, closing, epoch = false, false, false, 0
	local rootDestroying = false
	local previousSelection: GuiObject? = nil
	local connections: { RBXScriptConnection } = {}
	local unsubscribes: { () -> () } = {}
	local actionName = "RBLX_UI_Close_" .. HttpService:GenerateGUID(false)
	local bound = false
	local backdrop = new("TextButton", {
		Name = "WindowBackdrop", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), Visible = false, Selectable = false, Active = true,
		ZIndex = Window.MODAL_Z, Parent = gui,
	}) :: TextButton
	backdrop:SetAttribute("NoFx", true)
	local wrapper = new("Frame", {
		Name = "WindowLayer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y), BackgroundTransparency = 1, Visible = false,
		ZIndex = Window.MODAL_Z + 1, Parent = gui,
	}) :: Frame
	local fitScale = new("UIScale", { Name = "Fit", Parent = wrapper }) :: UIScale
	local root = new("Frame", {
		Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 2, Parent = wrapper,
	}) :: Frame
	root:SetAttribute("RBLX_UINoLift", true)
	UiStyle.corner(root, 18)
	UiStyle.rim(root, 4)
	UiStyle.gradient(root, "panelTop", "panelBottom")
	UiStyle.lip(root, 18, 5, "panelLip")
	new("UIScale", { Name = "Motion", Parent = root })
	local base = new("Frame", {
		Name = "HeaderBase", Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = "btn_header_bottom", BorderSizePixel = 0, Parent = root,
	})
	new("Frame", {
		Name = "Lip", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = "btn_header_lip", BorderSizePixel = 0, Parent = base,
	})
	local header = new("Frame", {
		Name = "Header", Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = root,
	}) :: Frame
	UiStyle.corner(header, 18)
	UiStyle.gradient(header, "btn_header_top", "btn_header_bottom")
	UiStyle.lip(header, 18, 5, "btn_header_lip")
	UiStyle.gloss(header, 12, 0)
	new("Frame", {
		Name = "HeaderEdge", Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = UiStyle.Rim, BorderSizePixel = 0, Parent = root,
	})
	local chip = new("Frame", {
		Name = "IconChip", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, -2), Size = UDim2.fromOffset(38, 38),
		BackgroundColor3 = UiStyle.Rim, BackgroundTransparency = 0.55, BorderSizePixel = 0, Visible = o.Icon ~= nil, Parent = header,
	})
	UiStyle.corner(chip, 11)
	new("ImageLabel", {
		Name = "Image", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.86), ScaleType = Enum.ScaleType.Fit, Image = o.Icon or "", Parent = chip,
	})
	local title = text({ Name = "Title", Text = o.Title or "Window", Position = UDim2.fromOffset(if o.Icon then 58 else 18, 7),
		Size = UDim2.new(1, if o.Icon then -130 else -90, 0, 38), TextXAlignment = Enum.TextXAlignment.Left, Parent = header })
	local stats = new("Frame", {
		Name = "Stats", Position = UDim2.new(0.46, 0, 0, 7), Size = UDim2.new(0.54, -64, 0, 38),
		BackgroundTransparency = 1, Visible = false, Parent = header,
	}) :: Frame
	local closeButton = UiStyle.button("X", "red", function() self:Close() end, {
		Name = "Close", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0),
		Size = UDim2.fromOffset(42, 40), Parent = header,
	})
	-- Stable sibling content: the shell's Motion UIScale never invalidates this scrolling subtree.
	local layer = new("Frame", {
		Name = "ContentLayer", Size = UDim2.fromOffset(size.X, size.Y), BackgroundTransparency = 1,
		ZIndex = 3, Visible = false, Parent = wrapper,
	}) :: Frame
	local content = new("ScrollingFrame", {
		Name = "Content", Position = UDim2.fromOffset(12, 64), Size = UDim2.new(1, -24, 1, -78),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = "scrollBar",
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y,
		Active = true, Selectable = false, Parent = layer,
	}) :: ScrollingFrame
	local shadow = UiStyle.dropShadow(root, 18, 6)
	self.Root, self.Content, self.Header, self.CloseButton = root, content, header, closeButton
	local function owns(object: GuiObject?): boolean
		return object ~= nil and (object:IsDescendantOf(root) or object:IsDescendantOf(layer))
	end
	local function focus()
		if dead or not opened or scope.active ~= self or not UiStyle.usingGamepad() then return end
		for _, child in content:GetDescendants() do
			if child:IsA("GuiButton") and child.Interactable and canSelect(child) then GuiService.SelectedObject = child; return end
		end
		GuiService.SelectedObject = closeButton
	end
	local motion = WindowMotion.new(root, { layer }, { top = 58, bottom = 5 }, focus, shadow)
	local function unbind()
		if bound then ContextActionService:UnbindAction(actionName); bound = false end
	end
	local function fit()
		if dead then return end
		local viewport = gui.AbsoluteSize
		if viewport.X <= 0 or viewport.Y <= 0 then return end
		local k = UiStyle.hudScale(viewport)
		local scale, cx, cy = PanelFit.place({ screenW = viewport.X, screenH = viewport.Y,
			designW = size.X, designH = size.Y, guiScale = 1, want = k })
		fitScale.Scale = scale
		wrapper.Position = UDim2.fromOffset(cx, cy)
		UiStyle.syncShadow(root)
	end
	local function finishClose(token: number, notify: boolean)
		if dead or token ~= epoch then return end
		closing = false
		root.Visible, layer.Visible, wrapper.Visible, backdrop.Visible = false, false, false, false
		closeButton.Modal = false
		UiStyle.syncShadow(root)
		if scope.active == self then
			scope.active = nil
			if owns(GuiService.SelectedObject) then GuiService.SelectedObject = nil end
			if GuiService.SelectedObject == nil and canSelect(previousSelection) then GuiService.SelectedObject = previousSelection end
		end
		if notify and o.OnClose then task.defer(o.OnClose) end
	end
	function self:IsOpen(): boolean return not dead and opened end
	function self:Open()
		if dead or opened or not gui.Enabled or not gui.Parent then return end
		local previous = scope.active
		-- Retain the original outside focus when reversing a close in progress.
		if previous ~= self then
			previousSelection = if previous then previous._previousSelection() else GuiService.SelectedObject
		end
		scope.active = self
		if previous and previous ~= self then previous:Close(true) end
		epoch += 1
		opened, closing = true, false
		fit()
		root.Visible, layer.Visible, wrapper.Visible, backdrop.Visible = true, true, true, true
		closeButton.Modal = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
		scope.blur:Set(self, o.Blur ~= false, WindowMotion.OPEN_TIME)
		if owns(GuiService.SelectedObject) then GuiService.SelectedObject = nil end
		if not bound then
			bound = true
			ContextActionService:BindActionAtPriority(actionName, function(_, state)
				if dead or not opened or scope.active ~= self or not gui.Enabled then return Enum.ContextActionResult.Pass end
				if state == Enum.UserInputState.Begin then self:Close() end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.Escape, Enum.KeyCode.ButtonB)
		end
		UiFx.play("open")
		motion.open()
	end
	function self:Close(instant: boolean?)
		if dead or (not opened and not closing) then return end
		if closing and not instant then return end
		local shouldNotify = opened or closing
		local sound = opened
		epoch += 1
		local token = epoch
		opened, closing = false, true
		unbind()
		if owns(GuiService.SelectedObject) then GuiService.SelectedObject = nil end
		scope.blur:Set(self, false, if instant then WindowMotion.BLUR_QUICK else WindowMotion.CLOSE_TIME)
		if sound then UiFx.play("close") end
		if instant then motion.stop(); finishClose(token, shouldNotify) else
			motion.close(function() finishClose(token, shouldNotify) end)
		end
	end
	function self:Toggle() if self:IsOpen() then self:Close() else self:Open() end end
	function self:SetTitle(value: string) if not dead then title.Text = tostring(value) end end
	function self:SetHeaderStats(values: { any })
		if dead then return end
		for _, child in stats:GetChildren() do child:Destroy() end
		stats.Visible = #values > 0
		title.Size = UDim2.new(if #values > 0 then 0.46 else 1,
			if #values > 0 then (if o.Icon then -68 else -28) else (if o.Icon then -130 else -90), 0, 38)
		for i, value in values do
			local item = if type(value) == "table" then value else { Text = tostring(value) }
			local holder = new("Frame", {
				Name = "Stat", BackgroundTransparency = 1, Position = UDim2.fromScale((i - 1) / #values, 0),
				Size = UDim2.new(1 / #values, -6, 1, 0), Parent = stats,
			})
			if item.Icon then new("ImageLabel", {
				Name = "Icon", Image = item.Icon, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
				AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(24, 24), Parent = holder,
			}) end
			text({ Name = "Text", Text = tostring(item.Text or ""), TextColor3 = item.Color or "text",
				Position = UDim2.fromOffset(if item.Icon then 28 else 0, 0), Size = UDim2.new(1, if item.Icon then -28 else 0, 1, 0), Parent = holder })
		end
	end
	function self._previousSelection(): GuiObject? return previousSelection end
	function self:Destroy()
		if dead then return end
		dead = true
		epoch += 1
		opened, closing = false, false
		unbind()
		if owns(GuiService.SelectedObject) then GuiService.SelectedObject = nil end
		if scope.active == self then
			scope.active = nil
			if GuiService.SelectedObject == nil and canSelect(previousSelection) then GuiService.SelectedObject = previousSelection end
		end
		scope.blur:Set(self, false, 0)
		for _, connection in connections do connection:Disconnect() end
		for _, unsubscribe in unsubscribes do unsubscribe() end
		table.clear(connections)
		table.clear(unsubscribes)
		motion.destroy()
		if shadow then shadow:Destroy() end
		-- Root.Destroying runs while Roblox is removing the shell. Destroying its parent
		-- from that callback would recursively remove the same locked child. Hide the
		-- sibling content now, then dispose its parent after that destruction completes.
		wrapper.Visible = false
		if rootDestroying then
			task.defer(function() wrapper:Destroy() end)
		else
			wrapper:Destroy()
		end
		backdrop:Destroy()
		scope.count -= 1
		if scope.count == 0 then scope.blur:Destroy(); scopes[gui] = nil end
	end
	table.insert(connections, backdrop.Activated:Connect(function() if o.CloseOnBackdrop == true then self:Close() end end))
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(connections, gui:GetPropertyChangedSignal("Enabled"):Connect(function() if not gui.Enabled then self:Close(true) end end))
	table.insert(connections, gui.AncestryChanged:Connect(function() if not gui.Parent then self:Close(true) end end))
	table.insert(connections, gui.Destroying:Connect(function() self:Destroy() end))
	table.insert(connections, root.Destroying:Connect(function() rootDestroying = true; self:Destroy() end))
	table.insert(connections, UserInputService.LastInputTypeChanged:Connect(function(kind)
		if dead or not opened then return end
		if string.sub(kind.Name, 1, 7) == "Gamepad" then focus()
		elseif kind == Enum.UserInputType.Touch or string.sub(kind.Name, 1, 5) == "Mouse" then
			if owns(GuiService.SelectedObject) then GuiService.SelectedObject = nil end
		end
	end))
	table.insert(unsubscribes, UiStyle.onUserScale(fit))
	table.insert(unsubscribes, Theme.onChanged(function() if not dead then motion.refreshCover() end end))
	fit()
	return self
end

return Window
