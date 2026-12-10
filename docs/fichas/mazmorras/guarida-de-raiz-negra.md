# Mazmorra: Guarida de Raíz Negra

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona:** [Bosque Sombrío](../zonas/bosque-sombrio.md) (puerta al fondo de las Ruinas del Templo Verde) · **Nivel mínimo:** 7 en normal, 10 en difícil
**Concepto visual:** pendiente · **Caja gris:** hecha (1 dic 2026) y rehecha como cueva de raíces (6 dic 2026): las 9 salas del [mapa](#mapa), el salón central, túneles, puertas y atajos en `Data/Dungeons` (`Cave`), con paredes, techo y suelo de Terrain

## Idea
Bajo el templo, el Rey Goblin Krag alimenta la raíz madre que pudre el bosque, y su corte de goblins, arañas y estatuas vive entre sus raíces. Es la primera mazmorra: enseña la mecánica principal de la zona, **esquivar zonas marcadas en el suelo**. Cada jefe le suma algo: zonas que se quedan (Gruñón), zonas que se juntan con adds (Madre Araña) y zonas que cubren casi toda la sala (Krag).

## Ambiente
Cuevas de tierra y piedra del templo atravesadas por raíces negras gruesas que brillan en morado (el color de la zona, como en las Ruinas). Luz baja de cristales morados y antorchas goblin naranjas; el camino se lee por las antorchas. Va de lo goblin (empalizadas, tótems, botín apilado) a lo salvaje (nido de telarañas) y termina en una sala del templo tomada por la raíz madre, con el trono de Krag.

## Mapa
Cueva de raíces con un salón central y dos alas (rehecha el 6 dic 2026, [estructura](../../PLAN.md#estructura-de-una-mazmorra)). Se entra por el sur y se baja hacia el norte: la empalizada y el túnel llevan al **Salón de la Raíz**; de ahí salen el **ala del cazador** (oeste, sube) con Gruñón y el **ala del nido** (este, baja) con la Madre Araña, en el orden que el grupo quiera; la puerta del norte se abre con los dos muertos y lleva a la galería y al trono de Krag. Duración objetivo: **13 a 16 min en normal** (2 más con la sala opcional) y 16 a 20 en difícil.

Plano visto desde arriba (u al este y v al sur, en studs desde la entrada; entre corchetes, la altura del suelo):

```
 v
-515        ┌──────────────────────┐
            │  9 TRONO DE RAÍZ     │  Krag  [-16]  sala hundida, techo 40
            │  (72 × 90)           │
-425        └─────────┬────────────┘
                      │ bajada ▼   ◆ control (antes del trono)
-392          ┌───────┴───────┐
              │ 8 GALERÍA     │ [-8]  2 guardianes, charcos
-328          └───────┬───────┘
 ┌──────────┐         ║ PUERTA DE KRAG (pide Gruñón y Madre Araña)
 │4 COTO    │  atajo  ║                         atajo  ┌───────────┐
 │Gruñón    │╲┄┄┄┄┄┄┄┄║┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄╱│7 NIDO     │
 │[+4]      │  ╲    ╭─┴─╮                       ╱   │Madre Araña│
 │(60 × 80) │    ╲  │ ✦ │                           │[-22]      │
 └────┬─────┘      ╲│SALÓN DE LA RAÍZ│[-12]        │(70 × 80)  │
      │ sube ▲      ╰─┬─╯ ◆ control                 └─────┬─────┘
 ┌────┴──────┐  ◄─────┤─────►  ┌──────────────────┐ baja ▼│
 │3 PERRERA  │◄───────┘└──────►│6 PUENTE DEL NIDO │───────┘
 │[-4] lobos │    ala oeste    │[-18] sobre el foso│  ala este
 └────┬──────┘                 └──────────────────┘
      │ rampa angosta ▲
 ┌────┴─────┐                ┌─────────┐
 │5 BOTÍN DE│ (opcional)     │ 2 TÚNEL │ [-8] techo bajo, franjas de raíz
 │KRAG [+6] │                └────┬────┘
 └──────────┘                ┌────┴────┐
                             │1 EMPAL. │ [0]
-30                          └────┬────┘
  0                            ENTRADA
     -150      -95            0            90       150   u
```

| # | Sala | Centro (u, v), suelo | Tamaño | Qué pasa |
|---|---|---|---|---|
| 1 | Empalizada goblin | (0, -62), 0 | 44 × 64 | 2 grupos de goblins junto a fogatas: se aprende a matar primero al Chamán |
| 2 | Túnel de las raíces | (0, -170), -8 | 30 × 72, techo 18 | Franjas de raíz de pared a pared y Arañas Escupidoras. Al limpiarlo se prende el control del salón |
| — | Salón de la Raíz | (0, -270), -12 | redondo, 68 | Centro de la mazmorra: punto de control, la puerta de Krag al norte y los dos atajos que vuelven de las recámaras |
| 3 | Perrera de Gruñón | (-100, -250), -4 | 36 × 48 | Ala oeste: los lobos del cazador y un saqueador. Reja hacia el coto |
| 4 | Coto de caza | (-140, -350), +4 | 60 × 80 | **Jefe 1: Gruñón el Cazador** (la sala alta) |
| 5 | Botín de Krag (opcional) | (-95, -185), +6 | redonda, 34 | Repisa sobre la perrera, por una rampa angosta: Capataz, Portaestandarte y 2 Saqueadores cuidan un cofre (oro y una pieza por jugador) |
| 6 | Puente del nido | (90, -255), -18 | 44 × 64 | Ala este: un puente de tierra de 18 de ancho sobre un foso de 14 de hondo (se sale por las rampas de los extremos); 3 sacos de huevos lo tapan |
| 7 | Cámara del nido | (150, -350), -22 | 70 × 80 | **Jefe 2: Madre Araña** (la sala hundida) |
| 8 | Galería de las estatuas | (0, -360), -8 | 40 × 64 | 2 Guardianes de Musgo y suelo con raíces que laten; su reja lleva al trono |
| 9 | Trono de Raíz | (0, -470), -16 | 72 × 90, techo 40 | **Jefe final: Rey Goblin Krag**, 3 fases |

- **Recámaras de jefe:** las tres conservan el tamaño y lo que estorba de la caja gris (pilar de Gruñón, los dos pilares de la Madre Araña, los del fondo del trono), con el suelo llano para no cambiar las mecánicas medidas; cambia el aspecto (paredes de roca con curvas, techo alto) y no el espacio. Las paredes salen hacia afuera con el ruido, nunca hacia adentro.
- **Puertas que se cierran:** un muro de raíces tapa la entrada de la recámara cuando el jefe entra en combate (alguien le pegó) y se abre cuando muere o se reinicia. Quien quedó afuera, o murió y reaparece, espera. El jefe no ataca al que se acerca.
- **Puerta de Krag:** al norte del salón, se abre cuando Gruñón y la Madre Araña están muertos.
- **Atajos:** al morir Gruñón o la Madre Araña se abre un túnel directo de su recámara al salón (sin volver por la perrera ni por el puente).
- **Alturas:** el ala oeste sube (el coto es la sala alta, a 16 sobre el salón) y la este baja (el nido, 10 por debajo, y el foso del puente); la galería sube un poco y el trono está hundido. Todas las rampas, de 30° o menos.
- **Aspecto:** paredes, techo y suelo de Terrain (roca `Slate`, como los riscos del Bosque; suelo de tierra `Ground` con manchas de barro `Mud` y la galería empedrada `Rock`), techo bajo en los pasillos (16 a 18) y alto en las recámaras (34 a 40), arcos de raíz a lo largo de los túneles, braseros goblin y cristales morados con luz.

## Grupos de mobs entre jefes
Mobs de nivel 8 en normal (10 en difícil), con la vida y la XP de su ficha; los ayudantes que llaman los jefes y las Crías de Araña no dan XP.

| Lugar | Mobs | Cantidad |
|---|---|---|
| 1 Empalizada (2 grupos) | [Goblin Saqueador](../mobs/mob-cuerpo-a-cuerpo.md) + [Chamán Goblin](../mobs/chaman-goblin.md) | 3 + 1 por grupo (8) |
| 2 Túnel de las raíces | [Araña Escupidora](../mobs/mob-a-distancia.md) en nichos de las paredes | 4 |
| 3 Perrera | Lobo Gris (hostil en la mazmorra) y Goblin Saqueador | 3 + 1 (un lobo más en difícil) |
| 5 Botín de Krag (opcional) | Capataz Goblin de nivel 9, Portaestandarte y 2 Saqueadores | 4 |
| 6 Puente del nido | [Cría de Araña](../mobs/cria-de-arana.md), de los sacos | Sin tope: 2 por saco cada 8 s hasta romperlo |
| 8 Galería | [Guardián de Musgo](../mobs/guardian-de-musgo.md) de nivel 9 | 2 |

**Trampa del túnel (sala 2):** cada 4 s se marcan 2 franjas rojas de 5 studs de ancho, de pared a pared, que se llenan en 1 s; la raíz azota y hace 18 de daño y derriba 1 s. Las franjas cambian de lugar; las arañas disparan a quien se queda quieto.

**Evento del puente (sala 6):** 3 sacos de huevos (300 de vida para un jugador, con la misma escala del grupo que los jefes) tapan el puente. Cada saco suelta 2 crías cada 8 s mientras esté entero. No hay derrota: si se tarda, se juntan más crías.

**Suelo de la galería (sala 8):** charcos morados de radio 4 que aparecen con 1 s de aviso, duran 5 s y hacen 6 de daño por segundo. La reja hacia el trono se abre al matar a los guardianes.

## Escala por grupo (normal)
El daño no cambia; la vida de jefes, mobs y sacos sube con el grupo: **×1 con 1 jugador, ×1,8 con 2, ×2,5 con 3 y ×3,2 con 4**. Puesta así en `Data/Dungeons` (tarea 10); se ajusta con la prueba de los 3 jefes en caja gris (tarea 11).

## Jefes
| Jefe | Nivel | Vida (1 jugador) | Ficha |
|---|---|---|---|
| Gruñón el Cazador | 9 | 4.000 | [grunon-el-cazador.md](../jefes/grunon-el-cazador.md) |
| Madre Araña | 9 | 5.000 | [madre-arana.md](../jefes/madre-arana.md) |
| Rey Goblin Krag | 10 | 4.000 | [rey-goblin-krag.md](../jefes/rey-goblin-krag.md) |

## Atajos y puntos de control
- **Puntos de control** (fogata de raíz donde se reaparece): en el Salón de la Raíz (se prende al limpiar el túnel) y antes del Trono de Raíz (al limpiar la galería).
- **Atajos:** un túnel de cada recámara de las alas al salón, que se abre al matar a su jefe.
- **Salida:** al morir Krag, portal de salida y cofre en el trono; el portal no deja salir a quien no abrió su cofre. También vale volver a la ciudad.
- Si muere todo el grupo, el jefe de la sala vuelve a tener toda su vida y la puerta de su recámara se abre; los jefes ya derrotados siguen muertos ([PLAN.md](../../PLAN.md#reglas)).

## Recompensas
XP (6 dic 2026): el cofre final da **el 6% de la banda del 1 al 10 (745)** en normal (`Chest.XpShare` en `Data/Dungeons`; [reparto de la zona](../zonas/bosque-sombrio.md#xp-del-1-al-10)), más la de los mobs y jefes (15 + 4 × nivel por mob común; los jefes, la suya). La primera victoria del día duplica toda la XP de la partida, la del cofre incluida. **Botín de Krag:** cofre por jugador con 30 de oro (×2 en difícil) y una pieza de la tabla de los jefes. La primera victoria del día da XP y oro dobles. Loot personal: cada jugador recibe lo suyo.

- **Normal:** cada jefe deja 1 pieza (Común o Rara, a veces Épica); el cofre final de Krag, 1 o 2 piezas más, oro (provisorio hasta la Fase 4), 10 insignias y a veces una pieza de la apariencia **Guardián de Raíz Negra** en su color base ([sets.md](../apariencias/sets.md)).
- **Difícil:** XP ×1,5 (el cofre, 1.120), oro ×2, piezas Raras y Épicas, a veces Legendaria; 20 insignias; la apariencia en otro color; 1% de la montura **Lobo de Raíz Negra** en Krag; título "Vencedor de la Guarida de Raíz Negra".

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
- **Detalles en juego (6 dic 2026):** latido de la raíz madre (`RootHeartbeat`, 88534327074276) cada 20 a 35 s (`Details` de `Data/Music`), azote de las Raíces vivas (`RootLash`, 135253491409708) y saco de huevos que revienta (`EggBurst`, 138177196405229). Los 3 jefes con sonidos propios (ver sus fichas).

## Notas de prueba
- Caja gris hecha el 1 dic 2026 con las 7 salas, 3 jefes, Crías de Araña y sacos de huevos. Desde el 1 dic 2026 están la trampa de raíces del túnel (franjas), el suelo con charcos de la galería y las zonas que se quedan en el suelo de Gruñón y la Madre Araña. Desde el 2 dic 2026 está también el escudo de raíces vivas de Krag y los círculos seguros de su Corona. Aún no están: la puerta del trono que se abre al matar a los guardianes y el atajo, las ondas con hueco, el capullo de la Madre Araña y la mecánica extra de difícil de cada jefe. Los sacos del puente son mobs de 300 de vida que sueltan 2 crías cada 8 s; la sala se limpia al romperlos.
- Daño de los jefes (la tarea que pasaba de la Fase 2): medido en Studio con un Mage de nivel 10 (145 de vida) parado frente a cada jefe, sin esquivar: Gruñón 7 de daño por segundo, Madre Araña 7 y Krag 9. Quien no esquiva muere en unos 20 s; quien esquiva casi no recibe. Se dejó con los números de las fichas. Falta medir con tank y sanador de verdad en grupo.
- Daño de los jefes en difícil (5 dic 2026): servidor y 3 clientes de nivel 12 con equipo Raro (Warrior Guardián, Priest Luz y Mage Fuego, pilotos de `tools/boss-trial` sin esquivar). Con el golpe básico y `HardDamage` (Gruñón ×3, Madre Araña ×3, Krag ×1,7) el tank recibe todos los golpes: Gruñón muere en 101 s con el tank al 32% como mínimo; la Madre Araña, 117 s sin caer nadie salvo el Mage, que se queda en los charcos; Krag, fase 1 con el tank al 68%. La Madre Araña se alejaba 77 studs de su sitio y se reiniciaba: ahora retrocede solo dentro del 40% de su límite (27 studs). En la fase 2 de Krag, un solo daño no rompe las 3 raíces (unos 5.200 de vida cada una).
- Cueva de raíces (6 dic 2026): las 9 salas con el salón central, las dos alas, la sala opcional del Tesoro de Krag (cofre de 30 de oro, el doble en difícil, y una pieza de la tabla de jefe) y los atajos, en Terrain (roca Slate, suelo Ground y barro). La cueva se arma en 0,4 s y se borra al cerrar la partida; ningún punto del suelo queda abierto al cielo. Recorrida entera en Studio (también los atajos, la rampa del Tesoro, el puente y el trono) y en el simulador de iPhone (mapa con ramas con M). Las puertas: la de cada recámara se cierra al empezar la pelea y se abre si el grupo se reinicia o al matar al jefe; la de Krag pide Gruñón y la Madre Araña. Medidos una vez en difícil con servidor y 3 clientes (Guardián, Luz y Fuego en nivel 12, esquivando): Gruñón 121 s, Madre Araña 142 s y Krag 173 s, sin bajas y sin cambios de objetivo; no cambia ningún número.
