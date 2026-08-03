Hallowed Hills qb-weed v40 - Farm Dealer Cash / Bank Payments

Changes
-------
- Grow supply/farm NPC now accepts both cash and bank payments.
- The player chooses Cash or Bank Account after choosing an item and quantity.
- Payment method is validated server-side; only configured cash/bank accounts can be charged.
- Failed item delivery refunds the same account that was charged.
- /weedbuy command fallback now supports:
    /weedbuy weed_ogkush_seed 1 cash
    /weedbuy weed_ogkush_seed 1 bank

Configuration
-------------
Edit QBWeed.SeedDealer in config.lua:
    DefaultPaymentMethod = 'cash',
    PaymentMethods = {
        { account = 'cash', label = 'Cash' },
        { account = 'bank', label = 'Bank Account' },
    },

Retained Features
-----------------
- v39 real named-strain breeding map.
- Seed/raw/1oz/1g package audit.
- Female quality yields from 3 to 16.
- Full pollinated female flower yield.
- Male seed-only harvest.
- Plant stacking fix.
- Admin-only weedset controls.
