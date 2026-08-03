Hallowed Hills - Weed Wax Dab Screen Effect V6
===============================================

CHANGED
- Wax dab now starts a clearly visible high screen effect after the bong hit completes.
- Adds looping post-processing visual effect plus stronger tint, motion blur, and mild camera sway.
- Effect strength and duration still scale with wax quality.
- Cleans up visuals safely when the effect ends or the resource stops.

CONFIG
Edit shared/hh_weed_wax_config.lua:
- HHWeedWax.VisualEffect.ScreenEffect: default DrugsMichaelAliensFight
- HHWeedWax.VisualEffect.Timecycle: screen tint modifier
- Camera shake and motion blur toggles/intensity
- BaseEffectDuration / QualityDurationBonus

INSTALL
Replace the hh_drugs resource folder and restart hh_drugs.
Keep the existing qb-inventory direct-use bridge patch installed.
