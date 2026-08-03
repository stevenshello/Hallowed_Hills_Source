HH qb-weed + hallowed_hills lab item balance

This patch keeps qb-weed growing items, fixes empty_weed_bag weight, and makes HH lab products sane for qb-inventory:
- empty_weed_bag = weight 1
- marijuana = weight 10 and unique true for metadata grams
- joint = weight 10 and unique true for strain metadata
- rolling_paper = weight 5
- weed_wax / hh_wax = weight 100 and unique true

Restart after replacing qb-core:
restart qb-core
restart qb-inventory
restart hallowed_hills
