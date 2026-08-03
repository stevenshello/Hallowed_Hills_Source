HH v9 - Stage / Harvest Visual Fix

Fixes the issue where a plant can say Ready to Harvest but still visually look like the tiny germination pot.

Cause:
Older patch builds kept the original spawned object forever. SQL stage/progress updated correctly, but the client never deleted/rebuilt the prop when the stage model changed.

Changes:
- Plant props now respawn when SQL stage/model changes.
- Added /weedrespawn to force delete/rebuild nearby weed props.
- /weeddebug now shows the closest plant stage/progress.
- /weeddb F8 output now includes stage, progress, food, and health.
- Final growth stage now stores progress=100 for clearer status.
- Added admin test command /weedsetready while standing next to a plant.

Commands:
/weeddebug
/weeddb
/weedreload
/weedrespawn
/weedsetready  -- admin/god/ACE command.weedsetready only

Harvest:
Stand near a ready plant with empty_weed_bag in inventory and press E.
