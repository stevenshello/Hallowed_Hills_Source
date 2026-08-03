Hallowed Hills - hh_drugs v13 Weed Lab Bucket 0 Emergency Exit
==============================================================

Changed:
- The marijuana/weed lab interior exit marker is now created as a persistent failsafe.
- When a player is physically inside the weed lab while their process routing bucket is 0, the exit marker still appears.
- Pressing E at that failsafe exit sends the player back outside the weed lab.
- The server validates bucket 0 and proximity to the weed lab interior before allowing the emergency exit.
- Normal instanced weed lab exit behavior is unchanged.

Includes all v12 all-strain lab processing and wax-use work.

Install:
1. Replace your existing hh_drugs resource folder with this folder.
2. Run: restart hh_drugs

No qb-weed update is required for this fix.
