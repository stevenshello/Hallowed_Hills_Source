Hallowed Hills - Cannabis Wax Use V8 Accessibility Safety Hotfix
=================================================================

Critical safety fix:
- Removed the looping/retriggered drug screen post-fx from the wax dab high.
- The older effect could flash when repeatedly restored and should not be used.
- Wax now uses a single stable light timecycle tint for 30 seconds by default.
- Motion blur and camera shake are disabled by default.
- Added /clearwaxhigh so a player can immediately clear any lingering wax visual.
- On resource start/stop the script explicitly stops legacy wax post-fx names.

Config:
- shared/hh_weed_wax_config.lua
- HHWeedWax.EffectDuration = 30000
- HHWeedWax.VisualEffect.Enabled = false disables the visual effect completely.

Only hh_drugs needs replacement for this update.
