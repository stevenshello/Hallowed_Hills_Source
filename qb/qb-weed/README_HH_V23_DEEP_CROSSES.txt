HH v23 Deep Cross Pack

Adds selected second-generation / back-cross breeding while preventing unlimited raw item-name spaghetti.

Key config changes:
- QBWeed.HybridBreeding.AllowHybridReCross = true
- QBWeed.HybridBreeding.FallbackRawCrosses = false
- QBWeed.HybridBreeding.RegistrationPasses = 4
- QBWeed.BreedingPool includes base strains plus first-gen hybrids only.

Result:
- Base x base still creates v22 named strains like White Russian, White OG, Skunk 47.
- First-gen hybrid x base/first-gen can now create deeper named strains like Purple Russian OG, White AK OG, White Amnesia Kush, Purple OG Skunk 47, etc.
- If a pair is not listed in QBWeed.HybridBreeding.NamedCrosses, no hybrid seed is created. This keeps inventory names sane.

Install:
replace resources/[qb]/qb-weed and restart qb-weed.
