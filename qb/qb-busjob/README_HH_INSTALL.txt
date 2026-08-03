HH Transit Bus Job - E-Key Only / NO Depot NPC

This build intentionally does NOT spawn a bus driver NPC.
It uses an E-key depot zone only, which prevents this resource from creating a second bus driver NPC.

Install:
1. Stop your server or at least stop qb-busjob.
2. Delete the old qb-busjob folder completely.
3. Drop this qb-busjob folder in its place.
4. Make sure there is only ONE bus job resource ensured in server.cfg.
5. Start resources in this order:
   ensure qb-core
   ensure qb-menu
   ensure PolyZone
   ensure qb-busjob

Important:
- This build does NOT use ox_target.
- This build does NOT spawn a depot NPC.
- Walk to the HH Transit depot and press E to open dispatch/return the bus.
- It still cleans leftover HH depot peds from older builds on startup.
- If you still see a bus driver NPC, it is coming from another resource or a map/scenario ped, not this bus job.
