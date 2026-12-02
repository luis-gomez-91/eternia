# NPC: Arqueóloga Neith

**Estado:** Aprobada (por Claude, 2 dic 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Ciudad Enterrada, sentada en una columna caída de la avenida, junto a la fogata 3.

## Qué hace
Cuenta historia: explica quién fue el Faraón Ankhamon y por qué lo sellaron (historia 3 y 4) y abre la puerta de la Tumba del Faraón Olvidado.

## Aspecto
- Mujer de unos cuarenta años, piel clara quemada por el sol, pelo corto gris atado con un pañuelo, gafas de polvo en la frente, chaleco de cuero lleno de bolsillos, pincel y libreta en el cinturón. Sin armas visibles; un bastón de campo.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | Cuidado donde pisas: todo esto es una casa, y sus dueños no se fueron. | Watch where you step: all of this is a house, and its owners never left. |
| Historia 3 | Ankhamon quiso vivir para siempre y los suyos lo sellaron. Enciende los obeliscos y la tumba se mostrará. | Ankhamon wanted to live forever and his own people sealed him in. Light the obelisks and the tomb will show itself. |
| Historia 4 | Necesito el aguijón del Escorpión Rey y los sellos de los tres centuriones. Con ellos forjaré la llave. | I need the Scorpion King's stinger and the three centurions' seals. With them I'll forge the key. |
| Al abrir la puerta | La tumba está abierta. Rompe los escudos y corta las curaciones; el sol del faraón no se apaga solo. | The tomb is open. Break the shields and cut the healing; the pharaoh's sun won't go out on its own. |

## Notas
- El cristal turquesa de su colgante se enciende al abrir la puerta (el color de la zona, no el rojo de peligro).
- Caja gris (tarea 14): `ArchaeologistNeith` en `Data/Npcs`, junto a la fogata de la Ciudad Enterrada; recibe la historia 3 y da y recibe la 4. Después de la 4 saluda con la línea de la puerta abierta (condición `QuestDone`); tema "¿Quién fue Ankhamon?".
