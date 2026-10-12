--!strict
-- Opt-in world prompts in the Midnight style. Call from a LocalScript.
-- Set a ProximityPrompt's RBLX_UI attribute to true, then call Prompts.start().
-- Native ProximityPrompt keyboard/gamepad activation and hold timing stay with Roblox.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))

export type Options = {
	Parent: Instance?,
	Root: Instance?,
	Attribute: string?,
	All: boolean?,
	IsBlocked: (() -> boolean)?,
}
export type Controller = {
	Destroy: (self: Controller) -> (),
	SetSuppressed: (self: Controller, suppressed: boolean) -> (),
}

local Prompts = {}
local INK = UiStyle.Rim
local NAVY_TOP, NAVY_BOTTOM = Color3.fromRGB(50, 70, 106), Color3.fromRGB(32, 45, 70)
local KEY_TOP, KEY_BOTTOM = Color3.fromRGB(255, 255, 255), Color3.fromRGB(206, 216, 236)
local AZURE, AZURE_DEEP = Color3.fromRGB(70, 140, 255), Color3.fromRGB(40, 100, 222)
local SOFT, LIP = Color3.fromRGB(186, 202, 230), Color3.fromRGB(16, 24, 42)
local CARD_H, LIP_PX = 52, 3

type View = {
	Destroy: (self: View) -> (),
	Step: (self: View, dt: number, blocked: boolean) -> (),
}
type Record = {
	Connections: { RBXScriptConnection },
	OriginalStyle: Enum.ProximityPromptStyle?,
	Owned: boolean,
	Applying: boolean,
	Failed: boolean,
	View: View?,
	InputType: Enum.ProximityPromptInputType?,
}

-- Each prompt has one owner even if callers create adapters for overlapping roots.
local owners: { [ProximityPrompt]: {} } = setmetatable({}, { __mode = "k" }) :: any
local ownerListeners: { [{}]: (ProximityPrompt) -> () } = {}

local function disconnect(connections: { RBXScriptConnection })
	for _, connection in connections do connection:Disconnect() end
	table.clear(connections)
end

local function mouseLocked(): boolean
	return UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default
end

local function adorneeOf(prompt: ProximityPrompt): Instance?
	local parent = prompt.Parent
	if parent and (parent:IsA("BasePart") or parent:IsA("Attachment")) then return parent end
	return nil
end

local function keyText(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): (string?, string?)
	if inputType == Enum.ProximityPromptInputType.Touch then return "👆", nil end
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		local ok, image = pcall(function() return UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode) end)
		if ok and type(image) == "string" and image ~= "" then return nil, image end
		return string.gsub(prompt.GamepadKeyCode.Name, "^Button", ""), nil
	end
	local ok, value = pcall(function() return UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode) end)
	local text = if ok and type(value) == "string" and value ~= "" then value else prompt.KeyboardKeyCode.Name
	return string.upper(text), nil
end

local function build(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType, parent: Instance): (View?, string?)
	local connections: { RBXScriptConnection } = {}
	local bb = Instance.new("BillboardGui")
	local alive = true
	local blocked = false
	local pressing: InputObject? = nil
	local pressingConnection: RBXScriptConnection? = nil
	local holdStart: number? = nil
	local held = 0
	local tween: Tween? = nil
	local tweenConnection: RBXScriptConnection? = nil
	local step: (number, boolean) -> () = function() end
	local view = {} :: View

	local function stopTween()
		if tweenConnection then tweenConnection:Disconnect(); tweenConnection = nil end
		if tween then tween:Cancel(); tween = nil end
	end
	local function release()
		if pressingConnection then pressingConnection:Disconnect(); pressingConnection = nil end
		if pressing then
			pressing = nil
			pcall(function() prompt:InputHoldEnd() end)
		end
		holdStart = nil
	end
	function view:Destroy()
		if not alive then return end
		alive = false
		disconnect(connections)
		release()
		stopTween()
		bb:Destroy()
	end
	function view:Step(dt: number, isBlocked: boolean)
		if alive then step(dt, isBlocked) end
	end

	local ok, problem = pcall(function()
		bb.Name = "RBLXPrompt"
		bb.AlwaysOnTop = true
		bb.ResetOnSpawn = false
		bb.LightInfluence = 0
		bb.Adornee = adorneeOf(prompt)
		bb.ClipsDescendants = false
		bb.Active = true

		local card = Instance.new("TextButton")
		card.Name = "Card"
		card.Text = ""
		card.AutoButtonColor = false
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.fromOffset(0, CARD_H)
		card.AutomaticSize = Enum.AutomaticSize.X
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.BackgroundTransparency = 0.3
		card.Selectable = false
		card.Parent = bb
		UiStyle.corner(card, 12)
		UiStyle.rim(card, 2.5)
		local rim = card:FindFirstChildOfClass("UIStroke")
		if rim then rim.Transparency = 0.2 end
		-- A single gradient draws the see-through body and rounded bottom lip.
		local cut = 1 - LIP_PX / CARD_H
		local body = Instance.new("UIGradient")
		body.Rotation = 90
		body.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, NAVY_TOP), ColorSequenceKeypoint.new(cut - 0.002, NAVY_BOTTOM),
			ColorSequenceKeypoint.new(cut, LIP), ColorSequenceKeypoint.new(1, LIP),
		})
		body.Parent = card
		local row = Instance.new("Frame")
		row.Name = "Row"
		row.BackgroundTransparency = 1
		row.Size = UDim2.fromScale(0, 1)
		row.AutomaticSize = Enum.AutomaticSize.X
		row.Parent = card
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 6)
		pad.PaddingRight = UDim.new(0, 14)
		pad.Parent = row
		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = row

		local chip = Instance.new("Frame")
		chip.Name = "Key"
		chip.Size = UDim2.fromOffset(40, 40)
		chip.BackgroundColor3 = Color3.new(1, 1, 1)
		chip.LayoutOrder = 1
		chip.Parent = row
		UiStyle.corner(chip, 10)
		UiStyle.rim(chip, 2.5)
		local fill = Instance.new("UIGradient")
		fill.Name = "Hold"
		fill.Rotation = -90
		fill.Parent = chip
		local function setHeld(progress: number)
			held = math.clamp(progress, 0, 1)
			if held <= 0.001 then
				fill.Color = ColorSequence.new(KEY_BOTTOM, KEY_TOP)
			elseif held >= 0.999 then
				fill.Color = ColorSequence.new(AZURE_DEEP, AZURE)
			else
				fill.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, AZURE_DEEP), ColorSequenceKeypoint.new(held, AZURE),
					ColorSequenceKeypoint.new(math.min(held + 0.002, 0.999), KEY_BOTTOM:Lerp(KEY_TOP, held)),
					ColorSequenceKeypoint.new(1, KEY_TOP),
				})
			end
		end
		setHeld(0)

		local function glyph()
			local old = chip:FindFirstChild("Glyph")
			if old then old:Destroy() end
			local text, image = keyText(prompt, inputType)
			if image then
				local img = Instance.new("ImageLabel")
				img.Name = "Glyph"
				img.BackgroundTransparency = 1
				img.Image = image
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(0.72, 0.72)
				img.ZIndex = 2
				img.Parent = chip
			else
				local key = Instance.new("TextLabel")
				key.Name = "Glyph"
				key.BackgroundTransparency = 1
				key.Size = UDim2.fromScale(1, 1)
				key.Font = Enum.Font.FredokaOne
				key.Text = text or ""
				key.TextScaled = true
				key.TextColor3 = INK
				key.ZIndex = 2
				key:SetAttribute("NoOutline", true)
				key.Parent = chip
				local padding = Instance.new("UIPadding")
				padding.PaddingTop = UDim.new(0, 7)
				padding.PaddingBottom = UDim.new(0, 7)
				padding.PaddingLeft = UDim.new(0, 5)
				padding.PaddingRight = UDim.new(0, 5)
				padding.Parent = key
			end
		end
		glyph()

		local words = Instance.new("Frame")
		words.Name = "Words"
		words.BackgroundTransparency = 1
		words.Size = UDim2.fromOffset(0, 42)
		words.AutomaticSize = Enum.AutomaticSize.X
		words.LayoutOrder = 2
		words.Parent = row
		local wordLayout = Instance.new("UIListLayout")
		wordLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		wordLayout.SortOrder = Enum.SortOrder.LayoutOrder
		wordLayout.Parent = words
		local function line(name: string, size: number, color: Color3, order: number): TextLabel
			local label = Instance.new("TextLabel")
			label.Name = name
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.FredokaOne
			label.TextSize = size
			label.TextColor3 = color
			label.TextXAlignment = Enum.TextXAlignment.Left
			label.Size = UDim2.fromOffset(0, size + 2)
			label.AutomaticSize = Enum.AutomaticSize.X
			label.LayoutOrder = order
			label.Parent = words
			UiStyle.textOutline(label, 2)
			return label
		end
		local object = line("Object", 13, SOFT, 1)
		local action = line("Action", 20, Color3.new(1, 1, 1), 2)
		local function texts()
			object.Text = prompt.ObjectText
			object.Visible = prompt.ObjectText ~= ""
			action.Text = prompt.ActionText
		end
		texts()

		local scale = Instance.new("UIScale")
		scale.Parent = card
		local factor = 1
		local function syncSize()
			local camera = workspace.CurrentCamera
			factor = if camera then math.clamp(camera.ViewportSize.Y / 1000, 0.85, 1.15) else 1
			bb.Size = UDim2.fromOffset(230 * factor, 62 * factor)
			bb.SizeOffset = Vector2.new(prompt.UIOffset.X / (230 * factor), prompt.UIOffset.Y / (62 * factor))
		end
		syncSize()
		scale.Scale = 0.6 * factor
		local function animate(seconds: number, style: Enum.EasingStyle, target: number, after: (() -> ())?)
			stopTween()
			tween = TweenService:Create(scale, TweenInfo.new(seconds, style, Enum.EasingDirection.Out), { Scale = target })
			if after then
				tweenConnection = tween.Completed:Connect(function(state: Enum.PlaybackState)
					if tweenConnection then tweenConnection:Disconnect(); tweenConnection = nil end
					if alive and state == Enum.PlaybackState.Completed then after() end
				end)
			end
			tween:Play()
		end
		animate(0.18, Enum.EasingStyle.Back, factor, nil)
		local function updateActive()
			card.Active = prompt.Enabled and prompt.ClickablePrompt and not blocked and not mouseLocked()
			if not card.Active then release() end
		end
		updateActive()
		bb.Parent = parent

		local function connect(signal: RBXScriptSignal, callback: any)
			table.insert(connections, signal:Connect(callback))
		end
		connect(prompt:GetPropertyChangedSignal("ActionText"), texts)
		connect(prompt:GetPropertyChangedSignal("ObjectText"), texts)
		connect(prompt:GetPropertyChangedSignal("KeyboardKeyCode"), glyph)
		connect(prompt:GetPropertyChangedSignal("GamepadKeyCode"), glyph)
		connect(prompt:GetPropertyChangedSignal("UIOffset"), syncSize)
		connect(prompt:GetPropertyChangedSignal("ClickablePrompt"), updateActive)
		connect(prompt:GetPropertyChangedSignal("Enabled"), updateActive)
		connect(UserInputService:GetPropertyChangedSignal("MouseBehavior"), updateActive)
		connect(UserInputService.WindowFocusReleased, release)
		connect(UserInputService.LastInputTypeChanged, function(value: Enum.UserInputType)
			local nextType = inputType
			if value == Enum.UserInputType.Touch then
				nextType = Enum.ProximityPromptInputType.Touch
			elseif string.sub(value.Name, 1, 7) == "Gamepad" then
				nextType = Enum.ProximityPromptInputType.Gamepad
			elseif value == Enum.UserInputType.Keyboard or value == Enum.UserInputType.MouseButton1
				or value == Enum.UserInputType.MouseButton2 or value == Enum.UserInputType.MouseMovement then
				nextType = Enum.ProximityPromptInputType.Keyboard
			end
			if nextType ~= inputType then inputType = nextType; glyph() end
		end)
		connect(prompt.PromptButtonHoldBegan, function()
			if not blocked and prompt.HoldDuration > 0 then holdStart = os.clock() end
		end)
		connect(prompt.PromptButtonHoldEnded, function() holdStart = nil end)
		connect(prompt.Triggered, function()
			holdStart = nil
			setHeld(0)
			if not blocked then
				animate(0.08, Enum.EasingStyle.Quad, 0.92 * factor, function()
					animate(0.16, Enum.EasingStyle.Back, factor, nil)
				end)
			end
		end)
		connect(card.InputBegan, function(input: InputObject)
			if pressing or not card.Active or not bb.Enabled then return end
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
			pressing = input
			pressingConnection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then release() end
			end)
			local inputOk = pcall(function() prompt:InputHoldBegin() end)
			if not inputOk then release() end
		end)
		local function inputEnded(input: InputObject)
			if input == pressing or (pressing and pressing.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseButton1) then release() end
		end
		-- Global release also covers dragging the pointer outside the billboard before letting go.
		connect(card.InputEnded, inputEnded)
		connect(UserInputService.InputEnded, inputEnded)
		connect(bb.Destroying, function() view:Destroy() end)

		step = function(dt: number, isBlocked: boolean)
			bb.Adornee = adorneeOf(prompt)
			if isBlocked ~= blocked then
				blocked = isBlocked
				bb.Enabled = not blocked
				updateActive()
				if blocked then release(); setHeld(0) end
			end
			local previousFactor = factor
			syncSize()
			if previousFactor ~= factor then stopTween(); scale.Scale = factor end
			if blocked then return end
			if prompt.HoldDuration <= 0 then holdStart = nil end
			if holdStart then
				setHeld((os.clock() - holdStart) / prompt.HoldDuration)
			elseif held > 0 then
				holdStart = nil
				setHeld(held - dt / 0.12)
			end
		end
	end)
	if not ok then view:Destroy(); return nil, tostring(problem) end
	return view, nil
end

function Prompts.start(options: Options?): Controller
	options = options or {}
	local root = options.Root or workspace
	local attribute = options.Attribute or "RBLX_UI"
	assert(attribute ~= "", "Prompts.start: Attribute must not be empty")
	local all = options.All == true
	local parent = options.Parent
	if not parent then
		local player = Players.LocalPlayer
		assert(player, "Prompts.start must run on the client, or receive a Parent for testing")
		parent = player:WaitForChild("PlayerGui")
	end
	local guiParent = parent :: Instance
	local isBlocked = options.IsBlocked
	local alive, suppressed, warned = true, false, false
	local token = {}
	local records: { [ProximityPrompt]: Record } = {}
	local connections: { RBXScriptConnection } = {}
	local controller = {} :: Controller
	local refresh: (ProximityPrompt) -> ()

	local function hidden(record: Record)
		local view = record.View
		record.View = nil
		if view then view:Destroy() end
	end
	local function blockedNow(): boolean
		if suppressed then return true end
		if isBlocked then
			local ok, value = pcall(isBlocked)
			if ok then return value == true end
			if not warned then warned = true; warn("[RBLX_UI.Prompts] IsBlocked failed: " .. tostring(value)) end
		end
		return false
	end
	local function restore(prompt: ProximityPrompt, record: Record)
		hidden(record)
		if not record.Owned then return end
		record.Owned = false
		record.Applying = true
		local original = record.OriginalStyle
		if original then pcall(function() prompt.Style = original end) end
		record.Applying = false
		record.OriginalStyle = nil
		if owners[prompt] == token then
			owners[prompt] = nil
			for _, listener in ownerListeners do task.defer(listener, prompt) end
		end
	end
	local function unwatch(prompt: ProximityPrompt)
		local record = records[prompt]
		if not record then return end
		records[prompt] = nil
		disconnect(record.Connections)
		restore(prompt, record)
	end
	refresh = function(prompt: ProximityPrompt)
		local record = records[prompt]
		if not alive or not record or record.Applying then return end
		if not prompt:IsDescendantOf(root) then unwatch(prompt); return end
		if not adorneeOf(prompt) or (not all and prompt:GetAttribute(attribute) ~= true) then
			record.Failed = false
			restore(prompt, record)
			return
		end
		if record.Failed or (owners[prompt] and owners[prompt] ~= token) then return end
		if not record.Owned then
			record.OriginalStyle = prompt.Style
			record.Owned = true
			owners[prompt] = token
		end
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			record.Applying = true
			local ok = pcall(function() prompt.Style = Enum.ProximityPromptStyle.Custom end)
			record.Applying = false
			if not ok then record.Failed = true; restore(prompt, record) end
		end
		-- Remember native visibility even for untagged candidates. Opting in while a
		-- prompt is already shown must not depend on a second engine PromptShown event.
		if record.Owned and record.InputType and not record.View then
			local view, problem = build(prompt, record.InputType, guiParent)
			if view then
				record.View = view
				view:Step(0, blockedNow())
			else
				record.Failed = true
				restore(prompt, record)
				warn("[RBLX_UI.Prompts] Restored original prompt style: " .. tostring(problem))
			end
		end
	end
	local function watch(instance: Instance)
		if not alive or not instance:IsA("ProximityPrompt") or records[instance] then return end
		local prompt = instance :: ProximityPrompt
		local record: Record = { Connections = {}, Owned = false, Applying = false, Failed = false }
		records[prompt] = record
		table.insert(record.Connections, prompt:GetAttributeChangedSignal(attribute):Connect(function() refresh(prompt) end))
		table.insert(record.Connections, prompt:GetPropertyChangedSignal("Style"):Connect(function() refresh(prompt) end))
		table.insert(record.Connections, prompt.AncestryChanged:Connect(function()
			refresh(prompt)
		end))
		table.insert(record.Connections, prompt.Destroying:Connect(function() unwatch(prompt) end))
		refresh(prompt)
	end
	function controller:SetSuppressed(value: boolean)
		if not alive then return end
		suppressed = value == true
		local blocked = blockedNow()
		for _, record in records do if record.View then record.View:Step(0, blocked) end end
	end
	function controller:Destroy()
		if not alive then return end
		alive = false
		ownerListeners[token] = nil
		disconnect(connections)
		-- Removing the current key during traversal is safe; do not add keys here.
		for prompt in records do unwatch(prompt) end
	end

	table.insert(connections, root.DescendantAdded:Connect(function(instance: Instance)
		watch(instance)
		-- A creator may set the prompt's parent before its remaining properties.
		if instance:IsA("ProximityPrompt") then task.defer(function() refresh(instance) end) end
	end))
	table.insert(connections, root.DescendantRemoving:Connect(function(instance: Instance)
		if instance:IsA("ProximityPrompt") then unwatch(instance) end
	end))
	table.insert(connections, root.Destroying:Connect(function() controller:Destroy() end))
	table.insert(connections, guiParent.Destroying:Connect(function() controller:Destroy() end))
	ownerListeners[token] = refresh
	table.insert(connections, ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
		if not prompt:IsDescendantOf(root) then return end
		watch(prompt)
		local record = records[prompt]
		if not record then return end
		record.InputType = inputType
		hidden(record)
		refresh(prompt)
	end))
	table.insert(connections, ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
		local record = records[prompt]
		if record then record.InputType = nil; hidden(record) end
	end))
	table.insert(connections, RunService.RenderStepped:Connect(function(dt: number)
		local blocked = blockedNow()
		for _, record in records do if record.View then record.View:Step(dt, blocked) end end
	end))
	for _, instance in root:GetDescendants() do watch(instance) end
	return controller
end

return Prompts
