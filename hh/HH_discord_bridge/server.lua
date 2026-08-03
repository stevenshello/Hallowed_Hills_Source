local QBCore = exports['qb-core']:GetCoreObject()

local RESOURCE = GetCurrentResourceName()
local STARTED_AT = os.time()

local COLORS = {
  joins = 3066993,
  chat = 3447003,
  deaths = 15158332,
  actions = 15844367,
  commands = 10181046,
  resources = 5793266,
  anticheat = 15105570,
  default = 9807270
}

local function dprint(...)
  if not Config.Debug then return end
  local msg = '^3[HH_DISCORD_BRIDGE]^7 '
  local args = { ... }
  for i = 1, #args do
    msg = msg .. tostring(args[i]) .. ' '
  end
  print(msg)
end

local function logHttpError(context, err)
  print(('^1[HH_DISCORD_BRIDGE]^7 %s failed: %s'):format(tostring(context or 'request'), tostring(err or 'unknown')))
end

local function getSafeConfig()
  if type(Config) == 'table' then
    return Config
  end
  return {}
end

local function trim(value)
  return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function clampMessage(message)
  local maxLen = math.max(100, tonumber(Config.Logging and Config.Logging.MaxMessageLength) or 900)
  local txt = tostring(message or '')
  if #txt > maxLen then
    txt = txt:sub(1, maxLen) .. '...'
  end
  return txt
end

local function webhookFor(category)
  local hooks = Config.Webhooks or {}
  local key = tostring(category or 'default')
  local hook = hooks[key]
  if hook and hook ~= '' then
    return hook
  end
  return hooks.default
end

local function buildField(name, value, inline)
  return {
    name = tostring(name or 'Info'),
    value = tostring(value or 'n/a'),
    inline = inline == true
  }
end

local function sendDiscord(category, title, message, fields)
  if not Config.Enabled then
    return
  end

  local webhook = webhookFor(category)
  if not webhook or webhook == '' then
    return
  end

  local embed = {
    title = clampMessage(title or 'FiveM Log'),
    description = clampMessage(message or ''),
    color = COLORS[tostring(category or 'default')] or COLORS.default,
    timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    footer = {
      text = ('%s | %s'):format(RESOURCE, os.date('%Y-%m-%d %H:%M:%S'))
    }
  }

  if type(fields) == 'table' and #fields > 0 then
    embed.fields = fields
  end

  local payload = {
    username = tostring((Config.Identity and Config.Identity.BotUsername) or 'HH Logs'),
    embeds = { embed }
  }

  local avatar = trim(Config.Identity and Config.Identity.BotAvatarUrl)
  if avatar ~= '' then
    payload.avatar_url = avatar
  end

  PerformHttpRequest(webhook, function(statusCode, body)
    if Config.Debug and tonumber(statusCode) and statusCode >= 400 then
      dprint('Discord webhook error', statusCode, tostring(body or ''))
    end
  end, 'POST', json.encode(payload), {
    ['Content-Type'] = 'application/json'
  })
end

local function getPlayerObject(src)
  return QBCore.Functions.GetPlayer(tonumber(src))
end

local function getCharacterName(src)
  local ply = getPlayerObject(src)
  if not ply then
    return GetPlayerName(src) or ('ID %s'):format(tostring(src))
  end

  local char = (ply.PlayerData and ply.PlayerData.charinfo) or {}
  local first = trim(char.firstname)
  local last = trim(char.lastname)
  local full = trim(('%s %s'):format(first, last))

  if full ~= '' then
    return full
  end

  return tostring((ply.PlayerData and ply.PlayerData.name) or GetPlayerName(src) or ('ID %s'):format(tostring(src)))
end

local function getMainIdentifier(src)
  for _, identifier in ipairs(GetPlayerIdentifiers(tonumber(src)) or {}) do
    if identifier:sub(1, 8) == 'license:' then
      return identifier
    end
  end
  return 'license:unknown'
end

local function makePlayerFields(src)
  local playerId = tonumber(src) or 0
  local name = getCharacterName(playerId)
  local ping = GetPlayerPing(playerId)
  local license = getMainIdentifier(playerId)
  return {
    buildField('Player', ('%s (ID %d)'):format(name, playerId), true),
    buildField('License', license, false),
    buildField('Ping', tostring(ping), true)
  }
end

local function jsonResponse(res, payload)
  local ok, body = pcall(json.encode, payload or { ok = false })
  if not ok then
    logHttpError('json.encode', body)
    body = '{"ok":false,"error":"json_encode_failed"}'
  end

  if res.writeHead then
    pcall(function()
      res.writeHead(200, { ['Content-Type'] = 'application/json' })
    end)
  end
  local sent, sendErr = pcall(function()
    res.send(body)
  end)
  if not sent then
    logHttpError('res.send', sendErr)
  end
end

local function urlDecode(str)
  local s = tostring(str or '')
  s = s:gsub('+', ' ')
  s = s:gsub('%%(%x%x)', function(hex)
    return string.char(tonumber(hex, 16))
  end)
  return s
end

local function parseQueryString(query)
  local out = {}
  local raw = tostring(query or '')
  if raw == '' then
    return out
  end

  for pair in raw:gmatch('[^&]+') do
    local k, v = pair:match('([^=]*)=(.*)')
    if k then
      out[urlDecode(k)] = urlDecode(v)
    else
      out[urlDecode(pair)] = ''
    end
  end

  return out
end

local function isDiscordAllowed(discordId)
  local wanted = trim(discordId)
  local allowed = (Config.BotApi and Config.BotApi.AllowedDiscordIds) or {}
  if #allowed < 1 then
    return true
  end

  for _, id in ipairs(allowed) do
    if tostring(id) == wanted then
      return true
    end
  end

  return false
end

local function isExecAllowed(commandLine)
  if not (Config.BotApi and Config.BotApi.AllowExec) then
    return false
  end

  local raw = trim(commandLine)
  if raw == '' then
    return false
  end

  local base = string.lower(raw:match('^([%w_:%-.]+)') or '')
  if base == '' then
    return false
  end

  for _, prefix in ipairs(Config.BotApi.AllowedServerCommandPrefixes or {}) do
    local p = string.lower(tostring(prefix or ''))
    if p ~= '' and (base == p or base:sub(1, #p) == p) then
      return true
    end
  end

  return false
end

local function getOnlinePlayersSimple()
  local list = {}
  for _, src in ipairs(GetPlayers()) do
    local id = tonumber(src)
    if id then
      list[#list + 1] = {
        id = id,
        name = getCharacterName(id),
        ping = GetPlayerPing(id)
      }
    end
  end
  table.sort(list, function(a, b)
    return a.id < b.id
  end)
  return list
end

local function handleCommandRequest(query)
  local token = trim(query.token)
  if token == '' or token ~= tostring(Config.BotApi and Config.BotApi.ApiToken or '') then
    return { ok = false, error = 'unauthorized' }
  end

  local discordId = trim(query.discord_id)
  if not isDiscordAllowed(discordId) then
    return { ok = false, error = 'forbidden' }
  end

  local cmd = string.lower(trim(query.cmd))
  if cmd == '' then
    return { ok = false, error = 'missing_cmd' }
  end

  if cmd == 'status' then
    return {
      ok = true,
      data = {
        resource = RESOURCE,
        uptimeSeconds = math.max(0, os.time() - STARTED_AT),
        onlineCount = #GetPlayers(),
        players = getOnlinePlayersSimple()
      }
    }
  end

  if cmd == 'players' then
    return {
      ok = true,
      data = {
        onlineCount = #GetPlayers(),
        players = getOnlinePlayersSimple()
      }
    }
  end

  if cmd == 'money' then
    local targetId = tonumber(query.id)
    if not targetId then
      return { ok = false, error = 'invalid_id' }
    end

    local targetPlayer = QBCore.Functions.GetPlayer(targetId)
    if not targetPlayer then
      return { ok = false, error = 'player_not_found' }
    end

    local account = string.lower(trim(query.account))
    if account ~= 'cash' and account ~= 'bank' then
      return { ok = false, error = 'invalid_account' }
    end

    local amount = math.floor(tonumber(query.amount) or 0)
    if amount <= 0 then
      return { ok = false, error = 'invalid_amount' }
    end

    targetPlayer.Functions.AddMoney(account, amount, 'discord-bridge')
    sendDiscord('commands', 'Discord Money', ('Discord %s gave %s $%d to player %d'):format(
      discordId ~= '' and discordId or 'unknown',
      account,
      amount,
      targetId
    ))

    return {
      ok = true,
      data = {
        id = targetId,
        account = account,
        amount = amount,
        name = getCharacterName(targetId)
      }
    }
  end

  if cmd == 'revive' then
    local targetId = tonumber(query.id)
    if not targetId then
      return { ok = false, error = 'invalid_id' }
    end

    if not GetPlayerName(targetId) then
      return { ok = false, error = 'player_not_found' }
    end

    TriggerEvent('hospital:server:RevivePlayer', targetId)
    sendDiscord('commands', 'Discord Revive', ('Discord %s revived player %d'):format(
      discordId ~= '' and discordId or 'unknown',
      targetId
    ))

    return {
      ok = true,
      data = {
        id = targetId,
        name = getCharacterName(targetId)
      }
    }
  end

  if cmd == 'announce' then
    local msg = trim(query.msg)
    if msg == '' then
      return { ok = false, error = 'missing_msg' }
    end

    TriggerClientEvent('chat:addMessage', -1, {
      color = { 255, 170, 0 },
      multiline = true,
      args = { tostring((Config.BotApi and Config.BotApi.AnnouncePrefix) or '^3[DISCORD]^7'), msg }
    })

    sendDiscord('commands', 'Discord Announce', ('Discord %s announced: %s'):format(discordId ~= '' and discordId or 'unknown', msg))
    return { ok = true, data = { announced = msg } }
  end

  if cmd == 'kick' then
    local targetId = tonumber(query.id)
    if not targetId then
      return { ok = false, error = 'invalid_id' }
    end

    local targetName = GetPlayerName(targetId)
    if not targetName then
      return { ok = false, error = 'player_not_found' }
    end

    local reason = trim(query.reason)
    if reason == '' then
      reason = tostring((Config.BotApi and Config.BotApi.KickReasonDefault) or 'Kicked via Discord.')
    end

    DropPlayer(targetId, reason)
    sendDiscord('commands', 'Discord Kick', ('Discord %s kicked %s (%d). Reason: %s'):format(discordId ~= '' and discordId or 'unknown', targetName, targetId, reason))
    return { ok = true, data = { kicked = targetId, name = targetName, reason = reason } }
  end

  if cmd == 'exec' then
    local raw = trim(query.raw)
    if raw == '' then
      return { ok = false, error = 'missing_raw_command' }
    end

    if not isExecAllowed(raw) then
      return { ok = false, error = 'command_not_allowed' }
    end

    ExecuteCommand(raw)
    sendDiscord('commands', 'Discord Exec', ('Discord %s executed: `%s`'):format(discordId ~= '' and discordId or 'unknown', raw))
    return { ok = true, data = { executed = raw } }
  end

  return { ok = false, error = 'unknown_cmd' }
end

SetHttpHandler(function(req, res)
  local ok, err = xpcall(function()
    local path = tostring(req.path or '/')
    dprint('HTTP request path', path)

    local route, queryPart = path:match('([^?]*)%??(.*)')
    route = route or path
    local query = parseQueryString(queryPart or '')

    local isCommandRoute = route == '/command' or route:sub(-8) == '/command'
    local isStatusRoute = route == '/status' or route:sub(-7) == '/status'

    if isStatusRoute then
      query.cmd = 'status'
      jsonResponse(res, handleCommandRequest(query))
      return
    end

    if isCommandRoute then
      jsonResponse(res, handleCommandRequest(query))
      return
    end

    jsonResponse(res, {
      ok = false,
      error = 'not_found',
      hint = 'Use /command or /status'
    })
  end, debug.traceback)

  if not ok then
    logHttpError('http_handler', err)
    jsonResponse(res, {
      ok = false,
      error = 'handler_exception'
    })
  end
end)

AddEventHandler('playerConnecting', function(playerName)
  if not (Config.Logging and Config.Logging.LogPlayerConnecting) then return end
  local src = source
  sendDiscord('joins', 'Player Connecting', ('%s is connecting...'):format(playerName or GetPlayerName(src) or 'Unknown'), makePlayerFields(src))
end)

RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
  if not (Config.Logging and Config.Logging.LogPlayerLoaded) then return end
  local src = source
  sendDiscord('joins', 'Player Loaded', ('%s loaded into server.'):format(getCharacterName(src)), makePlayerFields(src))
end)

AddEventHandler('playerDropped', function(reason)
  if not (Config.Logging and Config.Logging.LogPlayerDropped) then return end
  local src = source
  local who = GetPlayerName(src) or ('ID %s'):format(tostring(src))
  sendDiscord('joins', 'Player Dropped', ('%s left. Reason: %s'):format(who, tostring(reason or 'unknown')), makePlayerFields(src))
end)

AddEventHandler('chatMessage', function(src, name, msg)
  if not (Config.Logging and Config.Logging.LogChat) then return end
  local playerId = tonumber(src) or 0
  if playerId <= 0 then return end
  sendDiscord('chat', 'Chat Message', ('%s: %s'):format(name or getCharacterName(playerId), tostring(msg or '')), makePlayerFields(playerId))
end)

RegisterNetEvent('baseevents:onPlayerDied', function()
  if not (Config.Logging and Config.Logging.LogDeaths) then return end
  local src = source
  sendDiscord('deaths', 'Player Died', ('%s died.'):format(getCharacterName(src)), makePlayerFields(src))
end)

RegisterNetEvent('baseevents:onPlayerKilled', function(killerId, deathData)
  if not (Config.Logging and Config.Logging.LogKills) then return end
  local victim = source
  local killer = tonumber(killerId) or 0
  local victimName = getCharacterName(victim)
  local killerName = (killer > 0 and GetPlayerName(killer)) and getCharacterName(killer) or ('Entity %s'):format(tostring(killerId))

  local details = ''
  if type(deathData) == 'table' then
    details = json.encode(deathData)
  end

  sendDiscord(
    'deaths',
    'Player Killed',
    ('%s was killed by %s'):format(victimName, killerName),
    {
      buildField('Victim', victimName, true),
      buildField('Killer', killerName, true),
      buildField('Details', details ~= '' and details or 'n/a', false)
    }
  )
end)

AddEventHandler('explosionEvent', function(sender, ev)
  if not (Config.Logging and Config.Logging.LogExplosions) then return end
  local data = type(ev) == 'table' and json.encode(ev) or tostring(ev)
  sendDiscord('anticheat', 'Explosion Event', ('Sender ID: %s'):format(tostring(sender)), {
    buildField('Payload', data, false)
  })
end)

AddEventHandler('onResourceStart', function(resourceName)
  local cfg = getSafeConfig()
  if not (cfg.Logging and cfg.Logging.LogResourceEvents) then return end
  sendDiscord('resources', 'Resource Started', ('`%s` started'):format(tostring(resourceName)))
end)

AddEventHandler('onResourceStop', function(resourceName)
  local cfg = getSafeConfig()
  if not (cfg.Logging and cfg.Logging.LogResourceEvents) then return end
  sendDiscord('resources', 'Resource Stopped', ('`%s` stopped'):format(tostring(resourceName)))
end)

RegisterNetEvent('hh_discord_bridge:server:log', function(category, title, message, fields)
  if source ~= 0 and not (Config.Logging and Config.Logging.AllowClientLogEvent) then
    return
  end

  local normalizedFields = {}
  if type(fields) == 'table' then
    for _, row in ipairs(fields) do
      if type(row) == 'table' then
        normalizedFields[#normalizedFields + 1] = buildField(row.name, row.value, row.inline)
      end
    end
  end

  sendDiscord(category or 'actions', title or 'Custom Log', message or '', normalizedFields)
end)

exports('Log', function(category, title, message, fields)
  local normalizedFields = {}
  if type(fields) == 'table' then
    for _, row in ipairs(fields) do
      if type(row) == 'table' then
        normalizedFields[#normalizedFields + 1] = buildField(row.name, row.value, row.inline)
      end
    end
  end

  sendDiscord(category or 'actions', title or 'Export Log', message or '', normalizedFields)
end)

RegisterCommand('hhlogtest', function(src)
  if src ~= 0 then
    return
  end

  sendDiscord('actions', 'Logger Test', 'HH_discord_bridge test log from server console.')
  print('^2[HH_DISCORD_BRIDGE]^7 Test log sent.')
end, true)

CreateThread(function()
  Wait(1500)
  sendDiscord('actions', 'Discord Bridge Online', ('Resource `%s` is running.'):format(RESOURCE), {
    buildField('Players Online', tostring(#GetPlayers()), true),
    buildField('HTTP Routes', '/status, /command', true)
  })
end)
