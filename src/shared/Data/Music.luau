--!strict
-- Música y ambiente de fondo por lugar (tarea 16 de la Fase 3). La música sale
-- de ElevenLabs Music (60 s en bucle) y el ambiente de su generador de sonidos
-- (20 s en bucle); los ids están en assets/audio/generated.json. El lugar es
-- la zona del jugador (atributo "Zone": World.City o el Id de la zona) o, si
-- está en una mazmorra, el Id de la mazmorra (MusicController).
--
-- Cada lugar suma detalles propios (ElevenLabs, docs/AUDIO.md): con `At`
-- suenan en esos puntos del mundo y se oyen hasta `Range` studs; sin `At`,
-- sin posición. Con `Every` (mínimo y máximo de segundos entre una vez y la
-- siguiente) suenan de a ratos; sin `Every`, en bucle. Con `Subarea`, solo
-- mientras el jugador está en esa subárea.

local World = require(script.Parent.World)

export type Detail = {
	Sound: string,
	Volume: number,
	At: { Vector3 }?,
	Range: number?,
	Every: { number }?,
	Pitch: number?,
	Subarea: string?,
}

export type Track = {
	Music: string,
	Ambience: string,
	MusicVolume: number,
	AmbienceVolume: number,
	Details: { Detail },
}

local function track(
	music: number,
	ambience: number,
	musicVolume: number,
	ambienceVolume: number,
	details: { Detail }
): Track
	return {
		Music = `rbxassetid://{music}`,
		Ambience = `rbxassetid://{ambience}`,
		MusicVolume = musicVolume,
		AmbienceVolume = ambienceVolume,
		Details = details,
	}
end

local function id(asset: number): string
	return `rbxassetid://{asset}`
end

-- Un poco por encima del suelo, para que el sonido no quede enterrado.
local function above(position: Vector3): Vector3
	return position + Vector3.new(0, 4, 0)
end

local function cityPlace(placeId: string): Vector3
	for _, placeDef in World.CityDef.Places do
		if placeDef.Id == placeId then
			return above(placeDef.Position)
		end
	end
	error(`Lugar de la ciudad sin definir: {placeId}`)
end

-- Zumbido en los portales que llevan a una zona que existe.
local function builtPortals(): { Vector3 }
	local points = {}
	for _, portalDef in World.CityDef.Portals do
		if World.PortalBuilt(portalDef) then
			table.insert(points, above(portalDef.Position))
		end
	end
	return points
end

-- Latidos: el de las raíces negras (Bosque y Guarida) y el seco de las
-- Arenas, que en la Tumba es el del Sol eterno, más agudo.
local ROOT_HEARTBEAT = id(88534327074276)
local BURIED_HEARTBEAT = id(116675404631460)

-- Música de la ciudad, para el barco del tutorial (llega a la Ciudadela y
-- sigue sin corte al bajar).
local CITY_MUSIC = 101621601729565

local Music = {}

-- Segundos del cruce entre dos lugares.
Music.FadeTime = 2.5

Music.Places = {
	City = track(CITY_MUSIC, 91223448139162, 0.35, 0.3, {
		{ Sound = id(138865554705839), Volume = 0.35, At = builtPortals(), Range = 35 },
		{ Sound = id(70914703594676), Volume = 0.5, At = { cityPlace("Blacksmith") }, Range = 60, Every = { 3, 7 } },
		{ Sound = id(84380478890297), Volume = 0.25, Every = { 90, 160 } },
	}),
	-- El barco de Mara (zona Tutorial.Zone): olas, madera que cruje y gaviotas.
	Tutorial = track(CITY_MUSIC, 110703854046473, 0.3, 0.4, {
		{ Sound = id(139866044335889), Volume = 0.35, Every = { 8, 16 } },
		{ Sound = id(88861052537848), Volume = 0.12, Every = { 25, 50 } },
	}),
	Shadowwood = track(90394121229648, 102894565775370, 0.3, 0.35, {
		{ Sound = id(118912234364291), Volume = 0.45, At = { above(World.Shadowwood.Mill) }, Range = 70 },
		{ Sound = id(125570443068602), Volume = 0.3, Every = { 25, 50 }, Subarea = "DeepForest" },
		{ Sound = ROOT_HEARTBEAT, Volume = 0.4, Every = { 25, 45 }, Subarea = "TempleRuins" },
	}),
	RedSands = track(107134300845670, 129532008647602, 0.3, 0.35, {
		{ Sound = id(96234468937129), Volume = 0.45, At = { above(World.RedSands.Well) }, Range = 50 },
		{ Sound = id(115078053496342), Volume = 0.2, Every = { 50, 100 }, Subarea = "SaltOasis" },
		{ Sound = id(115904405058664), Volume = 0.35, Every = { 20, 40 }, Subarea = "DuneSea" },
		{ Sound = BURIED_HEARTBEAT, Volume = 0.45, Every = { 25, 45 }, Subarea = "BuriedCity" },
	}),
	BlackrootDen = track(135770095829603, 113373440638309, 0.3, 0.3, {
		{ Sound = ROOT_HEARTBEAT, Volume = 0.6, Every = { 20, 35 } },
	}),
	ForgottenTomb = track(120740520521036, 122243385621038, 0.3, 0.3, {
		{ Sound = BURIED_HEARTBEAT, Volume = 0.5, Every = { 20, 35 }, Pitch = 1.2 },
	}),
} :: { [string]: Track }

return Music
