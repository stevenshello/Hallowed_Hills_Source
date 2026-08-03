Config = {}

Config.Enabled = true
Config.Debug = false

Config.Identity = {
  BotUsername = 'HH Server Logs',
  BotAvatarUrl = ''
}

-- Put Discord webhook URLs here.
-- You can use one for all categories by only setting `default`.
Config.Webhooks = {
  default = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  joins = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  chat = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  deaths = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  actions = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  commands = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  resources = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB',
  anticheat = 'https://discord.com/api/webhooks/1494500612564582419/iQujf405b-ImJw3h7lBACFc8d7T-0Nc2UkEPkOXdY4Bv_SgsUgsWJcFWZ-p8QxHS1pzB'
}

Config.Logging = {
  LogPlayerConnecting = true,
  LogPlayerLoaded = true,
  LogPlayerDropped = true,
  LogChat = true,
  LogDeaths = true,
  LogKills = true,
  LogResourceEvents = true,
  LogExplosions = false,

  -- Prevent giant spam lines
  MaxMessageLength = 900,

  -- If true, clients can call hh_discord_bridge:server:log event.
  AllowClientLogEvent = false
}

Config.BotApi = {
  -- Required secret used by the Discord bot when calling FiveM HTTP endpoint.
  ApiToken = 'Q8vN3mLp7Xc2Rk5Ta9Wz4Hy1Ud6Fs0JeP3Bn8Mv2',

  -- Optional hard allow-list of Discord user IDs who can issue commands.
  -- Empty means allow any user (NOT recommended).
  AllowedDiscordIds = {
    -- '123456789012345678'
  },

  -- Additional safety gate for !exec command.
  AllowExec = true,
  AllowedServerCommandPrefixes = {
    'announce',
    'say',
    'givemoney',
    'ensure',
    'start',
    'stop',
    'restart',
    'refresh',
    'tx',
    'txadmin'
  },

  AnnouncePrefix = '^3[DISCORD]^7',
  KickReasonDefault = 'Removed by staff via Discord.'
}
