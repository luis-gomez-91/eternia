# Prueba de jefe

Pelea del Ogro de la Prueba (`TrialOgre`, nivel 50) con tank, sanador y daño en nivel 50, con equipo Raro de nivel 50, activas en rango 2 y 3 pasivas en rango 5. Cada cliente lo maneja un script (`Pilot.luau`), igual que el [medidor del muñeco](../dummy/README.md). Resultado y criterio en [PLAN.md](../../docs/PLAN.md#daño-de-los-jefes).

1. En la ventana de Desarrollo, "Server & Clients" con 3 jugadores y ▶ (el MCP solo arranca Play con un jugador). Cada ventana es una instancia aparte en el MCP: `list_roblox_studios`, y en cada cliente `game.Players.LocalPlayer.Name` dice quién es.
2. En el servidor, con `execute_luau`: el contenido de `Setup.luau`. Los roles van por orden de nombre (Player1 tank, Player2 sanador, Player3 daño); otros, con `_G.TrialRoles = { "Paladin.Protection", "Paladin.Holy", "Mage.Fire" }` antes. Guarda la copia de cada perfil en `ServerStorage.TrialBackup_<nombre>`: **copiarla afuera** (se pierde al parar el Play y los perfiles de prueba quedan en nivel 50 en el guardado real).
3. En cada cliente: el contenido de `Pilot.luau`, y después `_G.Pilot.SelectClass("<Clase>")` (para que tome la clase y el equipo nuevos).
4. Cada pelea, en este orden: servidor `_G.TrialStage(23)`, cada cliente `_G.Pilot.Start()`, servidor `return _G.TrialFight()` (o `_G.TrialFight(1.5)` para probar el daño del ogro ×1,5 sin reiniciar el Play). Devuelve la vida y el maná más bajos de cada uno y el resumen del jefe (`BossTrial:Invoke("Report")`).
5. Al terminar, devolver cada perfil con `DevData:Invoke("Restore", player, HttpService:JSONDecode(copia))`.

Los pilotos no esquivan: el daño recibido es el peor caso. El daño, a 10 studs, se come el Pisotón; el sanador, a 22 detrás del tank, solo las rocas. No usan la definitiva salvo el tank bajo 35% y el sanador con 2 bajo 50%.
