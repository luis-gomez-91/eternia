# Mob: Colmillo Gris (élite raro)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Zona o mazmorra:** Bosque Sombrío, Bosque Profundo (su guarida)
**Concepto visual:** [assets/models/mobs/wolf/concept.png](../../../assets/models/mobs/wolf/concept.png) aprobado (2 dic 2026); malla 3D en juego (el Lobo Gris al doble más raíces brillantes en la pata trasera; la melena y el colmillo partido no se ven en la malla) · **Caja gris:** respaldo si falta el modelo

## Idea
El lobo alfa del bosque: un Lobo Gris llevado al extremo. Pide lo que enseñó el Lobo Gris (leer la línea de la embestida y esquivar a tiempo), pero tres veces seguidas y con una manada. Pensado para 1 jugador de nivel 7 que juega bien o 2 o 3 juntos. Derrotarlo una vez es requisito para la mazmorra.

## Aspecto
Lobo enorme (el doble del Lobo Gris), pelaje gris plata con el lomo erizado, una cicatriz clara en el hocico, un colmillo partido y raíces negras enredadas en una pata trasera. Ojos ámbar más brillantes. Pieza distintiva de élite: el colmillo partido y la melena erizada.

## Comportamiento
- **Aparece:** cada 10 min en su guarida (una hondonada con huesos de animales y raíces); aviso en la zona con su aullido.
- **Distancia a la que detecta:** 26 studs.
- **Persigue:** a 17 (algo más rápido que el jugador).
- **Vuelve a su sitio cuando:** se aleja más de 50 studs de la guarida.
- **Con menos de 30% de vida:** salta a la niebla (2 s sin poder ser atacado, se ve su silueta) y vuelve con una embestida triple desde otro lado.

## Ataques (1 o 2)
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Embestida triple | Tres líneas rojas de 5 de ancho que se marcan una tras otra (1,1 s la primera, 0,7 s las otras), con gruñido y sonido de aviso | Corre las 3 líneas seguidas; cada una apunta a donde está el objetivo al empezarla | 26 cada una | 10 s |
| Aullido | Se para y aúlla 1,5 s (sin zona roja) | Llama a 2 Lobos Grises de nivel 6 (no dan XP); a 70% y 40% de vida | — | Por vida |
| Mordida | Rectángulo rojo de 7 × 5 al frente, 0,55 s | Golpe corto entre embestidas | 16 | 2 s |

## Vida y daño por nivel
Plantilla Élite ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 7 | 2.380 | 14 |

## Qué suelta
- 300 XP.
- Primera vez del día: una pieza Rara asegurada (luego, botín de jefe con menos probabilidad).
- "Colmillo de Colmillo Gris" para la misión de historia 4.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Aullido | Al aparecer (en toda la zona) y al llamar a la manada | En juego: `FangHowl` |
| Aviso | Antes de la embestida triple | En juego: reusa `BossWarn` |
| Ataque | Embestida / Mordida | En juego: reusa `WolfCharge` y `WolfBite` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | | En juego: reusa `WolfDeath` más grave |

## Notas de prueba
- Caja gris (1 dic 2026): el aullido de llamada es una fase con `OnEnter` a 70% y 40%; a 30% queda inmune 2 s (`Pause`) y aparece a hasta 22 studs del otro lado de su objetivo (`Relocate`) antes de la embestida triple. Botín: 50% de pieza (60% Rara) y la primera muerte del día de cada jugador una Rara asegurada (`DailyLoot`, perfil `Daily`). Probado en Play: las 3 fases salen a su vida y un Mage de nivel 7 que no esquiva muere con la embestida triple.
