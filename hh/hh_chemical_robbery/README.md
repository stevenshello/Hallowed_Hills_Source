# HH Chemical Robbery - LSD Supply Patch

This build changes LSD supplies to be product-based instead of gathered in the field.

## Product changes

Pharmacy products:
- `sudafed`
- `lsd_precursor` / LSD Lab Supplies

Chemical store products:
- `acetone`
- `phosphoric_acid`

Removed from this robbery/order system:
- `pill_binding_agent`
- `cutting_agent`

## Trash search

`Config.TrashSearch` can allow players to find small amounts of `lsd_precursor` from trash cans/dumpsters.

It supports `qb-target` if running, and also includes an E-key fallback.

Tune it in `config.lua`:

```lua
Config.TrashSearch = {
    enabled = true,
    itemName = "lsd_precursor",
    chance = 12,
    cooldownSeconds = 180,
}
```

## Hallowed Hills integration

The matching `hallowed_hills` patch disables the old `lsd_supplies_1` gather zone. LSD processing still requires `lsd_precursor`, but players get it from the pharmacy robbery/order/trash system instead.
