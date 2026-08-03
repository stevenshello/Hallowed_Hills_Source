-- Functions

local function IsBackEngine(vehModel)
    return BackEngineVehicles[vehModel]
end

local function NormalizeVehiclePlate(plate)
    return (tostring(plate or ''):gsub('%s+', '')):upper()
end

local function PlayerHasVehicleKeys(plate)
    if GetResourceState('qb-vehiclekeys') ~= 'started' then
        return true
    end
    local candidates = {
        plate,
        tostring(plate):lower(),
        tostring(plate):upper()
    }
    for i = 1, #candidates do
        if exports['qb-vehiclekeys']:HasKeys(candidates[i]) == true then
            return true
        end
    end
    return false
end

local activeVehicleInventoryTouch = nil

local function TouchVehicleForCleanup(vehicle, inventoryType, plate)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    -- Treat opening trunk/glovebox as a real vehicle interaction so cleanup
    -- systems do not see the vehicle as abandoned while players are using it.
    SetEntityAsMissionEntity(vehicle, true, true)

    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    if netId and netId ~= 0 then
        print(('[qb-inventory][vehicle-touch] sending %s touch plate=%s netId=%s'):format(tostring(inventoryType), tostring(plate), tostring(netId)))
        TriggerServerEvent('qb-inventory:server:vehicleInventoryTouched', netId, plate, inventoryType)
    end
end

local function StartVehicleInventoryCleanupTouch(vehicle, inventoryType, plate)
    activeVehicleInventoryTouch = {
        vehicle = vehicle,
        inventoryType = inventoryType,
        plate = plate,
        token = GetGameTimer()
    }

    local token = activeVehicleInventoryTouch.token
    TouchVehicleForCleanup(vehicle, inventoryType, plate)

    CreateThread(function()
        while activeVehicleInventoryTouch and activeVehicleInventoryTouch.token == token do
            Wait(30000)
            if not activeVehicleInventoryTouch or activeVehicleInventoryTouch.token ~= token then
                return
            end

            local currentVehicle = activeVehicleInventoryTouch.vehicle
            if not currentVehicle or currentVehicle == 0 or not DoesEntityExist(currentVehicle) then
                return
            end

            TouchVehicleForCleanup(currentVehicle, activeVehicleInventoryTouch.inventoryType, activeVehicleInventoryTouch.plate)
        end
    end)
end

function StopVehicleInventoryCleanupTouch()
    activeVehicleInventoryTouch = nil
end

local function OpenTrunk(vehicle)
    LoadAnimDict('amb@prop_human_bum_bin@idle_b')
    TaskPlayAnim(PlayerPedId(), 'amb@prop_human_bum_bin@idle_b', 'idle_d', 4.0, 4.0, -1, 50, 0, false, false, false)
    if IsBackEngine(GetEntityModel(vehicle)) then
        SetVehicleDoorOpen(vehicle, 4, false, false)
    else
        SetVehicleDoorOpen(vehicle, 5, false, false)
    end
end

function CloseTrunk()
    local vehicle, distance = QBCore.Functions.GetClosestVehicle()
    if vehicle == 0 or distance > 5 then return end
    LoadAnimDict('amb@prop_human_bum_bin@idle_b')
    TaskPlayAnim(PlayerPedId(), 'amb@prop_human_bum_bin@idle_b', 'exit', 4.0, 4.0, -1, 50, 0, false, false, false)
    if IsBackEngine(GetEntityModel(vehicle)) then
        SetVehicleDoorShut(vehicle, 4, false)
    else
        SetVehicleDoorShut(vehicle, 5, false)
    end
end

-- Callbacks

QBCore.Functions.CreateClientCallback('qb-inventory:client:vehicleCheck', function(cb)
    local ped = PlayerPedId()

    -- Glovebox
    local inVehicle = GetVehiclePedIsIn(ped, false)
    if inVehicle ~= 0 then
        local plate = NormalizeVehiclePlate(GetVehicleNumberPlateText(inVehicle))
        if not PlayerHasVehicleKeys(plate) then
            QBCore.Functions.Notify('You need keys for this vehicle', 'error')
            cb(nil)
            return
        end
        StartVehicleInventoryCleanupTouch(inVehicle, 'glovebox', plate)
        local class = GetVehicleClass(inVehicle)
        local inventory = 'glovebox-' .. plate
        cb(inventory, class)
        return
    end

    -- Trunk
    local vehicle, distance = QBCore.Functions.GetClosestVehicle()
    if vehicle ~= 0 and distance < 5 then
        local pos = GetEntityCoords(ped)
        local dimensionMin, dimensionMax = GetModelDimensions(GetEntityModel(vehicle))
        local trunkpos = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, (dimensionMin.y), 0.0)
        if BackEngineVehicles[GetEntityModel(vehicle)] then trunkpos = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, (dimensionMax.y), 0.0) end
        if #(pos - trunkpos) < 2.2 then
            if GetVehicleDoorLockStatus(vehicle) < 2 then
                OpenTrunk(vehicle)
                local class = GetVehicleClass(vehicle)
                local plate = NormalizeVehiclePlate(GetVehicleNumberPlateText(vehicle))
                if not PlayerHasVehicleKeys(plate) then
                    QBCore.Functions.Notify('You need keys for this vehicle', 'error')
                    cb(nil)
                    return
                end
                StartVehicleInventoryCleanupTouch(vehicle, 'trunk', plate)
                local inventory = 'trunk-' .. plate
                cb(inventory, class)
            else
                QBCore.Functions.Notify(Lang:t('notify.vlocked'), 'error')
                return
            end
        end
    end
    cb(nil)
end)
