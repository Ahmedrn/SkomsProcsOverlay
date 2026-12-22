local AddonName,SAO=...
setfenv(1,SAO.Env)
local Module="trigger"
SAO.TRIGGER_AURA=0x0001
SAO.TRIGGER_ACTION_USABLE=0x0002
SAO.TRIGGER_TALENT=0x0004
SAO.TRIGGER_HOLY_POWER=0x0008
SAO.TRIGGER_EXECUTE=0x0010
SAO.TRIGGER_NATIVE_SAO=0x0020
SAO.TRIGGER_STANCE=0x0040
SAO.TRIGGER_ITEM_SET=0x0080
SAO.TRIGGER_CUSTOM=0x8000
SAO.TriggerNames={}
SAO.TriggerFlags={}
SAO.TriggerManualChecks={}
SAO.RegisteredBucketsByTrigger={}
function SAO:GetBucketsByTrigger(flag)
local buckets=SAO.RegisteredBucketsByTrigger[flag]
if not buckets then
SAO:Error(Module, "Cannot get buckets for trigger "..tostring(flag))
end
return buckets
end
local function getTriggerName(flag)
return tostring(SAO.TriggerNames[flag] or flag)
end
SAO.Trigger={
new=function(self,parent)
local trigger={
parent=parent,
required=0,
informed=0,
}
self.__index=nil
setmetatable(trigger,self)
self.__index=self
return trigger
end,
require=function(self,flag)
local name=SAO.TriggerNames[flag]
if not name then
SAO:Error(Module, "Unknown trigger "..tostring(flag))
return
end
if bit.band(self.required,flag)==0 then
tinsert(SAO.RegisteredBucketsByTrigger[flag],self.parent)
else
SAO:Warn(Module, "Requiring several times the same trigger "..tostring(name).." for "..self.parent.description)
end
self.required=bit.bor(self.required,flag)
end,
reactsWith=function(self,flag)
return bit.band(self.required,flag)~=0
end,
isFullyInformed=function(self)
return self.required~=0 and self.informed==self.required
end,
isFullyInformedExcept=function(self,flag)
return self.required~=0 and bit.band(self.informed,bit.bnot(flag))==bit.band(self.required,bit.bnot(flag))
end,
inform=function(self,flag)
if bit.bor(self.required,flag)~=self.required then
SAO:Error(Module, "Informing unsupported trigger "..getTriggerName(flag).." for "..self.parent.description)
return
end
if bit.band(self.informed,flag)==flag then
return
end
self.informed=bit.bor(self.informed,flag)
end,
uninform=function(self,flag)
if bit.band(self.required,flag)~=self.required then
return
end
if bit.band(self.informed,flag)==0 then
SAO:Debug(Module, "De-informing unactive trigger "..getTriggerName(flag).." for "..self.parent.description)
return
end
self.informed=bit.band(self.informed,bit.bnot(flag))
end,
manualCheck=function(self,flags)
if bit.band(self.required,flags)==0 then
SAO:Warn(Module, "Checking manually a trigger "..tostring(flags).." which does not meet requirements of "..self.parent.description)
return
end
if bit.bor(self.required,flags)~=self.required then
SAO:Warn(Module, "Checking manually a trigger "..tostring(flags).." which is not completely wanted by "..self.parent.description)
end
for flag,name in pairs(SAO.TriggerNames)do
if bit.band(flag,flags)~=0 then
self.informed=bit.band(self.informed,bit.bnot(flag))
end
end
for flag,name in pairs(SAO.TriggerNames)do
if bit.band(flag,flags)~=0 and self:reactsWith(flag)then
SAO.TriggerManualChecks[flag](self.parent)
self.informed=bit.bor(self.informed,flag)
end
end
self.parent:applyHash()
end,
manualCheckAll=function(self)
if self.required==0 then
SAO:Debug(Module, "Checking manually all triggers which require nothing for "..self.parent.description)
return
end
self.informed=0
for flag,name in pairs(SAO.TriggerNames)do
if self:reactsWith(flag)then
SAO.TriggerManualChecks[flag](self.parent)
self.informed=bit.bor(self.informed,flag)
end
end
self.parent:applyHash()
end,
}
