# HH_casino

Hallowed Hills Casino rebuild for QBCore.

## What changed in v2.1.0

- Removed coordinate-based qb-target zones for casino actions.
- Removed the slot coordinate scanner/radius target system.
- Staff interactions now use `AddTargetEntity` on the spawned casino ped.
- Slots, blackjack, three-card poker, roulette, and Inside Track now use `AddTargetModel` so the target attaches to the real casino table/machine entity.
- Debug is disabled by default in `config.lua`.

## Dependencies

- qb-core
- qb-inventory
- qb-menu
- qb-input
- qb-target

## Install

1. Drop `HH_casino` into your resources folder.
2. Make sure your casino chip item exists as `casinochips`, or change `Config.ChipItem`.
3. Add `ensure HH_casino` after the dependencies in `server.cfg`.

## Target setup

Targets are configured in `Config.EntityTargets`. Add or remove casino prop model names there if your casino/MLO uses different object models.

Staff peds still use spawn coordinates because an entity has to be created somewhere, but the qb-target interaction is attached to the ped entity, not a coordinate box.


## Cashier / Poker Chips

This build includes a casino cashier ped that is targeted with `qb-target:AddTargetEntity` instead of a coordinate box zone.

Cashier options:
- Buy Poker Chips with cash.
- Buy Poker Chips with bank money.
- Sell Poker Chips back for cash or bank depending on `Config.Cashier.sellAccount`.
- Use preset bundles or enter a custom amount.

Config knobs:
- `Config.ChipItem = 'casinochips'`
- `Config.ChipPrice = 1`
- `Config.CashierSellRate = 1`
- `Config.DefaultChipBundles = { 100, 500, 1000, 5000, 10000 }`
- `Config.Cashier.maxTransactionChips = 100000`

If your server does not already have the chip item, copy the entry from:
`install/qb-core-items.lua`
into:
`qb-core/shared/items.lua`

Then restart `qb-core`, `qb-inventory`, and `HH_casino`.

## Betting defaults

All casino betting inputs now open with the configured minimum bet already filled in:

- Slots: `Config.Slots.minBet`
- Three Card Poker: `Config.ThreeCardPoker.minBet`
- Blackjack: `Config.Blackjack.minBet`
- Inside Track: `Config.HorseRacing.minBet`

The client also shows min/max limits before sending the wager, and the server still validates every bet.


## NPC / ped clipping fix

This build no longer spawns casino NPCs at `Z - 1.0`. Peds now spawn at the exact `vector4` Z from `Config.Peds`, plus optional `zOffset`.

Useful tuning commands in-game:

- `/hhcasinoped where` - stand where the cashier should be and print a ready-to-paste `vector4(...)` in F8.
- `/hhcasinoped list` - print all spawned casino ped locations.
- `/hhcasinoped reload` - despawn/respawn casino peds after editing config and restarting the resource.

Dealer NPCs for table games are disabled by default because gameplay targets now attach to the actual casino table/machine props. This prevents dealers from clipping into custom MLO tables. Enable them per-ped in `Config.Peds` only if you want decorative dealers.

## Decorative table dealers

Table dealer peds are enabled again for looks. They are set with `target = false`, so gameplay still uses the casino table/machine entity targets instead of coordinate zones or dealer-ped targets.

If a dealer is clipped or facing wrong, stand where that dealer should be, run `/hhcasinoped where`, then paste the printed `vector4(...)` into that dealer entry in `Config.Peds`. Keep `zOffset = 0.0` first; only bump it by tiny values like `0.05` if your MLO needs it.

## Easier payouts + readable table cards

This build adds friendlier RP-casino payout settings in `config.lua`:

- `Config.Blackjack.winPayout = 2.25`
- `Config.Blackjack.blackjackPayout = 3.0`
- `Config.Blackjack.pushPayout = 1.10`
- `Config.ThreeCardPoker.winPayout = 2.25`
- `Config.ThreeCardPoker.pushPayout = 1.10`
- `Config.ThreeCardPoker.rankWinBonus` for Pair, Flush, Straight, Trips, and Straight Flush bonuses.
- `Config.ThreeCardPoker.consolationPairOrBetter = 0.50`
- `Config.Slots.twoMatchMultiplier = 3`
- `Config.Slots.luckySevenMissRefund = true`
- `Config.HorseRacing.selectedHorseLuck = 1.25`
- `Config.HorseRacing.payoutMultiplier = 1.25`

Table card readability was also improved:

- Cards now display as `A♠`, `10♥`, `K♦`, etc. instead of cramped labels like `AS` or `10H`.
- Blackjack menu now separates dealer cards, player cards, player total, dealer total, hidden dealer card status, and payout result.
- Three Card Poker results now show the player's hand and dealer's hand on separate rows with spaced cards.

If payouts feel too generous after live testing, lower the multiplier values above instead of editing server logic.

## Lucky Wheel

The Lucky Wheel uses real casino prop/entity targets, not coordinate zones.

Default wheel prop models are registered in `Config.EntityTargets.lucky_wheel`:

- `vw_prop_vw_luckywheel_01a`
- `vw_prop_vw_luckywheel_02a`
- `vw_prop_vw_luckywheel_03a`

If your casino MLO uses a different wheel prop, add the model name to that list.

Main settings live in `Config.LuckyWheel`:

- `cooldownMinutes = 1440` makes it a once-per-day wheel.
- `spinCostChips = 0` makes the spin free. Set this higher for a paid wheel.
- `rewards = { ... }` controls weighted prizes.

Reward types supported:

- `chips`
- `cash`
- `bank`
- `item`
- `none`
- `customEvent` for your own server hook

Cooldown is saved to player metadata using `hh_casino_luckywheel_last_spin`, so it survives resource restarts.



## Casino blip stability

The casino blip is now stored and managed by the client instead of being created once and forgotten.

Config options:

```lua
Config.Blip.shortRange = false      -- show on full map instead of only nearby
Config.Blip.watchdogSeconds = 30    -- recreate the blip if another resource clears it
```

If you want the blip to only show when nearby, set `shortRange = true`. If it keeps disappearing because another map/interior script clears blips, leave the watchdog enabled.
