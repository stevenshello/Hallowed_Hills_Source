# hd_pawnrobbery
Gang-owned pawn shop + house robbery loop with premium selling and society funds integration.

## Features
- Gang can **purchase** the pawn shop MLO for `$50,000,000` (configurable).
- Owner gang members can **Start Robbery Route**: spawns a Burrito and assigns random houses.
- **Crowbar**-based pry (60s progress, configurable) with robust nil-safety.
- **Loot** items matched to your qb-pawnshop config.
- **Premium Selling**: +50% payout to the seller; 75% of the markup is deposited to society funds.
- Integrates with **qb-management** if present; otherwise falls back to a local SQL account.
- Optional **qb-target**, **qb-menu**, **qb-progressbar**, with **ox_lib** fallbacks.

## Install
1. Copy folder to `resources/[hd]/hd_pawnrobbery`.
2. Add to `server.cfg`:
   ```
   ensure hd_pawnrobbery
   ```
3. Run the SQL in `sql/hd_pawnrobbery.sql`.
4. (Optional) Add/verify items in `qb-core/shared/items.lua`:
   ```lua
   ['crowbar'] = {name = 'crowbar', label = 'Crowbar', weight = 500, type = 'item', image = 'crowbar.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Solid pry bar for… legitimate work.'},
   ['goldbar'] = {name = 'goldbar', label = 'Gold Bar', weight = 1000, type = 'item', image = 'goldbar.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Heavy.'},
   ['diamond'] = {name = 'diamond', label = 'Diamond', weight = 100, type = 'item', image = 'diamond.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Shiny.'},
   ['electronickit'] = {name = 'electronickit', label = 'Electronic Kit', weight = 200, type = 'item', image = 'electronickit.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Useful parts.'},
   ['tv'] = {name = 'tv', label = 'Television', weight = 5000, type = 'item', image = 'tv.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = '4K maybe.'},
   ['radio'] = {name = 'radio', label = 'Radio', weight = 1200, type = 'item', image = 'radio.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Vintage vibes.'},
   ['vase'] = {name = 'vase', label = 'Vase', weight = 700, type = 'item', image = 'vase.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Don't drop it.'},
   ['goldchain'] = {name = 'goldchain', label = 'Gold Chain', weight = 150, type = 'item', image = 'goldchain.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Bling.'},
   ['diamond_ring'] = {name = 'diamond_ring', label = 'Diamond Ring', weight = 100, type = 'item', image = 'diamond_ring.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Engaging.'},
   ['rolex'] = {name = 'rolex', label = 'Rolex', weight = 150, type = 'item', image = 'rolex.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Tick-tock.'},
   ['tablet'] = {name = 'tablet', label = 'Tablet', weight = 500, type = 'item', image = 'tablet.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Old but gold.'},
   ['iphone'] = {name = 'iphone', label = 'iPhone', weight = 300, type = 'item', image = 'iphone.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used.'},
   ['samsungphone'] = {name = 'samsungphone', label = 'Samsung Phone', weight = 300, type = 'item', image = 'samsung.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used.'},
   ['laptop'] = {name = 'laptop', label = 'Laptop', weight = 1200, type = 'item', image = 'laptop.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Don't pawn your main rig.'},
   ```
5. Set your **pawn tablet** position in `config.lua` for your MLO.
6. Make sure your `qb-pawnshop` has those items configured to sell (non-premium).

## Usage
- Go to the pawn tablet:
  - If unowned: **Purchase** (gang boss).
  - If owned (your gang): **Start Robbery** → a Burrito spawns and a route of houses is assigned.
  - At each house: Press **E** to pry with a crowbar (60s). Receive random loot items.
  - **Premium Selling** at the tablet converts your stolen goods at +50%; 75% of the markup goes to the `Config.SocietyName` fund.
  - **Return Van** to cleanly delete the job van (and refund deposit if enabled).

## Notes
- This script is hardened to avoid nil compares and invalid entity/coord crashes.
- Optional deps: `qb-target`, `qb-menu`, `qb-progressbar`, `ox_lib`, `qb-management`.
- If `qb-management` is missing, society money falls back to the local `hd_company_accounts` table.
