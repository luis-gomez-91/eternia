# Zona: Bosque Sombrío

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Niveles:** 1–10
**Concepto visual:** rincón del Claro del Molino aprobado (`Workspace.ClaroConcepto`, [assets/concepts/](../../../assets/concepts/)); falta el del Bosque Profundo y las Ruinas · **Caja gris:** mapa abierto (2 dic 2026): las 3 subáreas como regiones en `Data/World` (`MillClearing`, `DeepForest`, `TempleRuins`, plano en `World.Shadowwood`) y su geometría en `ArenaService`; evento en `Data/ZoneEvents`

**XP (6 dic 2026):** cada recompensa es una parte de la XP de la banda del 1 al 10 (12.450, [tabla de niveles](../niveles.md#por-nivel)); en el código, `XpShare` en `Data/Quests`, `Data/ZoneEvents`, el cofre de `Data/Dungeons` y `Data/Tutorial`, así que siguen solas a la tabla. Reparto en [XP del 1 al 10](#xp-del-1-al-10).

## Idea
La primera zona: un bosque viejo donde unas raíces negras salen del templo en ruinas y los goblins del Rey Krag las usan para crecer. El jugador entra por un claro tranquilo con un molino y baja hacia la niebla y las ruinas. Enseña lo básico en orden: leer avisos (lobos), cubrirse de lo que dispara (arañas), matar primero al que cura (chamanes) y pegarle a un enemigo duro en sus ventanas (guardianes de musgo).

## Ambiente y paleta
- **Ambiente:** bosque verde oscuro, niebla baja, luciérnagas, ruinas cubiertas de musgo. Se oscurece al avanzar: el Claro es de día y abierto; el Bosque Profundo, cerrado y con rayos de luz; las Ruinas, en penumbra con brillos morados de las raíces.
- **Colores principales:** verde oscuro y musgo; morado saturado como acento (raíces negras, cristales, puntos de interés). Caminos de tierra clara.
- **Iluminación y clima:** niebla baja que espesa hacia las Ruinas, rayos de luz entre los árboles; luciérnagas que se encienden de noche (ciclo de día y noche de 20 min, provisorio).

## Mapa
Mapa abierto de 700 studs por lado ([PLAN.md](../../PLAN.md#mapas-abiertos)), lejos de la Ciudadela (centro en x = -2000, z = -400; `World.Shadowwood`). Es cerrado: solo se sale por el portal o con H. Se camina hasta 310 studs del centro; el resto son los bordes. El portal llega a la fogata del pueblo. Coordenadas del plano: `u` al este y `v` al sur desde el centro (`World.Shadowwood.At(u, v)`); norte arriba.

```
 v=-350 ▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲ montañas ▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲
   ▲  Guarida de Colmillo Gris (-262,-262)  |  sala de raíces (60,-292)  PUERTA (182,-264)
   ▲       árbol gigante (-230,-195)        |   COLINA DEL TEMPLO: cima 40 (182,-238)  ║
   ▲   nido   ·   manada (-85,-172)         |   rellano A 13 (108,-192)  cristal, altares ║ cañón
   ▲ (-277,-130)  cueva de arañas (-160,-122)  rellano B 26 (254,-166)  aserradero C (285,-250)
   ▲            BOSQUE PROFUNDO (4–7)       |   RUINAS DEL TEMPLO VERDE (8–10)          ║
   ▲  lago neblinoso (-245,-30)             |  fogata 3 + Tobías (120,-100)           ║
   ▲  lago      rocas ~~~~~~~~~~~~~~~~~~~ río ~~~~~ puente (120,-60) ~~~~~~~~~~~~~~~~ ║
   ▲  fogata 2 + Nara (-150,20)    MOLINO DE HILDA (pueblo): fogata 1, portal (0,50)  ║
   ▲  telarañas (-220,92)          molino (30,20), casas, huerto     trigo   puesto goblin
   ▲                               CLARO DEL MOLINO (1–3)            trigo    (250,60)
   ▲  claro del Ogro (-200,225)    mirador (-40,205)          campamento goblin (190,200)
 v=+350 ▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲ riscos altos al sur ▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲
      u=-350                               u=0                                 u=+350
```

- **Subáreas** (polígonos en `Region` de `Data/World`; `World.SubareaAt` dice en cuál cae un punto): el Claro rodea el pueblo hasta el cañón y los acantilados y entra al suroeste con el claro del Ogro; el Bosque Profundo ocupa el oeste y el noroeste; las Ruinas, el noreste pasando el río. Bosque y Ruinas se tocan al norte (u ≈ 0), así se pasa de una a otra sin volver al pueblo. El suelo de cada una tiene su color.
- **Relieve** (Terrain, `World.Shadowwood.GroundAt`; [PLAN.md](../../PLAN.md#mapas-abiertos), "Alturas y rincones"): lomas suaves, más altas en el Bosque Profundo. La **Colina del Templo Verde** es la montaña de la zona: el rellano oeste a 13 studs (campamento A), el rellano este a 26 (campamento B) y la cima a 40 con el templo (columnas, cristal morado, 4 altares), el cofre y la puerta de la Guarida de Raíz Negra; dos peñascos detrás le dan la silueta. Un camino sube dando vueltas desde la fogata 3: rellano A → rellano B → cima; las paredes no se suben. La cueva de las arañas (abierta al sur), la guarida de Colmillo Gris (abierta al sureste) y el claro del Ogro (abierto hacia el camino del pueblo) son anillos de roca a cielo abierto.
- **Caminos** (de tierra, opcionales, en curva): pueblo → fogata 2 → boca de la cueva, y por el oeste → árbol gigante → guarida; pueblo → puente → fogata 3 → el camino de la colina hasta la cima; fogata 3 → aserradero; pueblo → claro del Ogro, con el desvío al mirador; pueblo → campos → campamento goblin.
- **Hitos que se ven desde el pueblo:** las aspas del molino, el árbol gigante (85 studs) y la colina con el cristal morado arriba. **Lugar alto:** la cima de la colina (40); el peñón del mirador al sur del pueblo (12, con su camino y estandarte).
- **Bordes:** un anillo continuo de montañas de Terrain de unos 85 studs, con el pie en curva (también donde el río se mete en el cañón al este y en los riscos del sur). Por fuera, una pared invisible de seguridad; quien cae por debajo de y = -50 vuelve a su fogata.
- **Agua:** el río (20 studs de ancho, en curva alrededor de v = -60) nace en unas rocas en u = -30 y se mete en las montañas del este; él y el lago son cauces hundidos 4 studs con agua de Terrain donde se nada. El arroyo escondido que baja al lago es angosto (se salta). El puente de piedra (modelo de 3 tramos) va de orilla a orilla; el cofre "bajo el puente" está en el fondo del río.
- **Puntos de interés:** pueblo (molino, 2 casas, huerto, poste), 3 campos de trigo, mirador, puesto y campamento goblin, claro del Ogro, río y puente; claro de las luciérnagas, telarañas con cortina, cueva de arañas, lago con niebla, arroyo escondido, árbol gigante, tronco caído, nido y guarida; arco tras el puente, la colina con sus 2 rellanos y el templo arriba, el aserradero, sala de raíces y la puerta de la mazmorra en la cima.

| Subárea | Niveles | Qué hay | Tiempo |
|---|---|---|---|
| Claro del Molino | 1–3 | El pueblo con el molino, campos de trigo con lobos, un campamento goblin que saquea el grano y su puesto de vigía; en un claro al suroeste, el Ogro del Claro (misión de historia 2). Lugar del evento de zona | 20 min |
| Bosque Profundo | 4–7 | Árboles altos, telarañas entre troncos (cobertura contra las arañas), claro de las luciérnagas y la guarida del élite | 40 min |
| Ruinas del Templo Verde | 8–10 | La Colina del Templo Verde: 2 campamentos goblin en sus rellanos y, en la cima, el templo con columnas, cristal morado, 4 altares y la puerta de la mazmorra; raíces negras al pie y un aserradero goblin al este | 60 min con la mazmorra |

## Mobs
Vida y daño salen de la plantilla de cada mob en `Data/Mobs` y suben 8% por nivel, compuesto ([curva de poder](../../PLAN.md#curva-de-poder)). XP por mob: 15 + 4 × nivel, redondeado (23 en nivel 2, 51 en nivel 9; `Progression.MobXp`). Los sitios y sus niveles están en `Data/World`.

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
- **Loot asegurado:** la primera vez al día, una pieza Rara; siempre, su XP de élite (la de los mobs) y el colmillo que pide la misión de historia 4. Derrotarlo una vez abre la mazmorra.

## Evento de zona
- **Qué pasa (cada 30 min, dura 5 min):** **Invasión goblin.** Aviso en toda la zona 30 s antes ("¡Los goblins atacan el molino!"). Llegan 3 oleadas de Goblins Saqueadores y Chamanes (al nivel de quien está en el Claro, mínimo 3) desde el bosque hacia el molino; con la tercera, un Goblin Portaestandarte (un Saqueador de élite con más vida que planta un estandarte que cura a los goblins cercanos hasta que alguien lo rompe). Si el molino llega a 0 de vida o se acaba el tiempo, termina sin cofre de oro.
- **Cómo se mide la participación:** daño a los goblins, curación a otros jugadores y golpes al estandarte, sumados en puntos. Bronce desde 10% del puntaje del mejor, plata desde 40% y oro desde 70% si se salvó el molino. El cofre da oro, XP (1% / 2% / 3% de la banda: 125 / 250 / 375) y a veces una pieza.

## Encargos (12)
Tablón junto a cada fogata, 4 por subárea. Recolectar sale de lo que sueltan los mobs (botín personal, 60% por mob de la clase pedida). La XP es la de la tabla de abajo; el oro, provisorio hasta la Fase 4.

| # | Tipo (matar, recolectar, escoltar, altar) | Descripción | Recompensa |
|---|---|---|---|
| 1 | Matar | Lobos en los campos: matar 6 Lobos Grises | 0,9% (110 XP) |
| 2 | Recolectar | Grano robado: recuperar 5 sacos de grano de los Goblins Saqueadores | 0,9% (110 XP) |
| 3 | Escoltar | La carreta de harina: acompañar la carreta del molino hasta el portal; 2 emboscadas goblin en el camino | 0,9% (110 XP) |
| 4 | Altar | Espantapájaros: encender 3 faroles en los campos (3 s de canalizar, se corta al recibir daño) | 0,9% (110 XP) |
| 5 | Recolectar | Antídoto: 6 glándulas de veneno de Arañas Escupidoras para la exploradora | 2,3% (285 XP) |
| 6 | Matar | Telarañas en el camino: matar 10 Arañas Escupidoras | 2,3% (285 XP) |
| 7 | Altar | Camino de luz: encender 4 faroles de luciérnagas por el Bosque Profundo | 2,3% (285 XP) |
| 8 | Escoltar | Explorador perdido: llevar a un explorador herido desde el extremo oeste del bosque hasta la fogata, por el sur de las telarañas | 2,3% (285 XP) |
| 9 | Matar | Piedra que camina: matar 6 Guardianes de Musgo | 2,8% (350 XP) |
| 10 | Recolectar | Tótems goblin: quitar 5 tótems a los Chamanes Goblin | 2,8% (350 XP) |
| 11 | Altar | Raíces negras: purificar 4 raíces (5 s de canalizar; cada una despierta a 2 Guardianes de Musgo) | 2,8% (350 XP) |
| 12 | Matar | Capataces: matar a los 3 Goblins Capataces de las Ruinas (Saqueadores con nombre y más vida, uno por campamento) | 2,8% (350 XP) |

## Misión de historia (4, y la primera misión)
0. **Lobos junto al molino** (nivel 1, Molinera Hilda; cierra el [tutorial](../../PLAN.md#primera-sesión-tutorial)): espantar 3 Lobos Grises de los campos de trigo. 1,6% (200 XP); con la XP del tutorial (1,2%, 150) y la de los lobos sube al nivel 2 al entregarla. La historia 1 la pide.
1. **Humo en el molino** (nivel 2, Molinera Hilda): los goblins saquean el Claro. Echar a los goblins del campamento y encontrar en su jefe un mapa con el templo marcado. 1,5% (185 XP).
2. **El que guarda el camino** (nivel 4, Molinera Hilda): el Ogro del Claro, al servicio de Krag, cierra el paso al bosque. Derrotarlo (el jefe de prueba de la Fase 0, nivel 5) y llevar su collar a la exploradora. 3% (375 XP).
3. **Raíces negras** (nivel 7, Exploradora Nara y Ermitaño Tobías): seguir el rastro de las raíces hasta las Ruinas; el ermitaño cuenta que las raíces salen de la guarida bajo el templo y que el Rey Krag las alimenta. Activar los 4 altares para ver la raíz madre. 5% (620 XP).
4. **La puerta de Raíz Negra** (nivel 8, Ermitaño Tobías): juntar el colmillo de Colmillo Gris y los tótems de los 3 capataces para hacer la llave; al abrir la puerta, una escena corta muestra al Rey Goblin Krag en su trono de raíces. 6,5% (810 XP). Al terminar se abre la puerta de la Guarida de Raíz Negra (nivel 7, élite derrotado).

## XP del 1 al 10
Para pasar del 1 al 10 hacen falta 12.450 XP ([tabla de niveles](../niveles.md#por-nivel): 1.695 en el Claro, 3.855 en el Bosque Profundo y 6.900 en las Ruinas). Cerca del 60% sale de encargos, historia, tutorial, mazmorra y eventos ([curva de XP](../../PLAN.md#curva-de-xp)), como parte de la banda:

| Fuente | Parte | XP |
|---|---|---|
| Tutorial y primera misión | 2,8% | 350 |
| Encargos (12: 0,9% en el Claro, 2,3% en el Bosque Profundo y 2,8% en las Ruinas) | 24% | 3.000 |
| Historia (4) | 16% | 1.990 |
| Mazmorra normal (cofre del 6%, una pasada con la primera victoria del día doble) | 12% | 1.490 |
| 2 eventos en plata | 4% | 500 |
| Mobs (los de los encargos y el élite incluidos) | ~41% | ~5.100 |

Matando solo mobs la banda dura 1,6 horas (18 s por mob); jugando de todo, cerca de 1,3 según el cálculo. Al salir del Claro se llega al nivel 4 y la mazmorra se hace hacia el 8 o 9. **Medido el 6 dic 2026** con un personaje nuevo ([niveles.md](../niveles.md#medido-en-el-juego-la-banda-110-con-un-personaje-nuevo-6-dic-2026)): el Claro se termina en 12 min con el tutorial y se sale en el nivel 3 (la historia 2 pide el 4 y queda para la vuelta); hasta el 7, 65 min con 12 muertes de un Warrior que no esquiva; la banda entera, unos 1,4 h estimados.

## Cofres escondidos (10) y fogatas
- **Cofres:** 3 en el Claro (detrás del molino, bajo el puente, en el campamento goblin), 4 en el Bosque Profundo (en lo alto de un tronco caído, tras una cortina de telarañas, en la guarida de Colmillo Gris, junto a un arroyo escondido) y 3 en las Ruinas (en la cima de la colina, detrás del templo, bajo una columna caída, en una sala tapada por raíces que se abre al purificarlas). Cada uno una vez por cuenta: 50 a 150 de oro y puntos de colección; 2 de ellos (telarañas y sala de raíces) dan además un cosmético.
- **Fogatas (una por subárea):** en el pueblo junto al molino (donde llega el portal), en el claro de las luciérnagas, a la entrada del bosque, y al cruzar el puente, junto al arco en ruinas y al pie de la colina de las Ruinas. Recuperan vida fuera de combate, son el punto de reaparición (10 s de espera) y tienen al lado el tablón de encargos.

## NPCs
| NPC | Dónde | Función | Ficha |
|---|---|---|---|
| Molinera Hilda | Claro del Molino, en la puerta del molino | Historia 1 y 2; presenta el evento | [molinera-hilda.md](../npcs/molinera-hilda.md) |
| Exploradora Nara | Bosque Profundo, en la fogata | Historia 3; escolta del explorador perdido | [exploradora-nara.md](../npcs/exploradora-nara.md) |
| Ermitaño Tobías | Ruinas, junto a la fogata al pie de la colina | Historia 3 y 4; abre la puerta de la mazmorra | [ermitano-tobias.md](../npcs/ermitano-tobias.md) |

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** bosque de día con pájaros (Claro), bosque cerrado con viento entre ramas (Bosque Profundo), eco y gotas en piedra (Ruinas).
- **Detalles propios de la zona (ElevenLabs):** aspas del molino, zumbido de luciérnagas, latido grave de las raíces negras, cuerno goblin del evento.
- **Música:** flautas y cuerdas misteriosas (APM Music para la beta; la final con ElevenLabs Music, elegida por Claude); capa de combate al pelear y tema propio del evento.
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `Shadowwood`), en lugar de las fuentes de Roblox y APM de arriba. El resto de los detalles, la capa de combate y los temas propios, por generar.
- **Detalles en juego (6 dic 2026, `Details` de `Data/Music`):** aspas del molino en bucle a 70 studs (`MillBlades`, 118912234364291), luciérnagas en el Bosque Profundo (`Fireflies`, 125570443068602), latido de las raíces en las Ruinas (`RootHeartbeat`) y cuerno goblin al empezar la Invasión (`GoblinHorn`, 91641404952262, `StartCue` del evento). Telarañas vistas de cerca: con la malla opaca parecían sábanas rotas; la plantilla (`ZoneProps.Cobweb`) quedó con transparencia 0,3 y sin sombra.

## Notas de prueba
- Rampas (2 dic 2026): la del tronco caído (cofre de arriba), la escalinata del templo y las dos del mirador estaban al revés (las cuñas de Roblox suben hacia su +Z) y no llevaban arriba; ahora sí. El Bosque todavía no tiene partes hundidas ni otro piso ([PLAN.md](../../PLAN.md#mapas-abiertos), "Alturas y rincones")
- Mapa abierto (2 dic 2026): los sitios, cofres, faroles, raíces, altares, escoltas y el evento pasaron al plano nuevo con los mismos mobs y niveles. Cambios decididos al armarlo: el Claro suma lobos (7, en los campos de trigo, para el encargo de 6) y un puesto goblin junto al cañón; el Bosque suma un nido de 2 arañas al fondo; la carreta de harina va de la granja del este a la fogata del pueblo; el explorador perdido sale de detrás de las telarañas; las raíces de purificar quedan en las laderas, entre los campamentos; los goblins del evento salen del borde del bosque, al oeste del pueblo. El mirador iba junto al río, pero las oleadas se trababan en su rampa y pasó al sur del pueblo. Probado en Play: los mobs aparecen en su subárea, las 4 primeras oleadas llegan al molino y se llega caminando de la fogata de las Ruinas a la puerta de la mazmorra
- Caja gris (tarea 8, 1 dic 2026). Diferencias y números decididos al armarla:
  - Fogatas: la del Bosque Profundo está junto a la entrada desde el Claro (es el claro de las luciérnagas) y la de las Ruinas junto a la entrada, al pie de una escalinata rota; la plataforma del templo (4 studs de alto) queda al fondo con los 4 altares y la puerta de la mazmorra, cerrada con su cartel hasta las mazmorras.
  - El Claro ya no tiene arañas (eran de la Fase 0): 5 goblins (campamento y un puesto entre pilares) y 4 lobos. El molino está junto a la fogata, con Hilda en su puerta; el puente del cofre cruza un arroyo en los campos.
  - Oro: encargos 15 (Claro), 25 (Bosque Profundo) y 40 (Ruinas); historias 25, 60, 100 y 150; cofres de 50 a 150 (Claro 50, 60 y 70; Bosque Profundo 80 a 110; Ruinas 120, 130 y 150).
  - Evento: los goblins salen del borde del bosque al oeste del molino y caminan hasta él; el molino tiene 2.800 de vida y cada goblin a 12 studs le quita 4 por segundo; oleadas a los 0, 70 y 140 s (4 saqueadores; 3 y 2 chamanes; 3, un chamán y el Portaestandarte). Cofre: 150 / 300 / 500 XP, 20 / 40 / 70 de oro y 0 / 25 / 50% de pieza. El estandarte vale 40 puntos por golpe.
  - La historia 2 se entrega a Nara; la historia 4 pide primero el colmillo y después los 3 tótems de capataz. El encargo 11 se llama "Purificar las raíces" (la historia 3 ya es "Raíces negras") y al entregarlo se abre la sala de raíces con su cofre. El explorador perdido va en una carretilla.
  - Pendiente: el recorrido del 1 al 10 con un personaje nuevo para medir las 2 horas; los cosméticos y puntos de colección de los cofres (vestidor, Fase 4); la puerta que se abre con la historia 4 y el élite (mazmorras).
- Tarea 6 (30 nov 2026): en la subárea de prueba ya están las historias 1 y 2 y los encargos 1 a 4 (`Data/Quests`), con el tablón junto a la fogata. Oro provisorio: 15 por encargo del Claro, 25 la historia 1 y 60 la historia 2. Diferencias con la ficha mientras no está la caja gris: el mapa de la historia 1 lo suelta el primer goblin que se mata después de los 4 pedidos (no hay jefe del campamento); el collar de la historia 2 se entrega a Hilda; la carreta del encargo 3 va de los campos a la puerta del Claro (no hay portal en el Claro); el farol 1 quedó a 43 studs del campamento goblin para que los goblins no corten la canalización al patrullar. Revisar todo al armar la subárea de verdad.
- Pasada visual (3 dic 2026): el suelo es Terrain con la Colina del Templo Verde (ver Relieve); la puerta de la mazmorra pasó de la grieta del borde norte a la cima, detrás del templo; los campamentos A y B subieron a los rellanos; los guardianes de musgo quedan 3 al pie y 2 en la cima; la raíz junto al río se corrió al norte (el río ahora va en curva). Se quitaron las rampas de cuñas (tronco, escalinata, mirador): al tronco se sube de un salto y al mirador por su camino
