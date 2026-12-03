# Zona: Bosque Sombrío

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Niveles:** 1–10
**Concepto visual:** rincón del Claro del Molino aprobado (`Workspace.ClaroConcepto`, [assets/concepts/](../../../assets/concepts/)); falta el del Bosque Profundo y las Ruinas · **Caja gris:** hecha (1 dic 2026): las 3 subáreas en `Data/World` (`MillClearing`, `DeepForest`, `TempleRuins`, plano en `World.Shadowwood`) y su geometría en `ArenaService`; evento en `Data/ZoneEvents`

## Idea
La primera zona: un bosque viejo donde unas raíces negras salen del templo en ruinas y los goblins del Rey Krag las usan para crecer. El jugador entra por un claro tranquilo con un molino y baja hacia la niebla y las ruinas. Enseña lo básico en orden: leer avisos (lobos), cubrirse de lo que dispara (arañas), matar primero al que cura (chamanes) y pegarle a un enemigo duro en sus ventanas (guardianes de musgo).

## Ambiente y paleta
- **Ambiente:** bosque verde oscuro, niebla baja, luciérnagas, ruinas cubiertas de musgo. Se oscurece al avanzar: el Claro es de día y abierto; el Bosque Profundo, cerrado y con rayos de luz; las Ruinas, en penumbra con brillos morados de las raíces.
- **Colores principales:** verde oscuro y musgo; morado saturado como acento (raíces negras, cristales, puntos de interés). Caminos de tierra clara.
- **Iluminación y clima:** niebla baja que espesa hacia las Ruinas, rayos de luz entre los árboles; luciérnagas que se encienden de noche (ciclo de día y noche de 20 min, provisorio).

## Mapa
> **Cambia:** la zona pasa a ser un mapa abierto con el Molino de Hilda como pueblo en el centro ([PLAN.md](../../PLAN.md#bosque-sombrío-110)). Lo que sigue es el recorrido de hoy, hasta que se rehaga.

Recorrido en línea con algo de ancho para explorar: la entrada desde el portal de la Ciudadela está en el Claro y la puerta de la mazmorra al fondo de las Ruinas. Cada subárea tiene su fogata y su tablón de encargos.

```
[Portal a la Ciudadela]
        |
  Claro del Molino (1–3) ── molino, campos, fogata 1, Ogro del Claro al borde
        |
  Bosque Profundo (4–7) ── telarañas, claro de las luciérnagas (fogata 2), guarida de Colmillo Gris
        |
  Ruinas del Templo Verde (8–10) ── escalinata (fogata 3), altares, raíces negras
        |
  [Puerta de la Guarida de Raíz Negra]
```

| Subárea | Niveles | Qué hay | Tiempo |
|---|---|---|---|
| Claro del Molino | 1–3 | Molino, campos y cerca rota; lobos en los campos y un campamento goblin que saquea el grano. Al borde del bosque, el Ogro del Claro (misión de historia 2). Lugar del evento de zona | 20 min |
| Bosque Profundo | 4–7 | Árboles altos, telarañas entre troncos (cobertura contra las arañas), claro de las luciérnagas y la guarida del élite | 40 min |
| Ruinas del Templo Verde | 8–10 | Columnas caídas, escalinata, 4 altares y raíces negras que brillan en morado; campamento de los chamanes y la puerta de la mazmorra | 60 min con la mazmorra |

## Mobs
Vida y daño suben 12% por nivel, compuesto, desde el nivel base de cada mob en `Data/Mobs` (`Progression.MobScale`; hecho en la tarea 3 del plan). XP por mob: 15 + 4 × nivel, redondeado (23 en nivel 2, 51 en nivel 9; `Progression.MobXp`). Los sitios y sus niveles están en `Data/World`.

| Mob | Subárea | Nivel | Ficha |
|---|---|---|---|
| Lobo Gris | Claro del Molino | 1–2 | [mob-de-carga.md](../mobs/mob-de-carga.md) |
| Goblin Saqueador | Claro del Molino | 2–3 | [mob-cuerpo-a-cuerpo.md](../mobs/mob-cuerpo-a-cuerpo.md) |
| Ogro del Claro (jefe de la historia, solo para quien tiene la misión) | Borde del Claro | 5 | [jefe-de-prueba.md](../jefes/jefe-de-prueba.md) |
| Araña Escupidora | Bosque Profundo | 4–6 | [mob-a-distancia.md](../mobs/mob-a-distancia.md) |
| Lobo Gris | Bosque Profundo | 5–6 | [mob-de-carga.md](../mobs/mob-de-carga.md) |
| Goblin Saqueador | Ruinas del Templo Verde | 8–9 | [mob-cuerpo-a-cuerpo.md](../mobs/mob-cuerpo-a-cuerpo.md) |
| Chamán Goblin | Ruinas del Templo Verde | 8–10 | [chaman-goblin.md](../mobs/chaman-goblin.md) |
| Guardián de Musgo | Ruinas del Templo Verde | 9–10 | [guardian-de-musgo.md](../mobs/guardian-de-musgo.md) |

## Élite raro
- **Nombre y punto donde aparece (cada 10 min):** Colmillo Gris, lobo alfa de nivel 7, en su guarida del Bosque Profundo (una hondonada con huesos de animales y raíces). Ficha: [colmillo-gris.md](../mobs/colmillo-gris.md).
- **Mecánica:** embestida triple encadenada y aullido que llama a 2 Lobos Grises; con poca vida se esconde en la niebla y vuelve a embestir desde otro lado.
- **Loot asegurado:** la primera vez al día, una pieza Rara; siempre, 300 XP y el colmillo que pide la misión de historia 4. Derrotarlo una vez abre la mazmorra.

## Evento de zona
- **Qué pasa (cada 30 min, dura 5 min):** **Invasión goblin.** Aviso en toda la zona 30 s antes ("¡Los goblins atacan el molino!"). Llegan 3 oleadas de Goblins Saqueadores y Chamanes (al nivel de quien está en el Claro, mínimo 3) desde el bosque hacia el molino; con la tercera, un Goblin Portaestandarte (un Saqueador de élite con más vida que planta un estandarte que cura a los goblins cercanos hasta que alguien lo rompe). Si el molino llega a 0 de vida o se acaba el tiempo, termina sin cofre de oro.
- **Cómo se mide la participación:** daño a los goblins, curación a otros jugadores y golpes al estandarte, sumados en puntos. Bronce desde 10% del puntaje del mejor, plata desde 40% y oro desde 70% si se salvó el molino. El cofre da oro, XP (150 / 300 / 500) y a veces una pieza.

## Encargos (12)
Tablón junto a cada fogata, 4 por subárea. Recolectar sale de lo que sueltan los mobs (botín personal, 60% por mob de la clase pedida). La XP es la de la tabla de abajo; el oro, provisorio hasta la Fase 4.

| # | Tipo (matar, recolectar, escoltar, altar) | Descripción | Recompensa |
|---|---|---|---|
| 1 | Matar | Lobos en los campos: matar 6 Lobos Grises | 150 XP |
| 2 | Recolectar | Grano robado: recuperar 5 sacos de grano de los Goblins Saqueadores | 150 XP |
| 3 | Escoltar | La carreta de harina: acompañar la carreta del molino hasta el portal; 2 emboscadas goblin en el camino | 150 XP |
| 4 | Altar | Espantapájaros: encender 3 faroles en los campos (3 s de canalizar, se corta al recibir daño) | 150 XP |
| 5 | Recolectar | Antídoto: 6 glándulas de veneno de Arañas Escupidoras para la exploradora | 650 XP |
| 6 | Matar | Telarañas en el camino: matar 10 Arañas Escupidoras | 650 XP |
| 7 | Altar | Camino de luz: encender 4 faroles de luciérnagas por el Bosque Profundo | 650 XP |
| 8 | Escoltar | Explorador perdido: llevar a un explorador herido desde las telarañas hasta la fogata | 650 XP |
| 9 | Matar | Piedra que camina: matar 6 Guardianes de Musgo | 1.000 XP |
| 10 | Recolectar | Tótems goblin: quitar 5 tótems a los Chamanes Goblin | 1.000 XP |
| 11 | Altar | Raíces negras: purificar 4 raíces (5 s de canalizar; cada una despierta a 2 Guardianes de Musgo) | 1.000 XP |
| 12 | Matar | Capataces: matar a los 3 Goblins Capataces de las Ruinas (Saqueadores con nombre y más vida, uno por campamento) | 1.000 XP |

## Misión de historia (4)
1. **Humo en el molino** (nivel 2, Molinera Hilda): los goblins saquean el Claro. Echar a los goblins del campamento y encontrar en su jefe un mapa con el templo marcado. 200 XP.
2. **El que guarda el camino** (nivel 4, Molinera Hilda): el Ogro del Claro, al servicio de Krag, cierra el paso al bosque. Derrotarlo (el jefe de prueba de la Fase 0, nivel 5) y llevar su collar a la exploradora. 800 XP.
3. **Raíces negras** (nivel 7, Exploradora Nara y Ermitaño Tobías): seguir el rastro de las raíces hasta las Ruinas; el ermitaño cuenta que las raíces salen de la guarida bajo el templo y que el Rey Krag las alimenta. Activar los 4 altares para ver la raíz madre. 1.500 XP.
4. **La puerta de Raíz Negra** (nivel 8, Ermitaño Tobías): juntar el colmillo de Colmillo Gris y los tótems de los 3 capataces para hacer la llave; al abrir la puerta, una escena corta muestra al Rey Goblin Krag en su trono de raíces. 2.000 XP. Al terminar se abre la puerta de la Guarida de Raíz Negra (nivel 7, élite derrotado).

## XP del 1 al 10
Para pasar del 1 al 10 hacen falta 19.473 XP (curva del plan). Reparto propuesto para unas 2 horas, con la mayor parte en encargos, historia y mazmorra:

| Fuente | XP | Parte |
|---|---|---|
| Tutorial | 300 | 2% |
| Encargos (12) | 7.200 | 37% |
| Historia (4) y Ogro | 4.650 | 24% |
| Mazmorra normal (una pasada con la primera victoria del día doble, 1.500 de base) | 3.000 | 15% |
| Mobs (unos 110 en todo el recorrido) | 4.000 | 20% |
| Élite y un evento | 600 | 3% |
| **Total** | **19.750** | |

Llega al nivel 4 al salir del Claro, al 7 en el Bosque Profundo y al 10 con la mazmorra. Un jugador que no hace la mazmorra llega al 10 con 2 o 3 eventos más y los mobs.

## Cofres escondidos (10) y fogatas
- **Cofres:** 3 en el Claro (detrás del molino, bajo el puente, en el campamento goblin), 4 en el Bosque Profundo (en lo alto de un tronco caído, tras una cortina de telarañas, en la guarida de Colmillo Gris, junto a un arroyo escondido) y 3 en las Ruinas (en la cima de la escalinata, bajo una columna caída, en una sala tapada por raíces que se abre al purificarlas). Cada uno una vez por cuenta: 50 a 150 de oro y puntos de colección; 2 de ellos (telarañas y sala de raíces) dan además un cosmético.
- **Fogatas (una por subárea):** junto al molino (también donde se llega desde el portal), en el claro de las luciérnagas y al pie de la escalinata. Recuperan vida fuera de combate, son el punto de reaparición (10 s de espera) y tienen al lado el tablón de encargos.

## NPCs
| NPC | Dónde | Función | Ficha |
|---|---|---|---|
| Molinera Hilda | Claro del Molino, en la puerta del molino | Historia 1 y 2; presenta el evento | [molinera-hilda.md](../npcs/molinera-hilda.md) |
| Exploradora Nara | Bosque Profundo, en la fogata | Historia 3; escolta del explorador perdido | [exploradora-nara.md](../npcs/exploradora-nara.md) |
| Ermitaño Tobías | Ruinas, en la escalinata | Historia 3 y 4; abre la puerta de la mazmorra | [ermitano-tobias.md](../npcs/ermitano-tobias.md) |

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** bosque de día con pájaros (Claro), bosque cerrado con viento entre ramas (Bosque Profundo), eco y gotas en piedra (Ruinas).
- **Detalles propios de la zona (ElevenLabs):** aspas del molino, zumbido de luciérnagas, latido grave de las raíces negras, cuerno goblin del evento.
- **Música:** flautas y cuerdas misteriosas (APM Music para la beta; la final con ElevenLabs Music, elegida por Claude); capa de combate al pelear y tema propio del evento.
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `Shadowwood`), en lugar de las fuentes de Roblox y APM de arriba. El resto de los detalles, la capa de combate y los temas propios, por generar.

## Notas de prueba
- Caja gris (tarea 8, 1 dic 2026). Diferencias y números decididos al armarla:
  - Fogatas: la del Bosque Profundo está junto a la entrada desde el Claro (es el claro de las luciérnagas) y la de las Ruinas junto a la entrada, al pie de una escalinata rota; la plataforma del templo (4 studs de alto) queda al fondo con los 4 altares y la puerta de la mazmorra, cerrada con su cartel hasta las mazmorras.
  - El Claro ya no tiene arañas (eran de la Fase 0): 5 goblins (campamento y un puesto entre pilares) y 4 lobos. El molino está junto a la fogata, con Hilda en su puerta; el puente del cofre cruza un arroyo en los campos.
  - Oro: encargos 15 (Claro), 25 (Bosque Profundo) y 40 (Ruinas); historias 25, 60, 100 y 150; cofres de 50 a 150 (Claro 50, 60 y 70; Bosque Profundo 80 a 110; Ruinas 120, 130 y 150).
  - Evento: los goblins salen del borde del bosque al oeste del molino y caminan hasta él; el molino tiene 2.000 de vida y cada goblin a 12 studs le quita 4 por segundo; oleadas a los 0, 70 y 140 s (4 saqueadores; 3 y 2 chamanes; 3, un chamán y el Portaestandarte). Cofre: 150 / 300 / 500 XP, 20 / 40 / 70 de oro y 0 / 25 / 50% de pieza. El estandarte vale 40 puntos por golpe.
  - La historia 2 se entrega a Nara; la historia 4 pide primero el colmillo y después los 3 tótems de capataz. El encargo 11 se llama "Purificar las raíces" (la historia 3 ya es "Raíces negras") y al entregarlo se abre la sala de raíces con su cofre. El explorador perdido va en una carretilla.
  - Pendiente: el recorrido del 1 al 10 con un personaje nuevo para medir las 2 horas; los cosméticos y puntos de colección de los cofres (vestidor, Fase 4); la puerta que se abre con la historia 4 y el élite (mazmorras).
- Tarea 6 (30 nov 2026): en la subárea de prueba ya están las historias 1 y 2 y los encargos 1 a 4 (`Data/Quests`), con el tablón junto a la fogata. Oro provisorio: 15 por encargo del Claro, 25 la historia 1 y 60 la historia 2. Diferencias con la ficha mientras no está la caja gris: el mapa de la historia 1 lo suelta el primer goblin que se mata después de los 4 pedidos (no hay jefe del campamento); el collar de la historia 2 se entrega a Hilda; la carreta del encargo 3 va de los campos a la puerta del Claro (no hay portal en el Claro); el farol 1 quedó a 43 studs del campamento goblin para que los goblins no corten la canalización al patrullar. Revisar todo al armar la subárea de verdad.
