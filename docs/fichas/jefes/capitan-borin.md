# Jefe: Capitán Borin

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Mazmorra:** [Fortaleza de Escarcha](../mazmorras/fortaleza-de-escarcha.md) · **Posición:** 1
**Concepto visual:** [capitan-borin.jpg](../../../assets/concepts/bosses/capitan-borin.jpg) · **Caja gris:** pendiente

## Idea
El mejor capitán de los enanos leales, que subió a enfrentar a la Reina y volvió siendo suyo. Enseña el Frío y el Bloque de hielo.

## Aspecto
Enano de 1,5 veces un jugador, ancho, armadura azul glaciar, barba escarchada, ojos azules, escudo torre y martillo.

## Qué pone a prueba
**Tank** (el escudo mira a quien lo sostiene). 2 a 3 min. Nivel 29, 32.000 de vida para un jugador.

## Fases
| Fase | Empieza con vida | Qué cambia |
|---|---|---|
| 1 | 100% | Martillazo, Escudo en alto, Grito helado |
| 2 | 50% | Rompe los braseros menos uno y suma Carga |

## Ataques
| Ataque | Fase | Aviso visual | Qué hace | Cómo se evita o se responde |
|---|---|---|---|---|
| Martillazo | 1 y 2 | Cono de 90°, 1,3 s | 350 de daño y 1 de Frío | Salir por el costado |
| Escudo en alto | 1 y 2 | Levanta el escudo, 4 s | Bloquea 90% del daño de frente | Pegarle por la espalda o esperar |
| Grito helado | 1 y 2 | Barra de 2 s | 2 de Frío a todos en 20 studs | Interrumpir o alejarse |
| Carga | 2 | Franja hacia el más lejano, 1,5 s | 300 y derriba | Salir de la franja |

## Qué cambia en difícil
- **Orden de hielo:** cada 30 s encierra a un jugador al azar en un Bloque de hielo (aviso de 2 s).

## Recompensas
700 de XP y 1 pieza.

Objetos únicos: [lista](../objetos/OBJETOS.md#capitán-borin-7).

## Sonidos
| Sonido | Cuándo | Estado |
|---|---|---|
| Voz de mando | Al empezar y al cambiar de fase | Por generar |
| Aviso | Antes de Martillazo y Carga | Reusa `BossWarn` |
| Ataques | Martillo, escudo, grito, carga | Por generar |
| Recibe golpe | | Impactos de la clase |
| Muere | Los ojos se apagan y habla con su voz | Por generar |

## Notas de prueba
- Motor nuevo: reducción de daño solo de frente.
