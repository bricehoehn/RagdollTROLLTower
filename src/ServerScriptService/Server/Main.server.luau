-- Server entry for the troll gameplay: ragdolls (falls), the Trolls count, grab / carry / throw, saved escapes and
-- Studio test tools.
-- (The obby pieces and the item pedestals run as their own Scripts: Obby.server.luau, Shop.server.luau.)
local Server = script.Parent

require(Server.Ragdolls).Start()
require(Server.Trolls).Start()
require(Server.Carry).Start()
require(Server.Saves).start() -- (saved escapes and the Starter Pack's once-ever escapes; after Carry sets Escapes)
require(Server.DevTools).Start() -- Studio only
require(Server.Analytics).Start() -- (funnels, journeys, custom events: Creator Hub > Analytics; Studio only logs them)
