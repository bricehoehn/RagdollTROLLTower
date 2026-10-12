-- The Playtime column in Roblox's player list (leaderstats): time in this server, like the reference game; lost on
-- leave. Player attributes: JoinedAt (server time, for client countdowns), PlaytimeBonus (seconds skipped with the
-- SkipPlaytime product / a rewarded ad: playtime rewards come that much sooner), PlaytimeTotal (saved, all sessions).
local Players = game:GetService("Players")

local Playtime = {}

local joined: { [Player]: number } = {}

local function format(seconds: number): string
	local h = seconds // 3600
	local m = seconds // 60 % 60
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

-- seconds played in this server
function Playtime.session(player: Player): number
	local start = joined[player]
	return if start then os.clock() - start else 0
end

local function onPlayer(player: Player)
	joined[player] = os.clock()
	player:SetAttribute("JoinedAt", workspace:GetServerTimeNow())
	player:SetAttribute("PlaytimeBonus", 0)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local value = Instance.new("StringValue")
	value.Name = "Playtime"
	value.Value = format(0)
	value.Parent = stats
	stats.Parent = player
end

function Playtime.Start()
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		joined[player] = nil
	end)
	task.spawn(function()
		local tick = 0
		while true do
			task.wait(1)
			tick += 1
			for player, start in joined do
				local stats = player:FindFirstChild("leaderstats")
				local value = stats and stats:FindFirstChild("Playtime")
				if value then
					value.Value = format(math.floor(os.clock() - start))
				end
				if tick % 10 == 0 and player:GetAttribute("DataLoaded") then
					player:SetAttribute("PlaytimeTotal", (player:GetAttribute("PlaytimeTotal") or 0) + 10)
				end
			end
		end
	end)
end

return Playtime
