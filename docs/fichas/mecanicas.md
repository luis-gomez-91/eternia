# Mecánicas nuevas de las zonas 3 a 5

**Estado:** Borrador (3 dic 2026). Sale de comparar las fichas de las zonas 3 a 5 con lo que ya admite `src/shared/Data/Mobs.luau`. La revisión fue de los datos: antes de programar cada una, confirmar en el código del servidor qué hace de verdad.

## Lo que ya existe y se reusa
| Pieza en el código | Sirve para |
|---|---|
| `Cocoon` (encierra al jugador, con vida) | Bloque de hielo y Prisión de hielo |
| `ShieldOf` / `Absorb` (escudo con aturdimiento) | Escudos de la Reina y del Lich |
| `Channel`, `Healers` e interrupciones | Espejos, acólitos y Fuego Fatuo |
| `Mark` | Marca de luna y Luna roja |
| `Safe` (círculos seguros) | Alud y Nova final |
| `Barrage` con `Linger` y `Data/Hazards` | Suelo helado, charcos, ríos de lava |
| `Summon` | Brotes, servidores, sapos, diablillos |
| `Pull`, `Knockback`, `Slow` | Cadena, pisotones, mordida que enfría |

## Lo que falta, en orden de programación
Primero lo que usan varias zonas. Cada una se hace como dato, sin código propio por jefe.

| # | Mecánica | Qué es | La usan |
|---|---|---|---|
| 1 | Efectos acumulables en el jugador | Un solo sistema con marcas, tope, caída y efecto (ralentizar, daño en el tiempo, menos daño, más daño recibido) | Frío, Veneno, Maldición, Quemadura |
| 2 | Ayudante con cuenta atrás | Si sigue vivo al terminar: estalla, o llega al jefe y lo cura | Brotes, servidores, Llamado, Chispas |
| 3 | Objetos de sala que se usan | Encender, apagar o romper, con efecto en un radio | Braseros, campanas, rocas |
| 4 | Cobertura | Un ataque que solo salva a quien tiene algo entre él y el jefe | Pulso, Aliento de Ignaroth |
| 5 | Al morir | Estallar con aviso, o levantarse una vez | Elemental de Magma, Ahogado |
| 6 | Bloqueo de frente | Reduce el daño según desde dónde le pegan | Capitán Borin |
| 7 | Cambio de tank | Marcas del punto 1 y provocar como respuesta; reglas para jugar solo | Guardián Dracónido, Ignaroth |
| 8 | Fase aérea | El jefe no se puede golpear de cerca y ataca por franjas y marcas | Ignaroth |
| 9 | Evento con objetivo que un jefe ataca | Revisar lo que ya hacen las carretas de la tormenta antes de escribir nada | Forja, pilotes, muralla |

Las mecánicas 1 y 2 conviene tenerlas antes de la caja gris de los Picos Helados y el Pantano; las 4, 7 y 8 solo hacen falta para el Volcán.
