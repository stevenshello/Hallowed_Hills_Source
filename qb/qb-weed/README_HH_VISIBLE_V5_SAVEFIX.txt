HH v5 save fix
================

This build fixes the case where the planting progress bar runs, but /weeddb still says SQL plants total=0.

Main cause fixed:
- Server-side player coordinate checks can fail on some FiveM/QBCore setups when server ped coords/OneSync are not reliable.
- v5 sets QBWeed.ServerDistanceValidation = false by default so the server will not block the SQL insert just because it cannot read your server-side coords.

Still validated server-side:
- strain exists
- player has the correct seed
- seed is removed server-side
- plant spacing is checked against SQL plants in that bucket
- SQL insert must succeed before the plant is spawned/refreshed

New compatibility:
- Generic weed_seeds can now be used when QBWeed.EnableGenericWeedSeeds = true.
- It plants QBWeed.GenericSeedStrain, default ogkush.

Testing:
1. restart qb-weed
2. /weeddb should show 0 if your table is empty
3. use weed_ogkush_seed or weed_seeds
4. after progress bar, run /weeddb again
5. total should increase, then /weedreload should show the prop

For debug logs:
- set QBWeed.Debug = true in config.lua
- restart qb-weed
- plant one seed and watch server console/F8
