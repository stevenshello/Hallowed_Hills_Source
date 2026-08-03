# Hallowed Hills qb-menu Rebuild

Drop-in replacement for QBCore `qb-menu`.

## Kept compatible

- Resource name stays `qb-menu`
- Export names stay the same:
  - `exports['qb-menu']:openMenu(data, sort, skipFirst)`
  - `exports['qb-menu']:closeMenu()`
  - `exports['qb-menu']:showHeader(data)`
- Supports normal QBCore menu item fields:
  - `header`
  - `txt` / `text`
  - `icon`
  - `disabled`
  - `hidden`
  - `isMenuHeader`
  - `params.event`
  - `params.args`
  - `params.isServer`
  - `params.isCommand`
  - `params.isQBCommand`
  - `params.isAction`
  - direct `action = function() ... end`

## Added

- Hallowed Hills branding
- Purple dark UI
- Better spacing and animation
- Keyboard navigation with Up / Down / Enter
- Escape closes the menu
- Safer Lua guards around missing item/image data
- Resource stop clears NUI focus

## Install

Place this folder at:

```txt
resources/[qb]/qb-menu
```

In `server.cfg`, keep this before resources that use it:

```cfg
ensure qb-core
ensure qb-menu
```

Restart the server or run:

```txt
refresh
restart qb-menu
```
