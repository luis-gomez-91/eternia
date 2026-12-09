# Medidor del muñeco

Mide cuánto tarda cada especialización en matar al muñeco de práctica (280.000 de vida), con nivel 50, equipo Raro de nivel 50 (el arma de la rama: mandoble en Armas, dos espadas en Furia, escudo en los tanks y en Sagrado, martillo en Castigo, orbe en el Brujo), activas en rango 2 y 3 pasivas en rango 5, sin definitiva. Resultado y tiempos objetivo en [PLAN.md](../../docs/PLAN.md#fase-2--clases).

1. Copiar los dos archivos a `src/shared/` (Rojo los sincroniza) y dar Play.
2. En el servidor de Play, con `execute_luau`: `return require(game.ReplicatedStorage.Shared.DevMeasureServer)`. Guarda una copia del perfil en `ServerStorage.MeasureBackup`, pone nivel 50 y deja un solo muñeco.
3. En el cliente: `require(game.ReplicatedStorage.Shared.DevMeasureClient)` y `_G.MeasureRun({ "Paladin.Retribution", "Mage.Fire" }, 2)` (lista de especializaciones y vueltas). Con un tercer argumento `true` (`_G.MeasureRun(lista, vueltas, true)`) el Maná empieza en 0, para ver el gasto sostenido de una pelea larga. Cada medida sale en la consola con `[Medida]` (tiempo, daño por segundo, segundos y % "sin recurso": libre con una activa lista que no se puede pagar) y queda en `_G.MeasureLog`; `_G.MeasureDone` dice si terminó. Una tanda larga sigue sola: esperar con un temporizador en segundo plano.
4. Al terminar, devolver el perfil (`DevData:Invoke("Restore", player, copia)` o `SetLevel` y la clase de antes: con acceso a las API se guarda el perfil real) y sacar los archivos de `src/shared/`.

Cambiar un número de `Data/` pide parar Play y volver a darlo. Cada especialización tiene en `DevMeasureClient` su distancia, sus 3 pasivas y sus activas por prioridad; guarda recurso para una de más prioridad que vuelve en menos de 4 s.
