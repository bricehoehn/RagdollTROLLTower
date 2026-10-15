--!strict
-- The HUD's Daily Rewards window (client; StarterPlayerScripts/Hud.local.luau fills it; Brice, 2026-10-14). The server
-- owns everything (Server/Daily.server.luau, remote Daily): this only draws and asks.
--   Left: the wheel, as big as the window allows (the Daily window is wider: Hud spec width). GameConfig.Daily.Prizes
--   as equal slices clockwise from the top (each its color exactly between two black lines, the item's own store
--   icon cropped round, a short line: FOREVER / TILL YOU DIE ...), a still hub in the middle and a red pointer at the
--   top. SPIN asks the server; its answer ("Result", slice) turns the wheel 5 rounds + onto that slice over
--   Daily.SpinTime (redrawn every frame: buildWheel), easing out, ticking as each slice passes the pointer; then the prize pops up with confetti (a gold flash for a
--   rare one).
--   Right: the streak (7 day tiles: claimed days green, the next one gold when it's ready), your spins, SPIN, CLAIM
--   (N free spins, or the countdown to the next), buy 1 / 5 spins (R$; hidden where paid random items aren't allowed:
--   PolicyService), and ODDS (every slice's % and 1 in N, shown before buying as Roblox requires).
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = script.Parent
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopItems = require(Shared:WaitForChild("ShopItems"))
local StudUI = require(Shared:WaitForChild("StudUI"))
local Prices = require(Shared:WaitForChild("Prices"))

local D = GameConfig.Daily
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local dailyRemote = remotes:WaitForChild("Daily") :: RemoteEvent
local buyRemote = remotes:WaitForChild("ShopBuy") :: RemoteEvent

local ROBUX = "rbxasset://textures/ui/common/robux.png"
local BOX = 1.85 -- (the window's content box: width per height)
local INK = Color3.fromRGB(40, 42, 54)
local DARK = Color3.fromRGB(30, 32, 40)
local GREEN = Color3.fromRGB(53, 199, 89)
local GOLD = Color3.fromRGB(255, 196, 40)
local GRAY = Color3.fromRGB(150, 156, 168)
local STEP = 360 / #D.Prizes
-- each slice's picture: a circle as big as fits inside its slice (Brice, 2026-10-14: "confined in their triangle"),
-- its middle ICON_AT of the wheel's size out from the center: a circle that far out fits between the slice's two lines
-- up to radius ICON_AT * sin(STEP / 2) (5% margin); the words sit outside it, along the rim
local ICON_AT = 0.35
local ICON_SIZE = 2 * ICON_AT * math.sin(math.rad(STEP / 2)) * 0.95

local DailyUI = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function text(parent: Instance, s: string, x: number, y: number, w: number, h: number, props: { [string]: any }?): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.FontFace = StudUI.FONT
	label.TextScaled = true
	label.TextColor3 = INK
	label.Text = s
	label.Position = UDim2.fromScale(x, y)
	label.Size = UDim2.fromScale(w, h)
	label.ZIndex = 3
	for k, v in props or {} do
		(label :: any)[k] = v
	end
	label.Parent = parent
	return label
end

local function frame(parent: Instance, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = parent
	return f
end

-- a full-size frame turned `angle` degrees about the wheel's middle: what's drawn in its top half points that way
local function spoke(parent: Instance, angle: number): Frame
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(1, 1)
	f.Rotation = angle
	f.ZIndex = 4
	f.Parent = parent
	return f
end

-- an item's round store icon, cropped to its circle: the icons are 150 x 150 squares with their corners (black, white
-- or clear) and a thin edge around the circle; show the middle 132 px, rounded (Brice, 2026-10-14: "crop all the
-- circle icons from the squares theyre in")
function DailyUI.roundIcon(id: number): ImageLabel
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Image = "rbxassetid://" .. id
	icon.ImageRectOffset = Vector2.new(9, 9)
	icon.ImageRectSize = Vector2.new(132, 132)
	icon.ScaleType = Enum.ScaleType.Stretch
	StudUI.round(icon, 0.5)
	return icon
end

-- a half-disc of the wheel inside a half-wheel `holder` that clips it (the right holder shows the angles 0 .. 180
-- clockwise from the top, the left 180 .. 360): as big as the whole wheel, round, cut straight through the middle by a
-- UIGradient with a hard step. setCut(a) leaves it opaque over a .. a + 180.
type Disc = { frame: Frame, cut: UIGradient }
local function halfDisc(holder: Frame, right: boolean, color: Color3): Disc
	local disc = frame(holder, color, 3)
	disc.Size = UDim2.fromScale(2, 1)
	disc.Position = UDim2.fromScale(if right then -1 else 0, 0)
	disc.Visible = false
	StudUI.round(disc, 0.5)
	local cut = Instance.new("UIGradient")
	cut.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(0.5005, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	cut.Parent = disc
	return { frame = disc, cut = cut }
end

local function setCut(disc: Disc, a: number, z: number)
	disc.frame.Visible = true
	disc.frame.ZIndex = z
	disc.cut.Rotation = a - 180 -- (0 = opaque on the left: the opaque side faces a + 90)
end

-- the wheel. Nothing in it ever turns as a GUI object: Roblox stops clipping inside anything rotated, so a turned wheel
-- let every slice's half-disc spill over the others (Brice saw one color over half the wheel). Instead setAngle(R)
-- redraws it at angle R (degrees clockwise; at rest -STEP / 2: slice 1 centered under the pointer): slice i spans
-- (i - 1) * STEP + R .. i * STEP + R. Each half-wheel is painted in order: first the slice across its start (0 or
-- 180) cut at that start, then every slice starting inside it, cut at its start, each on top of the one before; so
-- each color covers exactly from its line to the next (Brice: "make sure each color coding is in between each black
-- line"). The lines, pictures and words sit on spokes turned to their angle (they need no clipping). The rim and the
-- hub sit on top and stay still.
type Wheel = { setAngle: (number) -> () }
local function buildWheel(area: Frame): Wheel
	local face = Instance.new("Frame")
	face.Name = "Wheel"
	face.BackgroundTransparency = 1
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(0.97, 0.97)
	face.ZIndex = 4
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.Parent = face
	face.Parent = area
	local base = frame(face, DARK, 1)
	base.Size = UDim2.fromScale(1, 1)
	StudUI.round(base, 0.5)
	local holders: { [string]: Frame } = {}
	for _, side in { "Right", "Left" } do
		local holder = Instance.new("Frame")
		holder.Name = side .. "Half"
		holder.BackgroundTransparency = 1
		holder.ClipsDescendants = true
		holder.Position = UDim2.fromScale(if side == "Right" then 0.5 else 0, 0)
		holder.Size = UDim2.fromScale(0.5, 1)
		holder.ZIndex = 2
		holder.Parent = face
		holders[side] = holder
	end
	local rights: { Disc } = {}
	local lefts: { Disc } = {}
	local lines: { Frame } = {}
	local faces: { Frame } = {}
	for i, prize in D.Prizes do
		rights[i] = halfDisc(holders.Right, true, prize.Color)
		lefts[i] = halfDisc(holders.Left, false, prize.Color)
		-- the line at its start: from the rim to the middle
		local edge = spoke(face, 0)
		edge.Name = "Line" .. i
		edge.ZIndex = 24 -- (over the pictures and words)
		local line = frame(edge, DARK, 21)
		line.AnchorPoint = Vector2.new(0.5, 0)
		line.Position = UDim2.fromScale(0.5, 0)
		line.Size = UDim2.fromScale(0.012, 0.5)
		lines[i] = edge
		-- its picture and its short line, on its middle
		local spokeFace = spoke(face, 0)
		spokeFace.Name = "Slice" .. i
		spokeFace.ZIndex = 22
		if prize.Icon then
			local icon = DailyUI.roundIcon(prize.Icon)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.Position = UDim2.fromScale(0.5, 0.5 - ICON_AT)
			icon.Size = UDim2.fromScale(ICON_SIZE, ICON_SIZE)
			icon.ZIndex = 23
			icon.Parent = spokeFace
		else
			StudUI.text(spokeFace, "+1", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5 - ICON_AT), Size = UDim2.fromScale(ICON_SIZE, ICON_SIZE * 0.7), ZIndex = 23 })
		end
		StudUI.text(spokeFace, prize.Sub or prize.Name, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.047), Size = UDim2.fromScale(0.2, 0.032), ZIndex = 23 })
		faces[i] = spokeFace
	end
	-- the rim and the hub (still)
	local rim = frame(area, DARK, 10)
	rim.BackgroundTransparency = 1
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.fromScale(0.97, 0.97)
	StudUI.round(rim, 0.5)
	local rimRatio = Instance.new("UIAspectRatioConstraint")
	rimRatio.Parent = rim
	local rimLine = Instance.new("UIStroke")
	rimLine.Color = DARK
	rimLine.Thickness = 6
	rimLine.Parent = rim
	local hub = frame(area, Color3.new(1, 1, 1), 11)
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.fromScale(0.5, 0.5)
	hub.Size = UDim2.fromScale(0.2, 0.2)
	StudUI.round(hub, 0.5)
	local hubRatio = Instance.new("UIAspectRatioConstraint")
	hubRatio.Parent = hub
	local hubLine = Instance.new("UIStroke")
	hubLine.Color = DARK
	hubLine.Thickness = 4
	hubLine.Parent = hub
	StudUI.text(hub, "SPIN", { Size = UDim2.fromScale(0.8, 0.4), Position = UDim2.fromScale(0.1, 0.3), ZIndex = 12 })

	local n = #D.Prizes
	local function setAngle(r: number)
		-- (the slice across the top, 0, and the one across the bottom, 180)
		local acrossTop = math.floor(((0 - r) % 360) / STEP) % n + 1
		local acrossBottom = math.floor(((180 - r) % 360) / STEP) % n + 1
		for i = 1, n do
			local start = ((i - 1) * STEP + r) % 360
			lines[i].Rotation = start
			faces[i].Rotation = start + STEP / 2
			-- right half (0 .. 180): z 3 for the slice across the top, then by start
			if i == acrossTop then
				setCut(rights[i], 0, 3)
			elseif start > 0 and start < 180 then
				setCut(rights[i], start, 4 + math.floor(start))
			else
				rights[i].frame.Visible = false
			end
			-- left half (180 .. 360)
			if i == acrossBottom then
				setCut(lefts[i], 180, 3)
			elseif start > 180 then
				setCut(lefts[i], start, 4 + math.floor(start - 180))
			else
				lefts[i].frame.Visible = false
			end
		end
	end
	return { setAngle = setAngle }
end

-- odds for people: "1 in 1,000"
local function oneIn(chance: number): string
	local n = math.round(100 / chance)
	local s = tostring(n)
	return "1 in " .. (if n >= 1000 then string.sub(s, 1, #s - 3) .. "," .. string.sub(s, -3) else s)
end

local function percent(chance: number): string
	return (if chance < 1 then string.format("%.1f", chance) elseif chance % 1 == 0 then tostring(chance) else string.format("%.1f", chance)) .. "%"
end

-- a little confetti over `parent`
local function confetti(parent: Frame, gold: boolean)
	for _ = 1, if gold then 60 else 30 do
		local bit = frame(parent, if gold then GOLD else Color3.fromHSV(math.random(), 0.75, 1), 30)
		bit.Size = UDim2.fromScale(0.012, 0.022)
		bit.Position = UDim2.fromScale(math.random() * 0.5, -0.05)
		bit.Rotation = math.random(0, 360)
		local fall = TweenInfo.new(1.2 + math.random() * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(bit, fall, {
			Position = UDim2.fromScale(bit.Position.X.Scale + (math.random() - 0.5) * 0.15, 1.05),
			Rotation = bit.Rotation + math.random(-360, 360),
			BackgroundTransparency = 0.3,
		}):Play()
		task.delay(2.2, function()
			bit:Destroy()
		end)
	end
end

function DailyUI.fill(content: Frame, _color: Color3)
	local state = { spinning = false, shownSpins = 0 }

	-- the wheel and its pointer
	local area = Instance.new("Frame")
	area.Name = "WheelArea"
	area.BackgroundTransparency = 1
	area.Position = UDim2.fromScale(0.005, 0.01)
	area.Size = UDim2.fromScale(0.535, 0.98)
	area.ZIndex = 3
	area.Parent = content
	local wheel = buildWheel(area)
	local angle = -STEP / 2 -- (where the wheel is turned to: slice 1 under the pointer)
	wheel.setAngle(angle)
	local pointer = StudUI.text(area, "▼", {
		Name = "Pointer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.03),
		Size = UDim2.fromScale(0.14, 0.1),
		TextColor3 = StudUI.RED,
		ZIndex = 12,
	})
	pointer.TextScaled = true

	-- the right column
	local streakLabel = text(content, "", 0.57, 0.02, 0.41, 0.08, { TextXAlignment = Enum.TextXAlignment.Left })
	local days: { Frame } = {}
	for d = 1, D.Days do
		local tile = frame(content, GRAY, 4)
		tile.Name = "Day" .. d
		tile.Position = UDim2.fromScale(0.57 + (d - 1) * 0.059, 0.11)
		tile.Size = UDim2.fromScale(0.052, 0.096)
		StudUI.round(tile, 0.2)
		local stroke = Instance.new("UIStroke")
		stroke.Color = DARK
		stroke.Thickness = 2
		stroke.Parent = tile
		StudUI.text(tile, tostring(d), { Size = UDim2.fromScale(0.8, 0.7), Position = UDim2.fromScale(0.1, 0.15), ZIndex = 5 })
		days[d] = tile
	end
	local spinsLabel = text(content, "", 0.57, 0.235, 0.41, 0.08, { TextXAlignment = Enum.TextXAlignment.Left })

	local function bar(name: string, label: string, color: Color3, x: number, y: number, w: number, h: number, onClick: () -> (), icon: string?): TextButton
		local b = StudUI.bar({ Name = name, Color = color, Text = label, Icon = icon, Aspect = w * BOX / h, OnClick = onClick })
		b.Position = UDim2.fromScale(x, y)
		b.Size = UDim2.fromScale(w, h)
		b.ZIndex = 4
		b.Parent = content
		return b
	end

	local spinBar: TextButton? = nil
	local claimBar: TextButton? = nil
	local claimState = ""
	local spinState = ""

	local function ready(): boolean
		local at = player:GetAttribute("DailyAt") or 0
		return at <= 0 or now() >= at + D.Every
	end
	local function nextDay(): number
		local at, streak = player:GetAttribute("DailyAt") or 0, player:GetAttribute("Streak") or 0
		if at > 0 and now() - at <= D.Grace and streak >= 1 and streak < D.Days then
			return streak + 1
		end
		return 1
	end

	local function refresh()
		local spins = if state.spinning then state.shownSpins else (player:GetAttribute("Spins") or 0)
		spinsLabel.Text = "Your spins: " .. spins
		-- SPIN
		local want = if state.spinning then "spinning" elseif spins > 0 then "go" else "none"
		if want ~= spinState then
			spinState = want
			if spinBar then
				spinBar:Destroy()
			end
			spinBar = bar("Spin", if want == "spinning" then "..." else "SPIN", if want == "go" then GREEN else GRAY, 0.57, 0.33, 0.41, 0.17, function()
				if spinState == "go" then
					dailyRemote:FireServer("Spin")
				end
			end)
		end
		-- the streak and CLAIM
		local isReady = ready()
		local day = if isReady then nextDay() else (player:GetAttribute("Streak") or 0)
		streakLabel.Text = if day > 0 then "Day " .. day .. " of " .. D.Days else "Day 1 of " .. D.Days
		for d, tile in days do
			local claimedUpTo = if isReady then day - 1 else day
			tile.BackgroundColor3 = if d <= claimedUpTo then GREEN elseif isReady and d == day then GOLD else GRAY
		end
		local claimText
		if isReady then
			claimText = "CLAIM " .. day .. " FREE SPIN" .. (if day == 1 then "" else "S")
		else
			local left = math.max(0, math.ceil((player:GetAttribute("DailyAt") or 0) + D.Every - now()))
			claimText = string.format("NEXT FREE IN %d:%02d:%02d", left // 3600, left // 60 % 60, left % 60)
		end
		if claimText ~= claimState then
			claimState = claimText
			if claimBar then
				claimBar:Destroy()
			end
			claimBar = bar("Claim", claimText, if isReady then GOLD else GRAY, 0.57, 0.53, 0.41, 0.13, function()
				if ready() then
					dailyRemote:FireServer("Claim")
				end
			end)
		end
	end

	-- buy spins (not where paid random items are restricted)
	local buyRow: { TextButton } = {}
	for i, key in { "Spins1", "Spins5" } do
		local item = ShopItems[key]
		local soon = item.Id == 0 and not RunService:IsStudio()
		local b = bar("Buy_" .. key, (if soon then "SOON" else "+" .. item.Spins .. "  " .. Prices.text(key)), if soon then GRAY else GREEN, 0.57 + (i - 1) * 0.21, 0.69, 0.2, 0.12, function()
			if not soon then
				buyRemote:FireServer(key)
			end
		end, if soon then nil else ROBUX)
		if not soon then -- (the price this player pays: Shared/Prices)
			local label = (b :: any).Body.Face:FindFirstChild("Label") :: TextLabel?
			local watching: RBXScriptConnection
			watching = Prices.watch(function()
				if not b.Parent then
					watching:Disconnect()
				elseif label then
					label.Text = "+" .. item.Spins .. "  " .. Prices.text(key)
				end
			end)
		end
		b.Visible = false
		table.insert(buyRow, b)
	end
	task.spawn(function()
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		local restricted = if ok and typeof(policy) == "table" then policy.ArePaidRandomItemsRestricted == true else not RunService:IsStudio()
		for _, b in buyRow do
			b.Visible = not restricted
		end
	end)

	-- the odds: over the right column, one tap away
	local odds = frame(content, Color3.new(1, 1, 1), 20)
	odds.Name = "Odds"
	odds.Position = UDim2.fromScale(0.555, 0.02)
	odds.Size = UDim2.fromScale(0.435, 0.82)
	odds.Visible = false
	StudUI.round(odds, 0.04)
	local oddsLine = Instance.new("UIStroke")
	oddsLine.Color = DARK
	oddsLine.Thickness = 2
	oddsLine.Parent = odds
	local rowH = 1 / (#D.Prizes + 1)
	text(odds, "PRIZE", 0.04, 0, 0.56, rowH, { ZIndex = 21, TextXAlignment = Enum.TextXAlignment.Left })
	text(odds, "CHANCE", 0.6, 0, 0.36, rowH, { ZIndex = 21, TextXAlignment = Enum.TextXAlignment.Right })
	local sorted = table.clone(D.Prizes)
	table.sort(sorted, function(a, b)
		return a.Chance < b.Chance
	end)
	for r, prize in sorted do
		local y = r * rowH
		text(odds, prize.Name .. (if prize.Sub then " (" .. string.lower(prize.Sub) .. ")" else ""), 0.04, y + rowH * 0.15, 0.56, rowH * 0.7, {
			ZIndex = 21,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(70, 74, 90),
		})
		text(odds, percent(prize.Chance) .. "  (" .. oneIn(prize.Chance) .. ")", 0.6, y + rowH * 0.15, 0.36, rowH * 0.7, {
			ZIndex = 21,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
	bar("OddsButton", "ODDS", Color3.fromRGB(110, 114, 128), 0.57, 0.85, 0.2, 0.11, function()
		odds.Visible = not odds.Visible
	end)

	-- the prize pop-up over the wheel
	local pop = frame(area, Color3.new(1, 1, 1), 15)
	pop.Name = "Prize"
	pop.AnchorPoint = Vector2.new(0.5, 0.5)
	pop.Position = UDim2.fromScale(0.5, 0.5)
	pop.Size = UDim2.fromScale(0.8, 0.42)
	pop.Visible = false
	StudUI.round(pop, 0.12)
	local popLine = Instance.new("UIStroke")
	popLine.Color = DARK
	popLine.Thickness = 4
	popLine.Parent = pop
	local popTop = StudUI.text(pop, "YOU WON", { Position = UDim2.fromScale(0.05, 0.06), Size = UDim2.fromScale(0.9, 0.24), ZIndex = 16 })
	local popName = text(pop, "", 0.05, 0.34, 0.9, 0.32, { ZIndex = 16 })
	local popSub = text(pop, "", 0.05, 0.68, 0.9, 0.22, { ZIndex = 16, TextColor3 = Color3.fromRGB(110, 114, 128) })
	local popScale = Instance.new("UIScale")
	popScale.Parent = pop
	local flash = frame(content, GOLD, 25)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1
	StudUI.round(flash, 0.04)

	local function reveal(prize: any)
		local rare = prize.Chance <= D.Rare
		popTop.Text = if rare then "WOW! YOU WON" else "YOU WON"
		popName.Text = prize.Name
		popSub.Text = prize.Sub or ""
		pop.BackgroundColor3 = if rare then Color3.fromRGB(255, 240, 190) else Color3.new(1, 1, 1)
		pop.Visible = true
		popScale.Scale = 0.3
		TweenService:Create(popScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		StudUI.play("open")
		confetti(content, rare)
		if rare then
			flash.BackgroundTransparency = 0.2
			TweenService:Create(flash, TweenInfo.new(1.2), { BackgroundTransparency = 1 }):Play()
		end
		task.delay(2.6, function()
			pop.Visible = false
		end)
	end

	-- the spin: 5 rounds and onto the slice, easing out, a tick as each slice passes the pointer
	local function spinTo(index: number)
		local prize = D.Prizes[index]
		state.spinning = true
		state.shownSpins = player:GetAttribute("Spins") or 0
		pop.Visible = false
		odds.Visible = false
		refresh()
		local start = angle % 360
		local mid = (index - 0.5) * STEP
		local jitter = (math.random() - 0.5) * STEP * 0.6
		local target = start + 360 * 5 + ((-mid - start + jitter) % 360)
		local began = os.clock()
		local lastSlice = -1
		local turning: RBXScriptConnection
		turning = RunService.RenderStepped:Connect(function()
			local t = math.min((os.clock() - began) / D.SpinTime, 1)
			angle = start + (target - start) * (1 - (1 - t) ^ 5) -- (easing out: quint)
			wheel.setAngle(angle)
			local slice = math.floor(((-angle) % 360) / STEP)
			if slice ~= lastSlice then
				lastSlice = slice
				StudUI.play("hover")
			end
			if t >= 1 then
				turning:Disconnect()
				state.spinning = false
				reveal(prize)
				refresh()
			end
		end)
	end

	dailyRemote.OnClientEvent:Connect(function(kind: string, value: any)
		if not content.Parent then
			return
		end
		if kind == "Result" and typeof(value) == "number" and D.Prizes[value] then
			spinTo(value)
		elseif kind == "Claimed" and typeof(value) == "number" then
			StudUI.play("open")
			confetti(content, false)
		end
	end)
	for _, name in { "Spins", "DailyAt", "Streak" } do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	task.spawn(function()
		while content.Parent do
			refresh()
			task.wait(0.5)
		end
	end)
	refresh()
end

return DailyUI
