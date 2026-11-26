local _, ns = ...
local L = ns.L

-- Your effects on your target, small, side by side, each with the seconds it has left: Sunder Armor
-- (with its stacks), Rend, Thunder Clap, Demoralizing Shout, Hamstring, Mortal Strike and Deep Wounds.
-- Forever hides the target's debuffs from addons in combat, so the game shows them itself: an aura
-- container on your target's debuffs for each, only yours (HARMFUL|PLAYER, as ForeverAuras's Own Only),
-- and the game puts in the icon, the seconds and the stacks (HunterGod's Freezing Trap counter).
-- Each in its own place in a fixed row, so they don't jump about. The row stays where you put it: what
-- the game shows can't be moved in a fight, so it can't follow the target's nameplate as it changes.
-- Only the spells you know, each with its switch
local DEBUFFS = {
	{ key = "sunder", ids = { 7386, 7405, 8380, 11596, 11597 }, stacks = true },
	{ key = "rend", ids = { 772, 6546, 6547, 6548, 11572, 11573, 11574 } },
	{ key = "thunder", ids = { 6343, 8198, 8204, 8205, 11580, 11581 } },
	{ key = "demo", ids = { 1160, 6190, 11554, 11555, 11556 } },
	{ key = "hamstring", ids = { 1715, 7372, 7373 } },
	{ key = "mortal", ids = { 12294, 21551, 21552, 21553 } },
	-- The bleed of Deep Wounds (an Arms talent, 12834): no spell of yours to know, so its talent
	{ key = "wounds", ids = { 12162, 23255, 23256 }, talent = 12834 },
}
ns.DEBUFFS = DEBUFFS
local byKey = {}
for _, d in ipairs(DEBUFFS) do byKey[d.key] = d end
local GAP = 4
local DEFAULT_POINT = { "CENTER", "CENTER", 0, 168 } -- between Overpower's icons and the reminders
local TEST_SECONDS = 6

local db
local place -- the row's place: what you drag
local samples = {} -- by key: what you see while moving it or trying it
local sampleUntil = 0
local pending
local formatter

local function Known(d)
	return ns.Knows(d.talent and { d.talent } or d.ids)
end

local function Wanted(d)
	return db.enabled and db[d.key] and ns.IsWarrior() and Known(d)
end

-- 12, 11 ... 1: whole seconds rounded up, as a countdown goes
local function Formatter()
	if formatter == nil then
		formatter = false
		local rounding = Enum and Enum.NumericRuleFormatRounding
		if rounding and C_StringUtil and C_StringUtil.CreateNumericRuleFormatter then
			local ok, made = pcall(C_StringUtil.CreateNumericRuleFormatter)
			if ok and made and pcall(made.SetBreakpoints, made, {
				{ threshold = 0, format = "" },
				{ threshold = 0.000001, format = "%d", step = 1, rounding = rounding.Up },
			}) then
				formatter = made
			end
		end
	end
	return formatter or nil
end

-- An icon with a thin black edge, the seconds in its middle and the stacks in its corner
local function Draw(parent, d)
	local a = {}
	a.edge = parent:CreateTexture(nil, "BORDER")
	a.edge:SetColorTexture(0, 0, 0, 1)
	a.icon = parent:CreateTexture(nil, "ARTWORK")
	a.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	a.icon:SetTexture(ns.SpellIcon(d.ids[1]))
	a.timer = parent:CreateFontString(nil, "OVERLAY")
	a.timer:SetPoint("CENTER", a.icon, "CENTER", 0, 0)
	-- A font from the start: the game may write the seconds before the addon styles it
	ns.UseFont(a.timer, nil, 12, "OUTLINE")
	a.stacks = parent:CreateFontString(nil, "OVERLAY")
	a.stacks:SetPoint("BOTTOMRIGHT", a.icon, "BOTTOMRIGHT", 1, -1)
	ns.UseFont(a.stacks, nil, 10, "OUTLINE")
	return a
end

local function Fit(a, parent)
	local size = db.size
	local px = ns.OnePixel(parent)
	pcall(a.icon.ClearAllPoints, a.icon)
	pcall(a.icon.SetPoint, a.icon, "CENTER", parent, "CENTER")
	pcall(a.icon.SetSize, a.icon, size, size)
	pcall(a.edge.ClearAllPoints, a.edge)
	pcall(a.edge.SetPoint, a.edge, "TOPLEFT", a.icon, -px, px)
	pcall(a.edge.SetPoint, a.edge, "BOTTOMRIGHT", a.icon, px, -px)
	pcall(ns.UseFont, a.timer, ns.FONTS[ns.db.range.font], max(floor(size * 0.5), 9), "OUTLINE")
	pcall(a.timer.SetTextColor, a.timer, 1, 1, 1)
	pcall(ns.UseFont, a.stacks, ns.THIN_FONT, max(floor(size * 0.42), 8), "OUTLINE")
	pcall(a.stacks.SetTextColor, a.stacks, 1, 0.85, 0.4)
end

-- The game's button: the icon, the seconds and (Sunder Armor) the stacks are the game's to fill in
local function Dress(button, d)
	button:SetAllPoints(d.holder)
	button:EnableMouse(false)
	local a = Draw(button, d)
	Fit(a, button)
	pcall(button.SetIcon, button, a.icon)
	local options = Formatter() and { textFormatter = Formatter() }
	if not (pcall(button.SetDurationText, button, a.timer, options)
		or options and pcall(button.SetDurationText, button, a.timer)) then
		a.timer:Hide()
	end
	if d.stacks and button.SetApplicationCount then
		if not pcall(button.SetApplicationCount, button, a.stacks) then a.stacks:Hide() end
	else
		a.stacks:Hide()
	end
	d.dressed = a
end

local function Container(holder, filter, d)
	if not (CustomAuraContainerAuraProcessingPolicy and C_UnitAuras) then return end
	local spells = {}
	for _, id in ipairs(d.ids) do spells[id] = true end
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, holder, "CustomAuraContainerTemplate")
	if not ok or not box then return end
	box:SetAllPoints(holder)
	box:SetEnabled(false)
	box:SetAuraProcessingPolicy(CustomAuraContainerAuraProcessingPolicy.None)
	if not pcall(box.AddAuraSlot, box, "WarriorGodDebuff" .. d.key, filter, {
		candidateFilters = { includeSpellIDs = spells },
		initializeFrame = function(button) Dress(button, d) end,
	}) then
		return
	end
	box:SetUnit("target")
	box:SetEnabled(true)
	return box
end

-- Built out of combat, once you know the spell. Containers can't be thrown away: one each, for good
local function Build(d)
	if d.container or d.broken then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	if not (ns.IsWarrior() and place and Known(d)) then return end
	local holder = CreateFrame("Frame", nil, UIParent)
	holder:SetFrameStrata("MEDIUM")
	holder:SetSize(db.size, db.size)
	holder:Hide()
	d.holder = holder
	-- Only yours; a game that won't take that gets every warrior's
	d.container = Container(holder, "HARMFUL|PLAYER", d) or Container(holder, "HARMFUL", d)
	if not d.container then
		d.broken, d.holder = true, nil
	end
end

local function Sampling()
	return (ns.unlocked and db.enabled and ns.IsWarrior()) or GetTime() < sampleUntil
end

-- Lays the row out: each one you want in its place, left to right. Out of combat only
function ns.StyleDebuffs()
	if not place then return end
	if InCombatLockdown() then
		pending = true
		return
	end
	for _, d in ipairs(DEBUFFS) do Build(d) end
	local size = db.size
	local x, count = 0, 0
	local sampling = Sampling()
	for _, d in ipairs(DEBUFFS) do
		local want = Wanted(d)
		if want then
			for _, frame in ipairs({ d.holder, samples[d.key] }) do
				frame:ClearAllPoints()
				frame:SetPoint("LEFT", place, "LEFT", x, 0)
				frame:SetSize(size, size)
			end
			x, count = x + size + GAP, count + 1
		end
		if d.holder then d.holder:SetShown(want and true or false) end
		if d.dressed then Fit(d.dressed, d.holder) end
		local sample = samples[d.key]
		Fit(sample.art, sample)
		sample:SetShown((sampling and want) and true or false)
	end
	place:SetSize(max(count * (size + GAP) - GAP, size), size)
	if place.mover then place.mover:SetSize(max(count * (size + GAP) - GAP, size) + 16, size + 16) end
end

-- /warriorgod debuffs: how they'd look for a few seconds, and what each watches
local function Test()
	if not ns.IsWarrior() then return end
	sampleUntil = GetTime() + TEST_SECONDS
	ns.StyleDebuffs()
	C_Timer.After(TEST_SECONDS + 0.1, ns.StyleDebuffs)
	for _, d in ipairs(DEBUFFS) do
		local name = ns.SpellName(d.ids[1]) or d.key
		if not Known(d) then
			ns.Print(format(L.DEBUFF_NOT_KNOWN, name))
		elseif not d.container then
			ns.Print(format(L.DEBUFF_NOT_READY, name))
		end
	end
end
ns.TestDebuffs = Test
ns.commands.debuffs = Test
ns.commands.objetivo = Test

-- For the tests
function ns.DebuffsState(key)
	local d = byKey[key]
	return { place = place, holder = d.holder, container = d.container, dressed = d.dressed, sample = samples[d.key] }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		self:UnregisterEvent("PLAYER_LOGIN")
		db = ns.db.debuffs
		place = CreateFrame("Frame", "WarriorGodDebuffs", UIParent)
		place:SetSize(db.size, db.size)
		-- The samples: a row of what you'd see, the seconds counting down
		for i, d in ipairs(DEBUFFS) do
			local sample = CreateFrame("Frame", nil, place)
			sample:Hide()
			sample.art = Draw(sample, d)
			sample.art.stacks:SetText(d.stacks and "3" or "")
			sample:SetScript("OnUpdate", function(frame)
				local left = 30 - (GetTime() % 30) - i
				frame.art.timer:SetText(format("%d", max(ceil(left), 1)))
			end)
			samples[d.key] = sample
		end
		ns.Movable(place, "debuffs", DEFAULT_POINT, L.DEBUFFS_NAME)
		table.insert(ns.refreshers, ns.StyleDebuffs)
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("SPELLS_CHANGED")
		pcall(self.RegisterEvent, self, "PLAYER_TALENT_UPDATE")
		ns.StyleDebuffs()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pending then
			pending = nil
			ns.StyleDebuffs()
		end
	else
		ns.StyleDebuffs()
	end
end)
