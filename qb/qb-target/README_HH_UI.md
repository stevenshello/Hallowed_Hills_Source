# qb-target - Hallowed Hills UI Skin

Drop-in `qb-target` resource with the NUI restyled to match the Hallowed Hills `qb-menu` purple/black interface.

## What changed

- Keeps resource folder name: `qb-target`
- Keeps existing client exports/events/callback behavior
- Replaced external Font Awesome CDN import
- Removed Google Fonts `@import`
- Uses `GetParentResourceName()` for NUI callbacks through a safe resource fallback
- Adds HH purple/black target eye and option panel
- Adds local icon-symbol fallback mapping so target options still show visual icons without internet assets
- Improves click handling so clicking the icon/text area selects the option reliably
- Updates default target sprite/outline colors to HH purple
- Removes `.github` workflow/template files from the final server resource

## Install

1. Stop your server.
2. Back up your old `qb-target` folder.
3. Replace it with this folder.
4. Start the server.

No database changes are required.
