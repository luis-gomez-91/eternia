# Mob: Esqueleto Arquero

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Pantano Maldito](../zonas/pantano-maldito.md), Ciénaga; Catedral
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19)

## Idea
Dispara desde los islotes: obliga a moverse entre cobertura.

## Aspecto
- Guardián no muerto envuelto en capa con capucha y máscara lisa de madera, arco largo. **No se ven huesos ni calaveras** (moderación).

## Comportamiento
- **Detecta:** 32 studs, hostil.
- **Vuelve a su sitio cuando:** se aleja más de 55 studs o no queda nadie cerca.

## Ataques
Tipo, actitud y pasivas: [Bestiario](BESTIARIO.md#pantano-maldito-niveles-30-a-40-borrador).

| Ataque | Aviso visual | Qué hace | Espera |
|---|---|---|---|
| Flecha | Proyectil que sigue | Golpe básico | 2,5 s |
| Lluvia de flechas | Zona roja en marcas, 1,6 s | Daño en cada marca | 11 s |

## Vida y daño por nivel
De la [tabla de niveles](../niveles.md#por-nivel); números de partida.

| Nivel | Vida | Golpe básico |
|---|---|---|
| 34 | 3.169 | 95 |
| 35 | 3.423 | 103 |
| 36 | 3.696 | 111 |
| 37 | 3.992 | 120 |

## Qué suelta
- Material: Trapos empapados y Polvo antiguo.
- Encargo 5.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.

| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Crujido de arco | Por generar |
| Ataque | Flecha y lluvia | Por generar |
| Muere | Madera que cae | Por generar |

## Notas de prueba
- El nombre visible puede ser "Arquero Hundido"; Id previsto `SunkenArcher`.
