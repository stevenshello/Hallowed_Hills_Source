# Hallowed Hills qb-menu v5 - item images fix

Drop-in replacement for `qb-menu`.

## Kept compatibility

- Resource name stays `qb-menu`
- Exports stay the same:
  - `exports['qb-menu']:openMenu(data, sort, skipFirst)`
  - `exports['qb-menu']:closeMenu()`
  - `exports['qb-menu']:showHeader(data)`
- Existing QBCore menu scripts should not need edits.

## Item image support

v5 looks for item names in more places than v4:

```lua
item = 'water_bottle'
itemName = 'water_bottle'
name = 'water_bottle'
params = { args = { item = 'water_bottle' } }
params = { args = { name = 'water_bottle' } }
params = { args = { item = { name = 'water_bottle', price = 25 } } }
```

It tries the normal QBCore inventory paths first:

```txt
nui://qb-inventory/html/images/item.png
https://cfx-nui-qb-inventory/html/images/item.png
```

It also has fallback attempts for `lj-inventory` and `ps-inventory`.

## Best menu entry format

```lua
exports['qb-menu']:openMenu({
    {
        header = 'General Store',
        txt = 'Buy useful supplies',
        isMenuHeader = true
    },
    {
        header = 'Water Bottle',
        txt = 'Fresh bottled water',
        item = 'water_bottle',
        price = 25,
        params = {
            event = 'shop:client:buyItem',
            args = {
                item = 'water_bottle',
                price = 25
            }
        }
    }
})
```

## Important

The item picture file must exist in your inventory resource image folder, usually:

```txt
qb-inventory/html/images/water_bottle.png
```

If your item is named `water` but your image is named `water_bottle.png`, either rename the file or pass:

```lua
image = 'water_bottle.png'
```
