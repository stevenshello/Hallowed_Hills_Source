local json = json or require('json')

local RESOURCE = GetCurrentResourceName()
local LINKS_FILE = 'links.json'
local PREFIX = '^5[HH SoftWL]^7'

local RestrictedCache = {} -- [src] = { restricted = bool, reason = string }
local ManualLinks = {} -- [fivemId] = discordId
local LastRefresh = {} -- [src] = os.time()

local function printDebug(message)
    if Config.Debug then
        print(('[HH_softwhitelist] %s'):format(message))
    end
end

local function notify(src, message, notifyType)
    if src and src > 0 then
        TriggerClientEvent('hh_softwl:notify', src, message, notifyType or 'primary')
    else
        print(('[HH_softwhitelist] %s'):format(message))
    end
end

local function isManageAllowed(src)
    if src == 0 then return true end
    return IsPlayerAceAllowed(src, 'hh_softwl.manage') or IsPlayerAceAllowed(src, 'hd_softwl.manage')
end

local function getFiveMId(src)
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if id:find('fivem:') == 1 then
            return id:gsub('fivem:', '')
        end
    end
    return nil
end

local function getDiscordId(src)
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if id:find('discord:') == 1 then
            return id:gsub('discord:', '')
        end
    end
    return nil
end

local function loadManualLinks()
    local raw = LoadResourceFile(RESOURCE, LINKS_FILE)
    if not raw or raw == '' then
        ManualLinks = {}
        return
    end

    local ok, data = pcall(function()
        return json.decode(raw)
    end)

    if ok and type(data) == 'table' then
        ManualLinks = data
    else
        ManualLinks = {}
        print('^3[HH_softwhitelist]^7 links.json was invalid, starting with empty manual links.')
    end
end

local function saveManualLinks()
    SaveResourceFile(RESOURCE, LINKS_FILE, json.encode(ManualLinks or {}), -1)
end

local function findMappedDiscordId(src)
    local fivemId = getFiveMId(src)
    if not fivemId then return nil end
    return ManualLinks[tostring(fivemId)]
end

local function hasAceBypass(src)
    if not Config.AllowAceBypass then return false end
    return IsPlayerAceAllowed(src, 'hh_softwl.bypass') or IsPlayerAceAllowed(src, 'hd_softwl.bypass')
end

local function hasIdentifierBypass(src)
    local list = Config.BypassIdentifiers
    if type(list) ~= 'table' or #list == 0 then
        return false, nil
    end

    local allow = {}
    for _, entry in ipairs(list) do
        local key = tostring(entry or '')
        if key ~= '' then allow[key] = true end
    end

    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if allow[id] then
            return true, id
        end
    end

    return false, nil
end

local function setRestricted(src, restricted, reason)
    if not src or src <= 0 or not GetPlayerName(src) then return end

    restricted = restricted and true or false
    reason = reason or ''

    RestrictedCache[src] = {
        restricted = restricted,
        reason = reason
    }

    local ply = Player(src)
    if ply and ply.state then
        ply.state:set('softwlRestricted', restricted, true)
        ply.state:set('softwlWhitelisted', not restricted, true)
        ply.state:set('softwlReason', reason, true)
    end

    TriggerClientEvent('hh_softwl:setRestricted', src, restricted, reason)

    printDebug(('%s restricted=%s reason="%s"'):format(
        GetPlayerName(src) or ('src:' .. tostring(src)),
        tostring(restricted),
        tostring(reason)
    ))
end

local function parseRoleIds(csv)
    local out = {}
    local seen = {}
    for roleId in tostring(csv or ''):gmatch('[^,%s]+') do
        if not seen[roleId] then
            seen[roleId] = true
            out[#out + 1] = roleId
        end
    end
    return out
end

local function containsAny(roles, roleIds)
    if type(roles) ~= 'table' or type(roleIds) ~= 'table' then return false end

    local lookup = {}
    for _, role in ipairs(roles) do
        lookup[tostring(role)] = true
    end

    for _, roleId in ipairs(roleIds) do
        if lookup[tostring(roleId)] then
            return true
        end
    end

    return false
end

local function resolveWhitelistRoles()
    local raw = GetConvar('softwl_whitelist_role_ids', '')
    if raw == '' then
        raw = GetConvar('softwl_role_id', '') -- legacy single-role fallback
    end
    return parseRoleIds(raw)
end

local function resolveStaffBypassRoles()
    return parseRoleIds(GetConvar('softwl_staff_role_ids', ''))
end

local function keepLastAllowedOnApiError(src, apiReason)
    local cached = RestrictedCache[src]
    if Config.KeepLastGoodStatusOnApiError and cached and cached.restricted == false then
        setRestricted(src, false, apiReason .. ' - kept last allowed status')
        return true
    end
    return false
end

local function checkWhitelistAsync(src)
    if not src or not GetPlayerName(src) then return end

    if hasAceBypass(src) then
        setRestricted(src, false, 'ACE bypass')
        return
    end

    local idBypass, matched = hasIdentifierBypass(src)
    if idBypass then
        setRestricted(src, false, 'Identifier bypass (' .. tostring(matched or 'match') .. ')')
        return
    end

    local guildId = GetConvar('softwl_guild_id', '')
    local token = GetConvar('softwl_bot_token', '')
    local whitelistRoles = resolveWhitelistRoles()
    local staffBypassRoles = resolveStaffBypassRoles()

    if guildId == '' or token == '' or #whitelistRoles == 0 then
        print('^1[HH_softwhitelist]^7 Missing convars. Required: softwl_guild_id, softwl_bot_token, softwl_whitelist_role_ids or softwl_role_id. Players will be restricted.')
        setRestricted(src, true, 'Server not configured')
        return
    end

    local did = getDiscordId(src)
    if (not did or did == '') and Config.AllowManualLinkFallback then
        did = findMappedDiscordId(src)
    end

    if not did or did == '' then
        if Config.KickIfNoDiscordLinked then
            DropPlayer(src, 'Please link your Discord to your FiveM account and rejoin.')
            return
        end
        setRestricted(src, true, 'No Discord linked')
        return
    end

    local url = ('https://discord.com/api/guilds/%s/members/%s'):format(guildId, did)
    PerformHttpRequest(url, function(status, body)
        if not src or not GetPlayerName(src) then return end

        if status ~= 200 then
            local apiReason = 'Not in Discord guild or API error (' .. tostring(status) .. ')'
            if keepLastAllowedOnApiError(src, apiReason) then return end
            setRestricted(src, true, apiReason)
            return
        end

        local ok, data = pcall(function()
            return json.decode(body)
        end)

        if not ok or type(data) ~= 'table' then
            local apiReason = 'Bad Discord API response'
            if keepLastAllowedOnApiError(src, apiReason) then return end
            setRestricted(src, true, apiReason)
            return
        end

        local memberRoles = data.roles or {}

        if #staffBypassRoles > 0 and containsAny(memberRoles, staffBypassRoles) then
            setRestricted(src, false, 'Staff role bypass')
            return
        end

        if containsAny(memberRoles, whitelistRoles) then
            setRestricted(src, false, 'Whitelisted')
        else
            setRestricted(src, true, 'Missing whitelist role')
        end
    end, 'GET', '', {
        ['Authorization'] = 'Bot ' .. token
    })
end

local function isRestricted(src)
    local entry = RestrictedCache[src]
    if not entry then
        return Config.ActionCheckRestrictWhenUnknown and true or false
    end
    return entry.restricted and true or false
end

local function isWhitelisted(src)
    return not isRestricted(src)
end

local function getReason(src)
    local entry = RestrictedCache[src]
    if not entry then
        return 'Whitelist status unknown'
    end
    return entry.reason or ''
end

local function canPerformAction(src, actionName)
    if not Config.RequireWhitelistForActions then
        return true, 'Action whitelist checks disabled'
    end

    if isRestricted(src) then
        return false, getReason(src)
    end

    return true, 'Allowed'
end

loadManualLinks()

local function handleRequestStatus(src)
    local cached = RestrictedCache[src]

    if cached ~= nil then
        TriggerClientEvent('hh_softwl:setRestricted', src, cached.restricted, cached.reason or '')
    else
        notify(src, Config.Messages.checking, 'primary')
        setRestricted(src, true, 'Checking...')
        checkWhitelistAsync(src)
    end
end

local function handleRefresh(src)
    local now = os.time()
    local cooldown = tonumber(Config.RefreshCooldownSeconds or 45) or 45
    local last = LastRefresh[src] or 0
    local remaining = cooldown - (now - last)

    if remaining > 0 and not isManageAllowed(src) then
        notify(src, (Config.Messages.cooldown):format(remaining), 'error')
        return
    end

    LastRefresh[src] = now
    notify(src, Config.Messages.checking, 'primary')
    checkWhitelistAsync(src)
end

RegisterNetEvent('hh_softwl:requestStatus', function()
    handleRequestStatus(source)
end)

-- Legacy event alias.
RegisterNetEvent('hd_softwl:requestStatus', function()
    handleRequestStatus(source)
end)

RegisterNetEvent('hh_softwl:refresh', function()
    handleRefresh(source)
end)

-- Legacy event alias.
RegisterNetEvent('hd_softwl:refresh', function()
    handleRefresh(source)
end)

-- Optional server-to-client action check for other resources.
-- Usage from a client script:
--   TriggerServerEvent('hh_softwl:checkAction', 'open_inventory', requestId)
-- Then listen client-side for:
--   RegisterNetEvent('hh_softwl:clientActionResult', function(actionName, allowed, reason, requestId) ... end)
RegisterNetEvent('hh_softwl:checkAction', function(actionName, requestId)
    local src = source
    local allowed, blockReason = canPerformAction(src, actionName or 'action')
    TriggerClientEvent('hh_softwl:actionResult', src, actionName or 'action', allowed, blockReason or '', requestId)
end)

AddEventHandler('playerJoining', function()
    local src = source
    setRestricted(src, true, 'Checking...')
    checkWhitelistAsync(src)
end)

AddEventHandler('playerDropped', function()
    local src = source
    RestrictedCache[src] = nil
    LastRefresh[src] = nil
end)

exports('IsRestricted', function(src)
    return isRestricted(tonumber(src))
end)

exports('IsWhitelisted', function(src)
    return isWhitelisted(tonumber(src))
end)

exports('GetReason', function(src)
    return getReason(tonumber(src))
end)

exports('CanPerformAction', function(src, actionName)
    return canPerformAction(tonumber(src), actionName)
end)

RegisterCommand('softwldebug', function(src)
    if not isManageAllowed(src) then
        notify(src, Config.Messages.noPermission, 'error')
        return
    end

    if src <= 0 then
        print('[HH_softwhitelist] softwldebug must be used by a player so identifiers can be read.')
        return
    end

    local did = getDiscordId(src)
    local mappedDid = findMappedDiscordId(src)
    local entry = RestrictedCache[src] or {}
    local guildId = GetConvar('softwl_guild_id', '')
    local token = GetConvar('softwl_bot_token', '')
    local whitelistRoles = resolveWhitelistRoles()
    local staffBypassRoles = resolveStaffBypassRoles()

    local msg = ('DiscordId=%s | mappedDiscordId=%s | restricted=%s | reason=%s | guildSet=%s | tokenSet=%s | whitelistRoles=%s | staffRoles=%s'):format(
        tostring(did or 'none'),
        tostring(mappedDid or 'none'),
        tostring(entry.restricted),
        tostring(entry.reason or 'none'),
        tostring(guildId ~= ''),
        tostring(token ~= ''),
        tostring(#whitelistRoles),
        tostring(#staffBypassRoles)
    )

    notify(src, msg, 'primary')
    print(('[HH_softwhitelist] %s -> %s'):format(GetPlayerName(src) or ('src:' .. tostring(src)), msg))
end, false)

RegisterCommand('softwlids', function(src)
    if not isManageAllowed(src) then
        notify(src, Config.Messages.noPermission, 'error')
        return
    end

    if src <= 0 then
        print('[HH_softwhitelist] softwlids must be used by a player.')
        return
    end

    local ids = GetPlayerIdentifiers(src) or {}
    local parts = {}
    for i = 1, #ids do
        parts[#parts + 1] = ids[i]
    end
    local out = (#parts > 0) and table.concat(parts, ' | ') or 'none'

    notify(src, out, 'primary')
    print(('[HH_softwhitelist] %s identifiers -> %s'):format(GetPlayerName(src) or ('src:' .. tostring(src)), out))
end, false)

RegisterCommand('softwllinkset', function(src, args)
    local isConsole = (src == 0)
    if not isConsole and not isManageAllowed(src) then
        notify(src, Config.Messages.noPermission, 'error')
        return
    end

    local targetSrc = tonumber(args[1] or '')
    local discordId = tostring(args[2] or '')
    if not targetSrc or discordId == '' then
        local help = 'Usage: /softwllinkset [serverId] [discordId]'
        if isConsole then print('[HH_softwhitelist] ' .. help) else notify(src, help, 'primary') end
        return
    end

    local targetFiveM = getFiveMId(targetSrc)
    if not targetFiveM then
        local msg = 'Target player has no fivem identifier.'
        if isConsole then print('[HH_softwhitelist] ' .. msg) else notify(src, msg, 'error') end
        return
    end

    discordId = discordId:gsub('[^0-9]', '')
    if #discordId < 17 then
        local msg = 'Invalid Discord ID.'
        if isConsole then print('[HH_softwhitelist] ' .. msg) else notify(src, msg, 'error') end
        return
    end

    ManualLinks[tostring(targetFiveM)] = tostring(discordId)
    saveManualLinks()
    checkWhitelistAsync(targetSrc)

    local okMsg = ('Mapped fivem:%s -> discord:%s and refreshed whitelist.'):format(targetFiveM, discordId)
    print('[HH_softwhitelist] ' .. okMsg)
    if not isConsole then notify(src, okMsg, 'success') end
end, false)

RegisterCommand('softwllinkshow', function(src)
    if not isManageAllowed(src) then
        notify(src, Config.Messages.noPermission, 'error')
        return
    end

    if src <= 0 then
        print('[HH_softwhitelist] softwllinkshow must be used by a player.')
        return
    end

    local fivemId = getFiveMId(src)
    local mapped = fivemId and ManualLinks[tostring(fivemId)] or nil
    local msg = ('fivem:%s -> discord:%s'):format(tostring(fivemId or 'none'), tostring(mapped or 'none'))
    notify(src, msg, 'primary')
end, false)
