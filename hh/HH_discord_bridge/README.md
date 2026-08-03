# HH_discord_bridge

QBCore/FiveM logging resource + Discord command bridge.

## What it does

- Logs major server activity to Discord webhooks:
  - joins/leaves
  - chat
  - deaths/kills (`baseevents`)
  - resource start/stop
  - optional explosion events
- Exposes HTTP endpoints for a Discord bot to run safe in-game actions.

## Files

- `fxmanifest.lua`
- `config.lua`
- `server.lua`
- `bot/` (Discord bot Node app)

## 1) FiveM setup

1. Put this resource in your server resources folder.
2. Open `config.lua` and set:
   - `Config.Webhooks.*` with your Discord webhook URLs.
   - `Config.BotApi.ApiToken` to a long random secret.
3. In your `server.cfg`, add:
   - `ensure baseevents`
   - `ensure HH_discord_bridge`

## 2) Discord webhook setup

For each log category you want:

1. In Discord channel settings -> Integrations -> Webhooks.
2. Create webhook.
3. Copy URL.
4. Paste into `Config.Webhooks` in `config.lua`.

If you only want one channel for everything, set only `default`.

## 3) Discord bot setup

### Create bot in Discord Developer Portal

1. Go to https://discord.com/developers/applications
2. New Application -> Bot.
3. Copy bot token.
4. In **Privileged Gateway Intents**, enable **Message Content Intent**.

### Invite bot

Use OAuth2 URL Generator:

- Scopes: `bot`
- Bot permissions (minimum):
  - Read Messages/View Channels
  - Send Messages
  - Read Message History

Invite to your server.

## 4) Run bot service

1. Open terminal in `bot/`.
2. Install deps:
   - `npm install`
3. Create `.env` based on `.env.example`.
4. Set:
   - `DISCORD_BOT_TOKEN`
   - `FIVEM_API_BASE` (example: `http://127.0.0.1:30120/HH_discord_bridge`)
   - `FIVEM_API_TOKEN` (must match Lua config)
5. Start bot:
   - `npm start`

## 5) Bot commands

Default prefix is `!f`.

- `!f help`
- `!f status`
- `!f players`
- `!f announce <message>`
- `!f kick <id> [reason]`
- `!f exec <server command>`

`exec` is restricted by `AllowedServerCommandPrefixes` in `config.lua`.

## Security notes

- Keep `ApiToken` secret.
- Restrict Discord command access with:
  - `Config.BotApi.AllowedDiscordIds` (Lua)
  - `BOT_ALLOWED_USER_IDS` and/or `BOT_ALLOWED_ROLE_ID` (bot env)
- Do not allow unrestricted `exec` in production.

## Extending logs

Use this event or export from other resources to log custom actions:

- Event: `hh_discord_bridge:server:log`
- Export: `exports['HH_discord_bridge']:Log(category, title, message, fields)`

Example fields entry:

```lua
{
  { name = 'Player', value = 'John (12)', inline = true },
  { name = 'Action', value = 'Moved item', inline = false }
}
```
