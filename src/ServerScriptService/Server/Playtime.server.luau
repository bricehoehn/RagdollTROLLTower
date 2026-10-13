-- Playtime (server): when each player joined this server (player attribute JoinedAt, server time). The playtime
-- hall's walls open for them GameConfig.Playtime.Unlocks seconds after it (StarterPlayerScripts/Playtime.local.luau).
-- Studio: DevPlaytime = n seconds (Workspace attribute, Server) moves everyone's JoinedAt n seconds earlier.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function joined(player: Player)
	if player:GetAttribute("JoinedAt") == nil then
		player:SetAttribute("JoinedAt", workspace:GetServerTimeNow())
	end
end

Players.PlayerAdded:Connect(joined)
for _, player in Players:GetPlayers() do
	joined(player)
end

if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevPlaytime"):Connect(function()
		local seconds = workspace:GetAttribute("DevPlaytime")
		if typeof(seconds) ~= "number" then
			return
		end
		workspace:SetAttribute("DevPlaytime", nil)
		for _, player in Players:GetPlayers() do
			player:SetAttribute("JoinedAt", (player:GetAttribute("JoinedAt") or workspace:GetServerTimeNow()) - seconds)
		end
	end)
end
