HH v31 - Cross Seed Priority Fix

Problem fixed:
- Pollination selected the closest male even when it was the same strain as the female.
- Once marked pollinated, a female could not switch to a nearby different-strain male.
- The result was ordinary parent seeds instead of named hybrid/cross-strain seeds.

Changes:
- Valid different-strain pollen sources are preferred over same-strain males.
- Females already pollinated by their own strain can upgrade to a valid named cross before harvest.
- Existing v30 plant-prop stacking protections remain included.
- Only configured named hybrid results are produced; this avoids uncontrolled inventory item names.

Testing existing plants:
1. Put a grown male of a different strain within pollination range of the female.
2. Run /weedpollinate, or wait for the pollination cycle.
3. The server console should show "cross-upgraded" for an existing same-strain pollinated female.
4. Harvest the female plant; it should return the named hybrid seed.
