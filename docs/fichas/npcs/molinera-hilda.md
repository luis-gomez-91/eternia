# NPC: Molinera Hilda

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Claro del Molino, en la puerta del molino, junto a la fogata 1.

## Qué hace
Cuenta historia: da la primera misión (Lobos junto al molino, la que cierra el tutorial) y las misiones de historia 1 y 2 del Bosque Sombrío, y avisa del evento Invasión goblin.

## Aspecto
- Mujer robusta de mediana edad, mejillas rojas, pelo rubio recogido bajo un pañuelo blanco, delantal enharinado y un rodillo en la mano a modo de arma.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | ¡Por fin alguien con espada! Esos goblins me roban el grano cada noche. | Finally, someone with a blade! Those goblins steal my grain every night. |
| Tutorial, al llegar | ¡Eh, viajero! ¡Por aquí, junto al molino! | Hey, traveler! Over here, by the mill! |
| Primera misión, al ofrecerla | ¿Llegaste por el portal? Bien. Los lobos bajaron del bosque y no me dejan acercarme al trigo. Espanta a tres en los campos, al este del molino. | You came through the portal? Good. The wolves came down from the woods and won't let me near the wheat. Thin out three of them in the fields, east of the mill. |
| Primera misión, mientras caza | Los lobos tienen la barra amarilla: son neutrales y no te atacan hasta que les pegas. La de los goblins es roja: esos van por ti si te acercas. ¡Con tres lobos me basta! | The wolves have a yellow bar: they're neutral and leave you be until you strike. The goblins' bar is red: those come at you if you get close. Three wolves will do! |
| Primera misión, al entregarla | No eres un viajero cualquiera. Quédate un tiempo: este claro necesita manos como las tuyas. | You're no ordinary traveler. Stay a while: this clearing needs hands like yours. |
| Historia 1, al terminar | ¿Un mapa del templo viejo? Esto no me gusta nada. | A map of the old temple? I don't like this one bit. |
| Historia 2 | Un ogro cierra el camino al bosque. Trabaja para el Rey Krag, dicen. | An ogre blocks the road to the forest. Works for King Krag, they say. |
| Evento | ¡Los goblins atacan el molino! ¡Defiéndelo! | The goblins are attacking the mill! Defend it! |

## Notas
- Su texto del evento sale como aviso en toda la zona.
- Desde el 6 dic 2026 el tutorial termina con ella: al cruzar el portal, el panel pasa a Hilda, explica el "!" y el "?" y pide la primera misión (`WolvesAtTheMill`); la historia 1 la pide entregada.
- En la caja gris (30 nov 2026) está junto a la fogata del Claro del Molino. Con la tarea 6 da y recibe las historias 1 (`SmokeAtTheMill`) y 2 (`TheRoadWarden`) de `Data/Quests`, con "!" y "?" sobre la cabeza; el evento llega con la tarea 8.
- Mientras la Exploradora Nara no exista (llega con el Bosque Profundo, tarea 8), el collar del ogro de la historia 2 se le entrega a Hilda; al llegar Nara, cambiar `TurnIn` en `Data/Quests`.
