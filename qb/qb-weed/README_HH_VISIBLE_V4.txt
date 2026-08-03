HH qb-weed grow-anywhere v4 visible/db fix

Fixes added:
- Directly spawns the newly saved plant back to the planting player after SQL insert.
- /weeddb command shows SQL plant counts, outside plant count, legacy/null bucket count, nearby count, and last 8 rows in F8.
- /weedfixoutside command moves plants saved with NULL/blank/nil/false building into __outside__.
- World plant loader now also loads NULL/blank/nil/false building rows when QBWeed.LoadLegacyOutsideBuckets = true.
- PlantZOffset bumped to 0.18 so tiny first-stage plants sit visibly above ground.

Use after install:
refresh
restart qb-weed
/weeddb
/weedfixoutside
/weedreload
/weeddebug
