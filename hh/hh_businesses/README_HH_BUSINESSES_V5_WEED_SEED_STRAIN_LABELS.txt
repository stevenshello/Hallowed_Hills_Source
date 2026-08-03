Hallowed Hills - hh_businesses v5 Weed Seed Strain Labels

Fix
---
The weed shop prices all seeds through the generic `weed_seeds` catalog row.
Previously this also forced every seed stack in the UI to display as "Weed Seeds",
even when the actual inventory item was a specific strain seed.

Now shown correctly in:
- Weed Shop > Sell Products
- Weed Shop > Store Stock after seeds have been sold into the shop
- The success notification when a player sells seeds

Examples:
- White Widow Seeds x12 | Strain: White Widow
- Amnesia Kush Seeds x20 | Strain: Amnesia Kush
- Runtz Seeds x4 | Strain: Runtz

Legacy Generic Seeds
--------------------
Very old stacks using the plain `weed_seeds` item have no stored strain identity.
Under the current qb-weed v40 configuration, those seeds grow the default OG Kush
strain, so they display as:
- OG Kush Seeds (Legacy Generic)

Retained Features
-----------------
- Original weed store till menu.
- Self-serve weed kiosk for finished retail products.
- Wax stock withdrawal fix.
- Existing business ownership, employee, stock, and billing behavior.

Install
-------
Replace the hh_businesses resource and run:
    restart hh_businesses

No database reset is needed. Existing specific-strain stored batches will show
their proper seed names after restart.
