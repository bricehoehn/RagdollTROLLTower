-- The Playtime column in Roblox's player list (leaderstats): time in this server, like the reference game.
-- Lost on leave; nothing is saved.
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

local function onPlayer(player: Player)
	joined[player] = os.clock()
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
		while true do
			task.wait(1)
			for player, start in joined do
				local stats = player:FindFirstChild("leaderstats")
				local value = stats and stats:FindFirstChild("Playtime")
				if value then
					value.Value = format(math.floor(os.clock() - start))
				end
			end
		end
	end)
end

return Playtime
