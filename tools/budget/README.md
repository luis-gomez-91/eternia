# Presupuesto de piezas por zona

Cuenta lo que hay en cada zona y lo que le llega al cliente con el streaming, para compararlo con el presupuesto de [GUIA-VISUAL-TECNICA.md](../../docs/GUIA-VISUAL-TECNICA.md#presupuesto-por-zona). No va en Rojo: los archivos se pegan enteros en `execute_luau`.

1. Dar Play.
2. En el servidor: el contenido de `Measure.server.luau`. Da, por zona, las piezas del escenario, las mallas, las combinaciones distintas de malla y textura (lo que Roblox no puede agrupar), luces, emisores y mobs con sus instancias, y las instancias de cada tipo de mob.
3. Para medir el cliente, llevar el personaje a la zona (en el servidor, `PivotTo` a una fogata), esperar unos 8 s y en el cliente pegar `Measure.client.luau`. Llevarlo a una fogata la descubre en el perfil: al terminar, devolver `Campfires` como estaba (`DevData` `Snapshot` y `Restore`).

La memoria que da `Stats` en Studio incluye la de Studio y no sirve; la de un celular se mide en el celular (consola de desarrollador, F9) o con las métricas de rendimiento de Roblox.
