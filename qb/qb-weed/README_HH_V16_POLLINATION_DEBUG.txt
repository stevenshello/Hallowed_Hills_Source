HH v16 Pollination Debug / Testing Fix

This version keeps real pollination from v15 and adds better testing tools so a 0 pollination result is easier to understand.

Pollination only happens when all conditions are true:
- At least 1 male plant exists.
- At least 1 female plant exists.
- Both are at/above QBWeed.Pollination.MinMaleGrowth / MinFemaleGrowth, default 25%.
- They are in the same grow bucket.
- They are within QBWeed.Pollination.Distance, default 8.0m.
- The female is not already pollinated.

New commands:
/weedpollinationdebug  Shows counts/reasons and prints the closest pair to F8.
/weedsetmale           Sets nearest test plant to male/man.
/weedsetfemale         Sets nearest test plant to female/woman.

Testing flow:
1. Plant two plants close together.
2. Stand near one and run /weedsetmale.
3. Stand near the other and run /weedsetfemale.
4. Make sure both are 25%+ growth, or use /weedsetready for quick dev testing.
5. Run /weedpollinationdebug.
6. Run /weedpollinate.

If /weedpollinate says 0, run /weedpollinationdebug. It will say if plants are too young, same sex, too far apart, or already pollinated.
