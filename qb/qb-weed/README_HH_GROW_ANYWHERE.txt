qb-weed HH Grow Anywhere Patch
================================

What changed:
- Keeps original house-based growing support.
- Adds grow-anywhere outdoor/world planting when QBWeed.GrowAnywhere = true.
- Outdoor plants are stored in the same house_plants SQL table using building='__outside__'.
- Adds nearby outdoor plant loading/cleanup so plants spawn around players instead of only inside houses.
- Lets weed_nutrition feed the nearest house or outdoor plant.
- Harvest/remove now validates the plant server-side before paying items.
- Seed removal now happens server-side inside placePlant, after checking the player has the correct seed.
- Adds qb-inventory / ox_inventory auto support through QBWeed.Inventory = 'auto'.
- Fixes the old inv_busy clear location from the animation table.
- Removes GitHub junk from the packaged zip.

Config controls added in config.lua:
- QBWeed.GrowAnywhere
- QBWeed.OutsideBuilding
- QBWeed.Inventory
- QBWeed.WorldRefreshRate
- QBWeed.WorldPlantLoadDistance
- QBWeed.WorldPlantInteractDistance
- QBWeed.MinPlantSpacing
- QBWeed.RequireGroundCheck
- QBWeed.DisablePlantingInVehicle
- QBWeed.ServerPlantDistance
- QBWeed.ServerInteractDistance
- Harvest min/max tuning

Install:
1. Replace your existing qb-weed resource with this folder, or test it as a clean resource first.
2. Make sure qb-core and oxmysql start before qb-weed.
3. Make sure the SQL table from qb-weed.sql exists.
4. Make sure seed, nutrition, empty bag, and harvest items exist in your inventory system.
5. If using ox_inventory, keep QBWeed.Inventory = 'auto' or set it to 'ox'.
6. Restart the resource/server.

Important:
- No SQL schema change is required for grow-anywhere. Outdoor plants use the existing building column.
- If you want to wipe outdoor plants only, run:
  DELETE FROM house_plants WHERE building='__outside__';
