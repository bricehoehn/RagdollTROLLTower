--!strict
-- The game's sound effects (Brice's picks by ear, 2026-10-14; the options: docs/SOUNDS.md). Client only: every game
-- plays its own copy where it happens, from the events it already gets (Fx remote, the grapple's shot, a limp body
-- landing), so nothing extra goes over the network. Roblox-licensed libraries only (ProSoundEffects).
--   Boom: the nuke landing, everywhere at once (deeper and longer: played slower, the bass pushed up, a reverb tail).
--   Swat: the fly swatter hitting someone (played from 0.32 s: the clip is near-silent until the crack at 0.34-0.5,
--   loudest 0.41; Brice, 2026-10-16: the sound was "delayed a bit" live). Pan1 / Pan2: the frying pan hitting someone, either one at random (Brice,
--   2026-10-15); both clank from the first 0.02 s, peak RMS 0.25 (the swatter's 0.31 at 0.9: so 1.1). Whoosh1 /
--   Whoosh2: a quiet bit of air on every swing of the swatter and the pan, either one at random (Brice, 2026-10-15: "1
--   and 2 both completely random"); measured: silent for 0.13 s, loudest at 0.21 (RMS 0.022 / 0.032, a tenth of the
--   clank: "very subtle"), gone by 0.30; played from 0.10, so loudest WHOOSH_PEAK after it starts. GrappleShot / GrappleZip: the hook flying out / catching and pulling.
--   Land: a limp body slamming into something (Sfx.local), "a lil louder". Only its first slam: the clip is a body
--   falling down stairs, silent for 0.09 s (measured: AudioAnalyzer RMS 0.003 until 0.09, the hit 0.11-0.26) with two
--   more thumps at 0.83 and 1.45 s; Brice heard it "a bit late" (2026-10-14).
--   Round 2 (Brice's picks, 2026-10-14): Throw (you're thrown), Grab (someone grabs you), Bought (a Robux buy: only
--   the buyer hears it), TrollPress (a TROLL pad pressed), Escape, Rocket (admin), Spin (admin: loops while you spin),
--   Jail (admin: the cage slams down). NukeFall + NukeSiren: while the nuke drops (GameConfig.Nuke.Fall 2.6 s),
--   everywhere; the siren cut to the fall and "not super loud" (Brice). Measured: the fall clip is even for 2 s and
--   fades out by 3 s, so it leads into the boom; the siren is a steady klaxon for 6.9 s.
-- `from` / `to`: play only that part of the clip (seconds into it; each clip's silent start and quiet end measured
-- with AudioAnalyzer RMS, 2026-10-14).
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Sounds = {}

type Def = { id: number, volume: number, speed: number?, bass: boolean?, reach: number?, from: number?, to: number? }
Sounds.List = {
	Boom = { id = 9114554567, volume = 1.4, speed = 0.7, bass = true }, -- Gas Fire Explosion 3 (SFX)
	Swat = { id = 9120660382, volume = 0.9, from = 0.32 }, -- Whip Cracks 2 (SFX): silent until 0.32 s (crack 0.34-0.5)
	Pan1 = { id = 9125782351, volume = 1.1 }, -- Pot Clank Hit Metal Pan Some Ring Handle Stove 8 (SFX): bang + ring, 1.7 s
	Pan2 = { id = 9125781459, volume = 1.1 }, -- Pot Clank Hit Metal Pan Some Ring Handle Stove 6 (SFX): short, 0.7 s
	Whoosh1 = { id = 9118006568, volume = 1.4, from = 0.1, to = 0.45 }, -- Racquet Swish Badminton Racquet 17 (SFX)
	Whoosh2 = { id = 9118007920, volume = 1, from = 0.1, to = 0.42 }, -- Racquet Swish Badminton Racquet 33 (SFX)
	GrappleShot = { id = 9120629528, volume = 0.8 }, -- Web Whoosh Fast Heavy Swooshes 3 (SFX)
	GrappleZip = { id = 9125807267, volume = 0.8 }, -- Rising Whoosh, Fast Zip (SFX)
	Land = { id = 9113470178, volume = 1.6, from = 0.09, to = 0.6 }, -- Body Fall Heavy 3 (SFX)
	Throw = { id = 9126229255, volume = 0.8, from = 0.05 }, -- Whoosh By Fast Airy Swooshing Whipping Thuds (SFX)
	Grab = { id = 9116258509, volume = 0.8, to = 0.9 }, -- Leg Grab Toss Body 1 (SFX): the grab, not the toss after
	Bought = { id = 9126073001, volume = 1.5, from = 0.12 }, -- Synth Sparkle Tone, Bell Ding (SFX)
	TrollPress = { id = 16480560696, volume = 1 }, -- Roblox_Pinball_Giant_Button_Press_02
	Escape = { id = 9125640290, volume = 1.2, from = 0.05 }, -- Magic Poofs Short Breathy Bursts (SFX)
	Rocket = { id = 12222065, volume = 0.9 }, -- Roblox's Launching rocket.wav
	Jail = { id = 9116632772, volume = 1 }, -- Metal Gate Slam 1 (SFX): the admin's cage dropping
	NukeFall = { id = 9126223866, volume = 1.5 }, -- White Noise to Rumble, Descending Synth Burst (SFX)
	NukeSiren = { id = 9118805558, volume = 0.45, to = 2.6 }, -- Sci-Fi Alarm, Buzzy Whining Klaxon 1 (SFX)
	Spin = { id = 9125419776, volume = 1.2, from = 0.42, to = 0.8 }, -- Cable Swish, Thick Spinning (SFX): one swish, looped
	-- the Troll pop (Hud.local; Brice's picks, 2026-10-20): TrollCash when "+$100" pops up (freesound 209578 "Cash Register
	-- Purchase" by Zott820, CC0, uploaded to the game's group; measured: silent until 0.09 s, loud 0.11-0.45 (RMS up to
	-- 0.18), a tail to 1.5), TrollTing when it lands on the money noob (Brice swapped the coin bounce for Roblox's
	-- purchase sound; measured: loud at once, RMS 0.135, gone by 0.65 s)
	TrollCash = { id = 79092241399434, volume = 0.9, from = 0.08, to = 1.6 }, -- Cash Register Purchase (freesound, CC0)
	TrollTing = { id = 17208380755, volume = 1, to = 0.7 }, -- Roblox GUI - Purchase
} :: { [string]: Def }

local LOUDNESS = 0.75 -- every effect at 3/4 of its volume below (Brice, 2026-10-14: "make all sounds 25 percent quieter")
local REACH = 140 -- studs: a 3D sound fades out to nothing this far away

local function make(def: Def, scale: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. def.id
	sound.Volume = def.volume * scale
	sound.PlaybackSpeed = def.speed or 1
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = def.reach or REACH
	if def.bass then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.LowGain = 8
		eq.MidGain = 0
		eq.HighGain = -5
		eq.Parent = sound
		local tail = Instance.new("ReverbSoundEffect")
		tail.DecayTime = 3
		tail.Density = 1
		tail.Diffusion = 1
		tail.DryLevel = 0
		tail.WetLevel = -8
		tail.Priority = 1
		tail.Parent = sound
	end
	return sound
end

local function finish(sound: Sound, holder: Instance?)
	local function gone()
		sound:Destroy()
		if holder then
			holder:Destroy()
		end
	end
	sound.Ended:Once(gone)
	task.delay(12, function()
		if sound.Parent then
			gone()
		end
	end)
end

-- one loaded copy of each sound, kept for good; every play is a clone of it. A brand-new Sound loads its clip first:
-- measured 0.2 s and more before it made a sound (Brice heard the landing "a bit late"), a clone of a loaded one
-- starts within 1-2 frames. (ContentProvider:PreloadAsync on the ids didn't help.)
local templates: { [string]: Sound } = {}
local folder: Folder? = nil
function Sounds.preload()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "SfxTemplates"
	f.Parent = SoundService
	folder = f
	for name, def in Sounds.List do
		local sound = make(def, 1)
		sound.Name = name
		sound.Parent = f
		templates[name] = sound
	end
end

-- a held item's hit, by its Fx "Hit" text: the swatter's whip crack, the frying pan's clank (either one at random each
-- hit: Brice, "randomly, not back and forth"). The swinger's own game plays it the moment it sees the hit
-- (Items.local: no wait for the server's answer, a whole round trip on a live server; Brice heard the clank "like half
-- a second late"), everyone else from the server's Fx (Sfx.local), not twice: the swinger's game marks the one hit
-- (attribute HitHeardAt, on its own screen only). False: no sound for that text.
local HIT_SOUNDS = { ["SWAT!"] = { "Swat" }, ["BONK!"] = { "Pan1", "Pan2" } }
function Sounds.hit(text: any, at: Instance?): boolean
	local names = HIT_SOUNDS[text]
	if not names then
		return false
	end
	Sounds.play(names[math.random(#names)], at)
	return true
end

-- a swing's whoosh (Whoosh1 or Whoosh2 at random); it is loudest WHOOSH_PEAK seconds after it starts
Sounds.WHOOSH_PEAK = 0.11
function Sounds.whoosh(at: Instance?)
	Sounds.play(if math.random(2) == 1 then "Whoosh1" else "Whoosh2", at)
end

-- play `name` at `at` (a part or attachment it follows, or a spot in the world), or everywhere when `at` is nil;
-- `scale` turns it down or up (1 = as set above); `loopFor`: round and round for that many seconds
function Sounds.play(name: string, at: (Instance | Vector3)?, scale: number?, loopFor: number?)
	local def = Sounds.List[name]
	local me = Players.LocalPlayer
	if not def or (me and me:GetAttribute("SettingSounds") == false) then
		return -- (Settings: sound effects off)
	end
	local template = templates[name]
	local sound = if template then template:Clone() else make(def, 1)
	sound.Volume = def.volume * LOUDNESS * (scale or 1)
	sound.Name = "Sfx_" .. name
	local holder: Instance? = nil
	if typeof(at) == "Vector3" then
		local spot = Instance.new("Attachment")
		spot.Name = "Sfx_" .. name
		spot.Position = at -- (Terrain sits at the world's origin)
		spot.Parent = workspace.Terrain
		holder = spot
		sound.Parent = spot
	elseif typeof(at) == "Instance" then
		sound.Parent = at
	else
		sound.Parent = SoundService
	end
	if def.from or def.to then
		local region = NumberRange.new(def.from or 0, def.to or 60)
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = region
		sound.LoopRegion = region
	end
	if loopFor then
		sound.Looped = true
		task.delay(loopFor, function()
			if sound.Parent then
				sound:Stop()
				sound:Destroy()
			end
		end)
	end
	sound:Play()
	finish(sound, holder)
end

return Sounds
