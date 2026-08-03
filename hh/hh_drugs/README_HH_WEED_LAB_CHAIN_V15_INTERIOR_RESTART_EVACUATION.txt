Hallowed Hills - hh_drugs v15 Processing Interior Restart Evacuation

- Tracks live occupants of weed/drug processing interiors.
- Returns tracked occupants outside and resets their bucket when hh_drugs stops.
- Performs an immediate client-side position evacuation before exit targets vanish.
- Keeps recovery-on-load behavior for full-server restarts or interrupted shutdowns.
- Leaves private warehouse shell evacuation to hh_private_shells v2.

Install this with hh_private_shells v2 when private processing access is enabled.

- Clears stale private-shell return memory when a private processing occupant is forced out by a restart.
