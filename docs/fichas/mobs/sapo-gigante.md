# Mob: Sapo Gigante

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Pantano Maldito](../zonas/pantano-maldito.md), Aldea Hundida
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
El primer mob de la zona: enseña el veneno, un daño que sigue después del golpe.

## Aspecto
- Sapo del tamaño de un jugador, verde oliva con verrugas ámbar y garganta que se infla.

## Comportamiento
- **Detecta:** neutral, solo si le pegan.
- **Vuelve a su sitio cuando:** se aleja más de 55 studs o no queda nadie cerca.

## Ataques
Tipo, actitud y pasivas: [Bestiario](BESTIARIO.md#pantano-maldito-niveles-30-a-40-borrador).

| Ataque | Aviso visual | Qué hace | Espera |
|---|---|---|---|
| Lengüetazo | Sin zona | Golpe básico y **Veneno** (daño por 6 s) | 1,5 s |
| Salto | Zona roja en el destino, 1,3 s | Daño en el área | 9 s |

## Vida y daño por nivel
De la [tabla de niveles](../niveles.md#por-nivel); números de partida.

| Nivel | Vida | Golpe básico |
|---|---|---|
| 30 | 2.329 | 42 |
| 31 | 2.516 | 45 |
| 32 | 2.717 | 49 |

## Qué suelta
- Material: Piel de pantano y Colmillo.
- Encargos 1 y 2.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.

| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Croar grave | Por generar |
| Ataque | Lengua y salto | Por generar |
| Muere | Croar que se apaga | Por generar |

## Notas de prueba
- Pasiva Veneno: por hacer en el motor.
