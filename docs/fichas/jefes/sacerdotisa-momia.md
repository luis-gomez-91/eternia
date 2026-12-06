# Jefe: Sacerdotisa Momia

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Mazmorra:** [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) · **Posición:** 2
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
La sacerdotisa del Faraón, que mantiene vivos a los guardias con su luz. Combina las dos mitades de la mecánica de la mazmorra: **cortar su curación** (la Luz de ankh, que canaliza y se interrumpe) y **romper el escudo de sus momias** (que llama con escudo). Si no se corta la luz, la pelea se alarga mucho; si no se rompe el escudo de las momias, el grupo pelea contra una pared. Es el jefe que obliga a elegir objetivo.

## Aspecto
Momia alta y delgada, de vendas crema y oro, con máscara dorada de rostro sereno (ojos turquesa), tocado con cobra y un báculo con un ankh de oro grande. Un velo de gasa turquesa le sale de los hombros. Sin heridas ni rostro descubierto: la máscara siempre puesta (regla de moderación). Silueta: el báculo-ankh y el velo.

## Qué pone a prueba
Rol principal: **Sanador y Daño** (el sanador sostiene al grupo y el daño corta la curación). Los que tienen aturdimiento, empuje o silencio brillan acá. En normal se puede jugar solo (a quien no tiene cómo interrumpir le alcanza con pegar fuerte: 4% de su vida en la canalización corta la luz) y no exige roles.

**Duración objetivo:** 1,5 a 2,5 min en difícil con 3 jugadores (tank, sanador y daño; [referencia](../../PLAN.md#daño-de-los-jefes)). Con 2.500 de vida de nivel 1 (crece con la curva de poder), un grupo de 3 en nivel 22 que corta la Luz de ankh y esquiva la mata en unos 100 s (medido el 6 dic 2026).

**XP:** 2.400.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Rayo del ankh, Vendas, Luz de ankh (cada 30 s) y la Corte (2 Momias con escudo cada 30 s). Velocidad 11 |
| 2 | 40% | Se envuelve en luz (1,5 s sin recibir daño, banner "¡La sacerdotisa invoca al ankh!"): esperas un 20% más cortas, Luz de ankh cada 18 s pero de 3 s, y suma la Plaga de escarabajos |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Rayo del ankh | 1 y 2 | Línea roja de 3 de ancho hasta 40 studs, 1,2 s; el ankh brilla | Proyectil: 55 de daño al primero que toca | Salir de la línea; el tank se lo queda |
| Vendas | 1 y 2 | Línea blanca fina de ella a un jugador, 1 s | Lo inmoviliza 3 s con vendas (no recibe daño extra; los compañeros pueden romperlas con 2 golpes) | Esquivar con Q durante el aviso |
| Luz de ankh | 1 y 2 | Aro dorado en el suelo a su alrededor y el ankh se enciende; canaliza 4 s (3 s en fase 2) con un sonido que sube; no se mueve | Si termina, se cura **12%** de su vida máxima (**10%** en la fase 2) y cura 25% a sus ayudantes cercanos | **Se corta** con aturdimiento, empuje, silencio o daño de golpe: 4% de su vida en la canalización. Cortada, queda 2 s sin poder hacer nada |
| La Corte | 1 y 2 | Cánticos y el ankh se sacude 1 s | Llama 2 Momias Vendadas cada 40 s, hasta 4 vivas a la vez (nivel 16 en la Tumba); cada una con un **Escudo de ankh** que absorbe 10% de su vida (no dan XP) | Romper el escudo antes de pegarle a la momia; mueren si muere la sacerdotisa |
| Plaga de escarabajos | 2 | 5 círculos rojos de radio 3 al azar, 1,2 s | 20 de daño; de cada círculo sale un Escarabajo Cavador (sin XP) que embiste a quien esté más cerca y se vuelve a enterrar a los 6 s | Salir de los círculos y matar los escarabajos antes de que embistan |

## Qué cambia en difícil
- Golpe básico: **Chispa del ankh** (proyectil sagrado que sigue al objetivo, 24 cada 2,5 s). Su daño en difícil va ×2,2 (`HardDamage`) en vez de ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Mecánica extra: **Vínculo de ankh.** Cada vez que llama la Corte, une a la sacerdotisa con una de sus momias con un haz dorado visible; mientras el vínculo está, la sacerdotisa recibe **50% menos** de daño. Hay que matar a la momia vinculada (con su escudo) para dejarla vulnerable; si el vínculo dura 15 s, la momia se disuelve y la sacerdotisa se cura 5%. En la fase 2, la Corte y la Luz de ankh no se aceleran: solo los ataques que pegan.
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; el Rayo del ankh va a uno al azar y la Atadura al sanador; tras la Plaga de escarabajos encadena el Rayo; en la fase 2 ataca un 35% más seguido. Rayo 30%, Atadura 10% y Plaga 35% de la vida máxima de quien los recibe; la Plaga cae dos veces, la segunda donde está cada uno (`HardRepeat`); avisos un 35% más cortos (mínimo 0,7 s). Medido en nivel 22 (6 dic 2026): esquivando muere en 98 s sin bajas (tank al 34%); sin esquivar, el tank muere y el sanador llega a 0%.
- Vida y daño de los jefes y mobs de la mazmorra: ver la [ficha de la mazmorra](../mazmorras/tumba-del-faraon-olvidado.md#qué-cambia-en-difícil).
- **Halo del ankh** (zona con forma, de más en sus dos fases): la luz quema toda la sala (34 studs) menos un hueco de 8 a su pie, aviso entero de 2,2 s; 50% de la vida. Los de lejos tienen que acercarse a ella. Encadena el Rayo del ankh. (Reemplazar la Plaga la dejaba sin escarabajos y blanda: 84 s y nadie moría sin esquivar.)

## Recompensas
- Normal: 1 pieza personal (Común o Rara, a veces Épica); báculos, amuletos y túnicas con más probabilidad.
- Difícil: Rara o Épica.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (canto agudo y cascabeles) | En juego: reusa `MummyGroan` |
| Aviso | Antes del Rayo del ankh y de las Vendas | En juego: reusa `BossWarn` |
| Luz de ankh | Canalización que sube de tono / cortada (chasquido seco) | En juego: reusa `OgreStomp` con otro tono; el corte, por generar |
| Ataques | Rayo / vendas que ligan / escarabajos que salen | En juego: reusa `SpiderSpit` y `OgreRock` |
| Cambio de fase | Se envuelve en luz | Por generar |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | La luz del ankh se apaga | En juego: reusa `MummyDeath` |
- Halo del ankh: aviso `RingWarn` (137385962558509) y golpe `QuakeBoom` (113922457324827), con temblor de cámara.

## Notas de prueba
- Sin caja gris. Para hacerla el motor necesita: **canalización que se corta** (ataque con `Channel` y reglas de corte por efecto de control y por daño en una ventana, en `Combat/Status` y `DamageService`), el escudo que absorbe de los mobs (ver [Guardián de Arena](guardian-de-arena.md#notas-de-prueba)) y el vínculo entre la sacerdotisa y una momia (atributo de reducción de daño con un enlace al mob vinculado). La Corte y la Plaga usan `Summon` con escala de grupo como la de Krag.
- Duración con esquive (6 dic 2026): esquivando duraba 206 s, y 266 s con el piloto corregido (el tank ya no se queda atado al jefe viejo). En la fase 2 tenía el vínculo casi siempre puesto, se juntaban hasta 20 escarabajos y momias, y se curaba con la Luz de ankh: la espera más corta de su fase (`HardCooldown` 0,65) también aceleraba la Corte y la Luz. Ahora `HardCooldown` solo acelera los ataques que pegan (no `Summon`, `Channel` ni `Shield`), la Corte tiene tope de 4 momias vivas (`Summon.Max`) cada 40 s, con escudo del 10% y de nivel 16, los escarabajos se entierran a los 6 s (`Spawn.Life`), la Luz de la fase 2 cura 10% y la vida bajó de 4.500 a 2.500. Con 3.000, esquivando 174 s y sin esquivar sobrevivían todos (117 s): por eso la Plaga cae dos veces.
- Pilotos nuevos (6 dic 2026): con servidor y 3 clientes, en nivel 22. Esquivando, 104 y 128 s sin bajas (el tank bajó al 16% en la primera); sin esquivar, el grupo entero cae a los 64 y 73 s. No cambia nada.
