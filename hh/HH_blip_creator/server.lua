local QBCore = nil
local blips = {}
local nextId = 1
local resourceName = GetCurrentResourceName()

local function debugPrint(...)
    if Config.Debug then
        print(('[%s]'):format(resourceName), ...)
    end
end

local function getQBCore()
    if QBCore then return QBCore end
    if Config.UseQBCorePermissions and GetResourceState('qb-core') == 'started' then
        local ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and core then QBCore = core end
    end
    return QBCore
end

local function hasIdentifier(src)
    if not Config.AdminIdentifiers or #Config.AdminIdentifiers == 0 then return false end
    local identifiers = GetPlayerIdentifiers(src)
    for _, playerIdentifier in ipairs(identifiers) do
        for _, allowedIdentifier in ipairs(Config.AdminIdentifiers) do
            if playerIdentifier == allowedIdentifier then return true end
        end
    end
    return false
end

local function hasAcePermission(src)
    if Config.AcePermission and Config.AcePermission ~= '' and IsPlayerAceAllowed(src, Config.AcePermission) then
        return true
    end

    for _, permission in ipairs(Config.ExtraAcePermissions or {}) do
        if permission and permission ~= '' and IsPlayerAceAllowed(src, permission) then
            return true
        end
    end

    return false
end

local function hasQBCorePermission(src)
    local core = getQBCore()
    if not core or not core.Functions then return false end

    if core.Functions.HasPermission then
        for _, permission in ipairs(Config.QBCorePermissions or {}) do
            local ok, allowed = pcall(function()
                return core.Functions.HasPermission(src, permission)
            end)
            if ok and allowed then return true end
        end
    end

    if core.Functions.GetPermission then
        local ok, permissions = pcall(function()
            return core.Functions.GetPermission(src)
        end)
        if ok and permissions then
            for _, permission in ipairs(Config.QBCorePermissions or {}) do
                if permissions[permission] == true then return true end
            end
        end
    end

    local okPlayer, player = pcall(function()
        return core.Functions.GetPlayer(src)
    end)
    if okPlayer and player and player.PlayerData then
        local possible = {
            player.PlayerData.permission,
            player.PlayerData.group,
            player.PlayerData.admin
        }
        for _, value in ipairs(possible) do
            if value then
                for _, permission in ipairs(Config.QBCorePermissions or {}) do
                    if tostring(value) == tostring(permission) then return true end
                end
            end
        end
    end

    return false
end

local function isPlayerAdmin(src)
    if src == 0 then return true end
    if Config.RequireAdmin == false then return true end
    if hasAcePermission(src) then return true end
    if hasIdentifier(src) then return true end
    if hasQBCorePermission(src) then return true end
    return false
end

local function notify(src, message, notifyType)
    if Config.Notify then
        Config.Notify(src, message, notifyType or 'primary')
    else
        TriggerClientEvent('chat:addMessage', src, { args = { 'HH Blips', message } })
    end
end

local function loadJsonFile(path, fallback)
    local raw = LoadResourceFile(resourceName, path)
    if not raw or raw == '' then return fallback end
    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= 'table' then
        print(('[%s] Failed to decode %s; using fallback.'):format(resourceName, path))
        return fallback
    end
    return decoded
end

local function saveBlips()
    local encoded = json.encode(blips, { indent = true })
    SaveResourceFile(resourceName, 'blips.json', encoded, -1)
end

local function countTable(t)
    local n = 0
    for _, _ in pairs(t or {}) do n = n + 1 end
    return n
end

local function calculateNextId()
    nextId = 1
    for id, _ in pairs(blips) do
        local numericId = tonumber(id)
        if numericId and numericId >= nextId then
            nextId = numericId + 1
        end
    end
end

local function sanitizeNumber(value, fallback, minValue, maxValue)
    local n = tonumber(value)
    if not n then return fallback end
    if minValue and n < minValue then n = minValue end
    if maxValue and n > maxValue then n = maxValue end
    return n
end

local function sanitizeString(value, fallback, maxLength)
    if type(value) ~= 'string' then return fallback end
    value = value:gsub('[\r\n\t]', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if value == '' then return fallback end
    if maxLength and #value > maxLength then
        value = value:sub(1, maxLength)
    end
    return value
end

local function sanitizeCoords(coords)
    if type(coords) ~= 'table' then return nil end
    local x = tonumber(coords.x)
    local y = tonumber(coords.y)
    local z = tonumber(coords.z)
    if not x or not y or not z then return nil end
    return {
        x = math.floor(x * 100 + 0.5) / 100,
        y = math.floor(y * 100 + 0.5) / 100,
        z = math.floor(z * 100 + 0.5) / 100
    }
end

local validDisplay = { both = true, pause = true, mini = true }
local validVisible = { all = true, admins = true }

local function sanitizeBlip(data, existingId)
    if type(data) ~= 'table' then return nil, 'Invalid blip data.' end

    local coords = sanitizeCoords(data.coords)
    if not coords then return nil, 'Coordinates are invalid. Use Put Blip Here or From Waypoint.' end

    local display = sanitizeString(data.display, 'both', 12)
    if not validDisplay[display] then display = 'both' end

    local visible = sanitizeString(data.visible, 'all', 12)
    if not validVisible[visible] then visible = 'all' end

    local category = sanitizeString(data.category, Config.DefaultCategory or 'general', 32)

    local blip = {
        id = tostring(existingId or data.id or nextId),
        name = sanitizeString(data.name, 'Unnamed Blip', 64),
        sprite = math.floor(sanitizeNumber(data.sprite, Config.DefaultSprite or 1, 1, 1000)),
        color = math.floor(sanitizeNumber(data.color, Config.DefaultColor or 5, 0, 85)),
        size = sanitizeNumber(data.size, Config.DefaultSize or 0.85, 0.1, 2.0),
        coords = coords,
        display = display,
        visible = visible,
        category = category,
        shortRange = data.shortRange == true,
        alwaysShowOnMinimap = data.alwaysShowOnMinimap == true
    }

    local minimapDistance = tonumber(data.minimapDistance)
    if minimapDistance and minimapDistance > 0 then blip.minimapDistance = math.floor(minimapDistance) end

    local pauseDistance = tonumber(data.pauseDistance)
    if pauseDistance and pauseDistance > 0 then blip.pauseDistance = math.floor(pauseDistance) end

    return blip
end

local function filteredBlipsFor(src)
    if isPlayerAdmin(src) then return blips, true end

    local filtered = {}
    for id, blip in pairs(blips) do
        if blip.visible ~= 'admins' then
            filtered[id] = blip
        end
    end
    return filtered, false
end

local function sendBlipsTo(src)
    local filtered, admin = filteredBlipsFor(src)
    TriggerClientEvent('HHBlips:client:syncBlips', src, filtered, admin)
end

local function broadcastBlips()
    for _, playerId in ipairs(GetPlayers()) do
        sendBlipsTo(tonumber(playerId))
    end
end

local function loadLocales()
    local language = Config.Language or 'en'
    local locales = loadJsonFile(('locales/%s.json'):format(language), nil)
    if not locales and language ~= 'en' then
        locales = loadJsonFile('locales/en.json', {})
    end
    return locales or {}
end

local function publicConfig()
    return {
        BrandName = Config.BrandName,
        EnableCategories = Config.EnableCategories,
        Categories = Config.Categories,
        Presets = Config.Presets,
        AllowTeleport = Config.AllowTeleport,
        DefaultSprite = Config.DefaultSprite,
        DefaultColor = Config.DefaultColor,
        DefaultSize = Config.DefaultSize,
        DefaultCategory = Config.DefaultCategory,
        RequireAdmin = Config.RequireAdmin
    }
end

CreateThread(function()
    blips = loadJsonFile('blips.json', {}) or {}
    calculateNextId()
    debugPrint(('Loaded %s blips. Next ID: %s'):format(tostring(countTable(blips)), tostring(nextId)))
end)

RegisterNetEvent('HHBlips:server:requestSync', function()
    sendBlipsTo(source)
end)

RegisterNetEvent('HHBlips:server:requestOpen', function()
    local src = source
    if not isPlayerAdmin(src) then
        notify(src, 'You do not have permission to use the blip creator. Run /hh_blips_perms and add your license, or set Config.RequireAdmin = false while testing.', 'error')
        return
    end

    TriggerClientEvent('HHBlips:client:openUI', src, blips, loadLocales(), publicConfig())
end)

RegisterNetEvent('HHBlips:server:saveBlip', function(data)
    local src = source
    if not isPlayerAdmin(src) then
        notify(src, 'You do not have permission to save blips.', 'error')
        return
    end

    local existingId = data and data.id and tostring(data.id) or nil
    if existingId and not blips[existingId] then existingId = nil end

    local clean, err = sanitizeBlip(data, existingId)
    if not clean then
        notify(src, err or 'Unable to save blip.', 'error')
        TriggerClientEvent('HHBlips:client:uiNotice', src, err or 'Unable to save blip.', 'error')
        return
    end

    if not existingId then
        clean.id = tostring(nextId)
        nextId = nextId + 1
    end

    blips[clean.id] = clean
    saveBlips()
    broadcastBlips()
    TriggerClientEvent('HHBlips:client:uiNotice', src, ('Blip saved: %s'):format(clean.name), 'success')
end)

RegisterNetEvent('HHBlips:server:deleteBlip', function(id)
    local src = source
    if not isPlayerAdmin(src) then
        notify(src, 'You do not have permission to delete blips.', 'error')
        return
    end

    id = tostring(id or '')
    if id == '' or not blips[id] then
        notify(src, 'That blip does not exist.', 'error')
        TriggerClientEvent('HHBlips:client:uiNotice', src, 'That blip does not exist.', 'error')
        return
    end

    local oldName = blips[id].name or id
    blips[id] = nil
    saveBlips()
    broadcastBlips()
    TriggerClientEvent('HHBlips:client:uiNotice', src, ('Blip deleted: %s'):format(oldName), 'success')
end)

AddEventHandler('playerJoining', function()
    local src = source
    SetTimeout(1500, function()
        if GetPlayerName(src) then sendBlipsTo(src) end
    end)
end)

RegisterCommand('hh_blips_perms', function(src)
    if src == 0 then
        print(('[%s] /hh_blips_perms must be used in-game so it can read that player identifiers.'):format(resourceName))
        return
    end

    local identifiers = GetPlayerIdentifiers(src)
    local canUse = isPlayerAdmin(src)
    local lines = {
        ('Blip creator access: %s'):format(canUse and 'YES' or 'NO'),
        ('Config.RequireAdmin: %s'):format(tostring(Config.RequireAdmin)),
        ('ACE %s: %s'):format(tostring(Config.AcePermission), tostring(Config.AcePermission and IsPlayerAceAllowed(src, Config.AcePermission))),
        ('QBCore permission: %s'):format(tostring(hasQBCorePermission(src))),
        'Identifiers also printed in server console.'
    }

    for _, line in ipairs(lines) do
        notify(src, line, canUse and 'success' or 'error')
    end

    print(('[%s] Permission check for %s (%s)'):format(resourceName, GetPlayerName(src) or src, src))
    print(('  canUse=%s requireAdmin=%s ace=%s qb=%s'):format(tostring(canUse), tostring(Config.RequireAdmin), tostring(hasAcePermission(src)), tostring(hasQBCorePermission(src))))
    for _, identifier in ipairs(identifiers) do
        print(('  identifier: %s'):format(identifier))
    end
end, false)

RegisterCommand('hh_blips_reload', function(src)
    if src ~= 0 and not isPlayerAdmin(src) then
        notify(src, 'No permission.', 'error')
        return
    end
    blips = loadJsonFile('blips.json', {}) or {}
    calculateNextId()
    broadcastBlips()
    if src ~= 0 then notify(src, 'Blips reloaded from file.', 'success') end
    print(('[%s] Blips reloaded.'):format(resourceName))
end, false)
