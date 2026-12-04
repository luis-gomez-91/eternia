# Mob: Momia Vendada (cuerpo a cuerpo lenta)

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3 · **Zona o mazmorra:** [Arenas Rojas](../zonas/arenas-rojas.md), Mar de Dunas (16–17) y Ciudad Enterrada (18–19); [Tumba del Faraón Olvidado](../mazmorras/tumba-del-faraon-olvidado.md)
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 14)

## Idea
El enemigo duro y lento de la zona: mucha vida y un golpe fuerte con aviso largo. Es la que lleva el **Escudo de ankh** de los sacerdotes: el jugador aprende a romper el escudo antes de pegarle de verdad. Sin escudo es fácil de esquivar.

## Aspecto
- Momia alta cubierta de vendas crema sucias, sin rostro visible (máscara de gasa), con detalles dorados en brazos y cinturón y ojos turquesa apagados. Camina arrastrando los pies. Sin heridas ni piel a la vista: solo vendas. Provisorio: bloques (`Mummy`).

## Comportamiento
- **Patrulla:** quieta, de pie o en sarcófagos abiertos; en grupos de 3 con un Sacerdote Vendado.
- **Distancia a la que detecta:** 20 studs. Suma a los quietos a menos de 16 studs.
- **Persigue:** velocidad 10 (más lenta que el jugador).
- **Vuelve a su sitio cuando:** se aleja más de 45 studs o no queda nadie cerca.

## Ataques
| Ataque | Aviso visual | Qué hace | Daño | Espera |
|---|---|---|---|---|
| Puñetazo | Rectángulo rojo de 6 de largo y 5 de ancho, 1,3 s | Daño directo | 45 (nivel 16) | 3,5 s |
| Aplauso de arena | Círculo rojo de radio 5 alrededor, 1,5 s; solo si hay 2 o más jugadores cerca | Daño en área que empuja 8 studs | 30 (nivel 16) | 9 s |

## Vida y daño por nivel
Plantilla Resistente ([niveles](../niveles.md#plantillas-de-mob-nivel-1)), 8% más por nivel. Daño del golpe básico; el de los otros ataques está en el [Bestiario](BESTIARIO.md) o en `Data/Mobs`, en nivel 1.

| Nivel | Vida | Daño |
|---|---|---|
| 16 | 1.269 | 29 |
| 17 | 1.370 | 31 |
| 18 | 1.480 | 33 |
| 19 | 1.598 | 36 |

## Qué suelta
- [Botín por mob](BESTIARIO.md#botín).
- Cuenta para el encargo 9 de las Arenas Rojas; los 3 Centuriones Vendados (encargo 12) son esta momia con nombre, con 3 veces su vida y un Puñetazo más rápido.

## Sonidos
Ver [AUDIO.md](../../AUDIO.md). Fuente: ElevenLabs.
| Sonido | Cuándo | Estado |
|---|---|---|
| Detectar | Ve al jugador | En juego: `MummyGroan` |
| Ataque | Puñetazo / aplauso | En juego: puñetazo `MummyStrike`; el aplauso reusa `OgreStomp` |
| Recibe golpe | | Usa los impactos de la clase que pega |
| Muere | Gemido grave de vendas | En juego: `MummyDeath` |

## Notas de prueba
- Ficha escrita el 2 dic 2026. Necesita del motor el escudo que absorbe (ver [Guardián de Arena](../jefes/guardian-de-arena.md#notas-de-prueba)).
