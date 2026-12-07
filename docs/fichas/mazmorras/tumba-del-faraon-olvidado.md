# Mazmorra: Tumba del Faraón Olvidado

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona:** [Arenas Rojas](../zonas/arenas-rojas.md) (puerta al fondo de la Ciudad Enterrada) · **Nivel mínimo:** 17 en normal, 20 en difícil
**Concepto visual:** pendiente · **Caja gris:** hecha (2 dic 2026, tarea 14 de [ESTADO.md](../../ESTADO.md)), con lo que falta anotado ahí; rehecha con el plano de abajo el 6 dic 2026

## Idea
Bajo la capital enterrada, el Faraón Ankhamon duerme custodiado por su guardia de arena y su sacerdotisa, y se mantiene vivo con escudos de luz y curaciones rituales. Es la segunda mazmorra y enseña su mecánica principal: **romper escudos y cortar curaciones**. Cada jefe le suma algo: el escudo que hay que romper a tiempo (Guardián de Arena), el que cura y hay que interrumpir (Sacerdotisa Momia) y las dos cosas a la vez, con ayudantes que protegen al jefe (Faraón Ankhamon). La primera mazmorra enseñó a moverse; esta enseña a elegir el objetivo y a coordinar el daño.

## Ambiente
Salas de arenisca con jeroglíficos pintados, antorchas de brasa naranja y cristales turquesa en las columnas (el color de la zona). Arena que cae del techo, sarcófagos en las paredes y estatuas de chacal. Va de lo sencillo (vestíbulo, pasillos) a lo sagrado (santuario con el ankh de oro) y termina en la cámara del trono bajo un hueco que deja entrar un haz de sol, el "Sol eterno" de Ankhamon.

## Mapa
Tumba de piedra tallada con un salón central y dos alas (plano del 6 dic 2026, [estructura](../../PLAN.md#estructura-de-una-mazmorra); construido el mismo día con el `Cave` de `Data/Dungeons`). Se entra por el sur y se baja por una escalinata al **Salón de los Chacales**; de ahí salen el **ala de la arena** (oeste, baja) con el Guardián de Arena y el **ala del ankh** (este, sube) con la Sacerdotisa Momia, en el orden que el grupo quiera; la puerta del norte se abre con los dos muertos y lleva a la galería y a la Cámara del Sol Eterno. Duración objetivo: **12 a 15 min en normal** (2 más con la sala opcional) y 15 a 20 en difícil.

Plano visto desde arriba (u al este y v al sur, en studs desde la entrada; entre corchetes, la altura del suelo):

```
 v
-425          ┌──────────────────────┐
              │ 7 CÁMARA DEL SOL     │ Faraón [-20]  techo 40, haz de sol
              │ ETERNO (70 × 90)     │
-335          └─────────┬────────────┘
                        │ escalones ▼   ◆ control (antes del trono)
-302            ┌───────┴───────┐
                │ 6 GALERÍA     │ [-14] guardias, sarcófagos, rayos de sol
-238            └───────┬───────┘
 ┌───────────┐          ║ PUERTA DEL FARAÓN (pide Guardián y Sacerdotisa)   ┌───────────┐
 │3 GUARDIA- │  atajo   ║                                          atajo   │5 SANTUARIO│
 │NES [-22]  │┄┄┄┄┄┄┄┄┄┄║┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄│DEL ANKH   │
 │Guardián   │        ╭─┴─╮                                              │[+4] Sacer-│
 │(60 × 80)  │        │SALÓN DE LOS CHACALES│ [-10] ◆ control             │dotisa     │
 └────┬──────┘        ╰─┬─╯                                              │(64 × 80)  │
      │ baja ▼  ◄───────┤───────►  sube ▲ (escalones)                    └────┬──────┘
 ┌────┴──────────┐      │      ┌───────────────┐   ┌──────────┐ escalones ▲   │
 │2 PASILLO DE   │◄─────┘└────►│4 CANOPES [-4] │──►│8 ESCRIBA │ (opcional)    │
 │ARENAS [-16]   │  ala oeste  │(40 × 64)      │   │[+4] cofre│               │
 └───────────────┘             └──────┬────────┘   └──────────┘  ala este ────┘
                         escalinata ▼ │
                           ┌──────────┴┐
                           │1 VESTÍBULO│ [0]
-30                        └─────┬─────┘
  0                           ENTRADA
     -150      -100         0          100       150   u
```

| # | Sala | Centro (u, v), suelo | Tamaño | Qué pasa |
|---|---|---|---|---|
| 1 | Vestíbulo de arena | (0, -62), 0 | 44 × 64 | 2 grupos de momias con un sacerdote. Al limpiarlo se prende el control del salón |
| — | Salón de los Chacales | (0, -170), -10 | redondo, 68 | Centro: punto de control, la puerta del Faraón al norte y los dos atajos de las recámaras. Se baja desde el vestíbulo por una escalinata |
| 2 | Pasillo de arenas movedizas | (-95, -160), -16 | 30 × 72, techo 18 | Ala oeste (baja): charcos que ralentizan y escarabajos que salen de la arena |
| 3 | Sala de los Guardianes | (-150, -260), -22 | 60 × 80 | **Jefe 1: Guardián de Arena** (la sala hundida) |
| 4 | Cámara de los canopes | (95, -160), -4 | 40 × 64 | Ala este (sube): 4 canopes con escudo |
| 5 | Santuario del Ankh | (150, -260), +4 | 64 × 80 | **Jefe 2: Sacerdotisa Momia** (la sala alta) |
| 8 | Cámara del escriba (opcional) | (100, -90), +4 | redonda, 34 | Repisa sobre los canopes por una escalera angosta: un Guardia de Arena y 2 momias cuidan un cofre (oro y una pieza por jugador) |
| 6 | Galería de los sarcófagos | (0, -270), -14 | 40 × 64 | Guardias, momias de los sarcófagos y rayos de sol; su reja lleva al trono |
| 7 | Cámara del Sol Eterno | (0, -380), -20 | 70 × 90, techo 40 | **Jefe final: Faraón Ankhamon**, 3 fases |

- **Recámaras de jefe:** el mismo tamaño de la fila (60 × 80, 64 × 80 y 70 × 90), suelo llano y los pilares y obeliscos de siempre, para no cambiar las mecánicas medidas.
- **Puertas que se cierran:** una losa de arenisca baja en la entrada de cada recámara cuando el jefe entra en combate y sube cuando muere o el grupo se reinicia. La puerta del Faraón pide los dos jefes de las alas.
- **Atajos:** al morir el Guardián o la Sacerdotisa se abre un pasillo directo de su recámara al salón. Reemplazan al atajo de la galería a la entrada.
- **Alturas:** el ala oeste baja hacia la arena (la sala del Guardián, 12 por debajo del salón), la este sube al santuario (14 por encima); el trono está hundido. Los desniveles son escalones tallados (de 1 stud, sobre rampas de 30° o menos), no rampas lisas.
- **Aspecto:** Terrain con muros rectos y esquinas casi vivas pero rotos a tramos (bloques que faltan, siempre hacia afuera), techo plano; muros y techo `Brick` color arenisca, suelo `Pavement` (el de la Ciudad Enterrada), arena `Sand` que entra por las grietas y se amontona junto a las paredes (no en las recámaras), suelo de mármol en el santuario y la cámara del sol (`Asphalt` claro: Terrain no tiene `Marble`). Materiales que no usa la Guarida ni las Arenas con otro color. Los escalones son piezas de arenisca sobre el Terrain (`Dungeons.Steps`); las puertas, una losa con un ankh turquesa que sube del suelo; antorchas en braseros, pilares con luz turquesa, chacales en el salón y en las recámaras, y un haz de luz del Sol eterno sobre el trono.

Recorrido anterior (caja gris del 2 dic 2026, en fila, reemplazada por el plano de arriba):

```
[Puerta de la Tumba] (desde la Ciudad Enterrada)
   1 Vestíbulo de arena ── 2 Pasillo de arenas movedizas ── 3 Sala de los Guardianes (Guardián de Arena)  ◆ control
                                                                  |
   6 Galería de los sarcófagos ── 5 Santuario del Ankh (Sacerdotisa Momia)  ◆ control ── 4 Cámara de los canopes
   ◆ control (antes del trono)
          |
   7 Cámara del Sol Eterno (Faraón Ankhamon) ── salida: escalera de luz a la Ciudad Enterrada
```

| # | Sala | Qué pasa | Duración |
|---|---|---|---|
| 1 | Vestíbulo de arena (entrada) | 2 grupos de Momias Vendadas con un Sacerdote Vendado: se aprende a romper su escudo y a matar primero al que cura | 2 min |
| 2 | Pasillo de arenas movedizas | Trampa: charcos de arena que ralentizan y escarabajos que salen de la arena a embestir | 2 min |
| 3 | Sala de los Guardianes | **Jefe 1: Guardián de Arena.** Escudo de arena que se rompe a tiempo o se regenera | 2,5 min |
| 4 | Cámara de los canopes | Evento: romper 4 canopes (vasijas) con escudo que sueltan escarabajos y sellan la puerta | 1,5 min |
| 5 | Santuario del Ankh | **Jefe 2: Sacerdotisa Momia.** Curación que hay que cortar y momias con escudo | 2,5 min |
| 6 | Galería de los sarcófagos | 2 Guardias de Arena dormidos entre sarcófagos que se abren al pasar y suelo con rayos de sol; al fondo se abre el atajo | 1,5 min |
| 7 | Cámara del Sol Eterno | **Jefe final: Faraón Ankhamon**, 3 fases | 3,5 min |

## Grupos de mobs entre jefes
Mobs de nivel 18 en normal (20 en difícil), con la vida y la XP de su ficha; los ayudantes que llaman los jefes y los escarabajos de los canopes no dan XP.

| Lugar | Mobs | Cantidad |
|---|---|---|
| 1 Vestíbulo (2 grupos) | [Momia Vendada](../mobs/momia-vendada.md) + [Sacerdote Vendado](../mobs/sacerdote-vendado.md) | 3 + 1 por grupo (8) |
| 2 Pasillo | [Escarabajo Cavador](../mobs/escarabajo-cavador.md), que salen de la arena al pasar | 4 |
| 4 Cámara de los canopes | Escarabajo Cavador, de los canopes | Sin tope: 2 por canope cada 8 s hasta romperlo |
| 6 Galería | [Guardia de Arena](../mobs/guardia-de-arena.md) de nivel 19 y 3 Momias Vendadas que salen de los sarcófagos al cruzar la mitad de la sala | 2 + 3 |

**Trampa del pasillo (sala 2):** cada 3 s aparece un charco de arena de radio 4 bajo un jugador al azar (1 s de aviso) que dura 8 s y ralentiza 50%; no hace daño por sí solo, pero los escarabajos embisten a quien no puede moverse (el castigo es quedarse en la arena). En difícil, 2 charcos por tanda.

**Evento de los canopes (sala 4):** 4 canopes de 300 de vida para un jugador (con la misma escala del grupo que los jefes), cada uno con un Escudo de ankh que absorbe otros 300: hay que romper el escudo antes de dañar la vasija. Cada canope suelta 2 escarabajos cada 8 s mientras esté entero. No hay derrota: si se tarda, se juntan más escarabajos.

**Suelo de la galería (sala 6):** rayos de sol de radio 4 que bajan con 1 s de aviso, duran 3 s y hacen 8 de daño por segundo. Los guardias se pueden rodear (detectan a 14 studs), pero la puerta del trono se abre al matarlos.

## Escala por grupo (normal)
El daño no cambia; la vida de jefes, mobs, canopes y escudos sube con el grupo: **×1 con 1 jugador, ×1,8 con 2, ×2,5 con 3 y ×3,2 con 4**, igual que la Guarida de Raíz Negra (`Data/Dungeons`).

## Jefes
| Jefe | Nivel | Vida (1 jugador) | Ficha |
|---|---|---|---|
| Guardián de Arena | 19 | 4.000 | [guardian-de-arena.md](../jefes/guardian-de-arena.md) |
| Sacerdotisa Momia | 19 | 2.500 | [sacerdotisa-momia.md](../jefes/sacerdotisa-momia.md) |
| Faraón Ankhamon | 20 | 4.500 | [faraon-ankhamon.md](../jefes/faraon-ankhamon.md) |

La vida de la tabla es la de nivel 1: crece con la curva de poder (×1,08 por nivel), igual que el daño de los jugadores, así que es del orden de la de la Guarida (4.000 a 7.500). Al principio se había multiplicado por 2,5 para cubrir la subida de nivel y equipo, que la curva ya cuenta: en difícil, 3 jugadores de nivel 22 tardaban de 4 a más de 8 minutos por jefe. Con estos números, esquivando, tardan 115 s el Guardián, 111 s la Sacerdotisa y 186 s el Faraón, sin bajas (medido el 6 dic 2026 en la tumba nueva; antes, en la fila, 118, 98 y 189 s; [duración objetivo](../../PLAN.md#daño-de-los-jefes)); la Sacerdotisa tiene menos vida porque su vínculo le quita la mitad del daño y se cura. Los números de daño de los ataques también suben unas 2,5 veces respecto de la Guarida.

## Atajos y puntos de control
- **Puntos de control** (cuenco de brasas donde se reaparece): en el Salón de los Chacales (se prende al limpiar el vestíbulo) y antes de la Cámara del Sol Eterno (al limpiar la galería).
- **Atajos:** al morir el Guardián o la Sacerdotisa se abre el pasillo de su recámara al salón (ver [Mapa](#mapa)); reemplazan al atajo de la galería a la entrada de la caja gris.
- **Salida:** al morir Ankhamon, el Sol eterno se apaga y se abre una escalera de luz a la Ciudad Enterrada, junto a la fogata 3. También vale volver a la ciudad.
- Si muere todo el grupo, el jefe de la sala vuelve a tener toda su vida; los jefes ya derrotados siguen muertos ([PLAN.md](../../PLAN.md#reglas)).
- **Cámara del escriba:** su cofre da a cada jugador 100 de oro (×2 en difícil) y una pieza de la tabla de los jefes.

## Recompensas
XP (6 dic 2026): el cofre final da **el 7% de la banda del 10 al 20 (3.945)** en normal (`Chest.XpShare` en `Data/Dungeons`; [reparto de la zona](../zonas/arenas-rojas.md#xp-del-10-al-20)), más la de los mobs y jefes (15 + 4 × nivel por mob común; los jefes, la suya). La primera victoria del día duplica toda la XP de la partida, la del cofre incluida. La primera victoria del día da XP y oro dobles. Loot personal: cada jugador recibe lo suyo.

- **Normal:** cada jefe deja 1 pieza (Común o Rara, a veces Épica); el cofre final de Ankhamon, 1 o 2 piezas más, oro (300 provisorio hasta la Fase 4), 10 insignias y a veces una pieza de la apariencia **Custodio de Ankhamon** en su color base ([sets.md](../apariencias/sets.md)).
- **Difícil:** XP ×1,5 (el cofre, 5.920), oro ×2, piezas Raras y Épicas, a veces Legendaria; 20 insignias; la apariencia en otro color; 1,5% de la montura **Escarabajo Dorado** en Ankhamon; título "Vencedor de la Tumba del Faraón Olvidado".

## Qué cambia en difícil
- Nivel 20 y grupo de 4 (se recomiendan un tank y un sanador; el Poder de equipo mínimo lo fija la Fase 4). Vida de jefes y mobs ×1,5 sobre la normal de 4 jugadores y daño ×1,3 (los jefes pegan con el suyo y suman un golpe básico: ver su ficha).
- Un mob más por grupo y 2 charcos por tanda en el pasillo.
- Cada jefe suma una mecánica extra (en su ficha).

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** cueva de piedra con eco, arena que cae, viento lejano; en el santuario, cánticos graves.
- **Detalles propios (ElevenLabs):** latido seco del Sol eterno (más fuerte cada sala), escudo de arena que se forma y se rompe, canope que se quiebra, rayo de sol de la galería.
- **Música:** tema de mazmorra con percusión y cuerdas graves de escala árabe (APM Music en la beta; el final con ElevenLabs Music, elegido por Claude) y un tema propio para Ankhamon.
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `ForgottenTomb`), en lugar de las fuentes de Roblox y APM de arriba. El canope que se quiebra ya suena (`SandPour`) y el escudo de arena al formarse (`SunShield`). El resto de los detalles, la capa de combate y los temas propios, por generar.
- **Detalles en juego (6 dic 2026):** latido cada 20 a 35 s con el de la Ciudad Enterrada más agudo (`BuriedHeartbeat` a tono 1,2; el latido propio del Sol eterno salió casi mudo y se descartó) y escudo de arena que se rompe (`SandShieldBreak`, 107005600045251) en el Guardián. Visto en una pelea con el Faraón en difícil (6 dic 2026): sus 3 fases con avisos, golpes y sonidos, y los sacerdotes con sus curas y escudos.

## Notas de prueba
- Ficha escrita el 2 dic 2026 (tarea 13), sin caja gris. Para construirla (tarea 14) el motor necesita cosas que hoy no existen: **escudo que absorbe daño** en jefes y mobs (hoy solo hay inmunidad total, como el escudo de raíces de Krag), **curación canalizada que se corta** por aturdimiento, empuje o daño, ataque con **hueco** (el muro de arena) y marcas sobre jugadores. Las zonas en el suelo (`Data/Hazards`) y el escudo por raíces de Krag ya están y se reusan.
- Tumba nueva (6 dic 2026): construida con el plano; las pruebas recorren el Terrain desde la entrada y llegan a todas las salas subiendo escalones de 1 stud (rampas de 30° o menos), y `PathfindingService` encuentra camino sin saltar a las 8 salas. Medición una vez por jefe en difícil, nivel 22, Guerrero Guardián, Sacerdote de Luz y Mage de Fuego con equipo Raro, esquivando: Guardián 115 s, Sacerdotisa 111 s y Faraón 186 s, sin bajas. Sin esquivar no se volvió a medir.
