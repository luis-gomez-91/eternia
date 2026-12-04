# Mob: Guardián de Musgo (de piedra)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona o mazmorra:** Bosque Sombrío, Ruinas del Templo Verde (y la galería de la [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md), nivel 9)
**Concepto visual:** [assets/models/mobs/golem/concept.png](../../../assets/models/mobs/golem/concept.png) aprobado (2 dic 2026); malla 3D en juego · **Caja gris:** hecha (`MossGuardian` en `Data/Mobs`, cuerpo `Golem` en bloques)

## Idea
Una estatua del templo despertada por las raíces negras: lento, con mucha vida y golpes fuertes y muy avisados. Enseña a pegar en la ventana después de su golpe y a no quedarse delante. Es el primer mob de piedra: sus golpes suenan con ImpactStone (`Surface = "Stone"`).

## Aspecto
Gólem de piedra gris verdosa, el doble de alto que un jugador, cubierto de musgo con raíces negras metidas entre las piedras y una grieta en el pecho que brilla en morado. Ojos ámbar. Hombros enormes y brazos largos que llegan al suelo. Se lee más pesado que cualquier otro mob de la zona.

## Comportamiento
- **Patrulla:** ninguna. De pie como estatua (no se distingue mucho del decorado) hasta que alguien se acerca; al despertar se sacude y suelta polvo.
- **Distancia a la que detecta:** 14 studs (corta: se puede pasar al lado con cuidado). Despierta a los guardianes a menos de 12 studs.
- **Persigue:** lento (10). Los jugadores se le escapan caminando.
- **Vuelve a su sitio cuando:** se aleja más de 40 studs o no queda nadie cerca; vuelve a quedarse quieto como estatua.

## Ataques (1 o 2)
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Puñetazo de roca | Rectángulo rojo de 8 × 6 al frente, 1,1 s; levanta los dos brazos | Golpe frontal. Después queda 1,5 s quieto, con el brazo en el suelo: la ventana para pegarle | 22 (nivel 9) | 3 s |
| Temblor | Círculo rojo de radio 10 a su alrededor, 1,4 s; se agacha | Daño en área y empuja hacia afuera | 17 (nivel 9) | 9 s |

## Vida y daño por nivel
Plantilla Resistente ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1. XP: la de un mob común más 50%.

| Nivel | Vida | Daño |
|---|---|---|
| 1 | 400 | 9 |
| 9 | 740 | 17 |
| 10 | 800 | 18 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- Propuesta para la Fase 4: "Piedra rúnica" (material del herrero).

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Despertar | Se sacude al detectar | En juego: `GuardianGrind` |
| Ataque | Puñetazo / Temblor | En juego: reusa `OgreSmash` y `OgreStomp` con otro tono |
| Recibe golpe | | En juego (ImpactStone por `Surface`) |
| Muere | Se desmorona en piedras | En juego: reusa `OgreDeath` más grave |

## Notas de prueba
- Cubre la tarea "Primer mob de piedra que use ImpactStone" de [ESTADO.md](../../ESTADO.md).
- Caja gris (1 dic 2026): el Temblor empuja a 35 studs/s hacia afuera (el cliente aplica un `LinearVelocity` de 0,25 s; con solo la velocidad el personaje casi no se movía).
