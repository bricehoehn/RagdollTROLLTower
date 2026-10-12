-- Server entry: build the map, then start everything that runs on it.
local Server = script.Parent

-- the place's template baseplate and spawn would sit inside the lava; drop them for this server run
for _, name in { "Baseplate", "SpawnLocation" } do
	local template = workspace:FindFirstChild(name)
	if template then
		template:Destroy()
	end
end

local root = require(Server.Map.MapBuilder).Build({ Lighting = true })
require(Server.Mechanisms).Start(root)
require(Server.Ragdolls).Start()
require(Server.Carry).Start()
require(Server.Items).Start()
require(Server.Progress).Start(root)
require(Server.Playtime).Start()
require(Server.DevTools).Start() -- Studio only
