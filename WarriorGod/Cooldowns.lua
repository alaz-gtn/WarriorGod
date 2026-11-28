local _, ns = ...
local L = ns.L

-- The big cooldowns coming back: each one's icon big in the middle of the screen, fading fast (MageGod's
-- Blink pulse, for a list). In combat Forever hides how long a cooldown has left, but not whether it
-- is running (C_Spell.GetSpellCooldown(id).isActive): the pulse comes when it goes from cooling down
-- to ready. The global cooldown doesn't count: it was the spell's own if you cast it, if the game
-- says how long it is, or if it lasted longer than any global cooldown does. Only the spells you know,
-- each with its own switch. Several back at once go one after another
local COOLDOWNS = {
	{ key = "shieldWall", ids = { 871 } }, -- 15 min (less with Improved Shield Wall)
	{ key = "lastStand", ids = { 12975 } }, -- Protection talent, 3 min
	{ key = "recklessness", ids = { 1719 } }, -- 30 min
	{ key = "retaliation", ids = { 20230 } }, -- 15 min
	{ key = "deathWish", ids = { 12328 } }, -- Fury talent, 3 min
	{ key = "challenging", ids = { 1161 } }, -- Challenging Shout, 10 min
	{ key = "intimidating", ids = { 5246 } }, -- Intimidating Shout, 3 min
	{ key = "bloodrage", ids = { 2687 } }, -- 1 min: off unless you want it
	{ key = "berserkerRage", ids = { 18499 } }, -- 30 sec: off unless you want it
}
ns.COOLDOWNS = COOLDOWNS
local byKey = {}
for _, c in ipairs(COOLDOWNS) do byKey[c.key] = c end
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 70 }
local GCD_MAX = 2.5 -- no global cooldown lasts this long: a longer wait was the spell's own
local POLL = 0.1
-- The pulse: it pops in, holds, and fades while it grows
local POP, HOLD, FADE = 0.12, 0.3, 0.55
local SHINE = 0.5
local STAR = "Interface\\Cooldown\\star4"

local db
local place, art
local queue = {} -- spells back while another was showing: they come next
local playing -- when the pulse started
local playingIcon

-- The rank you know, by its number or, should Forever give it another, by its name
local function Resolve(c)
	for _, id in ipairs(c.ids) do
		local known = IsPlayerSpell and IsPlayerSpell(id)
		if known and not ns.IsSecret(known) then return id end
	end
	local name = ns.SpellName(c.ids[1])
	local info = name and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(name)
	if type(info) == "table" and not ns.IsSecret(info) then
		local id = info.spellID
		if id and not ns.IsSecret(id) then return id end
	end
end

local function Learn()
	for _, c in ipairs(COOLDOWNS) do
		c.spell = Resolve(c)
		c.name = ns.SpellName(c.ids[1])
	end
end

-- Is it cooling down? nil when the game won't say
local function Cooling(c)
	local info = C_Spell.GetSpellCooldown(c.spell)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active = info.isActive
	if active == nil or ns.IsSecret(active) then
		local duration = info.duration
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	return active and true or false, info
end

-- Is the global cooldown running? It has a spell of its own (61304). nil when the game won't say
local GCD_SPELL = 61304
local function GlobalRunning()
	local info = C_Spell.GetSpellCooldown(GCD_SPELL)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active = info.isActive
	if active == nil or ns.IsSecret(active) then
		local duration = info.duration
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	return active and true or false
end

-- Shooting a bow, a gun or a thrown weapon (Shoot or Throw, repeating): every shot shows your
-- abilities cooling down for a moment, one after another, and with its time hidden in combat and the
-- global cooldown not running that looks like their own. While you shoot, and for the last shot's
-- wait after you stop, it counts as a lock (as MageGod's wand does)
local shooting, shotUntil = false, 0
local function Shooting(now)
	return shooting or now < shotUntil
end

-- Are you stunned, silenced, disarmed or locked out of a school? Then the game shows every ability
-- cooling down for as long as it lasts, and none of that is its own cooldown. nil when it won't say
local function Locked(spell)
	if C_Spell.GetSpellLossOfControlCooldown then
		local _, duration = C_Spell.GetSpellLossOfControlCooldown(spell)
		if type(duration) == "number" and not ns.IsSecret(duration) and duration > 0 then return true end
	end
	if C_LossOfControl and C_LossOfControl.GetActiveLossOfControlDataCount then
		local count = C_LossOfControl.GetActiveLossOfControlDataCount()
		if type(count) == "number" and not ns.IsSecret(count) then return count > 0 end
	end
end

-- These wait for the global cooldown (in the spells' data: Last Stand and Bloodrage don't, so
-- they're not here), and a stun, a shot or the global cooldown shows them all cooling down at once,
-- even when the game won't say a thing about the global one. One of them ready says none of that is
-- running, so another one still cooling down is on its own cooldown. Read once per look, for all
local SHARED = { shieldWall = true, recklessness = true, retaliation = true, deathWish = true,
	challenging = true, intimidating = true, berserkerRage = true }
local coolingNow = {}

-- Is it cooling down on its own? true: another one is ready. false: all of them are cooling down,
-- the others not on their own cooldowns either. nil when it can't tell (only one of them known)
local function Alone(key)
	if not SHARED[key] then return nil end
	local any = false
	for other in pairs(SHARED) do
		if other ~= key then
			local cooling = coolingNow[other]
			if cooling == false then return true end
			local o = byKey[other]
			if cooling == true and not (o.real or o.own) then any = true end
		end
	end
	if any then return false end
end

-- Is that its own cooldown and not the global one? nil when the game won't say. Its own time first,
-- then what the others say (alone, from Alone), and only then its timer, which needs the global one
local function Own(c, info, alone)
	local duration = info.duration
	if duration and not ns.IsSecret(duration) then return duration > 1.6 end
	local gcd = info.isOnGCD
	if gcd ~= nil and not ns.IsSecret(gcd) then return not gcd end
	-- One ready while the game says the global one is running doesn't add up: then it can't tell
	if alone == false or (alone and GlobalRunning() ~= true) then return alone end
	if C_Spell.GetSpellCooldownDuration then
		local timer = C_Spell.GetSpellCooldownDuration(c.spell, true)
		local zero = timer and timer.IsZero and timer:IsZero()
		-- While the global one runs this may count it too: it can't tell then
		if zero ~= nil and not ns.IsSecret(zero) then
			if not zero and GlobalRunning() ~= false then return nil end
			return not zero
		end
	end
end

local function Draw(parent)
	local a = {}
	a.shine = parent:CreateTexture(nil, "BACKGROUND")
	a.shine:SetPoint("CENTER")
	a.shine:SetTexture(STAR)
	a.shine:SetBlendMode("ADD")
	a.shine:SetAlpha(0)
	a.box = CreateFrame("Frame", nil, parent)
	a.box:SetPoint("CENTER")
	a.edge = a.box:CreateTexture(nil, "BACKGROUND")
	a.edge:SetColorTexture(0, 0, 0, 1)
	a.icon = a.box:CreateTexture(nil, "ARTWORK")
	a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	a.edge:SetAllPoints(a.box)
	return a
end

-- How it looks t seconds in: its alpha, its size, and the shine's
local function Frame(t)
	local alpha, scale
	if t < POP then
		alpha, scale = t / POP, 0.6 + 0.4 * t / POP
	elseif t < POP + HOLD then
		alpha, scale = 1, 1
	else
		local f = min((t - POP - HOLD) / FADE, 1)
		alpha, scale = 1 - f, 1 + 0.3 * f
	end
	local shine = t < SHINE and (1 - t / SHINE) * 0.9 or 0
	return alpha, scale, shine, 0.8 + 1.2 * min(t / SHINE, 1)
end

local function Paint(alpha, scale, shine, shineScale)
	local size = db.size
	art.box:SetAlpha(alpha * db.alpha / 100)
	art.box:SetSize(size * scale, size * scale)
	local px = ns.OnePixel(place)
	art.icon:ClearAllPoints()
	art.icon:SetPoint("TOPLEFT", art.box, "TOPLEFT", px, -px)
	art.icon:SetPoint("BOTTOMRIGHT", art.box, "BOTTOMRIGHT", -px, px)
	art.shine:SetAlpha(shine * db.alpha / 100)
	art.shine:SetSize(size * 1.6 * shineScale, size * 1.6 * shineScale)
end

-- While unlocked it stays up to be dragged
local function Rest()
	if playing then return end
	place:SetSize(db.size, db.size)
	if ns.unlocked and db.enabled and ns.IsWarrior() then
		art.icon:SetTexture(ns.SpellIcon(COOLDOWNS[1].ids[1]))
		place:Show()
		Paint(1, 1, 0, 1)
	else
		place:Hide()
	end
end

-- Its pulse now, or after the one showing
function ns.PulseCooldown(icon)
	if playing then
		queue[#queue + 1] = icon
		return
	end
	art.icon:SetTexture(icon)
	art.shine:SetVertexColor(db.color.r, db.color.g, db.color.b)
	playing, playingIcon = GetTime(), icon
	place:SetSize(db.size, db.size)
	place:Show()
	Paint(Frame(0))
end

local function Animate()
	local t = GetTime() - playing
	if t >= POP + HOLD + FADE then
		playing, playingIcon = nil, nil
		local nextIcon = table.remove(queue, 1)
		if nextIcon then
			ns.PulseCooldown(nextIcon)
		else
			Rest()
		end
		return
	end
	Paint(Frame(t))
end

function ns.StyleCooldowns()
	if not place then return end
	art.shine:SetVertexColor(db.color.r, db.color.g, db.color.b)
	Rest()
end

local function Wanted(c)
	return c.spell and db.enabled and db[c.key] and ns.IsWarrior()
end

-- Checks whether each is back
local function Check()
	local now = GetTime()
	local watching = false
	for _, c in ipairs(COOLDOWNS) do
		local cooling
		if SHARED[c.key] and c.spell then cooling = Cooling(c) end
		coolingNow[c.key] = cooling
	end
	for _, c in ipairs(COOLDOWNS) do
		if c.spell then
			local cooling, info = Cooling(c)
			if cooling == nil then
				c.blind = c.blind or now
				watching = true
			else
				-- After a stretch where the game wouldn't say, what it says now may be old news
				local stale = c.blind and now - c.blind > 1
				c.blind = nil
				-- Half a second more: the game may say the stun is over a moment before the abilities
				if cooling and not c.real and (Shooting(now) or Locked(c.spell)) then c.lockedAt = now end
				local alone
				if cooling and not c.real and not c.own then alone = Alone(c.key) end
				if cooling and not c.real and c.lockedAt and now - c.lockedAt < 0.5 then
					-- What it shows now may be the stun's: its wait starts again when that is over
					c.own, c.since = false, now
					watching = true
				elseif cooling then
					local own = not c.own and Own(c, info, alone)
					if own then c.own, c.real = true, true end
					-- Only the global cooldown, as the game says: its time doesn't count. Instants cast one
					-- after another chain it for longer than any one, and that isn't the spell's own coming
					-- back. In combat it may not say whose it is: while the global one runs and the spell
					-- hasn't been seen cooling down without it (real), the wait doesn't start
					local global = not c.own and own == nil and GlobalRunning()
					if c.own then
						c.since = c.since or now
						c.real = true
					elseif own == false or (global and not c.real) then
						c.since = now -- the global one, or maybe: its wait starts afresh
					else
						c.since = c.since or now
						if global == false then c.real = true end -- the global one is over and it still cools down
					end
					watching = true
				elseif c.since then
					local dead = UnitIsDeadOrGhost("player")
					if ns.IsSecret(dead) then dead = false end
					if not stale and (c.own or now - c.since > GCD_MAX) and Wanted(c) and not dead then
						ns.PulseCooldown(ns.SpellIcon(c.spell))
					end
					c.since, c.own, c.real, c.lockedAt = nil, false, nil, nil
				elseif c.own and c.castAt and now - c.castAt > 1 then
					c.own, c.real = false, nil -- the cast never showed a cooldown
				end
				if c.own then watching = true end
			end
		end
	end
	return watching
end

-- Watched often only while one is cooling down, or just cast
local poller = CreateFrame("Frame")
poller:Hide()
local waited = 0
poller:SetScript("OnUpdate", function(self, elapsed)
	waited = waited + elapsed
	if waited < POLL then return end
	waited = 0
	if not Check() then self:Hide() end
end)

local function Watch()
	if Check() then poller:Show() end
end

-- /warriorgod cooldowns: shows the pulse with each one you know, one after another
local function Test()
	if not ns.IsWarrior() then return end
	Learn()
	local any = false
	for _, c in ipairs(COOLDOWNS) do
		if c.spell and db[c.key] then
			ns.PulseCooldown(ns.SpellIcon(c.spell))
			any = true
		end
	end
	if not any then ns.PulseCooldown(ns.SpellIcon(COOLDOWNS[1].ids[1])) end
end
ns.TestCooldowns = Test
ns.commands.cooldowns = Test
ns.commands.cds = Test

-- For the tests
function ns.CooldownsState(key)
	local c = key and byKey[key] or {}
	return { place = place, art = art, spell = c.spell, since = c.since, own = c.own, queue = queue,
		playing = playing, playingIcon = playingIcon, poller = poller }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN") -- built once
		db = ns.db.cooldowns
		place = CreateFrame("Frame", "WarriorGodCooldowns", UIParent)
		place:SetFrameStrata("HIGH")
		place:SetSize(db.size, db.size)
		place:Hide()
		art = Draw(place)
		place:SetScript("OnUpdate", function()
			if playing then Animate() end
		end)
		ns.Movable(place, "cooldowns", DEFAULT_POINT, L.COOLDOWNS_NAME)
		table.insert(ns.refreshers, ns.StyleCooldowns)
		Learn()
		self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		pcall(self.RegisterEvent, self, "START_AUTOREPEAT_SPELL") -- an event the game doesn't have would stop the file
		pcall(self.RegisterEvent, self, "STOP_AUTOREPEAT_SPELL")
		ns.StyleCooldowns()
		Watch()
	elseif event == "START_AUTOREPEAT_SPELL" then
		shooting = true
		Watch()
	elseif event == "STOP_AUTOREPEAT_SPELL" then
		shooting, shotUntil = false, GetTime() + 2.5 -- the last shot's wait
		Watch()
	elseif event == "SPELLS_CHANGED" then
		Learn()
		Watch()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local name = ns.SpellName(spellID)
		for _, c in ipairs(COOLDOWNS) do
			if c.spell and (spellID == c.spell or (name and name == c.name)) then
				c.own, c.castAt = true, GetTime()
			end
		end
		Watch()
	elseif event == "SPELL_UPDATE_COOLDOWN" then
		Watch()
	end
end)
