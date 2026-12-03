# Zona: Arenas Rojas

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Niveles:** 10–20
**Concepto visual:** pendiente (rincón del Oasis de Sal, antes del arte final: tarea 15 y 16 de [ESTADO.md](../../ESTADO.md)) · **Caja gris:** pendiente (tarea 14)

## Idea
La segunda zona: un desierto de dunas rojas donde las tormentas desentierran de a poco una ciudad antigua, la capital del Faraón Ankhamon, y con ella a sus guardias vendados. Mientras tanto, los bandidos asaltan las caravanas que cruzan entre oasis. Enseña lo siguiente en orden: pelear contra grupos que mezclan cuerpo a cuerpo y distancia (bandidos y ballesteros), cuidarse de lo que sale de la arena (escarabajos, escorpiones), romper los **escudos** que se ponen los enemigos (sacerdotes vendados) y cortar las **curaciones** del que está detrás. Es la preparación de la mecánica de la Tumba.

## Ambiente y paleta
- **Ambiente:** desierto de dunas rojas con cielo claro y sol fuerte; el Oasis de Sal es un charco turquesa con palmeras y costras de sal blanca; el Mar de Dunas, abierto y ondulado, con huesos de camello y mojones; la Ciudad Enterrada, calles y columnas medio hundidas, con el sol bajo y largas sombras.
- **Colores principales:** rojo óxido y ocre en el suelo; turquesa en el agua y los detalles de la ciudad (el color de la zona, como el morado en el Bosque); oro viejo y vendas color crema en lo antiguo. Los avisos de ataque siguen siendo rojos: la arena es rojiza, así que las zonas de peligro llevan borde más claro y brillante ([GUIA-VISUAL.md](../../GUIA-VISUAL.md#enemigos)).
- **Iluminación y clima:** sol alto y calima que espesa hacia la Ciudad Enterrada; tormentas de arena (la del evento cubre el Oasis con niebla naranja y ráfagas); de noche el desierto se enfría a azul y las ruinas brillan en turquesa (ciclo de 20 min, provisorio).

## Mapa
> **Cambia:** la zona pasa a ser un mapa abierto con el Oasis de Sal como pueblo en el centro ([PLAN.md](../../PLAN.md#arenas-rojas-1020)). Lo que sigue es el recorrido de hoy, hasta que se rehaga.

Recorrido en línea con ancho para explorar. Se llega por el portal de nivel 10 de la Ciudadela a la fogata del Oasis de Sal; la puerta de la Tumba está al fondo de la Ciudad Enterrada. Cada subárea tiene su fogata y su tablón.

```
[Portal a la Ciudadela]
        |
  Oasis de Sal (10–13) ── pozo turquesa, carpas de la caravana, fogata 1, campamento bandido
        |
  Mar de Dunas (14–17) ── dunas, mojones, oasis medio (fogata 2), nido del Escorpión Rey
        |
  Ciudad Enterrada (18–20) ── avenida de columnas, barrios hundidos, obeliscos (fogata 3)
        |
  [Puerta de la Tumba del Faraón Olvidado]
```

| Subárea | Niveles | Qué hay | Tiempo |
|---|---|---|---|
| Oasis de Sal | 10–13 | El pozo y las carpas de la caravana de Idris, campos de sal, un campamento de bandidos y escorpiones en las rocas. Lugar del evento de zona. En el borde con el Mar de Dunas, el escondite del Cabecilla Rashid (historia 2) | 55 min |
| Mar de Dunas | 14–17 | Dunas altas (cobertura contra los ballesteros), mojones de la ruta de caravanas, un oasis chico con la fogata y el nido del Escorpión Rey (una hondonada con huesos) | 90 min |
| Ciudad Enterrada | 18–20 | Avenida de columnas caídas, casas hundidas con sacerdotes vendados, 4 obeliscos, 4 sellos de arena y la puerta de la Tumba | 95 min con la mazmorra |

El total es de unas 4 horas con la mazmorra ([PLAN.md](../../PLAN.md#curva-de-xp)).

## Mobs
Vida y daño suben 12% por nivel, compuesto, desde el nivel base de cada mob en `Data/Mobs`. XP por mob: 15 + 4 × nivel (55 en el nivel 10, 95 en el 20; `Progression.MobXp`). Los sitios y sus niveles irán en `Data/World` (tarea 14). Cada sitio mezcla 3 o 4 mobs.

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
- **Loot asegurado:** la primera vez al día, una pieza Rara; siempre, 1.500 XP y el aguijón que pide la historia 4. Derrotarlo una vez abre la mazmorra.

## Evento de zona
- **Qué pasa (cada 30 min, dura 5 min):** **Tormenta de arena con bandidos.** Aviso en toda la zona 30 s antes ("¡Una tormenta de arena cae sobre el oasis!"). La niebla naranja cubre el Oasis de Sal y cada 20 s una ráfaga cruza de lado a lado con aviso en el suelo (línea ancha de 8 studs que empuja y hace 30 de daño en nivel 10). Los bandidos asaltan la caravana en 3 oleadas (al nivel del mejor jugador en el Oasis, entre 10 y 13): Bandidos del Desierto y Ballesteros; con la tercera llega el **Cabecilla del Tambor** (un Bandido de élite con más vida que planta un tambor de guerra, +20% de daño a los bandidos cercanos, hasta que alguien lo rompe). Las 3 carretas de la caravana tienen 800 de vida cada una y pierden 5 por segundo por bandido a su lado; si caen las 3 o se acaba el tiempo, termina sin cofre de oro.
- **Cómo se mide la participación:** daño a los bandidos, curación a otros jugadores y golpes al tambor, sumados en puntos. Bronce desde 10% del puntaje del mejor, plata desde 40% y oro desde 70% si se salvó al menos una carreta. El cofre da oro, XP (1.000 / 2.000 / 3.500) y a veces una pieza.

## Encargos (12)
Tablón junto a cada fogata, 4 por subárea. Recolectar sale de lo que sueltan los mobs (botín personal, 60% por mob de la clase pedida). La XP sale de la tabla de abajo; el oro es provisorio hasta la Fase 4 (60 / 90 / 120 por encargo según la subárea).

| # | Tipo | Descripción | Recompensa |
|---|---|---|---|
| 1 | Matar | Escorpiones en el pozo: matar 8 Escorpiones de Arena | 3.000 XP |
| 2 | Recolectar | Agua robada: recuperar 6 odres de los Bandidos del Desierto | 3.000 XP |
| 3 | Escoltar | La caravana de sal: acompañar el camello de Idris hasta el mojón del Mar de Dunas; 2 emboscadas de bandidos | 3.000 XP |
| 4 | Altar | Humo para las caravanas: encender 3 braseros de señal en el Oasis (3 s de canalizar, se corta al recibir daño) | 3.000 XP |
| 5 | Recolectar | Antídoto para la tormenta: 6 aguijones de Escorpiones de Arena para Safia | 4.500 XP |
| 6 | Matar | Ballesteros en las dunas: matar 10 Ballesteros Bandidos | 4.500 XP |
| 7 | Altar | Balizas de la ruta: encender 4 balizas en las dunas (3 s de canalizar) | 4.500 XP |
| 8 | Escoltar | Camellero perdido: llevar a un camellero herido desde un mojón hasta la fogata del oasis chico | 4.500 XP |
| 9 | Matar | Vendas inquietas: matar 8 Momias Vendadas | 4.500 XP |
| 10 | Recolectar | Amuletos de ankh: 5 amuletos de los Sacerdotes Vendados | 4.500 XP |
| 11 | Altar | Sellos de arena: romper 4 sellos en los barrios hundidos (5 s de canalizar; cada uno despierta a 2 Guardias de Arena) | 4.500 XP |
| 12 | Matar | Centuriones: matar a los 3 Centuriones Vendados de la ciudad (Momias con nombre y más vida, uno por barrio) | 4.500 XP |

## Misión de historia (4)
1. **Sed en el oasis** (nivel 10, Mercader Idris): los bandidos controlan el pozo y cobran el agua. Echar a los bandidos del campamento y hallar el sello de su cabecilla. 3.500 XP.
2. **El que cierra el camino** (nivel 14, Mercader Idris): el Cabecilla Rashid corta la ruta al Mar de Dunas. Derrotarlo (nivel 15) y llevar su sello a la guía Safia. 5.500 XP.
3. **La ciudad bajo la arena** (nivel 16, Safia y Arqueóloga Neith): seguir los obeliscos hasta la Ciudad Enterrada; Neith cuenta quién fue Ankhamon y por qué lo sellaron. Encender los 4 obeliscos para ver el camino a la tumba. 7.500 XP.
4. **La llave de Ankhamon** (nivel 17, Arqueóloga Neith): juntar el aguijón del Escorpión Rey y los sellos de los 3 Centuriones para forjar la llave; al abrir la puerta, una escena corta muestra al Faraón en su trono de oro. 9.000 XP. Al terminar se abre la puerta de la Tumba (nivel 17, élite derrotado).

## XP del 10 al 20
Para pasar del 10 al 20 hacen falta 126.642 XP (curva del plan: 32.678 en el Oasis, 55.755 en el Mar de Dunas y 38.209 en la Ciudad Enterrada). Reparto propuesto para unas 4 horas:

| Fuente | XP | Parte |
|---|---|---|
| Encargos (12) | 48.000 | 38% |
| Historia (4) y Rashid | 25.500 | 20% |
| Mazmorra normal (una pasada con la primera victoria del día doble, 9.500 de base) | 19.000 | 15% |
| Mobs (unos 350 en todo el recorrido) | 25.300 | 20% |
| Élite (1.500) y 2 eventos en oro | 8.500 | 7% |
| **Total** | **126.300** | |

Llega al nivel 14 al salir del Oasis, al 18 en el Mar de Dunas y al 20 con la Ciudad Enterrada y la mazmorra. Un jugador que no hace la mazmorra llega al 20 con 3 o 4 eventos más y los mobs.

## Cofres escondidos (10) y fogatas
- **Cofres:** 3 en el Oasis (bajo una palmera caída, detrás de las carpas, en el campamento bandido), 4 en el Mar de Dunas (en lo alto de una duna, en un esqueleto de camello, en el nido del Escorpión Rey, tras una cortina de arena que se abre al encender las balizas) y 3 en la Ciudad Enterrada (en la cima de una columna, bajo una casa hundida, en una sala sellada que se abre al romper los sellos). Cada uno una vez por cuenta: 150 a 400 de oro y puntos de colección; 2 de ellos (la cortina de arena y la sala sellada) dan además un cosmético.
- **Fogatas (una por subárea):** junto al pozo del Oasis (donde se llega desde el portal), en el oasis chico del Mar de Dunas y al pie de la avenida de la Ciudad Enterrada. Recuperan vida fuera de combate, son el punto de reaparición (10 s de espera) y tienen al lado el tablón de encargos.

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

## Notas de prueba
- Ficha escrita el 2 dic 2026 (tarea 13) sin caja gris. Pendiente en la tarea 14: los sitios y niveles en `Data/World`, `World.Redsands` con el plano, los encargos, las historias y los NPCs en `Data/Quests` y `Data/Npcs`, las claves de texto, y el evento en `Data/ZoneEvents` (ráfagas y tambor son mecánicas nuevas para el motor).
- La XP de los mobs sigue la regla de la zona 1: unos 70 en promedio; los 350 mobs son más que los 110 del Bosque porque la banda dura el doble de horas. Revisarlo con el recorrido del 10 al 20.
