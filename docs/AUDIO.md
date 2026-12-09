# Eternia — Catálogo de audio

Todos los sonidos del juego, con su fuente y cómo se hicieron. Las reglas y qué fuente usa cada categoría están en [PLAN.md](PLAN.md), sección "Audio".

**Fuentes:** `ElevenLabs` (generado) · `Roblox` (Creator Store, solo catálogos con licencia: ProSoundEffects, APM Music) · `Provisorio` (de prueba, se cambia antes de publicar)

**Estados:** `Por generar` → `Generado` → `Subido` → `En juego`

## Guía de estilo para ElevenLabs

Todo texto parte de esta base para que el juego suene coherente:

- **Idioma del texto:** inglés (ElevenLabs lo entiende mejor).
- **Estilo:** fantasía estilizada de acción, como un juego de rol para jóvenes: claro y con fuerza, nunca gore ni realista crudo.
- **Mezcla:** seco y cercano, sin reverberación larga, sin música de fondo, sin voces salvo que se pidan.
- **Duración:** la justa. Golpes y habilidades de 0,3 a 1,5 s; momentos clave hasta 3 s; detalles de ambiente hasta 8 s.
- **Variantes:** se generan 3 por sonido y se elige la mejor midiendo inicio, subida, duración útil y si se concentra en un solo golpe. Se descarta antes cualquier variante con pico bajo −6 dB (a veces sale casi en silencio). La elección la hace Claude y el sonido se sube y conecta sin pedir aprobación.
- **Mínimo de ElevenLabs:** 0,5 s por sonido.
- **Voces:** solo gritos, esfuerzos y quejidos sin palabras.

Texto base que se antepone: `Stylized fantasy action game sound effect, punchy and clean, dry close mic, no music, no voice.`

## Cómo agregar un sonido

1. Agregar la fila en la sección que corresponde, con estado `Por generar`.
2. Generar con el texto base más la descripción; guardar el texto final en la fila.
3. Recortar el silencio y normalizar a −1 dB de pico; guardar en `assets/audio/<grupo>/<Sonido>.mp3` (la variante y el texto quedan en `assets/audio/generated.json`). Subir por tanda con Open Cloud.
4. Poner el ID en la fila y en los datos del juego (`Data/Feedback` para combate).

## Clases

### Warrior

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| WarriorCombo1 | Golpe 1 del combo (tajo); con mandoble, más grave, y con dos armas, más agudo | ElevenLabs | A quick one-handed sword slash cutting through the air, sharp light metallic whoosh. | 111424923198216 | En juego |
| WarriorCombo2 | Golpe 2 del combo (revés); con mandoble, más grave, y con dos armas, más agudo | ElevenLabs | A fast backhand sword swing, airy whoosh with a slightly lower tone and a faint blade ring. | 124397046727052 | En juego |
| WarriorCombo3 | Golpe 3 del combo (de arriba abajo); con mandoble, más grave, y con dos armas, más agudo | ElevenLabs | A heavy two-handed overhead sword swing, deep powerful whoosh ending in a strong ground-slam thud. | 103438577618554 | En juego |
| Cleave | Tajo (giro amplio) | ElevenLabs | A wide sweeping 180-degree heavy sword cleave, deep forceful whoosh with a fiery crackling edge. | 105049720867727 | En juego |
| BattleShout | Grito de batalla | ElevenLabs | A fierce male warrior battle cry, short wordless roar, no words, with a deep resonant war horn swell underneath. | 104391889530290 | En juego |
| Charge | Embestida | ElevenLabs | A warrior charging forward at high speed, heavy armored rush with a strong building wind whoosh. | 77904768404795 | En juego |
| WhirlwindSpin | Torbellino (un giro por cada uno de sus 4 golpes) | ElevenLabs | A warrior spinning in place with a heavy sword, four fast consecutive circular blade whooshes in a rapid rhythm, building wind vortex, ending in a sharp final swish. | 120803005244332 | En juego |
| WarriorHurt | Recibe un golpe (quejido) | ElevenLabs | A short sharp wordless grunt of pain from a tough armored fighter, gender-neutral voice, with a light metal armor clank. | 86648236834071 | En juego |
| WarriorDeath | Muere | ElevenLabs | An armored warrior falling defeated: a short wordless strained groan, gender-neutral voice, then heavy plate armor collapsing onto the ground with a metallic clatter. Not gory. | 127984600629630 | En juego |
| MortalStrike | Golpe mortal | ElevenLabs | A crushing two-handed greatsword blow, deep heavy whoosh ending in a brutal armor-cracking impact. | 83774268946428 | En juego |
| Execute | Ejecutar | ElevenLabs | A final executioner's sword strike, a short rising whoosh and a heavy decisive chop with a ringing blade. | 78753207418692 | En juego |
| Avatar | Avatar de guerra | ElevenLabs | A warrior growing into a giant war avatar, a deep wordless roar over a rumbling swell of power and metal straining. | 75645943107976 | En juego |
| Bloodthirst | Sed de sangre | ElevenLabs | A fast vicious dual-blade slash, sharp double whoosh with a wet visceral swipe, not gory. | 140730546254491 | En juego |
| Recklessness | Furia ciega | ElevenLabs | A short frenzied wordless battle scream, gender-neutral voice, with a crackling burst of rage energy. | 119533192356723 | En juego |
| HeroicLeap | Salto heroico al caer | ElevenLabs | An armored warrior landing from a huge leap, heavy ground slam with a stone-cracking boom and dust burst. | 128021586002071 | En juego |
| Massacre | Masacre | ElevenLabs | An unstoppable berserker frenzy starting, a savage wordless roar over a fast rising drumbeat and blade whooshes. | 132182017800299 | En juego |
| ShieldSlam | Golpe de escudo | ElevenLabs | A heavy metal shield bashed into an enemy, a loud deep clang with a solid thud. | 73774953673261 | En juego |
| Taunt | Provocar | ElevenLabs | A short defiant wordless shout, gender-neutral voice, with a sword banging against a metal shield twice. | 137758381521984 | En juego |
| ShieldWall | Muro de escudo | ElevenLabs | A heavy shield raised and locked into a defensive stance, deep metallic clank and a low protective hum. | 139690135066482 | En juego |
| Bastion | Bastión | ElevenLabs | A massive protective barrier rising around a group, a deep resonant metallic boom swelling into a steady warm hum. | 116595503193533 | En juego |

### Paladín

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| PaladinSwing | Golpe 1 de la maza; con martillo de dos manos, más grave | ElevenLabs | A heavy one-handed mace swing, blunt deep whoosh. | 129001422905314 | En juego |
| PaladinSmash | Golpe 2 de la maza; con martillo de dos manos, más grave | ElevenLabs | A heavy mace overhead smash with a holy chime ring on impact. | 117518788295543 | En juego |
| HolyStrike | Golpe sagrado | ElevenLabs | A powerful holy mace strike, deep impact with a bright angelic shimmer and bell tone. | 111709778313341 | En juego |
| Consecration | Consagración | ElevenLabs | Holy ground ignites in a circle around the hero, warm radiant hum with sparkling chimes. | 95021981650169 | En juego |
| HealingLight | Luz sanadora | ElevenLabs | A gentle healing spell, soft warm shimmering chimes rising, soothing magical sparkle. | 114515546991936 | En juego |
| HolyShield | Escudo sagrado | ElevenLabs | A heavy metal shield thrown spinning through the air with a bright holy shimmer, ending in a clanging impact. | 92445336854093 | En juego |
| Judgment | Juicio | ElevenLabs | A beam of holy light slamming down from above, bright crystalline chime and a solid thump. | 76470469131828 | En juego |
| DevotionAura | Aura de devoción | ElevenLabs | A protective holy aura switching on around a knight, a clear bright bell strike followed by a warm shimmering hum that slowly fades. | 129148522426740 | En juego |
| DivineDefender | Defensor divino | ElevenLabs | A radiant divine dome slamming into place around a knight, bright bell-like boom and a sustained shimmering hum. | 89076595476431 | En juego |
| HolyLight | Luz sagrada (al soltar la carga) | ElevenLabs | A soft bright healing light released, gentle chimes and a warm rising shimmer. | 109913939745915 | En juego |
| BeaconOfLight | Faro de luz | ElevenLabs | A beacon of holy light igniting, a clear rising tone with sparkling chimes that settles into a steady glow. | 135675293843439 | En juego |
| LayOnHands | Imposición de manos | ElevenLabs | A powerful healing touch, deep warm swell of light with radiant chimes and a soft sigh of relief from the magic, no voice. | 110478939092245 | En juego |
| Dawn | Amanecer | ElevenLabs | A sunrise of holy light bursting over a group, huge warm swell of shimmering chimes and a bright triumphant glow. | 88014707790567 | En juego |
| Verdict | Veredicto | ElevenLabs | A heavy holy warhammer smashing down, deep whoosh into a bright metallic crash with a ringing holy chime. | 127107441862777 | En juego |
| DivineStorm | Tormenta divina | ElevenLabs | A warhammer spun in a full circle wrapped in holy light, swirling whoosh with bright shimmering sparks. | 85634876577203 | En juego |
| HammerOfWrath | Martillo de ira | ElevenLabs | A glowing hammer of light hurled through the air, rushing whoosh ending in a bright explosive holy impact. | 105128863740215 | En juego |
| AvengingWrath | Ira vengadora | ElevenLabs | Huge wings of light unfolding with a powerful holy surge, deep rising swell, bright choir-like shimmer and a final radiant burst. | 109924713703752 | En juego |
| PaladinHurt | Recibe un golpe (quejido) | ElevenLabs | A short sharp wordless grunt of pain from a devout armored knight, gender-neutral voice, with a soft golden chime and armor clank. | `102924165420856` | En juego |
| PaladinDeath | Muere | ElevenLabs | A devout armored knight falling defeated: a short wordless fading groan, gender-neutral voice, holy light fading with a low gentle chime, heavy plate armor collapsing to the ground. Not gory. | `109754217630229` | En juego |

### Ranger

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| RangerShot | Ataque básico (disparo rápido) | ElevenLabs | A bow string release, quick arrow shot with a sharp twang and fast whoosh. | 70897685493016 | En juego |
| PowerShot | Disparo potente | ElevenLabs | A powerful longbow shot, deep heavy string twang and a piercing arrow whoosh flying away fast. | 77676074139895 | En juego |
| ArrowRain | Lluvia de flechas (sin los primeros 0,5 s) | ElevenLabs | A dense volley of arrows whistling overhead, followed by a continuous rapid series of arrows thudding into the ground all around, lasting the whole clip. | 93857486191598 | En juego |
| Disengage | Retirada | ElevenLabs | A quick acrobatic backward leap, cloth flutter and light air whoosh. | 90439571976116 | En juego |
| AimedShot | Disparo apuntado (al soltar la carga) | ElevenLabs | A loud powerful longbow shot: a heavy bowstring snap and a sharp piercing arrow whoosh flying away fast, ending in a solid thud. | 73807305403457 | En juego |
| RapidFire | Ráfaga | ElevenLabs | A rapid burst of six quick bow shots in a row, fast string twangs and arrow whooshes. | 107406667714567 | En juego |
| Trueshot | Tiro certero | ElevenLabs | An archer focusing, a sharp hawk cry far away and a bright rising metallic shimmer of concentration. | 85654612275752 | En juego |
| ArrowStorm | Tormenta de flechas | ElevenLabs | A huge storm of arrows whistling down from the sky, a dense roaring hail of arrows thudding into the ground all around, lasting the whole clip. | 78686447900252 | En juego |
| CallBeast | Llamar bestia (al terminar la carga) | ElevenLabs | A hunting horn short call answered by a wolf howl, rustling leaves as the wolf arrives. | 76304890395429 | En juego |
| BestialWrath | Furia salvaje | ElevenLabs | A wolf snarling ferociously with a deep primal roar and a rush of wild energy. | 109188339797386 | En juego |
| KillCommand | Orden de ataque | ElevenLabs | A sharp whistle command followed by a wolf lunging with a fierce growl and a heavy bite snap. | 133212927575128 | En juego |
| Stampede | Estampida | ElevenLabs | A thundering stampede of wild beasts galloping past, rumbling hooves and paws, growls and roars. | 104651652210496 | En juego |
| FrostTrap | Trampa de hielo (al estallar) | ElevenLabs | A metal hunter's trap snapping shut and bursting into crackling shattering ice. | 73533792198800 | En juego |
| PoisonBomb | Bomba de veneno | ElevenLabs | A small clay bomb shattering, releasing a hissing bubbling cloud of toxic gas. | 89485253644234 | En juego |
| Net | Red | ElevenLabs | A weighted rope net thrown through the air with a whoosh and landing with a soft rope thump. | 81523607182879 | En juego |
| Minefield | Campo minado | ElevenLabs | A series of small explosive mines going off one after another across the ground, punchy blasts and debris. | 137232481888576 | En juego |
| BeastBite | Mordida de la bestia | ElevenLabs | (usa WolfBite, un poco más agudo) | 135549966444463 | En juego |
| RangerHurt | Recibe un golpe (quejido) | ElevenLabs | A short sharp wordless grunt of pain from a lean forest archer, gender-neutral voice, with a light leather creak. | `86130885541042` | En juego |
| RangerDeath | Muere | ElevenLabs | A lean forest archer falling defeated: a short wordless fading groan, gender-neutral voice, arrows rattling in a quiver, leather gear collapsing to the ground. Not gory. | `112232958868855` | En juego |

### Mage

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| MagicBolt | Ataque básico (proyectil mágico) | ElevenLabs | A small magic missile cast, bright arcane zap with a quick sparkling whoosh. | 77777840439447 | En juego |
| ArcaneOrb | Orbe arcano | ElevenLabs | A slow humming arcane orb launched, deep magical pulsing whoosh with crystalline shimmer. | 110861100635255 | En juego |
| Blink | Parpadeo | ElevenLabs | A magical teleport, quick bright pop and reversed shimmer, instant blink. | 101376722293859 | En juego |
| FireballCast | Bola de fuego (lanzar) | ElevenLabs | A fireball spell cast, roaring flame whoosh launching forward. | 129423200161204 | En juego |
| FireballExplosion | Bola de fuego (explota) | ElevenLabs | A fiery magical explosion impact, punchy burst of flames with crackling embers. | 128669217440977 | En juego |
| MeteorCall | Lluvia de meteoros (invocar) | ElevenLabs | A mage summoning meteors from the sky, deep rumbling fiery whoosh rising upward with a crackling magical roar. | 72567023774339 | En juego |
| MeteorImpact | Lluvia de meteoros (cada uno de los 3 impactos, a 1, 1,35 y 1,7 s) | ElevenLabs | A flaming meteor slamming into the ground, a quick descending whistle then a punchy fiery explosion with rock debris and crackling embers. | 82609893516057 | En juego |
| ManaBarrier | Barrera de maná | ElevenLabs | A loud, bright protective arcane barrier snapping up around a mage, a strong crystalline surge that settles into a shimmering bubble hum, full volume. | `103300516088685` | En juego |
| FlameWall | Muro de llamas | ElevenLabs | A wall of fire erupting from the ground, a fast whooshing roar of flames spreading sideways and settling into a steady crackle. | `107544791533765` | En juego |
| Phoenix | Fénix, definitiva de Fuego | ElevenLabs | A mage transforming into a phoenix, a rising fiery roar with a majestic bird-like cry and crackling wings of flame. | `118277159311464` | En juego |
| PhoenixRebirth | Fénix revive al Mage | ElevenLabs | A phoenix rebirth from flames, a sudden bright fiery burst followed by a soaring shimmering whoosh. | `87344474055147` | En juego |
| IceLance | Lanza de hielo | ElevenLabs | A fast ice shard spell, a sharp crystalline whoosh with a cold glassy ring. | `80727565231999` | En juego |
| FrostNova | Nova helada | ElevenLabs | A loud punchy burst of frost exploding outward from the first instant, heavy ice cracking and freezing in a ring, full volume. | `109954075271971` | En juego |
| Blizzard | Ventisca | ElevenLabs | A short magical blizzard, howling icy wind with tinkling ice shards falling for three seconds. | `80709422261888` | En juego |
| IceAge | Era glacial, definitiva de Escarcha | ElevenLabs | A massive freezing spell, deep rumbling ice forming and cracking, a huge glacier slamming into place. | `95929941695692` | En juego |
| ArcaneBlast | Explosión arcana | ElevenLabs | A charged arcane blast released, a bright humming magical burst with a sparkling tail. | `133516022580543` | En juego |
| ArcaneMissile | Cada misil de Misiles arcanos | ElevenLabs | A small arcane missile, a quick glowing magical zip, light and short. | `78893024810320` | En juego |
| ArcanePower | Poder arcano | ElevenLabs | Arcane power surging into a mage, a rising resonant magical hum with shimmering sparkles. | `88184458791066` | En juego |
| Singularity | Singularidad, definitiva de Arcano | ElevenLabs | A magical singularity opening, a deep swirling vortex hum pulling inward with crackling energy. | `111899020497100` | En juego |
| MageHurt | Recibe un golpe (quejido) | ElevenLabs | A short wordless gasp of pain from a robed spellcaster, gender-neutral voice, with a faint magical crackle. | 137818635619582 | En juego |
| MageDeath | Muere | ElevenLabs | A robed mage falling defeated: a short wordless fading gasp, gender-neutral voice, magical energy dissipating with a soft fading shimmer, cloth collapsing to the ground. Not gory. | 89188076977533 | En juego |

### Sacerdote

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| LightRay | Ataque básico (rayo de luz) | ElevenLabs | A quick holy light beam spell, bright shimmering zap with a soft angelic tone. | 76696059392740 | En juego |
| Smite | Castigo | ElevenLabs | A powerful holy smite, bright divine impact with a heavenly bell strike. | 115490442257201 | En juego |
| PriestHeal | Curación | ElevenLabs | A healing prayer spell, rising warm angelic synth pad and soft chimes. | 105090647961010 | En juego |
| HolyNova | Nova sagrada | ElevenLabs | A burst of holy light radiating outward, bright whoosh with ringing chimes. | 138263651658995 | En juego |
| Renew | Renovar (en el aliado curado) | ElevenLabs | A gentle renewing healing spell, a soft rising chime with warm airy sparkles, calm and bright. | 70404010008010 | En juego |
| CircleOfHealing | Círculo de sanación (al terminar la carga) | ElevenLabs | A loud bright burst of holy healing magic spreading outward in a ring, a strong shimmering whoosh with ringing chimes and a warm swell. | 85536146164486 | En juego |
| HolyWord | Palabra sagrada (en el aliado curado) | ElevenLabs | A loud bright holy spell impact, a strong resonant bell strike with a sparkling magical burst of light. | 129825233204562 | En juego |
| DivineHymn | Himno divino, definitiva provisoria y de Luz (antes sonaba PriestHeal más grave) | ElevenLabs | A grand divine hymn of light, a wordless angelic choir chord swelling with bright bells and a warm radiant burst. | 140088817805385 | En juego |
| LightShield | Escudo de luz (en el aliado) | ElevenLabs | A loud magical force shield snapping on, a bright crystalline shimmer and a punchy glassy impact. | 89178452453473 | En juego |
| Penance | Penitencia | ElevenLabs | Three quick bolts of holy light fired in a row, bright zapping whooshes with a light chime on each one. | 98190546429581 | En juego |
| Atonement | Expiación | ElevenLabs | A loud surge of holy power empowering a hero, a strong rising magical whoosh ending in a bright ringing shimmer. | 127720427490266 | En juego |
| Barrier | Barrera, definitiva de Disciplina | ElevenLabs | A loud huge magic dome shield slamming into place over a group, a deep punchy boom with a bright crystalline ring and shimmer. | 138648711926622 | En juego |
| ShadowPain | Dolor sombrío (en el objetivo) | ElevenLabs | A dark shadow curse spell hitting a target, a low eerie whoosh with a hollow dark pulse and faint whispering wind, no voice. | 109967509949329 | En juego |
| MindFlay | Tortura mental (al empezar a canalizar) | ElevenLabs | A channeled beam of dark shadow energy, a pulsing eerie droning hum with wavering dark tones for two seconds. | 139882124558581 | En juego |
| Shadowform | Forma de sombra | ElevenLabs | A priest transforming into a dark shadow form, a deep rising dark swell with swirling smoky whoosh and a low resonant hum. | 137625767975160 | En juego |
| Void | Vacío, definitiva de Sombra | ElevenLabs | A rift of the void opening and collapsing, a deep rumbling dark implosion with a reversed whoosh and a heavy hollow boom. | 131042029408487 | En juego |
| PriestHurt | Recibe un golpe (quejido) | ElevenLabs | A short sharp wordless grunt of pain from a robed healer, gender-neutral voice, with a faint soft bell. | `131678688078492` | En juego |
| PriestDeath | Muere | ElevenLabs | A robed healer falling defeated: a short wordless fading groan, gender-neutral voice, soft holy light fading, cloth collapsing to the ground. Not gory. | `75201649404390` | En juego |

### Brujo

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| ShadowBolt | Ataque básico (descarga de sombra) | ElevenLabs | A dark shadow magic bolt cast, low eerie whoosh with a crackling void zap. | 122949372827472 | En juego |
| Corruption | Corrupción | ElevenLabs | A dark curse applied to an enemy, sinister low hiss with dark crackling energy. | 87196410508863 | En juego |
| DrainLife | Drenar vida | ElevenLabs | A dark life-draining spell, eerie sucking energy stream with low pulsing hum. | 127601950191336 | En juego |
| ShadowBlast | Explosión de sombra | ElevenLabs | A dark shadow explosion, deep booming void burst with eerie crackle. | 102715922573898 | En juego |
| CurseOfWeakness | Maldición de debilidad (en el objetivo) | ElevenLabs | A dark curse sapping an enemy's strength, a descending sinister whisper-like hiss with a dull draining low tone. | 127029991925381 | En juego |
| SeedOfCorruption | Semilla de corrupción (al lanzarla) | ElevenLabs | A dark magic spell cast on an enemy, a sharp crackling zap of shadow energy followed by a loud ominous pulsing throb. | 131963832921722 | En juego |
| SeedOfCorruptionBurst | Semilla de corrupción (al estallar, en el objetivo) | ElevenLabs | A dark magic seed bursting outward, a muffled shadowy explosion with a crackling sizzle of green fel energy. | 88156524634587 | En juego |
| SoulHarvest | Cosecha de almas | ElevenLabs | A warlock gathering wisps of dark energy, a rising ghostly airy swirl ending in a deep resonant hum. | 98182981792130 | En juego |
| Plague | Plaga, definitiva de Maldiciones | ElevenLabs | A spreading cloud of dark curses, a swelling rush of hissing shadow energy with crackling sparks rippling outward. | 106544959631358 | En juego |
| SummonImp | Invocar diablillo (al terminar la carga) | ElevenLabs | A small demon imp summoned from a portal, a quick fiery whoosh with a crackling green flame pop and a tiny mischievous chitter. | 123528041038201 | En juego |
| SummonGuardian | Invocar guardián (al terminar la carga) | ElevenLabs | A large armored demon summoned from a fel portal, a deep rumbling portal whoosh, heavy armored footstep thud and a low growl. | 87422559605986 | En juego |
| ImpBolt | Ataque del diablillo (en el objetivo) | ElevenLabs | A small ball of green fel fire thrown, a quick light fiery whoosh with a crisp sizzle. | 140605511789260 | En juego |
| GuardianCleave | Hachazo del guardián (en el objetivo; más grave, el del Demonio colosal) | ElevenLabs | A heavy demonic axe swing hitting, a fast whoosh and a meaty metallic chop. | 81985337645761 | En juego |
| Offering | Ofrenda | ElevenLabs | A dark ritual empowering demons, a deep ominous chime with a rising crackle of fel fire. | 87981600169733 | En juego |
| ColossalDemon | Demonio colosal, definitiva de Invocación; aprobado por la moderación | ElevenLabs | A colossal demon erupting from a giant portal, a massive earth-shaking rumble with a huge roaring fiery blast. | 90140946142514 | En juego |
| ChaosBolt | Descarga del caos (al lanzarla) | ElevenLabs | A powerful bolt of chaotic dark fire launched, an intense crackling fiery whoosh with unstable electric sizzling. | 78153689908508 | En juego |
| ChaosBoltImpact | Descarga del caos (al impactar) | ElevenLabs | A bolt of chaotic dark fire exploding on impact, a punchy fiery boom with crackling sparks. | 104881363658389 | En juego |
| Immolate | Inmolar (en el objetivo) | ElevenLabs | An enemy set ablaze with green fel fire, a quick ignition whoosh followed by roaring crackling flames. | 78962566024566 | En juego |
| RainOfFire | Lluvia de fuego | ElevenLabs | Fiery meteors of green flame raining down on an area, a series of whistling fiery streaks and small crackling impacts. | 102631135429966 | En juego |
| Cataclysm | Cataclismo, definitiva de Caos | ElevenLabs | A huge cataclysmic explosion of dark fire, a deep rising rumble then a massive booming blast with debris crackle. | 81236678263599 | En juego |
| WarlockHurt | Recibe un golpe (quejido) | ElevenLabs | A short sharp wordless grunt of pain from a dark robed spellcaster, gender-neutral voice, with a faint shadowy whisper of magic. | `85728785965490` | En juego |
| WarlockDeath | Muere | ElevenLabs | A dark robed spellcaster falling defeated: a short wordless fading groan, gender-neutral voice, shadow magic dissipating with a low whoosh, cloth collapsing to the ground. Not gory. | `127001196359346` | En juego |

### Todas las clases

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| Dodge | Esquivar | ElevenLabs | A very quick light dash, short cloth swish and air whoosh. | 83476574026443 | En juego |

## Impactos

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| Impact | Golpe que acierta | ElevenLabs | A sword blade hitting a target, solid crisp thwack with a short bright metal ring. | 88644710053967 | En juego |
| ImpactCrit | Golpe crítico | ElevenLabs | A heavy critical sword hit, crunchy powerful impact with a bright metallic ring and a short sparkling shimmer. | 125109039614338 | En juego |
| ImpactMetal | Golpe a armadura o metal | ElevenLabs | A weapon hitting plate armor, solid metallic clang with a short bright ring. | 110542697980167 | En juego |
| ImpactFlesh | Golpe a criatura | ElevenLabs | A weapon hitting a creature, meaty dull thud with a short punchy body impact, not gory, no blood squish. | 123439809860993 | En juego |
| ImpactWood | Golpe a madera (muñecos, escudos) | ElevenLabs | A weapon hitting a wooden training dummy, hollow solid wooden knock with a short creak. | 73570693992150 | En juego |
| ImpactStone | Golpe a piedra | ElevenLabs | A loud heavy weapon strike on a solid stone golem, hard sharp rock crack with a punchy impact and small rock chips scattering. | 123983884592671 | En juego |
| ImpactMagic | Golpe mágico | ElevenLabs | A small magic projectile hitting a target, soft energetic zap pop with a sparkling crackle. | 78065136456077 | En juego |

La maza y las flechas reusan Impact e ImpactCrit con otro tono (más grave o más agudo). A los golpes físicos se les suma el sonido del material de quien los recibe (`Surfaces` en `Data/Feedback`; los mobs lo eligen con `Surface` en `Data/Mobs`): el muñeco es madera, los mobs carne y las clases con armadura de placas metal. ImpactStone ya está subido, pero todavía ningún mob es de piedra. Los golpes arcanos y de sombra suman ImpactMagic, más bajo; los demás hechizos ya suenan al lanzarse o al explotar.

## Momentos clave

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| LevelUp | Subir de nivel | ElevenLabs | A bright triumphant level-up chime: a quick rising magical arpeggio of bells ending in a warm shimmering sparkle, uplifting and rewarding. | 85984702288168 | En juego |
| LootCommon | Loot gris o azul | ElevenLabs | A punchy item reward pickup: a bright metallic coin clink and a quick sparkly magical pop, short, loud and clear. | 123967498517427 | En juego |
| LootEpic | Loot morado | ElevenLabs | Receiving a rare epic treasure, a bright magical shimmering chime with a rising sparkle and a soft mystical swell, exciting. | 85557355269286 | En juego |
| LootLegendary | Loot naranja | ElevenLabs | Receiving a legendary treasure, a triumphant golden fanfare-like chime burst: radiant bells, rising magical sparkle and a warm glowing shimmer tail, very rewarding. | 97241677914705 | En juego |
| ForgeUpgrade | Mejora en el herrero | ElevenLabs | | | Por generar |
| PortalUnlock | Se enciende un portal de zona (mientras tanto suena el de subir de nivel, que llega junto) | ElevenLabs | (ver generated.json) | 133683171688691 | En juego |

## Interfaz

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| UiClick | Botones | ElevenLabs | A crisp clear menu button click for a fantasy game interface, a single loud short tactile wooden click with a tiny bright tone. | 125797603672395 | En juego |
| UiOpen | Abrir panel | ElevenLabs | A fantasy game menu panel opening, soft quick leather and parchment swish with a light rising tone. | 138848524067122 | En juego |
| UiClose | Cerrar panel | ElevenLabs | A fantasy game menu panel closing, soft quick parchment swish with a light falling tone. | 82886524793223 | En juego |
| UiError | Acción no permitida (tecla reservada, equipar algo bloqueado, mochila llena) | ElevenLabs | A fantasy game interface error, short soft low dull buzz thud indicating an action is not allowed, not harsh. | 75594332226732 | En juego |
| QuestProgress | Avanza un objetivo de encargo  | ElevenLabs | (ver generated.json) | 106813067932774 | En juego |
| QuestReady | Encargo listo para entregar  | ElevenLabs | (ver generated.json) | 78378958950497 | En juego |
| QuestComplete | Entregar un encargo  | ElevenLabs | (ver generated.json) | 127015715978573 | En juego |
| Gold | Vender o desmontar en la ciudad  | ElevenLabs | (ver generated.json) | 79916524863254 | En juego |

## Movimiento

| Sonido | Dónde suena | Fuente | Texto ElevenLabs | ID Roblox | Estado |
|---|---|---|---|---|---|
| Footsteps | Pasos por superficie (pasto, arena, nieve, piedra, barro) | Roblox | — | | Por elegir |
| Jump / Land | Saltar y caer | Roblox | — | | Por elegir |

## Ambiente por zona

El fondo continuo (20 s en bucle) y los detalles propios de cada zona se generan con ElevenLabs. Cada zona se completa junto con su ficha.

| Zona | Fondo continuo (Roblox) | Detalles (ElevenLabs) | Estado |
|---|---|---|---|
| Ciudadela de Eternia | Ciudad de día, gente lejana, gaviotas, fuente y mar | Zumbido de portales, martillo del herrero, campana de la plaza | Fondo `91223448139162` y detalles en juego (6 dic 2026) ([ficha](fichas/zonas/ciudadela.md#música-y-sonido)) |
| Barco de Mara (tutorial) | Olas contra el casco y viento sobre el mar | Madera que cruje, gaviotas lejanas | Fondo `SeaWaves` (110703854046473) y detalles `ShipCreak` (139866044335889) y `Seagulls` (88861052537848) en juego (8 dic 2026, `assets/audio/ship/`); la música es la de la ciudad, que sigue sin cortarse al bajar del barco |
| Bosque Sombrío | Pájaros (Claro), viento entre ramas (Bosque Profundo), eco y gotas (Ruinas) | Aspas del molino, luciérnagas, latido de las raíces negras, cuerno goblin del evento | Fondo `102894565775370` y detalles en juego (6 dic 2026) ([ficha](fichas/zonas/bosque-sombrio.md#música-y-sonido)) |
| Guarida de Raíz Negra (mazmorra) | Cueva con gotas y eco, raíces que crujen, patas en el nido | Latido de la raíz madre, azote de raíz, saco de huevos que se rompe | Fondo `113373440638309` y detalles en juego (6 dic 2026) ([ficha](fichas/mazmorras/guarida-de-raiz-negra.md#música-y-sonido)) |
| Arenas Rojas | Viento seco y arena (Oasis, con agua), viento fuerte (Mar de Dunas), eco y piedra con arena que cae (Ciudad Enterrada) | Agua del pozo, ráfaga de la tormenta del evento, tambor de guerra bandido, latido seco de la ciudad enterrada, cascabeles de escorpión | Fondo `129532008647602` y detalles en juego (6 dic 2026) ([ficha](fichas/zonas/arenas-rojas.md#música-y-sonido)) |
| Tumba del Faraón Olvidado (mazmorra) | Cueva de piedra con eco, arena que cae, cánticos graves en el santuario | Latido del Sol eterno, escudo de arena que se forma y se rompe, canope que se quiebra, rayo de sol | Fondo `122243385621038` en juego; latido y escudo que se rompe en juego (6 dic 2026), rayo de sol con `RayBlast` ([ficha](fichas/mazmorras/tumba-del-faraon-olvidado.md#música-y-sonido)) |
| Picos Helados | Viento suave y forja (valle), ventisca (Paso), viento alto y hielo que cruje (Cumbre) | Martillo en la forja, aullido lejano, hielo que se parte, cuerno de la avalancha, zumbido de la aurora | Por generar ([ficha](fichas/zonas/picos-helados.md#música-y-sonido)) |
| Fortaleza de Escarcha (mazmorra) | Viento en piedra y hielo que cruje | Hielo que encierra y que se rompe, brasero que prende, montacargas | Por generar ([ficha](fichas/mazmorras/fortaleza-de-escarcha.md#música-y-sonido)) |
| Pantano Maldito | Ranas y pasarelas, burbujas y niebla, lluvia y campana lejana | Luna de sangre, fuegos fatuos, campanas hundidas | Por generar ([ficha](fichas/zonas/pantano-maldito.md#música-y-sonido)) |
| Catedral Hundida (mazmorra) | Agua que gotea y órgano lejano | Campanas, agua negra, puerta de vitral | Por generar ([ficha](fichas/mazmorras/catedral-hundida.md#música-y-sonido)) |
| Volcán Infernal | Ceniza y viento, martillos y lava, rugido lejano | Erupción, géiseres, fuelles de la forja | Por generar ([ficha](fichas/zonas/volcan-infernal.md#música-y-sonido)) |
| Guarida del Dragón (mazmorra) | Lava y respiración lenta | Roca que se rompe, aleteo, aliento | Por generar ([ficha](fichas/mazmorras/guarida-del-dragon.md#música-y-sonido)) |

Detalles en juego (6 dic 2026, `assets/audio/details/`, normalizados a −1 dB): `PortalHum` (138865554705839, bucle), `SmithHammer` (70914703594676), `PlazaBell` (84380478890297), `MillBlades` (118912234364291, bucle), `Fireflies` (125570443068602), `GoblinHorn` (91641404952262), `WellWater` (96234468937129, bucle), `SandGust` (121331120691584), `BuriedHeartbeat` (116675404631460), `ScorpionRattle` (115904405058664) y `SandShieldBreak` (107005600045251). Los bucles se generan con `Nombre=dur+loop|texto` en `generate_sounds.py` (modelo `eleven_text_to_sound_v2`). Cada lugar los lista en `Details` de `Data/Music`: en un punto (`At`, con `Range`), en bucle o cada tantos segundos (`Every`) y solo en una subárea (`Subarea`); los pone `MusicController`. El latido propio del Sol eterno salió casi mudo y se descartó: la Tumba usa `BuriedHeartbeat` más agudo. Todos **Approved**.

## Mobs y jefes

Cada mob y jefe tiene sus sonidos en la sección "Sonidos" de su ficha ([fichas/](fichas/)): detectar al jugador, atacar, recibir golpe y morir; los jefes además el aviso de cada ataque fuerte, el cambio de fase y el rugido.

Fase 3: los mobs nuevos del Bosque Sombrío y la Guarida de Raíz Negra (Chamán Goblin, Guardián de Musgo, Colmillo Gris, Cría de Araña) y sus 3 jefes (Gruñón el Cazador, Madre Araña, Rey Goblin Krag) tenían sus sonidos en `Por generar`; los de los 3 jefes ya son propios (6 dic 2026, ver abajo); lo que suena hoy, propio o reusado, está en cada ficha. Desde la caja gris del Bosque (1 dic 2026) el Chamán, el Guardián, Colmillo Gris, el Capataz y el Portaestandarte, el tótem y el estandarte ya suenan con sonidos subidos con otro tono (`ShamanAggro`, `GuardianWake`, `FangHowl`, `ForemanClub`, `TotemBreak`... en `Data/Feedback`): goblins, ogro y lobos más graves o más agudos, y la madera de los impactos al romper un tótem.

Zona 1 (2 dic 2026): sonidos propios `ShamanCackle` (118619921223435), `GuardianGrind` (78682486260845), `FangHowl` (81939029516977), `ForemanRoar` (109307428271156), `TotemBreak` (80745056931977) y `BannerHorn` (114156539518763), ya cableados en `Data/Feedback`; aprobados por la moderación y en juego. Generados con `assets/audio/generate_sounds.py`.

Fase 3 (fichas del 2 dic 2026): los mobs de las Arenas Rojas y la Tumba (Escorpión de Arena, Bandido del Desierto, Ballestero Bandido, Escarabajo Cavador, Momia Vendada, Sacerdote Vendado, Guardia de Arena, Escorpión Rey) y sus 3 jefes (Guardián de Arena, Sacerdotisa Momia, Faraón Ankhamon) tienen en cada ficha lo que suena hoy: sonidos propios de la zona 2 o reusados con otro tono.

Zona 2 (2 dic 2026): sonidos propios `ScorpionHiss` (137632355872319), `ScorpionClaw` (139148665850199), `ScorpionDeath` (87835385203385), `BanditShout` (134514946355190), `BanditSlash` (106094083953266), `BanditDeath` (128724277493959), `BanditDrum` (115078053496342), `MummyGroan` (109010433303333), `MummyStrike` (112628125718013), `MummyDeath` (100391776948712), `ScarabSkitter` (105448623503207), `PharaohRoar` (74987251961374), `PharaohScepter` (110370623756327), `PharaohDeath` (126634155664491), `SunShield` (75114268778134), `SandPour` (98679924673648); aprobados por la moderación y en juego (2 dic 2026), cableados en `Data/Feedback` (`BanditDrum` es el aviso del Cabecilla del Tambor).

Zonas con forma de los jefes en difícil (6 dic 2026, `assets/audio/bosses/`): avisos `RingWarn` (137385962558509, anillo: Gruñón y Sacerdotisa), `ConeWarn` (111796191559552, Guardián), `StripeWarn` (114511436715482, franjas: Madre Araña y Faraón) y `ShrinkWarn` (92770625437116, Krag), y golpes `QuakeBoom` (113922457324827), `SweepCrash` (122907458747864) y `RayBlast` (122995624913095). Generados, recortados y normalizados a −1 dB (el primer `StripeWarn` salió a −9 dB y otro casi mudo: descartados); aprobados por la moderación y en juego (`Data/Feedback`).

Jefes de la Guarida (6 dic 2026, `assets/audio/den/`): Gruñón `GrunonLaugh` (114493609780087), `GrunonHarpoon` (118113874622295), `TrapSnap` (121276293758002), `GrunonWhistle` (122864120926172), `GrunonDeath` (74380905195264); Madre Araña `BroodScreech` (79330878060048), `WebShot` (107559834230824, en revisión desde el 7 dic y sin usar: la telaraña suena con `SpiderSpit` más agudo hasta que se apruebe), `BroodClimb` (125872419190072), `BroodDeath` (138120211033658), `EggBurst` (138177196405229); Krag `KragRoar` (98688988219124), `KragScepter` (128262410537648), `RootBurst` (122217266888809), `RootLash` (135253491409708), `RootShield` (127271963771668), `KragDeath` (117885227358738) y `RootHeartbeat` (88534327074276). En juego (`Data/Feedback`, `Data/Mobs`) y oídos en Play en una pelea con Gruñón y Krag. Todos **Approved** salvo `WebShot`, que el 6 dic 2026 seguía en revisión.

Fase 0: los 3 mobs y el jefe de prueba tienen sus propios sonidos de ElevenLabs, subidos a Roblox (16, IDs en `Data/Feedback` y `assets/audio/generated.json`). Lo que usa cada uno está en su ficha.

## Música

| Pista | Dónde suena | Fuente | ID Roblox | Estado |
|---|---|---|---|---|
| Ciudadela | Ciudad central | ElevenLabs Music | 101621601729565 | En juego (`Data/Music`) |
| Bosque Sombrío | Zona 1 | ElevenLabs Music | 90394121229648 | En juego (`Data/Music`) |
| Guarida de Raíz Negra | Mazmorra | ElevenLabs Music | 135770095829603 | En juego (`Data/Music`) |
| Arenas Rojas | Zona 2 | ElevenLabs Music | 107134300845670 | En juego (`Data/Music`) |
| Tumba del Faraón | Mazmorra | ElevenLabs Music | 120740520521036 | En juego (`Data/Music`) |
| Combate | Capa que entra al pelear | APM Music (prototipo) | | Por elegir |

La música final de cada zona, mazmorra y jefe se genera con ElevenLabs Music. Si la primera pista no llega al nivel, se encarga a un compositor.
