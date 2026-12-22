local AddonName,SAO=...
setfenv(1,SAO.Env)
local Module="constants"
SAO.Constants={
InverseAuraStacks=-1,
AnyAuraStacks=0,
DefaultLevel=3,
OverlayGenericColors={
Damage={255,110,60},
Heal={100,220,130},
Mana={100,170,255},
Crit={255,210,80},
Def={190,205,220},
Haste={190,130,255},
},
OverlayGenericTextures={
LongBuff="genericarc_01",
NextCast="genericarc_02",
},
}
