HH qb-weed v30 - Plant Stacking / Duplicate Prop Fix

Fixed:
- Prevents overlapping world-plant refresh callbacks from spawning the same saved plant more than once.
- Adds in-flight spawn locks and generation invalidation when plant props are refreshed/cleared.
- /weedrespawn now clears older duplicate local plant props near known plant records before rebuilding.
- Added /weedcleanprops as a one-time cleanup command for already stacked visual props.

Install:
- Replace the qb-weed resource with this version and restart qb-weed.
- Stand near affected plants and run /weedcleanprops once (or /weedrespawn).

Notes:
- This fixes stacked/duplicate visual props. It does not delete legitimate saved plants from SQL.
- Pollination, unprocessed weed output, extraction press, rolling station, and lab chain remain intact.
