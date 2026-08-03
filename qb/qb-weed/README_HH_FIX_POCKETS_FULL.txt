# HH pockets-full fix

If the grow supply dealer says "Your pockets are full" when buying seeds, the usual cause is missing item definitions in qb-core/shared/items.lua.

This v2 build does three things:

1. Sets QBWeed.Inventory = 'qb' for qb-inventory servers.
2. Auto-registers weed items into QBCore.Shared.Items when qb-weed starts.
3. Shows a clear missing-item message instead of only saying pockets are full.

Still recommended: paste HH_QBCORE_WEED_ITEMS_TO_ADD.lua into qb-core/shared/items.lua so the items survive qb-core restarts cleanly.

Restart order:
refresh
restart qb-core
restart qb-inventory
restart qb-weed
