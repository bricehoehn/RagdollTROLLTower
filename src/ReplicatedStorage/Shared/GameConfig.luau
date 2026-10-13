-- Gameplay numbers (ragdoll uses, grab and throw). The map is built in the place (docs/DEVELOPER_NOTES.md "State").
-- Shared: the client reads the keys and distances from here too. Units: studs, seconds, studs/s.
local GameConfig = {}

GameConfig.Falls = {
	RagdollHeight = 20, -- dropping this far below your highest point since leaving the ground ragdolls you mid-air
	FallingSpeed = 40, -- ...while falling faster than this (a 20-stud drop reaches ~88; climbing down never does)
	MinTime = 1.2, -- limp at least this long, then up once the body comes to rest
	MaxTime = 7,
}

GameConfig.Lava = { -- (no lava in the map yet: Ragdolls.burn is ready for when it comes back)
	Launch = 75, -- lava throws you up this fast...
	Time = 1.3, -- ...and you're back on your checkpoint this long after touching it
}

GameConfig.Flail = { -- flying ragdolls wave their arms and legs (smoothly: sudden kicks made the limbs twitch)
	Strength = 12, -- rad/s: how hard each limb's spin waves
	Response = 6, -- how quickly a limb's spin follows the wave (per second)
	MinSpeed = 18, -- only while the body flies faster than this
}

GameConfig.Grab = {
	-- Brice: click (tap / R2) to grab: both arms swing out and grab the nearest player this close, or nothing
	GrabRange = 6, -- (in front or to the side, not behind; Brice: 9 was "a little too strong")
	ServerRange = 14, -- the server allows a little more (lag)
	MaxSeconds = 120, -- Brice: held two minutes at most; the only other way out is the Escape product (no reset)
	Cooldown = 1, -- after a throw or a let-go before you can grab again
	SwingCooldown = 1, -- between grab swings (Brice: a 1 second cooldown, no spamming)
	PairCooldown = 5, -- Brice: after a hold, those two can't grab each other for this long (others can)
	SpawnProtection = 5, -- seconds of the spawn bubble (Brice: 5 s bubble, 5 s safe). Nobody can grab or knock you
	-- while a bubble (ForceField) is on you (Brice: "where the clear globe is around you, you shouldn't be allowed to
	-- be picked up"). The only spawn bubble is ours: Carry turns the SpawnLocations' own off.
	Lunge = 0.4, -- the grab: both arms lunge forward, then settle into the hold (Brice: "both your arms lunge to grab")
	PullIn = 0.25, -- the grabbed body glides into your arms this fast (it starts where it stood)
	CarryBob = 0.5, -- while carrying, the walk animation's torso bob and rock are softened to this much
	ActionPad = Enum.KeyCode.ButtonR2, -- gamepad: grab, hold to charge a throw (mouse: click / hold, touch: tap / hold)
	EscapePad = Enum.KeyCode.ButtonX, -- gamepad: the ESCAPE button while you're held
}

GameConfig.Throw = {
	-- the farthest throw (Brice: ~65 studs was "a little too strong": a quarter shorter, ~49 studs; distance goes with
	-- speed squared, so both speeds are x0.866); Shared/ThrowPath has the formula
	Speed = 69, -- forward, the way the thrower's character faces (not the camera)
	Up = 68, -- plus this much up (a high arc: about 0.7 s in the air on flat ground, ~49 studs)
	ChargeTime = 1.2, -- hold the click (screen / R2) this long for the farthest throw; let go to throw
	MinPower = 0.3, -- a quick tap throws this share of the farthest distance (~15 studs)
	Swing = 0.14, -- the throw swing: arms and body swing up and forward, the body leaves the hands after this long
	SwingMove = Vector3.new(0, 1.4, -0.8), -- how far the body moves in the swing (up, forward from the hold)
	AimTime = 1.3, -- the aim line shows this many seconds of the flight (it stops where the body would land)
	AimWidth = 0.3, -- a plain white line (Brice: "a regular almost clear line")
	AimTransparency = 0.6,
	Spin = 9, -- rad/s tumble
	SuperChance = 0.12, -- sometimes it's a SUPER THROW...
	SuperScale = 1.65, -- ...this much harder
	Bounce = 0.8, -- thrown bodies are bouncy (elasticity) until they get up
	KnockRadius = 4.5, -- a flying body knocks over players this close...
	KnockSpeed = 30, -- ...while it moves faster than this
	KnockFling = 45,
	BonkDrop = 40, -- losing this much speed in one step = a BONK (stars around the head)
	MinTime = 2.2, -- limp at least this long after a throw (about 1.5 s on the ground after a normal throw)
	MaxTime = 9,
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
	Fall = 2.6, -- seconds from the sky to the ground
	From = 420, -- it starts this high (the tower's top is 320)
	Scale = 5, -- times the pedestal model (~29 studs long)
	Up = 100, -- studs/s up (~25 studs high)...
	Out = 45, -- ...and away from the middle, for everyone it hits (75 / 40 only lifted the noob 14 studs)
}

GameConfig.Carpet = { -- the Magic Carpet pass: a hotbar item; equipped, you sit on it and fly
	Speed = 40, -- studs/s toward where your camera looks while you move (look up to climb, down to dive)
	Rise = 22, -- studs/s straight up while you hold jump
	Force = 60000, -- the most force / torque that flies and turns you (plenty for any avatar)
	Turn = 12, -- how quickly you turn to face where the camera looks
	Seat = Vector3.new(0, -1.55, -0.6), -- the carpet's top middle from your HumanoidRootPart (under you, legs on it)
}

return GameConfig
