# Eternia — Estado del proyecto

Resumen de lo hecho y lo pendiente. El diseño completo está en [PLAN.md](PLAN.md); el catálogo de sonidos, en [AUDIO.md](AUDIO.md); las reglas de arte, en [GUIA-VISUAL.md](GUIA-VISUAL.md) y su [anexo técnico](GUIA-VISUAL-TECNICA.md).

**Fase actual:** 1 — Núcleo técnico · **Última actualización:** 28 nov 2026

## Fases

| Fase | Meses | Estado | Terminado cuando |
|---|---|---|---|
| 0 — Prototipo de combate | 0 a 1,5 | 🟢 Terminada | Al probarlo en PC y móvil, el combate se entiende sin explicación y dan ganas de seguir |
| 1 — Núcleo técnico | 1,5 a 3 | 🟡 En curso | 1 hora en Studio con varios clientes y bots que simulan 30 jugadores, sin errores de datos ni lag notable |
| 2 — Clases | 3 a 4,5 | ⚪ Pendiente | Cada especialización mata al muñeco dentro del 10% del promedio de su rol; tank y sanador cumplen en prueba de jefe |
| 3 — Mundo y mazmorras | 4,5 a 7 | ⚪ Pendiente | Se llega del nivel 1 al 50 y se matan los 15 jefes (hito: beta temprana, zonas 1 y 2) |
| 4 — Progresión y economía | 7 a 8 | ⚪ Pendiente | El oro ganado y gastado se equilibran en la analítica de la beta |
| 5 — Endgame y PvP | 8 a 9,5 | ⚪ Pendiente | Un grupo hace un sello +10 y las colas de PvP se llenan en menos de 90 s con 200 jugadores |
| 6 — Social, tienda y operación | 9,5 a 10,5 | ⚪ Pendiente | 100 compras de prueba entregadas bien y todos los eventos de analítica en el tablero |
| 7 — Pulido y lanzamiento | 10,5 a 12 | ⚪ Pendiente | Metas de rendimiento cumplidas, sin errores graves y retención día 1 de la beta ≥ 25% |

Estados: ⚪ Pendiente · 🟡 En curso · 🟢 Terminada

## Fase 0 — Tareas

### Preparación del proyecto
- [x] Proyecto Rojo creado y subido a GitHub
- [x] Selene, StyLua y Wally agregados con Rokit
- [x] Estructura de carpetas: `Services/` (servidor), `Controllers/` (cliente), `Data/` y `Remotes` (compartido)
- [x] Remotos con límite de llamadas por segundo por jugador (`RateLimiter` + `Remotes.OnServerEvent`)
- [x] Place guardado en Roblox (privado), con permisos de MCP para subir assets desde `assets/audio`
- [x] Clave de ElevenLabs en `.env` (ignorado por Git)

### Combate
- [x] Ataque básico del Warrior validado en servidor (distancia, cooldown, daño) — combo de 3 golpes 12/12/22
- [x] Muñeco de práctica con barra de vida, números de daño y reacción al golpe
- [x] Esquivar: dash con 2 cargas que se recuperan en 4 s (Q; 16 studs, 0,3 s de invulnerabilidad)
- [x] Warrior: 3 habilidades — Tajo (1), Grito de batalla (2), Embestida (3); Energía generada por el ataque básico
- [x] Las otras 5 clases con su ataque básico y sus 3 activas de clase, validadas en servidor:
  - Paladín: maza (2 golpes), Golpe sagrado, Consagración, Luz sanadora
  - Ranger: disparo rápido, Disparo potente, Lluvia de flechas, Retirada
  - Mage: proyectil mágico, Orbe arcano, Parpadeo, Bola de fuego (se usa en vez de Barrera de maná para probar daño en área y quemadura)
  - Sacerdote: rayo de luz, Castigo, Curación, Nova sagrada
  - Brujo: descarga de sombra, Corrupción, Drenar vida, Explosión de sombra
- [x] Maná: empieza lleno, se recupera 2% por segundo y un poco con el ataque básico; la barra muestra Energía o Maná según la clase
- [x] Selector de clase provisorio (arriba a la izquierda) hasta que exista la selección de personaje
- [x] Fijar objetivo automático (enemigo visible más cerca del centro de la pantalla) y T para cambiar; anillo rojo bajo el objetivo

### Feedback de combate (provisorio, se cambia por el arte final)
- [x] Sistema por datos: cada ataque y habilidad indica su animación, efecto y sonido (`Data/Feedback`, `Data/Poses`)
- [x] Warrior: animaciones del combo, Tajo, Grito, Embestida y esquivar (poses en código, sin assets)
- [x] Warrior: efectos (arco del tajo, onda del grito, estelas, chispa de impacto) y sonidos
- [x] Sonidos propios del Warrior, esquivar e impactos generados con ElevenLabs y subidos a Roblox
- [x] Las otras 5 clases: poses, efectos (proyectiles, rayos, columnas de luz, explosiones, zona en el suelo, lluvia de flechas), arma provisoria y 22 sonidos con ElevenLabs
- [x] Impactos por tipo (arma, maza, flecha, arcano, fuego, sombra) y números verdes de curación

### Enemigos y zona
- [x] Subárea de prueba en caja gris, armada en código (`ArenaService`): fogata de aparición, entrada, 3 campamentos, plataforma con rampa y arena del jefe
- [x] 3 tipos de mobs con IA simple (patrulla, persigue, ataca, vuelve): Goblin Saqueador, Araña Escupidora y Lobo Gris (`MobService`, datos en `Data/Mobs`)
- [x] Avisos de ataques enemigos: zona roja en el suelo que se llena hasta el golpe; el daño cae donde se avisó, así que se evita saliendo o esquivando
- [x] Los jugadores reciben daño y mueren; el esquivar los hace invulnerables ("Esquivado"); números rojos de daño recibido
- [x] Jefe de prueba con 2 fases: Ogro del Claro (Garrotazo, Pisotón; en fase 2 Lluvia de rocas y 2 goblins de ayuda), barra de jefe arriba de la pantalla
- [x] Sonidos propios de mobs y jefe con ElevenLabs (16, subidos a Roblox)

### Controles
- [x] PC: teclas 1 a 6, Q esquivar, R definitiva. Los espacios 4 a 6 no se muestran hasta las especializaciones de la Fase 2 (antes se veían bloqueados)
- [x] Definitiva con barra de carga: se llena con el daño hecho, la curación y el daño recibido (doble); unas 2 por pelea contra el jefe de prueba. Una definitiva provisoria por clase: Torbellino, Martillo del alba, Andanada, Lluvia de meteoros, Himno divino y Pacto de sombras
- [x] Móvil: botones en arco alrededor del pulgar derecho (ataque, saltar, 1 a 3, esquivar con cargas, definitiva que se enciende al cargar y cambiar objetivo); reemplaza el botón de salto de Roblox. Probado en el simulador de iPhone 17 Pro y en un celular real
- [x] Las habilidades con objetivo respetan el foco: van al enemigo fijado o no se usan si está lejos
- [ ] Teclas reasignables (en el menú de opciones) — pasa a la Fase 1
- [x] Íconos en los botones por datos (campo `Icon`); el nombre se ve al pasar el mouse o con el dedo apretado
- [x] Íconos de las 18 activas de clase y las 6 definitivas: pintados con IA (Gemini), elegidos y subidos a Roblox ([PLAN.md](PLAN.md#íconos-de-habilidades))
- [x] Efectos, arma provisoria y acento de la UI de cada clase con su color nuevo ([GUIA-VISUAL.md](GUIA-VISUAL.md#código-de-color-de-combate-reservado))
- [ ] Confirmar en el celular que los íconos se leen mejor que el nombre y que el toque corto usa la habilidad (en el simulador no se pudo probar el toque corto) — **postergado**: por ahora solo Studio y simulador
- [x] Prueba de hechizo con carga: Bola de fuego del Mage con 1 s, movimiento al 50% y esquivar que cancela sin gastar; probada en PC y móvil (reglas en [PLAN.md](PLAN.md#hechizos-con-carga))

### Publicación de prueba
- [x] Juego publicado en privado como "Eternia — Desarrollo", con descripción y género
- [x] Clasificación de contenido: Minimal en Roblox, E (ESRB) y PEGI 3, sin restricciones por región
- [x] Cuentas de prueba con permiso Playtest (luis_gomu y tiburonssin1991); se entra con el enlace o el QR del juego
- [ ] Confirmar que las cuentas de prueba entran al juego (el botón Jugar salía en gris antes de la clasificación) — **postergado**: por ahora solo Studio y simulador
- [ ] Prueba de rendimiento en la tablet Redmi — **postergado**: por ahora solo Studio y simulador

### Diseño (fuera del código)
- [x] Guía visual en borrador: [GUIA-VISUAL.md](GUIA-VISUAL.md), con anexo técnico [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md) (presupuestos orientativos, fichas y checklist)
- [x] Conceptos 2D de los 3 conceptos de prueba y de la toma conjunta aprobados: [assets/concepts/](../assets/concepts/) (generados con Gemini desde las fichas del anexo)
- [x] 3 conceptos de prueba en 3D (Warrior con armadura, Goblin Saqueador, rincón del Claro del Molino) aprobados juntos con la checklist del anexo (la parte de rendimiento en la tablet, postergada) — terminado en la Fase 1
- [ ] Medir en los dispositivos de prueba (tablet Redmi para rendimiento; Poco X8 Pro e iPhone para lectura): distancia de cámara, luz (Voxel o ShadowMap) y presupuestos por escena — **postergado**: por ahora solo Studio y simulador
- [x] Plantillas de fichas (zona, mazmorra, jefe, NPC, mob) — ver [fichas/](fichas/)
- [x] Fichas del jefe de prueba y los 3 mobs llenas (estado: En caja gris)
- [x] Ojos ámbar del Goblin provisorio (`#E67814`), sin el rojo de peligro
- [x] Ojos ámbar también en la Araña y el Ogro provisorios: ningún enemigo tiene ojos rojos

## Fase 1 — Tareas

### Pasan de la Fase 0
- [x] 3 conceptos de prueba en 3D (Warrior, Goblin Saqueador, rincón del Claro del Molino) aprobados con la checklist del anexo; son la base para aprobar la guía visual
  - [x] Goblin Saqueador: hecho con Meshy y en juego (`ServerStorage.MobModels.Goblin`), aprobado por el dueño. Se aceptan para la prueba 3.721 triángulos con el garrote (tope 3.000), textura de 2K (tope 512 px) y ojos pintados en la textura en vez de Neon; se revisan al medir rendimiento
  - [x] Warrior: por defecto con "Mi avatar" y espada ancha (`ServerStorage.Gear.WarriorSword`); con el set elegido, la placa del Guardián de Raíz Negra (`ServerStorage.ClassBodies.RootGuardianPlate`, set `RootGuardian` en `Data/Sets`). Probados los dos en el Claro y aprobados por el dueño (28 nov 2026). El Warrior viejo de Meshy queda en `ClassBodies.Warrior` sin usarse
  - [x] Rincón del Claro del Molino: armado en el place (`Workspace.ClaroConcepto`, en x = 400) con 10 objetos de Meshy (molino, 3 árboles, roca, piedra con cristal, tienda, caja, barril, fogata), terreno de pasto con camino y luz de bosque, con caras planas (`assets/models/flat_shade.py`) y follaje mate; aprobado por el dueño (28 nov 2026). Se aceptan para la prueba los árboles de unos 860 triángulos (la ficha pide menos de 800) y el morado saturado; se revisan al medir rendimiento
- [ ] Teclas reasignables en el menú de opciones

### Del plan
- [x] Pieza de silueta de las 6 clases como accesorio rígido, ajustada a mano y probada en avatares de bloques, altos y de la comunidad. Las 6 están puestas, aprobadas y probadas en el avatar del dueño, en uno alto y delgado (proporciones tipo Rthro) y en dos paquetes de cuerpo del catálogo (Robobasura y Mujer, `assets/models/silhouettes/`); también probadas sobre el cuero y la tela de Raíz Negra, aprobados por el dueño (28 nov 2026). La túnica de tela revisada de cerca en Play al caminar, de lado, de frente y de espaldas (`assets/models/sets/root-guardian-cloth/tunica-caminando.jpg`): la falda sigue a las piernas sin abrirse ni dejar huecos
  - [x] Hombreras del Warrior: malla de Meshy (`ServerStorage.Gear.WarriorPauldron`, 778 triángulos, textura 256 px) pegada al torso en la unión del hombro por datos (`Data/Feedback.Silhouettes`), con tamaño según el ancho del torso. Probadas en Studio con el avatar del dueño y con el set de Raíz Negra y aprobadas por el dueño (28 nov 2026). Con los brazos arriba (pose del Grito, `assets/models/warrior/hombreras-grito-*.jpg`) no tocan la cabeza: los brazos salen por debajo
  - [x] Escudo del Paladín: malla de Meshy (`ServerStorage.Gear.PaladinShield`, 656 triángulos, textura 256 px) en la mano izquierda en lugar del escudo provisorio, girado 45° hacia afuera y adelante. Las manos de los cuerpos en pose T se compensan (`TPose` en `Data/Sets`). Probado en Studio con el avatar del dueño y con el set de Raíz Negra y aprobado por el dueño (28 nov 2026)
  - [x] Capucha y carcaj del Ranger: mallas de Meshy (`Gear.RangerHood`, 736 triángulos, y `Gear.RangerQuiver`, 712) con textura de 256 px. La capucha va en la cabeza con un forro (`Gear.RangerHoodLining`) que tapa su hueco de atrás y oculta el pelo y los sombreros del avatar; el carcaj, cruzado en la espalda. Probados en Studio con el avatar del dueño y aprobados por el dueño (28 nov 2026); probados también sobre el cuero de Raíz Negra
  - [x] Sombrero puntiagudo del Mage: malla de Meshy (`Gear.MageHat`, 696 triángulos, textura 256 px, Fabric) en la cabeza, con la punta hacia atrás y ocultando el pelo y los sombreros del avatar. Probado en Studio con el avatar del dueño (`assets/models/mage/mage-*.jpg`) y aprobado por el dueño (28 nov 2026); probado también sobre la tela de Raíz Negra
  - [x] Aro del Sacerdote: toro low-poly generado por script (`assets/models/priest/make_halo.py`, 240 triángulos, sin Meshy) en `Gear.PriestHalo`, Neon dorado suave (`#F0C878`), flotando sobre el pelo e inclinado 20° hacia la cámara de juego. Probado en Studio con el avatar del dueño (`assets/models/priest/sacerdote-*.jpg`) y aprobado por el dueño (28 nov 2026)
  - [x] Capucha con cuernos del Brujo: malla de Meshy (`Gear.WarlockHood`, 755 triángulos, textura 256 px, Fabric) en la cabeza; salió cerrada por detrás, así que no lleva forro, y oculta el pelo y los sombreros del avatar. Probada en Studio con el avatar del dueño (`assets/models/warlock/brujo-*.jpg`) y aprobada por el dueño (28 nov 2026); probada también sobre la tela de Raíz Negra
  - [ ] Probar el escudo del Paladín con la Embestida y el combo
  - Flujo de cada pieza: una sola imagen con Meshy (`nano-banana-2`, 6 créditos) en `assets/models/<clase>/`, se muestra al dueño; si la aprueba, 3D con Meshy (`meshy-t2` smart-topology ~700 + textura `meshy-n1`, 15 créditos); `flat_shade.py --texture 256`; subir como `Model` con Open Cloud a `ServerStorage.Gear`; ponerla por datos en `Feedback.Silhouettes`; probar en Play con el avatar del dueño (de frente y de espaldas) y, si hay, con un set; registrar en `assets/models/generated.json`, guardar el place y cerrar con `cerrar-cambio`
- [x] Concepto 2D de los 8 sets de apariencia (5 mazmorras, PvP, Temporada 1 y bienvenida), cada uno en tela, cuero y placa, con nombres puestos por script; diseño en [fichas/apariencias/sets.md](fichas/apariencias/sets.md)
- [x] Modo "Mi avatar" por defecto y modo "set" elegible por datos (`Armor` en `Data/Classes`, `Data/Sets`, atributo `AppearanceSet` del jugador); el vestidor que lo elige llega con las apariencias en la Fase 4
- [ ] Places de desarrollo, pruebas y producción
- [x] ProfileStore, inventario, loot personal, XP y niveles
  - [x] Perfil del jugador con ProfileStore (`DataService`, paquete de Wally en `ServerPackages`): bloqueo de sesión, guardado automático y al salir, `Version` para migrar, y la clase elegida se guarda. Si no carga, el jugador sale del juego. En Studio sin acceso a las API usa un almacén de prueba que no guarda
  - [x] XP y niveles: curva del plan (`Data/Progression`), XP personal por mob (`XP` en `Data/Mobs`) para todos los que le pegaron, sin XP de mobs grises ni de los ayudantes del jefe; nivel y XP como atributos del jugador. HUD: barra fina de XP lila bajo la de recurso, "Nv N" a la derecha de las barras y aviso "¡Nivel N!" al subir (`ProgressController`). Probado en Studio: 5 mobs dan 110 XP y suben al nivel 2 (10/348)
  - [x] Guardado real entre sesiones: con el acceso de Studio a las API encendido (Game Settings → Security), la XP y la clase siguen al salir y volver a entrar
  - [x] Desbloqueo de las activas de clase por nivel (1, 3 y 6, `ActiveLevels` en `Data/Progression`): el servidor rechaza las bloqueadas y la barra y los botones de móvil no las muestran hasta el nivel; el aviso de nivel dice qué habilidad se desbloquea. La definitiva provisoria sigue libre hasta la Fase 2. En Studio con el almacén de prueba los perfiles nuevos empiezan en el nivel 6 (`StudioStartLevel`) para probar las 3 activas. Probado en Studio con Mage y Sacerdote
  - [x] Sonido de subir de nivel (`LevelUp` en [AUDIO.md](AUDIO.md)): ElevenLabs, 3 variantes, elegida la b recortada a 1,5 s; subido y puesto en la señal `LevelUp` de `Data/Feedback` con destello y aura dorados en el propio personaje
  - [x] Inventario y loot personal: 6 ranuras, 4 rarezas, nivel de ítem, stats (Daño, Vida, Crítico) y Poder de equipo por datos (`Data/Items`); botín personal por mob (`Loot` en `Data/Mobs`: 25% en mobs, seguro en el jefe) directo a la mochila de 40; equipar y quitar validados en el servidor (`InventoryService`), con las stats aplicadas al daño, la curación, el crítico y la vida máxima. Panel con la tecla I o el botón "Mochila": ranuras, stats, mochila y detalle comparado con lo puesto (`InventoryController`). Probado en Studio: 11 mobs dan 2 a 3 piezas, equipar la pechera sube la vida de 125 a 156, y con Mage la placa no suma y no se puede equipar. En el simulador del iPhone 17 Pro el panel entra entero (escala 0,7)
  - [ ] Celdas de la mochila más grandes en móvil (quedan de unos 38 px; lo recomendado es 44)
  - [ ] Registro de cambios del inventario para poder devolver ítems perdidos (PLAN.md, "Respaldo de datos")
- [ ] Amenaza, IA de mobs y sistema de jefes por datos
  - [x] IA de mobs (patrulla, persigue, ataca con aviso, vuelve) y jefe por datos con fases: hechos en la Fase 0 (`MobService`, `Data/Mobs`)
  - [x] Tabla de amenaza por enemigo (`Mobs/Threat`, reglas en `Data/Threat`): daño y curación dan amenaza, Warrior y Paladín ×3 (provisorio hasta las especializaciones de tank), persigue al de más amenaza y cambia solo si otro lo supera en 10%; muertos y desconectados salen de la tabla. Pruebas del módulo en `Mobs/Threat.spec.luau` (10, pasan). Probado en Play con un jugador: persigue, pega y vuelve al alejarse
  - [ ] Probar la amenaza con 2 clientes en Studio (Test → Clients and Servers): un Warrior y un Mage pegándole al mismo mob
  - [x] Ruta con PathfindingService solo cuando un mob se traba persiguiendo (se movió menos de 1 stud en 0,8 s): sigue la ruta hasta 4 s y vuelve a ir derecho. Probado en Play con un muro entre un goblin y el jugador: lo rodea y llega en unos 4 s
- [ ] UI base: vida, recurso, barra de habilidades, inventario (los cuatro hechos; falta repasarlos juntos en PC y móvil)
- [x] Localización: todo el texto en tablas, en español e inglés, y glosario de nombres iniciado
  - [x] Tabla `src/localization/Eternia.csv` (Rojo la pone en `LocalizationService.Eternia`): clave, inglés (Source), contexto y español. Los datos ya no llevan nombres: se piden por clave (`Ability.<Id>`, `Class.<Id>`, `Mob.<Id>`, `Item.*`...) con `Shared/Locale` (`Locale.T`). Todos los textos del HUD, el inventario, los botones táctiles, los avisos y las expulsiones salen de la tabla. Probado en Play en inglés (idioma de Studio) y en español (atributo `Language` = "es" del jugador)
  - [x] Glosario en la tabla (contexto "Glosario"): clases, mobs de prueba, set, las 5 zonas, sus élites, las 5 mazmorras, sus 15 jefes, las 18 especializaciones y Sellos de Eternia, Insignias y Honor, con nombre en inglés propuesto (p. ej. Bosque Sombrío → Shadowwood, Guarida de Raíz Negra → Blackroot Den)
  - [x] Números con el formato de cada idioma (`Locale.Number`, y `Locale.T` formatea solo los argumentos numéricos): vida, daño flotante y stats. Probado: 5,000 en inglés y 5.000 en español
  - [x] Repaso en el simulador (iPhone 17 Pro) en inglés y español: entra todo. Para el +30%, el texto del detalle del ítem y de las celdas se achica si no entra, el detalle llega hasta el botón y su línea de info usa "Nv" en vez de "Nivel". Probado con textos en alemán de prueba
- [ ] Sistema de feedback por datos con precarga, avisos de ataques enemigos (zona y sonido) y modo de gráficos bajos
- [ ] Sonidos finales de Warrior y Mage, impactos, interfaz y momentos clave ([AUDIO.md](AUDIO.md))
- [x] Guía visual aprobada (28 nov 2026; falta medir rendimiento en la tablet)

### Vistos al cerrar la Fase 0
- [x] Vida propia siempre visible: barra abajo, sobre la de Energía o Maná (la de Roblox solo aparecía al recibir daño)
- [x] Nombres de enemigos sin taparse: solo el objetivo fijado muestra nombre y números; los demás, una barra fina
- [x] HUD con menos texto: barras sin números (la vida se lee al pasar el mouse o con el dedo apretado), rastro de daño, bordes rojos con vida baja, espacios bloqueados ocultos, cargas del esquivar como puntos y definitiva que se enciende de abajo hacia arriba y brilla al llenarse
- [x] Barras finas de enemigos solo si están en combate o heridos
- [x] Esperas con un decimal en los últimos 3 s; cargas del esquivar en otro color mientras se recuperan

## Decisiones pendientes


### Tomadas (28 nov 2026)

- [x] Apariencia del jugador: las stats salen del equipo (6 piezas, tela, cuero o placa según la clase) y el aspecto lo elige el jugador en el vestidor: **Mi avatar** (su skin de Roblox con la pieza de silueta y el arma de su clase, lo que trae un jugador nuevo) o un **set** de cuerpo completo, hecho por tipo de armadura (tela, cuero, placa) en vez de por clase. El Warrior de Meshy es el primer set de placa (ver [PLAN.md](PLAN.md#apariencias-transmog))

### Tomadas (27 nov 2026)

- [x] Modelado 3D con IA en vez de Talent Hub: Meshy (malla desde el concepto 2D aprobado) + auto setup R15 de Studio + animaciones R15 de Roblox y poses en código, con el plan de Meshy de 1.100 créditos al mes. Decidido al aprobar el Goblin
- [x] Ojos de los modelos 3D: pintados y brillantes en la textura, como salen de Meshy; las piezas Neon aparte quedaban tapadas por la malla animada

- [x] Normal de mazmorra jugable solo: sí, escalado de 1 a 4 jugadores y sin roles; el grupo queda para Difícil
- [x] Nivel máximo 50 al lanzamiento, con recorte de reserva: si la Fase 3 se atrasa más de un mes, 40 y el Volcán Infernal en la Temporada 1 (ver riesgos en [PLAN.md](PLAN.md#riesgos-principales))
- [x] Nombres de zonas, mazmorras y jefes: quedan los del plan y se fijan en el glosario de localización en la Fase 1
- [x] Estilo visual: low-poly estilizado ([GUIA-VISUAL.md](GUIA-VISUAL.md)), confirmado con los conceptos 2D aprobados; los 3 conceptos en 3D lo validan en el juego
- [x] Equipo: diseño y código con Claude Code; concept art, íconos, sonidos y música con IA; modelado 3D y animación por encargo en Talent Hub (ver [PLAN.md](PLAN.md#equipo)); reemplazado el mismo día por Meshy, ver arriba
- [x] Música final: ElevenLabs Music; un compositor solo si la primera pista no llega al nivel
- [x] Precios iniciales: los de referencia del plan (pase de temporada 400 Robux, Cristales de 80 a 1.700 Robux), ajustados con datos de la beta
- [x] Beta temprana solo por invitación desde el Discord; la beta abierta queda para la Fase 7
- [x] Idiomas al lanzamiento: español e inglés, como dice el plan

## Registro

| Fecha | Qué se hizo |
|---|---|
| 25 nov 2026 | Plan por fases escrito |
| 26 nov 2026 | Proyecto Rojo subido a GitHub; creado este archivo de estado |
| 26 nov 2026 | Selene, StyLua y Wally instalados; estructura de Services, Controllers, Data y Remotes con cargador Init/Start |
| 26 nov 2026 | Documentos movidos a `docs/`; plantillas de fichas y borradores del jefe de prueba y 3 mobs |
| 26 nov 2026 | Límite por jugador en remotos (cubeta de fichas): UseAbility 10/s, Dodge 3/s; probado en Studio |
| 26 nov 2026 | Muñecos de práctica y combo básico del Warrior validado en servidor (alcance, cono frontal, ritmo); daño en lotes de 0,1 s; barras, números y destello en cliente |
| 26 nov 2026 | Esquivar con Q: dash en cliente, cargas e invulnerabilidad validadas en servidor; indicador de cargas en pantalla |
| 26 nov 2026 | Habilidades de clase del Warrior (Tajo, Grito de batalla, Embestida) con Energía, esperas y espera global de 0,5 s validadas en servidor; barra de habilidades en pantalla |
| 26 nov 2026 | Plan: la Fase 0 suma feedback provisorio de combate (animaciones, efectos y sonidos simples por datos); habilidades de clase del Warrior en el plan |
| 26 nov 2026 | Plan: animación, efectos y sonido en 3 niveles (provisorio, sistema en Fase 1, final por fases); nuevo riesgo de cuello de botella de animación |
| 26 nov 2026 | Feedback provisorio del Warrior: señales por datos (pose o animación, efectos, sonido), poses R15 en código, arcos, ondas, estelas, aura y chispas; los demás jugadores lo ven por `CombatCue`; espada provisoria en la mano; el esquivar ya no hace caer al personaje al chocar |
| 26 nov 2026 | Sacudida de cámara al acertar golpes propios (más fuerte en crítico); grupos de volumen SFX, Música, Ambiente y Voces |
| 26 nov 2026 | Plan: fuentes de audio (ElevenLabs para sonidos propios, Creator Store solo con licencia, APM para música de prueba) y reglas de subida |
| 26 nov 2026 | Plan: todos los sonidos del juego por categoría con su fuente y su fase; catálogo nuevo [AUDIO.md](AUDIO.md) con guía de estilo; sección "Sonidos" en las fichas |
| 26 nov 2026 | Fijar objetivo automático con T para cambiar. Las 6 clases jugables con sus 3 activas de clase, Maná, curación, daño en el tiempo, proyectiles y selector de clase provisorio; 22 sonidos nuevos con ElevenLabs (unos 360 créditos). Las activas de clase del Paladín, Ranger, Sacerdote y Brujo se definieron ahora (ver PLAN.md) |
| 26 nov 2026 | Subárea de prueba en caja gris con 3 mobs (Goblin Saqueador, Araña Escupidora, Lobo Gris) y jefe de prueba de 2 fases (Ogro del Claro). IA en servidor: patrulla, detecta, persigue, avisa con zona roja en el suelo, ataca y vuelve inmune a su sitio. Daño a jugadores con invulnerabilidad del esquivar. Fichas llenas. Arreglado: las barras de vida desaparecían al morir el jugador |
| 26 nov 2026 | Controles: teclas 1 a 6 y R; barra de definitiva y una definitiva provisoria por clase; botones táctiles en arco para móvil. 16 sonidos de mobs y jefe generados con ElevenLabs, sin subir todavía (la red de la oficina bloquea Roblox) |
| 26 nov 2026 | Guía visual en borrador: estilo low-poly estilizado, colores reservados de combate, siluetas por clase y reglas de enemigos, efectos e interfaz. La curación pasa a verde menta y el veneno y la magia vil a verde ácido, para no confundirlos |
| 26 nov 2026 | Juego publicado en privado ("Eternia — Desarrollo"), clasificación de contenido Minimal / PEGI 3 y cuentas de prueba con Playtest. Primera prueba en un celular real: el botón de saltar no funcionaba (el control de Roblox borraba la orden) y la Embestida iba al enemigo más cercano en vez del fijado; ambos corregidos |
| 26 nov 2026 | Dispositivos de prueba: tablet Redmi para rendimiento, Poco X8 Pro e iPhone 17 Pro para lectura (no hay un teléfono de gama media). Ajustes de consistencia en el anexo |
| 26 nov 2026 | Anexo técnico corregido: límites reales de texturas de Roblox (4096 px normales, 1024 px PBR), ojos ámbar para el goblin (pendiente en el modelo), estabilidad de fotogramas en las mediciones, instancing, armaduras y silueta solo para personajes. Sigue en borrador |
| 26 nov 2026 | Guía visual completada sin cambiar el estilo ni los colores: geometría, materiales (Metal en armas y armaduras), luz, cámara, R15, niveles de enemigos y tiempos de animación. Nuevo anexo técnico con presupuestos orientativos, fichas de los 3 conceptos y checklist. Sigue en borrador |
| 26 nov 2026 | Se quita la sesión con 10 testers: cada cambio se prueba en casa en PC y móvil |
| 26 nov 2026 | Primeros sonidos propios con ElevenLabs (combo, Tajo, Grito, Embestida, esquivar, impacto y crítico) subidos a Roblox; place guardado en Roblox para poder subir assets; la precarga deja los sonidos vivos para que suenen sin retraso (de ~330 ms a 1 frame) |
| 26 nov 2026 | Plan: hechizos con carga solo en algunos hechizos grandes de especialización (cargas de 0,5 a 1,5 s y canalizados), moviéndose al 50% y con esquivar que cancela; el resto sigue instantáneo. Lista por especialización en el plan |
| 26 nov 2026 | Bola de fuego del Mage con carga de 1 s: barra de carga, brillo visible para todos, movimiento al 50%; esquivar, perder el objetivo o salirse de alcance cancela sin gastar. El servidor valida el tiempo de carga y el esquive. Daño 55 y salpicadura 20 (antes 35 y 15). Funciona en PC y móvil |
| 27 nov 2026 | Subidos a Roblox los 16 sonidos de mobs y jefe (Goblin, Araña, Lobo y Ogro del Claro); ya no reusan los de las clases con otro tono |
| 27 nov 2026 | Plan: íconos de habilidades (unos 170) con contorno grueso y sin texto, marco según el tipo, ID en los datos; provisorios en la Fase 0, los de especialización en la Fase 2 |
| 27 nov 2026 | Íconos provisorios de las 18 activas de clase y las 6 definitivas: dibujados por código (`assets/icons/draw_icons.py`, figura plana con contorno grueso y colores de la clase), subidos a Roblox como Image e ID en `Data/Abilities`. Barra de PC con ícono y nombre al pasar el mouse; botones de móvil con ícono, nombre con el dedo apretado 0,4 s (al soltar no se usa) y % de la definitiva encima del ícono. Probado en Studio y en el simulador de iPhone 17 Pro |
| 27 nov 2026 | Primera tanda de íconos no aprobada. Color propio por clase en la guía visual (Warrior carmesí, Paladín dorado bronce, Ranger mostaza, Mage cobalto, Sacerdote blanco cálido, Brujo morado), ajustado para no chocar con los colores reservados. Los íconos se aprueban antes de subirlos |
| 27 nov 2026 | Los íconos de habilidades pasan a ilustración pintada de borde a borde, opaca y con luz dramática (inspirada en los RPG clásicos), generada con IA de imágenes por API. Instrucciones en `assets/icons/prompts.json`; tope de 10 USD para la prueba de los 24 íconos. Los botones muestran el ícono a tamaño completo |
| 27 nov 2026 | Íconos pintados de las 24 habilidades generados con Gemini (`gemini-3.1-flash-image`, 43 imágenes en total con las pruebas), elegidos, recortados a 256 px y subidos a Roblox. Probados en PC y en el simulador de iPhone 17 Pro: cargan los 24 y se apagan en espera o sin recurso en los dos controles. El proyecto de Google llegó a su tope de gasto mensual a mitad de la tanda |
| 27 nov 2026 | Se postergan las pruebas en dispositivos reales (celular, tablet Redmi, mediciones) y la prueba de las cuentas de Playtest para no frenar el avance; mientras tanto se prueba en Studio y en su simulador de dispositivos |
| 27 nov 2026 | La IA de mallas de Roblox no respetó la ficha del Goblin (orejas cortas, verde lima, armas inventadas), así que primero se hacen conceptos 2D con Gemini (`assets/concepts/prompts.json`, mismo script de los íconos con `--prompts`). Aprobados el Warrior con hombreras en punta, el Goblin, el Claro del Molino visto desde la cámara de juego y la toma conjunta; quedan como referencia para modelar en 3D |
| 27 nov 2026 | Goblin en 3D con las herramientas de IA de Roblox usando el concepto aprobado como referencia: 3 intentos más, ninguno cumple la ficha (modelo por piezas: redondo y de juguete; mallas: orejas cortas, verde lima y garrote chico). Los modelos 3D de los conceptos necesitan otro camino (artista o Blender, importados con Open Cloud) |
| 27 nov 2026 | Flujo de arte del plan actualizado: el concept art sale de Gemini con el script del proyecto y se aprueba antes de modelar; el modelado lo hace un artista o pasa por Blender, porque las IA de Roblox no respetan las fichas. Nueva skill `cerrar-cambio` (`.claude/skills/`) para revisar los documentos al terminar cada cambio |
| 27 nov 2026 | Color de cada clase en los datos (`Color` en `Data/Classes`) y aplicado: efectos de sus habilidades (Warrior carmesí, Paladín bronce, Ranger mostaza, Mage cobalto, Sacerdote blanco cálido, Brujo morado), arma provisoria (guarda carmesí, empuñadura mostaza, maza y escudo bronce y acero, orbe cobalto), borde de los espacios de habilidad en PC y móvil y franja en el selector de clase. Los anillos de suelo del Warrior pasan a acero porque el carmesí se confundía con las zonas rojas de peligro. Probado en Studio y en el simulador de iPhone 17 Pro |
| 27 nov 2026 | Ojos del Goblin provisorio cambiados de rojo a ámbar en Neon. El `#FFB428` de la guía técnica se veía amarillo con Neon, igual que el del lobo; se comparó lado a lado en Studio y se aprobó `#E67814`. Guía técnica y ficha del mob actualizadas. Después, Araña y Ogro también pasan a ámbar: el verde ácido del veneno se veía amarillo con Neon en la Araña y el amarillo se deja para el lobo. Fichas de los tres actualizadas |
| 27 nov 2026 | Decisiones pendientes tomadas según las recomendaciones del plan: Normal jugable solo, nivel 50 con recorte de reserva a 40, nombres actuales, low-poly estilizado, equipo chico con 3D y animación por encargo en Talent Hub, música con ElevenLabs Music, precios de referencia, beta temprana por invitación y español e inglés. Sigue abierto solo el presupuesto. El plan suma la sección Equipo y corrige la herramienta de concept art (Gemini) |
| 27 nov 2026 | **Fase 0 terminada**: el dueño probó el combate y le gusta, así que se cumple el criterio. Empieza la Fase 1. Pasan a la Fase 1 los 3 conceptos en 3D y las teclas reasignables; siguen postergadas las pruebas en dispositivos reales. En una prueba rápida en Studio se vio que la vida propia no se ve a vida llena y que los nombres de enemigos juntos se tapan. El dueño quiere el modelado 3D y la animación con IA en vez de Talent Hub; falta elegir herramienta y presupuesto |
| 27 nov 2026 | Barra de vida propia en el HUD (verde `#3CB45A`, rojo claro con 30% o menos, texto de 14 px) pegada encima de la de Energía o Maná, sin el texto "Energía 71" (a pedido del dueño), y sin la de Roblox. Los enemigos que no son el objetivo fijado llevan solo una barra fina, sin nombre ni números. En móvil la caja del HUD se achica a las barras para que queden abajo y lejos de los botones. Probado en Studio y en el simulador de iPhone 17 Pro |
| 27 nov 2026 | HUD más limpio, a pedido del dueño (intuitivo, poco invasivo, sin tanto texto): vida de 12 px pegada a la barra de recurso de 6 px, sin "Energía 71" ni "100 / 100" (el número sale al pasar el mouse o con el dedo apretado); rastro de daño crema que baja después de 0,4 s; bordes de la pantalla en rojo claro que laten con 30% de vida o menos (`LowHealthController`); espacios 4 a 6 ocultos hasta desbloquearse y barras al ancho de la fila; cargas del esquivar como dos puntos celestes a la izquierda de las barras (en móvil, puntos blancos en el botón, sin número); definitiva con el ícono que se enciende de abajo hacia arriba y aro que late al llenarse, sin %; barras finas de enemigos solo en combate o heridos. Probado en Studio y en el simulador de iPhone 17 Pro; en móvil los bordes rojos quedaban recortados por la muesca y se corrigió |
| 27 nov 2026 | Barra de recurso más fina que la de vida (12 y 6 px). Esperas: segundos enteros y, en los últimos 3 s, un decimal ("2.4"), sin número si solo corre la espera global; el texto queda en 20 px en PC y 22 px en móvil. Cargas del esquivar que se recuperan en otro color: gris acero en PC y azul oscuro en el botón de móvil. Probado en Studio y en el simulador de iPhone 17 Pro |
| 27 nov 2026 | Se quitan las pruebas con jugadores reales hasta la beta temprana: el criterio de la Fase 1 pasa a 1 hora en Studio con varios clientes y bots que simulan 30 jugadores, y antes de producción se prueba con varios clientes en Studio en vez de con 10 jugadores |
| 27 nov 2026 | Goblin Saqueador en 3D con Meshy desde la vista de frente del concepto aprobado (`meshy-t2.5`, 3.119 triángulos, textura 2K, pose T): respeta la ficha (orejas largas, oliva, ojos ámbar, bolsa de botín). Garrote aparte por texto (602 triángulos, Wood `#6E4B28`) soldado a la mano. Subidos con Open Cloud a `assets/models/` (registro en `assets/models/generated.json`) y pasados a R15 con el auto setup de Studio, así usa las animaciones R15 de Roblox y el sistema de poses; el rig de Meshy queda de respaldo. Los cuerpos de mobs pueden salir de un modelo en `ServerStorage.MobModels` (campo `Model` en `Bodies`, con caja gris si falta), con quieto y caminar en el servidor, y los ataques de mobs pueden tener pose (`Pose` en `Data/Mobs`, ajustada al aviso con `Strike`): el Goblin levanta el garrote durante el aviso. La silueta en negro se distingue del jugador. No funcionó: ojos Neon aparte (quedaban tapados). 25 créditos de Meshy |
| 27 nov 2026 | Goblin aprobado por el dueño (con triángulos, textura y ojos fuera del anexo, a revisar al medir rendimiento); queda decidido el modelado 3D con Meshy + auto setup R15. Warrior: las piezas sueltas de armadura generadas por texto (hombrera, peto, bota, cinturón) no calzaban en el cuerpo R15 y se descartaron; el Warrior completo desde el concepto (4.053 triángulos, sin la espada) sí respeta el concepto y entra como cuerpo de clase: `ClassBody` cambia las piezas R15 del avatar por las del modelo (`Body` en `Data/Classes`) y quita ropa y accesorios; cambiar a una clase sin cuerpo recarga el personaje. Espada ancha de Meshy como arma por datos (`Model` en `Data/Feedback.Weapons`, mallas en `ServerStorage.Gear`). Probado en Studio: el combo, Tajo, Grito y Torbellino se ven con el cuerpo nuevo; falta revisar de cerca las hombreras con los brazos arriba. 40 créditos de Meshy (quedan 1.035) |
| 28 nov 2026 | Plan: las stats salen siempre del equipo y el aspecto lo elige el jugador en el vestidor, entre **Mi avatar** (skin de Roblox con la pieza de silueta y el arma de la clase, por defecto) y un **set** de cuerpo completo. Los sets se hacen por tipo de armadura (tela, cuero, placa), no por clase; el Warrior de Meshy pasa a ser el primer set de placa. Actualizados el plan (apariencias, loot, cosméticos, flujo de arte), la guía visual (personajes) y el anexo (personajes R15, presupuestos y ficha del Warrior). Nuevas tareas: piezas de silueta como accesorios en avatares distintos y modo "Mi avatar" |
| 28 nov 2026 | Diseño de los 8 sets de apariencia en [fichas/apariencias/sets.md](fichas/apariencias/sets.md): cada mazmorra sale de su zona y su jefe final (Raíz Negra, Ankhamon, Escarcha, Catedral, Ignaroth) y se proponen PvP (Abanderado), Temporada 1 (Heraldo de Eternia) y bienvenida (Viajero del Mar, por el barco del tutorial). Reglas: una identidad por set en los 3 tipos, lugar para la pieza de silueta de la clase, sin colores reservados y variantes de Difícil y Sellos por retextura |
| 28 nov 2026 | Primera prueba de conceptos de sets con Gemini: Raíz Negra y Abanderado, 2 candidatos cada uno (4 imágenes, 55 pedidas en total). Los 3 tipos salen distintos y con la misma identidad; los nombres los pone `assets/concepts/sets/label_sets.py`. Faltan la revisión del dueño y los otros 6 sets |
| 28 nov 2026 | Sets de apariencia con poco detalle (1 motivo grande y 1 chico, formas gruesas, lo chico pintado en la textura), porque Meshy pierde lo fino, en el celular no se ve y lo que sobresale atraviesa el cuerpo. Raíz Negra y Abanderado rehechos así (59 imágenes pedidas en total). Desde ahora, una sola imagen por set |
| 28 nov 2026 | Instrucciones de los sets pensadas para Meshy: frente exacto y simétrico, pose A, luz pareja sin sombras pintadas, sin sombra en el suelo, proporciones R15; con el set aprobado, una imagen por figura para Meshy. No se pudieron rehacer Raíz Negra y Abanderado: Google frenó la clave de Gemini por el tope de gasto mensual del proyecto |
| 28 nov 2026 | Con la clave de Gemini sin cupo, los conceptos de sets pasan al generador de imágenes de Meshy (nano-banana-2, 6 créditos por imagen). Raíz Negra y Abanderado rehechos: frente simétrico, pose A y sin sombra en el suelo (12 créditos) |
| 28 nov 2026 | Conceptos 2D de los 8 sets generados con Meshy (una imagen por set) y lámina con todos (`label_sets.py --sheet`). Escarcha, Ignaroth y Heraldo rehechos por no cumplir las reglas; las instrucciones ahora piden botas. 66 créditos de Meshy en imágenes; quedan unos 969. Falta la revisión del dueño |
| 28 nov 2026 | El dueño aprobó los conceptos 2D de los 8 sets; guardados en `assets/concepts/sets/` con la lámina `coleccion.png` |
| 28 nov 2026 | Rincón del Claro del Molino en 3D: los 10 objetos salieron de una sola imagen de Meshy recortada por objeto y pasada a 3D (156 créditos; quedan 813), subidos como Model y puestos en `ServerStorage.ClaroProps`. Terreno con pasto, camino de tierra y loma del molino, y luz de bosque (bruma morada, rayos de sol). El camino no se veía porque quedaba bajo la superficie del pasto; arreglado. Toma conjunta con el Warrior, el Goblin y una zona roja de prueba en `assets/models/claro/toma-conjunta-3d.jpg` |
| 28 nov 2026 | Objetos del Claro con caras planas: `assets/models/flat_shade.py` separa los vértices y pone la normal de cada cara (orientada como la original, porque el molino y el pino traían caras al revés); resubidos los 10. El follaje pasa a Fabric porque con SmoothPlastic las caras al sol se veían blancas. Bajar la saturación del árbol morado no funcionó (la textura nueva no cargaba en Studio). El Warrior usa "Mi avatar" por defecto; la placa del Guardián de Raíz Negra (21 créditos de Meshy) pasó a R15 como primer set (`Data/Sets`, `Armor` por clase). Tomas en `assets/models/claro/toma-mi-avatar.jpg` y `toma-conjunta-set.jpg` |
| 28 nov 2026 | Aprobados por el dueño el Claro del Molino con caras planas y el Warrior (Mi avatar por defecto, set de placa de Raíz Negra). Con el Goblin, quedan aprobados los 3 conceptos de prueba en 3D y con ellos la guía visual y su anexo |
| 28 nov 2026 | Hombreras del Warrior como pieza de silueta: la hombrera vieja de Meshy no se parecía al concepto y se descartó; nueva imagen de una hombrera (6 créditos) aprobada por el dueño y pasada a 3D (15 créditos, 778 triángulos, caras planas, textura de 256 px). Se ponen por datos (`Feedback.Silhouettes`) encima de Mi avatar o del set; el tamaño sale del ancho del torso porque los brazos del set ya traen hombro. Probadas en Studio en 3 cuerpos (`assets/models/warrior/hombreras-*.jpg`); falta revisarlas con los brazos arriba |
| 28 nov 2026 | Hombreras corregidas: con el set de Raíz Negra colgaban a los costados porque iban pegadas al brazo y el cuerpo del set está armado en pose T (la animación baja el brazo y la pieza bajaba con él). Ahora van pegadas al torso en la unión del hombro, que en los cuerpos del auto setup es una `AnimationConstraint` y no un `Motor6D`. Además, la malla de Meshy ya venía orientada como hombrera izquierda; los giros agregados la ponían de costado |
| 28 nov 2026 | Hombreras del Warrior aprobadas por el dueño con tu avatar y con el set de Raíz Negra; quedan por revisar en un cuerpo alto y con los brazos arriba (Grito y Definitiva) |
| 28 nov 2026 | Escudo del Paladín: imagen (6 créditos) y 3D (15 créditos, 656 triángulos) en la mano izquierda. En el set salía acostado porque la mano de un cuerpo en pose T queda girada 90°; se compensa con `TPose` en `Data/Sets`. En Roblox el frente de la malla quedó hacia -Z (en el GLB es +Z): hay que comprobar el frente en Studio antes de fijar el giro. Textura del set de Raíz Negra aclarada (salía 1,4 veces más oscura que el concepto); en el Claro el frente del personaje queda a la sombra y la corteza se sigue viendo muy oscura |
| 28 nov 2026 | Escudo del Paladín aprobado por el dueño; queda probarlo con la Embestida y el combo. La maza sigue provisoria |
| 28 nov 2026 | Capucha y carcaj del Ranger: dos imágenes (12 créditos) aprobadas por el dueño y pasadas a 3D (30 créditos). Las piezas de silueta ahora se pegan a la cabeza o al torso (`Part` en `Feedback.Silhouettes`) y pueden ocultar el pelo y los sombreros del avatar (`HidesHair`), que atravesaban la capucha. La capucha salió de Meshy con un hueco atrás que dejaba ver la cabeza; lo tapa un forro (una esfera marrón). `flat_shade.py --texture 256` reduce la textura, que antes se hacía a mano. Probados en Studio con el avatar del dueño (`assets/models/ranger/ranger-*.jpg`); no hay todavía un set de cuero para probarlos encima |
| 28 nov 2026 | Capucha y carcaj del Ranger aprobados por el dueño; queda probarlos con un set de cuero. Sombrero del Mage: imagen de Meshy (6 créditos; quedan 702) a la espera de aprobación |
| 28 nov 2026 | Sombrero puntiagudo del Mage: imagen aprobada por el dueño y pasada a 3D (15 créditos; quedan 687), 696 triángulos, caras planas y Fabric. Tal como sale la punta se dobla hacia un costado; girado 90° cae hacia atrás. Más bajo, la cabeza atravesaba el cono por encima del ala, así que el ala apoya arriba de la cabeza (ancho 1,7 veces la cabeza). Probado en Studio de frente y de espaldas con el avatar del dueño; no hay set de tela para probarlo encima |
| 28 nov 2026 | Sombrero del Mage aprobado por el dueño. Aro del Sacerdote sin Meshy: un toro low-poly hecho por script (`make_halo.py`), subido como Model y puesto en Neon dorado suave. A la altura de la cabeza se perdía en el pelo del avatar y desde atrás se veía de canto; ahora flota más arriba, más grande y con el tubo más grueso, inclinado hacia la cámara de juego. El aviso de Studio "Modifying packages" salía porque `insert_asset` trae los modelos como paquete y se los desarmaba; ahora se quita el `PackageLink` antes de tocarlos |
| 28 nov 2026 | Aro del Sacerdote aprobado por el dueño. Capucha con cuernos del Brujo: imagen de Meshy (6 créditos; quedan 681) a la espera de aprobación |
| 28 nov 2026 | Capucha con cuernos del Brujo: imagen aprobada por el dueño y pasada a 3D (15 créditos; quedan 666), 755 triángulos, caras planas y Fabric. Salió mirando al frente y cerrada por detrás, sin el hueco de la del Ranger. Un poco más grande que la del Ranger (1,7 veces la cabeza) para que el borde no apriete la cara. Probada en Studio de frente y de espaldas con el avatar del dueño. Con esto, las 6 clases tienen su pieza de silueta; quedan las pruebas en cuerpos altos y de la comunidad y con sets |
| 28 nov 2026 | Piezas de silueta probadas en un cuerpo alto y delgado (avatar del dueño con proporciones tipo Rthro, alto 1,05 y ancho 0,75): las 6 calzan porque se miden por la parte del cuerpo. En la prueba, el sombrero del Mage se vio gris un momento hasta que bajó su textura; ahora el servidor publica las texturas de `ServerStorage.Gear` (atributo `GearContent` de ReplicatedStorage) y el cliente las precarga al entrar. No funcionó precargar también las mallas: las subidas como Model fallan sueltas desde el cliente (se ven bien igual) |
| 28 nov 2026 | El dueño aprobó la capucha con cuernos del Brujo y la precarga de texturas: las 6 clases tienen su pieza de silueta aprobada |
| 28 nov 2026 | Hombreras del Warrior revisadas con la pose del Grito congelada en su punto más alto (brazos a 140°): siguen en los hombros, no tocan la cabeza y los brazos salen por debajo. La Definitiva (Torbellino) usa el tajo horizontal, que no levanta los brazos |
| 28 nov 2026 | Piezas de silueta probadas en dos paquetes de cuerpo gratis del catálogo, puestos en Play con `HumanoidDescription`: Robobasura (Rthro, torso angosto de robot) y Mujer (estilizado). Las 6 calzan sin cambios: las hombreras se achican con el torso, el carcaj queda en la espalda y el escudo en la mano. Los dos paquetes no traen cabeza propia, así que las piezas de cabeza se probaron con la cabeza normal |
| 28 nov 2026 | Cuero y tela de Raíz Negra: una imagen de cada figura para Meshy (12 créditos; quedan 654), hechas desde el recorte de la figura en el concepto aprobado (`assets/models/sets/root-guardian-{leather,cloth}/front.png`). La túnica de tela se acortó hasta media pierna para que las piernas queden separadas al pasarlo a R15. Aprobadas por el dueño |
| 28 nov 2026 | Cuero y tela de Raíz Negra en 3D (30 créditos; quedan 624), pasados a R15 con el auto setup y puestos en `Data/Sets` (`ClassBodies.RootGuardianLeather` y `RootGuardianCloth`). El cuero salió casi negro y se aclaró con gamma 0,6 como la placa; la tela salió bien. Probados en Play con sus clases y piezas de silueta: capucha y carcaj en cuero; sombrero, aro y capucha con cuernos en tela (el sombrero queda un poco alto porque la cabeza del set es más alta). Falta revisar de cerca la túnica al caminar |
| 28 nov 2026 | El dueño aprobó los cuerpos de cuero y tela de Raíz Negra: el set queda completo en los 3 tipos |
| 28 nov 2026 | Túnica de tela de Raíz Negra revisada en Play con el Mage caminando (video de lado, de frente y de espaldas): la falda sigue a las piernas sin abrirse; queda cerrada la tarea de las piezas de silueta. Visto de paso: el bastón provisorio del Mage gira de más con el braceo al caminar (pasa de horizontal también con "Mi avatar"), se revisa con el arma final |
| 28 nov 2026 | Merge de los PR #8, #9 y #10. Empieza ProfileStore + XP y niveles: perfil con bloqueo de sesión y versión (`DataService`), clase guardada, XP personal por mob con la curva del plan (100 × n^1,8), barra de XP, nivel en el HUD y aviso al subir. Probado en Studio con el almacén de prueba (el acceso de Studio a las API está apagado, así que no se guarda entre sesiones). Quedan el desbloqueo por nivel, el sonido, el guardado real y el inventario |
| 28 nov 2026 | Activas de clase desbloqueadas por nivel (1, 3 y 6) con validación en el servidor; los espacios bloqueados no se ven y el aviso de nivel nombra la habilidad nueva. En Studio sin acceso a las API los perfiles empiezan en nivel 6 para poder probar |
| 28 nov 2026 | Sonido de subir de nivel con ElevenLabs (3 variantes de 2 s) subido a Roblox (85984702288168, en moderación al subirlo) y en juego con destello y aura dorados. Probado en Studio: el sonido carga y suena (1,5 s) |
| 28 nov 2026 | Inventario y loot personal: datos de equipo (`Data/Items`), botín por mob directo a la mochila, equipar y quitar en el servidor, stats aplicadas al combate y a la vida, y panel de inventario (tecla I o botón "Mochila") con detalle comparado. En móvil el panel se cortaba (la escala no descontaba la barra de arriba de Roblox) y el botón tapaba el panel; corregido. El acceso de Studio a las API sigue apagado: lo tiene que activar el dueño en Game Settings |
| 28 nov 2026 | El dueño encendió el acceso de Studio a las API: ProfileStore guarda de verdad y se probó que XP y clase siguen entre sesiones. Desde ahora Studio usa los datos reales del place, así que el perfil empieza en nivel 1 (el arranque en nivel 6 era solo con el almacén de prueba) |
| 28 nov 2026 | Merge del PR #11. Amenaza por enemigo: tabla en el servidor con daño, curación, ×3 para Warrior y Paladín y margen de 10% para cambiar de objetivo; primeras pruebas unitarias del proyecto (`Mobs/Threat.spec.luau`, se corren desde Studio). Falta probarla con 2 clientes |
| 28 nov 2026 | Mobs que se traban persiguiendo buscan una ruta con PathfindingService y rodean el obstáculo; probado con un muro de prueba en Play |
| 28 nov 2026 | Merge del PR #12 (amenaza y rutas). Localización: tabla de textos en español e inglés con 93 claves, módulo `Locale` y todos los textos visibles del código pasados a claves; los datos ya no guardan nombres. Probado en Play en los dos idiomas |
| 28 nov 2026 | Merge del PR #13 (localización). Glosario con nombres en inglés para zonas, mazmorras, jefes, élites, especializaciones y monedas (144 textos en total); números con el formato de cada idioma; textos del inventario que se achican si no entran. Repasado en el simulador en inglés y español |
