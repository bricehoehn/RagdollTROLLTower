-- Sounds and music on the client: effect sounds for the server's Fx events (at the character they happen to),
-- item swings (any character's SwingAt), and the shuffled background music the HUD's Music button toggles
-- (player attribute MusicOn, local). Sound ids: Shared/Sounds.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))
local fxRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

local player = Players.LocalPlayer

-- play an effect at `where` (a part; nil = everywhere)
local function play(name: string, where: Instance?)
	local spec = Sounds.Effects[name]
	if not spec then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = spec.Id
	sound.Volume = spec.Volume
	sound.PlaybackSpeed = spec.Speed * (0.92 + math.random() * 0.16) -- a little variety
	sound.RollOffMaxDistance = 160
	sound.RollOffMinDistance = 12
	if where and where:IsA("BasePart") then
		sound.Parent = where
	else
		sound.Parent = SoundService
	end
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	task.delay(6, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

local function bodyPart(character: Instance?): BasePart?
	if not character then
		return nil
	end
	local part = character:FindFirstChild("Head") or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	return if part and part:IsA("BasePart") then part else nil
end

fxRemote.OnClientEvent:Connect(function(kind: string, character: Instance?)
	local at = bodyPart(character)
	if kind == "Grab" then
		play("Grab", at)
	elseif kind == "Throw" then
		play("Throw", at)
	elseif kind == "SuperThrow" then
		play("SuperThrow", at)
		play("Throw", at)
	elseif kind == "Bonk" then
		play("Bonk", at)
		if math.random() < 0.6 then
			play("Ouch", at)
		end
	elseif kind == "Knock" then
		play("Oof", at)
		play("Bonk", at)
	elseif kind == "Hit" then
		play("Slap", at)
		play("Throw", at)
	elseif kind == "Hammer" then
		play("Hammer", at)
		play("Slap", at)
	elseif kind == "Escape" then
		play("Escape", at)
	elseif kind == "Burn" then
		play("Ouch", at)
	elseif kind == "Boom" then
		play("Boom", nil)
	end
end)

-- item swings: every character's SwingAt attribute
local watched: { [Instance]: boolean } = {}
local function watch(character: Instance)
	if watched[character] then
		return
	end
	watched[character] = true
	character:GetAttributeChangedSignal("SwingAt"):Connect(function()
		play("Swing", bodyPart(character))
	end)
end
CollectionService:GetInstanceAddedSignal("TrollCharacter"):Connect(watch)
CollectionService:GetInstanceRemovedSignal("TrollCharacter"):Connect(function(character)
	watched[character] = nil
end)
for _, character in CollectionService:GetTagged("TrollCharacter") do
	watch(character)
end

-- unlock chime for our own new items and poses (once, even when several unlock together)
local lastChime = 0
player.AttributeChanged:Connect(function(name: string)
	if (string.sub(name, 1, 4) == "Owns" or string.sub(name, 1, 11) == "PlaytimeGot") and player:GetAttribute(name) == true then
		if os.clock() - lastChime > 1 then
			lastChime = os.clock()
			play("Unlock", nil)
		end
	end
end)

-- music --------------------------------------------------------------------------------------------------------
local music = Instance.new("Sound")
music.Name = "Music"
music.Volume = Sounds.MusicVolume
music.Parent = SoundService

local order = {}
for i = 1, #Sounds.Music do
	order[i] = i
end
for i = #order, 2, -1 do
	local j = math.random(1, i)
	order[i], order[j] = order[j], order[i]
end
local index = 0

local function nextTrack()
	index = index % #order + 1
	music.SoundId = Sounds.Music[order[index]].Id
	music.TimePosition = 0
	if player:GetAttribute("MusicOn") ~= false then
		music:Play()
	end
end
music.Ended:Connect(nextTrack)

player:GetAttributeChangedSignal("MusicOn"):Connect(function()
	if player:GetAttribute("MusicOn") == false then
		music:Pause()
	elseif music.SoundId == "" then
		nextTrack()
	else
		music:Resume()
	end
end)
nextTrack()
