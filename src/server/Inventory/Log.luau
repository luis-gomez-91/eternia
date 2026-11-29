--!strict
-- Registro de cambios del inventario (PLAN.md, "Respaldo de datos"): la parte
-- sin servicios de Roblox, para poder probarla. Lo usa InventoryLogService.
--
-- Cada entrada dice qué pasó con un ítem. Las que suman un ítem al jugador
-- (Loot, Returned) guardan el ítem entero, para poder devolverlo igual; las que
-- solo lo mueven (Equip, Unequip) guardan su Id. Full anota el botín que no
-- entró porque la mochila estaba llena (no llegó a ser del jugador).

local Items = require(game:GetService("ReplicatedStorage").Shared.Data.Items)

export type Kind = "Loot" | "Full" | "Equip" | "Unequip" | "Returned" | "Removed"

export type Entry = {
	Time: number, -- os.time()
	Kind: Kind,
	ItemId: string,
	Item: Items.Item?, -- copia del ítem cuando el jugador lo gana
	Source: string?, -- de dónde vino (Id del mob, "Return"...)
}

local Log = {}

-- Entradas que se guardan por jugador; al pasarse, se borran las más viejas.
Log.MaxEntries = 500

-- Clases de entrada que hacen al jugador dueño del ítem.
local GAINS: { [Kind]: boolean } = { Loot = true, Returned = true }

function Log.Entry(kind: Kind, item: Items.Item, source: string?, time: number?): Entry
	return {
		Time = time or os.time(),
		Kind = kind,
		ItemId = item.Id,
		Item = if GAINS[kind] or kind == "Full" then table.clone(item) else nil,
		Source = source,
	}
end

-- Suma entradas nuevas al final y recorta las más viejas. No cambia `list`.
function Log.Append(list: { Entry }, entries: { Entry }, max: number?): { Entry }
	local limit = max or Log.MaxEntries
	local result = table.clone(list)
	table.move(entries, 1, #entries, #result + 1, result)
	local extra = #result - limit
	if extra > 0 then
		table.move(result, extra + 1, #result, 1)
		for i = #result, limit + 1, -1 do
			result[i] = nil
		end
	end
	return result
end

-- Ítems que el registro dice que el jugador ganó y que ya no tiene en la mochila
-- ni puestos, sin contar los que salieron por una razón válida (Removed).
-- Hoy ningún ítem se pierde a propósito, así que todo lo que sale acá es un
-- ítem perdido que se puede devolver.
function Log.Missing(list: { Entry }, owned: { [string]: boolean }): { Items.Item }
	local state: { [string]: Items.Item | false } = {}
	local order: { string } = {}
	for _, entry in list do
		if GAINS[entry.Kind] and entry.Item then
			if state[entry.ItemId] == nil then
				table.insert(order, entry.ItemId)
			end
			state[entry.ItemId] = entry.Item
		elseif entry.Kind == "Removed" then
			state[entry.ItemId] = false
		end
	end
	local missing = {}
	for _, id in order do
		local item = state[id]
		if item and not owned[id] then
			table.insert(missing, table.clone(item))
		end
	end
	return missing
end

-- Ids de todo lo que el jugador tiene, en la mochila y puesto.
function Log.Owned(inventory: { Items.Item }, equipped: { [string]: Items.Item }): { [string]: boolean }
	local owned = {}
	for _, item in inventory do
		owned[item.Id] = true
	end
	for _, item in equipped do
		owned[item.Id] = true
	end
	return owned
end

return Log
