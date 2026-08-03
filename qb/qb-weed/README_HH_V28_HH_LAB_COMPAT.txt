HH v28 - Grow-only qb-weed + Hallowed Hills lab compatibility

This qb-weed build is intentionally the refined grow-side resource only.

qb-weed owns:
- seed planting
- grow-anywhere/outdoor plants
- staged plant props
- nutrition/fertilizer
- harvest
- pollination / hybrid seed genetics
- grow supply dealer

hallowed_hills owns:
- weed lab entry/exit
- 1oz drying/processing into metadata marijuana
- weed wax press
- weed rolling table
- non-weed drug labs/business systems

Disabled in qb-weed to prevent duplicate prompts/scripts fighting:
- QBWeed.Processing.Enabled = false
- QBWeed.ExtractionPress.Enabled = false
- QBWeed.RollingStation.Enabled = false
- QBWeed.LabExit.Enabled = false

Server order:
ensure oxmysql
ensure qb-core
ensure qb-inventory
ensure qb-target
ensure PolyZone
ensure qb-weed
ensure hh_chemical_robbery
ensure hallowed_hills
