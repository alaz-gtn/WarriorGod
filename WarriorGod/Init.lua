local addonName, ns = ...
local L = ns.L

-- The warrior's class colour (#C69B6D), for the family's shared files (Respec.lua's note)
ns.ACCENT = { 0.78, 0.61, 0.43 }

-- Settings: whatever is missing from the saved ones is filled in from here
local defaults = {
	-- Battle Shout above you while it's missing or running out
	shout = {
		enabled = true,
		warn = 15, -- seconds before it ends
		always = false, -- also with nothing to fight: by default only in a fight or with an enemy targeted
		click = true, -- clicking it shouts, out of combat
	},
	-- A small reminder beside the chat when you aren't Well Fed (+5% XP from kills in Forever)
	food = { enabled = true },
	-- Reagents running low (Reagents.lua, the same in every ...God addon). A warrior spends none in
	-- Forever: it's there should that change
	reagents = { enabled = true, buy = false },
	-- Buffs of yours someone in your group lacks (GroupBuffs.lua: none for a warrior today)
	groupBuffs = { enabled = true },
	-- Gear wearing out (under low %) and bags filling up (bags free slots or fewer), Repair.lua
	repair = { enabled = true, low = 25, bags = 2, auto = false },
	groupNeeds = { enabled = true, anywhere = false, blessing = "wisdom" },
	-- Herbalism or Mining: their tracking, out in the world. last: the one you had on last
	gather = { enabled = true },
	-- Overpower, Revenge and Execute: their icon big in the middle when you can use them
	reactive = {
		enabled = true,
		overpower = true,
		revenge = true,
		execute = true,
		victory = true, -- Victory Rush, after a kill
		stay = true, -- it stays up while you can use it; off, it only pops and fades
		size = 64,
		alpha = 90, -- %
		color = { r = 1, g = 0.55, b = 0.2 }, -- the shine behind it
	},
	-- The big cooldowns coming back: each one's icon big in the middle, fading fast
	cooldowns = {
		enabled = true, size = 80, alpha = 90,
		color = { r = 1, g = 0.7, b = 0.3 }, -- the shine behind it
		shieldWall = true, lastStand = true, recklessness = true, retaliation = true, deathWish = true,
		challenging = true, intimidating = true,
		bloodrage = false, berserkerRage = false, -- short ones: they'd come back all the time
	},
	-- Your effects on your target, small, with their seconds
	debuffs = {
		enabled = true, size = 26,
		sunder = true, rend = true, thunder = true, demo = true, hamstring = true, mortal = true, wounds = true,
	},
	-- Pummel or Shield Bash ready while your target casts
	interrupt = { enabled = true, size = 30, anchor = "plate", pummel = true, bash = true },
	-- The wrong stance, in the row of reminders
	stance = { enabled = true, noShield = true, role = true },
	-- The procs, drawn around you: wind up both sides with Flurry, embers rising behind you with
	-- Enrage, a target at your feet with Bloodthrill, a beating halo with Gore Drinker, rising lights
	-- with Blood Craze. Only those whose talent you have
	procs = {
		size = 40, -- %: around your character, not over half the screen
		gap = 140, -- from the middle to each side of the wind
		alpha = 60, -- the burst as it procs, %
		calm = 20, -- afterwards, while it lasts: fainter, %
		timer = true, -- the seconds they have left
		timerSize = 20,
		flurry = { enabled = true, color = { r = 0.78, g = 0.61, b = 0.43 } }, -- the warrior's tan
		enrage = { enabled = true, color = { r = 1, g = 0.22, b = 0.1 } },
		thrill = { enabled = true, color = { r = 1, g = 0.72, b = 0.2 } },
		gore = { enabled = true, color = { r = 0.72, g = 0.06, b = 0.1 } }, -- dark red
		craze = { enabled = true, color = { r = 0.35, g = 0.95, b = 0.45 } }, -- a soft green
		learned = {}, -- other spells the addon saw by those names: which proc each is
		ignored = {}, -- ones it saw always on: a passive, not the proc
	},
	-- What's left of a shield on you: a protection potion, or a priest's Power Word: Shield (a warrior
	-- has none of its own in Forever)
	barrier = {
		enabled = true, width = 160, height = 14, text = true, time = true,
		icon = true, -- the shield's icon on a tag at its left end
		potions = true, -- the protection potions: each absorbs a school's damage for 2 minutes
		color = { r = 0.78, g = 0.61, b = 0.43 }, -- a shield the addon can't tell: the warrior's tan
		colors = {
			powerWord = { r = 1, g = 0.92, b = 0.6 }, -- a priest's Power Word: Shield
			aegis = { r = 1, g = 0.98, b = 0.85 }, -- a priest's Divine Aegis: whiter
			-- The mage's, as in MageGod (they can't go on a warrior)
			barrier = { r = 0.52, g = 0.78, b = 0.92 },
			manaShield = { r = 0.6, g = 0.5, b = 1 },
			fireWard = { r = 1, g = 0.5, b = 0.15 },
			frostWard = { r = 0.75, g = 0.95, b = 1 },
			fire = { r = 1, g = 0.42, b = 0.1 },
			frost = { r = 0.45, g = 0.75, b = 1 },
			nature = { r = 0.4, g = 0.85, b = 0.3 },
			shadow = { r = 0.62, g = 0.38, b = 0.85 },
			arcane = { r = 0.85, g = 0.55, b = 1 },
			holy = { r = 1, g = 0.85, b = 0.35 },
		},
	},
	-- A bar for each weapon's swing
	swing = {
		enabled = true, main = true, off = true,
		hideBlizzard = true, -- the game's own swing timers off while these show
		queued = true, -- the main hand's bar in another colour with Heroic Strike or Cleave queued
		width = 180, height = 14,
		time = true, icon = true,
		colors = {
			main = { r = 0.78, g = 0.61, b = 0.43 },
			off = { r = 0.62, g = 0.47, b = 0.33 },
			queued = { r = 1, g = 0.3, b = 0.12 },
		},
	},
	range = {
		enabled = true,
		threat = true,
		threatPct = 90, -- warn from this % of the tank's threat, as the game's tooltip shows it
		role = "auto", -- auto (Defensive Stance tanks) | dps | tank
		onlyCombat = false,
		style = "text", -- text | icon | both
		anchor = "plate", -- plate | free
		plateSide = "top", -- top | bottom | left | right
		plateGap = 2,
		units = "yards", -- yards | meters
		display = "number", -- number | bracket
		font = "fredoka", -- fredoka | changa | game
		showState = false,
		chargeGlow = true, -- glowing while the target is in Charge range
		textSize = 26,
		colors = {
			melee = { r = 0.3, g = 1, b = 0.3 },
			close = { r = 1, g = 0.82, b = 0 },
			charge = { r = 0.45, g = 0.8, b = 1 },
			out = { r = 0.6, g = 0.6, b = 0.6 },
		},
	},
	-- At the class trainer: when the talent reset price drops. The trainer options seen to lead to the reset
	respec = { enabled = true, options = {} },
	minimapButton = { hide = false, angle = 190 },
	positions = {},
}
ns.DEFAULTS = defaults

local SETTINGS_VERSION = 2

local function Fill(saved, default)
	for k, v in pairs(default) do
		if saved[k] == nil then
			saved[k] = type(v) == "table" and Fill({}, v) or v
		elseif type(v) == "table" and type(saved[k]) == "table" then
			Fill(saved[k], v)
		end
	end
	return saved
end

-- The chat, for a warrior. Every ...God addon loads for every class, and the family's shared files
-- talk at vendors and trainers for whatever class you play: with another class only that class's
-- addon speaks, unless you typed a command of this one (ns.inCommand, set around it)
function ns.Print(msg)
	if not (ns.inCommand or ns.IsWarrior()) then return end
	print(L.PREFIX .. msg)
end

-- Fonts as shared font objects, one per file, size and outline, applied with SetFontObject.
-- Each text loading the font file itself (SetFont on the FontString) left some texts undrawn in
-- Forever: FarmGod's tabs, 23 Nov 2026, had their text, shown, at full alpha and with a width,
-- and nothing on screen. The game's font goes in first, so a font that can't load still shows
local fontObjects, fontCount = {}, 0
ns.THIN_FONT = "Fonts\\ARIALN.TTF" -- the game's narrow font, for small numbers that shouldn't weigh
function ns.UseFont(fontString, file, size, flags)
	local gameFont = GameFontNormal:GetFont()
	file, flags = file or gameFont, flags or ""
	local key = file .. "|" .. size .. "|" .. flags
	local font = fontObjects[key]
	if not font then
		fontCount = fontCount + 1
		font = CreateFont("WarriorGodFont" .. fontCount)
		font:SetFont(gameFont, size, flags)
		font:SetFont(file, size, flags)
		fontObjects[key] = font
	end
	-- The font object brings its own colour and shadow: the text keeps the ones it had
	local r, g, b, a = fontString:GetTextColor()
	local sx, sy = fontString:GetShadowOffset()
	local sr, sg, sb, sa = fontString:GetShadowColor()
	fontString:SetFontObject(font)
	if r then fontString:SetTextColor(r, g, b, a) end
	if sx then fontString:SetShadowOffset(sx, sy) end
	if sr then fontString:SetShadowColor(sr, sg, sb, sa) end
end

-- Forever hides some values from addons during combat
function ns.IsSecret(value)
	return issecretvalue and issecretvalue(value) or false
end

function ns.IsWarrior()
	return select(2, UnitClass("player")) == "WARRIOR"
end

function ns.SpellName(id)
	local name
	if C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(id) else name = (GetSpellInfo(id)) end
	if name and not ns.IsSecret(name) then return name end
end

function ns.SpellIcon(id, fallback)
	local icon
	if C_Spell and C_Spell.GetSpellTexture then icon = C_Spell.GetSpellTexture(id) elseif GetSpellTexture then icon = GetSpellTexture(id) end
	return icon or fallback
end

-- Do you know any of these ranks? Forever may give a spell other ids: then the spellbook
-- answers for its name
function ns.Knows(ids)
	for _, id in ipairs(ids) do
		local known
		if IsPlayerSpell then known = IsPlayerSpell(id) elseif IsSpellKnown then known = IsSpellKnown(id) end
		if known and not ns.IsSecret(known) then return true end
	end
	local name = ns.SpellName(ids[1])
	if name and C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(name)
		return type(info) == "table" and not ns.IsSecret(info)
	end
	return false
end

-- Your stance: battle | defensive | berserker, nil when the game doesn't say. The stance bar
-- answers in and out of combat; its spell says which one it is
local STANCES = { [2457] = "battle", [71] = "defensive", [2458] = "berserker" }
ns.STANCES = STANCES
function ns.Stance()
	if not (GetShapeshiftForm and GetShapeshiftFormInfo) then return end
	local index = GetShapeshiftForm()
	if type(index) ~= "number" or ns.IsSecret(index) or index <= 0 then return end
	-- The spell is the fourth thing it returns, or the fifth in older clients
	local _, _, _, fourth, fifth = GetShapeshiftFormInfo(index)
	for _, id in ipairs({ fourth, fifth }) do
		if type(id) == "number" and not ns.IsSecret(id) then
			if STANCES[id] then return STANCES[id] end
			-- Forever may number it otherwise: its name
			local name = ns.SpellName(id)
			for known, stance in pairs(STANCES) do
				if name and name == ns.SpellName(known) then return stance end
			end
		end
	end
end

-- The addon's round font over the game's one, in case it can't load (a new file needs the
-- game restarted)
ns.FONTS = {
	fredoka = "Interface\\AddOns\\WarriorGod\\media\\FredokaOne-Regular.ttf",
	changa = "Interface\\AddOns\\WarriorGod\\media\\Changa-Bold.ttf",
}
function ns.FancyFont(fontString, size, flags)
	ns.UseFont(fontString, ns.FONTS[ns.db.range.font], size, flags)
end

-- One pixel of the screen in a frame's own units: an edge one UI unit wide comes out blurry, or
-- not at all, depending on your UI scale
function ns.OnePixel(frame)
	if not (PixelUtil and PixelUtil.GetPixelToUIUnitFactor) then return 1 end
	local scale = frame:GetEffectiveScale()
	if ns.IsSecret(scale) or not scale or scale <= 0 then return 1 end
	return PixelUtil.GetPixelToUIUnitFactor() / scale
end

-- Each module adds the function that redraws it; the options call them all
ns.refreshers = {}
function ns.RefreshAll()
	for _, refresh in ipairs(ns.refreshers) do
		refresh()
	end
end

-- Displays the player can drag around while they are unlocked
ns.movers = {}
ns.unlocked = false

function ns.PlaceFrame(frame)
	local p = ns.db.positions[frame.moverKey]
	-- Some displays sit next to something of the game's until you move them
	if not p and frame.placeDefault and frame:placeDefault() then return end
	p = p or frame.defaultPoint
	frame:ClearAllPoints()
	frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

-- While unlocked each display gets a box on top of it, big enough to grab
local function SizeHandle(frame)
	local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
	if ns.IsSecret(w) or ns.IsSecret(h) then w, h = 0, 0 end
	frame.mover:SetSize(max(w + 16, 140), max(h + 16, 44))
end

function ns.Movable(frame, key, defaultPoint, label)
	frame.moverKey = key
	frame.defaultPoint = defaultPoint
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	local handle = CreateFrame("Frame", nil, frame)
	handle:SetPoint("CENTER")
	handle:SetFrameLevel(frame:GetFrameLevel() + 20)
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		if not InCombatLockdown() then frame:StartMoving() end
	end)
	handle:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		local point, _, relPoint, x, y = frame:GetPoint()
		if x and not ns.IsSecret(x) then
			ns.db.positions[key] = { point, relPoint, x, y }
		end
	end)
	local box = handle:CreateTexture(nil, "BACKGROUND")
	box:SetAllPoints()
	box:SetColorTexture(0.78, 0.61, 0.43, 0.35)
	local name = handle:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	name:SetPoint("CENTER")
	name:SetText(label)
	handle:Hide()
	frame.mover = handle
	ns.movers[key] = frame
	ns.PlaceFrame(frame)
end

function ns.SetUnlocked(on)
	if InCombatLockdown() then
		ns.Print(L.NOT_IN_COMBAT)
		return
	end
	-- Another class: these displays are a warrior's, there's nothing of them to move here (the other
	-- ...God addons load too, and their displays would be covered). Always said: it answers your click
	if on and not ns.IsWarrior() then
		print(L.PREFIX .. L.OTHER_CLASS)
		return
	end
	ns.unlocked = on
	if not on then
		for _, frame in pairs(ns.movers) do ns.PlaceFrame(frame) end
	end
	ns.RefreshAll() -- while unlocked the displays show a sample, so the boxes fit them
	for _, frame in pairs(ns.movers) do
		SizeHandle(frame)
		frame.mover:SetShown(on and ns.IsWarrior())
	end
	ns.Print(on and L.UNLOCKED or L.LOCKED)
end

-- Slash command words: each module adds its own
ns.commands = {}

local function Help()
	for _, line in ipairs(L.HELP) do
		print(line)
	end
end

ns.commands.unlock = function() ns.SetUnlocked(true) end
ns.commands.desbloquear = ns.commands.unlock
ns.commands.lock = function() ns.SetUnlocked(false) end
ns.commands.bloquear = ns.commands.lock
ns.commands.help = Help
ns.commands.ayuda = Help

SLASH_WARRIORGOD1 = "/warriorgod"
SLASH_WARRIORGOD2 = "/guerrero"
SlashCmdList.WARRIORGOD = function(msg)
	local word = strlower(strtrim(msg or ""))
	if word == "" then
		if ns.ToggleOptions then ns.ToggleOptions() end
		return
	end
	local command = ns.commands[word]
	if command then
		-- What a command says is yours to read, whatever class you play
		ns.inCommand = true
		local ok, err = pcall(command, word)
		ns.inCommand = false
		if not ok then error(err, 0) end
	else
		Help()
	end
end

-- Settings saved by an older version, brought up to date
function ns.MigrateSettings(saved, fresh)
	-- Up to 1.0.2 the interrupt warning was 40 for everyone: smaller now, unless you had made it another size
	if not fresh and (saved.version or 1) < 2 and type(saved.interrupt) == "table" and saved.interrupt.size == 40 then
		saved.interrupt.size = defaults.interrupt.size
	end
	saved.version = SETTINGS_VERSION
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, name)
	if name ~= addonName then return end
	local fresh = WarriorGodDB == nil
	WarriorGodDB = Fill(WarriorGodDB or {}, defaults)
	ns.MigrateSettings(WarriorGodDB, fresh)
	ns.db = WarriorGodDB
	-- Another class: every ...God addon loads, and only this class's may show anything. The family's
	-- shared files (Repair, Reagents, GroupBuffs, Gathering) work for whatever class you play, and
	-- would warn and talk in the chat on top of that class's own addon: here they find themselves off,
	-- without touching what's saved for your warrior
	if not ns.IsWarrior() then
		local off = {}
		for _, key in ipairs({ "repair", "reagents", "groupBuffs", "gather" }) do
			off[key] = setmetatable({ enabled = false }, { __index = WarriorGodDB[key] })
		end
		ns.db = setmetatable(off, { __index = WarriorGodDB, __newindex = WarriorGodDB })
	end
	self:UnregisterEvent("ADDON_LOADED")
end)
