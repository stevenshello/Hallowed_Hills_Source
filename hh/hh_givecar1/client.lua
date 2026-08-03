local QBCore = exports['qb-core']:GetCoreObject()

local function trimPlate(value)
    return (tostring(value or ''):gsub('^%s*(.-)%s*$', '%1'))
end

QBCore.Functions.CreateClientCallback('hh-givecar:client:getCurrentVehicleData', function(cb)
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then
        cb({ ok = false, error = 'You must be in a vehicle.' })
        return
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        cb({ ok = false, error = 'You must be the driver.' })
        return
    end

    local modelHash = GetEntityModel(vehicle)
    local sharedVehicle = QBCore.Shared.VehicleHashes[modelHash]
    local modelName = sharedVehicle and sharedVehicle.model or nil

    if not modelName then
        cb({ ok = false, error = 'Vehicle is not in qb-core/shared/vehicles.lua.' })
        return
    end

    local plate = trimPlate(GetVehicleNumberPlateText(vehicle))
    if plate == '' then
        cb({ ok = false, error = 'Vehicle plate is invalid.' })
        return
    end

    cb({
        ok = true,
        plate = plate,
        model = modelName,
        hash = modelHash,
        mods = QBCore.Functions.GetVehicleProperties(vehicle),
        fuel = math.floor(GetVehicleFuelLevel(vehicle)),
        engine = math.floor(GetVehicleEngineHealth(vehicle)),
        body = math.floor(GetVehicleBodyHealth(vehicle)),
    })
end)
