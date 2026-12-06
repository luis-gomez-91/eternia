# Jefe: Sacerdotisa Momia

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Mazmorra:** [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) · **Posición:** 2
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
La sacerdotisa del Faraón, que mantiene vivos a los guardias con su luz. Combina las dos mitades de la mecánica de la mazmorra: **cortar su curación** (la Luz de ankh, que canaliza y se interrumpe) y **romper el escudo de sus momias** (que llama con escudo). Si no se corta la luz, la pelea se alarga mucho; si no se rompe el escudo de las momias, el grupo pelea contra una pared. Es el jefe que obliga a elegir objetivo.

## Aspecto
Momia alta y delgada, de vendas crema y oro, con máscara dorada de rostro sereno (ojos turquesa), tocado con cobra y un báculo con un ankh de oro grande. Un velo de gasa turquesa le sale de los hombros. Sin heridas ni rostro descubierto: la máscara siempre puesta (regla de moderación). Silueta: el báculo-ankh y el velo.

## Qué pone a prueba
Rol principal: **Sanador y Daño** (el sanador sostiene al grupo y el daño corta la curación). Los que tienen aturdimiento, empuje o silencio brillan acá. En normal se puede jugar solo (a quien no tiene cómo interrumpir le alcanza con pegar fuerte: 4% de su vida en la canalización corta la luz) y no exige roles.

**Duración objetivo:** 1,5 a 2,5 min en difícil con 3 jugadores (tank, sanador y daño; [referencia](../../PLAN.md#daño-de-los-jefes)). Con 4.500 de vida de nivel 1 (crece con la curva de poder), un grupo de 3 en nivel 22 que corta la Luz de ankh la mata en unos 135 s (medido el 5 dic 2026).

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
| Luz de ankh | 1 y 2 | Aro dorado en el suelo a su alrededor y el ankh se enciende; canaliza 4 s (3 s en fase 2) con un sonido que sube; no se mueve | Si termina, se cura **12%** de su vida máxima (**15%** en la fase 2) y cura 25% a sus ayudantes cercanos | **Se corta** con aturdimiento, empuje, silencio o daño de golpe: 4% de su vida en la canalización. Cortada, queda 2 s sin poder hacer nada |
| La Corte | 1 y 2 | Cánticos y el ankh se sacude 1 s | Llama 2 Momias Vendadas de nivel 19 cada 30 s; cada una con un **Escudo de ankh** que absorbe 25% de su vida (no dan XP) | Romper el escudo antes de pegarle a la momia; mueren si muere la sacerdotisa |
| Plaga de escarabajos | 2 | 5 círculos rojos de radio 3 al azar, 1,2 s | 20 de daño; de cada círculo sale un Escarabajo Cavador (sin XP) que embiste a quien esté más cerca | Salir de los círculos y matar los escarabajos antes de que embistan |

## Qué cambia en difícil
- Golpe básico: **Chispa del ankh** (proyectil sagrado que sigue al objetivo, 24 cada 2,5 s). Su daño en difícil va ×2,2 (`HardDamage`) en vez de ×1,3 ([referencia](../../PLAN.md#daño-de-los-jefes)).
- Mecánica extra: **Vínculo de ankh.** Cada vez que llama la Corte, une a la sacerdotisa con una de sus momias con un haz dorado visible; mientras el vínculo está, la sacerdotisa recibe **50% menos** de daño. Hay que matar a la momia vinculada (con su escudo) para dejarla vulnerable; si el vínculo dura 15 s, la momia se disuelve y la sacerdotisa se cura 5%.
- Menos predecible ([PLAN.md](../../PLAN.md#daño-de-los-jefes)): elige al azar entre sus mecánicas listas; el Rayo del ankh va a uno al azar y la Atadura al sanador; tras la Plaga de escarabajos encadena el Rayo; en la fase 2 ataca un 35% más seguido. Rayo 30%, Atadura 10% y Plaga 35% de la vida máxima de quien los recibe; avisos un 35% más cortos (mínimo 0,7 s). Medido en nivel 22 (5 dic 2026): esquivando muere en 206 s sin bajas (sanador al 11%); sin esquivar, el grupo cae a los 125 s.
- Vida y daño de los jefes y mobs de la mazmorra: ver la [ficha de la mazmorra](../mazmorras/tumba-del-faraon-olvidado.md#qué-cambia-en-difícil).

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

## Notas de prueba
- Sin caja gris. Para hacerla el motor necesita: **canalización que se corta** (ataque con `Channel` y reglas de corte por efecto de control y por daño en una ventana, en `Combat/Status` y `DamageService`), el escudo que absorbe de los mobs (ver [Guardián de Arena](guardian-de-arena.md#notas-de-prueba)) y el vínculo entre la sacerdotisa y una momia (atributo de reducción de daño con un enlace al mob vinculado). La Corte y la Plaga usan `Summon` con escala de grupo como la de Krag.
