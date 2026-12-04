# Mob: Chamán Goblin (sanador)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona o mazmorra:** Bosque Sombrío, Ruinas del Templo Verde (y la [Guarida de Raíz Negra](../mazmorras/guarida-de-raiz-negra.md))
**Concepto visual:** hecho (malla de Meshy, `assets/models/mobs/shaman`) · **Modelo:** con rig R15 del auto setup de Studio (`ServerStorage.MobModels.GoblinShaman`, el bastón en la mano izquierda); camina con las animaciones R15 y ataca con poses de `Data/Poses`. Es el mob de prueba del combate al estilo WoW (2 dic 2026)

## Idea
Se queda atrás y cura a los goblins con un tótem. Enseña a elegir el objetivo: si no se le mata primero (o se rompe el tótem), la pelea se alarga mucho. Siempre va con 2 o 3 Goblins Saqueadores.

## Aspecto
Goblin de la misma familia que el Saqueador (verde oliva, orejas largas, ojos ámbar) pero más flaco y encorvado, con un manto de hojas y raíces negras, máscara de corteza y un bastón con un cristal morado. Cambia la silueta (bastón alto, manto) para leerse de lejos como "el que cura".

## Comportamiento
- **Patrulla:** quieto en el centro de su campamento.
- **Distancia a la que detecta:** 22 studs. Hace pelear a los goblins a menos de 14 studs.
- **Persigue:** no se acerca: se mantiene a 14 studs de su objetivo, detrás de los Saqueadores (`KeepDistance`, como la Araña Escupidora).
- **Vuelve a su sitio cuando:** se aleja más de 45 studs o no queda nadie cerca.

## Ataques
Lanzador hostil del [Bestiario](BESTIARIO.md#bosque-sombrío-niveles-1-a-10). Al estilo WoW ([PLAN.md](../../PLAN.md#reglas-de-dificultad)): los hechizos llevan barra naranja "¡Interrúmpelo!" sobre el chamán y se cortan con la activa que interrumpe de cada clase o congelándolo; cortado, no lanza hechizos durante 4 s.

| Ataque | Aviso | Qué hace | Daño (nivel 8) | Espera |
|---|---|---|---|---|
| Chispa de raíz (golpe básico de lanzador) | Ninguno (gesto de 0,3 s) | Chispa que sigue al objetivo hasta 26 studs | 8 | 3 s |
| Bastonazo | Ninguno (gesto de 0,3 s) | Si el jugador está pegado a él (4 studs), le pega | 6 | 1,8 s |
| Tótem de raíz | Barra de 2 s, levanta los brazos | Pone un tótem (60 de vida en nivel 8, se rompe de 2 o 3 golpes) que cura 4% de la vida máxima por segundo a los goblins dentro de su aro morado de radio 10 durante 8 s | — | 15 s |
| Espina negra | Barra de 1,6 s, estira el brazo | Espina que sigue al objetivo y le pega siempre; lo ralentiza 30% durante 2 s. No sale si al terminar la barra el objetivo se alejó (más de 32 studs) o hay una pared en medio | 16 | 8 s |
| Lluvia de fuego | Barra de 1,5 s, bastón arriba; después 5 círculos rojos de radio 4 durante 1,1 s (uno bajo cada jugador y 4 al azar a 10 studs del objetivo) | Columnas de fuego en cada círculo | 16 | 13 s |

El aro del tótem es morado (color de la zona), no verde menta, para no confundirse con la curación de los jugadores.

## Vida y daño por nivel
Plantilla Débil ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 1 | 120 | 5 |
| 8 | 206 | 8 |
| 10 | 240 | 9 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- "Tótem goblin" para el encargo 10 del Bosque Sombrío.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador (chillido y cascabeles) | En juego: `ShamanCackle` |
| Tótem | Clava el tótem; zumbido grave mientras cura | En juego: reusa `OgreStomp` con otro tono |
| Espina | Lanza la espina | En juego: reusa `SpiderSpit` con otro tono |
| Lluvia de fuego | Cae cada columna | En juego: reusa `FireballExplosion` |
| Bastonazo | Golpe de cerca | En juego: reusa el garrotazo del Saqueador |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | | En juego: reusa `GoblinDeath` |

## Notas de prueba
- Caja gris (1 dic 2026): el tótem se pone entre el chamán y su objetivo, a 6 studs del objetivo (pegado al chamán no alcanzaba a los saqueadores que pelean cuerpo a cuerpo); en nivel 10 tiene 75 de vida. La espina ralentiza 30% durante 2 s (atributos `SlowUntil`/`SlowAmount` del personaje). En el evento, el chamán se queda junto al molino si nadie se le acerca a 22 studs.
- Combate al estilo WoW (2 dic 2026, Play en PC): barra del tótem 2 s → sale; lluvia 1,5 s + 1,1 s de marcas → 16 de daño; espina 1,6 s → sale y sigue hasta pegar 13. El Orbe arcano en medio de la barra del tótem la cortó ("¡Interrumpido!") y el chamán no lanzó hechizos durante 4 s. Junto a 2 Saqueadores y el capataz, un mago de nivel 20 quieto muere en unos 15 s: hay que matar o interrumpir al chamán primero.
