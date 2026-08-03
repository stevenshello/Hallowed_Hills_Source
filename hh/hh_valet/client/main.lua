local QBCore = exports['qb-core']:GetCoreObject()
local lastRequestAt = 0

local function dbg(msg)
    if Config.EnableDebug then
        print(('[hh_valet] %s'):format(msg))
    end
end

local function closeValetMenu()
    if GetResourceState('qb-menu') == 'started' then
        pcall(function()
            exports['qb-menu']:closeMenu()
        end)
    end

    SetNuiFocus(false, false)
    if SetNuiFocusKeepInput then
        SetNuiFocusKeepInput(false)
    end
end

local function secondsRemaining()
    local now = GetGameTimer()
    local elapsed = (now - lastRequestAt) / 1000.0
    local remaining = (Config.CooldownSeconds or 0) - elapsed
    if remaining < 0 then remaining = 0 end
    return math.ceil(remaining)
end

local function canRequestValet()
    local remaining = secondsRemaining()
    return remaining <= 0, remaining
end

local function findRoadSpawn(origin)
    local found, pos, heading = GetClosestVehicleNodeWithHeading(origin.x, origin.y, origin.z, 1, 3.0, 0)
    if found and pos then
        local x, y, z = pos[1], pos[2], pos[3]
        if #(vector3(x, y, z) - origin) <= (Config.MaxRoadDistance or 220.0)
            and not IsAnyVehicleNearPoint(x, y, z, Config.SpawnRadiusClearance or 3.5) then
            return vector4(x, y, z + 0.35, heading)
        end
    end

    for i = 1, 20 do
        local ok, nodePos, nodeHeading = GetNthClosestVehicleNodeWithHeading(origin.x, origin.y, origin.z, i, 1, 3.0, 0)
        if ok and nodePos then
            local x, y, z = nodePos[1], nodePos[2], nodePos[3]
            if #(vector3(x, y, z) - origin) <= (Config.MaxRoadDistance or 220.0)
                and not IsAnyVehicleNearPoint(x, y, z, Config.SpawnRadiusClearance or 3.5) then
                return vector4(x, y, z + 0.35, nodeHeading)
            end
        end
    end

    return nil
end

local function setRouteBlip(vehicle)
    local blip = AddBlipForEntity(vehicle)
    SetBlipSprite(blip, 225)
    SetBlipColour(blip, 5)
    SetBlipScale(blip, 0.85)
    SetBlipRoute(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Valet Vehicle')
    EndTextCommandSetBlipName(blip)

    CreateThread(function()
        Wait((Config.BlipDurationSeconds or 30) * 1000)
        if DoesBlipExist(blip) then
            SetBlipRoute(blip, false)
            RemoveBlip(blip)
        end
    end)
end

local function setVehicleFuel(vehicle, fuel)
    local amount = tonumber(fuel) or 100.0
    local fuelExports = {
        'lc_fuel',
        'LegacyFuel',
        'ps-fuel',
        'cdn-fuel',
        'qb-sna-fuel',
        'sna-fuel',
        'ox_fuel',
        'ti_fuel',
        'okokGasStation'
    }

    for _, resourceName in ipairs(fuelExports) do
        if GetResourceState(resourceName) == 'started' then
            local ok = pcall(function()
                exports[resourceName]:SetFuel(vehicle, amount)
            end)
            if ok then
                return true
            end
        end
    end

    SetVehicleFuelLevel(vehicle, amount + 0.0)
    return false
end

RegisterCommand(Config.Command or 'valet', function()
    local inVeh = IsPedInAnyVehicle(PlayerPedId(), false)
    if inVeh then
        QBCore.Functions.Notify('Exit your current vehicle before calling valet.', 'error')
        return
    end

    local allowed, remaining = canRequestValet()
    if not allowed then
        QBCore.Functions.Notify(('Valet is busy. Try again in %ss.'):format(remaining), 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh-valet:server:GetOwnedVehicles', function(vehicles)
        if not vehicles or #vehicles == 0 then
            QBCore.Functions.Notify('No stored vehicles available for valet.', 'error')
            return
        end

        local menu = {
            {
                header = 'Valet Service',
                isMenuHeader = true,
                icon = 'fa-solid fa-car'
            }
        }

        for _, veh in ipairs(vehicles) do
            menu[#menu + 1] = {
                header = ('%s [%s]'):format(veh.label or veh.vehicle, veh.plate or 'NO-PLATE'),
                txt = ('Garage: %s | Fuel: %s%%'):format(veh.garage or 'unknown', math.floor(veh.fuel or 0)),
                icon = 'fa-solid fa-car-side',
                params = {
                    event = 'hh-valet:client:RequestVehicle',
                    args = veh
                }
            }
        end

        exports['qb-menu']:openMenu(menu)
    end)
end, false)

RegisterNetEvent('hh-valet:client:RequestVehicle', function(data)
    closeValetMenu()

    if not data or not data.plate or not data.vehicle then
        QBCore.Functions.Notify('Invalid valet request.', 'error')
        return
    end

    local allowed, remaining = canRequestValet()
    if not allowed then
        QBCore.Functions.Notify(('Valet is busy. Try again in %ss.'):format(remaining), 'error')
        return
    end

    local ped = PlayerPedId()
    local origin = GetEntityCoords(ped)
    local spawnCoords = findRoadSpawn(origin)

    if not spawnCoords then
        QBCore.Functions.Notify('No nearby street spawn point found.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh-valet:server:ChargeFee', function(paid)
        if not paid then
            QBCore.Functions.Notify('Not enough money for valet service.', 'error')
            return
        end

        QBCore.Functions.TriggerCallback('qb-garages:server:spawnvehicle', function(netId, properties, vehPlate)
            closeValetMenu()

            if not netId or netId == 0 then
                QBCore.Functions.Notify('Valet failed to deliver your vehicle.', 'error')
                return
            end

            local timeoutAt = GetGameTimer() + 7000
            while not NetworkDoesNetworkIdExist(netId) and GetGameTimer() < timeoutAt do
                Wait(10)
            end

            if not NetworkDoesNetworkIdExist(netId) then
                QBCore.Functions.Notify('Valet delivery timed out.', 'error')
                return
            end

            local vehicle = NetworkGetEntityFromNetworkId(netId)
            if vehicle == 0 or not DoesEntityExist(vehicle) then
                QBCore.Functions.Notify('Valet could not finalize your vehicle.', 'error')
                return
            end

            QBCore.Functions.SetVehicleProperties(vehicle, properties or {})
            local fuel = tonumber(data.fuel) or 100
            setVehicleFuel(vehicle, fuel)

            SetVehicleEngineOn(vehicle, true, true, false)
            TriggerEvent('vehiclekeys:client:SetOwner', vehPlate)
            TriggerServerEvent('qb-garages:server:updateVehicleState', 0, vehPlate)

            if Config.WarpIntoVehicle then
                TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
            end

            setRouteBlip(vehicle)
            lastRequestAt = GetGameTimer()

            local fee = tonumber(Config.ValetFee) or 0
            if fee > 0 then
                QBCore.Functions.Notify(('Valet delivered %s for $%s.'):format(data.label or data.vehicle, fee), 'success')
            else
                QBCore.Functions.Notify(('Valet delivered %s.'):format(data.label or data.vehicle), 'success')
            end

            dbg(('spawned plate=%s model=%s at %.2f %.2f %.2f'):format(
                tostring(vehPlate),
                tostring(data.vehicle),
                spawnCoords.x,
                spawnCoords.y,
                spawnCoords.z
            ))
        end, data.plate, data.vehicle, spawnCoords, true)
    end)
end)

RegisterNetEvent('hh-valet:client:ForceCloseMenu', closeValetMenu)
