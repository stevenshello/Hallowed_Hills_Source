Hallowed Hills qb-weed breeding metadata update

Added item:
- weed_hybrid_seed (unique = true)

Why unique matters:
Hybrid seeds carry metadata: strain, strainLabel, parent_female, parent_male, parentStrains, quality, generation, and expected quality range.
If this item is not unique, qb-inventory can stack different hybrid seeds together and destroy/merge that metadata.

Note:
qb-weed still controls planting/growth. This HH update creates metadata-rich hybrid seed items at the HH weed breeding table. Full custom hybrid planting requires qb-weed to read metadata seeds or a later qb-weed patch.
