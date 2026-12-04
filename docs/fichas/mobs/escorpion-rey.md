# Mob: Escorpión Rey (élite raro)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Mar de Dunas (nido, nivel 16)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
El élite del Mar de Dunas: un escorpión enorme que enseña a esquivar un ataque largo y a no quedarse en las nubes de veneno. Se entierra y sale por otro lado: hay que reubicarse. Es requisito de la historia 4 y de la mazmorra.

## Aspecto
- Escorpión del tamaño de una carreta, caparazón rojo oscuro con vetas doradas, tenazas enormes y una cola larga con aguijón verde ácido brillante. El nido lleva huesos de animales sueltos (nada de calaveras: regla de moderación). Provisorio: bloques (`ScorpionKing`).

## Comportamiento
- **Patrulla:** quieto en su nido; aparece cada 10 min con aviso en la zona.
- **Distancia a la que detecta:** 24 studs.
- **Persigue:** velocidad 14.
- **Vuelve a su sitio cuando:** se aleja más de 70 studs o no queda nadie; recupera la vida.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Tenazas | Cono rojo de 90° y radio 9, 1,2 s | Daño directo | 52 (nivel 16) | 3,5 s |
| Aguijón venenoso | Línea roja de 4 de ancho hasta 20 studs, 1,3 s | Proyectil; deja una nube verde de radio 4 en el punto del impacto que dura 8 s y hace 8 por segundo | 40 (nivel 16) | 7 s |
| Enterrarse | Se hunde 1 s; al 50% y al 25% de vida | Inmune 2 s, reaparece del otro lado de su objetivo y llama 2 Escorpiones de Arena de nivel 16 | — | Dos veces |

## Vida y daño por nivel
Plantilla Élite ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 16 | 4.758 | 63 |

## Qué suelta
- 1.500 XP.
- Primera vez del día: una pieza Rara asegurada; luego, 30% ([botín por mob](BESTIARIO.md#botín), columna Épico).
- "Aguijón del Escorpión Rey" para la historia 4.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `ScorpionHiss` más grave |
| Ataque | Tenazas / aguijón / enterrarse | En juego: reusa `OgreSmash` (tenazas) y `SpiderSpit` (aguijón); enterrarse, por generar |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Chillido y caparazón que se quiebra | En juego: `ScorpionDeath` más grave |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Se arma como Colmillo Gris: `Elite = true`, fases con `Relocate` y `OnEnter`, botín diario (perfil `Daily`); la nube de veneno es una zona en el suelo (`Linger` de tipo `Pool`).
