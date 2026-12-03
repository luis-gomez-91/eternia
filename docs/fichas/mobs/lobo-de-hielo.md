# Mob: Lobo de Hielo

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Picos Helados](../zonas/picos-helados.md), Campamento Enano
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
El primer mob de la zona: enseña que el frío ralentiza y que la manada no se junta de más.

## Aspecto
- Lobo grande de pelaje blanco azulado, cristales en el lomo y ojos celestes.

## Comportamiento
- **Detecta:** neutral, solo si le pegan.
- **Manada:** los lobos cercanos se suman.
- **Vuelve a su sitio cuando:** se aleja más de 55 studs o no queda nadie cerca.

## Ataques
Tipo, actitud y pasivas: [Bestiario](BESTIARIO.md#picos-helados-niveles-20-a-30-borrador). El daño de la tabla de abajo es el del golpe básico.

| Ataque | Aviso visual | Qué hace | Espera |
|---|---|---|---|
| Mordida que enfría | Sin zona | Ralentiza 10% | 1,5 s |
| Aullido helado | Zona roja alrededor, 1,5 s | Daño y ralentiza 30% | 10 s |

## Vida y daño por nivel
De la [tabla de niveles](../niveles.md#por-nivel); números de partida.

| Nivel | Vida | Golpe básico |
|---|---|---|
| 20 | 1.079 | 20 |
| 21 | 1.165 | 21 |
| 22 | 1.258 | 23 |

## Qué suelta
- Material: Piel de escarcha (principal) y Colmillo (escaso).
- Cuenta para los encargos 1 y 2.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Gruñido | Por generar |
| Ataque | Mordida y aullido | Por generar |
| Muere | Gañido | Por generar |

## Notas de prueba
- Reusa el rig del Lobo Gris.
