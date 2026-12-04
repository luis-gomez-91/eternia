# Mob: Ballestero Bandido (a distancia)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Mar de Dunas (14–17)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
Dispara desde la distancia y se esconde tras las dunas. Enseña a usar la cobertura y a acercarse en zigzag; es el equivalente a la Araña Escupidora de la zona 1, con más alcance y más daño.

## Aspecto
- Bandido con turbante claro y pañuelo en la cara, ballesta grande y una capa color arena para mimetizarse con las dunas. Provisorio: bloques (`Archer`).

## Comportamiento
- **Patrulla:** quieto sobre una duna o roca alta, en grupos de 2 junto a Bandidos.
- **Distancia a la que detecta:** 30 studs.
- **Persigue:** no se acerca: se mantiene a 18 studs de su objetivo (`KeepDistance`, como la Araña Escupidora) y retrocede si lo alcanzan.
- **Vuelve a su sitio cuando:** se aleja más de 55 studs o no queda nadie cerca.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Virote | Línea roja de 2 de ancho hasta 35 studs, 1,1 s | Proyectil que daña al primero que toca; la duna lo detiene | 36 (nivel 14) | 3 s |
| Virote pesado | Línea roja de 3 de ancho, 1,6 s; apunta con una luz roja | Mismo, pero atraviesa a todos en la línea | 55 (nivel 14) | 10 s |

## Vida y daño por nivel
Plantilla Normal ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 14 | 680 | 16 |
| 15 | 734 | 18 |
| 16 | 793 | 19 |
| 17 | 856 | 21 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- Cuenta para el encargo 6 de las Arenas Rojas.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `BanditShout` |
| Ataque | Virote y virote pesado | En juego: reusa `SpiderSpit`; el virote pesado avisa con `BossWarn` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Grito corto | En juego: `BanditDeath` |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Surface `Flesh`. Los virotes se frenan en las dunas (`ArenaService.FreeDistance`), por eso las dunas sirven de cobertura.
