# NPC: Maestro Oren

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- Salón de clases al oeste de la plaza central: una sala abierta con 6 estandartes, uno por clase, con su color.

## Qué hace
Mejora y enseña: elegir especialización en el nivel 10, reiniciar puntos gratis (fuera de combate) y ver las builds de cada rama. Reemplaza al selector de clase provisorio.

## Aspecto
- Anciano alto y delgado, barba blanca larga, túnica gris con 6 franjas de los colores de las clases en la estola, bastón de madera clara. Tranquilo y pausado.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo | Toda fuerza empieza por elegir un camino. | All strength begins with choosing a path. |
| Nivel 10 sin especialización | Ya estás listo. Elige tu especialización: podrás cambiarla aquí cuando quieras. | You're ready. Choose your specialization: you can change it here whenever you like. |
| Al reiniciar puntos | Tus puntos vuelven a ti. Úsalos mejor esta vez. | Your points return to you. Spend them wisely this time. |
| Antes del nivel 10 | Vuelve cuando llegues al nivel 10. | Return when you reach level 10. |

## Notas
- Cambiar de especialización y reiniciar puntos ya existen (`SpecService`). En la caja gris (30 nov 2026) su diálogo muestra un botón por especialización de la clase (la actual en dorado; usa el remoto `SelectSpec`, que el servidor valida) y otro, "Habilidades", que abre esa pantalla; desde el nivel 10. Marcador "!" sobre su cabeza en el nivel 10 sin especialización. Decidido por Claude: elegir la rama desde el diálogo en vez de solo abrir la pantalla, porque la pantalla de habilidades no elige rama.
