local _, ns = ...

-- The buffs of yours someone in your group is missing (GroupBuffs.lua, the same in every ...God
-- addon): one icon each in the row above you, with how many lack it; out of combat a click casts it on
-- the first of them in range. A warrior has none in Forever (GroupBuffs.lua has no warrior's list):
-- it's here, as in the rest of the family, should that change. Battle Shout has its own reminder
local MAX = 3 -- the most any class has (a priest's three)
local icons = {}
local shown = {} -- by icon: the reminder it shows

function ns.UpdateGroupBuffs()
	if not icons[1] then return end
	local list = {}
	if ns.IsWarrior() and not InCombatLockdown() and ns.GroupBuffReminders then list = ns.GroupBuffReminders() end
	for i, frame in ipairs(icons) do
		local r = list[i]
		shown[i] = r
		if r then
			frame.icon:SetTexture(r.icon)
			frame.icon:SetDesaturated(false)
			frame.time:SetText(r.count)
			frame:Show()
		else
			frame:Hide()
		end
	end
	ns.LayoutReminders() -- the clicks follow whom they're for
end
-- GroupBuffs.lua says when your group, its buffs or your spells change
ns.GroupBuffsChanged = function() ns.UpdateGroupBuffs() end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
	for i = 1, MAX do
		local frame = CreateFrame("Frame", "WarriorGodGroupBuff" .. i, UIParent)
		frame:SetFrameStrata("MEDIUM")
		ns.StyleReminder(frame)
		ns.UseFont(frame.time, ns.FONTS[ns.db.range.font], 15, "OUTLINE")
		frame:Hide()
		icons[i] = frame
		-- A click only when someone who lacks it is in range
		ns.AddReminder("group" .. i, frame, function()
			local r = shown[i]
			return r and r.unit and r.spell or nil
		end, function(tip)
			local r = shown[i]
			if r then
				tip:AddLine(r.text, 1, 1, 1)
				if r.click then tip:AddLine(r.click, 0.4, 0.8, 1) end
			end
		end, function()
			local r = shown[i]
			return r and r.unit or nil
		end)
	end
	table.insert(ns.refreshers, ns.UpdateGroupBuffs)
	ns.UpdateGroupBuffs()
end)

-- For the tests
function ns.GroupIconsState()
	return icons, shown
end
