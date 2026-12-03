# Mob: Elemental de Magma

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Volcán Infernal](../zonas/volcan-infernal.md), Faldas y Forja
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
Pesado: estalla al morir, así que hay que alejarse.

## Aspecto
- Bloques de roca negra unidos por lava brillante.

## Comportamiento
- **Detecta:** neutral.
- **Vuelve a su sitio cuando:** se aleja más de 55 studs o no queda nadie cerca.

## Ataques
Tipo, actitud y pasivas: [Bestiario](BESTIARIO.md#volcán-infernal-niveles-40-a-50-borrador).

| Ataque | Aviso visual | Qué hace | Espera |
|---|---|---|---|
| Puñetazo de lava | Sin zona | Golpe básico | 3 s |
| Erupción | Zona roja alrededor, 1,8 s | Daño fuerte | 10 s |
| Estallido | Al morir, 2 s de aviso | Explota en 8 studs | Una vez |

## Vida y daño por nivel
De la [tabla de niveles](../niveles.md#por-nivel); números de partida.

| Nivel | Vida | Golpe básico |
|---|---|---|
| 41 | 8.690 | 195 |
| 42 | 9.386 | 212 |
| 43 | 10.136 | 228 |
| 44 | 10.947 | 246 |
| 45 | 11.822 | 266 |

## Qué suelta
- Material: Obsidiana y Núcleo.
- Encargos 2 y 3.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.

| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Roca que cruje | Por generar |
| Ataque | Golpe y erupción | Por generar |
| Muere | Estallido | Por generar |

## Notas de prueba
- Pasiva Estallido: por hacer.
