# NPC: Capitana Mara

**Estado:** Aprobada (por Claude, 30 nov 2026) · **Fase:** 3
**Concepto visual:** pendiente

## Dónde está
- En su barco durante el tutorial y después en el muelle de la Ciudadela.
- Durante el tutorial camina delante del jugador por la ciudad (herrero, tablón de mazmorras, plaza de portales) y se despide en el portal del Bosque Sombrío.

## Qué hace
Cuenta historia y guía: es la guía del tutorial ([PLAN.md](../../PLAN.md#primera-sesión-tutorial)). Después del tutorial queda en el muelle y repite dónde está cada cosa de la ciudad.

## Aspecto
- Mujer de unos 40 años, piel morena, pelo corto canoso bajo un tricornio azul con borde dorado, abrigo largo azul marino y botas altas. Brújula de bronce colgada del cinto. Colores de la Ciudadela (azul y dorado) para que se lea como alguien de la ciudad.

## Diálogos
Claves en `Eternia.csv` con el prefijo `Npc.<Id>.` al hacer la caja gris.

| Momento | Texto (ES) | Texto (EN) |
|---|---|---|
| Saludo (tutorial, en el barco) | ¡Tierra a la vista! Esa es la Ciudadela de Eternia. Antes de bajar, muéstrame cómo peleas. | Land ho! That's the Citadel of Eternia. Before we dock, show me how you fight. |
| Al elegir clase (le da el arma inicial) | Toma esta arma, la vas a necesitar. Ahora estira las piernas. | Here, take this weapon: you'll need it. Now stretch your legs. |
| Sube el primer goblin | ¡Un goblin subió por la proa! ¿Ves su barra roja? Rojo es hostil: si pisas su círculo rojo, va por ti. ¡Ve a buscarlo! | A goblin climbed aboard at the bow! See its red bar? Red means hostile: step into its red circle and it comes for you. Go get it! |
| Antes de esquivar | ¡Otro, en la otra punta! Cuando ataque, verás rojo en la cubierta: ahí cae el golpe. ¡Esquívalo! | Another one, at the other end! When it swings, red shows on the deck: that's where the blow lands. Dodge out of it! |
| Antes de las habilidades | ¡Dos más por allá! Usa tus habilidades y, con la barra llena, tu definitiva. | Two more over there! Use your skills, and when your bar is full, your ultimate. |
| Tras los 3 mobs del tutorial | Nada mal. Ven, te muestro la ciudad. | Not bad. Come, I'll show you the city. |
| En el herrero | Aquí Bruno arregla y desarma lo que traigas. | Bruno fixes up and breaks down whatever you bring him. |
| En el tablón de mazmorras | Cuando seas más fuerte, aquí se arman los grupos para las mazmorras. | Once you're stronger, this is where groups form for dungeons. |
| En el portal del Bosque | El Bosque Sombrío te espera. Busca a Hilda en el molino. ¡Buen viento! | The Shadowwood awaits. Find Hilda at the mill. Fair winds! |
| Saludo (después) | ¿Perdido? El herrero está al este, la tienda al oeste y los portales al norte. | Lost? The smith is east, the shop is west and the portals are north. |

## Notas
- Desde el 6 dic 2026 da el arma inicial (Común de nivel 1 de la clase elegida) y los goblins esperan en la otra punta del barco: el jugador va a buscarlos con la flecha, y cada hostil lleva su círculo rojo de detección.
- Si el jugador salta el tutorial, aparece directo en la plaza central y Mara queda en el muelle.
- En la caja gris (30 nov 2026): el saludo de después del tutorial y 3 temas (herrero, tablón, Bosque Sombrío) con sus líneas de la tabla.
- Tutorial en caja gris (1 dic 2026, tarea 9): las líneas del barco, las 3 que ayudan a pelear (decididas por Claude) y la de "tras los 3 mobs" en `Eternia.csv`; las del herrero, el tablón y el portal son las mismas de sus temas. Su cuerpo es el del muelle: el cliente de cada jugador en el tutorial lo lleva al barco y lo hace caminar delante por la ciudad (los demás la siguen viendo en el muelle), espera si el jugador se queda atrás y al llegar a cada parada lo mira; al terminar vuelve al muelle.
