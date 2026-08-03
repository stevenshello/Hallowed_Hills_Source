HH qb-weed grow supply dealer

This update adds a seed/supply dealer so players do not need admin /giveitem for seeds.

Default dealer location:
    vector4(2224.37, 5577.16, 53.84, 92.0)

Commands near the dealer:
    /weedshop
    /weedbuy weed_ogkush_seed 1

If qb-target is started, the dealer ped has a Buy Grow Supplies target option.
If qb-menu is started, /weedshop opens a proper menu. If qb-menu is not started, use /weedbuy.

Change prices/location/items in config.lua under QBWeed.SeedDealer.

Still required:
- Add the item definitions to qb-core/shared/items.lua.
- Add/copy the images into qb-inventory/html/images.
