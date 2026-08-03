Hallowed Hills - hh_businesses v4 Weed Shop Till + Self-Serve Kiosk

Fix
---
v3 created the kiosk target on top of the existing till target whenever no
separate kiosk coordinate was configured. In qb-target, those overlapping
zones could hide the original till interaction.

v4 keeps the original till menu and adds the kiosk without replacing it.

Behavior
--------
Without separate kiosk coordinates:
- Third-eye the weed shop till.
- You will see both:
    Open Weed Shop Till
    Use Self-Serve Weed Kiosk

With separate kiosk coordinates configured:
- The original till remains at tillCoords.
- The self-serve kiosk appears only at selfServeKioskCoords/kioskCoords.

Optional separate kiosk placement:
    selfServeKioskCoords = vector4(x, y, z, heading),
    selfServeKioskDistance = 2.0,

Retained from v3
----------------
- Customer purchases come from actual shop inventory.
- Finished weed products, hybrid packages, joints, and wax are kiosk-sellable.
- Seeds/bricks/supplies are not public kiosk stock.
- Purchases pay into business balance.
- Server-side distance validation.
- Wax stock withdrawal validation fix.
