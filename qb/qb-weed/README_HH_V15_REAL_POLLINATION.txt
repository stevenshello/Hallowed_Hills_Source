HH v15 Real Pollination
=======================

This build adds a real pollination layer to the grow-anywhere qb-weed resource.

How it works:
- Plants still randomly spawn as male/man or female/woman.
- Male plants become pollen sources once they reach Config.Pollination.MinMaleGrowth.
- Female plants can be pollinated once they reach Config.Pollination.MinFemaleGrowth.
- The server checks pollination every Config.Pollination.CheckEveryMinutes.
- A male plant pollinates unpollinated female plants in the same building/world bucket within Config.Pollination.Distance.
- Pollinated females save these SQL fields:
  - pollinated = 1
  - pollinated_by = male plant id
  - pollinated_sort = male strain

Gameplay balance:
- Unpollinated female = better bud yield, low seed return.
- Pollinated female = lower bud yield, much higher seed return.
- Male plant = pollen source, low/no bud, some seed return.
- Cross-strain pollination can return a few pollen-strain seeds as a simple hybrid stand-in.

New config:
QBWeed.Pollination = {
    Enabled = true,
    CheckEveryMinutes = 5,
    Distance = 8.0,
    MinMaleGrowth = 25,
    MinFemaleGrowth = 25,
    PollinatedBudMultiplier = 0.60,
    UnpollinatedFemaleSeedMin = 0,
    UnpollinatedFemaleSeedMax = 2,
    PollinatedFemaleSeedMin = 6,
    PollinatedFemaleSeedMax = 12,
    MaleBudMin = 0,
    MaleBudMax = 2,
    MaleSeedMin = 1,
    MaleSeedMax = 4,
    CrossSeedChance = 50,
    CrossSeedMin = 1,
    CrossSeedMax = 3,
}

New/updated commands:
/weedpollinate - Admin/dev command. Forces a pollination check now.
/weeddb - Shows total, outside, pollinated, legacy, and nearby plant counts.
/weeddebug - Shows closest plant gender and pollination status.

SQL:
The resource auto-adds the required columns on restart when QBWeed.AutoFixDatabase = true.
If you need manual SQL, add:
ALTER TABLE house_plants ADD COLUMN pollinated tinyint(1) NOT NULL DEFAULT 0;
ALTER TABLE house_plants ADD COLUMN pollinated_by varchar(50) DEFAULT NULL;
ALTER TABLE house_plants ADD COLUMN pollinated_sort varchar(50) DEFAULT NULL;

Install:
1. Replace resources/[qb]/qb-weed/ with this folder.
2. Run: refresh
3. Run: restart qb-weed
4. Plant at least one male and one female near each other.
5. Let both reach the configured minimum growth or use /weedsetready for testing.
6. Run /weedpollinate to test immediately, or wait for the server cycle.
