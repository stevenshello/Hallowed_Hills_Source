HH v8 fertilizer/feed fix
=========================

Fixes the outdoor plant feed path after grow-anywhere support.

Changes:
- Increased QBWeed.WorldPlantInteractDistance from 1.0 to 2.5 so players can use fertilizer while standing beside the pot/plant.
- Added fertilizer aliases: weed_nutrition, fertilizer, plant_fertilizer.
- Client refreshes nearby world plants once before saying it cannot use fertilizer here.
- Server removes the actual fertilizer item used instead of hardcoding only weed_nutrition.

Install:
1. Put this folder at resources/[qb]/qb-weed
2. ensure qb-weed
3. restart qb-weed

Recommended test:
/giveitem 1 weed_nutrition 2
/weeddebug
Stand next to the pot and use Plant Fertilizer.
