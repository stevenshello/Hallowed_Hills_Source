HH v25 Lab Processing Key Fix

This patch fixes the marijuana processing lab conflict where the spot showed
"Press E to enter Marijuana Processing" and sent the player back through the entry/exit marker.

Changes:
- Adds missing QBWeed.Packaging, QBWeed.Processing, and QBWeed.ExtractionPress config blocks.
- Processing table is configured at 1039.1407, -3206.5381, -38.1663.
- Extraction press is configured at 1034.6504, -3206.7688, -38.1763.
- Uses qb-target zones when qb-target is running.
- Adds a G-key fallback instead of E so it does not fight the existing E teleport/entry prompt.
- Adds /weedstations to show distance to the processing table and press.
- Breeding station remains disabled; breeding is plant pollination only.

Commands:
/weedprocess   Opens the 1oz -> 1g breakdown menu when near the table.
/weedpress     Opens the extraction press menu when near the press.
/weedstations  Debugs station distance/coords.

If the prompt is still too close to the entry marker, move only these coords in config.lua:
QBWeed.Processing.Coords
QBWeed.ExtractionPress.Coords
