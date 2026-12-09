# Bestiario: cómo pelea y qué da cada mob

**Estado:** Aprobado (por Claude, 2 dic 2026) · Reglas en [PLAN.md](../../PLAN.md#reglas-de-dificultad) · Datos en `src/shared/Data/Mobs.luau`

Este documento fija **cómo pelea** cada mob de cada zona: su tipo, su actitud, su golpe básico, sus activas y sus pasivas. La ficha de cada mob guarda el resto (aspecto, botín, sonidos, vida por nivel) y toma sus números de ataque de aquí. Las zonas 3 a 5 son un borrador: sus fichas se escriben en la tarea 18 y pueden cambiar nombres, pero no las reglas.

## Reglas

### Actitud (color de la barra de vida)

| Barra | Actitud | Qué hace |
|---|---|---|
| Roja | Hostil | Te ataca si entras en su zona de detección (`AggroRange`) y llama a los de su campamento que estén cerca (`LinkRange`). |
| Amarilla | Neutral | Te ignora hasta que le pegas. Entonces pelea como un hostil y, si tiene la pasiva Manada, se suman los de su especie que estén cerca. Un neutral nunca se suma a la pelea de un hostil, ni al revés. |

En las mazmorras todos son hostiles: la actitud neutral vale solo en el mundo abierto.

El color de la barra dice solo la actitud. El nivel sigue en el color del número y del nombre ([GUIA-VISUAL.md](../../GUIA-VISUAL.md#enemigos)).

Reparto: casi todos los enemigos "de verdad" (goblins, bandidos, momias, enanos, no-muertos, demonios) son hostiles. Animales, bichos y guardianes dormidos son neutrales. Al principio de cada zona hay más neutrales; hacia el fondo, más hostiles.

### Tipos

Cada mob común es de un tipo, que fija su golpe básico. El golpe básico no lleva zona roja: pega si estás a su alcance cuando sale (cuerpo a cuerpo) o si te alcanza el proyectil, que te sigue (a distancia). No se esquiva; se evita alejándose, rompiendo la línea de visión o controlando al mob.

| Tipo | Golpe básico | Cada cuánto | Alcance | Daño por golpe (base) | Se mueve |
|---|---|---|---|---|---|
| Bruto | Golpe de arma | 2 s | 4 studs | 1× | Persigue |
| Rápido | Mordida o zarpazo | 1,5 s | 3,5 studs | 0,75× | Persigue rápido |
| Pesado | Golpe lento y fuerte | 3 s | 5 studs | 1,5× | Persigue despacio |
| Tirador | Disparo (flecha, escupitajo, cuchillo) | 2,5 s | 25 a 35 studs | 1× | Se aleja a 14 studs; de cerca, un golpe flojo |
| Lanzador | Proyectil mágico, sin barra | 3 s | 25 a 30 studs | 1× | Se aleja a 14 studs; de cerca, un golpe flojo |
| Apoyo | Golpe flojo o ninguno | — | — | 0,5× | Cura, escuda o pone tótems y estandartes |
| Objeto | Ninguno | — | — | — | No se mueve (tótem, saco, canope, ankh, tambor) |

"Daño por golpe (base)" es la proporción frente a un Bruto del mismo nivel: así el daño por segundo de todos los tipos que pelean queda parecido y lo que cambia es el ritmo. Los jefes y élites tienen su golpe básico del tipo que les toque, más sus mecánicas.

Los números de daño de las tablas son de **nivel 1** y crecen 8% por nivel. La plantilla del mob los multiplica: Débil ×0,75, Normal y Resistente ×1, Élite ×2 ([plantillas](../niveles.md#plantillas-de-mob-nivel-1)). Los mobs del evento no llevan plantilla (×1).

### Activas

De 0 a 2 por mob común (los jefes, las que pida su ficha). Cada activa es de una de estas clases:

- **Con barra (se interrumpe):** barra naranja sobre el mob con el nombre del hechizo. Se corta con la activa de clase que interrumpe o congelándolo; cortado, no lanza hechizos durante 4 s. Si la barra termina y sigues a su alcance y a la vista, pega aunque te muevas.
- **Con zona roja (se esquiva):** el aviso en el suelo de siempre (embestidas, golpes en área, lluvias en marcas, charcos). Para lo que pega fuerte o deja algo en el suelo.
- **De apoyo:** escudo, curación canalizada (verde, también se interrumpe), invocación o tótem.

Un mob común tiene como mucho una activa con barra: los que lanzan hechizos tienen que destacar para que se sepa a quién atacar primero.

### Pasivas

De 0 a 2 por mob. No se aprietan: cambian cómo pelea.

| Pasiva | Qué hace | Estado |
|---|---|---|
| Manada | (Neutral) Al pegarle a uno, se suman los de su especie que estén a su `LinkRange`. | En juego |
| Huida | Bajo el 20% de vida huye 3 s y avisa a los de su campamento a 25 studs, que se suman a la pelea. Una vez por pelea. | En juego |
| Furia | Bajo el 30% de vida pega 30% más y camina 30% más rápido (brillo rojo y "¡Enfurecido!"). Una vez por pelea. | En juego |
| Piel dura | Recibe 25% menos de daño. | En juego |
| Estallido | Al morir deja un charco de 8 studs que avisa 1,2 s y daña 4 s (elementales, sacos). | En juego (como rasgo de [rango](../../PLAN.md#rangos-de-los-mobs); en mobs propios, zonas 3 a 5) |
| Se levanta | Al morir, una vez, se levanta con 30% de vida a los 3 s si nadie golpea el cuerpo (no-muertos). | Por hacer (zona 4) |
| Veneno | Su golpe básico deja un daño en el tiempo: 15% del golpe por segundo durante 4 s, sin acumularse (sapos, arañas grandes). | En juego (como rasgo de [rango](../../PLAN.md#rangos-de-los-mobs); en mobs propios, zona 4) |

## Bosque Sombrío (niveles 1 a 10)

Lo básico: golpes básicos, un solo lanzador con barras y manadas neutrales para aprender a no juntar de más.

| Mob | Subárea | Tipo | Actitud | Golpe básico | Activas | Pasivas |
|---|---|---|---|---|---|---|
| Goblin de abordaje (tutorial) | Barco | Bruto | Hostil | Garrotazo, 5 cada 3 s | — | — |
| Goblin Saqueador | Claro, Ruinas | Bruto | Hostil | Garrotazo, 6 cada 2 s | — | Huida |
| Araña Escupidora | Claro, Bosque Profundo | Tirador | Hostil | Escupitajo de veneno, 6 cada 2,5 s (30 studs); de cerca mordida 4,5 cada 3 s | — | — |
| Lobo Gris | Claro, Bosque Profundo | Rápido | Neutral | Mordida, 4,5 cada 1,5 s | Embestida (zona roja, 13,5, cada 6 s) | Manada |
| Chamán Goblin | Ruinas | Lanzador | Hostil | Chispa de raíz, 6 cada 3 s (26 studs); de cerca bastonazo 4,5 cada 1,8 s | Espina negra (barra 1,6 s, 12 y ralentiza, cada 8 s) · Tótem de raíz (barra 2 s, cada 15 s) · Lluvia de fuego (barra 1,5 s y zona roja, 12, cada 13 s) | — |
| Guardián de Musgo | Bosque Profundo | Pesado | Neutral | Puñetazo, 9 cada 3 s | Temblor (zona roja, cada 9 s) | Piel dura |
| Capataz Goblin | Ruinas | Pesado | Hostil | Garrote, 9 cada 3 s | — | Furia |
| Portaestandarte (evento) | Molino | Pesado | Hostil | Garrote, 9 cada 3 s | Estandarte de guerra (apoyo, cada 25 s) | — |
| Colmillo Gris (élite) | Bosque Profundo | Rápido | Hostil | Mordida, 4,5 cada 1,5 s | Triple embestida (zona roja) · Aullido (fases) | — |

Guarida de Raíz Negra (mazmorra): Cría de Araña (rápido, revienta), Raíz viva y Saco de huevos (objetos), y los jefes Gruñón, Madre Araña y Krag con sus fichas.

## Arenas Rojas (niveles 10 a 20)

Más tiradores y el primer lanzador que cura: hay que elegir objetivo e interrumpir.

| Mob | Subárea | Tipo | Actitud | Golpe básico | Activas | Pasivas |
|---|---|---|---|---|---|---|
| Escorpión de Arena | Oasis de Sal | Bruto | Neutral | Tenaza, 6 cada 2 s | Aguijón (zona roja, 9,5 y ralentiza, cada 6 s) | — |
| Escarabajo Cavador | Oasis de Sal, Dunas | Rápido | Neutral | Mordida, 4,5 cada 1,5 s | Embestida (zona roja, cada 6 s) | Manada |
| Bandido del Desierto | Dunas | Bruto | Hostil | Tajo, 6 cada 2 s | Cuchillo lanzado (zona roja, cada 7 s) | Huida |
| Ballestero Bandido | Dunas | Tirador | Hostil | Virote, 6 cada 2,5 s (35 studs) | Virote pesado (barra 1,5 s, 11, cada 10 s) | — |
| Momia Vendada | Ciudad Enterrada | Pesado | Hostil | Puñetazo, 9 cada 3 s | Palmada (zona roja, cada 9 s) | — |
| Escorpión Rey (élite) | Oasis de Sal | Pesado | Hostil | Tenazas, 10 cada 3,5 s | Aguijón (zona roja) | — |
| Cabecilla Rashid (guarida de bandidos) | Dunas | Bruto | Hostil | Tajo, 9 cada 3 s | Látigo (zona roja) · Silbato (invoca) | — |
| Tamborilero Bandido (evento) | Dunas | Bruto | Hostil | Tajo, 6 cada 2 s | Tambor de guerra (apoyo) | — |

Tumba del Faraón Olvidado (mazmorra): Sacerdote Vendado (lanzador: rayo 6 cada 3 s, Luz de curación canalizada, escudo a un aliado), Centurión, Guardia de Arena, canopes y ankhs, y los jefes con sus fichas.

## Picos Helados (niveles 20 a 30, borrador)

Escudos y control: enanos que protegen a sus lanzadores, y el frío que ralentiza.

| Mob | Subárea | Tipo | Actitud | Golpe básico | Activas | Pasivas |
|---|---|---|---|---|---|---|
| Lobo de Hielo | Campamento Enano | Rápido | Neutral | Mordida que enfría (ralentiza 10%) | Aullido helado (zona roja alrededor) | Manada |
| Enano Corrupto | Campamento Enano, Paso | Bruto | Hostil | Hachazo | Escudo de piedra (apoyo a sí mismo) | Piel dura |
| Ballestero Enano | Paso del Viento | Tirador | Hostil | Virote | Virote congelante (barra, congela 2 s) | — |
| Yeti Joven | Paso del Viento | Pesado | Neutral | Zarpazo | Bola de nieve (zona roja, empuja) | Furia |
| Chamán de Escarcha | Cumbre Helada | Lanzador | Hostil | Esquirla de hielo | Ventisca (barra y zona roja en marcas) · Escudo de hielo a un aliado | — |
| Yeti Ancestral (élite) | Cumbre Helada | Pesado | Hostil | Zarpazo | Avalancha (zona roja) · Rugido (fases) | Furia |
| Gigante de Escarcha (evento) | Campamento Enano | Pesado | Hostil | Pisotón | Roca de hielo (zona roja en marcas) | Piel dura |

## Pantano Maldito (niveles 30 a 40, borrador)

No-muertos que se levantan, venenos y brujas que hay que interrumpir.

| Mob | Subárea | Tipo | Actitud | Golpe básico | Activas | Pasivas |
|---|---|---|---|---|---|---|
| Sapo Gigante | Aldea Hundida | Rápido | Neutral | Lengüetazo | Salto (zona roja) | Veneno |
| Ahogado | Aldea Hundida, Ciénaga | Pesado | Hostil | Golpe | — | Se levanta |
| Esqueleto Arquero | Ciénaga de los Muertos | Tirador | Hostil | Flecha | Lluvia de flechas (zona roja en marcas) | — |
| Fuego Fatuo | Ciénaga de los Muertos | Apoyo | Hostil | — | Curación canalizada a no-muertos (se interrumpe) | Huida |
| Bruja del Pantano | Cementerio Antiguo | Lanzador | Hostil | Rayo de maldición | Maldición (barra, menos daño por 8 s) · Llamar sapos (invoca) | — |
| Bruja Mor'gana (élite) | Cementerio Antiguo | Lanzador | Hostil | Rayo de maldición | Luna de sangre (barra larga) · Charcos de veneno (zona roja) | — |
| Coloso de Fango (evento) | Aldea Hundida | Pesado | Hostil | Manotazo | Ola de barro (zona roja) | Piel dura |

## Volcán Infernal (niveles 40 a 50, borrador)

Todo junto: grupos rápidos, lanzadores con barras largas y suelo que arde.

| Mob | Subárea | Tipo | Actitud | Golpe básico | Activas | Pasivas |
|---|---|---|---|---|---|---|
| Diablillo | Faldas de Ceniza | Rápido | Hostil | Zarpazo | — | Huida |
| Elemental de Magma | Faldas de Ceniza, Forja | Pesado | Neutral | Puñetazo de lava | Erupción (zona roja alrededor) | Estallido |
| Dracónido Guerrero | Forja Demoníaca | Bruto | Hostil | Espadazo | Aliento de fuego (zona roja en cono) | Furia |
| Brujo Demoníaco | Forja Demoníaca | Apoyo | Hostil | Rayo de sombra | Escudo a un aliado · Llamar diablillos (invoca) | — |
| Dracónido Piromante | Cráter del Dragón | Lanzador | Hostil | Bola de fuego pequeña | Bola de fuego (barra 2 s, fuerte) · Lluvia de fuego (barra y zona roja en marcas) | — |
| Titán de Ceniza (evento) | Faldas de Ceniza | Pesado | Hostil | Pisotón | Roca ardiente (zona roja en marcas) | Piel dura |
| Señor de Lava (élite) | Cráter del Dragón | Pesado | Hostil | Puñetazo de lava | Ríos de lava (zona roja) · Llamar elementales | Piel dura |

## Botín

Manda sobre el botín de las fichas de mobs. Reglas en [PLAN.md](../../PLAN.md#botín-por-mob) y qué es cada objeto en [OBJETOS.md](../objetos/OBJETOS.md). Números de partida, a ajustar probando. Cada línea se sortea por separado. Los objetos de encargo van aparte y solo caen con el encargo. Los mobs no dan objetos únicos: esos son de los jefes de mazmorra.

### Capa común (todos los mobs)

|Objeto|Normal|Raro|Épico|Legendario|
|---|---|---|---|---|
|Oro|60%|100%|100%|100%|
|Equipo Común|6%|25%|0%|0%|
|Equipo Raro|1%|30%|100%|100%|
|Equipo Épico|0%|2%|20%|100%|

Oro de un mob Normal: 0,8 × su nivel (±25%); Raro ×3, Épico ×8 y Legendario ×20, como la XP. El equipo sale más en guantes y botas.

Élites con nombre (Colmillo Gris, Escorpión Rey): la columna Épico, con el Raro seguro solo la primera muerte del día (después, 30%). Mobs de plantilla de élite (Capataz, Centurión, Guardia de Arena, Rashid) y cabecillas de evento (Portaestandarte, Tamborilero): la columna Raro, también en materiales. Jefes: [OBJETOS.md](../objetos/OBJETOS.md#únicos-de-jefes). Invocaciones y objetos (tótems, sacos, crías) y goblins del tutorial: nada.

### Materiales por mob (zonas 1 y 2)

Probabilidad (principal / escaso): mob Normal 35% / 8%; Raro 80% / 30%; Épico y élite con nombre 100% / 70%; Legendario 100% / 100%.

|Mob|Familia|Principal|Escaso|
|---|---|---|---|
|Goblin Saqueador|Goblins y bandidos|Tela basta|Chatarra|
|Araña Escupidora|Bichos|Quitina blanda|Veneno|
|Lobo Gris|Bestias|Piel áspera|Colmillo|
|Chamán Goblin|Goblins y bandidos|Tela basta|Chatarra|
|Guardián de Musgo|Piedra y plantas|Fragmento musgoso|Núcleo|
|Capataz Goblin|Goblins y bandidos|Tela basta|Chatarra|
|Portaestandarte|Goblins y bandidos|Tela basta|Chatarra|
|Colmillo Gris (élite)|Bestias|Piel áspera|Colmillo|
|Escorpión de Arena|Bichos|Quitina dura|Veneno|
|Escarabajo Cavador|Bichos|Quitina dura|Veneno|
|Bandido del Desierto|Goblins y bandidos|Tela fina|Chatarra|
|Ballestero Bandido|Goblins y bandidos|Tela fina|Chatarra|
|Momia Vendada|No muertos|Vendas selladas|Polvo antiguo|
|Escorpión Rey (élite)|Bichos|Quitina dura|Veneno|
|Cabecilla Rashid|Goblins y bandidos|Tela fina|Chatarra|
|Tamborilero Bandido|Goblins y bandidos|Tela fina|Chatarra|
|Centurión (Tumba)|No muertos|Vendas selladas|Polvo antiguo|
|Sacerdote Vendado (Tumba)|No muertos|Vendas selladas|Polvo antiguo|
|Guardia de Arena (Tumba)|No muertos|Vendas selladas|Polvo antiguo|

Las zonas 3 a 5 se completan con sus fichas. En código: `Data/MobLoot`.

### Medido en el juego: oro y materiales por hora (9 dic 2026)

Con el piloto de la vuelta por mob (`tools/travel`, Warrior con el set Común de su nivel, 25 mobs comunes por subárea, sin esquivar ni decidir; caminata, pelea y descanso cuentan, lo trabado no):

|Subárea (nivel)|Segundos por mob|Oro por hora|Materiales por hora (principal + escaso)|Equipo|
|---|---|---|---|---|
|Bosque Profundo (6)|11,1|1.223|117 + 26|7 piezas (3 de los 25 salieron Raros)|
|Mar de Dunas (15)|13,9|2.185|93 + 21|1 pieza|

- Las probabilidades salen como en la tabla: en el Mar de Dunas 9 principales y 2 escasos en 25 mobs (8,75 y 2 esperados).
- El oro crece con el nivel del mob, como su XP. Un jugador de verdad tarda más por mob que el piloto (unos 20 s), así que gana unos dos tercios de esto: unos 70 materiales y entre 800 y 1.500 de oro por hora entre los niveles 6 y 15, sin contar encargos ni mazmorras.
- **Decisión (Claude):** `Data/MobLoot` queda como está. El herrero todavía no tiene precios: estos números son la base para ponerlos, con la regla de [PLAN.md](../../PLAN.md#economía-y-monedas) de que un +10 tome de 6 a 8 horas de juego.
- **Dentro de una mazmorra** (Guarida en normal, solo, nivel 15): los mobs dan su botín de siempre (oro, materiales y equipo en el suelo de la cueva), los jefes su tabla (Gruñón soltó sus Guanteletes del Cazador, la Madre Araña su Escudo, ambos únicos, y Krag una secundaria Rara), los que llaman los jefes no dan nada, el cofre final dio 160 de oro y 10 Insignias, y el cofre de la sala opcional, 30 de oro y una pieza directo a la mochila.

### Medido en el juego: rangos (9 dic 2026)

Con el piloto de rangos (`RankClient` de `tools/travel`: Warrior con el set Común de su nivel, la misma rotación que la vuelta por mob, sin esquivar ni alejarse; cada mob se cambia por uno con [rango](../../PLAN.md#rangos-de-los-mobs) con `MobRank`, rasgos al azar, hasta 3 intentos). La vida perdida suma todo el daño recibido (con lo que se regenera entre golpes puede pasar del 100% sin morir); "mínimo" es lo más bajo que llegó la vida.

|Mob (nivel)|Rango y rasgos|Warrior|Pelea|Vida perdida (mínimo)|Muertes|
|---|---|---|---|---|---|
|Lobo Gris (5)|Normal (con otro de la manada)|6|8 s|14% (91%)|0|
|Lobo Gris (6)|Raro: Pide ayuda|6|21 s|57% (61%)|0|
|Araña (4)|Raro: Piel dura|6|19 s|26% (89%)|0|
|Lobo Gris (5)|Legendario: Pide ayuda, Furia, Escudo|6|3 intentos de unos 43 s|—|3|
|Araña (4)|Legendario: Pide ayuda, Piel dura, Escudo|6|3 intentos de unos 44 s|—|3|
|Escorpión (15)|Normal|15|7 s|10% (92%)|0|
|Escorpión (14)|Raro: Veloz|15|10 s|14% (90%)|0|
|Bandido (14)|Raro: Piel dura, en su campamento|15|21 s|54% (63%)|0|
|Escorpión (14)|Legendario: Pide ayuda, Escudo, Veneno|15|3 intentos de unos 38 s (le dejó el 41%)|—|3|
|Bandido (14)|Legendario: Pide ayuda, Furia, Piel dura, en su campamento|15|3 intentos de unos 20 s (le dejó el 72%)|—|3|

Épico, con vida ×5 (como estaba) y con ×7 (como queda):

|Mob (nivel)|Rasgos|Vida|Pelea|Vida perdida (mínimo)|Muertes|
|---|---|---|---|---|---|
|Lobo Gris (6)|Veneno, Veloz|×5|25 s|62% (57%)|0|
|Araña (5)|Escudo, Veloz|×5|21 s|49% (69%)|0|
|Escorpión (14)|Furia, Veneno|×5|18 s|70% (44%)|0|
|Bandido (15)|Piel dura, Pide ayuda, en su campamento|×5|3 intentos (le dejó el 15%)|—|3|
|Lobo Gris (5)|Veloz, Pide ayuda|×7|39 s|81% (54%)|0|
|Araña (4)|Furia, Estallido|×7|24 s|46% (74%)|0|
|Escorpión (15)|Escudo, Veloz|×7|45 s|114% (24%)|0|

- **Raro:** de 1,4 a 2,6 veces un mob normal y se pierde a lo sumo media vida: un poco más de trabajo por ×3 de XP, como se buscaba. Queda como está.
- **Épico:** con ×5 caía en 18 a 25 s, apenas 3 veces un normal, poco para el mob que sale una vez cada 15 minutos por zona con ×8 de XP. **Decisión (Claude):** vida ×7. Ahora tarda de 24 a 45 s y deja al jugador entre el 24% y el 74%, sin matarlo. En un campamento de bandidos (el grupo entra a la pelea con él) mata a un Warrior solo, igual que antes: ahí conviene sacarlo del campamento o ir con alguien.
- **Legendario:** solo, mata 3 veces de 3 en 20 a 45 s cada vez y lo más que se le sacó fue el 59% de la vida: pide grupo, como dice el plan. Con dos o tres jugadores se llega (al escorpión le sacó el 59% en 38 s solo). Queda como está.
- Lo que no mide: un jugador que esquiva los ataques avisados (`RankQuake`, `RankNova`) o que interrumpe "Pide ayuda" pierde bastante menos; el piloto no hace nada de eso.
