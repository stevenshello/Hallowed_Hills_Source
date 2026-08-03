Hallowed Hills - Cannabis Wax Use V9 Visible Non-Flashing High
===============================================================

Fix after v8:
- V8's very light spectator tint was barely visible and players only noticed a small apply/clear flicker.
- Replaced it with a clearly visible, steady high using the timecycle modifier drug_drive_blend01.
- High lasts 30 seconds with a single smooth fade in and fade out.
- Does not run AnimpostfxPlay and does not repeatedly restart any visual effect.
- Motion blur and camera shake remain disabled by default.
- /clearwaxhigh immediately clears the wax visual if a player wants it off.

Config:
- shared/hh_weed_wax_config.lua
- HHWeedWax.EffectDuration = 30000
- HHWeedWax.VisualEffect.Enabled = false disables the visual completely.
- HHWeedWax.VisualEffect.Timecycle can be changed to another stable filter if desired.

Only hh_drugs needs replacement for this update.
