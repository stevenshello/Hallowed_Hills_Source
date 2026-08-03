# hh_pause_menu

Install in:

resources/[hh]/hh_pause_menu

Add to server.cfg:

ensure hh_pause_menu

Fallback command:

/hhmenu


## ESC Fix Notes

This build catches pause/ESC controls from both input groups 0 and 2:
- 199
- 200
- 202
- 322

If `/hhmenu` works but ESC does not, another resource may still be overriding or disabling the pause key before this one.
Try placing `ensure hh_pause_menu` lower in server.cfg so it starts after other UI/control resources.


## Player Count Fix

This version no longer uses client-side `GetActivePlayers()` for the top-right player count.
The server now counts `#GetPlayers()` and sends the real online count to clients.

If the count still looks wrong:
1. Restart the resource.
2. Fully reconnect to the server.
3. Make sure `server.lua` is included in `fxmanifest.lua`.


## Fullscreen Fix

This version makes the pause menu cover the full NUI screen edge-to-edge.
The old centered-card margins were removed from `html/style.css`.


## Map / Settings Reopen Fix

This version fixes the bug where clicking Map or Settings opened the real GTA pause menu, then HH Menu came back after a few seconds.

The client now uses `nativePauseAllowed = true` when Map/Settings are opened from HH Menu.
While the native GTA pause menu is active, HH Menu will not hijack it.
Once the player closes the native pause menu, HH Menu resumes ESC replacement.


## Native Layer Fix

This version fixes the issue where the GTA map/pause screen opened behind the HH NUI menu.

Changes:
- HH Menu now hard-closes any native pause/map layer before opening.
- Map/Settings now fully release NUI focus before opening the native GTA pause menu.
- A grace window prevents HH Menu from hijacking the native map while it is intentionally opening.


## Backspace Fix

This version removes control `202` from HH pause-menu opening logic.
Control `202` can fire from Backspace / frontend cancel, which caused Backspace to open the HH menu.

Current HH open controls:
- 199
- 200
- 322
