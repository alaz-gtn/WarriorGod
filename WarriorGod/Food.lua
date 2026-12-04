local _, ns = ...
local L = ns.L

-- A small reminder beside the chat when you aren't Well Fed: in Forever cooked food also gives +5%
-- XP from kills. Not in a fight and not at max level. A click opens the list of the XP food in your
-- bags; a click on one eats it. With only one kind in your bags, the click eats that one straight
-- away. Those are the game's protected buttons, so the list only opens out of combat, and the button
-- that eats is laid on the reminder out of combat only (as in MageGod). Under it, the reagents running low that Reagents.lua finds (none for a
-- warrior today), each with its item's icon and a tooltip of what spends it, and what Repair.lua says
-- (gear wearing out, bags filling up)
local WELL_FED = 19705 -- every Well Fed has this name
local ROW, ROW_GAP = 22, 2
local ACCENT = { 0.78, 0.61, 0.43 }
local TEXT = { 1, 0.9, 0.75 }

local db
local wellFedName
-- Well Fed in lower case: what the game calls it, and the English and your language's words in
-- case Forever names the buff otherwise
local fedWords = { "well fed" }
local fed -- true / false, nil while the addon hasn't seen your buffs yet
local inCombat = false
local food, row
local reagentRows = {}
local xpFood = {} -- by item: true / false
local foodStock = {} -- { id, count }, in the order of your bags

local function ItemIcon(item)
	return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item) or "Interface\\Icons\\INV_Misc_Food_15"
end

local function Learn()
	wellFedName = ns.SpellName(WELL_FED)
	fedWords = { "well fed", strlower(L.WELL_FED) }
	if wellFedName then fedWords[#fedWords + 1] = strlower(wellFedName) end
end

local function IsFedName(name)
	if type(name) ~= "string" or ns.IsSecret(name) then return false end
	local low = strlower(name)
	for _, word in ipairs(fedWords) do
		if low == word then return true end
	end
	return false
end

-- Reads your buffs; false when the game hides them (in combat, in Forever)
local function Scan()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return false end
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false end
	local found = false
	for i = 1, 40 do
		local aura = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
		if not aura then break end
		if ns.IsSecret(aura) or ns.IsSecret(aura.name) then return false end
		if IsFedName(aura.name) then
			found = true
			break
		end
	end
	fed = found
	return true
end

local function Dead()
	local dead = UnitIsDeadOrGhost("player")
	if ns.IsSecret(dead) then dead = false end
	return dead or (UnitOnTaxi and UnitOnTaxi("player"))
end

local function MaxLevel()
	local maxLevel = GetMaxPlayerLevel and GetMaxPlayerLevel() or 60
	return UnitLevel("player") >= maxLevel
end

local function Missing()
	if not db.enabled or not ns.IsWarrior() or inCombat or InCombatLockdown() or Dead() or MaxLevel() then return false end
	return fed == false
end

-- The XP food in your bags: food whose tooltip promises Well Fed. Each item is looked at once its
-- tooltip has loaded
local function IsXPFood(id, bag, slot)
	if xpFood[id] ~= nil then return xpFood[id] end
	local getInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local classID, subclassID = select(6, getInfo(id))
	-- Food & Drink only
	if classID ~= 0 or subclassID ~= 5 then
		xpFood[id] = false
		return false
	end
	if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then return false end
	local data = C_TooltipInfo.GetBagItem(bag, slot)
	if type(data) ~= "table" or type(data.lines) ~= "table" then return false end
	local use = strlower(ITEM_SPELL_TRIGGER_ONUSE or "Use:")
	local loaded = false
	for _, line in ipairs(data.lines) do
		local text = line.leftText
		if type(text) == "string" and not ns.IsSecret(text) then
			local low = strlower(text)
			for _, word in ipairs(fedWords) do
				if low:find(word, 1, true) then
					xpFood[id] = true
					return true
				end
			end
			-- What eating it does, written out: the game has its text
			if low:sub(1, #use) == use and #low > #use + 8 then loaded = true end
		end
	end
	-- Read before the game had loaded what it does: looked at again next time, not written off
	if loaded then xpFood[id] = false end
	return false
end

local function ScanFood()
	wipe(foodStock)
	if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return end
	local byID = {}
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = type(info) == "table" and info.itemID
			if id and not ns.IsSecret(id) and IsXPFood(id, bag, slot) then
				local entry = byID[id]
				if not entry then
					entry = { id = id, count = 0 }
					byID[id] = entry
					foodStock[#foodStock + 1] = entry
				end
				local count = info.stackCount
				entry.count = entry.count + (type(count) == "number" and not ns.IsSecret(count) and count or 1)
			end
		end
	end
end

-- A dark bar with a tan stripe on its left, the icon in a thin tan frame and the text in light tan
local function Dress(b, height)
	b.back = b:CreateTexture(nil, "BACKGROUND")
	b.back:SetAllPoints()
	b.back:SetColorTexture(0.07, 0.05, 0.03, 0.85)
	b.stripe = b:CreateTexture(nil, "BORDER")
	b.stripe:SetPoint("TOPLEFT")
	b.stripe:SetPoint("BOTTOMLEFT")
	b.stripe:SetWidth(2)
	b.stripe:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("LEFT", 6, 0)
	b.icon:SetSize(height - 6, height - 6)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.edge = b:CreateTexture(nil, "BORDER")
	b.edge:SetPoint("TOPLEFT", b.icon, -1, 1)
	b.edge:SetPoint("BOTTOMRIGHT", b.icon, 1, -1)
	b.edge:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
	b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	b.text:SetPoint("LEFT", b.icon, "RIGHT", 7, 0)
	b.text:SetShadowOffset(1, -1)
	b.text:SetShadowColor(0, 0, 0, 1)
	b.text:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
	ns.UseFont(b.text, ns.THIN_FONT, 13, "")
end

-- The list of your XP food, beside the reminder; a click on one eats it
local menu = CreateFrame("Frame", "WarriorGodFoodMenu", UIParent)
menu:SetSize(120, ROW)
menu:Hide()
local menuRows = {}

local function MenuRow_OnEnter(self)
	if not self.itemID then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.itemID) end
	GameTooltip:AddLine(L.CLICK_EAT, 0.4, 0.8, 1)
	GameTooltip:Show()
end

local function MenuRow(i)
	local b = menuRows[i]
	if b then return b end
	b = CreateFrame("Button", "WarriorGodFoodMenu" .. i, menu, "SecureActionButtonTemplate")
	b:RegisterForClicks("AnyUp", "AnyDown")
	Dress(b, ROW)
	b:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
	b:SetScript("OnEnter", MenuRow_OnEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	-- Once you've picked one the list goes (the game has eaten it by then)
	b:HookScript("OnClick", function(self, _, down)
		if not down and self.itemID and not InCombatLockdown() then menu:Hide() end
	end)
	menuRows[i] = b
	return b
end

local function FillMenu()
	local list = {}
	for _, f in ipairs(foodStock) do
		local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(f.id)
		list[#list + 1] = { id = f.id, text = format("%s  x%d", name or "?", f.count), icon = ItemIcon(f.id) }
	end
	if #list == 0 then list[1] = { text = L.NO_XP_FOOD, icon = ns.SpellIcon(WELL_FED) } end
	local width = 120
	for i, r in ipairs(list) do
		local b = MenuRow(i)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", 0, -(i - 1) * (ROW + ROW_GAP))
		b:SetHeight(ROW)
		b.text:SetText(r.text)
		b.icon:SetTexture(r.icon)
		b.icon:SetDesaturated(r.id == nil)
		b.itemID = r.id
		local use = r.id and ("item:" .. r.id) or nil
		if b:GetAttribute("type") ~= (use and "item" or nil) then b:SetAttribute("type", use and "item" or nil) end
		if b:GetAttribute("item") ~= use then b:SetAttribute("item", use) end
		width = max(width, b.text:GetStringWidth() + ROW + 24)
		b:Show()
	end
	for i = 1, #list do menuRows[i]:SetWidth(width) end
	for i = #list + 1, #menuRows do menuRows[i]:Hide() end
	menu:SetSize(width, #list * (ROW + ROW_GAP) - ROW_GAP)
end

-- Only one kind of XP food in your bags: the click eats it, no list to pick it from. A secure button
-- laid on the reminder, which itself is a plain frame that comes and goes any time
local eat = CreateFrame("Button", "WarriorGodFoodEat", UIParent, "SecureActionButtonTemplate")
eat:RegisterForClicks("AnyUp", "AnyDown")
eat:SetAttribute("type", "item")
eat:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
eat:SetScript("OnEnter", MenuRow_OnEnter) -- the food's tooltip, and that a click eats it
eat:SetScript("OnLeave", GameTooltip_Hide)
eat:Hide()

local function ToggleMenu()
	if InCombatLockdown() then return end
	if menu:IsShown() then
		menu:Hide()
		return
	end
	ScanFood()
	FillMenu()
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", row, "TOPRIGHT", 4, 0)
	menu:Show()
end
ns.ToggleFoodMenu = ToggleMenu

-- A reagent running low: its icon and how many are left; the tooltip says what spends it
local function ReagentRow_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	if self.item and GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item) end
	if self.uses then GameTooltip:AddLine(self.uses, 0.4, 0.8, 1) end
	GameTooltip:Show()
end

local function ReagentRow(i)
	local b = reagentRows[i]
	if b then return b end
	b = CreateFrame("Frame", "WarriorGodReagent" .. i, food)
	b:SetHeight(ROW)
	b:EnableMouse(true)
	Dress(b, ROW)
	b:SetScript("OnEnter", ReagentRow_OnEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	reagentRows[i] = b
	return b
end

-- The button that eats follows the reminder, out of combat
local function SyncEat()
	if InCombatLockdown() then return end
	local one = Missing() and not ns.unlocked and #foodStock == 1 and foodStock[1].id
	if not one then
		eat:Hide()
		return
	end
	local use = "item:" .. one
	if eat:GetAttribute("item") ~= use then eat:SetAttribute("item", use) end
	eat.itemID = one
	eat:SetFrameStrata(food:GetFrameStrata() or "MEDIUM")
	eat:SetFrameLevel((row:GetFrameLevel() or 1) + 5)
	eat:ClearAllPoints()
	eat:SetPoint("TOPLEFT", row, "TOPLEFT")
	eat:SetSize(row:GetWidth(), ROW)
	eat:Show()
	-- Down to one kind while the list was open: nothing left to pick
	if menu:IsShown() then menu:Hide() end
end

function ns.UpdateFood()
	if not food then return end
	local showFood = Missing() or (ns.unlocked and db.enabled and ns.IsWarrior())
	-- Reagents, gear and bags only out of combat, as the food
	local reagents = {}
	if ns.IsWarrior() and not (inCombat or InCombatLockdown()) then
		for _, r in ipairs(ns.ReagentReminders and ns.ReagentReminders() or {}) do
			reagents[#reagents + 1] = { icon = ItemIcon(r.item), grey = r.count == 0, text = r.text, item = r.item, uses = r.uses }
		end
		for _, r in ipairs(ns.RepairReminders and ns.RepairReminders() or {}) do
			reagents[#reagents + 1] = { icon = r.icon, text = r.text }
		end
	end
	local y, width = 0, 120
	if showFood then
		row.icon:SetTexture(ns.SpellIcon(WELL_FED))
		row.icon:SetDesaturated(true)
		row.text:SetText(L.FOOD_MISSING)
		width = max(width, row.text:GetStringWidth() + ROW + 24)
		row:Show()
		y = ROW + ROW_GAP
	else
		row:Hide()
		if not InCombatLockdown() then menu:Hide() end
	end
	for i, r in ipairs(reagents) do
		local b = ReagentRow(i)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", 0, -y)
		b.icon:SetTexture(r.icon)
		b.icon:SetDesaturated(r.grey or false)
		b.text:SetText(r.text)
		b.item, b.uses = r.item, r.uses
		width = max(width, b.text:GetStringWidth() + ROW + 24)
		b:Show()
		y = y + ROW + ROW_GAP
	end
	for i = #reagents + 1, #reagentRows do reagentRows[i]:Hide() end
	-- All as long as the longest, so they stack as one block
	row:SetWidth(width)
	for i = 1, #reagents do reagentRows[i]:SetWidth(width) end
	food:SetSize(width, max(y - ROW_GAP, ROW))
	food:SetShown(y > 0)
	SyncEat()
end
-- Reagents.lua says when your bags or spells change, Repair.lua when your gear or bags do
ns.ReagentsChanged = function() ns.UpdateFood() end
ns.RepairChanged = function() ns.UpdateFood() end

function ns.FoodReport()
	Learn()
	Scan()
	local state = fed and L.FOOD_ON or L.FOOD_OFF
	if fed == nil then state = L.BUFF_UNKNOWN elseif not fed and MaxLevel() then state = L.FOOD_MAX_LEVEL end
	ns.Print(format(L.FOOD_REPORT, state))
	-- The food it took for not giving XP gets a fresh look
	for id, yes in pairs(xpFood) do
		if not yes then xpFood[id] = nil end
	end
	ScanFood()
	local stock = {}
	for _, f in ipairs(foodStock) do
		local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(f.id)
		stock[#stock + 1] = format("%s x%d", name or ("item " .. f.id), f.count)
	end
	ns.Print(format(L.FOOD_STOCK, #stock > 0 and table.concat(stock, ", ") or L.BUFF_NONE))
end

-- For the tests
function ns.FoodState()
	return { food = food, row = row, menu = menu, menuRows = menuRows, eat = eat, fed = fed, stock = foodStock, reagentRows = reagentRows }
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_LOGIN" then
		db = ns.db.food
		food = CreateFrame("Frame", "WarriorGodFood", UIParent)
		food:SetSize(150, ROW)
		food:Hide()
		-- Until you move it, beside the chat, out of the way
		function food:placeDefault()
			if not ChatFrame1 then return false end
			self:ClearAllPoints()
			self:SetPoint("LEFT", ChatFrame1, "RIGHT", 25, 0)
			return true
		end
		row = CreateFrame("Button", "WarriorGodFoodRow", food)
		row:SetPoint("TOPLEFT")
		row:SetHeight(ROW)
		Dress(row, ROW)
		row:SetScript("OnClick", ToggleMenu)
		row:SetScript("OnEnter", function(b)
			GameTooltip:SetOwner(b, "ANCHOR_TOP")
			GameTooltip:AddLine(L.CLICK_FOOD, 0.4, 0.8, 1)
			GameTooltip:Show()
		end)
		row:SetScript("OnLeave", GameTooltip_Hide)
		ns.Movable(food, "food", { "CENTER", "CENTER", 0, 125 }, L.FOOD_NAME)
		Learn()
		Scan()
		ScanFood()
		table.insert(ns.refreshers, ns.UpdateFood)
		self:RegisterUnitEvent("UNIT_AURA", "player")
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("BAG_UPDATE_DELAYED")
		self:RegisterEvent("PLAYER_LEVEL_UP")
		self:RegisterEvent("PLAYER_DEAD")
		self:RegisterEvent("PLAYER_UNGHOST")
		self:RegisterEvent("PLAYER_ALIVE")
		self:RegisterEvent("SPELLS_CHANGED")
	elseif event == "UNIT_AURA" then
		Scan()
	elseif event == "BAG_UPDATE_DELAYED" then
		ScanFood()
		if menu:IsShown() and not InCombatLockdown() then FillMenu() end
	elseif event == "PLAYER_REGEN_DISABLED" then
		inCombat = true
		-- Before the game locks its buttons for the fight
		menu:Hide()
		eat:Hide()
	elseif event == "PLAYER_REGEN_ENABLED" then
		inCombat = false
		Scan()
	elseif event == "SPELLS_CHANGED" then
		Learn()
	end
	ns.UpdateFood()
end)
