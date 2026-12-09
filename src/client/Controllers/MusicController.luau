--!strict
-- Música y ambiente de fondo (Data/Music): una pista de cada una suena según
-- el lugar del jugador (la mazmorra si está en una; si no, su zona) y se
-- cruza con la anterior al cambiar. Van por los grupos "Music" y "Ambience",
-- así que el volumen de las opciones los gobierna. Los detalles de cada lugar
-- (molino, pozo, campana, latidos) van con el ambiente.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local MusicData = require(ReplicatedStorage.Shared.Data.Music)
local World = require(ReplicatedStorage.Shared.Data.World)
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
-- Lo que suena como detalle del lugar actual; al cambiar de lugar se borra y
-- `detailRun` corta los bucles de los que suenan de a ratos.
local detailItems: { Instance } = {}
local detailRun = 0
local random = Random.new()

local function fadeOut(sound: Sound)
	local tween = TweenService:Create(sound, TweenInfo.new(MusicData.FadeTime), { Volume = 0 })
	tween.Completed:Once(function()
		sound:Destroy()
	end)
	tween:Play()
end

local function play(layer: Layer, soundId: string?, volume: number)
	-- La misma pista en el lugar nuevo (barco y ciudad) sigue sin volver a empezar.
	if layer.Sound and soundId == layer.Sound.SoundId then
		TweenService:Create(layer.Sound, TweenInfo.new(MusicData.FadeTime), { Volume = volume }):Play()
		return
	end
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

local function detailSound(detail: MusicData.Detail, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = "Detail"
	sound.SoundId = detail.Sound
	sound.Volume = detail.Volume
	sound.PlaybackSpeed = detail.Pitch or 1
	if detail.Range then
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = detail.Range
	end
	local group = SoundService:FindFirstChild(layers.Ambience.Group)
	if group and group:IsA("SoundGroup") then
		sound.SoundGroup = group
	end
	sound.Parent = parent
	return sound
end

local function inSubarea(subareaId: string?): boolean
	if not subareaId then
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local subarea = root and root:IsA("BasePart") and World.SubareaAt(root.Position)
	return subarea ~= nil and subarea.Id == subareaId
end

local function startDetails(details: { MusicData.Detail })
	detailRun += 1
	for _, item in detailItems do
		item:Destroy()
	end
	table.clear(detailItems)
	local run = detailRun
	for _, detail in details do
		local sounds = {}
		if detail.At then
			for _, position in detail.At do
				local anchor = Instance.new("Attachment")
				anchor.Name = "AmbienceDetail"
				anchor.Parent = workspace.Terrain
				anchor.WorldPosition = position
				table.insert(detailItems, anchor)
				table.insert(sounds, detailSound(detail, anchor))
			end
		else
			local sound = detailSound(detail, SoundService)
			table.insert(detailItems, sound)
			table.insert(sounds, sound)
		end
		local every = detail.Every
		if not every then
			for _, sound in sounds do
				sound.Looped = true
				sound:Play()
			end
			continue
		end
		task.spawn(function()
			while true do
				task.wait(random:NextNumber(every[1], every[2]))
				if run ~= detailRun then
					return
				end
				if inSubarea(detail.Subarea) then
					for _, sound in sounds do
						sound:Play()
					end
				end
			end
		end)
	end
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
	startDetails(if track then track.Details else {})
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
