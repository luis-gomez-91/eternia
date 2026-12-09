# Zona: Ciudadela de Eternia (la ciudad central)

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3 · **Niveles:** todos (sin combate)
**Concepto visual:** pendiente · **Caja gris:** hecha (30 nov 2026)

## Idea
La ciudad desde la que sale todo: portales a las zonas, herrero, tienda, maestro de clases y tablón de mazmorras. Es segura (no se pelea) y compacta, para que en 30 segundos se llegue de cualquier lugar a la plaza de portales. Se llega por primera vez en barco al terminar el tutorial, y desde cualquier zona con el botón de volver a la ciudad.

## Ambiente y paleta
- **Ambiente:** ciudadela de piedra blanca sobre un acantilado junto al mar, con torres de techos azules, banderas y fuentes. Se ve grande desde el muelle, pero lo que se recorre es una sola terraza alrededor de la plaza.
- **Colores principales:** blanco y piedra clara, dorado en los adornos, azul en techos y banderas. Cada lugar con NPC lleva el dorado como acento (el color de los puntos de interés de la ciudad).
- **Iluminación y clima:** día soleado fijo (la ciudad no tiene ciclo de noche), poco bloom; gaviotas y brisa.

## Mapa
Una terraza circular de unos 250 studs de ancho (16 studs/s: unos 15 s de punta a punta). El muelle queda al sur, más abajo, con una escalinata hasta la plaza.

```
                 [Portal de los Sellos (50)]
      [Arena (20)]  Plaza de portales  [Salón de la fama]
                   ( 5 portales en círculo )
                     [Tablón de mazmorras (10)]
  [Maestro de clases]                       [Herrero]
  [Vestidor y establo]   Plaza central       [Zona de práctica]
  [Tienda general]      (despejada)          [Tienda de Robux]
                           (fuente)
                          escalinata
                       [Muelle (tutorial)]
```

## Lugares
| Lugar | Qué hay | Desde nivel | En la beta |
|---|---|---|---|
| Muelle | Llega el barco del tutorial; la Capitana Mara espera en el muelle | 1 | Sí |
| Plaza central | Despejada: se aparece en el centro, que cura como una fogata (punto de reaparición de la ciudad); adonde lleva el botón de volver a la ciudad | 1 | Sí |
| Plaza de portales | 5 portales en círculo; cada uno apagado (gris, con el nivel escrito encima) hasta llegar a su nivel: 1, 10, 20, 30, 40. Al encenderse, sonido de portal desbloqueado y aviso | 1 | Sí; los portales 3 a 5 siguen apagados con el cartel "Próximamente" |
| Herrero | Mejorar, transferir mejoras y desmontar (Fase 4) | 1 | Sí, solo desmontar (da oro; los materiales llegan en la Fase 4) |
| Tienda general | Pociones y comida (Fase 4) | 1 | Sí, solo vender lo que sobra de la mochila |
| Maestro de clases | Elegir especialización (nivel 10), reiniciar puntos gratis y ver builds; reemplaza al selector provisorio | 1 | Sí |
| Tablón de mazmorras | Buscador de grupo por rol, normal o difícil | 10 | Sí |
| Zona de práctica | Los muñecos y el medidor de daño que ya existen (`PracticeService`) | 1 | Sí |
| Vestidor y establo | Mi avatar o set (hoy por el atributo `AppearanceSet`), monturas y mascotas (Fase 4) | 1 | Cerrado, de adorno |
| Arena del Estandarte | Colas de PvP (Fase 5) | 20 | Cerrada, de adorno |
| Portal de los Sellos | Sellos de Eternia (Fase 5) | 50 | Cerrado, de adorno |
| Salón de la fama | Rankings (Fase 5) | 1 | Cerrado, de adorno |
| Tienda de Robux | Solo cosméticos (Fase 6) | 1 | Cerrada, de adorno |
| Plaza de eventos | Portales temporales (Fase 6); en el plano, la misma plaza central | Variable | No |

## Reglas
- **Sin combate:** las habilidades y el ataque básico no se usan en la ciudad (se ve un aviso al intentarlo). Las mascotas y bestias del Ranger y del Brujo se guardan al entrar.
- **Volver a la ciudad:** desde cualquier zona, 5 s de canalización que se cortan al recibir daño; se aparece en la plaza central.
- **Mismo servidor:** la ciudad y las zonas comparten servidor (las mazmorras, el PvP y los Sellos van aparte, ver [PLAN.md](../../PLAN.md#reglas-de-los-portales)).
- **Grupo:** si el líder cruza un portal, los demás reciben la opción de seguirlo durante 30 s (si tienen el nivel del portal y no están en combate).

## NPCs
| NPC | Dónde | Función | Ficha |
|---|---|---|---|
| Capitana Mara | Muelle y luego guía por la ciudad | Guía del tutorial: lleva al jugador al herrero, al tablón y al portal del Bosque Sombrío | [capitana-mara.md](../npcs/capitana-mara.md) |
| Herrero Bruno | Herrería, al este | Herrero | [herrero-bruno.md](../npcs/herrero-bruno.md) |
| Tendera Lía | Tienda general, al oeste | Compra y venta | [tendera-lia.md](../npcs/tendera-lia.md) |
| Maestro Oren | Salón de clases, al oeste | Especialización, reiniciar puntos | [maestro-oren.md](../npcs/maestro-oren.md) |
| Vigía Sela | Junto al tablón de mazmorras | Buscador de grupo; explica el modo difícil | [vigia-sela.md](../npcs/vigia-sela.md) |

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo (Roblox):** ciudad de día con gente lejana, gaviotas, agua de la fuente y mar abajo.
- **Detalles propios (ElevenLabs):** zumbido de los portales encendidos, martillo del herrero, campana de la plaza.
- **Música:** tema épico tranquilo (APM Music en la beta; el final con ElevenLabs Music, elegido por Claude).
- **En juego (2 dic 2026):** música y fondo continuo propios de ElevenLabs (`Data/Music`, clave `City`), en lugar de las fuentes de Roblox y APM de arriba. El resto de los detalles, la capa de combate y los temas propios, por generar.
- **Detalles en juego (6 dic 2026, `Details` de `Data/Music`):** zumbido en bucle en cada portal construido (`PortalHum`, 138865554705839, se oye a 35 studs), martillo del herrero cada 3 a 7 s (`SmithHammer`, 70914703594676) y campana de la plaza cada 90 a 160 s (`PlazaBell`, 84380478890297).
- **Barco de Mara (8 dic 2026, clave `Tutorial` de `Data/Music`):** la misma música de la ciudad, que sigue sin volver a empezar al bajar al muelle; de fondo, olas contra el casco (`SeaWaves`, 110703854046473), y de a ratos la madera que cruje cada 8 a 16 s (`ShipCreak`, 139866044335889) y gaviotas lejanas cada 25 a 50 s (`Seagulls`, 88861052537848).

## Notas de prueba
- **Simulador de móvil (3 dic 2026, Galaxy A06):** se aparece despejado en el centro; caminando se baja al muelle y se vuelve a subir, y se llega a los portales, la práctica y los puestos del oeste, rodeando la fuente de la avenida del muelle y el tablón de la avenida de los portales. Falta el celular real y subir desde el agua por las rampas.
- **Reestructura (3 dic 2026):** se aparece en el centro de la plaza, mirando a los portales, y en un radio de 28 studs no hay nada con volumen: la fuente pasó a la avenida del muelle; faroles, bancos y el poste de indicaciones quedan en el borde; la fogata ya no tiene leños y su alcance es el sello dorado del centro. Avenidas empedradas de la plaza a cada barrio, canteros con árboles, mar y acantilado de Terrain y, al norte, un monte con castillo que solo se mira. Del agua se sube por las rampas del muelle. Lugares, portales, muñecos y NPCs no cambiaron de sitio.
- **Caja gris (30 nov 2026):** datos en `World.CityDef` (`src/shared/Data/World.luau`), geometría en `ArenaService` y carteles y portales por jugador en `CityController`. Terraza de 250 studs de ancho con centro en z = 300, baranda y el mar abajo (quien cae vuelve a subir por el muelle); plaza central con fuente y fogata (aparición, reaparición y cura); plaza de portales 75 studs al norte con los 5 portales en arco, de izquierda a derecha por nivel; cada lugar es un disco, un puesto de techo azul y un poste con remate dorado (gris si está cerrado) con su cartel. Los muñecos pasaron del Claro del Molino a la zona de práctica.
- Decidido por Claude: el portal apagado se ve gris con "Se abre en Nv X" (o "Próximamente" si la zona no existe), y encendido en el acento de su zona (morado, rojo, azul hielo, verde y naranja); el aviso de portal encendido va en el aviso de subida de nivel, con el sonido de subir de nivel hasta que exista `PortalUnlock`; los carteles tienen una parte fija en píxeles para leerse en el teléfono y los de los portales se ven hasta 70 studs para no pisarse.
- **Reglas y NPCs (30 nov 2026):** la zona de práctica es un círculo de arena de 22 studs de radio (`World.CityDef.Practice`), el único lugar de la ciudad donde se pelea (`World.CombatAllowed`); fuera de él el ataque básico y las habilidades no salen y aparece "No se puede pelear en la ciudad. Usa la zona de práctica." arriba al centro (como mucho cada 2 s); esquivar sí se puede. El servidor también lo valida y guarda la bestia y los demonios en cuanto el dueño está donde no se pelea (al volver a la ciudad o al salir de la zona de práctica). Los 5 NPCs de la ciudad (y la Molinera Hilda en el Claro) están en `Data/Npcs`: R15 de Roblox con los colores de su ficha, al costado del poste de su lugar (Mara en el muelle), con cartel de nombre, marcador "!"/"?" dorado y ProximityPrompt "Hablar" (E o tocar) que abre el diálogo: saludo según nivel y especialización, temas para preguntar, función (Oren) y "Adiós"; se cierra al alejarse 16 studs o al abrir otro panel.
- Desmontar en el herrero y vender en la tienda funcionan desde la tarea 6 (30 nov 2026), los dos por el mismo precio (`Items.SellValue`). Los diálogos del tutorial de Mara llegaron con el tutorial (tarea 9, 1 dic 2026).
- **Tutorial (1 dic 2026):** el barco de Mara queda anclado al sur del muelle (centro en z = 545, cubierta de 26 × 70 studs a la altura del suelo, proa en punta hacia la ciudad, bordas, mástil con vela); se baja al muelle con una cortina negra y el recorrido marca cada parada con un aro dorado: delante del herrero, delante del tablón de mazmorras y frente al portal del Bosque Sombrío (`Tutorial.Stops` en `Data/Tutorial`).
