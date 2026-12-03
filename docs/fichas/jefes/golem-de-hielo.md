# Jefe: Gólem de Hielo

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Mazmorra:** [Fortaleza de Escarcha](../mazmorras/fortaleza-de-escarcha.md) · **Posición:** 2
**Concepto visual:** [golem-de-hielo.jpg](../../../assets/concepts/bosses/golem-de-hielo.jpg) · **Caja gris:** pendiente

## Idea
El guardián de piedra enano que la Reina cubrió de hielo. Combina moverse y romper bloques: la sala entera se va helando.

## Aspecto
Gólem de 3 veces un jugador: bloques de piedra tallada con runas, hombros de cristal azul y un núcleo brillante en el pecho.

## Qué pone a prueba
**Daño** (romper bloques) y movimiento. 2 a 3 min. Nivel 29, 36.000 de vida para un jugador.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Puño, Pisotón, Suelo helado |
| 2 | 40% | El núcleo queda a la vista: +25% de daño recibido, y suma Estatuas |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Puño de escarcha | 1 y 2 | Círculo bajo el tank, 1,5 s | 400 de daño y 1 de Frío | Salir del círculo |
| Pisotón | 1 y 2 | Anillo a su alrededor, 1,8 s | 300 y empuja | Alejarse |
| Suelo helado | 1 y 2 | Manchas celestes, 1,5 s | Quedan 12 s y dan Frío a quien se queda | Seguir moviéndose |
| Estatuas | 2 | 2 estatuas enanas brillan, 2 s | Se vuelven bloques que lo curan 1,5% por segundo | Romperlas (600 de vida) |

## Qué cambia en difícil
- **Alud:** cada 35 s caen bloques en toda la sala salvo 2 círculos seguros.

## Recompensas
900 de XP y 1 pieza.

Objetos únicos: [lista](../objetos/OBJETOS.md#gólem-de-hielo-7).

## Sonidos
| Sonido | Cuándo | Estado |
|---|---|---|
| Rugido | Piedra y hielo que despiertan | Por generar |
| Aviso | Antes de Puño y Pisotón | Reusa `BossWarn` |
| Ataques | Puño, pisotón, suelo que se hiela | Por generar |
| Cambio de fase | Coraza que se parte | Por generar |
| Muere | Derrumbe | Por generar |

## Notas de prueba
- Reusa los círculos seguros que ya existen (Corona de Krag). Necesita rig propio.
