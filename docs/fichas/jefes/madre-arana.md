# Jefe: Madre Araña

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Mazmorra:** [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md) · **Posición:** 2
**Concepto visual:** [assets/models/mobs/spider/concept.png](../../../assets/models/mobs/spider/concept.png) aprobado (2 dic 2026); malla 3D en juego (la Araña Escupidora al triple con raíces moradas en el abdomen) · **Caja gris:** hecha (1 dic 2026, `Data/Dungeons` y `Data/Mobs`); aproximada con los ataques que el motor ya tiene (ver «Notas de prueba»)

## Idea
La reina de las Arañas Escupidoras, engordada por la raíz negra, en un nido redondo con huevos en las paredes. **Combina dos mecánicas:** zonas marcadas que se quedan (charcos de veneno que van llenando la sala) y adds (crías que corren y explotan). Lo memorable es la fase 2: sube al techo, llueven huevos y cae al centro.

## Aspecto
Araña enorme (unas 3 veces el largo de un jugador) de la misma familia que la Araña Escupidora, más oscura, con raíces negras que le salen del abdomen como un manto y lo hacen brillar en morado. Ojos ámbar, colmillos verde ácido (color del veneno, [GUIA-VISUAL.md](../../GUIA-VISUAL.md#código-de-color-de-combate-reservado)). Silueta: el abdomen grande con raíces.

## Qué pone a prueba
Rol principal: **Sanador** (el veneno y las crías le hacen daño a todo el grupo de a poco). El daño también se prueba: matar las crías antes de que lleguen. En normal no exige roles.

**Duración objetivo:** 2,5 a 3 min. Con 3.600 de vida de nivel 1 (5.000 hasta el 6 dic 2026, 4.300 hasta el 6 dic) y 8 s en el techo. En difícil, con 3 jugadores y esquivando, de 1,5 a 2,5 min ([PLAN.md](../../PLAN.md#daño-de-los-jefes)).

**XP:** 200.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Escupitajo, Crías y Capullo. Se mueve por el borde del nido (velocidad 12) |
| 2 | 40% | Sube al techo (8 s sin poder ser atacada) con Lluvia de huevos y cae con Caída. Después: esperas un 20% más cortas y crías cada 15 s |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Escupitajo | 1 y 2 | Círculo rojo de radio 5 bajo cada jugador, 1,2 s | 16 de daño. Deja un charco verde ácido de radio 5 que dura 10 s y hace 5 de daño por segundo | Salir del círculo hacia el borde de la sala, para no dejar charcos en el centro |
| Crías | 1 y 2 | Los huevos de la pared se sacuden 1 s | 4 [Crías de Araña](../mobs/cria-de-arana.md) que corren hacia el jugador más cercano y explotan | Matarlas en el camino (tienen poca vida) o alejarse de su explosión |
| Capullo | 1 y 2 | Línea blanca fina de ella al jugador, 1 s | Envuelve al jugador en un capullo 6 s (no se mueve ni ataca, pero no recibe daño de otros ataques) | Esquivar con Q durante el aviso; si te atrapa, el capullo (120 de vida) se rompe con el ataque básico del atrapado o de los compañeros |
| Lluvia de huevos | 2 (en el techo) | 8 círculos rojos de radio 4 al azar, 1,2 s; 3 tandas | 18 de daño; cada huevo que cae suelta una cría si nadie estaba en su círculo | Salir de los círculos; matar las crías que salen |
| Caída | 2 (al bajar) | Círculo rojo de radio 10 en el centro, 1,5 s, con sonido de aviso | 30 de daño y derriba 1 s | Alejarse del centro |

## Qué cambia en difícil
- Golpe básico: **Colmillo** (proyectil que sigue al objetivo, 20 cada 2,5 s, con veneno), sin zona roja. Su daño en difícil va ×3 (`HardDamage`) en vez de ×1,3; los charcos de ácido siguen con ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; tras la Lluvia de huevos encadena un Escupitajo; el Capullo va al sanador; en la fase 2 ataca un 35% más seguido. Escupitajo 30%, Capullo 15%, Lluvia 40% (en normal; en difícil la reemplazan las Hebras) y Caída 60% de la vida máxima de quien los recibe; avisos un 35% más cortos (mínimo 0,7 s).
- Mecánica extra: **Charcos que se juntan.** Dos charcos que se tocan forman uno más grande que dura 30 s. Si el grupo suelta los escupitajos en el centro, se queda sin lugar; hay que dejarlos en el borde, uno al lado del otro.
- **Hebras** (zona con forma, en vez de la Lluvia de huevos): 6 franjas de 6 studs y 70 de largo con pasillos de 6, hacia su objetivo y corridas al azar; caen dos veces (aviso de 1,8 y 1,4 s, enteros) y la segunda tanda cae sobre los pasillos de la primera. 30% de la vida por tanda, cada 14 s (9 s en la fase 2); encadena el Escupitajo. Vida de nivel 1 de 5.000 a 4.300 (6 dic 2026: 166 a 172 s con 5.000) y a 3.600 (6 dic 2026, ver «Notas de prueba»).

## Recompensas
- Normal: 1 pieza personal (Común o Rara, a veces Épica); guantes, botas y amuletos con más probabilidad.
- Difícil: Rara o Épica.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (chillido grave y patas) | En juego: `BroodScreech` (79330878060048) |
| Aviso | Antes del Capullo y de la Caída | En juego: reusa `BossWarn` |
| Ataques | Telaraña / llamado de crías / saco que revienta | En juego: `SpiderSpit` más agudo en el proyectil blanco (`WebShot`, 107559834230824, sigue en revisión y entra al aprobarse), `BroodScreech` más agudo al llamar a las crías y `EggBurst` (138177196405229) al abrirse un saco o romperlo |
| Cambio de fase | Sube al techo | En juego: `BroodClimb` (125872419190072) |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | | En juego: `BroodDeath` (138120211033658) |
- Hebras: aviso `StripeWarn` (114511436715482) y golpe `RayBlast` (122995624913095), con temblor de cámara.

## Notas de prueba
- Caja gris (1 dic 2026): Escupitajo (círculo bajo cada jugador que deja un charco de 10 s y 5 de daño por segundo), Crías (4 por tanda que reventan), Capullo (dardo que ralentiza al 85%, no envuelve) y, al 40%, 6 s inmune, Lluvia de huevos y Caída de radio 10. Falta: capullo con vida y los charcos que se juntan de difícil. Parada sin esquivar, unos 7 de daño por segundo en fase 1 y unos 5 en fase 2.
- Difícil con servidor y 3 clientes (6 dic 2026, después; Guardián, Luz y Fuego en nivel 12, equipo Raro, pilotos de `tools/boss-trial`). Con las Hebras al 30% y 4.300 de vida, esquivando: 143 a 161 s, y en dos de cuatro peleas moría alguien (el de daño en la fase 2, parado en los charcos cuando le caía una Caída que no vio; el tank, que tampoco salía de ellos). Con los pilotos que salen de los charcos como un jugador, el tank pega menos (la araña se queda sobre sus charcos y hay que sacarla) y el grupo baja unos 210 de vida por segundo: con 3.700 simulada, 123 y 142 s sin bajas. Queda en 3.600. Sin esquivar, con 3.600, el grupo entero cae a los 75 s (la araña al 57%).
