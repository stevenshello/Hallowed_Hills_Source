Hallowed Hills - hh_businesses v3 Weed Shop Self-Serve Kiosk

Added
-----
- Public qb-target option: "Use Self-Serve Weed Kiosk" at the weed shop.
- The kiosk sells from actual hh_player_businesses store stock only.
- Completed retail weed products supported:
  flower/bags and generated strain variants, joints, weed_wax, hh_wax, and legacy wax.
- Wholesale bricks, seeds, and packaging supplies do not appear in the public kiosk.
- Each completed purchase decreases stock and deposits sale money into the weed shop business balance.
- Payment uses the existing business money behavior: preferred configured account, with cash/bank fallback.
- Server validates player proximity at the physical kiosk/till before allowing a purchase.
- Dynamic hybrid/wax batches already stored in stock are accepted for customer purchases.

Kiosk Location
--------------
By default the self-serve kiosk target appears at the existing weed_shop tillCoords.

To place it at its own point later, add this inside the weed_shop business entry
in Config.PlayerOwnedBusinesses.Businesses (hh_core config):

    selfServeKioskCoords = vector4(x, y, z, heading),
    selfServeKioskDistance = 2.0,

Retained
--------
- v2 wax stock withdrawal validation fix.
- Existing employee tills, billing, stock withdrawal, bagging station, and management functions.
