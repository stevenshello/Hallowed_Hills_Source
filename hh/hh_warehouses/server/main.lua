local QBCore = exports['qb-core']:GetCoreObject()
local parkedVehicles = {}
local playerInside = {}
local oxRegisteredStashes = {}

local function dbg(...)
    if Config.Debug then
        print('^5[hh_warehouses]^7', ...)
    end
end

local function money(amount)
    amount = tonumber(amount) or 0
    return tostring(amount):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
end

local function log(message, webhookKey)
    if not Config.Discord.enabled then return end
    local webhook = Config.Discord.webhooks and Config.Discord.webhooks[webhookKey]
    if not webhook or webhook == '' then return end

    PerformHttpRequest(webhook, function() end, 'POST', json.encode({
        username = Config.Discord.botName or 'HH Warehouse Logger',
        avatar_url = Config.Discord.avatar or '',
        embeds = {{
            color = 6298266,
            description = message,
            footer = { text = os.date('%Y-%m-%d %H:%M:%S') }
        }}
    }), { ['Content-Type'] = 'application/json' })
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(tonumber(src))
end

local function getIdentifier(src)
    local Player = getPlayer(src)
    if Player and Player.PlayerData and Player.PlayerData.citizenid then
        return Player.PlayerData.citizenid
    end

    for _, identifier in ipairs(GetPlayerIdentifiers(src)) do
        if identifier:sub(1, 8) == 'license:' then
            return identifier
        end
    end

    return nil
end

local function getCharacterName(src)
    local Player = getPlayer(src)
    if Player and Player.PlayerData then
        local info = Player.PlayerData.charinfo or {}
        local first = info.firstname or ''
        local last = info.lastname or ''
        local full = (first .. ' ' .. last):gsub('^%s+', ''):gsub('%s+$', '')
        if full ~= '' then return full end
    end

    return GetPlayerName(src) or ('Player ' .. tostring(src))
end

local function decodeShared(shared)
    if type(shared) == 'table' then return shared end
    if type(shared) ~= 'string' or shared == '' then return {} end

    local ok, decoded = pcall(json.decode, shared)
    if not ok or type(decoded) ~= 'table' then return {} end

    local clean = {}
    for _, entry in ipairs(decoded) do
        if type(entry) == 'table' and entry.identifier then
            clean[#clean + 1] = {
                identifier = tostring(entry.identifier),
                name = tostring(entry.name or entry.identifier)
            }
        elseif type(entry) == 'string' then
            local ok2, entryDecoded = pcall(json.decode, entry)
            if ok2 and type(entryDecoded) == 'table' and entryDecoded.identifier then
                clean[#clean + 1] = {
                    identifier = tostring(entryDecoded.identifier),
                    name = tostring(entryDecoded.name or entryDecoded.identifier)
                }
            end
        end
    end

    return clean
end

local function encodeShared(shared)
    return json.encode(shared or {})
end

local function isGuest(row, identifier)
    if not row or not identifier then return false end
    local shared = decodeShared(row.shared)
    for _, guest in ipairs(shared) do
        if tostring(guest.identifier) == tostring(identifier) then
            return true
        end
    end
    return false
end

local function normalizeRow(row, src)
    if not row then return nil end
    row.id = tonumber(row.id)
    row.level = tonumber(row.level)
    row.shared = decodeShared(row.shared)

    if src then
        local identifier = getIdentifier(src)
        row.isOwner = identifier and tostring(row.owner_identifier) == tostring(identifier) or false
        row.isGuest = identifier and isGuest(row, identifier) or false
        row.vehicleInside = parkedVehicles[row.id] ~= nil
    end

    return row
end

local function getWarehouseByOwner(identifier)
    if not identifier then return nil end
    local row = MySQL.single.await('SELECT id, owner_identifier, owner_name, label, level, shared FROM hh_warehouses WHERE owner_identifier = ? LIMIT 1', { identifier })
    return normalizeRow(row)
end

local function getWarehouseById(id)
    if not id then return nil end
    local row = MySQL.single.await('SELECT id, owner_identifier, owner_name, label, level, shared FROM hh_warehouses WHERE id = ? LIMIT 1', { tonumber(id) })
    return normalizeRow(row)
end

local function ownsWarehouse(src, row)
    local identifier = getIdentifier(src)
    return identifier and row and tostring(row.owner_identifier) == tostring(identifier)
end

local function hasWarehouseAccess(src, row)
    local identifier = getIdentifier(src)
    if not identifier or not row then return false end
    if tostring(row.owner_identifier) == tostring(identifier) then return true end
    return isGuest(row, identifier)
end

local function removeBankMoney(src, amount, reason)
    local Player = getPlayer(src)
    if not Player then return false end
    amount = tonumber(amount) or 0
    if amount <= 0 then return true end

    local bank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
    if bank < amount then return false end
    return Player.Functions.RemoveMoney('bank', amount, reason or 'hh-warehouse')
end

local function addBankMoney(src, amount, reason)
    local Player = getPlayer(src)
    if not Player then return false end
    amount = tonumber(amount) or 0
    if amount <= 0 then return true end
    return Player.Functions.AddMoney('bank', amount, reason or 'hh-warehouse')
end

local function initDatabase()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_warehouses (
            id INT NOT NULL AUTO_INCREMENT,
            owner_identifier VARCHAR(80) NOT NULL,
            owner_name VARCHAR(80) NOT NULL,
            label VARCHAR(32) NOT NULL,
            level TINYINT NOT NULL,
            shared LONGTEXT NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            UNIQUE KEY owner_identifier (owner_identifier)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])

    print('^2[hh_warehouses]^7 Database ready. Resource started cleanly.')
end

local function sanitizeName(name)
    name = tostring(name or '')
    name = name:gsub('[\r\n\t]', ' '):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if #name < 3 then return nil end
    if #name > 28 then name = name:sub(1, 28) end
    return name
end

local function levelConfig(level)
    return Config.Levels[tonumber(level or 0)]
end

local function openQbStash(src, stashId, label, slots, weight)
    local ok = pcall(function()
        exports['qb-inventory']:OpenInventory(src, stashId, {
            label = label,
            maxweight = weight,
            slots = slots
        })
    end)

    if not ok then
        TriggerClientEvent('inventory:client:SetCurrentStash', src, stashId)
        TriggerClientEvent('inventory:client:OpenInventory', src, 'stash', stashId, {
            maxweight = weight,
            slots = slots,
            label = label
        })
    end
end

local function openOxStash(src, stashId, label, slots, weight)
    if not oxRegisteredStashes[stashId] then
        exports.ox_inventory:RegisterStash(stashId, label, slots, weight, false)
        oxRegisteredStashes[stashId] = true
    end

    TriggerClientEvent('ox_inventory:openInventory', src, 'stash', stashId)
end

local function openWarehouseStash(src, row, index)
    local lvl = levelConfig(row.level)
    if not lvl or not lvl.storages or not lvl.storages[index] then
        TriggerClientEvent('hh_warehouses:client:notify', src, Lang.invalid_stash, 'error')
        return false
    end

    local storage = lvl.storages[index]
    local stashId = ('hh_warehouses:stash:%s:%s'):format(row.id, index)
    local label = (Lang.stash_label):format(index)

    if Config.Inventory == 'ox' and GetResourceState('ox_inventory') == 'started' then
        openOxStash(src, stashId, label, storage.slots, storage.weight)
    else
        openQbStash(src, stashId, label, storage.slots, storage.weight)
    end

    log(('**Stash opened**\nPlayer: `%s`\nWarehouse ID: `%s`\nStash: `%s`'):format(src, row.id, index), 'stash')
    return true
end

lib.callback.register('hh_warehouses:server:getMine', function(source)
    local identifier = getIdentifier(source)
    local row = getWarehouseByOwner(identifier)
    return normalizeRow(row, source)
end)

lib.callback.register('hh_warehouses:server:buy', function(source)
    local src = source
    local identifier = getIdentifier(src)
    if not identifier then return false, Lang.error end

    if getWarehouseByOwner(identifier) then
        return false, Lang.already_own
    end

    if not removeBankMoney(src, Config.Purchase.price, 'hh-warehouse-purchase') then
        return false, Lang.not_enough_money
    end

    local name = getCharacterName(src)
    local insertId = MySQL.insert.await('INSERT INTO hh_warehouses (owner_identifier, owner_name, label, level, shared) VALUES (?, ?, ?, ?, ?)', {
        identifier,
        name,
        Config.Purchase.defaultName,
        1,
        '[]'
    })

    if not insertId then
        addBankMoney(src, Config.Purchase.price, 'hh-warehouse-refund')
        return false, Lang.error
    end

    local row = normalizeRow(getWarehouseById(insertId), src)
    log(('**Warehouse purchased**\nPlayer: `%s`\nIdentifier: `%s`\nPrice: `$%s`'):format(src, identifier, money(Config.Purchase.price)), 'purchase')
    return true, Lang.bought, row
end)

lib.callback.register('hh_warehouses:server:getSharedWithMe', function(source)
    local identifier = getIdentifier(source)
    if not identifier then return {} end

    local rows = MySQL.query.await('SELECT id, owner_identifier, owner_name, label, level, shared FROM hh_warehouses WHERE shared IS NOT NULL AND shared != ?', { '[]' }) or {}
    local sharedRows = {}

    for _, row in ipairs(rows) do
        row = normalizeRow(row, source)
        if tostring(row.owner_identifier) ~= tostring(identifier) and isGuest(row, identifier) then
            sharedRows[#sharedRows + 1] = row
        end
    end

    return sharedRows
end)

lib.callback.register('hh_warehouses:server:enter', function(source, warehouseId, vehicleNet)
    local src = source
    local row = getWarehouseById(warehouseId)
    if not row or not hasWarehouseAccess(src, row) then
        return false, Lang.not_allowed
    end

    local isOwner = ownsWarehouse(src, row)
    local lvl = levelConfig(row.level)
    if not lvl then return false, Lang.error end

    local bucket = Config.RoutingBucketOffset + tonumber(row.id)
    local ped = GetPlayerPed(src)

    if vehicleNet then
        if not isOwner then
            return false, Lang.shared_vehicle_denied
        end
        if not lvl.parkIn then
            return false, Lang.low_level_vehicle
        end
        if parkedVehicles[row.id] then
            return false, Lang.vehicle_busy
        end

        local vehicle = NetworkGetEntityFromNetworkId(vehicleNet)
        if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
            return false, Lang.error
        end

        SetPlayerRoutingBucket(src, bucket)
        SetEntityRoutingBucket(vehicle, bucket)
        SetEntityRoutingBucket(ped, bucket)
        SetEntityCoords(vehicle, lvl.parkIn.x, lvl.parkIn.y, lvl.parkIn.z, false, false, false, true)
        SetEntityHeading(vehicle, lvl.parkIn.w)
        FreezeEntityPosition(vehicle, true)
        parkedVehicles[row.id] = vehicleNet
        playerInside[src] = row.id
        TriggerClientEvent('hh_warehouses:client:warpIntoVehicle', src, vehicleNet)
    else
        SetPlayerRoutingBucket(src, bucket)
        SetEntityRoutingBucket(ped, bucket)
        SetEntityCoords(ped, lvl.inside.x, lvl.inside.y, lvl.inside.z, false, false, false, true)
        SetEntityHeading(ped, lvl.inside.w)
        playerInside[src] = row.id
    end

    row = normalizeRow(row, src)
    row.vehicleInside = parkedVehicles[row.id] ~= nil
    row.isOwner = isOwner

    log(('**Warehouse entered**\nPlayer: `%s`\nWarehouse ID: `%s`\nWith Vehicle: `%s`'):format(src, row.id, tostring(vehicleNet ~= nil)), 'access')
    return true, nil, row
end)

lib.callback.register('hh_warehouses:server:exit', function(source, warehouseId, withVehicle)
    local src = source
    local ped = GetPlayerPed(src)
    local row = getWarehouseById(warehouseId or playerInside[src])

    SetPlayerRoutingBucket(src, 0)
    SetEntityRoutingBucket(ped, 0)

    if withVehicle and row and parkedVehicles[row.id] then
        local netId = parkedVehicles[row.id]
        local vehicle = NetworkGetEntityFromNetworkId(netId)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            SetEntityRoutingBucket(vehicle, 0)
            FreezeEntityPosition(vehicle, false)
            SetEntityCoords(vehicle, Config.ParkIn.enterCoords.x, Config.ParkIn.enterCoords.y, Config.ParkIn.enterCoords.z, false, false, false, true)
            SetEntityHeading(vehicle, Config.ParkIn.enterCoords.w)
            TriggerClientEvent('hh_warehouses:client:warpIntoVehicle', src, netId)
        end
        parkedVehicles[row.id] = nil
    else
        SetEntityCoords(ped, Config.Exit.coords.x, Config.Exit.coords.y, Config.Exit.coords.z, false, false, false, true)
        SetEntityHeading(ped, Config.Exit.coords.w)
    end

    playerInside[src] = nil
    log(('**Warehouse exited**\nPlayer: `%s`\nWarehouse ID: `%s`'):format(src, warehouseId or 'unknown'), 'access')
    return true
end)

RegisterNetEvent('hh_warehouses:server:openStash', function(warehouseId, stashIndex)
    local src = source
    local row = getWarehouseById(warehouseId)
    stashIndex = tonumber(stashIndex)

    if not row or not hasWarehouseAccess(src, row) then
        TriggerClientEvent('hh_warehouses:client:notify', src, Lang.not_allowed, 'error')
        return
    end

    if playerInside[src] ~= tonumber(row.id) then
        TriggerClientEvent('hh_warehouses:client:notify', src, Lang.not_allowed, 'error')
        return
    end

    openWarehouseStash(src, row, stashIndex)
end)

lib.callback.register('hh_warehouses:server:upgrade', function(source)
    local src = source
    local identifier = getIdentifier(src)
    local row = getWarehouseByOwner(identifier)
    if not row then return false, Lang.no_warehouse end

    if parkedVehicles[row.id] then
        return false, Lang.vehicle_inside_upgrade
    end

    if row.level >= Config.MaxLevel then
        return false, Lang.max_level_desc
    end

    local lvl = levelConfig(row.level)
    local price = lvl and lvl.upgradePrice or 0
    if not removeBankMoney(src, price, 'hh-warehouse-upgrade') then
        return false, Lang.not_enough_money
    end

    local changed = MySQL.update.await('UPDATE hh_warehouses SET level = level + 1 WHERE id = ? AND owner_identifier = ? AND level < ?', {
        row.id,
        identifier,
        Config.MaxLevel
    })

    if not changed or changed < 1 then
        addBankMoney(src, price, 'hh-warehouse-upgrade-refund')
        return false, Lang.error
    end

    local newRow = normalizeRow(getWarehouseByOwner(identifier), src)
    playerInside[src] = newRow.id
    log(('**Warehouse upgraded**\nPlayer: `%s`\nWarehouse ID: `%s`\nNew Level: `%s`\nPrice: `$%s`'):format(src, row.id, newRow.level, money(price)), 'upgrade')
    return true, nil, newRow
end)

lib.callback.register('hh_warehouses:server:sell', function(source)
    local src = source
    local identifier = getIdentifier(src)
    local row = getWarehouseByOwner(identifier)
    if not row then return false, Lang.no_warehouse end

    if parkedVehicles[row.id] then
        return false, Lang.vehicle_inside_upgrade
    end

    local sellPrice = levelConfig(row.level).sellPrice or 0
    local changed = MySQL.update.await('DELETE FROM hh_warehouses WHERE id = ? AND owner_identifier = ?', { row.id, identifier })
    if not changed or changed < 1 then
        return false, Lang.error
    end

    addBankMoney(src, sellPrice, 'hh-warehouse-sale')
    playerInside[src] = nil
    log(('**Warehouse sold**\nPlayer: `%s`\nWarehouse ID: `%s`\nLevel: `%s`\nPaid: `$%s`'):format(src, row.id, row.level, money(sellPrice)), 'sell')
    return true, nil, sellPrice
end)

lib.callback.register('hh_warehouses:server:rename', function(source, newName)
    local src = source
    local identifier = getIdentifier(src)
    local cleanName = sanitizeName(newName)
    if not cleanName then return false, 'Name must be 3-28 characters.' end

    local changed = MySQL.update.await('UPDATE hh_warehouses SET label = ? WHERE owner_identifier = ?', { cleanName, identifier })
    if changed and changed > 0 then
        return true, Lang.renamed
    end
    return false, Lang.error
end)

lib.callback.register('hh_warehouses:server:getOnlinePlayers', function(source)
    local src = source
    local options = {}
    for _, id in ipairs(GetPlayers()) do
        id = tonumber(id)
        if id and id ~= tonumber(src) then
            options[#options + 1] = {
                label = ('[%s] %s'):format(id, getCharacterName(id)),
                value = id
            }
        end
    end
    return options
end)

lib.callback.register('hh_warehouses:server:getGuests', function(source)
    local identifier = getIdentifier(source)
    local row = getWarehouseByOwner(identifier)
    if not row then return {} end
    return decodeShared(row.shared)
end)

lib.callback.register('hh_warehouses:server:addGuest', function(source, targetId)
    local src = source
    local ownerIdentifier = getIdentifier(src)
    local row = getWarehouseByOwner(ownerIdentifier)
    if not row then return false, Lang.no_warehouse end

    targetId = tonumber(targetId)
    if not targetId or not GetPlayerName(targetId) then
        return false, Lang.no_players
    end

    local targetIdentifier = getIdentifier(targetId)
    if not targetIdentifier then return false, Lang.error end
    if tostring(ownerIdentifier) == tostring(targetIdentifier) then return false, Lang.error end

    local shared = decodeShared(row.shared)
    for _, guest in ipairs(shared) do
        if tostring(guest.identifier) == tostring(targetIdentifier) then
            return true, Lang.guest_added
        end
    end

    shared[#shared + 1] = {
        identifier = targetIdentifier,
        name = getCharacterName(targetId)
    }

    local changed = MySQL.update.await('UPDATE hh_warehouses SET shared = ? WHERE id = ? AND owner_identifier = ?', {
        encodeShared(shared),
        row.id,
        ownerIdentifier
    })

    if changed and changed > 0 then
        return true, Lang.guest_added
    end

    return false, Lang.error
end)

lib.callback.register('hh_warehouses:server:removeGuest', function(source, targetIdentifier)
    local src = source
    local ownerIdentifier = getIdentifier(src)
    local row = getWarehouseByOwner(ownerIdentifier)
    if not row then return false, Lang.no_warehouse end

    local shared = decodeShared(row.shared)
    local newShared = {}
    for _, guest in ipairs(shared) do
        if tostring(guest.identifier) ~= tostring(targetIdentifier) then
            newShared[#newShared + 1] = guest
        end
    end

    local changed = MySQL.update.await('UPDATE hh_warehouses SET shared = ? WHERE id = ? AND owner_identifier = ?', {
        encodeShared(newShared),
        row.id,
        ownerIdentifier
    })

    if changed and changed > 0 then
        return true, Lang.guest_removed
    end

    return false, Lang.error
end)

RegisterNetEvent('hh_warehouses:server:forceExitOnStop', function()
    local src = source
    SetPlayerRoutingBucket(src, 0)
    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        SetEntityRoutingBucket(ped, 0)
    end
    playerInside[src] = nil
end)

AddEventHandler('playerDropped', function()
    local src = source
    playerInside[src] = nil
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    initDatabase()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    for src in pairs(playerInside) do
        SetPlayerRoutingBucket(src, 0)
        local ped = GetPlayerPed(src)
        if ped and ped ~= 0 then
            SetEntityRoutingBucket(ped, 0)
        end
    end

    for warehouseId, netId in pairs(parkedVehicles) do
        local vehicle = NetworkGetEntityFromNetworkId(netId)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            SetEntityRoutingBucket(vehicle, 0)
            FreezeEntityPosition(vehicle, false)
            SetEntityCoords(vehicle, Config.ParkIn.enterCoords.x, Config.ParkIn.enterCoords.y, Config.ParkIn.enterCoords.z, false, false, false, true)
        end
        parkedVehicles[warehouseId] = nil
    end
end)
