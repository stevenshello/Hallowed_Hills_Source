HH v29 - Unprocessed harvest chain for Hallowed Hills lab

qb-weed now owns the grow-side portion of the new chain:
- Harvested plants output strain-aware unprocessed weed items, for example weed_ogkush_unprocessed.
- Harvest no longer consumes Empty Weed Bags.
- Generated items show as "<Strain> Unprocessed Weed" in inventory.
- Existing generated 1oz and 1g strain package definitions remain available for hh_drugs lab output.

Lab station conversion is implemented in the matching hh_drugs update.

Generated package items are registered through qb-core's AddItem export so hh_drugs can see them after qb-weed starts.
