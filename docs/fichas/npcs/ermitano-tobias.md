# NPC: Ermitaño Tobías

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Ruinas del Templo Verde, sentado al pie de la escalinata, junto a la fogata 3.

## Qué hace
Cuenta historia: explica las raíces negras y al Rey Goblin Krag (historia 3 y 4) y abre la puerta de la Guarida de Raíz Negra.

## Aspecto
- Anciano encorvado de piel verdosa por el musgo, barba larga con hojas enredadas, túnica de corteza, bastón con un cristal morado apagado que se enciende al abrir la puerta.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | Las raíces cantan bajo el templo. Y algo las está alimentando. | The roots sing beneath the temple. And something is feeding them. |
| Historia 3 | El Rey Krag bebe de la raíz madre. Activa los altares y la verás. | King Krag drinks from the mother root. Light the altars and you'll see it. |
| Historia 4 | Tráeme el colmillo del alfa y los tótems de los capataces. Haremos una llave. | Bring me the alpha's fang and the foremen's totems. We'll make a key. |
| Al abrir la puerta | La guarida está abierta. Que la luz te guíe allá abajo. | The den is open. May the light guide you down there. |

## Notas
- El cristal de su bastón usa el morado de la zona, no el rojo de peligro.
- Caja gris (1 dic 2026): `HermitTobias` en `Data/Npcs`, junto a la fogata de las Ruinas; recibe la historia 3 y da y recibe la 4. Después de la 4 saluda con la línea de la puerta abierta (condición `QuestDone`); tema "¿Las raíces negras?".
