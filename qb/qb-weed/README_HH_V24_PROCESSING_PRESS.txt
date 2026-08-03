# HH qb-weed v24 - 1oz bags, 1g processing, extraction press

Changes:
- Harvested plants now output strain **1oz bags** instead of 2g bags.
- Processing table at `1039.1407, -3206.5381, -38.1663, 90.9220` breaks 1oz bags into 28x 1g bags.
- Extraction press at `1034.6504, -3206.7688, -38.1763, 70.0566` consumes any available 1oz and 1g strain bags.
- Extraction press outputs `weed_wax` by default: 28g input -> 4x wax.
- Old lab breeding station at `1036.7397, -3205.0166, -38.1722, 334.0591` is disabled/removed. Breeding remains plant pollination based.

Commands:
- `/weedprocess` near the processing table.
- `/weedpress` near the extraction press.

Config:
- `QBWeed.Packaging.OunceGrams = 28`
- `QBWeed.Processing.OutputGramAmount = 28`
- `QBWeed.ExtractionPress.InputGrams = 28`
- `QBWeed.ExtractionPress.OutputAmount = 4`
