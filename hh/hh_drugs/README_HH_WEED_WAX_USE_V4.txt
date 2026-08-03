Hallowed Hills - Usable Wax V4 Direct Inventory Bridge
======================================================

Fixes wax showing a Use option but doing nothing when selected in qb-inventory.

Changed:
- Adds an hh_drugs server export used directly by qb-inventory for cannabis wax use.
- Keeps QBCore usable registration as a fallback, but no longer relies on registration/load order.
- Supports weed_wax, hh_wax, and legacy wax aliases.
- Item is still removed only after the dab progress completes; cancelling does not consume wax.
- If qb-core runtime item updates are unavailable, wax use still functions through the direct bridge.

Required companion resource:
- qb-inventory_HH_usable_wax_direct_use_v2 or later

Restart order:
restart hh_drugs
restart qb-inventory

A full reconnect after replacing qb-inventory is recommended because it contains client/NUI files.
