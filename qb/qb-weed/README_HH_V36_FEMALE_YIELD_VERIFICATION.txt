Hallowed Hills qb-weed v36 - Female Yield Verification / Male Seed-Only Harvest
==============================================================================

Why this patch exists
---------------------
The v35 code already returns 3 to 16 raw flower items from FEMALE plants.
The only built-in harvest path that could return exactly 1 raw flower was a MALE plant,
which was configured for 0 to 1 bud while primarily serving as a pollen/seed plant.
This made yield testing look broken when the nearest/test plant happened to be male.

Changes
-------
- Male plants now return seeds only and 0 unprocessed flower.
- Female plants retain quality-driven 3x to 16x unprocessed flower output.
- Pollinated females retain full quality flower yield plus hybrid seed behavior.
- Added admin-only /weedset maxfemale test action. It sets the nearest plant to:
  female, 100% health/quality, 100% growth, ready for harvest.
- Startup console identifies this exact build and confirms male flower yield is 0.

Verification
------------
1. Stand beside a plant as admin.
2. Run: /weedset maxfemale
3. Harvest the plant.
4. You should receive 16x matching unprocessed flower.
5. With hh_drugs v10 or newer, process at the 1oz station to receive 16x 1oz bags.

Admin commands
--------------
/weedset ready
/weedset male
/weedset female
/weedset maxfemale

Permissions
-----------
QBCore admin or god, or ACE command.weedsetready / command.weedsetgender as appropriate.
