HH v11 Proper Growth Stages
===========================

This version fixes the old confusing stage behavior where a plant could show a late/final stage while only being 6-9% grown.

Growth is now one clean TOTAL bar from 0 to 100:

0-9%    Germination
10-24%  Seedling
25-44%  Vegetative
45-64%  Early Flowering
65-79%  Mid Flowering
80-94%  Late Flowering
95-99%  Ripening
100%    Ready for harvest

Important behavior:
- A plant can only be harvested at 100% growth.
- Stage props are selected from the total progress threshold, not just the raw SQL stage column.
- Old weird plants like stage 7 / 9% get normalized back to the proper stage on restart.
- Admin command /weedfixstages also repairs existing plants manually.

Useful commands:
/weeddb
/weeddebug
/weedreload
/weedrespawn
/weedfixstages
/weedsetready

Tuning is in config.lua:
QBWeed.GrowthTick = 5.0
QBWeed.Progress.min = 4
QBWeed.Progress.max = 7

Default growth time is roughly 75-125 minutes depending on random growth rolls and plant health.
