# Objetos

**Estado:** Borrador (3 dic 2026) · Reglas en [PLAN.md](../../PLAN.md#equipo-loot-y-herrero) · Qué da cada mob: [Bestiario](../mobs/BESTIARIO.md#botín) · En código están el equipo normal, los materiales (`Data/MobLoot`) y los 44 únicos (`Data/Uniques`) de las zonas 1 y 2, con los efectos de sus armas; tienen modelo propio sus 16 armas y secundarias (el escudo de la Sacerdotisa lleva una gema con alas en vez del sol de su ícono)

## Quién usa qué

Vale para todas las rarezas.

|Clase|Armadura|Armas y secundaria|
|---|---|---|
|Warrior|Placa|Una mano, dos manos, escudo|
|Paladín|Placa|Una mano, dos manos, escudo|
|Ranger|Cuero|Arco, ballesta|
|Mage|Tela|Bastón, varita, daga, libro, orbe|
|Sacerdote|Tela|Bastón, maza, varita, libro|
|Brujo|Tela|Bastón, daga, varita, libro, orbe|

El amuleto sirve a todas.

## Equipo normal

No se hace a mano: sale de ranura × tipo × rareza × nivel. El nombre es el tipo ("Pechera de cuero", "Mandoble") y el color dice la rareza. Un ícono por tipo, teñido por rareza. Lo dan los mobs, encargos, cofres y mazmorras (Legendario, solo jefes).

## Materiales

El principal cambia de calidad en cada zona; el escaso es el mismo de la familia en todas. Se apilan y no ocupan la mochila. Sirven para el herrero. Cada uno tiene su ícono (PNG de 256 px en `assets/icons/materials/`, instrucciones en su `prompts.json`, fondo del color de su zona o familia; ids en `ItemIcons.Material`).

|Familia|Principal zona 1|Principal zona 2|Principal zona 3|Principal zona 4|Principal zona 5|Escaso|
|---|---|---|---|---|---|---|
|Bestias|Piel áspera|Piel curtida|Piel de escarcha|Piel de pantano|Escama ígnea (diablillos y dracónidos)|Colmillo|
|Bichos|Quitina blanda|Quitina dura|—|—|—|Veneno|
|Goblins y bandidos|Tela basta|Tela fina|Tela gruesa (enanos corruptos)|Tela embrujada (brujas)|Tela infernal (brujos)|Chatarra|
|No muertos|Vendas raídas|Vendas selladas|—|Trapos empapados|—|Polvo antiguo|
|Piedra y plantas|Fragmento musgoso|Fragmento de arenisca|Fragmento de hielo|—|Obsidiana|Núcleo|

## Únicos de jefes

Los únicos objetos con nombre propio. Cada mazmorra tiene 22, repartidos para cubrir todas las clases (7, 7 y 8). Las piezas de un jefe comparten nombre y estilo.

- **Cuándo cae:** cada jugador sortea en cada jefe una pieza de su lista: 35% en normal, 60% en difícil. El 80% de las veces es de su clase; dentro de eso, todas pesan igual. Sale en vez de la pieza normal del jefe, no además. No hay protección contra la mala suerte.
- **Rareza:** normal Raro (10% Épico); difícil Épico (5% Legendario); Sellos, por definir. La pieza es la misma, cambian los números.
- **Insignias:** la Vigía Sela vende la pieza exacta, de la clase del comprador: Rara por 100 o Épica por 200 (10 partidas de normal o de difícil), desde el nivel mínimo de ese modo. Sale con el nivel del jefe, sin pasar el del jugador.
- **Armas de varias clases:** cae en la versión de la clase a la que le toca (la Maza, de Paladín o de Sacerdote).
- **Efecto propio:** solo las armas del jefe final; el efecto se define antes de programarlas.
- **Placa:** su stat principal es Fuerza, o Intelecto si quien la lleva es Paladín Sagrado.
- **Arte:** un ícono por objeto (PNG de 256 px en `assets/icons/items/`, instrucciones en su `prompts.json`; los de un jefe comparten paleta y fondo); modelo 3D propio solo para armas y secundarias, sacado de su ícono y con los mismos colores en todas las rarezas.

### Guarida de Raíz Negra

#### Gruñón el Cazador (7)

|Objeto|Tipo|
|---|---|
|Yelmo del Cazador|Casco, placa|
|Capucha del Cazador|Casco, cuero|
|Sombrero del Cazador|Casco, tela|
|Guanteletes del Cazador|Guantes, placa|
|Guantes del Cazador|Guantes, cuero|
|Mitones del Cazador|Guantes, tela|
|Colgante del Cazador|Amuleto|

#### Madre Araña (7)

|Objeto|Tipo|
|---|---|
|Escarpes de la Madre Araña|Botas, placa|
|Botas de la Madre Araña|Botas, cuero|
|Sandalias de la Madre Araña|Botas, tela|
|Escudo de la Madre Araña|Secundaria, escudo|
|Libro de la Madre Araña|Secundaria, libro|
|Daga de la Madre Araña|Una mano, daga|
|Varita de la Madre Araña|Una mano, varita|

#### Rey Goblin Krag (8)

|Objeto|Tipo|
|---|---|
|Coraza del Rey Goblin|Pechera, placa|
|Jubón del Rey Goblin|Pechera, cuero|
|Túnica del Rey Goblin|Pechera, tela|
|Maza del Rey Goblin|Una mano, maza|
|Mandoble del Rey Goblin|Dos manos, espada|
|Arco del Rey Goblin|Dos manos, arco|
|Bastón del Rey Goblin|Dos manos, bastón|
|Sello del Rey Goblin|Amuleto|

#### Efectos de las armas de Krag

Números de partida. Un efecto por arma; no se acumula consigo mismo y no actúa en el PvP. Solo cuentan los golpes que aciertan, las definitivas no gastan ni dan el descuento del bastón, y cambiar de arma empieza la cuenta de cero.

Al actuar, el ícono del arma aparece a la izquierda de la barra de carga con lo que hizo ("Escudo", "+8% de daño"); solo lo ve quien la lleva. El descuento del bastón de Krag se queda a la vista hasta gastarlo, y las acumulaciones del mandoble del Faraón, mientras duran.

|Arma|Efecto|
|---|---|
|Maza del Rey Goblin|Cada 5.º golpe básico da un escudo del 5% de tu vida por 6 s|
|Mandoble del Rey Goblin|Contra un enemigo por debajo del 30% de vida, +8% de daño|
|Arco del Rey Goblin|Cada 6.º disparo básico enraíza 1 s (a los jefes no)|
|Bastón del Rey Goblin|10% al lanzar una activa: la siguiente cuesta la mitad|

### Tumba del Faraón Olvidado

#### Guardián de Arena (7)

|Objeto|Tipo|
|---|---|
|Yelmo del Guardián de Arena|Casco, placa|
|Capucha del Guardián de Arena|Casco, cuero|
|Sombrero del Guardián de Arena|Casco, tela|
|Guanteletes del Guardián de Arena|Guantes, placa|
|Guantes del Guardián de Arena|Guantes, cuero|
|Mitones del Guardián de Arena|Guantes, tela|
|Colgante del Guardián de Arena|Amuleto|

#### Sacerdotisa Momia (7)

|Objeto|Tipo|
|---|---|
|Escarpes de la Sacerdotisa|Botas, placa|
|Botas de la Sacerdotisa|Botas, cuero|
|Sandalias de la Sacerdotisa|Botas, tela|
|Escudo de la Sacerdotisa|Secundaria, escudo|
|Libro de la Sacerdotisa|Secundaria, libro|
|Daga de la Sacerdotisa|Una mano, daga|
|Varita de la Sacerdotisa|Una mano, varita|

#### Faraón Ankhamon (8)

|Objeto|Tipo|
|---|---|
|Coraza del Faraón|Pechera, placa|
|Jubón del Faraón|Pechera, cuero|
|Túnica del Faraón|Pechera, tela|
|Maza del Faraón|Una mano, maza|
|Mandoble del Faraón|Dos manos, espada|
|Arco del Faraón|Dos manos, arco|
|Bastón del Faraón|Dos manos, bastón|
|Sello del Faraón|Amuleto|

#### Efectos de las armas del Faraón

Con las mismas reglas que las de Krag.

|Arma|Efecto|
|---|---|
|Maza del Faraón|Al curarte o curar con una activa, 10% de que la curación deje un escudo igual a su 20% por 6 s|
|Mandoble del Faraón|Cada activa que golpea suma 2% de daño por 6 s, hasta 3 veces|
|Arco del Faraón|Contra un enemigo con escudo, +20% de daño|
|Bastón del Faraón|Interrumpir un hechizo (también congelando) devuelve 10% del maná|

Los efectos de las armas de las zonas 3 a 5 se definen al programar sus zonas.

### Fortaleza de Escarcha

#### Capitán Borin (7)

|Objeto|Tipo|
|---|---|
|Yelmo del Capitán Borin|Casco, placa|
|Capucha del Capitán Borin|Casco, cuero|
|Sombrero del Capitán Borin|Casco, tela|
|Guanteletes del Capitán Borin|Guantes, placa|
|Guantes del Capitán Borin|Guantes, cuero|
|Mitones del Capitán Borin|Guantes, tela|
|Colgante del Capitán Borin|Amuleto|

#### Gólem de Hielo (7)

|Objeto|Tipo|
|---|---|
|Escarpes del Gólem de Hielo|Botas, placa|
|Botas del Gólem de Hielo|Botas, cuero|
|Sandalias del Gólem de Hielo|Botas, tela|
|Escudo del Gólem de Hielo|Secundaria, escudo|
|Libro del Gólem de Hielo|Secundaria, libro|
|Daga del Gólem de Hielo|Una mano, daga|
|Varita del Gólem de Hielo|Una mano, varita|

#### Reina de Escarcha (8)

|Objeto|Tipo|
|---|---|
|Coraza de la Reina de Escarcha|Pechera, placa|
|Jubón de la Reina de Escarcha|Pechera, cuero|
|Túnica de la Reina de Escarcha|Pechera, tela|
|Maza de la Reina de Escarcha|Una mano, maza|
|Mandoble de la Reina de Escarcha|Dos manos, espada|
|Arco de la Reina de Escarcha|Dos manos, arco|
|Bastón de la Reina de Escarcha|Dos manos, bastón|
|Sello de la Reina de Escarcha|Amuleto|

### Catedral Hundida

#### Abominación (7)

|Objeto|Tipo|
|---|---|
|Yelmo de la Abominación|Casco, placa|
|Capucha de la Abominación|Casco, cuero|
|Sombrero de la Abominación|Casco, tela|
|Guanteletes de la Abominación|Guantes, placa|
|Guantes de la Abominación|Guantes, cuero|
|Mitones de la Abominación|Guantes, tela|
|Colgante de la Abominación|Amuleto|

#### Nigromante Vael (7)

|Objeto|Tipo|
|---|---|
|Escarpes de Vael|Botas, placa|
|Botas de Vael|Botas, cuero|
|Sandalias de Vael|Botas, tela|
|Escudo de Vael|Secundaria, escudo|
|Libro de Vael|Secundaria, libro|
|Daga de Vael|Una mano, daga|
|Varita de Vael|Una mano, varita|

#### El Lich (8)

|Objeto|Tipo|
|---|---|
|Coraza del Lich|Pechera, placa|
|Jubón del Lich|Pechera, cuero|
|Túnica del Lich|Pechera, tela|
|Maza del Lich|Una mano, maza|
|Mandoble del Lich|Dos manos, espada|
|Arco del Lich|Dos manos, arco|
|Bastón del Lich|Dos manos, bastón|
|Sello del Lich|Amuleto|

### Guarida del Dragón

#### Guardián Dracónido (7)

|Objeto|Tipo|
|---|---|
|Yelmo del Guardián Dracónido|Casco, placa|
|Capucha del Guardián Dracónido|Casco, cuero|
|Sombrero del Guardián Dracónido|Casco, tela|
|Guanteletes del Guardián Dracónido|Guantes, placa|
|Guantes del Guardián Dracónido|Guantes, cuero|
|Mitones del Guardián Dracónido|Guantes, tela|
|Colgante del Guardián Dracónido|Amuleto|

#### Elemental Primordial (7)

|Objeto|Tipo|
|---|---|
|Escarpes Primordiales|Botas, placa|
|Botas Primordiales|Botas, cuero|
|Sandalias Primordiales|Botas, tela|
|Escudo Primordial|Secundaria, escudo|
|Libro Primordial|Secundaria, libro|
|Daga Primordial|Una mano, daga|
|Varita Primordial|Una mano, varita|

#### Ignaroth, el Dragón (8)

|Objeto|Tipo|
|---|---|
|Coraza de Ignaroth|Pechera, placa|
|Jubón de Ignaroth|Pechera, cuero|
|Túnica de Ignaroth|Pechera, tela|
|Maza de Ignaroth|Una mano, maza|
|Mandoble de Ignaroth|Dos manos, espada|
|Arco de Ignaroth|Dos manos, arco|
|Bastón de Ignaroth|Dos manos, bastón|
|Sello de Ignaroth|Amuleto|


## Monturas

No son equipo: no dan stats y todas corren igual. Cuáles hay, quién las da y con qué probabilidad está en [PLAN.md](../../PLAN.md#monturas).
