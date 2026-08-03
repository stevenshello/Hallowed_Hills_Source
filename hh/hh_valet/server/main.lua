local QBCore = exports['qb-core']:GetCoreObject()

local function dbg(msg)
    if Config.EnableDebug then
        print(('[hh_valet] %s'):format(msg))
    end
end

local function trim(value)
    if type(value) ~= 'string' then return value end
    return (value:gsub('^%s*(.-)%s*$', '%1'))
end

QBCore.Functions.CreateCallback('hh-valet:server:GetOwnedVehicles', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({})
        return
    end

    local citizenId = Player.PlayerData.citizenid
    local rows = MySQL.query.await('SELECT plate, vehicle, garage, fuel, engine, body, state FROM player_vehicles WHERE citizenid = ? ORDER BY vehicle ASC', {
        citizenId
    }) or {}

    local vehicles = {}

    for _, row in ipairs(rows) do
        local isStored = tonumber(row.state) == 1
        if (not Config.BringOutOnlyStored) or isStored then
            local sharedVehicle = QBCore.Shared.Vehicles[row.vehicle]
            local label

            if sharedVehicle and sharedVehicle.brand and sharedVehicle.brand ~= '' then
                label = ('%s %s'):format(sharedVehicle.brand, sharedVehicle.name or row.vehicle)
            elseif sharedVehicle and sharedVehicle.name then
                label = sharedVehicle.name
            else
                label = tostring(row.vehicle)
            end

            vehicles[#vehicles + 1] = {
                plate = trim(row.plate),
                vehicle = row.vehicle,
                label = label,
                garage = row.garage or 'unknown',
                fuel = tonumber(row.fuel) or 100,
                engine = tonumber(row.engine) or 1000,
                body = tonumber(row.body) or 1000,
                state = tonumber(row.state) or 0,
            }
        end
    end

    dbg(('src=%s returning %s valet vehicles'):format(source, #vehicles))
    cb(vehicles)
end)

QBCore.Functions.CreateCallback('hh-valet:server:ChargeFee', function(source, cb)
    local fee = tonumber(Config.ValetFee) or 0
    if fee <= 0 then
        cb(true)
        return
    end

    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb(false)
        return
    end

    local bank = Player.PlayerData.money.bank or 0
    if bank < fee then
        cb(false)
        return
    end

    Player.Functions.RemoveMoney('bank', fee, 'valet-request')
    cb(true)
end)
