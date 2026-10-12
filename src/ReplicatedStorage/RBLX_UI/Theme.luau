--!strict
-- Scoped colour-role bindings and light/dark modes for Midnight UI.
-- Theme.paint(instance, property, role) binds; fixed Color3 values unbind that property.
-- Gradients accept "topRole|bottomRole" or positioned stops such as "artMid@0.55".
local CollectionService = game:GetService("CollectionService")
local TextService = game:GetService("TextService")
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local Theme = {}
Theme.TAG = "RBLX_UI_Themed"
-- The DataModel owns the native instance, but its Lua wrapper can be collected.
-- Strong records retain live gradients even when callers keep only the parent frame.
-- Each record releases itself on Destroying, or when its last property is unbound.
type Binding = { properties: { [string]: string }, destroying: RBXScriptConnection? }
local bound: { [Instance]: Binding } = {}
Theme.SMALL_TEXT = 20
local ATTR = "Th_"
local MISSING = Color3.fromRGB(255, 0, 255)

local function rgb(c: { number }): Color3 return Color3.fromRGB(c[1], c[2], c[3]) end
local palettes: { [string]: { [string]: Color3 } } = { dark = {}, light = {}, lightSmall = {} }
for role, set in UiTheme.Roles do
	palettes.dark[role] = rgb(set[1])
	palettes.light[role] = rgb(set[2])
	if set[3] then palettes.lightSmall[role] = rgb(set[3]) end
end
for name, def in UiTheme.Buttons do
	for mode, set in { dark = def.dark, light = def.light } do
		palettes[mode]["btn_" .. name .. "_top"] = rgb(set[1])
		palettes[mode]["btn_" .. name .. "_bottom"] = rgb(set[2])
		palettes[mode]["btn_" .. name .. "_text"] = rgb(set[3])
		palettes[mode]["btn_" .. name .. "_lip"] = rgb(set[2]):Lerp(Color3.fromRGB(8, 12, 30), 0.42)
	end
	if def.light[4] then palettes.lightSmall["btn_" .. name .. "_text"] = rgb(def.light[4]) end
end

Theme.mode = UiTheme.Default
local current = palettes[Theme.mode]

local BLACK = Color3.new(0, 0, 0)
Theme.SMALL_DARKEN = 0.3
Theme.SMALL_MAX_LUM = 0.42
local function smallShade(c: Color3): Color3
	local lum = 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
	local f = if lum > 0 then math.max(Theme.SMALL_DARKEN, 1 - Theme.SMALL_MAX_LUM / lum) else 0
	return c:Lerp(BLACK, math.clamp(f, 0, 1))
end

local function hexColour(spec: string): Color3?
	local r, g, b = string.match(spec, "^#(%x%x)(%x%x)(%x%x)$")
	if not (r and g and b) then return nil end
	return Color3.fromRGB(tonumber(r, 16) :: number, tonumber(g, 16) :: number, tonumber(b, 16) :: number)
end
-- Encode a fixed colour for light-mode small-text contrast handling.
function Theme.hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local warned: { [string]: boolean } = {}
local function lookup(palette: { [string]: Color3 }, role: string): Color3
	local c = palette[role]
	if c then return c end
	if string.byte(role, 1) == 35 then
		local h = hexColour(role)
		if h then return h end
	end
	if not warned[role] then
		warned[role] = true
		warn("[Theme] unknown colour role: " .. role)
	end
	return MISSING
end

-- Current-mode colour for a role; unknown roles warn once and render magenta.
function Theme.c(role: string): Color3 return lookup(current, role) end
-- Original dark colour, independent of active mode.
function Theme.dark(role: string): Color3 return lookup(palettes.dark, role) end
function Theme.isLight(): boolean return Theme.mode == "light" end

local function isText(i: Instance): boolean
	return i:IsA("TextLabel") or i:IsA("TextButton") or i:IsA("TextBox")
end

local function designAxis(g: Instance, x: boolean, depth: number): number?
	if depth > 8 or not g:IsA("GuiObject") then return nil end
	local parent = g.Parent
	local grid = parent and parent:FindFirstChildOfClass("UIGridLayout")
	local size = if grid then grid.CellSize else (g :: GuiObject).Size
	local d = if x then size.X else size.Y
	if d.Scale == 0 then return d.Offset end
	local p = if parent then designAxis(parent, x, depth + 1) else nil
	return if p then d.Scale * p + d.Offset else nil
end

local scaledCache: { [string]: number } = {}
local scaledCacheSize = 0
local function scaledFont(t: any, text: string, w: number, h: number): number
	if text == "" or w <= 0 or h <= 0 then return h end
	local key = tostring(t.Font) .. tostring(t.TextWrapped) .. text .. "\0" .. math.floor(w) .. "x" .. math.floor(h)
	local hit = scaledCache[key]
	if hit then return hit end
	local font = t.Font
	if font == Enum.Font.Unknown then font = Enum.Font.FredokaOne end
	local ok, measured = pcall(function() return TextService:GetTextSize(text, 100, font, Vector2.new(100000, 100000)) end)
	local wide = if ok then (measured :: Vector2).X else #text * 55
	local breaks = select(2, string.gsub(text, "\n", "")) + 1
	local canWrap = t.TextWrapped and string.find(text, "%s") ~= nil
	local s = math.min(h / breaks, 100)
	if wide > 0 then
		if not canWrap then
			s = math.min(s, 100 * w / wide)
		else
			s = math.floor(s)
			while s > 1 and breaks * math.ceil(wide * s / 100 / w - 1e-6) * s > h do s -= 1 end
		end
	end
	if scaledCacheSize >= 512 then table.clear(scaledCache); scaledCacheSize = 0 end
	scaledCacheSize += 1
	scaledCache[key] = s
	return s
end

local function scaleBelow(g: Instance): number
	local s = 1
	for _, c in g:GetChildren() do
		if c:IsA("UIScale") and c.Name ~= "PopIn" and c.Name ~= "Fx" and c.Name ~= "Motion" then s *= c.Scale end
	end
	return s
end
local function relativeScale(t: Instance): number
	local s = 1
	local node: Instance? = t
	while node do
		s *= scaleBelow(node)
		if node:IsA("LayerCollector") then break end
		node = node.Parent
	end
	local ref = if node and node:IsA("LayerCollector") then scaleBelow(node) else 1
	return if ref > 0 then s / ref else s
end

-- ThSmall explicitly overrides the size estimate; rich text keeps its outline.
function Theme.isSmallText(t: Instance): boolean
	local forced = t:GetAttribute("ThSmall")
	if forced ~= nil then return forced == true end
	local x: any = t
	if x.RichText then return false end
	local size: number?
	if x.TextScaled then
		local w, h = designAxis(t, true, 0), designAxis(t, false, 0)
		if not (w and h) then return false end
		local pad = t:FindFirstChildOfClass("UIPadding")
		if pad then
			w -= pad.PaddingLeft.Offset + pad.PaddingRight.Offset
			h -= pad.PaddingTop.Offset + pad.PaddingBottom.Offset
		end
		size = scaledFont(x, x.Text, w, h)
	else
		size = x.TextSize
	end
	if not size then return false end
	local c = t:FindFirstChildOfClass("UITextSizeConstraint")
	if c then size = math.min(size, c.MaxTextSize) end
	return size * relativeScale(t) <= Theme.SMALL_TEXT
end

local function setRing(t: Instance, on: boolean)
	if (t:GetAttribute("ThRing") == false) == not on then return end
	t:SetAttribute("ThRing", if on then nil else false)
	local hasWords = string.find((t :: any).Text, "%w") ~= nil
	for _, c in t:GetChildren() do
		if c:IsA("UIStroke") and c:GetAttribute("TextStyle") then c.Enabled = on and hasWords end
	end
end

local function textColour(t: Instance, spec: string, mode: string): Color3
	if mode == "light" then
		local small = palettes.lightSmall[spec]
		local fixed = string.byte(spec, 1) == 35
		if small or fixed then
			local isSmall = Theme.isSmallText(t)
			setRing(t, not isSmall)
			if not isSmall then return lookup(palettes.light, spec) end
			return small or smallShade(lookup(palettes.light, spec))
		end
	end
	setRing(t, true)
	return lookup(palettes[mode], spec)
end

local function sequence(spec: string, palette: { [string]: Color3 }): ColorSequence
	local parts = string.split(spec, "|")
	local points = {}
	for i, part in parts do
		local role, at = string.match(part, "^([%w_]+)@([%d%.]+)$")
		local t = if role then tonumber(at) :: number else (i - 1) / math.max(1, #parts - 1)
		table.insert(points, ColorSequenceKeypoint.new(t, lookup(palette, role or part)))
	end
	return ColorSequence.new(points)
end

local function resolve(inst: Instance, prop: string, spec: string, mode: string): any
	if prop == "Color" and inst:IsA("UIGradient") then return sequence(spec, palettes[mode]) end
	if prop == "TextColor3" and isText(inst) then return textColour(inst, spec, mode) end
	return lookup(palettes[mode], spec)
end

local function releaseBinding(inst: Instance)
	local record = bound[inst]
	if not record then return end
	bound[inst] = nil
	if record.destroying then record.destroying:Disconnect(); record.destroying = nil end
	table.clear(record.properties)
	CollectionService:RemoveTag(inst, Theme.TAG)
end

local function bindingFor(inst: Instance): Binding
	local record = bound[inst]
	if record then return record end
	local created: Binding = { properties = {} }
	bound[inst] = created
	created.destroying = inst.Destroying:Connect(function() releaseBinding(inst) end)
	return created
end

-- Bind a role/gradient spec, or assign a fixed colour and remove that property binding.
function Theme.paint(inst: Instance, prop: string, value: any)
	local target: any = inst
	if type(value) == "string" then
		target[prop] = resolve(inst, prop, value, Theme.mode)
		inst:SetAttribute(ATTR .. prop, value)
		bindingFor(inst).properties[prop] = value
		CollectionService:AddTag(inst, Theme.TAG)
	else
		target[prop] = value
		inst:SetAttribute(ATTR .. prop, nil)
		local record = bound[inst]
		if record then
			record.properties[prop] = nil
			if not next(record.properties) then releaseBinding(inst) end
		end
		if prop == "TextColor3" and isText(inst) then setRing(inst, true) end
	end
end

-- One-time text paint with light-mode contrast and outline handling.
function Theme.paintText(label: Instance, value: any)
	local target: any = label
	if type(value) == "string" then
		target.TextColor3 = textColour(label, value, Theme.mode)
	else
		target.TextColor3 = value
		setRing(label, true)
	end
end

-- Paint from the original dark palette without binding.
function Theme.paintFixed(inst: Instance, prop: string, role: string)
	(inst :: any)[prop] = resolve(inst, prop, role, "dark")
end

local function repaint(inst: Instance, record: Binding)
	local target: any = inst
	for prop, spec in record.properties do target[prop] = resolve(inst, prop, spec, Theme.mode) end
end

local listeners: { [() -> ()]: boolean } = {}
-- Returns an idempotent unsubscribe function.
function Theme.onChanged(cb: () -> ()): () -> ()
	local active = true
	local function invoke() if active then cb() end end
	listeners[invoke] = true
	return function() active = false; listeners[invoke] = nil end
end

-- Release role bindings on a root and its descendants.
function Theme.unbind(root: Instance)
	local function clear(inst: Instance)
		releaseBinding(inst)
		CollectionService:RemoveTag(inst, Theme.TAG)
		for name in inst:GetAttributes() do
			if string.sub(name, 1, #ATTR) == ATTR then inst:SetAttribute(name, nil) end
		end
	end
	clear(root)
	for _, inst in root:GetDescendants() do clear(inst) end
end

-- Repaint only objects bound by this module; accepts "dark" or "light".
function Theme.setMode(mode: string)
	if (mode ~= "dark" and mode ~= "light") or mode == Theme.mode then return end
	Theme.mode = mode
	current = palettes[mode]
	for inst, record in bound do if inst.Parent then repaint(inst, record) end end
	for cb in listeners do task.spawn(cb) end
end

return Theme

