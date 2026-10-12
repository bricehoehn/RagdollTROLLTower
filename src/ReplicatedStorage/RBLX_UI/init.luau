--!strict
-- RBLX_UI / Midnight 1.0.0. Require from a LocalScript; every dependency is inside this ModuleScript.
local Players = game:GetService("Players")
local UiStyle = require(script.UiStyle)
local UiFx = require(script.UiFx)
local TextStyle = require(script.TextStyle)
local Theme = require(script.Theme)
local Icons = require(script.Icons)
local Components = require(script.Components)
local Window = require(script.Window)
local Toasts = require(script.Toasts)
local Prompts = require(script.Prompts)
local Scope = require(script.Scope)

local UI = { Version = "1.0.0", Style = UiStyle, Theme = Theme, Icons = Icons,
	Motion = require(script.WindowMotion), Components = Components }
local attached: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

-- Style an existing ScreenGui explicitly. This only watches the supplied root.
-- Destroy releases listeners; it does not destroy the caller's ScreenGui.
function UI.Attach(root: Instance): any
	assert(typeof(root) == "Instance", "Attach requires a UI root")
	if attached[root] then return attached[root] end
	for other in attached do
		assert(not root:IsDescendantOf(other) and not other:IsDescendantOf(root),
			"Attach roots cannot overlap; attach the outermost UI root once")
	end
	local scope = Scope.new(root)
	attached[root] = scope
	scope:Add(function() attached[root] = nil end)
	scope:Add(function() Theme.unbind(root) end)
	scope:Add(UiStyle.start(root))
	scope:Add(TextStyle.start(root))
	scope:Add(UiFx.start(root))
	return scope
end

function UI.ConfigureAssets(options: any)
	assert(type(options) == "table", "ConfigureAssets requires a table")
	if options.Icons then Icons.configure(options.Icons) end
	if options.Sounds then UiFx.configureAudio(options.Sounds) end
end

function UI.SetEnabled(button: GuiButton, enabled: boolean) Components.SetEnabled(button, enabled) end

function UI.new(options: any?): any
	local o = options or {}
	local parent = o.Parent
	if not parent then
		local player = Players.LocalPlayer
		assert(player, "RBLX_UI.new must run on the client (use a LocalScript)")
		parent = player:WaitForChild("PlayerGui")
	end
	local name = o.Name or "RBLX_UI"
	assert(not parent:FindFirstChild(name), "A UI named " .. name .. " already exists; destroy it or choose a different Name")
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = o.DisplayOrder or 50
	gui:SetAttribute("RBLX_UI", true)
	gui.Parent = parent
	local scope = Scope.new(gui)
	local destroyed = false
	local windows: { any } = {}
	local toastController: any = nil
	local promptsController: any = nil
	local app: any = { Gui = gui, Style = UiStyle, Theme = Theme, Icons = Icons, Version = UI.Version }
	scope:Add(function() destroyed = true; table.clear(windows) end)
	scope:Add(UI.Attach(gui))
	local function alive() assert(not destroyed, "This RBLX_UI app has been destroyed") end
	local function owned(target: Instance)
		alive()
		assert(target == gui or target:IsDescendantOf(gui), "Create controls inside app.Gui or a window's Content")
	end
	function app:Window(config: any?): any
		alive()
		local win = Window.new(gui, config or {})
		table.insert(windows, win)
		scope:Add(win)
		win.Root.Destroying:Connect(function()
			local index = table.find(windows, win)
			if index then table.remove(windows, index) end
			scope:Remove(win)
		end)
		return win
	end
	function app:HasOpenWindow(): boolean
		if destroyed then return false end
		for _, win in windows do if win:IsOpen() then return true end end
		return false
	end
	function app:Notify(config: any): any
		alive()
		if not toastController then toastController = Toasts.new(gui); scope:Add(toastController) end
		return toastController:Show(if type(config) == "string" then { Text = config } else config)
	end
	function app:ClearNotifications() if toastController then toastController:Clear() end end
	function app:SetTheme(mode: string) alive(); Theme.setMode(mode) end
	function app:SetScale(scale: number) alive(); UiStyle.setUserScale(scale) end
	function app:SetMuted(muted: boolean) alive(); UiFx.setMuted(muted) end
	function app:PlaySound(kind: string) alive(); UiFx.play(kind) end
	function app:SetEnabled(button: GuiButton, enabled: boolean)
		owned(button)
		Components.SetEnabled(button, enabled)
	end
	function app:EnablePrompts(config: any?): any
		alive()
		if promptsController then promptsController:Destroy(); scope:Remove(promptsController) end
		local settings = table.clone(config or {})
		local blocked = settings.IsBlocked
		settings.IsBlocked = function() return self:HasOpenWindow() or (blocked and blocked()) or false end
		promptsController = Prompts.start(settings)
		scope:Add(promptsController)
		return promptsController
	end
	for _, componentName in { "Button", "Label", "List", "Card", "Toggle", "Slider", "Input", "Tabs", "Progress" } do
		app[componentName] = function(_self: any, target: Instance, config: any?): any
			owned(target)
			local control = (Components :: any)[componentName](target, config)
			if typeof(control) ~= "Instance" then
				scope:Add(control)
				control.Root.Destroying:Connect(function() scope:Remove(control) end)
			end
			return control
		end
	end
	function app:Destroy()
		if destroyed then return end
		scope:Destroy()
		gui:Destroy()
	end
	if o.Theme then Theme.setMode(o.Theme) end
	if o.Scale then UiStyle.setUserScale(o.Scale) end
	if o.Muted ~= nil then UiFx.setMuted(o.Muted) end
	return app
end

UI.Mount = UI.new
return UI
