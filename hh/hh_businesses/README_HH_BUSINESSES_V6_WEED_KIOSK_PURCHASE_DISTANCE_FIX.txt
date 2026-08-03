Hallowed Hills - hh_businesses v6 Weed Kiosk Purchase Distance Fix

Fix
---
The self-serve kiosk menu could open normally, but a purchase was blocked with:
    You must be at the shop kiosk to purchase products.

Cause:
The added server-side purchase guard was too strict and could fail when FiveM
exposed the configured vector coordinate in a form the server helper did not parse,
or when the player moved a few steps while selecting a stock batch.

Changes:
- Safely reads table/vector/vector-userdata purchase coordinates.
- Permits purchases while within 10 meters of the kiosk/till.
- If no server-readable kiosk/till point exists, preserves the original working till
  purchase behavior rather than rejecting every sale, and prints one console warning.
- Logs a server diagnostic only when an actual too-far purchase is rejected.

Retained:
- Original Weed Shop Till menu.
- Self-Serve Weed Kiosk using real shop inventory.
- Seed strain labels in sell/store stock menus.
- Wax stock withdrawal support.
- Business balance credit on kiosk purchases.

Install:
    restart hh_businesses
