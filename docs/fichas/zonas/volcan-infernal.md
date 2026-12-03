# Zona: Volcán Infernal

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Niveles:** 40–50
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
La última zona: una forja demoníaca arma un ejército para despertar al dragón Ignaroth. Junta todo lo aprendido: grupos rápidos, lanzadores con barras largas, apoyos y suelo que arde.

## Ambiente y paleta
Ríos de lava, obsidiana, cielo rojo y ceniza que cae. Negro, naranja y rojo. Como la lava ya es roja, los avisos de ataque llevan borde claro y brillante.

## Mapa
Unos 1.100 studs, cerrado por paredes volcánicas ([plano en PLAN.md](../../PLAN.md#volcán-infernal-4050)). El volcán es la montaña y su cráter, la hondonada.

| Subárea | Niveles | Qué hay |
|---|---|---|
| Faldas de Ceniza | 40–43 | Bastión, obsidiana, géiseres, ríos de lava con puentes. Lugar del evento |
| Forja Demoníaca | 44–47 | Fortaleza, forjas, pozos de lava, cueva fresca |
| Cráter del Dragón | 48–50 | Puentes de basalto, altar, isla del Señor de Lava, puerta de la Guarida |

**Fogatas (5):** Bastión (portal), géiseres, cueva fresca, media subida y borde del cráter. **Hitos:** volcán humeante, fortaleza y ríos de lava. La lava quema y empuja de vuelta a la orilla.

## Mobs
| Mob | Subárea | Nivel | Ficha |
|---|---|---|---|
| Diablillo | Faldas | 40–42 | [diablillo.md](../mobs/diablillo.md) |
| Elemental de Magma | Faldas y Forja | 41–45 | [elemental-de-magma.md](../mobs/elemental-de-magma.md) |
| Dracónido Guerrero | Forja | 44–47 | [draconido-guerrero.md](../mobs/draconido-guerrero.md) |
| Brujo Demoníaco | Forja | 45–47 | [brujo-demoniaco.md](../mobs/brujo-demoniaco.md) |
| Dracónido Piromante | Cráter | 48–50 | [draconido-piromante.md](../mobs/draconido-piromante.md) |
| Titán de Ceniza (evento) | Faldas | según el evento | [roca-ardiente.md](../mobs/roca-ardiente.md) |

## Élite raro
[Señor de Lava](../mobs/senor-de-lava.md), nivel 48, cada 10 minutos. Vencerlo una vez abre la mazmorra.

## Evento de zona: Erupción
Cada 30 min, dura 5. Llueven rocas sobre las Faldas (marcas en el suelo), 3 oleadas de Diablillos y Elementales atacan el Bastión y al final llega el Titán de Ceniza. Si cae la muralla no hay cofre de oro. Participación como en las otras zonas.

## Encargos (12)
| # | Tipo | Descripción |
|---|---|---|
| 1 | Matar | 12 Diablillos |
| 2 | Recolectar | 6 fragmentos de obsidiana |
| 3 | Matar | 8 Elementales de Magma |
| 4 | Altar | Tapar 3 géiseres |
| 5 | Matar | 10 Dracónidos Guerreros |
| 6 | Recolectar | 6 espadas de la forja |
| 7 | Matar | 8 Brujos Demoníacos |
| 8 | Escoltar | El carro de agua hasta la cueva fresca |
| 9 | Matar | 8 Dracónidos Piromantes |
| 10 | Recolectar | 5 runas de fuego |
| 11 | Altar | Romper 4 altares (cada uno llama 2 Diablillos) |
| 12 | Altar | Encender 3 balizas del cráter |

## Misión de historia (4)
1. **Víveres en la ceniza** (40, Ilse): cortar el paso a los diablillos.
2. **Los fuelles** (44, Ilse): detener la forja y avisar a Tarek.
3. **Para quién forjan** (46, Tarek y Anwen): subir al cráter; Anwen habla de Ignaroth.
4. **La puerta de brasa** (47, Anwen): el corazón del Señor de Lava y las runas abren la Guarida (nivel 47, élite derrotado).

## XP del 40 al 50
175.581 XP con la [tabla actual](../niveles.md#por-nivel), provisional. Como porcentaje de la banda:

| Fuente | Parte |
|---|---|
| Encargos (12; 3% cada uno) | 36% |
| Historia (4: 3, 4, 6 y 7%) | 20% |
| Mazmorra normal con la primera victoria del día | 14% |
| Mobs | 26% |
| Élite y eventos | 4% |

## Cofres y NPCs
10 cofres (3 en las Faldas, 4 en la Forja, 3 en el Cráter). NPCs: [Comandante Ilse](../npcs/comandante-ilse.md), [Forjador Tarek](../npcs/forjador-tarek.md) y [Sabia Anwen](../npcs/sabia-anwen.md).

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md). Fondo: ceniza y viento (Faldas), martillos y lava (Forja), rugido grave lejano (Cráter). Tambores y metales intensos.

## Notas de prueba
- Sin caja gris. Motor nuevo: pasiva Estallido, daño de la lava, muralla con vida.
