# Mob: Cría de Araña (add que explota)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona o mazmorra:** [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md) (Puente del nido y pelea de la [Madre Araña](../jefes/madre-arana.md))
**Concepto visual:** [assets/models/mobs/spider/concept.png](../../../assets/models/mobs/spider/concept.png) aprobado (2 dic 2026); malla 3D en juego (la Araña Escupidora en chico) · **Caja gris:** hecha (1 dic 2026): corre al jugador y revienta (Slam de radio 3 que la mata); el veneno de 4 s no está

## Idea
Arañitas que salen de los huevos, corren hacia el jugador más cercano y explotan. Tienen poca vida: enseñan a matar adds en el camino antes de que lleguen. No dan XP ni botín.

## Aspecto
Una Araña Escupidora en chico (un tercio de su tamaño), más clara y con el abdomen hinchado y brillante en verde ácido (el color del veneno: se lee como "va a explotar").

## Comportamiento
- **Patrulla:** no tiene: nace persiguiendo.
- **Distancia a la que detecta:** toda la sala.
- **Persigue:** rápida (18), al jugador más cercano.
- **Vuelve a su sitio cuando:** no vuelve; si en 12 s no llega a nadie, explota sola donde está.

## Ataques (1 o 2)
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Reventar | Al llegar a 3 studs de un jugador se para; círculo rojo de radio 3, 0,8 s | Explota y muere. Deja a los alcanzados envenenados 4 s (3 por segundo) | 12 (nivel 8) | Una vez |

## Vida y daño por nivel
8% más por nivel. No da XP.
| Nivel | Vida | Daño (reventar) |
|---|---|---|
| 8 | 40 | 12 |
| 10 | 50 | 15 |

## Qué suelta
- Nada.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Nace | Sale del huevo | En juego: reusa `SpiderAggro` |
| Aviso | Antes de reventar (silbido que sube) | Por generar |
| Reventar | Explota | En juego: reusa `OgreRock` |
| Recibe golpe | | Usa los impactos de la clase que pega |

## Notas de prueba
-
