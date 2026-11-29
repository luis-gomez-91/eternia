--!strict
-- Sets de apariencia (docs/fichas/apariencias/sets.md): cuerpos completos que el
-- jugador elige en el vestidor en vez de su avatar. Cada set tiene un modelo R15
-- por tipo de armadura en ServerStorage.ClassBodies; los que faltan todavía no
-- están hechos en 3D. No dan stats. El nombre sale de la tabla de textos
-- (clave Set.<Id>).

export type SetDef = {
	Bodies: { Plate: string?, Leather: string?, Cloth: string? },
	-- Cuerpos armados en pose T (los de Meshy): la animación baja los brazos y
	-- gira las manos 90°, así que lo que va en la mano se compensa.
	TPose: boolean?,
}

local Sets: { [string]: SetDef } = {
	RootGuardian = {
		Bodies = { Plate = "RootGuardianPlate", Leather = "RootGuardianLeather", Cloth = "RootGuardianCloth" },
		TPose = true,
	},
}

return Sets
