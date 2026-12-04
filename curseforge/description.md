# WarriorGod

*Quality of life for warriors in WoW Forever · Mejoras para guerreros en WoW Forever*

### At a glance

- ⚔️ **Overpower, Revenge, Execute and Victory Rush**: their icon pops up big in the middle the moment you can use them
- ⏳ **Big cooldowns back**: Shield Wall, Recklessness, Retaliation, Death Wish, Last Stand... pop up in the middle as they're ready again
- 🎯 **Your debuffs on the target**: Sunder Armor (with its stacks), Rend, Thunder Clap, Demoralizing Shout, Hamstring, Mortal Strike and Deep Wounds, with their seconds
- ✋ **Interrupt now**: your target casts and Pummel or Shield Bash is ready: its icon over the target, with INTERRUPT!
- 🛡️ **Wrong stance**: Defensive Stance without a shield, or not the stance of your role; one click to switch out of combat
- 🔥 **The procs of your talents drawn around you**: wind up both sides with Flurry, embers rising behind you with Enrage, a target at your feet when Bloodthrill lets you Overpower, a halo beating around you with Gore Drinker and soft lights rising with Blood Craze, each with the seconds it has left. Only those your build has
- ⏱️ **Swing timers**: main and off hand, in another colour with Heroic Strike or Cleave queued
- 🛡️ **Shield bar**: what's left of a protection potion (in its school's colour) or a priest's Power Word: Shield
- 📯 **Battle Shout reminder**: when it's missing or running out, in a fight or with an enemy targeted. Click it to shout
- 🔧 **Repairs and bags**: your gear under 25% or your bags nearly full (you choose both), beside the chat; a merchant who repairs says how worn you are
- 🌿 **Gathering tracking**: herbalist or miner without Find Herbs or Find Minerals on, out in the world? Click to turn it on
- 🍖 **Well Fed** (+5% XP from kills in Forever): a small reminder, and one click on your XP food
- 📏 **Range to your target**: melee, too close to Charge, in Charge range or out of range, on the target's nameplate
- ⚠️ **Aggro**: doing damage, before you pull it off the tank; tanking, when your target goes for someone else
- 💰 **Talent reset price**: at your trainer, when the price of resetting your talents drops

### De un vistazo

- ⚔️ **Abrumar, Revancha, Ejecutar y Victory Rush**: su icono sale en grande en el centro en cuanto puedes usarlos
- ⏳ **Cooldowns grandes que vuelven**: Muro de escudo, Temeridad, Represalia, Deseo de muerte, Última carga... salen en el centro cuando vuelven a estar listos
- 🎯 **Tus efectos en el objetivo**: Hender armadura (con sus cargas), Desgarrar, Atronar, Grito desmoralizador, Seccionar, Golpe mortal y Heridas profundas, con sus segundos
- ✋ **Interrumpir**: tu objetivo lanza algo y Zurrar o Golpe con escudo están listos: su icono encima del objetivo, con ¡INTERRUMPE!
- 🛡️ **Actitud equivocada**: Actitud defensiva sin escudo, o no la de tu rol; con un clic cambias fuera de combate
- 🔥 **Los procs de tus talentos dibujados a tu alrededor**: viento a los dos lados con Flurry, brasas que suben detrás de ti con Enrage, una diana a tus pies cuando Bloodthrill te deja usar Abrumar, un halo que late con Gore Drinker y luces suaves que suben con Blood Craze, cada uno con los segundos que le quedan. Solo los de tu build
- ⏱️ **Barras de golpe**: mano derecha y mano izquierda, en otro color con Golpe heroico o Rajar en cola
- 🛡️ **Barra de escudos**: lo que le queda a una poción de protección (del color de su escuela) o al Palabra de poder: escudo de un sacerdote
- 📯 **Aviso de Grito de batalla**: cuando te falta o se acaba, en combate o con un enemigo seleccionado. Con un clic gritas
- 🔧 **Reparaciones y bolsas**: tu equipo por debajo del 25 % o las bolsas casi llenas (tú eliges las dos cosas), junto al chat; un vendedor que repara te dice cómo está tu equipo
- 🌿 **Rastreo de recolección**: ¿herborista o minero sin Buscar hierbas ni Buscar minerales puesto en el mundo abierto? Un clic y lo pones
- 🍖 **Bien alimentado** (+5% de experiencia por muerte en Forever): un aviso pequeño, y con un clic tu comida de exp
- 📏 **Distancia al objetivo**: cuerpo a cuerpo, demasiado cerca para Cargar, a tiro de Carga o fuera de alcance, en la placa del objetivo
- ⚠️ **Agro**: haciendo daño, antes de quitárselo al tanque; de tanque, cuando tu objetivo va a por otro
- 💰 **Precio de reiniciar talentos**: en tu instructor, cuándo baja el precio de reiniciar los talentos

Everything is set up from the **minimap button** or `/warriorgod` (`/guerrero`). English and Spanish.
Todo se configura desde el **botón del minimapa** o con `/warriorgod` (`/guerrero`). En inglés y en español.

---

## In combat too

Forever hides your buffs, your target's debuffs and your cooldowns from addons during a fight, and keeps the combat log closed. WarriorGod works with what the game still tells: whether a spell can be cast right now (Overpower, Revenge, Execute, Victory Rush, your interrupts), whether a cooldown is running, whether your target is casting, when each swing goes, and your procs and debuffs, which the game draws itself inside aura containers, as ForeverAuras does.

## In detail

- **Overpower, Revenge, Execute and Victory Rush**: the game says when each can be cast: Overpower after your target dodges (or Bloodthrill opens it), in Battle Stance; Revenge after you block, dodge or parry, in Defensive Stance; Execute with your target under 20% health; Victory Rush (a warrior's from level 20 in Forever) for 20 seconds after a kill that gives experience. It pops in with a shine and stays while you can use it (or only pops and fades, if you prefer). Its own cooldown hides it; the global cooldown doesn't. Size, strength and colour in the Combat tab; `/warriorgod overpower` tries them and says what the game reports for each.
- **Big cooldowns back**: the icon pops in, holds a moment and fades as it grows, with a shine behind it. Shield Wall, Last Stand, Recklessness, Retaliation, Death Wish, Challenging Shout and Intimidating Shout, each with its own switch (Bloodrage and Berserker Rage too, off at first). Only the ones you know; never for the global cooldown; several at once go one after another. `/warriorgod cds` shows it.
- **Your debuffs on the target**: small icons with a thin black edge in a row, each in its own place, with the seconds left and Sunder Armor's stacks. Only yours, and only the spells you know. The game draws them itself, so they work in combat; for the same reason the row stays where you put it (it can't follow the target's nameplate in a fight). The Target tab; `/warriorgod debuffs` shows it.
- **Interrupt now**: while your target casts or channels and Pummel (Berserker Stance) or Shield Bash (Battle or Defensive Stance, with a shield) is ready, off cooldown and in reach, its icon over the target's nameplate with INTERRUPT! under it. Forever may hide what your target casts, but not whether it casts; if it hides whether the cast can be interrupted, it warns anyway.
- **Wrong stance**: in a fight or with an enemy targeted, an icon in the row when you're in Defensive Stance without a shield, or, if you chose your role in the Aggro tab, not in its stance. It shows the stance to go to; out of combat a click puts it on.
- **Procs**: Flurry (your next 3 swings 30% faster), Enrage (10% more physical damage for 12 seconds), Bloodthrill (Arms: your Rend let you Overpower), Gore Drinker (your next 3 swings heal you) and Blood Craze (3% of your health back over 6 seconds). Only those whose talent you have are watched. A burst as each procs, calmer while it lasts, and the seconds it has left. Size, position, colours and strength in the Procs tab; `/warriorgod procs` shows them.
- **Swing timers**: a bar per weapon (a shield isn't one), dim at first and lighting up as the swing comes, a flash when it goes. Grey when your target is out of that weapon's reach. The game's own swing timers are hidden while these show (you can keep them).
- **Shield bar**: a warrior has no shield of its own in Forever, so the bar is for the protection potions you drink (fire, frost, nature, shadow, arcane and holy, two minutes each) and a priest's Power Word: Shield or Divine Aegis. A potion starts it as you drink it, in combat too; a priest's shield shows if it goes on you out of combat (in a fight Forever hides it). Flat, with a one-pixel black edge and the shield's icon on its left; size, colour and the potions in the Combat tab.
- **Battle Shout**: grey when it's missing, in colour with its seconds in its last 15. Forever's Battle Shout lasts 3 minutes; in a fight the addon counts from your own shout.
- **Beside the chat, out of combat**: not Well Fed (a click opens your XP food, or eats it if you carry only one kind), your gear under 25% and your bags with 2 free slots or fewer (you choose both lines). A merchant who repairs says in the chat how worn your gear is.
- **Gathering tracking**: herbalist or miner, out in the world, without Find Herbs or Find Minerals on: the one you had on last in the row, one click to turn it on.
- **Range**: green in melee (or in your weapon's reach, as the game says), yellow when too close to Charge, light blue and glowing in Charge range (Charge or Intercept say it), grey out of range. In yards or metres.
- **Aggro**: doing damage, AGGRO 92% before you pull it off the tank and YOU HAVE AGGRO! when you do; tanking (in Defensive Stance, or always if you say so), NO AGGRO! when your target is on someone else. Only in a group.
- **At your trainer**: a note under its window says when you last reset your talents, what it costs now, and when the price drops and to what. The game doesn't tell addons when you last reset, so WarriorGod writes down each reset you pay for from now on.
- Drag any display where you want it with **Move displays** (or `/warriorgod unlock`).

## Commands

- `/warriorgod` (or `/guerrero`): the options
- `/warriorgod unlock` · `lock`: move the displays
- `/warriorgod overpower` · `abrumar`: try the Overpower, Revenge, Execute and Victory Rush icons
- `/warriorgod procs`: try the drawings of the procs your talents give
- `/warriorgod cooldowns` · `cds`: try the pulse of your big cooldowns
- `/warriorgod debuffs` · `objetivo`: try the row of your effects on the target
- `/warriorgod interrupt` · `interrumpir`: try the interrupt warning
- `/warriorgod gather` · `recoleccion`: turn the gathering tracking reminder on or off
- `/warriorgod swing` · `golpes`: try the swing timers
- `/warriorgod buffs` · `bufos`: what the addon sees of Battle Shout and your food
- `/warriorgod range` · `rango`: what each range check says about your target
- `/warriorgod respec` · `talentos`: when the talent reset price drops

## License

GPLv3. The Fredoka One and Changa fonts are SIL Open Font License 1.1.
