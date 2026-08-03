HH Weed Items Patch

This qb-core copy was patched for the updated qb-weed grow-anywhere/shop script.

Added to shared/items.lua:
- weed_ogkush_seed
- weed_amnesia_seed
- weed_skunk_seed
- weed_ak47_seed
- weed_purplehaze_seed
- weed_whitewidow_seed
- weed_ogkush
- weed_amnesia
- weed_skunk
- weed_ak47
- weed_purplehaze
- weed_whitewidow

Also changed the generic weed_seeds item to useable=true so inventory use behavior is safer.

Restart order after install:
refresh
restart qb-core
restart qb-inventory
restart qb-weed

Test:
/giveitem 1 weed_ogkush_seed 1
/weedbuy weed_ogkush_seed 1
