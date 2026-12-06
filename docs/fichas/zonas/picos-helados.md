# Zona: Picos Helados

**Estado:** Aprobada (por Claude, 3 dic 2026) · **Fase:** 3 · **Niveles:** 20–30
**Concepto visual:** pendiente · **Caja gris:** pendiente (tarea 19 de [ESTADO.md](../../ESTADO.md))

## Idea
La tercera zona: la montaña de los enanos, partida en dos. La Reina de Escarcha despertó en la cima y sus esquirlas de hielo corrompen a quien las toca; los enanos leales resisten en un valle al sur mientras los suyos, con los ojos azules, toman la mina y los pasos. Enseña lo siguiente en orden: elegir objetivo cuando el enemigo **se protege** (enanos con escudo, chamanes que dan escudos), cuidarse del **frío que ralentiza y congela**, y no quedarse quieto. Es la preparación de la mecánica de la Fortaleza.

## Ambiente y paleta
- **Ambiente:** montaña nevada con pinares, un lago congelado, cuevas de hielo azul y la aurora sobre la cumbre. El valle del pueblo es cálido (forja, faroles); cuanto más se sube, más viento y menos color.
- **Colores principales:** blanco y azul hielo en el suelo y la roca; verde de la aurora como color de la zona; naranja de la forja y los faroles en lo enano leal; azul brillante en los ojos y las armas de los corruptos. Sobre nieve los avisos de ataque rojos llevan borde más oscuro ([GUIA-VISUAL.md](../../GUIA-VISUAL.md#enemigos)).
- **Iluminación y clima:** día claro y frío en el valle, ventisca en el Paso del Viento (baja la vista a lo lejos, nunca la de la pelea), cielo oscuro con aurora en la cumbre.

## Mapa
Mapa abierto de unos 950 studs por lado, cerrado por glaciares y paredes de roca y hielo ([PLAN.md](../../PLAN.md#mapas-abiertos)). Coordenadas orientativas, a ajustar en la caja gris: `u` al este y `v` al sur desde el centro; se camina hasta unos 420 studs del centro.

```
                         FORTALEZA DE ESCARCHA, cima (120) (110,-380)
   PASO DEL VIENTO (24–27)          │       CUMBRE HELADA (28–30)
   cuevas de hielo (-340,-250)      │       santuario, fogata 4 (200,-270)
   puestos de ballesteros           │       cascada y cueva del Yeti (340,-210)
   (-200,-180)                      │       mirador de la aurora (330,-330)
   refugio, fogata 2 (-270,-40)     │       camino en espiral, 2 rellanos (40 y 80)
                                    pie de la subida (90,-40)
                     CAMPAMENTO ENANO (20–23)
   lago congelado (-250,180)   PUEBLO, forja, fogata 1 (0,170)   mina, fogata 3 (270,150)
   pinares (-120,300)          puente colgante sobre el barranco (90,170)
                    [glaciares y precipicios alrededor]
```

- **Montaña:** la Cumbre Helada, la más alta del juego (unos 120 studs), con el camino en espiral y rellanos a 40 y 80.
- **Barranco:** separa el pueblo de la mina; es relieve, no la hondonada grande de la zona. Se cruza por el puente colgante o rodeando por el norte, y tiene bajada y salida.
- **Agua:** el lago está congelado (se camina, sin resbalar); un arroyo de deshielo sin helar cruza el valle y se vadea.
- **Hitos que se ven desde el pueblo:** la fortaleza, la aurora y la chimenea de la forja. **Lugar alto:** el mirador.
- **Fogatas (4):** pueblo (llega el portal), refugio del Paso, entrada de la mina y santuario de la Cumbre.

| Subárea | Niveles | Qué hay | Tiempo |
|---|---|---|---|
| Campamento Enano | 20–23 | Pueblo con forja, pinares, lago con lobos, mina tomada. Lugar del evento | 1 h 20 |
| Paso del Viento | 24–27 | Desfiladero con ventisca, puestos de ballesteros, cuevas de hielo azul, refugio | 1 h 45 |
| Cumbre Helada | 28–30 | Subida en espiral, santuario de los chamanes, cueva del Yeti Ancestral, puerta de la Fortaleza | 1 h 25 con la mazmorra |

## Mobs
Cómo pelea cada uno: [Bestiario](../mobs/BESTIARIO.md#picos-helados-niveles-20-a-30-borrador). Vida y daño según la [curva de niveles](../niveles.md).

| Mob | Subárea | Nivel | Ficha |
|---|---|---|---|
| Lobo de Hielo | Campamento Enano | 20–22 | [lobo-de-hielo.md](../mobs/lobo-de-hielo.md) |
| Enano Corrupto | Campamento Enano (mina) | 21–23 | [enano-corrupto.md](../mobs/enano-corrupto.md) |
| Enano Corrupto | Paso del Viento | 24–25 | [enano-corrupto.md](../mobs/enano-corrupto.md) |
| Ballestero Enano | Paso del Viento | 24–27 | [ballestero-enano.md](../mobs/ballestero-enano.md) |
| Yeti Joven | Paso del Viento (cuevas) | 25–27 | [yeti-joven.md](../mobs/yeti-joven.md) |
| Chamán de Escarcha | Cumbre Helada | 28–30 | [chaman-de-escarcha.md](../mobs/chaman-de-escarcha.md) |
| Yeti Joven | Cumbre Helada | 28–29 | [yeti-joven.md](../mobs/yeti-joven.md) |
| Capataz Durgan (historia 2, solo con la misión) | Fondo de la mina | 23 | sin ficha: Enano Corrupto con 4 veces la vida |
| Gigante de Escarcha (evento) | Campamento Enano | el del evento | [gigante-de-escarcha.md](../mobs/gigante-de-escarcha.md) |

## Élite raro
Ficha: [yeti-ancestral.md](../mobs/yeti-ancestral.md).

- **Nombre y punto:** Yeti Ancestral, nivel 27, en su cueva detrás de la cascada congelada; cada 10 minutos.
- **Mecánica:** zarpazos, Avalancha (zona roja), Rugido en las fases y Furia.
- **Loot asegurado:** la primera vez al día, una pieza Rara; siempre, XP y el colmillo helado que pide la historia 4. Derrotarlo una vez abre la mazmorra.

## Evento de zona
- **Qué pasa (cada 30 min, dura 5 min):** **Avalancha y ataque de gigantes.** Aviso 30 s antes. Cada 20 s una franja de nieve (10 studs de ancho) baja hacia el pueblo, con aviso en el suelo. En 3 oleadas llegan Enanos Corruptos y Lobos de Hielo; en la tercera, un Gigante de Escarcha que camina hacia la forja y arroja rocas de hielo a marcas en el suelo. La forja tiene vida: si el gigante la apaga, no hay cofre de oro.
- **Participación:** daño, curación a otros y golpes al gigante, en puntos. Bronce desde 10% del mejor, plata desde 40%, oro desde 70% con la forja en pie. El cofre da XP: bronce 1% de la banda (1.330 XP), plata 2% (2.655 XP) y oro 3% (3.985 XP).

## Encargos (12)
Tablón en las fogatas del pueblo, el refugio y el santuario, 4 por subárea. Recolectar: botín personal, 60% por mob. Oro provisorio hasta la Fase 4.

| # | Tipo | Descripción | Recompensa |
|---|---|---|---|
| 1 | Matar | Aullidos en el lago: 8 Lobos de Hielo | 1,6% de la banda (2.125 XP) |
| 2 | Recolectar | Abrigo para el valle: 6 pieles de Lobo de Hielo | 1,6% de la banda (2.125 XP) |
| 3 | Matar | La mina es nuestra: 10 Enanos Corruptos | 1,6% de la banda (2.125 XP) |
| 4 | Altar | Que no se apague: encender 3 braseros del valle | 1,6% de la banda (2.125 XP) |
| 5 | Matar | Virotes en la ventisca: 10 Ballesteros Enanos | 2,4% de la banda (3.190 XP) |
| 6 | Recolectar | Esquirlas azules: 6 esquirlas de Enanos Corruptos del Paso | 2,4% de la banda (3.190 XP) |
| 7 | Escoltar | El trineo de víveres: del pueblo al refugio, 2 emboscadas | 2,4% de la banda (3.190 XP) |
| 8 | Matar | Huéspedes de las cuevas: 6 Yetis Jóvenes | 2,4% de la banda (3.190 XP) |
| 9 | Altar | Faros del paso: encender 4 faroles en la subida | 2,0% de la banda (2.655 XP) |
| 10 | Matar | Cantos de hielo: 8 Chamanes de Escarcha | 2,0% de la banda (2.655 XP) |
| 11 | Recolectar | Runas robadas: 5 runas de los Chamanes de Escarcha | 2,0% de la banda (2.655 XP) |
| 12 | Altar | Romper el santuario: 4 pilares de hielo (cada uno despierta a un Yeti Joven) | 2,0% de la banda (2.655 XP) |

## Misión de historia (4)
1. **Los ojos azules** (nivel 20, Maestra de forja Dagna): recuperar la entrada de la mina y traer una esquirla de un enano corrupto. 2,5% de la banda (3.320 XP).
2. **El capataz** (nivel 23, Dagna): derrotar al Capataz Durgan en el fondo de la mina; guardaba órdenes del Capitán Borin. Llevarlas al Rastreador Ulf. 3,5% de la banda (4.650 XP).
3. **El capitán que no volvió** (nivel 25, Ulf y la Vidente Eira): seguir las marcas de Borin por el Paso hasta el santuario; Eira cuenta quién es la Reina y cómo corrompió al capitán. 4,5% de la banda (5.975 XP).
4. **El fuego que abre** (nivel 27, Eira): juntar el colmillo del Yeti Ancestral y 3 brasas (en los braseros del santuario) para derretir el sello; escena corta de la Reina en su trono y Borin a su lado. 5,5% de la banda (7.305 XP). Abre la Fortaleza de Escarcha (nivel 27, élite derrotado).

## XP del 20 al 30
Hacen falta 132.829 XP ([tabla de niveles](../niveles.md#por-nivel)).

| Fuente | Parte | XP |
|---|---|---|
| Encargos (12) | 24% | 31.880 |
| Historia (4) | 16% | 21.255 |
| Mazmorra normal (una pasada, con la primera victoria del día) | 14% | 18.595 |
| 2 eventos en plata | 4% | 5.315 |
| Mobs y élite | ~42% | ~55.790 |

Son partes de la banda, así que siguen solas a la tabla de niveles (`XpShare` en `Data/Quests`, `Data/ZoneEvents` y el `Chest` de `Data/Dungeons`). Hay que medir el recorrido y comprobar que dure unas 4,5 horas ([curva de XP](../../PLAN.md#curva-de-xp)).

## Cofres escondidos (10)
3 en el Campamento (bajo el puente, en una isla de pinos del lago, en una galería de la mina), 4 en el Paso (dos en cuevas de hielo, uno tras un muro de hielo que se rompe con el encargo 6, uno en una cornisa) y 3 en la Cumbre (en el mirador, detrás de la cascada, en una cripta que se abre con el encargo 12). 400 a 800 de oro y puntos de colección; los 2 que se abren con encargos dan además un cosmético.

## NPCs
| NPC | Dónde | Función | Ficha |
|---|---|---|---|
| Maestra de forja Dagna | Campamento Enano, junto a la forja | Historia 1 y 2; presenta el evento | [maestra-de-forja-dagna.md](../npcs/maestra-de-forja-dagna.md) |
| Rastreador Ulf | Refugio del Paso | Historia 2 (la recibe) y 3; escolta del trineo | [rastreador-ulf.md](../npcs/rastreador-ulf.md) |
| Vidente Eira | Santuario de la Cumbre | Historia 3 y 4; abre la mazmorra | [vidente-eira.md](../npcs/vidente-eira.md) |

## Música y sonido
Ver [AUDIO.md](../../AUDIO.md).
- **Fondo continuo:** viento suave y forja (valle), ventisca (Paso), viento alto y hielo que cruje (Cumbre).
- **Detalles propios (ElevenLabs):** martillo en la forja, aullido lejano, hielo que se parte, cuerno de aviso de la avalancha, zumbido de la aurora.
- **Música:** coros y campanas; capa de combate y tema del evento.

## Notas de prueba
- Ficha escrita el 3 dic 2026 (tarea 18), sin caja gris.
- Mecánicas nuevas para el motor: franjas de avalancha, forja con vida y un gigante que camina a un objetivo.
