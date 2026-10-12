--!strict
-- Midnight window motion: 80% -> 103% -> 100%, with content revealed after the shell lands.
-- Content may live in a sibling layer, keeping expensive scrolling layouts out of every scale update.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))

local WindowMotion = {}
local M = WindowMotion
M.OPEN_FROM, M.OPEN_PEAK, M.OPEN_RISE, M.OPEN_SETTLE = 0.8, 1.03, 0.17, 0.09
M.OPEN_SHELL_FROM, M.OPEN_SHELL_FADE = 0.5, 0.12
M.OPEN_REVEAL, M.OPEN_FADE = 0.22, 0.12
M.CLOSE_COVER, M.CLOSE_SWELL_AT, M.CLOSE_FADE = M.OPEN_FADE, 0.08, 0.14
M.OPEN_TIME = M.OPEN_REVEAL + M.OPEN_FADE
M.CLOSE_TIME = M.CLOSE_SWELL_AT + M.OPEN_SETTLE + M.OPEN_RISE
M.BLUR_SIZE, M.BLUR_QUICK = 12, 0.2

function WindowMotion.openScale(t: number): number
	t = math.max(t, 0)
	if t < M.OPEN_RISE then
		local k = t / M.OPEN_RISE
		return M.OPEN_FROM + (M.OPEN_PEAK - M.OPEN_FROM) * (1 - (1 - k) ^ 3)
	end
	local k = math.clamp((t - M.OPEN_RISE) / M.OPEN_SETTLE, 0, 1)
	return M.OPEN_PEAK + (1 - M.OPEN_PEAK) * (1 - math.cos(math.pi * k)) / 2
end

function WindowMotion.closeScale(t: number): number
	if t < M.CLOSE_SWELL_AT then return 1 end
	if t < M.CLOSE_SWELL_AT + M.OPEN_SETTLE then
		local k = (t - M.CLOSE_SWELL_AT) / M.OPEN_SETTLE
		return 1 + (M.OPEN_PEAK - 1) * (1 - math.cos(math.pi * k)) / 2
	end
	local k = math.clamp((t - M.CLOSE_SWELL_AT - M.OPEN_SETTLE) / M.OPEN_RISE, 0, 1)
	return M.OPEN_PEAK - (M.OPEN_PEAK - M.OPEN_FROM) * k * k * k
end

export type Part = { o: Instance, p: string, rest: number, last: number? }
function WindowMotion.parts(root: Instance, skip: { Instance }?, into: { Part }?): { Part }
	local parts: { Part } = into or {}
	local function add(o: Instance, prop: string, value: number)
		if value < 1 then table.insert(parts, { o = o, p = prop, rest = value, last = nil }) end
	end
	local function visit(o: Instance)
		if skip and table.find(skip, o) then return end
		if o:IsA("GuiObject") then
			add(o, "BackgroundTransparency", o.BackgroundTransparency)
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				add(o, "TextTransparency", (o :: any).TextTransparency)
				add(o, "TextStrokeTransparency", (o :: any).TextStrokeTransparency)
			end
			if o:IsA("ImageLabel") or o:IsA("ImageButton") or o:IsA("ViewportFrame") then add(o, "ImageTransparency", (o :: any).ImageTransparency) end
			if o:IsA("ScrollingFrame") then add(o, "ScrollBarImageTransparency", o.ScrollBarImageTransparency) end
		elseif o:IsA("UIStroke") then
			add(o, "Transparency", o.Transparency)
		end
		for _, c in o:GetChildren() do visit(c) end
	end
	visit(root)
	return parts
end

function WindowMotion.fade(parts: { Part }, left: number)
	left = math.clamp(left, 0, 1)
	for _, e in parts do
		local o = e.o :: any
		if e.last and math.abs(o[e.p] - e.last) > 0.002 then e.rest = o[e.p] end
		o[e.p] = e.rest + (1 - e.rest) * left
		e.last = o[e.p]
	end
end

function WindowMotion.restore(parts: { Part })
	for _, e in parts do
		local o = e.o :: any
		if not (e.last and math.abs(o[e.p] - e.last) > 0.002) then o[e.p] = e.rest end
	end
	table.clear(parts)
end

export type Motion = {
	open: () -> (), close: (done: () -> ()) -> (), stop: () -> (),
	closing: () -> boolean, destroy: () -> (), refreshCover: () -> (),
}

function WindowMotion.new(window: GuiObject, contents: { GuiObject }, cover: { top: number, bottom: number }?, onReveal: (() -> ())?, shadow: GuiObject?): Motion
	local oldScale = window:FindFirstChild("Motion")
	local scale = if oldScale and oldScale:IsA("UIScale") then oldScale else UiStyle.new("UIScale", { Name = "Motion", Parent = window }) :: UIScale
	local sheet: Frame? = nil
	local sheetScale: UIScale? = nil
	if cover then
		local z = window.ZIndex + 2
		for _, content in contents do z = math.max(z, content.ZIndex + 1) end
		sheet = UiStyle.new("Frame", {
			Name = "MotionCover", Size = window.Size, Position = window.Position, AnchorPoint = window.AnchorPoint,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			Visible = false, Active = true, ZIndex = z, Parent = window.Parent,
		})
		local corner = window:FindFirstChildOfClass("UICorner")
		if corner then UiStyle.new("UICorner", { CornerRadius = corner.CornerRadius, Parent = sheet }) end
		UiStyle.new("UIGradient", { Rotation = 90, Parent = sheet })
		sheetScale = UiStyle.new("UIScale", { Name = "Motion", Parent = sheet })
	end
	local function placeSheet()
		local f = sheet
		if not (f and cover) then return end
		f.Size, f.Position, f.AnchorPoint = window.Size, window.Position, window.AnchorPoint
		local g = f:FindFirstChildOfClass("UIGradient") :: UIGradient
		local own = window:FindFirstChildOfClass("UIGradient")
		f.BackgroundColor3 = window.BackgroundColor3
		if own then g.Color, g.Rotation = own.Color, own.Rotation end
		local h = math.max(window.Size.Y.Offset, cover.top + cover.bottom + 10)
		local top = math.clamp(cover.top / h, 0.001, 0.97)
		local bottom = math.clamp((h - cover.bottom) / h, top + 0.006, 0.999)
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(top, 1),
			NumberSequenceKeypoint.new(top + 0.002, 0), NumberSequenceKeypoint.new(bottom - 0.002, 0),
			NumberSequenceKeypoint.new(bottom, 1), NumberSequenceKeypoint.new(1, 1),
		})
	end
	local skip: { Instance } = {}
	for _, content in contents do table.insert(skip, content) end
	if sheet then table.insert(skip, sheet) end
	local state: string? = nil
	local conn: RBXScriptConnection? = nil
	local shell: { Part }, inner: { Part } = {}, {}
	local hidden: { GuiObject } = {}
	local stopCaps: (() -> ())? = nil
	local onDone: (() -> ())? = nil
	local destroyed, generation = false, 0
	local destroyConnection: RBXScriptConnection? = nil
	local function showContents()
		for _, content in hidden do if content.Parent then content.Visible = true end end
		table.clear(hidden)
	end
	local function hideContents()
		for _, content in contents do
			if content.Visible then content.Visible = false; table.insert(hidden, content) end
		end
	end
	local function sync()
		if sheetScale then sheetScale.Scale = scale.Scale end
		UiStyle.syncShadow(window)
	end
	local function settle()
		generation += 1
		if conn then conn:Disconnect(); conn = nil end
		state, onDone = nil, nil
		scale.Scale = 1
		WindowMotion.restore(shell)
		WindowMotion.restore(inner)
		showContents()
		if sheet then sheet.Visible = false end
		if stopCaps then local stop = stopCaps; stopCaps = nil; stop() end
		sync()
	end
	local function getShell()
		WindowMotion.parts(window, skip, shell)
		if shadow then WindowMotion.parts(shadow, nil, shell) end
	end
	local function open()
		if destroyed then return end
		settle()
		local token = generation
		state = "opening"
		stopCaps = UiStyle.capsFollow(scale, window, 1, skip)
		scale.Scale = M.OPEN_FROM
		getShell()
		WindowMotion.fade(shell, M.OPEN_SHELL_FROM)
		if sheet then hideContents() else
			for _, content in contents do WindowMotion.parts(content, nil, inner) end
			WindowMotion.fade(inner, 1)
		end
		sync()
		local elapsed, revealed = 0, false
		conn = RunService.RenderStepped:Connect(function(dt)
			if destroyed or token ~= generation then return end
			elapsed += dt
			scale.Scale = WindowMotion.openScale(elapsed)
			local f = math.clamp(elapsed / M.OPEN_SHELL_FADE, 0, 1)
			WindowMotion.fade(shell, M.OPEN_SHELL_FROM * (1 - f) ^ 2)
			if elapsed >= M.OPEN_REVEAL then
				local k = math.clamp((elapsed - M.OPEN_REVEAL) / M.OPEN_FADE, 0, 1)
				if sheet then
					if not revealed then showContents(); placeSheet(); sheet.Visible = true end
					sheet.BackgroundTransparency = 1 - (1 - k) ^ 2
				else WindowMotion.fade(inner, (1 - k) ^ 2) end
				if not revealed then
					revealed = true
					if onReveal then onReveal() end
					if destroyed or token ~= generation then return end
				end
			end
			sync()
			if elapsed >= M.OPEN_TIME then settle() end
		end)
	end
	local function close(done: () -> ())
		if destroyed then return end
		if state == "closing" then onDone = done; return end
		settle()
		local token = generation
		state, onDone = "closing", done
		stopCaps = UiStyle.capsFollow(scale, window, 1, skip)
		if sheet then placeSheet(); sheet.BackgroundTransparency = 1; sheet.Visible = true else
			for _, content in contents do WindowMotion.parts(content, nil, inner) end
		end
		local elapsed, swapped = 0, false
		conn = RunService.RenderStepped:Connect(function(dt)
			if destroyed or token ~= generation then return end
			elapsed += dt
			if not swapped then
				local k = math.clamp(elapsed / M.CLOSE_COVER, 0, 1)
				if sheet then sheet.BackgroundTransparency = 1 - k * k else WindowMotion.fade(inner, k * k) end
				if k >= 1 then
					swapped = true
					if sheet then hideContents(); sheet.Visible = false end
					getShell()
				end
			end
			scale.Scale = WindowMotion.closeScale(elapsed)
			if swapped then
				local f = math.clamp((elapsed - (M.CLOSE_TIME - M.CLOSE_FADE)) / M.CLOSE_FADE, 0, 1)
				WindowMotion.fade(shell, f * f)
			end
			sync()
			if elapsed >= M.CLOSE_TIME then
				local callback = onDone
				-- Disconnect and restore before user code can reopen or destroy the window.
				settle()
				if callback then callback() end
			end
		end)
	end
	local function destroy()
		if destroyed then return end
		destroyed = true
		settle()
		if destroyConnection then destroyConnection:Disconnect(); destroyConnection = nil end
		if sheet then sheet:Destroy(); sheet = nil end
		scale:Destroy()
	end
	destroyConnection = window.Destroying:Connect(destroy)
	return { open = open, close = close, stop = settle, closing = function() return state == "closing" end, destroy = destroy, refreshCover = placeSheet }
end

-- One lazy controller per UI mount. Require creates no effects or connections in Lighting.
-- Owners are arbitrary keys. Deferred arbitration prevents a blur dip when windows switch in one frame.
function WindowMotion.newBlur(name: string?): any
	local effect: BlurEffect? = nil
	local tween: Tween? = nil
	local completed: RBXScriptConnection? = nil
	local wants: { [any]: boolean } = {}
	local dead, queued = false, false
	local duration, generation = M.BLUR_QUICK, 0
	local function cancel()
		if completed then completed:Disconnect(); completed = nil end
		if tween then tween:Cancel(); tween = nil end
	end
	local function apply()
		queued = false
		if dead then return end
		local target = if next(wants) then M.BLUR_SIZE else 0
		if not effect and target == 0 then return end
		if not effect then
			effect = Instance.new("BlurEffect")
			effect.Name, effect.Size = name or "RBLX_UI_Blur", 0
			effect.Parent = Lighting
		end
		cancel()
		generation += 1
		local token, current = generation, effect :: BlurEffect
		if duration <= 0 then
			current.Size = target
			if target == 0 then current:Destroy(); effect = nil end
			return
		end
		tween = TweenService:Create(current, TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Size = target })
		completed = tween.Completed:Connect(function(playback)
			if token ~= generation or dead or playback ~= Enum.PlaybackState.Completed then return end
			if completed then completed:Disconnect(); completed = nil end
			tween = nil
			if target == 0 then current:Destroy(); effect = nil end
		end)
		tween:Play()
	end
	local controller = {}
	function controller:Set(owner: any, on: boolean, seconds: number?)
		if dead or (wants[owner] == true) == on then return end
		wants[owner] = if on then true else nil
		duration = math.max(seconds or M.BLUR_QUICK, 0)
		if not queued then queued = true; task.defer(apply) end
	end
	function controller:Destroy()
		if dead then return end
		dead = true
		generation += 1
		cancel()
		table.clear(wants)
		if effect then effect:Destroy(); effect = nil end
	end
	return controller
end

return WindowMotion
