-- Gameplay numbers (ragdoll uses, grab and throw). Map numbers: ServerScriptService/Server/Map/MapConfig.
-- Shared: the client reads the keys and distances from here too. Units: studs, seconds, studs/s.
local GameConfig = {}

GameConfig.Falls = {
	RagdollSpeed = 95, -- falling faster than this (about a 23-stud drop) turns you into a ragdoll mid-air
	MinTime = 1.2, -- limp at least this long, then up once the body comes to rest
	MaxTime = 7,
}

GameConfig.Lava = {
	Launch = 75, -- lava throws you up this fast...
	Time = 1.3, -- ...and you're back on your checkpoint this long after touching it
}

GameConfig.Flail = {
	Every = 0.12, -- how often flying ragdolls kick their arms and legs
	Strength = 22, -- rad/s per kick
	MinSpeed = 18, -- only while the body flies faster than this
}

return GameConfig
