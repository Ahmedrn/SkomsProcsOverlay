local AddonName,SAO=...
setfenv(1,SAO.Env)
local Module="actionusable"
local IsUsableSpell=C_Spell and C_Spell.IsSpellUsable or IsUsableSpell
local HASH_ACTION_USABLE_NO=0x10
local HASH_ACTION_USABLE_YES=0x20
local HASH_ACTION_USABLE_MASK=0x30
local ActionRetryTimers={}
SAO.Variable:register({
order=2,
core="ActionUsable",
trigger={
flag=SAO.TRIGGER_ACTION_USABLE,
name="action",
},
hash={
mask=HASH_ACTION_USABLE_MASK,
key="action",
setterFunc=function(self,usable)
-- 3.3.5 APIs give 1/nil: accept any value, never warn
local maskedHash=usable and HASH_ACTION_USABLE_YES or HASH_ACTION_USABLE_NO
self:setMaskedHash(maskedHash,HASH_ACTION_USABLE_MASK)
end,
getterFunc=function(self)
local maskedHash=self:getMaskedHash(HASH_ACTION_USABLE_MASK)
if maskedHash==nil then return nil; end
return maskedHash==HASH_ACTION_USABLE_YES
end,
toAnyFunc=nil,
toValue=function(hash)
local actionUsable=hash:getActionUsable()
return actionUsable and "usable" or "not_usable"
end,
fromValue=function(hash,value)
if value=="usable" then
hash:setActionUsable(true)
return true
elseif value=="not_usable" then
hash:setActionUsable(false)
return true
else
return nil
end
end,
getHumanReadableKeyValue=function(hash)
return nil
end,
optionIndexer=function(hash)
return hash:getActionUsable() and 0 or -1
end,
},
bucket={
impossibleValue=nil,
fetchAndSet=function(bucket)
local spellID=bucket.actionSpellID
if not SAO:IsSpellLearned(spellID)then
bucket:setActionUsable(false)
return
end
local start,duration,isOnCD,isOnGCD=SAO:GetSpellCooldown(spellID)
if type(start)~="number" then
bucket:setActionUsable(false)
return
end
local isActionUsable,notEnoughPower=IsUsableSpell(spellID)
local costsMana=false
for _,spellCost in ipairs(SAO:GetSpellPowerCost(spellID) or {})do
if spellCost.name=="MANA" then
costsMana=true
break
end
end
local isActionOnCD=isOnCD and not isOnGCD
-- 3.3.5 returns 1/nil, not booleans
local usable=not isActionOnCD and (isActionUsable or (notEnoughPower and not costsMana)) and true or false
if isActionUsable and isActionOnCD then
local endTime
if canaccessvalue(start) and canaccessvalue(duration)then
endTime=start + duration
elseif SAO:IsResponsiveMode()then
endTime=GetTime() + 0.1
else
endTime=GetTime() + 0.5
end
if (not ActionRetryTimers[spellID] or ActionRetryTimers[spellID].endTime~=endTime)then
if (ActionRetryTimers[spellID])then
ActionRetryTimers[spellID]:Cancel()
end
local remainingTime=endTime-GetTime()
local delta=0.05
local retryFunc=function()
bucket.trigger:manualCheck(SAO.TRIGGER_ACTION_USABLE)
end
ActionRetryTimers[spellID]=C_Timer.NewTimer(remainingTime+delta,retryFunc)
ActionRetryTimers[spellID].endTime=endTime
end
end
bucket:setActionUsable(usable)
end,
},
event={
isRequired=true,
names={"PLAYER_ENTERING_WORLD", "SPELL_UPDATE_USABLE"},
unitNames=nil,
PLAYER_ENTERING_WORLD=function()
C_Timer.NewTimer(1,function()
SAO:CheckManuallyAllBuckets(SAO.TRIGGER_ACTION_USABLE)
end)
end,
SPELL_UPDATE_USABLE=function()
SAO:CheckManuallyAllBuckets(SAO.TRIGGER_ACTION_USABLE)
end,
},
condition={
noeVar="action",
hreVar="actionUsable",
noeDefault=true,
description="action usable flag",
checker=function(value) return type(value)=='boolean' end,
noeToHash=function(value) return value end,
},
import={
noeTrigger="action",
hreTrigger="actionUsable",
dependency={
name="action",
expectedType="number",
default=function(effect) return effect.spellID end,
prepareBucket=function(bucket,value)
bucket.actionSpellID=value
if not SAO:DoesSpellExist(value)then
SAO:Debug(Module,bucket.description.." requires action usable with spell "..value..", ".."but the spell does not exist")
end
end,
},
classes={
force="counter",
ignore=nil,
},
},
macro={
getCondition=nil,
},
})
