local _, ns = ...
local L = ns.L

-- Interrupt now: while your target casts or channels something and Pummel or Shield Bash is ready and
-- in reach, its icon above the target's nameplate with INTERRUPT! under it. Forever may hide what the
-- target casts in combat, but not whether it casts: UnitCastingInfo's isTradeskill is never secret
-- (a true or false while it casts, nothing when it doesn't). Whether it can be interrupted is
-- hidden in a fight: then the game itself decides whether you see it, as MageGod's Counterspell does
-- (SetAlphaFromBoolean on an inner frame, with the hidden notInterruptible: a cast that can't be cut,
-- such as an Undead Ravager's Throw Bone, stays invisible). Ready: the game says it can be cast (your
-- stance, a shield for Shield Bash, the rage), it isn't on its own cooldown, and your target is in its
-- reach. A plain frame, so it follows the nameplate in a fight too
local INTERRUPTS = {
	{ key = "pummel", ids = { 6552, 6554 }, cooldown = 10 }, -- Berserker Stance
	{ key = "bash", ids = { 72, 1671, 1672 }, cooldown = 12 }, -- Battle or Defensive Stance, with a shield
}
ns.INTERRUPTS = INTERRUPTS
local byKey = {}
for _, k in ipairs(INTERRUPTS) do byKey[k.key] = k end
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 30 }
local POLL = 0.1
local ABOVE_PLATE = 34 -- clear of the range above the nameplate
local TEST_SECONDS = 4

local db, frame, spot
local testUntil = 0

local function Learn()
	for _, k in ipairs(INTERRUPTS) do
		k.name = ns.SpellName(k.ids[1])
		k.known = ns.Knows(k.ids)
	end
end

-- Is your target casting or channelling, and can that be interrupted? casting: true, false, or nil
-- when the game won't say; locked: whether it can't be cut, as the game hands it over: true, false,
-- or hidden (never tested here: the game reads it itself)
local function Read(fn, lockedAt)
	if not fn then return end
	local values = { pcall(fn, "target") }
	if not values[1] then return end
	local tradeskill = values[7] -- isTradeskill, never secret: true or false while it casts
	if ns.IsSecret(tradeskill) then return end
	if type(tradeskill) ~= "boolean" then return false end
	local locked = values[lockedAt + 1]
	if ns.IsSecret(locked) then return true, locked end
	return true, locked == true
end

function ns.TargetCasting()
	if not UnitExists("target") then return false end
	local casting, locked = Read(UnitCastingInfo, 8)
	if casting then return true, locked end
	local channel, channelLocked = Read(UnitChannelInfo, 7)
	if channel then return true, channelLocked end
	if casting == nil and channel == nil then return nil end
	return false
end

-- On its own cooldown? The global one doesn't count; when the game won't say, cast lately counts
local function OwnCooldown(k)
	local info = C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(k.name)
	if type(info) ~= "table" or ns.IsSecret(info) then return nil end
	local active, duration = info.isActive, info.duration
	if active == nil or ns.IsSecret(active) then
		if duration == nil or ns.IsSecret(duration) then return nil end
		active = duration > 0
	end
	if not active then return false end
	if duration ~= nil and not ns.IsSecret(duration) then return duration > 1.6 end
	local gcd = info.isOnGCD
	if gcd ~= nil and not ns.IsSecret(gcd) then return not gcd end
	return k.castAt ~= nil and GetTime() - k.castAt < k.cooldown
end

-- The interrupt you can use now, or nil
function ns.ReadyInterrupt()
	for _, k in ipairs(INTERRUPTS) do
		if k.known and k.name and db[k.key] then
			local ok, usable = pcall(C_Spell.IsSpellUsable, k.name)
			if ok and usable == true and not ns.IsSecret(usable) and OwnCooldown(k) ~= true then
				local inRange = C_Spell.IsSpellInRange and C_Spell.IsSpellInRange(k.name, "target")
				-- Out of reach only when the game says so
				if ns.IsSecret(inRange) or (inRange ~= false and inRange ~= 0) then return k end
			end
		end
	end
end

local function TargetPlate()
	if db.anchor ~= "plate" or ns.unlocked or not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then return end
	return C_NamePlate.GetNamePlateForUnit("target")
end

-- Above the target's nameplate, clear of the range on it; without one, where you put it
local function Anchor()
	local plate = TargetPlate()
	if frame.plate == plate and frame.placed then return end
	frame.plate, frame.placed = plate, true
	frame:ClearAllPoints()
	if plate then
		frame:SetPoint("BOTTOM", plate, "TOP", 0, ABOVE_PLATE)
	else
		frame:SetPoint("CENTER", spot, "CENTER")
	end
end

-- locked: hidden, the game shows it only if the cast can be cut; known, it's already been checked
local function Show(k, locked)
	frame.icon:SetTexture(ns.SpellIcon(k.ids[1]))
	frame.inner:SetAlpha(1)
	if ns.IsSecret(locked) then pcall(frame.inner.SetAlphaFromBoolean, frame.inner, locked, 0, 1) end
	frame:Show()
	if not frame.pulse:IsPlaying() then frame.pulse:Play() end
end

function ns.UpdateInterrupt()
	if not frame then return end
	Anchor()
	if not (db.enabled and ns.IsWarrior()) then
		frame:Hide()
		return
	end
	if ns.unlocked or GetTime() < testUntil then
		Show(INTERRUPTS[1]) -- a sample
		return
	end
	local casting, locked = ns.TargetCasting()
	-- A hidden "can't be cut" is the game's to judge; a known one is judged here
	local cuttable = casting and (ns.IsSecret(locked) or locked ~= true)
	local k = cuttable and ns.ReadyInterrupt()
	if k then Show(k, locked) else
		frame.pulse:Stop()
		frame:Hide()
	end
end

function ns.StyleInterrupt()
	if not frame then return end
	local size = db.size
	local px = ns.OnePixel(frame)
	frame:SetSize(size, size)
	frame.edge:ClearAllPoints()
	frame.edge:SetPoint("TOPLEFT", -px, px)
	frame.edge:SetPoint("BOTTOMRIGHT", px, -px)
	frame.glow:SetSize(size * 2.4, size * 2.4)
	ns.UseFont(frame.text, ns.FONTS[ns.db.range.font], max(floor(size * 0.38), 10), "THICKOUTLINE")
	frame.text:SetTextColor(1, 0.3, 0.15)
	frame.text:SetText(L.INTERRUPT)
	spot:SetSize(size, size)
	frame.placed = nil
	ns.UpdateInterrupt()
end

-- /warriorgod interrupt: how it looks, and what the game says now
local function Test()
	if not ns.IsWarrior() then return end
	Learn()
	testUntil = GetTime() + TEST_SECONDS
	ns.UpdateInterrupt()
	C_Timer.After(TEST_SECONDS + 0.1, ns.UpdateInterrupt)
	local function Say(v)
		if v == nil or ns.IsSecret(v) then return "?" end
		return v and L.RANGE_YES or L.RANGE_NO
	end
	local casting, locked = ns.TargetCasting()
	local k = ns.ReadyInterrupt()
	ns.Print(format(L.INTERRUPT_REPORT, Say(casting), Say(locked), k and k.name or L.BUFF_NONE))
end
ns.TestInterrupt = Test
ns.commands.interrupt = Test
ns.commands.interrumpir = Test

-- For the tests
function ns.InterruptState()
	return { frame = frame, spot = spot }
end

local events = CreateFrame("Frame")
-- Events this client may not have: registering one it doesn't know would stop the file here
local function Listen(event, unit)
	if unit then
		pcall(events.RegisterUnitEvent, events, event, unit)
	else
		pcall(events.RegisterEvent, events, event)
	end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.interrupt
		spot = CreateFrame("Frame", "WarriorGodInterruptSpot", UIParent)
		spot:SetSize(db.size, db.size)
		frame = CreateFrame("Frame", "WarriorGodInterrupt", UIParent)
		frame:SetFrameStrata("HIGH")
		frame:Hide()
		-- Everything it draws goes in here: the frame the game may hide when the cast can't be cut
		frame.inner = CreateFrame("Frame", nil, frame)
		frame.inner:SetAllPoints()
		frame.glow = frame.inner:CreateTexture(nil, "BACKGROUND")
		frame.glow:SetTexture(ns.GLOW)
		frame.glow:SetBlendMode("ADD")
		frame.glow:SetPoint("CENTER")
		frame.glow:SetVertexColor(1, 0.3, 0.15)
		frame.edge = frame.inner:CreateTexture(nil, "BORDER")
		frame.edge:SetColorTexture(0, 0, 0, 1)
		frame.icon = frame.inner:CreateTexture(nil, "ARTWORK")
		frame.icon:SetAllPoints()
		frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		frame.text = frame.inner:CreateFontString(nil, "OVERLAY")
		frame.text:SetPoint("TOP", frame, "BOTTOM", 0, -2)
		-- The light behind it breathes, quick: now's the moment
		frame.pulse = frame.glow:CreateAnimationGroup()
		frame.pulse:SetLooping("BOUNCE")
		local fade = frame.pulse:CreateAnimation("Alpha")
		fade:SetFromAlpha(0.3)
		fade:SetToAlpha(0.9)
		fade:SetDuration(0.3)
		ns.Movable(spot, "interrupt", DEFAULT_POINT, L.INTERRUPT_NAME)
		table.insert(ns.refreshers, ns.StyleInterrupt)
		Learn()
		Listen("SPELLS_CHANGED")
		Listen("PLAYER_TARGET_CHANGED")
		Listen("UNIT_SPELLCAST_SUCCEEDED", "player")
		for _, name in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_START",
			"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
			"UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
			Listen(name, "target")
		end
		Listen("NAME_PLATE_UNIT_ADDED")
		Listen("NAME_PLATE_UNIT_REMOVED")
		-- And a look every tenth of a second while you have a target, in case the game says nothing
		local since = 0
		self:SetScript("OnUpdate", function(_, elapsed)
			since = since + elapsed
			if since < POLL then return end
			since = 0
			if UnitExists("target") or frame:IsShown() then ns.UpdateInterrupt() end
		end)
		ns.StyleInterrupt()
		return
	elseif event == "SPELLS_CHANGED" then
		Learn()
	elseif event == "PLAYER_TARGET_CHANGED" or event == "NAME_PLATE_UNIT_ADDED" or event == "NAME_PLATE_UNIT_REMOVED" then
		frame.placed = nil -- placed again: another nameplate, or none
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		local name = ns.SpellName(spellID)
		for _, k in ipairs(INTERRUPTS) do
			if name and name == k.name then k.castAt = GetTime() end
		end
	end
	ns.UpdateInterrupt()
end)
