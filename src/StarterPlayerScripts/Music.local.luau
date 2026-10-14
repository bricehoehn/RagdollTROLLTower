-- Background music (GameConfig.Music; Brice, 2026-10-14: "very slight, turn offable, fun energetic, won't get old"):
-- the tracks in Music.Tracks in turn, round and round (now just Funky Disco Beats, looping), quiet (Music.Volume),
-- everywhere (LobbyOnly false; true = full in the lobby, Music.LobbyMin / LobbyMax, faded out elsewhere). Only the
-- Settings window's Music volume slider controls it (Shared/SettingsUI, your player's attribute SettingMusicVolume
-- 0..1: 0.5 = Music.Volume, 0 = off). Brice dropped the corner mute button and the Music ON / OFF row for it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local M = GameConfig.Music
local player = Players.LocalPlayer

local music = Instance.new("Sound")
music.Name = "Music"
music.Volume = 0
music.Parent = SoundService
local index = 0
local function nextTrack()
	index = index % #M.Tracks + 1
	music.SoundId = "rbxassetid://" .. M.Tracks[index]
	music.TimePosition = 0
	music:Play()
	local id = music.SoundId
	task.delay(15, function()
		if music.SoundId == id and not music.IsLoaded then
			nextTrack() -- (a track that won't load: skip it)
		end
	end)
end
music.Looped = #M.Tracks == 1 -- (one track: round and round by itself)
music.Ended:Connect(nextTrack)
nextTrack()

local function inLobby(): boolean
	if not M.LobbyOnly then
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return true -- (spawning: you spawn in the lobby)
	end
	local p = root.Position
	local lo, hi = M.LobbyMin, M.LobbyMax
	return p.X >= lo.X and p.X <= hi.X and p.Y >= lo.Y and p.Y <= hi.Y and p.Z >= lo.Z and p.Z <= hi.Z
end
local isStudio = RunService:IsStudio()
RunService.Heartbeat:Connect(function(dt)
	local level = player:GetAttribute("SettingMusicVolume")
	local share = if typeof(level) == "number" then math.clamp(level, 0, 1) * 2 else 1
	-- Studio only: Workspace attribute DevMusicOff = true keeps the music silent in Play tests (Brice, 2026-10-14: "keep
	-- it muted so i dont hear the music in testing"); live games never read it
	local studioMute = if isStudio then workspace:GetAttribute("DevMusicOff") else nil
	local target = if inLobby() and studioMute ~= true then M.Volume * share else 0
	local step = M.Volume * 2 / M.Fade * dt -- (the slider's whole range in Fade seconds)
	music.Volume = if music.Volume < target then math.min(target, music.Volume + step) else math.max(target, music.Volume - step)
end)
