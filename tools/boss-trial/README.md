# Prueba de jefe

Pelea del Ogro de la Prueba (`TrialOgre`, nivel 50) con tank, sanador y daño en nivel 50, con equipo Raro de nivel 50, activas en rango 2 y 3 pasivas en rango 5. Cada cliente lo maneja un script (`Pilot.luau`), igual que el [medidor del muñeco](../dummy/README.md). Resultado y criterio en [PLAN.md](../../docs/PLAN.md#daño-de-los-jefes).

1. En la ventana de Desarrollo, "Server & Clients" con 3 jugadores y ▶ (el MCP solo arranca Play con un jugador). Cada ventana es una instancia aparte en el MCP: `list_roblox_studios`, y en cada cliente `game.Players.LocalPlayer.Name` dice quién es.
2. En el servidor, con `execute_luau`: el contenido de `Setup.luau`. Los roles van por orden de nombre (Player1 tank, Player2 sanador, Player3 daño); otros, con `_G.TrialRoles = { "Paladin.Protection", "Paladin.Holy", "Mage.Fire" }` antes. Guarda la copia de cada perfil en `ServerStorage.TrialBackup_<nombre>`: **copiarla afuera** (se pierde al parar el Play y los perfiles de prueba quedan en nivel 50 en el guardado real).
3. En cada cliente: el contenido de `Pilot.luau`, y después `_G.Pilot.SelectClass("<Clase>")` (para que tome la clase y el equipo nuevos).
4. Cada pelea, en este orden: servidor `_G.TrialStage(23)`, cada cliente `_G.Pilot.Start()`, servidor `return _G.TrialFight()` (o `_G.TrialFight(1.5)` para probar el daño del ogro ×1,5 sin reiniciar el Play). Devuelve la vida y el maná más bajos de cada uno y el resumen del jefe (`BossTrial:Invoke("Report")`).
5. Al terminar, devolver cada perfil con `DevData:Invoke("Restore", player, HttpService:JSONDecode(copia))`.

Por defecto los pilotos no esquivan: el daño recibido es el peor caso. Con `_G.PilotDodge = true` en cada cliente (antes de `_G.Pilot.Start()`) esquivan como un jugador normal: ven la zona roja del aviso (`MobCue` "Warn"), reaccionan entre 0,4 y 0,6 s después (`_G.PilotReaction`), una de cada 7 no la ven (`_G.PilotMiss`, 0,15) y salen al lugar seguro más cercano sin pared en medio, caminando o con el dash si caminando no llegan (2 cargas cada 4 s). El tank no esquiva los golpes con `Whiff` (el Golpe aplastante de Krag es para él). `_G.PilotResult` suma cuántas zonas vio, cuántas no vio y de cuántas salió (con cuántos dash). El daño, a 10 studs, se come el Pisotón; el sanador, a 22 detrás del tank, solo las rocas. No usan la definitiva salvo el tank bajo 35% y el sanador con 2 bajo 50%.

## Jefes de mazmorra

Los pilotos caminan en línea recta: si un pilar queda entre el grupo y el jefe (Gruñón, en la Guarida), el tank no llega y queda sin pegar, y el jefe se va con otro. `_G.TrialStage` ya pone a los 3 a la vista del jefe, a 22 studs (busca con rayos una dirección sin nada en el medio). El tank usa Provocar cuando el último aviso del jefe apunta a otro.

Mismos pilotos contra los 3 jefes de una mazmorra en difícil (`Dungeon.luau`), con el nivel del jefe en difícil: 12 en la Guarida y 22 en la Tumba, equipo Raro de ese nivel y los puntos de rama repartidos (activas a rango 2 y lo que sobra en las pasivas). Resultado en [PLAN.md](../../docs/PLAN.md#daño-de-los-jefes).

1. Servidor y 3 clientes como arriba.
2. En el servidor: `_G.TrialDungeon = { Id = "BlackrootDen", Level = 12 }` (o `{ Id = "ForgottenTomb", Level = 22 }`) y el contenido de `Dungeon.luau`. Guarda las copias de los perfiles como `Setup.luau` y arma la partida con los 3 (`Dungeon:Invoke("Start", { jugadores }, "Hard", id)`).
3. En cada cliente: `Pilot.luau` y `_G.Pilot.SelectClass("<Clase>")`.
4. Cada pelea: servidor `_G.TrialStage(n)` (n = 1, 2 o 3; `_G.TrialStage(n, 0.6)` multiplica el daño del jefe por 0,6 sin reiniciar el Play), cada cliente `_G.PilotBoss = "<Id del jefe>"` y `_G.Pilot.Start()`, servidor `return _G.TrialFight(110)`. Si el jefe sigue vivo al límite, lo quita y da el resumen de lo peleado.
5. Al terminar, devolver los perfiles como arriba.

`Dungeon:Invoke("Respawn", jugador, sala)` vuelve a poner los mobs de esa sala y da las otras por limpias. El daño y el sanador les pegan primero a los ayudantes que hay que romper (raíces vivas de Krag, sacerdotes y ankh del Faraón), al que tenga más vida, para que caigan casi a la vez (si no, los sacerdotes reviven); todos cortan las canalizaciones del jefe (barra de hechizo) con la activa que interrumpe de su clase, y un piloto que muere vuelve a pelear al reaparecer. Las peleas largas, mejor con `task.spawn` en el servidor (`_G.TrialFight` tarda más que el límite de una llamada del MCP) y leer el resultado después. Mientras el jefe es inmune (escudo de raíces de Krag), el tank le pega al ayudante más cercano; fuera de eso los pilotos no atacan a los ayudantes que no están en su lista (la Corte de Krag se junta).

Al morir el jefe final (también cuando `_G.TrialFight` llega al límite y lo quita) aparece el portal de salida en su sala, y el piloto que lo toca vuelve a la ciudad: para pelearlo otra vez, armar una partida nueva con `Dungeon:Invoke("Start", { jugadores }, "Hard", id)`, quitar los mobs de la partida vieja (con el mismo nombre, `_G.TrialStage` y los pilotos toman al primero que encuentran) y volver a llamar `_G.TrialStage`.
