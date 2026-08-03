HH v17 Pollination Command/Debug Fix

Fixes:
- /weedpollinate now has a client event + server command fallback.
- /weedpolldebug, /weedpollstatus, and /weedpollinationdebug now print useful output to F8 and server console.
- If pollination finds 0 plants, it now tells you WHY: no male, no female, too young, too far, bad bucket, etc.
- Gender detection now accepts man/male/m and woman/female/f for older database rows.
- Pollination update now safely reports SQL column problems instead of silently dying.

Testing commands:
/weedpolldebug
/weedpollinate
/weedsetmale
/weedsetfemale
/weedsetready
/weedrespawn

Pollination still requires by default:
- 1 male plant
- 1 female plant
- both 25%+ grown
- within 8 meters
- same grow bucket
- female not already pollinated

Config:
QBWeed.DevCommands = true
QBWeed.Pollination.DebugCommandsAdminOnly = false
QBWeed.Pollination.ManualCheckAdminOnly = false

Set those stricter after testing if needed.
