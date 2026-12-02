--!strict
-- Música y ambiente de fondo (Data/Music): una pista de cada una suena según
-- el lugar del jugador (la mazmorra si está en una; si no, su zona) y se
-- cruza con la anterior al cambiar. Van por los grupos "Music" y "Ambience",
-- así que el volumen de las opciones los gobierna.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local MusicData = require(ReplicatedStorage.Shared.Data.Music)
local DungeonController = require(script.Parent.DungeonController)

local player = Players.LocalPlayer

local MusicController = {}

type Layer = {
	Group: string,
	Sound: Sound?,
}

local layers: { Music: Layer, Ambience: Layer } = {
	Music = { Group = "Music" },
	Ambience = { Group = "Ambience" },
}
local currentPlace: string? = nil

local function fadeOut(sound: Sound)
	local tween = TweenService:Create(sound, TweenInfo.new(MusicData.FadeTime), { Volume = 0 })
	tween.Completed:Once(function()
		sound:Destroy()
	end)
	tween:Play()
end

local function play(layer: Layer, soundId: string?, volume: number)
	if layer.Sound then
		fadeOut(layer.Sound)
		layer.Sound = nil
	end
	if not soundId then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = `Bg{layer.Group}`
	sound.SoundId = soundId
	sound.Looped = true
	sound.Volume = 0
	local group = SoundService:FindFirstChild(layer.Group)
	if group and group:IsA("SoundGroup") then
		sound.SoundGroup = group
	end
	sound.Parent = SoundService
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(MusicData.FadeTime), { Volume = volume }):Play()
	layer.Sound = sound
end

local function placeNow(): string?
	local dungeon = DungeonController.CurrentDungeon()
	if dungeon and MusicData.Places[dungeon] then
		return dungeon
	end
	local zone = player:GetAttribute("Zone")
	if typeof(zone) == "string" and MusicData.Places[zone] then
		return zone
	end
	return nil
end

local function refresh()
	local place = placeNow()
	if place == currentPlace then
		return
	end
	currentPlace = place
	local track = place and MusicData.Places[place]
	play(layers.Music, track and track.Music, track and track.MusicVolume or 0)
	play(layers.Ambience, track and track.Ambience, track and track.AmbienceVolume or 0)
end

-- Lugar sonando ahora (para pruebas).
function MusicController.Current(): string?
	return currentPlace
end

function MusicController:Start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(0.5)
		end
	end)
end

return MusicController
