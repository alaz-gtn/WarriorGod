local _, ns = ...
local L = ns.L

-- Battle Shout: an icon above you while it's missing (grey) or running out (in colour, with the
-- seconds left). In Forever it lasts 3 minutes. Out of combat the addon reads your buffs; in a fight
-- Forever hides them, so a shout you cast counts from then on. It shows in a fight, and before one
-- with an enemy targeted, when you'd shout; out of combat a click shouts
local SHOUT = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 } -- every rank
ns.SHOUT_SPELLS = SHOUT
local DURATION = 180 -- until the game says otherwise

local db, frame
local shoutName
local known = false
-- GetTime() when it runs out (math.huge for no end), false when it isn't on you, nil while the
-- addon hasn't seen your buffs yet
local ends
local lasts = DURATION
local inCombat = false

local function AurasHidden()
	return C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
end

local function Learn()
	shoutName = ns.SpellName(SHOUT[1])
	known = ns.Knows(SHOUT)
end

-- Reads your buffs; false when the game hides them (in combat, in Forever)
local function Scan()
	if AurasHidden() or not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or not shoutName then return false end
	local found = false
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura then break end
		if ns.IsSecret(aura) or ns.IsSecret(aura.name) then return false end
		if aura.name == shoutName then
			local expires, duration = aura.expirationTime, aura.duration
			if ns.IsSecret(expires) or ns.IsSecret(duration) then return false end
			if type(duration) == "number" and duration > 0 then lasts = duration end
			found = type(expires) == "number" and expires > 0 and expires or math.huge
			break
		end
	end
	ends = found
	return true
end

local function Dead()
	local dead = UnitIsDeadOrGhost("player")
	if ns.IsSecret(dead) then dead = false end
	return dead or (UnitOnTaxi and UnitOnTaxi("player"))
end

-- An enemy you could fight is targeted
local function Enemy()
	if not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	return hostile and not dead
end

-- The seconds it has left (0 when it's missing), or nil when there's nothing to remind you of
function ns.ShoutLeft(now)
	if not (db.enabled and known and ns.IsWarrior()) or Dead() or ends == nil then return end
	if not (inCombat or InCombatLockdown() or db.always or Enemy()) then return end
	if ends == false then return 0 end
	local left = ends - now
	if left > db.warn then return end
	return max(left, 0)
end

local function Show(left)
	frame.icon:SetTexture(ns.SpellIcon(SHOUT[1]))
	frame.icon:SetDesaturated(left == 0)
	frame.time:SetText(left > 0 and format("%d", ceil(left)) or "")
	frame:Show()
end

function ns.UpdateShout()
	if not frame then return end
	if ns.unlocked and db.enabled and ns.IsWarrior() then
		Show(12) -- a sample to drag around
		return
	end
	local left = ns.ShoutLeft(GetTime())
	if left then Show(left) else frame:Hide() end
end

function ns.StyleShout()
	if not frame then return end
	ns.UseFont(frame.time, ns.FONTS[ns.db.range.font], 15, "OUTLINE")
	ns.UpdateShout()
	-- Moving the displays or changing the click: its button follows, out of combat
	ns.LayoutReminders()
end

-- A shout of yours: out of combat your buffs say how long; in a fight it counts from now
local function Cast(spellID)
	local name = ns.SpellName(spellID)
	if not name or name ~= shoutName then return end
	if not Scan() then ends = GetTime() + lasts end
	ns.UpdateShout()
end

-- /warriorgod bufos: what the addon sees
local function Clock(seconds)
	seconds = floor(seconds)
	return format("%d:%02d", floor(seconds / 60), seconds % 60)
end

function ns.ShoutReport()
	Learn()
	local seen = Scan()
	local state
	if not known then
		state = L.BUFF_NOT_KNOWN
	elseif ends == nil then
		state = L.BUFF_UNKNOWN
	elseif ends == false then
		state = L.BUFF_NONE
	elseif ends == math.huge then
		state = format(L.BUFF_ON, shoutName or "?")
	else
		state = format(L.BUFF_LEFT, shoutName or "?", Clock(max(ends - GetTime(), 0)))
	end
	ns.Print(format(L.SHOUT_REPORT, state))
	return seen
end

local function BuffsReport()
	local seen = ns.ShoutReport()
	if ns.FoodReport then ns.FoodReport() end
	if not seen then ns.Print(L.BUFFS_HIDDEN) end
end
ns.commands.buffs = BuffsReport
ns.commands.bufos = BuffsReport

-- For the tests
function ns.ShoutState()
	return { frame = frame, ends = ends, lasts = lasts, known = known }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, unit, _, spellID)
	if event == "PLAYER_LOGIN" then
		db = ns.db.shout
		frame = CreateFrame("Frame", "WarriorGodShout", UIParent)
		frame:SetFrameStrata("MEDIUM")
		ns.StyleReminder(frame)
		frame:Hide()
		ns.AddReminder("shout", frame, function()
			return db.click and shoutName or nil
		end, function(tip)
			tip:AddLine(shoutName or "?", 1, 1, 1)
		end)
		Learn()
		Scan()
		table.insert(ns.refreshers, ns.StyleShout)
		self:RegisterUnitEvent("UNIT_AURA", "player")
		self:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("PLAYER_TARGET_CHANGED")
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterEvent("PLAYER_LEVEL_UP")
		self:RegisterEvent("PLAYER_DEAD")
		self:RegisterEvent("PLAYER_UNGHOST")
		self:RegisterEvent("PLAYER_ALIVE")
		-- The seconds left tick on their own
		local since = 0
		self:SetScript("OnUpdate", function(_, dt)
			since = since + dt
			if since < 0.2 then return end
			since = 0
			ns.UpdateShout()
		end)
		ns.StyleShout()
		return
	elseif event == "UNIT_AURA" then
		Scan()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if unit ~= "player" or not spellID or ns.IsSecret(spellID) then return end
		Cast(spellID)
		return
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
		Scan()
	elseif event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" then
		Learn()
	end
	ns.UpdateShout()
end)
