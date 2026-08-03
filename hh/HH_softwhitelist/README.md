# HH_softwhitelist

Hallowed Hills soft whitelist resource for FiveM/QBCore-style servers.

Players can join before whitelist approval, but restricted players cannot use weapons/combat. Other scripts can optionally block jobs, shops, inventory, or other actions by calling the included exports/events.

## Security setup

Put secrets in `server.cfg` with `set`, **not** `setr`.

```cfg
ensure HH_softwhitelist

set softwl_bot_token "YOUR_DISCORD_BOT_TOKEN"
set softwl_guild_id "YOUR_DISCORD_SERVER_ID"
set softwl_whitelist_role_ids "WHITELIST_ROLE_ID"
set softwl_staff_role_ids "HH_TEAM_ROLE_ID"

add_ace group.admin hh_softwl.manage allow
add_ace group.admin hh_softwl.bypass allow
```

Never use `setr softwl_bot_token`. `setr` is replicated to clients.

## Commands

- `/softwl` — player refreshes their whitelist status. Has cooldown.
- `/softwldebug` — admin only, shows whitelist debug info.
- `/softwlids` — admin only, shows identifiers.
- `/softwllinkset [serverId] [discordId]` — admin/console only, creates a manual fivem-to-discord link.
- `/softwllinkshow` — admin only, shows your manual link.

## Server exports

```lua
local restricted = exports['HH_softwhitelist']:IsRestricted(src)
local whitelisted = exports['HH_softwhitelist']:IsWhitelisted(src)
local reason = exports['HH_softwhitelist']:GetReason(src)
local allowed, blockReason = exports['HH_softwhitelist']:CanPerformAction(src, 'open_inventory')
```

Example job/shop/inventory gate:

```lua
if exports['HH_softwhitelist']:IsRestricted(source) then
    TriggerClientEvent('hh_softwl:notify', source, 'Restricted mode: whitelist approval required.', 'error')
    return
end
```

## Optional client action event

Client script:

```lua
local requestId = GetGameTimer()
TriggerServerEvent('hh_softwl:checkAction', 'open_inventory', requestId)

RegisterNetEvent('hh_softwl:clientActionResult', function(actionName, allowed, reason, id)
    if id ~= requestId then return end
    if not allowed then return end

    -- Continue action here.
end)
```

## links.json note

`links.json` is created automatically only when `/softwllinkset` is used. It stores manual fivem-to-discord mappings and is intentionally listed in `.gitignore`. It is not required in the resource zip.

## Weapon handling

This version does **not** remove player weapons. Restricted players are forced unarmed and combat controls are blocked. That means QBCore/ox_inventory weapons should not disappear if Discord API has a bad moment.
