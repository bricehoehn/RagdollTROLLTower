--!strict
-- The game's sound effects (Brice's picks by ear, 2026-10-14; the options: docs/SOUNDS.md). Client only: every game
-- plays its own copy where it happens, from the events it already gets (Fx remote, the grapple's shot, a limp body
-- landing), so nothing extra goes over the network. Roblox-licensed libraries only (ProSoundEffects).
--   Boom: the nuke landing, everywhere at once (deeper and longer: played slower, the bass pushed up, a reverb tail).
--   Swat: the fly swatter hitting someone. GrappleShot / GrappleZip: the hook flying out / catching and pulling.
--   Land: a limp body slamming into something (Sfx.local), "a lil louder". Only its first slam: the clip is a body
--   falling down stairs, silent for 0.09 s (measured: AudioAnalyzer RMS 0.003 until 0.09, the hit 0.11-0.26) with two
--   more thumps at 0.83 and 1.45 s; Brice heard it "a bit late" (2026-10-14).
-- `from` / `to`: play only that part of the clip (seconds into it).
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = {}

type Def = { id: number, volume: number, speed: number?, bass: boolean?, reach: number?, from: number?, to: number? }
Sounds.List = {
	Boom = { id = 9114554567, volume = 1.4, speed = 0.7, bass = true }, -- Gas Fire Explosion 3 (SFX)
	Swat = { id = 9120660382, volume = 0.9 }, -- Whip Cracks 2 (SFX)
	GrappleShot = { id = 9120629528, volume = 0.8 }, -- Web Whoosh Fast Heavy Swooshes 3 (SFX)
	GrappleZip = { id = 9125807267, volume = 0.8 }, -- Rising Whoosh, Fast Zip (SFX)
	Land = { id = 9113470178, volume = 1.6, from = 0.09, to = 0.6 }, -- Body Fall Heavy 3 (SFX)
} :: { [string]: Def }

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

-- load every sound now, so the first one plays on time
function Sounds.preload()
	task.spawn(function()
		local list = {}
		for _, def in Sounds.List do
			table.insert(list, "rbxassetid://" .. def.id)
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
end

-- play `name` at `at` (a part or attachment it follows, or a spot in the world), or everywhere when `at` is nil;
-- `scale` turns it down or up (1 = as set above)
function Sounds.play(name: string, at: (Instance | Vector3)?, scale: number?)
	local def = Sounds.List[name]
	if not def then
		return
	end
	local sound = make(def, scale or 1)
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
	sound.TimePosition = def.from or 0
	sound:Play()
	finish(sound, holder)
	if def.to then
		task.delay((def.to - (def.from or 0)) / sound.PlaybackSpeed, function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(0.08), { Volume = 0 }):Play() -- (cut off without a click)
			end
		end)
	end
end

return Sounds
