local AddonName, SAO = ...
setfenv(1, SAO.Env)

-- The options window, built with AceConfig like the other Skom's addons:
-- General, Spell alerts (one line per effect of your class), About. /sao or /spo opens it; it is also under Interface > AddOns.

local APP = "SkomsProcsOverlay"
local TITLE = "Skom's Procs Overlay"
local Registry = LibStub("AceConfigRegistry-3.0")
local Dialog = LibStub("AceConfigDialog-3.0")

local function DB() return SkomsProcsOverlayDB end
local function Notify() Registry:NotifyChange(APP) end

------------------------------------------------------------------------------------------------
-- test: three overlays around the character for as long as the test is on
------------------------------------------------------------------------------------------------
local test = { ids = { 42, 43, 44 } }
local function StopTest()
    if not test.running then return end
    test.running = false
    test.ticker:Cancel()
    for _, id in ipairs(test.ids) do SAO:DeactivateOverlay(id) end
    SpellActivationOverlayFrame_SetForceAlpha1(false)
end
local function StartTest()
    if test.running then return end
    test.running = true
    local endTime = GetTime() + 5
    local extra = { strata = "DIALOG", level = 8999 }
    SAO:ActivateOverlay(0, 42, SAO.TexName["imp_empowerment"], "Left + Right (Flipped)", 1, 255, 255, 255, 255, false, nil, endTime, false, extra)
    SAO:ActivateOverlay(0, 43, SAO.TexName["genericarc_02"], "Left + Right (Flipped)", 1, 255, 255, 255, 255, false, nil, endTime, false,
        { strata = "DIALOG", level = 8999, outer = 1 })
    SAO:ActivateOverlay(0, 44, SAO.TexName["brain_freeze"], "Top", 1, 255, 255, 255, 255, false, nil, endTime, false, extra)
    test.ticker = C_Timer.NewTicker(4.9, function()
        for _, id in ipairs(test.ids) do SAO:RefreshOverlayTimer(id, GetTime() + 5) end
    end)
    SpellActivationOverlayFrame_SetForceAlpha1(true)
end

------------------------------------------------------------------------------------------------
-- one effect of the class: a checkbox, its variant (texture or stacks) when it has some, and a preview
------------------------------------------------------------------------------------------------
-- the option builders write their label on a checkbox: this stand-in catches the text
local labelCatcher = {
    Text = { SetText = function(self, text) self.text = text end, SetTextColor = function() end },
    IsEnabled = function() return true end,
    GetChecked = function() return true end,
}
local function EntryLabel(entry)
    labelCatcher.Text.text = nil
    entry.applyText(labelCatcher)
    local text = labelCatcher.Text.text or tostring(entry.auraID)
    return (text:gsub("^%s+", ""))
end

local function EntryValue(entry)
    return DB().classes[entry.classFile][entry.optionType][entry.auraID][entry.id]
end

local function Refresh(entry)
    local bucket = SAO:GetBucketBySpellID(entry.auraID)
    if bucket then
        bucket:reset()
        bucket.trigger:manualCheckAll()
        bucket:checkOption()
    end
end

local function SetEntryValue(entry, value)
    DB().classes[entry.classFile][entry.optionType][entry.auraID][entry.id] = value
    Refresh(entry)
end

local previewing
local function Preview(entry)
    if previewing then
        previewing.entry.test(false)
        previewing.timer:Cancel()
    end
    entry.test(true, labelCatcher, nil)
    previewing = { entry = entry }
    previewing.timer = C_Timer.NewTimer(3, function()
        entry.test(false)
        previewing = nil
    end)
end

local function AddEntries(group, optionType, isOff)
    local args = group.args
    for i, entry in ipairs(SAO.OptionEntries[optionType]) do
        local key = "e" .. i
        local values
        if entry.subValues then
            values = {}
            for _, v in ipairs(entry.subValues) do values[v.value] = v.text end
        end
        args[key] = {
            type = "toggle", order = i * 10, width = entry.subValues and "double" or (entry.test and 2.5 or "full"),
            name = function() return EntryLabel(entry) end,
            desc = entry.tooltip,
            disabled = isOff,
            get = function() return not not EntryValue(entry) end,
            set = function(_, on)
                if on and entry.subValues then
                    SetEntryValue(entry, entry.lastVariant or entry.subValues[1].value)
                else
                    SetEntryValue(entry, on)
                end
            end,
        }
        if values then
            args[key .. "v"] = {
                type = "select", order = i * 10 + 1, width = "normal", name = "", values = values,
                disabled = function() return isOff() or not EntryValue(entry) end,
                get = function()
                    local v = EntryValue(entry)
                    return values[v] and v or entry.lastVariant or entry.subValues[1].value
                end,
                set = function(_, v)
                    entry.lastVariant = v
                    SetEntryValue(entry, v)
                end,
            }
        end
        if entry.test then
            args[key .. "t"] = {
                type = "execute", order = i * 10 + 2, width = "half", name = "Preview",
                desc = "Shows this alert for 3 seconds.",
                -- a variant's texture comes from the saved value, which is false while unticked
                disabled = function() return isOff() or (entry.subValues and not EntryValue(entry)) end,
                func = function() Preview(entry) end,
            }
        end
    end
    if #SAO.OptionEntries[optionType] == 0 then
        args.none = { type = "description", order = 1, fontSize = "medium",
            name = "Nothing for your class here." }
    end
end

------------------------------------------------------------------------------------------------
-- the window
------------------------------------------------------------------------------------------------
local function alertsOff() return not DB().alert.enabled end

local function ResetToDefaults()
    StopTest()
    local db = DB()
    db.alert.opacity, db.alert.enabled, db.alert.scale, db.alert.offset = 1, true, 1, 0
    db.alert.countdown.visual, db.alert.countdown.text, db.alert.sound = 1, 0, 0
    local classFile = SAO.CurrentClass and SAO.CurrentClass.Intrinsics[2]
    if classFile and SAO.defaults.classes[classFile] then
        db.classes[classFile] = CopyTable(SAO.defaults.classes[classFile])
        for _, entry in ipairs(SAO.OptionEntries.alert) do
            -- options without a default are on
            local t = db.classes[classFile].alert or {}
            db.classes[classFile].alert = t
            t[entry.auraID] = t[entry.auraID] or {}
            if t[entry.auraID][entry.id] == nil then t[entry.auraID][entry.id] = true end
        end
    end
    SAO:ApplyAllVariables()
    SAO:ApplySpellAlertOpacity(true)
    Notify()
end

local options = {
    type = "group", name = TITLE, childGroups = "tab",
    args = {
        general = {
            type = "group", order = 1, name = "General",
            args = {
                off = {
                    type = "description", order = 0, fontSize = "medium",
                    hidden = function() return not SAO.Shutdown:GetCategory() end,
                    name = function()
                        local c = SAO.Shutdown:GetCategory()
                        return "|cffff5555" .. ADDON_DISABLED .. "|r" .. (c and c.Reason and (" (" .. c.Reason .. ")") or "") .. "\n"
                    end,
                },
                offToggle = {
                    type = "toggle", order = 0.5, width = "full",
                    hidden = function()
                        local c = SAO.Shutdown:GetCategory()
                        return not (c and c.DisableCondition and (c.DisableCondition.ShowIf == nil or c.DisableCondition.ShowIf()))
                    end,
                    name = function()
                        local c = SAO.Shutdown:GetCategory()
                        return c and c.DisableCondition and c.DisableCondition.Text or ""
                    end,
                    get = function() return SAO.Shutdown:IsAddonDisabled() end,
                    set = function(_, v) SAO.Shutdown:GetCategory().DisableCondition.OnValueChanged(nil, v); StopTest() end,
                },
                alertHeader = { type = "header", order = 10, name = "Spell alerts" },
                alertDesc = {
                    type = "description", order = 11,
                    name = "Big textures around your character when a proc or a buff is ready (Hot Streak, Sudden Death, Art of War ...).",
                },
                alertEnabled = {
                    type = "toggle", order = 12, name = "Show spell alerts",
                    get = function() return DB().alert.enabled end,
                    set = function(_, v)
                        local db = DB()
                        db.alert.enabled = v
                        if v and db.alert.opacity <= 0 then db.alert.opacity = 1 end
                        if not v then StopTest() end
                        SAO:ApplySpellAlertOpacity(true)
                    end,
                },
                test = {
                    type = "execute", order = 13, name = function() return test.running and "Stop the test" or "Test" end,
                    desc = "Shows sample alerts until you click again, to place and size them.",
                    disabled = alertsOff,
                    func = function() if test.running then StopTest() else StartTest() end end,
                },
                opacity = {
                    type = "range", order = 14, name = "Opacity", min = 0.25, max = 1, step = 0.05, isPercent = true,
                    disabled = alertsOff,
                    get = function() return math.max(0.25, DB().alert.opacity) end,
                    set = function(_, v) DB().alert.opacity = v; SAO:ApplySpellAlertOpacity(false) end,
                },
                scale = {
                    type = "range", order = 15, name = "Size", min = 0.25, max = 2.5, step = 0.05, isPercent = true,
                    disabled = alertsOff,
                    get = function() return DB().alert.scale end,
                    set = function(_, v) DB().alert.scale = v; SAO:ApplySpellAlertGeometry() end,
                },
                offset = {
                    type = "range", order = 16, name = "Distance from the character", min = -200, max = 400, step = 20,
                    disabled = alertsOff,
                    get = function() return DB().alert.offset end,
                    set = function(_, v) DB().alert.offset = v; SAO:ApplySpellAlertGeometry() end,
                },
                visualCountdown = {
                    type = "toggle", order = 16.5, name = "Visual countdown",
                    desc = "The alert greys out as its time runs out (buff time, or the 5 sec Overpower and Revenge window).",
                    disabled = alertsOff,
                    get = function() return DB().alert.countdown.visual ~= 0 end,
                    set = function(_, v) DB().alert.countdown.visual = v and 1 or 0; SAO:ApplySpellAlertTimer() end,
                },
                stanceColor = {
                    type = "toggle", order = 16.6, name = "Wrong stance color",
                    desc = "Warrior alerts turn blue and grey when you are not in a stance that can use the spell.",
                    disabled = alertsOff,
                    get = function() return DB().alert.stanceColor ~= false end,
                    set = function(_, v)
                        DB().alert.stanceColor = v
                        local c = SAO.Class[select(2, UnitClass("player"))]
                        if c and c.UPDATE_SHAPESHIFT_FORM then c.UPDATE_SHAPESHIFT_FORM(SAO) end -- recolor the alerts up now
                    end,
                },
                countdown = {
                    type = "range", order = 17, name = "Countdown text size", desc = "Seconds left, written on the alert. 0 hides it.",
                    min = 0, max = 7, step = 0.1,
                    disabled = alertsOff,
                    get = function() return DB().alert.countdown.text end,
                    set = function(_, v) DB().alert.countdown.text = v; SAO:ApplySpellAlertTimer() end,
                },
                sound = {
                    type = "toggle", order = 18, name = "Sound", desc = "Plays the spell alert sound when an alert shows up.",
                    disabled = alertsOff,
                    get = function() return DB().alert.sound ~= 0 end,
                    set = function(_, v) DB().alert.sound = v and 1 or 0; SAO:ApplySpellAlertSound() end,
                },
                glowNote = {
                    type = "description", order = 30, fontSize = "medium",
                    name = "\n|cffffd100Glowing action buttons|r are done by |cff33ff99Skom's|r Proc Glow.\n",
                },
                advancedHeader = { type = "header", order = 50, name = "Advanced" },
                responsive = {
                    type = "toggle", order = 51, width = "full", name = function() return SAO:responsiveMode() end,
                    get = function() return DB().responsiveMode == true end,
                    set = function(_, v) DB().responsiveMode = v end,
                },
                debug = {
                    type = "toggle", order = 52, width = "full", name = function() return SAO:optionDebugToChatbox() end,
                    get = function() return DB().debug == true end,
                    set = function(_, v) DB().debug = v end,
                },
                defaults = {
                    type = "execute", order = 60, name = "Reset to defaults",
                    desc = "Puts every setting and every option of your class back to its default.",
                    confirm = true, confirmText = "Reset every setting of Skom's Procs Overlay?",
                    func = ResetToDefaults,
                },
            },
        },
        alerts = {
            type = "group", order = 2, name = "Spell alerts",
            args = {
                desc = { type = "description", order = 0, name = "The alerts of your class. Untick one to stop it; Preview shows it for 3 seconds.\n" },
            },
        },
    },
}

------------------------------------------------------------------------------------------------
-- the class options exist once the effects are registered (after the loading screen)
------------------------------------------------------------------------------------------------
local classOptionsBuilt = false
local function BuildClassOptions()
    if classOptionsBuilt or not SAO:AreEffectsInitialized() then return end
    classOptionsBuilt = true
    for _, classDef in ipairs({ SAO.CurrentClass, SAO.SharedClass }) do
        if classDef and type(classDef.LoadOptions) == "function" then
            classDef.LoadOptions(SAO)
        end
    end
    SAO:AddEffectOptions()
    AddEntries(options.args.alerts, "alert", alertsOff)
    Notify()
end

local builder = CreateFrame("Frame")
builder:RegisterEvent("PLAYER_ENTERING_WORLD")
builder:SetScript("OnEvent", function(self)
    -- the main frame registers the effects on this same event: wait one frame
    C_Timer.After(0, function()
        BuildClassOptions()
        if classOptionsBuilt then self:UnregisterEvent("PLAYER_ENTERING_WORLD") end
    end)
end)

-- db.lua calls this once the saved variables are loaded
SAO.OptionsPanel = {
    Init = function()
        if SAO.OptionsPanel.frame then return end
        if SAO.AboutGroup then options.args.about = SAO.AboutGroup(99) end
        LibStub("AceConfig-3.0"):RegisterOptionsTable(APP, options)
        SAO.OptionsPanel.frame = Dialog:AddToBlizOptions(APP, TITLE)
        SAO.OptionsPanel.frame:HookScript("OnShow", BuildClassOptions)
        SAO.OptionsPanel.frame:HookScript("OnHide", StopTest)
    end,
    IsVisible = function() return Dialog.OpenFrames[APP] ~= nil end,
}

local function Toggle()
    BuildClassOptions()
    if Dialog.OpenFrames[APP] then
        StopTest()
        Dialog:Close(APP)
    else
        if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then InterfaceOptionsFrame:Hide() end
        Dialog:SetDefaultSize(APP, 680, 560)
        Dialog:Open(APP)
    end
end

SLASH_SAO1 = "/sao"
SLASH_SAO2 = "/spo"
SlashCmdList.SAO = function(msg)
    msg = strlower(strtrim(msg or ""))
    if msg == "test" then
        if test.running then StopTest() else StartTest() end
    else
        Toggle()
    end
end
