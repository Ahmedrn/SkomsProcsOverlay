local AddonName,SAO=...
setfenv(1,SAO.Env)
function SAO.ApplyAllVariables(self)
self:ApplySpellAlertOpacity(true)
self:ApplySpellAlertGeometry()
self:ApplySpellAlertTimer()
self:ApplySpellAlertSound()
end
function SAO.ApplySpellAlertOpacity(self,enableChanged)
if SkomsProcsOverlayDB.alert.enabled then SpellActivationOverlayContainerFrame:Show() else SpellActivationOverlayContainerFrame:Hide() end
SpellActivationOverlayContainerFrame:SetAlpha(SkomsProcsOverlayDB.alert.opacity)
if enableChanged then
SAO:ForEachBucket(function(bucket) bucket:checkOption() end)
end
end
function SAO.ApplySpellAlertGeometry(self)
SpellActivationOverlayAddonFrame.scale=SkomsProcsOverlayDB.alert.scale
SpellActivationOverlayAddonFrame.offset=SkomsProcsOverlayDB.alert.offset
SpellActivationOverlay_OnChangeGeometry(SpellActivationOverlayAddonFrame)
end
function SAO.ApplySpellAlertTimer(self)
local countdown=SkomsProcsOverlayDB.alert.countdown
SpellActivationOverlayAddonFrame.useVisualCountdown=countdown.visual~=0
SpellActivationOverlayAddonFrame.textCountdownScale=countdown.text
SpellActivationOverlayAddonFrame.useTimer=countdown.visual~=0 or countdown.text > 0
SpellActivationOverlay_OnChangeTimerVisibility(SpellActivationOverlayAddonFrame)
SAO.AuraContainer:setCountdown({visualEnabled=countdown.visual~=0,textScale=countdown.text})
end
function SAO.ApplySpellAlertSound(self)
local useSound=SkomsProcsOverlayDB.alert.sound~=0
SpellActivationOverlayAddonFrame.useSound=useSound
SpellActivationOverlay_OnChangeSoundToggle(SpellActivationOverlayAddonFrame)
SAO.AuraSoundLibrary:setGlobalEnabled(useSound)
end
