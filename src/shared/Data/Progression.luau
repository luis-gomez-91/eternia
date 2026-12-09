--!strict
-- Niveles y XP como datos. Ver PLAN.md, "Curva de XP".
-- XP para pasar del nivel n al siguiente = XP de un mob común de n × los mobs
-- que cuesta ese nivel (PLAN.md, "Curva de XP").

local Progression = {}

Progression.MaxLevel = 50

-- Mobs de su nivel que cuesta subir: `Base` en el nivel 1 y `PerLevel` más por
-- nivel. Medido en el juego (fichas/niveles.md, "La vuelta por mob"): matando
-- solo mobs se tarda un 25% más que la meta de cada banda.
Progression.MobsPerLevel = { Base = 20, PerLevel = 4.1 }

-- Curva de poder (PLAN.md, "Curva de poder"): cada nivel multiplica por esto.
Progression.PowerGrowth = 1.08

function Progression.PowerScale(level: number): number
	return Progression.PowerGrowth ^ (level - 1)
end

-- Diferencia de nivel (PLAN.md, "Reglas de dificultad"): por cada nivel que el
-- mob lleva al jugador, el jugador le hace menos daño y recibe más; al revés si
-- el jugador va arriba. No aplica en mazmorras, Sellos ni PvP.
Progression.LevelGapDamage = 0.07
Progression.MaxLevelGap = 10

local function clampedGap(mobLevel: number, playerLevel: number): number
	return math.clamp(mobLevel - playerLevel, -Progression.MaxLevelGap, Progression.MaxLevelGap)
end

-- Multiplicador del daño del jugador contra un mob.
function Progression.DamageDealtScale(mobLevel: number, playerLevel: number): number
	return 1 - Progression.LevelGapDamage * clampedGap(mobLevel, playerLevel)
end

-- Multiplicador del daño que el mob le hace al jugador.
function Progression.DamageTakenScale(mobLevel: number, playerLevel: number): number
	return 1 + Progression.LevelGapDamage * clampedGap(mobLevel, playerLevel)
end

-- Un mob que está esta cantidad de niveles (o más) por debajo del jugador es
-- gris: muy fácil y sin XP (PLAN.md, "Mobs con nivel visible y color").
Progression.GrayLevelGap = 5

-- Nivel en que se desbloquea cada activa de clase, en orden de tecla (1, 2, 3).
-- Ver PLAN.md, "Desbloqueo de habilidades". La definitiva provisoria de la clase
-- no se bloquea: la de cada especialización llega en el nivel 50.
Progression.ActiveLevels = { 1, 3, 6 }

-- Especialización (PLAN.md, "Desbloqueo de habilidades" y "Puntos"): se elige
-- en este nivel, que también da el primer punto (1 por nivel hasta el 50).
Progression.SpecLevel = 10
-- Activas de especialización (espacios 4, 5 y 6), pasivas 1 a 4 y definitiva.
Progression.SpecActiveLevels = { 10, 20, 30 }
Progression.PassiveLevels = { 15, 25, 35, 40 }
Progression.UltimateLevel = 50

-- Solo en Studio sin acceso a las API (almacén de prueba, que no guarda): los
-- perfiles nuevos empiezan en este nivel para poder probar las 3 activas.
Progression.StudioStartLevel = 6

-- XP que falta para pasar de `level` al siguiente (0 en el nivel máximo).
function Progression.XpToNext(level: number): number
	if level >= Progression.MaxLevel then
		return 0
	end
	local mobs = Progression.MobsPerLevel.Base + Progression.MobsPerLevel.PerLevel * (level - 1)
	-- El margen hace que los ,5 suban siempre, aunque el decimal quede apenas abajo.
	return math.floor((15 + 4 * level) * mobs + 0.5 + 1e-6)
end

-- Banda de 10 niveles de `level` (PLAN.md, "Curva de XP"): del 1 al 10, del 10
-- al 20... Devuelve su primer nivel y el último que todavía pide XP.
function Progression.Band(level: number): (number, number)
	local start = math.floor(math.clamp(level, 1, Progression.MaxLevel - 1) / 10) * 10
	return math.max(1, start), start + 9
end

-- XP para cruzar toda la banda de `level` (12.450 la del 1 al 10).
function Progression.BandXp(level: number): number
	local first, last = Progression.Band(level)
	local total = 0
	for n = first, last do
		total += Progression.XpToNext(n)
	end
	return total
end

-- XP de una recompensa que vale `share` de la banda de `level` (encargos,
-- historias, eventos, cofres de mazmorra y tutorial: cerca del 60% de cada
-- banda sale de ahí). Redondeada a 5.
function Progression.ShareXp(share: number, level: number): number
	return math.round(share * Progression.BandXp(level) / 5) * 5
end

-- Puntos de habilidad que da `level` en total (41 en el nivel 50).
function Progression.SpecPoints(level: number): number
	return math.max(0, math.min(level, Progression.MaxLevel) - Progression.SpecLevel + 1)
end

-- Si la activa número `index` de la clase está desbloqueada en `level`.
function Progression.IsActiveUnlocked(index: number, level: number): boolean
	local needed = Progression.ActiveLevels[index]
	return needed ~= nil and level >= needed
end

-- Nivel del jugador publicado por el servidor (1 mientras cargan sus datos).
function Progression.LevelOf(player: Player): number
	local level = player:GetAttribute("Level")
	return if typeof(level) == "number" then level else 1
end

-- XP de un mob en `level`: sigue la regla de la ficha (15 + 4 × nivel) en la
-- misma proporción que su `XP` de base, así un mob común con la XP de la ficha
-- en su nivel base da exactamente 15 + 4 × nivel en cualquier otro.
function Progression.MobXp(baseXp: number, baseLevel: number, level: number): number
	return math.round(baseXp * (15 + 4 * level) / (15 + 4 * baseLevel))
end

-- Color de dificultad de un mob para un jugador (PLAN.md, "Reglas de
-- dificultad"): gris a 5 o más niveles por debajo (sin XP), verde a 3 o 4 por
-- debajo, amarillo hasta 2 de diferencia, naranja a 3 o 4 por encima y rojo a 5 o más.
export type Difficulty = "Gray" | "Green" | "Yellow" | "Orange" | "Red"

function Progression.Difficulty(mobLevel: number, playerLevel: number): Difficulty
	local gap = mobLevel - playerLevel
	if gap <= -Progression.GrayLevelGap then
		return "Gray"
	elseif gap <= -3 then
		return "Green"
	elseif gap <= 2 then
		return "Yellow"
	elseif gap < Progression.GrayLevelGap then
		return "Orange"
	end
	return "Red"
end

-- XP según el color de dificultad (PLAN.md, "Reglas de dificultad").
-- Color del nivel de un enemigo según la dificultad (GUIA-VISUAL.md, "Enemigos"):
-- lo usan la placa y el marco del objetivo.
Progression.DifficultyColors = {
	Gray = Color3.fromRGB(180, 180, 180),
	Green = Color3.fromRGB(140, 210, 75),
	Yellow = Color3.fromRGB(255, 220, 60),
	Orange = Color3.fromRGB(255, 150, 40),
	Red = Color3.fromRGB(255, 70, 60),
} :: { [Difficulty]: Color3 }

Progression.DifficultyXp = { Gray = 0, Green = 0.7, Yellow = 1, Orange = 1.1, Red = 1.2 } :: { [Difficulty]: number }

-- XP que da matar un mob de `mobLevel` que vale `xp` en ese nivel
-- (Progression.MobXp) a un jugador de `playerLevel`.
function Progression.KillXp(xp: number, mobLevel: number, playerLevel: number): number
	return math.round(xp * Progression.DifficultyXp[Progression.Difficulty(mobLevel, playerLevel)])
end

return Progression
