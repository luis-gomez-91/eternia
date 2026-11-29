# Sets de apariencia

**Estado:** Aprobada (concepto 2D, 28 nov 2026) · **Fase:** 1 (concepto 2D) y 4 (vestidor) · **Reglas:** [PLAN.md](../../PLAN.md#apariencias-transmog), [GUIA-VISUAL.md](../../GUIA-VISUAL.md#personajes-jugadores)

Cada set es un cuerpo completo que el jugador elige en el vestidor en vez de "Mi avatar". Existe en **3 tipos de armadura**: placa (Warrior, Paladín), cuero (Ranger) y tela (Mage, Sacerdote, Brujo). No da stats.

## Reglas para todos los sets

- **Una identidad por set:** un motivo de silueta y una paleta que se reconocen en los 3 tipos. Si se tapan los colores, se distingue de qué set es por la forma; si se tapa la forma, por la paleta.
- **Los 3 tipos se distinguen entre sí:** placa es ancha y rígida (placas grandes, casco permitido); cuero es ajustado y por capas (correas, piezas cosidas, capa corta); tela es larga y suelta (túnica hasta los tobillos, mangas anchas).
- **Dejar lugar a la pieza de silueta de la clase**, que va encima ([guía](../../GUIA-VISUAL.md#personajes-jugadores)):
  - **Placa:** hombros planos o chicos, porque las hombreras grandes son del Warrior. El casco está permitido, ya que ni el Warrior ni el Paladín llevan su pieza en la cabeza.
  - **Cuero y tela:** cabeza descubierta, con cara simple y pelo corto o rapado, sin capucha ni sombrero. Encima van la capucha del Ranger, el sombrero del Mage, el aro del Sacerdote y la capucha con cuernos del Brujo.
  - **Todos:** espalda sin capa larga (el carcaj del Ranger va ahí) y manos libres, sin armas ni escudo.
- **Colores reservados fuera de la paleta principal** ([guía](../../GUIA-VISUAL.md#código-de-color-de-combate-reservado)): rojo de peligro, verde menta, azul cielo, dorado crítico `#FFD23C`, naranja de la definitiva `#FF7828` y verde ácido. Cuando un tema los pide (oro del faraón, brasa del dragón, veneno del pantano), se usa una versión más oscura o apagada.
- **Poco detalle:** 1 motivo grande y 1 chico por set. Formas gruesas y pegadas al cuerpo, nada fino que sobresalga (ramas, crestas, cadenas, cristales flotando). Lo chico (bordes, emblemas, runas) va pintado en la textura, no modelado. El set se reconoce por la silueta y la paleta; si al verlo chico y en negro se distingue de los otros, alcanza. Meshy pierde o rompe lo fino, en el celular no se ve y lo que sobresale atraviesa el cuerpo al animar.
- **Estilo:** low-poly estilizado como el Warrior y el Goblin aprobados, con caras planas y bordes biselados, sin grabados finos ni realismo.
- **Variantes** (se ven cuando el set esté en 3D):
  - **Difícil:** la misma malla con otra paleta, retexturada.
  - **Sellos:** la misma malla con brillo de temporada, Neon solo en runas o gemas.

## Catálogo

| Set | De dónde sale | Tema | Motivo de silueta | Paleta |
|---|---|---|---|---|
| Guardián de Raíz Negra | Mazmorra 1: Guarida de Raíz Negra (Bosque Sombrío, 7 a 10) | Cazadores que vencieron a la raíz negra y al Rey Goblin Krag | Placas de corteza y pocas raíces gruesas | Corteza oscura `#3B2A20`, verde musgo `#4E6B3A`, morado apagado `#5A3F6B`, hueso `#D8CDB0` |
| Custodio de Ankhamon | Mazmorra 2: Tumba del Faraón Olvidado (Arenas Rojas, 17 a 20) | Guardia real del Faraón Ankhamon | Cuello ancho en abanico (collar egipcio), faldón en punta | Arena `#C9A46A`, oro viejo `#B08A2E`, turquesa de oasis `#2E9C93`, vendas crema `#E8DCC0` |
| Centinela de Escarcha | Mazmorra 3: Fortaleza de Escarcha (Picos Helados, 27 a 30) | Guardias de la Reina de Escarcha | Pelaje grueso en cuello y botas, cristales de hielo gruesos y pegados | Blanco nieve `#E9EEF2`, azul glaciar `#4A78A8`, gris piedra `#6E7680`, verde aurora apagado `#5FA88A` |
| Penitente de la Catedral | Mazmorra 4: Catedral Hundida (Pantano Maldito, 37 a 40) | Restos del clero que cayó con el Lich | Arcos góticos en hombros y faldón, vitral en el pecho (pintado) | Piedra mojada `#4A5150`, verde pantano apagado `#3E5A43`, granate de luna `#7A2B3A`, plata vieja `#9AA0A6` |
| Escama de Ignaroth | Mazmorra 5: Guarida del Dragón (Volcán Infernal, 47 a 50) | Hechos con escamas del dragón Ignaroth | Escamas grandes superpuestas, cuernos cortos y gruesos hacia atrás | Obsidiana `#1E1A1C`, rojo dragón oscuro `#7A1E1A`, brasa apagada `#C4581E`, ceniza `#8C8580` |
| Abanderado | PvP: Honor (Captura del Estandarte y Arena) | Campeones del Estandarte en la Arena de la Ciudadela | Estandarte de tela al frente (tabardo largo), insignia pintada en el pecho | Hierro negro `#2B2D31`, plata `#B9BEC5`, azul real `#2E4A9E`, blanco de la Ciudadela `#F2EEE4` |
| Heraldo de Eternia | Temporada 1: pase | Guardianes de los Cristales de Eternia que aparecen con la primera temporada | Cristales facetados gruesos pegados a los hombros, runas pintadas | Azul noche `#1F2A44`, plata `#C8CDD4`, cristal turquesa `#3FB8B0` (Neon solo en los cristales) |
| Viajero del Mar | Paquete de bienvenida | El barco del tutorial: el viaje de llegada a la Ciudadela | Ropa de navegante: chaqueta cruzada y fajín anudado | Azul marino `#26385A`, crema de vela `#EDE3CC`, latón `#A8843E`, soga `#9C7A50` |

## Cómo se ve cada set en los 3 tipos

| Set | Placa | Cuero | Tela |
|---|---|---|---|
| Guardián de Raíz Negra | Placas de corteza con 2 o 3 raíces gruesas, casco con 3 ramas cortas y gruesas | Jubón de corteza y cuero con una raíz gruesa cruzando el pecho | Túnica musgo con borde de raíces pintado y cinturón de corteza |
| Custodio de Ankhamon | Coraza de oro viejo con collar en abanico, casco con tocado de faraón | Cuero arena con vendas cruzadas, collar en abanico chico, brazaletes de oro | Túnica de lino crema con faldón en punta, collar en abanico y fajín turquesa |
| Centinela de Escarcha | Placas azul glaciar con bordes de pelaje, casco con cristales de hielo | Cuero blanco forrado de pelaje, cristales chicos en hombros | Túnica larga de lana blanca y azul, cuello de pelaje, cristales colgando del cinturón |
| Penitente de la Catedral | Placas de piedra con arcos góticos y vitral roto en el pecho, casco de capilla | Cuero oscuro con cadenas cortas y placas de piedra en hombros y rodillas | Hábito largo granate y gris con estola, arcos bordados y vitral en el pecho |
| Escama de Ignaroth | Placas de escama de obsidiana, casco con cuernos hacia atrás, aletas en codos | Cuero de dragón con escamas en hombros y antebrazos, cola corta de escamas en la cintura | Túnica negra con escamas rojas en hombros y bajo, bordes de brasa |
| Abanderado | Placas de hierro negro y plata con tabardo-estandarte azul hasta las rodillas, casco con cresta | Cuero negro con tabardo-estandarte corto y hombros de plata | Túnica azul real con estandarte bordado al frente, cuello alto de plata |
| Heraldo de Eternia | Placas plata y azul noche con cristales turquesa en hombros y espalda, casco con visera de cristal | Cuero azul noche con placas de plata y un cristal en cada hombro | Túnica azul noche con runas plateadas pintadas y un cristal pegado en cada hombro |
| Viajero del Mar | Media armadura de latón sobre chaqueta marina, casco abierto de capitán | Chaqueta de cuero cruzada, fajín y botas altas con vuelta | Abrigo largo de navegante, camisa crema y fajín anudado |

## Concepto 2D

- Una sola imagen por set (sin candidatos para elegir) con los 3 tipos, pensada para pasarla a 3D con Meshy: de frente exacto y simétrica, en pose A (brazos y piernas sin tocar el cuerpo), cuerpo entero visible, luz pareja sin sombras pintadas, sin sombra en el suelo, fondo gris liso y proporciones de avatar R15.
- Para Meshy no se usa la lámina: con el set aprobado se genera una imagen de cada figura sola, más grande. Generadas con Gemini o con el generador de imágenes de Meshy (nano-banana-2, 6 créditos), con las instrucciones de `assets/concepts/sets/prompts.json`.
- Los nombres (set, de dónde sale, tipo y clases que lo usan) se ponen después con `assets/concepts/sets/label_sets.py`, no los dibuja la IA; `--sheet` arma la lámina.
- Al final, una lámina con los 8 sets en miniatura para comprobar que la colección es coherente y que ningún set se parece a otro.

## Pendiente

- [x] Concepto 2D de los 8 sets, aprobado por el dueño el 28 nov 2026: imágenes en `assets/concepts/sets/<Id>.png` y la lámina en `assets/concepts/sets/coleccion.png`. Quedan para el 3D: los cristales de la placa del Heraldo (probar que no atraviesen la cabeza) y el azul oscuro que comparten Abanderado, Heraldo y Viajero
- [ ] Para cada set, al pasarlo a 3D: una imagen de cada figura sola para Meshy. Hecha la placa de Raíz Negra (`assets/models/sets/root-guardian-plate/`, en el place como `ClassBodies.RootGuardianPlate`); su cuero y su tela tienen la imagen para Meshy (`root-guardian-leather/` y `root-guardian-cloth/`, desde el recorte de su figura en el concepto), en el place como `ClassBodies.RootGuardianLeather` y `RootGuardianCloth` (aprobados por el dueño el 28 nov 2026); faltan los otros 7 sets
- [x] El Warrior viejo de Meshy (hombreras grandes pegadas) ya no se usa: el Warrior va con "Mi avatar" y el set se elige con `Data/Sets`.
