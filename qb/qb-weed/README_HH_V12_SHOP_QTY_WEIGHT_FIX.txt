HH v12 - Shop Quantity + Weight Fix

Changes:
- Grow supply dealer now opens a quantity selector instead of forcing one-at-a-time purchases.
- Uses qb-input when available for a typed amount.
- Falls back to qb-menu quick buttons if qb-input is not installed.
- Added QBWeed.SeedDealer.MaxBuyAmount, default 100.
- Lowered weed item weights in qb-weed auto item definitions:
  * empty_weed_bag: 10
  * weed strain bags: 20
  * seeds: 10
  * fertilizer/nutrition: 250

Important:
The real inventory weights on most QBCore servers come from qb-core/shared/items.lua. Use the included patched qb-core zip or manually lower those item weights there too, then restart qb-core, qb-inventory, and qb-weed.
