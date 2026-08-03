local QBCore = exports['qb-core']:GetCoreObject()

local ActiveByPlate = {}

local function trim(value)
    return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function getVehicleAndPlateFromSource(src, expectedNetId)
    local ped = GetPlayerPed(src)
    if ped == 0 then return nil, nil end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then return nil, nil end
    if GetPedInVehicleSeat(vehicle, -1) ~= ped then return nil, nil end

    if expectedNetId and expectedNetId > 0 then
        local netId = NetworkGetNetworkIdFromEntity(vehicle)
        if netId ~= expectedNetId then return nil, nil end
    end

    local plate = trim(GetVehicleNumberPlateText(vehicle))
    if plate == '' then return nil, nil end

    return vehicle, plate
end

local function ensureTable()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_vehicle_lightbars (
            id INT NOT NULL AUTO_INCREMENT,
            plate VARCHAR(20) NOT NULL,
            installed_by_cid VARCHAR(64) NULL,
            installed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (id),
            UNIQUE KEY uniq_hh_vehicle_lightbars_plate (plate)
        )
    ]], {})
end

local function isInstalledByPlate(plate)
    local rows = MySQL.query.await('SELECT id FROM hh_vehicle_lightbars WHERE plate = ? LIMIT 1', { plate })
    return rows[1] ~= nil
end

CreateThread(function()
    ensureTable()
end)

QBCore.Functions.CreateCallback('hh-lightbar:server:isInstalled', function(_, cb, plate)
    ensureTable()
    cb(isInstalledByPlate(trim(plate)))
end)

QBCore.Functions.CreateCallback('hh-lightbar:server:getVehicleState', function(_, cb, plate)
    local p = trim(plate)
    local installed = isInstalledByPlate(p)
    local state = ActiveByPlate[p] or { enabled = false, siren = false }
    state.installed = installed
    cb(state)
end)

QBCore.Functions.CreateUseableItem(Config.InstallItem, function(source)
    TriggerClientEvent('hh-lightbar:client:useInstallItem', source)
end)

RegisterNetEvent('hh-lightbar:server:finishInstall', function(netId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    ensureTable()

    local vehicle, plate = getVehicleAndPlateFromSource(src, tonumber(netId) or 0)
    if not vehicle then
        TriggerClientEvent('QBCore:Notify', src, 'You must be in the driver seat of the target vehicle.', 'error')
        return
    end

    if isInstalledByPlate(plate) then
        TriggerClientEvent('QBCore:Notify', src, ('Lightbar already installed on plate %s.'):format(plate), 'error')
        return
    end

    if not Player.Functions.RemoveItem(Config.InstallItem, 1) then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have a portable lightbar item.', 'error')
        return
    end

    MySQL.insert.await('INSERT INTO hh_vehicle_lightbars (plate, installed_by_cid) VALUES (?, ?)', {
        plate,
        Player.PlayerData.citizenid
    })

    ActiveByPlate[plate] = { enabled = false, siren = false, installed = true }
    Entity(vehicle).state:set('hh_lightbar', ActiveByPlate[plate], true)

    TriggerClientEvent('QBCore:Notify', src, ('Portable lightbar installed on %s.'):format(plate), 'success')
end)

RegisterNetEvent('hh-lightbar:server:toggleLightbar', function(netId)
    local src = source
    local vehicle, plate = getVehicleAndPlateFromSource(src, tonumber(netId) or 0)
    if not vehicle then return end

    ensureTable()
    if not isInstalledByPlate(plate) then
        TriggerClientEvent('QBCore:Notify', src, 'No portable lightbar installed on this vehicle.', 'error')
        return
    end

    local current = ActiveByPlate[plate] or { enabled = false, siren = false, installed = true }
    local nextState
    if current.enabled then
        nextState = { enabled = false, siren = false, installed = true }
    else
        nextState = { enabled = true, siren = true, installed = true }
    end

    ActiveByPlate[plate] = nextState
    Entity(vehicle).state:set('hh_lightbar', nextState, true)

    TriggerClientEvent('QBCore:Notify', src, nextState.enabled and 'Lightbar enabled.' or 'Lightbar disabled.', nextState.enabled and 'success' or 'primary')
end)

RegisterNetEvent('hh-lightbar:server:toggleSiren', function(netId)
    local src = source
    local vehicle, plate = getVehicleAndPlateFromSource(src, tonumber(netId) or 0)
    if not vehicle then return end

    local current = ActiveByPlate[plate] or { enabled = false, siren = false, installed = true }
    if not current.enabled then
        TriggerClientEvent('QBCore:Notify', src, 'Turn lightbar on first.', 'error')
        return
    end

    current.siren = not current.siren
    ActiveByPlate[plate] = current
    Entity(vehicle).state:set('hh_lightbar', current, true)

    TriggerClientEvent('QBCore:Notify', src, current.siren and 'Siren enabled.' or 'Siren muted.', 'primary')
end)

RegisterNetEvent('hh-lightbar:server:syncCurrentVehicle', function(netId)
    local src = source
    local vehicle, plate = getVehicleAndPlateFromSource(src, tonumber(netId) or 0)
    if not vehicle then return end

    local installed = isInstalledByPlate(plate)
    local state
    if installed then
        state = ActiveByPlate[plate] or { enabled = false, siren = false }
        state.installed = true
    else
        ActiveByPlate[plate] = nil
        state = { enabled = false, siren = false, installed = false }
    end
    Entity(vehicle).state:set('hh_lightbar', state, true)
end)
