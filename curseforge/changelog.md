# 1.2.7

- **No missing buffs in battlegrounds**: the row of buffs your group can give you no longer shows in battlegrounds or arenas, where the group is a raid too, even with the "also outside" option on.

# 1.2.6

- Missing buffs row: in a raid a blessing is only asked for while you carry none (with more paladins than blessings it asked all the time), and if the blessing you picked is already on you it offers one you lack.

# 1.2.5

- **One gathering reminder, not two**: with FarmGod installed and its tracking reminder on, this addon leaves that reminder to FarmGod, so Find Herbs or Find Minerals is never asked for twice. Without FarmGod, or with its reminder off, it shows here as before.

# 1.2.4

- With only one kind of XP food in your bags, a click on the "not Well Fed" reminder eats it straight away, without opening the list. With two kinds or more, the click opens the list as before.

# 1.2.3

- No more false "cooldown back" pulses in combat when the game won't say whether the global cooldown is running: a few abilities used one after another showed Shield Wall, Recklessness and the others cooling down together, and that could look like one of them coming back. Now, when they all cool down at once, none of that counts; one still cooling down once the others are ready is on its own cooldown, and it pops up when it's back.

# 1.2.2

- No more false "cooldown back" pulses after shooting a bow, a gun or a thrown weapon: each shot shows your abilities cooling down for a moment, and in combat, with its time hidden, that looked like their own cooldown. While you shoot, and for the last shot after you stop, it doesn't count.

# 1.2.1

- No more false "cooldown back" pulses in combat: instant abilities used one after another chain the global cooldown for longer than any one, and with its times hidden that could look like Shield Wall or Recklessness coming back. Now the global cooldown's own time never counts, and a big cooldown you used in a fight still pops up when it's really ready.
- Nor after a stun, a silence, a disarm or a school lockout: while it lasts the game shows every ability cooling down, and when it ended the pulse came for abilities that had never been on cooldown. A cooldown that was already running before the stun still pops up when it's ready.
- Fixed a Lua error in groups ("Auras cannot be accessed when secret while tainted"): the buffs of a group member who is in a fight are no longer read; they're looked at again when the fight is over.

# 1.2.0

- **Missing buffs row** in dungeons and raids: a small row with the buffs your group can give you and you don't have (Arcane Intellect with a mage in the group, Fortitude with a priest, Mark of the Wild with a druid, a blessing per paladin). Click one to ask for it in the group chat ("Missing Arcane Intellect"); the paladin's lets you pick the blessing to ask for, and remembers it. Your own class's buffs are left out, and nothing in combat. Drag it with Move displays; an option turns it off, another shows it outside dungeons too.

# 1.1.0

- **Repair at a merchant** (an option, off by default): talking to a merchant who repairs fixes everything you wear and carry with your money, and says in the chat what it cost; without enough money it says so. Only this class's addon does it, so with every ...God addon on you pay once.

# 1.0.3

- The interrupt warning no longer shows for casts that can't be interrupted (such as an Undead Ravager's Throw Bone). In combat Forever hides whether a cast can be interrupted from addons, so the game itself now decides whether you see the warning.
- The interrupt warning is smaller: 30 instead of 40. If you had changed its size, yours stays.

# 1.0.2

- With another class, WarriorGod shows nothing at all: no reminders, bars or samples, and nothing in the chat (at a vendor or a trainer, that class's own addon speaks) unless you type one of its commands. Move displays says it's only for a warrior. Only the options and the minimap button stay.

# 1.0.1

- Fixed Lua errors on login: some texts were written before they had a font (the seconds or count under the gathering, stance and group buff reminders).

# 1.0.0

- First release, for the warrior in WoW Forever. English and Spanish.
- **Overpower, Revenge, Execute and Victory Rush** pop up big in the middle the moment the game says you can use them, and stay while you can.
- **Big cooldowns back**: Shield Wall, Last Stand, Recklessness, Retaliation, Death Wish, Challenging Shout and Intimidating Shout pop up as they're ready again (Bloodrage and Berserker Rage if you want them), never for the global cooldown.
- **Your debuffs on the target**: Sunder Armor with its stacks, Rend, Thunder Clap, Demoralizing Shout, Hamstring, Mortal Strike and Deep Wounds, with the seconds they have left. Only yours, drawn by the game itself so they work in combat.
- **Interrupt now**: while your target casts and Pummel or Shield Bash is ready and in reach, its icon over the target with INTERRUPT!
- **The procs of your talents drawn around you**: wind with Flurry, embers with Enrage, a target at your feet with Bloodthrill, a beating halo with Gore Drinker and rising lights with Blood Craze, each with its countdown. Only those your build has.
- **Swing timers** for both hands, in another colour with Heroic Strike or Cleave queued.
- **Shield bar** for protection potions and a priest's Power Word: Shield or Divine Aegis.
- **Reminders you can click**: Battle Shout, the wrong stance (Defensive Stance without a shield, or not your role's), and Find Herbs or Find Minerals out in the world.
- **Beside the chat**: Well Fed (+5% XP in Forever) with your XP food, gear wearing out and bags filling up.
- **Range to your target** with Charge range, and **aggro warnings** for damage and for tanks.
- **Talent reset price** at your trainer.
