-- Ragdoll Kit numbers (the core module's own live in Ragdoll.Settings). Units: studs, seconds, studs/s. These are the
-- values Ragdoll Troll Tower shipped with (2026-10-14); change them per game.
local Config = {}

Config.Falls = { -- big falls ragdoll you mid-air (RagdollServer + RagdollClient)
	RagdollHeight = 40, -- dropping this far below your highest point since leaving the ground ragdolls you mid-air
	FallingSpeed = 40, -- ...while falling faster than this (a 20-stud drop reaches ~88; climbing down never does)
	MinTime = 1.5, -- limp at least this long, then up once the body has rested Ragdoll.Settings.SettleHold (0.5 s):
	-- 2 s at the earliest
	MaxTime = 7, -- ready to get up by then even if the body never comes to rest
	StandBlend = 0.5, -- seconds: getting up, every screen blends the body from how it lay to standing (RagdollClient)
}

-- options for a knock, throw or hit: Ragdoll.start(character, Config.Knock) then Ragdoll.fling(...) (README)
Config.Knock = { Settle = true, MinTime = 1.5, MaxTime = 9, Floppiness = 0.85 }

Config.Flail = { -- limp bodies flying through the air flail like they're scared (Flail.luau)
	Speed = 9, -- how fast the arms windmill and the legs kick (the wave's rad/s)
	Torque = 2000, -- how hard each limb is pulled toward the flailing pose (hits and the joints' limits still win; at
	-- 400 / 25 the limbs only moved ~10 degrees a tenth of a second: still looked stiff)
	Response = 50, -- how quickly a limb follows it
	MinSpeed = 18, -- flailing starts while the body flies faster than this...
	RelaxSpeed = 10, -- ...and stops below this (landed): fully limp again
	Spin = 12, -- rad/s: rigs without the joint upgrade wave their limbs' spin instead
}

return Config
