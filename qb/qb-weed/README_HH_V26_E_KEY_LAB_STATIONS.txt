HH v26 - E Key Lab Stations

This build changes the marijuana processing lab stations back to E.

Fixes/changes:
- Weed processing table now shows [E] Break Down 1oz Weed Bags.
- Extraction press now shows [E] Use Extraction Press.
- Adds GuardLegacyEPrompt to both stations.
- When standing in the weed station zone, the script disables the normal E control locally and reads disabled-E itself.
- This helps stop older marijuana processing entrance/teleport markers from stealing E and sending the player back through the lab entrance loop.
- If the old entry marker still fires, move the Processing/ExtractionPress Coords a little farther from the old marker or disable that old marker in the other marijuana processing resource.

Commands still available:
/weedprocess
/weedpress
/weedstations

Install:
1. Replace resources/[qb]/qb-weed with this folder.
2. Run refresh.
3. Run restart qb-weed.
