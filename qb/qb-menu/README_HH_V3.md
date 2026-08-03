# Hallowed Hills qb-menu v3

Drop-in replacement for `qb-menu`.

## Keeps compatibility

- Resource folder must still be named `qb-menu`
- Keeps `exports['qb-menu']:openMenu(...)`
- Keeps `exports['qb-menu']:closeMenu()`
- Keeps `exports['qb-menu']:showHeader(...)`
- Supports normal QBCore menu fields: `header`, `txt`, `text`, `icon`, `disabled`, `hidden`, `isMenuHeader`, `params`, and `image`

## What changed in v3

- Full Hallowed Hills branded shell instead of the basic QBCore box
- Purple glass / neon style
- Side rail HH identity strip
- Dynamic header uses the first menu header when available
- Better hover/active animation
- Number chips for selectable options
- OPEN / LOCKED / SECTION status pills
- Keyboard navigation: Arrow Up, Arrow Down, Enter, Escape
- Vanilla JS; no jQuery dependency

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
