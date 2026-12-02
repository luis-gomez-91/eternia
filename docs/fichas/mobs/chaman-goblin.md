# Mob: Chamán Goblin (sanador)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona o mazmorra:** Bosque Sombrío, Ruinas del Templo Verde (y la [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md))
**Concepto visual:** pendiente · **Caja gris:** hecha (`GoblinShaman` y `RootTotem` en `Data/Mobs`; el goblin con bastón, cristal y manto)

## Idea
Se queda atrás y cura a los goblins con un tótem. Enseña a elegir el objetivo: si no se le mata primero (o se rompe el tótem), la pelea se alarga mucho. Siempre va con 2 o 3 Goblins Saqueadores.

## Aspecto
Goblin de la misma familia que el Saqueador (verde oliva, orejas largas, ojos ámbar) pero más flaco y encorvado, con un manto de hojas y raíces negras, máscara de corteza y un bastón con un cristal morado. Cambia la silueta (bastón alto, manto) para leerse de lejos como "el que cura".

## Comportamiento
- **Patrulla:** quieto en el centro de su campamento.
- **Distancia a la que detecta:** 22 studs. Hace pelear a los goblins a menos de 14 studs.
- **Persigue:** no se acerca: se mantiene a 14 studs de su objetivo, detrás de los Saqueadores (`KeepDistance`, como la Araña Escupidora).
- **Vuelve a su sitio cuando:** se aleja más de 45 studs o no queda nadie cerca.

## Ataques (1 o 2)
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Tótem de raíz | Levanta el bastón 1 s (sin zona roja: no daña); aparece un tótem con un aro morado de radio 10 en el suelo | El tótem (60 de vida en nivel 8, se rompe de 2 o 3 golpes) cura 4% de la vida máxima por segundo a los goblins dentro del aro durante 8 s | — | 12 s |
| Espina negra | Línea roja de 2 de ancho hasta 24 studs, 0,8 s | Proyectil que daña al primer jugador que toca y lo ralentiza 30% durante 2 s | 9 (nivel 8) | 3,5 s |

El aro del tótem es morado (color de la zona), no verde menta, para no confundirse con la curación de los jugadores.

## Vida y daño por nivel
+12% por nivel. XP: 15 + 4 × nivel.
| Nivel | Vida | Daño (espina) |
|---|---|---|
| 1 | 75 | 4 |
| 8 | 165 | 9 |
| 10 | 210 | 11 |

## Qué suelta
- Botín de mob suelto (`MOB_LOOT`).
- "Tótem goblin" para el encargo 10 del Bosque Sombrío.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador (chillido y cascabeles) | En juego: `ShamanCackle` |
| Tótem | Clava el tótem; zumbido grave mientras cura | En juego: reusa `OgreStomp` con otro tono |
| Espina | Lanza la espina | En juego: reusa `SpiderSpit` con otro tono |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | | En juego: reusa `GoblinDeath` |

## Notas de prueba
- Caja gris (1 dic 2026): el tótem se pone entre el chamán y su objetivo, a 6 studs del objetivo (pegado al chamán no alcanzaba a los saqueadores que pelean cuerpo a cuerpo); en nivel 10 tiene 75 de vida. La espina ralentiza 30% durante 2 s (atributos `SlowUntil`/`SlowAmount` del personaje). En el evento, el chamán se queda junto al molino si nadie se le acerca a 22 studs.
