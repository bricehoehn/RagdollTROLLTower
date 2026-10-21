-- Gameplay numbers (ragdoll uses, grab and throw). The map is built in the place (docs/DEVELOPER_NOTES.md "State").
-- Shared: the client reads the keys and distances from here too. Units: studs, seconds, studs/s.
local GameConfig = {}

GameConfig.Falls = {
	RagdollHeight = 40, -- dropping this far below your highest point since leaving the ground ragdolls you mid-air
	-- (20 at first; Brice, 2026-10-14: "double the studs it takes to begin ragdolling")
	FallingSpeed = 40, -- ...while falling faster than this (a 20-stud drop reaches ~88; climbing down never does)
	MinTime = 0.5, -- limp at least this long (every ragdoll: falls, knocks, drops, the nuke; throws use Throw.MinTime),
	-- then you can get up (jump) once the body has rested Ragdoll SettleHold 0.5 s: 1 s at the earliest (Brice,
	-- 2026-10-14: "make it 1s"; 2 s until then: 1.5 + 0.5, from 2026-10-13's "too long, make it like 2 seconds")
	MaxTime = 7,
	StandBlend = 0.5, -- seconds: getting up, every screen blends the body from how it lay to standing (Troll.local)
}

GameConfig.Spawn = { -- dropping in (Brice, 2026-10-20: "when people spawn, they fall from the top, and ragdoll down")
	Drop = false, -- off (Brice, 2026-10-21: "disable spawn drop", session time fell ~25% the day it went live): spawns
	-- stand on the SpawnLocation with Grab.SpawnProtection; true brings the drop back
	DropHeight = 338, -- every spawn starts limp this high over the SpawnLocation (the tower's bottom), just under the top
	-- room's floor (Obby.Top.TopRoom.Floor, y 345), and falls down the open middle of the tower
	Spread = 8, -- studs from the middle at most (random), so players spawning together don't land on each other
	SafeAfterUp = 2, -- protected while limp from the drop, then this long after standing up (Brice: "like 2 seconds")
	SafeMax = 15, -- protected this long at most (never got up: lag, AFK)
	Blur = 40, -- your screen starts this blurry (a BlurEffect's Size)...
	BlurHold = 0.25, -- ...stays so this long...
	BlurFade = 1, -- ...then clears over this long, while you fall (Brice: "a second or so where the screen is super blurry
	-- and fades into clearness about a second in")
	FadeOut = 0.7, -- dying: your screen goes black over this long, fully black just before you respawn (Players.RespawnTime)
	FadeIn = 0.8, -- spawning: back from black over this long (Brice, 2026-10-20: "a seamless fade in and out")
}

GameConfig.Obby = { -- the tower's pieces (Server/Obby.server.luau)
	StripDamage = 0.35, -- share of your full health a glowing white strip takes per touch (Brice, 2026-10-13: "33
	-- percent dmg when u touch it not 100"; 35 so three quick touches kill: health grows back ~1 a second, and 3 x 34
	-- a second apart left 1)
	StripEvery = 1, -- seconds before the strips can hurt the same body again (a touch fires many times)
}

GameConfig.Trolls = { -- players who died because of you this life (Server/Trolls.luau)
	Outline = 5, -- this many and your body gets a red line around it (Brice, 2026-10-13), until you die
	OutlineColor = Color3.fromRGB(255, 0, 0),
	-- $Trolls: the spendable currency (Brice, 2026-10-19; player attribute Cash, saved). Every Troll also pays $Trolls
	-- unless one of these says no (anti-farm, server only, never shown):
	CashMinPlayers = 3, -- fewer players than this in the server: no $Trolls (two friends farming each other)
	-- (Brice, 2026-10-19, after his first live test, 31 Trolls but 16 $Trolls: "less strict, simply disable it if there
	-- is less than 3 players": the two below are off at 0)
	CashSameVictim = 0, -- seconds before the same victim pays the same player again (0 = off; was 180)
	CashAfk = 0, -- a victim who hasn't moved by themselves for this long pays nothing (0 = off; was 60)
	CashPayback = 1, -- extra $Trolls for trolling whoever last trolled you...
	PaybackWindow = 60, -- ...within this many seconds
	BountyMax = 5, -- a victim with Outline+ Trolls pays their Troll count (the bounty), at most this (Brice, 2026-10-20: "a
	-- bounty should be 500 no more. dont want to make it easy to print money and they dont buy escapes"; was 10)
	CashValue = 100, -- dollars on screen per unit of Cash: each Troll pays $100 (Brice, 2026-10-20; Shared/Money)
	-- the player list's all-time Trolls column (leaderstats IntValue; its name is the header players see): "Lifetime
	-- Trolls" so nobody mistakes it for the $Trolls balance (Brice, 2026-10-20; was "Trolls")
	Column = "Lifetime Trolls",
	EscapeCash = 30, -- one Escape costs this many $Trolls (Brice, 2026-10-19: "30 trolls or something")
	-- held items for Cash, kept only until you die (Brice, 2026-10-21: "make speed coil and jump coil purchasable ... but
	-- you lose it when u die. and make fly swatter and pan ..."; he OK'd these prices: $1,000 / $1,000 / $2,000 /
	-- $3,000). Units like EscapeCash (x CashValue on screen). Sold in the Shop beside each pass's R$ button (Server/Shop
	-- remote CashBuy); owning the pass forever = one OWNED button instead.
	CashItems = { SpeedCoil = 10, JumpCoil = 10, FlySwatter = 20, FryingPan = 30 },
}

GameConfig.TrollButtons = { -- the troll course's red buttons (Server/TrollButtons.server.luau; Brice, 2026-10-13)
	Cooldown = 10, -- seconds a button waits after a press
	BoulderSize = 11, -- studs across: the boulder that drops onto the lane
	BoulderHeight = 60, -- it starts this high above where it lands (a red circle marks the spot while it falls)
	BoulderDamage = 0.5, -- share of max health it takes on impact (Brice: "50 percent dmg on impact and ragdolls you")
	BoulderPush = 26, -- studs/s it knocks you away (plus Up)
	BoulderUp = 22,
	BoulderRoll = 22, -- studs/s it rolls along the lane after landing (Target's Roll attribute), then off the end
	BoulderLife = 9, -- seconds before it's removed
	PopTime = 3, -- seconds the stepping balls stay gone (Brice: they "completely disappear")
	-- the coil course's two (Brice, 2026-10-13: "be creative, something different"; agent's picks)
	BeltSpeed = 6, -- studs/s the conveyor belt carries you forward
	BeltTroll = 50, -- trolled: it runs backward this fast for BeltTime, sweeping everyone off its start
	BeltTime = 3,
	SweepSpin = 1.05, -- rad/s the sweeper bar turns (one turn every 6 s): jump over it or it knocks you limp
	SweepTroll = 5, -- trolled: this fast for SweepTime
	SweepTime = 6,
	SweepPush = 40, -- studs/s a hit knocks you along the bar's way (plus SweepUp)
	SweepUp = 24,
}

GameConfig.Swings = { -- the troll course's swings (StarterPlayerScripts/Swings.local.luau; Brice, 2026-10-13)
	Period = 4, -- seconds for one swing out and back (was 3; Brice, 2026-10-17: half of players quit here)
	Angle = 7, -- degrees out from hanging straight down, each way (~2 studs each way on 16-stud ropes; was 14)
}

GameConfig.Admin = { -- the Admin pass's panel (Server/Admin.server.luau, Shared/AdminUI.luau; Brice, 2026-10-14)
	-- seconds between uses of each power, per admin (Brice, 2026-10-14: "rocket flip jail spin boom all have 1 min
	-- timer. size changing has no timer"; Time is the agent's)
	Cooldown = { Rocket = 60, Ragdoll = 60, Jail = 60, Spin = 60, Explode = 60, Size = 0.5, Time = 10 },
	-- (Size: no timer, Brice 2026-10-14; the half second only stops spam, the panel shows no countdown for it)
	JailTime = 10, -- (Brice)
	RocketUp = 170, -- studs/s straight up (they come down limp)
	SpinTime = 3, -- seconds spinning, then limp (Brice: "make a player spin then they ragdoll when spinning ends")
	SpinRate = 24, -- radians a second
	ExplodePush = 70, -- studs/s away, plus ExplodeUp
	ExplodeUp = 55,
	Sizes = { 0.5, 0.75, 1, 1.5, 2 }, -- (Brice: "shrink or grow a player up to x2 including self"; until they die)
	Times = { -- the map's time of day (Brice: back to normal when the admin who changed it leaves)
		{ Name = "Morning", Clock = 7 },
		{ Name = "Day", Clock = 14 },
		{ Name = "Sunset", Clock = 18 },
		{ Name = "Night", Clock = 0 },
	},
}

GameConfig.Lava = { -- the lava sea under the map (Server/Obby.server.luau -> Ragdolls.burn)
	Launch = 75, -- lava throws you up this fast, limp and on fire...
	Time = 1.3, -- ...and you die this long after touching it (back in the lobby after Players.RespawnTime)
	Drift = 0.6, -- studs/s the lava's surface slowly drifts (StarterPlayerScripts/Lava.local.luau)
}

GameConfig.Flail = { -- limp bodies flying through the air flail like they're scared (Shared/Flail)
	Speed = 9, -- how fast the arms windmill and the legs kick (the wave's rad/s)
	Torque = 2000, -- how hard each limb is pulled toward the flailing pose (hits and the joints' limits still win; at
	-- 400 / 25 the limbs only moved ~10 degrees a tenth of a second: still looked stiff)
	Response = 50, -- how quickly a limb follows it
	MinSpeed = 18, -- flailing starts while the body flies faster than this...
	RelaxSpeed = 10, -- ...and stops below this (landed): fully limp again
	Spin = 12, -- rad/s: rigs without the joint upgrade wave their limbs' spin instead
	-- (Brice, 2026-10-21: "more ragdoll-y as it falls": two looks to compare; Studio: workspace attribute DevFlail =
	-- "Pose" / "Loose" / "Wind" picks one live)
	Style = "Natural", -- "Pose" (above), "Loose" (the same pose, pulled softly), "Wind" (no pose: air drag) or "Natural"
	-- (Brice, 2026-10-21: "i want it to ragdoll as it falls and look natural": no pose; loose joints, a slow tumble, the
	-- air drag below)
	LooseSpeed = 5, -- Loose: slower waves...
	LooseTorque = 500, -- ...a soft pull...
	LooseResponse = 12, -- ...followed lazily, so the limbs flop around it
	Drag = 0.0045, -- Wind: per-stud/s squared, the air pushing on arms and legs (hands / feet full, upper limbs 0.6,
	-- head 0.3), so they trail up behind a fall; the torso gets it back so the fall's speed doesn't change
	Wobble = 0.25, -- Wind: sideways flutter, a share of the drag
	Friction = 6, -- Natural: the joints' friction while flying (limp on the ground: ~15; standing ~40), so limbs swing
	-- (2 until Brice, 2026-10-21: "a bit too loose now when ragdolling down")
	LegFriction = 12, -- Natural: hips, knees and ankles a little stiffer (8 until the same day)...
	DragCap = 110, -- Natural: the air pushes no harder than at this speed (a real body stops speeding up; a 300-stud
	-- drop reaches 360 studs/s, where the push folded the legs up)
	LegDrag = 0.35, -- ...and the air pushes the legs this share of the arms' (heavy legs hang; at full drag and loose
	-- hips the feet swung up level with the chest: Brice, 2026-10-21, "legs looked a bit off")
	Tumble = 1.2, -- Natural: rad/s the body slowly turns over, on an axis that drifts...
	TumbleEase = 1.5, -- ...eased into this fast (per s), so it never jerks
	Impact = 40, -- Natural: the body slowing this much in one frame (studs/s) = it hit something: joints back to
	ImpactHold = 1, -- the ragdoll's own friction, no tumble, for this long (s) (Brice, 2026-10-21: "slightly less bounce":
	-- loose and still tumbling, a straight drop skidded off at 60 studs/s)
}

GameConfig.Grab = {
	-- Brice: click (tap / R2) to grab: both arms swing out and grab the nearest player this close, or nothing
	GrabRange = 8, -- root to root (in front or to the side, not behind; Brice: 9 was "a little too strong", then 6
	-- "increase the range a bit, about a stud further than the length of the arms": the lunge's fingertips reach 2.66
	-- in front of the root, a body's front is 0.5 in front of its root; 6 already grabbed at 5.8; 7, then 2026-10-13
	-- "give it another stud of reach": 8)
	ServerRange = 14, -- the server allows a little more (lag)
	MaxSeconds = 120, -- Brice: held two minutes at most; the only other way out is the Escape product (no reset)
	Cooldown = 1, -- after a throw or a let-go before you can grab again
	SwingCooldown = 0.5, -- between grab swings (Brice: a 1 second cooldown, no spamming; 2026-10-14: "do .5"; the server
	-- takes 0.8 of it for lag; the Lunge, 0.4, still fits)
	PairCooldown = 3, -- Brice: after a hold, those two can't grab each other for this long (others can); 5 until
	-- 2026-10-13, then 3: "2 seconds they have time to stand, then 1 second left" (from the throw, not the stand-up)
	ReleaseApart = 0.6, -- seconds a thrown / dropped body can't touch whoever let it go (Brice, 2026-10-15: throwing,
	-- "sometimes their own body will grab me and pull me with them slightly", mostly mid-air; 0.35 until 2026-10-16:
	-- live the body reaches the thrower's screen a ping late and still passes through them then)
	SetDownPairCooldown = 1, -- the same after a SET DOWN (Brice, 2026-10-15: "when u sit them down its a 1 second delay
	-- rather than 3, only when setting them down"); none after an Escape
	SpawnProtection = 5, -- seconds of the spawn bubble when there's no drop (dummies, a drop that failed; players get
	-- GameConfig.Spawn's: limp + 2 s) (Brice: 5 s bubble, 5 s safe). Nobody can grab or knock you
	-- while a bubble (ForceField) is on you (Brice: "where the clear globe is around you, you shouldn't be allowed to
	-- be picked up"). The only spawn bubble is ours: Carry turns the SpawnLocations' own off.
	EscapeProtection = 10, -- after an Escape, nobody can grab or knock you this long, like the spawn bubble (Brice,
	-- 2026-10-14: "when escaping u should have a perm 10 second part where no one can grab u and little lock emojis
	-- are like popping out around u": Troll.local pops the locks)
	Lunge = 0.4, -- the grab: both arms lunge forward, then settle into the hold (Brice: "both your arms lunge to grab")
	PullIn = 0.25, -- the grabbed body glides into your arms this fast (it starts where it stood)
	SetDown = 0.2, -- SET DOWN (E / ButtonX / the phone button): the body glides from your arms to standing in front of
	-- you this fast, its held pose easing to standing, then it's free on its feet, not limp (Brice, 2026-10-14: "a set
	-- down button where they arent ragdolled, the animation when setting them down should be smooth like when picking
	-- up"; "simply drop someone rather than throw by pressing E"; 0.3 until 2026-10-15: "it doesnt feel very
	-- responsive")
	SetDownAhead = 3.5, -- studs in front of you (x your Admin Size) where they're stood up, facing you
	SetDownPad = Enum.KeyCode.ButtonX, -- gamepad: SET DOWN (R2 grabs / throws; X is the prompts' key, but they're off
	-- while you hold someone; ButtonB is Roblox's own back button)
	CarryBob = 0.5, -- while carrying, the walk animation's torso bob and rock are softened to this much
	ActionPad = Enum.KeyCode.ButtonR2, -- gamepad: grab, hold to charge a throw (mouse: click / hold, touch: tap / hold)
	EscapePad = Enum.KeyCode.ButtonX, -- gamepad: the ESCAPE button while you're held
}

GameConfig.Throw = {
	-- the farthest throw (Brice: ~65 studs was "a little too strong": a quarter shorter, ~49 studs; then 2026-10-14:
	-- "halve the power throwing has": half as far, ~24 studs; he tried half again (~12) and went back to this half;
	-- distance goes with speed squared, so half is both speeds x0.707: 69 / 68 -> 49 / 48); Shared/ThrowPath has the
	-- formula
	Speed = 49, -- forward, the way the thrower's character faces (not the camera)
	Up = 48, -- plus this much up (a high arc, ~24 studs on flat ground)
	ChargeTime = 1.2, -- hold the click (screen / R2) this long for the farthest throw; let go to throw
	MinPower = 0.3, -- a quick tap throws this share of the farthest distance (~15 studs)
	Swing = 0.14, -- the throw swing: arms and body swing up and forward, the body leaves the hands after this long
	SwingMove = Vector3.new(0, 1.4, -0.8), -- how far the body moves in the swing (up, forward from the hold)
	AimTime = 1.3, -- the aim line shows this many seconds of the flight (it stops where the body would land)
	AimWidth = 0.3, -- a plain white line (Brice: "a regular almost clear line")
	AimTransparency = 0.6,
	Spin = 9, -- rad/s tumble
	LeadTurn = 0.3, -- a thrown body's held end (CarryPoses Lead) swings round to lead the flight in about this long...
	LeadTorque = 6000, -- ...and is kept pointing along the flight this firmly (AlignOrientation) until it hits
	-- something or lands (Brice, 2026-10-19: "the body should essentially go head first after you push it")
	SuperChance = 0.12, -- sometimes it's a SUPER THROW...
	SuperScale = 1.65, -- ...this much harder
	PassBoost = math.sqrt(2), -- the x2 Throw pass (ShopItems.StrongThrow): twice as far (distance ~ speed squared)
	Bounce = 0.8, -- thrown bodies are bouncy (elasticity) while they fly and tumble...
	LandSpeed = 4, -- ...not once they've landed: slower than this (studs/s)...
	LandHold = 0.25, -- ...for this long (Brice, 2026-10-15: lying still they "jitter a little"; measured: bouncy, a
	-- resting body's limbs twitched up to 4.2 degrees a frame, not bouncy 1.0)...
	Rebounce = 15, -- ...and bouncy again when something sends it faster than this (another hit, a floor gone)
	Floppiness = 0.8, -- thrown / knocked bodies' joints: 0 = Roblox's own friction, 1 = none (Ragdoll Floppiness; the
	-- nuke too). 0.85 until 2026-10-15 (Brice: "slightly more firm, i wanna see it")
	KnockRadius = 4.5, -- a flying body knocks over players this close...
	KnockSpeed = 30, -- ...while it moves faster than this
	KnockFling = 45,
	BonkDrop = 40, -- losing this much speed in one step = a BONK (stars around the head)
	MinTime = 0.5, -- limp at least this long after a throw, then up once rested (1 s at the earliest: Falls.MinTime)
	MaxTime = 9,
	-- a thrown player's own game flies their body (Brice, 2026-10-21: "when someone throws me its super studdery", 300
	-- ping; OK'd the rule change, "sure"): the server decides the throw and hands the body over with its launch; their
	-- game starts the flight itself (Server/Throw, Falls.local). Off = the server flies every thrown body (as before)
	SelfFly = false, -- (true live 2026-10-21 for an hour: smooth for the thrown player, but Brice saw the bodies he
	-- threw "suuuper jitery": from their game to the server to his, twice the network; GameConfig.Smooth instead)
	SelfTimeout = 1.5, -- s: their game hasn't taken the flight over by then (gone, frozen): the server flies it
	SelfSlack = 12, -- studs: a self-flown body knocks people only while it's no farther from its launch than a throw
	-- could take it (plus this), and no faster (plus Slack studs/s); else the server takes it back
}

GameConfig.Smooth = { -- limp bodies your game doesn't simulate: a smooth copy on your screen (BodyCopy.local)
	On = true, -- (Studio: workspace attribute DevSmooth = false / true overrides it, to compare)
	Delay = 0.1, -- s: the copy plays the body's updates this far behind the newest one (gliding between them)...
	CatchUp = 1.5, -- ...its clock running faster / slower by this x how far off that it is...
	Faster = 0.25, -- ...at most 25% faster...
	Slower = 0.25, -- ...or slower
	MaxBehind = 0.5, -- s: farther behind than this (a burst after a long gap): it jumps to Delay behind
	TimeBySpeed = 4, -- studs/s: faster than this, an update's time comes from how far the body moved at its speed
	-- (they arrive in bursts); slower, from when it arrived
	Drift = 0.2, -- each update moves the timeline this share of the way back to real time
	Blend = 0.25, -- s: once the body is frozen at rest, the copy settles onto it over this long; the real one shows
	Follow = 25, -- 1/s: how fast the copy eases onto the timeline's place while fast...
	FollowSlow = 8, -- ...while slow (a body lying there arrives with network wobble)...
	FastSpeed = 20, -- ...(studs/s: between the two by speed up to this)
	Pose = 20, -- 1/s: how fast arms and legs ease onto the timeline's pose
	Ahead = 0.3, -- s: at most this long carried on along the arc past the newest update...
	LaunchAhead = 1.5, -- ...from a throw's launch (remote Launch: exact), this long
	LaunchWait = 2, -- studs: after a launch, updates count only once the body has left the launch spot this far on
	-- your screen (before, it still showed it held in the thrower's arms: the copy stalled, then flung after it)
	LaunchHold = 1, -- s: ...or after this long
	Clearance = 1, -- studs: the copy stops this far short of a wall or floor in its way
	MaxGap = 15, -- studs: farther off than this (a teleport): it jumps there
}

GameConfig.Group = { -- Brice's group: joining it unlocks the group room's see-through wall and its balloons
	Id = 564265,
	Name = "bbrriicceeWorks",
}

GameConfig.Balloons = { -- the group room's balloons: a hotbar item (press 1 to float, 1 again to drop)
	Rise = 2.5, -- studs/s up (Brice: "very slowly", then "slow it a little": ~2.3 minutes from the lobby to the top)
	TopY = 349.5, -- they lift you to here (feet at the top room's floor, top y 346; its west side is open) and hold you
	Drift = 6, -- studs/s sideways out from under something overhead, to open sky (Brice: don't get stuck)
	Lift = 40000, -- the most force they pull and keep you upright with (plenty for any avatar)
}

GameConfig.Playtime = { -- the playtime hall's see-through walls open as you play this visit (back to closed when you
	-- rejoin, like the reference's "lost on leave"); Brice's 5th photo: a "Time Left" countdown on the glass
	Unlocks = { 300, 600, 900, 1200 }, -- seconds after joining: the entrance wall, then the walls between the rooms
}

GameConfig.Nuke = { -- KILL EVERYONE (ShopItems.Nuke): a giant nuke falls on the tower's middle and blasts everyone else
	-- (Brice, 2026-10-16: "more rewarding", "<username> has nuked the server", "super cinematic and cool"; his picks:
	-- it kills everyone it hits, +1 Troll each for the buyer; the username in a banner and in chat; a 3-2-1 "NUKE
	-- INCOMING"; every camera watching it fall; a huge smoke shockwave)
	Warn = 3, -- seconds of the 3-2-1 "NUKE INCOMING" warning before it starts falling
	KillAfter = 1.2, -- seconds after the blast everyone it hit dies (in the air, limp: a Troll each for the buyer)
	Watch = true, -- every camera turns to watch the nuke fall, then lets go a moment before it lands
	Fall = 2.6, -- seconds from the sky to the ground
	From = 420, -- it starts this high (the tower's top is 320)
	Scale = 5, -- times the pedestal model (~29 studs long)
	Up = 100, -- studs/s up (~25 studs high)...
	Out = 45, -- ...and away from the middle, for everyone it hits (75 / 40 only lifted the noob 14 studs)
}

GameConfig.Carpet = { -- the Magic Carpet pass: a hotbar item; equipped, you sit on it and fly
	Speed = 80, -- studs/s toward where your camera looks while you move (look up to climb, down to dive; Brice,
	-- 2026-10-13: "x3 faster" from 40 to 120, then "too fast, slow it down 1/3rd")
	Rise = 44, -- studs/s straight up while you hold jump (scaled with Speed: 22, 66, 44)
	Bob = 0.45, -- studs: at rest the carpet slowly lifts this far and settles back (Brice: "like its hovering"; 0.8
	-- every 2.5 s was "a little" too much)...
	BobTime = 3.2, -- ...once every this many seconds
	Force = 60000, -- the most force / torque that flies and turns you (plenty for any avatar)
	Turn = 50, -- how quickly you turn to face where the camera looks (Brice: 12 couldn't keep up with sharp turns)
	Pitch = 50, -- degrees: you and the carpet tip up / down with the camera this far at most (Brice: look up = it
	-- looks up)
	Smoke = 80, -- puffs a second of its smoke trail at full speed (Brice: "a lil smoke trail"; none while hovering)
	Seat = Vector3.new(0, -1.55, -0.6), -- the carpet's top middle from your HumanoidRootPart (under you, legs on it)
	PoorScale = 0.325, -- the Poor Man's Carpet (the troll course's prize) flies this times as fast (Brice: "1/2 the
	-- speed", then "a little slower": 32, then "like 26 studs a s": 26 studs/s)
}

GameConfig.SpeedCoil = { -- the Speed Coil pass (8 R$, the red coil): a held item; while it's in your hand you run faster
	WalkSpeed = 32, -- (Roblox's normal is 16)
}

GameConfig.JumpCoil = { -- the Jump Coil pass (8 R$, the blue coil): while it's in your hand you jump higher
	JumpHeight = 18, -- studs (Roblox's normal is 7.2; under Falls.RagdollHeight, so landing on the same floor
	-- never ragdolls you)
}

GameConfig.Swatter = { -- the Fly Swatter pass: a held item; click (tap / R2) slaps right to left: whoever the
	-- swatter's head touches during the sweep gets knocked away and to your left (only the head: Brice, 2026-10-14)
	Range = 9, -- studs, root to root: the farthest hit the server accepts (the head reaches ~4.5; the rest is lag slack)
	Push = 12, -- studs/s away from you...
	Up = 18, -- ...and up: a few studs, limp, sliding included (Brice: "push them a few studs ragdolling them"; a
	-- dummy went 19 studs at 30 / 22, 7.6 at 15 / 20, 6 at 12 / 18)
	Cooldown = 0.8, -- between swings (hit or miss)
	AfterGetUp = 1, -- a hit: the one you hit is safe from your swatter until they could get up, plus this long
	-- (Brice: "1 second longer than the time it takes for someone to get up ... so u arent abused by it"; 2026-10-14:
	-- "u can still hit, it just doesnt affect the person u last hit": others can be slapped meanwhile; not the grapple)
	HitWindow = 0.3, -- seconds after the click while the head can hit (the sweep across your front; Troll.local's
	-- swing lasts 0.45, the sweep ends at 0.27)
	HoldBob = 0.4, -- holding it, the run's torso bob and rock are softened to this much (Brice, 2026-10-14: "it should
	-- look smoother as u hold it and run": the arm held still, but the torso's rock swung the head 1.5 studs up and down)
}

GameConfig.FryingPan = { -- the Frying Pan (the playtime hall's room 3; Brice, 2026-10-15): swung and hits like the fly
	-- swatter ("work just like the fly swatter": GameConfig.Swatter's reach, push, cooldown and safe time), plus damage
	Damage = 5, -- health a hit takes, only from a swing that lands and knocks them limp ("just touching someone does no
	-- dmg. only when you click and it comes in contact w someone"; 9, then "lets make it do 5dmg")
	Force = 2, -- times the swatter's knock (Swatter.Push / Up) a hit sends them flying (Brice, 2026-10-15: "x2 the
	-- strength of ragdolling like the force of the swatter")
}

GameConfig.Grapple = { -- the Grapple Hook pass: a held item; click (tap / R2) fires the hook where you aim
	Range = 125, -- studs (Brice: "like 100"; 2026-10-14: "make the regular grapple hook go to 125 studs")
	HookSpeed = 350, -- the hook flies out this fast (125 studs: ~0.36 s)
	Pull = 110, -- hooked a wall or floor: it pulls you there this fast...
	MaxPull = 2, -- ...for at most this long
	Hop = 30, -- studs/s up when you get there (onto a ledge)
	Force = 80000, -- the most force the pull uses (plenty for any avatar)
	YankTime = 0.35, -- hooked a player: they fly limp to land YankLand studs in front of you, in this long...
	YankSpeed = 150, -- ...plus a second per this many studs away
	YankLand = 6, -- (they slide on a few studs: aimed 4 in front, a dummy hooked 40 studs away ended 5 behind you)
	YankBelow = 2, -- hooked someone this far below you: they fly up over your head (Brice, 2026-10-14: "throw the
	-- person slightly over ur head ... they wouldnt hit the floor under u and not make it up": aimed in front of you,
	-- they flew at the ledge's edge and fell back; aimed at you, they bounced off you and slid back off the edge)...
	YankOver = 6, -- ...topping out this far above your middle (their body clears your head)...
	YankPast = 2.5, -- ...this far behind you, where they stop going forward...
	YankDrop = 4, -- ...and drop, drifting on at this speed, onto the floor behind you
	Cooldown = 1, -- between shots, yanks included (Brice took back a longer wait after a yank, 2026-10-13)
}

GameConfig.Music = { -- background music (StarterPlayerScripts/Music.local.luau; Brice, 2026-10-14: "very slight, turn
	-- offable, fun energetic, won't get old"; his picks from docs/SOUNDS.md, played in turn, round and round)
	Tracks = { -- (Brice, 2026-10-14: "remove cheat code and game lobby. funky will loop")
		9038367768, -- Funky Disco Beats (APM)
	},
	Volume = 0.075, -- (0.15 at first; Brice, 2026-10-14: "make volume half of what it is now")
	LobbyOnly = false, -- true: full in the lobby (Workspace.Base's box below), faded out on the tower and the courses
	-- (it was true; Brice, 2026-10-14: "the music stays in the lobby it doesnt follow the character?": everywhere now)
	LobbyMin = Vector3.new(-52, -20, -85),
	LobbyMax = Vector3.new(120, 32, 41), -- (the tower's level 2 starts at y 32)
	Fade = 1.5, -- seconds to fade in or out
}

GameConfig.Daily = { -- the Daily Rewards wheel (Server/Daily.server.luau, Shared/DailyUI.luau; Brice, 2026-10-14)
	Every = 24 * 3600, -- seconds after your last free claim until the next ("24hr after last spin")
	Grace = 48 * 3600, -- claim again within this long of the last claim and the streak goes on, else day 1 (agent's pick)
	Days = 7, -- the streak: day N gives N free spins, after day 7 back to day 1 (Brice: "day 2 is 2 spins. 3 is 3 spins.
	-- etc. it resets after 7 days")
	Duplicate = 3, -- a forever item you already own turns into this many spins (Brice's pick)
	SpinTime = 5, -- seconds the wheel turns before it stops on the prize
	Rare = 1, -- a prize at this % or less flashes gold and is told to the whole server
	-- the slices, in order round the wheel (clockwise from the top). Chance = % (Brice OK'd these, 2026-10-14; never
	-- change them without his go-ahead). Kind: Forever (owned for good, saved: Owns<Item>), Life (in your hand until
	-- you die: ItemTake free), Grant (as if bought: ItemGranted Item, Count times), Spin (Count more spins).
	Prizes = {
		{ Key = "Grapple", Name = "GRAPPLE HOOK", Sub = "FOREVER", Chance = 0.1, Kind = "Forever", Item = "GrappleHook", Icon = 109673405281590, Color = Color3.fromRGB(255, 196, 40) },
		{ Key = "Escape1", Name = "1 ESCAPE", Chance = 25, Kind = "Grant", Item = "Escape", Count = 1, Icon = 113974783454125, Color = Color3.fromRGB(58, 160, 255) },
		{ Key = "Carpet", Name = "MAGIC CARPET", Sub = "FOREVER", Chance = 1, Kind = "Forever", Item = "MagicCarpet", Icon = 116968208264954, Color = Color3.fromRGB(166, 107, 255) },
		{ Key = "Swatter", Name = "FLY SWATTER", Sub = "UNTIL DEATH", Chance = 14, Kind = "Life", Item = "FlySwatter", Icon = 104895571466809, Color = Color3.fromRGB(53, 199, 89) },
		{ Key = "Speed", Name = "SPEED COIL", Sub = "FOREVER", Chance = 3, Kind = "Forever", Item = "SpeedCoil", Icon = 114781932249026, Color = Color3.fromRGB(235, 70, 70) },
		{ Key = "Skip", Name = "UNLOCK ROOM", Sub = "PLAYTIME", Chance = 17, Kind = "Grant", Item = "PlaytimeSkip", Count = 1, Icon = 111366753438736, Color = Color3.fromRGB(255, 140, 40) },
		{ Key = "Throw", Name = "x2 THROW", Sub = "FOREVER", Chance = 1, Kind = "Forever", Item = "StrongThrow", Icon = 111380216989857, Color = Color3.fromRGB(255, 196, 40) },
		{ Key = "Spin", Name = "SPIN AGAIN", Chance = 15.9, Kind = "Spin", Count = 1, Color = Color3.fromRGB(58, 160, 255) },
		{ Key = "Jump", Name = "JUMP COIL", Sub = "FOREVER", Chance = 3, Kind = "Forever", Item = "JumpCoil", Icon = 99258798000919, Color = Color3.fromRGB(40, 190, 230) },
		{ Key = "GrappleLife", Name = "GRAPPLE HOOK", Sub = "UNTIL DEATH", Chance = 8, Kind = "Life", Item = "GrappleHook", Icon = 109673405281590, Color = Color3.fromRGB(255, 140, 40) },
		{ Key = "Nuke", Name = "KILL EVERYONE", Sub = "FREE NUKE", Chance = 1, Kind = "Grant", Item = "Nuke", Count = 1, Icon = 95271123198078, Color = Color3.fromRGB(235, 70, 70) },
		{ Key = "Escape3", Name = "3 ESCAPES", Chance = 6, Kind = "Grant", Item = "Escape", Count = 3, Icon = 113974783454125, Color = Color3.fromRGB(53, 199, 89) },
		{ Key = "CarpetLife", Name = "MAGIC CARPET", Sub = "UNTIL DEATH", Chance = 5, Kind = "Life", Item = "MagicCarpetTop", Icon = 116968208264954, Color = Color3.fromRGB(166, 107, 255) },
	},
}

GameConfig.Board = { -- the all-time leaderboard on the lobby's north wall, by playtime or by Trolls
	-- (Server/TrollsBoard.server.luau, StarterPlayerScripts/TrollsBoard.local.luau; Brice, 2026-10-15)
	Hidden = { [24843474] = true }, -- never on the board (Brice: "pelase hide myself from the leaderboard")
	Shown = 100, -- rows, scrollable (Brice, 2026-10-15: "top 25 and scrollable", then 2026-10-16: "u didnt update it to
	-- show top 100 its only 25")
	RankPages = 5, -- pages of 100 read for ranks, per list: a player further down than that is shown "500+" (two lists
	-- read every ReadEvery: 10 reads per 2 minutes, inside a server's 5 + 2 per player a minute)
	ReadEvery = 120, -- seconds between reads of the board's store
	UpdateEvery = 10, -- seconds between merges of this server's players (live) into it
	WriteEvery = 60, -- seconds between posts of each player's total
}

-- passes Brice gives away (Roblox can't hand out a game pass itself): UserId -> ShopItems keys the game treats as owned
-- (Server/Shop's join check), the same as buying them, for as long as they're listed here
GameConfig.Gifts = {
	[11436451905] = { "GrappleHook" }, -- bela075466 (Brice, 2026-10-14: "give this person the grapple please")
	[1816205948] = { "Admin" }, -- indeednt, display name Jonchu (Brice, 2026-10-14: "give jonchu aka indeednt admin powers")
}

return GameConfig
