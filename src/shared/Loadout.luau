--!strict
-- Qué habilidades tiene un jugador y en qué rango, según su clase, su
-- especialización y su nivel. Cliente y servidor usan las mismas reglas: el
-- cliente para dibujar la barra y el servidor para validar.
--
-- Espacios de la barra: 1 a 3, activas de clase; 4 a 6, de especialización;
-- "Ultimate", la definitiva de la especialización desde el nivel 50 (antes,
-- la provisoria de la clase). Ver PLAN.md, "Desbloqueo de habilidades" y "Puntos".
--
-- El servidor (SpecService) publica en el jugador los atributos Spec (Id de la
-- especialización, sin valor antes de elegirla), Ranks (rangos subidos de la
-- especialización actual, en JSON) y SpecPoints (puntos sin gastar).

local HttpService = game:GetService("HttpService")

local AbilityData = require(script.Parent.Data.Abilities)
local Classes = require(script.Parent.Data.Classes)
local PassiveData = require(script.Parent.Data.Passives)
local Progression = require(script.Parent.Data.Progression)
local SpecData = require(script.Parent.Data.Specs)
local Stances = require(script.Parent.Data.Stances)
local ThreatData = require(script.Parent.Data.Threat)

export type Slot = number | "Ultimate"
export type RankKind = "Active" | "Passive" | "Ultimate"
export type Ranks = { [string]: number } -- rango por Id de habilidad; sin valor, el mínimo

-- Una habilidad que se puede subir con puntos.
export type Rankable = { Id: string, Kind: RankKind, Min: number, Max: number }

local Loadout = {}

Loadout.SlotCount = 6

local function specOf(classId: string, specId: string?): SpecData.SpecDef?
	local spec = if specId then SpecData.Specs[specId] else nil
	return if spec and spec.Class == classId then spec else nil
end

-- Nivel en que se desbloquea el espacio (1 a 6).
function Loadout.SlotLevel(slot: number): number?
	if slot <= 3 then
		return Progression.ActiveLevels[slot]
	end
	return Progression.SpecActiveLevels[slot - 3]
end

-- Habilidad del espacio para esta clase, especialización y nivel, o nil si el
-- espacio está vacío (bloqueado, sin especialización o sin habilidad hecha).
function Loadout.AbilityAt(classId: string, specId: string?, level: number, slot: Slot): string?
	local class = Classes[classId]
	if not class then
		return nil
	end
	local spec = specOf(classId, specId)
	if slot == "Ultimate" then
		if spec and spec.Ultimate and AbilityData.Actives[spec.Ultimate] and level >= Progression.UltimateLevel then
			return spec.Ultimate
		end
		-- La provisoria de la clase, salvo que ya esté en la barra como activa de
		-- la especialización (Lluvia de meteoros en Fuego).
		for index, abilityId in if spec then spec.Actives else {} do
			if abilityId == class.Ultimate and level >= Progression.SpecActiveLevels[index] then
				return nil
			end
		end
		return class.Ultimate
	end
	local needed = Loadout.SlotLevel(slot)
	if not needed or level < needed then
		return nil
	end
	local abilityId = if slot <= 3 then class.Actives[slot] elseif spec then spec.Actives[slot - 3] else nil
	return if abilityId and AbilityData.Actives[abilityId] then abilityId else nil
end

-- Espacio en que está la habilidad (nil si el jugador no la tiene).
function Loadout.SlotOf(classId: string, specId: string?, level: number, abilityId: string): Slot?
	for slot = 1, Loadout.SlotCount do
		if Loadout.AbilityAt(classId, specId, level, slot) == abilityId then
			return slot
		end
	end
	if Loadout.AbilityAt(classId, specId, level, "Ultimate") == abilityId then
		return "Ultimate"
	end
	return nil
end

-- Habilidades desbloqueadas que se suben con puntos (vacío sin especialización):
-- las activas de la barra, las pasivas y la definitiva propia.
function Loadout.Rankables(classId: string, specId: string?, level: number): { Rankable }
	local spec = specOf(classId, specId)
	local list: { Rankable } = {}
	if not spec then
		return list
	end
	local function add(id: string, kind: RankKind)
		local ranks = SpecData.Ranks[kind]
		table.insert(list, { Id = id, Kind = kind, Min = ranks.Min, Max = ranks.Max })
	end
	for slot = 1, Loadout.SlotCount do
		local abilityId = Loadout.AbilityAt(classId, specId, level, slot)
		if abilityId then
			add(abilityId, "Active")
		end
	end
	for index, passiveId in spec.Passives do
		if level >= Progression.PassiveLevels[index] and PassiveData.Passives[passiveId] then
			add(passiveId, "Passive")
		end
	end
	-- Antes del 50 la definitiva es la provisoria de la clase, aunque sea la
	-- misma que la propia (Himno divino en Luz): no se sube con puntos.
	local ultimate = Loadout.AbilityAt(classId, specId, level, "Ultimate")
	if ultimate and ultimate == spec.Ultimate and level >= Progression.UltimateLevel then
		add(ultimate, "Ultimate")
	end
	return list
end

-- Una habilidad del árbol de la pantalla de habilidades, desbloqueada o no.
export type TreeEntry = Rankable & { Level: number }

-- Todo el árbol de la clase y la especialización, en orden: las 6 activas, la
-- definitiva propia y las 4 pasivas, con el nivel en que se desbloquea cada una.
-- Sin especialización, solo las activas de clase. Las habilidades que todavía
-- no existen en los datos no aparecen.
function Loadout.Tree(classId: string, specId: string?): { TreeEntry }
	local class = Classes[classId]
	local list: { TreeEntry } = {}
	if not class then
		return list
	end
	local spec = specOf(classId, specId)
	local function add(id: string, kind: RankKind, level: number)
		local ranks = SpecData.Ranks[kind]
		table.insert(list, { Id = id, Kind = kind, Min = ranks.Min, Max = ranks.Max, Level = level })
	end
	for slot = 1, Loadout.SlotCount do
		local abilityId = if slot <= 3 then class.Actives[slot] elseif spec then spec.Actives[slot - 3] else nil
		local level = Loadout.SlotLevel(slot)
		if abilityId and level and AbilityData.Actives[abilityId] then
			add(abilityId, "Active", level)
		end
	end
	if spec then
		if spec.Ultimate and AbilityData.Actives[spec.Ultimate] then
			add(spec.Ultimate, "Ultimate", Progression.UltimateLevel)
		end
		for index, passiveId in spec.Passives do
			if PassiveData.Passives[passiveId] then
				add(passiveId, "Passive", Progression.PassiveLevels[index])
			end
		end
	end
	return list
end

local function find(list: { Rankable }, abilityId: string): Rankable?
	for _, entry in list do
		if entry.Id == abilityId then
			return entry
		end
	end
	return nil
end

-- Rango actual de una habilidad (0 si no la tiene; 1 para las activas sin especialización).
function Loadout.Rank(classId: string, specId: string?, level: number, ranks: Ranks, abilityId: string): number
	local entry = find(Loadout.Rankables(classId, specId, level), abilityId)
	if not entry then
		return if Loadout.SlotOf(classId, specId, level, abilityId) then 1 else 0
	end
	return math.clamp(ranks[abilityId] or entry.Min, entry.Min, entry.Max)
end

-- Puntos gastados en estos rangos.
function Loadout.Spent(classId: string, specId: string?, level: number, ranks: Ranks): number
	local spent = 0
	for _, entry in Loadout.Rankables(classId, specId, level) do
		spent += math.clamp(ranks[entry.Id] or entry.Min, entry.Min, entry.Max) - entry.Min
	end
	return spent
end

-- Puntos sin gastar.
function Loadout.FreePoints(classId: string, specId: string?, level: number, ranks: Ranks): number
	return Progression.SpecPoints(level) - Loadout.Spent(classId, specId, level, ranks)
end

-- Si se puede subir un rango a la habilidad: la tiene, no está en el máximo y queda un punto.
function Loadout.CanRaise(classId: string, specId: string?, level: number, ranks: Ranks, abilityId: string): boolean
	local entry = find(Loadout.Rankables(classId, specId, level), abilityId)
	if not entry then
		return false
	end
	local rank = math.clamp(ranks[abilityId] or entry.Min, entry.Min, entry.Max)
	return rank < entry.Max and Loadout.FreePoints(classId, specId, level, ranks) > 0
end

-- Rangos guardados limpios: solo habilidades que existen, dentro de su mínimo y
-- máximo. Si gastan más puntos de los que hay (cambió el diseño), se reinician.
function Loadout.Sanitize(classId: string, specId: string?, level: number, ranks: unknown): Ranks
	local clean: Ranks = {}
	if typeof(ranks) ~= "table" then
		return clean
	end
	for _, entry in Loadout.Rankables(classId, specId, level) do
		local rank = (ranks :: any)[entry.Id]
		if typeof(rank) == "number" and rank > entry.Min then
			clean[entry.Id] = math.min(math.floor(rank), entry.Max)
		end
	end
	if Loadout.FreePoints(classId, specId, level, clean) < 0 then
		return {}
	end
	return clean
end

-- Multiplicador de daño o curación por el rango de una activa.
function Loadout.RankMultiplier(rank: number): number
	return 1 + SpecData.RankBonus * math.max(0, rank - 1)
end

-- La activa en su rango: daño, curación, escudo, bonos de daño y de crítico,
-- curación por daño (Faro de luz) y reducción del daño recibido suben un 10% por rango sobre el 1, y en el rango
-- máximo se suma su efecto extra (Rank5). Los tiempos, el costo y el alcance
-- no cambian salvo que lo diga Rank5.
function Loadout.WithRank(def: AbilityData.ActiveDef, rank: number): AbilityData.ActiveDef
	local multiplier = Loadout.RankMultiplier(rank)
	local extra = if rank >= SpecData.Ranks.Active.Max then def.Rank5 else nil
	if multiplier == 1 and not extra then
		return def
	end
	local ranked = table.clone(def)
	if extra then
		for key, value in extra :: any do
			(ranked :: any)[key] = value
		end
	end
	ranked.Damage = if ranked.Damage then ranked.Damage * multiplier else nil
	ranked.SplashDamage = if ranked.SplashDamage then ranked.SplashDamage * multiplier else nil
	ranked.Heal = if ranked.Heal then ranked.Heal * multiplier else nil
	ranked.Absorb = if ranked.Absorb then ranked.Absorb * multiplier else nil
	ranked.DamageBonus = if ranked.DamageBonus then ranked.DamageBonus * multiplier else nil
	ranked.CritBonus = if ranked.CritBonus then ranked.CritBonus * multiplier else nil
	ranked.Reduction = if ranked.Reduction then ranked.Reduction * multiplier else nil
	ranked.HealShare = if ranked.HealShare then ranked.HealShare * multiplier else nil
	local dot = ranked.Dot
	if dot then
		ranked.Dot = {
			Damage = dot.Damage * multiplier,
			Ticks = dot.Ticks,
			Interval = dot.Interval,
			Burn = dot.Burn,
			Poison = dot.Poison,
			Shadow = dot.Shadow,
			Curse = dot.Curse,
		}
	end
	return ranked
end

-- Lectura de los atributos del jugador (publicados por el servidor).

local decoded: { [string]: Ranks } = {}
local decodedCount = 0
-- Rangos distintos que se recuerdan decodificados antes de vaciar la memoria.
local DECODED_LIMIT = 256

-- Clase, especialización y nivel del jugador.
function Loadout.Of(player: Player): (string?, string?, number)
	local classId = player:GetAttribute("Class")
	local specId = player:GetAttribute("Spec")
	return if typeof(classId) == "string" then classId else nil,
		if typeof(specId) == "string" then specId else nil,
		Progression.LevelOf(player)
end

-- Rangos subidos de la especialización actual del jugador.
function Loadout.RanksOf(player: Player): Ranks
	local json = player:GetAttribute("Ranks")
	if typeof(json) ~= "string" then
		return {}
	end
	local cached = decoded[json]
	if not cached then
		local ok, value = pcall(HttpService.JSONDecode, HttpService, json)
		cached = if ok and typeof(value) == "table" then value else {}
		if decodedCount >= DECODED_LIMIT then
			table.clear(decoded)
			decodedCount = 0
		end
		decoded[json] = cached
		decodedCount += 1
	end
	return cached
end

-- Ataque básico del jugador: el de su clase o el de cómo lleva las armas.
function Loadout.BasicAttack(player: Player): AbilityData.BasicAttack?
	local classId = player:GetAttribute("Class")
	local class = if typeof(classId) == "string" then Classes[classId] else nil
	if not class then
		return nil
	end
	local stance = Stances.Of(classId, player:GetAttribute("GearLook"))
	local own = if stance and class.StanceAttacks then class.StanceAttacks[stance] else nil
	return AbilityData.Abilities[own or class.BasicAttack]
end

-- Si el equipo del jugador sirve para la activa (las de escudo piden uno puesto).
function Loadout.GearAllows(player: Player, def: AbilityData.ActiveDef): boolean
	return not def.NeedsShield or Stances.HasShield(player:GetAttribute("GearLook"))
end

-- Habilidad del espacio del jugador.
function Loadout.PlayerAbilityAt(player: Player, slot: Slot): string?
	local classId, specId, level = Loadout.Of(player)
	return if classId then Loadout.AbilityAt(classId, specId, level, slot) else nil
end

-- Espacio del jugador en que está la habilidad.
function Loadout.PlayerSlotOf(player: Player, abilityId: string): Slot?
	local classId, specId, level = Loadout.Of(player)
	return if classId then Loadout.SlotOf(classId, specId, level, abilityId) else nil
end

-- Rango de una habilidad del jugador.
function Loadout.PlayerRank(player: Player, abilityId: string): number
	local classId, specId, level = Loadout.Of(player)
	return if classId then Loadout.Rank(classId, specId, level, Loadout.RanksOf(player), abilityId) else 0
end

-- Multiplicador de amenaza (PLAN.md, "Amenaza"): el de los tanks si su
-- especialización es de tank; antes de elegirla, el de su clase.
function Loadout.ThreatMultiplier(player: Player): number
	local classId, specId = Loadout.Of(player)
	if not classId then
		return 1
	end
	local spec = specOf(classId, specId)
	if spec then
		return if spec.Role == "Tank" then ThreatData.TankMultiplier else 1
	end
	return ThreatData.ClassMultiplier[classId] or 1
end

-- Rol de la especialización (Tank, Healer, Damage o Support); nil sin elegirla.
function Loadout.RoleOf(player: Player): string?
	local classId, specId = Loadout.Of(player)
	local spec = if classId then specOf(classId, specId) else nil
	return if spec then spec.Role else nil
end

return Loadout
