# Mazmorra: Guarida de Raíz Negra

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona:** [Bosque Sombrío](../zonas/bosque-sombrio.md) (puerta al fondo de las Ruinas del Templo Verde) · **Nivel mínimo:** 7 en normal, 10 en difícil
**Concepto visual:** pendiente · **Caja gris:** hecha (tarea 11 de [ESTADO.md](../../ESTADO.md), 1 dic 2026): las 7 salas y los 3 jefes en `Data/Dungeons` y `Data/Mobs`

## Idea
Bajo el templo, el Rey Goblin Krag alimenta la raíz madre que pudre el bosque, y su corte de goblins, arañas y estatuas vive entre sus raíces. Es la primera mazmorra: enseña la mecánica principal de la zona, **esquivar zonas marcadas en el suelo**. Cada jefe le suma algo: zonas que se quedan (Gruñón), zonas que se juntan con adds (Madre Araña) y zonas que cubren casi toda la sala (Krag).

## Ambiente
Cuevas de tierra y piedra del templo atravesadas por raíces negras gruesas que brillan en morado (el color de la zona, como en las Ruinas). Luz baja de cristales morados y antorchas goblin naranjas; el camino se lee por las antorchas. Va de lo goblin (empalizadas, tótems, botín apilado) a lo salvaje (nido de telarañas) y termina en una sala del templo tomada por la raíz madre, con el trono de Krag.

## Mapa
Recorrido en línea, de unos 600 studs, que baja en espiral. Duración objetivo: **12 a 15 min en normal** y 15 a 20 en difícil.

```
[Puerta de Raíz Negra] (desde las Ruinas)
   1 Empalizada goblin ── 2 Túnel de las raíces ── 3 Coto de caza (Gruñón)  ◆ control
                                                          |
   6 Galería de las estatuas ── 5 Cámara del nido (Madre Araña)  ◆ control ── 4 Puente del nido
   ◆ control (antes del trono)
          |
   7 Trono de Raíz (Rey Goblin Krag) ── salida: raíz que sube a las Ruinas
```

| # | Sala | Qué pasa | Duración |
|---|---|---|---|
| 1 | Empalizada goblin (entrada) | 2 grupos de goblins junto a fogatas: se aprende a matar primero al Chamán | 2 min |
| 2 | Túnel de las raíces | Trampa: las raíces del techo azotan el suelo en franjas marcadas mientras las Arañas Escupidoras disparan desde nichos | 2 min |
| 3 | Coto de caza | **Jefe 1: Gruñón el Cazador.** Cepos que quedan en el suelo como zonas a evitar | 2,5 min |
| 4 | Puente del nido | Evento: romper 3 sacos de huevos que bloquean el puente mientras salen Crías de Araña | 1,5 min |
| 5 | Cámara del nido | **Jefe 2: Madre Araña.** Charcos de veneno que quedan, crías que explotan y capullos | 2,5 min |
| 6 | Galería de las estatuas | 2 Guardianes de Musgo dormidos entre estatuas iguales y suelo con raíces que laten; al fondo se abre el atajo | 1,5 min |
| 7 | Trono de Raíz | **Jefe final: Rey Goblin Krag**, 3 fases | 3,5 min |

## Grupos de mobs entre jefes
Mobs de nivel 8 en normal (10 en difícil), con la vida y la XP de su ficha; los ayudantes que llaman los jefes y las Crías de Araña no dan XP.

| Lugar | Mobs | Cantidad |
|---|---|---|
| 1 Empalizada (2 grupos) | [Goblin Saqueador](../mobs/mob-cuerpo-a-cuerpo.md) + [Chamán Goblin](../mobs/chaman-goblin.md) | 3 + 1 por grupo (8) |
| 2 Túnel de las raíces | [Araña Escupidora](../mobs/mob-a-distancia.md) en nichos de las paredes | 4 |
| 4 Puente del nido | [Cría de Araña](../mobs/cria-de-arana.md), de los sacos | Sin tope: 2 por saco cada 8 s hasta romperlo |
| 6 Galería | [Guardián de Musgo](../mobs/guardian-de-musgo.md) de nivel 9 | 2 |

**Trampa del túnel (sala 2):** cada 4 s se marcan 2 franjas rojas de 5 studs de ancho, de pared a pared, que se llenan en 1 s; la raíz azota y hace 18 de daño y derriba 1 s. Las franjas cambian de lugar; las arañas disparan a quien se queda quieto.

**Evento del puente (sala 4):** 3 sacos de huevos (300 de vida para un jugador, con la misma escala del grupo que los jefes) tapan el puente. Cada saco suelta 2 crías cada 8 s mientras esté entero. No hay derrota: si se tarda, se juntan más crías.

**Suelo de la galería (sala 6):** charcos morados de radio 4 que aparecen con 1 s de aviso, duran 5 s y hacen 6 de daño por segundo. Los guardianes se pueden rodear (detectan a 14 studs), pero la puerta del trono se abre al matarlos.

## Escala por grupo (normal)
El daño no cambia; la vida de jefes, mobs y sacos sube con el grupo: **×1 con 1 jugador, ×1,8 con 2, ×2,5 con 3 y ×3,2 con 4**. Puesta así en `Data/Dungeons` (tarea 10); se ajusta con la prueba de los 3 jefes en caja gris (tarea 11).

## Jefes
| Jefe | Nivel | Vida (1 jugador) | Ficha |
|---|---|---|---|
| Gruñón el Cazador | 9 | 4.000 | [grunon-el-cazador.md](../jefes/grunon-el-cazador.md) |
| Madre Araña | 9 | 5.000 | [madre-arana.md](../jefes/madre-arana.md) |
| Rey Goblin Krag | 10 | 7.500 | [rey-goblin-krag.md](../jefes/rey-goblin-krag.md) |

## Atajos y puntos de control
- **Puntos de control** (fogata de raíz donde se reaparece): después de Gruñón, después de la Madre Araña y antes del Trono de Raíz.
- **Atajo:** al matar a los guardianes de la galería, una raíz se levanta y une la sala 6 con la entrada; quien entra tarde al grupo o reaparece llega al trono en 20 s.
- **Salida:** al morir Krag, la raíz madre se seca y abre una subida a las Ruinas, junto a la fogata 3. También vale volver a la ciudad.
- Si muere todo el grupo, el jefe de la sala vuelve a tener toda su vida; los jefes ya derrotados siguen muertos ([PLAN.md](../../PLAN.md#reglas)).

## Recompensas
XP: **unos 1.500 de base** en normal (presupuesto de la [ficha del Bosque](../zonas/bosque-sombrio.md#xp-del-1-al-10)): 718 de los 14 mobs (8 goblins y 4 arañas de nivel 8, a 47; 2 guardianes de nivel 9, a 77) y 800 de los jefes (150, 200 y 450). La primera victoria del día da XP y oro dobles. Loot personal: cada jugador recibe lo suyo.

- **Normal:** cada jefe deja 1 pieza (Común o Rara, a veces Épica); el cofre final de Krag, 1 o 2 piezas más, oro (provisorio hasta la Fase 4), 10 insignias y a veces una pieza de la apariencia **Guardián de Raíz Negra** en su color base ([sets.md](../apariencias/sets.md)).
- **Difícil:** XP ×1,5 (unos 2.250), oro ×2, piezas Raras y Épicas, a veces Legendaria; 20 insignias; la apariencia en otro color; 1% de la montura **Lobo de Raíz Negra** en Krag; título "Vencedor de la Guarida de Raíz Negra".

## Qué cambia en difícil
- Nivel 10 y grupo de 4 (se recomiendan un tank y un sanador; el Poder de equipo mínimo lo fija la Fase 4). Vida de jefes y mobs ×1,5 sobre la normal de 4 jugadores y daño ×1,3.
- Un mob más por grupo y 3 franjas de raíz en el túnel en vez de 2.
- Cada jefe suma una mecánica extra (en su ficha).

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** cueva con gotas y eco, raíces que crujen; en el nido, patas y siseos lejanos.
- **Detalles propios (ElevenLabs):** latido grave de la raíz madre (el mismo de las Ruinas, más fuerte), azote de raíz de la trampa, saco de huevos que se rompe.
- **Música:** tema de mazmorra con tambores goblin y cuerdas graves (APM Music en la beta; el final con ElevenLabs Music, elegido por Claude) y un tema propio para Krag.
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `BlackrootDen`), en lugar de las fuentes de Roblox y APM de arriba. El resto de los detalles, la capa de combate y los temas propios, por generar.

## Notas de prueba
- Caja gris hecha el 1 dic 2026 con las 7 salas, 3 jefes, Crías de Araña y sacos de huevos. Desde el 1 dic 2026 están la trampa de raíces del túnel (franjas), el suelo con charcos de la galería y las zonas que se quedan en el suelo de Gruñón y la Madre Araña. Desde el 2 dic 2026 está también el escudo de raíces vivas de Krag y los círculos seguros de su Corona. Aún no están: la puerta del trono que se abre al matar a los guardianes y el atajo, las ondas con hueco, el capullo de la Madre Araña y la mecánica extra de difícil de cada jefe. Los sacos del puente son mobs de 300 de vida que sueltan 2 crías cada 8 s; la sala se limpia al romperlos.
- Daño de los jefes (la tarea que pasaba de la Fase 2): medido en Studio con un Mage de nivel 10 (145 de vida) parado frente a cada jefe, sin esquivar: Gruñón 7 de daño por segundo, Madre Araña 7 y Krag 9. Quien no esquiva muere en unos 20 s; quien esquiva casi no recibe. Se dejó con los números de las fichas. Falta medir con tank y sanador de verdad en grupo.
- Daño de los jefes en difícil (5 dic 2026): servidor y 3 clientes de nivel 12 con equipo Raro (Warrior Guardián, Priest Luz y Mage Fuego, pilotos de `tools/boss-trial` sin esquivar). Con el golpe básico y `HardDamage` (Gruñón ×3, Madre Araña ×3, Krag ×1,7) el tank recibe todos los golpes: Gruñón muere en 101 s con el tank al 32% como mínimo; la Madre Araña, 117 s sin caer nadie salvo el Mage, que se queda en los charcos; Krag, fase 1 con el tank al 68%. La Madre Araña se alejaba 77 studs de su sitio y se reiniciaba: ahora retrocede solo dentro del 40% de su límite (27 studs). En la fase 2 de Krag, un solo daño no rompe las 3 raíces (unos 5.200 de vida cada una).
