HH qb-weed v6 seed/save fix

Fixes the common DB total=0 after planting issue when the server is using the generic weed_seeds item or an inventory callback that does not pass item data cleanly.

Changes:
- Server now accepts either strain seeds like weed_ogkush_seed or generic weed_seeds.
- If the useable item callback does not pass item.name, the server searches the player inventory for a valid seed.
- Added /weedplant [strain] command as a fallback test/use path. It still requires a seed in inventory and still removes one seed.
- Better error message if seed removal fails.

Test commands:
/giveitem <id> weed_seeds 1
/weedplant ogkush
/weeddb
/weedreload
/weeddebug

If /weeddb stays total=0, check server console for the new qb-weed placePlant rejection line.
