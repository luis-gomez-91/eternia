# Jefe: Rey Goblin Krag

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Mazmorra:** [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md) · **Posición:** final
**Concepto visual:** pendiente · **Caja gris:** hecha (1 dic 2026, `Data/Dungeons` y `Data/Mobs`); aproximada con los ataques que el motor ya tiene (ver «Notas de prueba»)

## Idea
El villano del Bosque Sombrío: el rey de los goblins, que alimenta la raíz madre para que lo haga más fuerte. Se lo ve en la escena de la misión de historia 4. Pelea en 3 fases y cada una cambia el combate: primero un duelo, después la raíz madre lo protege y hay que romperla, y al final se funde con ella y casi toda la sala se marca. Con él se ajusta el daño de los jefes (tarea que pasa de la Fase 2).

## Aspecto
Goblin enorme (unas 2,5 veces la altura de un jugador), gordo y de hombros caídos, de la familia del Saqueador (verde oliva, orejas largas, ojos ámbar), con una corona de raíces negras, un manto de pieles y botín (cadenas de oro, monedas) y un cetro-maza de raíz con un cristal morado grande en la punta. Su trono es un nudo de raíces unido a la raíz madre, que llena la pared del fondo. En la fase 3 las raíces le suben por los brazos y brilla en morado.

## Qué pone a prueba
Rol principal: **Tank** en difícil (el Golpe aplastante tiene que recibirlo alguien) y **todos** en normal (las zonas de la fase 3 piden moverse bien). En normal se puede jugar solo.

**Duración objetivo:** 2,5 a 3,5 min en difícil con 3 jugadores ([PLAN.md](../../PLAN.md#daño-de-los-jefes)). Con 4.000 de vida de nivel 1 y 6 s de ventana con daño extra en la fase 2.

**XP:** 450.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Cetrazo y Raíces del trono. Velocidad 13 |
| 2 | 70% | Vuelve al trono: la raíz madre lo protege (no recibe daño) mientras sigan vivas 3 Raíces vivas en los bordes de la sala. Ondas de raíz y la Corte. Al romper la tercera, queda aturdido 6 s y recibe un 50% más de daño |
| 3 | 35% | Se funde con la raíz madre (banner "¡Krag despierta la raíz madre!"): esperas un 25% más cortas, el Cetrazo deja una grieta y suma Corona de espinas |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Cetrazo | 1, 2 y 3 | Cono rojo de 90° y radio 12 al frente, 1,2 s; levanta el cetro | 28 de daño. En la fase 3 deja una grieta morada en el cono que hace 8 de daño por segundo durante 4 s | Salir del cono por un costado o por detrás |
| Raíces del trono | 1 y 3 | 3 líneas rojas de 4 de ancho desde el trono hacia los jugadores, 1,2 s | 20 de daño. La raíz queda 6 s como muro y corta el paso | Salir de la línea; no quedar encerrado entre muros |
| Raíces vivas | 2 | Brillan las 3 raíces de los bordes | Cada una tiene 200 de vida (con la escala del grupo) y hace 10 de daño a quien está pegado a ella cada 3 s | Romperlas; con grupo, conviene repartirse |
| Ondas de raíz | 2 | Anillos rojos que salen del trono hacia afuera, uno cada 2 s, con un hueco de 60° que cambia de lugar | 15 de daño por anillo | Pasar por el hueco de cada anillo, o esquivar con Q |
| La Corte | 2 | Cuerno goblin | 2 Goblins Saqueadores y 1 Chamán Goblin cada 35 s, hasta 4 Saqueadores y 2 Chamanes vivos a la vez (no dan XP) | Matar primero al Chamán (su tótem cura a los goblins, pero no a Krag); mueren si muere Krag |
| Corona de espinas | 3 | Toda la sala en rojo salvo 3 círculos seguros de radio 5 que se mueven despacio, 1,8 s, con sonido de aviso; cada 15 s | 40 de daño a quien no está en un círculo seguro | Entrar en un círculo seguro, o esquivar con Q justo antes del golpe |

## Qué cambia en difícil
- Golpe básico: **Puñetazo del rey** (cuerpo a cuerpo, 20 cada 2,5 s, en las 3 fases). Su daño en difícil va ×1,7 (`HardDamage`) en vez de ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; tras la Corona de espinas encadena las Raíces hacia su objetivo; las Raíces van al más lejano y las Ondas cruzan por uno al azar (no siempre por el tank); en la fase 3 ataca un 40% más seguido. Cetrazo 20%, Raíces 45%, Ondas 40% y Corona 60% de la vida máxima de quien los recibe (el Golpe aplastante sigue fijo: es para el tank); avisos un 35% más cortos (mínimo 0,7 s).
- Mecánica extra: **Golpe aplastante** (fases 1 y 3, cada 20 s). Cono angosto rojo oscuro de 30° y radio 10, 1,5 s. Si alguien está en el cono, recibe 60 de daño (el tank, con su defensa). Si no hay nadie, el golpe sacude toda la sala con 30 de daño para todos.
- En la fase 2, una Raíz viva que queda sola se cura entera si las otras se rompen con más de 10 s de diferencia: el grupo tiene que repartirse.
- **Zarzal** (fase 3, el suelo que se achica, en vez de la Corona de espinas): las raíces cierran la sala hacia el trono (el sitio de Krag, no donde pelea) en tres golpes seguidos, con huecos seguros de 22, 14 y 7 studs (aviso de 2,2 s y 1,6 s, enteros); 40% de la vida en cada golpe para quien queda afuera. Encadena las Raíces.

## Recompensas
- Normal: cofre personal con 1 o 2 piezas (Rara, a veces Épica), oro, 10 insignias y a veces una pieza de la apariencia **Guardián de Raíz Negra** en su color base.
- Difícil: piezas Raras y Épicas, a veces Legendaria; 20 insignias; la apariencia en otro color; 1% de la montura **Lobo de Raíz Negra**; título "Vencedor de la Guarida de Raíz Negra".
- Primera vez: cierra la historia del Bosque Sombrío (la raíz madre se seca y la sala se ilumina).

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (grito de rey goblin, grave) | En juego: `KragRoar` (98688988219124) |
| Aviso | Antes del Cetrazo, la Corona de espinas y el Golpe aplastante | En juego: reusa `BossWarn` |
| Ataques | Cetrazo y Golpe aplastante / raíces que salen / ondas y Corona / cuerno de la Corte | En juego: `KragScepter` (128262410537648), `RootBurst` (122217266888809, proyectil de raíz), ondas y Corona con `RootBurst` y el cuerno `GoblinHorn` (91641404952262) más agudo |
| Cambio de fase | Raíz madre que lo cubre (fase 2) / latido y grito (fase 3) | En juego: `RootShield` (127271963771668) / `RootHeartbeat` (88534327074276) y `KragRoar` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Grito y la raíz madre que se seca | En juego: `KragDeath` (117885227358738) |
- Zarzal: aviso `ShrinkWarn` (92770625437116) y golpe `QuakeBoom` (113922457324827), con temblor de cámara.
- Raíz viva: el azote suena con `RootLash` (135253491409708).

## Notas de prueba
- Pelea de verdad (6 dic 2026, difícil, nivel 50): suenan el rugido, el cetrazo, las raíces, el escudo de la fase 2, el cuerno de la Corte y el latido con rugido de la fase 3. En su sala oscura se veía casi negro (solo la corona): los jefes de mazmorra llevan una luz suave sin sombras (`BossLight` en `MobService`) y ahora se ven sus colores.
- Caja gris (1 dic 2026): Cetrazo (rectángulo de 12 × 11, sin grieta), Raíces del trono (un dardo, sin muro), al 70% la Corte (2 Saqueadores y 1 Chamán de nivel 9 cada 25 s) y Ondas de raíz como círculos al azar, al 35% la Corona de espinas. Parado sin esquivar, unos 9 de daño por segundo.
- Escudo y círculos seguros (2 dic 2026): al 70% Krag queda inmune (`Shielded`) hasta que caen las 3 Raíces vivas (`LivingRoot`, 600 de vida con la escala del grupo, quietas a 24 studs a los lados y 28 al fondo; azotan con `RootLash`: radio 4,5, 10 de daño cada 3 s); con la última, aturdido 6 s y +50% de daño recibido (`DamageTakenMult`, `PhaseDef.Shield`). La Corona de espinas es un Slam de radio 15 con 3 círculos seguros turquesa de radio 5 (`AttackDef.Safe`) que se sortean en cada golpe (no se mueven). Probado en Play: salen las 3 raíces, el escudo, la ventana de daño y se apaga a los 6 s. Falta: ondas con hueco y el Golpe aplastante y la mecánica de las raíces que se curan de difícil.
- Fase 2 con poco daño (5 dic 2026): dos de las tres Raíces vivas salían encima de los pilares de adorno del Trono (a 13 studs del suelo) y no se les podía pegar; los pilares pasan a las esquinas del fondo. El tótem del Chamán de la Corte le curaba a Krag un 4% de su vida por segundo mientras era inmune (del 69% al 100%): las auras de curación ya no curan a los jefes. Vida de Krag de 7.500 a 5.500 y de las raíces de 600 a 350. Medido en difícil en nivel 12 con servidor y 3 clientes (Warrior Guardián, Priest Luz y Mage Fuego, pilotos de `tools/boss-trial`): 278 s antes de bajar la vida (raíces 75 s) y 205 s con los números nuevos imitados en el mismo Play (daño recibido ×1,364, raíces con 350/600 de su vida y sin curación de auras al jefe; fase 1 40 s, raíces 52 s, fase 2 58 s, fase 3 55 s), sin muertes, tank al 19% como mínimo con la Corte sin matar (hasta 12 ayudantes: los pilotos no la atacan, salvo el tank mientras Krag es inmune).
- Duración con esquive (6 dic 2026): esquivando duraba 257 s. En la fase 2 la Corte se juntaba sin fin (hasta 12 ayudantes) y Krag se trepaba a un muro de la sala de 14 studs, donde no se le llegaba (ya no salta: `AgentCanJump` apagado en los jefes); los pilotos de daño no atacaban a la Corte (ahora sí, la que está junto al tank). Corte con tope de vivos (`Summon.Max`: 4 Saqueadores y 2 Chamanes) cada 35 s, Krag de 5.500 a 4.000, raíces de 350 a 200, Raíces 45% y Ondas 40% de la vida (antes 30% y 25%). Medido en difícil en nivel 12 con servidor y 3 clientes: esquivando, 186 s sin bajas (tank al 33%); sin esquivar, 169 s con el tank muerto una vez y el Mage al 12%.
- Pilotos nuevos (6 dic 2026): con servidor y 3 clientes, en nivel 12. Esquivando, 178, 189, 179 y 186 s sin bajas (una quinta pelea se reinició sola a los 89 s, sin muertes, y no se repitió). Sin esquivar, el grupo caía entero en una de dos: las Ondas de raíz cruzaban siempre por el tank, así que en la fase 2 (unos 90 s) al sanador y al daño no les llegaba nada y todo el castigo quedaba en el Zarzal de la fase 3. En difícil las Ondas apuntan a uno al azar (`Aim = "Random"`): sin esquivar, el grupo entero cae a los 159 y 194 s; esquivando, 179 y 186 s sin bajas.
