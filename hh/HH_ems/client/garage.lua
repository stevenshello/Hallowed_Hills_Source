local QBCore = exports['qb-core']:GetCoreObject()
local EMSGarage = {} -- Stores all EMS vehicles in the "void" per plate

-- Check if vehicle belongs to EMS job (ground vehicles + helicopters)
local function IsEMSVehicle(vehicle)
    if not DoesEntityExist(vehicle) then return false end
    local model = GetEntityModel(vehicle)

    -- Check all authorized vehicles for EMS (any job group)
    for _, vehicles in pairs(Config.AuthorizedVehicles) do
        for vehicleName, _ in pairs(vehicles) do
            if model == GetHashKey(vehicleName) then
                return true
            end
        end
    end
    return false
end

-- Store vehicle in EMS void
local function StoreEMSVehicle(vehicle)
    if not DoesEntityExist(vehicle) then return end
    local plate = GetVehicleNumberPlateText(vehicle)
    if EMSGarage[plate] then
        QBCore.Functions.Notify("This vehicle is already in the EMS garage.", "error")
        return
    end

    local model = GetEntityModel(vehicle)
    local extras = {}
    for i = 1, 12 do
        extras[i] = IsVehicleExtraTurnedOn(vehicle, i)
    end

    local coords = GetEntityCoords(vehicle)
    local heading = GetEntityHeading(vehicle)

    EMSGarage[plate] = {
        model = model,
        extras = extras,
        coords = coords,
        heading = heading
    }

    QBCore.Functions.DeleteVehicle(vehicle)
    QBCore.Functions.Notify("Vehicle stored in EMS garage.", "success")
end

-- Spawn vehicle from EMS void
local function SpawnEMSVehicle(model)
    local spawnCoords = Config.Locations['vehicle'][1]
    local heading = spawnCoords.w or 0
    local vehicle = CreateVehicle(model, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading, true, false)
    local plate = GeneratePlate()
    SetVehicleNumberPlateText(vehicle, plate)

    -- Restore extras if vehicle is in EMSGarage
    for storedPlate, data in pairs(EMSGarage) do
        if data.model == model then
            for k, v in pairs(data.extras) do
                SetVehicleExtra(vehicle, k, not v)
            end
            EMSGarage[storedPlate] = nil
            break
        end
    end

    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
    QBCore.Functions.Notify("Vehicle spawned from EMS garage.", "success")
end

-- Simple plate generator
function GeneratePlate()
    local plate = "EMS"..math.random(1000,9999)
    return plate
end

-- Garage marker and interaction
CreateThread(function()
    local garageLocations = {}
    -- Merge ground vehicle and helicopter locations
    for _, v in ipairs(Config.Locations['vehicle']) do table.insert(garageLocations, v) end
    table.insert(garageLocations, vector4(351.5613, -587.4991, 74.5560, 160.5000)) -- helicopter garage

    while true do
        Wait(0)
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for _, garageCoords in ipairs(garageLocations) do
            local distance = #(coords - vector3(garageCoords.x, garageCoords.y, garageCoords.z))
            if distance < 8.0 then -- works for helicopters too
                -- Adjust Z offset for helicopters
                local zOffset = garageCoords.z > 70 and 2.0 or 1.0
                DrawText3D(garageCoords.x, garageCoords.y, garageCoords.z + zOffset, "[E] Store Vehicle")

                -- Store vehicle
                if IsControlJustPressed(0, 38) then
                    local vehicle = GetVehiclePedIsIn(ped, false)
                    if vehicle and IsEMSVehicle(vehicle) then
                        StoreEMSVehicle(vehicle)
                    else
                        QBCore.Functions.Notify("You must be in an EMS vehicle!", "error")
                    end
                end
            end
        end
    end
end)

-- 3D text helper
function DrawText3D(x, y, z, text)
    local onScreen,_x,_y=World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextCentre(true)
        SetTextColour(255, 255, 255, 215)
        SetTextDropshadow(0, 0, 0, 0, 55)
        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(_x,_y)
    end
end
