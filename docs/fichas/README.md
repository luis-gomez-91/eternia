# Fichas de diseño

Cada pieza del juego (zona, mazmorra, jefe, NPC, mob, sets de apariencia) tiene su ficha antes de construirse. Ver [PLAN.md](../PLAN.md), sección "Cómo se diseña cada cosa".

**Flujo:** ficha → concepto visual → caja gris → prueba → arte final.
Una pieza no entra a construcción sin su ficha aprobada, ni a arte final sin pasar la prueba en caja gris. Las fichas las escribe y las aprueba Claude ([PLAN.md](../PLAN.md#reglas-de-trabajo)).

## Cómo crear una ficha

1. Copiar la plantilla de [`_plantillas/`](_plantillas/) a la carpeta de su tipo (`zonas/`, `mazmorras/`, `jefes/`, `npcs/`, `mobs/`).
2. Nombre del archivo en minúsculas con guiones: `jefes/ignaroth-el-dragon.md`.
3. Llenarla y cambiar el estado a medida que avanza.

Los números de vida y daño de las fichas de jefes son los de su primera versión. En el juego mandan los de `Data/Mobs`, que son de nivel 1 y crecen 8% por nivel ([curva de poder](../PLAN.md#curva-de-poder)).

## Estados

`Borrador` → `Aprobada` → `En caja gris` → `Probada` → `Arte final` → `Terminada`

## Fichas

Aparte de las fichas: [mecánicas nuevas de las zonas 3 a 5](mecanicas.md).

| Ficha | Tipo | Fase | Estado |
|---|---|---|---|
| [Ogro del Claro (jefe de prueba)](jefes/jefe-de-prueba.md) | Jefe | 0 | En caja gris |
| [Goblin Saqueador (cuerpo a cuerpo)](mobs/mob-cuerpo-a-cuerpo.md) | Mob | 0 | En caja gris |
| [Araña Escupidora (a distancia)](mobs/mob-a-distancia.md) | Mob | 0 | En caja gris |
| [Lobo Gris (de carga)](mobs/mob-de-carga.md) | Mob | 0 | En caja gris |
| [Sets de apariencia (catálogo de los 8 sets)](apariencias/sets.md) | Apariencia | 1 y 4 | Aprobada |
| [Ciudadela de Eternia](zonas/ciudadela.md) | Zona (ciudad) | 3 | Aprobada |
| [Bosque Sombrío](zonas/bosque-sombrio.md) | Zona | 3 | Aprobada |
| [Chamán Goblin (sanador)](mobs/chaman-goblin.md) | Mob | 3 | Aprobada |
| [Guardián de Musgo (de piedra)](mobs/guardian-de-musgo.md) | Mob | 3 | Aprobada |
| [Colmillo Gris (élite raro)](mobs/colmillo-gris.md) | Mob (élite) | 3 | Aprobada |
| [Capitana Mara](npcs/capitana-mara.md) | NPC (Ciudadela, guía del tutorial) | 3 | Aprobada |
| [Herrero Bruno](npcs/herrero-bruno.md) | NPC (Ciudadela) | 3 | Aprobada |
| [Tendera Lía](npcs/tendera-lia.md) | NPC (Ciudadela) | 3 | Aprobada |
| [Maestro Oren](npcs/maestro-oren.md) | NPC (Ciudadela) | 3 | Aprobada |
| [Vigía Sela](npcs/vigia-sela.md) | NPC (Ciudadela) | 3 | Aprobada |
| [Molinera Hilda](npcs/molinera-hilda.md) | NPC (Bosque Sombrío) | 3 | Aprobada |
| [Exploradora Nara](npcs/exploradora-nara.md) | NPC (Bosque Sombrío) | 3 | Aprobada |
| [Ermitaño Tobías](npcs/ermitano-tobias.md) | NPC (Bosque Sombrío) | 3 | Aprobada |
| [Guarida de Raíz Negra](mazmorras/guarida-de-raiz-negra.md) | Mazmorra (Bosque Sombrío) | 3 | Aprobada |
| [Gruñón el Cazador](jefes/grunon-el-cazador.md) | Jefe 1 (Guarida de Raíz Negra) | 3 | Aprobada |
| [Madre Araña](jefes/madre-arana.md) | Jefe 2 (Guarida de Raíz Negra) | 3 | Aprobada |
| [Rey Goblin Krag](jefes/rey-goblin-krag.md) | Jefe final (Guarida de Raíz Negra) | 3 | Aprobada |
| [Cría de Araña (add que explota)](mobs/cria-de-arana.md) | Mob (Guarida de Raíz Negra) | 3 | Aprobada |
| [Arenas Rojas](zonas/arenas-rojas.md) | Zona | 3 | Aprobada |
| [Escorpión de Arena (cuerpo a cuerpo con veneno)](mobs/escorpion-de-arena.md) | Mob (Arenas Rojas) | 3 | Aprobada |
| [Bandido del Desierto](mobs/bandido-del-desierto.md) | Mob (Arenas Rojas) | 3 | Aprobada |
| [Ballestero Bandido (a distancia)](mobs/ballestero-bandido.md) | Mob (Arenas Rojas) | 3 | Aprobada |
| [Escarabajo Cavador (de carga)](mobs/escarabajo-cavador.md) | Mob (Arenas Rojas y Tumba) | 3 | Aprobada |
| [Momia Vendada](mobs/momia-vendada.md) | Mob (Arenas Rojas y Tumba) | 3 | Aprobada |
| [Sacerdote Vendado (sanador que protege)](mobs/sacerdote-vendado.md) | Mob (Arenas Rojas y Tumba) | 3 | Aprobada |
| [Guardia de Arena (de piedra)](mobs/guardia-de-arena.md) | Mob (Arenas Rojas y Tumba) | 3 | Aprobada |
| [Escorpión Rey (élite raro)](mobs/escorpion-rey.md) | Mob (élite, Arenas Rojas) | 3 | Aprobada |
| [Mercader Idris](npcs/mercader-idris.md) | NPC (Arenas Rojas) | 3 | Aprobada |
| [Guía Safia](npcs/guia-safia.md) | NPC (Arenas Rojas) | 3 | Aprobada |
| [Arqueóloga Neith](npcs/arqueologa-neith.md) | NPC (Arenas Rojas) | 3 | Aprobada |
| [Tumba del Faraón Olvidado](mazmorras/tumba-del-faraon-olvidado.md) | Mazmorra (Arenas Rojas) | 3 | Aprobada |
| [Guardián de Arena](jefes/guardian-de-arena.md) | Jefe 1 (Tumba del Faraón Olvidado) | 3 | Aprobada |
| [Sacerdotisa Momia](jefes/sacerdotisa-momia.md) | Jefe 2 (Tumba del Faraón Olvidado) | 3 | Aprobada |
| [Faraón Ankhamon](jefes/faraon-ankhamon.md) | Jefe final (Tumba del Faraón Olvidado) | 3 | Aprobada |
| [Picos Helados](zonas/picos-helados.md) | Zona | 3 | Aprobada |
| [Fortaleza de Escarcha](mazmorras/fortaleza-de-escarcha.md) | Mazmorra (Picos Helados) | 3 | Aprobada |
| [Capitán Borin](jefes/capitan-borin.md) | Jefe 1 (Fortaleza de Escarcha) | 3 | Aprobada |
| [Gólem de Hielo](jefes/golem-de-hielo.md) | Jefe 2 (Fortaleza de Escarcha) | 3 | Aprobada |
| [Reina de Escarcha](jefes/reina-de-escarcha.md) | Jefe final (Fortaleza de Escarcha) | 3 | Aprobada |
| [Lobo de Hielo](mobs/lobo-de-hielo.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Enano Corrupto](mobs/enano-corrupto.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Ballestero Enano](mobs/ballestero-enano.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Yeti Joven](mobs/yeti-joven.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Chamán de Escarcha](mobs/chaman-de-escarcha.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Yeti Ancestral](mobs/yeti-ancestral.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Gigante de Escarcha](mobs/gigante-de-escarcha.md) | Mob (Picos Helados) | 3 | Aprobada |
| [Maestra de forja Dagna](npcs/maestra-de-forja-dagna.md) | NPC (Picos Helados) | 3 | Aprobada |
| [Rastreador Ulf](npcs/rastreador-ulf.md) | NPC (Picos Helados) | 3 | Aprobada |
| [Vidente Eira](npcs/vidente-eira.md) | NPC (Picos Helados) | 3 | Aprobada |
| [Pantano Maldito](zonas/pantano-maldito.md) | Zona | 3 | Aprobada |
| [Sapo Gigante](mobs/sapo-gigante.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Ahogado](mobs/ahogado.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Esqueleto Arquero](mobs/esqueleto-arquero.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Fuego Fatuo](mobs/fuego-fatuo.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Bruja del Pantano](mobs/bruja-del-pantano.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Bruja Mor'gana (élite raro)](mobs/bruja-morgana.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Coloso de Fango (evento)](mobs/coloso-de-fango.md) | Mob (Pantano Maldito) | 3 | Aprobada |
| [Barquero Aldo](npcs/barquero-aldo.md) | NPC (Pantano Maldito) | 3 | Aprobada |
| [Herbolaria Mirta](npcs/herbolaria-mirta.md) | NPC (Pantano Maldito) | 3 | Aprobada |
| [Guardián Beno](npcs/guardian-beno.md) | NPC (Pantano Maldito) | 3 | Aprobada |
| [Catedral Hundida](mazmorras/catedral-hundida.md) | Mazmorra (Pantano Maldito) | 3 | Aprobada |
| [Abominación](jefes/abominacion.md) | Jefe 1 (Catedral Hundida) | 3 | Aprobada |
| [Nigromante Vael](jefes/nigromante-vael.md) | Jefe 2 (Catedral Hundida) | 3 | Aprobada |
| [El Lich](jefes/el-lich.md) | Jefe final (Catedral Hundida) | 3 | Aprobada |
| [Volcán Infernal](zonas/volcan-infernal.md) | Zona | 3 | Aprobada |
| [Diablillo](mobs/diablillo.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Elemental de Magma](mobs/elemental-de-magma.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Dracónido Guerrero](mobs/draconido-guerrero.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Brujo Demoníaco](mobs/brujo-demoniaco.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Dracónido Piromante](mobs/draconido-piromante.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Señor de Lava (élite raro)](mobs/senor-de-lava.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Titán de Ceniza (evento)](mobs/roca-ardiente.md) | Mob (Volcán Infernal) | 3 | Aprobada |
| [Comandante Ilse](npcs/comandante-ilse.md) | NPC (Volcán Infernal) | 3 | Aprobada |
| [Forjador Tarek](npcs/forjador-tarek.md) | NPC (Volcán Infernal) | 3 | Aprobada |
| [Sabia Anwen](npcs/sabia-anwen.md) | NPC (Volcán Infernal) | 3 | Aprobada |
| [Guarida del Dragón](mazmorras/guarida-del-dragon.md) | Mazmorra (Volcán Infernal) | 3 | Aprobada |
| [Guardián Dracónido](jefes/guardian-draconido.md) | Jefe 1 (Guarida del Dragón) | 3 | Aprobada |
| [Elemental Primordial](jefes/elemental-primordial.md) | Jefe 2 (Guarida del Dragón) | 3 | Aprobada |
| [Ignaroth, el Dragón](jefes/ignaroth.md) | Jefe final (Guarida del Dragón) | 3 | Aprobada |
