HH v18 Pollination SQL Update Fix
=================================
Fixes the case where /weedpolldebug shows an eligible male/female pair in range,
but /weedpollinate still reports 0 pollinated.

Change:
- Pollination UPDATE now targets the stable plant identity (plantid + building + sort)
  instead of relying only on SQL id.
- If that update affects 0 rows, it falls back to id.
- Server console now prints a clear POLLINATION WARN/ERROR if an eligible pair exists but SQL refuses to update.

Install:
1. Replace resources/[qb]/qb-weed with this qb-weed folder.
2. refresh
3. restart qb-weed

Test:
/weedpolldebug
/weedpollinate
/weedpolldebug

If successful, already=1 and the female plant should show pollinated info on reload.
