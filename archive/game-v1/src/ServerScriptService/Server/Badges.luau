-- Badges. Brice creates each badge in Creator Hub (Engagement > Badges) and pastes its Id here; 0 = not created yet
-- (skipped). Each one is awarded when its player attribute condition first holds.
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local Badges = {}

Badges.List = {
	{ Id = 0, Name = "Welcome to the Tower", When = function(_p: Player)
		return true
	end },
	{ Id = 0, Name = "First Throw", When = function(p: Player)
		return (p:GetAttribute("Throws") or 0) >= 1
	end },
	{ Id = 0, Name = "100 Throws", When = function(p: Player)
		return (p:GetAttribute("Throws") or 0) >= 100
	end },
	{ Id = 0, Name = "Halfway Up (Floor 10)", When = function(p: Player)
		return (p:GetAttribute("BestFloorEver") or 0) >= 10
	end },
	{ Id = 0, Name = "Reached the Top", When = function(p: Player)
		return (p:GetAttribute("Wins") or 0) >= 1
	end },
	{ Id = 0, Name = "Lava Runner", When = function(p: Player)
		return (p:GetAttribute("RunWins") or 0) >= 1
	end },
}

local given: { [Player]: { [number]: boolean } } = {}

local function check(player: Player)
	if not player:GetAttribute("DataLoaded") then
		return
	end
	local mine = given[player]
	if not mine then
		mine = {}
		given[player] = mine
	end
	for _, badge in Badges.List do
		if badge.Id ~= 0 and not mine[badge.Id] and badge.When(player) then
			mine[badge.Id] = true
			task.spawn(function()
				local ok, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, badge.Id)
				if ok and not has then
					pcall(BadgeService.AwardBadge, BadgeService, player.UserId, badge.Id)
				end
			end)
		end
	end
end

function Badges.Start()
	Players.PlayerRemoving:Connect(function(player)
		given[player] = nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				check(player)
			end
			task.wait(3)
		end
	end)
end

return Badges
