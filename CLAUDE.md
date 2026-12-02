# Eternia

RPG de acción para Roblox (Rojo + Luau). Los documentos están en español; el código, sus comentarios y los mensajes de commit también se escriben como ya están (comentarios en español, commits en inglés).

## Documentos (`docs/`)

Cada documento tiene un solo papel, para que no se contradigan:

- `PLAN.md`: cómo es el juego y qué entra en cada fase. No lleva estado ni avance, salvo la línea "Fase actual" del principio.
- `ESTADO.md`: lo hecho y lo pendiente. Es la fuente del avance: fase actual, tabla de fases, tareas de la fase con casillas, decisiones pendientes y registro por fecha.
- `AUDIO.md`: catálogo de sonidos y su estado (`Por generar` → `Generado` → `Subido` → `En juego`).
- `GUIA-VISUAL.md` y `GUIA-VISUAL-TECNICA.md`: reglas de arte y medidas para Roblox.
- `fichas/`: una ficha por zona, mazmorra, jefe, NPC o mob, con su sección de sonidos, y el catálogo de sets de apariencia (`fichas/apariencias/sets.md`).

Al terminar un cambio (la skill `cerrar-cambio` lleva la revisión completa, documento por documento):

1. Marcar la tarea en `ESTADO.md` (o agregarla si es nueva) y sumar una fila al registro con la fecha.
2. Si cambia el diseño, actualizar `PLAN.md` y, si suma trabajo, la tarea en `ESTADO.md`.
3. Al cambiar de fase, actualizar a la vez la línea "Fase actual" de `PLAN.md`, la de `ESTADO.md` y su tabla de fases.
4. Al terminar una tarea larga: commit, push, PR y merge a `main` sin preguntar, solo si pasan `stylua`, `selene` y las pruebas unitarias, se probó en Studio sin errores y no queda ningún asset en revisión o rechazado por la moderación. Si algo falta, se deja el PR abierto y se avisa qué falta.
5. Al cerrar, dejar en `ESTADO.md` (línea "Próxima sesión") y al final del mensaje el texto listo para copiar en una sesión nueva de Claude Code con la tarea que sigue.

## Código

- `src/server/Services`, `src/client/Controllers`, `src/shared/Data` (datos de habilidades, clases, mobs, feedback, el mundo —zonas, subáreas, fogatas y sitios de mobs con su nivel en `Data/World`— los NPCs con sus diálogos en `Data/Npcs` y los encargos e historias en `Data/Quests`) y `src/shared/Remotes.luau` (cada remoto con su límite por segundo).
- Al entrar a Play se aparece en la plaza central de la Ciudadela (centro en z = 300, `World.CityDef`); los portales de la plaza de portales se encienden por nivel (hoy solo existe el del Bosque Sombrío, que lleva a la fogata del Claro del Molino), los muñecos están en la zona de práctica de la ciudad (el único lugar de la ciudad donde se pelea, `World.CombatAllowed`) y H vuelve a la ciudad. Morir reaparece en la última fogata a los 10 s (`WorldService`).
- El servidor valida todo el combate; el cliente solo anticipa.
- Ningún texto visible va en el código: se agrega su clave a `src/localization/Eternia.csv` (inglés en Source, español en `es`) y se pide con `Locale.T("Clave", { arg = valor })` (`src/shared/Locale.luau`). Los nombres de habilidades, clases, mobs e ítems salen de claves por Id (`Ability.<Id>`, `Mob.<Id>`...). Un texto con coma (también la decimal: "2,5") va entre comillas: si una fila queda con otra cantidad de columnas, Rojo no actualiza la tabla y el juego muestra las claves.
- Animación, efectos, sonidos e íconos se definen por datos: cambiar un asset es cambiar un ID, no código.
- Paquetes con Wally (`wally.toml`; `wally install` crea `Packages/` y `ServerPackages/`, fuera de Git). ProfileStore guarda los datos del jugador en `DataService`.
- Herramientas de desarrollo (solo en Studio, por `BindableFunction` en `ServerStorage`, porque un `require` desde la barra de comandos crea otra copia del módulo): `DevData:Invoke("SetLevel", player, nivel)` cambia el nivel y `DevData:Invoke("ResetQuests", player)` deja encargos y oro en cero (con acceso a las API se guardan en el perfil real: devolverlo al terminar) y `LoadTest` arranca los bots de carga. `BossTrial:Invoke("Spawn" | "Report" | "Restore")` pone al Ogro de la Prueba (nivel 50) en la arena, da el resumen de la pelea y devuelve al jefe de siempre; alejar al grupo a más de 20 studs antes de "Spawn", o el ogro toma al primero que ve en vez de al tank.
- Las pruebas unitarias son los `*.spec.luau` (devuelven una función que recibe `t` con `t.test` y `t.expect`) y se corren desde Studio con `execute_luau` en el servidor de Play: en Edit, `require` guarda copias viejas de los módulos entre llamadas y las pruebas fallan con datos que ya no existen.
- Antes de commitear: `stylua --check src` y `selene src`.

## Assets

- Sonidos: generados con ElevenLabs (clave en `.env`), guardados en `assets/audio/<grupo>/` y registrados en `assets/audio/generated.json` con su `assetId`. Se suben con Open Cloud (MCP de Roblox Studio, `/assets/v1/assets`, creador = usuario dueño del place) y el ID va a `SOUND_IDS` en `src/shared/Data/Feedback.luau`.
- Íconos de habilidades: PNG de 256 px en `assets/icons/<clase>/`, registrados en `assets/icons/uploaded.json`. Se suben como `Image` (no `Decal`, cuyo ID no sirve en scripts) y el ID va al campo `Icon` de `src/shared/Data/Abilities.luau`. Se generan con Gemini (`assets/icons/generate_icons.py`, clave `GEMINI_API_KEY` en `.env`, instrucciones en `prompts.json`), se elige un candidato en `finalize_icons.py` y se suben. Todas las decisiones de diseño y de arte las toma y las aprueba Claude, sin preguntar ni mostrar antes: fichas, íconos, sonidos, efectos, concept art, modelos 3D y música (el dueño no quiere decidir ni aprobar nada; ver [PLAN.md](docs/PLAN.md#reglas-de-trabajo)). Todo lo que se sube debe pasar la moderación de Roblox: sin sangre, heridas, gore ni calaveras.
- Modelos 3D: generados con Meshy (MCP) desde el concepto 2D elegido, guardados en `assets/models/<modelo>/` y registrados en `assets/models/generated.json`. Se suben como `Model` con Open Cloud (al insertarlos en Studio llegan como paquete: quitar su `PackageLink` antes de tocarlos, o Studio avisa "Modifying packages"), se pasan a R15 con el auto setup de Studio y la versión lista para el juego vive en el place (Rojo no maneja `ServerStorage`): mobs en `ServerStorage.MobModels` (`Model` en `server/Mobs/Bodies`), cuerpos de los sets de apariencia en `ServerStorage.ClassBodies` (`Bodies` en `Data/Sets`) y armas y piezas de silueta en `ServerStorage.Gear` (`Model` en `Data/Feedback.Weapons` y `Data/Feedback.Silhouettes`); los objetos de escenario en `ServerStorage.ClaroProps` y el rincón de prueba en `Workspace.ClaroConcepto`. Los objetos facetados se pasan antes por `assets/models/flat_shade.py` (caras planas; `--texture 256` reduce la textura de las piezas) y el follaje usa material Fabric. Guardar el place después de cambiarla.
- Experiencias: Desarrollo (place `108125709288531`, donde se conecta Rojo y viven los modelos), Pruebas (`133134043407217`, experiencia `10779853355`) y Producción (`81544283091377`, experiencia `10779853588`). En Studio los places de Pruebas y Producción se llaman "Lugar de tibu_581: 11292026_1" y "…_2" (el nombre de la experiencia sí es el bueno). Para publicar una versión: en la ventana de Desarrollo (que el título lo diga), con Rojo conectado y sincronizado, File → Publish As → la experiencia de destino → marcar su place (no "Add as a new place") → Overwrite; la ventana sigue siendo Desarrollo. Primero a Pruebas, probar ahí con servidor y 2 clientes, y después lo mismo a Producción. Rojo solo se conecta a Desarrollo: si al abrir Pruebas o Producción se conecta solo, Disconnect. En una experiencia nueva, activar en File → Experience Settings → Security el acceso de Studio a las API.
- Botones en Play desde el MCP: `user_mouse_input` con coordenadas manda el clic al juego (ataca) en vez de al botón; usar `instance_path` (por ejemplo `LocalPlayer.PlayerGui.Dialogue.Panel.ScrollingFrame.TextButton`, el primero de la lista). Para atacar, clics con coordenadas: las teclas de habilidad mandadas con `user_keyboard_input` no llegan al combate (las de los paneles, como P o I, sí). En el simulador de móvil los clics a botones no llegan: abrir los paneles con su tecla.
- Varios clientes en Studio: en la barra de arriba, antes de pulsar ▶, elegir "Server & Clients" y el número de jugadores en el contador 👤 (con el juego corriendo el contador queda bloqueado; si arrancó con 0, cerrar y volver a empezar). Cada ventana (servidor y jugadores) aparece como una instancia aparte en el MCP.
- Pruebas en PC y en móvil (simulador de Studio y celular real) antes de dar algo por terminado.
