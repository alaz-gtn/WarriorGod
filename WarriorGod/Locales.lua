local _, ns = ...

-- English first; the Spanish client overwrites what it has
local L = {
	PREFIX = "|cffc69b6dWarriorGod:|r ",
	SUBTITLE = "Quality of life for warriors",
	YARDS = "yd",
	METERS = "m",
	NOT_IN_COMBAT = "not in combat: try again when the fight is over.",
	UNLOCKED = "displays unlocked: drag them where you want them. /warriorgod lock when you're done.",
	LOCKED = "displays locked.",
	ONLY_WARRIOR = "these displays are a warrior's: there's nothing of them to move on this character.",
	REMINDERS = "Reminders",
	CLICK_CAST = "Click: cast %s",

	-- Battle Shout and food
	SHOUT_REPORT = "Battle Shout: %s.",
	BUFFS_HIDDEN = "the game hides your buffs in combat: try again out of it.",
	BUFF_LEFT = "%s, %s left",
	BUFF_ON = "%s, no end",
	BUFF_NONE = "none",
	BUFF_UNKNOWN = "not seen yet",
	BUFF_NOT_KNOWN = "not learned",
	FOOD_NAME = "Food",
	FOOD_MISSING = "No XP from food",
	FOOD_REPORT = "food buff: %s.",
	FOOD_STOCK = "XP food in your bags: %s",
	FOOD_ON = "yes",
	FOOD_OFF = "no",
	FOOD_MAX_LEVEL = "no (no XP to gain at your level)",
	WELL_FED = "Well Fed",
	CLICK_FOOD = "Click: your XP food",
	CLICK_EAT = "Click: eat it",
	NO_XP_FOOD = "No XP food in your bags",

	-- Overpower, Revenge, Execute
	REACTIVE_NAME = "Overpower ready",
	REACTIVE_REPORT = "%s: the game says it can be cast: %s; on its own cooldown: %s.",
	REACTIVE_NOT_KNOWN = "%s: not learned.",

	-- Cooldowns, target debuffs, interrupt and stance
	COOLDOWNS_NAME = "Cooldown back",
	DEBUFFS_NAME = "Debuffs on your target",
	DEBUFF_NOT_KNOWN = "%s: not learned.",
	DEBUFF_NOT_READY = "%s isn't set up yet: the addon builds it out of combat.",
	INTERRUPT_NAME = "Interrupt",
	INTERRUPT = "INTERRUPT!",
	INTERRUPT_REPORT = "your target casting: %s; can't be interrupted: %s; ready: %s.",
	STANCE_NO_SHIELD = "Defensive Stance without a shield: no Shield Block nor Shield Bash, and 10% less damage.",
	STANCE_TANK = "You tank (Aggro tab), and you aren't in Defensive Stance.",
	STANCE_DPS = "You do damage (Aggro tab), and you're in Defensive Stance: 10% less damage.",

	-- Procs
	PROCS_NAME = "Procs",
	PROCS_WATCHING = "%s: watching spells %s.",
	PROCS_NOT_READY = "%s isn't set up yet: the addon builds it out of combat.",
	PROCS_REFUSED = "the game didn't take the animations for %s, so it won't show.",
	PROCS_NOT_LEARNED = "%s: you don't have its talent, so it isn't watched.",

	-- Swing timers
	SWING_NAME = "Swing timers",
	BARRIER_NAME = "Shield",

	-- Range
	RANGE = {
		melee = "Melee",
		close = "Too close",
		charge = "Charge range",
		out = "Out of range",
	},
	RANGE_NO_TARGET = "no target.",
	RANGE_REPORT = "%s at %d-%d yd; %s reaches %d yd and says %s; your weapon's reach: %s.",
	RANGE_STEPS = "range checks: ",
	RANGE_LOADING = "(some range items not loaded yet)",
	RANGE_YES = "yes",
	RANGE_NO = "no",
	UNITS_SET = "range in %s.",
	THREAT = "AGGRO %d%%",
	THREAT_PULLED = "YOU HAVE AGGRO!",
	THREAT_LOST = "NO AGGRO!",
	THREAT_LOST_PCT = "NO AGGRO! %d%%",
	THREAT_NAME = "Aggro",

	-- Options
	TAB_COMBAT = "Combat",
	TAB_PROCS = "Procs",
	TAB_SWING = "Swing timers",
	TAB_BUFFS = "Reminders",
	TAB_RANGE = "Range",
	TAB_THREAT = "Aggro",
	TRY = "Try it",
	OPT_TEST = "See how it looks",
	SEC_REACTIVE = "When you can use them",
	OPT_REACTIVE_ON = "Their icon big in the middle when you can use them",
	OPT_REACTIVE_OVERPOWER = "%s, after your target dodges",
	OPT_REACTIVE_REVENGE = "%s, after you block, dodge or parry",
	OPT_REACTIVE_EXECUTE = "%s, with your target under 20%% health",
	OPT_REACTIVE_VICTORY = "%s, for 20 seconds after a kill that gives experience",
	OPT_REACTIVE_STAY = "Keep it up while you can use it (off: it only pops up and fades)",
	OPT_PULSE_SIZE = "Size",
	OPT_PULSE_ALPHA = "Strength (%)",
	OPT_PULSE_COLOR = "Colour of the shine behind it",
	REACTIVE_HINT = "The game itself says when each can be cast, in combat too: Overpower in Battle Stance (Bloodthrill can open it as well), Revenge in Defensive Stance, Execute in Battle or Berserker Stance, Victory Rush in any (you learn it at level 20), and only with the rage for it. Its own cooldown hides it. You can drag it with the Move displays button.",
	OPT_PROC_FLURRY = "Wind up both sides of you while %s is up",
	OPT_PROC_ENRAGE = "Embers rising behind you while %s is up",
	OPT_PROC_THRILL = "A target at your feet while %s lets you Overpower",
	OPT_PROC_GORE = "A halo beating around you while %s heals your swings",
	OPT_PROC_CRAZE = "Soft lights rising from your feet while %s heals you",
	OPT_PROC_COLOR = "Colour",
	SEC_LOOK = "Look",
	OPT_PROCS_SIZE = "Size (%)",
	OPT_PROCS_X = "Left or right",
	OPT_PROCS_Y = "Down or up",
	OPT_PROCS_GAP = "Space between the two sides of the wind",
	OPT_PROCS_ALPHA = "Strength of the burst as it procs (%)",
	OPT_PROCS_CALM = "Strength afterwards, while it lasts (%)",
	OPT_PROCS_TIMER = "The seconds they have left",
	OPT_PROCS_TIMER_SIZE = "Size of the number",
	PROCS_HINT = "Flurry: your next 3 swings 30% faster. Enrage: 10% more physical damage for 12 seconds. Bloodthrill (Arms): your Rend let you Overpower. Gore Drinker: your next 3 swings heal you. Blood Craze: 3% of your health back over 6 seconds. Only those whose talent you have are watched. A burst as each procs, then calmer while it lasts. The game itself shows them, so they work in combat too; changes made in a fight wait until it's over. You can also drag them with the Move displays button.",
	SEC_COOLDOWNS = "Big cooldowns back",
	OPT_COOLDOWNS_ON = "Their icon big in the middle each time one is ready again",
	COOLDOWNS_HINT = "Only the ones you know. In combat Forever hides how long a cooldown has left, but not whether it's running: it pops up when the cooldown ends, never for the global one. Several at once go one after another. You can drag it with the Move displays button.",
	TAB_TARGET = "Target",
	SEC_DEBUFFS = "Your effects on your target",
	OPT_DEBUFFS_ON = "Small icons with the seconds they have left (and Sunder Armor's stacks)",
	DEBUFFS_HINT = "Only yours, and only the spells you know. The game itself draws them, so they work in combat; what it shows can't be moved in a fight, so the row stays where you put it with the Move displays button.",
	SEC_INTERRUPT = "Interrupt",
	OPT_INTERRUPT_ON = "When your target casts and you can interrupt it: its icon over the target, with INTERRUPT!",
	INTERRUPT_HINT = "Forever may hide what your target casts, but not whether it casts. Ready: your stance (Pummel in Berserker Stance, Shield Bash in Battle or Defensive Stance with a shield), the rage for it, off cooldown and in reach. If the game hides whether the cast can be interrupted, it warns anyway.",
	SEC_STANCE = "Wrong stance",
	OPT_STANCE_ON = "A reminder in the row when your stance looks wrong (in a fight, or with an enemy targeted)",
	OPT_STANCE_SHIELD = "%s without a shield",
	OPT_STANCE_ROLE = "Not the stance of the role you chose in the Aggro tab (tank or damage)",
	STANCE_HINT = "It shows the stance to go to; out of combat a click puts it on. With your role left to your stance, only the shield one can show.",
	SEC_BARRIER = "Shields",
	OPT_BARRIER = "A bar with what's left of a shield on you: protection potions, and a priest's %s or %s",
	OPT_BARRIER_POTIONS = "Protection potions, in their school's colour",
	OPT_BARRIER_WIDTH = "Width",
	OPT_BARRIER_HEIGHT = "Height",
	OPT_BARRIER_TEXT = "Show how much it still absorbs",
	OPT_BARRIER_TIME = "Show the time it has left",
	OPT_BARRIER_ICON = "The shield's icon beside it",
	OPT_SHIELD_COLOR = "Colour of %s",
	BARRIER_HINT = "A warrior has no shield of its own in Forever. A protection potion starts the bar as you drink it, even in a fight. A priest's shield (Power Word: Shield, or Divine Aegis from a critical heal) only shows if it goes on you out of combat: in a fight Forever hides it. The game only gives the total of every shield on you: with two at once the bar shows both, in the colour of the last one. Move it with the Move displays button.",
	SEC_SWING = "Swing timers",
	OPT_SWING_ON = "A bar for each weapon's swing",
	OPT_SWING_MAIN = "Main hand",
	OPT_SWING_OFF = "Off hand",
	OPT_SWING_QUEUED = "The main hand's bar in another colour with %s or %s queued",
	OPT_SWING_BLIZZARD = "Hide the game's own swing timers",
	OPT_SWING_WIDTH = "Width",
	OPT_SWING_HEIGHT = "Height",
	OPT_SWING_TIME = "Show the seconds to the next swing",
	OPT_SWING_ICON = "The weapon's icon beside it",
	OPT_SWING_COLOR = "Colour: %s",
	OPT_SWING_QUEUED_COLOR = "Colour with an attack queued",
	SWING_HINT = "Each bar starts dim and lights up as its swing comes, with a flash when it goes. It shows while you attack and a moment after. Grey: your target is out of that weapon's reach. You can drag them with the Move displays button.",
	OPT_SHOUT_ON = "Remind me of %s when it's missing or running out",
	OPT_SHOUT_WARN = "Warn before it ends (seconds)",
	OPT_SHOUT_ALWAYS = "Also with no enemy targeted, out of combat",
	OPT_CLICK = "Click the reminder to shout (out of combat)",
	SHOUT_HINT = "It shows in a fight, and before one with an enemy targeted, when you'd shout. In combat Forever hides your buffs, so a shout you cast counts from then on: 3 minutes. Grey: missing. In colour, with its seconds: running out.",
	SEC_FOOD = "Food",
	OPT_FOOD_ON = "A small reminder when I'm not Well Fed (+5% XP from kills)",
	SEC_REAGENTS = "Reagents",
	OPT_REAGENTS = "Remind me when my reagents run low, unless I have %s",
	REAGENTS_HINT = "A warrior spends no reagents in Forever, so today this never shows: it's here, as in the rest of the family, should that change. It goes beside the chat with the food one, out of combat.",
	SEC_GROUP_BUFFS = "Group buffs",
	OPT_GROUP_BUFFS = "In a group, the buffs of mine someone lacks: a click casts it on them (out of combat)",
	GROUP_BUFFS_HINT = "A warrior has no group buff to give in Forever (Battle Shout has its own reminder), so today this never shows: it's here, as in the rest of the family, should that change.",
	SEC_REPAIR = "Repairs and bags",
	OPT_REPAIR = "Remind me when my gear wears out or my bags fill up (beside the chat, out of combat)",
	OPT_REPAIR_LOW = "Gear under (%)",
	OPT_REPAIR_BAGS = "Free bag slots, or fewer",
	SEC_GATHER = "Gathering tracking",
	OPT_GATHER = "Herbalism or Mining: remind me to turn on %s or %s out in the world",
	GATHER_ON = "gathering tracking reminder on.",
	GATHER_OFF = "gathering tracking reminder off.",
	SEC_RESPEC = "Class trainer",
	OPT_RESPEC = "When the talent reset price drops, under your trainer's window",
	RESPEC_HINT = "Blizzard doesn't publish it: players report a step up with each reset (1, 5, 10, then 5 g more up to 50 g) and a step down for each week since the last one. The price the trainer asks is the real one.",
	SEC_DISTANCE = "Distance",
	OPT_RANGE_ON = "Show the range to your target",
	OPT_ONLY_COMBAT = "Only in combat",
	OPT_SHOW_STATE = "Show the state under the number",
	OPT_CHARGE_GLOW = "Glow while the target is in %s range",
	OPT_DISPLAY = "Show",
	DISPLAY = { number = "One number (18 yd)", bracket = "Between two checks (15-20 yd)" },
	OPT_UNITS = "Units",
	UNITS = { yards = "Yards", meters = "Metres" },
	OPT_FONT = "Font",
	FONTS = { fredoka = "Fredoka", changa = "Changa", game = "The game's" },
	OPT_STYLE = "Style",
	STYLE = { text = "Number", icon = "Colour square", both = "Both" },
	OPT_POSITION = "Where",
	POSITION = { plate = "On the target's nameplate", free = "Where I put it" },
	OPT_PLATE_SIDE = "Side of the nameplate",
	PLATE_SIDE = { top = "Above", bottom = "Below", left = "Left", right = "Right" },
	OPT_PLATE_GAP = "Distance from the nameplate",
	OPT_SIZE = "Size",
	PREVIEW_HINT = "Click a state to change its colour",
	SEC_THREAT = "Aggro in groups",
	OPT_THREAT = "Warn me about aggro",
	OPT_ROLE = "You are",
	ROLE = { auto = "The tank in %s", dps = "Damage, never the tank", tank = "Always the tank" },
	OPT_THREAT_PCT = "Doing damage, warn from (% of the tank's threat)",
	THREAT_HINT = "Doing damage: AGGRO 92% before you pull it off the tank, and YOU HAVE AGGRO! when you do. Tanking: NO AGGRO! when your target is on someone else. Solo you always have the aggro, so this only shows in a group.",
	UNLOCK = "Move displays",
	LOCK = "Lock displays",
	OPT_MINIMAP_BUTTON = "Minimap button",

	-- Talent reset price, under the class trainer's window
	RESPEC_TITLE = "Talent reset",
	RESPEC_CLASS = "Class talents",
	RESPEC_LEGACY = "Legacy talents",
	RESPEC_LAST = "Last one %s ago, for %s",
	RESPEC_NOW = "Now: %s",
	RESPEC_NOW_ABOUT = "Now: about %s",
	RESPEC_DROPS = "Drops to %s %s (in %s)",
	RESPEC_LOWEST = "It's at its lowest",
	RESPEC_ASKED = "The trainer asked %s, %s ago",
	RESPEC_UNKNOWN = "%s doesn't know when you last reset yet: it writes it down the next time you pay for one.",
	RESPEC_TODAY = "today at %s",
	RESPEC_TOMORROW = "tomorrow at %s",
	RESPEC_ON = "on %s at %s",
	RESPEC_WEEKDAYS = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" },
	RESPEC_MINUTES = "%d min",
	RESPEC_HOURS = "%d h",
	RESPEC_DAYS = "%d days",

	-- Minimap button
	TIP_LEFT = "Left click: options",
	TIP_RIGHT_UNLOCK = "Right click: move the displays",
	TIP_RIGHT_LOCK = "Right click: lock the displays",
	TIP_DRAG = "Drag: move this button",

	HELP = {
		"|cffc69b6dWarriorGod|r commands:",
		"  /warriorgod  - options (or click the minimap button)",
		"  /warriorgod unlock | lock  - move the displays",
		"  /warriorgod overpower  - try the Overpower, Revenge, Execute and Victory Rush icons, and what the game says of each",
		"  /warriorgod procs  - try the drawings of the procs your talents give, and what each watches",
		"  /warriorgod cooldowns  - try the pulse of the big cooldowns you know",
		"  /warriorgod debuffs  - try the row of your effects on the target",
		"  /warriorgod interrupt  - try the interrupt warning, and what the game says now",
		"  /warriorgod swing  - try the swing timers",
		"  /warriorgod buffs  - what the addon sees of Battle Shout and your food",
		"  /warriorgod gather  - turn on or off the reminder for Find Herbs or Find Minerals (Herbalism or Mining)",
		"  /warriorgod range  - what each range check says about your target",
		"  /warriorgod meters | yards  - the range in metres or yards",
		"  /warriorgod respec  - when the talent reset price drops",
		"  /warriorgod button  - show or hide the minimap button",
	},
}

if GetLocale() == "esES" or GetLocale() == "esMX" then
	L.SUBTITLE = "Mejoras para guerreros"
	L.NOT_IN_COMBAT = "no en combate: vuelve a probar cuando acabe la pelea."
	L.UNLOCKED = "avisos desbloqueados: arrástralos donde quieras. /warriorgod bloquear cuando acabes."
	L.LOCKED = "avisos bloqueados."
	L.ONLY_WARRIOR = "estos avisos son de guerrero: con este personaje no hay nada suyo que mover."
	L.REMINDERS = "Recordatorios"
	L.CLICK_CAST = "Clic: lanzar %s"

	L.SHOUT_REPORT = "Grito de batalla: %s."
	L.BUFFS_HIDDEN = "el juego esconde tus bufos en combate: vuelve a probar fuera de él."
	L.BUFF_LEFT = "%s, le quedan %s"
	L.BUFF_ON = "%s, sin final"
	L.BUFF_NONE = "sin poner"
	L.BUFF_UNKNOWN = "aún sin ver"
	L.BUFF_NOT_KNOWN = "sin aprender"
	L.FOOD_NAME = "Comida"
	L.FOOD_MISSING = "Sin exp de comida"
	L.FOOD_REPORT = "bufo de comida: %s."
	L.FOOD_STOCK = "comida de exp en tus bolsas: %s"
	L.FOOD_ON = "sí"
	L.FOOD_OFF = "no"
	L.FOOD_MAX_LEVEL = "no (a tu nivel ya no ganas experiencia)"
	L.WELL_FED = "Bien alimentado"
	L.CLICK_FOOD = "Clic: tu comida de exp"
	L.CLICK_EAT = "Clic: comerla"
	L.NO_XP_FOOD = "No llevas comida de exp"

	L.REACTIVE_NAME = "Abrumar listo"
	L.REACTIVE_REPORT = "%s: el juego dice que se puede lanzar: %s; en su propia reutilización: %s."
	L.REACTIVE_NOT_KNOWN = "%s: sin aprender."

	L.COOLDOWNS_NAME = "Cooldown listo"
	L.DEBUFFS_NAME = "Efectos en tu objetivo"
	L.DEBUFF_NOT_KNOWN = "%s: sin aprender."
	L.DEBUFF_NOT_READY = "%s aún no está montado: el addon lo monta fuera de combate."
	L.INTERRUPT_NAME = "Interrumpir"
	L.INTERRUPT = "¡INTERRUMPE!"
	L.INTERRUPT_REPORT = "tu objetivo lanza algo: %s; no se puede interrumpir: %s; lista: %s."
	L.STANCE_NO_SHIELD = "Actitud defensiva sin escudo: sin Bloqueo con escudo ni Golpe con escudo, y un 10% menos de daño."
	L.STANCE_TANK = "Vas de tanque (pestaña Agro) y no estás en Actitud defensiva."
	L.STANCE_DPS = "Vas de daño (pestaña Agro) y estás en Actitud defensiva: un 10% menos de daño."
	L.PROCS_NAME = "Procs"
	L.PROCS_WATCHING = "%s: vigilando los hechizos %s."
	L.PROCS_NOT_READY = "%s aún no está montado: el addon lo monta fuera de combate."
	L.PROCS_REFUSED = "el juego no aceptó las animaciones de %s, así que no saldrá."
	L.PROCS_NOT_LEARNED = "%s: no tienes su talento, así que no se vigila."

	L.SWING_NAME = "Barras de golpe"
	L.BARRIER_NAME = "Escudo"

	L.RANGE = {
		melee = "Cuerpo a cuerpo",
		close = "Muy cerca",
		charge = "A tiro de Carga",
		out = "Fuera de alcance",
	}
	L.RANGE_NO_TARGET = "no tienes objetivo."
	L.RANGE_REPORT = "%s a %d-%d yd; %s llega a %d yd y dice %s; al alcance de tu arma: %s."
	L.RANGE_STEPS = "comprobaciones: "
	L.RANGE_LOADING = "(faltan por cargar algunos objetos de distancia)"
	L.RANGE_YES = "sí"
	L.RANGE_NO = "no"
	L.UNITS_SET = "distancia en %s."
	L.THREAT = "AGRO %d%%"
	L.THREAT_PULLED = "¡TIENES EL AGRO!"
	L.THREAT_LOST = "¡SIN AGRO!"
	L.THREAT_LOST_PCT = "¡SIN AGRO! %d%%"
	L.THREAT_NAME = "Agro"

	L.TAB_COMBAT = "Combate"
	L.TAB_PROCS = "Procs"
	L.TAB_SWING = "Golpes"
	L.TAB_BUFFS = "Recordatorios"
	L.TAB_RANGE = "Distancia"
	L.TAB_THREAT = "Agro"
	L.TRY = "Probar"
	L.OPT_TEST = "Ver cómo queda"
	L.SEC_REACTIVE = "Cuando puedes usarlos"
	L.OPT_REACTIVE_ON = "Su icono en grande en el centro cuando puedes usarlos"
	L.OPT_REACTIVE_OVERPOWER = "%s, cuando tu objetivo esquiva"
	L.OPT_REACTIVE_REVENGE = "%s, cuando bloqueas, esquivas o paras"
	L.OPT_REACTIVE_EXECUTE = "%s, con tu objetivo por debajo del 20%% de vida"
	L.OPT_REACTIVE_VICTORY = "%s, durante 20 segundos tras una muerte que da experiencia"
	L.OPT_REACTIVE_STAY = "Que se quede mientras puedas usarlo (si no, solo aparece y se desvanece)"
	L.OPT_PULSE_SIZE = "Tamaño"
	L.OPT_PULSE_ALPHA = "Intensidad (%)"
	L.OPT_PULSE_COLOR = "Color del destello de detrás"
	L.REACTIVE_HINT = "Es el propio juego el que dice cuándo se puede lanzar cada uno, también en combate: Abrumar en Actitud de batalla (Bloodthrill también lo abre), Revancha en Actitud defensiva, Ejecutar en Actitud de batalla o rabiosa, Victory Rush en cualquiera (se aprende a nivel 20), y solo con la ira que piden. Su propia reutilización lo esconde. Puedes arrastrarlo con el botón Mover avisos."
	L.OPT_PROC_FLURRY = "Viento a los dos lados mientras dure %s"
	L.OPT_PROC_ENRAGE = "Brasas que suben detrás de ti mientras dure %s"
	L.OPT_PROC_THRILL = "Una diana a tus pies mientras %s te deja usar Abrumar"
	L.OPT_PROC_GORE = "Un halo que late a tu alrededor mientras %s cura tus golpes"
	L.OPT_PROC_CRAZE = "Luces suaves que suben desde tus pies mientras %s te cura"
	L.OPT_PROC_COLOR = "Color"
	L.SEC_LOOK = "Aspecto"
	L.OPT_PROCS_SIZE = "Tamaño (%)"
	L.OPT_PROCS_X = "Izquierda o derecha"
	L.OPT_PROCS_Y = "Abajo o arriba"
	L.OPT_PROCS_GAP = "Separación entre los dos lados del viento"
	L.OPT_PROCS_ALPHA = "Intensidad al salir (%)"
	L.OPT_PROCS_CALM = "Intensidad después, mientras dura (%)"
	L.OPT_PROCS_TIMER = "Los segundos que les quedan"
	L.OPT_PROCS_TIMER_SIZE = "Tamaño del número"
	L.PROCS_HINT = "Flurry: tus 3 próximos golpes un 30% más rápidos. Enrage: un 10% más de daño físico durante 12 segundos. Bloodthrill (Armas): tu Desgarrar te dejó usar Abrumar. Gore Drinker: tus 3 próximos golpes te curan. Blood Craze: recuperas un 3% de vida en 6 segundos. Solo se vigilan los de los talentos que tienes. Un golpe de efecto al salir y después más tranquilo mientras dura. Los muestra el propio juego, así que también salen en combate; lo que cambies en una pelea se aplica al acabar. También puedes arrastrarlos con el botón Mover avisos."
	L.SEC_COOLDOWNS = "Cooldowns grandes que vuelven"
	L.OPT_COOLDOWNS_ON = "Su icono en grande en el centro cada vez que uno vuelve a estar listo"
	L.COOLDOWNS_HINT = "Solo los que conoces. En combate Forever esconde cuánto le falta a un cooldown, pero no si está corriendo: sale cuando acaba, nunca por el global. Si vuelven varios a la vez, salen uno detrás de otro. Puedes arrastrarlo con el botón Mover avisos."
	L.TAB_TARGET = "Objetivo"
	L.SEC_DEBUFFS = "Tus efectos en el objetivo"
	L.OPT_DEBUFFS_ON = "Iconos pequeños con los segundos que les quedan (y las cargas de Hender armadura)"
	L.DEBUFFS_HINT = "Solo los tuyos y solo de los hechizos que conoces. Los dibuja el propio juego, así que salen en combate; lo que muestra no se puede mover en una pelea, así que la fila se queda donde la pongas con el botón Mover avisos."
	L.SEC_INTERRUPT = "Interrumpir"
	L.OPT_INTERRUPT_ON = "Cuando tu objetivo lanza algo y puedes interrumpirlo: su icono encima del objetivo, con ¡INTERRUMPE!"
	L.INTERRUPT_HINT = "Forever puede esconder qué lanza tu objetivo, pero no si lanza algo. Lista: tu actitud (Zurrar en Actitud rabiosa, Golpe con escudo en Actitud de batalla o defensiva con escudo), la ira que pide, sin reutilización y al alcance. Si el juego esconde si se puede interrumpir, avisa igual."
	L.SEC_STANCE = "Actitud equivocada"
	L.OPT_STANCE_ON = "Un aviso en la fila cuando tu actitud parece la equivocada (en combate, o con un enemigo seleccionado)"
	L.OPT_STANCE_SHIELD = "%s sin escudo"
	L.OPT_STANCE_ROLE = "No es la actitud del rol que elegiste en la pestaña Agro (tanque o daño)"
	L.STANCE_HINT = "Muestra la actitud a la que cambiar; fuera de combate, un clic la pone. Con el rol según tu actitud, solo puede salir la del escudo."
	L.SEC_BARRIER = "Escudos"
	L.OPT_BARRIER = "Una barra con lo que le queda a un escudo que llevas: pociones de protección, y el %s o el %s de un sacerdote"
	L.OPT_BARRIER_POTIONS = "Las pociones de protección, del color de su escuela"
	L.OPT_BARRIER_WIDTH = "Ancho"
	L.OPT_BARRIER_HEIGHT = "Alto"
	L.OPT_BARRIER_TEXT = "Mostrar cuánto absorbe todavía"
	L.OPT_BARRIER_TIME = "Mostrar el tiempo que le queda"
	L.OPT_BARRIER_ICON = "El icono del escudo al lado"
	L.OPT_SHIELD_COLOR = "Color de %s"
	L.BARRIER_HINT = "El guerrero no tiene escudos propios en Forever. Una poción de protección pone la barra en marcha al bebértela, también en combate. El escudo de un sacerdote (Palabra de poder: escudo, o Divine Aegis de una cura crítica) solo sale si te lo ponen fuera de combate: en una pelea Forever lo esconde. El juego solo da el total de todos los escudos que llevas: con dos a la vez la barra muestra los dos, del color del último. Muévela con el botón Mover avisos."
	L.SEC_SWING = "Barras de golpe"
	L.OPT_SWING_ON = "Una barra para el golpe de cada arma"
	L.OPT_SWING_MAIN = "Mano derecha"
	L.OPT_SWING_OFF = "Mano izquierda"
	L.OPT_SWING_QUEUED = "La barra de la mano derecha en otro color con %s o %s en cola"
	L.OPT_SWING_BLIZZARD = "Ocultar las barras de golpe del juego"
	L.OPT_SWING_WIDTH = "Ancho"
	L.OPT_SWING_HEIGHT = "Alto"
	L.OPT_SWING_TIME = "Mostrar los segundos hasta el próximo golpe"
	L.OPT_SWING_ICON = "El icono del arma al lado"
	L.OPT_SWING_COLOR = "Color: %s"
	L.OPT_SWING_QUEUED_COLOR = "Color con un ataque en cola"
	L.SWING_HINT = "Cada barra empieza apagada y se enciende según llega su golpe, con un destello al salir. Se ve mientras atacas y un momento después. Gris: tu objetivo está fuera del alcance de esa arma. Puedes arrastrarlas con el botón Mover avisos."
	L.OPT_SHOUT_ON = "Recordarme %s cuando me falte o se esté acabando"
	L.OPT_SHOUT_WARN = "Avisar antes de que se acabe (segundos)"
	L.OPT_SHOUT_ALWAYS = "También sin enemigo seleccionado, fuera de combate"
	L.OPT_CLICK = "Hacer clic en el recordatorio para gritar (fuera de combate)"
	L.SHOUT_HINT = "Sale en combate, y antes de él con un enemigo seleccionado, que es cuando gritarías. En combate Forever esconde tus bufos, así que un grito que lanzas cuenta desde ese momento: 3 minutos. Gris: te falta. En color, con sus segundos: se está acabando."
	L.SEC_FOOD = "Comida"
	L.OPT_FOOD_ON = "Un aviso pequeño cuando no llevo Bien alimentado (+5% de exp por muerte)"
	L.SEC_REAGENTS = "Reactivos"
	L.OPT_REAGENTS = "Avisarme cuando me queden pocos reactivos, salvo que lleve %s"
	L.REAGENTS_HINT = "El guerrero no gasta reactivos en Forever, así que hoy no sale nunca: está, como en el resto de la familia, por si eso cambia. Va junto al chat con el de la comida, fuera de combate."
	L.SEC_GROUP_BUFFS = "Bufos de grupo"
	L.OPT_GROUP_BUFFS = "En grupo, mis bufos que le faltan a alguien: con un clic se lo lanzo (fuera de combate)"
	L.GROUP_BUFFS_HINT = "El guerrero no tiene bufos de grupo que dar en Forever (el Grito de batalla tiene su propio aviso), así que hoy no sale nunca: está, como en el resto de la familia, por si eso cambia."
	L.SEC_REPAIR = "Reparaciones y bolsas"
	L.OPT_REPAIR = "Avisarme cuando el equipo se gaste o las bolsas se llenen (junto al chat, fuera de combate)"
	L.OPT_REPAIR_LOW = "Equipo por debajo del (%)"
	L.OPT_REPAIR_BAGS = "Huecos libres en las bolsas, o menos"
	L.SEC_GATHER = "Rastreo de recolección"
	L.OPT_GATHER = "Herboristería o Minería: recordarme poner %s o %s fuera de mazmorras"
	L.GATHER_ON = "aviso de rastreo de recolección activado."
	L.GATHER_OFF = "aviso de rastreo de recolección desactivado."
	L.SEC_RESPEC = "Instructor de clase"
	L.OPT_RESPEC = "Cuándo baja el precio de reiniciar talentos, bajo la ventana del instructor"
	L.RESPEC_HINT = "Blizzard no lo publica: los jugadores cuentan que sube un escalón con cada reinicio (1, 5, 10 y luego 5 g más hasta 50 g) y baja uno por cada semana desde el último. El precio que pide el instructor es el real."
	L.SEC_DISTANCE = "Distancia"
	L.OPT_RANGE_ON = "Mostrar la distancia a tu objetivo"
	L.OPT_ONLY_COMBAT = "Solo en combate"
	L.OPT_SHOW_STATE = "Mostrar el estado debajo del número"
	L.OPT_CHARGE_GLOW = "Brillar mientras el objetivo está a tiro de %s"
	L.OPT_DISPLAY = "Mostrar"
	L.DISPLAY = { number = "Un número (18 yd)", bracket = "Entre dos comprobaciones (15-20 yd)" }
	L.OPT_UNITS = "Unidades"
	L.UNITS = { yards = "Yardas", meters = "Metros" }
	L.OPT_FONT = "Letra"
	L.FONTS = { fredoka = "Fredoka", changa = "Changa", game = "La del juego" }
	L.OPT_STYLE = "Estilo"
	L.STYLE = { text = "Número", icon = "Cuadrado de color", both = "Los dos" }
	L.OPT_POSITION = "Dónde"
	L.POSITION = { plate = "En la placa del objetivo", free = "Donde yo la ponga" }
	L.OPT_PLATE_SIDE = "Lado de la placa"
	L.PLATE_SIDE = { top = "Encima", bottom = "Debajo", left = "Izquierda", right = "Derecha" }
	L.OPT_PLATE_GAP = "Separación de la placa"
	L.OPT_SIZE = "Tamaño"
	L.PREVIEW_HINT = "Haz clic en un estado para cambiar su color"
	L.SEC_THREAT = "Agro en grupo"
	L.OPT_THREAT = "Avisarme del agro"
	L.OPT_ROLE = "Vas de"
	L.ROLE = { auto = "Tanque en %s", dps = "Daño, nunca de tanque", tank = "Tanque, siempre" }
	L.OPT_THREAT_PCT = "Haciendo daño, avisar desde (% de la amenaza del tanque)"
	L.THREAT_HINT = "Haciendo daño: AGRO 92% antes de quitárselo al tanque y ¡TIENES EL AGRO! cuando se lo quitas. De tanque: ¡SIN AGRO! cuando tu objetivo va a por otro. Solo siempre tienes tú el agro, así que esto solo sale en grupo."
	L.UNLOCK = "Mover avisos"
	L.LOCK = "Bloquear avisos"
	L.OPT_MINIMAP_BUTTON = "Botón del minimapa"

	L.RESPEC_TITLE = "Reinicio de talentos"
	L.RESPEC_CLASS = "Talentos de clase"
	L.RESPEC_LEGACY = "Talentos de legado"
	L.RESPEC_LAST = "El último, hace %s, por %s"
	L.RESPEC_NOW = "Ahora: %s"
	L.RESPEC_NOW_ABOUT = "Ahora: unos %s"
	L.RESPEC_DROPS = "Baja a %s %s (en %s)"
	L.RESPEC_LOWEST = "Ya está en lo más bajo"
	L.RESPEC_ASKED = "El instructor te pidió %s hace %s"
	L.RESPEC_UNKNOWN = "%s aún no sabe cuándo reiniciaste por última vez: lo apunta la próxima vez que pagues uno."
	L.RESPEC_TODAY = "hoy a las %s"
	L.RESPEC_TOMORROW = "mañana a las %s"
	L.RESPEC_ON = "el %s a las %s"
	L.RESPEC_WEEKDAYS = { "domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado" }
	L.RESPEC_MINUTES = "%d min"
	L.RESPEC_HOURS = "%d h"
	L.RESPEC_DAYS = "%d días"

	L.TIP_LEFT = "Clic izquierdo: opciones"
	L.TIP_RIGHT_UNLOCK = "Clic derecho: mover los avisos"
	L.TIP_RIGHT_LOCK = "Clic derecho: bloquear los avisos"
	L.TIP_DRAG = "Arrastrar: mover este botón"

	L.HELP = {
		"Comandos de |cffc69b6dWarriorGod|r:",
		"  /warriorgod  - opciones (o clic en el botón del minimapa); también /guerrero",
		"  /warriorgod desbloquear | bloquear  - mover los avisos",
		"  /warriorgod abrumar  - probar los iconos de Abrumar, Revancha, Ejecutar y Victory Rush, y qué dice el juego de cada uno",
		"  /warriorgod procs  - probar los dibujos de los procs que te dan tus talentos, y qué vigila cada uno",
		"  /warriorgod cds  - probar el aviso de los cooldowns grandes que conoces",
		"  /warriorgod objetivo  - probar la fila de tus efectos en el objetivo",
		"  /warriorgod interrumpir  - probar el aviso de interrumpir, y qué dice el juego ahora",
		"  /warriorgod golpes  - probar las barras de golpe",
		"  /warriorgod bufos  - lo que el addon ve del Grito de batalla y de tu comida",
		"  /warriorgod recoleccion  - activar o quitar el aviso de Buscar hierbas o Buscar minerales (Herboristería o Minería)",
		"  /warriorgod rango  - qué dice cada comprobación de distancia de tu objetivo",
		"  /warriorgod metros | yardas  - la distancia en metros o en yardas",
		"  /warriorgod talentos  - cuándo baja el precio de reiniciar talentos",
		"  /warriorgod boton  - mostrar u ocultar el botón del minimapa",
	}
end

ns.L = L
