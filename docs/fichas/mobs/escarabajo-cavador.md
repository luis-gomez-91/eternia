# Mob: Escarabajo Cavador (de carga)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Oasis de Sal (11–13); [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md) (pasillo, canopes y Plaga de la Sacerdotisa)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
Sale de la arena y embiste en línea recta, como el Lobo Gris, pero más lento y con un aviso más largo: enseña a leer una carga con más tiempo. En la tumba se junta en enjambre.

## Aspecto
- Escarabajo del tamaño de un perro grande, caparazón azul turquesa metálico con bordes dorados, patas oscuras y cuernos cortos (distinto del escarabajo dorado de la montura, que es más claro). Provisorio: bloques (`Scarab`).

## Comportamiento
- **Patrulla:** enterrado (solo asoma el caparazón) hasta que un jugador está a 10 studs; sale con un salto corto.
- **Distancia a la que detecta:** 18 studs. En la tumba salen de charcos de arena o de canopes y corren directo al jugador más cercano.
- **Persigue:** velocidad 12. Si el objetivo está entre 6 y 22 studs y la embestida está lista, embiste.
- **Vuelve a su sitio cuando:** se aleja más de 45 studs; en la tumba no vuelve (desaparece al limpiarse la sala).

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Embestida | Línea roja de 3 de ancho y 20 de largo, 1,3 s; el escarabajo escarba | Se lanza en línea recta; daña al primero que toca | 30 (nivel 11) | 6 s |
| Mordisco | Rectángulo rojo de 4 × 3,5, 0,7 s | Daño directo | 18 (nivel 11) | 2,5 s |

## Vida y daño por nivel
Plantilla Normal ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 11 | 540 | 10 |
| 13 | 630 | 11 |
| 18 | 925 | 17 |
| 20 | 1.079 | 19 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín) fuera de la tumba; en la tumba los de los canopes y la Plaga no dan XP ni botín.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `ScarabSkitter` |
| Ataque | Embestida / mordisco | En juego: reusa `WolfCharge` (con `WolfGrowl` de aviso) y `WolfBite` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Chasquido de caparazón | En juego: `ScarabSkitter` más grave |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Surface `Flesh`. Se arma con el ataque `Charge` de los lobos y sale enterrado como la Cría de Araña (`ArenaService`).
