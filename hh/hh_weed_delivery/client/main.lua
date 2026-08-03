local QBCore = exports['qb-core']:GetCoreObject()

local StartPed = nil
local CurrentVan = nil
local CurrentVanNet = nil
local CurrentPlate = nil
local CurrentBlip = nil
local Busy = false

local Job = {
    active = false,
    stage = nil,
    dropIndex = 1,
    route = nil
}

local function dbg(msg)
    if Config.Debug then
        print(('[hh_weed_delivery][client] %s'):format(msg))
    end
end

local function notify(msg, nType, time)
    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(msg, nType or 'primary', time or 4500)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(msg)
        EndTextCommandThefeedPostTicker(false, true)
    end
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return false end
    RequestModel(hash)
    local expire = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        Wait(25)
        if GetGameTimer() > expire then return false end
    end
    return hash
end

local function drawText3D(coords, text)
    local onScreen, x, y = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(210, 170, 255, 235)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    DrawText(x, y)

    local factor = string.len(text) / 370
    DrawRect(x, y + 0.0125, 0.018 + factor, 0.03, 12, 8, 18, 155)
end

local function vec3FromTable(t)
    return vector3(t.x + 0.0, t.y + 0.0, t.z + 0.0)
end

local function clearBlip()
    if CurrentBlip and DoesBlipExist(CurrentBlip) then
        RemoveBlip(CurrentBlip)
    end
    CurrentBlip = nil
end

local function setRouteBlip(point, label, sprite)
    clearBlip()
    CurrentBlip = AddBlipForCoord(point.x + 0.0, point.y + 0.0, point.z + 0.0)
    SetBlipSprite(CurrentBlip, sprite or Config.DropBlipSprite)
    SetBlipDisplay(CurrentBlip, 4)
    SetBlipScale(CurrentBlip, 0.85)
    SetBlipColour(CurrentBlip, Config.RouteBlipColour)
    SetBlipAsShortRange(CurrentBlip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or Config.ResourceBrand)
    EndTextCommandSetBlipName(CurrentBlip)

    if Config.UseGpsRoute then
        SetBlipRoute(CurrentBlip, true)
        SetBlipRouteColour(CurrentBlip, Config.RouteBlipColour)
        SetNewWaypoint(point.x + 0.0, point.y + 0.0)
    end
end

local function isVehicleSpawnClear(coords)
    return not IsAnyVehicleNearPoint(coords.x, coords.y, coords.z, Config.SpawnClearRadius)
end

local function trySetFuelExport(resourceName, vehicle, amount)
    if GetResourceState(resourceName) ~= 'started' then return false end

    local ok = pcall(function()
        exports[resourceName]:SetFuel(vehicle, amount)
    end)

    return ok
end

local function setVehicleFuel(vehicle)
    if not Config.SpawnWithFullFuel then return end
    if not DoesEntityExist(vehicle) then return end

    local amount = Config.FullFuelAmount or 100.0

    -- Native fuel level first, then common fuel-system exports.
    SetVehicleFuelLevel(vehicle, amount + 0.0)

    -- Many QBCore fuel scripts track this decorator/state instead of only the native fuel level.
    if DecorIsRegisteredAsType('_FUEL_LEVEL', 1) then
        DecorSetFloat(vehicle, '_FUEL_LEVEL', amount + 0.0)
    end

    if Entity and Entity(vehicle) and Entity(vehicle).state then
        Entity(vehicle).state:set('fuel', amount + 0.0, true)
    end

    trySetFuelExport('LegacyFuel', vehicle, amount)
    trySetFuelExport('cdn-fuel', vehicle, amount)
    trySetFuelExport('ps-fuel', vehicle, amount)
    trySetFuelExport('lj-fuel', vehicle, amount)
    trySetFuelExport('ox_fuel', vehicle, amount)
    trySetFuelExport('Renewed-Fuel', vehicle, amount)
end

local function keepVehicleFuelFullOnSpawn(vehicle)
    if not Config.SpawnWithFullFuel then return end

    CreateThread(function()
        -- Some fuel scripts overwrite fresh-spawned vehicles a moment after CreateVehicle.
        -- Re-apply full fuel a few times so the Burrito starts full reliably.
        for _ = 1, 6 do
            if not DoesEntityExist(vehicle) then return end
            setVehicleFuel(vehicle)
            Wait(500)
        end
    end)
end

local function giveVehicleKeys(plate)
    TriggerEvent('vehiclekeys:client:SetOwner', plate)
    TriggerEvent('qb-vehiclekeys:client:AddKeys', plate)
    TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
end

local function deleteCurrentVan()
    if CurrentVan and DoesEntityExist(CurrentVan) then
        NetworkRequestControlOfEntity(CurrentVan)
        local expire = GetGameTimer() + 2500
        while not NetworkHasControlOfEntity(CurrentVan) and GetGameTimer() < expire do
            Wait(50)
            NetworkRequestControlOfEntity(CurrentVan)
        end
        DeleteEntity(CurrentVan)
    end
    CurrentVan = nil
    CurrentVanNet = nil
    CurrentPlate = nil
end

local function resetJobState(deleteVan)
    clearBlip()
    Job.active = false
    Job.stage = nil
    Job.dropIndex = 1
    Job.route = nil
    if deleteVan then deleteCurrentVan() end
end

local function isJobVanNearby()
    if not Config.RequireJobVanNearby then return true end
    if not CurrentVan or not DoesEntityExist(CurrentVan) then return false end
    local ped = PlayerPedId()
    local pcoords = GetEntityCoords(ped)
    local vcoords = GetEntityCoords(CurrentVan)
    return #(pcoords - vcoords) <= Config.JobVanNearDistance
end

local function spawnJobVan(routeData)
    if CurrentVan and DoesEntityExist(CurrentVan) then
        notify('You already have a job van out.', 'error')
        return false
    end

    local spawn = Config.VanSpawn
    if not isVehicleSpawnClear(spawn) then
        notify(Config.Notifications.spawnBlocked, 'error')
        return false
    end

    local model = loadModel(Config.VanModel)
    if not model then
        notify(('Could not load van model: %s'):format(Config.VanModel), 'error')
        return false
    end

    local vehicle = CreateVehicle(model, spawn.x, spawn.y, spawn.z, spawn.w, true, false)
    if not DoesEntityExist(vehicle) then
        notify('The Burrito failed to spawn.', 'error')
        return false
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehicleDoorsLocked(vehicle, 1)

    local plate = ('%s%03d'):format(Config.VanPlatePrefix, math.random(100, 999))
    SetVehicleNumberPlateText(vehicle, plate)
    setVehicleFuel(vehicle)
    keepVehicleFuelFullOnSpawn(vehicle)
    giveVehicleKeys(plate)

    CurrentVan = vehicle
    CurrentVanNet = NetworkGetNetworkIdFromEntity(vehicle)
    CurrentPlate = plate
    SetNetworkIdCanMigrate(CurrentVanNet, true)

    TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
    TriggerServerEvent('hh_weed_delivery:server:registerVan', CurrentVanNet, plate)

    Job.active = true
    Job.stage = 'farm'
    Job.dropIndex = 1
    Job.route = routeData

    setRouteBlip(routeData.farm.coords, routeData.farm.label, Config.FarmBlipSprite)
    notify(Config.Notifications.jobStarted, 'success')
    return true
end

local function openFallbackMenu(info)
    notify(('Level %s/%s | XP %s | Drivers %s/%s'):format(info.level, Config.Leveling.MaxLevel, info.xp, info.driverInfo.totalDrivers, info.driverInfo.maxDrivers), 'primary', 6500)
    notify('Commands: /weedstart, /weedinfo, /weeddrivers, /weedclaim, /weedcancel', 'primary', 6500)
end

local function openDriverMenu(info)
    if GetResourceState('qb-menu') ~= 'started' then
        openFallbackMenu(info)
        return
    end

    local menu = {
        { header = 'HH Weed Drivers', isMenuHeader = true },
        {
            header = ('Driver Slots: %s/%s'):format(info.driverInfo.totalDrivers, info.driverInfo.maxDrivers),
            txt = ('Claimable: $%s | Banked intervals: %s'):format(info.driverInfo.claimablePay, info.driverInfo.bankedIntervals),
            isMenuHeader = true
        },
        {
            header = 'Collect Driver Revenue',
            txt = 'Claim banked passive driver money and XP.',
            params = { event = 'hh_weed_delivery:client:claimDrivers' }
        }
    }

    for _, driver in ipairs(info.driverInfo.drivers) do
        local locked = info.level < driver.unlockLevel
        local full = info.driverInfo.totalDrivers >= info.driverInfo.maxDrivers
        menu[#menu + 1] = {
            header = (locked and '🔒 ' or '') .. driver.label,
            txt = ('Owned: %s | Cost: $%s | Unlock: Level %s | Every %s min: $%s'):format(driver.owned, driver.hireCost, driver.unlockLevel, Config.DriverSystem.intervalMinutes, driver.payPerInterval),
            disabled = locked or full,
            params = { event = 'hh_weed_delivery:client:hireDriver', args = driver.id }
        }
    end

    menu[#menu + 1] = { header = 'Back', params = { event = 'hh_weed_delivery:client:openMenu' } }
    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('hh_weed_delivery:client:openDrivers', function()
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:getInfo', function(info)
        if not info then return end
        openDriverMenu(info)
    end)
end)

RegisterNetEvent('hh_weed_delivery:client:openMenu', function()
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:getInfo', function(info)
        if not info then return end

        if GetResourceState('qb-menu') ~= 'started' then
            openFallbackMenu(info)
            return
        end

        local nextText = info.nextLevelXp and ('Next level at %s XP'):format(info.nextLevelXp) or 'Max level reached'
        local menu = {
            { header = 'HH Weed Delivery', isMenuHeader = true },
            {
                header = ('Level %s/%s'):format(info.level, Config.Leveling.MaxLevel),
                txt = ('XP: %s | %s'):format(info.xp, nextText),
                isMenuHeader = true
            },
            {
                header = 'Start Weed Delivery Run',
                txt = 'Spawn a Burrito, pick up farm supply, and run the route.',
                params = { event = 'hh_weed_delivery:client:startJob' }
            },
            {
                header = 'Hire / Manage Drivers',
                txt = ('Drivers: %s/%s | Claimable: $%s'):format(info.driverInfo.totalDrivers, info.driverInfo.maxDrivers, info.driverInfo.claimablePay),
                params = { event = 'hh_weed_delivery:client:openDrivers' }
            },
            {
                header = 'Collect Driver Revenue',
                txt = 'Collect passive earnings from hired drivers.',
                params = { event = 'hh_weed_delivery:client:claimDrivers' }
            }
        }

        if Job.active then
            menu[#menu + 1] = {
                header = 'Cancel Current Run',
                txt = 'Deletes your job van and cancels the active route.',
                params = { event = 'hh_weed_delivery:client:cancelJob' }
            }
        end

        menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
        exports['qb-menu']:openMenu(menu)
    end)
end)

RegisterNetEvent('hh_weed_delivery:client:startJob', function()
    if Busy then return end
    Busy = true

    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:startJob', function(result)
        Busy = false
        if not result or not result.ok then
            notify(result and result.message or 'Could not start job.', 'error')
            return
        end
        spawnJobVan(result.route)
    end)
end)

RegisterNetEvent('hh_weed_delivery:client:hireDriver', function(driverId)
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:hireDriver', function(result)
        if result and result.ok then
            notify(result.message, 'success')
        else
            notify(result and result.message or 'Could not hire driver.', 'error')
        end
        TriggerEvent('hh_weed_delivery:client:openDrivers')
    end, driverId)
end)

RegisterNetEvent('hh_weed_delivery:client:claimDrivers', function()
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:claimDriverRevenue', function(result)
        if result and result.ok then
            notify(result.message, 'success', 6500)
        else
            notify(result and result.message or 'No driver money to collect.', 'error')
        end
    end)
end)

RegisterNetEvent('hh_weed_delivery:client:cancelJob', function()
    if not Job.active then
        notify(Config.Notifications.noJob, 'error')
        return
    end

    TriggerServerEvent('hh_weed_delivery:server:cancelJob')
    resetJobState(true)
    notify('Delivery run canceled and van cleaned up.', 'primary')
end)

local function tryPickupSupply()
    if Busy or not Job.active or Job.stage ~= 'farm' then return end
    if not isJobVanNearby() then
        notify(Config.Notifications.notInVan, 'error')
        return
    end

    Busy = true
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:pickupSupply', function(result)
        Busy = false
        if not result or not result.ok then
            notify(result and result.message or 'Could not pick up supply.', 'error')
            return
        end

        Job.stage = 'delivery'
        Job.dropIndex = 1
        local drop = Job.route.drops[Job.dropIndex]
        setRouteBlip(drop.coords, drop.label, Config.DropBlipSprite)
        notify(Config.Notifications.pickedUp, 'success')
    end)
end

local function tryCompleteDrop()
    if Busy or not Job.active or Job.stage ~= 'delivery' then return end
    if not isJobVanNearby() then
        notify(Config.Notifications.notInVan, 'error')
        return
    end

    Busy = true
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:completeDrop', function(result)
        Busy = false
        if not result or not result.ok then
            notify(result and result.message or 'Drop failed.', 'error')
            return
        end

        notify(result.message, 'success')

        if result.done then
            if Config.ReturnVanToStart then
                Job.stage = 'return'
                setRouteBlip(Job.route.returnPoint.coords, Job.route.returnPoint.label, Config.ReturnBlipSprite)
                notify(Config.Notifications.routeDone, 'primary', 6500)
            else
                resetJobState(false)
            end
            return
        end

        Job.dropIndex = result.nextDropIndex
        local drop = Job.route.drops[Job.dropIndex]
        setRouteBlip(drop.coords, drop.label, Config.DropBlipSprite)
    end)
end

local function tryReturnVan()
    if Busy or not Job.active or Job.stage ~= 'return' then return end
    if not CurrentVan or not DoesEntityExist(CurrentVan) then
        notify('Your job van is missing. Cancelling run.', 'error')
        TriggerServerEvent('hh_weed_delivery:server:cancelJob')
        resetJobState(false)
        return
    end

    Busy = true
    QBCore.Functions.TriggerCallback('hh_weed_delivery:server:returnVan', function(result)
        Busy = false
        if not result or not result.ok then
            notify(result and result.message or 'Could not return van.', 'error')
            return
        end

        notify(result.message or Config.Notifications.jobComplete, 'success', 6500)
        resetJobState(true)
    end)
end

CreateThread(function()
    local model = loadModel(Config.StartPed.model)
    if not model then
        notify('Could not load weed job NPC model.', 'error')
        return
    end

    local c = Config.StartPed.coords
    StartPed = CreatePed(0, model, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetEntityInvincible(StartPed, true)
    SetBlockingOfNonTemporaryEvents(StartPed, true)
    FreezeEntityPosition(StartPed, true)
    SetPedDefaultComponentVariation(StartPed)
    if Config.StartPed.scenario and Config.StartPed.scenario ~= '' then
        TaskStartScenarioInPlace(StartPed, Config.StartPed.scenario, 0, true)
    end

    if GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddTargetEntity(StartPed, {
            options = {
                {
                    icon = 'fas fa-cannabis',
                    label = 'HH Weed Delivery',
                    type = 'client',
                    event = 'hh_weed_delivery:client:openMenu'
                }
            },
            distance = 2.0
        })
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        if StartPed and DoesEntityExist(StartPed) and GetResourceState('qb-target') ~= 'started' then
            local pc = Config.StartPed.coords
            local dist = #(coords - vector3(pc.x, pc.y, pc.z))
            if dist <= 12.0 then
                sleep = 0
                if dist <= 2.2 then
                    drawText3D(vector3(pc.x, pc.y, pc.z + 1.0), '[E] HH Weed Delivery')
                    if IsControlJustReleased(0, 38) then
                        TriggerEvent('hh_weed_delivery:client:openMenu')
                    end
                end
            end
        end

        if Job.active and Job.route then
            if Job.stage == 'farm' then
                local p = Job.route.farm.coords
                local dist = #(coords - vec3FromTable(p))
                if dist <= 25.0 then
                    sleep = 0
                    DrawMarker(2, p.x, p.y, p.z + 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 120, 50, 180, 190, false, true, 2, false, nil, nil, false)
                    if dist <= Config.InteractDistance then
                        drawText3D(vector3(p.x, p.y, p.z + 0.7), '[E] Load weed supply')
                        if IsControlJustReleased(0, 38) then
                            tryPickupSupply()
                        end
                    end
                end
            elseif Job.stage == 'delivery' and Job.route.drops[Job.dropIndex] then
                local drop = Job.route.drops[Job.dropIndex]
                local p = drop.coords
                local dist = #(coords - vec3FromTable(p))
                if dist <= 30.0 then
                    sleep = 0
                    DrawMarker(2, p.x, p.y, p.z + 0.35, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 120, 50, 180, 190, false, true, 2, false, nil, nil, false)
                    if dist <= Config.DeliveryInteractDistance then
                        drawText3D(vector3(p.x, p.y, p.z + 0.7), ('[E] Deliver package %s/%s'):format(Job.dropIndex, #Job.route.drops))
                        if IsControlJustReleased(0, 38) then
                            tryCompleteDrop()
                        end
                    end
                end
            elseif Job.stage == 'return' then
                local p = Job.route.returnPoint.coords
                local dist = #(coords - vec3FromTable(p))
                if dist <= 25.0 then
                    sleep = 0
                    DrawMarker(36, p.x, p.y, p.z + 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.7, 0.7, 0.7, 120, 50, 180, 190, false, true, 2, false, nil, nil, false)
                    if dist <= Config.DeliveryInteractDistance then
                        drawText3D(vector3(p.x, p.y, p.z + 0.8), '[E] Return Burrito')
                        if IsControlJustReleased(0, 38) then
                            tryReturnVan()
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

RegisterCommand('weedstart', function()
    TriggerEvent('hh_weed_delivery:client:startJob')
end, false)

RegisterCommand('weedinfo', function()
    TriggerEvent('hh_weed_delivery:client:openMenu')
end, false)

RegisterCommand('weeddrivers', function()
    TriggerEvent('hh_weed_delivery:client:openDrivers')
end, false)

RegisterCommand('weedclaim', function()
    TriggerEvent('hh_weed_delivery:client:claimDrivers')
end, false)

RegisterCommand('weedcancel', function()
    TriggerEvent('hh_weed_delivery:client:cancelJob')
end, false)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    clearBlip()
    if StartPed and DoesEntityExist(StartPed) then DeleteEntity(StartPed) end
    deleteCurrentVan()
end)
