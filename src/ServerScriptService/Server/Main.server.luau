-- Server entry for the troll gameplay: ragdolls (falls), the Trolls count, grab / carry / throw, and Studio test tools.
-- (The obby pieces and the item pedestals run as their own Scripts: Obby.server.luau, Shop.server.luau.)
local Server = script.Parent

require(Server.Ragdolls).Start()
require(Server.Trolls).Start()
require(Server.Carry).Start()
require(Server.DevTools).Start() -- Studio only
