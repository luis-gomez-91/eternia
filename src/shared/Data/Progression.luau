--!strict
-- Niveles y XP como datos. Ver PLAN.md, "Curva de XP".
-- XP para pasar del nivel n al siguiente = 100 × n^1.8, redondeado.

local Progression = {}

Progression.MaxLevel = 50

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
	return math.round(100 * level ^ 1.8)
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

-- XP que da matar un mob de `mobLevel` con `baseXp` (campo `XP` de Data/Mobs)
-- a un jugador de `playerLevel`.
function Progression.KillXp(baseXp: number, mobLevel: number, playerLevel: number): number
	if playerLevel - mobLevel >= Progression.GrayLevelGap then
		return 0
	end
	return baseXp
end

return Progression
