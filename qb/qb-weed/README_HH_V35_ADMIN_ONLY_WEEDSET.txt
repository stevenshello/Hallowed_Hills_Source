Hallowed Hills qb-weed v35 - Admin Only Weedset Controls
=========================================================

Changes
-------
- Moved /weedsetready, /weedsetmale, and /weedsetfemale registration to the server.
- Added /weedset ready|male|female as a matching admin-only shortcut.
- Commands now require QBCore admin, QBCore god, or their applicable ACE permission before the client is asked for the nearby plant.
- Kept server-side permission validation on the actual database update events to prevent manual event abuse.
- Includes all v34 plant stacking, hybrid seed, and 3-to-16 full quality yield changes.

Commands
--------
/weedset ready       Force the nearest plant ready for harvest.
/weedset male        Force the nearest plant to male.
/weedset female      Force the nearest plant to female.

Existing aliases remain available to admins:
/weedsetready
/weedsetmale
/weedsetfemale

Allowed permission paths
------------------------
- QBCore permission: admin
- QBCore permission: god
- ACE: command.weedsetready for ready
- ACE: command.weedsetgender for male/female
