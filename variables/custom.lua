local AddonName,SAO=...
setfenv(1,SAO.Env)
local Module="custom"
local EnumComboPoints=Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
local HASH_CUSTOM_ACTIVATED=0x20000000
local HASH_CUSTOM_DEACTIVATED=0x40000000
local HASH_CUSTOM_MASK=0x60000000
SAO.Variable:register({
order=99,
core="Custom",
trigger={
flag=SAO.TRIGGER_CUSTOM,
name="custom",
},
hash={
mask=HASH_CUSTOM_MASK,
key="custom_activated",
setterFunc=function(self,customActivated)
if type(customActivated)~='boolean' then
SAO:Warn(Module, "Invalid CustomActivated flag "..tostring(customActivated))
else
local maskedHash=customActivated and HASH_CUSTOM_ACTIVATED or HASH_CUSTOM_DEACTIVATED
self:setMaskedHash(maskedHash,HASH_CUSTOM_MASK)
end
end,
getterFunc=function(self)
local maskedHash=self:getMaskedHash(HASH_CUSTOM_MASK)
if maskedHash==nil then return nil; end
return maskedHash==HASH_CUSTOM_ACTIVATED
end,
toAnyFunc=nil,
toValue=function(hash)
local customActivated=hash:getCustom()
return customActivated and "yes" or "no"
end,
fromValue=function(hash,value)
if value=="yes" then
hash:setCustom(true)
return true
elseif value=="no" then
hash:setCustom(false)
return true
else
return nil
end
end,
getHumanReadableKeyValue=function(hash)
return nil
end,
optionIndexer=function(hash)
return hash:getCustom() and 0 or -1
end,
},
bucket={
impossibleValue=nil,
fetchAndSet=function(bucket)
if not bucket
or not bucket.custom
or type(bucket.custom.isActivated)~='function'
or type(bucket.custom.state)~='table'
then
bucket:setCustom(nil)
return
end
local isActivated=bucket.custom.isActivated(bucket,bucket.custom.state)
if isActivated==nil then
bucket:setCustom(nil)
else
bucket:setCustom(isActivated)
end
end,
},
event={
isRequired=false,
names={},
unitNames=nil,
},
condition={
noeVar="custom",
hreVar="customActivated",
noeDefault=true,
description="custom activation flag",
checker=function(value) return type(value)=='boolean' end,
noeToHash=function(value) return value end,
},
import={
noeTrigger="custom",
hreTrigger="useCustom",
dependency={
name="custom",
expectedType="table",
default=function(effect) return nil end,
prepareBucket=function(bucket,value)
if type(value)=='table' and value.isActivated and value.events then
local frame=CreateFrame("Frame")
local custom={
isActivated=value.isActivated,
events=value.events,
frame=frame,
state={},
}
local eventFunctions={}
for eventName,eventFunc in pairs(custom.events)do
if type(eventName)=='string' then
frame:RegisterEvent(eventName)
eventFunctions[eventName]=eventFunc
elseif type(eventName)=='table' and type(eventName[1])=='string' and eventName[1]:upper():match("^UNIT_")then
local realEventName=eventName[1]
if type(frame.RegisterUnitEvent)=='function' then
frame:RegisterUnitEvent(realEventName,unpack(eventName,2))
eventFunctions[realEventName]=eventFunc
else
frame:RegisterEvent(realEventName)
eventFunctions[realEventName]=function(bucket,state,unitID,...)
for i=2,#eventName do
if unitID==eventName[i] then
eventFunc(bucket,state,unitID,...)
return
end
end
end
end
end
end
frame:SetScript("OnEvent",function(self,event,...)
local eventFunc=eventFunctions[event]
eventFunc(bucket,custom.state,...)
end)
bucket.custom=custom
else
SAO:Warn(Module, "Invalid custom dependency value "..tostring(value))
end
end,
},
classes={
force="custom",
ignore=nil,
},
},
macro={
getCondition=nil,
},
})
SAO.VariableHelpers.custom={
createPropForTargetableEnemy=function()
return {
isActivated=function(bucket,state)
state.canAttack=UnitCanAttack("player", "target")
if not canaccessvalue(state.canAttack)then
state.canAttack=true
end
state.isAlive=not UnitIsDead("target")
if not canaccessvalue(state.isAlive)then
state.isAlive=true
end
return state.canAttack and state.isAlive
end,
events={
["PLAYER_TARGET_CHANGED"]=function(bucket,state)
local isActivated=bucket.custom.isActivated(bucket,state)
bucket:setCustom(isActivated)
end,
[{"UNIT_HEALTH", "target"}]=function(bucket,state,unitID)
if canaccessvalue(UnitIsDead("target")) and UnitIsDead("target")then
state.isAlive=false
bucket:setCustom(false)
end
end,
[{"UNIT_FACTION", "target"}]=function(bucket,state,unitID)
state.canAttack=UnitCanAttack("player", "target")
if not canaccessvalue(state.canAttack)then
state.canAttack=true
end
bucket:setCustom(state.canAttack and state.isAlive)
end,
},
}
end,
createPropForExorcim=function()
return {
isActivated=function(bucket,state)
state.canAttack=UnitCanAttack("player", "target")
if not canaccessvalue(state.canAttack)then
state.canAttack=true
end
local creatureType=select(2,UnitCreatureType("target"))
if canaccessvalue(creatureType)then
state.isDemonOrUndead=creatureType==3 or creatureType==6
else
state.isDemonOrUndead=false
end
state.isAlive=not UnitIsDead("target")
if not canaccessvalue(state.isAlive)then
state.isAlive=true
end
return state.canAttack and state.isDemonOrUndead and state.isAlive
end,
events={
["PLAYER_TARGET_CHANGED"]=function(bucket,state)
local isActivated=bucket.custom.isActivated(bucket,state)
bucket:setCustom(isActivated)
end,
[{"UNIT_HEALTH", "target"}]=function(bucket,state,unitID)
if canaccessvalue(UnitIsDead("target")) and UnitIsDead("target")then
state.isAlive=false
bucket:setCustom(false)
end
end,
[{"UNIT_FACTION", "target"}]=function(bucket,state,unitID)
state.canAttack=UnitCanAttack("player", "target")
if not canaccessvalue(state.canAttack)then
state.canAttack=true
end
bucket:setCustom(state.canAttack and state.isDemonOrUndead and state.isAlive)
end,
},
}
end,
createPropForPlayerParry=function(counterSpellIDs,maxDuration)
return {
isActivated=function(bucket,state)
return state.parried==true
end,
events={
[{"UNIT_COMBAT", "player"}]=function(bucket,state,unitTarget,action)
if issecretvalue and (issecretvalue(unitTarget) or issecretvalue(action))then
return
end
if action=="PARRY" then
SAO:Debug(Module, "Parry-counter triggered by parry")
if state.parryTimer then
state.parryTimer:Cancel()
end
state.parried=true
bucket:setCustom(true)
state.parryTimer=C_Timer.NewTimer(maxDuration,function()
state.parried=false
bucket:setCustom(false)
end)
end
end,
[{"UNIT_SPELLCAST_SENT", "player"}]=function(bucket,state,unitTarget,target,castGUID,spellID)
if issecretvalue and (issecretvalue(unitTarget) or issecretvalue(spellID))then
return
end
if counterSpellIDs[spellID] then
SAO:Debug(Module, "Parry-counter reset due to spell cast")
if state.parryTimer then
state.parryTimer:Cancel()
end
state.parried=false
bucket:setCustom(false)
end
end,
["PLAYER_DEAD"]=function(bucket,state)
SAO:Debug(Module, "Parry-counter reset due to player death")
if state.parryTimer then
state.parryTimer:Cancel()
end
state.parried=false
bucket:setCustom(false)
end,
},
}
end,
createPropForOverpower=function(overpowerSpellIDs,maxDuration)
return {
isActivated=function(bucket,state)
return state.overpowered==true
end,
events={
[{"UNIT_POWER_UPDATE", "player"}]=function(bucket,state,unitTarget,powerType)
if issecretvalue and (issecretvalue(unitTarget) or issecretvalue(powerType))then
return
end
if powerType~="COMBO_POINTS" then
return
end
local cp=UnitPower("player",EnumComboPoints)
local nbComboPoints
if canaccessvalue(cp) and type(cp)=='number' then
nbComboPoints=cp
else
nbComboPoints=state.nbComboPoints or 0
end
local previousComboPoints=state.nbComboPoints or 0
if nbComboPoints==previousComboPoints then
return
end
local hasWonComboPoints=nbComboPoints > previousComboPoints
local hasResetComboPoints=nbComboPoints==0 and previousComboPoints~=0
state.nbComboPoints=nbComboPoints
if hasWonComboPoints then
SAO:Debug(Module, "Combo points increased,meaning Overpower is available")
if state.overpowerTimer then
state.overpowerTimer:Cancel()
end
state.overpowered=true
bucket:setCustom(true)
state.overpowerTimer=C_Timer.NewTimer(maxDuration,function()
state.overpowered=false
bucket:setCustom(false)
end)
return
end
if hasResetComboPoints then
SAO:Debug(Module, "Combo points dropped to 0,Overpower no longer available")
if state.overpowerTimer then
state.overpowerTimer:Cancel()
end
state.overpowered=false
bucket:setCustom(false)
end
end,
["PLAYER_DEAD"]=function(bucket,state)
SAO:Debug(Module, "Overpower reset due to player death")
if state.overpowerTimer then
state.overpowerTimer:Cancel()
end
state.nbComboPoints=0
state.overpowered=false
bucket:setCustom(false)
end,
},
}
end,
}
