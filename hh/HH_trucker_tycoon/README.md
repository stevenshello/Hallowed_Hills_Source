# hd_trucker_tycoon
**Author**: https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)

Progression-based Trucker Tycoon job for HD-Core/QBCore. Includes XP→levels, distance/damage pay, random routes, deposits, qb-menu/target/progressbar UI.

## Install
1. Copy this folder to `resources/[hd]/hd_trucker_tycoon/`
2. Ensure deps (and order) in `server.cfg`:
```
ensure oxmysql
ensure qb-core
ensure qb-target
ensure qb-menu
ensure qb-progressbar
ensure hd_trucker_tycoon
```
3. Restart the server and head to **LS Docks**. Talk to the dock worker.

> If your DB boots before `MySQL.ready`, run the SQL in `sql/hd_trucker_tycoon.sql` once.

## Admin
- `/truckergivexp [id] [amount]`
- `/truckerlevel [id] [level]`

## Config
- Edit `shared/config.lua` for HQ location, payouts, XP curve, and tier unlocks.


## Hireable Drivers

This build adds a safe, server-side driver management system that does **not** spawn extra trucks or touch the job vehicle spawn flow.

Players can open the dispatcher menu and choose **Hire / Manage Drivers** to:

- Hire drivers unlocked by trucking level
- Park/reactivate hired drivers
- Fire drivers for the configured refund percentage
- Earn passive bank payouts every configured interval while online

Driver tuning lives in `shared/config.lua` under `Config.Drivers`:

- `maxOwned` controls max hired drivers per player
- `payoutIntervalMinutes` controls how often active drivers complete passive routes
- `tickMinutes` controls how often the server checks for completed driver payouts
- `maxCatchupPayouts` caps payout catch-up after restarts or long gaps
- `fireRefundPct` controls refund on firing
- `roster` controls driver names, level locks, hire costs, and payout ranges

The database table `hd_trucker_drivers` is auto-created on resource start through `server/main.lua`. The SQL file is also updated if you prefer importing manually.

## Job Variety + Selectors

This build adds a qb-menu flow for:

- Tier selection
- Job type / contract selection
- Vehicle selection
- Trailer selection for semi tiers

New tiers/jobs live in `shared/config.lua` under `Config.Tiers`.

Important safety notes:

- The original truck spawn flow is still used.
- Vehicle model loading now has a timeout so one bad model does not freeze the job start.
- If a vehicle cannot spawn, the job is cancelled and the deposit is refunded.
- Physical trailer spawning is isolated in `spawnTrailerForTruck()` and can be disabled with:

```lua
Config.TrailerSelector.spawnPhysicalTrailers = false
```

That leaves the trailer selector as a contract/load choice without spawning a physical trailer.
