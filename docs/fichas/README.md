# Fichas de diseño

Cada pieza del juego (zona, mazmorra, jefe, NPC, mob, sets de apariencia) tiene su ficha antes de construirse. Ver [PLAN.md](../PLAN.md), sección "Cómo se diseña cada cosa".

**Flujo:** ficha → concepto visual → caja gris → prueba → arte final.
Una pieza no entra a construcción sin su ficha aprobada, ni a arte final sin pasar la prueba en caja gris.

## Cómo crear una ficha

1. Copiar la plantilla de [`_plantillas/`](_plantillas/) a la carpeta de su tipo (`zonas/`, `mazmorras/`, `jefes/`, `npcs/`, `mobs/`).
2. Nombre del archivo en minúsculas con guiones: `jefes/ignaroth-el-dragon.md`.
3. Llenarla y cambiar el estado a medida que avanza.

## Estados

`Borrador` → `Aprobada` → `En caja gris` → `Probada` → `Arte final` → `Terminada`

## Fichas

| Ficha | Tipo | Fase | Estado |
|---|---|---|---|
| [Ogro del Claro (jefe de prueba)](jefes/jefe-de-prueba.md) | Jefe | 0 | En caja gris |
| [Goblin Saqueador (cuerpo a cuerpo)](mobs/mob-cuerpo-a-cuerpo.md) | Mob | 0 | En caja gris |
| [Araña Escupidora (a distancia)](mobs/mob-a-distancia.md) | Mob | 0 | En caja gris |
| [Lobo Gris (de carga)](mobs/mob-de-carga.md) | Mob | 0 | En caja gris |
| [Sets de apariencia (catálogo de los 8 sets)](apariencias/sets.md) | Apariencia | 1 y 4 | Aprobada |
| [Ciudadela de Eternia](zonas/ciudadela.md) | Zona (ciudad) | 3 | Borrador |
| [Bosque Sombrío](zonas/bosque-sombrio.md) | Zona | 3 | Borrador |
| [Chamán Goblin (sanador)](mobs/chaman-goblin.md) | Mob | 3 | Borrador |
| [Guardián de Musgo (de piedra)](mobs/guardian-de-musgo.md) | Mob | 3 | Borrador |
| [Colmillo Gris (élite raro)](mobs/colmillo-gris.md) | Mob (élite) | 3 | Borrador |
| [Capitana Mara](npcs/capitana-mara.md) | NPC (Ciudadela, guía del tutorial) | 3 | Borrador |
| [Herrero Bruno](npcs/herrero-bruno.md) | NPC (Ciudadela) | 3 | Borrador |
| [Tendera Lía](npcs/tendera-lia.md) | NPC (Ciudadela) | 3 | Borrador |
| [Maestro Oren](npcs/maestro-oren.md) | NPC (Ciudadela) | 3 | Borrador |
| [Vigía Sela](npcs/vigia-sela.md) | NPC (Ciudadela) | 3 | Borrador |
| [Molinera Hilda](npcs/molinera-hilda.md) | NPC (Bosque Sombrío) | 3 | Borrador |
| [Exploradora Nara](npcs/exploradora-nara.md) | NPC (Bosque Sombrío) | 3 | Borrador |
| [Ermitaño Tobías](npcs/ermitano-tobias.md) | NPC (Bosque Sombrío) | 3 | Borrador |
