# Mob: Guardia de Arena (de piedra)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Ciudad Enterrada (19–20); [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) (galería de los sarcófagos)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
Estatua viva y dura, como el Guardián de Musgo de la zona 1 pero con una capa de arena que se pone al bajar de la mitad de la vida. Enseña a pegarle en sus ventanas y a romper la capa. Despierta si alguien se le acerca o pisa su sello.

## Aspecto
- Estatua de arenisca con cabeza de chacal, del doble de alto que un jugador, collar de oro apagado y lanza corta de piedra. Los sellos de arena de la ciudad (encargo 11) son una marca turquesa en el suelo. Provisorio: bloques (`SandGuard`).

## Comportamiento
- **Patrulla:** quieta, parece una estatua; despierta (1,5 s) al estar a menos de 14 studs de un jugador o si recibe daño.
- **Distancia a la que detecta:** 14 studs.
- **Persigue:** velocidad 9. Después de 20 s sin jugadores cerca, vuelve a dormirse.
- **Vuelve a su sitio cuando:** se aleja más de 40 studs.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Lanzazo | Rectángulo rojo de 10 de largo y 5 de ancho, 1,2 s | Daño directo | 80 (nivel 19) | 4 s |
| Golpe de escudo | Círculo rojo de radio 6 delante de él, 1,4 s | Daño en área y empuja 10 studs | 55 (nivel 19) | 8 s |
| Capa de arena | Arena que gira 1 s; solo al bajar de 50% de vida | Escudo de 15% de su vida máxima, 8 s; si se rompe, lo aturde 2 s | — | Una vez |

## Vida y daño por nivel
Plantilla Élite ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 19 | 5.994 | 112 |
| 20 | 6.474 | 121 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín), con la columna Raro (es de plantilla de élite).
- Cuenta para el encargo 11 (los despiertan los sellos).

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: reusa `GuardianGrind` |
| Ataque | Despertar (piedra que se arrastra) / lanzazo / golpe de escudo | En juego: reusa `OgreSmash` (lanzazo) y `OgreStomp` (escudo) |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Se deshace en arena | En juego: reusa `OgreDeath` más grave |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Surface `Stone` (ImpactStone, ya subido); reusa el despertar del Guardián de Musgo (`Wake`).
