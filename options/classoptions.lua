local AddonName,SAO=...
setfenv(1,SAO.Env)
local OptionLinks={}
local function createOptionFor(classFile,optionType,auraID,id)
local default=true
if (SAO.defaults.classes[classFile] and SAO.defaults.classes[classFile][optionType] and SAO.defaults.classes[classFile][optionType][auraID])then
default=SAO.defaults.classes[classFile][optionType][auraID][id]
end
if (not SkomsProcsOverlayDB.classes)then
SkomsProcsOverlayDB.classes={[classFile]={[optionType]={[auraID]={[id]=default}}}}
elseif (not SkomsProcsOverlayDB.classes[classFile])then
SkomsProcsOverlayDB.classes[classFile]={[optionType]={[auraID]={[id]=default}}}
elseif (not SkomsProcsOverlayDB.classes[classFile][optionType])then
SkomsProcsOverlayDB.classes[classFile][optionType]={[auraID]={[id]=default}}
elseif (not SkomsProcsOverlayDB.classes[classFile][optionType][auraID])then
SkomsProcsOverlayDB.classes[classFile][optionType][auraID]={[id]=default}
elseif (type (SkomsProcsOverlayDB.classes[classFile][optionType][auraID][id])=="nil")then
SkomsProcsOverlayDB.classes[classFile][optionType][auraID][id]=default
end
end
-- Skom's Procs Overlay: the options are listed in an AceConfig window (options/panel.lua);
-- each class option is collected here as an entry instead of a checkbox on a hand-made panel.
SAO.OptionEntries={alert={}}
function SAO.AddOption(self,optionType,auraID,id,subValues,applyTextFunc,testFunc,firstAnchor,infoTooltip)
local classFile=self.CurrentClass.Intrinsics[2]
createOptionFor(classFile,optionType,auraID,id)
tinsert(self.OptionEntries[optionType],{
optionType=optionType,
classFile=classFile,
auraID=auraID,
id=id,
subValues=type(subValues)=='table' and #subValues > 0 and subValues or nil,
applyText=applyTextFunc,
test=testFunc,
tooltip=infoTooltip and infoTooltip.text or nil,
})
end
function SAO:AddOptionLink(optionType,srcAuraID,dstAuraID)
if (not OptionLinks)then
OptionLinks={[optionType]={[dstAuraID]=srcAuraID}}
elseif (not OptionLinks[optionType])then
OptionLinks[optionType]={[dstAuraID]=srcAuraID}
else
OptionLinks[optionType][dstAuraID]=srcAuraID
end
end
function SAO:GetOptionsForAura(optionType,auraID)
if (self.CurrentClass)then
local classFile=self.CurrentClass.Intrinsics[2]
local classOptions=SkomsProcsOverlayDB and SkomsProcsOverlayDB.classes and SkomsProcsOverlayDB.classes[classFile]
if (classOptions and classOptions[optionType])then
if (OptionLinks and OptionLinks[optionType] and OptionLinks[optionType][auraID])then
return classOptions[optionType][OptionLinks[optionType][auraID]]
else
return classOptions[optionType][auraID]
end
end
end
end
