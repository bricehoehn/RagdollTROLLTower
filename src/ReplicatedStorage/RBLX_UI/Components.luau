--!strict
-- Layout-independent controls using the extracted Midnight surfaces and interaction rules.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local UiStyle = require(script.Parent.UiStyle)
local Theme = require(script.Parent.Theme)
local UiFx = require(script.Parent.UiFx)
local Icons = require(script.Parent.Icons)
local Scope = require(script.Parent.Scope)
local Components = {}
local new = UiStyle.new

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function placement(root: GuiObject, options: any)
	for _, key in { "Name", "Position", "Size", "AnchorPoint", "LayoutOrder", "ZIndex", "Visible" } do
		if options[key] ~= nil then (root :: any)[key] = options[key] end
	end
end

function Components.Label(parent: Instance, options: any?): TextLabel
	local o = options or {}
	local label = new("TextLabel", {
		Name = o.Name or "Label", BackgroundTransparency = 1, BorderSizePixel = 0,
		Font = UiStyle.TitleFont, Text = o.Text or "", TextSize = o.TextSize or 22,
		TextScaled = o.TextScaled == true, TextWrapped = o.TextWrapped ~= false,
		TextColor3 = o.Color or "text", TextXAlignment = o.Alignment or Enum.TextXAlignment.Left,
		Size = o.Size or UDim2.new(1, 0, 0, 32), Parent = parent,
	})
	placement(label, o)
	UiStyle.textOutline(label)
	return label
end

function Components.List(parent: Instance, options: any?): Frame
	local o = options or {}
	local frame = new("Frame", { Name = o.Name or "List", BackgroundTransparency = 1,
		Size = o.Size or UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = parent })
	placement(frame, o)
	new("UIListLayout", { Padding = UDim.new(0, o.Spacing or 12), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = o.Direction or Enum.FillDirection.Vertical, Parent = frame })
	return frame
end

function Components.Card(parent: Instance, options: any?): Frame
	local o = options or {}
	local frame = new("Frame", { Name = o.Name or "Card", Size = o.Size or UDim2.new(1, 0, 0, 72),
		BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent })
	placement(frame, o)
	local radius = o.Radius or 14
	UiStyle.corner(frame, radius)
	UiStyle.gradient(frame, "row", "panelTop")
	UiStyle.rim(frame, 2)
	UiStyle.lip(frame, radius, 4, o.Accent or "cardLip")
	UiStyle.rimOnTop(frame)
	return frame
end

function Components.SetEnabled(button: GuiButton, enabled: boolean)
	assert(button:IsA("GuiButton"), "SetEnabled expects a GuiButton")
	if button:GetAttribute("EnabledColor") == nil then
		button:SetAttribute("EnabledColor", button:GetAttribute("BtnColor") or "blue")
	end
	button.Active = enabled
	button.Interactable = enabled
	button.Selectable = enabled
	button:SetAttribute("Disabled", not enabled)
	UiStyle.setColor(button, if enabled then button:GetAttribute("EnabledColor") :: string else "grey")
	if not enabled then
		UiStyle.sink(button, false)
		if GuiService.SelectedObject == button then GuiService.SelectedObject = nil end
	end
end

function Components.Button(parent: Instance, options: any?): TextButton
	local o = options or {}
	local button = UiStyle.button(o.Text or "Button", o.Color or "blue", function()
		if o.OnActivated then o.OnActivated() end
	end, { Name = o.Name or "Button", Size = o.Size or UDim2.fromOffset(160, 48) })
	placement(button, o)
	button.Parent = parent
	if o.Icon then UiStyle.setIcon(button, Icons.ui[o.Icon] or o.Icon, o.IconSize or 28) end
	button:SetAttribute("EnabledColor", o.Color or "blue")
	if o.Disabled then Components.SetEnabled(button, false) end
	return button
end

function Components.Toggle(parent: Instance, options: any?): any
	local o = options or {}
	local value = o.Value == true
	local dead = false
	local button: TextButton
	local object: any = {}
	local function render()
		UiStyle.setText(button, if value then (o.OnText or "On") else (o.OffText or "Off"))
		local color = if value then (o.OnColor or "purple") else (o.OffColor or "purple")
		button:SetAttribute("EnabledColor", color)
		UiStyle.setColor(button, if button.Interactable then color else "grey")
		button:SetAttribute("Value", value)
	end
	button = Components.Button(parent, {
		Text = "", Color = "purple", Name = o.Name or "Toggle", Size = o.Size or UDim2.fromOffset(160, 46),
		OnActivated = function() object:SetValue(not value, true) end,
	})
	placement(button, o)
	object.Root = button
	function object:GetValue(): boolean return value end
	function object:SetValue(nextValue: boolean, notify: boolean?)
		if dead then return end
		local changed = value ~= (nextValue == true)
		value = nextValue == true
		render()
		if changed and notify and o.OnChanged then o.OnChanged(value) end
	end
	function object:SetEnabled(enabled: boolean) if not dead then Components.SetEnabled(button, enabled) end end
	function object:Destroy() if dead then return end; dead = true; button:Destroy() end
	button.Destroying:Connect(function() dead = true end)
	render()
	if o.Disabled then object:SetEnabled(false) end
	return object
end

function Components.Slider(parent: Instance, options: any?): any
	local o = options or {}
	local lo, hi, step = o.Min or 0, o.Max or 1, o.Step or 0.01
	assert(finite(lo) and finite(hi) and hi > lo, "Slider Max must exceed Min")
	assert(finite(step) and step > 0, "Slider Step must be a positive finite number")
	local initialValue = if o.Value == nil then lo else o.Value
	assert(finite(initialValue), "Slider Value must be a finite number")
	assert(o.Format == nil or type(o.Format) == "function", "Slider Format must be a function")
	local root = new("Frame", { Name = o.Name or "Slider", BackgroundTransparency = 1,
		Size = o.Size or UDim2.new(1, 0, 0, 48), Parent = parent })
	placement(root, o)
	local scope = Scope.new(root)
	local bar = new("TextButton", { Name = "Track", Text = "", AutoButtonColor = false,
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.new(1, -112, 0, 16), BackgroundColor3 = "slider", Parent = root })
	bar:SetAttribute("NoFx", true)
	UiStyle.corner(bar, 8)
	UiStyle.rim(bar, 2)
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = bar })
	UiStyle.corner(fill, 8)
	UiStyle.gradient(fill, "btn_blue_top", "btn_blue_bottom")
	local knob = new("Frame", { Name = "Knob", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = bar })
	UiStyle.corner(knob, 15)
	UiStyle.rim(knob, 3)
	UiStyle.gradient(knob, Color3.new(1, 1, 1), Color3.fromRGB(200, 212, 234))
	local number = Components.Label(root, { Name = "Value", Size = UDim2.fromOffset(80, 32),
		Position = UDim2.new(1, -84, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5),
		TextSize = 22, Color = "accentText", Alignment = Enum.TextXAlignment.Right })
	local value = lo
	local dead, enabled = false, o.Disabled ~= true
	local pointer: InputObject? = nil
	local pointerState: RBXScriptConnection? = nil
	local pointerIsMouse = false
	local x0, width = 0, 1
	local object: any = { Root = root, Track = bar }
	local function quantize(v: number): number
		assert(finite(v), "Slider value must be finite")
		if v <= lo then return lo end
		if v >= hi then return hi end
		return math.clamp(lo + math.floor((v - lo) / step + 0.5) * step, lo, hi)
	end
	local function show(v: number)
		value = quantize(v)
		local ratio = (value - lo) / (hi - lo)
		fill.Size = UDim2.fromScale(ratio, 1)
		knob.Position = UDim2.fromScale(ratio, 0.5)
		local display = string.format("%.3g", value)
		if o.Format then
			local ok, formatted = pcall(o.Format, value)
			if ok then display = tostring(formatted) else warn("RBLX_UI Slider Format: " .. tostring(formatted)) end
		end
		number.Text = display
		root:SetAttribute("Value", value)
	end
	local function emit(v: number, final: boolean)
		local previous = value
		show(v)
		if o.OnChanged and (value ~= previous or final) then o.OnChanged(value, final) end
	end
	local function at(x: number): number return lo + math.clamp((x - x0) / width, 0, 1) * (hi - lo) end
	local function cancelDrag()
		pointer = nil
		if pointerState then pointerState:Disconnect(); pointerState = nil end
	end
	local function release()
		if not pointer then return end
		cancelDrag()
		if not dead and enabled and UiStyle.isEnabled(bar) and o.OnChanged then o.OnChanged(value, true) end
	end
	scope:Add(bar.InputBegan:Connect(function(input: InputObject)
		if not enabled or dead or pointer or not UiStyle.isEnabled(bar) then return end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		pointer, pointerIsMouse = input, input.UserInputType == Enum.UserInputType.MouseButton1
		pointerState = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.Cancel then cancelDrag()
			elseif input.UserInputState == Enum.UserInputState.End then release() end
		end)
		-- Capture geometry before callbacks (a scale slider may resize the UI during dragging).
		x0, width = bar.AbsolutePosition.X, math.max(1, bar.AbsoluteSize.X)
		UiFx.play("click")
		emit(at(input.Position.X), false)
	end))
	scope:Add(UserInputService.InputChanged:Connect(function(input: InputObject)
		if not pointer or dead then return end
		if not enabled or not UiStyle.isEnabled(bar) then cancelDrag(); return end
		if input == pointer or (pointerIsMouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
			emit(at(input.Position.X), false)
		end
	end))
	scope:Add(UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == pointer or (pointerIsMouse and pointer ~= nil and input.UserInputType == Enum.UserInputType.MouseButton1) then release() end
	end))
	scope:Add(UserInputService.WindowFocusReleased:Connect(cancelDrag))
	scope:Add(UserInputService.InputBegan:Connect(function(input: InputObject)
		if dead or not enabled or not UiStyle.isEnabled(bar) or GuiService.SelectedObject ~= bar or UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.DPadLeft then emit(value - step, true)
		elseif input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.DPadRight then emit(value + step, true)
		elseif input.KeyCode == Enum.KeyCode.Home then emit(lo, true)
		elseif input.KeyCode == Enum.KeyCode.End then emit(hi, true) end
	end))
	local ancestorConnections: { RBXScriptConnection } = {}
	local function changedVisibility()
		if not root.Parent or not UiStyle.isEnabled(bar) then cancelDrag() end
	end
	local function watchAncestors()
		for _, connection in ancestorConnections do connection:Disconnect() end
		table.clear(ancestorConnections)
		local ancestor: Instance? = root
		while ancestor do
			if ancestor:IsA("GuiObject") then
				table.insert(ancestorConnections, ancestor:GetPropertyChangedSignal("Visible"):Connect(changedVisibility))
			elseif ancestor:IsA("LayerCollector") then
				table.insert(ancestorConnections, ancestor:GetPropertyChangedSignal("Enabled"):Connect(changedVisibility))
			end
			ancestor = ancestor.Parent
		end
		changedVisibility()
	end
	scope:Add(root.AncestryChanged:Connect(function() cancelDrag(); watchAncestors() end))
	scope:Add(bar:GetPropertyChangedSignal("Active"):Connect(changedVisibility))
	scope:Add(bar:GetPropertyChangedSignal("Interactable"):Connect(changedVisibility))
	scope:Add(function()
		dead = true
		cancelDrag()
		for _, connection in ancestorConnections do connection:Disconnect() end
		table.clear(ancestorConnections)
	end)
	watchAncestors()
	function object:GetValue(): number return value end
	function object:SetValue(v: number, notify: boolean?)
		if dead then return end
		if notify then emit(v, true) else show(v) end
	end
	function object:SetEnabled(on: boolean)
		if dead then return end
		if not on then cancelDrag() end
		enabled = on
		bar.Active, bar.Interactable, bar.Selectable = on, on, on
		knob.BackgroundTransparency = if on then 0 else 0.45
	end
	function object:Destroy() if dead then return end; scope:Destroy(); root:Destroy() end
	show(initialValue)
	object:SetEnabled(enabled)
	return object
end

function Components.Input(parent: Instance, options: any?): any
	local o = options or {}
	local box = new("TextBox", { Name = o.Name or "Input", Size = o.Size or UDim2.new(1, 0, 0, 48),
		Text = o.Text or "", PlaceholderText = o.Placeholder or "Type here...", ClearTextOnFocus = false,
		Font = UiStyle.TitleFont, TextSize = o.TextSize or 22, TextColor3 = "text", PlaceholderColor3 = "placeholder",
		BackgroundColor3 = "inner", BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, Parent = parent })
	placement(box, o)
	UiStyle.corner(box, 10)
	UiStyle.textOutline(box)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), Parent = box })
	local scope = Scope.new(box)
	local dead = false
	scope:Add(function() dead = true end)
	scope:Add(box:GetPropertyChangedSignal("Text"):Connect(function()
		if o.OnChanged then o.OnChanged(box.Text) end
	end))
	scope:Add(box.FocusLost:Connect(function(enterPressed: boolean)
		if enterPressed and o.OnSubmitted then o.OnSubmitted(box.Text) end
	end))
	local object: any = { Root = box }
	function object:GetText(): string return box.Text end
	function object:SetText(text: string) if not dead then box.Text = text end end
	function object:Destroy() if dead then return end; scope:Destroy(); box:Destroy() end
	return object
end

function Components.Tabs(parent: Instance, options: any): any
	local o = options or {}
	assert(type(o.Tabs) == "table" and #o.Tabs > 0, "Tabs requires a non-empty Tabs array")
	local ids: { [string]: boolean } = {}
	for _, tab in o.Tabs do
		assert(type(tab.Id) == "string" and not ids[tab.Id], "Tab IDs must be unique strings")
		ids[tab.Id] = true
	end
	assert(ids[o.Value or o.Tabs[1].Id], "Initial tab Value must match a tab Id")
	local root = new("Frame", { Name = o.Name or "Tabs", BackgroundTransparency = 1,
		Size = o.Size or UDim2.new(1, 0, 0, 48), Parent = parent })
	placement(root, o)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8), Parent = root })
	local buttons: { [string]: TextButton } = {}
	local value = o.Value or o.Tabs[1].Id
	local dead = false
	local object: any = { Root = root, Buttons = buttons }
	function object:SetValue(id: string, notify: boolean?)
		if dead then return end
		assert(buttons[id], "Unknown tab: " .. tostring(id))
		local changed = value ~= id
		value = id
		for key, button in buttons do UiStyle.setColor(button, if key == id then "tab" else "tabOff") end
		root:SetAttribute("Value", id)
		if changed and notify and o.OnChanged then o.OnChanged(id) end
	end
	function object:GetValue(): string return value end
	function object:Destroy() if dead then return end; dead = true; root:Destroy() end
	root.Destroying:Connect(function() dead = true end)
	for i, tab in o.Tabs do
		assert(type(tab.Id) == "string" and not buttons[tab.Id], "Tab IDs must be unique strings")
		buttons[tab.Id] = Components.Button(root, {
			Name = tab.Id, Text = tab.Text or tab.Id, Color = "tabOff", LayoutOrder = i,
			Size = UDim2.new(1 / #o.Tabs, -8 * (#o.Tabs - 1) / #o.Tabs, 1, 0),
			OnActivated = function() object:SetValue(tab.Id, true) end,
		})
	end
	object:SetValue(value)
	return object
end

function Components.Progress(parent: Instance, options: any?): any
	local o = options or {}
	local initialValue = if o.Value == nil then 0 else o.Value
	assert(finite(initialValue), "Progress Value must be finite")
	local palette = o.Color or "blue"
	assert(UiStyle.Colors[palette], "Progress Color must be a button palette name")
	local root = new("Frame", { Name = o.Name or "Progress", Size = o.Size or UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = "track", BorderSizePixel = 0, ClipsDescendants = true, Parent = parent })
	placement(root, o)
	UiStyle.corner(root, 10)
	UiStyle.rim(root, 2)
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, Parent = root })
	UiStyle.corner(fill, 10)
	UiStyle.gradient(fill, "btn_" .. palette .. "_top", "btn_" .. palette .. "_bottom")
	local value, dead = 0, false
	local object: any = { Root = root, Fill = fill }
	function object:SetValue(v: number)
		if dead then return end
		assert(finite(v), "Progress value must be finite")
		value = math.clamp(v, 0, 1)
		fill.Size = UDim2.fromScale(value, 1)
		root:SetAttribute("Value", value)
	end
	function object:GetValue(): number return value end
	function object:Destroy() if dead then return end; dead = true; root:Destroy() end
	root.Destroying:Connect(function() dead = true end)
	object:SetValue(initialValue)
	return object
end

return Components
