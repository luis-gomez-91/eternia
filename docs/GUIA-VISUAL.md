# Eternia — Guía visual

**Estado:** Aprobada (con los 3 conceptos de prueba en 3D, 28 nov 2026) · **Última actualización:** 28 nov 2026

Reglas de una página para que todo el arte del juego se vea como un solo juego. Ninguna pieza entra a arte final si no la cumple ([PLAN.md](PLAN.md), "Flujo de arte"). Las medidas, presupuestos, fichas de los 3 conceptos y la checklist de aprobación están en el anexo [GUIA-VISUAL-TECNICA.md](GUIA-VISUAL-TECNICA.md).

## Estilo en una frase

**Fantasía estilizada low-poly:** geometría angular y facetada, colores planos y saturados, siluetas que se reconocen en un celular a la distancia del brazo. Debe sentirse un RPG de fantasía con identidad propia, no una colección de assets genéricos de Roblox.

## Pilares

1. **Silueta primero.** Si en negro sólido no se distingue qué es (clase, mob, jefe), el diseño no sirve.
2. **El color es información.** Rojo, verde menta, azul y dorado tienen significado en combate (ver abajo) y no se usan de adorno.
3. **Pocas piezas, grandes.** Formas grandes antes que detalle chico: mejor rendimiento y lectura en móvil.
4. **El suelo se lee siempre.** Nada tapa las zonas de peligro marcadas en el suelo.
5. **Personajes y enemigos destacan** sobre el escenario; los efectos, llamativos pero breves.

## Forma y proporciones

- **Geometría:** caras planas y volúmenes claros; biselado leve solo donde ayuda a leer la forma. Nada demasiado redondeado ni con aspecto de juguete. Sin contorno negro global.
- **Proporciones:** algo exageradas. Armas, hombreras y cabezas de mobs entre 1,2 y 1,4 veces lo real; manos y pies grandes. La misma geometría en personajes, enemigos, armas y escenario.
- **Tamaño según amenaza:** mob normal ≈ 1 jugador; élite ≈ 1,5; jefe intermedio ≈ 2 a 2,5; jefe final ≥ 3 (el Ogro del Claro de la prueba mide ~3).

## Materiales

**SmoothPlastic** para casi todo (personajes, enemigos, piezas estilizadas). **Metal** para armas y armaduras. **Wood**, **Slate** y **Grass** solo en el escenario (estructuras, piedra, terreno). **Neon solo para efectos, ojos y runas** (brillo = algo importante), nunca de decoración. Sin texturas fotográficas: paletas y texturas compartidas ([anexo](GUIA-VISUAL-TECNICA.md#materiales-y-texturas-en-roblox)).

## Valor, saturación y luz

| Capa | Saturación | Brillo | Por qué |
|---|---|---|---|
| Escenario (suelo, paredes, árboles) | Media-baja | Tonos medios | Es el fondo: no compite |
| Personajes y enemigos | Alta | Más claros u oscuros que el fondo | Destacan sobre el fondo |
| Efectos de combate | Máxima (Neon) | Los más brillantes | Se leen por encima de todo |

La luz da volumen sin hundir a los personajes en sombra, con poco bloom y sin luces que oculten el suelo. Los caminos son un poco más claros que el terreno y cada punto de interés (fogata, tablón, portal) lleva el color de acento de la zona. Las paletas por zona están en [PLAN.md](PLAN.md), "Ambiente por zona".

## Código de color de combate (reservado)

Estos colores ya están en el juego (`Data/Feedback`, `EnemyUIController`, `MobFeedbackController`). No se usan para otra cosa.

| Significado | Color | Dónde |
|---|---|---|
| **Peligro enemigo** | Rojo `#FF2D23` | Zonas de aviso en el suelo, brillo del mob al cargar un ataque. Solo enemigos |
| Daño recibido | Rojo claro `#FF463C` | Números sobre el jugador |
| **Curación** | Verde menta `#78FFAA` | Números "+", efectos de curar. Nadie más usa este verde |
| Crítico | Dorado `#FFD23C` | Números con "!" |
| Defensa y esquivar | Azul cielo `#8CD2FF` | "Esquivado", esquivar, escudos (también el contorno del personaje mientras tiene uno y la franja del escudo en su barra de vida) |
| Definitiva | Naranja `#FF7828` | Botón y barra de la R |
| Vida propia | Verde `#3CB45A`; con 30% o menos, rojo claro `#FF463C` y bordes de la pantalla en el mismo rojo | Barra de vida del jugador. Más oscuro que el menta, que sigue siendo solo de curación. El rastro de daño es crema `#FFEBC8` |
| Veneno y magia vil | Verde ácido `#AFFF32` a `#C8F028` | Araña, Brujo. Amarillento a propósito, para no confundirse con la curación |

**Colores de las clases** (efectos, arma provisoria, acento de su UI y fondo o brillo de sus íconos). Cada clase tiene un color principal para que se reconozca de un vistazo, elegido para no confundirse con los colores reservados. En los íconos es una guía, no una regla: manda el color del elemento (el fuego es naranja aunque sea del Mage, la curación es verde menta).

| Clase | Color | Cuidado con |
|---|---|---|
| Warrior | Rojo carmesí oscuro `#A0202E`, con acero | Oscuro y apagado, para no parecer el rojo de peligro `#FF2D23` |
| Paladín | Dorado bronce `#E0A030`, con blanco | Más cálido que el dorado de los críticos `#FFD23C` |
| Ranger | Amarillo mostaza `#D8C83A`, con madera | Más verdoso que el amarillo de la barra de Energía |
| Mage | Azul cobalto `#2F6BFF`, con fuego naranja | Más oscuro y saturado que el azul cielo de defensa `#8CD2FF` |
| Sacerdote | Blanco cálido `#FFF4D6`, con dorado | Las curaciones siguen en verde menta y los escudos en azul cielo. Sombra usa índigo oscuro `#5F3CAA` con un borde de blanco cálido, sin verde vil, para no parecer el Brujo |
| Brujo | Morado `#8A3FD0`, con verde ácido vil | El verde vil sigue siendo amarillento, nunca menta. El enemigo debilitado (Maldición de debilidad) se tiñe del morado del Brujo; Caos usa fuego vil verde ácido con humo morado (impacto `Fel`), distinto del fuego naranja del Mage. Los demonios de Invocación son violetas con cuernos claros y ojos y fuego verde vil (mallas en `assets/models/mobs/imp` y `felguard`) |

Los colores están en `Data/Classes` (campo `Color`) y de ahí los toman los efectos (`Data/Feedback`), el arma provisoria y la interfaz (borde de los botones de habilidad y franja del selector de clase). **En el suelo no va un color de clase rojo:** los anillos y zonas del Warrior usan acero, para que el único rojo en el suelo sea el de peligro.

**Rarezas:** Común gris `#B4B4B4`, Raro azul `#3C8CFF`, Épico morado `#A04BFF`, Legendario naranja `#FF8C1E`. Se ven en bordes, haces de luz del loot y textos.

## Personajes (jugadores)

Personajes R15 compatibles con las animaciones del rig, en dos modos que elige el jugador ([PLAN.md](PLAN.md#apariencias-transmog)): **Mi avatar** (su skin de Roblox) o un **set** de apariencia (cuerpo completo con armadura, en tela, cuero o placa según la clase). Las piezas de equipo dan stats y no cambian el aspecto. En los dos modos, cada clase se reconoce por una pieza grande y su arma, que **se conservan aunque cambie el equipo o el cosmético**:

| Clase | Pieza de silueta | Arma |
|---|---|---|
| Warrior | Hombreras grandes | Espada ancha |
| Paladín | Escudo grande (solo el puesto) | Maza |
| Ranger | Capucha y carcaj | Arco largo |
| Mage | Sombrero puntiagudo | Bastón con orbe |
| Sacerdote | Túnica larga y aro de luz | Libro sagrado |
| Brujo | Capucha con cuernos | Varita y grimorio |

- **Tipo de armadura de los sets:** placa para Warrior y Paladín (acero, placas grandes), cuero para Ranger (marrones, capas ligeras) y tela para Mage, Sacerdote y Brujo (túnicas, telas largas). El color de la clase va en la pieza de silueta y el arma, no en el set, para que un mismo set sirva a todas las clases de su tipo.
- **Tipos de arma** ([PLAN.md](PLAN.md#armas)): cada tipo se reconoce por su silueta (hacha, hoja ancha de un lado; maza, cabeza gruesa; dos manos, claramente más larga que una). Todas llevan el color de su clase. La tabla de arriba es el arma inicial. El escudo del Paladín se ve solo si tiene uno puesto: sin escudo no puede usar Escudo sagrado y la mano izquierda va vacía, para no hacer creer que lo lleva.
- **Sobre el avatar del jugador**, la pieza de silueta tiene que leerse con cualquier cuerpo: de bloques, alto o de la comunidad.

## Enemigos

- Cuatro niveles: **normal** (silueta simple), **élite** (más grande, con una pieza distintiva), **jefe intermedio** (silueta y movimientos propios) y **jefe final** (diseño único, gran presencia, ataques reconocibles).
- Más saturados que el fondo de su zona, con **ojos en Neon** para leer hacia dónde miran (ámbar u otro color de la familia, no el rojo de peligro).
- Nunca usan verde menta ni azul cielo: esos colores son de los jugadores.
- Una familia (por ejemplo, los goblins: verde oliva, orejas largas, cuero) comparte paleta y forma base, pero cada tipo cambia la silueta, no solo el color.
- **Placa de vida** (`EnemyUIController`): barra **roja** `#CD302C` si el mob es hostil y **amarilla** `#E8BA26` si es neutral (solo dice la actitud; el nivel va aparte, en su ficha redonda). Esquinas redondeadas, contorno oscuro (dorado en los élites, rojo mientras está enfurecido), un rastro claro que baja un momento después de cada golpe y, debajo, la barra de hechizo con su nombre: naranja si se interrumpe con una activa, verde si es una curación canalizada. El objetivo fijado muestra nombre, nivel y números; los demás, una barra fina. Si el enemigo arde (quemaduras de Fuego), una brasa redonda amarilla y naranja `#FF7823` late a la derecha de la barra y el modelo se tiñe de ese naranja.
- **Color de dificultad** del nivel (en la ficha redonda a la izquierda de la barra) (`EnemyUIController`, reglas en `Data/Progression.Difficulty`), según el nivel del enemigo menos el del jugador: gris `#B4B4B4` (5 o más por debajo, sin XP), verde `#8CD24B` (3 o 4 por debajo; más amarillento que la vida propia y que el menta), amarillo `#FFDC3C` (hasta 2 de diferencia), naranja `#FF9628` (3 o 4 por encima) y rojo claro `#FF463C` (5 o más por encima).
- **Rango del mob** ([PLAN.md](PLAN.md#rangos-de-los-mobs)): nombre y borde de la placa con los colores de rareza, tamaño ×1,15 (Raro), ×1,25 (Épico) y ×1,4 (Legendario), también en la placa, y aura suave desde Épico (luz y chispas lentas). El nombre va un 30% aclarado, para que el morado se lea; encima, el rango y los rasgos en palabras. Su barra se ve siempre, también fuera de combate. El color de dificultad queda solo en el número de nivel.

## Animación

Aviso de lo que no hace daño: escudo dorado, curación que se puede cortar verde e invocación morada; el rojo queda solo para el peligro. Las animaciones comunican el combate, no solo decoran. Cada ataque tiene **anticipación** (postura de aviso junto con la zona roja), **golpe** claro y **recuperación** (la ventana para pegarle), y es más larga cuanto más fuerte es el ataque. Los enemigos pesados se mueven más lento; los jefes, pesados y deliberados. Las habilidades usan los colores de su clase. Los tiempos están en el [anexo](GUIA-VISUAL-TECNICA.md#animación).

## Efectos visuales

- Cortos: golpes y proyectiles de menos de 0,6 s, y áreas solo mientras hacen daño. Nada permanente que meta ruido.
- **Los efectos aliados que cubren el suelo no pasan del 50% de opacidad** y siempre quedan por debajo del rojo de peligro. Ningún efecto tapa al personaje.
- Partículas y luces con presupuesto y versión reducida para gráficos bajos ([anexo](GUIA-VISUAL-TECNICA.md#presupuestos-orientativos)).

## Interfaz

- Marcos simples de piedra y metal, esquinas redondeadas.
- **Íconos de habilidades:** ilustración pintada que llena todo el cuadrado (opaca, sin transparencia ni marco), con luz dramática: un foco brillante y bordes que caen a oscuro. Un solo motivo grande que se reconozca a 44 px. **Sin texto dibujado dentro** (para traducir). El marco, el redondeo en móvil y el apagado los pone la interfaz. Inspirados en el estilo de los RPG clásicos, nunca copiando íconos de otro juego.
- **HUD con poco texto:** las barras se leen por largo y color, sin números (el número sale al pasar el mouse o con el dedo apretado). Los estados se muestran con forma y brillo: puntos para las cargas (otro color mientras se recuperan), esperas en segundos con un decimal en los últimos 3 s, ícono que se enciende para la definitiva, bordes rojos para la vida baja. Lo bloqueado no se muestra.
- **Marco del objetivo** (`TargetFrameController`): retrato redondo con el borde del color del rango (o de la clase de un aliado), ficha del nivel con el color de dificultad, barra de vida con los colores de la placa (verde en aliados) y efectos como íconos de 22 px de la habilidad que los pone, con borde fino de su color si perjudican y grueso si ayudan.
- Fuente Gotham (Bold y Black). **Mínimo 14 px** de texto en móvil.
- PC y móvil hoy (consola, más adelante). En móvil, botones de 44 px o más en arco alrededor del pulgar derecho; el lado izquierdo queda libre para el joystick. Detalle por plataforma en el [anexo](GUIA-VISUAL-TECNICA.md#interfaz-por-plataforma).

## Lo que no va

Realismo, texturas fotográficas, sangre o gore, contorno negro global, formas de juguete, Neon decorativo, rojo en efectos aliados, verde menta o azul cielo en enemigos, brillos que tapen el suelo, texto dentro de los iconos.

## Para aprobarla

Se aprobó el 28 nov 2026, cuando los 3 conceptos de prueba (Warrior, Goblin Saqueador y rincón del Claro del Molino) pasaron **juntos** la checklist del [anexo](GUIA-VISUAL-TECNICA.md#checklist-de-aprobación); la parte de rendimiento en la tablet queda para cuando se mida en dispositivos.
