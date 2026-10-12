--!strict
-- FredokaOne words with the original ink outline, limited to an explicit package-owned root.
-- Emoji-only labels and deliberate coloured contextual strokes retain their own style.
local UiStyle = require(script.Parent:WaitForChild("UiStyle"))
local TextStyle = {}
local SCALED_THICKNESS = 0.06
local roots: { [Instance]: any } = {}
local watched: { [Instance]: any } = {}

local function isText(i: Instance): boolean
	return i:IsA("TextLabel") or i:IsA("TextButton") or i:IsA("TextBox")
end
local function outlineOf(t: Instance): UIStroke?
	for _, c in t:GetChildren() do
		if c:IsA("UIStroke") and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then return c end
	end
	return nil
end
local function isEffect(s: UIStroke): boolean
	if s:GetAttribute("TextStyle") then return false end
	return math.max(s.Color.R, s.Color.G, s.Color.B) > 0.25
end
local function studSized(t: Instance): boolean
	local bb = t:FindFirstAncestorWhichIsA("BillboardGui")
	return bb ~= nil and (bb.Size.X.Scale > 0 or bb.Size.Y.Scale > 0)
end
local function contains(root: Instance, node: Instance): boolean
	return node == root or node:IsDescendantOf(root)
end

local function watch(root: Instance, t: any)
	if watched[t] then return end
	local active = true
	local hasOutline = false
	local conns: { RBXScriptConnection } = {}
	local ownedStroke: UIStroke? = nil
	local function apply()
		if not active then return end
		local s = outlineOf(t)
		if t:GetAttribute("NoOutline") then
			if s and s:GetAttribute("TextStyle") then s.Enabled = false end
			hasOutline = false
			return
		end
		if s and isEffect(s) then hasOutline = false; return end
		local hasWords = string.find(t.Text, "%w") ~= nil
		if not hasWords then
			if s and s:GetAttribute("TextStyle") then s.Enabled = false end
			hasOutline = false
			return
		end
		if t.Font ~= Enum.Font.FredokaOne then t.Font = Enum.Font.FredokaOne end
		UiStyle.textOutline(t)
		local stroke = outlineOf(t) :: UIStroke
		if not s then ownedStroke = stroke end
		stroke.Enabled = t:GetAttribute("ThRing") ~= false
		stroke.StrokeSizingMode = if studSized(t) then Enum.StrokeSizingMode.ScaledSize else Enum.StrokeSizingMode.FixedSize
		stroke.Thickness = if studSized(t) then SCALED_THICKNESS else UiStyle.TEXT_OUTLINE
		stroke.Transparency = t.TextTransparency
		hasOutline = true
	end
	local function destroy()
		if not active then return end
		active = false
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		if ownedStroke then ownedStroke:Destroy(); ownedStroke = nil end
		watched[t] = nil
	end
	local function bind(signal: RBXScriptSignal, callback: any) table.insert(conns, signal:Connect(callback)) end
	watched[t] = { root = root, destroy = destroy }
	apply()
	bind(t:GetPropertyChangedSignal("Text"), apply)
	bind(t:GetAttributeChangedSignal("NoOutline"), apply)
	bind(t:GetAttributeChangedSignal("ThRing"), apply)
	bind(t:GetPropertyChangedSignal("TextTransparency"), function()
		local s = hasOutline and outlineOf(t)
		if s then s.Transparency = t.TextTransparency end
	end)
	bind(t:GetPropertyChangedSignal("TextStrokeTransparency"), function()
		if hasOutline and t.TextStrokeTransparency < 1 then t.TextStrokeTransparency = 1 end
	end)
	bind(t.Destroying, destroy)
end

function TextStyle.start(root: Instance): any
	assert(typeof(root) == "Instance", "TextStyle.start requires an explicit UI root")
	if roots[root] then return roots[root] end
	local controller = {}
	local active = true
	local conns: { RBXScriptConnection } = {}
	local function bindText(node: Instance)
		if active and contains(root, node) and isText(node) then watch(root, node) end
	end
	function controller:Destroy()
		if not active then return end
		active = false
		for _, c in conns do c:Disconnect() end
		table.clear(conns)
		local pending = {}
		for _, record in watched do if record.root == root then table.insert(pending, record.destroy) end end
		for _, destroy in pending do destroy() end
		roots[root] = nil
	end
	roots[root] = controller
	bindText(root)
	for _, node in root:GetDescendants() do bindText(node) end
	table.insert(conns, root.DescendantAdded:Connect(function(node) task.defer(bindText, node) end))
	table.insert(conns, root.DescendantRemoving:Connect(function(node)
		local record = watched[node]
		if record and record.root == root then record.destroy() end
	end))
	table.insert(conns, root.Destroying:Connect(function() controller:Destroy() end))
	return controller
end

return TextStyle
