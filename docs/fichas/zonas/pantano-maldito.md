# Zona: Pantano Maldito

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Niveles:** 30–40
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
Un pueblo de pescadores tragado por el agua bajo una luna roja: el último abad de la catedral, hoy el Lich, no deja descansar a nadie. Enseña a **matar a tiempo lo que aparece** (los que se levantan, los llamados de las brujas), a cortar curaciones y maldiciones y a **separarse**.

## Ambiente y paleta
- Agua verde, árboles muertos, niebla densa, luna roja, lluvia. Piedra mojada, verde apagado y granate; faroles cálidos en lo habitado.
- La niebla nunca tapa la pelea ni los avisos de ataque.

## Mapa
Unos 1.000 studs, cerrado por bosque muerto y riscos ([plano en PLAN.md](../../PLAN.md#pantano-maldito-3040)). Con la **Ciénaga Hundida**, una cuenca de 20 studs o más con agua baja y el corazón del pantano en el fondo. Se camina por pasarelas, islotes y agua baja; el agua honda frena.

| Subárea | Niveles | Qué hay |
|---|---|---|
| Aldea Hundida | 30–33 | Refugio sobre pilotes, casas hundidas, juncales con sapos, molino roto. Lugar del evento |
| Ciénaga de los Muertos | 34–37 | Islotes, barco hundido, fuegos fatuos, la cuenca |
| Cementerio Antiguo | 38–40 | Loma con mausoleos, cabaña de la bruja, torre de la catedral |

**Fogatas (4):** refugio (portal), islote de la Ciénaga, pie de la loma y barco hundido. **Hitos:** torre, luna roja y molino.

## Mobs
| Mob | Subárea | Nivel | Ficha |
|---|---|---|---|
| Sapo Gigante | Aldea | 30–32 | [sapo-gigante.md](../mobs/sapo-gigante.md) |
| Ahogado | Aldea y Ciénaga | 31–35 | [ahogado.md](../mobs/ahogado.md) |
| Esqueleto Arquero | Ciénaga | 34–37 | [esqueleto-arquero.md](../mobs/esqueleto-arquero.md) |
| Fuego Fatuo | Ciénaga | 34–37 | [fuego-fatuo.md](../mobs/fuego-fatuo.md) |
| Bruja del Pantano | Cementerio | 38–40 | [bruja-del-pantano.md](../mobs/bruja-del-pantano.md) |
| Coloso de Fango (evento) | Aldea | según el evento | [coloso-de-fango.md](../mobs/coloso-de-fango.md) |

## Élite raro
[Bruja Mor'gana](../mobs/bruja-morgana.md), nivel 38, en su cabaña, cada 10 minutos. Vencerla una vez abre la mazmorra.

## Evento de zona: Luna de sangre
Cada 30 min, dura 5. La luna se agranda y 3 oleadas de Ahogados y Sapos atacan el refugio; en la tercera llega el Coloso de Fango. Si caen los 3 pilotes no hay cofre de oro. Participación como en las otras zonas (bronce 10%, plata 40%, oro 70% del mejor). El cofre da XP: bronce 1% de la banda (2.420 XP), plata 2% (4.840 XP) y oro 3% (7.265 XP).

## Encargos (12)
4 por subárea. XP de cada uno: Aldea (1 a 4) 1,6% de la banda (3.875 XP), Ciénaga (5 a 8) 2,4% (5.810 XP) y Cementerio (9 a 12) 2,0% (4.840 XP).

| # | Tipo | Descripción |
|---|---|---|
| 1 | Matar | 8 Sapos Gigantes |
| 2 | Recolectar | 6 glándulas de sapo |
| 3 | Matar | 10 Ahogados |
| 4 | Altar | Encender 3 faroles de las pasarelas |
| 5 | Matar | 10 Arqueros |
| 6 | Matar | 6 Fuegos Fatuos |
| 7 | Escoltar | La barca de hierbas de Mirta, 2 emboscadas |
| 8 | Recolectar | 6 raíces de la cuenca |
| 9 | Matar | 8 Brujas del Pantano |
| 10 | Recolectar | 5 frascos de las brujas |
| 11 | Altar | Sellar 4 criptas (cada una levanta 2 Ahogados) |
| 12 | Altar | Tocar 3 campanas hundidas |

## Misión de historia (4)
1. **Los que no descansan** (30, Aldo): calmar a los ahogados de la aldea. 2,5% de la banda (6.050 XP).
2. **La campana del molino** (33, Aldo): romperla y llevar el badajo a Mirta. 3,5% de la banda (8.475 XP).
3. **El rastro de luces** (35, Mirta y Beno): seguir los fuegos fatuos; Beno cuenta quién fue el Lich. 4,5% de la banda (10.895 XP).
4. **Tres campanadas** (37, Beno): el farol de Mor'gana y las campanas hundidas abren la Catedral (nivel 37, élite derrotada). 5,5% de la banda (13.315 XP).

## XP del 30 al 40
Hacen falta 242.099 XP ([tabla de niveles](../niveles.md#por-nivel)).

| Fuente | Parte | XP |
|---|---|---|
| Encargos (12) | 24% | 58.105 |
| Historia (4) | 16% | 38.735 |
| Mazmorra normal (una pasada, con la primera victoria del día) | 14% | 33.895 |
| 2 eventos en plata | 4% | 9.685 |
| Mobs y élite | ~42% | ~101.680 |

Son partes de la banda, así que siguen solas a la tabla de niveles (`XpShare` en `Data/Quests`, `Data/ZoneEvents` y el `Chest` de `Data/Dungeons`).

## Cofres y NPCs
10 cofres (3 en la Aldea, 4 en la Ciénaga, 3 en el Cementerio). NPCs: [Barquero Aldo](../npcs/barquero-aldo.md), [Herbolaria Mirta](../npcs/herbolaria-mirta.md) y [Guardián Beno](../npcs/guardian-beno.md).

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md). Fondo: ranas y pasarelas (Aldea), burbujas y niebla (Ciénaga), lluvia y campana lejana (Cementerio). Música grave e inquietante.

## Notas de prueba
- Sin caja gris. Motor nuevo: pasivas Veneno y Se levanta, pilotes con vida.
