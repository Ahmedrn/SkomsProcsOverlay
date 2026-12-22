local AddonName,SAO=...
setfenv(1,SAO.Env)
local PRIEST_SPEC_DISCIPLINE=SAO.TALENT.SPEC_1
local PRIEST_SPEC_HOLY=SAO.TALENT.SPEC_2
local PRIEST_SPEC_SHADOW=SAO.TALENT.SPEC_3
local PRIEST_STANCE_SHADOWFORM=SAO.IsRetail() and 232698 or 15473
local bindingHeal=SAO.IsSoD() and 401937 or 32546
local blackout=15269
local devouringPlague=2944
local flashHeal=2061
local flashHealNoMana=101062
local greaterHeal=2060
local heal=2054
local innerFire=588
local lesserHeal=2050
local mindBlast=8092
local mindSpike=73510
local powerWordShield=17
local prayerOfHealing=596
local prayerOfMending=33076
local shadowform=PRIEST_STANCE_SHADOWFORM
local smite=585
local swDeath=32379
local function useInnerFire()
SAO:CreateEffect(
"inner_fire",
SAO.WRATH + SAO.CATA,
innerFire,
"aura",
{
combatOnly=true,
button={stacks=-1},
}
)
end
local function useMartyrdom()
local focusedCasting=SAO.IsForever() and 27828 or 14743
SAO:CreateEffect(
"martyrdom",
SAO.FOREVER + SAO.ERA + SAO.TBC + SAO.WRATH,
focusedCasting,
"aura",
{
talent=14531,
overlay={texture="white_tiger",position="Left + Right (Flipped)",scale=1.25,color={32,192,255},level=5,pulse=false},
}
)
end
local function useSerendipity()
if SAO.IsMoP()then
SAO:CreateEffect(
"serendipity",
SAO.MOP,
63735,
"aura",
{
overlays={
default={texture="fury_of_stormrage_yellow",position="Top",level=2},
{stacks=1,scale=1.1,pulse=false},
{stacks=2,scale=1.2,pulse=true},
},
buttons={
default={stacks=2},
[SAO.MOP]={greaterHeal,prayerOfHealing},
},
}
)
elseif SAO.IsProject(SAO.TBC + SAO.WRATH + SAO.CATA)then
local serendipityBuff1=63731
local serendipityBuff2=63735
local serendipityBuff3=63734
local ghAndPoh={SAO:GetSpellName(greaterHeal),SAO:GetSpellName(prayerOfHealing)}
if SAO.IsWrath()then
SAO:AddOverlayLink(serendipityBuff3,serendipityBuff1)
SAO:AddOverlayLink(serendipityBuff3,serendipityBuff2)
SAO:AddGlowingLink(serendipityBuff3,serendipityBuff1)
SAO:AddGlowingLink(serendipityBuff3,serendipityBuff2)
elseif SAO.IsCata()then
SAO:AddOverlayLink(serendipityBuff2,serendipityBuff1)
SAO:AddGlowingLink(serendipityBuff2,serendipityBuff1)
end
if SAO.IsWrath()then
for talentPoints=1,3 do
local auraName=({"serendipity_low", "serendipity_medium", "serendipity_high"})[talentPoints]
local auraBuff=({serendipityBuff1,serendipityBuff2,serendipityBuff3})[talentPoints]
for nbStacks=1,3 do
local scale=0.4 + 0.2 * nbStacks
local pulse=nbStacks==3
local glowIDs=nbStacks==3 and ghAndPoh or nil
SAO:RegisterAura(auraName,nbStacks,auraBuff, "serendipity", "Top",scale,255,255,255,pulse,glowIDs)
end
end
elseif SAO.IsCata()then
for talentPoints=1,2 do
local auraName=({"serendipity_low", "serendipity_high"})[talentPoints]
local auraBuff=({serendipityBuff1,serendipityBuff2})[talentPoints]
for nbStacks=1,2 do
local scale=0.7 + 0.3 * nbStacks
local pulse=nbStacks==2
local glowIDs=nbStacks==2 and ghAndPoh or nil
SAO:RegisterAura(auraName,nbStacks,auraBuff, "serendipity", "Top",scale,255,255,255,pulse,glowIDs)
end
end
end
SAO:RegisterAuraEyeOfGruul("eye_of_gruul_priest",37706)
SAO:RegisterAuraSoulPreserver("soul_preserver_priest",60514)
elseif SAO.IsSoD()then
local serendipityBuff=413247
local serendipityImprovedSpells={SAO:GetSpellName(lesserHeal),SAO:GetSpellName(heal),SAO:GetSpellName(greaterHeal),SAO:GetSpellName(prayerOfHealing)}
for nbStacks=1,3 do
local scale=0.4 + 0.2 * nbStacks
local pulse=nbStacks==3
local glowIDs=nbStacks==3 and serendipityImprovedSpells or nil
SAO:RegisterAura("serendipity_sod",nbStacks,serendipityBuff, "serendipity", "Top",scale,255,255,255,pulse,glowIDs)
end
end
end
local function useSearingLight()
SAO:CreateEffect(
"searing_light",
SAO.FOREVER,
1284536,
"aura",
{
talent=14909,
overlay={texture="hand_of_light",position="Top"},
}
)
end
local function useSurgeOfLight()
local hash0Stacks=SAO:HashNameFromStacks(0)
local hash2Stacks=SAO:HashNameFromStacks(2)
SAO:CreateEffect(
"surge_of_light",
SAO.SOD + SAO.TBC + SAO.WRATH + SAO.CATA + SAO.MOP,
{
[SAO.SOD]=431666,
[SAO.TBC+SAO.WRATH]=33151,
[SAO.CATA]=88688,
[SAO.MOP]=114255,
},
"aura",
{
aka={
[SAO.MOP]=128654,
},
talent={
[SAO.SOD]=431664,
[SAO.TBC+SAO.WRATH]=33150,
[SAO.CATA]=88687,
[SAO.MOP]=114255,
},
overlays={
[SAO.SOD+SAO.TBC+SAO.WRATH+SAO.CATA]={texture="surge_of_light",position="Left + Right (Flipped)"},
[SAO.MOP]={
{stacks=1,texture="surge_of_light",position="Left",option=false},
{stacks=2,texture="surge_of_light",position="Left + Right (Flipped)",option={setupHash=hash0Stacks,testHash=hash2Stacks}},
},
},
buttons={
[SAO.SOD]={smite,flashHeal,bindingHeal},
[SAO.TBC]=smite,
[SAO.WRATH]={smite,flashHeal},
[SAO.CATA]=flashHealNoMana,
[SAO.MOP]=flashHeal,
},
}
)
if SAO.IsMoP()then
SAO:CreateEffect(
"surge_of_darkness",
SAO.MOP,
87160,
"aura",
{
aka=126083,
talent=87160,
overlays={
{stacks=1,texture="surge_of_darkness",position="Left",option=false},
{stacks=2,texture="surge_of_darkness",position="Left + Right (Flipped)",option={setupHash=hash0Stacks,testHash=hash2Stacks}},
},
button={spellID=mindSpike,option={isNative=true}},
}
)
end
end
local function useClearcasting()
SAO:CreateEffect(
"clearcasting",
SAO.TBC,
34754,
"aura",
{
overlay={texture="genericarc_05",position="Left + Right (Flipped)",outer=0.5,color={192,192,192},pulse=false},
buttons={flashHeal,bindingHeal,greaterHeal},
}
)
end
local function useHolyWordChastise()
SAO:CreateEffect(
"hw_castise",
SAO.MOP,
88625,
"counter",
{
combatOnly=true,
}
)
end
local function useShadowform()
SAO:CreateEffect(
"shadowform",
SAO.ALL_PROJECTS - SAO.FOREVER,
shadowform,
"aura",
{
talent={
[SAO.ERA+SAO.TBC+SAO.WRATH+SAO.CATA]=shadowform,
[SAO.MOP_AND_ONWARD]=PRIEST_SPEC_SHADOW,
},
requireTalent=true,
combatOnly=true,
button={stacks=-1},
}
)
SAO:CreateEffect(
"shadowform",
SAO.FOREVER,
shadowform,
"counter",
{
combatOnly=true,
}
)
end
local function useShadowWordDeath()
local execThreshold=SAO.IsProject(SAO.MOP_AND_ONWARD) and 20 or 25
SAO:CreateEffect(
"sw_death",
SAO.MOP_AND_ONWARD
+ SAO.CATA
- SAO.RETAIL,-- Would make sense for Retail,but impossible because "execute" requires UnitHealth,which is secret
swDeath,
"counter",
{
useExecute=true,
execThreshold=execThreshold,
buttonOption={spellSubText=SAO:ExecuteBelow(execThreshold)},
}
)
end
local function useMindMelt()
local mindMeltBuff2=87160
local mindMeltTalent=14910
if SAO.IsCata()then
SAO:CreateEffect(
"mind_melt",
SAO.CATA,
mindMeltBuff2,
"aura",
{
talent=mindMeltTalent,
button=mindBlast,
}
)
end
end
local function useDivineInsight()
local divineInsights={
{
spec="discipline",
buff=123266,
texture="serendipity",
button=powerWordShield,
},
{
spec="holy",
buff=123267,
texture="serendipity",
button=prayerOfMending,
},
{
spec="shadow",
buff=124430,
texture="shadow_of_death",
button=mindBlast,
},
}
for index,divineInsight in ipairs(divineInsights)do
local subText=function()
return C_SpecializationInfo and select(2,C_SpecializationInfo.GetSpecializationInfo(index))
end
SAO:CreateEffect(
"divine_insight_"..divineInsight.spec,
SAO.MOP,
divineInsight.buff,
"aura",
{
overlay={texture=divineInsight.texture,position="Top",option={subText=subText}},
button={spellID=divineInsight.button,option={talentSubText=subText,isNative=true}},
}
)
end
end
local function useBlackout()
SAO:CreateEffect(
"blackout",
SAO.FOREVER,
blackout,
"aura",
{
auraProps={debuff=true},
overlay={texture="dark_transformation",position="Top",outer=-0.2,scale=0.9,pulse=false,level=5},
}
)
end
local function useDevouringPlague()
SAO:CreateEffect(
"devouring_plague",
SAO.MOP,
devouringPlague,
"generic",
{
useHolyPower=true,
combatOnly=true,
button={holyPower=3,spellID=devouringPlague},
}
)
end
local function useMindSpike()
end
local function useGlyphOfMindSpike()
SAO:CreateEffect(
"glyph_of_mind_spike",
SAO.MOP,
81292,
"aura",
{
talent=33371,
button={stacks=2,spellID=mindBlast,option={isNative=true}},
}
)
end
local function registerClass(self)
useInnerFire()
useMartyrdom()
useSerendipity()
useSearingLight()
useSurgeOfLight()
useClearcasting()
useHolyWordChastise()
useShadowWordDeath()
useShadowform()
useBlackout()
useDevouringPlague()
useMindMelt()
useMindSpike()
useDivineInsight()
useGlyphOfMindSpike()
SAO:CreateRevelationEffect("revelation_priest",1323377)
SAO:CreateInsightEffect("insight_priest")
end
local function loadOptions(self)
local serendipityBuff2=63735
local serendipityBuff3=63734
local serendipityTalent=63730
local serendipitySoDBuff=413247
local oneOrTwoStacks=self:NbStacks(1,2)
local twoStacks=self:NbStacks(2)
local threeStacks=self:NbStacks(3)
if self.IsProject(SAO.WRATH + SAO.CATA)then
if self.IsWrath()then
self:AddOverlayOption(serendipityTalent,serendipityBuff3,0,oneOrTwoStacks,nil,2)
self:AddOverlayOption(serendipityTalent,serendipityBuff3,self:HashNameFromStacks(3))
elseif self.IsCata()then
self:AddOverlayOption(serendipityTalent,serendipityBuff2,self:HashNameFromStacks(1))
self:AddOverlayOption(serendipityTalent,serendipityBuff2,self:HashNameFromStacks(2))
end
if self.IsWrath()then
self:AddGlowingOption(serendipityTalent,serendipityBuff3,greaterHeal,threeStacks)
self:AddGlowingOption(serendipityTalent,serendipityBuff3,prayerOfHealing,threeStacks)
elseif self.IsCata()then
self:AddGlowingOption(serendipityTalent,serendipityBuff2,greaterHeal,twoStacks)
self:AddGlowingOption(serendipityTalent,serendipityBuff2,prayerOfHealing,twoStacks)
end
elseif self.IsSoD()then
self:AddOverlayOption(serendipitySoDBuff,serendipitySoDBuff,0,oneOrTwoStacks,nil,2)
self:AddOverlayOption(serendipitySoDBuff,serendipitySoDBuff,self:HashNameFromStacks(3))
self:AddGlowingOption(serendipitySoDBuff,serendipitySoDBuff,lesserHeal,threeStacks)
self:AddGlowingOption(serendipitySoDBuff,serendipitySoDBuff,heal,threeStacks)
self:AddGlowingOption(serendipitySoDBuff,serendipitySoDBuff,greaterHeal,threeStacks)
self:AddGlowingOption(serendipitySoDBuff,serendipitySoDBuff,prayerOfHealing,threeStacks)
end
end
SAO.Class["PRIEST"]={
["Register"]=registerClass,
["LoadOptions"]=loadOptions,
}
