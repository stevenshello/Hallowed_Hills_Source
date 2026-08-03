Hallowed Hills - hh_private_shells v2 Restart Evacuation

- Kicks players out of private warehouse interiors on hh_private_shells restart.
- Resets affected routing buckets to 0 on resource stop.
- Performs a position-validated recovery after player load/resource start for full-server restart recovery.
- Clears private-process return state before it can strand a player.

Install together with hh_drugs v15 when using private drug processing interiors.

- Provides a server-only cleanup export used by hh_drugs v15 so forced lab evacuation cannot leave a stale private-shell return behind.
