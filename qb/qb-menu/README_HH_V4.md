# Hallowed Hills qb-menu v4

Drop-in replacement for `qb-menu` with a stronger Hallowed Hills style and item pictures beside menu entries.

## Keeps compatibility

- Resource folder must still be named `qb-menu`
- Keeps `exports['qb-menu']:openMenu(...)`
- Keeps `exports['qb-menu']:closeMenu()`
- Keeps `exports['qb-menu']:showHeader(...)`
- Supports normal QBCore menu fields: `header`, `txt`, `text`, `icon`, `disabled`, `hidden`, `isMenuHeader`, and `params`

## New in v4

- Item pictures render directly beside menu options
- Auto-loads images from `qb-inventory/html/images/`
- Supports direct image fields: `image`, `img`, `picture`, or `thumbnail`
- Supports item fields: `item`, `itemName`, `name`, or `id`
- Supports optional shop badges: `price`, `amount`, `count`, `stock`, `category`, or `type`
- Keeps FontAwesome icon fallback when no item image is found
- Keeps keyboard navigation: Arrow Up, Arrow Down, Enter, Escape
- Keeps the Hallowed Hills purple glass/neon shell

## Example item row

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
        stock = 42,
        params = {
            event = 'myshop:client:buyItem',
            args = { item = 'water_bottle', price = 25 }
        }
    },
    {
        header = 'Repair Kit',
        txt = 'Roadside repair tool',
        image = 'repairkit.png',
        price = 250,
        amount = 1,
        params = {
            event = 'myshop:client:buyItem',
            args = { item = 'repairkit', price = 250 }
        }
    },
    {
        header = 'Garage',
        txt = 'Open vehicle menu',
        icon = 'fas fa-car',
        params = {
            event = 'garage:client:open'
        }
    }
})
```

## Image rules

The menu checks in this order:

1. `image`, `img`, `picture`, or `thumbnail`
2. `item`, `itemName`, `name`, or `id`
3. Legacy `icon` if it matches an item in `QBCore.Shared.Items`
4. FontAwesome icon fallback
5. Default cube/arrow fallback

Examples:

```lua
item = 'water_bottle'          -- nui://qb-inventory/html/images/water_bottle.png
image = 'repairkit.png'        -- nui://qb-inventory/html/images/repairkit.png
image = 'nui://my-ui/img/a.png' -- exact path
image = 'https://example/img.png' -- exact URL
icon = 'fas fa-truck'          -- normal icon
```

## Install

Put the folder here:

```txt
resources/[qb]/qb-menu
```

Then ensure it after qb-core:

```cfg
ensure qb-core
ensure qb-menu
```

Restart the resource:

```txt
refresh
restart qb-menu
```

If another script already uses `qb-menu`, you do not need to rewrite it.
