--!strict
-- The all-time leaderboard on the lobby's north wall (Brice, 2026-10-15): a red studded TOP TROLLS title, two tabs
-- PLAYTIME / TROLLS (Brice: "be able to lsit it top down by both trolls and time"; each player picks on their own
-- screen, PLAYTIME first), the top GameConfig.Board.Shown (100) players of that list in a list that scrolls (rank,
-- avatar headshot and name on the left, Trolls and Playtime on the right), and under it, fixed, your own row: your place, your playtime and your trolls (Brice: "at the
-- bottom (not bottom of scroll jsut bottom stuck in place) show them, their current time, and their trolls").
-- Server/TrollsBoard.server.luau sends each list's rows (ReplicatedStorage attributes BoardPlaytime / BoardTrolls) and
-- your place on each (player attributes BoardRankPlaytime / BoardRankTrolls); anyone in this server shows their live
-- Trolls and Playtime (their player list columns).
-- Drawn from PlayerGui on the part Workspace.Base.TrollsBoard (tools/studio/build_trolls_board.luau): a SurfaceGui
-- takes scrolling and clicks only there. Left alone for a few seconds the list scrolls itself a row at a time, and at
-- the end goes back to the top on the other tab (gamepads can't point at it).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local StudUI = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StudUI"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local player = Players.LocalPlayer

local W, H = 1300, 900 -- (the part is 26 x 18 studs at 50 px per stud)
local PAD = 20
local TITLE_H = 110
local TABS_H = 70
local HEADER_H = 44
local ROW_H = 80
local ROW_GAP = 6
local MINE_H = 110
local IDLE = 6 -- seconds untouched before the list scrolls itself
local STEP = 1.25 -- seconds between its steps, plus each step's 0.6 s glide (2.5 until 2026-10-16: Brice "make it
-- 1.25", "the animtion adding to it is ok"): ~1.9 s a row, ~3 minutes for 100
local touchedAt = os.clock() -- (the last scroll or click by the player)

local PANEL = Color3.fromRGB(30, 32, 46)
local DIM = Color3.fromRGB(165, 170, 195)
local MEDALS = { Color3.fromRGB(255, 205, 60), Color3.fromRGB(215, 222, 235), Color3.fromRGB(235, 145, 80) }

local function headshot(id: number): string
	return "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
end

local function clock(seconds: number): string
	local t = math.max(0, math.floor(seconds))
	return string.format("%d:%02d:%02d", t // 3600, t // 60 % 60, t % 60)
end

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local count
		s, count = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return s
end

-- a player in this server: their player list columns, live
local function live(id: number): (number?, string?)
	local here = Players:GetPlayerByUserId(id)
	local stats = here and here:FindFirstChild("leaderstats")
	if not stats then
		return nil, nil
	end
	local trolls = stats:FindFirstChild(GameConfig.Trolls.Column)
	local playtime = stats:FindFirstChild("Playtime")
	return if trolls and trolls:IsA("IntValue") then trolls.Value else nil,
		if playtime and playtime:IsA("StringValue") then (playtime.Value:gsub("^0(%d)", "%1")) else nil -- ("08:58:12" in
		-- the player list, for its ranking: "8:58:12" here)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = StudUI.FONT
	l.TextColor3 = StudUI.WHITE
	l.TextSize = 40
	l.TextTruncate = Enum.TextTruncate.AtEnd
	for key, value in props do
		(l :: any)[key] = value
	end
	l.Parent = parent
	return l
end

-- the columns, the same in the header, the rows and your own row
local function columns(parent: GuiObject, size: number, color: Color3?): { [string]: TextLabel }
	local c = color or StudUI.WHITE
	return {
		rank = label(parent, { Name = "Rank", Size = UDim2.new(0, 80, 1, 0), TextSize = size, TextColor3 = c }),
		name = label(parent, {
			Name = "Name",
			Position = UDim2.fromOffset(176, 0),
			Size = UDim2.new(1, -176 - 470, 1, 0),
			TextSize = size,
			TextColor3 = c,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		trolls = label(parent, {
			Name = "Trolls",
			Position = UDim2.new(1, -460, 0, 0),
			Size = UDim2.new(0, 200, 1, 0),
			TextSize = size,
			TextColor3 = c,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),
		time = label(parent, {
			Name = "Playtime",
			Position = UDim2.new(1, -236, 0, 0),
			Size = UDim2.new(0, 216, 1, 0),
			TextSize = size,
			TextColor3 = c,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),
	}
end

local function picture(parent: GuiObject, size: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = "Headshot"
	image.AnchorPoint = Vector2.new(0, 0.5)
	image.Position = UDim2.new(0, 92, 0.5, 0)
	image.Size = UDim2.fromOffset(size, size)
	image.BackgroundColor3 = Color3.fromRGB(70, 74, 98)
	image.BorderSizePixel = 0
	StudUI.round(image, 0.18)
	image.Parent = parent
	return image
end

-- the board ---------------------------------------------------------------------------------------------------------
local gui = Instance.new("SurfaceGui")
gui.Name = "TrollsBoard"
gui.Face = Enum.NormalId.Front
gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
gui.CanvasSize = Vector2.new(W, H)
gui.LightInfluence = 0
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromScale(1, 1)
panel.BackgroundColor3 = PANEL
panel.BorderSizePixel = 0
StudUI.round(panel, 0.05)
panel.Parent = gui
local edge = Instance.new("UIStroke")
edge.Color = Color3.fromRGB(15, 16, 24)
edge.Thickness = 8
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Parent = panel

local titleHolder = Instance.new("Frame")
titleHolder.Name = "Title"
titleHolder.BackgroundTransparency = 1
titleHolder.Position = UDim2.fromOffset(PAD, PAD)
titleHolder.Size = UDim2.new(1, -2 * PAD, 0, TITLE_H)
titleHolder.Parent = panel
StudUI.plate(titleHolder, StudUI.TOAST_RED, (W - 2 * PAD) / TITLE_H, 4)
StudUI.text(titleHolder, "TOP TROLLS", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.9, 0.7),
	ZIndex = 4,
}, 0.1)

-- the tabs: the shown one bright, the other dimmed
local VIEWS = { "Playtime", "Trolls" }
local view = "Playtime"
local tabs: { [string]: Frame } = {}
local show: (string) -> () -- (below)
for i, name in VIEWS do
	local tab = StudUI.bar({
		Name = name,
		Color = if name == "Playtime" then StudUI.TOAST_BLUE else Color3.fromRGB(255, 140, 40),
		Text = if name == "Trolls" then "LIFETIME TROLLS" else string.upper(name), -- (not the $Trolls balance: Brice)
		Aspect = 300 / TABS_H,
		OnClick = function()
			touchedAt = os.clock()
			show(name)
		end,
	})
	tab.AnchorPoint = Vector2.new(if i == 1 then 1 else 0, 0)
	tab.Position = UDim2.new(0.5, if i == 1 then -10 else 10, 0, PAD + TITLE_H + 12)
	tab.Size = UDim2.fromOffset(300, TABS_H)
	tab.ZIndex = 4
	tab.Parent = panel
	local cover = StudUI.cover(tab)
	cover.BackgroundTransparency = 0.45
	tabs[name] = cover
end

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundTransparency = 1
header.Position = UDim2.fromOffset(PAD, PAD + TITLE_H + 12 + TABS_H + 6)
header.Size = UDim2.new(1, -2 * PAD - 16, 0, HEADER_H)
header.Parent = panel
local headerText = columns(header, 30, DIM)
headerText.rank.Text = "#"
headerText.name.Text = "PLAYER"
headerText.trolls.Text = "LIFETIME TROLLS"
-- (wider to the left than its column, same right edge: the name column has room)
headerText.trolls.Position = UDim2.new(1, -560, 0, 0)
headerText.trolls.Size = UDim2.new(0, 300, 1, 0)
headerText.time.Text = "PLAYTIME"

local listTop = PAD + TITLE_H + 12 + TABS_H + 6 + HEADER_H
local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(PAD, listTop)
list.Size = UDim2.new(1, -2 * PAD, 0, H - listTop - MINE_H - 2 * PAD)
list.ScrollBarThickness = 12
list.ScrollBarImageColor3 = DIM
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, ROW_GAP)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local empty = label(list, {
	Name = "Empty",
	Size = UDim2.new(1, 0, 0, ROW_H * 2),
	Text = "Play to get on the board!",
	TextColor3 = DIM,
	TextSize = 38,
})

-- your own row, fixed under the list
local mineHolder = Instance.new("Frame")
mineHolder.Name = "Mine"
mineHolder.BackgroundTransparency = 1
mineHolder.Position = UDim2.new(0, PAD, 1, -PAD - MINE_H)
mineHolder.Size = UDim2.new(1, -2 * PAD, 0, MINE_H)
mineHolder.Parent = panel
StudUI.plate(mineHolder, StudUI.TOAST_GREEN, (W - 2 * PAD) / MINE_H, 4)
local mineRow = Instance.new("Frame")
mineRow.Name = "Row"
mineRow.BackgroundTransparency = 1
mineRow.Size = UDim2.new(1, -16, 1, 0)
mineRow.ZIndex = 4
mineRow.Parent = mineHolder
local mineText: { [string]: TextLabel } = {}
for key, l in columns(mineRow, 46) do
	-- (outlined like every text on a studded plate)
	local props = {
		Name = l.Name,
		AnchorPoint = l.AnchorPoint,
		Position = l.Position + UDim2.fromScale(0, 0.2),
		Size = l.Size - UDim2.fromScale(0, 0.4),
		TextXAlignment = l.TextXAlignment,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	}
	l:Destroy()
	mineText[key] = StudUI.text(mineRow, "", props, 0.1)
end
mineText.name.Text = player.Name -- (usernames on the board, not display names: Brice)
local minePicture = picture(mineRow, 72)
minePicture.ZIndex = 5
minePicture.Image = headshot(player.UserId)

-- rows ---------------------------------------------------------------------------------------------------------------
type Row = { frame: Frame, text: { [string]: TextLabel }, picture: ImageLabel, id: number }
local rows: { Row } = {}
local data: { { u: number, n: string, t: number, p: number } } = {}

local function row(i: number): Row
	local made = rows[i]
	if made then
		return made
	end
	local frame = Instance.new("Frame")
	frame.Name = "Row" .. i
	frame.LayoutOrder = i
	frame.Size = UDim2.new(1, -16, 0, ROW_H)
	frame.BackgroundColor3 = StudUI.WHITE
	frame.BorderSizePixel = 0
	StudUI.round(frame, 0.2)
	frame.Parent = list
	local text = columns(frame, 40)
	text.rank.Text = tostring(i)
	text.rank.TextColor3 = MEDALS[i] or DIM
	text.rank.TextSize = if i <= 3 then 48 else 40
	made = { frame = frame, text = text, picture = picture(frame, 64), id = 0 }
	rows[i] = made
	return made
end

local function refresh()
	for i, entry in data do
		local r = row(i)
		if r.id ~= entry.u then
			r.id = entry.u
			r.picture.Image = headshot(entry.u)
		end
		local trolls, playtime = live(entry.u)
		r.text.name.Text = entry.n
		r.text.trolls.Text = commas(trolls or entry.t)
		r.text.time.Text = playtime or clock(entry.p)
		local mine = entry.u == player.UserId
		r.frame.BackgroundColor3 = if mine then StudUI.TOAST_GREEN else StudUI.WHITE
		r.frame.BackgroundTransparency = if mine then 0.55 elseif i % 2 == 1 then 0.93 else 0.97
		r.frame.Visible = true
	end
	for i = #data + 1, #rows do
		rows[i].frame.Visible = false
	end
	empty.Visible = #data == 0

	local rank = player:GetAttribute("BoardRank" .. view)
	mineText.rank.Text = if typeof(rank) == "string" then "#" .. rank else "-"
	local trolls, playtime = live(player.UserId)
	mineText.trolls.Text = commas(trolls or 0)
	mineText.time.Text = playtime or "0:00:00"
end

local function received()
	local json = ReplicatedStorage:GetAttribute("Board" .. view)
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, if typeof(json) == "string" then json else "[]")
	data = if ok and typeof(decoded) == "table" then decoded else {}
	refresh()
end
for _, name in VIEWS do
	ReplicatedStorage:GetAttributeChangedSignal("Board" .. name):Connect(function()
		if view == name then
			received()
		end
	end)
	player:GetAttributeChangedSignal("BoardRank" .. name):Connect(refresh)
end

-- the column the list is sorted by is lit, the other dim; a new tab starts at the top
show = function(name: string)
	view = name
	for other, cover in tabs do
		cover.Visible = other ~= name
	end
	headerText.trolls.TextColor3 = if name == "Trolls" then StudUI.WHITE else DIM
	headerText.time.TextColor3 = if name == "Playtime" then StudUI.WHITE else DIM
	list.CanvasPosition = Vector2.zero
	received()
end

-- scrolls itself when left alone -------------------------------------------------------------------------------------
local stepping = false
show(view)
list.InputBegan:Connect(function()
	touchedAt = os.clock()
end)
list.InputChanged:Connect(function()
	touchedAt = os.clock()
end)
list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
	if not stepping then
		touchedAt = os.clock()
	end
end)

local function scrollTo(y: number, seconds: number)
	stepping = true
	local tween = TweenService:Create(list, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
		CanvasPosition = Vector2.new(0, y),
	})
	tween:Play()
	tween.Completed:Wait()
	stepping = false
end

task.spawn(function()
	while true do
		task.wait(STEP)
		local room = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
		if os.clock() - touchedAt >= IDLE and room > 1 and gui.Adornee then
			local y = list.CanvasPosition.Y
			if y >= room - 1 then
				task.wait(STEP)
				if os.clock() - touchedAt >= IDLE then
					show(if view == "Playtime" then "Trolls" else "Playtime")
				end
			else
				scrollTo(math.min(room, (math.floor(y / (ROW_H + ROW_GAP) + 0.5) + 1) * (ROW_H + ROW_GAP)), 0.6)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(1)
		refresh()
	end
end)

-- on the wall (streamed in and out with the map) ----------------------------------------------------------------------
local base = Workspace:WaitForChild("Base")
local function attach(part: Instance)
	if part.Name == "TrollsBoard" and part:IsA("BasePart") then
		gui.Adornee = part
	end
end
base.ChildAdded:Connect(attach)
local part = base:FindFirstChild("TrollsBoard")
if part then
	attach(part)
end
gui.Parent = player:WaitForChild("PlayerGui")
