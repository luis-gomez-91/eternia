# NPC: Tendera Lía

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Tienda general al oeste de la plaza central, tras un mostrador con frascos y cestas.

## Qué hace
Vende y compra: pociones, comida y materiales básicos (Fase 4). En la beta solo compra lo que sobra de la mochila.

## Aspecto
- Mujer joven y menuda, pelo castaño en dos trenzas, pañuelo amarillo, delantal verde con bolsillos llenos de frascos. Habla rápido y sonríe mucho.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | ¡Bienvenido! Compro de todo, sobre todo lo que no usas. | Welcome! I buy everything, especially what you're not using. |
| Al vender | ¡Trato hecho! | Deal! |
| Al cerrar | ¡Vuelve pronto! | Come back soon! |

## Notas
- En la Fase 4 suma la venta de pociones y comida.
- En la caja gris (30 nov 2026): saludo, botón "Vender" (tarea 6) con la lista de la mochila y su precio (`Items.SellValue`), "¡Trato hecho!" al vender, "¡Tu mochila está vacía! Vuelve con algo para vender." sin nada, y "¡Vuelve pronto!" al despedirse.
