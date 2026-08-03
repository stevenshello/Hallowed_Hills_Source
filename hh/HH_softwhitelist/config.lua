Config = {}

-- Hallowed Hills Soft Whitelist
-- The bot must be in your Discord guild and have Server Members Intent enabled.
--
-- SECURITY NOTE:
-- NEVER use setr for the bot token. setr is replicated to clients.
-- Put these in server.cfg with set, not setr:
--
--   set softwl_bot_token "YOUR_DISCORD_BOT_TOKEN"
--   set softwl_guild_id "123456789012345678"
--   set softwl_whitelist_role_ids "ROLE_ID_WHITELISTED"
--   set softwl_staff_role_ids "ROLE_ID_HH_TEAM"
--
-- Legacy fallback if you only used one whitelist role before:
--   set softwl_role_id "ROLE_ID_WHITELISTED"
--
-- Recommended ACE permissions:
--   add_ace group.admin hh_softwl.manage allow
--   add_ace group.admin hh_softwl.bypass allow

-- Constant help text for restricted players.
Config.ShowHelpText = true

-- Include the exact server-side reason in player notifications.
Config.ShowExactReason = true

-- Print whitelist decisions and reasons to server console.
Config.Debug = false

-- Optional: teleport restricted players to welcome coords, or set nil to disable.
-- Example: { x = -1037.13, y = -2737.88, z = 20.17, w = 330.0 }
Config.WelcomeCoords = nil

-- Combat restriction behavior.
-- IMPORTANT: weapons are NOT removed anymore. Restricted players are forced unarmed
-- and combat controls are blocked, so QBCore/ox_inventory weapons are not eaten.
Config.ForceUnarmedWhileRestricted = true
Config.RestrictDriveBy = true
Config.WeaponBlockInterval = 0.50 -- seconds; used only to force unarmed while restricted

-- Optional action gate for other scripts.
-- Other resources can call exports['HH_softwhitelist']:IsRestricted(src) or trigger
-- hh_softwl:checkAction to block jobs/shops/inventory/etc.
Config.RequireWhitelistForActions = true
Config.ActionCheckRestrictWhenUnknown = true

-- If a player was already allowed and Discord has a temporary API issue, keep the
-- last good allowed status instead of suddenly restricting them.
Config.KeepLastGoodStatusOnApiError = true

-- Public /softwl refresh cooldown, in seconds.
Config.RefreshCooldownSeconds = 45

-- Discord invite to show in restricted messages/help text.
Config.DiscordInvite = "https://discord.gg/WFS7YtxS5e"

-- If true, players with ACE 'hh_softwl.bypass' are always whitelisted.
-- Legacy 'hd_softwl.bypass' is also accepted so old server.cfg files do not brick.
Config.AllowAceBypass = true

-- Optional: bypass the soft whitelist for specific identifiers.
-- Use full identifier strings exactly as shown by /softwlids, e.g.:
--   "license:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
--   "license2:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"
--   "fivem:8990984"
Config.BypassIdentifiers = {
    -- Friend exception / dev exception examples:
    "fivem:8990984"
}

-- If true, and no `discord:` identifier is present, resource will try a manual
-- fivem->discord mapping from links.json, set via /softwllinkset.
Config.AllowManualLinkFallback = true

-- Kick players with no linked Discord on their FiveM account?
-- false means let them in but restrict.
Config.KickIfNoDiscordLinked = false

-- Notification system: 'auto', 'qb', 'ox', or 'chat'.
Config.NotifySystem = 'auto'
Config.NotifyDuration = 7000

Config.Messages = {
    prefix = 'HH SoftWL',
    checking = 'Checking Discord whitelist...',
    notLinked = 'Your FiveM is not linked to Discord. Link it in FiveM Settings -> Account, then use /softwl to refresh.',
    notWhitelisted = 'You are in restricted mode. Join Discord, complete whitelist, and get the Whitelisted role.',
    whitelisted = 'Whitelist detected. Full access unlocked.',
    cooldown = 'Slow down. You can refresh your whitelist again in %s seconds.',
    noPermission = 'No permission. Requires ACE: hh_softwl.manage',
    actionBlocked = 'Restricted mode: this action requires whitelist approval.'
}
