Hallowed Hills qb-weed metadata item update

Changed shared/items.lua:
- marijuana unique=true
- weed_brick unique=true

Why:
qb-inventory can merge non-unique items by name. Weed strains use metadata, so unique=true keeps OG Kush, Purple Haze, quality %, ounces, mix parents, and brick strain data from overwriting each other.

Added legacy qb-weed dash aliases if missing:
- weed_og-kush_seed / weed_og-kush
- weed_purple-haze_seed / weed_purple-haze
- weed_white-widow_seed / weed_white-widow

The main HH metadata key is still normalized to no-dash:
- weed_ogkush
- weed_purplehaze
- weed_whitewidow
