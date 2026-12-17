# Eternia — Plan por Fases y Recomendaciones

25 nov 2026 · @Luis

> **Fase actual: 3 — Mundo y mazmorras.** Lo hecho y lo pendiente, con la tabla de fases, está en [ESTADO.md](ESTADO.md).

## Resumen

Eternia es un RPG de acción en Roblox para jugadores de 10 a 25 años: una ciudad central con portales a 5 zonas, una mazmorra por zona y nivel máximo 50. Es "Dungeon Quest con clases, especializaciones, roles de tank y sanador, y PvP", no un WoW en Roblox.

**Ciclo de juego:** entrar a una zona → matar mobs y hacer encargos → subir de nivel y sacar loot → entrar a la mazmorra y matar al jefe → mejorar el equipo en el herrero → desbloquear la siguiente zona. En el nivel 50 el ciclo pasa a los Sellos de Eternia y al PvP.

**Pilares**

- **Combate que se siente bien:** rápido, con impacto, jugable en móvil y PC.
- **Identidad de clase:** 6 clases y 18 especializaciones con roles claros (tank, sanador, daño, soporte).
- **Loot que motiva:** cada sesión de 10 a 20 minutos da algo que mejora al personaje.
- **Jugar con amigos:** grupos de 4 para mazmorras y PvP por equipos.
- **Justo y seguro:** se vende apariencia, comodidad y tiempo, nunca poder; sin comercio entre jugadores, pensado para menores.

**Alcance:** 6 clases, 5 zonas, 5 mazmorras con 3 jefes cada una, modo difícil, Sellos de Eternia, PvP de Captura del Estandarte y Arena, herrero, monturas cosméticas y temporadas de 8 semanas. Lanzamiento estimado en unos 12 meses de desarrollo.

## Estructura del mundo

El mundo es una ciudad central, Ciudadela de Eternia, con portales a 5 zonas abiertas (ver [Mapas abiertos](#mapas-abiertos)). Cada portal se enciende al llegar al nivel de la zona; las zonas no se tocan entre sí: se va de una a otra por la ciudad.

[embed: node/205f4143-525f]

Cada portal lleva a una zona y cada zona termina en su mazmorra; PvP, Sellos y eventos salen también de la ciudad.

### Ciudadela de Eternia (la ciudad central)

|   |   |   |
|---|---|---|
|Lugar|Qué hay|Desde nivel|
|Plaza de portales|5 portales de zona en círculo, apagados hasta el nivel requerido|1|
|Herrero|Mejorar, transferir mejoras y desmontar|1|
|Tienda general|Pociones, comida, materiales básicos|1|
|Entrenadores de clase|Elegir especialización, reiniciar puntos, ver builds|1 (especialización en el 10)|
|Tablón de mazmorras|Buscador de grupo por rol, modo normal o difícil|10|
|Arena del Estandarte|Colas de PvP, ranking y vendedor de Honor|20|
|Portal de los Sellos|Sellos de Eternia y cofre semanal|50|
|Plaza de eventos|Portales temporales de evento y jefe de temporada|Variable|
|Salón de la fama|Rankings, mejores tiempos de Sellos, top de PvP|1|
|Establo y vestidor|Monturas, mascotas, apariencias (transmog)|1|
|Tienda de Robux|Apariencia, comodidad y aceleradores|1|
|Zona de práctica|Muñecos de entrenamiento para probar builds|1|

### Reglas de los portales

- **Desbloqueo:** el portal de cada zona se enciende al llegar a su nivel mínimo (1, 10, 20, 30, 40).
- **Viaje rápido:** desde cualquier zona hay un botón para volver a la ciudad (tecla H en PC; 5 segundos de canalización, se cancela al recibir daño o al moverse; apretarlo otra vez también la corta).
- **Volver a zonas anteriores:** siempre se puede, para colecciones, logros o ayudar a amigos. Un jugador de nivel alto recibe XP reducida en zonas bajas.
- **Grupo:** si el líder del grupo cruza un portal, el resto recibe la opción de seguirlo.
- **Mazmorras, PvP y Sellos:** se juegan en servidores privados aparte; la ciudad y las zonas comparten un mismo servidor.

### Primera sesión (tutorial)

El jugador aparece en un barco que llega a la Ciudadela. Elige clase, aprende a moverse, atacar, esquivar y usar 2 habilidades contra 3 mobs. Un guía lo lleva por la ciudad (herrero, tablero, portal) y lo deja en el portal del Bosque Sombrío. Duración máxima: 3 minutos, y se puede saltar.

- En el barco de la Capitana Mara, paso a paso: elegir clase (6 tarjetas con sus roles; Mara le da enseguida un arma Común de nivel 1 de su clase, ya puesta, y también al que salta el tutorial), moverse, matar un goblin de abordaje con el ataque básico, esquivar (el paso se cumple al usar el esquive) y usar una activa y la definitiva (el tutorial llena la barra) contra el segundo y el tercero. Los goblins de abordaje tienen poca vida y no dan XP ni botín.
- El jugador va a los enemigos, no al revés: los goblins esperan quietos en la otra punta del barco (detección corta, 12 studs) y la flecha dorada lleva al más cercano. Mara explica la barra roja (hostil: ataca a quien entra en su círculo rojo) y Hilda, en la primera misión, la amarilla (neutral: los lobos no atacan hasta que se les pega). Durante los pasos de pelea, cada hostil cercano lleva en el suelo un círculo rojo con su distancia de detección, que se apaga al entrar en combate; los neutrales no lo llevan. El panel del guía pasa a la izquierda en esos pasos, para no tapar la flecha.
- Con los 3 goblins el barco llega al muelle y Mara camina delante del jugador hasta el herrero, el tablón de mazmorras y el portal del Bosque Sombrío; cada parada se marca con un aro dorado y cuenta al llegar el jugador.
- Al cruzar el portal termina la parte de Mara (1,2% de la banda) y sigue con la primera misión del Claro del Molino: el panel pasa a la Molinera Hilda, explica que el "!" sobre su cabeza es una misión para dar y la flecha lleva hasta ella; se acepta, se matan 3 lobos de los campos y, al volver, explica que el "?" es algo para entregar. Con la XP del tutorial, la de los lobos y la de la misión (1,6%) se sube al nivel 2 al entregarla. Para hablar: la E en PC y, en táctil, un botón "Hablar" propio que aparece cerca de un NPC.
- Saltarlo (botón siempre visible) lleva a la plaza central sin XP si todavía no se cruzó el portal. Un jugador que sale antes del portal lo empieza de nuevo al volver; después, la misión sigue en su lista con la flecha. Los que ya jugaban antes del tutorial no lo ven.

## Las 5 zonas

Cada zona cubre 10 niveles, tiene 3 subáreas de dificultad creciente y termina en la puerta de su mazmorra. Cada una tiene su color, música y enemigos propios.

|   |   |   |   |   |   |   |
|---|---|---|---|---|---|---|
|Zona|Niveles|Ambiente|Enemigos|Élite raro|Evento de zona|Mazmorra|
|Bosque Sombrío|1–10|Bosque verde oscuro, niebla, luciérnagas, ruinas cubiertas de musgo|Lobos, arañas, goblins|Colmillo Gris, lobo alfa|Invasión goblin|Guarida de Raíz Negra|
|Arenas Rojas|10–20|Desierto de dunas rojas, oasis, templos enterrados|Escorpiones, momias, bandidos|Escorpión Rey|Tormenta de arena con bandidos|Tumba del Faraón Olvidado|
|Picos Helados|20–30|Montaña nevada, cuevas de hielo azul, aurora en el cielo|Yetis, lobos de hielo, enanos corruptos|Yeti Ancestral|Avalancha y ataque de gigantes|Fortaleza de Escarcha|
|Pantano Maldito|30–40|Agua verde, árboles muertos, niebla densa, luna roja|No-muertos, brujas, criaturas del pantano|Bruja Mor'gana|Luna de sangre|Catedral Hundida|
|Volcán Infernal|40–50|Ríos de lava, obsidiana, cielo rojo, ceniza cayendo|Demonios, elementales de fuego, dracónidos|Señor de Lava|Erupción|Guarida del Dragón|

### Subáreas por zona

|   |   |   |   |
|---|---|---|---|
|Zona|Entrada (niveles 1–3 de la banda)|Centro (4–7)|Fondo (8–10)|
|Bosque Sombrío|Claro del Molino (1–3)|Bosque Profundo (4–7)|Ruinas del Templo Verde (8–10)|
|Arenas Rojas|Oasis de Sal (10–13)|Mar de Dunas (14–17)|Ciudad Enterrada (18–20)|
|Picos Helados|Campamento Enano (20–23)|Paso del Viento (24–27)|Cumbre Helada (28–30)|
|Pantano Maldito|Aldea Hundida (30–33)|Ciénaga de los Muertos (34–37)|Cementerio Antiguo (38–40)|
|Volcán Infernal|Faldas de Ceniza (40–43)|Forja Demoníaca (44–47)|Cráter del Dragón (48–50)|

### Contenido fijo de cada zona

- **Tablón de encargos:** 10 a 12 misiones cortas por zona (matar, recolectar objetos que sueltan los mobs, escoltar, activar altares). Dan XP, oro y materiales del herrero.
- **Misión de historia:** 3 a 4 misiones encadenadas por zona que presentan al jefe de la mazmorra y terminan abriendo su puerta.
- **Élite raro:** aparece cada 10 minutos en un punto fijo; da loot raro asegurado la primera vez al día. Derrotarlo una vez es requisito para la mazmorra.
- **Evento de zona:** cada 30 minutos, dura 5 minutos; todos los jugadores de la zona pelean juntos y reciben un cofre según su participación.
- **Cofres escondidos:** 10 por zona, cada uno una sola vez por cuenta; dan oro, cosméticos y puntos de colección.
- **Puntos de descanso:** al menos una fogata por subárea (más en las zonas grandes, ver [Mapas abiertos](#mapas-abiertos)) que recupera vida fuera de combate (10% de la vida máxima por segundo a menos de 12 studs) y sirve de punto de reaparición: pasa a serlo al acercarse a ella. Desde una fogata se puede viajar a las otras fogatas de la zona que ya se descubrieron (ver "Viaje" en [Mapas abiertos](#mapas-abiertos)).
- **Puerta de la mazmorra:** al fondo; se abre con nivel mínimo, misión de historia completa y élite derrotado.

### Mapas abiertos

Cada zona es un mapa abierto, como las zonas de WoW (Elwynn, Páramos de Poniente, Bosque del Ocaso), no un pasillo: se llega a un pueblo en el medio y desde ahí se sale hacia varios lados. Los nombres, temas, mobs y NPCs son los de cada zona; lo que cambia es cómo se reparten en el mapa.

**Reglas para armar cada zona:**

- **Tamaño: más nivel, más grande.** Las zonas crecen poco a poco con el nivel, porque en las altas se pasan más horas (la [curva de XP](#curva-de-xp) pide más por nivel), la montura llega en el nivel 10 (+60% de velocidad) y así el mundo "se abre" con el jugador; el Bosque es chico para que nadie se pierda mientras aprende. El tope es de unos 1.100 studs por lado: más grande, con 30 jugadores por servidor y en el celular, se siente vacío y pesa. Más grande nunca es más vacío: la regla de un punto de interés cada 80 a 100 studs se mantiene, así que cada zona pide más contenido, no solo más terreno.

  | Zona | Lado | Cruzarla en línea recta | Fogatas |
  |---|---|---|---|
  | Bosque Sombrío (1–10) | unos 700 studs | unos 45 s a pie (16 studs/s) | 3 |
  | Arenas Rojas (10–20) | unos 850 studs | unos 35 s en montura (25,6 studs/s) | 4 |
  | Picos Helados (20–30) | unos 950 studs | unos 37 s en montura | 4 |
  | Pantano Maldito (30–40) | unos 1.000 studs | unos 39 s en montura | 4 |
  | Volcán Infernal (40–50) | unos 1.100 studs | unos 43 s en montura | 5 |

  Con caminos que dan vueltas, alturas y peleas en el medio, cruzar una zona lleva en la práctica de 1 a 2 minutos.
- **Pueblo en el centro:** el portal desde la Ciudadela llega al pueblo de la zona, con la primera fogata, el tablón de encargos y el NPC que presenta la zona. Es el lugar del evento de zona.
- **Subáreas alrededor, no en fila:** la subárea de entrada rodea el pueblo; las otras dos quedan hacia lados distintos y se tocan entre sí, así se puede pasar de una a otra sin volver al centro. La dificultad sube al alejarse del pueblo y la puerta de la mazmorra queda en el borde más lejano.
- **Caminos opcionales:** un camino principal une el pueblo, las fogatas y la puerta de la mazmorra, pero todo se puede recorrer campo a través (bosque, dunas, nieve; los ríos se cruzan nadando o por un vado).
- **Hitos que se ven de lejos:** al menos 3 por zona, visibles desde el pueblo (una torre, un molino, un obelisco, el volcán). Sirven para orientarse sin mapa y dan ganas de ir.
- **Algo cada pocos pasos:** un punto de interés cada 80 a 100 studs (campamento, cueva, ruina, granja tomada, cofre, NPC, lago). Nunca más de 15 a 20 s caminando sin nada que ver ni hacer.
- **Campamentos y espacio abierto:** los mobs hostiles viven en campamentos de 3 a 5 con espacio entre ellos, para poder elegir qué pelear; los neutrales andan sueltos en los campos, el bosque o las dunas.
- **Alturas y rincones:** colinas, mesetas, cuevas y al menos un lugar alto con vista de toda la zona. Los cofres escondidos van en lugares que se ven pero cuesta llegar. El suelo de las zonas es **Terrain con forma**, no bloques: laderas, dunas, crestas y orillas irregulares, sin cajas ni rampas rectas. Las piezas grandes del relieve, al estilo de WoW:
  - **Una montaña grande** (unos 1/5 de la zona, de 40 a 120 studs de alto según la zona): un camino sube dando vueltas, con 2 o 3 rellanos llanos donde hay campamentos, encargos y cofres, y la cima es el lugar alto de la zona.
  - **Una hondonada grande** (del mismo orden): un cañón, una cuenca o un cráter de 20 studs o más de hondo, con 1 o 2 bajadas y su contenido adentro.
  - **Cuál lleva cada zona** (no todas llevan las dos):

    | Zona | Montaña | Hondonada |
    |---|---|---|
    | Bosque Sombrío | La Colina del Templo Verde: unos 40 studs, con los campamentos goblin en sus rellanos y el templo arriba (zona de aprendizaje: nada muy alto) | No |
    | Arenas Rojas | La Meseta del Escorpión en el Mar de Dunas: rellano a 35 con dos fuertes de bandidos, cima a 70 con el nido del Escorpión Rey | La Ciudad Enterrada, 25 abajo, con la avenida que baja y la puerta de la Tumba al fondo |
    | Picos Helados | La Cumbre Helada: la más alta del juego (unos 120), con el camino en espiral, el santuario de los chamanes y la Fortaleza de Escarcha arriba | No |
    | Pantano Maldito | No | La Ciénaga Hundida: una cuenca con agua baja, raíces y el corazón del pantano en el fondo |
    | Volcán Infernal | El volcán | El cráter en su cima: la hondonada está dentro de la montaña |

  - **Pisos:** un desnivel de hasta 7 studs es el mismo piso (se pelea de arriba abajo); los rellanos, las cimas y los fondos están a 10 o más del suelo de alrededor, así que son otro piso: los mobs, el objetivo fijado y los avisos no cruzan más de 8 de altura y un mob que pierde al jugador por la altura vuelve a su lugar.
  - **Se sube y se baja por los caminos:** suben menos de 30° y tienen 14 studs llanos de ancho. Las paredes de la montaña, la hondonada y los bordes son más empinadas que `World.MaxSlope` (50°, la pendiente más empinada que suben jugadores y mobs), así que no se trepan.
  - **Lo subterráneo es abierto:** hondonadas, cuencas y cráteres a cielo abierto, o cuevas de una sala de techo alto, para que la cámara del celular no choque. Nada de túneles de varios niveles. Todo queda por encima de `World.FallLimit` + 20.
  - **Por datos:** el relieve de cada zona es una función de su plano en `Data/World` (`GroundAt`: dunas o colinas suaves, la montaña, la hondonada, los caminos tallados, el agua y los bordes); `ArenaService` lo escribe en Terrain al arrancar y los puntos del plano ya quedan sobre ese suelo. Las pruebas comprueban que los caminos se suben, que las paredes no, y que fogatas, sitios, cofres y encargos quedan en lo llano. Se prueba en Play que se llega caminando a cada piso y en el simulador de móvil.
  - **Hecho y pendiente:** las Arenas Rojas (2 dic 2026) y el Bosque Sombrío (3 dic 2026) ya son así; las zonas 3 a 5 lo traen desde su plano. Los lados de los caminos tallados también son más empinados que `World.MaxSlope`: a un rellano no se sube por el costado de su camino.
- **Nada de bloques ni líneas rectas a la vista:** todo lo que se ve de una zona tiene que verse natural, no geométrico.
  - **Escenario con modelos:** rocas, árboles, ruinas, carpas, cajas, torres y columnas son modelos (ZoneProps, ClaroProps o Meshy), no bloques de Roblox. Los bloques quedan para lo que de verdad es recto (los muros de una casa o un tablón), y aun así gastados o rotos, no cajas perfectas. Si un modelo no existe todavía, se hace o se pide antes de poner un bloque en su lugar.
  - **Sin cortes rectos en el suelo:** el cambio de material entre subáreas, campos, caminos y orillas se mezcla con un borde irregular de unos 15 a 20 studs (con ruido), nunca en la línea recta del polígono de la subárea.
  - **Caminos en curva:** los caminos siguen curvas suaves entre sus puntos y tienen el borde irregular; no hacen esquinas en cada punto ni son tiras de ancho fijo.
  - **Hecho y pendiente:** las dos primeras zonas ya son así (3 dic 2026): escenario con modelos, borde entre subáreas corrido por ruido y caminos en curva (`World.Curve`). Quedan en bloques lo que es recto de verdad (tablones, cortinas que abren los encargos, la puerta de la mazmorra) y las paredes invisibles que acompañan a un modelo cuya caja no sirve para chocar (el tablero del puente, las salas de los cofres con encargo).
- **Zona cerrada:** de una zona solo se sale por el portal o volviendo a la ciudad (H); no hay borde por donde saltar ni caer. La rodea un anillo continuo de paredes naturales altas (montañas, riscos, glaciares, árboles muertos gigantes, roca volcánica) de 70 studs o más, con las piezas encimadas para que no queden huecos ni se puedan trepar con saltos o esquives. El mar, la lava o el pantano profundo pueden verse por encima de esa pared o desde un lugar alto, pero nunca son el borde que se toca. Detrás va una pared invisible de seguridad que jugando normal no se toca (solo frena a quien encuentre cómo subir), y quien cae por debajo del mapa vuelve a su última fogata (`World.FallLimit`).
- **Lejos de todo:** cada zona queda a más de 1.500 studs de la ciudad y de las otras zonas (`World.ZoneSpacing`, más que el radio de carga del place), así que desde una zona no se ve ni se carga otra.
- **Agua de verdad:** ríos, lagos y charcas son cauces hundidos (unos 4 studs) con agua de Terrain, donde se nada y se va más lento; los arroyos chicos, agua baja de Terrain que se vadea. Nada de agua pintada sobre el suelo. Los mobs, fogatas, cofres y puntos de encargos quedan fuera del agua (salvo un cofre escondido a propósito), y lo comprueba una prueba.
- **Puentes:** van de orilla a orilla, con el tablero casi al nivel del suelo (sin rampas sueltas), barandas y pilares en el agua; el camino llega hasta cada punta.
- **Viaje:** una fogata en la entrada de cada subárea y, en las zonas grandes, más (ver la tabla), para no cruzar todo cada vez que se muere o se entrega un encargo; desde cualquiera se viaja a las ya descubiertas de la zona. H vuelve a la ciudad.
  - **Descubrir:** una fogata queda descubierta al llegar a ella (a menos de 12 studs, lo mismo que la vuelve punto de reaparición), con un aviso "Fogata descubierta: <nombre>". Se guarda en el perfil para siempre (`Campfires`), por cuenta. Cada fogata tiene su nombre (el lugar: Molino de Hilda, Claro de las Luciérnagas...).
  - **Viajar:** junto a una fogata, su botón "Viajar" (E en PC; tocarlo en móvil) abre la lista de las otras fogatas descubiertas de la misma zona; elegir una lleva allí al instante y la deja como punto de reaparición. Es gratis y sin espera, porque ya hay que estar junto a una fogata; no se puede en combate (la lista lo avisa) y no lleva al grupo. Sin otras descubiertas, la lista dice que falta descubrirlas. Entre zonas no se viaja: para eso están H y los portales.
- **Rendimiento:** la zona carga por partes (`StreamingEnabled`), con un presupuesto de piezas por zona y modelos simples para lo que se ve de lejos, para que ande en celulares (topes y medidas en [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md#presupuesto-por-zona)).

**Mapa de cada zona** (norte arriba; el portal llega siempre al pueblo):

#### Bosque Sombrío (1–10)

```
            [Montañas]          [Puerta de la Guarida de Raíz Negra]
   Guarida de Colmillo Gris              |
      (hondonada escondida)     Ruinas del Templo Verde (8–10)
                                 colina con columnas, escalinata (fogata 3),
   Bosque Profundo (4–7)         campamentos goblin en las laderas,
   árbol gigante, telarañas,     Guardianes de Musgo dormidos, aserradero goblin
   cueva de arañas, lago
   neblinoso, claro de las   ~~~~~~~~ río con puente de piedra ~~~~~~~~
   luciérnagas (fogata 2)
                     Claro del Molino (1–3)
          Ogro del Claro ── MOLINO DE HILDA (pueblo, fogata 1, portal) ── campos de trigo
          (claro al suroeste)          huerto            campamento goblin (sureste)
                              [Riscos altos al sur]
```

- **Pueblo:** el Molino de Hilda, con la granja, el huerto, la fogata, el tablón y la Molinera Hilda. La invasión goblin viene del bosque hacia él.
- **Claro del Molino (1–3):** campos abiertos alrededor del pueblo con Lobos Grises neutrales; el campamento goblin que saquea el grano al sureste, en el borde del bosque; el Ogro del Claro en un claro al suroeste. Un río cruza de oeste a este con un puente de piedra.
- **Bosque Profundo (4–7):** al oeste y noroeste, árboles altos y niebla; telarañas entre los troncos, una cueva de arañas, un lago neblinoso y el claro de las luciérnagas con la fogata y la Exploradora Nara. La guarida de Colmillo Gris es una hondonada escondida al fondo noroeste.
- **Ruinas del Templo Verde (8–10):** al noreste, en una colina que se ve desde el molino; escalinata con la fogata y el Ermitaño Tobías, altares, campamentos de chamanes en las laderas, Guardianes de Musgo dormidos entre las columnas y un aserradero goblin en el borde este.
- **Mazmorra:** la puerta de la Guarida de Raíz Negra, al norte detrás de las ruinas, en una grieta con raíces negras.
- **Fogatas (3):** en el Molino de Hilda, en el claro de las luciérnagas y al pie de la escalinata de las ruinas.
- **Hitos:** las aspas del molino, el árbol gigante del bosque y el cristal morado sobre la colina del templo.
- **Bordes:** un anillo de montañas altas: al norte y al oeste, al este donde el río se mete en el cañón y riscos al sur.

#### Arenas Rojas (10–20)

```
   Meseta del Escorpión              [Puerta de la Tumba del Faraón Olvidado]
   (nido del Rey en la cima)                       |
                                    Ciudad Enterrada (18–20)
   Mar de Dunas (14–17)             avenida de columnas (fogata 3), obelisco gigante,
   dunas altas, mojones,            barrios hundidos, sellos de arena
   oasis chico (fogata 2),
   cementerio al borde, esqueleto de camello
                       Oasis de Sal (10–13)
     campos de sal ── OASIS DE SAL (pueblo, pozo, caravana, fogata 1, portal) ── campamento bandido
     (oeste)                       rocas con escorpiones           torre de vigía bandida
                                         escondite de Rashid (cañón al sureste)
                                [Mesetas rojas alrededor]
```

- **Pueblo:** el Oasis de Sal, con el pozo turquesa, las carpas de la caravana, la fogata y el Mercader Idris. La tormenta de arena con bandidos cae sobre la caravana.
- **Oasis de Sal (10–13):** campos de sal al oeste, rocas con Escorpiones de Arena neutrales y arena suelta con Escarabajos; el campamento bandido y su torre de vigía al este; el escondite del Cabecilla Rashid en un cañón al sureste.
- **Mar de Dunas (14–17):** al oeste y norte, dunas que sirven de cobertura contra los ballesteros, mojones de la ruta de caravanas, el oasis chico con la fogata y la Guía Safia, un cementerio con momias en el borde y la Meseta del Escorpión al noroeste: un camino sube a su rellano (dos fuertes de bandidos y ballesteros) y a su cima, con el nido del Escorpión Rey y la vista de toda la zona.
- **Ciudad Enterrada (18–20):** al noreste, en una hondonada de 25 studs: la fogata y la Arqueóloga Neith en el borde, una avenida de columnas que baja al fondo, la plaza del obelisco gigante, barrios con momias y sacerdotes y los sellos de arena.
- **Mazmorra:** la puerta de la Tumba del Faraón Olvidado, al fondo norte de la ciudad.
- **Fogatas (4):** junto al pozo del Oasis, en el oasis chico del Mar de Dunas, en el borde de la hondonada de la Ciudad Enterrada (donde empieza la avenida) y una más en el cementerio del borde, entre las dunas y la ciudad.
- **Hitos:** el obelisco gigante de la Ciudad Enterrada, la Meseta del Escorpión, las palmeras del oasis y la torre de vigía bandida.
- **Bordes:** mesetas rojas altas alrededor, con un cañón al sureste.

#### Picos Helados (20–30)

```
                    [Fortaleza de Escarcha, en la cima norte]
                                     |
   Paso del Viento (24–27)   Cumbre Helada (28–30)
   desfiladero con ventisca,  senderos en espiral hacia arriba,
   puestos de ballesteros,    santuario de los chamanes de escarcha,
   cuevas de hielo azul,      cueva del Yeti Ancestral tras una cascada congelada,
   refugio de montaña         mirador con la aurora
   (fogata 2)
                     Campamento Enano (20–23)
     lago congelado ── CAMPAMENTO ENANO (pueblo, forja, fogata 1, portal) ── mina tomada
     (lobos de hielo)            pinares              por enanos corruptos (este)
                                   puente colgante
                          [Glaciares y precipicios alrededor]
```

- **Pueblo:** el Campamento Enano de los enanos leales, en un valle al sur, con la forja, la fogata y el tablón. La avalancha y los gigantes bajan de la montaña hacia él.
- **Campamento Enano (20–23):** pinares y un lago congelado con Lobos de Hielo neutrales al oeste; la mina tomada por enanos corruptos al este; un puente colgante sobre un barranco.
- **Paso del Viento (24–27):** al oeste y noroeste, un desfiladero ancho con ventisca, puestos de ballesteros enanos, cuevas de hielo azul con Yetis Jóvenes neutrales y un refugio de montaña con la fogata.
- **Cumbre Helada (28–30):** al noreste y arriba, se sube por senderos en espiral; santuario de los chamanes de escarcha, un mirador con la aurora y la cueva del Yeti Ancestral detrás de una cascada congelada.
- **Mazmorra:** la Fortaleza de Escarcha, en la cima norte, que se ve desde toda la zona.
- **Fogatas (4):** en el Campamento Enano, en el refugio de montaña del Paso del Viento, a la entrada de la mina tomada y en el santuario de la Cumbre Helada.
- **Hitos:** la fortaleza en la cima, la aurora sobre la cumbre y la chimenea de la forja enana.
- **Bordes:** glaciares y paredes de roca y hielo; los precipicios quedan dentro, con baranda de roca, y nunca dan al vacío.

#### Pantano Maldito (30–40)

```
   Cabaña de Mor'gana              [Catedral Hundida: la torre asoma del agua]
   (pantano profundo, noroeste)                    |
                                  Cementerio Antiguo (38–40)
   Ciénaga de los Muertos (34–37)  loma bajo la luna roja, mausoleos,
   niebla, árboles muertos,        criptas abiertas (fogata 3)
   islotes unidos por troncos,
   barco hundido, fuegos fatuos (fogata 2 en un islote)
                     Aldea Hundida (30–33)
     juncales ── REFUGIO DEL BARQUERO (pueblo sobre pilotes, fogata 1, portal) ── molino de agua roto
     (sapos)            pasarelas de madera, casas hundidas con ahogados
                           [Pantano profundo alrededor]
```

- **Pueblo:** el Refugio del Barquero, casas sobre pilotes unidas por pasarelas en medio de la Aldea Hundida, con la fogata y el tablón. La Luna de sangre levanta a los muertos alrededor del refugio.
- **Aldea Hundida (30–33):** pasarelas de madera, casas hundidas con Ahogados, juncales con Sapos Gigantes neutrales al oeste y un molino de agua roto al este.
- **Ciénaga de los Muertos (34–37):** al oeste y noroeste, niebla densa, árboles muertos, islotes unidos por troncos, un barco hundido, fuegos fatuos y un islote con la fogata.
- **Cementerio Antiguo (38–40):** al noreste, una loma bajo la luna roja con mausoleos y criptas abiertas; la cabaña de la Bruja Mor'gana está escondida en el pantano profundo del noroeste.
- **Mazmorra:** la Catedral Hundida, al fondo norte; su torre asoma del agua y se ve desde todo el pantano.
- **Fogatas (4):** en el Refugio del Barquero, en el islote de la Ciénaga, al pie de la loma del Cementerio y en el barco hundido.
- **Hitos:** la torre de la catedral, la luna roja y el molino de agua roto.
- **Bordes:** bosque muerto cerrado de árboles gigantes y riscos; el pantano profundo se ve detrás pero no se llega a él.

#### Volcán Infernal (40–50)

```
                       [Guarida del Dragón, dentro del cráter]
                                     |
   Forja Demoníaca (44–47)    Cráter del Dragón (48–50)
   fortaleza con forjas,      borde del cráter, puentes de basalto,
   pozos de lava, cueva       altar de los piromantes,
   fresca (fogata 2)          isla de lava del Señor de Lava
                     Faldas de Ceniza (40–43)
     géiseres ── BASTIÓN DE LA CENIZA (pueblo, fogata 1, portal) ── campos de obsidiana
     (oeste)          ríos de lava con puentes          (elementales de magma)
                           [Mar de lava y acantilados alrededor]
```

- **Pueblo:** el Bastión de la Ceniza, un puesto de la Ciudadela en las faldas del volcán, con la fogata y el tablón. La Erupción hace llover rocas y lava sobre las faldas.
- **Faldas de Ceniza (40–43):** campos de obsidiana con Elementales de Magma neutrales, géiseres al oeste, ríos de lava con puentes de basalto y grupos de Diablillos.
- **Forja Demoníaca (44–47):** al oeste y noroeste, una fortaleza demoníaca con forjas y pozos de lava, Dracónidos Guerreros y Brujos Demoníacos, y una cueva fresca con la fogata.
- **Cráter del Dragón (48–50):** al norte y arriba, el borde del cráter con puentes de basalto, el altar de los Dracónidos Piromantes y la isla de lava del Señor de Lava.
- **Mazmorra:** la Guarida del Dragón, dentro del cráter.
- **Fogatas (5):** en el Bastión de la Ceniza, junto a los géiseres, en la cueva fresca de la Forja Demoníaca, a la mitad de la subida al cráter y en el borde del Cráter del Dragón.
- **Hitos:** el volcán humeante, que se ve desde toda la zona; la fortaleza de la forja y los ríos de lava que brillan de noche.
- **Bordes:** paredes de roca volcánica; el mar de lava se ve por encima o desde el cráter, sin poder caer en él.

### Reglas de dificultad

- Mobs con nivel visible y color: gris (5 o más niveles abajo, sin XP), verde (3 o 4 abajo), amarillo (hasta 2 de diferencia), naranja (3 o 4 arriba), rojo (5 o más niveles arriba). Colores en [GUIA-VISUAL.md](GUIA-VISUAL.md#enemigos).
- Cada sitio de mobs tiene su nivel dentro de la banda de su subárea; la vida y el daño salen de la [curva de poder](#curva-de-poder) y la plantilla del mob, y la XP de un mob común es 15 + 4 × nivel (los datos están en `Data/World` y `Data/Mobs`).
- **Diferencia de nivel:** por cada nivel que el mob te lleva, le haces 7% menos de daño y te hace 7% más; por cada nivel que le llevas, al revés. Cuenta hasta 10 niveles de diferencia. En las mazmorras, los Sellos y el PvP no se aplica.
- **XP según la diferencia** (también en mazmorras): rojo +20%, naranja +10%, amarillo la normal, verde −30% y gris nada.
- Morir en una zona no quita nada: reapareces en la última fogata con 10 segundos de espera.
- Los mobs reaparecen en 30 a 60 segundos; el loot es personal, nadie roba muertes.
- **Actitud:** los mobs hostiles (barra de vida roja) te atacan al verte; los neutrales (barra amarilla) solo cuando les pegas, y con la pasiva Manada se suman los de su especie. En las mazmorras todos son hostiles. Animales, bichos y guardianes dormidos son neutrales, sobre todo al principio de cada zona.
- **Cómo pelea cada mob** (tipo, golpe básico, activas y pasivas, de las 5 zonas) está en el [Bestiario](fichas/mobs/BESTIARIO.md). Los tipos fijan el ritmo del golpe básico: bruto cada 2 s, rápido 1,5 s, pesado 3 s, tirador 2,5 s y lanzador 3 s. No todos tienen activas: muchos son golpe básico y una pasiva.
- **Ataques de los enemigos, al estilo WoW**: el golpe básico no se avisa en el suelo; de cuerpo a cuerpo pega si sigues a su alcance y a distancia (flecha, escupitajo, chispa) el proyectil te sigue (se evita alejándose, rompiendo la línea de visión o controlando al mob, no esquivando). Los hechizos muestran una barra sobre el mob y se cortan con la activa de clase que interrumpe (una por clase: Embestida, Golpe sagrado, Disparo potente, Orbe arcano, Castigo y Explosión de sombra) o congelándolo; cortado, no lanza hechizos durante 4 s. Si la barra termina y sigues a su alcance y a la vista, el hechizo te pega aunque te muevas. La zona roja queda para las mecánicas que se esquivan: golpes grandes de jefes, lluvias en marcas, embestidas y charcos.

### Rangos de los mobs

Los mobs tienen rareza, con el mismo lenguaje de colores que el [equipo](#rarezas). El rango cambia cómo pelea el mob, no solo cuánta vida tiene.

|Rango|Cuándo aparece|Vida|Daño|XP|Qué cambia|Botín|
|---|---|---|---|---|---|---|
|Normal (gris)|La mayoría|×1|×1|×1|Nada|Poco, casi siempre Común|
|Raro (azul)|Al reaparecer, 1 de cada 15|×2|×1,2|×3|1 rasgo|Raro probable|
|Épico (morado)|1 por zona: a los 10 min de abrir el servidor y 15 min después de caer el anterior|×7|×1,4|×8|2 rasgos y un ataque avisado en el suelo|Épico posible, mejores materiales|
|Legendario (naranja)|1 de cada 10 veces, en lugar del Épico, con aviso a toda la zona|×15|×1,6|×20|Pide ayuda siempre, 2 rasgos más, el ataque del Épico y un golpe alrededor que empuja; pide grupo|Épico seguro y los mejores materiales|

- **Rasgos:** se combinan sobre cualquier mob, sin modelos nuevos (`Data/MobRanks`): Veloz (30% más rápido), Escudo (absorbe el 20% de su vida durante 8 s), Pide ayuda (llama a uno de su especie; se interrumpe) y las pasivas Furia, Piel dura, Veneno y Estallido del [Bestiario](fichas/mobs/BESTIARIO.md#pasivas). Manada y Huida no se sortean: las conserva el mob que ya las tiene.
- **Cómo se reconocen:** nombre y borde de la placa del color de su rango, un poco más grandes (×1,15 a ×1,4) y con un aura suave desde Épico. Encima del nombre, la placa dice el rango y los rasgos. El color de dificultad queda solo en el número de nivel.
- **Cuánto castigan** ([medido](fichas/mobs/BESTIARIO.md#medido-en-el-juego-rangos-9-dic-2026) con un Warrior del nivel de la subárea y el set Común): un Raro tarda de 1,4 a 2,6 veces un normal; un Épico, de 25 a 45 s y se gana solo con poca vida; un Legendario solo mata al jugador.
- **Aparte:** los élites (con nombre o de plantilla), los jefes, los ayudantes y los mobs de mazmorra, eventos y tutorial no tienen rango.
- La XP y el botín son personales para todos los que le pegaron.

## Mazmorras y jefes

Hay una mazmorra por zona, para 1 a 4 jugadores, con 3 jefes cada una: 2 intermedios y un jefe final. Normal dura 10 a 15 minutos y difícil 15 a 20.

### Las 5 mazmorras

|   |   |   |   |   |   |   |
|---|---|---|---|---|---|---|
|Mazmorra|Normal desde|Difícil desde|Jefe 1|Jefe 2|Jefe final|Mecánica principal|
|Guarida de Raíz Negra|Nivel 7|Nivel 10|Gruñón el Cazador|Madre Araña|Rey Goblin Krag|Esquivar zonas marcadas en el suelo|
|Tumba del Faraón Olvidado|17|20|Guardián de Arena|Sacerdotisa Momia|Faraón Ankhamon|Romper escudos y cortar curaciones|
|Fortaleza de Escarcha|27|30|Capitán Borin|Gólem de Hielo|Reina de Escarcha|Moverse para no congelarse y romper hielo a aliados|
|Catedral Hundida|37|40|Abominación|Nigromante Vael|El Lich|Matar adds a tiempo y separarse|
|Guarida del Dragón|47|50|Guardián Dracónido|Elemental Primordial|Ignaroth, el Dragón|Fases aéreas, cubrirse del aliento, cambiar de tank|

### Estructura de una mazmorra

Pasillos que llevan a recámaras grandes, una por jefe, y que no son una sola fila (decidido el 5 dic 2026; la Guarida y la Tumba ya son así desde el 6 dic 2026):

- **Pasillos** con mobs comunes, algún élite y una trampa o mecánica del entorno, que llevan a cada recámara.
- **Recámaras de jefe** grandes y cada una con su forma (pilares, desniveles, agua, un puente), porque ahí viven las mecánicas. El jefe no ataca al que se acerca: espera quieto hasta que alguien lo ataca (decidido el 6 dic 2026, para que el grupo se prepare y elija cuándo empezar; vale para todos los jefes, de mazmorra y del mundo, no para sus ayudantes ni los mobs de la sala). Al empezar la pelea, la puerta se cierra detrás del grupo; al matar al jefe se abre la salida: no se sigue sin matar al jefe que toca.
- **2 o 3 jefes menores y el final** al fondo, con 2 o 3 fases que cambian el combate. El primero enseña la mecánica de la mazmorra y los siguientes combinan dos.
- **Rutas no lineales con orden:** desde un salón central salen dos alas, cada una con su jefe menor, en el orden que el grupo quiera; la puerta del jefe final pide haber matado a los de las dos alas.
- **Caminos opcionales:** una sala lateral con un élite, un cofre o un jefe secreto que da algo extra; quien va rápido la salta.
- **Atajos:** al matar a un jefe se abre un paso de vuelta al salón central, para no recorrer lo mismo después de morir.
- Más adelante, variación por partida (qué ala tiene el élite, qué sala opcional está abierta).
- **Aspecto (decidido el 6 dic 2026):** nada de salas de bloques con paredes rectas y suelo plano; las mazmorras se ven como las zonas. Paredes y suelo de Terrain con relieve por datos (como `GroundAt` de las zonas), con desniveles, rampas, puentes y salas hundidas o altas. La Guarida es una cueva de raíces (roca y tierra con curvas, raíces que cruzan, techo bajo en los pasillos y salas altas para los jefes); la Tumba es piedra tallada, con líneas rectas pero muros rotos, arena que entra por las grietas, escalones y desniveles. Se reusan los objetos y la luz ya aprobados.
- **Las recámaras de los jefes ya medidos** mantienen su tamaño y lo que estorba al pelear (pilares, bordes): cambia el aspecto, no el espacio, para no tener que volver a ajustarlos; al terminar cada mazmorra se mide una vez cada jefe y nada más.

### Reglas

- **Normal:** se escala para 1 a 4 jugadores; se puede jugar solo y no exige roles.
- **Difícil:** requiere grupo de 4 con al menos un tank y un sanador recomendados, y un Poder de equipo mínimo. Los jefes tienen una mecánica extra.
- **Buscador de grupo:** cola por rol (tank, sanador, daño) que sale de la especialización, desde el nivel 10, en el tablón (Vigía Sela). Arma 1 tank, 1 sanador y 2 de daño; normal arranca con 4 o, tras 30 s, con 2 o más; difícil pide 4 con tank y sanador (hasta 90 s). Bono de oro (×1,5) y una pieza extra en el cofre para tanks y sanadores cuando faltan en la cola.
- **Muerte:** el jugador reaparece en el último punto de control; si muere todo el grupo, el jefe se reinicia pero los jefes ya derrotados quedan así. Un punto de control se prende al limpiar la sala que lo precede.
- **Entrada:** el líder elige el modo en la puerta de la mazmorra, con todo el grupo cerca; cada uno necesita el nivel y la historia de la zona que abre la puerta. Salir (portal del final o volver a la ciudad) lleva a la ciudad.
- **Abandono:** salir (o desconectarse) de una mazmorra del buscador antes de terminar da 15 minutos de espera para volver a la cola.
- **Loot personal:** cada jugador recibe su propio cofre; nadie pelea por el botín.

### Daño de los jefes

- **Golpe básico sin aviso:** todo jefe tiene, además de sus golpes grandes con zona roja (que se esquivan), un golpe básico cuerpo a cuerpo sobre su objetivo, sin zona roja, como los mobs. Es el daño que el tank aguanta y el sanador cura; sin él, un grupo que esquiva bien no necesita ni tank ni sanador.
- **Cuánto exige (referencia, el Ogro de la Prueba en nivel 50 con equipo Raro de nivel 50):** sin esquivar nada, el tank recibe unos 9% de su vida por segundo (sin curación caería en unos 11 s) y baja hasta el 55-60%; el sanador cura entre 1.000 y 1.500 por segundo, llega a quedarse con un 30% del maná y usa su curación grande (Palabra sagrada, Luz sagrada). Un golpe grande que no se esquiva le quita a uno de tela entre la mitad y dos tercios de la vida (rocas 55%, Pisotón 68%); quedarse en dos seguidos lo mata.
- El Ogro de la Prueba: golpe básico de 12 cada 2,5 s y escala de daño ×4 (`DamageScale`).
- **Jefes de mazmorra:** la referencia vale en difícil, que es la dificultad que pide tank y sanador; en normal no cambian (se juegan de a 1 o 2 sin roles). En difícil cada jefe suma un golpe básico sin zona roja (cuerpo a cuerpo, o un proyectil que sigue al objetivo en los que pelean de lejos: la Madre Araña y la Sacerdotisa Momia) y pega con su propio multiplicador (`HardDamage` en `Data/Mobs`) en vez del ×1,3 del modo; sus ayudantes y lo que deja en el suelo (charcos, cepos) siguen con ×1,3. Con el nivel de la mazmorra (12 en la Guarida, 22 en la Tumba) el sanador todavía no tiene su curación grande, así que el objetivo es más suave que con el ogro: el tank recibe un 5 a 7% de su vida por segundo, baja al 40-70% y el sanador no se queda sin maná en la primera fase.
- **Fallar se paga (difícil):** el daño que no se esquiva (golpe básico, áreas constantes) es fijo y depende del equipo, como premio a mejorar el personaje; el de las mecánicas que se esquivan es un % de la vida máxima de quien lo recibe (un golpe grande, alrededor del 60%), así que fallar dos seguidas mata con cualquier equipo. Para eso las mecánicas tienen que llegar de a dos (una lluvia que vuelve a caer donde está cada uno, un combo): golpes sueltos, aunque sean grandes, el sanador los cura entre uno y otro.
- **Menos predecibles (difícil):** el jefe elige sus ataques con algo de azar en vez de un ciclo fijo, encadena combos (una zona y, al salir, otro ataque hacia donde fuiste), algunos ataques van al sanador, al más lejano o a uno al azar, y en la última fase ataca más seguido (solo lo que pega). Los avisos son un 30 a 40% más cortos que en normal, nunca menos de 0,7 s (latencia de Roblox y móvil). Las zonas obligan a decidir (anillo con centro seguro, cono de media sala, franjas con pasillos, suelo que se achica), no solo son más grandes, y se ven y se oyen imponentes: cada jefe de mazmorra tiene al menos una, en lugar de uno de sus ataques de círculos o rectángulos (`HardAs`) o de más; tienen su aviso entero (no se acorta), su sonido de aviso propio, se encienden durante el aviso con una línea que marca el tiempo, destellan al caer y sacuden la cámara de los que están cerca. Las que caen dos o tres veces (franjas, suelo que se achica) pegan menos por golpe (30 a 45%) que un golpe grande suelto. Normal queda como está, para aprender.
- **Cómo se mide:** con los pilotos de `tools/boss-trial` en dos versiones, uno que no esquiva (peor caso) y otro que esquiva como un jugador normal (reacción de 0,4 a 0,6 s y fallos a veces): el normal sobrevive y el que no esquiva muere.
- **Duración de las peleas (difícil, 3 jugadores del nivel de la mazmorra con tank, sanador y daño y equipo Raro):** los jefes 1 y 2, de 1,5 a 2,5 minutos; el final, de 2,5 a 3,5 minutos con sus fases. Con 4 (dos de daño) un poco menos. La curva de poder ya sube por igual la vida de los jefes y el daño de los jugadores, así que la vida de nivel 1 de los jefes (`MaxHealth`) es parecida en todas las mazmorras (entre 2.500 y 4.500 desde el 6 dic 2026; la Madre Araña, 3.600) y solo cambia con lo que dura cada mecánica (la Sacerdotisa tiene menos porque su vínculo le quita la mitad del daño). Los ayudantes que llama un jefe tienen tope de vivos a la vez y los que salen de una mecánica se van solos al rato: si no, se juntan y la pelea no avanza. Que la última fase ataque más seguido vale para los ataques que pegan, no para llamar ayudantes, curarse ni escudarse. Las mecánicas que dependen de un % de su vida (escudos, cortar una canalización con daño, ayudantes que lo curan) tienen que poder ganarse con ese daño: un escudo de `x`% en `t` s solo se rompe si la pelea pegando sin parar dura menos de `t / x` s, y un ayudante que cura no le devuelve más de lo que le pega el grupo. Los que curan a un jefe son solo los ayudantes de su fase: las auras de curación de los mobs comunes (tótem del Chamán, estandarte) no curan jefes, porque un % de su vida por segundo es mucho y mientras es inmune el grupo no puede devolvérselo.

### Recompensas

|   |   |   |   |
|---|---|---|---|
|Recompensa|Normal|Difícil|Sellos de Eternia|
|XP|Base (mobs y el cofre final, parte de la banda)|×1.5|No aplica (nivel 50)|
|Oro|Base|×2|Según nivel del sello|
|Equipo|Común y Raro, a veces Épico|Raro y Épico, a veces Legendario|Épico y Legendario, poder según el nivel del sello|
|Materiales del herrero|Básicos|Avanzados|Raros|
|Insignias|10|20|30 a 60|
|Apariencia de la mazmorra (set en tela, cuero y placa)|Set base|Set con otro color|Set brillante de temporada|
|Montura del jefe final|No|0,5 a 1,5% ([tabla](#monturas))|2% en sello +10 o más|
|Título|No|"Vencedor de" + mazmorra|"Maestro de Sellos"|

- **Primera victoria del día** en cada mazmorra: XP y oro doble.
- **Insignias:** las da el cofre final y sirven para comprarle a la Vigía Sela la pieza exacta que se busca ([precios](fichas/objetos/OBJETOS.md#únicos-de-jefes)), para que la mala suerte no frustre.

### Sellos de Eternia (endgame, nivel 50)

- Llaves de nivel +2 a +20 que se usan en cualquiera de las 5 mazmorras en versión nivel 50.
- Cada nivel sube la vida y el daño de los enemigos un 8%.
- Hay tiempo límite: terminar a tiempo sube la llave 1 a 3 niveles; fallar la baja 1 nivel.
- **Afijos:** desde +4 uno, desde +7 dos y desde +10 tres; rotan cada semana (por ejemplo, enemigos que explotan al morir, enemigos que se curan entre sí, charcos de fuego).
- **Cofre semanal:** guarda el mejor sello de la semana y deja elegir 1 ítem entre 3.
- **Ranking:** mejores tiempos por mazmorra en el Salón de la fama, y reinicio por temporada.

## Clases y especializaciones

Las 6 clases están desde el lanzamiento y cada una elige 1 de 3 especializaciones en el nivel 10. Hay 2 clases que pueden ser tank, 2 que pueden sanar y todas pueden hacer daño.

### Clases

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Clase|Recurso|Roles posibles|Armas|Armadura|Ataque básico|
|Warrior|Energía|Tank, daño|Espadas, hachas, mazas; escudo|Placa|Combo de 3 golpes cuerpo a cuerpo|
|Paladín|Energía|Tank, sanador, daño|Mazas, espadas, martillos; escudo|Placa|Golpe con maza que carga Luz|
|Ranger|Energía|Daño|Arcos, ballestas|Cuero|Disparo rápido a distancia|
|Mage|Maná|Daño|Bastones, varitas, dagas; libro u orbe|Tela|Proyectil mágico|
|Sacerdote|Maná|Sanador, daño|Bastones, mazas, varitas; libro|Tela|Rayo de luz|
|Brujo|Maná|Daño, soporte|Bastones, dagas, varitas; libro u orbe|Tela|Descarga de sombra|

La Energía se regenera rápido y se gasta en golpes; el Maná es una reserva más grande que se recupera despacio y con pociones. Solo hay estos 2 recursos para que todo sea fácil de entender.

### Las 18 especializaciones

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Clase|Especialización|Rol|Estilo|3 habilidades clave|Definitiva (nivel 50)|
|Warrior|Armas|Daño|Golpes lentos y muy fuertes|Golpe mortal, Ejecutar, Torbellino|Avatar de guerra: más tamaño y daño 10 s|
|Warrior|Furia|Daño|Dos armas, velocidad y frenesí|Sed de sangre, Furia ciega, Salto heroico|Masacre: sin tiempos de espera 6 s y Energía llena|
|Warrior|Guardián|Tank|Escudo, amenaza y bloqueo|Golpe de escudo, Provocar, Muro de escudo|Bastión: el grupo recibe 30% menos daño|
|Paladín|Protección|Tank|Auras y algo de curación propia|Escudo sagrado, Juicio, Aura de devoción|Defensor divino: inmune 4 s y provoca a todos|
|Paladín|Sagrado|Sanador|Sanador cuerpo a cuerpo|Luz sagrada, Imposición de manos, Faro de luz|Amanecer: cura al grupo un 50%|
|Paladín|Castigo|Daño|Melee con daño sagrado|Veredicto, Tormenta divina, Martillo de ira|Ira vengadora: alas, más daño y curación propia|
|Ranger|Tirador|Daño|A distancia, mucho crítico|Disparo apuntado, Ráfaga, Tiro certero|Tormenta de flechas: lluvia masiva que frena|
|Ranger|Bestias|Daño|Mascota que pelea a su lado|Llamar bestia, Furia salvaje, Orden de ataque|Estampida: 6 bestias cargan|
|Ranger|Trampero|Daño y control|Trampas, venenos, control|Trampa de hielo, Bomba de veneno, Red|Campo minado|
|Mage|Fuego|Daño|Daño en área y quemaduras|Bola de fuego, Lluvia de meteoros, Muro de llamas|Fénix: revive una vez por combate|
|Mage|Escarcha|Daño|Daño constante que ralentiza y congela|Lanza de hielo, Nova helada, Ventisca|Era glacial: congela a todos 3 s|
|Mage|Arcano|Daño|Daño muy alto que crece mientras más maná gastas|Explosión arcana, Misiles arcanos, Poder arcano|Singularidad: atrae y daña a todos|
|Sacerdote|Luz|Sanador|Curación directa y en área|Curación, Círculo de sanación, Renovar|Himno divino: curación masiva|
|Sacerdote|Disciplina|Sanador|Escudos y curar haciendo daño|Escudo de luz, Expiación, Castigo|Barrera: el grupo recibe 40% menos daño|
|Sacerdote|Sombra|Daño|Daño en el tiempo y robo de vida|Dolor sombrío, Tortura mental, Forma de sombra|Vacío: daño enorme y cura al grupo|
|Brujo|Maldiciones|Daño y soporte|Debilita a los jefes, daño en el tiempo|Maldición de debilidad, Semilla de corrupción, Cosecha de almas (mejora Corrupción y Drenar vida)|Plaga: extiende las maldiciones por el área|
|Brujo|Invocación|Daño|Ejército de demonios|Invocar diablillo, Invocar guardián, Ofrenda|Demonio colosal 15 s|
|Brujo|Caos|Daño|Daño explosivo con fuego oscuro|Descarga del caos, Lluvia de fuego, Inmolar|Cataclismo: gran explosión en área|

### Reglas de especialización

- Se elige en el nivel 10 con el Maestro Oren, en el salón de clases de la Ciudadela (marcador "!" sobre su cabeza hasta elegirla); más adelante, con una misión corta del entrenador de clase.
- Se puede cambiar gratis en la ciudad, fuera de combate (5 s sin hacer ni recibir daño) y fuera de mazmorras. Cada especialización guarda sus propios puntos, así que cambiar no obliga a repartirlos de nuevo.
- El equipo sirve para todas las especializaciones de la clase; no hay que farmear otro set.
- **Amenaza (aggro):** los tanks generan 3 veces más amenaza; los jefes atacan a quien tenga más amenaza, salvo en mecánicas especiales. El daño da 1 de amenaza por punto y curar a alguien que pelea con el enemigo, 0,5 por punto curado; para quitarle el objetivo a otro hay que superarlo en un 10% cuerpo a cuerpo (a 8 studs o menos del borde del enemigo) y en un 30% a distancia, como en WoW. Cuentan como tanks las especializaciones de tank (Guardián y Protección); antes del nivel 10, sin especialización, Warrior y Paladín.

## Niveles y habilidades

El nivel máximo es 50 y llegar toma de 20 a 25 horas de juego. Cada especialización tiene 6 habilidades activas, 4 pasivas y una definitiva, y desde el nivel 10 cada nivel da 1 punto para subirlas.

### Curva de poder

Una sola curva para todos, al estilo WoW: **cada nivel multiplica por 1,08** (compuesto) el daño, la curación, los escudos y la vida del jugador, y la vida y el daño de los mobs. En el nivel 50 es unas 43 veces el nivel 1. Así un mob de tu nivel se siente igual en el 5 que en el 45, y subir se nota en los números.

Cada mob sale de **curva de su nivel × plantilla de su tipo** (débil, normal, resistente, élite, jefe), no de números puestos a mano para cada uno. Metas contra un mob de tu nivel, con equipo Común de tu nivel:

|Mob|Cuánto tarda en morir|Peligro|
|---|---|---|
|Normal|8 a 12 s|Tarda 40 s o más en matarte|
|Élite con nombre|45 a 60 s|Peligroso en solitario|

En `Data/Mobs` todos los números son de nivel 1. Los jefes llevan su propia vida y daño, sin plantilla. Las plantillas y lo medido están en [niveles.md](fichas/niveles.md#plantillas-de-mob-nivel-1).

### Curva de XP

XP para pasar del nivel n al siguiente = XP de un mob común de ese nivel (15 + 4 × n) × los mobs que cuesta ese nivel (20 + 4,1 × (n − 1)): 20 mobs al principio y unos 217 al final, redondeado. Los encargos y las mazmorras dan la mayor parte (cerca del 60%), así que matando solo mobs se avanza, pero más lento. Es como WoW, pero bastante más rápido.

**Los mobs por nivel salen de medir en el juego** cuánto se tarda de un mob al siguiente (unos 15 s; se toman 18 para un jugador de verdad, [medición](fichas/niveles.md#medido-en-el-juego-la-vuelta-por-mob-6-dic-2026)): matando solo mobs, cada banda dura un 25% más que su meta (unas 29 horas hasta el 50), y quien hace también encargos y mazmorras llega en la meta. Van en un solo lugar del código, y la XP de encargos y mazmorras se define como parte de la XP de su banda, para que un cambio no obligue a rehacerlas.

**Parte de cada banda (desde el 6 dic 2026, `Progression.ShareXp`):** historia 16% (2,5 / 3,5 / 4,5 / 5,5% en las zonas 2 a 5; en el Bosque 1,5 / 3 / 5 / 6,5%), encargos 24% (por subárea, más los de adentro), el cofre final de la mazmorra 6% en la Guarida y 7% en las demás (×1,5 en difícil; la primera victoria del día duplica toda la XP de la partida) y el cofre del evento 1 / 2 / 3% en bronce, plata y oro. Con una pasada de la mazmorra y 2 eventos en plata da un 58 a 59% de la banda; el resto sale de los mobs (los de los encargos y el élite incluidos). Los números de cada zona están en su ficha.

La XP de un mob es personal: cada jugador que le hizo daño recibe la XP completa (campo `XP` de cada mob), sin repartirla. La XP cambia con el color del mob ([reglas](#reglas-de-dificultad)), y los ayudantes que llama un jefe tampoco dan.

|   |   |   |   |
|---|---|---|---|
|Banda|Zona|Tiempo aproximado|De dónde sale la XP|
|1–10|Bosque Sombrío|1,5 horas|Tutorial, encargos, historia, primera mazmorra|
|10–20|Arenas Rojas|3 horas|Encargos, mazmorra, eventos|
|20–30|Picos Helados|4,5 horas|Mazmorra, encargos, PvP (desde el 20)|
|30–40|Pantano Maldito|6 horas|Mazmorra, eventos, PvP|
|40–50|Volcán Infernal|8 horas|Mazmorra, PvP, eventos|

### Desbloqueo de habilidades

|   |   |
|---|---|
|Nivel|Qué se desbloquea|
|1|Ataque básico, esquivar, habilidad de clase 1|
|3|Habilidad de clase 2|
|6|Habilidad de clase 3|
|10|Especialización y su habilidad 1, primer punto|
|15|Pasiva 1|
|20|Habilidad de especialización 2|
|25|Pasiva 2|
|30|Habilidad de especialización 3|
|35|Pasiva 3|
|40|Pasiva 4|
|50|Definitiva|

### Puntos

- **Puntos totales:** 41 (1 por nivel del 10 al 50).
- **Activas:** empiezan en rango 1 al desbloquearse y suben hasta el 5; cada rango sube el daño o la curación un 10% y en el rango 5 añade un efecto (por ejemplo, Bola de fuego deja el suelo ardiendo).
- **Pasivas:** rango 0 a 5; se desbloquean en rango 0 y cada rango cuesta 1 punto. Cada rango da una quinta parte del efecto, así que el número que dice cada pasiva es el del rango 5 (Pirómano: 2% por rango, 10% en el 5).
- **Definitiva:** rango 1 a 3; cada rango sube su efecto un 10%, igual que las activas.
- **Escudos:** lo que absorben sube con el rango como la curación.
- **Costo de subir todo:** 46 puntos (24 en activas, 20 en pasivas y 2 en la definitiva), así que siempre hay que elegir qué dejar sin maximizar.
- **Reiniciar puntos:** gratis en la ciudad, fuera de combate. Subir un rango se puede en cualquier momento.

### Cómo funcionan las habilidades

Hay 3 tipos de habilidad, además del ataque básico:

|   |   |   |   |
|---|---|---|---|
|Tipo|Cómo se usa|Cuántas tiene cada especialización|Reglas|
|Activa|Se aprieta un botón. Gasta Energía o Maná y después tiene un tiempo de espera (cooldown).|6: 3 de clase y 3 de especialización|Entre una activa y otra hay 0,5 s de espera para que no se lancen todas a la vez.|
|Pasiva|No se aprieta. Siempre está encendida y cambia cómo funcionan las activas.|4|Se ven en la pantalla de habilidades, no ocupan botón en la barra.|
|Definitiva|Se aprieta cuando su barra está llena.|1|La barra se llena al hacer daño, curar o recibir golpes. Contra un jefe se llena 1 o 2 veces por pelea.|

El ataque básico no gasta recurso ni tiene espera: con Energía la genera y con Maná recupera un poco. Las 3 habilidades de clase son las mismas para las 3 especializaciones; lo que cambia de una rama a otra son las otras 3 activas, las 4 pasivas y la definitiva.

#### Hechizos con carga

Casi todo es instantáneo, porque el combate pide moverse y esquivar las zonas rojas, y en móvil quedarse quieto se siente lento. Algunos hechizos grandes llevan una carga corta para darles peso y un riesgo a cambio de más daño o curación.

- **Carga:** de 0,5 a 1,5 s. El hechizo sale solo al terminar, hacia el objetivo fijado.
- **Canalizado:** el efecto ocurre mientras dura (de 1,5 a 3 s). Se puede cortar antes y se pierde lo que faltaba.
- **Moverse:** mientras se carga o se canaliza, el personaje se mueve al 50% de su velocidad.
- **Quieto en los más grandes:** Ventisca y las invocaciones de 1,5 s (Llamar bestia, Invocar diablillo e Invocar guardián) frenan al personaje, y moverse las corta. Si se lanzan corriendo no se cortan: solo al soltar el movimiento y volver a moverse, para no perderlas en móvil con el pulgar en el joystick.
- **Esquivar cancela.** Una carga cancelada no gasta recurso ni empieza la espera. Un canalizado se cobra al empezar, así que cortarlo pierde lo que faltaba.
- **El objetivo cuenta:** si el objetivo fijado muere o se sale de alcance durante la carga, se cancela sin gastar nada.
- **Recibir daño no interrumpe** las cargas de los jugadores. Los hechizos de los enemigos se cortan con las activas que interrumpen (ver [Reglas de dificultad](#reglas-de-dificultad)).
- **Pagan el riesgo:** pegan o curan bastante más que una instantánea del mismo costo. El número exacto se ajusta en la Fase 2 con el muñeco.
- **Se ve:** barra de carga sobre el personaje y sobre el botón, y un brillo que los demás también ven (en PvP se puede anticipar).
- **Nunca llevan carga:** el ataque básico, las 3 habilidades de clase (así los niveles 1 a 9 son simples), los desplazamientos, las defensivas, las de tank y las definitivas.

|   |   |   |
|---|---|---|
|Clase|Especialización|Hechizos con carga|
|Warrior|Todas|Ninguno|
|Paladín|Sagrado|Luz sagrada (carga 1 s): la curación grande a un aliado|
|Paladín|Protección y Castigo|Ninguno|
|Ranger|Tirador|Disparo apuntado (carga 1 s)|
|Ranger|Bestias|Llamar bestia (carga 1,5 s, quieto)|
|Ranger|Trampero|Ninguno|
|Mage|Fuego|Bola de fuego (carga 1 s)|
|Mage|Escarcha|Ventisca (canalizado 3 s, quieto)|
|Mage|Arcano|Explosión arcana (carga 0,75 s) y Misiles arcanos (canalizado 1,5 s)|
|Sacerdote|Luz|Círculo de sanación (carga 1 s)|
|Sacerdote|Disciplina|Ninguno: es el sanador que cura mientras se mueve|
|Sacerdote|Sombra|Tortura mental (canalizado 2 s)|
|Brujo|Maldiciones|Ninguno: aplica daño en el tiempo y sigue moviéndose|
|Brujo|Invocación|Invocar diablillo e Invocar guardián (carga 1,5 s, quieto)|
|Brujo|Caos|Descarga del caos (carga 1 s)|

Así cada clase de tela tiene ramas con carga y ramas más móviles, y quien prefiera no cargar tiene una opción en el Sacerdote (Disciplina) y en el Brujo (Maldiciones).

#### Ejemplo: Mage de Fuego en nivel 50

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|1|Orbe arcano|Activa de clase|Lanza un orbe que atraviesa a todos los enemigos en línea.|10|6 s|
|3|Parpadeo|Activa de clase|Teletransporte de 10 m hacia adelante.|10|12 s|
|6|Barrera de maná|Activa de clase|Escudo que absorbe daño igual al 20% de tu vida durante 6 s.|20|25 s|
|10|Bola de fuego|Activa de Fuego|Carga 1 s y lanza una bola que explota al impactar y deja al enemigo ardiendo 4 s.|14|3 s|
|15|Ignición|Pasiva|Los críticos dejan al enemigo ardiendo 4 s más.|—|—|
|20|Muro de llamas|Activa de Fuego|Muro de 8 m que quema a quien lo cruce durante 6 s.|20|15 s|
|25|Calor creciente|Pasiva|Cada Bola de fuego que acierta da +5% de crítico, hasta 5 veces. Se reinicia al hacer un crítico.|—|—|
|30|Lluvia de meteoros|Activa de Fuego|3 meteoros caen en un área después de 1 s.|30|20 s|
|35|Piel de brasas|Pasiva|Quien te golpea cuerpo a cuerpo se quema.|—|—|
|40|Pirómano|Pasiva|Los enemigos que están ardiendo reciben 10% más de tu daño.|—|—|
|50|Fénix|Definitiva|Durante 10 s te conviertes en fénix: más daño y vuelo corto. Si mueres en esos 10 s, revives con 50% de vida (una vez por combate).|Barra llena|—|

**Cómo se juega en una pelea:**

1. Pones el Muro de llamas entre tú y el grupo de enemigos.
2. Lanzas Bola de fuego una y otra vez, moviéndote despacio mientras carga y esquivando si viene un golpe (esquivar cancela la carga sin gastar maná). Cada acierto sube Calor creciente hasta que sale un crítico, y ese crítico, gracias a Ignición, deja al enemigo ardiendo más tiempo.
3. Con los enemigos juntos y ardiendo (Pirómano les suma 10% de daño), tiras la Lluvia de meteoros.
4. Mientras esperas los cooldowns, usas el ataque básico para recuperar maná.
5. Si algo se te acerca, Parpadeo para alejarte o Barrera de maná si no alcanzas a escapar.
6. Cuando la barra de definitiva se llena en el jefe, activas Fénix.

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Orbe arcano|Más ancho (5 en vez de 3 a cada lado)|
|Parpadeo|Un tercio más lejos (unos 13 m en vez de 10)|
|Barrera de maná|Absorbe el 30% de la vida en vez del 20%|
|Bola de fuego|Deja el suelo ardiendo 3 s donde explota|
|Muro de llamas|Dura 9 s en vez de 6|
|Lluvia de meteoros|Caen 4 meteoros en vez de 3|

Lluvia de meteoros es también la definitiva provisoria del Mage hasta el nivel 50. En Fuego, desde que se desbloquea como activa (nivel 30), deja de estar en el espacio de la definitiva para no repetirse.

**Cómo podría repartir sus 41 puntos:**

- Bola de fuego, Lluvia de meteoros, Muro de llamas y Orbe arcano al rango 5: 16 puntos.
- Parpadeo al rango 3 y Barrera de maná al rango 2: 3 puntos.
- Las 4 pasivas al rango 5: 20 puntos.
- Fénix al rango 3: 2 puntos.
- Total: 41. Parpadeo y Barrera quedan sin maximizar. Otro jugador podría subir la Barrera y dejar el Orbe más bajo para aguantar más.

Las habilidades de clase del Warrior son Tajo (golpe amplio a todos los enemigos al frente), Grito de batalla (más daño por unos segundos y Energía al instante) y Embestida (carga hasta un enemigo y lo golpea).

Las de las otras clases (las 3 primeras, iguales para sus 3 especializaciones):

|   |   |   |   |
|---|---|---|---|
|Clase|Nivel 1|Nivel 3|Nivel 6|
|Paladín|Golpe sagrado: golpe fuerte con luz sobre el objetivo|Consagración: suelo sagrado que daña alrededor durante 6 s|Luz sanadora: cura 25% de vida a uno mismo y aliados cercanos|
|Ranger|Disparo potente: flecha tensada que hace mucho daño|Lluvia de flechas: área en el objetivo con 3 pulsos|Retirada: salto hacia atrás|
|Mage|Orbe arcano|Parpadeo|Barrera de maná (en el prototipo se prueba Bola de fuego en su lugar)|
|Sacerdote|Castigo: luz que cae sobre el objetivo|Curación: cura 30% a uno mismo y aliados cercanos|Nova sagrada: daña alrededor y cura un poco al grupo|
|Brujo|Corrupción: daño en el tiempo|Drenar vida: daño en el tiempo que cura al que lo lanza|Explosión de sombra: área en el objetivo|

Las otras 2 ramas del Mage usan las mismas 3 habilidades de clase y cambian el resto.

**Mage de Escarcha:** daño constante que ralentiza y congela, con pasivas que pegan más a enemigos con frío.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Lanza de hielo|Activa|Fragmento rápido que ralentiza 30% durante 3 s.|9|2 s|
|15|Fragmentar|Pasiva|La Lanza de hielo tiene +50% de crítico contra congelados.|—|—|
|20|Nova helada|Activa|Daña alrededor y congela 3 s.|25|18 s|
|25|Frío cortante|Pasiva|Los enemigos ralentizados o congelados reciben 10% más de tu daño.|—|—|
|30|Ventisca|Activa|Canalizado de 3 s: 6 pulsos de hielo en un área que dañan y ralentizan 50%.|25|12 s|
|35|Armadura de escarcha|Pasiva|Quien te golpea cuerpo a cuerpo queda 30% más lento durante 3 s.|—|—|
|40|Congelación|Pasiva|Cada Lanza de hielo a un enemigo ralentizado tiene 20% de congelarlo 1,5 s.|—|—|
|50|Era glacial|Definitiva|Daña y congela 3 s a todos alrededor.|Barra llena|—|

**Mage Arcano:** daño muy alto que crece mientras más maná gastas. Cada Explosión arcana suma una carga arcana (hasta 4): +25% de daño y +50% de costo por carga; las cargas se pierden a los 10 s sin sumar otra y los Misiles las gastan pegando más por cada una. Se ven como 4 rombos encima de la barra de carga.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Explosión arcana|Activa|Carga 0,75 s; suma una carga arcana.|10 (+50% por carga)|—|
|15|Claridad|Pasiva|Cada Explosión tiene 20% de dejar gratis los próximos Misiles.|—|—|
|20|Misiles arcanos|Activa|Canalizado de 1,5 s: 5 misiles al objetivo que gastan las cargas.|15|4 s|
|25|Oleada arcana|Pasiva|Cada carga arcana da +5% de crítico a todos tus hechizos.|—|—|
|30|Poder arcano|Activa|30% más de daño durante 10 s.|20|45 s|
|35|Desplazamiento|Pasiva|El Parpadeo deja un escudo del 10% de la vida durante 4 s.|—|—|
|40|Maestría arcana|Pasiva|Cada carga que gastan los Misiles devuelve 2,5% del maná.|—|—|
|50|Singularidad|Definitiva|Grieta que durante 2 s atrae a los enemigos a su centro y los daña.|Barra llena|—|

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Lanza de hielo|Estalla y golpea también a los enemigos cercanos|
|Nova helada|Congela 4 s en vez de 3|
|Ventisca|Área más grande|
|Explosión arcana|Carga en 0,5 s en vez de 0,75|
|Misiles arcanos|6 misiles en vez de 5|
|Poder arcano|Dura 14 s en vez de 10|

**Maná del Mage (Fase 3):** en una pelea larga, Fuego y Escarcha gastaban casi el doble del maná que recuperan (2% por segundo y 3 por cada ataque básico). Contra el muñeco no se notaba porque el Intelecto duplica el maná máximo en nivel 50 y la pelea termina antes de vaciarlo, pero empezando sin maná (lo que se ve en un jefe largo o en nivel bajo, con 150 de maná) pasaban un 34% y un 38% del tiempo con una activa lista que no podían pagar. Bajaron los costos: Orbe arcano de 15 a 10, Bola de fuego de 20 a 14, Muro de llamas de 30 a 20, Lluvia de meteoros de 40 a 30, Lanza de hielo de 12 a 9 y Ventisca de 35 a 25. Para que no cambie su tiempo contra el muñeco bajó también su daño: Bola de fuego de 70 a 57 (quemadura de 4 a 3 por segundo), Muro de llamas de 8 a 7 por pulso, Lluvia de meteoros de 55 a 45, Lanza de hielo de 52 a 45 y Ventisca de 25 a 22 por pulso. Medido con `tools/dummy` (2 corridas con maná lleno y 1 desde cero): Fuego tarda 68,7 s (antes 66,7) y Escarcha 70,5 s (antes 71,1); desde cero, sin maná un 13% y un 14% del tiempo. Arcano no cambia: sus cargas ya regulan el gasto (9% desde cero, 72,8 s).

**Control sobre enemigos:** ralentizado se mueve más lento; congelado no se mueve ni empieza ataques (el que ya estaba cargando sale igual). Los jefes se congelan un tercio del tiempo y después quedan 10 s inmunes al congelamiento, para que no se los pueda tener quietos encadenando congelamientos; la Singularidad no los mueve.

#### Warrior: sus 3 ramas

Las 3 usan las mismas habilidades de clase (Tajo, Grito de batalla y Embestida) y la Energía que genera el combo (5 por golpe). Ninguna tiene hechizos con carga.

**Warrior de Armas:** golpes lentos y muy fuertes. La "Carga" de la tabla ya es la Embestida de clase, así que su lugar lo ocupa Ejecutar; el Torbellino deja de ser la definitiva provisoria y pasa a ser su activa del nivel 30 (como la Lluvia de meteoros en Fuego).

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Golpe mortal|Activa|Golpe muy fuerte al objetivo.|30|6 s|
|15|Heridas profundas|Pasiva|Tus críticos dejan al enemigo sangrando: 3 pulsos de 8 de daño.|—|—|
|20|Ejecutar|Activa|Golpe que hace 2,5 veces el daño a enemigos con menos del 20% de vida.|20|4 s|
|25|Golpe aplastante|Pasiva|El tercer golpe del combo hace 30% más daño.|—|—|
|30|Torbellino|Activa|4 giros que dañan a todos alrededor.|30|25 s|
|35|Precisión|Pasiva|Golpe mortal y Ejecutar tienen +20% de crítico.|—|—|
|40|Táctico|Pasiva|Cada crítico te da 5 de Energía.|—|—|
|50|Avatar de guerra|Definitiva|Durante 10 s eres un 25% más grande y haces 30% más daño.|Barra llena|—|

**Warrior de Furia:** velocidad, críticos y frenesí. Los críticos lo enfurecen y casi todo gira alrededor de eso.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Sed de sangre|Activa|Golpe rápido que te cura el 20% del daño que hace.|20|4 s|
|15|Enfurecer|Pasiva|Tus críticos te enfurecen: +10% de daño durante 4 s.|—|—|
|20|Furia ciega|Activa|+25% de crítico durante 10 s.|0|45 s|
|25|Frenesí|Pasiva|El ataque básico es 15% más rápido.|—|—|
|30|Salto heroico|Activa|Salta hasta el objetivo (hasta 30 studs) y al caer daña a todos a su alrededor.|15|18 s|
|35|Sed insaciable|Pasiva|Con menos de la mitad de la vida, Sed de sangre te cura el doble.|—|—|
|40|Implacable|Pasiva|Enfurecido, el ataque básico genera 50% más Energía.|—|—|
|50|Masacre|Definitiva|Durante 6 s las activas no tienen espera propia (la global sigue) y la Energía se llena.|Barra llena|—|

**Warrior Guardián (tank):** escudo, amenaza y bloqueo. Genera el triple de amenaza como todo tank y Golpe de escudo la triplica otra vez.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Provocar|Activa|El enemigo pasa a atacarte: quedas con más amenaza que nadie, lo justo para que otro tenga que superarte por el margen de cambio (10%). Llega en el 10 para recuperar al jefe si quedas sin pegar (enraizado, arrastrado).|0|8 s|
|15|Bloqueo|Pasiva|20% de bloquear un golpe: ese golpe hace la mitad de daño.|—|—|
|20|Golpe de escudo|Activa|Golpe con el escudo que genera 3 veces más amenaza.|15|5 s|
|25|Piel de hierro|Pasiva|Recibes 10% menos daño.|—|—|
|30|Muro de escudo|Activa|Recibes 40% menos daño durante 8 s.|0|40 s|
|35|Revancha|Pasiva|Cada golpe bloqueado te da 10 de Energía.|—|—|
|40|Muro inquebrantable|Pasiva|Muro de escudo además te cura el 20% de la vida.|—|—|
|50|Bastión|Definitiva|Durante 8 s tú y los aliados a menos de 25 studs reciben 30% menos daño.|Barra llena|—|

Las reducciones de daño se multiplican entre sí (Piel de hierro con Muro de escudo: 0,9 × 0,6) y se aplican antes del escudo de la Barrera de maná. El rango sube un 10% el crítico de Furia ciega y la reducción del Muro de escudo y del Bastión, igual que el daño.

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Golpe mortal|Deja al enemigo sangrando 6 s|
|Ejecutar|Pega más con menos del 30% de vida en vez del 20%|
|Torbellino|5 giros en vez de 4|
|Sed de sangre|Cura el 30% del daño|
|Furia ciega|Dura 14 s|
|Salto heroico|Área más grande|
|Golpe de escudo|Golpea también a los enemigos cercanos|
|Provocar|Provoca también a los enemigos cercanos al objetivo|
|Muro de escudo|Dura 12 s|

**Ajuste con el muñeco (Fase 2):** con los números de la Fase 0, solo el kit de clase del Warrior (combo, Tajo y Grito) mataba al muñeco de nivel 50 en 65 s, casi como un Mage completo (unos 72 s), y con sus ramas Armas tardaba 33 s y Furia 43 s. Se bajó el Warrior para igualarlo al Mage: el combo pasó de 12, 12 y 22 a 6, 6 y 12, la Energía por golpe de 8 a 5 y el Tajo de 30 a 20.

**Cerca y lejos (4 dic 2026):** quien pelea de cerca se arriesga más, así que pega más. El combo del Warrior subió a 8, 8 y 16, y los básicos a distancia bajaron (Ranger 5,5; Mage y Brujo 6,5; el Sacerdote sigue en 6): pegan por segundo algo más de la mitad que el combo. El daño de los de lejos sale de sus habilidades.

**Con las stats nuevas (4 dic 2026):** a nivel 50 se hacen unos 4.000 de daño por segundo (el daño crece con la curva de poder y el equipo), así que el muñeco sube a 280.000 de vida y la barra de definitiva cuenta los puntos en proporción (los 1.500 de nivel 1 crecen con la curva de poder; sin eso se llenaba en un segundo). Medido con equipo Raro de nivel 50, dos corridas en las ramas que se tocaron: Castigo pegaba un 25% sobre el promedio y bajó (Veredicto de 75 a 50, Martillo de ira de 65 a 45, Tormenta divina de 45 a 40); también bajaron Arcano (Explosión arcana de 30 a 27, Misiles de 16 a 14 por misil) y Furia (Sed de sangre de 38 a 34, Frenesí de 20% a 15%). Subieron Trampero (Bomba de veneno de 15 a 22 por pulso, Trampa de hielo de 40 a 65, Red de 30 a 45, Flechas envenenadas de 4 a 6 por segundo), Bestias (mordida de 9 a 11, Orden de ataque de 36 a 46), Invocación (diablillo de 7 a 10, guardián de 11 a 15), Maldiciones (Maldición de debilidad de 5 a 7 por segundo, Semilla de 40 a 70 y 50 alrededor, Malignidad de 30% a 40%) y Sombra (Tortura mental de 22 a 24). Las 13 de daño quedan entre −7% y +6% de los 70 s de promedio, con las tres de cuerpo a cuerpo arriba; los tanks, a ±2% de 98 s, y los sanadores, de −7% a +5% de 133 s.

#### Paladín: sus 3 ramas

Las 3 usan las mismas habilidades de clase (Golpe sagrado, Consagración y Luz sanadora) y la Energía que carga la maza (10 por golpe). Solo Sagrado tiene un hechizo con carga (Luz sagrada). Para curar no hace falta elegir aliado: las curaciones de una sola persona van al aliado elegido en el marco de grupo si está a menos de 30 studs y, si no hay ninguno, al más herido a menos de 30 studs (o a uno mismo).

**Paladín de Protección (tank):** auras, amenaza y algo de curación propia. La Consagración de la tabla ya es activa de clase, así que la rama la mejora con Suelo bendito y su lugar lo ocupa Aura de devoción.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Escudo sagrado|Activa|Lanza el escudo al objetivo (hasta 30 studs); genera 3 veces más amenaza.|20|8 s|
|15|Suelo bendito|Pasiva|Dentro de tu Consagración recibes 10% menos daño.|—|—|
|20|Juicio|Activa|Luz sobre el objetivo a distancia que te cura la mitad del daño.|15|6 s|
|25|Escudo de fe|Pasiva|Escudo sagrado te da un escudo del 10% de tu vida durante 6 s.|—|—|
|30|Aura de devoción|Activa|Durante 10 s tú y los aliados a menos de 20 studs reciben 20% menos daño.|0|30 s|
|35|Fe inquebrantable|Pasiva|Con menos del 35% de vida recibes 20% menos daño.|—|—|
|40|Mano justa|Pasiva|Cada golpe del combo te cura el 1% de la vida.|—|—|
|50|Defensor divino|Definitiva|Durante 4 s no recibes daño y todos los enemigos a menos de 20 studs pasan a atacarte.|Barra llena|—|

**Paladín Sagrado (sanador):** sanador cuerpo a cuerpo: pega con la maza para cargar Energía y la gasta en curar.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Luz sagrada|Activa|Carga 1 s y cura al aliado más herido un 35% de su vida.|20|2 s|
|15|Infusión de luz|Pasiva|Golpe sagrado deja sin carga la próxima Luz sagrada.|—|—|
|20|Faro de luz|Activa|Durante 15 s haces 35% más daño y el 60% de tu daño cura al aliado más herido.|10|20 s|
|25|Luz radiante|Pasiva|Tus curaciones son 15% más fuertes.|—|—|
|30|Imposición de manos|Activa|Cura por completo al aliado más herido.|0|90 s|
|35|Juicio de luz|Pasiva|Cada golpe del combo cura al aliado más herido el 2% de su vida.|—|—|
|40|Sabiduría|Pasiva|Cada Luz sagrada te devuelve 10 de Energía.|—|—|
|50|Amanecer|Definitiva|Te cura a ti y a los aliados a menos de 30 studs un 50% de la vida.|Barra llena|—|

**Paladín de Castigo (daño):** golpes sagrados cuerpo a cuerpo, con algo de curación propia.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Veredicto|Activa|Golpe sagrado muy fuerte al objetivo.|25|4 s|
|15|Sello de rectitud|Pasiva|El combo hace 20% más daño.|—|—|
|20|Tormenta divina|Activa|Giro que daña a todos alrededor y te cura el 20% del daño.|25|8 s|
|25|Arte de la guerra|Pasiva|Cada golpe del combo tiene 20% de dejar gratis el próximo Veredicto.|—|—|
|30|Martillo de ira|Activa|Martillo de luz a distancia (30 studs) que hace el doble a enemigos con menos del 35% de vida.|15|10 s|
|35|Fervor|Pasiva|Cada Veredicto te da 10% más de daño durante 5 s.|—|—|
|40|Luz del cruzado|Pasiva|Tus críticos te curan el 3% de la vida.|—|—|
|50|Ira vengadora|Definitiva|Durante 12 s te salen alas de luz, haces 30% más de daño y te curas el 20% del daño que haces.|Barra llena|—|

Las reducciones del Aura de devoción, Suelo bendito y Fe inquebrantable se multiplican con las demás, como las del Warrior. Arte de la guerra e Infusión de luz se ven en la barra: el botón de Veredicto queda usable sin Energía y la Luz sagrada sale al apretar.

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Escudo sagrado|Golpea también a los enemigos cercanos|
|Juicio|Cura el 75% del daño|
|Aura de devoción|Dura 14 s|
|Luz sagrada|Carga en 0,75 s|
|Faro de luz|Dura 20 s|
|Imposición de manos|Además deja un escudo del 28% de la vida durante 8 s (el 20% de los datos, por el bono de rango)|
|Veredicto|Golpea también a los enemigos cercanos|
|Tormenta divina|Área más grande|
|Martillo de ira|El doble de daño con menos del 50% de vida|

**Ajuste con el muñeco (Fase 2):** el combo del Paladín de la Fase 0 (15 y 24) era mucho más fuerte que el disparo del Mage. Bajó a 8 y 12, y Golpe sagrado de 40 a 25. La Energía por golpe se queda en 10, el doble que el Warrior: el Paladín no tiene un Grito de batalla que dé Energía gratis, y con menos (se probó con 6, 7 y 8) Castigo pasaba la mitad del tiempo sin poder usar Veredicto. Con rangos a medias, 3 pasivas en rango 5 y 3 corridas por rama:

- Castigo tarda 69 s, contra unos 72 s de promedio de las 6 ramas de daño.
- Protección tarda 111 s; Guardián tarda 101 s y el promedio de los tanks queda en 106 s.
- Sagrado tarda 134 s. Es el primer sanador y su tiempo queda como referencia para el rol. Para que no fuera tan lento, Faro de luz además da 35% más daño y espera 20 s en vez de 30.

#### Ranger: sus 3 ramas

Las 3 usan las mismas habilidades de clase (Disparo potente, Lluvia de flechas y Retirada) y la Energía que genera el disparo rápido (6 por disparo). Solo hay cargas en Disparo apuntado (Tirador) y Llamar bestia (Bestias), como dice la tabla de hechizos con carga.

**Ranger Tirador:** a distancia y con mucho crítico. La Retirada de la tabla ya es activa de clase, así que la rama la mejora con Disparo en retirada y su lugar lo ocupa Tiro certero. Su definitiva es propia (Tormenta de flechas); la Andanada queda como definitiva provisoria del Ranger hasta el nivel 50.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Disparo apuntado|Activa|Carga 1 s y dispara una flecha muy fuerte.|25|3 s|
|15|Puntería|Pasiva|Contra enemigos con más del 70% de vida tienes +40% de crítico.|—|—|
|20|Ráfaga|Activa|6 flechas rápidas al objetivo; se puede seguir moviendo (no es canalizada).|20|10 s|
|25|Francotirador|Pasiva|A más de 20 studs del objetivo haces 10% más daño.|—|—|
|30|Tiro certero|Activa|Durante 10 s, +25% de crítico y el disparo rápido un 30% más rápido.|0|45 s|
|35|Disparo en retirada|Pasiva|La Retirada deja sin carga el próximo Disparo apuntado.|—|—|
|40|Letalidad|Pasiva|Tus críticos hacen 50% más daño (×2,5 en vez de ×2).|—|—|
|50|Tormenta de flechas|Definitiva|8 oleadas de flechas en un área grande que dañan y frenan 30%.|Barra llena|—|

**Ranger de Bestias:** un lobo compañero pelea a su lado. Llamar bestia lo trae (o lo acerca si ya está); muerde a lo último que atacó el Ranger y lo suelta si el Ranger deja de atacar 5 s, para no quedar en combate para siempre. Desaparece si el Ranger muere, cambia de clase o de rama. Por ahora no recibe daño ni lo atacan los mobs: es parte del daño del Ranger; si se le da vida, se decide con los jefes de la Fase 3. Sus mordidas usan las stats y críticos del Ranger.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Llamar bestia|Activa|Carga 1,5 s y llama al lobo, que muerde cada 1,5 s.|20|20 s|
|15|Líder de la manada|Pasiva|Tu bestia hace 20% más daño.|—|—|
|20|Furia salvaje|Activa|Durante 10 s haces 20% más daño y tu bestia 50% más.|0|30 s|
|25|Vínculo salvaje|Pasiva|Cada mordida de tu bestia te da 4 de Energía.|—|—|
|30|Orden de ataque|Activa|La bestia salta al objetivo (hasta 40 studs) y lo golpea fuerte. Necesita la bestia.|20|6 s|
|35|Lealtad|Pasiva|Con tu bestia a menos de 20 studs recibes 10% menos daño.|—|—|
|40|Ataque coordinado|Pasiva|Disparo potente hace que tu bestia muerda al objetivo al instante con 100% más daño.|—|—|
|50|Estampida|Definitiva|6 bestias cruzan el área del objetivo y pisotean a todos.|Barra llena|—|

**Ranger Trampero (daño y control):** trampas, venenos y control. El veneno, como la quemadura, es uno por enemigo y por jugador y se renueva; el enemigo envenenado se tiñe de verde.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Energía|Espera|
|10|Trampa de hielo|Activa|Cae a los pies del objetivo, se arma en 0,5 s y estalla cuando un enemigo la pisa: daña y congela 3 s en el área. Una a la vez; sin estallar dura 20 s.|15|12 s|
|15|Flechas envenenadas|Pasiva|El disparo rápido envenena: 6 de daño por segundo durante 3 s.|—|—|
|20|Bomba de veneno|Activa|Nube de 5 s en el área del objetivo que daña y envenena.|25|10 s|
|25|Toxinas|Pasiva|Los enemigos envenenados reciben 10% más de tu daño.|—|—|
|30|Red|Activa|El objetivo queda enredado 4 s: no camina, pero sí ataca. A los jefes solo los frena a la mitad.|10|15 s|
|35|Trampas afiladas|Pasiva|Trampa de hielo, Bomba de veneno y Red hacen 25% más daño.|—|—|
|40|Cosecha tóxica|Pasiva|Cada pulso de tu veneno te da 2 de Energía.|—|—|
|50|Campo minado|Definitiva|Minas que estallan en toda el área del objetivo, dañan y frenan 50% durante 3 s.|Barra llena|—|

El rango sube un 10% el bono de daño de Furia salvaje y el crítico de Tiro certero, igual que el daño; el bono de la bestia y la velocidad del disparo no cambian. La mordida y la Orden de ataque suben con el rango de Llamar bestia y de la Orden. La congelación de la Trampa de hielo sigue la regla de jefes del Mage de Escarcha.

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Disparo apuntado|Carga en 0,75 s|
|Ráfaga|8 flechas en vez de 6|
|Tiro certero|Dura 14 s|
|Llamar bestia|La bestia muerde cada 1,2 s|
|Furia salvaje|Dura 14 s|
|Orden de ataque|Golpea también a los enemigos cercanos|
|Trampa de hielo|Congela 4 s|
|Bomba de veneno|Nube más grande|
|Red|Atrapa también a los enemigos cercanos|

**Ajuste con el muñeco (Fase 2):** el disparo rápido del Ranger de la Fase 0 (11 de daño y 8 de Energía cada 0,5 s) pegaba y cargaba mucho más que el combo del Warrior o el disparo del Mage, y con sus ramas Tirador tardaba 46 s y Bestias 38 s. Bajó a 7 de daño y 6 de Energía, Disparo potente de 45 a 30, Disparo apuntado de 70 a 55, Ráfaga de 14 a 12 por flecha, la mordida de 18 a 9 y la Orden de ataque de 60 a 36. Con rangos a medias, 3 pasivas de daño en rango 5 y el muñeco a 30 studs (el Ranger pelea a distancia), tres corridas por rama:

- Tirador tarda 71 s, Bestias 68 s y Trampero 74 s.
- Con ellas, las 9 ramas de daño medidas promedian 72 s y todas quedan dentro del 10%.

#### Sacerdote: sus 3 ramas

Las 3 usan las mismas habilidades de clase (Castigo, Curación y Nova sagrada) y el Maná (150, se recupera 2% por segundo). Solo hay hechizos con carga en Círculo de sanación (Luz) y Tortura mental (canalizada, Sombra); Disciplina no carga nada. Como en el Paladín, las curaciones y escudos de una sola persona van al aliado elegido en el marco de grupo o, sin elegido, al más herido a menos de 30 studs (o a uno mismo); la curación por daño va siempre al más herido.

**Sacerdote de Luz (sanador):** curación directa, en el tiempo y en área. La Curación de la tabla ya es activa de clase, así que la rama la mejora con Plegaria y su lugar lo ocupa Palabra sagrada. Su definitiva es el Himno divino, que también es la provisoria del Sacerdote: en Luz se sube con puntos desde el nivel 50, como las demás definitivas.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Renovar|Activa|Cura al aliado más herido un 30% de su vida en 6 s (5% por segundo).|15|4 s|
|15|Fuego sagrado|Pasiva|Castigo deja al objetivo ardiendo de luz: 6 de daño por segundo durante 5 s.|—|—|
|20|Círculo de sanación|Activa|Carga 1 s y te cura a ti y a los aliados a menos de 30 studs un 35% de la vida.|30|12 s|
|25|Plegaria|Pasiva|La Curación deja Renovar en todos los que cura.|—|—|
|30|Palabra sagrada|Activa|Cura al instante al aliado más herido un 60% de su vida.|20|20 s|
|35|Luz cegadora|Pasiva|El rayo de luz hace 40% más daño.|—|—|
|40|Gracia divina|Pasiva|Tus curaciones a aliados con menos de la mitad de la vida son 30% más fuertes.|—|—|
|50|Himno divino|Definitiva|Daña a los enemigos a tu alrededor y te cura a ti y a los aliados a menos de 30 studs un 50% de la vida.|Barra llena|—|

**Sacerdote de Disciplina (sanador):** escudos y curar haciendo daño, sin cargas: es el sanador que cura mientras se mueve. El Castigo de la tabla ya es activa de clase, así que la rama lo mejora con Contrición (Castigo cura) y su lugar lo ocupa Penitencia.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Escudo de luz|Activa|Escudo al aliado más herido que absorbe el 25% de su vida durante 10 s.|20|6 s|
|15|Contrición|Pasiva|Castigo cura al aliado más herido el 100% del daño que hace.|—|—|
|20|Penitencia|Activa|3 rayos de luz rápidos al objetivo; cada uno cura al aliado más herido la mitad de su daño. Se puede seguir moviendo (no es canalizada).|20|8 s|
|25|Tiempo prestado|Pasiva|Escudo de luz te da 10% más de daño durante 6 s.|—|—|
|30|Expiación|Activa|Durante 12 s haces 10% más daño y el 50% de tu daño cura al aliado más herido.|0|30 s|
|35|Gracia|Pasiva|Escudo de luz absorbe 30% más.|—|—|
|40|Misericordia|Pasiva|El rayo de luz cura al aliado más herido el 50% del daño que hace.|—|—|
|50|Barrera|Definitiva|Durante 10 s tú y los aliados a menos de 20 studs reciben 40% menos daño.|Barra llena|—|

**Sacerdote de Sombra (daño):** daño en el tiempo y robo de vida. El Dolor sombrío, como la quemadura y el veneno, es uno por enemigo y por jugador y se renueva; el enemigo con él se tiñe de índigo.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Dolor sombrío|Activa|Un golpe chico y daño de sombra cada segundo durante 12 s.|15|3 s|
|15|Pensamientos oscuros|Pasiva|Cada pulso de tu Dolor sombrío te devuelve 1 de maná.|—|—|
|20|Tortura mental|Activa|Canaliza 2 s: 4 pulsos de sombra al objetivo que lo frenan 30%.|15|4 s|
|25|Desesperación|Pasiva|Los enemigos con tu Dolor sombrío reciben 10% más de tu daño.|—|—|
|30|Forma de sombra|Activa|Durante 15 s haces 25% más daño y te curas el 15% del daño que haces.|0|45 s|
|35|Agonía|Pasiva|Cada pulso de Tortura mental renueva tu Dolor sombrío en el objetivo.|—|—|
|40|Abrazo vampírico|Pasiva|El 10% de tu daño de sombra te cura a ti y a los aliados a menos de 20 studs.|—|—|
|50|Vacío|Definitiva|Abre el vacío en el área del objetivo: daño enorme a todos dentro y te cura a ti y a los aliados a menos de 30 studs un 30% de la vida.|Barra llena|—|

Los escudos del Sacerdote siguen la regla de siempre: uno nuevo no pisa uno más grande. El personaje con escudo lleva un contorno azul cielo. Plegaria, Agonía y las curaciones por daño usan el rango de la activa que dejan o renuevan. Las curaciones por daño (Expiación, Penitencia, Contrición y Misericordia) suman Luz radiante y Gracia divina, pero no la stat Daño, que ya está en el daño.

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Renovar|Dura 8 s|
|Círculo de sanación|Carga en 0,75 s|
|Palabra sagrada|Además deja un escudo del 21% de la vida durante 8 s (el 15% de los datos, por el bono de rango)|
|Escudo de luz|Dura 15 s|
|Penitencia|4 rayos en vez de 3|
|Expiación|Dura 16 s|
|Dolor sombrío|Dura 16 s|
|Tortura mental|5 pulsos en vez de 4|
|Forma de sombra|Dura 20 s|

**Ajuste con el muñeco (Fase 2):** con el rayo de luz de la Fase 0 (9 de daño) el kit de clase solo ya hacía al Sacerdote más rápido que el resto de su rol: Sombra tardaba 58 s, Disciplina 82 s y Luz 98 s. Bajó el rayo de luz a 6 y Castigo de 35 a 30; Penitencia quedó en 20 por rayo (se probó con 30 y 15), Tortura mental en 22 por pulso, el Dolor sombrío en 7 por segundo, Expiación y Tiempo prestado en 10% de daño, y Luz se compensó con sus pasivas (Fuego sagrado y Luz cegadora). Con rangos a medias, 3 pasivas en rango 5 y el muñeco a 8 studs (para que la Nova sagrada alcance):

- Sombra: 70 s (69, 68,9 y 71,9), dentro del 10% de los 72 s del daño.
- Luz: 124,7 s (121,9, 127,0 y 125,3). Salía en 98 s con el kit de clase de antes, en 183 s tras bajarlo y en 113 s con Fuego sagrado a 10 por segundo y Luz cegadora al 50%; quedó en 6 y 40%.
- Disciplina: 134,4 s (132,1, 134,3 y 136,8). Salía en 82 s y en 151 s con Penitencia a 15 por rayo.
- Con Sagrado (134 s), los sanadores promedian 131 s y los tres quedan dentro del 10%.

#### Brujo: sus 3 ramas

Las 3 usan las mismas habilidades de clase (Corrupción, Drenar vida y Explosión de sombra) y el Maná (150, se recupera 2% por segundo). Corrupción y Drenar vida, que la tabla ponía como habilidades clave de Maldiciones, siguen siendo activas de clase en las 3 ramas: Maldiciones las mejora con sus pasivas (Malignidad, Sifón de almas y Tormento) y en su lugar suma Maldición de debilidad, Semilla de corrupción y Cosecha de almas. Hay hechizos con carga en Invocación (invocar, 1,5 s) y en Caos (Descarga del caos, 1 s); Maldiciones no carga nada.

**Brujo de Maldiciones (daño y soporte):** daño en el tiempo y debilitar. Cada maldición (Corrupción y Maldición de debilidad) es una por enemigo y por jugador y se renueva. El enemigo debilitado hace menos daño (una debilidad más fuerte no se pisa con una más débil) y se tiñe del morado del Brujo.

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Maldición de debilidad|Activa|El objetivo hace 20% menos daño y recibe 5 de daño de sombra por segundo durante 12 s.|15|12 s|
|15|Malignidad|Pasiva|Tus maldiciones (Corrupción, Maldición de debilidad y Plaga) hacen 40% más daño.|—|—|
|20|Semilla de corrupción|Activa|Siembra una semilla en el objetivo que estalla a los 3 s: daño a él y a los enemigos a menos de 10 studs.|25|10 s|
|25|Sifón de almas|Pasiva|Drenar vida hace 20% más daño por cada maldición tuya en el objetivo.|—|—|
|30|Cosecha de almas|Activa|Durante 15 s haces 20% más daño y te curas el 10% del daño que haces.|0|45 s|
|35|Tormento|Pasiva|Los enemigos con tu Corrupción reciben 10% más de tu daño.|—|—|
|40|Miseria|Pasiva|Los enemigos con tu Maldición de debilidad reciben 10% más daño de todos (soporte para el grupo).|—|—|
|50|Plaga|Definitiva|Extiende tus maldiciones por el área del objetivo: 3 pulsos de daño y deja Corrupción y una debilidad del 20% en todos los que estén dentro.|Barra llena|—|

**Brujo de Invocación (daño):** un ejército de demonios. El diablillo ataca a distancia con fuego vil y el guardián, con su hacha, cuerpo a cuerpo; los dos siguen al Brujo, atacan lo que él ataca y se quedan mientras la habilidad esté en la barra. Si mueren o se cambia de rama, se vuelven a invocar. Los demonios son violetas con cuernos claros y ojos y fuego verde vil: el diablillo chico, con alas cortas y la llama en la mano, y el guardián con armadura oscura y hacha de filo vil (el Demonio colosal es el guardián más grande).

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Invocar diablillo|Activa|Carga 1,5 s e invoca un diablillo que lanza fuego vil cada 1,5 s.|20|20 s|
|15|Dominio demoníaco|Pasiva|Tus demonios hacen 20% más daño.|—|—|
|20|Invocar guardián|Activa|Carga 1,5 s e invoca un guardián vil que golpea con su hacha cada 2 s.|25|25 s|
|25|Pacto vil|Pasiva|Cada golpe de tus demonios te da 1 de maná.|—|—|
|30|Ofrenda|Activa|Durante 10 s haces 10% más daño y tus demonios 50% más.|0|30 s|
|35|Guardia demoníaca|Pasiva|Con tu guardián a menos de 20 studs recibes 10% menos daño.|—|—|
|40|Fuego demoníaco|Pasiva|Explosión de sombra hace que el diablillo y el guardián ataquen al objetivo al instante con el doble de daño.|—|—|
|50|Demonio colosal|Definitiva|Invoca durante 15 s un demonio colosal que aplasta cada segundo a los enemigos a menos de 8 studs de lo que atacas.|Barra llena|—|

**Brujo de Caos (daño):** daño explosivo con fuego vil (verde ácido y humo morado, distinto del fuego naranja del Mage). Inmolar usa la misma quemadura que el Mage (una por enemigo y por jugador).

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Nivel|Habilidad|Tipo|Qué hace|Maná|Espera|
|10|Descarga del caos|Activa|Carga 1 s y lanza una descarga de fuego oscuro que pega muy fuerte.|25|4 s|
|15|Energía caótica|Pasiva|Descarga del caos tiene +25% de crítico.|—|—|
|20|Inmolar|Activa|Un golpe chico y el objetivo arde 10 por segundo durante 6 s.|15|6 s|
|25|Conflagración|Pasiva|Los enemigos que arden por ti reciben 10% más de tu daño.|—|—|
|30|Lluvia de fuego|Activa|Llueve fuego vil 3 s en el área del objetivo: 6 pulsos a todos dentro.|30|15 s|
|35|Piroclasmo|Pasiva|Cada pulso de tu quemadura tiene 10% de dejar sin carga la próxima Descarga del caos.|—|—|
|40|Ruina|Pasiva|Tus críticos hacen 50% más daño.|—|—|
|50|Cataclismo|Definitiva|Al segundo, una gran explosión de fuego oscuro en un área de 16 studs que deja a todos ardiendo.|Barra llena|—|

Los valores de las pasivas son los del rango 5. Malignidad y Tormento suman también en Plaga; Miseria, Tormento y Conflagración suben el daño de todo lo que haga el Brujo (Miseria, el de todos).

**Efecto del rango 5:**

|   |   |
|---|---|
|Habilidad|Rango 5|
|Maldición de debilidad|Debilita 30%|
|Semilla de corrupción|Estallido de 14 studs|
|Cosecha de almas|Dura 20 s|
|Invocar diablillo|Ataca cada 1,2 s|
|Invocar guardián|Ataca cada 1,6 s|
|Ofrenda|Dura 14 s|
|Descarga del caos|Carga en 0,75 s|
|Inmolar|Arde 9 s|
|Lluvia de fuego|Área de 13 studs|

**Ajuste con el muñeco (Fase 2):** el kit de clase se dejó como estaba. Con rangos 2, 3 pasivas en rango 5, maná real y el muñeco a 20 studs, sin definitiva:

- Maldiciones: 71,5 s (69,3, 68,6 y 76,5).
- Caos: 71,1 s (71,2, 72,2 y 69,9). Salía en 90,7 s; Descarga del caos subió de 55 a 70, Inmolar de 8 a 10 por segundo y Lluvia de fuego de 14 a 17 por pulso.
- Invocación: 66,6 s (64,8, 69,7 y 65,3). Salía en 59,8 s; el diablillo bajó de 8 a 7 y el guardián de 16 a 11.
- Las tres quedan dentro del 10% de los 72 s del daño.

### Controles

- **Barra:** ataque básico, esquivar, 6 habilidades y la definitiva. En móvil, botones en arco alrededor del pulgar derecho.
- **Esquivar:** un dash corto con 2 cargas que se recuperan en 4 segundos.
- **Fijar objetivo:** automático al enemigo más cercano en el centro de la pantalla, con botón para cambiar. Las habilidades que necesitan objetivo van siempre al fijado; si está fuera de alcance no se usan (no saltan a otro enemigo). Sin objetivo fijado, van al primero al frente.
- **Marco del objetivo:** arriba al centro, algo a la izquierda, como en WoW pero limpio: retrato, nivel con el color de dificultad, nombre y rango con su color, vida, barra de hechizo, efectos con su cuenta y, al lado, a quién persigue el enemigo (objetivo del objetivo). En móvil, compacto y sin retrato. Un clic o toque en el marco de un compañero lo elige para las curaciones de una sola persona; el marco lo muestra mientras esté elegido.
- **PC y consola:** teclas 1 a 6, Q para esquivar, R para la definitiva, T para cambiar de objetivo, I para la mochila, K para la pantalla de habilidades y O para las opciones, todo reasignable en el menú de opciones (salvo el ataque básico con el clic y el movimiento). Las teclas, los gráficos y el volumen se guardan en el perfil del jugador.

### Stats

|Stat|Qué hace|Quién la usa|
|---|---|---|
|Fuerza|Daño y curación|Warrior, Paladín (Protección y Reprensión)|
|Agilidad|Daño|Ranger|
|Intelecto|Daño, curación y maná máximo|Mage, Sacerdote, Brujo, Paladín Sagrado|
|Aguante|Vida (10 por punto)|Todos|
|Armadura|Reduce el daño recibido|Todos; placa más que cuero y cuero más que tela|
|Crítico|Probabilidad de hacer el doble de daño o curación (tope 50%)|Todos|
|Celeridad|Menos espera de las habilidades y carga, canalizado y ataque básico más rápidos (tope 30%)|Todos|

- Cada clase tiene **una sola stat principal** (Fuerza, Agilidad o Intelecto); la del Paladín cambia con la especialización.
- Nivel 1 sin equipo: 10 de stat principal; Aguante 12 en Warrior y Paladín, 10 en Ranger y 9 en Mage, Sacerdote y Brujo; Crítico 5% y Celeridad 0%.
- La stat principal, el Aguante y la Armadura crecen con la [curva de poder](#curva-de-poder), la del personaje y la de las piezas. Crítico y Celeridad son porcentajes y no crecen con el nivel.
- El daño de una habilidad es el suyo de nivel 1 × stat principal ÷ 10.
- **Maná máximo:** 150 sin equipo, en cualquier nivel (los costos no crecen). La mitad de lo que el equipo suma al Intelecto sube el maná: 183 con el set Común de tu nivel y 208 con el Legendario. Lo que se recupera por segundo no cambia: es más reserva, no más daño sostenido.
- La Armadura se mide contra tu nivel: con el set Común completo de tu nivel quita 25% del daño en placa, 15% en cuero y 8% en tela, y el escudo suma 10 puntos más. La armadura del set se reparte 35% en la pechera, 20% en el casco y 15% en hombreras, guantes y botas; una pieza de menor nivel quita menos, y el total no pasa de 60%.

El **Poder de equipo** es un número que resume todo el equipo. Sirve para saber si estás listo para una mazmorra y para el buscador de grupo. No hay reparto manual de stats. Los números por nivel están en la [tabla de niveles](fichas/niveles.md).

## Equipo, loot y herrero

El personaje lleva 8 piezas de equipo en 4 rarezas, y el herrero las mejora de +1 a +10 sin riesgo de fallo. No hay durabilidad ni reparaciones.

### Piezas de equipo

Valores de una pieza Común de nivel 1 (la rareza los multiplica):

|Ranura|Stat principal|Aguante|Crítico|Celeridad|Dónde sale más|
|---|---|---|---|---|---|
|Mano principal|1,5|—|según el arma|según el arma|Jefes finales|
|Mano secundaria|0,5|—|según la pieza|según la pieza|Jefes intermedios|
|Casco|0,3|0,8|—|—|Jefes intermedios|
|Hombreras|0,3|0,7|—|—|Jefes intermedios|
|Pechera|0,5|1,2|—|—|Jefes finales|
|Guantes|0,3|0,4|2%|—|Mobs y encargos|
|Botas (y velocidad de movimiento)|0,2|0,4|—|2%|Mobs y encargos|
|Amuleto|0,8|—|1%|1%|Élites con nombre y Sellos|

### Armas

|Tipo|Ocupa|Ejemplos|
|---|---|---|
|Una mano|Mano principal (o secundaria con dos armas)|Espada, hacha, maza, daga, varita|
|Dos manos|Las dos|Mandoble, hacha grande, martillo, bastón, arco, ballesta|
|Secundaria|Mano secundaria|Escudo, libro, orbe|

|Clase|Combinaciones|
|---|---|
|Warrior|Dos manos · una mano y escudo · dos armas de una mano|
|Paladín|Dos manos · una mano y escudo|
|Ranger|Arco o ballesta|
|Mage|Bastón · varita o daga con libro u orbe|
|Sacerdote|Bastón · maza o varita con libro|
|Brujo|Bastón · daga o varita con libro u orbe|

- **Mismo presupuesto:** un arma de dos manos da las mismas stats que principal y secundaria juntas, y el daño por segundo queda parecido entre combinaciones.
- **Cada combinación con su gracia:** dos manos, golpes básicos más lentos y fuertes; dos armas, más rápidos, con más Crítico y Celeridad; escudo, más Armadura y Aguante con menos daño (da 0,5 de Aguante en vez de 0,5 de stat principal).
- **Dos armas:** la misma espada o hacha sirve para cualquiera de las dos manos, y se pueden mezclar. En la secundaria da 0,25 de stat principal, 2% de Crítico y 2% de Celeridad (por su rareza), y el combo pasa a 4 golpes rápidos.
- **Libro y orbe:** dan 0,25 de Intelecto y 2% (por su rareza) de Celeridad el libro y de Crítico el orbe. Los usan las clases de la tabla, sea cual sea la clase para la que cayeron.
- **Se ve cómo pelea:** con mandoble, hacha grande o martillo, lo sostiene con las dos manos (el Paladín lanza sus hechizos sin soltarlo); con escudo lo lleva por delante; con libro u orbe, lo sostiene en la izquierda y lanza con la derecha; con ballesta la apunta con las dos manos; con bastón lo lleva de pie al costado. Cada estilo tiene su postura y sus golpes.
- **Cada tipo con su secundaria:** el arma principal suma además 2% de Crítico (hacha, mandoble, ballesta y varita), 2% de Celeridad (espada, daga, arco y bastón) o 0,5 de Aguante (maza y martillo). El porcentaje sube con la rareza; el Aguante, también con el nivel. Da lo mismo en una o en dos manos.
- **Ballesta:** dispara más lento y más fuerte que el arco, con el mismo daño y la misma Energía por segundo. El martillo del Paladín, igual respecto de la maza. Las hachas usan los combos del Warrior.
- Las habilidades no dependen del arma, salvo las de escudo, que piden uno puesto: Golpe de escudo y Muro de escudo (Guardián) y Escudo sagrado (Protección). Quien elige una especialización de tank sin tener escudo recibe uno Común de nivel 1. Dos armas, solo el Warrior.
- Al equipar un arma de dos manos, la secundaria vuelve a la mochila, y al revés; si no hay espacio, no se equipa. En el Poder de equipo, un arma de dos manos cuenta por las dos ranuras.
- **Orden de construcción** (cada estilo pide su pose, animaciones y modelo): 1) Warrior con arma y escudo y con mandoble, los demás con su arma de hoy; 2) dos armas del Warrior y secundarias de los hechiceros; 3) ballesta, bastón del Brujo y demás variantes (martillo de dos manos del Paladín y hachas del Warrior).

### Rarezas

|   |   |   |   |   |
|---|---|---|---|---|
|Rareza|Color|Stats|Tope de mejora|De dónde sale|
|Común|Gris|Base|+4|Mobs, encargos|
|Raro|Azul|+20%|+6|Mobs, élites, mazmorra normal|
|Épico|Morado|+45%|+8|Mazmorra normal y difícil, Sellos|
|Legendario|Naranja|+75% y un efecto único|+10|Jefes de mazmorra difícil y de Sellos|

- **Nivel de ítem:** cada pieza tiene un nivel igual al de la zona donde cayó (mientras no haya zonas, el del mob), sin pasar el del jugador; solo se puede equipar con ese nivel o más.
- **Panel de equipo:** el personaje en 3D rodeado de las 8 ranuras, stats en Básicas y Combate, y la mochila al lado; en táctil, pestañas Personaje y Mochila. Cada ítem se ve como ícono, con el borde del color de su rareza; lo puesto que la clase no usa se marca "no suma".
- **Stats:** las de la [tabla de piezas](#piezas-de-equipo) × rareza, y las que no son porcentaje × 1,08^(nivel de ítem − 1). Los números viven en `Data/Gear`.
- **Clase y equipo:** cada arma y secundaria dice qué clases la usan; las armaduras son de un tipo (placa: Warrior y Paladín; cuero: Ranger; tela: Mage, Sacerdote y Brujo) y cada clase usa solo el suyo; el amuleto sirve a todas. La placa sale con Fuerza o Intelecto. Al cambiar de clase, lo puesto que no le sirve queda en su ranura pero no suma.
- **Equipo ya guardado:** conserva ranura, rareza y nivel (las stats se calculan de los datos); el arma pasa a la mano principal con el tipo que hoy se ve en su clase.
- **Restricciones iguales en todas las rarezas:** Común, Raro, Épico y Legendario siguen la misma regla de clase, armadura y arma; la rareza solo cambia números (y el efecto del Legendario). El equipo normal existe en todas las combinaciones. Los objetos están en [OBJETOS.md](fichas/objetos/OBJETOS.md).
- **Efectos legendarios:** cambian cómo funciona una habilidad (por ejemplo, Torbellino atrae enemigos). Hay 2 por especialización y 1 por clase, 42 en total al lanzamiento.
- **Loot personal:** cada jugador que le pegó al enemigo sortea su propio botín. El loot cae para tu clase el 80% de las veces.
- **Botín en el suelo:** el equipo sale volando del mob y cae al suelo con un haz de luz del color de su rareza; se recoge solo al pasar cerca (unos 8 studs) o vuela al jugador a los pocos segundos, sin pulsar nada (pensado para móvil). Solo lo ve y lo recoge quien lo ganó: lo dibuja su cliente y el servidor solo se lo da a su dueño. Con la mochila llena se queda en el suelo unos 2 minutos con el aviso "Mochila llena", en vez de perderse. Los materiales y el oro entran directo, con su aviso.
- **En grupo:** cada uno ve solo su botín. Desde Épico, los demás jugadores cercanos ven un haz más tenue y un aviso ("Ana consiguió [objeto]"); el objeto sigue siendo de quien lo ganó, porque nada se intercambia.
- **Inventario:** 40 espacios; banco personal de 60 en la ciudad. Botón de "vender todo lo gris" y de "desmontar lo peor".
- **Tirar:** cualquier ítem de la mochila se puede tirar en cualquier lugar (sin oro), con confirmación desde Raro; lo puesto no. Un candado protege un ítem de tirar, vender y desmontar, también de "vender todo lo gris". Lo tirado queda en el registro del inventario.

### Botín por mob

Cada mob tiene su lista de objetos y **cada uno se sortea por separado**: pueden caer varios o ninguno. La lista de un mob se arma con 2 capas (la común por rango y los materiales de su familia) y está en el [Bestiario](fichas/mobs/BESTIARIO.md#botín). Ejemplo (lobo):

|Objeto|Normal|Raro|Épico|
|---|---|---|---|
|Oro|60%|100%|100%|
|Piel de lobo (material)|35%|80%|100%|
|Equipo Común|6%|25%|0%|
|Equipo Raro|1%|30%|100%|
|Equipo Épico|0%|2%|20%|
|Colmillo (material escaso)|8%|30%|70%|

- **Objetos únicos (con nombre propio):** solo los sueltan los jefes de mazmorra ([OBJETOS.md](fichas/objetos/OBJETOS.md#únicos-de-jefes)). No hay protección contra la mala suerte; para eso están las Insignias.
- **Élites con nombre:** pieza Rara segura la primera muerte del día y más materiales escasos.
- **Mobs del mundo:** nunca dan equipo Legendario.
- **Para más adelante:** trofeos de aspecto (mascotas, títulos, apariencias) en élites y rangos altos, sin poder.
- **Que se note:** haz de luz del color de la rareza (más alto desde Épico) y, desde Épico, un sonido propio.
- **Materiales:** sirven para el herrero, así ninguna muerte queda vacía.
- **Venta automática de Comunes:** opción del jugador, porque la mochila es de 40.
- **Sin suerte de pago:** nada de la tienda cambia estas probabilidades.
- **Para después:** stats al azar en las piezas y bonos de set.

### Enciclopedia de mobs

En el juego, una pestaña por zona con sus mobs, élites y jefes, que se desbloquea matando. Lo no visto sale como silueta con "???" y cada zona muestra su avance.

|Muertes (mob común)|Qué se ve|
|---|---|
|Al verlo|Silueta y nombre|
|1|Modelo, descripción, dónde vive y niveles|
|10|Vida, daño, ataques y cuáles se interrumpen|
|25|Objetos que da|
|50|Probabilidades y un dato de historia|

- Élites con nombre y jefes se completan con 1, 3 y 5 muertes (en 1, lo de 1 y 10; en 3, los objetos; en 5, las probabilidades).
- Cada objeto se ve en gris hasta que cae por primera vez. Hay una marca por haber matado la versión Rara, Épica y Legendaria.
- **Premios:** oro por completar un mob; título o apariencia por completar una zona. Nada que dé poder.
- Lee las mismas tablas que el sorteo, así nunca muestra una probabilidad distinta de la real.
- En el celular: lista a la izquierda y ficha a la derecha.
- Las muertes se cuentan desde que exista el botín por mob, antes de que exista la pantalla.

### Herrero

- **Mejorar:** cada +1 sube los stats de la pieza un 6%. Cuesta oro y materiales; nunca falla.
- **Transferir mejora:** al cambiar de pieza, pasa el nivel de mejora a la nueva por el 50% del oro gastado, siempre que no supere el tope de su rareza. Así nadie siente que perdió su progreso.
- **Desmontar:** convierte una pieza en materiales según su rareza.
- **Mejorar rareza:** una pieza de nivel máximo puede subir una rareza con materiales raros (Raro a Épico, Épico a Legendario sin efecto único).

|   |   |   |
|---|---|---|
|Material|Sale de|Sirve para|
|Fragmentos de hierro|Mobs, desmontar Común|+1 a +4|
|Esencia azul|Mazmorra normal, élites, desmontar Raro|+5 a +6|
|Cristal morado|Mazmorra difícil, desmontar Épico|+7 a +8, subir a Épico|
|Núcleo de Eternia|Sellos, jefes de evento, desmontar Legendario|+9 a +10, subir a Legendario|

### Aspecto del equipo

Lo que te pones se ve, sin un modelo por cada objeto:

- **Por ranura, tipo y escalón:** casco, hombreras, pechera, guantes y botas en placa, cuero y tela, cada uno con 3 escalones según el nivel de ítem. El amuleto no se ve.
- **Cómo se pegan:** la pechera es ropa en capas y se adapta al cuerpo; el resto son piezas rígidas. Con un set puesto no se ve la pechera (su cuerpo ya la trae).
- **Atuendo base:** sin pechera puesta se ve una túnica sencilla del tipo de armadura de la clase.
- **Rareza:** tiñe la pieza, sin modelos nuevos: Común con su color, Raro azulado, Épico morado y Legendario dorado.
- **Ocultar el casco:** se elige en Opciones, sección Aspecto; lo dejan de ver todos.
- **Únicos de jefes:** las armas y secundarias tienen modelo propio, que se toma como las de su tipo y conserva los colores de su jefe (la rareza no lo tiñe). Sus armaduras se ven como las de su tipo.
- **Pieza de silueta de la clase:** la reemplaza la pieza de equipo de la misma ranura (las hombreras, las del Warrior; el casco o la capucha, la capucha del Ranger y del Brujo y el sombrero del Mage). El halo del Sacerdote flota y se queda.
- **Armas y escudo:** cambian con el escalón del ítem; sin nada puesto, la clase muestra su arma de siempre. Con un arma puesta y sin secundaria, la otra mano va vacía. El escudo no tiene versión de siempre: solo se ve el que está puesto (el que piden las habilidades de escudo).
- **Por tandas:** primero armas, escudo y casco y hombreras de placa (2 escalones; el segundo desde nivel de ítem 20), después cuero y tela, después pechera, guantes y botas, y al final el tercer escalón (desde nivel de ítem 40) y la rareza.

### Apariencias (transmog)

Las stats y la apariencia van separadas: las stats salen siempre de las 8 piezas equipadas. Cómo se ve el personaje sale de [lo que lleva puesto](#aspecto-del-equipo), salvo que elija un set. En el vestidor de la ciudad, gratis, hay dos modos:

- **Mi equipo** (el que trae todo jugador nuevo): el avatar de Roblox del jugador con un atuendo sencillo de su tipo de armadura, lo que lleva puesto ([Aspecto del equipo](#aspecto-del-equipo)) y su arma. Se puede volver a **Mi avatar** (la skin propia con la pieza de silueta de la clase y el arma) y ocultar el casco.
- **Set:** un cuerpo completo con armadura que reemplaza al avatar mientras se usa. Los sets se hacen por **tipo de armadura**, no por clase: cada set existe en tela, cuero y placa, y el jugador usa la versión de su clase. La pieza de silueta y el arma de la clase siguen encima, para reconocerla en combate.

Cada set que el jugador consigue queda en su colección de apariencias, ligado a la cuenta. Las piezas de equipo dan stats, no cambian el aspecto: un jugador con "Mi avatar" o con un set se ve igual con equipo Común o Legendario.

## Economía y monedas

Hay 4 monedas y ninguna se puede intercambiar entre jugadores. No hay casa de subastas ni comercio directo, para evitar estafas y venta por dinero real.

|   |   |   |   |
|---|---|---|---|
|Moneda|Cómo se gana|En qué se gasta|Tope|
|Oro|Mobs, encargos, mazmorras, vender ítems|Herrero, pociones, monturas básicas, transferir mejoras|Sin tope|
|Insignias|Mazmorras y Sellos|Piezas exactas con la Vigía Sela|2.000|
|Honor|Partidas de PvP|Apariencias, armas cosméticas y emotes de PvP|5.000; ganancia diaria con tope|
|Cristales|Robux, pase de temporada, algunos logros|Cosméticos de la tienda|Sin tope|

### Sumideros de oro

El oro necesita salidas para que no pierda valor:

- Mejoras y transferencias en el herrero (el mayor gasto).
- Monturas que se compran con oro.
- Pociones y comida con buffs de 30 minutos.
- Cambiar el nombre o el color de la guild.
- Reiniciar la llave de Sellos.

### Reglas

- **Nada se intercambia** entre jugadores: ni oro, ni ítems, ni monedas.
- **Ligado a la cuenta:** todo el equipo y los cosméticos quedan en la cuenta; si en el futuro hay varios personajes, se comparten cosméticos y monturas.
- **Regalos:** solo se pueden regalar cosméticos con el sistema de regalos de Roblox.
- **Balance:** el oro por hora se mide en la analítica y se ajusta para que una mejora +10 de una pieza tome unas 6 a 8 horas de juego en total.

## PvP

El PvP tiene 2 modos al lanzamiento: Captura del Estandarte 4v4 desde el nivel 20 y Arena 2v2 o 3v3 clasificatoria en el nivel 50. En PvP el poder está igualado, así que gana la habilidad, no el equipo.

### Modos

|   |   |   |   |   |   |
|---|---|---|---|---|---|
|Modo|Jugadores|Desde nivel|Duración|Cómo se gana|Mapas al lanzamiento|
|Captura del Estandarte|4v4|20|8 minutos máximo|3 capturas, o más capturas al acabar el tiempo|Ruinas del Valle, Puente de Lava|
|Arena|2v2 y 3v3|50|3 a 5 minutos|Eliminar al equipo rival|Coliseo de Arena, Templo de Hielo|

### Reglas de Captura del Estandarte

- Cada equipo tiene un estandarte en su base; hay que robar el del rival y llevarlo a la propia base mientras el tuyo está en su sitio.
- Quien lleva el estandarte se mueve un 20% más lento, no puede usar dash ni monturas y se ve en el mapa.
- Si muere, el estandarte cae al suelo: un aliado lo devuelve tocándolo y un enemigo lo recoge.
- Reaparición en la base en 8 segundos.
- Si nadie captura en 4 minutos, los portadores reciben un 10% más de daño cada 30 segundos para evitar empates eternos.
- En empate al acabar el tiempo gana quien tenga el estandarte rival más cerca de su base.

### Poder igualado

- Todos pelean como nivel 50 con un equipo estándar de PvP; el equipo propio solo cuenta para la apariencia.
- Las habilidades se desbloquean según la especialización elegida, aunque el jugador tenga nivel 20.
- El daño se multiplica por 0.6 y la curación por 0.7 para que las peleas duren más.
- Rendimientos decrecientes: aturdir o congelar al mismo jugador 3 veces en 15 segundos lo deja inmune 10 segundos.

### Emparejamiento

- MMR oculto por modo; los grupos se emparejan con grupos de tamaño parecido.
- Si la cola tarda más de 90 segundos, se amplía el rango de MMR.
- Los equipos tienen colores, Sol (dorado) y Luna (plateado), sin facciones permanentes.

### Recompensas

|   |   |
|---|---|
|Recompensa|Cómo se gana|
|XP|Niveles 20 a 49: una partida da la XP de unos 10 minutos de zona|
|Honor|Cada partida (más si ganas), con tope diario. Compra el set de apariencia PvP, armas cosméticas y emotes|
|Divisiones de Arena|Bronce, Plata, Oro y Diamante, con título y marco de retrato por temporada|
|Top 100 de temporada|Montura exclusiva de esa temporada|
|Logros|"100 estandartes capturados" y similares, con títulos|

El PvP no da oro ni equipo de poder, para que no se use como granja.

### Conducta

- Detección de inactividad: 60 segundos sin moverse expulsa al jugador y le da 15 minutos de espera.
- Abandonar una partida cuenta como derrota y da 15 minutos de espera.
- Botón de reportar en la pantalla final.

## Mapa y avisos en pantalla

- **Minimapa (solo PC):** círculo arriba a la derecha con el norte hacia arriba y el nombre de la subárea. En táctil no hay, porque la pantalla ya lleva muchos botones.
- **Mapa grande:** tecla M o su botón, en PC y móvil. Muestra la zona entera, sus subáreas y una leyenda.
- **Qué marca:** tu lugar, tu grupo, fogatas, NPCs y tablones con algo para ti, la puerta de la mazmorra, los portales y servicios de la ciudad y el objetivo más cercano de cada misión. Los enemigos no se marcan. En las mazmorras no hay mapa.
- **Misiones en pantalla:** la lista se pliega tocando su título y queda como se dejó; en móvil empieza plegada.
- **Misión seguida:** la que se toca en la lista o, si no, la primera historia aceptada (o el primer encargo); lleva un ◆ en la lista y su marca propia, más grande, en el minimapa. Una flecha en pantalla lleva a su objetivo más cercano: un rombo con la distancia sobre él si se ve, o una flecha en un anillo alrededor del centro si no (arriba es hacia donde mira la cámara), en PC y en móvil.
- **Aviso del "!":** quien pasa un minuto en una zona sin ninguna misión y con un "!" cerca (a 90 studs) ve un texto que explica el "!" y la flecha hacia él; no se repite en 5 minutos.
- **Diálogos:** se cierran con una X. En PC salen a la derecha para no tapar al personaje; con un panel abierto se esconden la lista y el minimapa.

## Social y grupos

El lanzamiento trae grupos de hasta 4, amigos de Roblox, buscador de grupo y comunicación rápida. Las guilds quedan para una actualización posterior.

|   |   |
|---|---|
|Función|Qué hace|
|Grupo|Hasta 4 jugadores; XP compartida en zonas, el líder elige mazmorra y dificultad|
|Invitar y unirse|Invitar desde la lista de amigos de Roblox o tocando a un jugador; unirse al servidor de un amigo|
|Buscador de grupo|Cola por rol para mazmorras y PvP, con bono para roles que faltan|
|Chat|TextChatService con filtro de Roblox, canales de servidor y de grupo|
|Chat rápido|Frases fijas ("¡Vamos!", "Necesito curación", "Esperen") para móvil y para cuentas sin chat|
|Pings|Marcar enemigo, lugar o peligro con un toque; se ve en el mundo y en el minimapa|
|Emotes|6 básicos gratis y más en la tienda o por logros|
|Inspeccionar|Ver la clase, especialización, equipo y logros de otro jugador|
|Salón de la fama|Rankings de Sellos, PvP, logros y colecciones|

### Reglas de grupo

- Invita y expulsa el líder; cualquiera sale cuando quiere. Si sale el líder, lo pasa al que entró primero.
- XP y loot en zona: cada jugador recibe XP completa si está cerca (a 100 studs del enemigo, aunque no le haya pegado) y la muerte le cuenta para sus encargos; el loot es personal.
- Diferencia de nivel: si un jugador tiene 10 niveles más, recibe XP mínima y los enemigos no se escalan a él.
- Expulsar del grupo en mazmorras requiere voto de 3 de 4 jugadores.

## Monturas, mascotas y cosméticos

Todas las monturas van a la misma velocidad: la diferencia es solo de apariencia. Se usan en la ciudad y en las zonas fuera de combate, pero no en mazmorras ni en PvP.

### Monturas

- **Todas dan lo mismo: +60% de velocidad.** La diferencia es solo de apariencia.
- **Primera montura:** en el nivel 10, en el establero, con oro (o con Cristales).
- **Al recibir daño** el jugador se baja de la montura; subir toma 1 segundo.
- **Monturas voladoras:** no están al lanzamiento; se pueden evaluar en una expansión.
- **Trofeos:** las de jefes, Sellos, Arena y logros no se venden nunca. La tienda tiene monturas propias.
- **Sorteo de jefe:** personal, sin protección contra la mala suerte; la ya obtenida no vuelve a salir y conseguirla se avisa a todo el servidor. Los mobs del mundo no dan monturas.
- **Para la beta, 3:** caballo del establero, Lobo de Raíz Negra (reusa el lobo) y Escarabajo Dorado (reusa el escarabajo). El resto, en la Fase 4. Conceptos de referencia: [caballo](../assets/concepts/mounts/caballo.jpg), [Lobo de Raíz Negra](../assets/concepts/mounts/lobo-de-raiz-negra.jpg) y [Escarabajo Dorado](../assets/concepts/mounts/escarabajo-dorado.jpg).

|Montura|Cómo se consigue|Probabilidad|
|---|---|---|
|Caballo, lobo, carnero (varios colores)|Establero desde nivel 10|Segura|
|Lobo de Raíz Negra|Rey Goblin Krag, difícil|1,5%|
|Escarabajo Dorado|Faraón Ankhamon, difícil|1,5%|
|Oso de Escarcha|Reina de Escarcha, difícil|1%|
|Araña Espectral|El Lich, difícil|1%|
|Cría de Dragón|Ignaroth, difícil|0,5%|
|Montura de temporada|Sello +10 a tiempo en la temporada|Segura|
|Grifo de Guerra de temporada|Top 100 de Arena|Segura|
|Caballo de Eternia|Las 5 mazmorras en difícil|Segura|
|Calabaza con patas, reno, etc.|Evento de temporada|Segura al completarlo|
|Monturas brillantes o fantásticas|Tienda, con Cristales|Segura|

### Mascotas

- Cosméticas: siguen al jugador, tienen animaciones y no pelean ni dan stats.
- Salen de cofres escondidos, eventos, logros y la tienda.
- Una activa a la vez; se pueden ponerles nombre (filtrado).

### Otros cosméticos

|   |   |   |
|---|---|---|
|Tipo|Ejemplo|Fuente|
|Sets de apariencia (tela, cuero y placa)|Set de cada mazmorra, set PvP, set de temporada|Mazmorras, Honor, pase, tienda|
|Efectos de habilidad|Bola de fuego azul|Logros, tienda, pase|
|Auras|Brillo alrededor del personaje|Sellos, PvP, pase|
|Títulos|"Matadragones"|Logros, Sellos, PvP|
|Marcos de retrato|Marco Diamante|PvP, Sellos|
|Emotes|Baile, saludo|Tienda, logros|

### Colecciones

Una pestaña muestra todas las monturas, mascotas, apariencias y títulos, con los que faltan en gris y de dónde salen. Hay logros por cantidad (10, 25 y 50 monturas).

## Eventos, temporadas y retención

El juego se renueva en temporadas de 8 semanas, cada una con un modificador de Sellos, una temporada de PvP, un pase de temporada y un evento con portal propio en la ciudad.

### Qué trae cada temporada

- **Afijo de temporada** para los Sellos y reinicio del ranking.
- **Temporada de PvP** con reinicio suave del MMR y recompensas nuevas.
- **Pase de temporada** con pista gratis y pista de pago (cosméticos y algunos aceleradores; nada que dé poder).
- **Evento de 2 semanas** con portal temporal, jefe de evento y tienda de evento.
- **Contenido nuevo** según la temporada: una especialización rebalanceada, un mapa de PvP o una subárea nueva.

### Eventos fijos del año

|   |   |   |   |
|---|---|---|---|
|Evento|Época|Portal y contenido|Recompensa estrella|
|Noche de las Calabazas|Octubre|Zona embrujada y jefe Jinete sin Cabeza|Montura calabaza|
|Invierno en Eternia|Diciembre|Pueblo nevado y jefe Rey de Hielo Navideño|Montura reno|
|Festival del Sol|Junio a julio|Juegos y carreras en la ciudad|Mascota sol|
|Aniversario|Fecha de lanzamiento|Jefe de aniversario con todos los jefes anteriores|Título y aura de aniversario|

### Retención diaria y semanal

|   |   |
|---|---|
|Sistema|Cómo funciona|
|Recompensa por entrar|Calendario de 7 días que se repite; el día 7 da un cofre mejor. No se pierde la racha por faltar un día, solo se pausa|
|Misiones diarias|3 al día (por ejemplo, "mata 30 enemigos", "termina una mazmorra"); dan oro, XP y puntos del pase|
|Misiones semanales|3 a la semana, más largas, con más puntos del pase|
|Primera victoria del día|Bono doble en cada mazmorra y en PvP|
|Cofre semanal|Desde el nivel 50, elige 1 ítem entre 3 según el mejor sello y el PvP de la semana|
|Logros|Cientos, con puntos, títulos, monturas y marcos|

### Notificaciones

Usar las notificaciones de experiencia de Roblox solo para eventos y cosas que el jugador pidió (por ejemplo, "tu evento empieza en 10 minutos"), con un máximo de 2 por semana.

## Monetización

Se puede vender **apariencia, comodidad y tiempo; nunca poder que no se consiga jugando**. No se vende equipo, únicos de jefes, mejoras del herrero, más probabilidad de botín o de montura, ni nada al azar. Los aceleradores no actúan en el PvP, y el juego sin pagar se siente completo: la dificultad y la XP no se frenan para vender. Los precios en Robux son una referencia inicial y se ajustan con datos.

|   |   |   |   |
|---|---|---|---|
|Producto|Tipo en Roblox|Precio de referencia|Qué da|
|Paquetes de Cristales|Developer product|80 a 1.700 Robux|Moneda para la tienda cosmética|
|Pase de temporada|Developer product por temporada|400 Robux|Pista de pago: apariencias, montura, aura, emotes, aceleradores y Cristales de vuelta|
|Inventario +40|Gamepass|150 Robux|Más espacio en la mochila|
|Banco +60|Gamepass|150 Robux|Más espacio en el banco|
|Paquete de bienvenida|Developer product, una vez por cuenta|200 Robux|Montura, mascota y apariencia de inicio|
|Acelerador de XP u oro|Developer product|Por fijar|+50% por un rato; no actúa en PvP|
|Paquete de materiales|Developer product|Por fijar|Materiales del herrero de las zonas ya alcanzadas, cantidad fija a la vista|
|Pase VIP|Gamepass|Por fijar|Algo más de XP y oro, y nombre distintivo|
|Comodidad|Gamepass|Por fijar|Venta automática mejorada, cambiar de apariencia fuera de la ciudad, viaje entre fogatas más rápido|
|Servidores privados|Función de Roblox|100 Robux al mes|Jugar con amigos en un servidor propio|

### Tienda cosmética

- Rotación semanal de 6 a 8 ítems: monturas, mascotas, apariencias, efectos de habilidad, auras y emotes.
- Se puede ver cómo luce cada ítem en tu personaje antes de comprar.
- Sin cajas de botín de pago: todo lo que se compra se ve antes de pagar.

### Reglas

- Sin anuncios de "oferta que acaba en 5 minutos" ni presión a menores.
- Confirmación doble en compras de más de 500 Robux.
- Cumplir las políticas de Roblox sobre monetización, publicidad y probabilidades.

## Arte, estilo visual y audio

El estilo es fantasía estilizada y low-poly, con colores saturados y siluetas claras, porque se ve bien en móvil y corre en equipos modestos. Antes de producir assets hay que cerrar una guía visual de una página: [GUIA-VISUAL.md](GUIA-VISUAL.md) (borrador).

### Guía visual

Las reglas de estilo (geometría, materiales, luz, colores reservados de combate, siluetas de clase, niveles de enemigos, animación, efectos e interfaz) están en [GUIA-VISUAL.md](GUIA-VISUAL.md). Las medidas para Roblox, los presupuestos orientativos, las fichas de los 3 conceptos de prueba y la checklist de aprobación están en [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md).

### Ambiente por zona

|   |   |   |   |
|---|---|---|---|
|Zona|Paleta|Luz y clima|Música|
|Ciudadela de Eternia|Blanco, dorado, azul|Día soleado, banderas, fuentes|Tema épico tranquilo|
|Bosque Sombrío|Verde oscuro, morado|Niebla baja, rayos de luz, luciérnagas de noche|Flautas y cuerdas misteriosas|
|Arenas Rojas|Rojo, ocre, turquesa en oasis|Sol fuerte, calima, tormentas de arena|Percusión y escalas árabes|
|Picos Helados|Blanco, azul hielo, aurora verde|Nevada, viento, aurora de noche|Coros y campanas|
|Pantano Maldito|Verde tóxico, gris, rojo de luna|Niebla densa, luna roja, lluvia|Tonos graves e inquietantes|
|Volcán Infernal|Negro, naranja, rojo|Ceniza cayendo, brillo de lava|Tambores y metales intensos|

### Presupuestos de rendimiento

- Meta: 60 FPS en PC y 30 FPS estables en un teléfono de gama media.
- Presupuestos por asset y por escena (triángulos, texturas, partículas, luces, draw calls): orientativos y pendientes de medir en los dispositivos de prueba, en [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md#presupuestos-orientativos). Referencias iniciales: mobs con menos de 3.000 triángulos y jefes con menos de 15.000.
- Zonas: StreamingEnabled y LOD para que solo cargue lo cercano.

### Audio

- Música propia por zona, mazmorra y jefe; capa de combate que entra al pelear.
- Efectos de sonido de impacto claros por clase (metal, flechas, magia).
- Aviso sonoro antes de cada ataque fuerte de jefe.
- Volumen separado de música, efectos, ambiente y voces en ajustes (un SoundGroup por cada uno).
- Solo audio con licencia comercial o hecho por el equipo.

**De dónde sale cada sonido**

Regla: lo que identifica a Eternia y el jugador recuerda se genera con **ElevenLabs**; lo que solo tiene que estar ahí y nadie nota sale de **Roblox genérico** (Creator Store, solo catálogos con licencia como ProSoundEffects y APM Music).

|   |   |   |
|---|---|---|
|Categoría|Ejemplos|Fuente|
|Clases|Ataques básicos, habilidades, definitivas, esquivar, recibir golpe, morir|ElevenLabs|
|Voces|Gritos, esfuerzos y quejidos sin palabras (sirven en todos los idiomas)|ElevenLabs|
|Impactos|Por material (metal, carne, madera, piedra, magia) y crítico|ElevenLabs|
|Mobs|Detectar al jugador, atacar, recibir golpe, morir|ElevenLabs|
|Jefes|Aviso de ataque fuerte, ataques, cambio de fase, rugido, muerte|ElevenLabs|
|Ambiente|Fondo continuo de cada zona y de la Ciudadela|Roblox genérico; detalles propios de cada zona (criaturas, lava, viento helado) con ElevenLabs|
|Interfaz|Clics, abrir y cerrar paneles, error|ElevenLabs (en el Creator Store no había opciones de origen claro)|
|Momentos clave|Subir de nivel, loot por rareza, mejora en el herrero, desbloquear portal, logros|ElevenLabs|
|Movimiento|Pasos por superficie, saltar, caer|Roblox genérico|
|Monturas, mascotas, eventos y PvP|Sonidos de cada montura y mascota, estandarte capturado, cuenta atrás, victoria|ElevenLabs|
|Música|Zonas, mazmorras, jefes, capa de combate|APM Music para prototipo y beta; la final, con ElevenLabs Music (un compositor solo si la primera pista no llega al nivel)|

El fondo continuo de las zonas queda en Roblox genérico porque un ambiente largo que se repite sin cortes sale mejor de una librería profesional que generado.

**Catálogo:** cada sonido del juego tiene una fila en [AUDIO.md](AUDIO.md) con dónde suena, su fuente, el texto usado en ElevenLabs y su ID en Roblox. Así se puede regenerar o hacer variantes con el mismo estilo. Las fichas de zona, mob y jefe tienen una sección "Sonidos" que enlaza a su parte del catálogo.

**Cuándo se hace cada cosa**

|   |   |
|---|---|
|Fase|Sonidos finales|
|1 — Núcleo técnico|Warrior y Mage completos, impactos, interfaz y momentos clave|
|2 — Clases|Las 6 clases y 18 especializaciones|
|3 en adelante|Mobs, jefes y ambiente de cada zona junto con su arte final; monturas, mascotas, eventos y PvP en su fase|

**Costo:** medido en la primera tanda (27 variantes, 22 s de audio, 117 créditos): unos **5 créditos por segundo generado**. Con 3 variantes por sonido, un sonido de combate de 1 s cuesta unos 15 créditos. Estimado del catálogo completo (unos 400 sonidos más los detalles de ambiente): entre 6.000 y 10.000 créditos, repartidos por fases.

**Reglas**

- Nunca audio subido por usuarios del Creator Store con origen desconocido: muchos son recortes de otros juegos o películas.
- Todo texto de ElevenLabs sigue la guía de estilo de [AUDIO.md](AUDIO.md) para que el juego suene coherente.
- Antes de subir, cada sonido se recorta y se normaliza en Audacity para que todos suenen parecido de fuerte.
- Se sube por tandas con Open Cloud, porque cada audio pasa por moderación y hay un límite de subidas al mes (más alto con la cuenta verificada).
- Los IDs viven solo en los datos (`Data/Feedback`): cambiar un sonido no toca código.

### Flujo de arte

1. Concept art y moodboard por zona y jefe, generado con IA de imágenes por API (Gemini, con el script y las instrucciones de [assets/concepts/](../assets/concepts/prompts.json)) y elegido por Claude contra la guía visual antes de modelar; un artista lo retoca si hace falta.
2. Guía visual aprobada: los 3 conceptos de prueba pasan juntos la checklist de [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md#checklist-de-aprobación).
3. Bloqueo de la zona en Roblox Studio con piezas grises.
4. Modelado con Meshy desde el concepto elegido (vista de frente, pose T para personajes), con el registro en `assets/models/generated.json`; los personajes y los mobs de forma humana pasan a R15 con el auto setup de Roblox Studio para usar las animaciones R15 y las poses del juego; los mobs que no son humanos llevan su propio rig articulado (ver [Cómo se mueven los mobs](#cómo-se-mueven-los-mobs)). Blender o un artista solo para retoques. Las IA de mallas y de modelos de Roblox Studio no respetan las fichas. **Reparto (decidido el 6 dic 2026):** Meshy, con créditos comprados, para lo que más se ve (mobs, jefes, personajes y las piezas grandes de la Ciudadela y de cada zona); `generate_mesh` del MCP de Studio, sin costo, para el relleno (rocas, cajas, plantas y props sueltos), mirando cada pieza y armando lo largo en hilera. Sin créditos, todo con `generate_mesh`. **Solo con el plan mensual (decidido el 6 dic 2026):** no se compran créditos extra; los 1.000 que trae el plan cada mes (el próximo, el 27 dic 2026) van primero a los jefes y a los mobs más vistos de las zonas 1 y 2 (unos 20 a 30 modelos), y el resto de esas zonas sale con `generate_mesh`. Lo que no convenza se rehace con los créditos del mes siguiente. Las peleas que dependen del tamaño, el alcance y la animación del mob (capataces, mazmorras en grupo, jefes) se miden con los modelos finales puestos. Cada set de apariencia son 3 cuerpos (tela, cuero y placa) hechos así; las 6 piezas de silueta de clase se ajustan a mano para que calcen en avatares distintos.
5. Texturas y materiales con paletas compartidas, importación a Studio y prueba en móvil dentro de los presupuestos del anexo técnico.
6. Iluminación, efectos, sonido y pulido.

### Animación, efectos y sonido de combate

Van juntos y en 3 niveles, para que cada prueba se entienda y el arte final no obligue a tocar código:

1. **Provisorio:** cada habilidad, mob o jefe entra a la caja gris con animación, efecto y sonido simples, hechos por quien programa la mecánica.
2. **Sistema (Fase 1):** todo se define por datos (IDs de animación, efecto y sonido por habilidad), con precarga, avisos de ataques enemigos y modo de gráficos bajos. Pasar al arte final es cambiar IDs.
   El modo de gráficos bajos recorta adornos y no información: menos piezas por efecto, sin luces ni estelas y menos efectos de otros jugadores, pero las zonas de aviso de los enemigos y los sonidos quedan siempre. Se elige solo (calidad gráfica de Roblox baja o FPS bajos) o a mano en las opciones.
3. **Final:** primero Warrior y Mage como referencia de calidad y de tiempo por habilidad; después el resto según la tabla de fases.

Volumen estimado: unas 250 animaciones (unas 110 de clases, 60 de mobs y 90 de jefes), además de sus efectos y sonidos.

### Cómo se mueven los mobs

Un mob se tiene que ver vivo como el Goblin Saqueador: camina con las piernas, golpea con el arma o el brazo y reacciona a los golpes. Mover la malla entera de una pieza (inclinarla, balancearla o hacerla "respirar", `Data/MobMotions`) es solo provisorio, hasta que el mob tenga su rig; en los de rig propio acompaña a las partes (`Data/CreatureRigs`).

- **Todo mob con articulaciones.** Los de forma humana (bandidos, momias, sacerdotes, guardias, chamanes, el faraón, Krag, Gruñón) van en R15 con el auto setup de Studio, como los goblins. Los que no son humanos (lobos, arañas, escorpiones, escarabajos, gólems y los que vengan) llevan un rig propio: la malla cortada en partes (patas, cola, tenazas, cabeza, torso) unidas con Motor6D, con la herramienta de segmentar mallas del MCP de Studio o en Blender.
- **Juego mínimo de animaciones por mob:** quieto, caminar o correr, golpe básico, cada ataque propio (con su preparación), recibir un golpe y morir. Los jefes suman el cambio de fase y su rugido o invocación. Las variantes que comparten malla (el Cabecilla con el Bandido, el Centurión con la Momia) comparten animaciones.
- **La animación va con el combate:** el impacto de la animación cae en el momento en que el servidor hace el daño; la preparación de un ataque con barra (`Cast`) dura lo mismo que la barra, y la de un golpe básico, lo que tarda en llegar el golpe de su tipo ([BESTIARIO](fichas/mobs/BESTIARIO.md)). Caminar acompaña la velocidad real (sin patinar).
- **Por datos:** cada mob indica su rig y los IDs de sus animaciones en `Data/Mobs` o `Data/Poses`, como el resto del feedback; cambiar una animación es cambiar un ID.
- **Orden:** por zona, empezando por los mobs y jefes de las zonas 1 y 2 (los de la beta). Primero los de forma humana (más rápidos con el auto setup y las animaciones R15), después los de cuatro patas o más.

### Íconos de habilidades

Cada habilidad lleva un ícono en su botón, porque en un botón de móvil de 44 px un nombre no se alcanza a leer. El nombre se ve al pasar el mouse o al dejar el dedo apretado, y en el libro de habilidades.

- **Cuántos:** unos 170. Por clase son 27 (3 activas de clase y, por cada especialización, 3 activas, 4 pasivas y la definitiva), o sea 162 entre las 6 clases. A eso se suman el ataque básico de cada clase y el esquivar.
- **Estilo:** sigue la [guía visual](GUIA-VISUAL.md#interfaz). Ilustración pintada de borde a borde con luz dramática y un solo motivo grande, sin texto dentro, que se entienda a 44 px. El color de la clase es una guía (fondo o brillo) y manda el del elemento; se respetan los colores reservados: verde menta solo si cura y nunca el rojo de peligro.
- **Tipo por marco:** el marco lo pone la interfaz, no la imagen. Cuadrado para las activas, redondo para las pasivas y naranja de definitiva para la R. Así una misma imagen sirve en la barra, en el árbol de puntos y en el libro de habilidades.
- **Cómo se hacen:** con IA de imágenes por API, desde un script, con un texto de estilo igual para todos más uno por habilidad (`assets/icons/prompts.json`). Claude genera una versión de cada una, la revisa contra la guía y la rehace si no cumple. Se pueden encargar a un artista de Talent Hub si la IA no llega al nivel de la guía.
- **Formato:** PNG cuadrado de 256 × 256, opaco. Se suben por tandas con Open Cloud como Image, igual que los sonidos.
- **Por datos:** el ID de cada ícono va en `Data/Abilities` (campo `Icon`). Una habilidad sin ícono muestra su nombre, así que cambiar o agregar un ícono no toca código.
- **Quién decide:** Claude. Revisa cada ícono en grande y a tamaño de botón, elige, lo sube y conecta su ID sin pedir aprobación; al terminar avisa que los eligió él. El dueño puede pedir que se rehaga cualquiera.
- **Moderación:** antes de subir, cada imagen se revisa como lo haría la moderación de Roblox: sin sangre, gotas o líquido rojo, heridas, gore, calaveras ni cadáveres (el rojo solo como luz, fuego o brillo). Ante la duda se rehace: un rechazo es una falta en la cuenta del dueño.
- **Prueba:** cada tanda se mira en el Poco X8 Pro y en el iPhone a tamaño real. Se aprueba si se distinguen las 6 habilidades de la barra sin leer nada.

**Por fases**

|   |   |
|---|---|
|Fase|Íconos|
|0 — Prototipo|Provisorios para las 18 activas de clase y las 6 definitivas, para confirmar en móvil que se entienden mejor que el texto|
|2 — Clases|Los de las 18 especializaciones (activas, pasivas y definitivas), hechos con la regla ya probada|
|7 — Pulido|Revisión final para que todos se vean parejos|

## Idiomas y localización

Eternia sale con 2 idiomas traducidos a mano y suma más con el tiempo. Todo el texto del juego vive en las tablas de localización de Roblox, nunca escrito directo en el código, así que agregar un idioma no obliga a tocar la interfaz.

|   |   |   |
|---|---|---|
|Etapa|Idiomas|Cómo se traducen|
|Lanzamiento|Español e inglés|A mano, revisados por el equipo|
|Primera actualización|Portugués de Brasil|Traducción revisada por una persona (freelancer)|
|Después del lanzamiento|Francés, alemán, japonés, coreano, chino y otros que soporte Roblox|Traducción automática de Roblox, con los nombres importantes fijados a mano|

**Reglas desde el primer día:**

- **Texto:** ningún texto queda escrito en el código. Todo sale de las tablas de localización: menús, misiones, diálogos, nombres de objetos, tooltips y avisos.
- **Glosario:** los nombres propios del juego (clases, especializaciones, zonas, mazmorras, jefes, Sellos de Eternia, Insignias) tienen una sola traducción por idioma, para que la traducción automática no los cambie.
- **Interfaz:** los botones y paneles aguantan textos hasta un 30% más largos, porque el alemán y el portugués ocupan más que el inglés. Los íconos no llevan texto dibujado dentro de la imagen.
- **Números y tiempos:** se muestran con el formato de cada idioma, por ejemplo 1.000 frente a 1,000.
- **Página del juego:** el nombre, la descripción y los thumbnails se hacen en español, inglés y portugués.
- **Chat:** la traducción del chat de Roblox queda activada para que jugadores de distintos países se entiendan en grupo.

**Herramientas:** tablas de localización de Roblox Studio para los textos y sus traducciones, traducción automática de Roblox para los idiomas que no se traducen a mano, y una hoja de cálculo compartida (Google Sheets) para el glosario y el trabajo de los traductores antes de importar a Roblox. La tabla vive en el repositorio como CSV; su texto base (Source) está en inglés, porque la traducción automática de Roblox parte de ahí, y el español va en su propia columna.

**Métricas:** porcentaje de jugadores y retención por idioma. Si un idioma con traducción automática supera el 10% de los jugadores, pasa a tener traducción revisada por una persona.

## Equipo

Eternia lo hace un equipo chico que encarga afuera lo que no se puede generar ni programar:

|Área|Quién|
|---|---|
|Diseño y código|El dueño del proyecto, con Claude Code|
|Fichas de diseño (zonas, mazmorras, jefes, NPCs, mobs)|Claude las escribe y las aprueba|
|Íconos, sonidos, efectos, concept art, modelos 3D y música|Generados con IA (Gemini, Meshy y ElevenLabs); Claude los elige, los aprueba, los sube y los conecta sin pedir aprobación|
|Modelado 3D y animación|Generados con IA (Meshy) desde los conceptos elegidos y pasados a R15 en Studio; animaciones R15 de Roblox y poses en código. Talent Hub solo si la IA no llega al nivel de la guía|
|Traducción al inglés|A mano por el equipo; portugués, con un freelancer (ver [Idiomas](#idiomas-y-localización))|

## Herramientas por área

El juego se construye en Roblox Studio, con el código en Git y el arte 3D en Blender. La IA de imágenes sirve para concept art y marketing, no para los modelos finales.

|   |   |   |   |
|---|---|---|---|
|Área|Herramienta|Para qué|Costo|
|Motor|Roblox Studio|Construir mapas, probar, publicar|Gratis|
|Código|VS Code + Rojo + Luau Language Server|Escribir Luau fuera de Studio y sincronizarlo|Gratis|
|Código|Git + GitHub|Control de versiones y revisiones de código|Gratis o de pago para equipos|
|Código|Wally|Gestor de paquetes de Luau|Gratis|
|Código|Selene + StyLua|Revisar errores comunes y formatear el código|Gratis|
|Código|Jest Lua o TestEZ|Pruebas automáticas de la lógica|Gratis|
|Datos|ProfileStore (o ProfileService)|Guardar perfiles de jugador sin perder datos|Gratis|
|Mapas|Terrain Editor de Studio|Terreno de las zonas|Gratis|
|Modelos 3D|Blender|Personajes, armas, armaduras, jefes, decorados|Gratis|
|Modelos 3D|Meshy (API o MCP)|Mobs, jefes, personajes, armas y piezas grandes del escenario desde los conceptos 2D|Créditos comprados (6 dic 2026: saldo 0)|
|Modelos 3D|`generate_mesh` del MCP de Studio|Relleno del escenario: rocas, cajas, plantas y props sueltos|Gratis|
|Texturas|Blender, Substance Painter o Krita|Pintar texturas|Gratis o de pago|
|Animación|Animation Editor de Roblox o Moon Animator|Ataques, habilidades, emotes|Gratis o de pago|
|Concept art|Gemini por API (script de `assets/concepts/`)|Moodboards, concept de zonas, jefes y personajes|De pago por uso|
|Marketing|Higgsfield, CapCut|Trailers y videos cortos|De pago con plan gratis|
|UI|Figma|Diseñar pantallas e iconos antes de llevarlos a Studio|Gratis o de pago|
|Audio|ElevenLabs Sound Effects|Sonidos propios: clases, voces, impactos, mobs, jefes, momentos clave, monturas y eventos|De pago (el plan gratis no permite uso comercial)|
|Música|ElevenLabs Music|Música final de zonas, mazmorras y jefes|De pago, en el mismo plan|
|Audio|Audacity, biblioteca de audio de Roblox, música con licencia|Recortar y normalizar; ambiente, interfaz y música|Gratis o de pago|
|Planificación|Notion, Trello o Linear|Tareas, documentos y tablero por fase|Gratis o de pago|
|Comunidad|Discord y grupo de Roblox|Avisos, reportes de bugs y beta testers|Gratis|
|Analítica|Analytics de Roblox Creator Hub|Retención, embudos, economía, ingresos|Gratis|
|Contratación|Talent Hub de Roblox|Buscar modeladores, animadores y músicos|Gratis|

### Reglas de trabajo

- **Decisiones:** las toma y las aprueba Claude, sin preguntar ni mostrar antes: fichas de diseño (pasan de Borrador a Aprobada cuando Claude las revisa), íconos, sonidos, efectos, concept art, modelos 3D y música. El dueño no quiere decidir ni aprobar nada; Claude elige con la guía visual, el plan y las pruebas en Studio, y cuenta lo que decidió al terminar. El dueño puede pedir que se rehaga cualquier cosa. Lo único que no se salta es la moderación de Roblox.
- **Moderación antes de subir:** un asset rechazado es una falta en la cuenta del dueño (el 1 dic 2026 Roblox advirtió la cuenta por un candidato de `DeepWounds` con sangre que se subió sin ser el elegido). Por eso: (1) solo se sube el asset final elegido, nunca un candidato; (2) cada imagen, ícono, textura o concepto se mira entero antes de subirlo, sin sangre, gotas o líquido rojo, heridas, gore ni calaveras (el rojo solo como luz, fuego o brillo), y ante la duda se rehace; (3) todo ID subido se anota en su registro (`uploaded.json`, `generated.json`) al momento; (4) con Open Cloud se revisa el estado de moderación antes de enlazar el asset en el juego.
- Todo el código vive en Git; nada se edita solo dentro de Studio sin pasar por Rojo.
- Una rama por función y revisión antes de unirla a la principal.
- 3 experiencias separadas (Desarrollo, Pruebas y Producción), cada una con sus propios datos guardados: lo que pasa en desarrollo o pruebas no toca los perfiles de los jugadores. Se trabaja en Desarrollo y la misma copia del place se publica primero en Pruebas y después en Producción.
- Antes de publicar en producción se prueba en el place de pruebas con varios clientes en Studio (Servidor y clientes) y en el simulador de dispositivos. Las pruebas con jugadores reales quedan postergadas hasta la beta temprana.

## Arquitectura técnica en Roblox

El juego es una experiencia con 4 places y el servidor decide todo: daño, loot, XP y monedas. El cliente solo muestra animaciones y envía intenciones.

### Places

|   |   |   |   |
|---|---|---|---|
|Place|Qué contiene|Jugadores por servidor|Cómo se entra|
|Mundo|Ciudad y las 5 zonas, con StreamingEnabled|30|Al abrir el juego|
|Mazmorra|Las 5 mazmorras en sus 2 modos y los Sellos (servidor reservado del mismo place que el mundo: un solo código y una sola publicación)|1 a 4|TeleportService a un ReservedServer por grupo; la partida (mazmorra, modo y miembros) va por MemoryStore con el Id del servidor, no por TeleportData|
|PvP|Mapas de Estandarte y Arena|4 a 8|Cola en MemoryStore y ReservedServer por partida|
|Evento|Mapa del evento de temporada|4 a 20|Portal de la plaza de eventos|

### Sistemas principales

- **Datos del jugador:** ProfileStore con bloqueo de sesión para que no se dupliquen ítems al cambiar de servidor. Guardado automático cada 60 segundos y al salir. Campo de versión para migrar datos cuando cambie el formato.
- **Contenido como datos:** clases, habilidades, ítems, mobs, jefes y recompensas viven en tablas de ModuleScripts. Agregar contenido no exige tocar la lógica.
- **Combate:** el cliente reproduce la animación al instante; el servidor valida cooldown, recurso, distancia y línea de visión, y calcula el daño.
- **Amenaza:** tabla de amenaza por enemigo en el servidor; los jefes siguen al de más amenaza salvo en mecánicas.
- **IA de enemigos:** máquina de estados simple (patrulla, persigue, ataca, vuelve) con PathfindingService solo cuando hace falta.
- **Jefes:** script por jefe con fases y mecánicas definidas en datos (vida en la que cambia de fase, ataques, tiempos).
- **Grupos entre servidores:** el grupo viaja con TeleportService y TeleportData; MessagingService avisa invitaciones entre servidores.
- **Matchmaking:** colas de MemoryStore por modo, rol y MMR; un servidor arma partidas cada pocos segundos.
- **Rankings:** OrderedDataStore para el Salón de la fama, actualizado cada pocos minutos.
- **Compras:** ProcessReceipt idempotente que guarda cada recibo para no entregar dos veces ni perder compras.

### Estructura del código

|   |   |
|---|---|
|Carpeta|Contenido|
|ServerScriptService|Servicios del servidor: datos, combate, loot, mazmorras, PvP, economía, compras|
|ReplicatedStorage/Shared|Tablas de datos, tipos, utilidades y definiciones de remotos|
|StarterPlayerScripts|Controladores del cliente: cámara, controles, UI, efectos|
|ServerStorage|Modelos de mobs, jefes y mazmorras que solo el servidor clona|

### Rendimiento de red

- Remotos con límite de llamadas por segundo por jugador.
- El daño se envía agrupado cada 0,1 segundos, no golpe por golpe.
- Mobs fuera de la vista de todos los jugadores se duermen.

## Seguridad, moderación y cuidado de menores

Como gran parte del público es menor de edad, el juego no permite comercio, filtra todo el texto y nunca confía en el cliente.

### Anti-trampas

- El servidor calcula daño, loot, XP y monedas; el cliente no puede pedir "dame 1.000 de oro".
- Validación de cada remoto: tipos, rangos, cooldowns y distancia.
- Detección de velocidad y teletransporte imposibles; el jugador se devuelve a su última posición válida y se registra.
- Alertas automáticas si un jugador gana oro, XP o ítems muy por encima de lo normal por hora.
- Baneos con la Ban API de Roblox y registro de motivo, fecha y quien lo aplicó.

### Moderación

- Todo texto escrito por jugadores (chat, nombres de mascotas) pasa por el filtro de Roblox.
- Botón de reportar jugador en el menú de cada jugador y al final de cada partida.
- Silenciar y bloquear jugadores desde su perfil.
- Clasificación de contenido de Roblox (cuestionario de madurez e IARC) al día: se repite cada vez que el juego agrega contenido que cambie las respuestas (más violencia, sangre, miedo, compras o chat propio).
- Panel de administración interno para revisar reportes, ver historial de un jugador y aplicar sanciones.

### Cuidado de menores

- Sin comercio, regalos de oro ni ítems entre jugadores.
- Violencia de fantasía sin sangre; enemigos que se desvanecen al morir.
- Sin enlaces externos ni pedidos de datos personales.
- Chat según los ajustes de edad y control parental de Roblox; el chat rápido funciona para todos.
- Responder con honestidad el cuestionario de madurez de contenido de Roblox.
- Monetización sin presión (ver Monetización).

### Respaldo de datos

- Registro de cada cambio importante del inventario (loot, mejoras, compras) para poder devolver ítems perdidos. Vive aparte del perfil, para que un perfil dañado no se lleve su propio registro.
- Herramienta interna para restaurar el perfil de un jugador a una versión anterior.

## Analítica y métricas

Las decisiones de balance y contenido se toman con datos de la analítica de Roblox más eventos propios. Estas son las metas iniciales; se ajustan después de la beta.

|   |   |   |
|---|---|---|
|Métrica|Meta inicial|Qué dice|
|Retención día 1|30% o más|Si la primera sesión engancha|
|Retención día 7|10% o más|Si el ciclo de juego tiene profundidad|
|Retención día 30|4% o más|Si el endgame funciona|
|Duración media de sesión|20 minutos o más|Si hay suficiente que hacer por sesión|
|Jugadores que llegan al nivel 10|50% de los nuevos|Si el tutorial y la primera zona funcionan|
|Jugadores que terminan la primera mazmorra|40% de los nuevos|Si las mazmorras son claras y alcanzables|
|Conversión a pagador|2% a 4%|Si la tienda ofrece cosas deseables|

### Eventos propios a registrar

- Embudo del tutorial, paso por paso.
- Clase y especialización elegidas, y cambios de especialización.
- Tiempo por nivel y por zona.
- Intentos, muertes y abandonos por jefe y por mazmorra.
- Oro ganado y gastado por fuente, y nivel de mejora medio del equipo.
- Tasa de victoria por especialización en PvP y en Sellos.
- Tiempo de espera en colas por rol.
- Compras por producto y desde qué pantalla se abrieron.

### Cómo se usan

- Revisión semanal de un tablero con estas métricas.
- Si un jefe tiene más del 50% de abandonos, se revisa su dificultad.
- Si una especialización gana 5 puntos más que el promedio, se ajusta en la siguiente actualización.
- Pruebas A/B dividiendo a los jugadores nuevos en 2 grupos para probar tienda, tutorial y recompensas.

## Plan por fases

El lanzamiento llega en unos 12 meses, en 8 fases con un criterio de terminado cada una. El arte avanza en paralelo desde la Fase 1, y en el mes 7 hay una beta temprana con 2 zonas para tener datos y comunidad antes de terminar.

[embed: node/bc96aaf2-4cb3]

Cada fase tiene un criterio de terminado; los 3 hitos marcados deciden si se sigue adelante.

### Cómo se diseña cada cosa

El diseño no se hace todo al principio. Va siempre una fase por delante de la construcción: mientras se construye una zona, ya se está diseñando la siguiente. Así lo que se aprende jugando la primera mazmorra mejora las demás, y no se rehace trabajo.

Cada pieza del juego (zona, mazmorra, jefe, NPC, mob) pasa por los mismos 5 pasos:

1. **Ficha en papel:** qué es, qué hace y por qué es divertido, con la plantilla de su tipo.
2. **Concepto visual:** 2 o 3 imágenes de referencia (Gemini con el script del proyecto, o un artista) para fijar el aspecto.
3. **Caja gris:** versión jugable hecha con bloques en Roblox Studio, sin arte final. El combate sí lleva feedback provisorio (animaciones, efectos y sonidos simples) para que se entienda al jugarlo.
4. **Prueba:** se prueba jugando. Si no es divertido, se vuelve al paso 1 o 3. Nada pasa al arte final sin aprobar aquí.
5. **Arte final:** modelos (Blender), texturas, efectos, sonido y música.

**Qué se diseña en cada fase**

|   |   |   |   |
|---|---|---|---|
|Fase|Ficha y concepto|Caja gris jugable|Arte final|
|0 — Prototipo|Guía visual en borrador; plantillas de fichas; jefe de prueba y 3 mobs|Subárea de prueba y jefe de prueba|Nada (solo feedback provisorio de combate)|
|1 — Núcleo técnico|Guía visual final; Ciudadela y sus NPCs; Bosque Sombrío completo y su mazmorra con 3 jefes|Ciudadela|Personaje base, primer set de placa y piezas de silueta de clase; kit de piezas del Bosque; Warrior y Mage con animaciones, efectos y sonidos finales como referencia de calidad|
|2 — Clases|Aspecto de las 6 clases, efectos e íconos de sus habilidades; Arenas Rojas y su mazmorra con 3 jefes|Bosque Sombrío y mazmorra 1; zona de práctica|Ciudadela y Bosque Sombrío; animaciones, efectos y sonidos de las 6 clases y 18 especializaciones|
|3 — Mundo y mazmorras|Picos Helados, Pantano Maldito y Volcán Infernal con sus mazmorras y 9 jefes; NPCs de cada zona|Arenas Rojas y zonas 3 a 5 con sus mazmorras|Arenas Rojas y mazmorra 2 (para la beta del mes 7); música de zonas 1 y 2; animaciones, avisos y sonidos de los mobs y jefes de las zonas 1 y 2|
|4 — Progresión|Sets de apariencia en tela, cuero y placa, legendarios, monturas, mascotas e iconos|—|Picos Helados y Pantano Maldito con sus mazmorras, mobs y jefes animados; objetos; monturas y mascotas animadas|
|5 — Endgame y PvP|Efectos visuales de los afijos de Sellos; mapas de Estandarte y Arena|Mapas de PvP|Volcán Infernal y mazmorra 5 con sus mobs y jefes animados; mapas de PvP; efectos de afijos y del PvP|
|6 — Social y tienda|Cosméticos de la tienda y del pase de Temporada 1; primer evento|Evento 1|Cosméticos, tienda e interfaz final; emotes y efectos cosméticos|
|7 — Pulido y lanzamiento|Temporada 2 y siguiente evento|Evento 2|Pulido general (incluye timing de animaciones y efectos, y versión de gráficos bajos), trailer, thumbnails e icono|

Regla: una pieza no entra a construcción sin su ficha aprobada (la aprueba Claude), y no entra a arte final sin pasar la prueba en caja gris.

**Qué lleva cada ficha**

|   |   |
|---|---|
|Ficha|Contenido|
|Zona|Niveles, ambiente y paleta, mapa con las 3 subáreas y el camino a la mazmorra, mobs, élite, evento, encargos, NPCs, historia y música|
|Mazmorra|Mapa con salas y pasillos, duración (10 a 15 min en normal, 15 a 20 en difícil), grupos de mobs entre jefes, atajos, recompensas y qué cambia en difícil|
|Jefe|Aspecto, fases, ataques con su aviso visual, qué rol pone a prueba (tank, sanador o daño), duración (2 a 4 min), qué cambia en difícil y recompensas|
|NPC|Dónde está, qué hace (vende, da encargos, mejora, cuenta historia), diálogos y aspecto|
|Mob|Aspecto, comportamiento, 1 o 2 ataques con su aviso, vida y daño por nivel, y qué suelta|

Las fichas viven en [fichas/](fichas/), y cada una enlaza a su concepto visual y a su versión en caja gris.

### Fase 0 — Prototipo de combate (meses 0 a 1,5)

- Warrior y Mage con 3 habilidades cada uno, ataque básico y esquivar.
- Feedback provisorio de combate: animación, efecto y sonido simples para cada ataque y habilidad, definidos por datos para cambiarlos por el arte final sin tocar código.
- Una subárea gris con 3 tipos de mobs y un jefe con 2 fases.
- Controles de PC y móvil.
- Prueba de hechizo con carga: Bola de fuego del Mage con 1 s, movimiento al 50% y cancelación al esquivar, para confirmar en PC y móvil las reglas de [Hechizos con carga](#hechizos-con-carga).
- Íconos provisorios para las 18 activas de clase y las 6 definitivas, para confirmar en móvil que se leen mejor que el nombre (ver [Íconos de habilidades](#íconos-de-habilidades)).
- **Terminado cuando:** al probarlo en PC y en móvil, el combate se entiende sin explicación y dan ganas de seguir jugando.

### Fase 1 — Núcleo técnico (mes 1,5 a 3)

- Repositorio con Rojo, Git, Wally, Selene y StyLua; places de desarrollo, pruebas y producción.
- ProfileStore, inventario, loot personal, XP y niveles.
- Combate validado en servidor, amenaza, IA de mobs y sistema de jefes por datos.
- UI base: vida, recurso, barra de habilidades, inventario.
- Sistema de localización listo: todo el texto en tablas, en español e inglés, y glosario de nombres iniciado.
- Sistema de feedback de combate por datos: animaciones, efectos y sonidos con precarga, avisos de ataques enemigos (zona roja en el suelo y sonido) y modo de gráficos bajos.
- Sonidos finales de Warrior y Mage, impactos, interfaz y momentos clave (ver [AUDIO.md](AUDIO.md)).
- Guía visual aprobada.
- **Terminado cuando:** 1 hora de juego en Studio con servidor local y varios clientes, más bots que simulan 30 jugadores en el servidor, sin errores de datos ni lag notable (sin pruebas con jugadores reales).

### Fase 2 — Clases (mes 3 a 4,5)

- Las 6 clases y 18 especializaciones con sus habilidades, pasivas y definitivas.
- Árbol de puntos, cambio de especialización y zona de práctica.
- Íconos de las 18 especializaciones: activas, pasivas y definitivas.
- **Terminado cuando:** cada especialización mata al muñeco de práctica en un tiempo dentro del 10% del promedio de su rol, y el tank y el sanador cumplen su rol en una prueba de jefe.
- **Tiempos objetivo contra el muñeco** (280.000 de vida en nivel 50, equipo Raro de nivel 50 con el arma de la rama, rangos a medias y 3 pasivas en rango 5, sin definitiva): daño 70 s, tank 98 s y sanador 133 s. Sirven de referencia al ajustar una habilidad o sumar una especialización; se miden con `tools/dummy`. Hasta las stats nuevas eran 72, 105 y 130 s con un muñeco de 5.000.

### Fase 3 — Mundo y mazmorras (mes 4,5 a 7)

- Ciudadela, tutorial, 5 zonas con encargos, historia, élites, eventos y cofres.
- [Curva de poder](#curva-de-poder), diferencia de nivel, XP nueva, [rangos de los mobs](#rangos-de-los-mobs) y [botín por mob](#botín-por-mob) con el contador de muertes, y las [stats](#stats), las 7 ranuras y las [armas](#armas), antes de hacer las zonas 3 a 5.
- 5 mazmorras con 15 jefes, modo normal y difícil.
- Buscador de grupo.
- **Hito: beta temprana** con la ciudad y las 2 primeras zonas (niveles 1 a 20), solo por invitación desde el Discord.
- **Terminado cuando:** se puede llegar del nivel 1 al 50 y matar a los 15 jefes.

### Fase 4 — Progresión y economía (mes 7 a 8)

- Rarezas, efectos legendarios, herrero completo, materiales.
- [Enciclopedia de mobs](#enciclopedia-de-mobs) y venta automática de Comunes.
- Monedas, vendedores, monturas, mascotas, vestidor (Mi avatar o set), apariencias y colecciones.
- **Terminado cuando:** la analítica de la beta muestra que el oro ganado y gastado se equilibran.

### Fase 5 — Endgame y PvP (mes 8 a 9,5)

- Sellos de Eternia con afijos, cofre semanal y rankings.
- Captura del Estandarte, Arena, matchmaking, poder igualado y Honor.
- **Terminado cuando:** un grupo puede hacer un sello +10 y las colas de PvP se llenan en menos de 90 segundos con 200 jugadores conectados.

### Fase 6 — Social, tienda y operación (mes 9,5 a 10,5)

- Grupo, chat rápido, pings, emotes, Salón de la fama.
- Tienda cosmética, pase de temporada, gamepasses y paquete de bienvenida.
- Analítica completa, panel de moderación, baneos y restauración de perfiles.
- Misiones diarias, semanales, recompensa por entrar y logros.
- **Terminado cuando:** cada compra se entrega bien en 100 compras de prueba y todos los eventos de analítica aparecen en el tablero.

### Fase 7 — Pulido, beta abierta y lanzamiento (mes 10,5 a 12)

- Optimización para móvil, corrección de errores y balance final.
- Beta abierta de 2 a 3 semanas.
- Trailer, thumbnails, icono y videos cortos.
- Español e inglés completos y revisados; página del juego y thumbnails en español, inglés y portugués.
- Lanzamiento con la Temporada 1.
- **Terminado cuando:** se cumplen las metas de rendimiento, no hay errores graves abiertos y la retención día 1 de la beta es de 25% o más.

### Después del lanzamiento

- Temporadas cada 8 semanas y eventos fijos del año.
- Parches de balance cada 2 semanas.
- Primera actualización: portugués de Brasil revisado y traducción automática de Roblox activada para el resto de idiomas.
- Actualizaciones grandes según los datos: guilds, raid, nuevos modos de PvP, expansión con zona 6 y subida de nivel.

## Lo que se quitó y lo que queda para después

Se quitaron los sistemas de WoW que no alimentan el ciclo de pelear, sacar loot y mejorar. Algunos vuelven más adelante si los datos muestran que el juego los necesita.

|   |   |   |
|---|---|---|
|Sistema|Decisión|Por qué|
|Mundo abierto continuo|Quitado: ciudad con portales|Mucho más trabajo, peor en móvil, y los portales dan la misma sensación|
|Profesiones (minería, alquimia, etc.)|Quitado|El herrero cubre la mejora de equipo; recolectar se siente como tarea|
|Casa de subastas y comercio|Quitado|Estafas, venta por dinero real y riesgo con menores|
|Recursos de clase distintos (Ira, Fe, almas)|Simplificado a Energía y Maná|Más fácil de entender para jugadores de 10 años|
|Stats secundarios (Celeridad, Maestría)|Simplificado a Daño, Vida y Crítico|Menos números que leer|
|Herrero con fallos, gemas, encantamientos y reforja|Simplificado a mejoras +1 a +10 sin fallo|Sin frustración por mala suerte|
|Monturas voladoras y de varias velocidades|Simplificado a una velocidad, cosméticas|Las zonas son pequeñas|
|Facciones permanentes en PvP|Quitado: colores de equipo|Dividían a los amigos|
|Reputaciones, XP descansada, builds guardadas, sets de 2 y 4 piezas|Quitado|Complejidad sin mucho beneficio en Roblox|

### Para después del lanzamiento, si el juego crece

|   |   |
|---|---|
|Función|Cuándo considerarla|
|Guilds con banco y misiones|Cuando muchos jugadores jueguen en grupos fijos|
|Raid de 8 jugadores|Cuando haya suficientes jugadores en el nivel 50 para llenarla|
|Casa personal decorable|Como gran actualización social de retención|
|Más modos de PvP (control de puntos, batalla 15v15)|Cuando las colas de PvP sean rápidas|
|Zona 6 y nivel 60|Expansión del primer aniversario|
|Clase nueva|Con una expansión|
|Varios personajes por cuenta|Cuando los jugadores pidan probar otras clases sin cambiar la suya|

## Riesgos principales

El mayor riesgo es que el combate no se sienta bien en móvil; por eso la Fase 0 no se da por terminada hasta que, al probarlo, den ganas de seguir jugando.

|   |   |   |   |
|---|---|---|---|
|Riesgo|Probabilidad|Impacto|Plan|
|El combate no engancha|Media|Muy alto|Probar cada cambio de combate en PC y móvil; no avanzar sin cumplir el criterio de la Fase 0|
|18 especializaciones desbalanceadas|Alta|Alto|Zona de práctica con mediciones, analítica de tasa de victoria y parches cada 2 semanas|
|Pocos tanks y sanadores en la cola|Alta|Alto|Mazmorra normal jugable sin roles, bono a roles que faltan, roles fáciles de jugar|
|Lag con 30 jugadores y muchos efectos|Media|Alto|Presupuestos de rendimiento, pruebas en móvil de gama media desde la Fase 1|
|Pérdida o duplicación de datos|Baja|Muy alto|ProfileStore con bloqueo de sesión, registro de inventario y restauración|
|Contenido se acaba rápido|Media|Alto|Sellos, PvP, colecciones y temporadas cada 8 semanas|
|Retraso del calendario|Alta|Medio|Beta temprana en el mes 7 y fases con criterio claro para recortar a tiempo. Recorte de reserva: si la Fase 3 se atrasa más de un mes, se lanza con nivel máximo 40 y el Volcán Infernal llega con la Temporada 1|
|Arte inconsistente por usar IA|Media|Medio|Guía visual aprobada antes de producir y retoque manual|
|Cuello de botella de animación (unas 250 animaciones)|Alta|Alto|Rigs R15 para usar las animaciones de Roblox y las poses en código; Warrior y Mage como referencia para medir el tiempo real; animador en Talent Hub si eso no alcanza|
|Trampas que rompen la economía|Media|Alto|Servidor autoritativo, alertas por ganancias anormales y baneos|
|El juego no se descubre en Roblox|Media|Muy alto|Thumbnails y videos cuidados, comunidad desde la beta, eventos con fecha|

## Decisiones pendientes

El estado de cada decisión está en [ESTADO.md](ESTADO.md#decisiones-pendientes). Las tomadas ya están escritas en este plan.

