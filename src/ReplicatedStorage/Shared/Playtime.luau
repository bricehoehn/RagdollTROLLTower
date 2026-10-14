-- The playtime hall's walls for one player (Workspace.Base.PlaytimeRoom.Walls: the blocker of wall n has Step n and
-- opens room n, whose pedestal is PlaytimePedestal<n>). Wall n opens GameConfig.Playtime.Unlocks[n] seconds after the
-- player joined this server (player attribute JoinedAt, server time), or sooner when it was skipped (player attribute
-- PlaytimeSkipped = the last wall opened early: the R$ button or a rewarded ad). Only the server sets those
-- (Server/Playtime.server.luau); the server checks a Take with this (Server/Shop.server.luau: a body carried or thrown
-- past a closed wall can't take that room's item), each client opens the walls on its own screen (Playtime.local).
local CollectionService = game:GetService("CollectionService")

local GameConfig = require(script.Parent.GameConfig)

local UNLOCKS = GameConfig.Playtime.Unlocks

local Playtime = {}

-- seconds until wall `step` opens by playtime (0 or less: open by now); math.huge before JoinedAt is known
function Playtime.timeLeft(player: Player, step: number): number
	local joined = player:GetAttribute("JoinedAt")
	local unlock = UNLOCKS[step]
	if typeof(joined) ~= "number" or not unlock then
		return math.huge
	end
	return joined + unlock - workspace:GetServerTimeNow()
end

function Playtime.isOpen(player: Player, step: number): boolean
	local skipped = player:GetAttribute("PlaytimeSkipped")
	return (typeof(skipped) == "number" and skipped >= step) or Playtime.timeLeft(player, step) <= 0
end

-- the first wall still closed for `player` (nil: every wall is open)
function Playtime.nextClosed(player: Player): number?
	for step in UNLOCKS do
		if not Playtime.isOpen(player, step) then
			return step
		end
	end
	return nil
end

-- the item key on room `step`'s pedestal (nil: nothing there yet)
function Playtime.itemFor(step: number): string?
	for _, pedestal in CollectionService:GetTagged("ItemPedestal") do
		if pedestal.Name == "PlaytimePedestal" .. step then
			local key = pedestal:GetAttribute("Item")
			return if typeof(key) == "string" then key else nil
		end
	end
	return nil
end

function Playtime.clock(seconds: number): string
	if seconds == math.huge then
		return "-:--"
	end
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

return Playtime
