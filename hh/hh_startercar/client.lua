local QBCore = exports['qb-core']:GetCoreObject()

local function loadModel(model)
    local modelHash = joaat(model)

    if not IsModelInCdimage(modelHash) or not IsModelValid(modelHash) then
        QBCore.Functions.Notify(('Vehicle model %s is not valid/streamed.'):format(model), 'error', 7500)
        return nil
    end

    RequestModel(modelHash)
    local timeout = GetGameTimer() + 10000

    while not HasModelLoaded(modelHash) do
        Wait(25)
        if GetGameTimer() > timeout then
            QBCore.Functions.Notify(('Timed out loading %s.'):format(model), 'error', 7500)
            return nil
        end
    end

    return modelHash
end

RegisterNetEvent('hh_startercar:client:spawnStarterVehicle', function(model, plate)
    local ped = PlayerPedId()
    local modelHash = loadModel(model)
    if not modelHash then return end

    local playerCoords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    local heading = GetEntityHeading(ped)

    local spawnCoords = vector4(
        playerCoords.x + (forward.x * Config.SpawnDistance),
        playerCoords.y + (forward.y * Config.SpawnDistance),
        playerCoords.z,
        heading
    )

    QBCore.Functions.SpawnVehicle(model, function(vehicle)
        if not vehicle or vehicle == 0 then
            QBCore.Functions.Notify('Could not spawn your starter vehicle. It is still owned in your garage.', 'error', 7500)
            return
        end

        SetVehicleNumberPlateText(vehicle, plate)
        SetEntityAsMissionEntity(vehicle, true, true)
        SetVehicleEngineOn(vehicle, true, true, false)
        SetVehicleDirtLevel(vehicle, 0.0)

        if Config.UseFuelExport and Config.FuelResource and GetResourceState(Config.FuelResource) == 'started' then
            exports[Config.FuelResource]:SetFuel(vehicle, Config.FuelAmount or 100.0)
        end

        if Config.GiveKeysOnSpawn and Config.KeyEvent then
            TriggerEvent(Config.KeyEvent, plate)
        end

        if Config.WarpIntoVehicle then
            TaskWarpPedIntoVehicle(ped, vehicle, -1)
        end

        SetModelAsNoLongerNeeded(modelHash)
    end, spawnCoords, true)
end)
