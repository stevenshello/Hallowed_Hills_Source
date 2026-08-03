# HH_hunting

Hallowed Hills hunting resource rebuilt for QBCore.

## What this includes

- QBCore primary framework support
- `qb-target` support with E-key fallback
- Optional ox_inventory-compatible item definitions
- Server-side buy/sell/mission payouts only
- Hunting zones with deer, boar, coyote, mountain lion, and rabbit tiers
- Level 1-30 progression with XP saved by player citizenid using resource KVP
- Huntmaster NPC
- Hunting Supply NPC
- Sell menu
- Mission menu
- Campfire cooking
- Bait and animal tracker usable items
- Anti-exploit checks for distance, level, config lookup, item counts, and money payouts
- HH purple/black style menu labels and purple zone markers
- Shared hunting blip legend entry so Huntmaster, Supply, zones, and tracker blips group as `HH Hunting`

## Install

1. Put the folder in your resources as:

```txt
resources/[hh]/HH_hunting
```

2. Add to `server.cfg` after `qb-core`, `qb-menu`, `qb-target`, and your inventory:

```txt
ensure HH_hunting
```

3. Add the items from one of these files:

```txt
install/qb_items.lua
install/ox_items.lua
```

4. Copy the images from `_icons` to your inventory image folder if your inventory requires local image copies.

For qb-inventory, copy them to something like:

```txt
qb-inventory/html/images/
```

For ox_inventory, copy them to your configured image path if you use item images.

## Config highlights

`config.lua` is where the good stuff lives:

- `Config.Access.RequireHuntingLicense`
- `Config.Access.RequireJob`
- `Config.PayoutAccount`
- `Config.ShopPaymentAccount`
- `Config.Zones`
- `Config.Animals`
- `Config.Missions`
- `Config.SellItems`
- `Config.ShopItems`

Default license is optional. If you want a real license requirement, set:

```lua
Config.Access.RequireHuntingLicense = true
```

If you want hunting job locked:

```lua
Config.Access.RequireJob = true
Config.Access.AllowedJobs = {
    hunter = true,
}
```

## Commands

```txt
/hhhunt      Opens Huntmaster menu
/hhhuntxp    Shows your hunting level and XP
```

Admin reset command with ACE permission `hh_hunting.admin`:

```txt
hhhuntreset [playerId]
```

Example ACE:

```txt
add_ace group.admin hh_hunting.admin allow
```

## Notes

This build intentionally does not trust the client for item rewards, prices, mission payouts, or mission requirements. The client asks. The server decides. Tiny difference, huge headache prevention.

The included image files are adapted from the uploaded hunting resource package assets. If you swap art later, keep the filenames the same or update `config.lua`.
