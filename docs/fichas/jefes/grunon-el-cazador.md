# Jefe: Gruñón el Cazador

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Mazmorra:** [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md) · **Posición:** 1
**Concepto visual:** pendiente · **Caja gris:** hecha (1 dic 2026, `Data/Dungeons` y `Data/Mobs`); aproximada con los ataques que el motor ya tiene (ver «Notas de prueba»)

## Idea
El cazador de Krag, que caza lobos para el rey y ahora caza aventureros. Enseña la mecánica básica de la mazmorra: **las zonas marcadas pueden quedarse en el suelo**. Sus cepos se quedan armados y hay que moverse entre ellos; en la fase 2 suelta lobos, que también caen en los cepos si el jugador los lleva hasta ahí.

## Aspecto
Goblin el doble de grande que un Saqueador, de la misma familia (verde oliva, orejas largas, ojos ámbar), con una capa de piel de lobo gris con la cabeza de capucha, cinturón con cepos de hierro colgando y un arpón de madera con cuerda en la mano. Una raíz negra le envuelve el brazo del arpón. Silueta: la capucha de lobo y el arpón largo.

## Qué pone a prueba
Rol principal: **Daño** (moverse sin dejar de pegar). En normal se puede jugar solo y no exige roles; en difícil, el sanador aprende a cubrir a quien queda atrapado.

**Duración objetivo:** 2 a 3 min. Con 4.000 de vida para un jugador y unos 35 a 40 de daño por segundo en nivel 8, son unos 110 s pegando más los movimientos.

**XP:** 150.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Arpón, Cepos y Cuchillada. Velocidad 14 |
| 2 | 50% | Silba (1,5 s sin recibir daño, banner "¡Gruñón suelta a la jauría!"), llama 2 Lobos Grises de nivel 8 y suma Anillo de cepos |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Arpón | 1 y 2 | Línea roja de 3 de ancho hasta 30 studs, 1 s, con sonido de cuerda | 20 de daño y arrastra al jugador hasta él | Salir de la línea o esquivar con Q; si te arrastra, alejarte antes de la Cuchillada |
| Cepos | 1 y 2 | 3 círculos rojos de radio 3 bajo y cerca de su objetivo, 1,2 s | 15 de daño e inmoviliza 2 s a quien queda dentro. El cepo queda en el suelo 20 s, marcado en rojo apagado, y atrapa a quien lo pisa | Salir del círculo y no pisar los cepos armados |
| Cuchillada | 1 y 2 | Rectángulo rojo de 7 × 5 al frente, 0,7 s | 14 de daño | Ponerse a un costado o detrás |
| Anillo de cepos | 2 | 6 círculos de radio 3 en anillo a 8 studs de él, 1,4 s | Los mismos cepos de arriba, todos a la vez | Quedarse cerca de él (dentro del anillo) o lejos (fuera) |
| Jauría | 2 (al entrar) | Silbido | 2 Lobos Grises que embisten (su ficha: [mob-de-carga.md](../mobs/mob-de-carga.md)). Un lobo que pisa un cepo queda atrapado 4 s | Matarlos o hacerlos embestir a través de un cepo; mueren si muere Gruñón |

## Qué cambia en difícil
- Golpe básico: el Cuchillo (cuerpo a cuerpo, 10 cada 2,5 s), el mismo de normal. Su daño en difícil va ×3 (`HardDamage`) en vez de ×1,3; los cepos siguen con ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; tras los Cepos encadena el Arpón hacia donde fue su objetivo; el Arpón va al más lejano; en la fase 2 ataca un 25% más seguido. Arpón 35%, Cepos 30% y Anillo de cepos 45% de la vida máxima de quien los recibe; avisos un 35% más cortos (mínimo 0,7 s).
- Mecánica extra: **Presa marcada.** Cada 20 s marca a un jugador con un ícono de diana; 4 s después cae un cepo grande de radio 6 donde esté. El marcado debe alejarse del grupo, y si deja el cepo grande sobre un lobo, el lobo queda atrapado 8 s.
- **Cerco de cepos** (zona con forma, en vez del Anillo de cepos): anillo rojo de 32 studs con centro seguro de 7 alrededor de Gruñón (borde turquesa y una línea que se cierra hacia el centro), aviso entero de 2,2 s; 45% de la vida de quien queda afuera del hueco. Los de lejos tienen que meterse junto al jefe.

## Recompensas
- Normal: 1 pieza personal (Común o Rara, a veces Épica); armas y capas con más probabilidad.
- Difícil: Rara o Épica.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (risa y grito goblin grave) | En juego: `GrunonLaugh` (114493609780087) |
| Aviso | Antes del Arpón (cuerda que se tensa) y del Anillo de cepos | En juego: reusa `BossWarn` |
| Ataques | Arpón / cepo que se cierra / Cuchillada | En juego: `GrunonHarpoon` (118113874622295, proyectil de acero), `TrapSnap` (121276293758002) en los 3 ataques de cepos y la Cuchillada con `BanditSlash` más grave |
| Cambio de fase | Silbido de cazador | En juego: `GrunonWhistle` (122864120926172) |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | | En juego: `GrunonDeath` (74380905195264) |
- Cerco de cepos: aviso `RingWarn` (137385962558509) y golpe `QuakeBoom` (113922457324827), con temblor de cámara a menos de 70 studs.

## Notas de prueba
- Caja gris (1 dic 2026): Arpón (dardo de 20 que arrastra), Cepos y Anillo de cepos que quedan armados 20 s (se arman a los 2,5 s, el que pisa uno recibe 15 y queda inmóvil 2 s; atrapan también a los lobos), Cuchillada y Jauría (2 Lobos Grises de nivel 8) al 50%. Falta: la Presa marcada de difícil. Parado sin esquivar, un jugador de nivel 10 recibe unos 7 de daño por segundo (11 ataques en 23 s).
