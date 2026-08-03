Hallowed Hills - Cannabis Wax Use V7
====================================

Wax dab high timing fix:
- Dab screen/high effect now runs for exactly 30 seconds by default.
- The post-processing effect is looped and manually stopped after the configured duration.
- A one-second keep-alive restores the effect if another HUD or consumable script clears postfx early.
- Bong/dab-rig animation, direct inventory bridge, metadata quality strength scaling, and server-side consumption checks remain intact.

Config:
- shared/hh_weed_wax_config.lua
- HHWeedWax.EffectDuration = 30000

Only hh_drugs needs replacement for this update.
