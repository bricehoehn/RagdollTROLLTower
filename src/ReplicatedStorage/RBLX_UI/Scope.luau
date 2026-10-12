--!strict
-- Small lifetime owner used by the optional controls. Destroy is safe to call twice.
local Scope = {}
Scope.__index = Scope

function Scope.new(root: Instance?): any
	local self = setmetatable({ _items = {}, _dead = false }, Scope)
	if root then self:Add(root.Destroying:Connect(function() self:Destroy() end)) end
	return self
end

local function dispose(item: any)
	if typeof(item) == "RBXScriptConnection" then item:Disconnect()
	elseif typeof(item) == "Instance" then item:Destroy()
	elseif type(item) == "function" then item()
	elseif type(item) == "table" and type(item.Destroy) == "function" then item:Destroy() end
end

function Scope:Add(item: any): any
	if self._dead then dispose(item) else table.insert(self._items, item) end
	return item
end

function Scope:Remove(item: any)
	local index = table.find(self._items, item)
	if index then table.remove(self._items, index) end
end

function Scope:Destroy()
	if self._dead then return end
	self._dead = true
	local items = self._items
	self._items = {}
	for i = #items, 1, -1 do
		local ok, err = pcall(dispose, items[i])
		if not ok then warn("RBLX_UI cleanup: " .. tostring(err)) end
	end
end

return Scope
