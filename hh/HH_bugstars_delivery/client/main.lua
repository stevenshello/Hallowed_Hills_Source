local QBCore = exports[Config.CoreName]:GetCoreObject()

local DepotPed = nil
local DepotBlip = nil
local CurrentBlip = nil
local Active = nil
local NearDepot = false
local MenuOpen = false

local function Debug(msg)
    if Config.Debug then
        print(('[HH Bugstars][CLIENT] %s'):format(msg))
    end
end

local function Notify(msg, msgType, length)
    QBCore.Functions.Notify(msg, msgType or 'primary', length or 5000)
end

local function LoadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return false end
    RequestModel(hash)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        Wait(25)
        if GetGameTimer() > timeout then return false end
    end
    return hash
end

local function DrawText3D(coords, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    DrawText(0.0, 0.0)
    local factor = (string.len(text)) / 370
    DrawRect(0.0, 0.0125, 0.017 + factor, 0.03, 10, 6, 18, 165)
    ClearDrawOrigin()
end

local function GroundZAt(coords, zOffset)
    local spawnCfg = Config.Spawn or {}
    local searchUp = spawnCfg.groundSearchUp or 1.5
    local maxAbove = spawnCfg.maxGroundAbove or 2.25
    local maxBelow = spawnCfg.maxGroundBelow or 3.0
    local configuredZ = coords.z
    local resolvedZ = configuredZ

    RequestCollisionAtCoord(coords.x, coords.y, configuredZ)

    -- Important: do NOT search from high above the coord at the docks.
    -- GetGroundZFor_3dCoord returns the highest surface below the test Z,
    -- so a big +25 search can select a warehouse roof instead of the street.
    local testOffsets = { searchUp, 1.0, 0.5, 0.0, -0.5, 2.0 }

    for attempt = 1, 35 do
        for _, offset in ipairs(testOffsets) do
            local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, configuredZ + offset, false)
            if found then
                local delta = groundZ - configuredZ
                if delta <= maxAbove and delta >= -maxBelow then
                    resolvedZ = groundZ
                    return resolvedZ + (zOffset or 0.0)
                else
                    Debug(('Ignored bad ground Z %.3f at %.2f %.2f because delta %.3f looked like roof/basement'):format(groundZ, coords.x, coords.y, delta))
                end
            end
        end
        Wait(40)
    end

    -- Fallback: trust the configured coordinate instead of letting GTA pick a roof.
    return configuredZ + (zOffset or 0.0)
end

local function IsSpawnClear(coords, radius)
    radius = radius or 5.0

    -- Some qb-core builds do not include QBCore.Functions.IsSpawnPointClear.
    -- The old version hard errored here, which stopped the van before CreateVehicle() ever ran.
    if QBCore.Functions and QBCore.Functions.IsSpawnPointClear then
        return QBCore.Functions.IsSpawnPointClear(vector3(coords.x, coords.y, coords.z), radius)
    end

    if IsAnyVehicleNearPoint(coords.x, coords.y, coords.z, radius) then
        Debug(('Vehicle spawn blocked by another vehicle near %.2f %.2f %.2f'):format(coords.x, coords.y, coords.z))
        return false
    end

    return true
end

local function SetVehicleFuelFull(vehicle)
    if not Config.Vehicle.fullFuel or not DoesEntityExist(vehicle) then return end

    SetVehicleFuelLevel(vehicle, 100.0)
    pcall(function()
        if not DecorIsRegisteredAsType('_FUEL_LEVEL', 1) then
            DecorRegister('_FUEL_LEVEL', 1)
        end
        DecorSetFloat(vehicle, '_FUEL_LEVEL', 100.0)
    end)

    for _, res in ipairs(Config.FuelExports or {}) do
        if GetResourceState(res) == 'started' then
            pcall(function()
                exports[res]:SetFuel(vehicle, 100.0)
            end)
        end
    end
end

local function GiveVehicleKeys(vehicle, plate)
    if not DoesEntityExist(vehicle) then return end

    plate = plate or GetVehicleNumberPlateText(vehicle)
    if not plate or plate == '' then return end
    plate = string.gsub(plate, '^%s*(.-)%s*$', '%1')

    -- Covers common QBCore vehicle key resources/events. pcall keeps this safe on servers
    -- that do not run one of these resources.
    pcall(function() TriggerEvent('vehiclekeys:client:SetOwner', plate) end)
    pcall(function() TriggerEvent('qb-vehiclekeys:client:AddKeys', plate) end)
    pcall(function() TriggerEvent('qb-vehiclekeys:client:SetOwner', plate) end)
    pcall(function() exports['qb-vehiclekeys']:GiveKeys(plate) end)
    pcall(function() exports['qbx_vehiclekeys']:GiveKeys(vehicle) end)

    Debug(('Requested vehicle keys for plate %s'):format(plate))
end

local function ForceVehicleDrivable(vehicle, plate)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return false end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetEntityVisible(vehicle, true, false)
    ResetEntityAlpha(vehicle)
    SetEntityCollision(vehicle, true, true)
    FreezeEntityPosition(vehicle, false)
    SetEntityDynamic(vehicle, true)
    SetEntityInvincible(vehicle, false)

    SetVehicleUndriveable(vehicle, false)
    SetVehicleEngineCanDegrade(vehicle, true)
    SetVehicleEngineHealth(vehicle, 1000.0)
    SetVehicleBodyHealth(vehicle, 1000.0)
    SetVehiclePetrolTankHealth(vehicle, 1000.0)
    SetVehicleFixed(vehicle)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleDoorsLocked(vehicle, 1)
    SetVehicleDoorsLockedForAllPlayers(vehicle, false)
    SetVehicleDoorsLockedForPlayer(vehicle, PlayerId(), false)
    SetVehicleNeedsToBeHotwired(vehicle, false)
    SetVehicleHandbrake(vehicle, false)
    SetVehicleBrakeLights(vehicle, false)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehicleFuelFull(vehicle)

    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    if netId and netId ~= 0 then
        SetNetworkIdExistsOnAllMachines(netId, true)
        SetNetworkIdCanMigrate(netId, true)
    end

    GiveVehicleKeys(vehicle, plate)
    return true
end

local function ClearCurrentBlip()
    if CurrentBlip and DoesBlipExist(CurrentBlip) then
        RemoveBlip(CurrentBlip)
    end
    CurrentBlip = nil
end

local function SetRouteBlip(coords, label)
    ClearCurrentBlip()
    CurrentBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(CurrentBlip, 1)
    SetBlipDisplay(CurrentBlip, 4)
    SetBlipScale(CurrentBlip, 0.85)
    SetBlipColour(CurrentBlip, Config.Route.gpsColor or 83)
    SetBlipRoute(CurrentBlip, true)
    SetBlipRouteColour(CurrentBlip, Config.Route.gpsColor or 83)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or 'Bugstars Delivery')
    EndTextCommandSetBlipName(CurrentBlip)

    if Config.Route.waypoint then
        SetNewWaypoint(coords.x, coords.y)
    end
end

local function CleanupVehicle()
    if Active and Active.vehicle and DoesEntityExist(Active.vehicle) then
        SetEntityAsMissionEntity(Active.vehicle, true, true)
        DeleteVehicle(Active.vehicle)
        if DoesEntityExist(Active.vehicle) then
            DeleteEntity(Active.vehicle)
        end
    end
end

local function ResetJob(deleteVehicle)
    ClearCurrentBlip()
    if deleteVehicle then CleanupVehicle() end
    Active = nil
end

local function SpawnDepotPed()
    if DepotPed and DoesEntityExist(DepotPed) then return end

    local hash = LoadModel(Config.Depot.pedModel)
    if not hash then
        print('[HH Bugstars] Invalid ped model: ' .. tostring(Config.Depot.pedModel))
        return
    end

    local p = Config.Depot.ped
    local groundZ = GroundZAt(vector3(p.x, p.y, p.z), (Config.Spawn and Config.Spawn.pedZOffset) or 0.0)
    DepotPed = CreatePed(0, hash, p.x, p.y, groundZ, p.w, false, false)
    SetEntityHeading(DepotPed, p.w)
    RequestCollisionAtCoord(p.x, p.y, groundZ)
    SetEntityCoordsNoOffset(DepotPed, p.x, p.y, groundZ, false, false, false)
    SetEntityInvincible(DepotPed, true)
    SetBlockingOfNonTemporaryEvents(DepotPed, true)
    Wait(250)
    FreezeEntityPosition(DepotPed, true)

    if Config.Depot.pedScenario then
        TaskStartScenarioInPlace(DepotPed, Config.Depot.pedScenario, 0, true)
    end

    if GetResourceState(Config.TargetName) == 'started' then
        exports[Config.TargetName]:AddTargetEntity(DepotPed, {
            options = {
                {
                    icon = 'fas fa-bug',
                    label = 'Open Bugstars Delivery',
                    action = function()
                        TriggerEvent('hh_bugstars:client:openMenu')
                    end
                }
            },
            distance = Config.Depot.interactionDistance or 2.5
        })
    end

    SetModelAsNoLongerNeeded(hash)
end

local function CreateDepotBlip()
    if not Config.Depot.blip.enabled then return end
    if DepotBlip and DoesBlipExist(DepotBlip) then return end

    local p = Config.Depot.ped
    DepotBlip = AddBlipForCoord(p.x, p.y, p.z)
    SetBlipSprite(DepotBlip, Config.Depot.blip.sprite)
    SetBlipDisplay(DepotBlip, 4)
    SetBlipScale(DepotBlip, Config.Depot.blip.scale)
    SetBlipColour(DepotBlip, Config.Depot.blip.color)
    SetBlipAsShortRange(DepotBlip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.Depot.blip.name)
    EndTextCommandSetBlipName(DepotBlip)
end

local function SpawnJobVehicle(routeData)
    local s = Config.Depot.vehicleSpawn
    local clearRadius = (Config.Vehicle and Config.Vehicle.spawnClearRadius) or 4.0

    if not IsSpawnClear(s, clearRadius) then
        TriggerServerEvent('hh_bugstars:server:cancelRoute')
        Notify(Config.Notifications.spawnBlocked, 'error')
        return false
    end

    local hash = LoadModel(Config.Vehicle.model)
    if not hash then
        TriggerServerEvent('hh_bugstars:server:cancelRoute')
        Notify('Bugstars van model is invalid: ' .. tostring(Config.Vehicle.model), 'error')
        return false
    end

    RequestCollisionAtCoord(s.x, s.y, s.z)
    local timeout = GetGameTimer() + 2500
    while not HasCollisionLoadedAroundEntity(PlayerPedId()) and GetGameTimer() < timeout do
        Wait(25)
    end

    -- Vehicle spawning gets its own simple logic. Do not use the strict roof-safe ped logic as a hard blocker.
    local spawnZ = s.z + ((Config.Spawn and Config.Spawn.vehicleZOffset) or 0.35)
    local groundZ = GroundZAt(vector3(s.x, s.y, s.z), (Config.Spawn and Config.Spawn.vehicleZOffset) or 0.35)
    if groundZ and math.abs(groundZ - s.z) <= 3.0 then
        spawnZ = groundZ
    end

    local vehicle = 0
    for attempt = 1, 5 do
        vehicle = CreateVehicle(hash, s.x, s.y, spawnZ + ((attempt - 1) * 0.25), s.w, true, false)
        Wait(100)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            break
        end
        Debug(('CreateVehicle attempt %s failed for model %s at %.2f %.2f %.2f'):format(attempt, tostring(Config.Vehicle.model), s.x, s.y, spawnZ))
    end

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        TriggerServerEvent('hh_bugstars:server:cancelRoute')
        SetModelAsNoLongerNeeded(hash)
        Notify('Bugstars could not spawn the van. Check client F8 for CreateVehicle errors.', 'error', 8000)
        return false
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetEntityCoordsNoOffset(vehicle, s.x, s.y, spawnZ, false, false, false)
    SetEntityHeading(vehicle, s.w)
    SetVehicleOnGroundProperly(vehicle)
    Wait(100)
    SetVehicleOnGroundProperly(vehicle)

    local plate = routeData.plate or (Config.Vehicle.platePrefix or 'BUG')
    SetVehicleNumberPlateText(vehicle, plate)
    plate = string.gsub(GetVehicleNumberPlateText(vehicle) or plate, '^%s*(.-)%s*$', '%1')

    ForceVehicleDrivable(vehicle, plate)

    if Config.Vehicle.lockSpawnedVehicleToPlayer then
        SetVehicleHasBeenOwnedByPlayer(vehicle, true)
        local netId = NetworkGetNetworkIdFromEntity(vehicle)
        if netId and netId ~= 0 then
            SetNetworkIdCanMigrate(netId, true)
            TriggerServerEvent('hh_bugstars:server:setVehicleNet', netId)
        end
    end

    if Config.Vehicle.warpIntoVehicle then
        SetPedIntoVehicle(PlayerPedId(), vehicle, -1)
        Wait(250)
        ForceVehicleDrivable(vehicle, plate)
        SetVehicleEngineOn(vehicle, true, true, false)
    end

    -- One last delayed reset catches servers where vehicle-key/fuel scripts touch the van
    -- right after spawn. Without this, some setups make the van enterable but unable to move.
    CreateThread(function()
        Wait(1000)
        if DoesEntityExist(vehicle) then
            ForceVehicleDrivable(vehicle, plate)
            if Config.Vehicle.warpIntoVehicle and GetVehiclePedIsIn(PlayerPedId(), false) ~= vehicle then
                SetPedIntoVehicle(PlayerPedId(), vehicle, -1)
            end
        end
    end)

    SetModelAsNoLongerNeeded(hash)
    Debug(('Spawned Bugstars van net=%s plate=%s'):format(NetworkGetNetworkIdFromEntity(vehicle), plate))
    return vehicle
end

local function StartRoute()
    if Active then
        Notify(Config.Notifications.activeJob, 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh_bugstars:server:startRoute', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Unable to start Bugstars route.', 'error')
            return
        end

        local vehicle = SpawnJobVehicle(result)
        if not vehicle then return end

        for _, stop in ipairs(result.stops or {}) do
            if type(stop.coords) == 'table' then
                stop.coords = vector3(stop.coords.x, stop.coords.y, stop.coords.z)
            end
        end

        Active = {
            id = result.jobId,
            plate = result.plate,
            vehicle = vehicle,
            stops = result.stops,
            current = 1,
            returning = false,
            tierLabel = result.tierLabel
        }

        local first = Active.stops[Active.current]
        SetRouteBlip(first.coords, 'Bugstars Stop 1')
        Notify(('Started %s. Complete %s delivery stop(s).'):format(result.tierLabel, #Active.stops), 'success')
    end)
end

local function CompleteCurrentStop()
    if not Active or Active.returning then return end
    local stop = Active.stops[Active.current]
    if not stop then return end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local dist = #(coords - stop.coords)
    if dist > (Config.Route.dropRadius + 1.5) then
        Notify(Config.Notifications.tooFar, 'error')
        return
    end

    if Active.vehicle and DoesEntityExist(Active.vehicle) then
        local vehDist = #(GetEntityCoords(Active.vehicle) - stop.coords)
        if vehDist > Config.Route.vehicleRequiredDistance then
            Notify(Config.Notifications.needVanNearby, 'error')
            return
        end
    end

    QBCore.Functions.TriggerCallback('hh_bugstars:server:completeStop', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Delivery could not be completed.', 'error')
            return
        end

        Notify(('Delivery paid $%s. XP +%s'):format(result.pay, result.xp), 'success')

        if result.routeDone then
            Active.returning = true
            ClearCurrentBlip()
            SetRouteBlip(vector3(Config.Depot.vehicleSpawn.x, Config.Depot.vehicleSpawn.y, Config.Depot.vehicleSpawn.z), 'Return Bugstars Van')
            Notify(Config.Notifications.routeComplete, 'primary', 6500)
        else
            Active.current = result.nextIndex
            local nextStop = Active.stops[Active.current]
            SetRouteBlip(nextStop.coords, ('Bugstars Stop %s'):format(Active.current))
        end
    end, Active.current)
end

local function FinishRoute()
    if not Active or not Active.returning then return end

    local coords = GetEntityCoords(PlayerPedId())
    local ret = vector3(Config.Depot.vehicleSpawn.x, Config.Depot.vehicleSpawn.y, Config.Depot.vehicleSpawn.z)
    if #(coords - ret) > Config.Depot.returnRadius then
        Notify('Return to the Bugstars van spawn area first.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh_bugstars:server:finishRoute', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Unable to finish route.', 'error')
            return
        end

        Notify(('Route complete. Bonus $%s. XP +%s. Level %s.'):format(result.bonus, result.xp, result.level), 'success', 7000)
        ResetJob(true)
    end)
end

local function BuildDriverRows(profile)
    local rows = {
        {
            header = '⬅ Back',
            txt = 'Return to Bugstars menu',
            params = { event = 'hh_bugstars:client:openMenu' }
        }
    }

    for _, driver in ipairs(profile.drivers or {}) do
        local hired = driver.hired
        local locked = profile.level < driver.level
        local status = hired and 'Hired' or (locked and ('Unlocks at level ' .. driver.level) or ('Hire for $' .. driver.cost))
        rows[#rows + 1] = {
            header = (hired and '✅ ' or locked and '🔒 ' or '🚐 ') .. driver.name,
            txt = ('%s | Every 20 min: $%s-$%s | %s'):format(status, driver.minPay, driver.maxPay, driver.description),
            disabled = hired or locked,
            params = {
                event = 'hh_bugstars:client:hireDriver',
                args = { id = driver.id }
            }
        }
    end

    return rows
end

RegisterNetEvent('hh_bugstars:client:openMenu', function()
    if MenuOpen then return end
    MenuOpen = true

    QBCore.Functions.TriggerCallback('hh_bugstars:server:getProfile', function(profile)
        MenuOpen = false
        if not profile or not profile.ok then
            Notify(profile and profile.message or 'Unable to load Bugstars profile.', 'error')
            return
        end

        if GetResourceState(Config.MenuName) ~= 'started' then
            Notify(('Bugstars Level %s | XP %s/%s | Drivers %s'):format(profile.level, profile.xp, profile.nextLevelXP, profile.hiredCount), 'primary', 8000)
            StartRoute()
            return
        end

        exports[Config.MenuName]:openMenu({
            {
                header = '🪲 Hallowed Hills Bugstars',
                txt = ('Level %s | XP %s/%s | Completed Routes %s'):format(profile.level, profile.xp, profile.nextLevelXP, profile.completed),
                isMenuHeader = true
            },
            {
                header = Active and 'Route Already Active' or 'Start Warehouse Delivery Route',
                txt = Active and 'Finish your current route first.' or 'Spawn a Bugstars van and start local deliveries.',
                disabled = Active ~= nil,
                params = { event = 'hh_bugstars:client:startRoute' }
            },
            {
                header = 'Hire Drivers',
                txt = ('Owned drivers: %s/%s'):format(profile.hiredCount, profile.totalDrivers),
                params = { event = 'hh_bugstars:client:openDrivers' }
            },
            {
                header = 'Collect Driver Earnings',
                txt = ('Available now: $%s'):format(profile.driverAvailablePay or 0),
                params = { event = 'hh_bugstars:client:collectDrivers' }
            },
            {
                header = 'Cancel Current Route',
                txt = Active and 'Deletes the active Bugstars van and route.' or 'No active route to cancel.',
                disabled = Active == nil,
                params = { event = 'hh_bugstars:client:cancelRoute' }
            },
            {
                header = 'Close',
                txt = '',
                params = { event = 'qb-menu:client:closeMenu' }
            }
        })
    end)
end)

RegisterNetEvent('hh_bugstars:client:startRoute', StartRoute)

RegisterNetEvent('hh_bugstars:client:openDrivers', function()
    QBCore.Functions.TriggerCallback('hh_bugstars:server:getProfile', function(profile)
        if not profile or not profile.ok then
            Notify(profile and profile.message or 'Unable to load drivers.', 'error')
            return
        end
        if GetResourceState(Config.MenuName) ~= 'started' then
            Notify('qb-menu is not started, driver menu unavailable.', 'error')
            return
        end
        exports[Config.MenuName]:openMenu(BuildDriverRows(profile))
    end)
end)

RegisterNetEvent('hh_bugstars:client:hireDriver', function(data)
    if not data or not data.id then return end
    QBCore.Functions.TriggerCallback('hh_bugstars:server:hireDriver', function(result)
        Notify(result and result.message or 'Driver hire failed.', result and result.ok and 'success' or 'error')
        if result and result.ok then
            TriggerEvent('hh_bugstars:client:openDrivers')
        end
    end, data.id)
end)

RegisterNetEvent('hh_bugstars:client:collectDrivers', function()
    QBCore.Functions.TriggerCallback('hh_bugstars:server:collectDriverPay', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'No driver money ready yet.', 'error')
            return
        end
        Notify(('Driver earnings deposited: $%s'):format(result.amount), 'success', 7000)
    end)
end)

RegisterNetEvent('hh_bugstars:client:cancelRoute', function()
    if not Active then return end
    TriggerServerEvent('hh_bugstars:server:cancelRoute')
    ResetJob(true)
    Notify(Config.Notifications.jobCancelled, 'error')
end)

RegisterNetEvent('hh_bugstars:client:forceCleanup', function()
    ResetJob(true)
end)

CreateThread(function()
    SpawnDepotPed()
    CreateDepotBlip()
end)

-- E-key depot fallback for servers that do not use qb-target.
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local depotCoords = vector3(Config.Depot.ped.x, Config.Depot.ped.y, Config.Depot.ped.z)
        local dist = #(coords - depotCoords)

        if dist < 12.0 then
            sleep = 0
            if dist <= (Config.Depot.interactionDistance or 2.5) then
                DrawText3D(vector3(Config.Depot.ped.x, Config.Depot.ped.y, Config.Depot.ped.z + 1.05), '[E] Bugstars Delivery')
                if IsControlJustPressed(0, Config.Keys.interact) then
                    TriggerEvent('hh_bugstars:client:openMenu')
                end
            end
        end
        Wait(sleep)
    end
end)

-- Active delivery/return marker handling.
CreateThread(function()
    while true do
        local sleep = 1000
        if Active then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            if Active.returning then
                local ret = vector3(Config.Depot.vehicleSpawn.x, Config.Depot.vehicleSpawn.y, Config.Depot.vehicleSpawn.z)
                local dist = #(coords - ret)
                if dist < Config.Route.markerDistance then
                    sleep = 0
                    DrawMarker(1, ret.x, ret.y, ret.z - 1.0, 0, 0, 0, 0, 0, 0, 4.5, 4.5, 0.6, 124, 58, 237, 150, false, true, 2, false, nil, nil, false)
                    if dist < Config.Depot.returnRadius then
                        DrawText3D(vector3(ret.x, ret.y, ret.z + 1.1), '[E] Return Bugstars Van')
                        if IsControlJustPressed(0, Config.Keys.interact) then
                            FinishRoute()
                        end
                    end
                end
            else
                local stop = Active.stops and Active.stops[Active.current]
                if stop then
                    local dist = #(coords - stop.coords)
                    if dist < Config.Route.markerDistance then
                        sleep = 0
                        DrawMarker(1, stop.coords.x, stop.coords.y, stop.coords.z - 1.0, 0, 0, 0, 0, 0, 0, 3.2, 3.2, 0.5, 124, 58, 237, 155, false, true, 2, false, nil, nil, false)
                        if dist <= Config.Route.dropRadius then
                            DrawText3D(vector3(stop.coords.x, stop.coords.y, stop.coords.z + 1.0), ('[E] Deliver Bugstars Supplies (%s/%s)'):format(Active.current, #Active.stops))
                            if IsControlJustPressed(0, Config.Keys.interact) then
                                CompleteCurrentStop()
                            end
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)


RegisterCommand('bugstarsfixvan', function()
    local ped = PlayerPedId()
    local vehicle = Active and Active.vehicle

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        vehicle = GetVehiclePedIsIn(ped, false)
    end

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        local coords = GetEntityCoords(ped)
        vehicle = GetClosestVehicle(coords.x, coords.y, coords.z, 12.0, 0, 70)
    end

    if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
        local plate = string.gsub(GetVehicleNumberPlateText(vehicle) or '', '^%s*(.-)%s*$', '%1')
        ForceVehicleDrivable(vehicle, plate)
        Notify('Bugstars van reset: unfrozen, unlocked, fueled, and keys requested.', 'success')
    else
        Notify('No Bugstars van found nearby to reset.', 'error')
    end
end, false)

RegisterCommand('bugstars', function()
    TriggerEvent('hh_bugstars:client:openMenu')
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    ClearCurrentBlip()
    if DepotBlip and DoesBlipExist(DepotBlip) then RemoveBlip(DepotBlip) end
    if DepotPed and DoesEntityExist(DepotPed) then DeleteEntity(DepotPed) end
    CleanupVehicle()
end)
