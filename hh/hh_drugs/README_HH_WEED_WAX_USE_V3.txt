# HH Drugs Weed Lab Chain v3 — Usable Cannabis Wax

This build makes the wax produced by the weed lab actually usable.

## What changed
- Added usable-item support for both `weed_wax` and `hh_wax` so old/new wax inventory works.
- Updates qb-core's live item definition at startup so qb-inventory permits the Use action without needing another qb-weed rebuild.
- Using wax now starts a dab animation/progress action, consumes exactly 1 wax on completion, and applies a stronger cannabis screen/camera effect.
- Wax quality metadata scales the duration and strength of the effect.
- Adds server-side pending-use validation and a short cooldown to stop event abuse/spam.
- Cancelling the progress action does not remove the wax.
- Stress relief is triggered through the common `hud:server:RelieveStress` event when available.

## New files
- `shared/hh_weed_wax_config.lua`
- `server/hh_weed_wax.lua`
- `client/hh_weed_wax.lua`

## Install
Replace your current `hh_drugs` resource with this folder/zip and ensure in this order:
```
ensure qb-weed
ensure hh_drugs
```
`qb-weed` must start first because it registers the generated `weed_wax` item definition used by the lab.

## Tuning
Edit `shared/hh_weed_wax_config.lua` to change:
- effect duration and strength
- use time
- stress relief
- allowed wax item aliases
- vehicle use setting

## Console utility
From the server console only:
```
hhwaxreload
```
This refreshes the usable wax registration if an item definition was changed while testing.
