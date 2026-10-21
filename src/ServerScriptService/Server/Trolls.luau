-- Trolls (Brice, 2026-10-13): how many players died because of you this life, shown above your head ("1 Troll",
-- "2 Trolls"...; nothing at 0; back to 0 when you die). Player attribute Trolls (Troll.local draws it). Each one
-- also adds to the player list's Trolls column (leaderstats.Trolls, made by Playtime.server: the all-time total, saved
-- by Saves.luau).
-- A death counts for whoever it's blamed on: the last one who sent that body flying (a throw, the fly swatter, the
-- grapple's yank, a body they threw knocking it over: Throw.fly; the nuke) or grabbed it (Carry), as long as it
-- hasn't got back up for more than GRACE seconds since (a body dropped onto a kill strip, thrown off the tower, or
-- dying in your arms). Your own fall or walking into a kill strip by yourself counts for nobody.
-- At GameConfig.Trolls.Outline (5) your body gets a red line around it (Brice, 2026-10-13: a Highlight named
-- TrollOutline, outline only, hidden behind walls like the body), gone when you die.
-- $Trolls (Brice, 2026-10-19): each Troll also pays the spendable currency (player attribute Cash, saved by Saves),
-- server only: 1, or the victim's bounty (their Trolls when they had the red line, up to BountyMax), plus CashPayback
-- for trolling whoever last trolled you within PaybackWindow. Nothing when the server has fewer than CashMinPlayers
-- players or the victim isn't a player (anti-farm; never shown). CashSameVictim / CashAfk (a repeat victim, an AFK
-- one) are off at 0 since Brice's live test. The player list and the map board keep the all-time Trolls, never spent.
-- Bounty and payback on screen (Brice, 2026-10-20 picks: the tag in dollars, the payback marker only the victim sees):
-- player attribute Bounty (units; 0 = none) = what trolling you pays, set here and drawn over your head ("BOUNTY $500",
-- Troll.local); everyone gets a pop-up when someone gets one and when someone claims one. Whoever trolls you is marked
-- on your screen only for PaybackWindow (remote Payback(by, untilServerTime); nil = gone), with a pop-up. All of it
-- only while Cash pays (CashMinPlayers+ players), so it never promises money that won't come (and never says why).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local Money = require(ReplicatedStorage.Shared.Money)
local Ragdoll = require(ReplicatedStorage.Ragdoll)
local Remotes = require(script.Parent.Remotes)

local Trolls = {}

local C = GameConfig.Trolls
local isStudio = game:GetService("RunService"):IsStudio()

local GRACE = 3 -- seconds after getting up (or getting free) that a death still counts for whoever caused it

type Blame = { by: Player, freeAt: number? }
local blamed: { [Model]: Blame } = {}
local movedAt: { [Player]: number } = {} -- the last time each player walked, jumped or climbed by themselves
local paidAt: { [Player]: { [number]: number } } = {} -- [troller][victim's UserId] = when that victim last paid them
local trolledBy: { [Player]: { by: Player, at: number } } = {} -- who last trolled each player, for payback

-- Cash pays in this server right now (enough players; Studio: workspace attribute DevCashAnyone = true skips it)
local function paying(): boolean
	return #Players:GetPlayers() >= C.CashMinPlayers or (isStudio and workspace:GetAttribute("DevCashAnyone") == true)
end

-- everyone's screen: `mine` for `player`, `others` for the rest
local function tellAll(player: Player, mine: string, others: string, kind: string?)
	for _, p in Players:GetPlayers() do
		Remotes.notify(p, if p == player then mine else others, kind)
	end
end

-- a player's bounty (Bounty attribute, units): their Trolls once they have the red line, at most BountyMax
local function setBounty(player: Player)
	local trolls = player:GetAttribute("Trolls") or 0
	local bounty = if trolls >= C.Outline and paying() then math.min(trolls, C.BountyMax) else 0
	local old = player:GetAttribute("Bounty") or 0
	if bounty == old then
		return
	end
	player:SetAttribute("Bounty", bounty)
	if old == 0 and player.Parent then
		local amount = Money.text(bounty)
		tellAll(player, "You have a " .. amount .. " bounty on your head!", player.DisplayName .. " has a " .. amount .. " bounty!")
	end
end

local function setBounties()
	for _, player in Players:GetPlayers() do
		setBounty(player)
	end
end

-- `victim`'s screen marks `by` until the window ends (nil = take the mark away)
local function markPayback(victim: Player, by: Player?)
	if victim.Parent then
		Remotes.event("Payback"):FireClient(victim, by, if by then workspace:GetServerTimeNow() + C.PaybackWindow else nil)
	end
end

-- the $Trolls one Troll pays `by` for `owner` (0 = none); `streak` = the victim's Trolls before dying
local function cashFor(by: Player, owner: Player?, streak: number, victim: Model): number
	-- (Studio test: the test noob / dummies (Server/DevTools) always pay, alone in the server, so a Troll can be tried
	-- solo (Brice, 2026-10-20: "killing the noob should give me money as a testing"); workspace attribute
	-- DevCashAnyone = true skips the checks for every victim)
	local dummies = workspace:FindFirstChild("DevDummies")
	local test = isStudio
		and (workspace:GetAttribute("DevCashAnyone") == true or (dummies ~= nil and victim:IsDescendantOf(dummies)))
	if not test then
		if not owner or #Players:GetPlayers() < C.CashMinPlayers then
			return 0
		end
		if C.CashAfk > 0 and os.clock() - (movedAt[owner :: Player] or 0) > C.CashAfk then
			return 0
		end
	end
	local now = os.clock()
	local paid = paidAt[by]
	if not paid then
		paid = {}
		paidAt[by] = paid
	end
	local id = if owner then owner.UserId else 0
	if C.CashSameVictim > 0 and paid[id] and now - paid[id] < C.CashSameVictim and not test then
		return 0
	end
	paid[id] = now
	local cash = if streak >= C.Outline then math.min(streak, C.BountyMax) else 1
	local last = trolledBy[by]
	if owner and last and last.by == owner and now - last.at <= C.PaybackWindow then
		cash += C.CashPayback
		trolledBy[by] = nil
		markPayback(by, nil)
		Remotes.notify(by, "Payback! +" .. Money.text(C.CashPayback), "success")
	end
	return cash
end

-- `by` (a character) just sent `victim` flying or grabbed them: their death counts for `by`'s player
function Trolls.blame(victim: Model, by: Model?)
	local player = by and Players:GetPlayerFromCharacter(by)
	if player and by ~= victim then
		blamed[victim] = { by = player }
	end
end

-- `victim` is back on their feet (or got free): a death from now on counts only within GRACE seconds
function Trolls.freed(victim: Model)
	local blame = blamed[victim]
	if blame and not blame.freeAt then
		blame.freeAt = os.clock()
	end
end

local function died(victim: Model)
	local blame = blamed[victim]
	blamed[victim] = nil
	local owner = Players:GetPlayerFromCharacter(victim)
	local streak = 0
	local bounty = if owner then owner:GetAttribute("Bounty") or 0 else 0
	if owner then
		streak = owner:GetAttribute("Trolls") or 0
		owner:SetAttribute("Trolls", 0) -- (dying resets yours)
	end
	if not blame or (blame.freeAt and os.clock() - blame.freeAt > GRACE) then
		return
	end
	local by = blame.by
	if by.Parent and by ~= owner then
		by:SetAttribute("Trolls", (by:GetAttribute("Trolls") or 0) + 1)
		local stats = by:FindFirstChild("leaderstats")
		local total = stats and stats:FindFirstChild(C.Column)
		if total and total:IsA("IntValue") then
			total.Value += 1
		end
		local cash = cashFor(by, owner, streak, victim)
		if cash > 0 then
			by:SetAttribute("Cash", (by:GetAttribute("Cash") or 0) + cash)
		end
		Remotes.event("Trolled"):FireClient(by, cash) -- (the troller's screen: the "+$100" pop, Hud.local)
		if owner and bounty > 0 and cash > 0 then
			local amount = Money.text(bounty)
			tellAll(by, "You claimed " .. owner.DisplayName .. "'s " .. amount .. " bounty!",
				by.DisplayName .. " claimed " .. owner.DisplayName .. "'s " .. amount .. " bounty!", "success")
		end
		if owner then
			trolledBy[owner] = { by = by, at = os.clock() }
			if paying() then
				markPayback(owner, by)
				Remotes.notify(owner, by.DisplayName .. " trolled you! Troll them back for +" .. Money.text(C.CashPayback))
			end
		end
	end
end

local function watch(character: Instance)
	if not character:IsA("Model") then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if humanoid and humanoid:IsA("Humanoid") then
		humanoid.Died:Once(function()
			died(character :: Model)
		end)
	end
	character.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			blamed[character :: Model] = nil
		end
	end)
end

-- the red line around the body of a player with enough Trolls
local function outline(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local on = (player:GetAttribute("Trolls") or 0) >= GameConfig.Trolls.Outline
	local line = character:FindFirstChild("TrollOutline")
	if on and not line then
		local highlight = Instance.new("Highlight")
		highlight.Name = "TrollOutline"
		highlight.FillTransparency = 1
		highlight.OutlineColor = GameConfig.Trolls.OutlineColor
		highlight.OutlineTransparency = 0
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = character
	elseif not on and line then
		line:Destroy()
	end
end

local function track(player: Player)
	player:SetAttribute("Trolls", player:GetAttribute("Trolls") or 0)
	player:GetAttributeChangedSignal("Trolls"):Connect(function()
		outline(player)
		setBounty(player)
	end)
	player.CharacterAdded:Connect(function()
		outline(player)
	end)
	outline(player)
end

-- who is moving by themselves (walking, jumping, climbing, swimming; not held or limp): the AFK check
local SELF_MOVING = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.Jumping] = true,
	[Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Swimming] = true,
}
local function watchMoves()
	while true do
		task.wait(1)
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if character and humanoid and root and root:IsA("BasePart") and SELF_MOVING[humanoid:GetState()]
				and not character:GetAttribute("Carried") and not Ragdoll.isRagdolled(character)
				and (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 2 then
				movedAt[player] = now
			end
		end
	end
end

function Trolls.Start()
	Players.PlayerRemoving:Connect(function(player)
		movedAt[player] = nil
		paidAt[player] = nil
		trolledBy[player] = nil
		for victim, last in trolledBy do
			if last.by == player then
				trolledBy[victim] = nil
				markPayback(victim, nil)
			end
		end
		task.defer(setBounties) -- (fewer players: bounties may stop paying)
	end)
	Players.PlayerAdded:Connect(setBounties)
	if isStudio then
		workspace:GetAttributeChangedSignal("DevCashAnyone"):Connect(setBounties)
	end
	task.spawn(watchMoves)
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(watch)
	for _, character in CollectionService:GetTagged("TrollCharacter") do
		task.spawn(watch, character)
	end
	Ragdoll.Changed:Connect(function(character, on)
		if not on then
			Trolls.freed(character)
		end
	end)
end

return Trolls
