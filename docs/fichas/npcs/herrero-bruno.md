# NPC: Herrero Bruno

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Herrería al este de la plaza central, junto al yunque y la fragua.

## Qué hace
Mejora equipo: mejorar, transferir mejoras y desmontar (Fase 4). En la beta solo desmonta piezas a cambio de oro.

## Aspecto
- Hombre corpulento y calvo con barba trenzada pelirroja, delantal de cuero, brazos con hollín y un martillo grande. La fragua da luz naranja a su rincón.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | ¿Algo que forjar? Si no te sirve, lo desarmo y te pago bien. | Something to forge? If you don't need it, I'll break it down and pay you fair. |
| Al desmontar | Buen metal. Toma tu oro. | Good metal. Here's your gold. |
| Sin nada que desmontar | Vuelve cuando la mochila pese. | Come back when your pack is heavy. |

## Notas
- Las opciones de mejorar y transferir aparecen bloqueadas hasta la Fase 4 (no se muestran, como pide la guía visual: lo bloqueado no se muestra).
- En la caja gris (30 nov 2026): saludo y botón "Desmontar" (tarea 6), con la lista de la mochila y lo que paga cada ítem (`Items.SellValue`: nivel × 2, 6, 15 o 40 según la rareza, lo mismo que paga la tienda). Los materiales del desmontaje llegan con la Fase 4.
