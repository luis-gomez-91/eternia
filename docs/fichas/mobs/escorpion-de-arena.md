# Mob: Escorpión de Arena (cuerpo a cuerpo con veneno)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Oasis de Sal (10–12) y Mar de Dunas (14–16)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
Enseña a no quedarse pegado al enemigo: pica con la cola y ralentiza. Va de a 2 o 3 entre las rocas, y sale de la arena al acercarse.

## Aspecto
- Escorpión rojizo del tamaño de un perro, caparazón ocre con puntas oscuras, tenazas grandes y cola con aguijón brillante. Provisorio: bloques (`Scorpion`).

## Comportamiento
- **Patrulla:** camina (6) hasta 8 studs de su sitio; empieza enterrado (solo se ven las pinzas) hasta que un jugador está a 12 studs.
- **Distancia a la que detecta:** 20 studs. Suma a los de su grupo a menos de 14 studs.
- **Persigue:** velocidad 13. Si está a menos de 5 studs, pica; no retrocede.
- **Vuelve a su sitio cuando:** se aleja más de 50 studs o no queda nadie cerca.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Pinzazo | Rectángulo rojo de 5 de largo y 4 de ancho, 0,8 s | Daño directo | 22 (nivel 10) | 2,5 s |
| Aguijón | Línea roja corta (7 × 2,5), 1,1 s; la cola se levanta | Daño y ralentiza 30% durante 3 s | 28 (nivel 10) | 6 s |

## Vida y daño por nivel
Plantilla Normal ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 10 | 500 | 12 |
| 12 | 583 | 14 |
| 14 | 680 | 16 |
| 16 | 793 | 19 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- "Aguijón de escorpión" para el encargo 5 de las Arenas Rojas.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `ScorpionHiss` |
| Ataque | Pinzazo / aguijón | En juego: pinzazo `ScorpionClaw`; el aguijón reusa `SpiderSpit` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Chillido seco | En juego: `ScorpionDeath` |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Surface `Flesh`. La ralentización usa los mismos atributos que la Espina negra del Chamán (`SlowUntil` y `SlowAmount`).
