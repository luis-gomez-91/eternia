# Mob: Sacerdote Vendado (sanador que protege)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Ciudad Enterrada (18–20); [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
Enseña la mecánica de la mazmorra desde los mobs comunes: pone **escudos** a sus aliados y los **cura** canalizando. Si no se le mata primero la pelea se alarga mucho; si se le corta la canalización, queda sin curar un rato. Siempre va con 2 o 3 Momias Vendadas.

## Aspecto
- Momia flaca y encorvada de vendas blancas con detalles turquesa, máscara de gasa con ojos turquesa y un báculo corto con un ankh dorado. Se lee de lejos como "el que cura" por el ankh y el aro dorado a sus pies. Sin heridas. Provisorio: bloques (`Priest`).

## Comportamiento
- **Patrulla:** quieto detrás de sus momias.
- **Distancia a la que detecta:** 22 studs. Hace pelear a las momias a menos de 14 studs.
- **Persigue:** no se acerca: se mantiene a 14 studs de su objetivo, detrás de las momias (`KeepDistance`).
- **Vuelve a su sitio cuando:** se aleja más de 45 studs o no queda nadie cerca.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Escudo de ankh | Levanta el báculo 1 s; un aro dorado sobre el aliado | Pone sobre un aliado a menos de 20 studs (el de menos vida sin escudo) un escudo que absorbe 25% de su vida máxima y dura 10 s | — | 10 s |
| Luz curativa | Aro dorado a sus pies y el ankh brilla; canaliza 3 s | Cura 20% de la vida máxima al aliado con menos vida; **se corta** con aturdimiento, empuje, silencio o 15% de su vida en daño | — | 12 s |
| Rayo menor | Línea roja de 2 de ancho hasta 24 studs, 0,9 s | Proyectil que daña al primero que toca | 40 (nivel 18) | 3,5 s |

## Vida y daño por nivel
Plantilla Resistente ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 18 | 1.480 | 22 |
| 19 | 1.598 | 24 |
| 20 | 1.726 | 26 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- "Amuleto de ankh" para el encargo 10 de las Arenas Rojas.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `MummyGroan` |
| Ataque | Escudo (campanilla) / luz curativa (cántico que sube) / rayo | En juego: escudo `SunShield`; la luz reusa `OgreStomp` y el rayo `SpiderSpit` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Cántico que se apaga | En juego: `MummyDeath` |

## Notas de prueba
- Ficha escrita el 2 dic 2026. La Luz curativa y el escudo necesitan del motor la canalización que se corta y el escudo que absorbe (ver [Sacerdotisa Momia](../jefes/sacerdotisa-momia.md#notas-de-prueba)).
