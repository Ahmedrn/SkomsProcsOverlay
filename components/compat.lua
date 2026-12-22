local AddonName, SAO = ...

-- 3.3.5a (Warmane) compatibility.
-- Every Lua file of the addon runs in SAO.Env (setfenv on its 2nd line): reads fall through to _G,
-- writes go to _G. Missing modern APIs are provided only here, so other addons never see them, and
-- the Classic APIs that shims like !!!ClassicAPI inject are hidden, so the 3.3.5a code paths are used.

local _G = _G
local type, select, pairs, ipairs, tonumber, tostring = type, select, pairs, ipairs, tonumber, tostring
local GetTime, GetSpellInfo, GetSpellLink = GetTime, GetSpellInfo, GetSpellLink

local env = {}
local hidden = {}
for _, name in ipairs({
    "C_UnitAuras", "C_SpecializationInfo", "C_Spell", "C_SpellBook", "C_Item", "C_ActionBar", "C_AddOns",
    "C_CVar", "C_Engraving", "C_Secrets", "C_StringUtil", "Settings", "Enum", "RunNextFrame", "UnitClassBase",
    "Mixin", "CreateFromMixins", "LE_EXPANSION_LEVEL_CURRENT", "LE_EXPANSION_MIDNIGHT", "WOW_PROJECT_FOREVER",
    "WOW_PROJECT_CAMELOT", "WOW_PROJECT_ID_RCE", "MainActionBar", "StanceBar", "StanceBarFrame", "MultiBar5",
    "MultiBar6", "MultiBar7", "OverrideActionBar", "AuraUtil",
}) do
    hidden[name] = true
end
SAO.Env = env

-- the client is Wrath; the project constants do not exist on 3.3.5a
env.WOW_PROJECT_MAINLINE = 1
env.WOW_PROJECT_CLASSIC = 2
env.WOW_PROJECT_BURNING_CRUSADE_CLASSIC = 5
env.WOW_PROJECT_WRATH_CLASSIC = 11
env.WOW_PROJECT_CATACLYSM_CLASSIC = 14
env.WOW_PROJECT_MISTS_CLASSIC = 19
env.WOW_PROJECT_ID = 11

-- only filled when the client (or another addon) does not already define them
local function fallback(name, value)
    if _G[name] == nil then
        env[name] = value
    end
end

------------------------------------------------------------------------------------------------
-- timers
------------------------------------------------------------------------------------------------
local timerFrame = CreateFrame("Frame")
timerFrame:Hide()
local activeTimers, dueTimers = {}, {}

local Timer = {}
Timer.__index = Timer
function Timer:Cancel()
    self.cancelled = true
    activeTimers[self] = nil
end
function Timer:IsCancelled()
    return self.cancelled == true
end

timerFrame:SetScript("OnUpdate", function(self)
    local now = GetTime()
    local n = 0
    for timer in pairs(activeTimers) do
        if timer.at <= now then
            n = n + 1
            dueTimers[n] = timer
        end
    end
    for i = 1, n do
        local timer = dueTimers[i]
        dueTimers[i] = nil
        if not timer.cancelled then
            if timer.iterations then
                timer.iterations = timer.iterations - 1
            end
            if timer.interval and (not timer.iterations or timer.iterations > 0) then
                timer.at = now + timer.interval
            else
                activeTimers[timer] = nil
            end
            local ok, err = pcall(timer.callback, timer)
            if not ok then
                geterrorhandler()(err)
            end
        end
    end
    if next(activeTimers) == nil then
        self:Hide()
    end
end)

local function newTimer(delay, callback, interval, iterations)
    local timer = setmetatable({
        at = GetTime() + (delay or 0),
        callback = callback,
        interval = interval,
        iterations = iterations,
    }, Timer)
    activeTimers[timer] = true
    timerFrame:Show()
    return timer
end

env.C_Timer = {
    After = function(delay, callback)
        newTimer(delay, function() callback() end)
    end,
    NewTimer = function(delay, callback)
        return newTimer(delay, callback)
    end,
    NewTicker = function(interval, callback, iterations)
        return newTimer(interval, callback, interval, iterations)
    end,
}

------------------------------------------------------------------------------------------------
-- combat log: 3.3.5a passes the payload to the handler and has no hideCaster / raid flags
------------------------------------------------------------------------------------------------
local cleu, cleuN = {}, 0
function SAO.CaptureCombatLog(timestamp, subEvent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
    cleu[1], cleu[2], cleu[3], cleu[4], cleu[5], cleu[6] = timestamp, subEvent, false, srcGUID, srcName, srcFlags
    cleu[7], cleu[8], cleu[9], cleu[10], cleu[11] = 0, dstGUID, dstName, dstFlags, 0
    local extra = select("#", ...)
    for i = 1, extra do
        cleu[11 + i] = (select(i, ...))
    end
    cleuN = 11 + extra
end
env.CombatLogGetCurrentEventInfo = function()
    return unpack(cleu, 1, cleuN)
end
-- registered before any other frame of the addon, so the payload is stored before they read it
local cleuFrame = CreateFrame("Frame")
cleuFrame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
cleuFrame:SetScript("OnEvent", function(_, _, ...)
    SAO.CaptureCombatLog(...)
end)

------------------------------------------------------------------------------------------------
-- auras: 3.3.5a returns a rank after the name, and takes a rank before the filter when called by name
------------------------------------------------------------------------------------------------
local function withoutRank(name, rank, ...)
    if name then
        return name, ...
    end
end
local function auraFunc(original)
    return function(unit, indexOrName, filter, extraFilter)
        if type(indexOrName) == "string" then
            return withoutRank(original(unit, indexOrName, nil, extraFilter or filter))
        end
        return withoutRank(original(unit, indexOrName, filter))
    end
end
env.UnitAura = auraFunc(UnitAura)
env.UnitBuff = auraFunc(UnitBuff)
env.UnitDebuff = auraFunc(UnitDebuff)

------------------------------------------------------------------------------------------------
-- spells
------------------------------------------------------------------------------------------------
local function spellIDFromLink(link)
    return link and tonumber(link:match("spell:(%d+)"))
end

env.GetSpellBookItemName = function(index, bookType)
    local name, rank = GetSpellName(index, bookType)
    return name, rank, spellIDFromLink(GetSpellLink(index, bookType))
end

local function spellIDFromName(name, rank)
    if not name then return nil end
    local link = rank and rank ~= "" and GetSpellLink(name .. "(" .. rank .. ")") or GetSpellLink(name)
    return spellIDFromLink(link)
end

-- modern: returns the spell ID of the macro's spell
local GetMacroSpell = GetMacroSpell
env.GetMacroSpell = function(macroID)
    return spellIDFromName(GetMacroSpell(macroID))
end

-- modern: "spell", spellID, subType; 3.3.5a: "spell", spellbook index, book type, spellID
local GetActionInfo = GetActionInfo
env.GetActionInfo = function(slot)
    local actionType, id, subType, spellID = GetActionInfo(slot)
    if actionType == "spell" then
        if type(spellID) ~= "number" then
            spellID = id and spellIDFromLink(GetSpellLink(id, subType or BOOKTYPE_SPELL))
        end
        return actionType, spellID, subType
    end
    return actionType, id, subType
end

-- modern: icon, active, castable, spellID; 3.3.5a: icon, name, active, castable
local GetShapeshiftFormInfo = GetShapeshiftFormInfo
env.GetShapeshiftFormInfo = function(index)
    local icon, name, active, castable = GetShapeshiftFormInfo(index)
    return icon, active, castable, spellIDFromName(name)
end

env.IsSpellKnownOrOverridesKnown = function(spellID)
    return IsSpellKnown(spellID) == true
end

local IsUsableSpell = IsUsableSpell
env.IsUsableSpell = function(spell)
    local ok, usable, noMana = pcall(IsUsableSpell, spell)
    if ok and (usable or noMana) then
        return usable, noMana
    end
    local name = type(spell) == "number" and GetSpellInfo(spell)
    if name then
        return IsUsableSpell(name)
    end
    return usable, noMana
end

local powerNames = { [0] = "MANA", [1] = "RAGE", [2] = "FOCUS", [3] = "ENERGY", [6] = "RUNIC_POWER" }
env.GetSpellPowerCost = function(spellID)
    local name, _, _, cost, _, powerType = GetSpellInfo(spellID)
    if not name then return nil end
    return { { name = powerNames[powerType] or "UNKNOWN", cost = cost or 0, type = powerType } }
end

-- modern: name, raceFile, raceID; 3.3.5a has no raceID
local raceIDs = { Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5, Tauren = 6, Gnome = 7, Troll = 8,
    BloodElf = 10, Draenei = 11 }
local UnitRace = UnitRace
env.UnitRace = function(unit)
    local name, raceFile = UnitRace(unit)
    return name, raceFile, raceIDs[raceFile]
end

------------------------------------------------------------------------------------------------
-- misc helpers missing on 3.3.5a
------------------------------------------------------------------------------------------------
env.canaccessvalue = function() return true end
env.issecretvalue = function() return false end
env.GetFileIDFromPath = function() return true end -- cannot check a file on 3.3.5a
env.StopSound = function() end
env.SOUNDKIT = {}
env.NUM_STANCE_SLOTS = NUM_SHAPESHIFT_SLOTS or 10

local function wrapHex(text, hex)
    return "|c" .. hex .. tostring(text) .. "|r"
end
local function colorHex(color)
    return string.format("ff%02x%02x%02x", (color.r or 1) * 255, (color.g or 1) * 255, (color.b or 1) * 255)
end
env.WrapTextInColorCode = wrapHex
env.WrapTextInColor = function(text, color)
    return wrapHex(text, colorHex(color))
end
env.CreateColor = function(r, g, b, a)
    return { r = r, g = g, b = b, a = a }
end
env.GetClassColor = function(classFile)
    local color = RAID_CLASS_COLORS[classFile]
    if not color then return 1, 1, 1, "ffffffff" end
    return color.r, color.g, color.b, colorHex(color)
end
env.GetNumClasses = function()
    return #CLASS_SORT_ORDER
end
env.GetClassInfo = function(index)
    local classFile = CLASS_SORT_ORDER[index]
    return classFile and LOCALIZED_CLASS_NAMES_MALE[classFile], classFile, index
end

fallback("tContains", function(t, value)
    for _, v in pairs(t) do
        if v == value then return true end
    end
    return false
end)
fallback("tDeleteItem", function(t, value)
    local i = 1
    while t[i] do
        if t[i] == value then
            table.remove(t, i)
        else
            i = i + 1
        end
    end
end)
fallback("CopyTable", function(settings)
    local copy = {}
    for k, v in pairs(settings) do
        copy[k] = type(v) == "table" and env.CopyTable(v) or v
    end
    return copy
end)
fallback("strlenutf8", function(s)
    local _, count = s:gsub("[^\128-\191]", "")
    return count
end)
fallback("WARNING_FONT_COLOR", { r = 1, g = 0.82, b = 0 })
fallback("LIGHTBLUE_FONT_COLOR", { r = 0.53, g = 0.67, b = 1 })

-- strings of later clients used by the options
for name, text in pairs({
    BNET_FRIEND_TOOLTIP_WOW_CLASSIC = "World of Warcraft Classic",
    BNET_FRIEND_ZONE_WOW_CLASSIC = "WoW Classic: %s",
    CATALOG_SHOP_WOW_FLAVOR_MODERN = "%s",
    COMBATLOG_HIGHLIGHT_ABILITY = "Ability",
    KBASE_RECENTLY_UPDATED = "Recently Updated",
    PET_BATTLE_COMBAT_LOG_DAMAGE_STRONG = "(strong)",
    PET_BATTLE_COMBAT_LOG_DAMAGE_WEAK = "(weak)",
    SETTINGS_DEFAULTS = "Defaults",
    SPELL_ALERT_OPACITY = "Spell Alert Opacity",
    STATUS_TEXT_BOTH = "Both",
    HEALTH_COST_PCT = "%s%% Health",
    STACKS = "%d Stacks",
    ON_COOLDOWN = "On Cooldown",
    AVAILABLE = "Available",
    SPECIALIZATION = "Specialization",
    WEAPON_ENCHANTMENT = "Weapon Enchantment",
    CALENDAR_TOOLTIP_DATE_RANGE = "%s - %s",
    RACE_CLASS_ONLY = "%s Only",
    NEAR = "Near",
    FAR = "Far",
    SMALL = "Small",
    LARGE = "Large",
    FROM = "From",
}) do
    fallback(name, text)
end

------------------------------------------------------------------------------------------------
-- options widgets: 3.3.5a templates have no .Text key and no SetEnabled / SetShown
------------------------------------------------------------------------------------------------
function SAO.UpgradeWidget(widget)
    if not widget then return widget end
    if not widget.Text then
        local name = widget.GetName and widget:GetName()
        widget.Text = name and _G[name .. "Text"]
        if not widget.Text then
            for i = 1, select("#", widget:GetRegions()) do
                local region = select(i, widget:GetRegions())
                if region:GetObjectType() == "FontString" then
                    widget.Text = region
                    break
                end
            end
        end
    end
    if not widget.SetEnabled and widget.Enable then
        widget.SetEnabled = function(self, enabled)
            if enabled then self:Enable() else self:Disable() end
        end
    end
    if not widget.SetShown then
        widget.SetShown = function(self, shown)
            if shown then self:Show() else self:Hide() end
        end
    end
    return widget
end

------------------------------------------------------------------------------------------------
-- animations: a stand-in for AnimationGroup, driven by OnUpdate
-- 3.3.5a alpha animations only know SetChange and cannot scale or translate textures.
------------------------------------------------------------------------------------------------
local playingGroups = {}
local animFrame = CreateFrame("Frame")
animFrame:Hide()

local function smooth(p, smoothing)
    if smoothing == "IN" then
        return p * p
    elseif smoothing == "OUT" then
        return 1 - (1 - p) * (1 - p)
    elseif smoothing == "IN_OUT" then
        return p < 0.5 and 2 * p * p or 1 - 2 * (1 - p) * (1 - p)
    end
    return p
end

local Anim = {}
Anim.__index = Anim
function Anim:SetDuration(duration) self.duration = duration end
function Anim:GetDuration() return self.duration end
function Anim:SetFromAlpha(alpha) self.from = alpha end
function Anim:SetToAlpha(alpha) self.to = alpha end
function Anim:SetOffset(x, y) self.offsetX, self.offsetY = x, y end
function Anim:GetParent() return self.group end
function Anim:GetRegionParent() return self.group.parent end
function Anim:SetScript(script, func) self.scripts[script] = func end
function Anim:GetScript(script) return self.scripts[script] end
function Anim:apply(p)
    p = smooth(p, self.smoothing)
    if self.from then
        self.target:SetAlpha(self.from + (self.to - self.from) * p)
    elseif self.update then
        self.update(self, p)
    end
end

local Group = {}
Group.__index = Group

function SAO.NewAnimGroup(parent, props)
    local group = setmetatable({ parent = parent, anims = {}, scripts = {}, t = 0 }, Group)
    for k, v in pairs(props or {}) do
        group[k] = v
    end
    return group
end

-- props: order, duration, delay, smoothing, and from/to/target (alpha) or update(anim, progress) (custom)
function Group:CreateAnim(key, props)
    local anim = setmetatable(props, Anim)
    anim.group = self
    anim.scripts = anim.scripts or {}
    anim.order = anim.order or 1
    anim.target = anim.target or self.parent
    tinsert(self.anims, anim)
    if key then self[key] = anim end
    return anim
end

function Group:GetParent() return self.parent end
function Group:SetScript(script, func) self.scripts[script] = func end
function Group:GetScript(script) return self.scripts[script] end
function Group:IsPlaying() return self.playing == true end

function Group:schedule()
    local orderEnd = {}
    for _, anim in ipairs(self.anims) do
        local e = (anim.delay or 0) + anim.duration
        if e > (orderEnd[anim.order] or 0) then orderEnd[anim.order] = e end
    end
    local orders = {}
    for order in pairs(orderEnd) do tinsert(orders, order) end
    table.sort(orders)
    local start, orderStart = 0, {}
    for _, order in ipairs(orders) do
        orderStart[order] = start
        start = start + orderEnd[order]
    end
    for _, anim in ipairs(self.anims) do
        anim.startAt = orderStart[anim.order] + (anim.delay or 0)
        anim.endAt = anim.startAt + anim.duration
        anim.started, anim.finished = false, false
    end
    self.total = start
end

function Group:restore()
    for target, alpha in pairs(self.baseAlpha or {}) do
        target:SetAlpha(alpha)
    end
    for _, anim in ipairs(self.anims) do
        if anim.reset then anim.reset(anim) end
    end
end

function Group:Play(reverse, offset)
    if self.playing then return end
    playingGroups[self] = true
    animFrame:Show()
    self.playing = true
    if self.paused then
        self.paused = false
        return
    end
    self:schedule()
    self.t = offset or 0
    if self.scripts.OnPlay then self.scripts.OnPlay(self) end
    if not self.setToFinalAlpha then
        self.baseAlpha = {}
        for _, anim in ipairs(self.anims) do
            if anim.from then self.baseAlpha[anim.target] = anim.target:GetAlpha() end
        end
    end
    self:tick(0)
end

function Group:Pause()
    if not self.playing then return end
    self.playing, self.paused = false, true
    playingGroups[self] = nil
end

function Group:Stop()
    if not self.playing and not self.paused then return end
    self.playing, self.paused = false, false
    playingGroups[self] = nil
    if not self.setToFinalAlpha then self:restore() end
    for _, anim in ipairs(self.anims) do
        if anim.started and not anim.finished and anim.scripts.OnStop then anim.scripts.OnStop(anim) end
    end
    if self.scripts.OnStop then self.scripts.OnStop(self) end
end

function Group:tick(elapsed)
    self.t = self.t + elapsed
    local t = self.t
    for _, anim in ipairs(self.anims) do
        if not self.playing then return end -- a script stopped the group
        if not anim.started and t >= anim.startAt then
            anim.started = true
            if anim.scripts.OnPlay then anim.scripts.OnPlay(anim) end
        end
        if anim.started and not anim.finished then
            local p = anim.duration > 0 and (t - anim.startAt) / anim.duration or 1
            if p >= 1 then
                anim:apply(1)
                anim.finished = true
                if anim.scripts.OnFinished then anim.scripts.OnFinished(anim) end
            else
                anim:apply(p)
            end
        end
    end
    if self.playing and t >= self.total then
        if self.looping then
            for _, anim in ipairs(self.anims) do anim.started, anim.finished = false, false end
            self.t = self.total > 0 and t % self.total or 0
        else
            self.playing = false
            playingGroups[self] = nil
            if not self.setToFinalAlpha then self:restore() end
            if self.scripts.OnFinished then self.scripts.OnFinished(self) end
        end
    end
end

local tickList = {}
animFrame:SetScript("OnUpdate", function(self, elapsed)
    -- snapshot: scripts may start or stop other groups while ticking
    local n = 0
    for group in pairs(playingGroups) do
        n = n + 1
        tickList[n] = group
    end
    for i = 1, n do
        local group = tickList[i]
        tickList[i] = nil
        if group.playing then group:tick(elapsed) end
    end
    if next(playingGroups) == nil then self:Hide() end
end)

------------------------------------------------------------------------------------------------
-- attached last: before this, env.X = ... must stay in env and never reach the real _G
------------------------------------------------------------------------------------------------
setmetatable(env, {
    __index = function(_, k)
        if hidden[k] then return nil end
        return _G[k]
    end,
    __newindex = _G,
})
