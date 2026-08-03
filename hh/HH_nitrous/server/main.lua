local QBCore = exports['qb-core']:GetCoreObject()

local function trim(value)
    return tostring(value or ''):gsub('^%s*(.-)%s*$', '%1')
end

local function fetchVehicleModsByPlate(plate)
    local normalizedPlate = trim(plate)
    if normalizedPlate == '' then
        return nil, nil
    end

    local row = MySQL.single.await('SELECT mods FROM player_vehicles WHERE plate = ? LIMIT 1', { normalizedPlate })
    if not row then
        return nil, normalizedPlate
    end

    local mods = {}
    if row.mods and row.mods ~= '' then
        mods = json.decode(row.mods) or {}
    end

    return mods, normalizedPlate
end

local function saveVehicleModsByPlate(plate, mods)
    local normalizedPlate = trim(plate)
    if normalizedPlate == '' then
        return false
    end

    MySQL.update.await('UPDATE player_vehicles SET mods = ? WHERE plate = ?', {
        json.encode(mods or {}),
        normalizedPlate
    })

    return true
end

local function buildNitrousState(level)
    local maxLevel = tonumber(Config.MaxLevel) or 100.0
    local safeLevel = math.max(0.0, math.min(maxLevel, tonumber(level) or maxLevel))
    return {
        installed = true,
        level = safeLevel,
        maxLevel = maxLevel,
    }
end

QBCore.Functions.CreateCallback('HH_nitrous:server:GetNitrousData', function(_, cb, plate)
    local mods = fetchVehicleModsByPlate(plate)
    if not mods then
        cb(nil)
        return
    end

    cb(mods.hhNitrous)
end)

RegisterNetEvent('HH_nitrous:server:InstallNitrous', function(plate, itemSlot)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then
        return
    end

    local mods, normalizedPlate = fetchVehicleModsByPlate(plate)
    if not mods or not normalizedPlate then
        TriggerClientEvent('QBCore:Notify', src, 'This vehicle cannot store installed nitrous.', 'error')
        return
    end

    local item = itemSlot and player.PlayerData.items and player.PlayerData.items[tonumber(itemSlot)] or exports['qb-inventory']:GetItemByName(src, Config.ItemName)
    if not item or item.name ~= Config.ItemName then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have nitrous to install.', 'error')
        return
    end

    if mods.hhNitrous and mods.hhNitrous.installed and tonumber(mods.hhNitrous.level or 0) > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'This vehicle already has nitrous installed.', 'error')
        return
    end

    if not exports['qb-inventory']:RemoveItem(src, Config.ItemName, 1, item.slot, 'HH_nitrous:install') then
        TriggerClientEvent('QBCore:Notify', src, 'Nitrous install failed.', 'error')
        return
    end

    local startingLevel = Config.RefillOnInstall == false and tonumber(mods.hhNitrous and mods.hhNitrous.level) or tonumber(Config.MaxLevel)
    mods.hhNitrous = buildNitrousState(startingLevel)
    saveVehicleModsByPlate(normalizedPlate, mods)

    local itemInfo = QBCore.Shared.Items[Config.ItemName]
    if itemInfo then
        TriggerClientEvent('inventory:client:ItemBox', src, itemInfo, 'remove', 1)
    end

    TriggerClientEvent('HH_nitrous:client:ApplyNitrousState', src, normalizedPlate, mods.hhNitrous)
    TriggerClientEvent('QBCore:Notify', src, 'Nitrous installed successfully.', 'success')
end)

RegisterNetEvent('HH_nitrous:server:UpdateNitrousLevel', function(plate, level)
    local mods, normalizedPlate = fetchVehicleModsByPlate(plate)
    if not mods or not normalizedPlate then
        return
    end

    if not mods.hhNitrous or not mods.hhNitrous.installed then
        return
    end

    mods.hhNitrous = buildNitrousState(level)
    saveVehicleModsByPlate(normalizedPlate, mods)
end)
