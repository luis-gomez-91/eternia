# Jefe: Faraón Ankhamon

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Mazmorra:** [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) · **Posición:** final
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
El faraón olvidado que la ciudad selló bajo la arena por querer vivir para siempre. Es el villano de las Arenas Rojas (se lo ve en la escena de la historia 4). Pelea en 3 fases y las dos mitades de la mecánica de la mazmorra se juntan: primero un duelo, después el **Sol eterno** lo cubre con un escudo mientras dos sacerdotes lo curan (hay que cortar las curaciones y romper el escudo), y al final despierta la tormenta y los ankh de piedra de la sala lo curan hasta que se rompen.

## Aspecto
Momia de unas 2,5 veces la altura de un jugador, vendas doradas sobre piel de arenisca oscura, tocado de rayas turquesa y oro (nemes), barba postiza y collar ancho; en una mano el cetro-gancho de oro y en la otra un mayal. Los ojos son dos soles blancos. En la fase 3 el pecho se abre en un disco de luz (sin cuerpo visible por dentro: solo luz) y el nemes arde en llamas turquesa. Su trono es un bloque de oro bajo el hueco de luz del techo. Silueta: el tocado alto y el mayal.

## Qué pone a prueba
Rol principal: **todos**. El **Tank** sostiene a Ankhamon y recibe el Cetrazo; el **Daño** rompe el escudo y los ankh; el **Sanador** aguanta las marcas de la fase 3. En normal se puede jugar solo (los números de la fase 2 se ajustan a un jugador: un solo sacerdote).

**Duración objetivo:** 2,5 a 3,5 min en difícil con 3 jugadores (tank, sanador y daño; [referencia](../../PLAN.md#daño-de-los-jefes)). Con 4.000 de vida de nivel 1 (crece con la curva de poder) y los Ankh de piedra con 300, un grupo de 3 en nivel 22 lo mata en unos 195 s (fase 1 en 35 s; escudo y sacerdotes 35 s, que lo curan del 64 al 77%; ankh 25 s; medido el 5 dic 2026). Con 4.500 y los Ankh con 500 tardó 238 s (ankh 50 s); con 5.000, 227 s.

**XP:** 4.000.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Cetrazo, Mayal y Orbes de sol. Velocidad 13 |
| 2 | 65% | Vuelve al trono: el Sol eterno lo cubre con un **escudo de 10% de su vida** y 2 Sacerdotes Vendados lo curan 0,25% por segundo cada uno mientras estén vivos (entre los dos, más o menos lo que le pega un grupo de 3) y el rayo dorado los una. Cetrazo y Orbes siguen. Al romper el escudo, queda aturdido 5 s y recibe +40% de daño |
| 3 | 35% | Despierta la tormenta (banner "¡Ankhamon despierta la tormenta!"): esperas un 25% más cortas, Muro de arena y Maldición del faraón; 2 Ankh de piedra en la sala lo curan 0,25% por segundo cada uno hasta romperlos |

Si el escudo de la fase 2 no se rompe en 40 s, se reabsorbe y lo cura 10% (con 3 jugadores alcanza para matar a los sacerdotes y después romperlo); si los sacerdotes mueren antes, el escudo sigue pero ya no se cura.

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Cetrazo | 1, 2 y 3 | Cono rojo de 90° y radio 14 al frente, 1,3 s; levanta el cetro | 75 de daño | Salir del cono por un costado o por detrás |
| Mayal | 1 y 3 | Círculo rojo de radio 10 a su alrededor, 1,5 s; gira el mayal | 60 de daño y empuja 10 studs | Alejarse a más de 10 studs o esquivar con Q |
| Orbes de sol | 1 y 2 | Círculos rojos de radio 4 bajo cada jugador (hasta 3) y 2 al azar, 1,2 s | 40 de daño; dejan un charco de luz de 6 s que hace 8 por segundo | Salir del círculo y no quedarse en los charcos |
| Sol eterno | 2 | Columna de luz dorada sobre él y el escudo brilla, durante la pausa | Escudo (10% de su vida, con la escala del grupo) y 2 Sacerdotes Vendados con escudo propio de 25% de su vida | Cortar la curación: matar a los sacerdotes (o aturdirlos, que pausa su rayo 3 s) y romper el escudo con todo el daño |
| Muro de arena | 3 | Banda roja de 6 de ancho que cruza la sala de lado a lado con un hueco de 8 studs, 1,6 s; cada 12 s | 60 de daño y empuja 15 studs | Pasar por el hueco, o esquivar con Q |
| Maldición del faraón | 3 | 2 jugadores con una marca turquesa sobre la cabeza, 6 s (sonido de aviso) | Al terminar, cada marcado explota en radio 6: 80 de daño a los que estén a menos de 6 studs (el marcado no recibe daño de la explosión) | Separarse de los demás antes de que acabe; el sanador no se pone junto a un marcado |
| Ankh de piedra | 3 | Dos estatuas aparecen en bordes opuestos de la sala (300 de vida de nivel 1 cada una, con la escala del grupo y la curva de poder) y se unen a él con un rayo dorado | Cada una lo cura 0,25% por segundo | Romperlas; con grupo, conviene repartirse |

## Qué cambia en difícil
- Golpe básico: **Cayado** (cuerpo a cuerpo, 18 cada 2,5 s, en las 3 fases). Su daño en difícil va ×1,8 (`HardDamage`) en vez de ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Mecánica extra: **Sentencia del faraón** (fases 1 y 3, cada 35 s). Marca al jugador con más vida (en general, el tank) con un círculo de luz bajo los pies; 4 s después cae un rayo del Sol eterno en ese punto: 90 de daño y un charco de luz de radio 6 que dura 8 s y hace 12 por segundo. Hay que llevar la marca a un borde de la sala, lejos del grupo, antes de que caiga.
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; los Orbes caen dos veces seguidas donde está cada uno; tras el Mangual encadena los Orbes y tras el Muro el Mangual; el Muro cruza la sala a la altura del más lejano; en la fase 3 ataca un 40% más seguido. Cetro 20%, Mangual 50%, Orbes 55% por tanda, Muro 60% y Maldición 50% de la vida máxima de quien los recibe (la Sentencia, que siempre alcanza al marcado, sigue con daño fijo); avisos un 35% más cortos (mínimo 0,7 s). Medido en nivel 22 (5 dic 2026): esquivando muere en 183 s sin bajas (tank al 16%); sin esquivar, el grupo cae en 9 a 17 s.
- En la fase 2, los dos sacerdotes se reviven si el otro vive más de 10 s después de la muerte del primero: el grupo tiene que matarlos casi a la vez.
- Vida y daño de los jefes y mobs de la mazmorra: ver la [ficha de la mazmorra](../mazmorras/tumba-del-faraon-olvidado.md#qué-cambia-en-difícil).
- **Rayos del sol eterno** (zona con forma, en vez de los Orbes): 6 franjas de luz de 6 studs y 80 de largo con pasillos de 6, dos tandas (aviso de 1,8 y 1,3 s, enteros), la segunda sobre los pasillos de la primera; 45% de la vida por tanda. Sigue al Mayal como combo.

## Recompensas
- Normal: cofre personal con 1 o 2 piezas (Rara, a veces Épica), oro, 10 insignias y a veces una pieza de la apariencia **Custodio de Ankhamon** en su color base.
- Difícil: piezas Raras y Épicas, a veces Legendaria; 20 insignias; la apariencia en otro color; 1,5% de la montura **Escarabajo Dorado**; título "Vencedor de la Tumba del Faraón Olvidado".
- Primera vez: cierra la historia de las Arenas Rojas (el Sol eterno se apaga y la sala queda a oscuras con un haz de luz natural).

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Al empezar la pelea (voz grave y metálica de faraón) | En juego: `PharaohRoar` |
| Aviso | Antes del Cetrazo, el Muro de arena y la Sentencia | En juego: reusa `BossWarn` |
| Ataques | Cetrazo / mayal / orbes que caen / muro que avanza | En juego: cetrazo `PharaohScepter`; mayal, orbes y muro reusan los del ogro |
| Escudo y Ankh | Sol eterno que se forma y se rompe / ankh que se une y se rompe | En juego: `SunShield`; el ankh, por generar |
| Marca | Maldición del faraón: campana turquesa que se acelera | Por generar |
| Cambio de fase | Vuelve al trono (fase 2) / tormenta que despierta (fase 3) | En juego: reusa `PharaohRoar` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Grito grave y el Sol eterno que se apaga | En juego: `PharaohDeath` |
- Rayos del sol eterno: aviso `StripeWarn` (114511436715482) y golpe `RayBlast` (122995624913095), con temblor de cámara.

## Notas de prueba
- Sin caja gris. Necesita del motor: el escudo que absorbe y la canalización que se corta (ver [Sacerdotisa Momia](sacerdotisa-momia.md#notas-de-prueba)), un Slam con círculos seguros (ya existe: Corona de Krag), el Muro de arena como ataque con hueco, y marcas sobre jugadores con explosión. En un solo jugador (normal) se pone 1 sacerdote en la fase 2 y 1 solo Ankh de piedra en la fase 3.
- Vida medida en difícil (5 dic 2026), nivel 22, servidor y 3 clientes con los pilotos de `tools/boss-trial` (Warrior Guardián, Priest Luz y Mage Fuego): con 4.500 y los Ankh en 500, 238 s sin muertes (tank al 48% como mínimo, la fase 3 trabada 50 s en el 35% hasta romper los Ankh). Bajado a 4.000 y los Ankh a 300: 194 s sin muertes, tank al 32% como mínimo y sin cambios de objetivo (medido imitando los números nuevos en el mismo Play: daño recibido ×1,125 y Ankh con 300/500 de su vida).
