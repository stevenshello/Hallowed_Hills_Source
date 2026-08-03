local QBCore = exports['qb-core']:GetCoreObject()

function QBCore.Functions.SpawnVehicle(source, model, coords, warp)
    print(string.format("[VEHICLE SPAWN] Attempting to spawn vehicle for [%s]: model=%s", GetPlayerName(source), tostring(model)))
    local ped = GetPlayerPed(source)
    model = type(model) == 'string' and joaat(model) or model

    if not coords then
        coords = GetEntityCoords(ped)
    end

    local heading = coords.w or GetEntityHeading(ped) or 0.0

    -- Validate model
    if not IsModelValid(model) then
        print(string.format("[VEHICLE SPAWN] ERROR: Invalid vehicle model '%s' for [%s]", tostring(model), GetPlayerName(source)))
        return 0
    end

    -- Validate model type (must be some kind of vehicle)
    if not (IsThisModelACar(model) or IsThisModelABike(model) or IsThisModelAQuadbike(model)
        or IsThisModelABoat(model) or IsThisModelAHeli(model) or IsThisModelAPlane(model)) then
        print(string.format("[VEHICLE SPAWN] ERROR: Model '%s' is not a vehicle for [%s]", tostring(model), GetPlayerName(source)))
        return 0
    end

    -- Request model load
    if not HasModelLoaded(model) then
        RequestModel(model)
        local timeout = 0
        while not HasModelLoaded(model) and timeout < 5000 do
            Wait(10)
            timeout = timeout + 10
        end
        if timeout >= 5000 then
            print(string.format("[VEHICLE SPAWN] ERROR: Timeout loading model '%s' for [%s]", tostring(model), GetPlayerName(source)))
            return 0
        end
    end

    -- Check spawn area
    local spawnClear = true
    for _, vehicle in ipairs(GetAllVehicles()) do
        if #(vector3(coords.x, coords.y, coords.z) - GetEntityCoords(vehicle)) < 3.0 then
            spawnClear = false
            break
        end
    end

    if not spawnClear then
        print(string.format("[VEHICLE SPAWN] ERROR: Spawn area blocked for [%s]", GetPlayerName(source)))
        TriggerClientEvent('QBCore:Notify', source, 'Spawn area blocked', 'error', 4000)
        return 0
    end

    -- Attempt to create vehicle
    local veh = CreateVehicle(model, coords.x, coords.y, coords.z, heading, true, true)

    if not DoesEntityExist(veh) or veh == 0 then
        print(string.format("[VEHICLE SPAWN] ERROR: Failed to create vehicle entity for model '%s' for [%s]", tostring(model), GetPlayerName(source)))
        TriggerClientEvent('QBCore:Notify', source, 'Vehicle failed to spawn', 'error', 4000)
        return 0
    end

    -- Warp player inside if requested
    if warp then
        TaskWarpPedIntoVehicle(ped, veh, -1)
    end

    -- Log success to console and via qb-log
    print("vehicle " .. tostring(model) .. " (" .. tostring(joaat(model)) .. "/" .. tostring(veh) .. ") successfully spawned")
    TriggerEvent('qb-log:server:CreateLog', 'vehicleshop', 'Vehicle Spawned', 'green', ('Player %s spawned vehicle model: %s (Entity: %s, Hash: %s)'):format(
        GetPlayerName(source),
        tostring(model),
        veh,
        tostring(joaat(model))
    ))

    return veh
end

-- /car command override
RegisterNetEvent('QBCore:Command:SpawnVehicle', function(vehName)
    local src = source
    local ped = GetPlayerPed(src)

    if not vehName or vehName == '' then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /car <vehicle_model>', 'error', 5000)
        print(string.format("[VEHICLE SPAWN] ERROR: Command used by [%s] without specifying vehicle model", GetPlayerName(src)))
        return
    end

    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    local veh = QBCore.Functions.SpawnVehicle(src, vehName, vector4(coords.x, coords.y, coords.z, heading), true)

    if veh == 0 or not DoesEntityExist(veh) then
        print("vehicle " .. vehName .. " (" .. tostring(joaat(vehName)) .. ") failed to spawn")
    else
        -- Log success to console and via qb-log
        print("vehicle " .. vehName .. " (" .. tostring(joaat(vehName)) .. "/" .. tostring(veh) .. ") successfully spawned")
        TriggerEvent('qb-log:server:CreateLog', 'vehicleshop', 'Vehicle Spawned', 'green', ('Player %s spawned vehicle model: %s (Entity: %s, Hash: %s)'):format(
            GetPlayerName(src),
            vehName,
            veh,
            tostring(joaat(vehName))
        ))
    end
end)

print("[VEHICLE HANDLER] Console-logging vehicle handler loaded successfully.")
