--!strict
-- Lo que se ve y se oye al atacar, como datos. Cada ataque y habilidad nombra
-- una señal (Cue) en Data/Abilities; aquí está qué animación, efectos y sonido lleva.
--
-- Provisorio (Fase 0): las animaciones son poses hechas en código (Data/Poses)
-- y los efectos son piezas simples. Para pasar al arte final basta poner
-- `Animation = "rbxassetid://..."` (reemplaza a la pose) y cambiar los IDs de sonido.
--
-- Sonidos: solo con licencia clara (ver PLAN.md, "Audio"). Catálogo con el
-- texto usado para generar cada uno en docs/AUDIO.md.

local Abilities = require(script.Parent.Abilities)
local Classes = require(script.Parent.Classes)
local MobData = require(script.Parent.Mobs)

local Actives = Abilities.Actives
local Basics = Abilities.Abilities

export type SoundDef = {
	Id: string,
	Volume: number?,
	Pitch: number?,
	PitchJitter: number?, -- variación al azar de tono (0,05 = ±5%) para que no suene repetido
	Group: SoundGroupName?, -- grupo de volumen (por defecto "SFX")
	Delay: number?, -- segundos desde que empieza la señal
	AtTarget: boolean?, -- suena en el objetivo en vez de en el personaje
}

-- Grupos de volumen; cada uno tendrá su control en el menú de opciones.
export type SoundGroupName = "SFX" | "Music" | "Ambience" | "Voice"
local SOUND_GROUPS: { SoundGroupName } = { "SFX", "Music", "Ambience", "Voice" }

-- Slash: arco frente al personaje. Ring: onda que se expande en el suelo.
-- Trail: estela que sigue al personaje. Aura: brillo sobre el personaje.
-- Spark: chispa en el punto de impacto. Beam: rayo de la mano al objetivo.
-- Column: columna de luz que baja. Burst: esfera que se expande (explosión).
-- Field: círculo en el suelo que dura. Rain: flechas que caen en un área.
-- Wall: fila de llamas que tiemblan, de través delante del personaje.
-- Wings: alas de luz en la espalda del personaje mientras dura.
-- Mines: explosiones al azar en un área (Campo minado).
-- Stampede: bestias que cruzan un área corriendo (Estampida).
export type EffectKind =
	"Slash"
	| "Ring"
	| "Trail"
	| "Aura"
	| "Spark"
	| "Beam"
	| "Column"
	| "Burst"
	| "Field"
	| "Rain"
	| "Wall"
	| "Wings"
	| "Mines"
	| "Stampede"

export type EffectDef = {
	Kind: EffectKind,
	Color: Color3,
	Delay: number?, -- segundos desde que empieza la señal
	Duration: number?,
	Size: number?, -- Slash: radio · Ring/Burst/Field/Rain: diámetro · Spark: escala · Column: alto · Wings: largo de cada ala
	Span: number?, -- Slash: grados que cubre el arco
	Roll: number?, -- Slash: inclinación del arco en grados (0 horizontal, 90 vertical)
	Sweep: number?, -- Slash: 1 de derecha a izquierda, -1 al revés
	Height: number?, -- Slash/Ring/Burst: altura respecto al centro (o al suelo con Ground)
	AtTarget: boolean?, -- se dibuja en el objetivo en vez de en el personaje
	Ground: boolean?, -- se apoya en el suelo bajo el punto
	From: string?, -- Beam: parte del personaje de donde sale (p. ej. "RightHand")
	EndColor: Color3?, -- Beam: color en el extremo del objetivo
	Length: number?, -- Wall: largo
	Forward: number?, -- Wall: distancia delante del personaje
	Count: number?, -- Mines: explosiones · Stampede: bestias
}

-- Proyectil que sale de la mano y vuela hasta el objetivo (o recto `Distance`
-- studs si no hay). Al llegar se ven `Impact`. Su velocidad y su retraso son
-- los de la habilidad, así llega cuando el servidor aplica el daño.
export type ProjectileDef = {
	Shape: "Orb" | "Arrow",
	Color: Color3,
	Size: number,
	Speed: number,
	Delay: number?,
	From: string?, -- parte del personaje de donde sale (por defecto "RightHand")
	Distance: number?,
	Impact: { Effects: { EffectDef }?, Sound: SoundDef? }?,
}

export type Cue = {
	Animation: string?, -- arte final: ID de animación; si está, no se usa Pose
	Pose: string?, -- provisorio: pose de Data/Poses
	Speed: number?, -- velocidad de la animación o pose (1 = normal)
	Effects: { EffectDef }?,
	Sound: SoundDef?,
	Sounds: { SoundDef }?, -- sonidos extra (p. ej. uno por cada golpe de una habilidad que pega varias veces)
	Projectile: ProjectileDef?,
	ClearAura: boolean?, -- apaga el brillo del personaje (carga cancelada)
}

-- IDs de los sonidos subidos (docs/AUDIO.md).
local SOUND_IDS = {
	WarriorCombo1 = "rbxassetid://111424923198216",
	WarriorCombo2 = "rbxassetid://124397046727052",
	WarriorCombo3 = "rbxassetid://103438577618554",
	Cleave = "rbxassetid://105049720867727",
	BattleShout = "rbxassetid://104391889530290",
	Charge = "rbxassetid://77904768404795",
	Dodge = "rbxassetid://83476574026443",
	Impact = "rbxassetid://88644710053967",
	ImpactCrit = "rbxassetid://125109039614338",
	PaladinSwing = "rbxassetid://129001422905314",
	PaladinSmash = "rbxassetid://117518788295543",
	HolyStrike = "rbxassetid://111709778313341",
	Consecration = "rbxassetid://95021981650169",
	HealingLight = "rbxassetid://114515546991936",
	RangerShot = "rbxassetid://70897685493016",
	PowerShot = "rbxassetid://77676074139895",
	ArrowRain = "rbxassetid://93857486191598",
	Disengage = "rbxassetid://90439571976116",
	MagicBolt = "rbxassetid://77777840439447",
	ArcaneOrb = "rbxassetid://110861100635255",
	Blink = "rbxassetid://101376722293859",
	FireballCast = "rbxassetid://129423200161204",
	FireballExplosion = "rbxassetid://128669217440977",
	LightRay = "rbxassetid://76696059392740",
	Smite = "rbxassetid://115490442257201",
	PriestHeal = "rbxassetid://105090647961010",
	HolyNova = "rbxassetid://138263651658995",
	ShadowBolt = "rbxassetid://122949372827472",
	Corruption = "rbxassetid://87196410508863",
	DrainLife = "rbxassetid://127601950191336",
	ShadowBlast = "rbxassetid://102715922573898",
	GoblinAggro = "rbxassetid://116341965291115",
	GoblinAttack = "rbxassetid://132122307007895",
	GoblinDeath = "rbxassetid://113627828051288",
	SpiderAggro = "rbxassetid://116010512597551",
	SpiderSpit = "rbxassetid://114334247349891",
	SpiderDeath = "rbxassetid://127149618652800",
	WolfGrowl = "rbxassetid://104088949958165",
	WolfCharge = "rbxassetid://112988626286770",
	WolfBite = "rbxassetid://135549966444463",
	WolfDeath = "rbxassetid://93515786646167",
	OgreRoar = "rbxassetid://71423377856871",
	OgreSmash = "rbxassetid://78384165356996",
	OgreStomp = "rbxassetid://98681106330906",
	OgreRock = "rbxassetid://113569782966951",
	BossWarn = "rbxassetid://107925523957396",
	RingWarn = "rbxassetid://137385962558509",
	ConeWarn = "rbxassetid://111796191559552",
	StripeWarn = "rbxassetid://114511436715482",
	ShrinkWarn = "rbxassetid://92770625437116",
	QuakeBoom = "rbxassetid://113922457324827",
	SweepCrash = "rbxassetid://122907458747864",
	RayBlast = "rbxassetid://122995624913095",
	OgreDeath = "rbxassetid://136022581058572",
	LevelUp = "rbxassetid://85984702288168",
	WhirlwindSpin = "rbxassetid://120803005244332",
	WarriorHurt = "rbxassetid://86648236834071",
	WarriorDeath = "rbxassetid://127984600629630",
	MeteorCall = "rbxassetid://72567023774339",
	MeteorImpact = "rbxassetid://82609893516057",
	MageHurt = "rbxassetid://137818635619582",
	MageDeath = "rbxassetid://89188076977533",
	-- Voces de las otras clases y hechizos del Mage (3 dic 2026).
	PaladinHurt = "rbxassetid://102924165420856",
	PaladinDeath = "rbxassetid://109754217630229",
	RangerHurt = "rbxassetid://86130885541042",
	RangerDeath = "rbxassetid://112232958868855",
	PriestHurt = "rbxassetid://131678688078492",
	PriestDeath = "rbxassetid://75201649404390",
	WarlockHurt = "rbxassetid://85728785965490",
	WarlockDeath = "rbxassetid://127001196359346",
	ManaBarrier = "rbxassetid://103300516088685",
	FlameWall = "rbxassetid://107544791533765",
	Phoenix = "rbxassetid://118277159311464",
	PhoenixRebirth = "rbxassetid://87344474055147",
	IceLance = "rbxassetid://80727565231999",
	FrostNova = "rbxassetid://109954075271971",
	Blizzard = "rbxassetid://80709422261888",
	IceAge = "rbxassetid://95929941695692",
	ArcaneBlast = "rbxassetid://133516022580543",
	ArcaneMissile = "rbxassetid://78893024810320",
	ArcanePower = "rbxassetid://88184458791066",
	Singularity = "rbxassetid://111899020497100",
	ImpactFlesh = "rbxassetid://123439809860993",
	ImpactWood = "rbxassetid://73570693992150",
	ImpactStone = "rbxassetid://123983884592671",
	ImpactMetal = "rbxassetid://110542697980167",
	ImpactMagic = "rbxassetid://78065136456077",
	LootCommon = "rbxassetid://123967498517427",
	LootEpic = "rbxassetid://85557355269286",
	LootLegendary = "rbxassetid://97241677914705",
	UiClick = "rbxassetid://125797603672395",
	UiOpen = "rbxassetid://138848524067122",
	UiClose = "rbxassetid://82886524793223",
	UiError = "rbxassetid://75594332226732",
	MortalStrike = "rbxassetid://83774268946428",
	Execute = "rbxassetid://78753207418692",
	Avatar = "rbxassetid://75645943107976",
	Bloodthirst = "rbxassetid://140730546254491",
	Recklessness = "rbxassetid://119533192356723",
	HeroicLeap = "rbxassetid://128021586002071",
	Massacre = "rbxassetid://132182017800299",
	ShieldSlam = "rbxassetid://73774953673261",
	Taunt = "rbxassetid://137758381521984",
	ShieldWall = "rbxassetid://139690135066482",
	Bastion = "rbxassetid://116595503193533",
	HolyShield = "rbxassetid://92445336854093",
	Judgment = "rbxassetid://76470469131828",
	DevotionAura = "rbxassetid://129148522426740",
	DivineDefender = "rbxassetid://89076595476431",
	HolyLight = "rbxassetid://109913939745915",
	BeaconOfLight = "rbxassetid://135675293843439",
	LayOnHands = "rbxassetid://110478939092245",
	Dawn = "rbxassetid://88014707790567",
	Verdict = "rbxassetid://127107441862777",
	DivineStorm = "rbxassetid://85634876577203",
	HammerOfWrath = "rbxassetid://105128863740215",
	AvengingWrath = "rbxassetid://109924713703752",
	AimedShot = "rbxassetid://73807305403457",
	RapidFire = "rbxassetid://107406667714567",
	Trueshot = "rbxassetid://85654612275752",
	ArrowStorm = "rbxassetid://78686447900252",
	CallBeast = "rbxassetid://76304890395429",
	BestialWrath = "rbxassetid://109188339797386",
	KillCommand = "rbxassetid://133212927575128",
	Stampede = "rbxassetid://104651652210496",
	FrostTrap = "rbxassetid://73533792198800",
	PoisonBomb = "rbxassetid://89485253644234",
	Net = "rbxassetid://81523607182879",
	Minefield = "rbxassetid://137232481888576",
	Renew = "rbxassetid://70404010008010",
	CircleOfHealing = "rbxassetid://85536146164486",
	HolyWord = "rbxassetid://129825233204562",
	DivineHymn = "rbxassetid://140088817805385",
	LightShield = "rbxassetid://89178452453473",
	Penance = "rbxassetid://98190546429581",
	Atonement = "rbxassetid://127720427490266",
	Barrier = "rbxassetid://138648711926622",
	ShadowPain = "rbxassetid://109967509949329",
	MindFlay = "rbxassetid://139882124558581",
	Shadowform = "rbxassetid://137625767975160",
	Void = "rbxassetid://131042029408487",
	CurseOfWeakness = "rbxassetid://127029991925381",
	SeedOfCorruption = "rbxassetid://131963832921722",
	SeedOfCorruptionBurst = "rbxassetid://88156524634587",
	SoulHarvest = "rbxassetid://98182981792130",
	Plague = "rbxassetid://106544959631358",
	SummonImp = "rbxassetid://123528041038201",
	SummonGuardian = "rbxassetid://87422559605986",
	ImpBolt = "rbxassetid://140605511789260",
	GuardianCleave = "rbxassetid://81985337645761",
	Offering = "rbxassetid://87981600169733",
	ColossalDemon = "rbxassetid://90140946142514",
	ChaosBolt = "rbxassetid://78153689908508",
	ChaosBoltImpact = "rbxassetid://104881363658389",
	Immolate = "rbxassetid://78962566024566",
	RainOfFire = "rbxassetid://102631135429966",
	Cataclysm = "rbxassetid://81236678263599",
	-- Zona 1 y encargos (2 dic 2026).
	ShamanCackle = "rbxassetid://118619921223435",
	GuardianGrind = "rbxassetid://78682486260845",
	FangHowl = "rbxassetid://81939029516977",
	ForemanRoar = "rbxassetid://109307428271156",
	TotemBreak = "rbxassetid://80745056931977",
	BannerHorn = "rbxassetid://114156539518763",
	QuestProgress = "rbxassetid://106813067932774",
	QuestReady = "rbxassetid://78378958950497",
	QuestComplete = "rbxassetid://127015715978573",
	Gold = "rbxassetid://79916524863254",
	PortalUnlock = "rbxassetid://133683171688691",
	ScorpionHiss = "rbxassetid://137632355872319",
	ScorpionClaw = "rbxassetid://139148665850199",
	ScorpionDeath = "rbxassetid://87835385203385",
	BanditShout = "rbxassetid://134514946355190",
	BanditSlash = "rbxassetid://106094083953266",
	BanditDeath = "rbxassetid://128724277493959",
	BanditDrum = "rbxassetid://115078053496342",
	MummyGroan = "rbxassetid://109010433303333",
	MummyStrike = "rbxassetid://112628125718013",
	MummyDeath = "rbxassetid://100391776948712",
	ScarabSkitter = "rbxassetid://105448623503207",
	PharaohRoar = "rbxassetid://74987251961374",
	PharaohScepter = "rbxassetid://110370623756327",
	PharaohDeath = "rbxassetid://126634155664491",
	SunShield = "rbxassetid://75114268778134",
	SandPour = "rbxassetid://98679924673648",
	-- Jefes de la Guarida y detalles de las zonas 1 y 2 (6 dic 2026).
	GrunonLaugh = "rbxassetid://114493609780087",
	GrunonHarpoon = "rbxassetid://118113874622295",
	TrapSnap = "rbxassetid://121276293758002",
	GrunonWhistle = "rbxassetid://122864120926172",
	GrunonDeath = "rbxassetid://74380905195264",
	BroodScreech = "rbxassetid://79330878060048",
	-- WebShot (107559834230824) sigue en revisión: la telaraña usa SpiderSpit más agudo hasta que se apruebe.
	BroodClimb = "rbxassetid://125872419190072",
	BroodDeath = "rbxassetid://138120211033658",
	EggBurst = "rbxassetid://138177196405229",
	KragRoar = "rbxassetid://98688988219124",
	KragScepter = "rbxassetid://128262410537648",
	RootBurst = "rbxassetid://122217266888809",
	RootLash = "rbxassetid://135253491409708",
	RootShield = "rbxassetid://127271963771668",
	KragDeath = "rbxassetid://117885227358738",
	RootHeartbeat = "rbxassetid://88534327074276",
	GoblinHorn = "rbxassetid://91641404952262",
	SandGust = "rbxassetid://121331120691584",
	SandShieldBreak = "rbxassetid://107005600045251",
}

-- Sonidos ya generados (assets/audio) que falta subir a Roblox: mientras no
-- tengan ID suenan con uno provisorio y otro tono. Al subirlos, pasar su ID a
-- SOUND_IDS y borrar la fila de aquí.
local PENDING_UPLOAD: { [string]: { Use: string, Pitch: number } } = {}

local function sound(
	name: string,
	volume: number,
	jitter: number?,
	extra: { Delay: number?, AtTarget: boolean?, Pitch: number?, Group: SoundGroupName? }?
): SoundDef
	local pending = PENDING_UPLOAD[name]
	local pitch = extra and extra.Pitch
	if pending then
		pitch = (pitch or 1) * pending.Pitch
		name = pending.Use
	end
	local id = SOUND_IDS[name]
	assert(id, `Sonido sin ID: {name}`)
	return {
		Id = id,
		Volume = volume,
		PitchJitter = jitter,
		Delay = extra and extra.Delay,
		AtTarget = extra and extra.AtTarget,
		Pitch = pitch,
		Group = extra and extra.Group,
	}
end

-- Color de cada clase (Data/Classes, GUIA-VISUAL.md): manda en sus efectos.
local CRIMSON = Classes.Warrior.Color
local BRONZE = Classes.Paladin.Color
local MUSTARD = Classes.Ranger.Color
local COBALT = Classes.Mage.Color
local LIGHT = Classes.Priest.Color
local SHADOW = Classes.Warlock.Color
-- Acompañantes: acero, brasa, dorado de la luz, madera y fuego.
local STEEL = Color3.fromRGB(225, 235, 255)
local EMBER = Color3.fromRGB(255, 140, 60)
local HOLY = Color3.fromRGB(255, 225, 130)
local WOOD_LIGHT = Color3.fromRGB(200, 160, 100)
local HEAL = Color3.fromRGB(120, 255, 170) -- verde menta: solo curación (docs/GUIA-VISUAL.md)
local DEFENSE = Color3.fromRGB(140, 210, 255) -- azul cielo: esquivar y escudos (docs/GUIA-VISUAL.md)
-- Sombra del Sacerdote: índigo más oscuro que el morado del Brujo y sin verde vil.
local VOID = Color3.fromRGB(95, 60, 170)
local FIRE = Color3.fromRGB(255, 120, 35)
local ICE = Color3.fromRGB(160, 225, 255) -- hielo: celeste claro, distinto del cobalto arcano
local FROST = Color3.fromRGB(90, 175, 245)
local FEL = Color3.fromRGB(175, 255, 50) -- verde ácido, distinto de la curación
local VENOM = Color3.fromRGB(200, 240, 40)
local BRUTE = Color3.fromRGB(255, 130, 90)
local ROCK = Color3.fromRGB(165, 140, 115)
-- Morado de las raíces negras del Bosque Sombrío (tótems, espinas, estandarte).
local ROOT_GLOW = Color3.fromRGB(170, 100, 230)
local MobAttacks = MobData.Attacks
-- Nube que deja un mob al desaparecer.
local DEATH_PUFF: EffectDef =
	{ Kind = "Burst", Color = Color3.fromRGB(200, 200, 200), Size = 5, Duration = 0.4, Ground = true, Height = 1 }

local Cues: { [string]: Cue } = {
	-- Carga cancelada (esquivar, objetivo perdido): apaga el brillo de la carga.
	CastCancel = { ClearAura = true },

	-- Warrior: dos tajos cruzados y un golpe de arriba hacia abajo.
	-- Su carmesí va en tajos, estelas y brillos; en el suelo usa acero para
	-- no confundirse con las zonas rojas de peligro de los enemigos.
	WarriorCombo1 = {
		Pose = "WarriorSlashRight",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.1, Size = 6, Span = 140, Roll = -15, Sweep = 1 },
		},
		Sound = sound("WarriorCombo1", 0.5, 0.05),
	},
	WarriorCombo2 = {
		Pose = "WarriorSlashLeft",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.1, Size = 6, Span = 140, Roll = 15, Sweep = -1 },
		},
		Sound = sound("WarriorCombo2", 0.5, 0.05),
	},
	WarriorCombo3 = {
		Pose = "WarriorOverhead",
		Effects = {
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.22, Size = 5, Span = 110, Roll = 90, Sweep = 1, Height = 1.2 },
			{ Kind = "Ring", Color = STEEL, Delay = 0.3, Duration = 0.35, Size = 9, Height = -2.8 },
		},
		Sound = sound("WarriorCombo3", 0.65, 0.04),
	},
	-- Warrior con mandoble: los mismos golpes, más amplios, lentos y graves.
	WarriorGreat1 = {
		Pose = "GreatSlashRight",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.18, Size = 8, Span = 160, Roll = -20, Sweep = 1 },
		},
		Sound = sound("WarriorCombo1", 0.6, 0.05, { Pitch = 0.82, Delay = 0.06 }),
	},
	WarriorGreat2 = {
		Pose = "GreatSlashLeft",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.18, Size = 8, Span = 160, Roll = 20, Sweep = -1 },
		},
		Sound = sound("WarriorCombo2", 0.6, 0.05, { Pitch = 0.82, Delay = 0.06 }),
	},
	WarriorGreat3 = {
		Pose = "GreatOverhead",
		Effects = {
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.3, Size = 7, Span = 130, Roll = 90, Sweep = 1, Height = 1.2 },
			{ Kind = "Ring", Color = STEEL, Delay = 0.38, Duration = 0.4, Size = 12, Height = -2.8 },
		},
		Sound = sound("WarriorCombo3", 0.75, 0.04, { Pitch = 0.85, Delay = 0.08 }),
	},
	-- Warrior con dos armas: tajos cortos, rápidos y más agudos; el último, cruzado.
	WarriorDual1 = {
		Pose = "DualSlashRight",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.08, Size = 5.5, Span = 120, Roll = -20, Sweep = 1 },
		},
		Sound = sound("WarriorCombo1", 0.45, 0.06, { Pitch = 1.15 }),
	},
	WarriorDual2 = {
		Pose = "DualSlashLeft",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.08, Size = 5.5, Span = 120, Roll = 20, Sweep = -1 },
		},
		Sound = sound("WarriorCombo2", 0.45, 0.06, { Pitch = 1.15 }),
	},
	WarriorDual3 = {
		Pose = "DualBackhand",
		Effects = {
			{ Kind = "Slash", Color = STEEL, Delay = 0.08, Size = 5.5, Span = 120, Roll = 10, Sweep = -1 },
		},
		Sound = sound("WarriorCombo1", 0.45, 0.06, { Pitch = 1.25 }),
	},
	WarriorDual4 = {
		Pose = "DualCross",
		Effects = {
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.16, Size = 6, Span = 130, Roll = -35, Sweep = 1 },
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.16, Size = 6, Span = 130, Roll = 35, Sweep = -1 },
		},
		Sound = sound("WarriorCombo3", 0.6, 0.05, { Pitch = 1.1 }),
	},
	Cleave = {
		Pose = "WarriorCleave",
		Effects = {
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.14, Size = 8.5, Span = 200, Roll = 0, Sweep = 1 },
		},
		Sound = sound("Cleave", 0.7, 0.04),
	},
	BattleShout = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Ring", Color = STEEL, Delay = 0.15, Duration = 0.5, Size = 22, Height = -2.8 },
			{ Kind = "Ring", Color = STEEL, Delay = 0.3, Duration = 0.5, Size = 14, Height = -2.8 },
			{ Kind = "Aura", Color = CRIMSON, Delay = 0.15, Duration = Actives.BattleShout.Duration },
		},
		Sound = sound("BattleShout", 0.7),
	},
	Charge = {
		Pose = "WarriorCharge",
		Effects = {
			{ Kind = "Trail", Color = CRIMSON, Duration = 0.4 },
		},
		Sound = sound("Charge", 0.6),
	},

	-- Warrior de Armas: golpes pesados de arriba hacia abajo.
	MortalStrike = {
		Pose = "WarriorOverhead",
		Speed = 0.85,
		Effects = {
			{
				Kind = "Slash",
				Color = CRIMSON,
				Delay = 0.3,
				Size = 6.5,
				Span = 120,
				Roll = 90,
				Sweep = 1,
				Height = 1.2,
			},
			{ Kind = "Ring", Color = STEEL, Delay = 0.35, Duration = 0.4, Size = 11, Height = -2.8 },
		},
		Sound = sound("MortalStrike", 0.75, 0.04, { Delay = 0.3 }),
	},
	Execute = {
		Pose = "WarriorOverhead",
		Effects = {
			{
				Kind = "Slash",
				Color = CRIMSON,
				Delay = 0.25,
				Size = 7,
				Span = 140,
				Roll = 75,
				Sweep = -1,
				Height = 1.2,
			},
			{ Kind = "Spark", Color = CRIMSON, Delay = 0.3, Size = 1.6, AtTarget = true },
		},
		Sound = sound("Execute", 0.75, 0.04, { Delay = 0.25 }),
	},
	Avatar = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Column", Color = CRIMSON, Duration = 0.5, Size = 22 },
			{ Kind = "Ring", Color = STEEL, Delay = 0.15, Duration = 0.6, Size = 26, Height = -2.8 },
			{ Kind = "Aura", Color = CRIMSON, Delay = 0.15, Duration = Actives.Avatar.Duration },
		},
		Sound = sound("Avatar", 0.85),
	},

	-- Warrior de Furia: tajos rápidos y salto.
	Bloodthirst = {
		Pose = "WarriorSlashLeft",
		Speed = 1.2,
		Effects = {
			{ Kind = "Slash", Color = CRIMSON, Delay = 0.1, Size = 6, Span = 150, Roll = 20, Sweep = -1 },
			{ Kind = "Spark", Color = HEAL, Delay = 0.25, Size = 0.8 },
		},
		Sound = sound("Bloodthirst", 0.65, 0.05),
	},
	Recklessness = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Burst", Color = CRIMSON, Duration = 0.35, Size = 9 },
			{ Kind = "Aura", Color = EMBER, Delay = 0.1, Duration = Actives.Recklessness.Duration },
		},
		Sound = sound("Recklessness", 0.7),
	},
	HeroicLeap = {
		Pose = "WarriorOverhead",
		Effects = {
			{ Kind = "Trail", Color = CRIMSON, Duration = 0.6 },
			{
				Kind = "Ring",
				Color = STEEL,
				Delay = 0.45,
				Duration = 0.45,
				Size = (Actives.HeroicLeap.Radius :: number) * 2,
				Height = -2.8,
				AtTarget = true,
			},
		},
		Sound = sound("HeroicLeap", 0.75, 0, { Delay = 0.4, AtTarget = true }),
	},
	Massacre = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Burst", Color = CRIMSON, Duration = 0.45, Size = 14 },
			{ Kind = "Ring", Color = STEEL, Delay = 0.1, Duration = 0.5, Size = 20, Height = -2.8 },
			{ Kind = "Aura", Color = CRIMSON, Delay = 0.1, Duration = Actives.Massacre.Duration },
		},
		Sound = sound("Massacre", 0.85),
	},

	-- Warrior Guardián: golpe de escudo, grito que provoca y defensa.
	ShieldSlam = {
		Pose = "PaladinSlam",
		Effects = {
			{ Kind = "Burst", Color = STEEL, Delay = 0.22, Duration = 0.25, Size = 4, AtTarget = true },
			{ Kind = "Spark", Color = CRIMSON, Delay = 0.25, Size = 1.2, AtTarget = true },
		},
		Sound = sound("ShieldSlam", 0.7, 0.05, { Delay = 0.2 }),
	},
	Taunt = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Ring", Color = CRIMSON, Delay = 0.1, Duration = 0.45, Size = 10, Height = -2.8 },
			{ Kind = "Spark", Color = CRIMSON, Delay = 0.2, Size = 1.4, AtTarget = true },
		},
		Sound = sound("Taunt", 0.7, 0.04),
	},
	ShieldWall = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Burst", Color = STEEL, Duration = 0.35, Size = 8 },
			{ Kind = "Aura", Color = STEEL, Delay = 0.1, Duration = Actives.ShieldWall.Duration },
		},
		Sound = sound("ShieldWall", 0.7),
	},
	Bastion = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Column", Color = STEEL, Duration = 0.5, Size = 20 },
			{
				Kind = "Ring",
				Color = STEEL,
				Delay = 0.2,
				Duration = 0.7,
				Size = (Actives.Bastion.Radius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Aura", Color = STEEL, Delay = 0.2, Duration = Actives.Bastion.Duration },
		},
		Sound = sound("Bastion", 0.8),
	},

	-- Paladín: maza pesada y luz bronce.
	PaladinCombo1 = {
		Pose = "PaladinSwing",
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.13, Size = 5.5, Span = 130, Roll = -25, Sweep = 1 },
		},
		Sound = sound("PaladinSwing", 0.55, 0.05),
	},
	PaladinCombo2 = {
		Pose = "WarriorOverhead",
		Speed = 0.95,
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.23, Size = 5, Span = 100, Roll = 90, Sweep = 1, Height = 1.2 },
			{ Kind = "Ring", Color = BRONZE, Delay = 0.32, Duration = 0.4, Size = 10, Height = -2.8 },
		},
		Sound = sound("PaladinSmash", 0.65, 0.04),
	},
	-- Paladín con martillo de dos manos: más amplio, lento y grave.
	PaladinHammer1 = {
		Pose = "HammerSwing",
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.24, Size = 7.5, Span = 150, Roll = -25, Sweep = 1 },
		},
		Sound = sound("PaladinSwing", 0.65, 0.05, { Pitch = 0.82, Delay = 0.1 }),
	},
	PaladinHammer2 = {
		Pose = "HammerSmash",
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.34, Size = 7, Span = 130, Roll = 90, Sweep = 1, Height = 1.2 },
			{ Kind = "Ring", Color = BRONZE, Delay = 0.44, Duration = 0.45, Size = 13, Height = -2.8 },
		},
		Sound = sound("PaladinSmash", 0.75, 0.04, { Pitch = 0.85, Delay = 0.12 }),
	},
	HolyStrike = {
		Pose = "WarriorOverhead",
		Speed = 0.9,
		Effects = {
			{ Kind = "Aura", Color = BRONZE, Duration = 0.5 },
			{
				Kind = "Column",
				Color = BRONZE,
				Delay = 0.28,
				Duration = 0.45,
				Size = 14,
				AtTarget = true,
				Ground = true,
			},
			{ Kind = "Ring", Color = BRONZE, Delay = 0.32, Duration = 0.4, Size = 10, AtTarget = true, Ground = true },
		},
		Sound = sound("HolyStrike", 0.7, 0.03),
	},
	Consecration = {
		Pose = "PaladinSlam",
		Effects = {
			{ Kind = "Ring", Color = BRONZE, Delay = 0.3, Duration = 0.45, Size = 22, Height = -2.8 },
			{
				Kind = "Field",
				Color = BRONZE,
				Delay = 0.3,
				Duration = (Actives.Consecration.Ticks :: number) * (Actives.Consecration.Interval :: number),
				Size = (Actives.Consecration.Radius :: number) * 2,
				Ground = true,
			},
		},
		Sound = sound("Consecration", 0.6),
	},
	HealingLight = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = HEAL, Delay = 0.35, Duration = 0.7, Size = 16, Ground = true },
			{ Kind = "Aura", Color = HEAL, Delay = 0.35, Duration = 1.2 },
			{ Kind = "Ring", Color = HEAL, Delay = 0.4, Duration = 0.6, Size = 14, Height = -2.8 },
		},
		Sound = sound("HealingLight", 0.6),
	},

	-- Paladín de Protección: escudo que vuela, juicio desde arriba y auras.
	HolyShield = {
		Pose = "CastPush",
		Projectile = {
			Shape = "Orb",
			Color = BRONZE,
			Size = 1.6,
			Speed = Actives.HolyShield.Speed :: number,
			Delay = Actives.HolyShield.Delay,
			From = "LeftHand",
			Impact = { Effects = { { Kind = "Burst", Color = HOLY, Duration = 0.3, Size = 5 } } },
		},
		Sound = sound("HolyShield", 0.65, 0.05),
	},
	Judgment = {
		Pose = "CastRight",
		Effects = {
			{ Kind = "Column", Color = HOLY, Delay = 0.22, Duration = 0.45, Size = 14, AtTarget = true, Ground = true },
			{ Kind = "Spark", Color = BRONZE, Delay = 0.25, Size = 1.3, AtTarget = true },
		},
		Sound = sound("Judgment", 0.65, 0.04),
	},
	DevotionAura = {
		Pose = "WarriorShout",
		Effects = {
			{
				Kind = "Ring",
				Color = BRONZE,
				Delay = 0.15,
				Duration = 0.6,
				Size = (Actives.DevotionAura.Radius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Aura", Color = BRONZE, Delay = 0.15, Duration = Actives.DevotionAura.Duration },
		},
		Sound = sound("DevotionAura", 0.65),
	},
	DivineDefender = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Column", Color = HOLY, Duration = 0.5, Size = 22 },
			{
				Kind = "Ring",
				Color = BRONZE,
				Delay = 0.1,
				Duration = 0.6,
				Size = (Actives.DivineDefender.TauntRadius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Burst", Color = HOLY, Delay = 0.1, Duration = 0.4, Size = 8 },
			{ Kind = "Aura", Color = HOLY, Delay = 0.1, Duration = Actives.DivineDefender.Duration },
		},
		Sound = sound("DivineDefender", 0.85),
	},

	-- Paladín Sagrado: luz verde menta de curación con detalles bronce.
	HolyLightCharge = {
		Pose = "CastChannel",
		Effects = { { Kind = "Aura", Color = HEAL, Duration = Actives.HolyLight.CastTime } },
	},
	HolyLight = {
		Pose = "CastRaise",
		ClearAura = true,
		Effects = {
			{ Kind = "Column", Color = HEAL, Duration = 0.5, Size = 12, Ground = true },
			{ Kind = "Ring", Color = BRONZE, Delay = 0.05, Duration = 0.45, Size = 10, Height = -2.8 },
		},
		Sound = sound("HolyLight", 0.6, 0.04),
	},
	BeaconOfLight = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = HOLY, Duration = 0.6, Size = 18, Ground = true },
			{ Kind = "Aura", Color = HOLY, Delay = 0.1, Duration = Actives.BeaconOfLight.Duration },
		},
		Sound = sound("BeaconOfLight", 0.6),
	},
	LayOnHands = {
		Pose = "CastPush",
		Effects = {
			{ Kind = "Burst", Color = HEAL, Delay = 0.15, Duration = 0.5, Size = 9 },
			{ Kind = "Column", Color = HEAL, Delay = 0.15, Duration = 0.7, Size = 18, Ground = true },
		},
		Sound = sound("LayOnHands", 0.7),
	},
	Dawn = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = HOLY, Delay = 0.2, Duration = 0.8, Size = 26, Ground = true },
			{
				Kind = "Ring",
				Color = HEAL,
				Delay = 0.3,
				Duration = 0.8,
				Size = (Actives.Dawn.Radius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Aura", Color = HEAL, Delay = 0.3, Duration = 1.5 },
		},
		Sound = sound("Dawn", 0.85),
	},

	-- Paladín de Castigo: golpes sagrados, giro y martillo que vuela.
	Verdict = {
		Pose = "WarriorOverhead",
		Speed = 0.9,
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.26, Size = 6, Span = 120, Roll = 90, Sweep = 1, Height = 1.2 },
			{ Kind = "Column", Color = HOLY, Delay = 0.3, Duration = 0.35, Size = 10, AtTarget = true, Ground = true },
		},
		Sound = sound("Verdict", 0.7, 0.04, { Delay = 0.25 }),
	},
	DivineStorm = {
		Pose = "WarriorCleave",
		Effects = {
			{ Kind = "Slash", Color = BRONZE, Delay = 0.1, Size = 8, Span = 360, Roll = 0, Sweep = 1 },
			{
				Kind = "Ring",
				Color = HOLY,
				Delay = 0.2,
				Duration = 0.45,
				Size = (Actives.DivineStorm.Radius :: number) * 2,
				Height = -2.8,
			},
		},
		Sound = sound("DivineStorm", 0.7, 0.04),
	},
	HammerOfWrath = {
		Pose = "CastOverhead",
		Projectile = {
			Shape = "Orb",
			Color = HOLY,
			Size = 1.4,
			Speed = Actives.HammerOfWrath.Speed :: number,
			Delay = Actives.HammerOfWrath.Delay,
			Impact = {
				Effects = {
					{ Kind = "Burst", Color = BRONZE, Duration = 0.35, Size = 6 },
					{ Kind = "Spark", Color = HOLY, Size = 1.4 },
				},
			},
		},
		Sound = sound("HammerOfWrath", 0.7, 0.04),
	},
	AvengingWrath = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Column", Color = HOLY, Duration = 0.5, Size = 22 },
			{ Kind = "Burst", Color = BRONZE, Delay = 0.1, Duration = 0.45, Size = 12 },
			{ Kind = "Wings", Color = HOLY, Delay = 0.1, Duration = Actives.AvengingWrath.Duration, Size = 4.5 },
			{ Kind = "Aura", Color = BRONZE, Delay = 0.1, Duration = Actives.AvengingWrath.Duration },
		},
		Sound = sound("AvengingWrath", 0.85),
	},

	-- Ranger: arco, flechas mostaza.
	RangerShot = {
		Pose = "BowShot",
		Projectile = {
			Shape = "Arrow",
			Color = STEEL,
			Size = 1,
			Speed = Basics.RangerShot.Speed :: number,
			From = "LeftHand",
		},
		Sound = sound("RangerShot", 0.45, 0.06),
	},
	CrossbowShot = {
		Pose = "CrossbowShot",
		Projectile = {
			Shape = "Arrow",
			Color = STEEL,
			Size = 1.2,
			Speed = Basics.CrossbowShot.Speed :: number,
			From = "LeftHand",
		},
		Sound = sound("RangerShot", 0.55, 0.06, { Pitch = 0.8 }),
	},
	PowerShot = {
		Pose = "BowPower",
		Effects = {
			{ Kind = "Aura", Color = MUSTARD, Duration = 0.6 },
		},
		Projectile = {
			Shape = "Arrow",
			Color = MUSTARD,
			Size = 1.8,
			Speed = Actives.PowerShot.Speed :: number,
			Delay = Actives.PowerShot.Delay,
			From = "LeftHand",
		},
		Sound = sound("PowerShot", 0.65, 0.03, { Delay = 0.38 }),
	},
	ArrowRain = {
		Pose = "BowSky",
		Effects = {
			{
				Kind = "Ring",
				Color = MUSTARD,
				Duration = 0.8,
				Size = (Actives.ArrowRain.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Rain",
				Color = MUSTARD,
				Delay = (Actives.ArrowRain.Delay :: number) - 0.25,
				Duration = (Actives.ArrowRain.Ticks :: number) * (Actives.ArrowRain.Interval :: number) + 0.2,
				Size = (Actives.ArrowRain.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("ArrowRain", 0.6),
	},
	Disengage = {
		Pose = "LeapBack",
		Effects = {
			{ Kind = "Trail", Color = MUSTARD, Duration = Actives.Disengage.Duration },
			{ Kind = "Ring", Color = MUSTARD, Duration = 0.35, Size = 8, Height = -2.8 },
		},
		Sound = sound("Disengage", 0.5, 0.05),
	},

	-- Ranger Tirador: flechas tensadas, críticos y una tormenta de flechas.
	AimedShotCharge = {
		Pose = "BowPower",
		Effects = { { Kind = "Aura", Color = MUSTARD, Duration = Actives.AimedShot.CastTime } },
	},
	AimedShot = {
		Pose = "BowShot",
		ClearAura = true,
		Projectile = {
			Shape = "Arrow",
			Color = MUSTARD,
			Size = 2.2,
			Speed = Actives.AimedShot.Speed :: number,
			Delay = Actives.AimedShot.Delay,
			From = "LeftHand",
			Impact = { Effects = { { Kind = "Spark", Color = MUSTARD, Size = 1.6 } } },
		},
		Sound = sound("AimedShot", 0.7, 0.03),
	},
	RapidFire = {
		Pose = "BowShot",
		Speed = 1.6,
		Effects = { { Kind = "Aura", Color = MUSTARD, Duration = 1.3 } },
		Sound = sound("RapidFire", 0.6, 0.03),
	},
	RapidFireArrow = {
		Pose = "BowShot",
		Speed = 2,
		Projectile = {
			Shape = "Arrow",
			Color = STEEL,
			Size = 1,
			Speed = Actives.RapidFire.Speed :: number,
			From = "LeftHand",
		},
	},
	Trueshot = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Column", Color = MUSTARD, Duration = 0.5, Size = 16, Ground = true },
			{ Kind = "Ring", Color = MUSTARD, Delay = 0.05, Duration = 0.45, Size = 10, Height = -2.8 },
			{ Kind = "Aura", Color = MUSTARD, Delay = 0.1, Duration = Actives.Trueshot.Duration },
		},
		Sound = sound("Trueshot", 0.7),
	},
	ArrowStorm = {
		Pose = "BowSky",
		Effects = {
			{
				Kind = "Ring",
				Color = MUSTARD,
				Duration = 0.8,
				Size = (Actives.ArrowStorm.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Rain",
				Color = MUSTARD,
				Delay = (Actives.ArrowStorm.Delay :: number) - 0.25,
				Duration = (Actives.ArrowStorm.Ticks :: number) * (Actives.ArrowStorm.Interval :: number) + 0.2,
				Size = (Actives.ArrowStorm.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("ArrowStorm", 0.85),
	},

	-- Ranger de Bestias: la bestia compañera y su manada.
	CallBeastCharge = {
		Pose = "CastChannel",
		Effects = { { Kind = "Aura", Color = WOOD_LIGHT, Duration = Actives.CallBeast.CastTime } },
	},
	CallBeast = {
		Pose = "CastRaise",
		ClearAura = true,
		Effects = {
			-- En el jugador: la bestia aparece a su lado (el cliente no la ve hasta que llega).
			{ Kind = "Burst", Color = WOOD_LIGHT, Duration = 0.45, Size = 8 },
			{ Kind = "Ring", Color = MUSTARD, Duration = 0.5, Size = 10, Height = -2.8 },
		},
		Sound = sound("CallBeast", 0.75),
	},
	-- Cada mordida (la manda el servidor): la chispa sale en el enemigo.
	BeastBite = {
		Effects = { { Kind = "Spark", Color = WOOD_LIGHT, Size = 1.1, AtTarget = true } },
		Sound = sound("WolfBite", 0.45, 0.08, { AtTarget = true, Pitch = 1.1 }),
	},
	-- Furia salvaje sobre la bestia (el objetivo de la señal es la bestia).
	BeastEmpower = {
		Effects = {
			{ Kind = "Aura", Color = MUSTARD, Duration = Actives.BestialWrath.Duration, AtTarget = true },
		},
	},
	BestialWrath = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Burst", Color = MUSTARD, Delay = 0.1, Duration = 0.4, Size = 9 },
			{ Kind = "Aura", Color = MUSTARD, Delay = 0.1, Duration = Actives.BestialWrath.Duration },
		},
		Sound = sound("BestialWrath", 0.8),
	},
	KillCommand = {
		Pose = "CastPush",
		Effects = {
			{ Kind = "Burst", Color = WOOD_LIGHT, Delay = 0.2, Duration = 0.35, Size = 7, AtTarget = true },
			{ Kind = "Spark", Color = MUSTARD, Delay = 0.25, Size = 1.6, AtTarget = true },
		},
		Sound = sound("KillCommand", 0.75, 0.04),
	},
	Stampede = {
		Pose = "WarriorShout",
		Effects = {
			{
				Kind = "Ring",
				Color = MUSTARD,
				Duration = 0.6,
				Size = (Actives.Stampede.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Stampede",
				Color = WOOD_LIGHT,
				Delay = (Actives.Stampede.Delay :: number) - 0.2,
				Duration = (Actives.Stampede.Ticks :: number) * (Actives.Stampede.Interval :: number),
				Size = (Actives.Stampede.Radius :: number) * 2,
				Count = Actives.Stampede.Ticks,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("Stampede", 0.85),
	},

	-- Ranger Trampero: hielo, veneno y cuerda.
	FrostTrap = {
		Pose = "CastRight",
		Projectile = {
			Shape = "Orb",
			Color = ICE,
			Size = 0.8,
			Speed = 60,
			From = "RightHand",
		},
	},
	FrostTrapBurst = {
		Effects = {
			{
				Kind = "Burst",
				Color = ICE,
				Duration = 0.4,
				Size = (Actives.FrostTrap.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
				Height = 1,
			},
			{
				Kind = "Ring",
				Color = ICE,
				Duration = 0.45,
				Size = (Actives.FrostTrap.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("FrostTrap", 0.75, 0.04, { AtTarget = true }),
	},
	PoisonBomb = {
		Pose = "CastRight",
		Projectile = {
			Shape = "Orb",
			Color = VENOM,
			Size = 1,
			Speed = 60,
			Delay = 0.1,
			From = "RightHand",
		},
		Effects = {
			{
				Kind = "Field",
				Color = VENOM,
				Delay = Actives.PoisonBomb.Delay,
				Duration = (Actives.PoisonBomb.Ticks :: number) * (Actives.PoisonBomb.Interval :: number),
				Size = (Actives.PoisonBomb.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Burst",
				Color = VENOM,
				Delay = Actives.PoisonBomb.Delay,
				Duration = 0.4,
				Size = 7,
				AtTarget = true,
			},
		},
		Sound = sound("PoisonBomb", 0.7, 0.04, { Delay = 0.3 }),
	},
	Net = {
		Pose = "CastPush",
		Projectile = {
			Shape = "Orb",
			Color = WOOD_LIGHT,
			Size = 1.2,
			Speed = Actives.Net.Speed :: number,
			Delay = Actives.Net.Delay,
			From = "RightHand",
			Impact = { Effects = { { Kind = "Ring", Color = WOOD_LIGHT, Duration = 0.4, Size = 7, Height = 0 } } },
		},
		Sound = sound("Net", 0.65, 0.05),
	},
	Minefield = {
		Pose = "CastPush",
		Effects = {
			{
				Kind = "Ring",
				Color = EMBER,
				Duration = 0.6,
				Size = (Actives.Minefield.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Mines",
				Color = EMBER,
				Delay = Actives.Minefield.Delay,
				Duration = (Actives.Minefield.Ticks :: number) * (Actives.Minefield.Interval :: number),
				Size = (Actives.Minefield.Radius :: number) * 2,
				Count = 10,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("Minefield", 0.85, 0, { Delay = 0.4 }),
	},

	-- Mage: arcano cobalto y fuego.
	MagicBolt = {
		Pose = "CastRight",
		Projectile = { Shape = "Orb", Color = COBALT, Size = 0.7, Speed = Basics.MagicBolt.Speed :: number },
		Sound = sound("MagicBolt", 0.45, 0.06),
	},
	ArcaneOrb = {
		Pose = "CastPush",
		Projectile = {
			Shape = "Orb",
			Color = COBALT,
			Size = 2.6,
			Speed = Actives.ArcaneOrb.Speed :: number,
			Delay = Actives.ArcaneOrb.Delay,
			Distance = Actives.ArcaneOrb.Range,
		},
		Sound = sound("ArcaneOrb", 0.6),
	},
	BlinkOut = {
		Effects = { { Kind = "Burst", Color = COBALT, Duration = 0.3, Size = 6 } },
	},
	Blink = {
		Effects = {
			{ Kind = "Burst", Color = COBALT, Duration = 0.35, Size = 7 },
			{ Kind = "Aura", Color = COBALT, Duration = 0.4 },
		},
		Sound = sound("Blink", 0.55, 0.04),
	},
	Fireball = {
		Pose = "CastOverhead",
		Projectile = {
			Shape = "Orb",
			Color = FIRE,
			Size = 1.5,
			Speed = Actives.Fireball.Speed :: number,
			Delay = Actives.Fireball.Delay,
			Impact = {
				Effects = {
					{ Kind = "Burst", Color = FIRE, Duration = 0.4, Size = (Actives.Fireball.Radius :: number) * 2 },
					{ Kind = "Ring", Color = EMBER, Duration = 0.4, Size = 12, Ground = true },
				},
				Sound = sound("FireballExplosion", 0.65, 0.05),
			},
		},
		Sound = sound("FireballCast", 0.55, 0.04),
	},

	-- Rango 5 de la Bola de fuego: el suelo arde donde explota.
	BurningGround = {
		Effects = {
			{
				Kind = "Field",
				Color = FIRE,
				Duration = (function()
					local ground = (Actives.Fireball.Rank5 :: any).Ground
					return ground.Ticks * ground.Interval
				end)(),
				Size = ((Actives.Fireball.Rank5 :: any).Ground.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
	},
	ManaBarrier = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Burst", Color = COBALT, Duration = 0.4, Size = 8 },
			{ Kind = "Aura", Color = COBALT, Duration = Actives.ManaBarrier.Duration },
		},
		Sound = sound("ManaBarrier", 0.6),
	},
	FlameWall = {
		Pose = "CastPush",
		Effects = {
			{
				Kind = "Wall",
				Color = FIRE,
				Duration = Actives.FlameWall.Duration,
				Length = Actives.FlameWall.Length,
				Forward = Actives.FlameWall.Forward,
				Size = 6,
				Ground = true,
			},
		},
		Sound = sound("FlameWall", 0.7),
	},
	Phoenix = {
		Pose = "PhoenixFlight",
		Effects = {
			{ Kind = "Trail", Color = FIRE, Duration = Actives.Phoenix.FlightTime },
			{ Kind = "Column", Color = FIRE, Duration = 0.5, Size = 24 },
			{ Kind = "Burst", Color = EMBER, Delay = 0.2, Duration = 0.6, Size = 16 },
			{ Kind = "Aura", Color = FIRE, Duration = Actives.Phoenix.Duration },
		},
		Sound = sound("Phoenix", 0.8),
	},
	-- Fénix revive al jugador: renace entre llamas.
	PhoenixRebirth = {
		Effects = {
			{ Kind = "Column", Color = EMBER, Duration = 0.6, Size = 30 },
			{ Kind = "Burst", Color = FIRE, Duration = 0.7, Size = 20 },
			{ Kind = "Ring", Color = FIRE, Duration = 0.6, Size = 22, Height = -2.8 },
		},
		Sound = sound("PhoenixRebirth", 0.85),
	},

	-- Mage de Escarcha: hielo celeste.
	IceLance = {
		Pose = "CastRight",
		Projectile = {
			Shape = "Arrow",
			Color = ICE,
			Size = 1.2,
			Speed = Actives.IceLance.Speed :: number,
			Delay = Actives.IceLance.Delay,
			Impact = { Effects = { { Kind = "Burst", Color = ICE, Duration = 0.25, Size = 4 } } },
		},
		Sound = sound("IceLance", 0.55, 0.06),
	},
	FrostNova = {
		Pose = "CastRaise",
		Effects = {
			{
				Kind = "Ring",
				Color = ICE,
				Duration = 0.5,
				Size = (Actives.FrostNova.Radius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Burst", Color = FROST, Duration = 0.4, Size = (Actives.FrostNova.Radius :: number) * 2 },
		},
		Sound = sound("FrostNova", 0.7),
	},
	Blizzard = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Field",
				Color = ICE,
				Duration = Actives.Blizzard.Channel :: number,
				Size = (Actives.Blizzard.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Rain",
				Color = ICE,
				Delay = Actives.Blizzard.Delay,
				Duration = Actives.Blizzard.Channel :: number,
				Size = (Actives.Blizzard.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("Blizzard", 0.7),
	},
	-- Brillo mientras canaliza la Ventisca.
	BlizzardChannel = {
		Effects = { { Kind = "Aura", Color = ICE, Duration = Actives.Blizzard.Channel :: number } },
	},
	IceAge = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = ICE, Duration = 0.5, Size = 24 },
			{
				Kind = "Ring",
				Color = ICE,
				Delay = 0.3,
				Duration = 0.7,
				Size = (Actives.IceAge.Radius :: number) * 2,
				Height = -2.8,
			},
			{ Kind = "Burst", Color = FROST, Delay = 0.3, Duration = 0.6, Size = 30 },
		},
		Sound = sound("IceAge", 0.85),
	},

	-- Mage Arcano: cobalto.
	ArcaneBlast = {
		Pose = "CastPush",
		Projectile = {
			Shape = "Orb",
			Color = COBALT,
			Size = 1.6,
			Speed = Actives.ArcaneBlast.Speed :: number,
			Delay = Actives.ArcaneBlast.Delay,
			Impact = { Effects = { { Kind = "Burst", Color = COBALT, Duration = 0.3, Size = 6 } } },
		},
		Sound = sound("ArcaneBlast", 0.6, 0.05),
	},
	ArcaneBlastCharge = {
		Effects = { { Kind = "Aura", Color = COBALT, Duration = (Actives.ArcaneBlast.CastTime :: number) + 0.2 } },
	},
	-- Al empezar los Misiles solo la pose: cada misil es su propia señal.
	ArcaneMissiles = { Pose = "CastRight" },
	ArcaneMissilesChannel = {
		Effects = { { Kind = "Aura", Color = COBALT, Duration = Actives.ArcaneMissiles.Channel :: number } },
	},
	ArcaneMissile = {
		Projectile = { Shape = "Orb", Color = COBALT, Size = 0.8, Speed = Actives.ArcaneMissiles.Speed :: number },
		Sound = sound("ArcaneMissile", 0.35, 0.1),
	},
	ArcanePower = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Burst", Color = COBALT, Duration = 0.4, Size = 10 },
			{ Kind = "Aura", Color = COBALT, Duration = Actives.ArcanePower.Duration },
		},
		Sound = sound("ArcanePower", 0.7),
	},
	Singularity = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Field",
				Color = COBALT,
				Duration = (Actives.Singularity.Delay :: number)
					+ (Actives.Singularity.Ticks :: number) * (Actives.Singularity.Interval :: number),
				Size = (Actives.Singularity.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{ Kind = "Burst", Color = COBALT, Delay = 0.3, Duration = 1.8, Size = 8, AtTarget = true },
		},
		Sound = sound("Singularity", 0.8),
	},

	-- Carga de la Bola de fuego: brillo de fuego que dura toda la carga.
	FireballCharge = {
		Effects = {
			{ Kind = "Aura", Color = FIRE, Duration = (Actives.Fireball.CastTime :: number) + 0.2 },
		},
	},

	-- Sacerdote: luz blanca y curación verde.
	LightRay = {
		Pose = "CastRight",
		Effects = {
			{ Kind = "Beam", Color = LIGHT, Delay = 0.08, Duration = 0.25, From = "RightHand", AtTarget = true },
		},
		Sound = sound("LightRay", 0.45, 0.06),
	},
	Smite = {
		Pose = "CastOverhead",
		Effects = {
			{ Kind = "Column", Color = LIGHT, Delay = 0.3, Duration = 0.5, Size = 18, AtTarget = true, Ground = true },
			{ Kind = "Burst", Color = HOLY, Delay = 0.35, Duration = 0.35, Size = 6, AtTarget = true },
		},
		Sound = sound("Smite", 0.65, 0.04, { Delay = 0.25, AtTarget = true }),
	},
	PriestHeal = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = HEAL, Delay = 0.4, Duration = 0.7, Size = 16, Ground = true },
			{ Kind = "Aura", Color = HEAL, Delay = 0.4, Duration = 1.2 },
			{ Kind = "Ring", Color = HEAL, Delay = 0.45, Duration = 0.6, Size = 14, Height = -2.8 },
		},
		Sound = sound("PriestHeal", 0.6),
	},
	HolyNova = {
		Pose = "CastRaise",
		Speed = 1.4,
		Effects = {
			{
				Kind = "Burst",
				Color = LIGHT,
				Delay = 0.28,
				Duration = 0.4,
				Size = (Actives.HolyNova.Radius :: number) * 2,
			},
			{
				Kind = "Ring",
				Color = HOLY,
				Delay = 0.3,
				Duration = 0.45,
				Size = (Actives.HolyNova.Radius :: number) * 2 + 2,
				Height = -2.8,
			},
		},
		Sound = sound("HolyNova", 0.65, 0.03, { Delay = 0.22 }),
	},

	-- Sacerdote de Luz: curación verde sobre el aliado y luz blanca.
	-- El objetivo de las curaciones de una persona es el aliado curado.
	Renew = {
		Pose = "CastRight",
		Effects = {
			{ Kind = "Ring", Color = HEAL, Delay = 0.1, Duration = 0.5, Size = 7, AtTarget = true, Ground = true },
			{ Kind = "Aura", Color = HEAL, Delay = 0.1, Duration = 6, AtTarget = true },
		},
		Sound = sound("Renew", 0.55, 0.04, { AtTarget = true }),
	},
	-- Renovar que deja la Plegaria (lo manda el servidor sobre cada aliado).
	RenewTick = {
		Effects = { { Kind = "Aura", Color = HEAL, Duration = 6, AtTarget = true } },
	},
	CircleOfHealingCharge = {
		Pose = "CastChannel",
		Effects = { { Kind = "Aura", Color = LIGHT, Duration = Actives.CircleOfHealing.CastTime } },
	},
	CircleOfHealing = {
		Pose = "CastRaise",
		ClearAura = true,
		Effects = {
			{
				Kind = "Ring",
				Color = HEAL,
				Duration = 0.7,
				Size = (Actives.CircleOfHealing.Radius :: number) * 2,
				Ground = true,
			},
			{ Kind = "Column", Color = LIGHT, Duration = 0.6, Size = 18, Ground = true },
			{ Kind = "Aura", Color = HEAL, Delay = 0.1, Duration = 1.2 },
		},
		Sound = sound("CircleOfHealing", 0.7),
	},
	HolyWord = {
		Pose = "CastOverhead",
		Effects = {
			{ Kind = "Column", Color = LIGHT, Delay = 0.1, Duration = 0.6, Size = 20, AtTarget = true, Ground = true },
			{ Kind = "Burst", Color = HEAL, Delay = 0.15, Duration = 0.45, Size = 7, AtTarget = true },
		},
		Sound = sound("HolyWord", 0.7, 0.03, { AtTarget = true }),
	},

	-- Sacerdote de Disciplina: escudos azul cielo y luz que cura al golpear.
	LightShield = {
		Pose = "CastPush",
		Effects = {
			{ Kind = "Burst", Color = DEFENSE, Delay = 0.1, Duration = 0.4, Size = 7, AtTarget = true },
			{ Kind = "Aura", Color = DEFENSE, Delay = 0.1, Duration = Actives.LightShield.Duration, AtTarget = true },
		},
		Sound = sound("LightShield", 0.6, 0.04, { AtTarget = true }),
	},
	Penance = {
		Pose = "CastPush",
		Effects = { { Kind = "Aura", Color = LIGHT, Duration = 1 } },
		Sound = sound("Penance", 0.65, 0.03),
	},
	PenanceBolt = {
		Pose = "CastRight",
		Speed = 1.8,
		Projectile = {
			Shape = "Orb",
			Color = LIGHT,
			Size = 0.9,
			Speed = Actives.Penance.Speed :: number,
			Impact = { Effects = { { Kind = "Spark", Color = HOLY, Size = 1.2 } } },
		},
	},
	Atonement = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Column", Color = HOLY, Duration = 0.5, Size = 16, Ground = true },
			{ Kind = "Aura", Color = HOLY, Delay = 0.1, Duration = Actives.Atonement.Duration },
		},
		Sound = sound("Atonement", 0.7),
	},
	Barrier = {
		Pose = "CastRaise",
		Effects = {
			{
				Kind = "Field",
				Color = DEFENSE,
				Duration = Actives.Barrier.Duration,
				Size = (Actives.Barrier.Radius :: number) * 2,
				Ground = true,
			},
			{
				Kind = "Burst",
				Color = DEFENSE,
				Delay = 0.1,
				Duration = 0.5,
				Size = (Actives.Barrier.Radius :: number) * 2,
			},
		},
		Sound = sound("Barrier", 0.8),
	},

	-- Sacerdote de Sombra: índigo oscuro con un poco de luz blanca.
	ShadowPain = {
		Pose = "CastRight",
		Effects = {
			{
				Kind = "Beam",
				Color = VOID,
				EndColor = LIGHT,
				Delay = 0.1,
				Duration = 0.25,
				From = "RightHand",
				AtTarget = true,
			},
			{ Kind = "Burst", Color = VOID, Delay = 0.2, Duration = 0.35, Size = 5, AtTarget = true },
		},
		Sound = sound("ShadowPain", 0.6, 0.05, { AtTarget = true }),
	},
	MindFlay = { Pose = "CastChannel", Sound = sound("MindFlay", 0.6, 0.03) },
	MindFlayChannel = {
		Effects = { { Kind = "Aura", Color = VOID, Duration = Actives.MindFlay.Channel :: number } },
	},
	MindFlayPulse = {
		Effects = {
			{ Kind = "Beam", Color = VOID, EndColor = LIGHT, Duration = 0.35, From = "RightHand", AtTarget = true },
			{ Kind = "Spark", Color = VOID, Size = 1, AtTarget = true },
		},
	},
	Shadowform = {
		Pose = "WarriorShout",
		Effects = {
			{ Kind = "Burst", Color = VOID, Duration = 0.45, Size = 10 },
			{ Kind = "Aura", Color = VOID, Delay = 0.1, Duration = Actives.Shadowform.Duration },
		},
		Sound = sound("Shadowform", 0.75),
	},
	Void = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Ring",
				Color = VOID,
				Duration = 0.6,
				Size = (Actives.Void.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Burst",
				Color = VOID,
				Delay = Actives.Void.Delay,
				Duration = 1,
				Size = (Actives.Void.Radius :: number) * 2,
				AtTarget = true,
			},
			{
				Kind = "Ring",
				Color = HEAL,
				Delay = Actives.Void.Delay,
				Duration = 0.7,
				Size = (Actives.Void.HealRadius :: number) * 2,
				Ground = true,
			},
		},
		Sound = sound("Void", 0.85, 0, { Delay = 0.3 }),
	},

	-- Brujo: sombra violeta y verde vil.
	ShadowBolt = {
		Pose = "CastRight",
		Projectile = { Shape = "Orb", Color = SHADOW, Size = 0.8, Speed = Basics.ShadowBolt.Speed :: number },
		Sound = sound("ShadowBolt", 0.5, 0.06),
	},
	Corruption = {
		Pose = "CastRight",
		Speed = 0.8,
		Effects = {
			{ Kind = "Burst", Color = SHADOW, Delay = 0.3, Duration = 0.4, Size = 5, AtTarget = true },
			{
				Kind = "Aura",
				Color = SHADOW,
				Delay = 0.3,
				Duration = (Actives.Corruption.Dot :: Abilities.DotDef).Ticks
					* (Actives.Corruption.Dot :: Abilities.DotDef).Interval,
				AtTarget = true,
			},
		},
		Sound = sound("Corruption", 0.55, 0.04),
	},
	DrainLife = {
		Pose = "CastChannel",
		Effects = {
			{
				Kind = "Beam",
				Color = SHADOW,
				EndColor = FEL,
				Delay = 0.15,
				Duration = (Actives.DrainLife.Dot :: Abilities.DotDef).Ticks * (
					Actives.DrainLife.Dot :: Abilities.DotDef
				).Interval + 0.2,
				From = "RightHand",
				AtTarget = true,
			},
			{ Kind = "Aura", Color = FEL, Delay = 0.3, Duration = 2 },
		},
		Sound = sound("DrainLife", 0.55),
	},
	ShadowBlast = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Ring",
				Color = SHADOW,
				Duration = 0.6,
				Size = (Actives.ShadowBlast.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Burst",
				Color = SHADOW,
				Delay = Actives.ShadowBlast.Delay,
				Duration = 0.45,
				Size = (Actives.ShadowBlast.Radius :: number) * 2,
				AtTarget = true,
			},
		},
		Sound = sound(
			"ShadowBlast",
			0.7,
			0.04,
			{ Delay = (Actives.ShadowBlast.Delay :: number) - 0.05, AtTarget = true }
		),
	},

	-- Brujo de Maldiciones: sombra violeta que se queda sobre el enemigo.
	CurseOfWeakness = {
		Pose = "CastPush",
		Effects = {
			{
				Kind = "Beam",
				Color = SHADOW,
				EndColor = SHADOW,
				Delay = 0.1,
				Duration = 0.25,
				From = "RightHand",
				AtTarget = true,
			},
			{ Kind = "Ring", Color = SHADOW, Delay = 0.2, Duration = 0.5, Size = 7, AtTarget = true, Ground = true },
			{
				Kind = "Aura",
				Color = SHADOW,
				Delay = 0.2,
				Duration = (Actives.CurseOfWeakness.Weaken :: Abilities.WeakenDef).Duration,
				AtTarget = true,
			},
		},
		Sound = sound("CurseOfWeakness", 0.6, 0.04, { AtTarget = true }),
	},
	SeedOfCorruption = {
		Pose = "CastRight",
		Effects = {
			{ Kind = "Spark", Color = FEL, Delay = 0.15, Size = 1.2, AtTarget = true },
			{ Kind = "Aura", Color = FEL, Delay = 0.15, Duration = Actives.SeedOfCorruption.Delay, AtTarget = true },
			{
				Kind = "Burst",
				Color = SHADOW,
				Delay = Actives.SeedOfCorruption.Delay,
				Duration = 0.5,
				Size = (Actives.SeedOfCorruption.Radius :: number) * 2,
				AtTarget = true,
			},
			{
				Kind = "Ring",
				Color = FEL,
				Delay = Actives.SeedOfCorruption.Delay,
				Duration = 0.5,
				Size = (Actives.SeedOfCorruption.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sounds = {
			sound("SeedOfCorruption", 0.55, 0.04),
			sound(
				"SeedOfCorruptionBurst",
				0.75,
				0.04,
				{ Delay = (Actives.SeedOfCorruption.Delay :: number) - 0.05, AtTarget = true }
			),
		},
	},
	SoulHarvest = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Burst", Color = SHADOW, Duration = 0.45, Size = 10 },
			{ Kind = "Column", Color = FEL, Duration = 0.5, Size = 14, Ground = true },
			{ Kind = "Aura", Color = SHADOW, Delay = 0.1, Duration = Actives.SoulHarvest.Duration },
		},
		Sound = sound("SoulHarvest", 0.75),
	},
	Plague = {
		Pose = "CastOverhead",
		Effects = (function()
			local def = Actives.Plague
			local size = (def.Radius :: number) * 2
			local list: { EffectDef } = {
				{
					Kind = "Field",
					Color = SHADOW,
					Delay = 0.1,
					Duration = (def.Delay :: number) + (def.Ticks :: number) * (def.Interval :: number),
					Size = size,
					AtTarget = true,
					Ground = true,
				},
			}
			for i = 0, (def.Ticks :: number) - 1 do
				table.insert(list, {
					Kind = "Ring",
					Color = FEL,
					Delay = (def.Delay :: number) + i * (def.Interval :: number),
					Duration = 0.45,
					Size = size,
					AtTarget = true,
					Ground = true,
				})
			end
			return list
		end)(),
		Sound = sound("Plague", 0.85, 0, { Delay = 0.2, AtTarget = true }),
	},

	-- Brujo de Invocación: círculo vil en el suelo al llamar a los demonios.
	SummonCharge = {
		Pose = "CastChannel",
		Effects = {
			{ Kind = "Aura", Color = FEL, Duration = Actives.SummonImp.CastTime },
			{ Kind = "Field", Color = SHADOW, Duration = Actives.SummonImp.CastTime, Size = 8, Ground = true },
		},
	},
	SummonImp = {
		Pose = "CastRaise",
		ClearAura = true,
		Effects = {
			{ Kind = "Burst", Color = FEL, Duration = 0.45, Size = 7 },
			{ Kind = "Ring", Color = SHADOW, Duration = 0.5, Size = 9, Height = -2.8 },
		},
		Sound = sound("SummonImp", 0.75),
	},
	SummonGuardian = {
		Pose = "CastRaise",
		ClearAura = true,
		Effects = {
			{ Kind = "Burst", Color = SHADOW, Duration = 0.5, Size = 9 },
			{ Kind = "Column", Color = FEL, Duration = 0.5, Size = 12, Ground = true },
			{ Kind = "Ring", Color = FEL, Duration = 0.5, Size = 11, Height = -2.8 },
		},
		Sound = sound("SummonGuardian", 0.8),
	},
	-- Ataques de los demonios (el objetivo de la señal es el enemigo).
	ImpBolt = {
		Effects = {
			{ Kind = "Burst", Color = FEL, Duration = 0.25, Size = 2.5, AtTarget = true },
			{ Kind = "Spark", Color = FEL, Size = 1, AtTarget = true },
		},
		Sound = sound("ImpBolt", 0.4, 0.08, { AtTarget = true }),
	},
	GuardianCleave = {
		Effects = { { Kind = "Spark", Color = FEL, Size = 1.3, AtTarget = true } },
		Sound = sound("GuardianCleave", 0.5, 0.06, { AtTarget = true }),
	},
	ColossusSmash = {
		Effects = {
			{
				Kind = "Ring",
				Color = FEL,
				Duration = 0.4,
				Size = (Actives.ColossalDemon.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{ Kind = "Spark", Color = SHADOW, Size = 2, AtTarget = true },
		},
		Sound = sound("GuardianCleave", 0.65, 0.05, { AtTarget = true, Pitch = 0.7 }),
	},
	-- Ofrenda sobre cada demonio (el objetivo de la señal es el demonio).
	DemonEmpower = {
		Effects = { { Kind = "Aura", Color = FEL, Duration = Actives.Offering.Duration, AtTarget = true } },
	},
	Offering = {
		Pose = "CastPush",
		Effects = {
			{ Kind = "Burst", Color = FEL, Delay = 0.1, Duration = 0.4, Size = 9 },
			{ Kind = "Aura", Color = SHADOW, Delay = 0.1, Duration = Actives.Offering.Duration },
		},
		Sound = sound("Offering", 0.75),
	},
	ColossalDemon = {
		Pose = "CastOverhead",
		Effects = {
			{ Kind = "Field", Color = SHADOW, Duration = 1, Size = 16, Ground = true },
			{ Kind = "Column", Color = FEL, Delay = 0.2, Duration = 0.7, Size = 26, Ground = true },
			{ Kind = "Burst", Color = FEL, Delay = 0.3, Duration = 0.6, Size = 14 },
		},
		Sound = sound("ColossalDemon", 0.85),
	},

	-- Brujo de Caos: fuego oscuro, violeta con llamas verde vil.
	ChaosBoltCharge = {
		Effects = {
			{ Kind = "Aura", Color = FEL, Duration = (Actives.ChaosBolt.CastTime :: number) + 0.2 },
		},
	},
	ChaosBolt = {
		Pose = "CastOverhead",
		ClearAura = true,
		Projectile = {
			Shape = "Orb",
			Color = FEL,
			Size = 1.6,
			Speed = Actives.ChaosBolt.Speed :: number,
			Impact = {
				Effects = {
					{ Kind = "Burst", Color = SHADOW, Duration = 0.4, Size = 7 },
					{ Kind = "Burst", Color = FEL, Duration = 0.3, Size = 4 },
				},
				Sound = sound("ChaosBoltImpact", 0.7, 0.04),
			},
		},
		Sound = sound("ChaosBolt", 0.6, 0.04),
	},
	Immolate = {
		Pose = "CastRight",
		Effects = {
			{ Kind = "Column", Color = FEL, Delay = 0.2, Duration = 0.4, Size = 10, AtTarget = true, Ground = true },
			{ Kind = "Burst", Color = SHADOW, Delay = 0.25, Duration = 0.35, Size = 5, AtTarget = true },
			{
				Kind = "Aura",
				Color = FEL,
				Delay = 0.25,
				Duration = (Actives.Immolate.Dot :: Abilities.DotDef).Ticks
					* (Actives.Immolate.Dot :: Abilities.DotDef).Interval,
				AtTarget = true,
			},
		},
		Sound = sound("Immolate", 0.6, 0.04, { AtTarget = true }),
	},
	RainOfFire = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Field",
				Color = SHADOW,
				Duration = (Actives.RainOfFire.Delay :: number)
					+ (Actives.RainOfFire.Ticks :: number) * (Actives.RainOfFire.Interval :: number),
				Size = (Actives.RainOfFire.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Rain",
				Color = FEL,
				Delay = (Actives.RainOfFire.Delay :: number) - 0.25,
				Duration = (Actives.RainOfFire.Ticks :: number) * (Actives.RainOfFire.Interval :: number) + 0.2,
				Size = (Actives.RainOfFire.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("RainOfFire", 0.7, 0.03, { AtTarget = true }),
	},
	Cataclysm = {
		Pose = "CastOverhead",
		Effects = {
			{
				Kind = "Field",
				Color = SHADOW,
				Duration = (Actives.Cataclysm.Delay :: number) + 0.6,
				Size = (Actives.Cataclysm.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Column",
				Color = FEL,
				Delay = (Actives.Cataclysm.Delay :: number) - 0.2,
				Duration = 0.5,
				Size = 36,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Burst",
				Color = FEL,
				Delay = Actives.Cataclysm.Delay,
				Duration = 0.8,
				Size = (Actives.Cataclysm.Radius :: number) * 2,
				AtTarget = true,
			},
			{
				Kind = "Ring",
				Color = SHADOW,
				Delay = Actives.Cataclysm.Delay,
				Duration = 0.7,
				Size = (Actives.Cataclysm.Radius :: number) * 2 + 6,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("Cataclysm", 0.9, 0, { Delay = 0.3, AtTarget = true }),
	},

	-- Definitivas (tecla R): versiones más grandes de efectos que ya existen. Las
	-- de Warrior y Mage ya tienen sus sonidos; las demás usan los de su clase.
	Whirlwind = {
		Pose = "WarriorCleave",
		Effects = (function()
			local list: { EffectDef } = {}
			local def = Actives.Whirlwind
			for i = 0, (def.Ticks :: number) - 1 do
				local delay = (def.Delay :: number) + i * (def.Interval :: number)
				table.insert(list, { Kind = "Slash", Color = CRIMSON, Delay = delay, Size = 9, Span = 360, Sweep = 1 })
				table.insert(list, {
					Kind = "Ring",
					Color = STEEL,
					Delay = delay,
					Duration = 0.35,
					Size = (def.Radius :: number) * 2,
					Height = -2.8,
				})
			end
			table.insert(list, { Kind = "Trail", Color = CRIMSON, Duration = 1.4 })
			return list
		end)(),
		-- Un giro por cada golpe del servidor.
		Sounds = (function()
			local list: { SoundDef } = {}
			local def = Actives.Whirlwind
			for i = 0, (def.Ticks :: number) - 1 do
				table.insert(
					list,
					sound("WhirlwindSpin", 0.75, 0.06, { Delay = (def.Delay :: number) + i * (def.Interval :: number) })
				)
			end
			return list
		end)(),
	},
	DawnHammer = {
		Pose = "PaladinSlam",
		Effects = {
			{ Kind = "Column", Color = BRONZE, Delay = 0.25, Duration = 0.5, Size = 24 },
			{ Kind = "Burst", Color = LIGHT, Delay = 0.45, Duration = 0.5, Size = 20 },
			{
				Kind = "Ring",
				Color = BRONZE,
				Delay = 0.45,
				Duration = 0.6,
				Size = (Actives.DawnHammer.Radius :: number) * 2,
				Height = -2.8,
			},
		},
		Sound = sound("HolyStrike", 0.9, 0, { Pitch = 0.8 }),
	},
	Volley = {
		Pose = "BowSky",
		Effects = {
			{
				Kind = "Ring",
				Color = MUSTARD,
				Duration = 0.8,
				Size = (Actives.Volley.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
			{
				Kind = "Rain",
				Color = WOOD_LIGHT,
				Delay = (Actives.Volley.Delay :: number) - 0.25,
				Duration = (Actives.Volley.Ticks :: number) * (Actives.Volley.Interval :: number) + 0.2,
				Size = (Actives.Volley.Radius :: number) * 2,
				AtTarget = true,
				Ground = true,
			},
		},
		Sound = sound("ArrowRain", 0.8, 0, { Pitch = 0.9 }),
	},
	MeteorShower = {
		Pose = "CastOverhead",
		Effects = (function()
			local list: { EffectDef } = {
				{
					Kind = "Field",
					Color = FIRE,
					Duration = 1.8,
					Size = (Actives.MeteorShower.Radius :: number) * 2,
					AtTarget = true,
					Ground = true,
				},
			}
			local def = Actives.MeteorShower
			for i = 0, (def.Ticks :: number) - 1 do
				local delay = (def.Delay :: number) + i * (def.Interval :: number)
				table.insert(list, {
					Kind = "Column",
					Color = FIRE,
					Delay = delay - 0.15,
					Duration = 0.3,
					Size = 30,
					AtTarget = true,
					Ground = true,
				})
				table.insert(list, {
					Kind = "Burst",
					Color = EMBER,
					Delay = delay,
					Duration = 0.4,
					Size = (def.Radius :: number) * 1.6,
					AtTarget = true,
					Ground = true,
				})
			end
			return list
		end)(),
		Sound = sound("MeteorCall", 0.8),
		-- Un meteoro por cada golpe del servidor, en el objetivo.
		Sounds = (function()
			local list: { SoundDef } = {}
			local def = Actives.MeteorShower
			for i = 0, (def.Ticks :: number) - 1 do
				local delay = (def.Delay :: number) + i * (def.Interval :: number)
				table.insert(list, sound("MeteorImpact", 0.75, 0.08, { Delay = delay, AtTarget = true }))
			end
			return list
		end)(),
	},
	DivineHymn = {
		Pose = "CastRaise",
		Effects = {
			{ Kind = "Aura", Color = LIGHT, Duration = 1.2 },
			{
				Kind = "Burst",
				Color = LIGHT,
				Delay = 0.38,
				Duration = 0.6,
				Size = (Actives.DivineHymn.Radius :: number) * 2,
			},
			{
				Kind = "Ring",
				Color = HEAL,
				Delay = 0.4,
				Duration = 0.7,
				Size = (Actives.DivineHymn.Radius :: number) * 2 + 2,
				Height = -2.8,
			},
		},
		Sound = sound("DivineHymn", 0.85),
	},
	ShadowPact = {
		Pose = "CastChannel",
		Effects = {
			{ Kind = "Aura", Color = SHADOW, Duration = 1 },
			{
				Kind = "Beam",
				Color = SHADOW,
				EndColor = FEL,
				Delay = 0.3,
				Duration = 0.5,
				From = "RightHand",
			},
			{
				Kind = "Burst",
				Color = SHADOW,
				Delay = Actives.ShadowPact.Delay,
				Duration = 0.5,
				Size = 10,
				AtTarget = true,
			},
		},
		Sound = sound("ShadowBlast", 0.85, 0, { Pitch = 0.8 }),
	},

	-- Esquivar (todas las clases)
	-- Subir de nivel (lo pide ProgressController en el propio personaje).
	LevelUp = {
		Effects = {
			{ Kind = "Burst", Color = HOLY, Duration = 0.5, Size = 9 },
			{ Kind = "Aura", Color = HOLY, Duration = 1.2 },
		},
		Sound = sound("LevelUp", 0.7),
	},
	Dodge = {
		Pose = "Dodge",
		Effects = {
			{ Kind = "Trail", Color = Color3.fromRGB(140, 210, 255), Duration = 0.25 },
		},
		Sound = sound("Dodge", 0.45, 0.05),
	},

	-- Mobs y jefes (sonidos de ElevenLabs, ver docs/AUDIO.md). El aviso en el
	-- suelo lo dibuja MobFeedbackController; esto es lo que se ve y oye al soltar
	-- el ataque, al detectar al jugador y al morir.
	GoblinClub = {
		Effects = {
			{ Kind = "Slash", Color = BRUTE, Size = 5, Span = 120, Roll = -10, Sweep = 1 },
		},
		Sound = sound("GoblinAttack", 0.5, 0.06),
	},
	GoblinAggro = { Sound = sound("GoblinAggro", 0.5, 0.08) },
	GoblinDeath = { Effects = { DEATH_PUFF }, Sound = sound("GoblinDeath", 0.5, 0.06) },
	SpiderSpit = {
		Projectile = {
			Shape = "Orb",
			Color = VENOM,
			Size = 0.8,
			Speed = MobAttacks.SpiderSpit.Speed :: number,
			From = "Fangs",
			Impact = { Effects = { { Kind = "Burst", Color = VENOM, Size = 3, Duration = 0.25 } } },
		},
		Sound = sound("SpiderSpit", 0.5, 0.06),
	},
	SpiderBite = {
		Effects = {
			{ Kind = "Slash", Color = VENOM, Size = 3, Span = 90, Roll = 90, Sweep = 1 },
		},
		Sound = sound("WolfBite", 0.45, 0.06, { Pitch = 1.3 }),
	},
	SpiderAggro = { Sound = sound("SpiderAggro", 0.5, 0.08) },
	SpiderDeath = { Effects = { DEATH_PUFF }, Sound = sound("SpiderDeath", 0.5, 0.06) },
	WolfGrowl = { Sound = sound("WolfGrowl", 0.55, 0.05) },
	WolfCharge = {
		Effects = {
			{ Kind = "Trail", Color = Color3.fromRGB(220, 220, 230), Duration = 0.6 },
		},
		Sound = sound("WolfCharge", 0.6, 0.05),
	},
	WolfBite = {
		Effects = {
			{ Kind = "Slash", Color = Color3.new(1, 1, 1), Size = 3, Span = 90, Roll = 90, Sweep = 1 },
		},
		Sound = sound("WolfBite", 0.5, 0.06),
	},
	WolfDeath = { Effects = { DEATH_PUFF }, Sound = sound("WolfDeath", 0.5, 0.05) },
	BossWarn = { Sound = sound("BossWarn", 0.65) },
	-- Zonas con forma de los jefes en difícil: aviso propio de cada forma y golpe grande.
	RingWarn = { Sound = sound("RingWarn", 0.8) },
	ConeWarn = { Sound = sound("ConeWarn", 0.8) },
	StripeWarn = { Sound = sound("StripeWarn", 0.75) },
	ShrinkWarn = { Sound = sound("ShrinkWarn", 0.85) },
	QuakeBoom = {
		Effects = {
			{ Kind = "Ring", Color = ROCK, Duration = 0.6, Size = 40, Ground = true },
			{ Kind = "Ring", Color = BRUTE, Delay = 0.12, Duration = 0.6, Size = 26, Ground = true },
			{ Kind = "Burst", Color = ROCK, Size = 12, Duration = 0.4, Ground = true, Height = 1 },
		},
		Sound = sound("QuakeBoom", 0.9, 0.03),
	},
	SweepCrash = {
		Effects = {
			{ Kind = "Slash", Color = ROCK, Size = 26, Span = 180, Roll = 90, Sweep = 1, Height = 2 },
			{ Kind = "Ring", Color = ROCK, Delay = 0.1, Duration = 0.5, Size = 20, Ground = true },
		},
		Sound = sound("SweepCrash", 0.9, 0.03),
	},
	RayBlast = {
		Effects = {
			{ Kind = "Ring", Color = Color3.fromRGB(255, 225, 130), Duration = 0.5, Size = 30, Ground = true },
		},
		Sound = sound("RayBlast", 0.85, 0.04),
	},
	OgreAggro = { Sound = sound("OgreRoar", 0.7, 0, { Pitch = 1.1 }) },
	OgreDeath = { Effects = { DEATH_PUFF }, Sound = sound("OgreDeath", 0.8) },
	OgreSmash = {
		Effects = {
			{ Kind = "Slash", Color = BRUTE, Size = 11, Span = 80, Roll = 90, Sweep = 1, Height = 2 },
			{ Kind = "Ring", Color = ROCK, Delay = 0.08, Duration = 0.4, Size = 14, Ground = true },
		},
		Sound = sound("OgreSmash", 0.8, 0.04),
	},
	OgreStomp = {
		Effects = {
			{ Kind = "Ring", Color = BRUTE, Duration = 0.5, Size = 28, Ground = true },
			{ Kind = "Ring", Color = ROCK, Delay = 0.1, Duration = 0.5, Size = 18, Ground = true },
			{ Kind = "Burst", Color = ROCK, Size = 9, Duration = 0.35, Ground = true, Height = 1 },
		},
		Sound = sound("OgreStomp", 0.85, 0.04),
	},
	OgreRock = {
		Effects = {
			{ Kind = "Column", Color = ROCK, Size = 18, Duration = 0.25, Ground = true },
			{ Kind = "Burst", Color = ROCK, Delay = 0.1, Size = 12, Duration = 0.35, Ground = true, Height = 0.5 },
		},
		Sound = sound("OgreRock", 0.55, 0.1),
	},
	-- Mobs de las Arenas Rojas y la Tumba (tarea 16): sonidos propios de ElevenLabs.
	ScorpionAggro = { Sound = sound("ScorpionHiss", 0.6, 0.06) },
	ScorpionPinch = {
		Effects = { { Kind = "Slash", Color = Color3.new(1, 1, 1), Size = 5, Span = 90, Roll = 90, Sweep = 1 } },
		Sound = sound("ScorpionClaw", 0.6, 0.06),
	},
	ScorpionDeath = { Effects = { DEATH_PUFF }, Sound = sound("ScorpionDeath", 0.6, 0.05) },
	ScorpionKingRoar = { Sound = sound("ScorpionHiss", 0.9, 0.03, { Pitch = 0.6 }) },
	ScorpionKingDeath = { Effects = { DEATH_PUFF }, Sound = sound("ScorpionDeath", 0.85, 0.03, { Pitch = 0.6 }) },
	BanditAggro = { Sound = sound("BanditShout", 0.6, 0.06) },
	BanditBlade = {
		Effects = { { Kind = "Slash", Color = Color3.new(1, 1, 1), Size = 7, Span = 120, Roll = -10, Sweep = 1 } },
		Sound = sound("BanditSlash", 0.6, 0.06),
	},
	BanditDeath = { Effects = { DEATH_PUFF }, Sound = sound("BanditDeath", 0.6, 0.05) },
	BanditDrummerAggro = { Sound = sound("BanditDrum", 0.7, 0.03) },
	BeetleAggro = { Sound = sound("ScarabSkitter", 0.5, 0.06) },
	BeetleDeath = { Effects = { DEATH_PUFF }, Sound = sound("ScarabSkitter", 0.5, 0.05, { Pitch = 0.7 }) },
	MummyAggro = { Sound = sound("MummyGroan", 0.6, 0.05) },
	MummyFist = {
		Effects = { { Kind = "Slash", Color = ROCK, Size = 6, Span = 70, Roll = 90, Sweep = 1, Height = 2 } },
		Sound = sound("MummyStrike", 0.65, 0.05),
	},
	MummyDeath = { Effects = { DEATH_PUFF }, Sound = sound("MummyDeath", 0.65, 0.04) },
	CanopeBreak = { Effects = { DEATH_PUFF }, Sound = sound("SandPour", 0.7, 0.04) },
	SunShield = {
		Effects = { { Kind = "Ring", Color = Color3.fromRGB(255, 215, 110), Duration = 0.6, Size = 14, Ground = true } },
		Sound = sound("SunShield", 0.55, 0.04),
	},
	PharaohRoar = { Sound = sound("PharaohRoar", 0.9, 0.03) },
	PharaohScepter = {
		Effects = {
			{
				Kind = "Slash",
				Color = Color3.fromRGB(255, 215, 110),
				Size = 9,
				Span = 100,
				Roll = 90,
				Sweep = 1,
				Height = 2,
			},
			{ Kind = "Ring", Color = ROCK, Delay = 0.08, Duration = 0.4, Size = 10, Ground = true },
		},
		Sound = sound("PharaohScepter", 0.75, 0.04),
	},
	PharaohDeath = { Effects = { DEATH_PUFF }, Sound = sound("PharaohDeath", 0.9, 0.03) },
	-- Mobs del Bosque Profundo y las Ruinas (tarea 8 de la Fase 3), con sus
	-- sonidos propios.
	ShamanAggro = { Sound = sound("ShamanCackle", 0.55, 0.06) },
	ShamanThorn = {
		Projectile = {
			Shape = "Orb",
			Color = ROOT_GLOW,
			Size = 0.6,
			Speed = MobAttacks.ShamanThorn.Speed :: number,
			Impact = { Effects = { { Kind = "Burst", Color = ROOT_GLOW, Size = 2.5, Duration = 0.25 } } },
		},
		Sound = sound("SpiderSpit", 0.5, 0.06, { Pitch = 0.8 }),
	},
	-- Chispa de raíz: el golpe básico del chamán, más chica que la espina.
	ShamanBolt = {
		Projectile = {
			Shape = "Orb",
			Color = ROOT_GLOW,
			Size = 0.4,
			Speed = MobAttacks.ShamanBolt.Speed :: number,
			Impact = { Effects = { { Kind = "Burst", Color = ROOT_GLOW, Size = 1.6, Duration = 0.2 } } },
		},
		Sound = sound("SpiderSpit", 0.35, 0.08, { Pitch = 1.1 }),
	},
	ShamanTotem = {
		Effects = { { Kind = "Ring", Color = ROOT_GLOW, Duration = 0.5, Size = 20, Ground = true } },
		Sound = sound("OgreStomp", 0.45, 0.05, { Pitch = 1.6 }),
	},
	-- Lluvia de fuego del chamán: cae una columna de fuego en cada marca.
	ShamanFireRain = {
		Effects = {
			{ Kind = "Column", Color = FIRE, Size = 16, Duration = 0.25, Ground = true },
			{ Kind = "Burst", Color = FIRE, Delay = 0.08, Size = 8, Duration = 0.35, Ground = true, Height = 0.5 },
		},
		Sound = sound("FireballExplosion", 0.45, 0.1),
	},
	TotemHum = { Sound = sound("OgreStomp", 0.25, 0.05, { Pitch = 2 }) },
	TotemBreak = { Effects = { DEATH_PUFF }, Sound = sound("TotemBreak", 0.7, 0.05) },
	GuardianWake = {
		Effects = { { Kind = "Burst", Color = ROCK, Size = 6, Duration = 0.4, Ground = true, Height = 1 } },
		Sound = sound("GuardianGrind", 0.7, 0.04),
	},
	GuardianPunch = {
		Effects = {
			{ Kind = "Slash", Color = ROCK, Size = 8, Span = 70, Roll = 90, Sweep = 1, Height = 2 },
			{ Kind = "Ring", Color = ROCK, Delay = 0.08, Duration = 0.4, Size = 10, Ground = true },
		},
		Sound = sound("OgreSmash", 0.7, 0.04, { Pitch = 0.85 }),
	},
	GuardianQuake = {
		Effects = {
			{ Kind = "Ring", Color = ROCK, Duration = 0.5, Size = 22, Ground = true },
			{ Kind = "Burst", Color = ROCK, Size = 8, Duration = 0.35, Ground = true, Height = 1 },
		},
		Sound = sound("OgreStomp", 0.75, 0.04, { Pitch = 0.8 }),
	},
	GuardianDeath = { Effects = { DEATH_PUFF }, Sound = sound("OgreDeath", 0.7, 0.04, { Pitch = 0.7 }) },
	FangHowl = { Sound = sound("FangHowl", 0.85, 0.03) },
	FangCharge = {
		Effects = {
			{ Kind = "Trail", Color = Color3.fromRGB(220, 220, 230), Duration = 0.6 },
		},
		Sound = sound("WolfCharge", 0.7, 0.05, { Pitch = 0.8 }),
	},
	FangBite = {
		Effects = {
			{ Kind = "Slash", Color = Color3.new(1, 1, 1), Size = 5, Span = 90, Roll = 90, Sweep = 1 },
		},
		Sound = sound("WolfBite", 0.6, 0.06, { Pitch = 0.8 }),
	},
	FangDeath = { Effects = { DEATH_PUFF }, Sound = sound("WolfDeath", 0.6, 0.05, { Pitch = 0.75 }) },
	ForemanAggro = { Sound = sound("ForemanRoar", 0.6, 0.05) },
	BannerAggro = { Sound = sound("BannerHorn", 0.6, 0.04) },
	ForemanClub = {
		Effects = {
			{ Kind = "Slash", Color = BRUTE, Size = 7, Span = 120, Roll = -10, Sweep = 1 },
		},
		Sound = sound("GoblinAttack", 0.6, 0.06, { Pitch = 0.8 }),
	},
	PlantBanner = {
		Effects = { { Kind = "Ring", Color = ROOT_GLOW, Duration = 0.5, Size = 28, Ground = true } },
		Sound = sound("OgreStomp", 0.5, 0.05, { Pitch = 1.3 }),
	},
	-- Jefes de la Guarida de Raíz Negra (6 dic 2026): sonidos propios con los
	-- mismos efectos que los ataques que usaban antes.
	GrunonAggro = { Sound = sound("GrunonLaugh", 0.8, 0.03) },
	GrunonDeath = { Effects = { DEATH_PUFF }, Sound = sound("GrunonDeath", 0.85, 0.03) },
	GrunonWhistle = { Sound = sound("GrunonWhistle", 0.8, 0.03) },
	GrunonHarpoon = {
		Projectile = {
			Shape = "Orb",
			Color = STEEL,
			Size = 0.6,
			Speed = MobAttacks.GrunonHarpoon.Speed :: number,
			Impact = { Effects = { { Kind = "Burst", Color = STEEL, Size = 2.5, Duration = 0.25 } } },
		},
		Sound = sound("GrunonHarpoon", 0.75, 0.04),
	},
	-- Cepos que caen al suelo (Cerco, Presa marcada y los de siempre).
	TrapSnap = {
		Effects = {
			{ Kind = "Burst", Color = ROCK, Size = 6, Duration = 0.3, Ground = true, Height = 0.5 },
		},
		Sound = sound("TrapSnap", 0.6, 0.08),
	},
	GrunonKnife = {
		Effects = { { Kind = "Slash", Color = Color3.new(1, 1, 1), Size = 5, Span = 110, Roll = -10, Sweep = 1 } },
		Sound = sound("BanditSlash", 0.6, 0.06, { Pitch = 0.9 }),
	},
	BroodAggro = { Sound = sound("BroodScreech", 0.85, 0.03) },
	BroodDeath = { Effects = { DEATH_PUFF }, Sound = sound("BroodDeath", 0.85, 0.03) },
	BroodClimb = { Sound = sound("BroodClimb", 0.8, 0.03) },
	BroodCall = { Sound = sound("BroodScreech", 0.6, 0.05, { Pitch = 1.25 }) },
	-- Capullo: un dardo de tela blanca.
	BroodWeb = {
		Projectile = {
			Shape = "Orb",
			Color = Color3.fromRGB(235, 235, 225),
			Size = 1,
			Speed = MobAttacks.BroodWeb.Speed :: number,
			From = "Fangs",
			Impact = {
				Effects = { { Kind = "Burst", Color = Color3.fromRGB(235, 235, 225), Size = 4, Duration = 0.3 } },
			},
		},
		Sound = sound("SpiderSpit", 0.7, 0.05, { Pitch = 1.3 }),
	},
	SacHatch = { Sound = sound("EggBurst", 0.55, 0.08, { Pitch = 1.2 }) },
	EggSacBreak = { Effects = { DEATH_PUFF }, Sound = sound("EggBurst", 0.8, 0.05) },
	KragAggro = { Sound = sound("KragRoar", 0.9, 0.02) },
	KragDeath = { Effects = { DEATH_PUFF }, Sound = sound("KragDeath", 0.9, 0.02) },
	KragScepter = {
		Effects = {
			{ Kind = "Slash", Color = BRUTE, Size = 11, Span = 80, Roll = 90, Sweep = 1, Height = 2 },
			{ Kind = "Ring", Color = ROOT_GLOW, Delay = 0.08, Duration = 0.4, Size = 14, Ground = true },
		},
		Sound = sound("KragScepter", 0.85, 0.04),
	},
	-- Raíces que salen del suelo hacia el objetivo (dardo de Krag).
	KragRoots = {
		Projectile = {
			Shape = "Orb",
			Color = ROOT_GLOW,
			Size = 0.8,
			Speed = MobAttacks.KragRoots.Speed :: number,
			Impact = { Effects = { { Kind = "Burst", Color = ROOT_GLOW, Size = 3, Duration = 0.25 } } },
		},
		Sound = sound("RootBurst", 0.7, 0.06),
	},
	-- Ondas de raíz y Corona de espinas: raíces que revientan el suelo.
	RootWave = {
		Effects = {
			{ Kind = "Column", Color = ROOT_GLOW, Size = 14, Duration = 0.25, Ground = true },
			{ Kind = "Burst", Color = ROCK, Delay = 0.1, Size = 10, Duration = 0.35, Ground = true, Height = 0.5 },
		},
		Sound = sound("RootBurst", 0.6, 0.1),
	},
	KragCrown = {
		Effects = {
			{ Kind = "Ring", Color = ROOT_GLOW, Duration = 0.5, Size = 28, Ground = true },
			{ Kind = "Burst", Color = ROCK, Size = 9, Duration = 0.35, Ground = true, Height = 1 },
		},
		Sound = sound("RootBurst", 0.85, 0.04, { Pitch = 0.8 }),
	},
	KragHorn = { Sound = sound("GoblinHorn", 0.75, 0.03, { Pitch = 1.15 }) },
	-- Fase 2: la raíz madre lo cubre. Fase 3: late y grita.
	KragRootShield = {
		Effects = { { Kind = "Ring", Color = ROOT_GLOW, Duration = 0.8, Size = 20, Ground = true } },
		Sound = sound("RootShield", 0.85, 0.02),
	},
	KragHeartbeat = {
		Effects = {
			{ Kind = "Ring", Color = ROOT_GLOW, Duration = 0.6, Size = 34, Ground = true },
			{ Kind = "Aura", Color = ROOT_GLOW, Duration = 1.5 },
		},
		Sound = sound("RootHeartbeat", 1, 0),
		Sounds = { sound("KragRoar", 0.8, 0.02, { Delay = 1.2, Pitch = 0.9 }) },
	},
	RootLash = {
		Effects = { { Kind = "Slash", Color = ROOT_GLOW, Size = 7, Span = 120, Roll = 90, Sweep = 1, Height = 1 } },
		Sound = sound("RootLash", 0.7, 0.06),
	},
	-- Detalles de las zonas que llegan con un suceso (evento, escudo).
	GoblinHorn = { Sound = sound("GoblinHorn", 0.8, 0) },
	SandGust = { Sound = sound("SandGust", 0.8, 0.05) },
	SandShieldBreak = {
		Effects = { { Kind = "Burst", Color = Color3.fromRGB(230, 200, 130), Size = 8, Duration = 0.4 } },
		Sound = sound("SandShieldBreak", 0.8, 0.04),
	},
	OgreRoar = {
		Effects = {
			{ Kind = "Ring", Color = BRUTE, Duration = 0.6, Size = 34, Ground = true },
			{ Kind = "Ring", Color = BRUTE, Delay = 0.25, Duration = 0.6, Size = 22, Ground = true },
			{ Kind = "Aura", Color = Color3.fromRGB(255, 60, 40), Duration = 1.5 },
		},
		Sound = sound("OgreRoar", 0.9),
	},

	-- Impactos sobre el objetivo (llegan con el daño del servidor). Ver Impacts.
	Impact = {
		Effects = { { Kind = "Spark", Color = Color3.new(1, 1, 1), Size = 1 } },
		Sound = sound("Impact", 0.5, 0.08),
	},
	ImpactCrit = {
		Effects = { { Kind = "Spark", Color = Color3.fromRGB(255, 200, 60), Size = 1.7 } },
		Sound = sound("ImpactCrit", 0.7, 0.05),
	},
	-- La maza suena más grave que la espada.
	ImpactHoly = {
		Effects = { { Kind = "Spark", Color = HOLY, Size = 1.1 } },
		Sound = sound("Impact", 0.45, 0.06, { Pitch = 0.82 }),
	},
	ImpactHolyCrit = {
		Effects = { { Kind = "Spark", Color = HOLY, Size = 1.8 } },
		Sound = sound("ImpactCrit", 0.6, 0.05, { Pitch = 0.88 }),
	},
	ImpactArrow = {
		Effects = { { Kind = "Spark", Color = STEEL, Size = 0.7 } },
		Sound = sound("Impact", 0.35, 0.08, { Pitch = 1.25 }),
	},
	ImpactArrowCrit = {
		Effects = { { Kind = "Spark", Color = Color3.fromRGB(255, 200, 60), Size = 1.4 } },
		Sound = sound("ImpactCrit", 0.5, 0.05, { Pitch = 1.15 }),
	},
	-- Los hechizos ya suenan al lanzarse: al llegar, solo un chasquido bajo (los
	-- de fuego tienen su explosión).
	ImpactArcane = {
		Effects = { { Kind = "Spark", Color = COBALT, Size = 0.9 } },
		Sound = sound("ImpactMagic", 0.3, 0.1),
	},
	ImpactArcaneCrit = {
		Effects = { { Kind = "Spark", Color = COBALT, Size = 1.8 } },
		Sound = sound("ImpactMagic", 0.45, 0.06, { Pitch = 0.9 }),
	},
	ImpactFire = { Effects = { { Kind = "Spark", Color = FIRE, Size = 1 } } },
	ImpactFrost = {
		Effects = { { Kind = "Spark", Color = ICE, Size = 1 } },
		Sound = sound("ImpactMagic", 0.3, 0.1, { Pitch = 1.3 }),
	},
	ImpactFrostCrit = {
		Effects = { { Kind = "Spark", Color = ICE, Size = 1.9 } },
		Sound = sound("ImpactMagic", 0.45, 0.06, { Pitch = 1.2 }),
	},
	ImpactFireCrit = { Effects = { { Kind = "Spark", Color = FIRE, Size = 1.9 } } },
	ImpactShadow = {
		Effects = { { Kind = "Spark", Color = SHADOW, Size = 0.9 } },
		Sound = sound("ImpactMagic", 0.3, 0.1, { Pitch = 0.75 }),
	},
	ImpactShadowCrit = {
		Effects = { { Kind = "Spark", Color = SHADOW, Size = 1.8 } },
		Sound = sound("ImpactMagic", 0.45, 0.06, { Pitch = 0.7 }),
	},
	-- Fuego vil del Brujo de Caos y de sus demonios.
	ImpactFel = {
		Effects = { { Kind = "Spark", Color = FEL, Size = 1 } },
		Sound = sound("ImpactMagic", 0.3, 0.1, { Pitch = 0.85 }),
	},
	ImpactFelCrit = {
		Effects = { { Kind = "Spark", Color = FEL, Size = 1.9 } },
		Sound = sound("ImpactMagic", 0.45, 0.06, { Pitch = 0.8 }),
	},
	-- Golpes de mobs y jefes sobre los jugadores.
	ImpactVenom = {
		Effects = { { Kind = "Spark", Color = VENOM, Size = 1 } },
		Sound = sound("Impact", 0.4, 0.08, { Pitch = 1.2 }),
	},
	ImpactHeavy = {
		Effects = { { Kind = "Spark", Color = BRUTE, Size = 1.8 } },
		Sound = sound("ImpactCrit", 0.6, 0.05, { Pitch = 0.7 }),
	},
	-- Pulsos de daño en el tiempo: chispa chica, sin sonido.
	ImpactTick = { Effects = { { Kind = "Spark", Color = Color3.new(1, 1, 1), Size = 0.45 } } },
}

-- Qué señal se ve cuando un golpe acierta, según el tipo de impacto de la habilidad.
-- Surface: además suena el material de lo que recibe el golpe (ver Surfaces).
export type ImpactSet = { Hit: string, Crit: string, Surface: boolean? }

local Impacts: { [string]: ImpactSet } = {
	Melee = { Hit = "Impact", Crit = "ImpactCrit", Surface = true },
	Holy = { Hit = "ImpactHoly", Crit = "ImpactHolyCrit", Surface = true },
	Arrow = { Hit = "ImpactArrow", Crit = "ImpactArrowCrit", Surface = true },
	Arcane = { Hit = "ImpactArcane", Crit = "ImpactArcaneCrit" },
	Fire = { Hit = "ImpactFire", Crit = "ImpactFireCrit" },
	Frost = { Hit = "ImpactFrost", Crit = "ImpactFrostCrit" },
	Shadow = { Hit = "ImpactShadow", Crit = "ImpactShadowCrit" },
	Venom = { Hit = "ImpactVenom", Crit = "ImpactVenom" },
	Fel = { Hit = "ImpactFel", Crit = "ImpactFelCrit" },
	Heavy = { Hit = "ImpactHeavy", Crit = "ImpactHeavy", Surface = true },
}

-- Material de lo que recibe un golpe físico: suena encima del golpe del arma.
-- Los mobs lo llevan en el atributo "Surface" (Data/Mobs, por defecto Flesh) y
-- los jugadores según la armadura de su clase (ArmorSurfaces).
export type SurfaceName = "Flesh" | "Wood" | "Stone" | "Metal"
local Surfaces: { [SurfaceName]: SoundDef } = {
	Flesh = sound("ImpactFlesh", 0.45, 0.1),
	Wood = sound("ImpactWood", 0.5, 0.1),
	Stone = sound("ImpactStone", 0.5, 0.08),
	Metal = sound("ImpactMetal", 0.4, 0.08),
}
local ArmorSurfaces: { [string]: SurfaceName } = {
	Plate = "Metal",
	Leather = "Flesh",
	Cloth = "Flesh",
}

-- Voces de cada clase (grupo "Voice"). Hurt suena al recibir un golpe, como
-- mucho una vez cada `HurtInterval` segundos; Death al morir.
export type VoiceSet = { Hurt: SoundDef, Death: SoundDef }
local Voices: { [string]: VoiceSet } = {
	Warrior = {
		Hurt = sound("WarriorHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("WarriorDeath", 0.75, 0, { Group = "Voice" }),
	},
	Mage = {
		Hurt = sound("MageHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("MageDeath", 0.75, 0, { Group = "Voice" }),
	},
	Paladin = {
		Hurt = sound("PaladinHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("PaladinDeath", 0.75, 0, { Group = "Voice" }),
	},
	Ranger = {
		Hurt = sound("RangerHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("RangerDeath", 0.75, 0, { Group = "Voice" }),
	},
	Priest = {
		Hurt = sound("PriestHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("PriestDeath", 0.75, 0, { Group = "Voice" }),
	},
	Warlock = {
		Hurt = sound("WarlockHurt", 0.55, 0.06, { Group = "Voice" }),
		Death = sound("WarlockDeath", 0.75, 0, { Group = "Voice" }),
	},
}

-- Sonidos de interfaz (sin posición, grupo SFX).
local Ui: { [string]: SoundDef } = {
	Click = sound("UiClick", 0.4, 0.05),
	Open = sound("UiOpen", 0.4),
	Close = sound("UiClose", 0.4),
	Error = sound("UiError", 0.45),
	-- Encargos, oro y portales (sonidos propios, AUDIO.md "Interfaz").
	QuestProgress = sound("QuestProgress", 1),
	QuestReady = sound("QuestReady", 1),
	QuestComplete = sound("QuestComplete", 1),
	Gold = sound("Gold", 1),
	PortalUnlock = sound("PortalUnlock", 0.8),
}

-- Botín recibido, según la rareza del ítem.
local Loot: { [string]: SoundDef } = {
	Common = sound("LootCommon", 0.5),
	Rare = sound("LootCommon", 0.55, 0, { Pitch = 1.12 }),
	Epic = sound("LootEpic", 0.6),
	Legendary = sound("LootLegendary", 0.7),
}

-- Sacudida de cámara cuando un golpe propio acierta o cuando te golpean. Magnitude en grados.
export type ShakeDef = { Magnitude: number, Duration: number }

local Shakes: { [string]: ShakeDef } = {
	Hit = { Magnitude = 0.35, Duration = 0.12 },
	Crit = { Magnitude = 0.9, Duration = 0.2 },
	Hurt = { Magnitude = 0.7, Duration = 0.18 }, -- un mob golpea al propio personaje
	Quake = { Magnitude = 1.4, Duration = 0.5 }, -- cae una zona con forma de un jefe cerca
}

-- Arma de cada clase, hecha con piezas pegadas a las manos.
-- `Offset` es respecto a la empuñadura: -Z es hacia adelante con el brazo
-- colgando, +Y hacia el hombro. Una pieza con `Model` es una malla de
-- ServerStorage.Gear (con su tamaño, color y material); sin `Model` es una
-- pieza simple provisoria.
export type WeaponPart = {
	Hand: "RightHand" | "LeftHand",
	Offset: CFrame,
	Model: string?,
	Size: Vector3?,
	Color: Color3?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
}

local WOOD = Color3.fromRGB(110, 75, 40)
local IRON = Color3.fromRGB(200, 205, 215)
local Weapons: { [string]: { WeaponPart } } = {
	-- Espada ancha de Meshy (assets/models/warrior): la hoja sale de la mano hacia adelante.
	Warrior = {
		{
			Hand = "RightHand",
			Model = "WarriorSword",
			Offset = CFrame.Angles(math.rad(-90), 0, 0) * CFrame.new(0, 1.75, 0),
		},
	},
	-- Maza y escudo.
	Paladin = {
		{
			Hand = "RightHand",
			Size = Vector3.new(0.25, 0.25, 2.6),
			Offset = CFrame.new(0, 0, -0.9),
			Color = WOOD,
			Material = Enum.Material.Wood,
		},
		{
			Hand = "RightHand",
			Size = Vector3.new(0.8, 0.8, 0.9),
			Offset = CFrame.new(0, 0, -2.4),
			Color = IRON,
			Material = Enum.Material.Metal,
		},
		{
			Hand = "RightHand",
			Size = Vector3.new(0.9, 0.9, 0.2),
			Offset = CFrame.new(0, 0, -2.4),
			Color = BRONZE,
			Material = Enum.Material.Neon,
		},
		-- Escudo de Meshy, la pieza de silueta del Paladín (assets/models/paladin):
		-- en Roblox la malla queda con el emblema hacia -Z (en el GLB es +Z) y la
		-- punta abajo; se gira para que el emblema mire hacia afuera y adelante
		-- (45°), así se lee de frente y de costado. Alto de 2,6.
		{
			Hand = "LeftHand",
			Model = "PaladinShield",
			Size = Vector3.new(0.67, 1, 0.125) * 2.6,
			Offset = CFrame.new(-0.4, 0.6, -0.2) * CFrame.Angles(0, math.rad(45), 0),
		},
	},
	-- Arco en la izquierda, curvado hacia adelante (se arma en WeaponService).
	Ranger = {},
	-- Bastón con orbe cobalto.
	Mage = {
		{
			Hand = "RightHand",
			Size = Vector3.new(0.22, 6, 0.22),
			Offset = CFrame.new(0, 1.3, 0),
			Color = Color3.fromRGB(80, 55, 40),
			Material = Enum.Material.Wood,
		},
		{
			Hand = "RightHand",
			Size = Vector3.one * 0.7,
			Offset = CFrame.new(0, 4.5, 0),
			Color = COBALT,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
		},
	},
	-- Bastón claro con orbe de luz.
	Priest = {
		{
			Hand = "RightHand",
			Size = Vector3.new(0.22, 6, 0.22),
			Offset = CFrame.new(0, 1.3, 0),
			Color = Color3.fromRGB(235, 225, 200),
			Material = Enum.Material.Wood,
		},
		{
			Hand = "RightHand",
			Size = Vector3.new(0.9, 0.15, 0.15),
			Offset = CFrame.new(0, 4.1, 0),
			Color = HOLY,
			Material = Enum.Material.Metal,
		},
		{
			Hand = "RightHand",
			Size = Vector3.one * 0.65,
			Offset = CFrame.new(0, 4.55, 0),
			Color = LIGHT,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
		},
	},
	-- Varita y grimorio.
	Warlock = {
		{
			Hand = "RightHand",
			Size = Vector3.new(0.15, 0.15, 1.6),
			Offset = CFrame.new(0, 0, -0.6),
			Color = Color3.fromRGB(40, 30, 45),
			Material = Enum.Material.Wood,
		},
		{
			Hand = "RightHand",
			Size = Vector3.one * 0.35,
			Offset = CFrame.new(0, 0, -1.45),
			Color = SHADOW,
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
		},
		{
			Hand = "LeftHand",
			Size = Vector3.new(0.45, 1.3, 1),
			Offset = CFrame.new(-0.3, 0, -0.2),
			Color = Color3.fromRGB(70, 20, 60),
			Material = Enum.Material.Fabric,
		},
		{
			Hand = "LeftHand",
			Size = Vector3.new(0.47, 0.35, 0.35),
			Offset = CFrame.new(-0.3, 0, -0.2),
			Color = FEL,
			Material = Enum.Material.Neon,
		},
	},
}

-- Arco del Ranger: segmentos en curva más la cuerda.
do
	local bow: { WeaponPart } = {}
	local radius = 2.4
	local segments = 7
	local half = math.rad(55)
	for i = 0, segments - 1 do
		local a0 = -half + (2 * half) * i / segments
		local a1 = -half + (2 * half) * (i + 1) / segments
		local p0 = Vector3.new(0, radius * math.sin(a0), radius * (1 - math.cos(a0)))
		local p1 = Vector3.new(0, radius * math.sin(a1), radius * (1 - math.cos(a1)))
		local mid = (p0 + p1) / 2
		table.insert(bow, {
			Hand = "LeftHand",
			Size = Vector3.new(0.18, (p1 - p0).Magnitude + 0.05, 0.22),
			Offset = CFrame.lookAt(mid, mid + Vector3.xAxis, p1 - p0), -- el eje Y de la pieza sigue la curva
			Color = WOOD,
			Material = Enum.Material.Wood,
		})
	end
	-- Empuñadura con el color de la clase.
	table.insert(bow, {
		Hand = "LeftHand",
		Size = Vector3.new(0.24, 0.6, 0.28),
		Offset = CFrame.new(0, 0, 0.02),
		Color = MUSTARD,
		Material = Enum.Material.Fabric,
	})
	local tip = radius * (1 - math.cos(half))
	local reach = radius * math.sin(half)
	table.insert(bow, {
		Hand = "LeftHand",
		Size = Vector3.new(0.04, reach * 2, 0.04),
		Offset = CFrame.new(0, 0, tip),
		Color = Color3.fromRGB(235, 235, 225),
	})
	Weapons.Ranger = bow
end

-- Pieza de silueta de cada clase (GUIA-VISUAL.md, "Personajes"): mallas rígidas
-- de ServerStorage.Gear pegadas al cuerpo, encima de "Mi avatar" o del set.
-- `Part` es la parte a la que se pega: UpperTorso o Head, nunca los brazos,
-- porque los cuerpos de los sets salen de Meshy en pose T y la animación los
-- baja (la pieza bajaría con ellos). Se adaptan al cuerpo: `Joint` (opcional)
-- es la unión desde la que se mide (si no, el centro de la parte), `Offset` va en
-- fracciones del tamaño de la parte y `Width` es el ancho de la pieza (su eje X)
-- en veces el ancho de la parte; así calzan en avatares de bloques, altos o de
-- la comunidad. `HidesHair` oculta el pelo y los sombreros del avatar, que
-- atravesarían una capucha o un sombrero.
export type SilhouettePart = {
	Part: "UpperTorso" | "Head",
	Joint: string?,
	Model: string,
	Width: number,
	Offset: Vector3,
	Rotation: CFrame,
	HidesHair: boolean?,
}

-- Hombrera de Meshy (assets/models/warrior/pauldron-v2-flat.glb): tal como sale
-- es la izquierda, con el acero arriba, el forro abajo y la punta hacia -X y
-- arriba (la V invertida). La derecha es la misma malla girada 180°.
local function pauldron(side: number): SilhouettePart
	return {
		Part = "UpperTorso",
		Joint = if side < 0 then "LeftShoulder" else "RightShoulder",
		Model = "WarriorPauldron",
		Width = 0.85,
		Offset = Vector3.new(side * 0.25, 0.18, 0),
		Rotation = if side < 0 then CFrame.identity else CFrame.Angles(0, math.pi, 0),
	}
end

local Silhouettes: { [string]: { SilhouettePart } } = {
	Warrior = { pauldron(-1), pauldron(1) },
	-- Capucha y carcaj de Meshy (assets/models/ranger). La capucha tal como sale
	-- ya mira al frente (-Z); por detrás tiene un hueco (Meshy no vio esa parte),
	-- que tapa un forro: una esfera marrón (Gear.RangerHoodLining) detrás de la
	-- cara. El carcaj va en la espalda (+Z del torso), con la boca hacia el
	-- hombro derecho, de donde saca las flechas la mano derecha.
	Ranger = {
		{
			Part = "Head",
			Model = "RangerHood",
			Width = 1.5,
			Offset = Vector3.new(0, 0.14, 0.12),
			Rotation = CFrame.identity,
			HidesHair = true,
		},
		{
			Part = "Head",
			Model = "RangerHoodLining",
			Width = 1.08,
			Offset = Vector3.new(0, 0.1, 0.2),
			Rotation = CFrame.identity,
		},
		{
			Part = "UpperTorso",
			Model = "RangerQuiver",
			Width = 0.42,
			Offset = Vector3.new(0.12, 0.12, 0.8),
			Rotation = CFrame.Angles(0, 0, math.rad(-25)),
		},
	},
	-- Sombrero puntiagudo de Meshy (assets/models/mage): tela cobalto con banda
	-- dorada; el ala apoya arriba de la cabeza (más abajo, la cabeza atraviesa el
	-- cono) y tapa el pelo del avatar. Tal como sale la punta se dobla hacia -X;
	-- girado 90° cae hacia atrás (+Z).
	Mage = {
		{
			Part = "Head",
			Model = "MageHat",
			Width = 1.7,
			Offset = Vector3.new(0, 1, 0),
			Rotation = CFrame.Angles(0, math.rad(90), 0),
			HidesHair = true,
		},
	},
	-- Aro de luz: un toro low-poly simple (assets/models/priest/make_halo.py), sin
	-- Meshy, en Neon dorado suave (Gear.PriestHalo, estirado en alto para que el
	-- tubo se lea). Flota por encima del pelo del avatar, un poco hacia atrás e
	-- inclinado hacia la cámara de juego, que lo mira desde atrás y arriba.
	Priest = {
		{
			Part = "Head",
			Model = "PriestHalo",
			Width = 1,
			Offset = Vector3.new(0, 1, 0.15),
			Rotation = CFrame.Angles(math.rad(20), 0, 0),
		},
	},
	-- Capucha con cuernos de Meshy (assets/models/warlock): tela morada con borde
	-- verde vil y cuernos de hueso. Tal como sale ya mira al frente (-Z) y está
	-- cerrada por detrás (sin forro); tapa el pelo y los sombreros del avatar.
	Warlock = {
		{
			Part = "Head",
			Model = "WarlockHood",
			Width = 1.7,
			Offset = Vector3.new(0, 0.32, 0.1),
			Rotation = CFrame.identity,
			HidesHair = true,
		},
	},
}

for _, cue in Cues do
	if cue.Effects then
		for _, effect in cue.Effects do
			if not table.isfrozen(effect) then -- algunas señales comparten efectos
				table.freeze(effect)
			end
		end
		table.freeze(cue.Effects)
	end
	table.freeze(cue)
end

-- Modo de gráficos bajos (PLAN.md, "Animación, efectos y sonido de combate").
-- Se elige solo (calidad gráfica de Roblox baja o FPS bajos) o a mano con el
-- atributo "GraphicsMode" del jugador ("Low", "High"; sin atributo, automático).
-- Las zonas de aviso de los enemigos y los sonidos nunca se recortan: son
-- información de combate.
export type GraphicsKinds = { [EffectKind]: boolean }
local Graphics = table.freeze({
	-- Automático: bajo con la calidad de Roblox en este nivel o menos (1 a 10).
	AutoQualityMax = 3,
	-- Automático con calidad "Automática": bajo si el promedio de FPS de
	-- `FpsWindow` segundos baja de `LowFps`. Queda en bajo el resto de la sesión
	-- (si volviera a alto al subir los FPS, iría y vendría).
	LowFps = 30,
	FpsWindow = 5,
	FpsGrace = 10, -- segundos sin medir al entrar (la carga baja los FPS)
	Low = table.freeze({
		PieceScale = 0.5, -- segmentos de arcos y ondas, esquirlas de chispas
		RainInterval = 0.1, -- segundos entre flechas de la lluvia (en alto 0,035)
		Lights = false, -- luces de explosiones y orbes
		Trails = false, -- estelas del personaje al esquivar o embestir
		-- De los otros jugadores no se dibujan estos efectos (los propios y los de
		-- enemigos sí): son adorno, no dicen nada del combate.
		OthersSkip = table.freeze(
			{ Trail = true, Aura = true, Spark = true, Slash = true, Wings = true } :: GraphicsKinds
		),
		-- Los impactos de golpes de otros jugadores contra enemigos tampoco se dibujan.
		OthersImpacts = false,
	}),
})

return table.freeze({
	Graphics = Graphics,
	Cues = table.freeze(Cues),
	Impacts = table.freeze(Impacts),
	ImpactTickCue = "ImpactTick",
	Surfaces = table.freeze(Surfaces),
	ArmorSurfaces = table.freeze(ArmorSurfaces),
	DefaultSurface = "Flesh" :: SurfaceName,
	Voices = table.freeze(Voices),
	HurtInterval = 0.8,
	Ui = table.freeze(Ui),
	Loot = table.freeze(Loot),
	Shakes = table.freeze(Shakes),
	SoundGroups = table.freeze(SOUND_GROUPS),
	Weapons = table.freeze(Weapons),
	Silhouettes = table.freeze(Silhouettes),
	-- Atributo de ReplicatedStorage con los IDs de textura de ServerStorage.Gear,
	-- separados por espacios, para la precarga del cliente.
	GearContentAttribute = "GearContent",
})
