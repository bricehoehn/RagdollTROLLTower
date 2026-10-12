--!strict
-- Readable Midnight notifications: fixed-size outlined words, rounded two-tone cards, dark lip,
-- a 0.26 s Back-out pop, and a 0.25 s quadratic fade. No game data or remotes are required.
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))
local WindowMotion = require(script.Parent:WaitForChild("WindowMotion"))

local Toasts = {}
Toasts.WIDTH, Toasts.TEXT = 660, 27
local PHONE_WIDTH, SHOW_SECONDS = 460, 3.5
local POP_TIME, FADE_TIME = 0.26, 0.25

export type Options = { MaxCount: number?, Width: number?, OffsetY: number? }
export type Message = { Text: string, Title: string?, Icon: string?, Color: (Color3 | string)?, Duration: number? }

local function finite(value: number?, fallback: number): number
	return if value and value == value and math.abs(value) < math.huge then value else fallback
end

function Toasts.new(gui: ScreenGui, options: Options?): any
	assert(gui and gui:IsA("ScreenGui"), "Toasts.new expects the package ScreenGui")
	local o = options or {}
	local new = UiStyle.new
	local root = new("Frame", {
		Name = "Notifications", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, finite(o.OffsetY, 10)),
		Size = UDim2.fromOffset(Toasts.WIDTH, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, ZIndex = 100, Parent = gui,
	}) :: Frame
	new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder, Parent = root })
	local fitScale = new("UIScale", { Name = "Fit", Parent = root }) :: UIScale
	local self: any = { Root = root }
	local records: { any } = {}
	local connections: { RBXScriptConnection } = {}
	local unsubscribe: (() -> ())? = nil
	local tickConnection: RBXScriptConnection? = nil
	local dead, order = false, 0
	local width, maxHeight, cap = Toasts.WIDTH, 500, 5

	local function destroyRecord(record: any)
		if record.dead then return end
		record.dead = true
		if record.connection then record.connection:Disconnect(); record.connection = nil end
		if record.stopCaps then record.stopCaps(); record.stopCaps = nil end
		local index = table.find(records, record)
		if index then table.remove(records, index) end
		record.outer:Destroy()
		if #records == 0 and tickConnection then tickConnection:Disconnect(); tickConnection = nil end
	end
	local function layout(record: any)
		local imageWidth = if record.icon then 52 else 0
		local left = if record.icon then 8 else 18
		local textWidth = math.max(40, width - imageWidth - left - 18)
		local bounds = TextService:GetTextSize(record.message, Toasts.TEXT, UiStyle.TitleFont, Vector2.new(textWidth, 100000))
		local titleWidth = 0
		if record.title then titleWidth = TextService:GetTextSize(record.title, 25, UiStyle.TitleFont, Vector2.new(width - 28, 100000)).X + 28 end
		local w = math.min(width, math.max(96, bounds.X + imageWidth + left + 18, titleWidth))
		local headerHeight = if record.heading then 42 else 0
		local bodyTextHeight = math.min(math.max(28, bounds.Y + 2), math.max(28, maxHeight - headerHeight - 21))
		local bodyHeight = math.max(if record.icon then 52 else 0, bodyTextHeight + 21)
		record.height = headerHeight + bodyHeight
		record.outer.Size = UDim2.fromOffset(w, record.height)
		record.label.Position = UDim2.fromOffset(imageWidth + left, headerHeight + 9)
		record.label.Size = UDim2.new(1, -(imageWidth + left + 18), 0, bodyTextHeight)
		if record.icon then record.icon.Position = UDim2.fromOffset(12, headerHeight + (bodyHeight - 38) / 2 - 1) end
	end
	local function trim()
		while #records > cap do destroyRecord(records[1]) end
		local h = 0
		for _, record in records do h += record.height + 14 end
		local available = math.max(80, gui.AbsoluteSize.Y * 0.82 / math.max(0.01, fitScale.Scale))
		while #records > 1 and h > available do
			local oldest = records[1]
			h -= oldest.height + 14
			destroyRecord(oldest)
		end
	end
	local function fit()
		if dead then return end
		local viewport = gui.AbsoluteSize
		if viewport.X <= 0 or viewport.Y <= 0 then return end
		local k = UiStyle.hudScale(viewport)
		fitScale.Scale = k
		local phone = UiStyle.isPhoneScreen(viewport)
		width = math.max(96, math.min(finite(o.Width, if phone then PHONE_WIDTH else Toasts.WIDTH), viewport.X * 0.94 / k))
		maxHeight = math.max(80, viewport.Y * 0.6 / k)
		cap = math.clamp(math.floor(finite(o.MaxCount, if phone then 3 else 5)), 1, 10)
		root.Size = UDim2.fromOffset(width, 0)
		root.Position = UDim2.new(0.5, 0, 0, math.max(0, finite(o.OffsetY, 10)))
		for _, record in records do layout(record) end
		trim()
	end
	local function beginFade(record: any)
		if record.dead or record.fade ~= nil then return end
		record.fade = 0
		record.scale.Scale = 1
		if record.stopCaps then record.stopCaps(); record.stopCaps = nil end
		record.parts = WindowMotion.parts(record.card)
	end
	local function startTicker()
		if tickConnection or dead then return end
		tickConnection = RunService.RenderStepped:Connect(function(dt)
			-- Iterate a snapshot because finishing a fade removes its record.
			for _, record in table.clone(records) do
				if record.dead then continue end
				record.age += dt
				if record.fade ~= nil then
					record.fade += dt
					WindowMotion.fade(record.parts, math.clamp(record.fade / FADE_TIME, 0, 1) ^ 2)
					if record.fade >= FADE_TIME then destroyRecord(record) end
				else
					if record.age < POP_TIME then
						record.scale.Scale = 0.8 + 0.2 * TweenService:GetValue(record.age / POP_TIME, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					else
						record.scale.Scale = 1
						if record.stopCaps then record.stopCaps(); record.stopCaps = nil end
					end
					if record.age >= record.duration then beginFade(record) end
				end
			end
		end)
	end
	function self:Show(message: Message): any
		assert(not dead, "Cannot Show a toast after Destroy")
		assert(type(message) == "table" and type(message.Text) == "string", "Toast Show expects { Text = string }")
		order += 1
		local outer = new("Frame", { Name = "ToastSlot", BackgroundTransparency = 1, LayoutOrder = order, Parent = root }) :: Frame
		local card = new("Frame", {
			Name = "Toast", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = outer,
		}) :: Frame
		UiStyle.corner(card, 14)
		UiStyle.cardFill(card)
		UiStyle.rim(card, 3)
		UiStyle.lip(card, 14, 5, "cardLip")
		UiStyle.gloss(card, 8, 2)
		local heading: TextLabel? = nil
		if message.Title and message.Title ~= "" then
			local header = UiStyle.headerBar(card, 42, 14)
			heading = new("TextLabel", {
				Name = "Title", Text = message.Title, Font = UiStyle.TitleFont, TextColor3 = "text", TextSize = 25, TextScaled = true,
				TextStrokeTransparency = 1, RichText = false, BackgroundTransparency = 1,
				Position = UDim2.fromOffset(14, 5), Size = UDim2.new(1, -28, 1, -10), ZIndex = 3, Parent = header,
			})
			new("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 25, Parent = heading })
			UiStyle.textOutline(heading, 3)
		end
		local icon: ImageLabel? = nil
		if message.Icon and message.Icon ~= "" then icon = new("ImageLabel", {
			Name = "Icon", Image = message.Icon, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(38, 38), ZIndex = 3, Parent = card,
		}) end
		local label = new("TextLabel", {
			Name = "Text", Text = message.Text, TextColor3 = message.Color or "text", Font = UiStyle.TitleFont,
			TextScaled = false, TextSize = Toasts.TEXT, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
			RichText = false, BackgroundTransparency = 1, TextStrokeTransparency = 1, ZIndex = 3, Parent = card,
		}) :: TextLabel
		UiStyle.textOutline(label)
		local scale = new("UIScale", { Name = "PopIn", Scale = 0.8, Parent = card }) :: UIScale
		local record: any = {
			outer = outer, card = card, scale = scale, label = label, icon = icon, heading = heading,
			message = message.Text, title = message.Title, age = 0, height = 0, dead = false,
			duration = math.max(0.1, finite(message.Duration, SHOW_SECONDS)),
			stopCaps = UiStyle.capsFollow(scale, card, 1),
		}
		table.insert(records, record)
		record.connection = outer.Destroying:Connect(function() destroyRecord(record) end)
		layout(record)
		trim()
		startTicker()
		return { Root = card, Dismiss = function() beginFade(record) end }
	end
	function self:Clear()
		for _, record in table.clone(records) do destroyRecord(record) end
	end
	function self:Destroy()
		if dead then return end
		dead = true
		self:Clear()
		for _, connection in connections do connection:Disconnect() end
		table.clear(connections)
		if unsubscribe then unsubscribe(); unsubscribe = nil end
		if tickConnection then tickConnection:Disconnect(); tickConnection = nil end
		root:Destroy()
	end
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	table.insert(connections, root.Destroying:Connect(function() self:Destroy() end))
	table.insert(connections, gui.Destroying:Connect(function() self:Destroy() end))
	unsubscribe = UiStyle.onUserScale(fit)
	fit()
	return self
end

return Toasts
