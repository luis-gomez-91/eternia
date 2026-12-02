--!strict
-- Música y ambiente de fondo por lugar (tarea 16 de la Fase 3). La música sale
-- de ElevenLabs Music (60 s en bucle) y el ambiente de su generador de sonidos
-- (20 s en bucle); los ids están en assets/audio/generated.json. El lugar es
-- la zona del jugador (atributo "Zone": World.City o el Id de la zona) o, si
-- está en una mazmorra, el Id de la mazmorra (MusicController).

export type Track = {
	Music: string,
	Ambience: string,
	MusicVolume: number,
	AmbienceVolume: number,
}

local function track(music: number, ambience: number, musicVolume: number, ambienceVolume: number): Track
	return {
		Music = `rbxassetid://{music}`,
		Ambience = `rbxassetid://{ambience}`,
		MusicVolume = musicVolume,
		AmbienceVolume = ambienceVolume,
	}
end

local Music = {}

-- Segundos del cruce entre dos lugares.
Music.FadeTime = 2.5

Music.Places = {
	City = track(101621601729565, 91223448139162, 0.35, 0.3),
	Shadowwood = track(90394121229648, 102894565775370, 0.3, 0.35),
	RedSands = track(107134300845670, 129532008647602, 0.3, 0.35),
	BlackrootDen = track(135770095829603, 113373440638309, 0.3, 0.3),
	ForgottenTomb = track(120740520521036, 122243385621038, 0.3, 0.3),
} :: { [string]: Track }

return Music
