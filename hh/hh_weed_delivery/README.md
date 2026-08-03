# HH Weed Delivery

Drop-in QBCore weed delivery job for Hallowed Hills.

## Features

- Spawns the Burrito with a full fuel tank using native fuel, state bag fuel, decorator fuel, and common QBCore fuel exports.

- Start NPC at `371.4579, -812.8884, 29.2900, 137.2811`
- Burrito van spawn at `365.5284, -824.6230, 29.2930, 176.7606`
- Farm supply pickup stage
- Randomized delivery drops
- Return-van completion bonus
- Leveling from 1 to 30
- Higher level routes unlock better pay and more drops
- Hireable passive drivers with claimable money every 20 minutes
- Uses `qb-menu` if available
- Uses `qb-target` if available, with fallback E-key support
- Fuel support for LegacyFuel, cdn-fuel, ps-fuel, and lj-fuel
- Vehicle key events for common QBCore key resources
- No external web files, no NUI, no GitHub junk

## Install

1. Put the folder in your server resources:

   `resources/[hallowed]/hh_weed_delivery`

2. Add this to `server.cfg` after `qb-core`, `qb-menu`, and `qb-target` if you use them:

   `ensure hh_weed_delivery`

3. Restart the server.


## Balance Notes

Manual delivery route pay is intentionally left higher because this is an illegal, multi-step job with farm pickup, deliveries, van risk, and return requirements.

Passive driver income has been nerfed so it supports the player without replacing active work:

- Rookie Runner: `$450` every 20 minutes
- Trusted Driver: `$950` every 20 minutes
- Veteran Distributor: `$1,700` every 20 minutes
- Max stored driver revenue: 8 intervals
- Level driver-pay boost: 0.8% per level

At level 30 with 6 veteran drivers, passive income is roughly `$12.5k` every 20 minutes instead of the original `$31k+`.

## Commands

These are fallback commands if you do not want to use target/menu:

- `/weedstart` - start a run
- `/weedinfo` - open menu / show info
- `/weeddrivers` - manage drivers
- `/weedclaim` - collect driver money
- `/weedcancel` - cancel current run

## Tuning

Everything important is in `config.lua`:

- NPC location
- Burrito spawn
- Farm pickup location
- Delivery drops
- Pay account
- Leveling curve
- Route tier pay
- Driver costs
- Driver passive payouts
- Max drivers by level

## Notes

This job uses metadata instead of SQL:

- `hh_weed_delivery_xp`
- `hh_weed_delivery_level`
- `hh_weed_drivers`
- `hh_weed_driver_last`

That keeps install simple and avoids database migrations.
