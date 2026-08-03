qb-ems
=====

Simple, pure QBCore-compatible EMS resource (prototype).
Includes:
 - death animation + periodic reset
 - cause-of-death storage + /checkpulse command
 - treatment items handlers (usable items)
 - revive/defib logic (EMS 100% success, others ~20%)
 - basic stretcher spawn/put/take/delete commands
 - server-side payouts for EMS revives
 - SQL file with items to add to your qb-core 'items' table

IMPORTANT:
1) This resource assumes you run QBCore (qb-core) and qb-inventory (or compatible).
2) You MUST add the provided SQL entries (items.sql) into your database (items table).
   Alternatively, add those items manually to your inventory system.
3) Place this folder in your resources directory and start it (ensure in server.cfg):
   ensure qb-ems

Files:
 - fxmanifest.lua
 - client/*.lua
 - server/*.lua
 - shared/config.lua
 - items.sql
 - README (this file)

This is a functional prototype. You may want to expand animations, models, and add
better syncing for production usage.

If something errors on start, open server console to see missing exports or events.
