# Mob: Bandido del Desierto (cuerpo a cuerpo)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Oasis de Sal (10–13) y Mar de Dunas (14–16)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
El enemigo común de la zona: como el Goblin Saqueador pero con más vida y un tajo ancho que enseña a esquivar de costado. Va con ballesteros: pelear contra los dos tipos a la vez es la primera lección de la zona.

## Aspecto
- Hombre curtido con turbante y capa rojo oscuro, cimitarra curva y chaleco de cuero con cuchillos. Turbantes de distinto color (azul, rojo, ocre) para no verse todos iguales. Sin heridas. Provisorio: bloques (`Bandit`).

## Comportamiento
- **Patrulla:** camina (6) hasta 10 studs de su sitio; en grupos de 3 o 4 alrededor de una fogata o carpa.
- **Distancia a la que detecta:** 22 studs. Suma a los quietos a menos de 16 studs (`LinkRange`).
- **Persigue:** velocidad 13. Si el objetivo está a menos de 6 studs, ataca.
- **Vuelve a su sitio cuando:** se aleja más de 50 studs o no queda nadie cerca.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Tajo | Rectángulo rojo de 7 de largo y 6 de ancho, 0,9 s; levanta la cimitarra | Daño directo | 24 (nivel 10) | 3 s |
| Lanzar cuchillo | Línea fina roja hasta 14 studs, 0,8 s | Proyectil, solo si el objetivo se aleja a más de 8 studs | 14 (nivel 10) | 7 s |

## Vida y daño por nivel
Plantilla Normal ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 10 | 500 | 12 |
| 13 | 630 | 15 |
| 15 | 734 | 18 |
| 16 | 793 | 19 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- "Odre de agua" para el encargo 2 de las Arenas Rojas.
- El Cabecilla Rashid (historia 2) y el Cabecilla del Tambor (evento) son este mob con nombre, más vida y un ataque más.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `BanditShout` |
| Ataque | Tajo / cuchillo | En juego: tajo `BanditSlash`; el cuchillo arrojado reusa `SpiderSpit` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Grito y silbido | En juego: `BanditDeath` |

## Notas de prueba
- Capa (6 dic 2026): se estiraba al correr porque iba pesada a la piel de la malla. El cuerpo pasó a un rig R15 nuevo (`segment_mesh` en cuerpo, capa y espada; auto setup con la capa y la espada como `Rigid`), con la capa soldada al `UpperTorso` y la espada a la mano derecha: ya no se deforma. Las variantes lo heredan.
- Ficha escrita el 2 dic 2026. Surface `Flesh`. Cabecilla Rashid: 4 veces la vida del Bandido de nivel 15, Latigazo (rectángulo largo de 12 × 3) y silbido que llama a 2 Bandidos cada 25 s; el Cabecilla del Tambor lleva en cambio un tambor (`Aura` de daño para la familia Bandido, como el estandarte goblin).
