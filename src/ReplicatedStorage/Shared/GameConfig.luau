-- Gameplay numbers (ragdoll uses, grab and throw). The map is built in the place (docs/DEVELOPER_NOTES.md "State").
-- Shared: the client reads the keys and distances from here too. Units: studs, seconds, studs/s.
local GameConfig = {}

GameConfig.Falls = {
	RagdollSpeed = 95, -- falling faster than this (about a 23-stud drop) turns you into a ragdoll mid-air
	MinTime = 1.2, -- limp at least this long, then up once the body comes to rest
	MaxTime = 7,
}

GameConfig.Lava = { -- (no lava in the map yet: Ragdolls.burn is ready for when it comes back)
	Launch = 75, -- lava throws you up this fast...
	Time = 1.3, -- ...and you're back on your checkpoint this long after touching it
}

GameConfig.Flail = {
	Every = 0.12, -- how often flying ragdolls kick their arms and legs
	Strength = 22, -- rad/s per kick
	MinSpeed = 18, -- only while the body flies faster than this
}

GameConfig.Grab = {
	PromptRange = 9, -- the Grab prompt shows this close to another player
	ServerRange = 14, -- the server allows a little more (lag)
	MaxSeconds = 60, -- Brice: a grab lasts one minute at most, then you're let go
	Cooldown = 1, -- after a throw or a let-go before you can grab again
	Immunity = 3, -- after being let go or getting up from a throw, nobody can grab you for this long
	SpawnProtection = 4, -- seconds of bubble after spawning: can't be grabbed
	ThrowKey = Enum.KeyCode.Q,
	ThrowPad = Enum.KeyCode.ButtonR2,
	EscapeKey = Enum.KeyCode.E, -- (the Grab prompts are hidden while you're carried)
	EscapePad = Enum.KeyCode.ButtonX,
}

GameConfig.Throw = {
	Speed = 80, -- forward, where the thrower looks
	Up = 78, -- plus this much up (a high arc: about 0.8 s in the air on flat ground, ~65 studs)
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

return GameConfig
