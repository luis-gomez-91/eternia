# Zona: Arenas Rojas

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Niveles:** 10–20
**Concepto visual:** pendiente (rincón del Oasis de Sal, antes del arte final: tarea 15 y 16 de [ESTADO.md](../../ESTADO.md)) · **Caja gris:** mapa abierto (2 dic 2026): las 3 subáreas como regiones en `Data/World` (`SaltOasis`, `DuneSea`, `BuriedCity`, plano en `World.RedSands`) y su geometría en `ArenaService` (`buildRedSands`); evento en `Data/ZoneEvents`

**XP (6 dic 2026):** cada recompensa es una parte de la XP de la banda del 10 al 20 (56.359, [tabla de niveles](../niveles.md#por-nivel)); en el código, `XpShare` en `Data/Quests`, `Data/ZoneEvents` y el cofre de `Data/Dungeons`, así que siguen solas a la tabla. Reparto en [XP del 10 al 20](#xp-del-10-al-20).

## Idea
La segunda zona: un desierto de dunas rojas donde las tormentas desentierran de a poco una ciudad antigua, la capital del Faraón Ankhamon, y con ella a sus guardias vendados. Mientras tanto, los bandidos asaltan las caravanas que cruzan entre oasis. Enseña lo siguiente en orden: pelear contra grupos que mezclan cuerpo a cuerpo y distancia (bandidos y ballesteros), cuidarse de lo que sale de la arena (escarabajos, escorpiones), romper los **escudos** que se ponen los enemigos (sacerdotes vendados) y cortar las **curaciones** del que está detrás. Es la preparación de la mecánica de la Tumba.

## Ambiente y paleta
- **Ambiente:** desierto de dunas rojas con cielo claro y sol fuerte; el Oasis de Sal es un charco turquesa con palmeras y costras de sal blanca; el Mar de Dunas, abierto y ondulado, con huesos de camello y mojones; la Ciudad Enterrada, calles y columnas medio hundidas, con el sol bajo y largas sombras.
- **Colores principales:** rojo óxido y ocre en el suelo; turquesa en el agua y los detalles de la ciudad (el color de la zona, como el morado en el Bosque); oro viejo y vendas color crema en lo antiguo. Los avisos de ataque siguen siendo rojos: la arena es rojiza, así que las zonas de peligro llevan borde más claro y brillante ([GUIA-VISUAL.md](../../GUIA-VISUAL.md#enemigos)).
- **Iluminación y clima:** sol alto y calima que espesa hacia la Ciudad Enterrada; tormentas de arena (la del evento cubre el Oasis con niebla naranja y ráfagas); de noche el desierto se enfría a azul y las ruinas brillan en turquesa (ciclo de 20 min, provisorio).

## Mapa
Mapa abierto de 840 studs por lado ([PLAN.md](../../PLAN.md#mapas-abiertos)), al norte de la Ciudadela y lejos de ella y del Bosque (centro en x = 0, z = -2300; `World.RedSands`). Es cerrado: solo se sale por el portal o con H. Se camina hasta unos 370 studs del centro; el resto es el anillo de mesetas. El suelo es Terrain con forma (`World.RedSands.GroundAt`, escrito por `ArenaService`). El portal llega a la fogata del pueblo. Coordenadas del plano: `u` al este y `v` al sur desde el centro (`World.RedSands.At(u, v)`); norte arriba.

```
 v=-380 ▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄ mesetas rojas ▄▄▄▄▄▄▄▄▄▄▄▄▄ PUERTA DE LA TUMBA (230,-368) ▄▄▄▄▄
   ▄   ╱‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾╲  fuerte N (-160,-330)  cementerio     ╭── HONDONADA (-25) ──╮      ▄
   ▄  │  MESETA DEL ESCORPIÓN │   (rellano)       (-25,-295)     │ barrio NO   barrio NE│      ▄
   ▄  │  cima (70): NIDO DEL  │                  fogata 4         │  PLAZA: OBELISCO    │      ▄
   ▄  │  REY (-270,-270)      │                  (-60,-260)       │  GIGANTE (230,-260) │      ▄
   ▄  │  rellano (35): fuerte │  ← camino a la cima               │ barrio O    barrio E│      ▄
   ▄   ╲ O (-320,-140)       ╱   camp. al pie (-50,-195)          ╰──── avenida ↑ ────╯      ▄
   ▄  cortina (-362,-60)   ↖ camino al rellano (-95,-165)   CIUDAD ENTERRADA (18–20)          ▄
   ▄  camp. (-350,-5)  OASIS CHICO: fogata 2 + Safia (-205,-30)   fogata 3 + Neith (210,-80)  ▄
   ▄  MAR DE DUNAS (14–17)   campos de sal (-95,-25)  POZO (0,0), carretas   torre (262,-18) ▄
   ▄  esqueleto de camello (-330,50)       fogata 1 + Idris (0,48)   campamento bandido (170,50) ▄
   ▄           rocas con escorpiones (-110,150)    OASIS DE SAL (10–13)                         ▄
   ▄              escorpiones (-60,250)  (60,250)                  cañón de Rashid (305,305) ▄
 v=+380 ▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄ mesetas rojas al sur ▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄
      u=-380                               u=0                                   u=+380
```

- **Subáreas** (polígonos en `Region` de `Data/World`; `World.SubareaAt` dice en cuál cae un punto): el Oasis rodea el pueblo y ocupa todo el sur; el Mar de Dunas, el oeste y el noroeste con la meseta; la Ciudad Enterrada, el noreste con su hondonada. Dunas y Ciudad se tocan al norte, así se pasa de una a otra sin volver al pueblo. Cada una tiene su material de suelo: arena roja, arena ocre y losas de la ciudad; los caminos son tierra clara y las paredes, arenisca roja.
- **Meseta del Escorpión (la montaña):** un tercio del Mar de Dunas, con un rellano a 35 studs (los fuertes de bandidos y ballesteros del oeste y del norte, una baliza) y la cima a 70 (el nido del Escorpión Rey, escorpiones, el cofre de la cima, otra baliza y la vista de toda la zona). Se sube por un camino desde el pie (junto al campamento del este) hasta el rellano y otro del rellano a la cima.
- **Hondonada de la Ciudad Enterrada:** 25 studs abajo, con paredes de roca. Se baja por la avenida desde la fogata 3 o por la bajada del oeste, que viene del cementerio. En el fondo, la plaza del obelisco gigante, 4 barrios con dos casas cada uno, la columna del cofre, la sala sellada y la puerta de la Tumba contra la pared norte.
- **Caminos** (tierra clara, opcionales en lo llano): pueblo → oasis chico (ruta de caravanas del oeste) → pie de la meseta → rellano → cima; pie de la meseta → cementerio → bajada oeste → plaza; pueblo → fogata 3 → avenida → puerta de la Tumba; otros al campamento bandido y la torre, y al cañón de Rashid.
- **Hitos que se ven desde el pueblo:** el obelisco gigante (asoma de la hondonada), la meseta, las palmeras del pozo y la torre de vigía bandida (34 studs, bandera roja). **Lugar alto:** la cima de la meseta.
- **Bordes:** un anillo continuo de mesetas de Terrain de 70 a 100 studs, más empinadas de lo que se sube; el cañón de Rashid son dos crestas de 46 studs que bajan hacia la esquina sureste. Por fuera, una pared invisible de seguridad; quien cae por debajo de y = -50 vuelve a su fogata.
- **Agua:** el pozo del pueblo y el oasis chico son piletas de orilla irregular, hundidas 4 studs con agua de Terrain (se nada).
- **Fogatas (4):** junto al pozo (adonde llega el portal), en el oasis chico, en el borde de la hondonada y en el cementerio del borde (`ExtraCampfires` del Mar de Dunas, sin tablón).
- **Puntos de interés:** pueblo (pozo, 3 carpas de la caravana, 3 carretas, 2 puestos, 3 casas de adobe, poste), campos de sal, 3 grupos de rocas con escorpiones, campamento bandido, torre de vigía, cañón con el escondite, mojón de la ruta; oasis chico, campamento junto a él, campamento al pie de la meseta, los dos fuertes del rellano, la cima con el nido, mojones, esqueleto de camello, recoveco de la cortina de arena, arcos rotos y cementerio; la avenida que baja con su arco, plaza del obelisco, 4 obeliscos de la historia, 4 barrios, columna del cofre (se sube por otra caída), sala sellada y la puerta. Entre medio, rocas rojas y columnas caídas sueltas.

| Subárea | Niveles | Qué hay | Tiempo |
|---|---|---|---|
| Oasis de Sal | 10–13 | El pozo y las carpas de la caravana de Idris, campos de sal, un campamento de bandidos y escorpiones en las rocas. Lugar del evento de zona. En el borde con el Mar de Dunas, el escondite del Cabecilla Rashid (historia 2) | 55 min |
| Mar de Dunas | 14–17 | Dunas altas (cobertura contra los ballesteros), mojones de la ruta de caravanas, un oasis chico con la fogata y el nido del Escorpión Rey (una hondonada con huesos) | 90 min |
| Ciudad Enterrada | 18–20 | Avenida de columnas caídas, casas hundidas con sacerdotes vendados, 4 obeliscos, 4 sellos de arena y la puerta de la Tumba | 95 min con la mazmorra |

El total es de unas 4 horas con la mazmorra ([PLAN.md](../../PLAN.md#curva-de-xp)).

## Mobs
Vida y daño salen de la plantilla de cada mob en `Data/Mobs` y suben 8% por nivel, compuesto ([curva de poder](../../PLAN.md#curva-de-poder)). XP por mob: 15 + 4 × nivel (55 en el nivel 10, 95 en el 20; `Progression.MobXp`). Los sitios y sus niveles están en `Data/World`. Cada sitio mezcla 3 o 4 mobs.

| Mob | Subárea | Nivel | Ficha |
|---|---|---|---|
| Escorpión de Arena | Oasis de Sal | 10–12 | [escorpion-de-arena.md](../mobs/escorpion-de-arena.md) |
| Bandido del Desierto | Oasis de Sal | 10–13 | [bandido-del-desierto.md](../mobs/bandido-del-desierto.md) |
| Escarabajo Cavador | Oasis de Sal | 11–13 | [escarabajo-cavador.md](../mobs/escarabajo-cavador.md) |
| Cabecilla Rashid (jefe de la historia, solo para quien tiene la misión) | Escondite al borde del Oasis | 15 | Un Bandido del Desierto con nombre (ver abajo) |
| Bandido del Desierto | Mar de Dunas | 14–16 | [bandido-del-desierto.md](../mobs/bandido-del-desierto.md) |
| Ballestero Bandido | Mar de Dunas | 14–17 | [ballestero-bandido.md](../mobs/ballestero-bandido.md) |
| Escorpión de Arena | Mar de Dunas | 14–16 | [escorpion-de-arena.md](../mobs/escorpion-de-arena.md) |
| Momia Vendada | Mar de Dunas (algunas, en un cementerio al borde) | 16–17 | [momia-vendada.md](../mobs/momia-vendada.md) |
| Momia Vendada | Ciudad Enterrada | 18–19 | [momia-vendada.md](../mobs/momia-vendada.md) |
| Sacerdote Vendado | Ciudad Enterrada | 18–20 | [sacerdote-vendado.md](../mobs/sacerdote-vendado.md) |
| Guardia de Arena | Ciudad Enterrada | 19–20 | [guardia-de-arena.md](../mobs/guardia-de-arena.md) |

**Cabecilla Rashid:** el líder de los bandidos del Oasis; es el Bandido del Desierto con más vida (4 veces la de un Bandido de su nivel), con turbante rojo y un látigo, nivel 15. Hace el Latigazo del Bandido y silba para llamar a 2 Bandidos cada 25 s; no tiene ficha propia porque no se repite fuera de la historia 2, como el Ogro del Claro lo hizo con la ficha del Ogro.

## Élite raro
- **Nombre y punto donde aparece (cada 10 min):** Escorpión Rey, de nivel 16, en su nido del Mar de Dunas (una hondonada con huesos y un círculo de rocas). Ficha: [escorpion-rey.md](../mobs/escorpion-rey.md).
- **Mecánica:** Embestida de tenazas y cola con veneno que deja nubes; se entierra al 50% y sale del otro lado llamando 2 Escorpiones de Arena.
- **Loot asegurado:** la primera vez al día, una pieza Rara; siempre, su XP de élite (la de los mobs) y el aguijón que pide la historia 4. Derrotarlo una vez abre la mazmorra.

## Evento de zona
- **Qué pasa (cada 30 min, dura 5 min):** **Tormenta de arena con bandidos.** Aviso en toda la zona 30 s antes ("¡Una tormenta de arena cae sobre el oasis!"). La niebla naranja cubre el Oasis de Sal y cada 20 s una ráfaga cruza de lado a lado con aviso en el suelo (línea ancha de 8 studs que empuja y hace 42 de daño en nivel 10). Los bandidos asaltan la caravana en 3 oleadas (al nivel del mejor jugador en el Oasis, entre 10 y 13): Bandidos del Desierto y Ballesteros; con la tercera llega el **Cabecilla del Tambor** (un Bandido de élite con más vida que planta un tambor de guerra, +20% de daño a los bandidos cercanos, hasta que alguien lo rompe). Las 3 carretas de la caravana tienen 1.500 de vida cada una y pierden 5 por segundo por bandido a su lado; si caen las 3 o se acaba el tiempo, termina sin cofre de oro.
- **Cómo se mide la participación:** daño a los bandidos, curación a otros jugadores y golpes al tambor, sumados en puntos. Bronce desde 10% del puntaje del mejor, plata desde 40% y oro desde 70% si se salvó al menos una carreta. El cofre da oro, XP (1% / 2% / 3% de la banda: 565 / 1.125 / 1.690) y a veces una pieza.

## Encargos (12)
Tablón junto a cada fogata, 4 por subárea. Recolectar sale de lo que sueltan los mobs (botín personal, 60% por mob de la clase pedida). La XP es parte de la banda (tabla de abajo); el oro es provisorio hasta la Fase 4 (60 / 90 / 120 por encargo según la subárea).

| # | Tipo | Descripción | Recompensa |
|---|---|---|---|
| 1 | Matar | Escorpiones en el pozo: matar 8 Escorpiones de Arena | 1,6% (900 XP) |
| 2 | Recolectar | Agua robada: recuperar 6 odres de los Bandidos del Desierto | 1,6% (900 XP) |
| 3 | Escoltar | La caravana de sal: acompañar el camello de Idris hasta el mojón del Mar de Dunas; 2 emboscadas de bandidos | 1,6% (900 XP) |
| 4 | Altar | Humo para las caravanas: encender 3 braseros de señal en el Oasis (3 s de canalizar, se corta al recibir daño) | 1,6% (900 XP) |
| 5 | Recolectar | Antídoto para la tormenta: 6 aguijones de Escorpiones de Arena para Safia | 2,4% (1.355 XP) |
| 6 | Matar | Ballesteros en las dunas: matar 10 Ballesteros Bandidos | 2,4% (1.355 XP) |
| 7 | Altar | Balizas de la ruta: encender 4 balizas en las dunas (3 s de canalizar) | 2,4% (1.355 XP) |
| 8 | Escoltar | Camellero perdido: llevar a un camellero herido desde un mojón hasta la fogata del oasis chico | 2,4% (1.355 XP) |
| 9 | Matar | Vendas inquietas: matar 8 Momias Vendadas | 2% (1.125 XP) |
| 10 | Recolectar | Amuletos de ankh: 5 amuletos de los Sacerdotes Vendados | 2% (1.125 XP) |
| 11 | Altar | Sellos de arena: romper 4 sellos en los barrios hundidos (5 s de canalizar; cada uno despierta a 2 Guardias de Arena) | 2% (1.125 XP) |
| 12 | Matar | Centuriones: matar a los 3 Centuriones Vendados de la ciudad (Momias con nombre y más vida, uno por barrio) | 2% (1.125 XP) |

## Misión de historia (4)
1. **Sed en el oasis** (nivel 10, Mercader Idris): los bandidos controlan el pozo y cobran el agua. Echar a los bandidos del campamento y hallar el sello de su cabecilla. 2,5% (1.410 XP).
2. **El que cierra el camino** (nivel 14, Mercader Idris): el Cabecilla Rashid corta la ruta al Mar de Dunas. Derrotarlo (nivel 15) y llevar su sello a la guía Safia. 3,5% (1.975 XP).
3. **La ciudad bajo la arena** (nivel 16, Safia y Arqueóloga Neith): seguir los obeliscos hasta la Ciudad Enterrada; Neith cuenta quién fue Ankhamon y por qué lo sellaron. Encender los 4 obeliscos para ver el camino a la tumba. 4,5% (2.535 XP).
4. **La llave de Ankhamon** (nivel 17, Arqueóloga Neith): juntar el aguijón del Escorpión Rey y los sellos de los 3 Centuriones para forjar la llave; al abrir la puerta, una escena corta muestra al Faraón en su trono de oro. 5,5% (3.100 XP). Al terminar se abre la puerta de la Tumba (nivel 17, élite derrotado).

## XP del 10 al 20
Para pasar del 10 al 20 hacen falta 56.359 XP ([tabla de niveles](../niveles.md#por-nivel): 10.830 en el Oasis, 22.084 en el Mar de Dunas y 23.445 en la Ciudad Enterrada). Como parte de la banda:

| Fuente | Parte | XP |
|---|---|---|
| Encargos (12: 1,6% en el Oasis, 2,4% en el Mar de Dunas y 2% en la Ciudad Enterrada) | 24% | 13.520 |
| Historia (4) | 16% | 9.020 |
| Mazmorra normal (cofre del 7%, una pasada con la primera victoria del día doble) | 14% | 7.890 |
| 2 eventos en plata | 4% | 2.250 |
| Mobs (los de los encargos y el élite incluidos) | ~42% | ~23.700 |

Matando solo mobs la banda dura 3,8 horas (18 s por mob); jugando de todo, cerca de 3. La mazmorra queda al final (nivel 17), así que la Ciudad Enterrada es la subárea con más XP fuera de los mobs.

## Cofres escondidos (10) y fogatas
- **Cofres:** 3 en el Oasis (bajo una palmera caída, detrás de las carpas, en el campamento bandido), 4 en el Mar de Dunas (en la cima de la meseta, en un esqueleto de camello, en el nido del Escorpión Rey, tras una cortina de arena que se abre al encender las balizas) y 3 en la Ciudad Enterrada (en la cima de una columna, bajo una casa hundida, en una sala sellada que se abre al romper los sellos). Cada uno una vez por cuenta: 150 a 400 de oro y puntos de colección; 2 de ellos (la cortina de arena y la sala sellada) dan además un cosmético.
- **Fogatas (4):** junto al pozo del Oasis (donde se llega desde el portal), en el oasis chico del Mar de Dunas, al pie de la avenida de la Ciudad Enterrada y en el cementerio del borde, entre las dunas y la ciudad. Recuperan vida fuera de combate y son el punto de reaparición (10 s de espera); las 3 primeras tienen al lado el tablón de encargos.

## NPCs
| NPC | Dónde | Función | Ficha |
|---|---|---|---|
| Mercader Idris | Oasis de Sal, junto al pozo | Historia 1 y 2; presenta el evento | [mercader-idris.md](../npcs/mercader-idris.md) |
| Guía Safia | Mar de Dunas, en la fogata | Historia 2 (la recibe) y 3; escolta del camellero | [guia-safia.md](../npcs/guia-safia.md) |
| Arqueóloga Neith | Ciudad Enterrada, en la avenida | Historia 3 y 4; abre la puerta de la mazmorra | [arqueologa-neith.md](../npcs/arqueologa-neith.md) |

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** viento seco y arena que corre (Oasis, con agua y palmeras), viento fuerte y silencio (Mar de Dunas), eco y piedra con arena que cae (Ciudad Enterrada).
- **Detalles propios de la zona (ElevenLabs):** agua del pozo, ráfaga de la tormenta del evento, tambor de guerra bandido, latido grave y seco de la ciudad enterrada, cascabeles de escorpión.
- **Música:** percusión y escalas árabes (APM Music para la beta; la final con ElevenLabs Music, elegida por Claude); capa de combate al pelear y tema propio del evento.
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `RedSands`), en lugar de las fuentes de Roblox y APM de arriba. El resto de los detalles, la capa de combate y los temas propios, por generar.
- **Detalles en juego (6 dic 2026, `Details` de `Data/Music`):** agua del pozo en bucle a 50 studs (`WellWater`, 96234468937129), tambor bandido en el Oasis de Sal (`BanditDrum`), cascabeles de escorpión en el Mar de Dunas (`ScorpionRattle`, 115904405058664) y latido seco en la Ciudad Enterrada (`BuriedHeartbeat`, 116675404631460); la Tormenta de arena suena con `SandGust` (121331120691584) al empezar y en cada ráfaga. Oído en Play: el pozo, la música, el ambiente, los cascabeles solo en el Mar de Dunas y la ráfaga del evento.

## Notas de prueba
- Recorrido del 10 al 20 (8 dic 2026) con el piloto de `tools/travel`: cerca de 2 h hasta el nivel 20, sin la Tumba ni los encargos de la Ciudad Enterrada (tiempos por tramo en [niveles.md](../niveles.md#medido-en-el-juego-la-banda-1020-en-las-arenas-rojas-8-dic-2026)). Movidos: la baliza de la cima, al lado de donde llega el camino (antes, del otro lado del nido del Escorpión Rey), y el tercer y cuarto obelisco de la historia 3, más cerca de la avenida (el tercero quedaba dentro del barrio del noroeste). Mirado en el simulador de móvil.
- Relieve de Terrain (2 dic 2026), a pedido del dueño: las cajas de la primera prueba (avenida elevada 6 studs y barrios hundidos 10 con rampas) no se veían ni se sentían bien y se quitaron. El suelo, los bordes, el cañón y el agua pasan a Terrain con forma; la meseta y la hondonada son las piezas grandes del relieve. Se recolocaron el Mar de Dunas (dos fuertes en el rellano, escorpiones y nido en la cima, campamento al pie, camellero al oeste de la meseta, cortina más adentro) y la Ciudad Enterrada (todo en el fondo de la hondonada; la fogata 3 en el borde). Se quitaron la meseta de bloques del mirador del suroeste (la cima de la meseta es el lugar alto) y las dunas y losas de sal en bloques. Probado en Play: se llega caminando al fondo de la hondonada y por los dos caminos a la cima; las paredes reales del Terrain quedan entre 65° y 82°; los mobs aparecen en su piso
- Alturas en la Ciudad Enterrada (2 dic 2026, reemplazada el mismo día por el relieve de Terrain): primera prueba de pisos ([PLAN.md](../../PLAN.md#mapas-abiertos), "Alturas y rincones"). El barrio del noroeste bajó 10 studs al sur (centro en v = -350) para que su recuadro entre en la grilla. Probado en Play (PC y simulador del iPhone 17 Pro): se sube a la avenida y a la plaza caminando, se baja al barrio oeste y se sale por su rampa; las momias de abajo pelean ahí y no siguen al que sube; la cámara se ve bien dentro del barrio
- Mapa abierto (2 dic 2026): de 3 franjas en fila a 180 studs de la ciudad a un mapa abierto y cerrado de 840 × 840 al norte (centro en z = -2300). Los sitios, cofres, braseros, balizas, sellos, obeliscos, escoltas y el evento pasaron al plano nuevo con los mismos mobs y niveles. Cambios decididos al armarlo: 9 escorpiones en el Oasis (3 rocas, para el encargo de 8), un campamento más en las Dunas junto al oasis chico (8 ballesteros en total, para el encargo de 10), un cuarto barrio hundido al noroeste de la ciudad, la torre de vigía como hito, la fogata 4 en el cementerio y el pozo y el oasis chico como piletas cuadradas de agua de verdad. La caravana de sal va del pozo al mojón del borde oeste; el camellero, de un mojón del norte a la fogata del oasis chico. Las ráfagas de la tormenta cruzan 240 studs (antes 190) por el pueblo más ancho; los bandidos salen al oeste, este y sur del pueblo. Probado en Play (PC, 1 jugador): las 4 fogatas, la puerta en su grieta, el cañón con Rashid y la tormenta (los bandidos llegan a las carretas). Falta recorrerla del 10 al 20 y en el simulador de móvil
- Ficha escrita el 2 dic 2026 (tarea 13) sin caja gris. Pendiente en la tarea 14 (hecho): los sitios y niveles en `Data/World`, `World.RedSands` con el plano, los encargos, las historias y los NPCs en `Data/Quests` y `Data/Npcs`, las claves de texto, y el evento en `Data/ZoneEvents` (ráfagas y tambor son mecánicas nuevas para el motor).
