local AddonName,SAO=...
setfenv(1,SAO.Env)
-- Skom's Procs Overlay shows the spell alerts only: glowing action buttons are Skom's Proc Glow's job.
-- The class files and effects still call the glow API of SpellActivationOverlay, so it stays as no-ops.
SAO.RegisteredGlowSpellIDs={}
SAO.RegisteredGlowSpellNames={}
local function nothing() end
SAO.RegisterGlowID=nothing
SAO.RegisterGlowIDs=nothing
SAO.UpdateActionButton=nothing
SAO.AwakeButtonsBySpellID=nothing
SAO.AddGlowNumber=nothing
SAO.AddGlow=nothing
SAO.RemoveGlow=nothing
SAO.AddGlowingOption=nothing
SAO.AddGlowingLink=nothing
function SAO.GetGlowingOptions() return {} end
