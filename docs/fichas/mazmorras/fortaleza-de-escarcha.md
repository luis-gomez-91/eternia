# Mazmorra: Fortaleza de Escarcha

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Zona:** [Picos Helados](../zonas/picos-helados.md) (puerta en la cima norte) · **Nivel mínimo:** 27 en normal, 30 en difícil
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19 de [ESTADO.md](../../ESTADO.md))

## Idea
La fortaleza que los enanos levantaron en la cima y que la Reina de Escarcha hizo suya. Mecánica central: **moverse para no congelarse y romper el hielo de los aliados**.

## La mecánica: Frío y Bloque de hielo
- **Frío:** marca que se acumula de 0 a 5. Sube por quedarse quieto en zonas heladas (1 cada 2 s) y por ataques de frío; baja 1 por segundo al moverse fuera de ellas o junto a un brasero. Cada punto ralentiza 6%. Se ve sobre la barra de vida.
- **Bloque de hielo:** al llegar a 5, el jugador queda encerrado, sin actuar, y pierde 5% de vida por segundo. El bloque se rompe a golpes de los aliados (tiene 600 de vida, sin escala por grupo). Jugando solo, se rompe a los 4 s y no quita más del 20%.

## Ambiente
Piedra enana tallada cubierta de hielo azul, estandartes rotos, braseros apagados que se pueden encender, y al final un salón del trono abierto a la aurora.

## Mapa
Recorrido en línea de unos 700 studs, subiendo. **12 a 15 min en normal**, 15 a 20 en difícil.

| # | Sala | Qué pasa | Duración |
|---|---|---|---|
| 1 | Puerta rota | 2 grupos de Enanos Corruptos y Ballesteros | 2 min |
| 2 | Galería del viento | Ráfagas por ventanas que dan Frío; se avanza de brasero en brasero | 2 min |
| 3 | Armería | **Jefe 1: [Capitán Borin](../jefes/capitan-borin.md)** ◆ control | 2,5 min |
| 4 | Forja apagada | Evento: defender la forja 60 s hasta que prenda | 1,5 min |
| 5 | Sala de las estatuas | **Jefe 2: [Gólem de Hielo](../jefes/golem-de-hielo.md)** ◆ control | 2,5 min |
| 6 | Escalera helada | Yetis Jóvenes y suelo de hielo; al final se abre el atajo ◆ control | 1,5 min |
| 7 | Salón de la aurora | **Jefe final: [Reina de Escarcha](../jefes/reina-de-escarcha.md)** | 3,5 min |

## Grupos de mobs entre jefes
Nivel 28 en normal, 30 en difícil.

| Lugar | Mobs | Cantidad |
|---|---|---|
| 1 (2 grupos) | Enano Corrupto + Ballestero Enano | 2 + 1 por grupo (6) |
| 2 | Lobo de Hielo | 4 |
| 4 | Enano Corrupto, en 3 oleadas (los ayudantes no dan XP) | 9 |
| 6 | Yeti Joven + Chamán de Escarcha | 2 + 1 |

## Escala por grupo
La vida de jefes, mobs, estatuas y espejos sube ×1, ×1,8, ×2,5 y ×3,2 con 1 a 4 jugadores; el daño no cambia.

## Atajos y puntos de control
Controles tras el Capitán, tras el Gólem y antes del salón. Un montacargas enano une la sala 6 con la entrada. Salida: el mismo montacargas, hasta el santuario.

## Recompensas
- **XP:** cofre final 7% de la banda en normal (9.300 XP), ×1,5 en difícil, más la XP de los mobs; la primera victoria del día duplica toda la XP de la partida ([zona](../zonas/picos-helados.md#xp-del-20-al-30)).
- **Normal:** piezas Comunes y Raras, a veces Épica; 10 insignias; a veces apariencia **Centinela de Escarcha** ([sets.md](../apariencias/sets.md)).
- **Difícil:** XP ×1,5, oro ×2, Raras y Épicas, a veces Legendaria; 20 insignias; el set en otro color; montura **Oso de Escarcha** (1%, Reina); título "Vencedor de la Fortaleza de Escarcha".
- Objetos únicos de sus jefes (22): [OBJETOS.md](../objetos/OBJETOS.md#fortaleza-de-escarcha).

## Qué cambia en difícil
Grupo de 4; vida ×1,5 sobre la normal de 4 y daño ×1,3; un mob más por grupo; la forja pide 75 s; cada jefe suma una mecánica.

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md). Fondo: viento en piedra y hielo que cruje. Propios: hielo que encierra y que se rompe, brasero que prende, montacargas. Música: coros graves y campanas, y un tema para la Reina.

## Notas de prueba
- Ficha sin caja gris. Motor nuevo: marca de Frío acumulable, Bloque de hielo que los aliados golpean, braseros que se encienden.
