-- Two global leaderboards on the lobby's south wall, above the store: TOP THROWERS (saved Throws) and MOST WINS
-- (saved Wins: times reached the top). OrderedDataStores Throws_v1 / Wins_v1 (Studio: Studio_ prefix); every
-- REFRESH seconds the server writes its players' values, then reads the top 10. Without DataStore access (Studio)
-- the boards show this server's players instead.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local MapConfig = require(script.Parent.Map.MapConfig)
local Make = require(script.Parent.Map.Make)

local Leaderboards = {}

local REFRESH = 90
local PREFIX = if RunService:IsStudio() then "Studio_" else ""
local BOARDS = {
	{ Title = "TOP THROWERS", Attribute = "Throws", Store = "Throws_v1", X = -30, Color = Color3.fromRGB(255, 120, 200) },
	{ Title = "MOST WINS", Attribute = "Wins", Store = "Wins_v1", X = 30, Color = Color3.fromRGB(255, 210, 70) },
}

local names: { [number]: string } = {}

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.DisplayName
		return player.DisplayName
	end
	local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok and name then name else "?"
	return names[userId]
end

local function label(parent: Instance, text: string, color: Color3, pos: UDim2, size: UDim2, align: Enum.TextXAlignment?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = l
	return l
end

local function build(spec, parent: Instance): { TextLabel }
	local face = MapConfig.INNER_HALF - MapConfig.SKIN
	local pos = Vector3.new(spec.X, MapConfig.LOBBY_TOP + 26, face - 0.35)
	local board = Make.part({
		Name = spec.Title,
		Size = Vector3.new(22, 13, 0.4),
		CFrame = CFrame.lookAt(pos, pos - Vector3.zAxis),
		Parent = parent,
		Studs = false,
		Material = Enum.Material.SmoothPlastic,
		Color = Color3.fromRGB(40, 40, 60),
	})
	Make.part({
		Name = spec.Title .. " Frame",
		Size = Vector3.new(23.6, 14.6, 0.3),
		CFrame = board.CFrame * CFrame.new(0, 0, 0.25),
		Parent = parent,
		Studs = false,
		Material = Enum.Material.Neon,
		Color = spec.Color,
	})
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = board
	label(gui, spec.Title, spec.Color, UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.16))
	local rows = {}
	for i = 1, 10 do
		local y = 0.2 + (i - 1) * 0.078
		local medal = if i == 1 then Color3.fromRGB(255, 215, 80) elseif i == 2 then Color3.fromRGB(220, 220, 235) elseif i == 3 then Color3.fromRGB(230, 160, 100) else Color3.new(1, 1, 1)
		rows[i] = label(gui, "", medal, UDim2.fromScale(0.06, y), UDim2.fromScale(0.88, 0.07), Enum.TextXAlignment.Left)
	end
	return rows
end

local function show(rows: { TextLabel }, entries: { { name: string, value: number } })
	for i, row in rows do
		local entry = entries[i]
		row.Text = if entry then string.format("#%d  %s  -  %d", i, entry.name, entry.value) else ""
	end
end

local function localEntries(attribute: string): { { name: string, value: number } }
	local list = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, { name = player.DisplayName, value = player:GetAttribute(attribute) or 0 })
	end
	table.sort(list, function(a, b)
		return a.value > b.value
	end)
	return list
end

function Leaderboards.Start(root: Instance)
	local lobby = root:FindFirstChild("Lobby") or root
	local boards = {}
	for i, spec in BOARDS do
		local ok, store = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, PREFIX .. spec.Store)
		boards[i] = { spec = spec, rows = build(spec, lobby), store = if ok then store else nil, written = {} }
	end
	task.spawn(function()
		while true do
			for _, b in boards do
				local entries = nil
				if b.store then
					for _, player in Players:GetPlayers() do
						local value = player:GetAttribute(b.spec.Attribute)
						if player:GetAttribute("DataLoaded") and typeof(value) == "number" and value > 0 and b.written[player.UserId] ~= value then
							local ok = pcall(b.store.SetAsync, b.store, tostring(player.UserId), math.floor(value))
							if ok then
								b.written[player.UserId] = value
							end
						end
					end
					local ok, pages = pcall(b.store.GetSortedAsync, b.store, false, 10)
					if ok and pages then
						entries = {}
						for _, item in pages:GetCurrentPage() do
							table.insert(entries, { name = nameOf(tonumber(item.key) or 0), value = item.value })
						end
					elseif string.find(tostring(pages), "API access") or string.find(tostring(pages), "StudioAccessToApisNotAllowed") or string.find(tostring(pages), "not allowed") then
						b.store = nil -- Studio without API access: this server's players from now on
					end -- any other error (throttling, an outage): this server's players this time, try again next time
				end
				show(b.rows, entries or localEntries(b.spec.Attribute))
			end
			task.wait(if boards[1].store then REFRESH else 5)
		end
	end)
end

return Leaderboards
