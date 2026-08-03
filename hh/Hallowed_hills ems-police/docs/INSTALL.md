# Install - Hallowed Hills EMS/Police Pack

1. Copy this resource into your FiveM resources folder.
2. Ensure it in `server.cfg` after qb-core:
   - `ensure "Hallowed_hills ems-police"`
3. Merge `shared/items.lua` item definitions into your `qb-core/shared/items.lua`.
4. Add inventory images for each item listed in `config.lua`.
5. Wire tourniquet logic to your injury script in `server/main.lua`.
6. Wire breaching logic to your door/lock script in `server/main.lua`.
7. Confirm dispatch tuning in `config.lua`:
   - `Config.Dispatch.enabled`
   - `Config.Dispatch.minIntervalSec` / `maxIntervalSec`
   - `Config.Dispatch.assignmentTimeoutSec`
   - `Config.Dispatch.requireOnDuty`

## Commands
- `/resolvedispatch` - resolves your active random dispatch when you reach the marked location.
- `/startpatrol` or `/patrol` - optional fallback manual patrol route (only if `Config.Dispatch.allowManualPatrolCommand = true`).
- `/cancelpatrol` - cancels your current manual patrol.
- `/removecheckpointprop` - removes nearest placed cone/barrier/caution asset.

## Included systems
- Tourniquet usable item (hook point for bleed control)
- Entry tool usable item (hook point for door breaching)
- Police shield toggle item
- Checkpoint deployables (cone/barrier/caution)
- Random timed EMS/Police dispatch assignments:
  - Server picks a random interval, then spawns a random job call.
  - A random eligible on-duty unit for that job is selected.
  - Assigned player receives map blip + waypoint.
  - Player completes call with `/resolvedispatch` for configured reward.
  - Unresolved calls auto-timeout/cancel.

## Notes
- If your framework does not like spaces in resource folder names, rename folder to something like `hallowed_hills_ems_police` and update `ensure` accordingly.
- If your manual patrol waypoint gets cleared (map/GPS behavior), run `/patrol` again to re-mark the current checkpoint waypoint.
