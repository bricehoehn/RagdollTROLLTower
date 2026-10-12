-- Every sound and music track, in one place so Brice can swap any by ear. Only Roblox-licensed audio (Pro Sound
-- Effects / APM Music from the Creator Store, or Roblox's built-in client sounds), all checked to load in this game
-- (2026-10-12). Volume 0-1, Speed = pitch.
local Sounds = {}

Sounds.Effects = {
	Grab = { Id = "rbxassetid://9114758494", Volume = 0.6, Speed = 1.1 }, -- Hand Clap 5 (Pro Sound Effects)
	Throw = { Id = "rbxassetid://9120972321", Volume = 0.8, Speed = 0.9 }, -- Wood Whoosh Quick Swings 4 (PSE)
	SuperThrow = { Id = "rbxassetid://9120972724", Volume = 1, Speed = 0.7 }, -- Wood Whoosh Quick Swings 5 (PSE)
	Bonk = { Id = "rbxassetid://9113534372", Volume = 1, Speed = 0.8 }, -- Body Pats Cloth Hits 27 (PSE)
	Ouch = { Id = "rbxasset://sounds/ouch.ogg", Volume = 0.8, Speed = 1 }, -- Roblox built-in
	Oof = { Id = "rbxasset://sounds/oof.ogg", Volume = 0.8, Speed = 1 }, -- Roblox built-in
	Slap = { Id = "rbxassetid://9114758204", Volume = 1, Speed = 0.85 }, -- Hand Clap 1 (PSE)
	Hammer = { Id = "rbxassetid://9118269493", Volume = 0.7, Speed = 1.15 }, -- Robot Impact Clangy Heavy 2 (PSE)
	Swing = { Id = "rbxassetid://9120972321", Volume = 0.45, Speed = 1.3 }, -- the throw whoosh, higher
	Escape = { Id = "rbxassetid://9116421639", Volume = 0.7, Speed = 1 }, -- Magic Transformation 8 (PSE)
	Unlock = { Id = "rbxassetid://9116421639", Volume = 0.5, Speed = 1.2 },
	Boom = { Id = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.8, Speed = 1 }, -- Roblox built-in
}

-- background music (the HUD's Music button turns it on / off), shuffled
Sounds.Music = {
	{ Id = "rbxassetid://1842435459", Name = "Happy Time" }, -- APM Music
	{ Id = "rbxassetid://1839886115", Name = "The Sunny Side" },
	{ Id = "rbxassetid://1839893369", Name = "Happy Go Lively" },
	{ Id = "rbxassetid://1844397395", Name = "Busy Hour" },
}
Sounds.MusicVolume = 0.25

return Sounds
