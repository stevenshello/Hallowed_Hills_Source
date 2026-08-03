HH v20 - Named Hybrid Seeds

This build changes cross-pollinated harvest rewards from simple parent-strain seeds into real named hybrid seeds.

Example:
- Female/Mother: White Widow
- Male/Pollen: OG Kush
- Harvest reward seed: weed_whitewidow_x_ogkush_seed
- Seed label: White Widow x OG Kush Seed
- Planting that seed grows: White Widow x OG Kush 2g
- Harvested flower item: weed_whitewidow_x_ogkush

Rules:
- Same-strain pollination still returns normal strain seeds.
- Cross-strain pollination returns named hybrid seeds when CrossSeedChance succeeds.
- By default, first-generation base-strain crosses are enabled.
- Hybrid x base re-crossing is disabled by default to keep item names from getting insane.

Config:
QBWeed.HybridBreeding.Enabled = true
QBWeed.HybridBreeding.NamedHybridSeeds = true
QBWeed.HybridBreeding.AllowHybridReCross = false
QBWeed.Pollination.CrossSeedChance = 100
QBWeed.Pollination.CrossSeedMin = 6
QBWeed.Pollination.CrossSeedMax = 12

No SQL change is required.
Hybrid seed/flower item definitions are auto-registered by qb-weed at resource start.
If you want permanent static item definitions in qb-core/shared/items.lua later, copy the generated names from the config/system output and add them there manually.
