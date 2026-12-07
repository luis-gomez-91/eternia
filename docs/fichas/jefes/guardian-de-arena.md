# Jefe: Guardián de Arena

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Mazmorra:** [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) · **Posición:** 1
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
La estatua viva que cierra la sala de entrada de la tumba. Enseña la mecánica básica de la mazmorra: **los escudos se rompen**. Se cubre con una capa de arena que absorbe daño y, si el grupo no la rompe a tiempo, la capa lo cura; si la rompe, queda aturdido y se le puede pegar de más. En la fase 2 se mueve más y suma zonas que ralentizan.

## Aspecto
Estatua de arenisca tres veces más alta que un jugador, con cuerpo de guerrero y cabeza de chacal, ojos turquesa, collar ancho de oro y un lanzón de piedra del tamaño de un poste. La arena le cae de las articulaciones al moverse. Cuando se pone el escudo, la arena gira a su alrededor como una cáscara dorada. Silueta: la cabeza de chacal con orejas altas y el lanzón.

## Qué pone a prueba
Rol principal: **Daño** (concentrar para romper el escudo) con el **Tank** sosteniendo al jefe lejos del grupo (el Pisotón empuja). En normal se puede jugar solo y no exige roles; en difícil, el sanador cubre al que recibe la explosión del escudo.

**Duración objetivo:** 1,5 a 2,5 min en difícil con 3 jugadores (tank, sanador y daño; [referencia](../../PLAN.md#daño-de-los-jefes)). Con 4.000 de vida de nivel 1 (crece con la curva de poder), un grupo de 3 en nivel 22 le hace unos 830 de daño por segundo y lo mata en unos 100 s rompiendo los escudos (medido el 5 dic 2026).

**XP:** 1.600.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Lanzazo, Pisotón y Escudo de arena (cada 25 s). Velocidad 12 |
| 2 | 50% | Se desmorona (1,5 s sin recibir daño, banner "¡El Guardián se despierta!"): Escudo cada 18 s, suma Remolinos y Lluvia de lanzas, y la velocidad sube a 13 |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Lanzazo | 1 y 2 | Rectángulo rojo de 14 de largo y 7 de ancho al frente, 1,3 s | 70 de daño | Salir de la línea hacia un costado |
| Pisotón | 1 y 2 | Círculo rojo de radio 8 alrededor, 1,5 s | 55 de daño y empuja 12 studs | Alejarse del jefe o esquivar con Q |
| Escudo de arena | 1 y 2 | Arena que gira y brilla dorada 1,5 s, con sonido de aviso | Se cubre con un escudo que absorbe **6% de su vida máxima** (240 para 1 jugador en nivel 1, con la escala del grupo y la curva de poder) durante 10 s. Si se rompe en ese tiempo, queda aturdido 3 s y recibe +30% de daño esos 3 s. Si dura los 10 s, se disuelve y lo cura 5% | Todos al jefe (el que tenga más daño empieza); la barra del escudo se ve sobre su barra de vida |
| Remolinos | 2 | 3 círculos rojos de radio 4, uno bajo cada jugador (hasta 3) y el resto al azar, 1,2 s | 25 de daño; dejan un charco de arena de 8 s que ralentiza 40% | Salir del círculo y no pelear dentro de los charcos |
| Lluvia de lanzas | 2 | 6 círculos rojos de radio 3 al azar, 1 s; 2 tandas | 35 de daño | Salir de los círculos |

## Qué cambia en difícil
- Golpe básico: **Estocada** (cuerpo a cuerpo, 18 cada 2,5 s). Su daño en difícil va ×1,8 (`HardDamage`) en vez de ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Mecánica extra: **Escudo con explosión.** El Escudo de arena absorbe **5%** de su vida máxima (no 6%; con la vida ×1,5 de difícil es más que en normal) y, si no se rompe en los 10 s, además de curarlo explota: 60 de daño a todo el grupo y empuja. Hay que concentrar todo el daño, no repartirlo.
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; en la fase 2, tras el Pisotón encadena el Torbellino y tras el Torbellino la Lluvia de lanzas (si están listos), y ataca un 30% más seguido. Lanzazo 20%, Pisotón 50%, Torbellino 45% y Lluvia de lanzas 40% por tanda (cae dos veces) de la vida máxima de quien los recibe; avisos un 35% más cortos (mínimo 0,7 s). Medido en nivel 22 (6 dic 2026, con el piloto corregido): esquivando muere en 118 s sin bajas (tank al 32%); sin esquivar, el grupo cae a los 100 s. Los 165 s de antes eran del piloto del tank atado al jefe viejo. El escudo de la fase 2 ya no sale un 30% más seguido (en difícil `HardCooldown` solo acelera los ataques que pegan).
- Vida y daño de los jefes y mobs de la mazmorra: ver la [ficha de la mazmorra](../mazmorras/tumba-del-faraon-olvidado.md#qué-cambia-en-difícil).
- **Barrido** (zona con forma, en vez del Torbellino): la lanza barre la media sala de adelante (cono de 180° y 32 studs hacia su objetivo; una aguja recorre el cono mientras avisa), aviso entero de 1,8 s; 50% de la vida. Hay que pasar detrás del Guardián. Sigue al Pisotón como combo y encadena la Lluvia de arena.

## Recompensas
- Normal: 1 pieza personal (Común o Rara, a veces Épica); armas y escudos con más probabilidad.
- Difícil: Rara o Épica.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (piedra que se arrastra y rugido grave) | En juego: reusa `GuardianGrind` |
| Aviso | Antes del Pisotón y del Escudo de arena | En juego: reusa `BossWarn` |
| Ataques | Lanzazo / Pisotón / lanzas que caen | En juego: reusa `OgreSmash`, `OgreStomp` y `OgreRock` |
| Escudo | Se forma (arena que gira) / se rompe (cristal de arena) | En juego: `SunShield` al formarse y `SandShieldBreak` (107005600045251) al romperse (`BreakCue` del escudo; también el Manto de arena) |
| Cambio de fase | Se desmorona y despierta | En juego: reusa `OgreStomp` |
| Recibe golpe | | Usa los impactos de la clase que pega (superficie de piedra: ImpactStone) |
| Muere | Se deshace en arena | En juego: reusa `OgreDeath` más grave |
- Barrido: aviso `ConeWarn` (111796191559552) y golpe `SweepCrash` (122907458747864), con temblor de cámara.

## Notas de prueba
- Sin caja gris. Para hacerla hace falta el escudo que absorbe (hoy el motor solo tiene inmunidad total con `Evading`): un atributo `Shield` en el mob que `DamageService.Apply` gasta antes de la vida, con su barra en el cliente y la ventana de aturdimiento con `DamageTakenMult` (ya existe desde el escudo de Krag).
