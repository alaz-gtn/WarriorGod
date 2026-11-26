local _, ns = ...
local L = ns.L

-- Herbalism or Mining without its tracking on, out in the world: an icon in the row above you, the
-- tracking a click would put on (the one you had on last, or the first you know). Gathering.lua,
-- the same file in every ...God addon, says what to show; this puts it in WarriorGod's row. Out of
-- combat only, like MageGod's: in a fight you track nothing new
local frame
local inCombat = false
local current -- what it shows: { key, spell, icon } from ns.GatherReminder()

local function Dead()
	local dead = UnitIsDeadOrGhost("player")
	if ns.IsSecret(dead) then dead = false end
	return dead
end

function ns.UpdateGather()
	if not frame then return end
	if ns.unlocked and ns.db.gather.enabled and ns.IsWarrior() then
		-- A sample to drag around with the rest
		current = { spell = ns.SpellName(ns.GATHER[1].spell), icon = ns.SpellIcon(ns.GATHER[1].spell) }
	elseif inCombat or InCombatLockdown() or Dead() or not ns.IsWarrior() then
		current = nil
	else
		current = ns.GatherReminder()
	end
	if not current then
		frame:Hide()
		return
	end
	frame.icon:SetTexture(current.icon)
	frame.time:SetText("")
	frame:Show()
	ns.LayoutReminders() -- the click follows the tracking it puts on
end

-- Gathering.lua says when your tracking changes or you go in or out of an instance
function ns.GatherChanged()
	ns.UpdateGather()
end

-- /warriorgod gather: the reminder on or off
local function Toggle()
	ns.db.gather.enabled = not ns.db.gather.enabled
	ns.UpdateGather()
	ns.Print(ns.db.gather.enabled and L.GATHER_ON or L.GATHER_OFF)
end
ns.commands.gather = Toggle
ns.commands.recoleccion = Toggle
ns.commands["recolección"] = Toggle

-- For the tests
function ns.GatherState()
	return { frame = frame, current = current }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		frame = CreateFrame("Frame", "WarriorGodGather", UIParent)
		frame:SetFrameStrata("MEDIUM")
		ns.StyleReminder(frame)
		frame:Hide()
		ns.AddReminder("gather", frame, function()
			return current and current.spell or nil
		end, function(tip)
			tip:AddLine(current and current.spell or "?", 1, 1, 1)
		end)
		table.insert(ns.refreshers, ns.UpdateGather)
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterEvent("PLAYER_DEAD")
		self:RegisterEvent("PLAYER_UNGHOST")
		self:RegisterEvent("PLAYER_ALIVE")
		pcall(self.RegisterEvent, self, "PLAYER_CONTROL_GAINED") -- off a flight
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
	end
	ns.UpdateGather()
end)
