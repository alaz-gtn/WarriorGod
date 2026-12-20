"""Loads the addon against a mocked WoW API (LuaJIT = Lua 5.1) and checks its behaviour.

Usage: python -I test_addon.py <WarriorGod folder> [enUS|esES]
Needs: pip install lupa
"""
import re
import sys
from pathlib import Path

from lupa.luajit21 import LuaRuntime

ADDON = Path(sys.argv[1])
LOCALE = sys.argv[2] if len(sys.argv) > 2 else "enUS"
lua = LuaRuntime(unpack_returned_tuples=True)

printed = []
lua.globals().py_print = lambda *a: printed.append(" ".join(str(x) for x in a))
lua.globals().LOCALE = LOCALE

PREAMBLE = r'''
print = function(...) local t = {} for i = 1, select("#", ...) do t[#t+1] = tostring((select(i, ...))) end py_print(table.concat(t, " ")) end
format = string.format; strlower = string.lower; strupper = string.upper; max = math.max; min = math.min; abs = math.abs
floor = math.floor; ceil = math.ceil
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
GetLocale = function() return LOCALE end
-- A value the game hides from addons
SECRET = {}
-- A hidden value that still carries what it hides, for the game's own setters to use
function Hidden(v) return { hidden = v } end
local function Unwrap(v) if type(v) == "table" and v.hidden ~= nil then return v.hidden end return v end
issecretvalue = function(v) return v == SECRET or (type(v) == "table" and v.hidden ~= nil) end

SPELLS = {
  [6673] = "Battle Shout", [5242] = "Battle Shout", [25289] = "Battle Shout",
  [7384] = "Overpower", [7887] = "Overpower", [6572] = "Revenge", [5308] = "Execute", [20658] = "Execute",
  [100] = "Charge", [6178] = "Charge", [20252] = "Intercept",
  [78] = "Heroic Strike", [284] = "Heroic Strike", [845] = "Cleave",
  [2457] = "Battle Stance", [71] = "Defensive Stance", [2458] = "Berserker Stance", [355] = "Taunt",
  [12966] = "Flurry", [12880] = "Enrage", [1289681] = "Bloodthrill", [19705] = "Well Fed",
  -- The talents the procs come from, and the two new procs' buffs
  [12319] = "Flurry", [12317] = "Enrage", [1289682] = "Bloodthrill", [1323967] = "Gore Drinker",
  [1323969] = "Gore Drinker", [16487] = "Blood Craze", [16488] = "Blood Craze", [402927] = "Victory Rush",
  -- Shields a warrior can carry: protection potions and a priest's
  [7233] = "Fire Protection", [17543] = "Fire Protection", [17544] = "Frost Protection",
  [17] = "Power Word: Shield", [10901] = "Power Word: Shield", [431624] = "Divine Aegis",
  -- For the reagents' wiring: a spell that spends one, and Reagent Economy
  [1856] = "Vanish", [1225503] = "Reagent Economy",
  -- Big cooldowns, debuffs on the target and interrupts
  [871] = "Shield Wall", [1719] = "Recklessness", [20230] = "Retaliation", [12975] = "Last Stand",
  [7386] = "Sunder Armor", [11597] = "Sunder Armor", [772] = "Rend", [6343] = "Thunder Clap",
  [1715] = "Hamstring", [12162] = "Deep Wounds", [12834] = "Deep Wounds",
  [6552] = "Pummel", [6554] = "Pummel", [72] = "Shield Bash", [1672] = "Shield Bash",
  [2383] = "Find Herbs", [2580] = "Find Minerals",
}
-- How far each spell reaches: { min, max }
REACH = { Charge = { 8, 25 }, Intercept = { 8, 25 }, Pummel = { 0, 5 }, ["Shield Bash"] = { 0, 5 } }

-- Game state the tests change
G = { class = "WARRIOR", level = 30, known = {}, auras = {}, auraTimes = {}, secret = false, combat = false,
      now = 100, timers = {}, target = nil, dist = 30, secretRange = false, uncached = {}, items = {},
      group = false, threat = nil, plate = nil, speed = {}, cursor = { 0, 100 }, dead = false, bags = {},
      usable = {}, current = {}, stance = 1, stanceSpell = 2457, stanceField = 4, swingReach = nil, tipsLoading = false }
UnitClass = function() return "Class", G.class end
UnitLevel = function() return G.level end
GetMaxPlayerLevel = function() return 60 end
UnitRace = function() return "Human", "Human" end
GetTime = function() return G.now end
time = function() return 1000000 end
IsPlayerSpell = function(id) return G.known[id] or false end
local function KnownByName(name) for id in pairs(G.known) do if G.known[id] and SPELLS[id] == name then return true end end end
PASSIVE = {}
-- Spell cooldowns, by name or id: what C_Spell.GetSpellCooldown hands over
COOLDOWNS = {}
C_Spell = {
  GetSpellName = function(id) return SPELLS[id] end,
  IsSpellPassive = function(id) return PASSIVE[id] or false end,
  GetSpellTexture = function(id) return id end,
  GetSpellInfo = function(name) if KnownByName(name) then return { name = name, maxRange = REACH[name] and REACH[name][2] } end end,
  IsSpellInRange = function(spell)
    if G.secretRange then return SECRET end
    local r = REACH[spell]
    if r and KnownByName(spell) then return G.dist >= r[1] and G.dist <= r[2] end
  end,
  IsSpellUsable = function(spell) local u = G.usable[spell] if u == nil then return false, false end return u, false end,
  IsCurrentSpell = function(id) return G.current[id] or false end,
  GetSpellCooldown = function(spell) return COOLDOWNS[spell] or { isActive = false, duration = 0, isOnGCD = false } end,
}
C_UnitAuras = { GetAuraDataByIndex = function(unit, i)
  if G.secret then return SECRET end
  -- Your own buffs, or a group member's (by name only)
  if unit ~= "player" then local names = G.unitAuras and G.unitAuras[unit] or {} if names[i] then return { name = names[i] } end return end
  local name = G.auras[i] if not name then return end
  local t = G.auraTimes[name]
  return { name = name, expirationTime = t and t[1] or 0, duration = t and t[2] or 0, spellId = t and t[3] } end }
C_Secrets = { ShouldAurasBeSecret = function() return G.secret end }
-- The stance bar: which form is on, and its spell in the 4th place (or the 5th, as older clients)
GetShapeshiftForm = function() return G.stance end
GetShapeshiftFormInfo = function(i)
  if G.stanceField == 5 then return "icon", "name", true, true, G.stanceSpell end
  return "icon", true, true, G.stanceSpell
end
C_NamePlate = { GetNamePlateForUnit = function() return G.plate end }
UnitExists = function(u)
  if u == "target" then return G.target ~= nil end
  local n = u:match("^party(%d)$") if n then return tonumber(n) <= (G.partySize or 0) end
  return true
end
IsInRaid = function() return false end
UnitIsUnit = function(a, b) return a == b end
UnitName = function(u) return G.names and G.names[u] or u end
UnitIsConnected = function() return true end
-- Gear and bags: durability by slot { now, top }, free slots by bag, a merchant who repairs
GetInventoryItemDurability = function(slot) local d = G.durability and G.durability[slot] if d then return d[1], d[2] end end
CanMerchantRepair = function() return G.canRepair or false end
UnitCanAttack = function() return G.target and G.target.hostile end
UnitIsDead = function() return G.target and G.target.dead or false end
UnitIsDeadOrGhost = function() return G.dead end
UnitOnTaxi = function() return G.taxi or false end
IsInInstance = function() return G.instance or false, G.instance and "party" or "none" end
-- The minimap's tracking list: { name, spellID, active, type }
G.tracking = {}
C_Minimap = { GetNumTrackingTypes = function() return #G.tracking end, GetTrackingInfo = function(i) return G.tracking[i] end }
UnitAffectingCombat = function() return G.combat end
InCombatLockdown = function() return G.combat end
CheckInteractDistance = function(_, i) if G.secretRange then return SECRET end return G.dist <= (i == 3 and 8 or 28) end
GetUnitSpeed = function(u) return G.speed[u] or 0 end
IsInGroup = function() return G.group end
UnitGetTotalAbsorbs = function() return G.absorb end
-- The timer of a spell's cooldown without the global one, as MageGod's harness has it: not zero
-- while it's cooling down (unless the test says it's only the global one, gcd), hidden with secretZero
C_Spell.GetSpellCooldownDuration = function(id)
  local cd = COOLDOWNS[id]
  return { IsZero = function() if cd and cd.secretZero then return SECRET end return not (cd and cd.isActive and not cd.gcd) end }
end
-- Loss of control (a stun, a silence, a disarm, a school lockout): how many are on you
G.LOC = 0
C_LossOfControl = { GetActiveLossOfControlDataCount = function() return G.LOC end }
-- What your target casts: the values UnitCastingInfo / UnitChannelInfo hand over, or nothing
UnitCastingInfo = function() if G.cast then return unpack(G.cast, 1, 11) end end
UnitChannelInfo = function() if G.channel then return unpack(G.channel, 1, 12) end end
-- A merchant's items
G.merchant = {}
GetMerchantNumItems = function() return #G.merchant end
GetMerchantItemID = function(i) return G.merchant[i] end
UnitDetailedThreatSituation = function() if G.threat then return G.threat[1], G.threat[2], G.threat[3], G.threat[4] end end
-- Swing timers: the weapons' icons and speeds, the range the game reports, and its own setting
ITEM_TEXTURES = { [16] = 135300, [17] = 135310 }
GetInventoryItemID = function(_, slot) if slot == 16 then return G.mainHand end if slot == 17 then return G.offHand end end
GetInventoryItemTexture = function(_, slot) if GetInventoryItemID(nil, slot) then return ITEM_TEXTURES[slot] end end
UnitAttackSpeed = function() return G.mhSpeed, G.ohSpeed end
SWING_RANGE, SWING_CHECKS = {}, {}
C_SwingTimer = { EnableRangeCheck = function(t, on) SWING_CHECKS[t] = on end,
  IsTargetWithinSwingRange = function(t) if t == 0 and G.swingReach ~= nil then return G.swingReach end return SWING_RANGE[t] end }
CVARS = { showSwingTimer = "1" }
C_CVar = { GetCVar = function(n) return CVARS[n] end, SetCVar = function(n, v) CVARS[n] = v end }
-- Food in the bags: by bag, { itemID, count }; what each one's tooltip says
NUM_BAG_SLOTS = 4
FOODS = { [701] = "Freshly Baked Bread", [703] = "Roasted Boar Meat", [724] = "Goretusk Liver Pie" }
ITEM_SPELL_TRIGGER_ONUSE = "Use:"
FOOD_TIPS = {
  [701] = "Use: Restores 552 health over 24 sec. Must remain seated while eating.",
  [703] = "Use: Restores 58 health over 18 sec.  Must remain seated while eating.  If you spend at least 10 sec eating, you will become well fed and gain 1 Strength for 15 min.  Additionally, experience gained from kills is increased by 5%. (1 Sec Cooldown)",
  [724] = "Use: Restores 243 health over 21 sec.  Must remain seated while eating.  If you spend at least 10 sec eating, you will become well fed and gain 4 Stamina and Spirit for 15 min.  Additionally, experience gained from kills is increased by 5%.",
}
C_Container = {
  GetContainerNumFreeSlots = function(bag) if G.free then return G.free[bag] or 0, 0 end return 16, 0 end, -- roomy unless a test says otherwise
  GetContainerNumSlots = function(bag) return G.bags[bag] and #G.bags[bag] or 0 end,
  GetContainerItemInfo = function(bag, slot) local it = G.bags[bag] and G.bags[bag][slot] if it then return { itemID = it[1], stackCount = it[2] } end end,
}
C_TooltipInfo = { GetBagItem = function(bag, slot)
  local it = G.bags[bag] and G.bags[bag][slot]
  if not it then return end
  -- Before the game has loaded what the item does, only its name
  if G.tipsLoading then return { lines = { { leftText = FOODS[it[1]] } } } end
  return { lines = { { leftText = FOODS[it[1]] }, { leftText = FOOD_TIPS[it[1]] } } }
end }
C_Item = {
  GetItemInfo = function(id) if ITEM_YARDS[id] then return "range item" end end,
  IsItemDataCachedByID = function(id) return not G.uncached[id] end,
  IsItemInRange = function(id)
    if G.secretRange then return SECRET end
    if G.uncached[id] or not ITEM_YARDS[id] then return nil end
    return G.dist <= ITEM_YARDS[id]
  end,
  RequestLoadItemDataByID = function() end,
  GetItemCount = function(id) return G.items[id] or 0 end,
  GetItemNameByID = function(id) return FOODS[id] or "item " .. id end,
  GetItemIconByID = function(id) return id * 10 end,
  -- Food is class 0, weapons 2 (the 900s), a shield is armour, 4
  GetItemInfoInstant = function(id) if FOODS[id] then return id, "t", "s", "", 0, 0, 5 end
    if id == 902 then return id, "t", "s", "", 0, 4, 6 end
    if id >= 900 and id < 910 then return id, "t", "s", "", 0, 2, 0 end
    return id, "t", "s", "", 0, 15, 0 end,
}
ITEM_YARDS = {}
function BuildItemYards(ns) for _, step in ipairs(ns.RANGE_ITEMS) do for _, id in ipairs(step[2]) do ITEM_YARDS[id] = step[1] end end end
function Uncache(ns, yards) for _, step in ipairs(ns.RANGE_ITEMS) do if step[1] == yards then for _, id in ipairs(step[2]) do G.uncached[id] = true end end end end
C_Timer = { After = function(t, f) table.insert(G.timers, f) end, NewTicker = function() return { Cancel = function() end } end }
function RunTimers() local t = G.timers G.timers = {} for _, f in ipairs(t) do f() end end
GetCursorPosition = function() return G.cursor[1], G.cursor[2] end
-- A screen pixel is half a UI unit here
PixelUtil = { GetPixelToUIUnitFactor = function() return 0.5 end }

-- Frames and textures: the methods the tests look at keep their state, the rest do nothing
local function Texture() local t = { shown = true } setmetatable(t, { __index = function(_, k) return function(self, ...)
  if k == "SetShown" then self.shown = (...) and true or false
  elseif k == "Hide" then self.shown = false elseif k == "Show" then self.shown = true
  elseif k == "IsShown" then return self.shown
  elseif k == "SetTexture" then self.tex = ... elseif k == "SetDesaturated" then self.desat = ...
  elseif k == "SetColorTexture" or k == "SetTextColor" then self.color = { ... }
  elseif k == "SetVertexColor" then self.vertex = { ... }
  elseif k == "SetAlpha" then self.alpha = ...
  elseif k == "SetText" then
    -- As in the game: a text with no font can't be written
    if rawget(self, "isFont") and not rawget(self, "font") then error("FontString:SetText(): Font not set", 2) end
    self.text = ...
  elseif k == "GetStringWidth" then return #tostring(self.text or "") * 6
  elseif k == "SetFormattedText" then
    if rawget(self, "isFont") and not rawget(self, "font") then error("FontString:SetFormattedText(): Font not set", 2) end
    local args = { ... }
    for i = 2, #args do if issecretvalue(args[i]) then self.hiddenText = true end args[i] = Unwrap(args[i]) end
    self.text = format(unpack(args))
  elseif k == "SetFont" then self.font = { ... }
  elseif k == "SetFontObject" then local o = ... self.fontObject = o self.font = o and o.font self.color = nil
  elseif k == "GetTextColor" then if rawget(self, "color") then return unpack(self.color) end
  elseif k == "SetPoint" then self.points = rawget(self, "points") or {} table.insert(self.points, { ... })
  elseif k == "ClearAllPoints" then self.points = {}
  elseif k == "SetSize" then self.width, self.height = ...
  elseif k == "SetWidth" then self.width = ... elseif k == "SetHeight" then self.height = ...
  elseif k == "GetText" then return self.text
  elseif k == "CreateAnimationGroup" then return CreateFrame("Frame") end
end end }) return t end
NAMED = {}
-- Secure frames, and what an addon tried to do to them in a fight
SECURE, BLOCKED = {}, {}
function Protected(frame)
  for _, s in ipairs(SECURE) do
    local p = s
    while p do
      if rawequal(p, frame) then return true end
      p = rawget(p, "parent")
    end
  end
  return false
end

function CreateFrame(kind, name, parent, template)
  local f = { scripts = {}, events = {}, kind = kind, parent = parent, template = template, shown = true, attrs = {}, width = 100 }
  setmetatable(f, { __index = function(_, k)
    if k:match("^Create") then return function() return CreateFrame("Frame") end end
    if k:match("^%u") then return function() end end
  end })
  function f:SetScript(n, fn) self.scripts[n] = fn end
  function f:GetScript(n) return self.scripts[n] end
  function f:RegisterEvent(e) self.events[e] = true end
  function f:RegisterUnitEvent(e) self.events[e] = true end
  function f:UnregisterEvent(e) self.events[e] = nil end
  function f:CreateTexture() local t = Texture() self.regions = self.regions or {} table.insert(self.regions, t) return t end
  -- A text made without a template has no font until one is set; with one, it has the template's
  function f:CreateFontString(_, _, template) local t = Texture() t.isFont = true if template then t.font = { template } end
    self.regions = self.regions or {} table.insert(self.regions, t) return t end
  function f:SetAlpha(a) self.alpha = a end
  -- The game reads the secret itself: the frame gets one alpha or the other
  function f:SetAlphaFromBoolean(b, yes, no) if Unwrap(b) then self.alpha = yes else self.alpha = no end end
  -- Showing or hiding runs its OnShow or OnHide hooks, as the game does
  local function Shown(self, v)
    local was = self.shown
    self.shown = v and true or false
    local hook = was ~= self.shown and self.hooks and self.hooks[self.shown and "OnShow" or "OnHide"]
    if hook then hook(self) end
  end
  function f:SetShown(v) Shown(self, v) end
  function f:Hide() Shown(self, false) end function f:Show() Shown(self, true) end
  function f:IsShown() return self.shown end
  function f:IsVisible() return self.shown end
  function f:SetChecked(v) self.checked = v and true or false end
  function f:GetChecked() return self.checked end
  function f:GetFrameLevel() return 1 end
  function f:GetParent() return self.parent end
  function f:SetPoint(...) self.point = { ... } end
  function f:GetPoint() local p = self.point return p[1], p[2], p[3], p[4], p[5] end
  function f:SetSize(w, h) self.width, self.height = w, h end
  function f:SetWidth(w) self.width = w end
  function f:SetHeight(h) self.height = h end
  function f:HookScript(n, fn) self.hooks = self.hooks or {} self.hooks[n] = fn end
  function f:GetWidth() return self.width end
  function f:GetHeight() return self.height end
  function f:GetCenter() return 0, 0 end
  function f:GetEffectiveScale() return 1 end
  function f:SetText(t) self.text = t end
  function f:GetText() return self.text end
  function f:SetAttribute(k, v) self.attrs[k] = v end
  function f:SetStatusBarColor(...) self.barColor = { ... } end
  function f:SetValue(v) self.value = Unwrap(v) self.hiddenValue = issecretvalue(v) end
  function f:SetMinMaxValues(a, b) self.minmax = { Unwrap(a), Unwrap(b) } end
  function f:GetAttribute(k) return self.attrs[k] end
  function f:SetScale(s) self.scale = s end
  function f:Play() self.playing = true end
  function f:Stop() self.playing = false end
  function f:IsPlaying() return self.playing end
  function f:SetLooping(l) self.looping = l end
  -- Forever's aura container: one slot, whose button the addon dresses; the game plays what it's given
  if kind == "AuraContainer" then
    function f:SetEnabled(v) self.enabled = v end
    function f:SetUnit(u) self.unit = u end
    function f:AddAuraSlot(key, filter, options)
      self.slot = { key = key, filter = filter, opts = options }
      local button = CreateFrame("Button", nil, self)
      button.shownAnims, button.assignedAnims = {}, {}
      function button:AddAuraShownAnimation(g) table.insert(self.shownAnims, g) end
      function button:AddAuraAssignedAnimation(g) table.insert(self.assignedAnims, g) end
      function button:SetDurationText(text, opts) self.durationText = { text = text, options = opts } end
      function button:SetIcon(t) self.iconTexture = t end
      function button:SetApplicationCount(t) self.countText = t end
      self.button = button
      options.initializeFrame(button)
    end
  end
  FRAMES = FRAMES or {} table.insert(FRAMES, f)
  if name then NAMED[name] = f end
  -- As in the game: in a fight a secure button, and any frame holding one, can't be shown, hidden,
  -- moved or changed by an addon (the game blocks it). Recorded in BLOCKED, the tests fail on it
  if type(template) == "string" and template:find("Secure") then SECURE[#SECURE + 1] = f end
  for _, method in ipairs({ "Show", "Hide", "SetShown", "SetAttribute", "SetPoint", "ClearAllPoints", "SetParent", "SetSize" }) do
    local orig = rawget(f, method)
    if orig then
      f[method] = function(self, ...)
        if InCombatLockdown() and not ENTERING_COMBAT and Protected(self) then
          local info = debug.getinfo(2, "Sl")
          if info and info.source:sub(1, 1) == "@" then
            BLOCKED[#BLOCKED + 1] = info.source:sub(2) .. ":" .. tostring(info.currentline) .. " " .. method .. " on " .. tostring(name or "a secure frame")
          end
        end
        return orig(self, ...)
      end
    end
  end
  return f
end
-- Font objects: one per name, the last font set on it counts
FONT_OBJECTS = {}
function CreateFont(name)
  local f = { name = name }
  function f:SetFont(...) self.font = { ... } end
  function f:GetFont() return unpack(self.font) end
  FONT_OBJECTS[name] = f
  return f
end
UIParent = CreateFrame("Frame")
Minimap = CreateFrame("Frame")
ChatFrame1 = CreateFrame("Frame")
Minimap.width = 140
GameFontNormal = { GetFont = function() return "font" end }
UISpecialFrames = {}
CustomAuraContainerAuraProcessingPolicy = { None = 0 }
Enum = { NumericRuleFormatRounding = { Up = 2 } }
C_StringUtil = { CreateNumericRuleFormatter = function()
  return { SetBreakpoints = function(self, rules) self.rules = rules end }
end }
ColorPickerFrame = { SetupColorPickerAndShow = function(self, info) COLOR_INFO = info end, GetColorRGB = function() return 0, 0, 1 end }
SOUNDKIT = { IG_MAINMENU_OPTION_CHECKBOX_ON = 1 }
PlaySound = function() end
TOOLTIP = {}
GameTooltip = { SetOwner = function() TOOLTIP = {} end, AddLine = function(_, s) table.insert(TOOLTIP, s) end, Show = function() end }
GameTooltip_Hide = function() end
SlashCmdList = {}
-- Talent reset: the trainer's options, the game's price dialog, the gold and the server's clock
GOSSIP_OPTIONS = {}
C_GossipInfo = { GetOptions = function() return GOSSIP_OPTIONS end, SelectOption = function() end }
GossipFrame = CreateFrame("Frame")
POPUPS = {}
StaticPopup_FindVisible = function(which) return POPUPS[which] end
GetMoney = function() return G.money or 0 end
GetServerTime = function() return G.server or 0 end
date = os.date
ConfirmTalentWipe = function() end
hooksecurefunc = function(a, b, c)
  local t, key, fn = _G, a, b
  if type(a) == "table" then t, key, fn = a, b, c end
  local orig = t[key]
  t[key] = function(...) local r = { orig(...) } fn(...) return unpack(r) end
end

function Same(a, b) return rawequal(a, b) end
function Fire(event, ...) for _, f in ipairs(FRAMES) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end end end
-- Every frame's OnUpdate once, as the game does each frame (only shown ones)
function Tick(dt) for _, f in ipairs(FRAMES) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt or 0.2) end end end
'''
lua.execute(PREAMBLE)

GUARDS = '''
-- PLAYER_REGEN_DISABLED is the last moment the game lets an addon change its secure buttons
ENTERING_COMBAT = false
local fire = Fire
Fire = function(event, ...)
  ENTERING_COMBAT = event == "PLAYER_REGEN_DISABLED"
  fire(event, ...)
  ENTERING_COMBAT = false
end
-- Globals an addon file leaves behind: only its own name's, SLASH_ and BINDING_ are fine
LEAKS = {}
setmetatable(_G, { __newindex = function(t, k, v)
  local info = debug.getinfo(2, "Sl")
  if info and info.source:sub(1, 1) == "@" and type(k) == "string" and not k:find("^WarriorGod")
    and not k:find("^SLASH_") and not k:find("^BINDING_") then
    LEAKS[#LEAKS + 1] = info.source:sub(2) .. ":" .. tostring(info.currentline) .. " " .. k
  end
  rawset(t, k, v)
end })
'''
lua.execute(GUARDS)

load = lua.eval('function(src, name) return assert(loadstring(src, "@" .. name)) end')
ns = lua.table()
toc = Path(ADDON, "WarriorGod.toc").read_text(encoding="utf-8")
files = re.findall(r"^(\w+\.lua)$", toc, re.M)
for fname in files:
    load(Path(ADDON, fname).read_text(encoding="utf-8"), fname)("WarriorGod", ns)

G = lua.globals()
S = G.G  # the game state
G.BuildItemYards(ns)
L = ns.L
es = LOCALE in ("esES", "esMX")
fails = []


def check(cond, msg):
    print(("OK   " if cond else "FAIL ") + msg)
    if not cond:
        fails.append(msg)


def slash(arg):
    printed.clear()
    G.SlashCmdList.WARRIORGOD(arg)
    return list(printed)


def know(*ids, on=True):
    for i in ids:
        S.known[i] = on
    G.Fire("SPELLS_CHANGED")


def auras(**times):
    """auras(name=(seconds left, duration[, spell id])) puts those buffs on you"""
    S.auras = lua.table(*[n.replace("_", " ") for n in times])
    S.auraTimes = lua.table()
    for n, (left, *rest) in times.items():
        S.auraTimes[n.replace("_", " ")] = lua.table(S.now + left if left else 0, *rest)
    G.Fire("UNIT_AURA", "player")


def later(seconds):
    S.now = S.now + seconds


# ---------------------------------------------------------------- Every text the code asks for
sources = "\n".join(Path(ADDON, f).read_text(encoding="utf-8") for f in files)
keys = set(re.findall(r"\bL\.([A-Z][A-Z0-9_]+)", sources))
keys |= {"OPT_REACTIVE_" + k.upper() for k in ("overpower", "revenge", "execute", "victory")}
keys |= {"OPT_PROC_" + k.upper() for k in ("flurry", "enrage", "thrill", "gore", "craze")}
missing = sorted(k for k in keys if L[k] is None)
check(not missing, f"every text the code uses is in {LOCALE}: {missing}")
english = Path(ADDON, "Locales.lua").read_text(encoding="utf-8").split('if GetLocale() == "esES"')
spanish = set(re.findall(r"^\tL\.([A-Z][A-Z0-9_]+) =", english[1], re.M))
english_keys = set(re.findall(r"^\t([A-Z][A-Z0-9_]+) =", english[0], re.M))
untranslated = sorted(english_keys - spanish - {"PREFIX", "YARDS", "METERS"})
check(not untranslated, f"and every English text has its Spanish one: {untranslated}")
check(L.SUBTITLE == ("Mejoras para guerreros" if es else "Quality of life for warriors"), f"in {LOCALE}")

# ---------------------------------------------------------------- Login: a level 30 warrior
S.known = lua.table()
# Fury and Arms talents for Flurry, Enrage and Bloodthrill; not yet Blood Craze nor Gore Drinker
for i in (6673, 7384, 6572, 5308, 100, 78, 845, 2457, 71, 12319, 12317, 1289682):
    S.known[i] = True
S.mainHand = 900
G.Fire("ADDON_LOADED", "WarriorGod")
G.Fire("PLAYER_LOGIN")
db = G.WarriorGodDB
check(db.shout.enabled and db.reactive.enabled and db.swing.enabled and db.range.enabled and db.food.enabled
      and db.procs.flurry.enabled and db.version == 2, "settings filled in from the defaults")
check(G.SlashCmdList.WARRIORGOD is not None and G.SLASH_WARRIORGOD1 == "/warriorgod" and G.SLASH_WARRIORGOD2 == "/guerrero",
      "/warriorgod and /guerrero")
out = slash("")
check(G.NAMED["WarriorGodOptions"] is not None and G.NAMED["WarriorGodOptions"].shown, "/warriorgod opens the options")
slash("")
check(not G.NAMED["WarriorGodOptions"].shown, "and closes them")

# ---------------------------------------------------------------- Stances
check(ns.Stance() == "battle", "Battle Stance read from the stance bar")
S.stance, S.stanceSpell = 2, 71
check(ns.Stance() == "defensive", "Defensive Stance")
S.stanceField = 5
check(ns.Stance() == "defensive", "an older client's stance bar, its spell in the fifth place")
S.stanceField = 4
S.stance = 0
check(G.Same(ns.Stance(), None), "no stance")
S.stance = G.SECRET
check(G.Same(ns.Stance(), None), "a hidden one: nothing guessed")
S.stance, S.stanceSpell = 1, 2457

# ---------------------------------------------------------------- Battle Shout
shout = G.NAMED["WarriorGodShout"]
click = G.NAMED["WarriorGodReminderClickshout"]
check(not shout.shown, "no buffs on, nothing targeted, out of combat: no shout reminder")
S.target = lua.table(hostile=True)
G.Fire("PLAYER_TARGET_CHANGED")
check(shout.shown and shout.icon.desat and shout.time.text == "" and shout.icon.tex == 6673,
      "an enemy targeted: Battle Shout, grey, missing")
check(click.shown and click.attrs["spell1"] == "Battle Shout" and click.attrs["type1"] == "spell", "a click shouts")
auras(Battle_Shout=(170, 180, 6673))
check(not shout.shown, "Battle Shout on with almost 3 minutes left: nothing")
later(160)
ns.UpdateShout()
check(shout.shown and not shout.icon.desat and shout.time.text == "10", f"10 seconds left: in colour, counting ({shout.time.text})")
later(11)
auras()
check(shout.shown and shout.icon.desat, "gone: grey again")
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")
check(not shout.shown and not click.shown, "nothing targeted: out of the way")
db.shout.always = True
ns.UpdateShout()
check(shout.shown, "unless you want it always")
db.shout.always = False
# In a fight Forever hides your buffs: a shout you cast counts from then on
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
S.secret = True
G.Fire("UNIT_AURA", "player")
check(shout.shown and shout.icon.desat and not click.shown, "in a fight it's missing, and the click waits for the end of it")
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 6673)
check(not shout.shown, "you shout: it's on")
later(170)
ns.UpdateShout()
check(shout.shown and shout.time.text == "10", f"3 minutes on, 10 seconds left ({shout.time.text})")
later(11)
ns.UpdateShout()
check(shout.shown and shout.icon.desat, "and then it's missing")
db.shout.enabled = False
ns.UpdateShout()
check(not shout.shown, "it can be turned off")
db.shout.enabled = True
S.secret = False
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
S.target = lua.table(hostile=True)
G.Fire("PLAYER_TARGET_CHANGED")
check(shout.shown and click.shown, "after the fight, with an enemy targeted: there, and clickable")
db.shout.click = False
ns.LayoutReminders()
check(not click.shown, "the click can be turned off")
db.shout.click = True
ns.LayoutReminders()
S.dead = True
ns.UpdateShout()
check(not shout.shown, "dead: nothing")
S.dead = False
know(6673, on=False)
check(not shout.shown, "not learned: nothing")
know(6673)
out = slash("bufos" if es else "buffs")
check(out[0] == L.PREFIX + L.SHOUT_REPORT % L.BUFF_NONE, f"/warriorgod buffs: what it sees ({out[0]})")
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")

# ---------------------------------------------------------------- Food
fs = ns.FoodState()
food, frow, menu = fs.food, fs.row, fs.menu
check(food.shown and frow.text.text == L.FOOD_MISSING and frow.icon.desat, "not Well Fed: the small food reminder")
check(food.point[1] == "LEFT" and G.Same(food.point[2], G.ChatFrame1), "beside the chat until you move it")
eat = fs.eat
check(not eat.shown, "no XP food in your bags: the click opens the list (it says there's none)")
S.bags = lua.table()
S.bags[0] = lua.table(lua.table(701, 4), lua.table(703, 57))
G.Fire("BAG_UPDATE_DELAYED")
check(eat.shown and eat.template == "SecureActionButtonTemplate" and eat.attrs["type"] == "item"
      and eat.attrs["item"] == "item:703", "only one kind of XP food in your bags: the click eats it, no list")
check(eat.point[1] == "TOPLEFT" and G.Same(eat.point[2], frow) and eat.width == frow.width and eat.height == frow.height,
      "laid on the reminder")
eat.scripts.OnEnter(eat)
check(list(G.TOOLTIP.values()) == [L.CLICK_EAT], "its tooltip: that a click eats it")
check(not menu.shown, "and no list opens")
# Two kinds: the click opens the list to pick one
S.bags[0] = lua.table(lua.table(701, 4), lua.table(703, 57), lua.table(724, 3))
G.Fire("BAG_UPDATE_DELAYED")
check(not eat.shown, "two kinds: the click doesn't eat")
frow.scripts.OnClick(frow)
rows = [r for r in fs.menuRows.values() if r.shown]
check(menu.shown and len(rows) == 2 and rows[0].attrs["type"] == "item" and rows[0].attrs["item"] == "item:703"
      and rows[0].text.text == "Roasted Boar Meat  x57" and rows[1].attrs["item"] == "item:724",
      f"it opens the list of the XP food in your bags, a click on one eats it ({[r.text.text for r in rows]})")
frow.scripts.OnClick(frow)
check(not menu.shown, "a click again closes it")
frow.scripts.OnClick(frow)
S.bags[0] = lua.table(lua.table(701, 4), lua.table(703, 57))
G.Fire("BAG_UPDATE_DELAYED")
check(not menu.shown and eat.shown and eat.attrs["item"] == "item:703",
      "down to one kind with the list open: it closes, and the click eats that one")
ns.SetUnlocked(True)
check(not eat.shown, "while you move the displays: nothing to eat on a click")
ns.SetUnlocked(False)
check(eat.shown, "back after")
auras(Well_Fed=(800, 900))
check(not food.shown and not eat.shown, "Well Fed: gone")
auras()
check(food.shown and eat.shown, "back when it ends")
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(not food.shown and not eat.shown, "not in a fight")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(eat.shown, "back after the fight")
S.level = 60
ns.UpdateFood()
check(not food.shown, "not at max level: no XP to gain")
S.level = 30
ns.UpdateFood()
out = slash("buffs")
check(out[1] == L.PREFIX + L.FOOD_REPORT % L.FOOD_OFF and out[2] == L.PREFIX + L.FOOD_STOCK % "Roasted Boar Meat x57",
      f"/warriorgod buffs: the food and your XP food ({out[1:]})")
auras(Well_Fed=(800, 900))

# ---------------------------------------------------------------- Reagents running low (Reagents.lua)
check(G.Same(ns.REAGENTS.WARRIOR, None) and len(list(ns.ReagentReminders().values())) == 0,
      "a warrior spends no reagents in Forever: nothing to remind")
check(db.reagents.enabled and Path(ADDON, "Reagents.lua").read_text(encoding="utf-8")
      == Path(ADDON, "..", "..", "MageGod", "MageGod", "Reagents.lua").read_text(encoding="utf-8")
      if Path(ADDON, "..", "..", "MageGod", "MageGod", "Reagents.lua").exists() else db.reagents.enabled,
      "on by default, and the same file as MageGod's")
# Should a warrior ever spend one, this is how it would show: a reagent of the test's own
ns.REAGENTS.WARRIOR = lua.eval("{ { item = 5140, low = 5, vendor = true, spells = { 1856 } }, { item = 6265, low = 3, spells = { 1856 } } }")
know(1856)
S["items"][5140], S["items"][6265] = 2, 0
auras(Well_Fed=(800, 900))
G.Fire("BAG_UPDATE_DELAYED")
rrows = [r for r in fs.reagentRows.values() if r.shown]
check(
      food.shown and len(rrows) == 2 and rrows[0].text.text == ns.REAGENT_TEXT.LOW % ("item 5140", 2)
      and rrows[1].text.text == ns.REAGENT_TEXT.NONE % "item 6265" and rrows[1].icon.desat,
      f"low: a row beside the chat for each, with how many are left ({[r.text.text for r in rrows]})")
check(rrows[0].icon.tex == 51400 and rrows[0].uses == ns.REAGENT_TEXT.FOR % "Vanish", "the item's icon, and what spends it in its tooltip")
rrows[0].scripts.OnEnter(rrows[0])
check(ns.REAGENT_TEXT.FOR % "Vanish" in list(G.TOOLTIP.values()), "the tooltip says so")
auras()
check(frow.shown and rrows[0].point[3] == -(22 + 2), "under the food reminder when that shows too")
auras(Well_Fed=(800, 900))
S.merchant = lua.table(159, 5140)
printed.clear()
G.Fire("MERCHANT_SHOW")
check(printed == [L.PREFIX + ns.REAGENT_TEXT.VENDOR % ("item 5140", 2)], f"a vendor that sells it: a line in the chat ({printed})")
S.merchant = lua.table()
know(1225503)
check(len([r for r in fs.reagentRows.values() if r.shown]) == 1 and fs.reagentRows[1].text.text == ns.REAGENT_TEXT.NONE % "item 6265",
      "with Reagent Economy only the ones vendors don't sell")
know(1225503, on=False)
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(not food.shown, "not in a fight")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
db.reagents.enabled = False
ns.RefreshReagents()
check(not food.shown, "it can be turned off")
db.reagents.enabled = True
ns.REAGENTS.WARRIOR = None
ns.RefreshReagents()
check(not food.shown, "back to a warrior's real list: nothing")

# ---------------------------------------------------------------- Overpower, Revenge and Execute
place = G.NAMED["WarriorGodReactive"]
op = ns.ReactiveState("overpower")
S.target = lua.table(hostile=True)
G.Fire("PLAYER_TARGET_CHANGED")
check(not place.shown, "nothing usable: nothing")
S.usable["Overpower"] = True
G.Fire("SPELL_UPDATE_USABLE")
op = ns.ReactiveState("overpower")
check(place.shown and op.art.box.shown and op.ready and op.art.box.alpha == 0, "the target dodged: Overpower pops in")
check(op.art.icon.tex == 7384 and op.art.shine.vertex[1] == 1, "its icon, with the shine behind it")
later(0.2)
G.Tick(0.01)
check(abs(op.art.box.alpha - 0.9) < 1e-9 and op.art.box.width == 64, f"and holds, full size ({op.art.box.alpha}, {op.art.box.width})")
later(3)
G.Tick(0.01)
check(abs(op.art.box.alpha - 0.9) < 1e-9, "it stays while you can use it")
S.usable["Execute"] = True
G.Fire("SPELL_UPDATE_USABLE")
ex = ns.ReactiveState("execute")
check(op.art.box.point[4] == -38 and ex.art.box.point[4] == 38 and place.width == 140,
      f"two at once: side by side, centred ({op.art.box.point[4]}, {ex.art.box.point[4]})")
# The global cooldown isn't its own
G.COOLDOWNS["Overpower"] = lua.table(isActive=True, duration=1.5, isOnGCD=True)
G.Fire("SPELL_UPDATE_COOLDOWN")
check(ns.ReactiveState("overpower").ready, "the global cooldown: still up")
G.COOLDOWNS["Overpower"] = lua.table(isActive=True, duration=5)
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 7384)
op = ns.ReactiveState("overpower")
check(not op.ready and op.goneAt is not None, "used: its own cooldown, it goes")
later(0.2)
G.Tick(0.01)
check(not op.art.box.shown and ex.art.box.point[4] == 0, "gone quickly, and Execute moves to the middle")
# In a fight the times may be hidden: then it's its own cooldown if you cast it lately
G.COOLDOWNS["Overpower"] = lua.table(isActive=True, duration=G.SECRET, isOnGCD=G.SECRET)
G.Fire("SPELL_UPDATE_COOLDOWN")
check(not ns.ReactiveState("overpower").ready, "hidden times, cast 0.2 s ago: its own cooldown")
later(5)
G.Fire("SPELL_UPDATE_COOLDOWN")
check(ns.ReactiveState("overpower").ready, "hidden times, not cast lately: the global one, so it's up")
G.COOLDOWNS["Overpower"] = None
S.usable["Overpower"] = G.SECRET
G.Fire("SPELL_UPDATE_USABLE")
check(not ns.ReactiveState("overpower").ready, "the game hides whether it can be cast: nothing guessed")
S.usable["Overpower"] = False
S.usable["Execute"] = False
G.Fire("SPELL_UPDATE_USABLE")
later(1)
G.Tick(0.01)
check(not place.shown, "nothing usable: all gone")
db.reactive.stay = False
ns.StyleReactive()
S.usable["Revenge"] = True
G.Fire("SPELL_UPDATE_USABLE")
rv = ns.ReactiveState("revenge")
later(0.5)
G.Tick(0.01)
check(rv.art.box.shown and rv.art.box.alpha < 0.9, "not kept up: it pops and starts fading")
later(1)
G.Tick(0.01)
check(not place.shown, "and is gone in under a second, though Revenge can still be used")
db.reactive.stay = True
S.usable["Revenge"] = False
G.Fire("SPELL_UPDATE_USABLE")
db.reactive.revenge = False
S.usable["Revenge"] = True
G.Fire("SPELL_UPDATE_USABLE")
check(not ns.ReactiveState("revenge").ready, "each can be turned off")
db.reactive.revenge = True
S.usable["Revenge"] = False
G.Fire("SPELL_UPDATE_USABLE")
know(6572, on=False)
S.usable["Revenge"] = True
G.Fire("SPELL_UPDATE_USABLE")
check(not ns.ReactiveState("revenge").ready, "not learned: nothing")
S.usable["Revenge"] = False
know(6572)
S.usable["Execute"] = True
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")
check(not ns.ReactiveState("execute").ready, "no target: nothing")
S.usable["Execute"] = False
S.target = lua.table(hostile=True)
G.Fire("PLAYER_TARGET_CHANGED")
later(1)
G.Tick(0.01)
out = slash("abrumar" if es else "overpower")
check(len(out) == 4 and out[0] == L.PREFIX + L.REACTIVE_REPORT % (G.SPELLS[7384], L.RANGE_NO, L.RANGE_NO)
      and out[3] == L.PREFIX + L.REACTIVE_NOT_KNOWN % "Victory Rush",
      f"/warriorgod overpower: what the game says of each, Victory Rush not learned yet ({out[0]}, {out[3]})")
check(place.shown and all(ns.ReactiveState(k).art.box.shown for k in ("overpower", "revenge", "execute")),
      "and the three pop up to see how they look")
later(4)
G.RunTimers()
G.Tick(0.01)
check(not place.shown, "for a few seconds")
# Victory Rush: a warrior's from level 20 in Forever, for 20 seconds after a kill
S.usable["Victory Rush"] = True
G.Fire("SPELL_UPDATE_USABLE")
check(not ns.ReactiveState("victory").ready, "Victory Rush not learned: nothing")
know(402927)
G.Fire("SPELL_UPDATE_USABLE")
vr = ns.ReactiveState("victory")
check(vr.ready and vr.art.box.shown and vr.art.icon.tex == 402927, "learned, after a kill: its icon pops up")
S.usable["Victory Rush"] = False
G.Fire("SPELL_UPDATE_USABLE")
later(1)
G.Tick(0.01)
check(not place.shown, "used or 20 seconds gone: it goes")

# ---------------------------------------------------------------- Procs: wind, embers and a target around you
MEDIA = "Interface\\AddOns\\WarriorGod\\media\\"


def pboxes():
    return [f for f in G.FRAMES.values() if f.kind == "AuraContainer" and f.unit == "player"]


def pwatched(b):
    return sorted(b.slot.opts.candidateFilters.includeSpellIDs.keys())


def files_of(art):
    return [e[1].tex for e in art.tinted.values()]


flurry, enrage, thrill = ns.ProcsState("flurry"), ns.ProcsState("enrage"), ns.ProcsState("thrill")
check(len(pboxes()) == 3 and all(b.slot.filter == "HELPFUL" and b.enabled for b in pboxes()),
      "an aura container for each proc, on your buffs, built at login")
check(pwatched(flurry.container) == [12966] and pwatched(enrage.container) == [12880]
      and pwatched(thrill.container) == [1289681], "Flurry, Enrage and Bloodthrill's buffs")
fb, eb, tb = flurry.container.button, enrage.container.button, thrill.container.button
check(len(fb.shownAnims) == 3 and len(fb.assignedAnims) == 3, "the wind: two columns and their breath, a gust as it procs")
check(len(eb.shownAnims) == 2 and len(eb.assignedAnims) == 3, "the embers: rising and breathing, a flare as it procs")
check(len(tb.shownAnims) == 2 and len(tb.assignedAnims) == 4, "the target: its turn and breath, and its landing")
wind, embers, target = flurry.dressed, enrage.dressed, thrill.dressed
check(wind.ready and embers.ready and target.ready, "the game takes them")
check(files_of(wind).count(MEDIA + "wind_glow") == 4 and files_of(embers).count(MEDIA + "embers_core") == 2
      and files_of(target).count(MEDIA + "ring_base") == 2, "wind, embers and the target, calm and burst")
for name in ("wind_glow", "wind_core", "embers_glow", "embers_core", "ring_glow", "ring_core", "ring_base", "proc_aura", "proc_spot"):
    check(Path(ADDON, "media", name + ".tga").exists(), f"media/{name}.tga is there")
check(wind.calm.alpha == 0.2 and wind.strike.alpha == 0.6, "the burst stronger, the calm fainter, both see-through")
check(tuple(round(c, 2) for c in wind.tinted[1][1].vertex.values()) == (0.78, 0.61, 0.43)
      and tuple(round(c, 2) for c in embers.tinted[1][1].vertex.values()) == (1, 0.22, 0.1),
      "the wind in the warrior's tan, the embers red")
rules = fb.durationText.options.textFormatter.rules
check(G.Same(fb.durationText.text, wind.timer) and rules[2].format == "%d", "the seconds they have left: the game writes them")
check(flurry.place.point[5] == -20 and flurry.holder.scale == 0.4, "around you: a bit under the middle, at 40%")
S.auras = lua.table("Enrage")
S.auraTimes = lua.table_from({"Enrage": lua.table(S.now + 10, 12, 999001)})
G.Fire("UNIT_AURA", "player")
new = ns.ProcsState("enrage").container
check(not G.Same(new, enrage.container) and pwatched(new) == [12880, 999001] and not enrage.container.enabled,
      "an Enrage with another number: a new container watches it too, the old one is off")
check(db.procs.learned[999001] == "enrage", "it's remembered as Enrage's")
S.auras = lua.table("Flurry")
S.auraTimes = lua.table_from({"Flurry": lua.table(0, 0, 12966)})
G.Fire("UNIT_AURA", "player")
check(db.procs.ignored[12966] and ns.ProcsState("flurry").container is None, "one that never ends is a passive: left out")
db.procs.ignored[12966] = None
S.auras = lua.table()
G.Fire("UNIT_AURA", "player")
built = len(pboxes())
S.combat = True
S.auras = lua.table("Bloodthrill")
S.auraTimes = lua.table_from({"Bloodthrill": lua.table(S.now + 4, 5, 999002)})
G.Fire("UNIT_AURA", "player")
check(len(pboxes()) == built, "in combat it waits")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(pwatched(ns.ProcsState("thrill").container) == [999002, 1289681] and pwatched(ns.ProcsState("flurry").container) == [12966],
      "and builds what changed when the fight is over")
S.auras = lua.table()
out = slash("procs")
spot = ns.ProcsState("flurry").spot
check(spot.shown and all(ns.ProcsState(k).sampleFrame.shown for k in ("flurry", "enrage", "thrill"))
      and not ns.ProcsState("gore").sampleFrame.shown and not ns.ProcsState("craze").sampleFrame.shown,
      "/warriorgod procs shows those of your talents")
check(len(out) == 5 and out[3] == L.PREFIX + L.PROCS_NOT_LEARNED % "Gore Drinker"
      and out[4] == L.PREFIX + L.PROCS_NOT_LEARNED % "Blood Craze", f"and says what each watches, or that you lack its talent: {out}")
later(6)
G.RunTimers()
check(not spot.shown, "a few seconds later they're gone")
# Blood Craze and Gore Drinker: only with their talents
check(ns.ProcsState("gore").container is None and ns.ProcsState("craze").container is None and not ns.ProcLearned("gore"),
      "without Blood Craze nor Gore Drinker: nothing watched for them")
printed.clear()
ns.TestProcs("craze")
check(printed == [L.PREFIX + L.PROCS_NOT_LEARNED % "Blood Craze"] and not ns.ProcsState("craze").sampleFrame.shown,
      "trying one you don't have says so")
know(16487)
craze = ns.ProcsState("craze")
check(pwatched(craze.container) == [16488], "Blood Craze learned: its buff is watched")
cb = craze.container.button
check(len(cb.shownAnims) == 1 and len(cb.assignedAnims) == 2 and files_of(craze.dressed).count(MEDIA + "rise_glow") == 2,
      "soft lights rising, and a flash at your feet as it comes")
check(tuple(round(c, 2) for c in craze.dressed.tinted[1][1].vertex.values()) == (0.48, 0.96, 0.56), "in green, a little toward white")
know(1323967)
gore = ns.ProcsState("gore")
gb = gore.container.button
check(pwatched(gore.container) == [1323969] and len(gb.shownAnims) == 1 and len(gb.assignedAnims) == 2
      and files_of(gore.dressed).count(MEDIA + "halo") == 2, "Gore Drinker learned: a halo that beats, closing in as it comes")
check(tuple(round(c, 2) for c in gore.dressed.tinted[1][1].vertex.values()) == (0.72, 0.06, 0.1),
      "in dark red")
for name in ("halo", "rise_glow"):
    check(Path(ADDON, "media", name + ".tga").exists(), f"media/{name}.tga is there")
old = craze.container
know(16487, on=False)
check(ns.ProcsState("craze").container is None and not old.enabled, "a talent reset: its container switched off")
know(1323967, on=False)
S.auras = lua.table("Gore Drinker")
S.auraTimes = lua.table_from({"Gore Drinker": lua.table(S.now + 6, 8, 1323969)})
G.Fire("UNIT_AURA", "player")
check(pwatched(ns.ProcsState("gore").container) == [1323969],
      "its buff seen on you out of combat: you have it after all, whatever the spellbook says")
S.auras = lua.table()
G.Fire("UNIT_AURA", "player")

# ---------------------------------------------------------------- Swing timers
sw = ns.SwingState()
sholder, sbars = sw.holder, sw.bars
check(G.CVARS.showSwingTimer == "0" and db.swing.restoreBlizzard, "the game's swing timers off at login: these do the job")
S.mainHand, S.offHand = 900, 901
G.Fire("PLAYER_EQUIPMENT_CHANGED", 16)
check(not sholder.shown, "no swing yet: no bars")
G.Fire("PLAYER_SWING", 2.6, 0)
mb, ob = sbars[0], sbars[1]
col = db.swing.colors.main
check(sholder.shown and mb.shown and not ob.shown and mb.tag.tex == 135300, "main hand: its bar, with its weapon")
check(mb.flash.alpha > 0.5 and abs(mb.fill.color[1] - col.r * 0.45) < 1e-6 and mb.time.text == "2.6",
      f"it just went: a flash, the bar dim, 2.6 s to the next: {mb.time.text}")
G.Fire("PLAYER_SWING", 1.9, 1)
check(ob.shown and ob.point[5] == -(14 + 3), "the off hand under it")
later(1.3)
ns.UpdateSwing()
check(abs(mb.fill.width - 90) < 1e-6 and mb.time.text == "1.3", f"halfway: half full ({mb.fill.width})")
S.current[78] = True
ns.UpdateSwing()
q = db.swing.colors.queued
check(abs(mb.fill.color[1] - q.r * (0.45 + 0.55 * 0.25)) < 1e-6, "Heroic Strike queued: the main hand's bar in its colour")
check(abs(ob.fill.color[1] - db.swing.colors.off.r * (0.45 + 0.55 * (1.3 / 1.9) ** 2)) < 1e-6, "the off hand's keeps its own")
check(abs(mb.fill.color[2] - q.g * (0.45 + 0.55 * 0.25)) < 1e-6, "all of it")
S.current[78] = G.SECRET
ns.UpdateSwing()
check(abs(mb.fill.color[1] - col.r * (0.45 + 0.55 * 0.25)) < 1e-6, "a hidden answer: not taken as queued")
S.current[78] = None
S.current[845] = True
db.swing.queued = False
ns.UpdateSwing()
check(abs(mb.fill.color[1] - col.r * (0.45 + 0.55 * 0.25)) < 1e-6, "that can be turned off")
db.swing.queued = True
S.current[845] = None
G.Fire("PLAYER_SWING_RANGE_UPDATE", 0, False, True)
check(mb.alpha == 0.55, "out of reach: grey and faint")
G.Fire("PLAYER_SWING_RANGE_UPDATE", 0, True, True)
check(mb.alpha == 1, "back in reach")
G.Fire("PLAYER_SWING", G.SECRET, 0)
check(mb.shown, "a hidden swing is left alone")
later(10)
ns.UpdateSwing()
check(not sholder.shown, "all done: nothing")
out = slash("golpes" if es else "swing")
check(sholder.shown and mb.shown and ob.shown, "/warriorgod swing: both bars, swinging")
later(7)
G.RunTimers()
ns.UpdateSwing()
check(not sholder.shown, "and they go after a few seconds")
S.offHand = 902
G.Fire("PLAYER_EQUIPMENT_CHANGED", 17)
slash("swing")
check(mb.shown and not ob.shown, "with a shield in the off hand: only the main hand's bar")
later(7)
G.RunTimers()
ns.UpdateSwing()
S.offHand = 901
G.Fire("PLAYER_EQUIPMENT_CHANGED", 17)
S.combat = True
db.swing.hideBlizzard = False
ns.SwingBlizzard()
check(G.CVARS.showSwingTimer == "0", "in a fight the game's setting waits")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(G.CVARS.showSwingTimer == "1" and not db.swing.restoreBlizzard, "and after it the game's are back, as they were")
db.swing.hideBlizzard = True
ns.SwingBlizzard()

# ---------------------------------------------------------------- Range
rng = G.NAMED["WarriorGodRange"]
S.target = lua.table(hostile=True)
yd = L.YARDS
db.range.display = "bracket"


def range_at(dist):
    S.dist = dist
    ns.UpdateRange()
    return f"{rng.text.text} {rng.unit.text}" if rng.shown else None


def colour():
    return tuple(round(c, 2) for c in rng.text.color.values())[:3]


check(range_at(3) == f"0-5 {yd}" and colour() == (0.3, 1, 0.3), f"3 yd: in melee, green ({rng.text.text})")
check(range_at(6) == f"5-8 {yd}" and colour() == (1, 0.82, 0) and ns.RangeState("target") == "close",
      f"6 yd: too close to Charge, yellow ({rng.text.text})")
check(range_at(18) == f"15-20 {yd}" and colour() == (0.45, 0.8, 1) and rng.glow.shown,
      f"18 yd: in Charge range, blue and glowing ({rng.text.text})")
check(range_at(9) == f"8-10 {yd}" and ns.RangeState("target") == "charge", f"9 yd: Charge reaches it ({rng.text.text})")
check(range_at(28) == f"25-28 {yd}" and colour() == (0.6, 0.6, 0.6) and not rng.glow.shown, f"28 yd: out of range ({rng.text.text})")
S.swingReach = True
check(range_at(7) is not None and ns.RangeState("target") == "melee", "a long weapon: the game's own reach counts as melee")
S.swingReach = None
know(100, on=False)
check(range_at(6) == f"5-8 {yd}" and range_at(18) == f"15-20 {yd}" and colour() == (0.45, 0.8, 1) and range_at(28) == f"25-28 {yd}",
      "without Charge, the range steps say it")
know(20252)
check(range_at(18) is not None and ns.RangeState("target") == "charge", "Intercept stands in for Charge")
know(20252, on=False)
know(100)
S.secretRange = True
check(range_at(18) is None, "the game hides the range: nothing shown")
S.secretRange = False
db.range.display = "number"
check(range_at(18) is not None and rng.text.text.isdigit(), f"one number: {rng.text.text}")
db.range.onlyCombat = True
check(range_at(18) is None, "only in combat: nothing out of it")
db.range.onlyCombat = False
out = slash("rango" if es else "range")
check(len(out) == 2 and "Charge" in out[0] and "25" in out[0], f"/warriorgod range: {out}")
out = slash("metros" if es else "meters")
check(db.range.units == "meters" and range_at(18) is not None and rng.unit.text == L.METERS, "metres")
slash("yards")

# ---------------------------------------------------------------- Aggro
thr = G.NAMED["WarriorGodThreat"]
S.threat = lua.table(False, 1, 95, 95)
ns.UpdateThreat()
check(not thr.shown, "solo: you always have the aggro, nothing to say")
S.group = True
ns.UpdateThreat()
check(thr.shown and thr.text.text == L.THREAT % 95, f"doing damage in a group at 95%: {thr.text.text}")
S.threat = lua.table(False, 1, 80, 80)
ns.UpdateThreat()
check(not thr.shown, "80%: below the 90% line")
S.threat = lua.table(True, 3, 100, 130)
ns.UpdateThreat()
check(thr.shown and thr.text.text == L.THREAT_PULLED and thr.blink.playing, "you pulled it")
# Tanking: in Defensive Stance, the warning is the other way round
S.stance, S.stanceSpell = 2, 71
ns.UpdateThreat()
check(not thr.shown, "in Defensive Stance with the aggro: all is well")
S.threat = lua.table(False, 1, 85, 85)
ns.UpdateThreat()
check(thr.shown and thr.text.text == L.THREAT_LOST_PCT % 85 and thr.blink.playing, f"the target on someone else: {thr.text.text}")
S.threat = None
ns.UpdateThreat()
check(not thr.shown, "not on its list at all: nothing to say")
S.threat = lua.table(False, 1, 85, 85)
db.range.role = "dps"
ns.UpdateThreat()
check(not thr.shown, "you said you do damage: 85% isn't a warning")
db.range.role = "tank"
S.stance, S.stanceSpell = 1, 2457
ns.UpdateThreat()
check(thr.shown and thr.text.text == L.THREAT_LOST_PCT % 85, "you said you tank: in any stance")
db.range.role = "auto"
S.threat = None
S.group = False
ns.UpdateThreat()

# ---------------------------------------------------------------- Herbalism or Mining: their tracking
gather = G.NAMED["WarriorGodGather"]
gclick = G.NAMED["WarriorGodReminderClickgather"]
check(db.gather.enabled and not gather.shown, "the gathering reminder is on by default, and with no gathering profession nothing shows")


def tracking(*rows):
    S.tracking = lua.table(*[lua.table(name=n, spellID=i, active=a, type="spell") for n, i, a in rows])
    G.Fire("MINIMAP_UPDATE_TRACKING")


tracking(("Find Herbs", 2383, False))
know(2383)
check(gather.shown and gather.icon.tex == 2383 and gclick.shown and gclick.attrs["spell1"] == "Find Herbs",
      "a herbalist without Find Herbs on: its icon in the row, and a click puts it on")
check(gather.width == 40 and len(gather.lines) == 4, "the same size and thin black edge as the rest")
tracking(("Find Herbs", 2383, True))
check(not gather.shown and db.gather.last == "herbs", "Find Herbs on: gone, and it remembers it was herbs")
know(2580)
tracking(("Find Herbs", 2383, False), ("Find Minerals", 2580, True))
check(not gather.shown and db.gather.last == "minerals", "herbalist and miner: Find Minerals on counts too")
tracking(("Find Herbs", 2383, False), ("Find Minerals", 2580, False))
check(gather.shown and gather.icon.tex == 2580 and gclick.attrs["spell1"] == "Find Minerals",
      "both off: the one you had on last, Find Minerals")
S.instance = True
G.Fire("PLAYER_ENTERING_WORLD")
check(not gather.shown, "in a dungeon, raid or battleground: no reminder")
S.instance = None
S.taxi = True
ns.UpdateGather()
check(not gather.shown, "nor on a flight")
S.taxi = False
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(not gather.shown and not gclick.shown, "nor in a fight")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(gather.shown and gclick.shown, "back after it")
S.tracking[1].active = G.SECRET
G.Fire("MINIMAP_UPDATE_TRACKING")
check(not gather.shown, "the game hides the tracking list: no guessing")
tracking(("Find Herbs", 2383, False), ("Find Minerals", 2580, False))
out = slash("recoleccion" if es else "gather")
check(not db.gather.enabled and not gather.shown and out[0] == L.PREFIX + L.GATHER_OFF, "/warriorgod gather turns it off")
slash("gather")
check(db.gather.enabled and gather.shown, "and on again")
check(any("gather" in line or "recoleccion" in line for line in L.HELP.values()), "a line in the help")

# ---------------------------------------------------------------- Shields: protection potions and a priest's
bs = ns.BarrierState()
sbar = bs.bar
S.secret = False
S.combat = False
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(not sbar.shown, "no shield: no bar")


def bar_colour():
    return tuple(round(c, 2) for c in sbar.status.barColor.values())[:3]


S.absorb = 1950
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17543)
G.RunTimers()
check(sbar.shown and tuple(sbar.status.minmax.values()) == (0, 1950) and sbar.status.value == 1950
      and sbar.icon.tex == 17543, "a Greater Fire Protection Potion drunk: the bar, full, with its icon")
check(bar_colour() == (1, 0.42, 0.1) and sbar.time.text == "2:00" and sbar.text.text == "1950",
      f"in fire's orange, two minutes, what it absorbs ({bar_colour()}, {sbar.time.text})")
S.absorb = 600
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(sbar.status.value == 600 and sbar.text.text == "600", "it soaks up some: the bar goes down")
S.combat, S.secret = True, True
S.absorb = G.Hidden(400)
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(sbar.shown and sbar.status.value == 400 and sbar.status.hiddenValue and sbar.text.hiddenText,
      "in a fight Forever hides how much: the game fills the bar and its number in itself")
later(121)
ns.UpdateBarrier()
check(not sbar.shown, "two minutes on: gone")
S.combat, S.secret = False, False
S.absorb = 0
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(not sbar.shown, "nothing left: no bar")
# A priest's shield, out of combat: told from your buffs
S.absorb = 500
auras(Power_Word_Shield=(25, 30, 10901))
check(sbar.shown and bar_colour() == (1, 0.92, 0.6) and sbar.icon.tex == 10901 and sbar.time.text == "25",
      f"a priest's Power Word: Shield on you: its colour, its icon, its seconds ({sbar.time.text})")
S.absorb = 0
auras()
check(not sbar.shown, "used up: gone")
S.absorb = 200
auras(Divine_Aegis=(10, 12, 431624))
check(sbar.shown and bar_colour() == (1, 0.98, 0.85) and sbar.icon.tex == 431624 and sbar.time.text == "10",
      "a Discipline priest's Divine Aegis from a critical heal: its own colour")
S.absorb = 0
auras()
# In a fight the game hides it: a shield you didn't see go on can't show
S.combat, S.secret = True, True
S.absorb = G.Hidden(500)
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
check(not sbar.shown, "a priest's shield in a fight: Forever hides it, so nothing shows")
S.combat, S.secret = False, False
S.absorb = 0
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
db.barrier.potions = False
S.absorb = 1200
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17544)
G.RunTimers()
check(not sbar.shown, "the potions can be left out")
db.barrier.potions = True
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17544)
G.RunTimers()
check(sbar.shown and bar_colour() == (0.45, 0.75, 1), "Frost Protection: blue")
db.barrier.enabled = False
ns.UpdateBarrier()
check(not sbar.shown, "the bar can be turned off")
db.barrier.enabled = True
S.absorb = 0
G.Fire("UNIT_ABSORB_AMOUNT_CHANGED", "player")
db.barrier.width, db.barrier.height, db.barrier.icon = 220, 20, False
ns.StyleBarrier()
check(sbar.width == 220 and sbar.height == 20 and not sbar.tag.shown, "wider, taller, without its icon")
db.barrier.width, db.barrier.height, db.barrier.icon = 160, 14, True
ns.StyleBarrier()

# ---------------------------------------------------------------- Big cooldowns coming back
cplace = G.NAMED["WarriorGodCooldowns"]
COOL = G.COOLDOWNS
know(871, 1719)
check(ns.CooldownsState("shieldWall").spell == 871 and G.Same(ns.CooldownsState("retaliation").spell, None),
      "it watches the big cooldowns you know, not the others")
COOL[871] = lua.table(isActive=True, duration=900)
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 871)
cs = ns.CooldownsState("shieldWall")
check(cs.since is not None and cs.own and cs.poller.shown, "Shield Wall used: it waits for it")
later(900)
COOL[871] = None
G.Tick(0.2)
cs = ns.CooldownsState("shieldWall")
check(cs.playing is not None and cs.playingIcon == 871 and cplace.shown, "back after 15 minutes: its icon pops up in the middle")
later(1)
G.Tick(0.2)
check(not cplace.shown, "and fades in under a second")
# The global cooldown of another spell is not Recklessness coming back
COOL[1719] = lua.table(isActive=True, duration=1.5, isOnGCD=True)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(1.5)
COOL[1719] = None
G.Tick(0.2)
check(not cplace.shown, "the global cooldown: nothing")
# In combat the times are hidden, but not whether it's cooling down
S.combat = True
COOL[1719] = lua.table(isActive=True, duration=G.SECRET, isOnGCD=G.SECRET)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(3)
COOL[1719] = None
G.Tick(0.2)
check(cplace.shown and ns.CooldownsState().playingIcon == 1719,
      "hidden times in a fight: it was cooling down longer than any global cooldown, so it's back")
S.combat = False
later(1)
G.Tick(0.2)
# Two back at once: one after the other
COOL[871] = lua.table(isActive=True, duration=900)
COOL[1719] = lua.table(isActive=True, duration=1800)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(1800)
COOL[871], COOL[1719] = None, None
G.Tick(0.2)
check(ns.CooldownsState().playingIcon == 871 and list(ns.CooldownsState().queue.values()) == [1719],
      "two back at once: the first, then the other")
later(1)
G.Tick(0.2)
check(ns.CooldownsState().playingIcon == 1719, "the second after the first")
later(1)
G.Tick(0.2)
G.Tick(0.2)
db.cooldowns.shieldWall = False
COOL[871] = lua.table(isActive=True, duration=900)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(900)
COOL[871] = None
G.Tick(0.2)
check(not cplace.shown, "each can be turned off")
db.cooldowns.shieldWall = True
out = slash("cds")
check(cplace.shown and ns.CooldownsState().playingIcon == 871, "/warriorgod cds shows the pulse with each you know")
later(3)
G.Tick(0.2)
G.Tick(0.2)
G.Tick(0.2)
# In combat, instants cast one after another chain global cooldowns for longer than any one, every
# time hidden: none of that is Shield Wall's own cooldown coming back
SECRET_CD = lambda active: lua.table(isActive=active, duration=G.SECRET, isOnGCD=G.SECRET)
S.combat = True
COOL[61304] = SECRET_CD(True)
COOL[871] = SECRET_CD(True)
G.Fire("SPELL_UPDATE_COOLDOWN")
for _ in range(5 * 8):
    later(0.2)
    G.Tick(0.2)
COOL[61304] = SECRET_CD(False)
COOL[871] = None
G.Tick(0.2)
check(not cplace.shown, "in combat, five global cooldowns in a row: no pulse")
# Shield Wall used in a fight, its number hidden: once the global cooldown is over it still cools
# down, so the wait is its own, and it comes back under other global cooldowns
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", G.SECRET)
COOL[61304] = SECRET_CD(True)
COOL[871] = SECRET_CD(True)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(1.5)
G.Tick(0.2)
COOL[61304] = SECRET_CD(False)
later(0.2)
G.Tick(0.2)
for i in range(9):
    COOL[61304] = SECRET_CD(i % 2 == 0)
    later(1.5)
    G.Tick(0.2)
COOL[871] = None
COOL[61304] = SECRET_CD(True)
G.Tick(0.2)
check(cplace.shown and ns.CooldownsState().playingIcon == 871,
      "in combat, Shield Wall back after its wait, even under other global cooldowns: pulse")
later(3)
G.Tick(0.2)
G.Tick(0.2)
# A mob stuns or silences you: every ability shows cooling down for 4 s, and none of them was
COOL[61304] = None
S.LOC = 1
COOL[871] = SECRET_CD(True)
G.Fire("SPELL_UPDATE_COOLDOWN")
for _ in range(20):
    later(0.2)
    G.Tick(0.2)
S.LOC = 0
COOL[871] = SECRET_CD(False)
G.Tick(0.2)
check(not cplace.shown, "a stun or a silence ending: no pulse")
S.LOC = 1
COOL[871] = lua.table(isActive=True, duration=4, isOnGCD=False)
G.Fire("SPELL_UPDATE_COOLDOWN")
for _ in range(20):
    later(0.2)
    G.Tick(0.2)
S.LOC = 0  # the game says it's over a moment before the abilities
later(0.2)
G.Tick(0.2)
COOL[871] = None
later(0.1)
G.Tick(0.2)
check(not cplace.shown, "a stun ending, its time showing: no pulse")
# Shield Wall already cooling down when the stun comes: it still pulses when it's back
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 871)
COOL[871] = lua.table(isActive=True, duration=900, isOnGCD=False)
G.Fire("SPELL_UPDATE_COOLDOWN")
S.LOC = 1
later(4)
G.Tick(0.2)
S.LOC = 0
later(896)
COOL[871] = None
G.Tick(0.2)
check(cplace.shown and ns.CooldownsState().playingIcon == 871, "cooling down before a stun: its pulse still comes")
later(3)
G.Tick(0.2)
G.Tick(0.2)
# Shooting a bow, a gun or a thrown weapon: each shot shows the abilities cooling down a moment, its
# time hidden, the global one not running
COOL[61304] = None
G.Fire("START_AUTOREPEAT_SPELL")
for _ in range(10):
    COOL[871] = SECRET_CD(True)
    G.Fire("SPELL_UPDATE_COOLDOWN")
    for _ in range(8):
        later(0.2)
        G.Tick(0.2)
check(not cplace.shown, "shooting: no pulse while it shoots")
G.Fire("STOP_AUTOREPEAT_SPELL")
for _ in range(8):
    later(0.2)
    G.Tick(0.2)
COOL[871] = SECRET_CD(False)
G.Tick(0.2)
check(not cplace.shown, "the shooting stopped, its last shot over: no pulse")
later(3)
# With Shield Wall, Recklessness and Intimidating Shout known: the global cooldown shows all three
# cooling down, and the game may not say a thing about it (61304 hidden, every time hidden)
know(5246)
SHARED = (871, 1719, 5246)
HIDDEN_GCD = lua.table(isActive=G.SECRET, duration=G.SECRET, isOnGCD=G.SECRET)


def all_cooling(active, only=SHARED):
    for i in only:
        COOL[i] = SECRET_CD(active)


def gcds(n):
    for _ in range(n):
        all_cooling(True)
        G.Fire("SPELL_UPDATE_COOLDOWN")
        for _ in range(7):
            later(0.2)
            G.Tick(0.2)
    all_cooling(False)
    G.Fire("SPELL_UPDATE_COOLDOWN")


COOL[61304] = HIDDEN_GCD
gcds(4)
check(not cplace.shown, "in combat, four global cooldowns in a row, the game saying nothing of them: no pulse")
# The global one never running, as the game says: still all three at once, so not theirs
COOL[61304] = lua.table(isActive=False, duration=0, isOnGCD=False)
gcds(4)
check(not cplace.shown, "the game says the global cooldown isn't running, and all three cool down together: no pulse")
# Shield Wall used in the fight, unseen: once the other two are ready it still cools down
COOL[61304] = HIDDEN_GCD
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", G.SECRET)
all_cooling(True)
G.Fire("SPELL_UPDATE_COOLDOWN")
later(1.5)
all_cooling(False, (1719, 5246))
G.Tick(0.2)
check(ns.CooldownsState("shieldWall").own, "Shield Wall cooling down with the others ready: its own")
check(not ns.CooldownsState("recklessness").own, "and the ready ones aren't")
for _ in range(10):
    later(1)
    G.Tick(0.2)
all_cooling(False, (871,))
G.Tick(0.2)
check(cplace.shown and ns.CooldownsState().playingIcon == 871, "Shield Wall back: its pulse")
later(3)
G.Tick(0.2)
G.Tick(0.2)
check(not cplace.shown, "only Shield Wall's")
for i in SHARED:
    COOL[i] = None
S.combat = False
G.Tick(0.2)
G.COOLDOWNS[61304] = None
know(871, 1719, 5246, on=False)

# ---------------------------------------------------------------- Your debuffs on the target
dplace = G.NAMED["WarriorGodDebuffs"]
know(7386, 772, 6343)
sun, rnd, thc, ham = (ns.DebuffsState(k) for k in ("sunder", "rend", "thunder", "hamstring"))
check(sun.container is not None and sun.container.unit == "target" and sun.container.slot.filter == "HARMFUL|PLAYER",
      "Sunder Armor known: an aura container on your target's debuffs, only yours")
check(sorted(sun.container.slot.opts.candidateFilters.includeSpellIDs.keys()) == [7386, 7405, 8380, 11596, 11597],
      "watching every rank")
check(ham.container is None, "Hamstring not learned: nothing for it")
check(sun.holder.point[4] == 0 and rnd.holder.point[4] == 30 and thc.holder.point[4] == 60 and dplace.width == 86,
      f"side by side, left to right ({sun.holder.point[4]}, {rnd.holder.point[4]}, {thc.holder.point[4]})")
sb = sun.container.button
check(G.Same(sb.iconTexture, sun.dressed.icon) and G.Same(sb.countText, sun.dressed.stacks)
      and G.Same(sb.durationText.text, sun.dressed.timer), "the game puts in the icon, the seconds and Sunder's stacks")
check(rnd.container.button.countText is None and not rnd.dressed.stacks.shown, "Rend has no stacks")
db.debuffs.rend = False
ns.StyleDebuffs()
check(not rnd.holder.shown and thc.holder.point[4] == 30, "Rend off: Thunder Clap takes its place")
db.debuffs.rend = True
S.combat = True
db.debuffs.size = 30
ns.StyleDebuffs()
check(sun.holder.width == 26, "in a fight what the game shows waits")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
check(sun.holder.width == 30 and rnd.holder.point[4] == 34, "and changes after it")
db.debuffs.size = 26
ns.StyleDebuffs()
out = slash("objetivo" if es else "debuffs")
check(ns.DebuffsState("sunder").sample.shown and not ns.DebuffsState("hamstring").sample.shown
      and any((L.DEBUFF_NOT_KNOWN % "Hamstring") in line for line in out), f"/warriorgod debuffs: the row as it would look ({out})")
later(7)
G.RunTimers()
check(not ns.DebuffsState("sunder").sample.shown, "for a few seconds")

# ---------------------------------------------------------------- Interrupt now
iframe = G.NAMED["WarriorGodInterrupt"]
know(6552)
S.target = lua.table(hostile=True)
S.dist = 3
S.usable["Pummel"] = True
S.cast = None
ns.UpdateInterrupt()
check(not iframe.shown, "your target casts nothing: no warning")
S.cast = lua.table("Fireball", "Fireball", 135812, 0, 3000, False, "guid", False, 133, 7, 0)
G.Fire("UNIT_SPELLCAST_START", "target")
check(iframe.shown and iframe.icon.tex == 6552 and iframe.text.text == L.INTERRUPT, "it casts, Pummel ready: its icon and INTERRUPT!")
check(G.Same(iframe.point[2], ns.InterruptState().spot), "no nameplate: where you put it")
S.plate = G.CreateFrame("Frame")
G.Fire("PLAYER_TARGET_CHANGED")
check(G.Same(iframe.point[2], S.plate) and iframe.point[1] == "BOTTOM" and iframe.point[5] == 34, "over the target's nameplate")
check(iframe.inner.alpha == 1 and db.interrupt.size == 30 and iframe.width == 30, "small: 30 by default")
# In a fight Forever hides what it casts, and whether it can be cut: the game itself decides whether
# you see the warning
S.cast = lua.table(G.SECRET, G.SECRET, G.SECRET, G.SECRET, G.SECRET, False, G.SECRET, G.Hidden(False), G.SECRET, 7, 0)
ns.UpdateInterrupt()
check(iframe.shown and iframe.inner.alpha == 1, "hidden, but it can be cut: the game shows it")
S.cast[8] = G.Hidden(True)
G.Fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
check(iframe.inner.alpha == 0, "hidden, and it can't be cut (an Undead Ravager's Throw Bone): the game keeps it out of sight")
S.cast[8] = G.Hidden(False)
G.Fire("UNIT_SPELLCAST_INTERRUPTIBLE", "target")
check(iframe.inner.alpha == 1, "it can be cut again: back")
S.cast[8] = True
ns.UpdateInterrupt()
check(not iframe.shown, "the game says plainly it can't be interrupted: nothing")
S.cast[8] = G.Hidden(False)
S.dist = 10
ns.UpdateInterrupt()
check(not iframe.shown, "out of reach: nothing")
S.dist = 3
G.COOLDOWNS["Pummel"] = lua.table(isActive=True, duration=10)
ns.UpdateInterrupt()
check(not iframe.shown, "Pummel on its cooldown: nothing")
know(72)
S.usable["Shield Bash"] = True
ns.UpdateInterrupt()
check(iframe.shown and iframe.icon.tex == 72, "Shield Bash ready instead: its icon")
S.usable["Shield Bash"] = False
G.COOLDOWNS["Pummel"] = None
S.cast = None
S.channel = lua.table("Drain Life", "Drain Life", 136169, 0, 5000, False, False, 689, False, 0, 8)
ns.UpdateInterrupt()
check(iframe.shown, "a channel counts too")
S.channel[7] = True
ns.UpdateInterrupt()
check(not iframe.shown, "a channel that can't be interrupted: nothing")
S.channel = lua.table("Drain Life", "Drain Life", 136169, 0, 5000, False, False, 689, False, 0, 8)
S.usable["Pummel"] = False
ns.UpdateInterrupt()
check(not iframe.shown, "not in Berserker Stance (the game says Pummel can't be cast): nothing")
S.usable["Pummel"] = True
db.interrupt.enabled = False
ns.UpdateInterrupt()
check(not iframe.shown, "it can be turned off")
db.interrupt.enabled = True
out = slash("interrumpir" if es else "interrupt")
check(out[0] == L.PREFIX + L.INTERRUPT_REPORT % (L.RANGE_YES, L.RANGE_NO, "Pummel"), f"/warriorgod interrupt says what it sees ({out[0]})")
S.channel[7] = G.Hidden(True)
out = slash("interrupt")
check(out[0] == L.PREFIX + L.INTERRUPT_REPORT % (L.RANGE_YES, "?", "Pummel"), f"hidden: it doesn't guess ({out[0]})")
S.channel[7] = False
S.channel = None
S.plate = None
G.Fire("PLAYER_TARGET_CHANGED")
later(5)
G.RunTimers()
ns.UpdateInterrupt()
check(not iframe.shown, "nothing to interrupt: gone")

for saved_size, fresh, want in ((40, False, 30), (50, False, 50), (40, True, 40)):
    old = lua.table(interrupt=lua.table(size=saved_size), version=1)
    ns.MigrateSettings(old, fresh)
    check(old.interrupt.size == want and old.version == 2, f"settings from 1.0.2 with the warning at {saved_size}: {old.interrupt.size}")

# ---------------------------------------------------------------- The wrong stance
sframe = G.NAMED["WarriorGodStance"]
sclick = G.NAMED["WarriorGodReminderClickstance"]
S.stance, S.stanceSpell = 2, 71
S.offHand = 901
S.target = lua.table(hostile=True)
G.Fire("UPDATE_SHAPESHIFT_FORM")
check(sframe.shown and sframe.icon.tex == 2457 and sclick.shown and sclick.attrs["spell1"] == "Battle Stance",
      "Defensive Stance without a shield, an enemy targeted: Battle Stance in the row, a click puts it on")
check(ns.StanceState().current.reason == L.STANCE_NO_SHIELD, "and the tooltip says why")
S.offHand = 902
G.Fire("PLAYER_EQUIPMENT_CHANGED", 17)
check(not sframe.shown, "with a shield: all is well")
db.range.role = "dps"
ns.UpdateStance()
check(sframe.shown and sframe.icon.tex == 2457 and ns.StanceState().current.reason == L.STANCE_DPS,
      "you said you do damage, in Defensive Stance: back to Battle Stance")
know(2458)
S.stance, S.stanceSpell = 3, 2458
G.Fire("UPDATE_SHAPESHIFT_FORM")
check(not sframe.shown and db.lastAttackStance == "berserker", "in Berserker Stance: fine, and it remembers it")
S.stance, S.stanceSpell = 2, 71
G.Fire("UPDATE_SHAPESHIFT_FORM")
check(sframe.shown and sframe.icon.tex == 2458, "back in Defensive: the attack stance you used last, Berserker")
db.range.role = "tank"
S.stance, S.stanceSpell = 1, 2457
G.Fire("UPDATE_SHAPESHIFT_FORM")
check(not sframe.shown, "you tank, in Battle Stance, solo: nothing")
S.group = True
G.Fire("GROUP_ROSTER_UPDATE")
check(sframe.shown and sframe.icon.tex == 71 and ns.StanceState().current.reason == L.STANCE_TANK,
      "in a group: Defensive Stance")
db.stance.role = False
ns.UpdateStance()
check(not sframe.shown, "the role check can be turned off")
db.stance.role = True
S.target = None
G.Fire("PLAYER_TARGET_CHANGED")
check(not sframe.shown, "out of combat with nothing targeted: nothing")
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(sframe.shown and not sclick.shown, "in a fight: there, the click waits for the end of it")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
db.stance.enabled = False
ns.UpdateStance()
check(not sframe.shown, "it can be turned off")
db.stance.enabled = True
S.stance, S.stanceSpell = 2, 71
db.range.role = "auto"
S.group = False
S.offHand = 901
G.Fire("UPDATE_SHAPESHIFT_FORM")
S.target = lua.table(hostile=True)
G.Fire("PLAYER_TARGET_CHANGED")
rg, members = ns.RemindersState()
order = [m.key for m in members.values()]
check(order[:3] == ["shout", "stance", "gather"], f"in the row after Battle Shout ({order})")
S.stance, S.stanceSpell = 1, 2457
G.Fire("UPDATE_SHAPESHIFT_FORM")
check(not sframe.shown, "Battle Stance: gone")

# ---------------------------------------------------------------- Gear wearing out and bags filling up (Repair.lua)
def extra_rows():
    return [r.text.text for r in fs.reagentRows.values() if r.shown]


S.free = lua.table_from({0: 8, 1: 6})
S.durability = lua.table_from({16: lua.table(80, 100), 5: lua.table(90, 100)})
G.Fire("UPDATE_INVENTORY_DURABILITY")
check(db.repair.enabled and db.repair.low == 25 and db.repair.bags == 2 and extra_rows() == [],
      "gear fine, bags roomy: nothing (on by default: under 25%, 2 slots or fewer)")
S.durability[16] = lua.table(18, 100)
G.Fire("UPDATE_INVENTORY_DURABILITY")
check(extra_rows() == [ns.REPAIR_TEXT.WORN % 18] and food.shown, f"your weapon at 18%: a row beside the chat ({extra_rows()})")
check(fs.reagentRows[1].icon.tex == "Interface\\Icons\\Trade_BlackSmithing", "with an anvil")
S.free = lua.table_from({0: 1})
G.Fire("BAG_UPDATE_DELAYED")
check(extra_rows() == [ns.REPAIR_TEXT.WORN % 18, ns.REPAIR_TEXT.BAGS % 1], f"and one free slot left ({extra_rows()})")
S.canRepair = True
printed.clear()
G.Fire("MERCHANT_SHOW")
check(L.PREFIX + ns.REPAIR_TEXT.VENDOR % 18 in printed, f"a merchant who repairs: how worn your gear is, in the chat ({printed})")
S.canRepair = False
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(extra_rows() == [] or not food.shown, "not in a fight")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
db.repair.low = 10
ns.RefreshRepair()
check(extra_rows() == [ns.REPAIR_TEXT.BAGS % 1], "the line is yours: under 10%, 18% is fine")
db.repair.low = 25
db.repair.enabled = False
ns.RefreshRepair()
check(extra_rows() == [], "it can be turned off")
db.repair.enabled = True
S.durability = None
S.free = None
ns.RefreshRepair()
check(extra_rows() == [], "repaired and emptied: gone")

# ---------------------------------------------------------------- Group buffs (GroupBuffs.lua)
gicons, gshown = ns.GroupIconsState()
g1 = gicons[1]
gclick1 = G.NAMED["WarriorGodReminderClickgroup1"]
S.group, S.partySize = True, 2
G.Fire("GROUP_ROSTER_UPDATE")
check(G.Same(ns.GROUP_BUFFS.WARRIOR, None) and not g1.shown, "a warrior has no group buffs in Forever: nothing")
# Should a warrior ever have one, this is how it would show: a buff of the test's own
ns.GROUP_BUFFS.WARRIOR = lua.eval("{ { key = 'shout', cast = { 6673 }, also = {} } }")
S.unitAuras = lua.table_from({"party1": lua.table("Battle Shout"), "party2": lua.table("Well Fed")})
S.names = lua.table_from({"party2": "Thrall"})
G.Fire("GROUP_ROSTER_UPDATE")
check(g1.shown and g1.time.text == 1 and g1.icon.tex == 6673, f"one of your group lacks it: its icon in the row, with how many ({g1.time.text})")
check(gclick1.shown and gclick1.attrs["spell1"] == "Battle Shout" and gclick1.attrs["unit1"] == "party2",
      "a click casts it on whoever lacks it")
gclick1.scripts.OnEnter(gclick1)
check(ns.GROUP_BUFF_TEXT.CLICK % "Thrall" in list(G.TOOLTIP.values()), "and the tooltip says on whom")
S.unitAuras["party1"] = lua.table()
G.Fire("UNIT_AURA", "party1")
check(g1.time.text == 2, "two lack it: 2")
S.combat = True
G.Fire("PLAYER_REGEN_DISABLED")
check(not g1.shown and not gclick1.shown, "not in a fight")
S.combat = False
G.Fire("PLAYER_REGEN_ENABLED")
db.groupBuffs.enabled = False
ns.RefreshGroupBuffs()
check(not g1.shown, "it can be turned off")
db.groupBuffs.enabled = True
ns.GROUP_BUFFS.WARRIOR = None
ns.RefreshGroupBuffs()
check(not g1.shown, "back to a warrior's real list: nothing")
S.group, S.partySize = False, 0
S.unitAuras = None
G.Fire("GROUP_ROSTER_UPDATE")

# ---------------------------------------------------------------- Moving the displays
ns.SetUnlocked(True)
check(shout.shown and food.shown and rng.shown and thr.shown and sholder.shown and place.shown and spot.shown,
      "unlocked: samples of everything to drag")
check(all(ns.ReactiveState(k).art.box.shown for k in ("overpower", "revenge", "execute")), "the three icons")
check(gather.shown and not gclick.shown, "the gathering sample too, without its click")
check(cplace.shown and iframe.shown and sframe.shown and ns.DebuffsState("sunder").sample.shown,
      "the cooldown pulse, the interrupt warning, the stance reminder and the debuff row too")
check(sbar.shown and sbar.status.value == 700, "and the shield bar's")
check(ns.ProcsState("flurry").sampleFrame.shown and ns.ProcsState("gore").sampleFrame.shown
      and not ns.ProcsState("craze").sampleFrame.shown, "the procs of your build only")
check(not click.shown, "the shout's click stays out of the way")
check(all(f.mover.shown for f in ns.movers.values()), "each with its handle")
ns.SetUnlocked(False)
check(shout.shown and not thr.shown and not sholder.shown and not place.shown and not spot.shown and click.shown,
      "locked: back to what's real (Battle Shout is missing with an enemy targeted), its click back")
S.combat = True
out = slash("unlock")
check(not ns.unlocked and out[0] == L.PREFIX + L.NOT_IN_COMBAT, "not in combat")
S.combat = False

tracking()
know(2383, 2580, on=False)
check(not gather.shown, "no gathering profession left: gone")

# ---------------------------------------------------------------- Options
win, pages = ns.OptionsWindow()
page = {p.key: p for p in pages.values()}
check(set(page.keys()) == {"combat", "target", "procs", "swing", "buffs", "range", "threat"}, f"pages: {list(page.keys())}")
check(any(c.setting == L.OPT_GATHER % ("Find Herbs", "Find Minerals") for c in page["buffs"].controls.values()),
      "the gathering reminder's switch, with Reminders")
check(any(c.setting == L.OPT_REAGENTS % "Reagent Economy" for c in page["buffs"].controls.values()),
      "and the reagents'")
bsettings = {c.setting for c in page["buffs"].controls.values()}
check({L.OPT_GROUP_BUFFS, L.OPT_REPAIR, L.OPT_REPAIR_LOW, L.OPT_REPAIR_BAGS} <= bsettings,
      "the group buffs' switch, and repairs and bags with their line and slots")
check(any(c.setting == L.OPT_BARRIER % ("Power Word: Shield", "Divine Aegis") for c in page["combat"].controls.values()),
      "the shield bar's, with Combat")
for key, p in page.items():
    ns.ShowOptionsPage(key)
    controls = list(p.controls.values())
    check(len(controls) >= 3, f"the {key} page has its controls ({len(controls)})")
    for c in controls:
        if c.kind == "CheckButton":
            before = c.checked
            c.checked = not before
            c.scripts.OnClick(c)
            c.checked = before
            c.scripts.OnClick(c)
G.RunTimers()
ns.ShowOptionsPage("combat")
controls = {c.setting: c for c in page["combat"].controls.values()}
stay = controls[L.OPT_REACTIVE_STAY]
check(stay.checked and controls[L.OPT_REACTIVE_OVERPOWER % "Overpower"] is not None, "Overpower's switch and the stay one")
ns.ShowOptionsPage("threat")
controls = {c.setting: c for c in page["threat"].controls.values()}
role = controls[L.OPT_ROLE]
check(role.text == L.ROLE.auto % "Defensive Stance", f"role: {role.text}")
role.scripts.OnClick(role)
check(db.range.role == "dps" and role.text == L.ROLE.dps, "next: damage")
role.scripts.OnClick(role)
role.scripts.OnClick(role)
check(db.range.role == "auto", "and round again")
ns.ShowOptionsPage("swing")
controls = {c.setting: c for c in page["swing"].controls.values()}
queued = controls[L.OPT_SWING_QUEUED_COLOR]
queued.scripts.OnClick(queued)
G.COLOR_INFO.swatchFunc()
check(tuple(db.swing.colors.queued[k] for k in "rgb") == (0, 0, 1), "the queued colour is yours to pick")
G.COLOR_INFO.cancelFunc()
check(tuple(round(db.swing.colors.queued[k], 2) for k in "rgb") == (1, 0.3, 0.12), "or to put back")
ns.ShowOptionsPage("range")
rcontrols = {c.setting: c for c in page["range"].controls.values()}
check(all(L.RANGE[s] in rcontrols for s in ("melee", "close", "charge", "out")), "a preview sample for each state")
ns.ShowOptionsPage("procs")
pcontrols = {c.setting: c for c in page["procs"].controls.values()}
check(pcontrols[L.OPT_PROC_ENRAGE % "Enrage"] is not None and pcontrols[L.OPT_PROC_THRILL % "Bloodthrill"] is not None,
      "a switch for each proc")
win.Hide(win)

# ---------------------------------------------------------------- Not a warrior
S["class"] = "MAGE"
S.target = lua.table(hostile=True)
S.usable["Overpower"] = True
G.Fire("SPELL_UPDATE_USABLE")
ns.RefreshAll()
S.absorb = 900
G.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17543)
G.RunTimers()
check(not sbar.shown, "nor its shield bar")
S.cast = lua.table("Fireball", "Fireball", 135812, 0, 3000, False, "guid", False, 133, 7, 0)
ns.UpdateInterrupt()
ns.UpdateStance()
ns.StyleDebuffs()
check(not iframe.shown and not sframe.shown and not ns.DebuffsState("sunder").holder.shown, "nor the new warnings")
S.cast = None
S.absorb = 0
check(not shout.shown and not food.shown and range_at(18) is None and not place.shown,
      f"a mage sees none of it ({shout.shown}, {food.shown}, {range_at(18)}, {place.shown})")
S.usable["Overpower"] = False
G.Fire("SPELL_UPDATE_USABLE")
S["class"] = "WARRIOR"

out = slash("help")
check(len(out) == len(list(L.HELP.values())), "help lists the commands")
out = slash("boton" if es else "button")
check(db.minimapButton.hide and not G.NAMED["WarriorGodMinimapButton"].shown, "the minimap button can be hidden")
slash("button")
check(not db.minimapButton.hide, "and shown again")

# ---------------------------------------------------------------- Talent reset price at the trainer
rs = ns.RespecState()
rnote, recs = rs.note, rs.records
DAY = 86400
T0 = 1795600000
S.server, S.money = T0, 500000
popup = G.CreateFrame("Frame")
TRAINER = lua.eval('{ { gossipOptionID = 101, name = "I am here for training." }, { gossipOptionID = 102, name = "I wish to unlearn my class or legacy talents." } }')
G.GOSSIP_OPTIONS = TRAINER
G.Fire("GOSSIP_SHOW")
check(rnote.shown and G.Same(rnote.anchor, G.GossipFrame) and rnote.point[1] == "TOPLEFT", "your class trainer: a note under its window")
check((L.RESPEC_UNKNOWN % "WarriorGod") in rnote.body.text and rnote.title.text == L.RESPEC_TITLE, "no reset written down yet: it says so")
check(tuple(round(c, 2) for c in rnote.title.color.values())[:3] == (0.78, 0.61, 0.43),
      "the family's shared Respec.lua, in the warrior's colour (ns.ACCENT)")
G.Fire("GOSSIP_CLOSED")
check(not rnote.shown, "it goes with the window")
G.C_GossipInfo.SelectOption(102)
G.POPUPS.CONFIRM_TALENT_WIPE = popup
G.Fire("CONFIRM_TALENT_WIPE", 10000, 0)
G.RunTimers()
check(rnote.shown and G.Same(rnote.anchor, popup) and rnote.point[1] == "TOP", "the price dialog: the note under it")
G.ConfirmTalentWipe()
S.money = 490000
G.Fire("PLAYER_MONEY")
r = recs["0"]
check(r.reset == T0 and r.paid == 10000, "paid: the reset written down, with its price")
out = slash("talentos" if es else "respec")
check(any(L.RESPEC_TITLE in line for line in out), "and /warriorgod respec says it")
popup.shown = False
rnote.scripts.OnUpdate(rnote, 0.3)
check(not rnote.shown, "the dialog gone: the note too")
S["class"] = "HUNTER"
G.Fire("GOSSIP_SHOW")
check(not rnote.shown, "another class: not this addon's trainer")
S["class"] = "WARRIOR"

# ---------------------------------------------------------------- Another class: nothing on screen
# Every ...God addon loads for every class. Logged in as a mage, with every reason to warn (no food,
# bags nearly full, gear worn, reagents low, a group missing a buff, a herbalist not tracking, an
# enemy casting, procs, a shield, a swing...), this one must draw nothing, nor say anything in the
# chat, the minimap button aside; nor in the mode to move the displays
other = LuaRuntime(unpack_returned_tuples=True)
other_printed = []
other.globals().py_print = lambda *a: other_printed.append(" ".join(str(x) for x in a))
other.globals().LOCALE = LOCALE
other.execute(PREAMBLE)
other.execute(GUARDS)
other.execute('''
-- What can be seen: shown up to the screen (UIParent), drawing something (a texture, a colour, a
-- text with words) or a secure button lying there to be clicked. The minimap button aside
function OnScreen()
  local out = {}
  for _, f in ipairs(FRAMES) do
    local p, seen, top = f, true, nil
    while p do
      if not rawget(p, "shown") then seen = false break end
      top = p
      p = rawget(p, "parent")
    end
    if seen and top == UIParent and f ~= UIParent then
      local draws = f.template == "SecureActionButtonTemplate"
      for _, r in ipairs(rawget(f, "regions") or {}) do
        if rawget(r, "shown") then
          if rawget(r, "isFont") then
            if rawget(r, "text") and tostring(r.text) ~= "" then draws = true end
          elseif rawget(r, "tex") or rawget(r, "color") then
            draws = true
          end
        end
      end
      if draws then
        local name, q = nil, f
        while q and not name do
          for n, g in pairs(NAMED) do if g == q then name = n end end
          q = rawget(q, "parent")
        end
        out[#out + 1] = (name or "?") .. (name and NAMED[name] ~= f and " (inside)" or "")
      end
    end
  end
  table.sort(out)
  return out
end
''')
oload = other.eval('function(src, name) return assert(loadstring(src, "@" .. name)) end')
ons = other.table()
for fname in files:
    oload(Path(ADDON, fname).read_text(encoding="utf-8"), fname)("WarriorGod", ons)
OG = other.globals()
OS = OG.G
OG.BuildItemYards(ons)
OS["class"] = "MAGE"
for spell_id, spell_name in ((1459, "Arcane Intellect"), (3561, "Teleport: Stormwind")):
    OG.SPELLS[spell_id] = spell_name
OS.known = other.table()
for i in (1459, 3561, 2383, 6673, 7384, 6552, 100, 871, 12319, 7386, 2457, 71, 17543):
    OS.known[i] = True
OS.level, OS.mainHand, OS.offHand = 30, 900, 901
OS.bags = other.table()
OS.bags[0] = other.table(other.table(703, 20))
OS.free = other.table_from({0: 2})
OS.durability = other.table_from({16: other.table(40, 100), 5: other.table(10, 100)})
OS.items = other.table_from({17031: 0})
OS.group, OS.partySize = True, 2
OS.unitAuras = other.table_from({"party1": other.table(), "party2": other.table()})
OS.tracking = other.table(other.table(name="Find Herbs", spellID=2383, active=False, type="spell"))
OS.target = other.table(hostile=True)
OS.dist = 3
OS.cast = other.table("Fireball", "Fireball", 135812, 0, 3000, False, "guid", False, 133, 7, 0)
OS.usable = other.table_from({"Overpower": True, "Pummel": True, "Execute": True})
OS.threat = other.table(True, 3, 100, 130)
OS.stance, OS.stanceSpell = 2, 71
OS.absorb = 900
OS.merchant = other.table(17031)
OS.canRepair = True
OG.Fire("ADDON_LOADED", "WarriorGod")
OG.Fire("PLAYER_LOGIN")
for ev in ("PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE",
           "UPDATE_INVENTORY_DURABILITY", "MINIMAP_UPDATE_TRACKING", "PLAYER_TARGET_CHANGED", "SPELL_UPDATE_USABLE",
           "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_ENABLED"):
    OG.Fire(ev)
OG.Fire("UNIT_AURA", "player")
OG.Fire("UNIT_AURA", "party1")
OG.Fire("UNIT_SPELLCAST_START", "target")
OG.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 17543)
OG.Fire("PLAYER_SWING", 2.6, 0)
OG.Fire("MERCHANT_SHOW")  # a vendor who repairs and sells a rune you're out of
# At the trainer: the talent reset's price, accepted and paid
OS.server, OS.money = 1795600000, 500000
OG.GOSSIP_OPTIONS = other.eval('{ { gossipOptionID = 102, name = "I wish to unlearn my class or legacy talents." } }')
OG.Fire("GOSSIP_SHOW")
OG.POPUPS.CONFIRM_TALENT_WIPE = OG.CreateFrame("Frame")
OG.Fire("CONFIRM_TALENT_WIPE", 10000, 0)
OG.ConfirmTalentWipe()
OS.money = 490000
OG.Fire("PLAYER_MONEY")
OG.RunTimers()
OS.now = OS.now + 0.5
OG.Tick(0.2)
ons.RefreshAll()
seen = list(OG.OnScreen().values())
check(not seen, f"logged in as a mage, every reason to warn: nothing of WarriorGod on screen ({seen})")
check(not other_printed, f"nor in the chat: vendor, repairs, trainer ({other_printed})")
ons.Print("a line no command asked for")
check(not other_printed, "anything else it would say on its own stays quiet too")
OG.SlashCmdList.WARRIORGOD("buffs")
check(len(other_printed) > 0 and other_printed[0].startswith(ons.L.PREFIX),
      f"but a command you type still answers ({other_printed[:1]})")
other_printed.clear()
check(OG.NAMED["WarriorGodMinimapButton"].shown, "only its minimap button")
other_printed.clear()
ons.SetUnlocked(True)
seen = list(OG.OnScreen().values())
check(not seen and not ons.unlocked, f"Move displays: nothing to move on a mage ({seen})")
check(other_printed == [ons.L.PREFIX + ons.L.OTHER_CLASS], f"and it says why ({other_printed})")
# And should it be unlocked anyway, still nothing
ons.unlocked = True
ons.RefreshAll()
OG.Tick(0.2)
seen = list(OG.OnScreen().values())
check(not seen, f"no samples either ({seen})")
ons.unlocked = False
check(OG.WarriorGodDB.repair.enabled and OG.WarriorGodDB.reagents.enabled and OG.WarriorGodDB.groupBuffs.enabled,
      "and what's saved for your warrior is left as it was")

print()
blocked = sorted(set(G.BLOCKED.values()))
# ---------------------------------------------------------------- At a merchant: repair and buy reagents (shared files)
# (ClassGods/test_vendor_block.py: the same block in every ...God harness)
lua.execute('''
G.bought = {}
G.prices = {}
GetMerchantNumItems = function() return #G.merchant end
GetMerchantItemID = function(i) return G.merchant[i] end
GetMerchantItemInfo = function(i) local id = G.merchant[i] return "item " .. id, 0, G.prices[id] or 100, 1, -1, true end
GetMerchantItemMaxStack = function() return 20 end
BuyMerchantItem = function(i, n)
  local id = G.merchant[i]
  table.insert(G.bought, n)
  G.items[id] = (G.items[id] or 0) + n
  G.money = G.money - (G.prices[id] or 100) * n
end
GetMoney = function() return G.money or 0 end
GetRepairAllCost = function() return G.repairCost or 0, (G.repairCost or 0) > 0 end
RepairAllItems = function() G.repaired = (G.repaired or 0) + 1 G.money = G.money - G.repairCost G.repairCost = 0 end
CanMerchantRepair = function() return G.repairs end
GetCoinTextureString = nil
''')
if S["items"] is None:
    S["items"] = lua.table()
S.merchant = lua.table()
VT = ns.REPAIR_TEXT
me = {"HunterGod": "HUNTER", "MageGod": "MAGE", "WarriorGod": "WARRIOR", "PaladinGod": "PALADIN", "RogueGod": "ROGUE",
      "PriestGod": "PRIEST", "ShamanGod": "SHAMAN", "WarlockGod": "WARLOCK", "DruidGod": "DRUID"}[Path(ADDON).resolve().name]
S["class"] = me
other = "PRIEST" if me != "PRIEST" else "MAGE"
check(db.repair.auto is False and VT.OPT_AUTO, "repairing at a merchant: an option, off by default")
S.repairs, S.repairCost, S.money, S.repaired = True, 12345, 100000, 0
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 0, "off: it doesn't repair")
db.repair.auto = True
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and S.money == 100000 - 12345 and len(printed) == 1 and VT.REPAIRED % "1g 23s 45c" in printed[0],
      f"on: it repairs everything and says what it cost: {list(printed)}")
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1, "nothing worn: it doesn't repair again")
S.repairCost, S.money = 50000, 1000
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and len(printed) == 1 and VT.SHORT % "5g 0s 0c" in printed[0],
      f"not enough money: says so and doesn't repair: {list(printed)}")
S.money = 100000
S.repairs = False
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and not printed, "a merchant who doesn't repair: nothing")
S.repairs = True
S["class"] = other
printed.clear()
G.Fire("MERCHANT_SHOW")
check(S.repaired == 1 and not printed, "another class: this addon doesn't repair (that class's own does)")
S["class"] = me
S.repairs, S.repairCost = False, 0
db.repair.auto = False

own = ns.REAGENTS[me] if ns.REAGENTS else None
r = None
if own:
    for i in range(1, len(own) + 1):
        if own[i].vendor and own[i].stock and G.C_Spell.GetSpellName(own[i].spells[1]):
            r = own[i]
            break
if r:
    RT2 = ns.REAGENT_TEXT
    check(db.reagents.buy is False and RT2.OPT_BUY, "buying reagents: an option, off by default")
    # Only its spell known: a better rank would take over
    for i in range(1, len(own) + 1):
        for j in range(1, len(own[i].spells) + 1):
            S.known[own[i].spells[j]] = None
    know(r.spells[1])
    G.Fire("SPELLS_CHANGED")
    S["items"][r.item] = 2
    S.merchant = lua.table(159, r.item)
    S.money = 1000000
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(len(S.bought) == 0, "off: it doesn't buy")
    db.reagents.buy = True
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    want = r.stock - 2
    check(S["items"][r.item] == r.stock and sum(S.bought[i] for i in range(1, len(S.bought) + 1)) == want
          and all(S.bought[i] <= 20 for i in range(1, len(S.bought) + 1)),
          f"on: it buys up to {r.stock}, at most a stack at a time: {S['items'][r.item]}")
    money = f"{want * 100 // 10000}g {want * 100 // 100 % 100}s 0c"
    check(len(printed) == 1 and RT2.BOUGHT.split("%d")[0] in printed[0] and money in printed[0],
          f"and says what it bought and spent: {list(printed)}")
    bought = len(S.bought)
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(len(S.bought) == bought and not printed, "enough already: nothing")
    S["items"][r.item] = 0
    S.money = 250
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 2, f"only what the money pays for: {S['items'][r.item]}")
    S.money = 0
    S["items"][r.item] = 0
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 0 and len(printed) == 1 and RT2.SHORT.split("%s")[0] in printed[0],
          f"no money: says so: {list(printed)}")
    S.money = 1000000
    S["class"] = other
    printed.clear()
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == 0, "another class: this addon doesn't buy")
    S["class"] = me
    db.reagents.enabled = False
    G.Fire("MERCHANT_SHOW")
    check(S["items"][r.item] == r.stock, "it buys with the low reagent reminder off too")
    db.reagents.enabled = True
    db.reagents.buy = False
    know(r.spells[1], on=False)
    G.Fire("SPELLS_CHANGED")
    S["items"][r.item] = 0
    S.merchant = lua.table()
    G.Fire("BAG_UPDATE_DELAYED")

# ---------------------------------------------------------------- The tracking reminder, left to FarmGod (shared file)
# (ClassGods/test_gather_block.py: the same block in every ...God harness)
lua.execute('''
G.gatherSaved = { minimap = C_Minimap, know = IsPlayerSpell, inside = IsInInstance, taxi = UnitOnTaxi, blocked = false }
C_Minimap = { GetNumTrackingTypes = function() return 1 end,
  GetTrackingInfo = function(i) return { name = "Find Herbs", spellID = 2383, active = false } end }
IsPlayerSpell = function(id) return id == 2383 end
IsInInstance = function() return false, "none" end
UnitOnTaxi = function() return false end
''')
gather_db = ns.db.gather
gather_was = gather_db.enabled
gather_db.enabled = True
gather_blocked = ns.GatherBlocked
ns.GatherBlocked = None
check(ns.GatherReminder() is not None, "Find Herbs off out in the world: the tracking reminder")
lua.execute("FarmGod_ShowsGather = function() return true end")
check(ns.GatherReminder() is None, "FarmGod shows that reminder itself: this addon leaves it, never two")
lua.execute("FarmGod_ShowsGather = function() return false end")
check(ns.GatherReminder() is not None, "FarmGod's turned off: the reminder is back here")
lua.execute('''
FarmGod_ShowsGather = nil
C_Minimap, IsPlayerSpell, IsInInstance, UnitOnTaxi = G.gatherSaved.minimap, G.gatherSaved.know, G.gatherSaved.inside, G.gatherSaved.taxi
''')
ns.GatherBlocked = gather_blocked
gather_db.enabled = gather_was

# ---------------------------------------------------------------- Missing buffs your group can give (shared file)
# (ClassGods/test_groupneeds_block.py: the same block in every ...God harness)
me = {"HunterGod": "HUNTER", "MageGod": "MAGE", "WarriorGod": "WARRIOR", "PaladinGod": "PALADIN", "RogueGod": "ROGUE",
      "PriestGod": "PRIEST", "ShamanGod": "SHAMAN", "WarlockGod": "WARLOCK", "DruidGod": "DRUID"}[Path(ADDON).resolve().name]
party = [c if c != me else "WARRIOR" for c in ("MAGE", "PRIEST", "DRUID", "PALADIN")]
lua.execute('''
local saved = { IsInInstance = IsInInstance, IsInGroup = IsInGroup, IsInRaid = IsInRaid, UnitExists = UnitExists,
  UnitIsUnit = UnitIsUnit, UnitClass = UnitClass, aura = C_UnitAuras.GetAuraDataByIndex, SendChatMessage = SendChatMessage,
  UnitIsDeadOrGhost = UnitIsDeadOrGhost, InCombatLockdown = InCombatLockdown, name = C_Spell.GetSpellName }
G.needs = { party = {}, buffs = {}, inside = false, sent = {} }
IsInInstance = function() return G.needs.inside, G.needs.inside and (G.needs.kind or "party") or "none" end
IsInGroup = function() return #G.needs.party > 0 end
IsInRaid = function() return G.needs.raid and true or false end
UnitExists = function(u) local i = type(u) == "string" and (u:match("^party(%d)$") or u:match("^raid(%d+)$")) if i then return G.needs.party[tonumber(i)] ~= nil end return saved.UnitExists(u) end
UnitIsUnit = function(a, b) return a == b end
UnitClass = function(u)
  if u == "player" then return "X", G.needs.class end
  local i = type(u) == "string" and (u:match("^party(%d)$") or u:match("^raid(%d+)$"))
  if i then return "X", G.needs.party[tonumber(i)] end
  return saved.UnitClass(u)
end
C_UnitAuras.GetAuraDataByIndex = function(u, i, f)
  if u ~= "player" then return saved.aura(u, i, f) end
  local n = G.needs.buffs[i]
  if n then return { name = n } end
end
C_Spell.GetSpellName = function(id) return saved.name(id) or ("spell " .. id) end
SendChatMessage = function(msg, channel) table.insert(G.needs.sent, msg .. "|" .. channel) end
UnitIsDeadOrGhost = function() return false end
InCombatLockdown = function() return G.needs.combat end
function G.RestoreNeeds()
  IsInInstance, IsInGroup, IsInRaid, UnitExists = saved.IsInInstance, saved.IsInGroup, saved.IsInRaid, saved.UnitExists
  UnitIsUnit, UnitClass, C_UnitAuras.GetAuraDataByIndex = saved.UnitIsUnit, saved.UnitClass, saved.aura
  SendChatMessage, UnitIsDeadOrGhost, InCombatLockdown, C_Spell.GetSpellName = saved.SendChatMessage, saved.UnitIsDeadOrGhost, saved.InCombatLockdown, saved.name
end
''')
N = S.needs
N["class"] = me
NT = ns.GROUP_NEEDS_TEXT
check(db.groupNeeds.enabled is True and NT.OPT and NT.OPT_ANYWHERE, "the missing buffs row: an option, on by default")
st = ns.GroupNeedsState()
gbar = st.bar


def shown():
    ns.UpdateGroupNeeds()
    bs = st.buttons
    return [bs[i].entry.key for i in range(1, len(bs) + 1) if bs[i].shown] if gbar.shown else []


def name_of(i):
    return G.C_Spell.GetSpellName(i)


want = [k for k, c in (("intellect", "MAGE"), ("fortitude", "PRIEST"), ("mark", "DRUID"), ("blessing", "PALADIN"))
        if c in party and c != me and not (k == "intellect" and me in ("WARRIOR", "ROGUE"))]
N.party = lua.table(*party)
check(shown() == [], "in a group, out in the world: nothing")
N.inside = True
check(shown() == want, f"in a dungeon with {party}: what they can give you ({shown()})")
N.buffs = lua.table(name_of(21562))
check("fortitude" not in shown(), "Prayer of Fortitude on you: Fortitude isn't missing")
N.buffs = lua.table()
first = [b for b in (st.buttons[i] for i in range(1, len(st.buttons) + 1)) if b.shown and b.entry.key != "blessing"][0]
first.scripts.OnClick(first)
check(list(N.sent.values()) == [NT.ASK % first.entry.name + "|PARTY"], f"a click asks for it in the party chat: {list(N.sent.values())}")
first.scripts.OnClick(first)
check(len(N.sent) == 1, "a second click right away: not asked again")
S.now = S.now + 11
first.scripts.OnClick(first)
check(len(N.sent) == 2, "after a while: asked again")
if "blessing" in want:
    pal = [b for b in (st.buttons[i] for i in range(1, len(st.buttons) + 1)) if b.shown and b.entry.key == "blessing"][0]
    pal.scripts.OnClick(pal)
    check(st.menu.shown, "the blessing: a click opens the blessings")
    kings = st.menu.rows[3]
    kings.scripts.OnClick(kings)
    check(not st.menu.shown and db.groupNeeds.blessing == "kings" and list(N.sent.values())[-1] == NT.ASK % name_of(20217) + "|PARTY",
          f"picking Kings asks for it and remembers it: {list(N.sent.values())[-1]}")
    N.buffs = lua.table(name_of(25898))
    check("blessing" not in shown(), "Greater Blessing of Kings on you, one paladin: no blessing missing")
    # Two paladins in the party, Kings (the one picked) on you: the other one, not Kings again
    N.party = lua.table("PALADIN", "PALADIN")
    shown()
    bl = [b for b in (st.buttons[i] for i in range(1, len(st.buttons) + 1)) if b.shown and b.entry.key == "blessing"]
    check(len(bl) == 1 and bl[0].entry.name != name_of(20217), "two paladins, Kings on you: asks for another blessing, not Kings")
    # A raid with more paladins than blessings you'd carry: one on you is enough (14 Dec 2026)
    N.raid = True
    N.party = lua.table("PALADIN", "PALADIN", "PALADIN", "PALADIN", "PALADIN")
    check("blessing" not in shown(), "a raid with five paladins, one blessing on you: nothing asked")
    N.buffs = lua.table()
    check("blessing" in shown(), "a raid, no blessing on you: asked")
    N.raid = None
    N.party = lua.table(*party)
    N.buffs = lua.table()
    db.groupNeeds.blessing = "wisdom"
N.combat = True
check(shown() == [], "in a fight: nothing")
N.combat = None
db.groupNeeds.enabled = False
check(shown() == [], "turned off: nothing")
db.groupNeeds.enabled = True
N.inside = False
db.groupNeeds.anywhere = True
check(shown() == want, "with 'also outside': out in the world too")
# 20 Dec: the row came up in battlegrounds, where the group is a raid too
N.inside = True
for kind in ("pvp", "arena"):
    N.kind = kind
    db.groupNeeds.anywhere = True
    check(shown() == [], f"in a battleground or arena ({kind}), even with 'also outside': nothing")
    db.groupNeeds.anywhere = False
    check(shown() == [], f"in a battleground or arena ({kind}): nothing")
N.kind = "raid"
check(shown() == want, "in a raid: the row")
N.kind = None
check(shown() == want, "back in a dungeon: the row again")
N["class"] = "HUNTER" if me != "HUNTER" else "MAGE"
check(shown() == [], "another class's character: this addon draws nothing")
N["class"] = me
N.party = lua.table()
check(shown() == [], "alone: nothing")
S.RestoreNeeds()
ns.UpdateGroupNeeds()

check(not blocked, f"nothing secure touched in a fight (the game blocks it): {blocked}")
leaks = sorted(set(G.LEAKS.values()))
check(not leaks, f"no globals left behind: {leaks}")

print("FAILURES:" if fails else f"All good ({LOCALE}).", fails if fails else "")
sys.exit(1 if fails else 0)
