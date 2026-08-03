HH V33 - Visible version marker fix

Fixes a packaging mistake where the v32 quality-yield build still identified itself as hh-v31-cross-seed-priority-fix in fxmanifest.lua.

Included cumulative features:
- Plant stacking/spawn-lock cleanup fix from v30.
- Cross-strain pollination priority and same-strain upgrade support from v31.
- Quality yield scaling from 3 to 16 unprocessed 1oz units from v32.

Verification after restarting qb-weed:
Server console prints:
[qb-weed][HH] Loaded build: hh-v33-quality-yield-visible-version-fix | Cross seed priority: ON | Plant stacking fix: ON | Quality yield: 3x to 16x
