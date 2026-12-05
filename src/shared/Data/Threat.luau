--!strict
-- Amenaza como datos. Ver PLAN.md, "Reglas de especialización" (Amenaza) y
-- "Sistemas principales": cada enemigo lleva una tabla de amenaza en el
-- servidor y persigue al que más tiene.

return table.freeze({
	-- Amenaza por punto de daño hecho al enemigo.
	PerDamage = 1,
	-- Amenaza por punto de vida curado a alguien que pelea con el enemigo.
	PerHeal = 0.5,
	-- Amenaza al ser detectado de cerca o por un enemigo vecino que se suma.
	OnDetect = 1,
	-- Para cambiar de objetivo, el otro tiene que superar al actual en esta
	-- proporción (evita que el enemigo salte de un jugador a otro a cada golpe):
	-- 10% si está cuerpo a cuerpo (a MeleeRange studs o menos del enemigo) y
	-- 30% si está a distancia, como en WoW. Sin el de distancia, en nivel bajo
	-- el primer hechizo del Mage o la curación del sanador se llevaban al jefe
	-- en cuanto el tank quedaba unos segundos sin pegar (enraizado, arrastrado).
	SwitchMargin = 1.1,
	RangedSwitchMargin = 1.3,
	MeleeRange = 8,
	-- Los tanks generan 3 veces más amenaza (PLAN.md): las especializaciones
	-- de tank (Data/Specs, rol Tank).
	TankMultiplier = 3,
	-- Antes de elegir especialización (niveles 1 a 9), por clase.
	ClassMultiplier = table.freeze({
		Warrior = 3,
		Paladin = 3,
	}),
})
