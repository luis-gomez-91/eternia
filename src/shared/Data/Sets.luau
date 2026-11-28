--!strict
-- Sets de apariencia (docs/fichas/apariencias/sets.md): cuerpos completos que el
-- jugador elige en el vestidor en vez de su avatar. Cada set tiene un modelo R15
-- por tipo de armadura en ServerStorage.ClassBodies; los que faltan todavía no
-- están hechos en 3D. No dan stats.

export type SetDef = {
	Name: string,
	Bodies: { Plate: string?, Leather: string?, Cloth: string? },
}

local Sets: { [string]: SetDef } = {
	RootGuardian = {
		Name = "Guardián de Raíz Negra",
		Bodies = { Plate = "RootGuardianPlate" },
	},
}

return Sets
