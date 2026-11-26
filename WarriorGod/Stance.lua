local _, ns = ...
local L = ns.L

-- The wrong stance, as one more icon in the row above you (as HunterGod's aspect reminder): the
-- stance you should be in, and out of combat a click puts it on. In a fight, or before one with an
-- enemy targeted:
-- - in Defensive Stance without a shield: no Shield Block nor Shield Bash, and 10% less damage
-- - you said you tank (the Aggro tab) and you aren't in Defensive Stance, in a group
-- - you said you do damage and you're in Defensive Stance: back to the attack stance you used last
-- With your role left to your stance (the default), only the first one can be wrong
local STANCE_SPELLS = { battle = 2457, defensive = 71, berserker = 2458 }
ns.STANCE_SPELLS = STANCE_SPELLS
local SHIELD_CLASS, SHIELD_SUBCLASS = 4, 6 -- armour, shield

local db, frame
local inCombat = false
local current -- what it shows: { stance, spell, reason }

local function HasShield()
	local id = GetInventoryItemID("player", 17)
	if not id then return false end
	local getInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local classID, subclassID = select(6, getInfo(id))
	if ns.IsSecret(classID) or ns.IsSecret(subclassID) then return nil end
	return classID == SHIELD_CLASS and subclassID == SHIELD_SUBCLASS
end
ns.HasShield = HasShield

local function Knows(stance)
	return ns.Knows({ STANCE_SPELLS[stance] })
end

local function Enemy()
	if not UnitExists("target") then return false end
	local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
	if ns.IsSecret(hostile) then hostile = true end
	if ns.IsSecret(dead) then dead = false end
	return hostile and not dead
end

-- The stance to be in, and why; nil when yours is fine (or the game doesn't say)
function ns.WrongStance()
	if not (db.enabled and ns.IsWarrior()) then return end
	local dead = UnitIsDeadOrGhost("player")
	if dead and not ns.IsSecret(dead) then return end
	if not (inCombat or InCombatLockdown() or Enemy()) then return end
	local stance = ns.Stance()
	if not stance then return end
	local role = ns.db.range.role
	local attack = ns.db.lastAttackStance == "berserker" and Knows("berserker") and "berserker" or "battle"
	if db.noShield and stance == "defensive" and HasShield() == false and role ~= "tank" then
		return attack, L.STANCE_NO_SHIELD
	end
	if db.role and role == "tank" and stance ~= "defensive" and IsInGroup() and Knows("defensive") then
		return "defensive", L.STANCE_TANK
	end
	if db.role and role == "dps" and stance == "defensive" then
		return attack, L.STANCE_DPS
	end
end

function ns.UpdateStance()
	if not frame then return end
	local stance, reason
	if ns.unlocked and db.enabled and ns.IsWarrior() then
		stance, reason = "defensive", L.STANCE_TANK -- a sample to drag around with the rest
	else
		stance, reason = ns.WrongStance()
	end
	if not stance then
		current = nil
		frame:Hide()
		return
	end
	current = { stance = stance, spell = ns.SpellName(STANCE_SPELLS[stance]), reason = reason }
	frame.icon:SetTexture(ns.SpellIcon(STANCE_SPELLS[stance]))
	frame.time:SetText("")
	frame:Show()
	ns.LayoutReminders() -- the click follows the stance it puts on
end

-- For the tests
function ns.StanceState()
	return { frame = frame, current = current }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		db = ns.db.stance
		frame = CreateFrame("Frame", "WarriorGodStance", UIParent)
		frame:SetFrameStrata("MEDIUM")
		ns.StyleReminder(frame)
		frame:Hide()
		ns.AddReminder("stance", frame, function()
			return current and current.spell or nil
		end, function(tip)
			if current then
				tip:AddLine(current.spell or "?", 1, 1, 1)
				tip:AddLine(current.reason, 1, 0.82, 0, true)
			end
		end)
		table.insert(ns.refreshers, ns.UpdateStance)
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("PLAYER_TARGET_CHANGED")
		self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterEvent("GROUP_ROSTER_UPDATE")
		pcall(self.RegisterEvent, self, "UPDATE_SHAPESHIFT_FORM")
		pcall(self.RegisterEvent, self, "UPDATE_SHAPESHIFT_FORMS")
		self:RegisterEvent("PLAYER_DEAD")
		self:RegisterEvent("PLAYER_ALIVE")
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
	elseif event == "UPDATE_SHAPESHIFT_FORM" then
		-- The attack stance you use, to go back to
		local stance = ns.Stance()
		if stance == "battle" or stance == "berserker" then ns.db.lastAttackStance = stance end
	end
	ns.UpdateStance()
end)
