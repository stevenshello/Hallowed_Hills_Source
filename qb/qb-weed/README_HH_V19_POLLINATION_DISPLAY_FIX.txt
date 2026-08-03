HH v19 - Pollination Display Refresh Fix

Fixes the case where /weedpollinate reports "Pollinated 1 female plant(s)" but the plant text still says Unpollinated.

Changes:
- Accepts pollinated values returned by oxmysql as true/false, 1/0, or string values.
- Immediately pushes the updated female plant row to all clients after pollination.
- Adds a silent client update event so text refreshes without needing /weedreload.

Install:
1. Replace resources/[qb]/qb-weed with this folder.
2. Run: refresh
3. Run: restart qb-weed

Test:
/weedpollinate
/weedpolldebug
/weedreload  (optional, should no longer be required)
