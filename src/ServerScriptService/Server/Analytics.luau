-- Analytics (Brice, 2026-10-14: "funnels ... what their first actions are ... where they leave ... what they open"):
-- AnalyticsService events, all sent from the server. Creator Hub > Analytics shows them (Funnels, Journeys, Custom
-- events; ~24 h to appear, View Events shows them live). Studio sends nothing: the events go to a log instead
-- (Analytics.log, and the last ones in workspace attribute AnalyticsLog) for tests.
--   Journey "Visit": every place a player goes and everything they do, in order, until they leave (first 40 steps):
--     the Sankey chart of what new and returning players do first and where they quit.
--   Funnel "Onboarding" (new players only: no saved playtime): Joined, 1 / 5 / 10 / 15 / 20 / 30 minutes played (the
--     playtime walls open at 5 / 10 / 15 / 20): where first-time players leave.
--   Funnel "Tower climb" (every life): Spawned, Level 2 ... Level 10, Top room: how high people get.
--   Funnels "Troll course" and "Coil course" (every life that goes there; Brice, 2026-10-14: "there is also the left and
--     right side, they can go either way ... not fair to judge my funnels"): Entered, each milestone of the course (its
--     builder's sections, grouped), End box, Took the prize (an item taken while in the end box). Custom event "Route"
--     (detail Tower / Troll course / Coil course): every route a life goes on, so the climb funnel's drop-offs can be
--     read against the side routes.
--   Funnel "Shop" (each look): Looked (a HUD store window or a pedestal / store button), Buy prompt, Bought.
--   Custom events (one name each, the detail in Custom Field 1): Action (Grab, Got grabbed, Throw, Set down, Got flung, Troll,
--     Died, Escape, Tried on outfit, Outfit buy prompt, Took item, Rode carpet, Daily spin / claim), Window opened
--     (Shop, Starter Pack, Daily, Settings, Admin, Animations), Admin power, Bought (item key), Outfit tried on and
--     Outfit buy prompt (the outfit's name: which mannequins get used, Brice 2026-10-14: "track which are used the
--     most and least so we can replace the least"; Creator Hub > Analytics > Custom events, broken down by Custom
--     Field 1), Cash buy (item key: an item bought with $Trolls, until death; 2026-10-21. Not a Shop funnel step: that
--     one counts Robux buys).
-- Other server code calls Analytics.action / cashBought / shopLooked / shopPrompted; the rest is watched here.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Remotes = require(script.Parent.Remotes)

local Analytics = {}

local STUDIO = RunService:IsStudio()
local FIELD = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local JOURNEY_STEPS = 40 -- per visit (Sankey charts read the first steps; keeps us far under the rate limit)
local ONBOARDING = { { 1, "1 minute" }, { 5, "5 minutes" }, { 10, "10 minutes" }, { 15, "15 minutes" }, { 20, "20 minutes" }, { 30, "30 minutes" } }
local SHOP_IDLE = 300 -- seconds without a shop step before the next look is a new shop session
local WINDOWS = { StarterPack = "Starter Pack", Shop = "Shop", Daily = "Daily", Settings = "Settings", Admin = "Admin", Animations = "Animations" }
local STORE_WINDOWS = { StarterPack = true, Shop = true, Daily = true, Admin = true }

type Visit = {
	id: string,
	steps: number,
	lastNode: string?,
	place: string?,
	pendingPlace: string?,
	pendingSince: number,
	newPlayer: boolean?,
	onboarded: number, -- (onboarding steps logged)
	joined: number,
	life: number,
	climb: number, -- (the highest Tower climb step logged this life)
	routes: { [string]: number }, -- (the highest step logged this life on each side course)
	towerRoute: boolean?, -- (this life's Route "Tower" logged)
	shopId: string?,
	shopStep: number,
	shopAt: number,
	uiAt: number,
}
local visits: { [Player]: Visit } = {}

Analytics.log = {} :: { string }

local function record(line: string)
	table.insert(Analytics.log, line)
	if #Analytics.log > 200 then
		table.remove(Analytics.log, 1)
	end
	workspace:SetAttribute("AnalyticsLog", table.concat(Analytics.log, "\n", math.max(1, #Analytics.log - 39)))
end

-- every AnalyticsService call goes through here: in Studio it's only logged; live, an error never breaks gameplay
local function send(what: string, fn: () -> ())
	if STUDIO then
		record(what)
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		warn("[Analytics] " .. what .. ": " .. tostring(err))
	end
end

local function clean(text: string): string
	return (text:gsub("[,\"'\n]", " "))
end

local function journey(player: Player, node: string)
	local visit = visits[player]
	if not visit or visit.steps >= JOURNEY_STEPS or visit.lastNode == node then
		return
	end
	visit.steps += 1
	visit.lastNode = node
	local name = clean(node)
	send(player.Name .. " journey Visit: " .. name, function()
		AnalyticsService:LogJourneyEvent(player, "Visit", name, visit.id)
	end)
end

local function custom(player: Player, event: string, detail: string)
	send(player.Name .. " event " .. event .. " (" .. detail .. ")", function()
		AnalyticsService:LogCustomEvent(player, event, 1, { [FIELD] = clean(detail) })
	end)
end

local function funnel(player: Player, name: string, session: string, step: number, stepName: string)
	send(player.Name .. " funnel " .. name .. " " .. step .. " " .. stepName, function()
		AnalyticsService:LogFunnelStepEvent(player, name, session, step, stepName)
	end)
end

-- something a player did: a custom event (Action, detail) and a step in their visit's journey
function Analytics.action(player: Player, detail: string)
	if not visits[player] then
		return
	end
	custom(player, "Action", detail)
	journey(player, detail)
end

-- an item bought with $Trolls (Shop's CashBuy): event "Cash buy", the item's key as the detail, and a journey step
function Analytics.cashBought(player: Player, key: string)
	if visits[player] then
		custom(player, "Cash buy", key)
		journey(player, "Cash buy " .. key)
	end
end

-- an outfit mannequin used: event "Outfit tried on" / "Outfit buy prompt", the outfit's name as the detail
function Analytics.outfit(player: Player, event: string, name: string)
	if visits[player] then
		custom(player, event, name)
	end
end

-- shop funnel: a look starts a session (unless one is going), a buy prompt and a purchase continue it
function Analytics.shopLooked(player: Player, where: string)
	local visit = visits[player]
	if not visit then
		return
	end
	local t = os.clock()
	if not visit.shopId or t - visit.shopAt > SHOP_IDLE or visit.shopStep >= 3 then
		visit.shopId = visit.id .. "-shop-" .. math.floor(t)
		visit.shopStep = 1
		funnel(player, "Shop", visit.shopId, 1, "Looked")
		journey(player, "Looked at " .. where)
	end
	visit.shopAt = t
end

function Analytics.shopPrompted(player: Player, key: string)
	local visit = visits[player]
	if not visit then
		return
	end
	Analytics.shopLooked(player, "store")
	visit.shopStep = math.max(visit.shopStep, 2)
	visit.shopAt = os.clock()
	funnel(player, "Shop", visit.shopId :: string, 2, "Buy prompt")
	journey(player, "Buy prompt " .. key)
end

local function bought(player: Player, key: string, item: any)
	local visit = visits[player]
	if not visit or not item or (item.Kind ~= "Pass" and item.Kind ~= "Product") then
		return
	end
	if visit.shopId then
		funnel(player, "Shop", visit.shopId, 3, "Bought")
		visit.shopStep = 3
	end
	custom(player, "Bought", key)
	journey(player, "Bought " .. key)
end

-- where a position is (journey places; tower levels for the climb funnel)
type Box = { name: string, min: Vector3, max: Vector3 }
local boxes: { Box } = {}
local function boxOf(name: string, inst: Instance?, grow: Vector3)
	if not inst then
		return
	end
	-- (world-aligned: every part's ExtentsSize, so turned parts like the arena's round floor fit too)
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	local parts = inst:GetDescendants()
	table.insert(parts, inst)
	for _, part in parts do
		if part:IsA("BasePart") then
			low = low:Min(part.Position - part.ExtentsSize / 2)
			high = high:Max(part.Position + part.ExtentsSize / 2)
		end
	end
	if low.X > high.X then
		return
	end
	table.insert(boxes, { name = name, min = low - grow, max = high + grow })
end

-- one box per piece: the courses are L-shaped, one box around a whole course would swallow the arena
local function piecesOf(name: string, model: Instance?, grow: Vector3)
	for _, piece in if model then model:GetChildren() else {} do
		boxOf(name, piece, grow)
	end
end

local function placeOf(p: Vector3): (string, number)
	if p.Y < -30 then
		return "Lava", 0
	end
	if math.abs(p.X) <= 41 and math.abs(p.Z) <= 41 then
		if p.Y >= 340 then
			return "Top room", 11
		elseif p.Y >= 32 then
			local level = math.clamp(math.floor(p.Y / 32) + 1, 2, 10)
			local band = if level <= 4 then "Tower levels 2-4" elseif level <= 7 then "Tower levels 5-7" else "Tower levels 8-10"
			return band, level
		end
		return "Lobby", 1
	end
	for _, box in boxes do
		if p.X >= box.min.X and p.X <= box.max.X and p.Y >= box.min.Y and p.Y <= box.max.Y and p.Z >= box.min.Z and p.Z <= box.max.Z then
			return box.name, 0
		end
	end
	return "Outside", 0
end

-- the side courses' milestones: each section Model of the course (named by its builder, tools/studio) -> its funnel
-- step; the last step (the prize) is an item taken while in the end box
type Route = { name: string, model: string, steps: { [string]: { number } }, names: { string } }
local ROUTES: { Route } = {
	{ name = "Troll course", model = "TrollCourse", names = { "Entered", "Boulder ramp", "Bubbles", "Truss climb", "Swings",
		"Plank bridge", "Balls", "White stairs", "End box", "Took the carpet" },
		steps = { HopTiles = { 1 }, Corner = { 1 }, Blocks = { 2 }, BoulderRamp = { 2 }, Pads = { 3 }, Bubbles = { 3 },
			StripLane = { 4 }, Zigzag = { 4 }, TrussClimb = { 4 }, Swings = { 5 }, PlankBridge = { 6 }, Tiny = { 6 },
			Balls = { 7 }, BigBlocks = { 7 }, WhiteStairs = { 8 }, EndBox = { 9 } } },
	{ name = "Coil course", model = "CoilCourse", names = { "Entered", "Treadmill", "Tiny cubes", "Sweep", "Pads",
		"White stairs", "End box", "Took the coils" },
		steps = { Start = { 1 }, Treadmill = { 2 }, Tiny = { 3 }, Balls = { 3 }, Corner = { 4 }, Sweep = { 4 }, Pads = { 5 },
			WhiteStairs = { 6 }, EndBox = { 7 } } },
}
type RouteBox = { route: Route, step: number, min: Vector3, max: Vector3 }
local routeBoxes: { RouteBox } = {}
local function routeBoxesOf(route: Route)
	local model = workspace:FindFirstChild(route.model)
	for _, section in if model then model:GetChildren() else {} do
		local step = route.steps[section.Name]
		if step and section:IsA("Model") then
			local cf, size = section:GetBoundingBox()
			local grow = Vector3.new(3, 20, 3) -- (a jump or a fall over a section still counts)
			table.insert(routeBoxes, { route = route, step = step[1], min = cf.Position - size / 2 - grow, max = cf.Position + size / 2 + grow })
		end
	end
end
local function routeAt(p: Vector3): (Route?, number)
	local best: Route?, step = nil, 0
	for _, box in routeBoxes do
		if p.X >= box.min.X and p.X <= box.max.X and p.Y >= box.min.Y and p.Y <= box.max.Y and p.Z >= box.min.Z and p.Z <= box.max.Z then
			if box.step > step then
				best, step = box.route, box.step
			end
		end
	end
	return best, step
end

-- a step on a side course this life (only forward; the first one also logs the Route event)
local function routeStep(player: Player, visit: Visit, route: Route, step: number)
	local done = visit.routes[route.name] or 0
	if visit.life == 0 or step <= done then
		return
	end
	if done == 0 then
		custom(player, "Route", route.name)
	end
	visit.routes[route.name] = step
	funnel(player, route.name, visit.id .. "-life-" .. visit.life .. "-" .. route.model, step, route.names[step])
end

local function newLife(player: Player, visit: Visit)
	visit.life += 1
	visit.climb = 1
	visit.routes = {}
	visit.towerRoute = nil
	funnel(player, "Tower climb", visit.id .. "-life-" .. visit.life, 1, "Spawned")
end

local function watchCharacter(player: Player, character: Model)
	local visit = visits[player]
	if not visit then
		return
	end
	newLife(player, visit)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid.Died:Once(function()
			Analytics.action(player, "Died")
		end)
	end
	character:GetAttributeChangedSignal("ThrowAt"):Connect(function()
		Analytics.action(player, "Throw")
	end)
	character:GetAttributeChangedSignal("SetDownAt"):Connect(function()
		if character:GetAttribute("SetDownAt") and character:GetAttribute("Carrying") then
			Analytics.action(player, "Set down")
		end
	end)
	character:GetAttributeChangedSignal("Thrown"):Connect(function()
		if character:GetAttribute("Thrown") then
			Analytics.action(player, "Got flung")
		end
	end)
	character:GetAttributeChangedSignal("Flying"):Connect(function()
		if character:GetAttribute("Flying") then
			Analytics.action(player, "Rode carpet")
		end
	end)
end

local function join(player: Player)
	local t = os.clock()
	visits[player] = {
		id = tostring(player.UserId) .. "-" .. math.floor(workspace:GetServerTimeNow()),
		steps = 0,
		pendingSince = t,
		onboarded = 0,
		joined = t,
		life = 0,
		climb = 0,
		routes = {},
		shopStep = 0,
		shopAt = 0,
		uiAt = 0,
	}
	journey(player, "Joined")
	-- a first-ever visit: no saved playtime (Server/Playtime.server.luau sets PlaytimeBefore once the save loads)
	task.spawn(function()
		local waited = 0
		while player.Parent and player:GetAttribute("PlaytimeBefore") == nil and waited < 20 do
			waited += task.wait(0.5)
		end
		local visit = visits[player]
		if visit and player:GetAttribute("PlaytimeBefore") == 0 then
			visit.newPlayer = true
			send(player.Name .. " onboarding 1 Joined", function()
				AnalyticsService:LogOnboardingFunnelStepEvent(player, 1, "Joined")
			end)
		end
	end)
	player:GetAttributeChangedSignal("Trolls"):Connect(function()
		local n = player:GetAttribute("Trolls")
		if typeof(n) == "number" and n > 0 then
			Analytics.action(player, "Troll")
		end
	end)
	player:GetAttributeChangedSignal("TryingOn"):Connect(function()
		if player:GetAttribute("TryingOn") ~= nil then
			Analytics.action(player, "Tried on outfit")
		end
	end)
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local function leave(player: Player)
	local visit = visits[player]
	if visit then
		journey(player, "Left game")
		custom(player, "Left game", visit.place or "Spawn") -- (where they were when they quit)
	end
	visits[player] = nil
end

-- once a second: places (a place counts after 2 s there), tower levels, onboarding minutes
local function tick()
	local t = os.clock()
	for player, visit in visits do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local place, level = placeOf(root.Position)
			if place ~= visit.pendingPlace then
				visit.pendingPlace = place
				visit.pendingSince = t
			elseif place ~= visit.place and t - visit.pendingSince >= 2 then
				visit.place = place
				journey(player, place)
			end
			local route, step = routeAt(root.Position)
			if route then
				routeStep(player, visit, route, step)
			end
			if level >= 2 and not visit.towerRoute and visit.life > 0 then
				visit.towerRoute = true
				custom(player, "Route", "Tower")
			end
			if level > visit.climb and visit.life > 0 then
				visit.climb = level
				funnel(player, "Tower climb", visit.id .. "-life-" .. visit.life, level, if level == 11 then "Top room" else "Level " .. level)
			end
		end
		if visit.newPlayer then
			local next = ONBOARDING[visit.onboarded + 1]
			if next and t - visit.joined >= next[1] * 60 then
				visit.onboarded += 1
				local step = visit.onboarded + 1
				send(player.Name .. " onboarding " .. step .. " " .. next[2], function()
					AnalyticsService:LogOnboardingFunnelStepEvent(player, step, next[2])
				end)
			end
		end
	end
end

function Analytics.Start()
	local base = workspace:FindFirstChild("Base")
	boxOf("Playtime hall", base and base:FindFirstChild("PlaytimeRoom"), Vector3.new(0, 4, 0))
	boxOf("Outfit room", base and base:FindFirstChild("OutfitRoom"), Vector3.new(0, 4, 0))
	boxOf("Group room", base and base:FindFirstChild("GroupRoom"), Vector3.new(0, 4, 0))
	piecesOf("Arena", workspace:FindFirstChild("Arena"), Vector3.new(6, 30, 6))
	piecesOf("Troll course", workspace:FindFirstChild("TrollCourse"), Vector3.new(6, 30, 6))
	piecesOf("Coil course", workspace:FindFirstChild("CoilCourse"), Vector3.new(6, 30, 6))
	boxOf("Lobby", base, Vector3.new(4, 10, 4)) -- (the cutout landing and exit path: the lobby's own parts)
	for _, route in ROUTES do
		routeBoxesOf(route)
	end

	for _, player in Players:GetPlayers() do
		join(player)
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)

	-- the HUD's buttons: which window a player opened (validated: a known window, at most one every half second)
	Remotes.event("UiOpened").OnServerEvent:Connect(function(player, key)
		local visit = visits[player]
		if not visit or typeof(key) ~= "string" or not WINDOWS[key] or os.clock() - visit.uiAt < 0.5 then
			return
		end
		visit.uiAt = os.clock()
		custom(player, "Window opened", WINDOWS[key])
		journey(player, "Opened " .. WINDOWS[key])
		if STORE_WINDOWS[key] then
			Analytics.shopLooked(player, WINDOWS[key])
		end
	end)

	-- other systems' signals
	local Carry = require(script.Parent.Carry)
	Carry.Grabbed:Connect(function(carrier: Model, target: Model)
		local a = Players:GetPlayerFromCharacter(carrier)
		local b = Players:GetPlayerFromCharacter(target)
		if a then
			Analytics.action(a, "Grab")
		end
		if b then
			Analytics.action(b, "Got grabbed")
		end
	end)
	Remotes.event("Escape").OnServerEvent:Connect(function(player)
		local character = player.Character
		if character and character:GetAttribute("Carried") then
			Analytics.action(player, "Escape")
		end
	end)
	Remotes.event("AdminUse").OnServerEvent:Connect(function(player, power)
		if typeof(power) == "string" and #power <= 20 and player:GetAttribute("OwnsAdmin") == true and visits[player] then
			custom(player, "Admin power", power)
		end
	end)
	Remotes.event("Daily").OnServerEvent:Connect(function(player, action)
		if action == "Spin" or action == "Claim" then
			Analytics.action(player, "Daily " .. string.lower(action))
		end
	end)
	task.spawn(function()
		local granted = ServerStorage:WaitForChild("ItemGranted") :: BindableEvent
		granted.Event:Connect(bought)
		local take = ServerStorage:WaitForChild("ItemTake") :: BindableEvent
		take.Event:Connect(function(player: Player, key: string, _free: boolean?, stow: boolean?)
			if typeof(key) == "string" and not stow then -- (stow: an owned pass's item stocked on spawn, not a take)
				Analytics.action(player, "Took " .. key)
				-- (taken in a side course's end box: that course's last step, its prize)
				local visit = visits[player]
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local route: Route?, step = nil, 0
				if root then
					route, step = routeAt(root.Position)
				end
				if visit and route and step == #route.names - 1 then
					routeStep(player, visit, route, #route.names)
				end
			end
		end)
	end)
end

return Analytics
