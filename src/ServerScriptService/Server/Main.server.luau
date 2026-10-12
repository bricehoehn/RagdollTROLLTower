-- Server entry: build the map, then start everything that runs on it.
local Server = script.Parent

-- the place's template baseplate and spawn would sit inside the lava; drop them for this server run
for _, name in { "Baseplate", "SpawnLocation" } do
	local template = workspace:FindFirstChild(name)
	if template then
		template:Destroy()
	end
end

require(Server.Data).Start() -- first: saved values become player attributes
local root = require(Server.Map.MapBuilder).Build({ Lighting = true })
require(Server.Mechanisms).Start(root)
require(Server.Ragdolls).Start()
require(Server.Carry).Start()
require(Server.Items).Start()
require(Server.Store).Start()
require(Server.Progress).Start(root)
require(Server.Playtime).Start()
require(Server.Rewards).Start()
require(Server.Admin).Start()
require(Server.Outfits).Start()
require(Server.Leaderboards).Start(root)
require(Server.Badges).Start()
require(Server.DevTools).Start() -- Studio only
