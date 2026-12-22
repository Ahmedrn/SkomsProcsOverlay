local AddonName,SAO=...
setfenv(1,SAO.Env)
local Module="warrior"
local CombatLogGetCurrentEventInfo=CombatLogGetCurrentEventInfo
local GetShapeshiftForm=GetShapeshiftForm
local UnitCanAttack=UnitCanAttack
local UnitGUID=UnitGUID
local UnitHealth=UnitHealth
local UnitHealthMax=UnitHealthMax
local WARRIOR_STANCE_BATTLE=SAO.IsRetail() and 386164 or 2457
local WARRIOR_STANCE_DEFENSIVE=SAO.IsRetail() and 386208 or 71
local WARRIOR_STANCE_BERSERKER=SAO.IsRetail() and 386196 or 2458
local compatibleWithCustomHandlers=not SAO.IsMoP() and not SAO.IsRetail() and not SAO.IsForever()
local cleave=845
local colossusSmash=86346
local execute=SAO.IsRetail() and 163201 or 5308
local heroicStrike=78
local impendingVictory=103840
local overpower=7384
local ragingBlow=85288
local ragingBlowSoD=402911
local revenge=6572
local shieldSlam=23922
local slam=1464
local victoryRush=(SAO.IsForever() or SAO.IsSoD()) and 402927 or 34428
local wildStrike=100130
local function easyAs123(option)
return option=="stance:1/2/3"
end
-- Skom's Procs Overlay: the Wrath helpers below also show a spell alert (blue in the wrong stance)
-- dodge, parry and Taste for Blood share this one alert (see GlowInterface.showOverlay)
local OVERPOWER_ALERT={texture="blood_surge",position="Right (CW)",stances={[1]=true},key=overpower + 1000000}
local GLYPH_OF_OVERPOWER=58386
local function hasGlyph(glyphSpellID)
for i=1,(GetNumGlyphSockets and GetNumGlyphSockets() or 6)do
local enabled,_,spellID=GetGlyphSocketInfo(i)
if enabled and spellID==glyphSpellID then return true end
end
return false
end
local OverpowerHandler={
initialized=false,
targetGuid=nil,
init=function(self,id,name)
SAO.GlowInterface:bind(self)
self:initVars(id,name,true,5,{
SAO:StanceVariantValue({1}),
SAO:StanceVariantValue({1,2,3}),
},easyAs123)
self.overlay=OVERPOWER_ALERT
self.initialized=true
end,
dodge=function(self,guid)
self.targetGuid=guid
if UnitGUID("target")==guid then
self:glow()
end
end,
overpower=function(self)
self.targetGuid=nil
self:unglow()
end,
retarget=function(self,...)
if not self.targetGuid then return end
if self.glowing and UnitGUID("target")~=self.targetGuid then
self:unglow(true)
elseif not self.glowing and UnitGUID("target")==self.targetGuid then
self:glow(true)
end
end,
onTimeout=function(self)
self.targetGuid=nil
end,
cleu=function(self,...)
local timestamp,event,_,sourceGUID,sourceName,sourceFlags,sourceRaidFlags,destGUID,destName,destFlags,destRaidFlags=...
if sourceGUID~=UnitGUID("player")then return end
local miss=event=="SWING_MISSED" and select(12,...) or event=="SPELL_MISSED" and select(15,...)
if miss=="DODGE" or miss=="PARRY" and hasGlyph(GLYPH_OF_OVERPOWER) then
self:dodge(destGUID)
elseif event=="SPELL_CAST_SUCCESS" and select(13,...)==self.spellName then
self:overpower()
end
end,
}
local OPTFBHandler={
initialized=false,
buffID=nil,
hasBuff=nil,
init=function(self,id,name,buffID)
SAO.GlowInterface:bind(self)
self:initVars(id,name,2,nil,{
SAO:StanceVariantValue({1}),
SAO:StanceVariantValue({1,2,3}),
},function(option)
return option=="stance:1/2/3" or GetShapeshiftForm()==1
end)
self.buffID=buffID
self.overlay=OVERPOWER_ALERT
self.hasBuff=SAO:HasPlayerAuraBySpellID(self.buffID)
if self.hasBuff then
self:glow()
end
self.initialized=true
end,
cleu=function(self,...)
local _,event,_,_,_,_,_,destGUID=...
if destGUID~=UnitGUID("player")then return end
if (event:sub(0,11)~="SPELL_AURA_")then return end
local spellID,spellName=select(12,CombatLogGetCurrentEventInfo())
if (event=="SPELL_AURA_APPLIED" or event=="SPELL_AURA_REFRESH") and SAO:IsSpellIdentical(spellID,spellName,self.buffID)then
-- a refresh restarts the countdown of the shared Overpower alert
self.hasBuff=true
self:glow()
elseif event=="SPELL_AURA_REMOVED" and SAO:IsSpellIdentical(spellID,spellName,self.buffID)then
self.hasBuff=false
self:unglow()
end
end,
}
-- Sudden Death (Wrath): same buff tracking as Taste for Blood; Execute cannot be used in Defensive Stance
local SuddenDeathHandler={
initialized=false,
init=function(self,id,name,buffID)
SAO.GlowInterface:bind(self)
self:initVars(id,name,3)
self.buffID=buffID
self.overlay={texture="sudden_death",position="Top (CW)",stances={[1]=true,[3]=true}}
self.hasBuff=SAO:HasPlayerAuraBySpellID(self.buffID)
if self.hasBuff then
self:glow()
end
self.initialized=true
end,
cleu=OPTFBHandler.cleu,
}
local RevengeHandler={
initialized=false,
init=function(self,id,name)
SAO.GlowInterface:bind(self)
self:initVars(id,name,true,5,{
SAO:StanceVariantValue({2}),
SAO:StanceVariantValue({1,2,3}),
},easyAs123)
self.overlay={texture="sword_and_board",position="Left",stances={[2]=true}}
self.initialized=true
end,
dpb=function(self)
self:glow()
end,
revenge=function(self)
self:unglow()
end,
cleu=function(self,...)
local timestamp,event,_,sourceGUID,sourceName,sourceFlags,sourceRaidFlags,destGUID,destName,destFlags,destRaidFlags=...
local myGuid=UnitGUID("player")
if sourceGUID==myGuid then
if event=="SPELL_CAST_SUCCESS" and select(13,...)==self.spellName then
self:revenge()
end
end
if destGUID==myGuid then
if event:sub(0,6)=="SPELL_" then
local spellID=select(12,...)
if spellID==42463 or spellID==53739 then
return
end
end
if event=="SWING_MISSED" or event=="SPELL_MISSED" then
local missType
if event=="SWING_MISSED" then
missType=select(12,...)
elseif event=="SPELL_MISSED" then
missType=select(15,...)
end
if missType=="DODGE" or missType=="PARRY" or missType=="BLOCK" then
self:dpb()
end
elseif event=="SWING_DAMAGE" or event=="SPELL_DAMAGE" then
local blocked
if event=="SWING_DAMAGE" then
blocked=select(16,...)
elseif event=="SPELL_DAMAGE" then
blocked=select(19,...)
end
if blocked then
self:dpb()
end
end
end
end,
}
local ExecuteHandler={
initialized=false,
init=function(self,id,name)
SAO.GlowInterface:bind(self)
self:initVars(id,name,true,nil,{
SAO:StanceVariantValue({1,3}),
SAO:StanceVariantValue({1,2,3}),
},easyAs123)
self.initialized=true
end,
checkTargetHealth=function(self)
local canExecute=false
if UnitCanAttack("player", "target")then
local hp=UnitHealth("target")
local hpMax=UnitHealthMax("target")
canExecute=hp > 0 and hp/hpMax < 0.2
end
if canExecute and not self.glowing then
self:glow()
elseif not canExecute and self.glowing then
self:unglow()
end
end,
retarget=function(self,...)
self:checkTargetHealth()
end,
healthChanged=function(self,unitID)
if unitID=="target" then
self:checkTargetHealth()
end
end
}
local function customLogin(self,...)
local overpowerName=self:GetSpellName(overpower)
if overpowerName then
OverpowerHandler:init(overpower,overpowerName)
if self.IsSoD()then
local tasteForBloodBuff=426969
OPTFBHandler:init(overpower,overpowerName,tasteForBloodBuff)
elseif self.IsWrath() or self.IsCata()then
local tasteForBloodBuffSoD=60503
OPTFBHandler:init(overpower,overpowerName,tasteForBloodBuffSoD)
end
end
local revengeName=self:GetSpellName(revenge)
if revengeName then
RevengeHandler:init(revenge,revengeName)
end
local executeName=self:GetSpellName(execute)
if executeName then
ExecuteHandler:init(execute,executeName)
if self.IsWrath()then
SuddenDeathHandler:init(execute,executeName,52437)
end
end
end
local function customCLEU(self,...)
if OverpowerHandler.initialized then
OverpowerHandler:cleu(CombatLogGetCurrentEventInfo())
end
if OPTFBHandler.initialized then
OPTFBHandler:cleu(CombatLogGetCurrentEventInfo())
end
if RevengeHandler.initialized then
RevengeHandler:cleu(CombatLogGetCurrentEventInfo())
end
if SuddenDeathHandler.initialized then
SuddenDeathHandler:cleu(CombatLogGetCurrentEventInfo())
end
end
local function retarget(self,...)
if OverpowerHandler.initialized then
OverpowerHandler:retarget(...)
end
if ExecuteHandler.initialized then
ExecuteHandler:retarget(...)
end
end
local function unitHealth(self,unitID)
if ExecuteHandler.initialized then
ExecuteHandler:healthChanged(unitID)
end
end
local function unitHealthFrequent(self,unitID)
if self:IsResponsiveMode()then
unitHealth(self,unitID)
end
end
local function useOverpower()
local projectModernOverpower=SAO.FOREVER
if SAO.IsProject(projectModernOverpower)then
local overpowerTimeout=5
local overpowerSpellIDs={[7384]=true,[7887]=true,[11584]=true,[11585]=true}
SAO:CreateEffect(
"overpower",
projectModernOverpower,
overpower,
"counter",
{
buttonOption={spellSubText=SAO:GetSpellName(WARRIOR_STANCE_BATTLE)},
overlay={texture="bandits_guile",position="Top (CW)",scale=1.2,alpha=234,level=6,option={subText=SAO:GetSpellName(WARRIOR_STANCE_BATTLE)}},
}
)
SAO:CreateEffect(
"overpower_all_stances",
projectModernOverpower,
7887,
"custom",
{
actionUsable=true,
action=overpower,
button={actionUsable=false,spellID=overpower,option={hideTalentText=true,spellSubText=SAO:OtherStances()}},
overlay={actionUsable=false,texture="bandits_guile",position="Top (CW)",scale=1.2,alpha=234,level=4,desaturate=true,pulse=false,option={subText=SAO:OtherStances()}},
useCustom=true,
custom=SAO.VariableHelpers.custom.createPropForOverpower(overpowerSpellIDs,overpowerTimeout),
}
)
local bloodthrill=1289681
SAO:CreateEffect(
"bloodthrill_all_stances",
projectModernOverpower,
bloodthrill,
"aura",
{
actionUsable=true,
action=overpower,
overlay={actionUsable=false,texture="bandits_guile",position="Top (CW)",scale=1.2,alpha=234,level=4,desaturate=true,pulse=false,option={subText=SAO:OtherStances()}},
}
)
elseif false
or SAO.IsProject(SAO.MOP_AND_ONWARD)
then
SAO:CreateEffect(
"overpower",
SAO.MOP_AND_ONWARD - SAO.RETAIL,
overpower,
"counter",
{
buttonOption={isNative=true},
}
)
else
SAO:CreateEffect(
"overpower",
SAO.ALL_PROJECTS - SAO.MOP_AND_ONWARD,
overpower,
"counter",
{
buttonOption=not SAO.IsMoP() and {variants=function() return OverpowerHandler.variants end} or nil,
}
)
end
end
local function useExecute()
if false
or SAO.IsProject(SAO.MOP_AND_ONWARD)
then
SAO:CreateEffect(
"execute",
SAO.MOP_AND_ONWARD,
execute,
"counter",
{
buttonOption={isNative=true},
}
)
else
local useCustom=SAO.IsModern()
SAO:CreateEffect(
"execute",
SAO.ALL_PROJECTS - SAO.MOP_AND_ONWARD,
execute,
"counter",
{
buttonOption=not SAO.IsMoP() and {variants=function() return ExecuteHandler.variants end} or nil,
combatOnly=true,
useCustom=useCustom,
custom=useCustom and SAO.VariableHelpers.custom.createPropForTargetableEnemy() or nil,
}
)
end
end
local function useRevenge()
if false
or SAO.IsProject(SAO.MOP_AND_ONWARD)
then
SAO:CreateEffect(
"revenge",
SAO.MOP_AND_ONWARD,
revenge,
"counter",
{
buttonOption={isNative=true},
}
)
else
SAO:CreateEffect(
"revenge",
SAO.ALL_PROJECTS - SAO.MOP_AND_ONWARD,
revenge,
"counter",
{
buttonOption=not SAO.IsMoP() and {variants=function() return RevengeHandler.variants end} or nil,
overlay=SAO.IsForever() and {texture="sword_and_board",position="Left + Right (Flipped)",scale=1.1} or nil,
}
)
end
end
local function useVictoryRush()
SAO:CreateEffect(
"victory_rush",
SAO.ALL_PROJECTS - SAO.FOREVER - SAO.ERA - SAO.MOP_AND_ONWARD,
victoryRush,
"counter"
)
SAO:CreateEffect(
"victory_rush",
SAO.FOREVER,
victoryRush,
"counter",
{
overlay={texture="serendipity",position="Top",level=4,scale=0.9,color={255,32,32}},
}
)
SAO:CreateEffect(
"victory_rush",
SAO.MOP_AND_ONWARD,
32216,
"aura",
{
overlay={texture="serendipity",position="Top",level=4,scale=0.9,color={255,32,32}},
buttons={victoryRush,impendingVictory},
}
)
end
local function useRagingBlow()
if false
or SAO.IsProject(SAO.MOP_AND_ONWARD)
then
SAO:CreateEffect(
"raging_blow",
SAO.MOP_AND_ONWARD,
ragingBlow,
"counter",
{
buttonOption={isNative=true},
useCustom=true,
custom={
isActivated=function(bucket,state)
return InCombatLockdown()
end,
events={
["PLAYER_REGEN_ENABLED"]=function(bucket,state)
bucket:setCustom(false)
end,
["PLAYER_REGEN_DISABLED"]=function(bucket,state)
bucket:setCustom(true)
end,
},
}
}
)
end
SAO:CreateEffect(
"raging_blow",
SAO.SOD,
ragingBlowSoD,
"counter",
{
overlay={texture="raging_blow",position="Left + Right (Flipped)"},
}
)
end
local function useSuddenDeath()
SAO:CreateEffect(
"sudden_death",
SAO.SOD + SAO.WRATH_AND_ONWARD - SAO.RETAIL,
{
[SAO.SOD]=440114,
[SAO.WRATH]=52437,
[SAO.CATA]=52437,
[SAO.MOP]=52437,
},
"aura",
{
talent={
[SAO.SOD]=440113,
[SAO.WRATH]=29723,
[SAO.CATA]=29723,
[SAO.MOP]=29725,
},
-- on Wrath, SuddenDeathHandler shows this alert instead (blue in Defensive Stance)
overlay=not (SAO.IsWrath() and compatibleWithCustomHandlers) and {texture="sudden_death",position="Top (CW)"} or nil,
buttons={
[SAO.SOD]=execute,
[SAO.WRATH]=execute,
[SAO.CATA]=colossusSmash,
[SAO.MOP]={spellID=colossusSmash,option={isNative=true}},
},
}
)
end
local function useTasteForBlood()
local hash0Stacks=SAO:HashNameFromStacks(0)
local hash5Stacks=SAO:HashNameFromStacks(5)
SAO:CreateEffect(
"taste_for_blood",
SAO.MOP,
60503,
"aura",
{
talent=56636,
overlays={
default={texture="bandits_guile",position="Left + Right (Flipped)",level=4,scale=0.9,option=false},
{stacks=1,position="Left",option={setupHash=hash0Stacks,testHash=hash5Stacks}},
{stacks=2},
{stacks=3},
{stacks=4},
{stacks=5},
},
button=overpower,
}
)
end
local function useBladestorm()
if not SAO.IsProject(SAO.WRATH + SAO.CATA)then
return
end
local bladestorm=46924
local race=select(3,UnitRace("player"))
local gender=UnitSex("player")
local ccw={"Left (vFlipped)", "Right (Flipped)"}
local cw={"Left", "Right (180)"}
local positions={
[1]={nil,ccw,ccw},
[2]={nil,ccw,ccw},
[3]={nil,ccw,ccw},
[4]={nil,ccw,ccw},
[5]={nil,ccw,ccw},
[6]={nil,ccw,ccw},
[7]={nil,ccw,ccw},
[8]={nil,ccw,cw},
[9]={nil,cw ,cw},
[10]={nil,ccw,cw},
[11]={nil,ccw,ccw},
[22]={nil,ccw,ccw},
}
if not positions[race] then
SAO:Error(Module, "Unknown race "..tostring((UnitRace("player"))))
race=2
end
if not positions[race][gender] then
SAO:Error(Module, "Unknown gender "..tostring(gender))
gender=2
end
SAO:CreateEffect(
"bladestorm",
SAO.WRATH + SAO.CATA,
bladestorm,
"aura",
{
overlays={
default={texture="bandits_guile",scale=1.25,color={200,200,200}},
{position=positions[race][gender][1],option=false},
{position=positions[race][gender][2],option=true},
},
}
)
end
local function useBattleTrance()
local battleTranceBuff=12964
local battleTranceTalent=12322
SAO:CreateEffect(
"battle_trance",
SAO.CATA,
battleTranceBuff,
"aura",
{
talent=battleTranceTalent,
buttons={heroicStrike,cleave},
}
)
end
local function useBloodsurge()
local hash0Stacks=SAO:HashNameFromStacks(0)
local hash3Stacks=SAO:HashNameFromStacks(3)
SAO:CreateEffect(
"bloodsurge",
SAO.SOD + SAO.WRATH_AND_ONWARD - SAO.RETAIL,
{
[SAO.SOD]=413399,
[SAO.WRATH]=46916,
[SAO.CATA]=46916,
[SAO.MOP]=46916,
},
"aura",
{
talent={
[SAO.SOD]=413380,
[SAO.WRATH]=46913,
[SAO.CATA]=46913,
[SAO.MOP]=46915,
},
overlays={
[SAO.SOD+SAO.WRATH]={texture="blood_surge",position="Top"},
[SAO.CATA]={texture="blood_surge",position="Left + Right (Flipped)"},
[SAO.MOP]={
{stacks=1,texture="blood_surge",position="Left",option=false},
{stacks=2,texture="blood_surge",position="Left + Right (Flipped)",option=false},
{stacks=3,texture="blood_surge",position="Left + Right (Flipped)",option={setupHash=hash0Stacks,testHash=hash3Stacks}},
},
},
buttons={
[SAO.SOD+SAO.WRATH+SAO.CATA]=slam,
[SAO.MOP]={spellID=wildStrike,option={isNative=true}},
},
}
)
end
local function useSwordAndBoard()
SAO:CreateEffect(
"sword_and_board",
SAO.SOD + SAO.WRATH_AND_ONWARD - SAO.RETAIL,
{
[SAO.SOD]=426979,
[SAO.WRATH]=50227,
[SAO.CATA]=50227,
[SAO.MOP]=50227,
},
"aura",
{
talent={
[SAO.SOD]=426978,
[SAO.WRATH]=46951,
[SAO.CATA]=46951,
[SAO.MOP]=46953,
},
overlay={texture="sword_and_board",position="Left + Right (Flipped)"},
buttons={
[SAO.SOD + SAO.WRATH + SAO.CATA]=shieldSlam,
[SAO.MOP]={spellID=shieldSlam,option={isNative=true}},
},
}
)
end
local function useUltimatum()
local ultimatumBuff=122510
local ultimatumTalent=122509
SAO:CreateEffect(
"ultimatum",
SAO.MOP,
ultimatumBuff,
"aura",
{
talent=ultimatumTalent,
overlay={texture="ultimatum",position="Top"},
buttons={heroicStrike,cleave,default={option={isNative=true}}},
}
)
end
local function useIncite()
local inciteBuff=86627
local inciteTalent=50685
SAO:CreateEffect(
"incite",
SAO.CATA,
inciteBuff,
"aura",
{
talent=inciteTalent,
button=heroicStrike,
}
)
end
local function useGlyphOfIncite()
local glyphOfInciteBuff=122016
local glyphOfInciteTalent=122013
SAO:CreateEffect(
"glyph_of_incite",
SAO.MOP,
glyphOfInciteBuff,
"aura",
{
talent=glyphOfInciteTalent,
buttons={heroicStrike,cleave},
}
)
end
local function useRegicide()
local regicideBuff=1231436
SAO:CreateEffect(
"regicide_warrior",
SAO.SOD,
regicideBuff,
"aura",
{
overlay={texture="sudden_death",position="Left + Right (Flipped)"},
button=execute,
}
)
end
local function registerClass(self)
useOverpower()
useExecute()
useRevenge()
useVictoryRush()
useRagingBlow()
useSuddenDeath()
useTasteForBlood()
useBattleTrance()
useBloodsurge()
useSwordAndBoard()
useUltimatum()
useIncite()
useGlyphOfIncite()
useRegicide()
end
local alertHandlers={
{OverpowerHandler,"dodge"},
{RevengeHandler,"block, dodge or parry"},
{SuddenDeathHandler,"Sudden Death"},
}
local function stanceChanged(self)
for _,h in ipairs(alertHandlers)do
if h[1].initialized then h[1]:restance() end
end
end
local function loadOptions(self)
for _,h in ipairs(alertHandlers)do
local handler,subText=h[1],h[2]
if handler.initialized and handler.overlay then
if handler==OverpowerHandler then
subText=hasGlyph(GLYPH_OF_OVERPOWER) and "dodge or parry" or "dodge"
if OPTFBHandler.initialized then subText=subText..", Taste for Blood" end
end
local key=handler.overlay.key or handler.auraID
self:AddOption("alert",key,0,nil,function(cb)
local icon=select(3,GetSpellInfo(handler.spellID))
cb.Text:SetText((icon and "|T"..icon..":0|t " or "")..handler.spellName.." ("..subText..")")
end,function(start)
if start then
self:ActivateOverlay(0,key,self.TexName[handler.overlay.texture],handler.overlay.position,handler.overlay.scale or 1,255,255,255,255,true)
elseif not handler.glowing then
self:DeactivateOverlay(key)
end
end)
end
end
end
SAO.Class["WARRIOR"]={
["Register"]=registerClass,
["LoadOptions"]=compatibleWithCustomHandlers and loadOptions or nil,
["UPDATE_SHAPESHIFT_FORM"]=compatibleWithCustomHandlers and stanceChanged or nil,
["COMBAT_LOG_EVENT_UNFILTERED"]=compatibleWithCustomHandlers and customCLEU or nil,
["PLAYER_LOGIN"]=compatibleWithCustomHandlers and customLogin or nil,
["PLAYER_TARGET_CHANGED"]=compatibleWithCustomHandlers and retarget or nil,
["UNIT_HEALTH"]=compatibleWithCustomHandlers and unitHealth or nil,
["UNIT_HEALTH_FREQUENT"]=compatibleWithCustomHandlers and (not SAO.HasMidnightEvents()) and unitHealthFrequent or nil,
}
