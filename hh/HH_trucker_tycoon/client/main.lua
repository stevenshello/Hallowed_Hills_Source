local QBCore = exports[Config.CoreResource]:GetCoreObject()

local State = {
    active = false,
    jobId = nil,
    truckId = nil,
    trailerId = nil,
    truck = nil,
    trailer = nil,
    route = {},
    stopIndex = 0,
    totalStops = 0,
    returning = false,
    deliveriesCompleted = 0,
    destination = nil,
    destinationBlip = nil,
    dispatcherPed = nil,
    lastProgress = nil
}

local function Notify(message, msgType, length)
    QBCore.Functions.Notify(message, msgType or 'primary', length or 4500)
end

local function TrimPlate(plate)
    return (plate or ''):gsub('^%s*(.-)%s*$', '%1')
end

local function FormatMoney(amount)
    amount = tonumber(amount or 0) or 0
    return ('$%s'):format(amount)
end

local function DriverIntervalLabel()
    local minutes = tonumber(Config.CompanyDrivers and Config.CompanyDrivers.intervalMinutes or 20) or 20
    return ('%s min'):format(math.floor(minutes))
end

local function DriverIntervalPay(driver)
    if not driver then return 0 end
    local intervalPay = tonumber(driver.passivePerInterval or driver.passivePerTick)
    if intervalPay then return intervalPay end

    local hourly = tonumber(driver.passivePerHour or 0) or 0
    local minutes = tonumber(Config.CompanyDrivers and Config.CompanyDrivers.intervalMinutes or 20) or 20
    return math.floor((hourly / 60) * minutes)
end

local function GetById(list, id)
    for _, entry in ipairs(list or {}) do
        if entry.id == id then
            return entry
        end
    end
    return nil
end

local function Vec3FromAny(value)
    if not value then return nil end
    if value.x and value.y and value.z then
        return vector3(value.x + 0.0, value.y + 0.0, value.z + 0.0)
    end
    if type(value) == 'table' and value[1] and value[2] and value[3] then
        return vector3(value[1] + 0.0, value[2] + 0.0, value[3] + 0.0)
    end
    return nil
end

local function GetJobRoute(job)
    local route = {}

    if job and type(job.destinations) == 'table' then
        for _, stop in ipairs(job.destinations) do
            local coords = Vec3FromAny(stop.coords or stop)
            if coords then
                route[#route + 1] = {
                    coords = coords,
                    label = stop.label or stop.name or nil
                }
            end
        end
    end

    if #route == 0 and job and job.destination then
        local coords = Vec3FromAny(job.destination)
        if coords then
            route[#route + 1] = {
                coords = coords,
                label = job.label or 'Delivery Stop'
            }
        end
    end

    return route
end

local function GetRouteStopCount(job)
    return #GetJobRoute(job)
end

local function GetReturnCoords()
    if Config.ReturnToHQ and Config.ReturnToHQ.coords then
        return Vec3FromAny(Config.ReturnToHQ.coords)
    end

    if Config.Ped and Config.Ped.coords then
        return vector3(Config.Ped.coords.x + 0.0, Config.Ped.coords.y + 0.0, Config.Ped.coords.z + 0.0)
    end

    if Config.HQ and Config.HQ.coords then
        return vector3(Config.HQ.coords.x + 0.0, Config.HQ.coords.y + 0.0, Config.HQ.coords.z + 0.0)
    end

    return nil
end

local function GetCurrentStopLabel()
    if State.returning then
        return (Config.ReturnToHQ and Config.ReturnToHQ.label) or 'Return Truck to HQ'
    end

    local stop = State.route and State.route[State.stopIndex] or nil
    local base = stop and stop.label or 'Delivery Stop'
    local total = State.totalStops or 0
    local index = State.stopIndex or 0

    if total > 1 and index > 0 then
        return ('%s %s/%s'):format(base, index, total)
    end

    return base
end

local function IsInList(list, id)
    for _, value in ipairs(list or {}) do
        if value == id then return true end
    end
    return false
end

local function GetLevel(progress)
    return tonumber(progress and progress.level or 1) or 1
end

local function MeetsLevel(progress, minLevel)
    return GetLevel(progress) >= (tonumber(minLevel or 1) or 1)
end

local function LevelLockText(minLevel)
    return ('LOCKED | Requires trucking level %s'):format(minLevel or 1)
end

local function WithProgress(cb)
    QBCore.Functions.TriggerCallback('hh_trucker_tycoon:server:getProgress', function(progress)
        State.lastProgress = progress or { level = 1, xp = 0, hiredDrivers = {}, driverBank = 0, jobsCompleted = 0 }
        cb(State.lastProgress)
    end)
end

local function LoadModel(model)
    local hash = type(model) == 'number' and model or GetHashKey(model)

    if not IsModelInCdimage(hash) or (not IsModelAVehicle(hash) and not IsModelAPed(hash)) then
        return nil, ('Invalid model: %s'):format(tostring(model))
    end

    RequestModel(hash)

    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        Wait(25)
        if GetGameTimer() > timeout then
            return nil, ('Timed out loading model: %s'):format(tostring(model))
        end
    end

    return hash, nil
end

local function RequestSpawnCollision(coords)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    Wait(25)
end

local function GetSafeGroundZ(coords)
    local z = coords.z or 6.0
    local found, groundZ = GetGroundZFor_3dCoord(coords.x + 0.0, coords.y + 0.0, z + 25.0, false)
    if found and groundZ and groundZ > 0.0 then
        return groundZ + 0.05
    end
    return z + 0.05
end

local function GetConfiguredPedZ(coords)
    -- Keep the old stable ped behavior: do NOT PlaceEntityOnGroundProperly or probe random MLO ground.
    -- The previous dynamic ground patch could move/free the ped and break qb-target's entity binding.
    local baseZ = coords.z or 6.0
    local zOffset = tonumber(Config.Ped and Config.Ped.zOffset or 0.05) or 0.05
    return baseZ + zOffset
end

local function ClearNpcVehiclesAround(coords, radius)
    if not Config.Spawn or Config.Spawn.clearNpcVehiclesBeforeSpawn == false then return end

    local center = vector3(coords.x, coords.y, coords.z)
    local playerVeh = GetVehiclePedIsIn(PlayerPedId(), false)

    for _, veh in ipairs(GetGamePool('CVehicle')) do
        if DoesEntityExist(veh) and veh ~= playerVeh then
            local dist = #(GetEntityCoords(veh) - center)
            if dist <= (radius or 9.0) then
                local driver = GetPedInVehicleSeat(veh, -1)
                if driver == 0 or not IsPedAPlayer(driver) then
                    SetEntityAsMissionEntity(veh, true, true)
                    DeleteEntity(veh)
                end
            end
        end
    end
end

local function IsSpawnPointClear(coords, radius)
    local checkCoords = vector3(coords.x, coords.y, coords.z)

    for _, veh in ipairs(GetGamePool('CVehicle')) do
        if DoesEntityExist(veh) then
            local dist = #(GetEntityCoords(veh) - checkCoords)
            if dist <= radius then
                local driver = GetPedInVehicleSeat(veh, -1)
                if driver ~= 0 and IsPedAPlayer(driver) then
                    return false
                end
            end
        end
    end

    return true
end

local function SnapSpawnToRoad(spawn)
    if not Config.Spawn or Config.Spawn.useRoadSpawns == false then
        return spawn
    end

    local maxDepth = tonumber(Config.Spawn.roadNodeSearchDepth or 18) or 18
    local maxDistance = tonumber(Config.Spawn.maxRoadSnapDistance or 95.0) or 95.0
    local origin = vector3(spawn.x + 0.0, spawn.y + 0.0, spawn.z + 0.0)

    for nth = 1, maxDepth do
        local ok, found, nodeCoords, nodeHeading = pcall(GetNthClosestVehicleNodeWithHeading, spawn.x + 0.0, spawn.y + 0.0, spawn.z + 0.0, nth, 1, 3.0, 0)
        if ok and found and nodeCoords then
            local node = vector3(nodeCoords.x + 0.0, nodeCoords.y + 0.0, nodeCoords.z + 0.0)
            if #(node - origin) <= maxDistance then
                return vector4(node.x, node.y, node.z, nodeHeading or spawn.w or 0.0)
            end
        end
    end

    local ok, found, nodeCoords, nodeHeading = pcall(GetClosestVehicleNodeWithHeading, spawn.x + 0.0, spawn.y + 0.0, spawn.z + 0.0, 1, 3.0, 0)
    if ok and found and nodeCoords then
        local node = vector3(nodeCoords.x + 0.0, nodeCoords.y + 0.0, nodeCoords.z + 0.0)
        if #(node - origin) <= maxDistance then
            return vector4(node.x, node.y, node.z, nodeHeading or spawn.w or 0.0)
        end
    end

    return spawn
end

local function PrepareSpawn(spawn)
    local roadSpawn = SnapSpawnToRoad(spawn)
    local z = GetSafeGroundZ(roadSpawn)
    return vector4(roadSpawn.x + 0.0, roadSpawn.y + 0.0, z + 0.0, roadSpawn.w or 0.0)
end

local function FindClearSpawn(spawnList)
    for _, spawn in ipairs(spawnList or {}) do
        local prepared = PrepareSpawn(spawn)
        ClearNpcVehiclesAround(prepared, Config.Spawn.clearRadius or 9.0)
        if IsSpawnPointClear(prepared, Config.Spawn.clearRadius or 9.0) then
            return prepared
        end
    end

    return nil
end

local function GetTrailerSpawnBehindTruck(truck)
    if not truck or truck == 0 or not DoesEntityExist(truck) then return nil end

    local behind = tonumber(Config.Spawn.trailerBehindDistance or 15.0) or 15.0
    local coords = GetOffsetFromEntityInWorldCoords(truck, 0.0, -behind, 0.45)
    local heading = GetEntityHeading(truck)
    local spawn = PrepareSpawn(vector4(coords.x, coords.y, coords.z, heading))

    ClearNpcVehiclesAround(spawn, Config.Spawn.clearRadius or 9.0)
    return spawn
end

local function SetFuel(vehicle, fuel)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return end

    fuel = tonumber(fuel or (Config.Vehicle and Config.Vehicle.fuel) or 100.0) or 100.0
    if fuel > 100.0 then fuel = 100.0 end
    if fuel < 0.0 then fuel = 0.0 end

    -- Native fuel level. This helps even if no external fuel script is running.
    SetVehicleFuelLevel(vehicle, fuel + 0.0)

    -- Common fuel decorators/state bags used by several QBCore fuel scripts.
    pcall(function()
        DecorSetFloat(vehicle, '_FUEL_LEVEL', fuel + 0.0)
    end)

    if Config.Vehicle and Config.Vehicle.fuelStateBag ~= false then
        pcall(function()
            Entity(vehicle).state:set('fuel', fuel + 0.0, true)
        end)
    end

    -- Try the configured fuel resource first, then common QBCore/community fuel scripts.
    local resources = {}
    local seen = {}

    local function addResource(name)
        if name and name ~= '' and not seen[name] then
            seen[name] = true
            resources[#resources + 1] = name
        end
    end

    if Config.Vehicle then
        addResource(Config.Vehicle.fuelResource)
        for _, name in ipairs(Config.Vehicle.fuelResources or {}) do
            addResource(name)
        end
    end

    for _, resourceName in ipairs(resources) do
        if GetResourceState(resourceName) == 'started' then
            pcall(function() exports[resourceName]:SetFuel(vehicle, fuel + 0.0) end)
            pcall(function() exports[resourceName]:setFuel(vehicle, fuel + 0.0) end)
            pcall(function() exports[resourceName]:SetVehicleFuel(vehicle, fuel + 0.0) end)
            pcall(function() exports[resourceName]:setVehicleFuel(vehicle, fuel + 0.0) end)
        end
    end
end

local function GiveKeys(vehicle)
    if not DoesEntityExist(vehicle) then return end

    local plate = TrimPlate(GetVehicleNumberPlateText(vehicle))
    if Config.Vehicle.keysEvent and Config.Vehicle.keysEvent ~= '' then
        TriggerEvent(Config.Vehicle.keysEvent, plate)
    end
end

local function CreateJobVehicle(model, spawn, platePrefix, options)
    options = options or {}

    local hash, err = LoadModel(model)
    if not hash then
        Notify(err or 'Could not load vehicle model.', 'error')
        return nil
    end

    local prepared = PrepareSpawn(spawn)
    RequestSpawnCollision(prepared)
    ClearNpcVehiclesAround(prepared, Config.Spawn.clearRadius or 9.0)

    local zOffset = tonumber(options.zOffset or Config.Spawn.spawnZOffset or 0.65) or 0.65
    local vehicle = CreateVehicle(hash, prepared.x, prepared.y, prepared.z + zOffset, prepared.w or 0.0, true, true)
    if not DoesEntityExist(vehicle) then
        Notify(('Failed to create vehicle: %s'):format(model), 'error')
        SetModelAsNoLongerNeeded(hash)
        return nil
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleHasBeenOwnedByPlayer(vehicle, true)
    SetVehicleNeedsToBeHotwired(vehicle, false)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetEntityHeading(vehicle, prepared.w or 0.0)

    if options.safeAttachMode then
        FreezeEntityPosition(vehicle, true)
        SetEntityCollision(vehicle, false, false)
        SetEntityCoordsNoOffset(vehicle, prepared.x, prepared.y, prepared.z + zOffset, false, false, false)
    else
        SetVehicleOnGroundProperly(vehicle)
        SetVehicleEngineOn(vehicle, true, true, false)
    end

    local plate = ('%s%03d'):format(platePrefix or Config.Vehicle.platePrefix or 'HHLOG', math.random(0, 999))
    SetVehicleNumberPlateText(vehicle, plate)

    if not options.isTrailer then
        SetFuel(vehicle, Config.Vehicle.fuel)
    end

    SetModelAsNoLongerNeeded(hash)
    return vehicle
end

local function RestoreTrailerAfterAttach(trailer)
    if not trailer or trailer == 0 or not DoesEntityExist(trailer) then return end

    local delay = tonumber(Config.Spawn.trailerCollisionDelay or 1250) or 1250
    CreateThread(function()
        Wait(delay)
        if DoesEntityExist(trailer) then
            FreezeEntityPosition(trailer, false)
            SetEntityCollision(trailer, true, true)
            SetVehicleOnGroundProperly(trailer)
        end
    end)
end

local function RemoveDestinationBlip()
    if State.destinationBlip and DoesBlipExist(State.destinationBlip) then
        RemoveBlip(State.destinationBlip)
    end
    State.destinationBlip = nil
end

local function SetManualDestination(coords, label)
    RemoveDestinationBlip()

    State.destinationBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(State.destinationBlip, Config.Waypoint.blipSprite or 479)
    SetBlipDisplay(State.destinationBlip, 4)
    SetBlipScale(State.destinationBlip, Config.Waypoint.blipScale or 0.85)
    SetBlipColour(State.destinationBlip, Config.Waypoint.blipColour or 27)
    SetBlipAsShortRange(State.destinationBlip, false)

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or Config.Waypoint.label or 'HH Delivery Dropoff')
    EndTextCommandSetBlipName(State.destinationBlip)

    -- Important: do NOT call SetBlipRoute. This keeps it as the normal player/manual waypoint.
    if Config.Waypoint.useManualWaypoint then
        if Config.Waypoint.removeOldWaypointFirst then
            SetWaypointOff()
            Wait(100)
        end
        SetNewWaypoint(coords.x + 0.0, coords.y + 0.0)
    end
end

local function CleanupJob(silent)
    RemoveDestinationBlip()

    if State.trailer and DoesEntityExist(State.trailer) then
        DeleteEntity(State.trailer)
    end

    if State.truck and DoesEntityExist(State.truck) then
        DeleteEntity(State.truck)
    end

    State.active = false
    State.jobId = nil
    State.truckId = nil
    State.trailerId = nil
    State.truck = nil
    State.trailer = nil
    State.route = {}
    State.stopIndex = 0
    State.totalStops = 0
    State.returning = false
    State.deliveriesCompleted = 0
    State.destination = nil

    if not silent then
        Notify('Trucker job cleaned up.', 'primary')
    end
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
    DrawRect(0.0, 0.0125, 0.017 + factor, 0.03, 12, 8, 20, 150)
    ClearDrawOrigin()
end

local function ShowHelp(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function OpenMainMenu()
    WithProgress(function(progress)
        local xpLine
        if progress.level >= (Config.Progression.maxLevel or 10) then
            xpLine = ('Level %s - %s | XP: %s | Jobs: %s'):format(progress.level, progress.levelLabel or 'Max Level', progress.xp or 0, progress.jobsCompleted or 0)
        else
            xpLine = ('Level %s - %s | XP: %s/%s | Jobs: %s'):format(progress.level, progress.levelLabel or 'Trucker', progress.xp or 0, progress.nextLevelXp or 0, progress.jobsCompleted or 0)
        end

        local menu = {
            {
                header = 'Hallowed Hills Trucking',
                txt = xpLine,
                icon = 'fas fa-truck-moving',
                isMenuHeader = true
            },
            {
                header = 'Start Trucker Job',
                txt = 'Pick a job, truck, trailer, and route. Manual waypoint only.',
                icon = 'fas fa-route',
                params = { event = 'hh_trucker_tycoon:client:openJobs' }
            },
            {
                header = 'Truck Unlocks',
                txt = 'View trucks and level requirements.',
                icon = 'fas fa-truck-front',
                params = { event = 'hh_trucker_tycoon:client:openGarage' }
            }
        }

        if Config.CompanyDrivers.enabled then
            menu[#menu + 1] = {
                header = 'Company Drivers',
                txt = ('Hire drivers. Hired: %s | Banked: %s | Pays every %s'):format(progress.hiredCount or 0, FormatMoney(progress.driverBank or 0), DriverIntervalLabel()),
                icon = 'fas fa-users',
                params = { event = 'hh_trucker_tycoon:client:openDrivers' }
            }

            menu[#menu + 1] = {
                header = 'Collect Driver Earnings',
                txt = ('Available: %s'):format(FormatMoney(progress.driverBank or 0)),
                icon = 'fas fa-sack-dollar',
                disabled = (tonumber(progress.driverBank or 0) or 0) <= 0,
                params = { event = 'hh_trucker_tycoon:client:collectDriverEarnings' }
            }
        end

        if State.active then
            menu[#menu + 1] = {
                header = 'Cancel Current Job',
                txt = 'Remove job truck, trailer, and waypoint.',
                icon = 'fas fa-ban',
                params = { event = 'hh_trucker_tycoon:client:cancelJob' }
            }
        end

        menu[#menu + 1] = {
            header = 'Close',
            txt = 'Close dispatch menu.',
            icon = 'fas fa-xmark',
            params = { event = 'qb-menu:client:closeMenu' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function OpenGarageMenu()
    WithProgress(function(progress)
        local menu = {
            {
                header = 'Truck Unlocks',
                txt = ('Your trucking level: %s | Better trucks unlock as you level up.'):format(progress.level or 1),
                icon = 'fas fa-truck-front',
                isMenuHeader = true
            }
        }

        for _, truck in ipairs(Config.Trucks) do
            local unlocked = MeetsLevel(progress, truck.minLevel)
            menu[#menu + 1] = {
                header = truck.label,
                txt = unlocked and ('UNLOCKED | Level %s | %s'):format(truck.minLevel or 1, truck.description or truck.model) or ('%s | %s'):format(LevelLockText(truck.minLevel), truck.description or truck.model),
                icon = unlocked and 'fas fa-unlock' or 'fas fa-lock',
                disabled = true
            }
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh_trucker_tycoon:client:openMenu' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function OpenJobsMenu()
    WithProgress(function(progress)
        local menu = {
            {
                header = 'Available Trucking Jobs',
                txt = ('Your level: %s. Locked jobs show their requirement.'):format(progress.level or 1),
                icon = 'fas fa-clipboard-list',
                isMenuHeader = true
            }
        }

        for _, job in ipairs(Config.Jobs) do
            local unlocked = MeetsLevel(progress, job.minLevel)
            local stopCount = GetRouteStopCount(job)
            local routeText = ('Stops: %s | Return truck required'):format(stopCount)
            if unlocked or Config.Progression.showLockedOptions then
                menu[#menu + 1] = {
                    header = job.label,
                    txt = unlocked and ('%s | %s | Pay: %s - %s | XP: %s | Level %s'):format(job.description or 'Delivery route', routeText, FormatMoney(job.pay.min), FormatMoney(job.pay.max), job.xp or 0, job.minLevel or 1) or ('%s | %s | Pay: %s - %s | XP: %s'):format(LevelLockText(job.minLevel), routeText, FormatMoney(job.pay.min), FormatMoney(job.pay.max), job.xp or 0),
                    icon = unlocked and (job.type == 'box' and 'fas fa-box' or 'fas fa-trailer') or 'fas fa-lock',
                    disabled = not unlocked,
                    params = unlocked and {
                        event = 'hh_trucker_tycoon:client:chooseJob',
                        args = job.id
                    } or nil
                }
            end
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh_trucker_tycoon:client:openMenu' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function OpenTruckMenu(jobId)
    local job = GetById(Config.Jobs, jobId)
    if not job then
        Notify('That job no longer exists.', 'error')
        return
    end

    WithProgress(function(progress)
        local menu = {
            {
                header = ('Truck Selection: %s'):format(job.label),
                txt = ('Your level: %s. Choose an unlocked allowed truck.'):format(progress.level or 1),
                icon = 'fas fa-truck',
                isMenuHeader = true
            }
        }

        for _, truck in ipairs(Config.Trucks) do
            if IsInList(job.allowedTrucks, truck.id) then
                local unlocked = MeetsLevel(progress, truck.minLevel)
                menu[#menu + 1] = {
                    header = truck.label,
                    txt = unlocked and ('UNLOCKED | Level %s | %s'):format(truck.minLevel or 1, truck.description or truck.model) or ('%s | %s'):format(LevelLockText(truck.minLevel), truck.description or truck.model),
                    icon = unlocked and (truck.trailerCapable and 'fas fa-truck-moving' or 'fas fa-truck-ramp-box') or 'fas fa-lock',
                    disabled = not unlocked,
                    params = unlocked and {
                        event = 'hh_trucker_tycoon:client:chooseTruck',
                        args = {
                            jobId = jobId,
                            truckId = truck.id
                        }
                    } or nil
                }
            end
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh_trucker_tycoon:client:openJobs' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function OpenTrailerMenu(jobId, truckId)
    local job = GetById(Config.Jobs, jobId)
    local truck = GetById(Config.Trucks, truckId)

    if not job or not truck then
        Notify('Job or truck selection was invalid.', 'error')
        return
    end

    if job.type == 'box' then
        TriggerEvent('hh_trucker_tycoon:client:startJob', {
            jobId = jobId,
            truckId = truckId,
            trailerId = nil
        })
        return
    end

    WithProgress(function(progress)
        local menu = {
            {
                header = ('Trailer Selection: %s'):format(job.label),
                txt = ('Truck: %s | Your level: %s'):format(truck.label, progress.level or 1),
                icon = 'fas fa-trailer',
                isMenuHeader = true
            }
        }

        for _, trailer in ipairs(Config.Trailers) do
            if IsInList(job.allowedTrailers, trailer.id) then
                local unlocked = MeetsLevel(progress, trailer.minLevel)
                menu[#menu + 1] = {
                    header = trailer.label,
                    txt = unlocked and ('UNLOCKED | Level %s | %s'):format(trailer.minLevel or 1, trailer.description or trailer.model) or ('%s | %s'):format(LevelLockText(trailer.minLevel), trailer.description or trailer.model),
                    icon = unlocked and 'fas fa-trailer' or 'fas fa-lock',
                    disabled = not unlocked,
                    params = unlocked and {
                        event = 'hh_trucker_tycoon:client:startJob',
                        args = {
                            jobId = jobId,
                            truckId = truckId,
                            trailerId = trailer.id
                        }
                    } or nil
                }
            end
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = {
                event = 'hh_trucker_tycoon:client:chooseJob',
                args = jobId
            }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function SpawnSelectedJob(job, truckConfig, trailerConfig)
    local truckSpawn = FindClearSpawn(Config.Spawn.truckSpawns)
    if not truckSpawn then
        TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
        Notify('No clear truck spawn found. Move nearby vehicles and try again.', 'error', 6500)
        return
    end

    local truck = CreateJobVehicle(truckConfig.model, truckSpawn, Config.Vehicle.platePrefix)
    if not truck then
        TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
        return
    end

    local trailer = nil
    if trailerConfig then
        Wait(Config.Spawn.retryDelay or 250)

        local trailerSpawn = nil
        if Config.Spawn.useTrailerBehindTruck ~= false then
            trailerSpawn = GetTrailerSpawnBehindTruck(truck)
        end

        if not trailerSpawn then
            trailerSpawn = FindClearSpawn(Config.Spawn.trailerSpawns)
        end

        if not trailerSpawn then
            if DoesEntityExist(truck) then DeleteEntity(truck) end
            TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
            Notify('No safe trailer spawn found. Move nearby vehicles and try again.', 'error', 6500)
            return
        end

        trailer = CreateJobVehicle(trailerConfig.model, trailerSpawn, 'HHTRL', {
            isTrailer = true,
            safeAttachMode = true,
            zOffset = 0.85
        })

        if not trailer then
            if DoesEntityExist(truck) then DeleteEntity(truck) end
            TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
            return
        end

        SetEntityNoCollisionEntity(truck, trailer, true)
        SetEntityNoCollisionEntity(trailer, truck, true)
        Wait(350)
        AttachVehicleToTrailer(truck, trailer, tonumber(Config.Spawn.trailerAttachRadius or 15.0) or 15.0)
        Wait(450)

        if not IsVehicleAttachedToTrailer(truck) then
            AttachVehicleToTrailer(truck, trailer, 20.0)
            Wait(250)
        end

        RestoreTrailerAfterAttach(trailer)
    end

    GiveKeys(truck)

    if Config.Vehicle.warpIntoTruck then
        TaskWarpPedIntoVehicle(PlayerPedId(), truck, -1)
    end

    local route = GetJobRoute(job)
    if #route == 0 then
        if DoesEntityExist(trailer) then DeleteEntity(trailer) end
        if DoesEntityExist(truck) then DeleteEntity(truck) end
        TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
        Notify('This route has no delivery stops configured.', 'error', 6500)
        return
    end

    State.active = true
    State.jobId = job.id
    State.truckId = truckConfig.id
    State.trailerId = trailerConfig and trailerConfig.id or nil
    State.truck = truck
    State.trailer = trailer
    State.route = route
    State.stopIndex = 1
    State.totalStops = #route
    State.returning = false
    State.deliveriesCompleted = 0
    State.destination = route[1].coords

    SetManualDestination(State.destination, GetCurrentStopLabel())
    Notify(('Route started: %s. Stop 1/%s set. Finish every delivery, then return the truck to HQ.'):format(job.label, State.totalStops), 'success', 8000)
end

local function StartJob(data)
    if State.active then
        Notify('You already have an active trucking job. Cancel it first.', 'error')
        return
    end

    local job = GetById(Config.Jobs, data.jobId)
    local truckConfig = GetById(Config.Trucks, data.truckId)
    local trailerConfig = data.trailerId and GetById(Config.Trailers, data.trailerId) or nil

    if not job or not truckConfig then
        Notify('Invalid trucking job selection.', 'error')
        return
    end

    if job.type ~= 'box' and not trailerConfig then
        Notify('This job requires a trailer.', 'error')
        return
    end

    if job.type == 'box' and trailerConfig then
        Notify('This job does not use a trailer.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh_trucker_tycoon:server:canStartJob', function(ok, reason)
        if not ok then
            Notify(reason or 'This trucking job is locked or invalid.', 'error', 6500)
            return
        end

        SpawnSelectedJob(job, truckConfig, trailerConfig)
    end, data.jobId, data.truckId, data.trailerId)
end

local function CanCompleteJob()
    if not State.active or not State.destination then
        return false, 'No active trucking route.'
    end

    if not State.truck or not DoesEntityExist(State.truck) then
        return false, 'Your job truck is missing.'
    end

    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)
    local dist = #(pedCoords - State.destination)
    local radius = State.returning and ((Config.ReturnToHQ and Config.ReturnToHQ.radius) or Config.Completion.radius) or Config.Completion.radius

    if dist > radius then
        if State.returning then
            return false, 'You need to return the truck to HQ first.'
        end
        return false, 'You are not at the delivery point yet.'
    end

    if Config.Completion.requireDriverInJobVehicle then
        local vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle ~= State.truck or GetPedInVehicleSeat(State.truck, -1) ~= ped then
            return false, State.returning and 'You must be driving the job truck to return it.' or 'You must be driving the job truck to complete delivery.'
        end
    end

    if Config.Completion.requireTrailerAttached and State.trailer and DoesEntityExist(State.trailer) then
        if not IsVehicleAttachedToTrailer(State.truck) then
            return false, 'Your trailer is not attached.'
        end
    end

    return true, nil
end

local function AdvanceToReturn()
    local returnCoords = GetReturnCoords()
    if not returnCoords then
        Notify('Return HQ is not configured. Cancelling route safely.', 'error', 6500)
        local jobId = State.jobId
        CleanupJob(true)
        TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
        return
    end

    State.returning = true
    State.destination = returnCoords
    SetManualDestination(returnCoords, (Config.ReturnToHQ and Config.ReturnToHQ.label) or 'Return Truck to HQ')
    Notify('All deliveries finished. Return the truck and trailer to HQ to get paid.', 'primary', 8000)
end

local function AdvanceToNextStop()
    State.deliveriesCompleted = (State.deliveriesCompleted or 0) + 1

    if State.stopIndex < State.totalStops then
        State.stopIndex = State.stopIndex + 1
        local nextStop = State.route[State.stopIndex]
        State.destination = nextStop and nextStop.coords or nil

        if not State.destination then
            AdvanceToReturn()
            return
        end

        SetManualDestination(State.destination, GetCurrentStopLabel())
        Notify(('Delivery complete. Next stop %s/%s is set.'):format(State.stopIndex, State.totalStops), 'success', 6500)
        return
    end

    AdvanceToReturn()
end

local function CompleteJob()
    local ok, reason = CanCompleteJob()
    if not ok then
        Notify(reason, 'error')
        return
    end

    if not State.returning then
        AdvanceToNextStop()
        return
    end

    local jobId = State.jobId
    CleanupJob(true)
    TriggerServerEvent('hh_trucker_tycoon:server:completeJob', jobId)
end

local function OpenDriversMenu()
    if not Config.CompanyDrivers.enabled then return end

    WithProgress(function(progress)
        local menu = {
            {
                header = 'Company Drivers',
                txt = ('Level %s | Hired: %s | Banked: %s'):format(progress.level or 1, progress.hiredCount or 0, FormatMoney(progress.driverBank or 0)),
                icon = 'fas fa-users',
                isMenuHeader = true
            },
            {
                header = 'Collect Driver Earnings',
                txt = ('Available: %s | Drivers bank earnings every %s.'):format(FormatMoney(progress.driverBank or 0), DriverIntervalLabel()),
                icon = 'fas fa-sack-dollar',
                disabled = (tonumber(progress.driverBank or 0) or 0) <= 0,
                params = { event = 'hh_trucker_tycoon:client:collectDriverEarnings' }
            }
        }

        for _, driver in ipairs(Config.CompanyDrivers.drivers) do
            local owned = progress.hiredDrivers and progress.hiredDrivers[driver.id] == true
            local unlocked = MeetsLevel(progress, driver.minLevel)
            local disabled = owned or not unlocked
            local txt

            if owned then
                txt = ('HIRED | Delivery bonus: %s%% | Passive: %s/%s'):format(math.floor((driver.payoutBonus or 0) * 100), FormatMoney(DriverIntervalPay(driver)), DriverIntervalLabel())
            elseif not unlocked then
                txt = ('%s | Cost: %s | Bonus: %s%% | Passive: %s/%s'):format(LevelLockText(driver.minLevel), FormatMoney(driver.cost), math.floor((driver.payoutBonus or 0) * 100), FormatMoney(DriverIntervalPay(driver)), DriverIntervalLabel())
            else
                txt = ('Cost: %s | Bonus: %s%% | Passive: %s/%s | %s'):format(FormatMoney(driver.cost), math.floor((driver.payoutBonus or 0) * 100), FormatMoney(DriverIntervalPay(driver)), DriverIntervalLabel(), driver.description or '')
            end

            menu[#menu + 1] = {
                header = driver.label,
                txt = txt,
                icon = owned and 'fas fa-user-check' or (unlocked and 'fas fa-user-plus' or 'fas fa-lock'),
                disabled = disabled,
                params = (not disabled) and {
                    event = 'hh_trucker_tycoon:client:hireDriver',
                    args = driver.id
                } or nil
            }
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh_trucker_tycoon:client:openMenu' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

local function SpawnDispatcherPed()
    if not Config.Ped or not Config.Ped.enabled then return end

    if State.dispatcherPed and DoesEntityExist(State.dispatcherPed) then
        DeleteEntity(State.dispatcherPed)
        State.dispatcherPed = nil
    end

    local hash, err = LoadModel(Config.Ped.model)
    if not hash then
        print(('[HH_trucker_tycoon] Dispatcher ped failed to load: %s'):format(err or tostring(Config.Ped.model)))
        return
    end

    local coords = Config.Ped.coords
    RequestCollisionAtCoord(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    Wait(250)

    local pedZ = GetConfiguredPedZ(coords)
    local heading = coords.w or 0.0
    local ped = CreatePed(4, hash, coords.x + 0.0, coords.y + 0.0, pedZ + 0.0, heading, false, false)

    if not DoesEntityExist(ped) then
        print('[HH_trucker_tycoon] Failed to create dispatcher ped entity')
        SetModelAsNoLongerNeeded(hash)
        return
    end

    State.dispatcherPed = ped

    -- Lock the dispatcher immediately. Do not use PlaceEntityOnGroundProperly here;
    -- on some dock/MLO maps it moves the ped and can break third-eye targeting.
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityCoordsNoOffset(ped, coords.x + 0.0, coords.y + 0.0, pedZ + 0.0, false, false, false)
    SetEntityHeading(ped, heading)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetEntityCanBeDamaged(ped, false)
    SetPedCanRagdoll(ped, false)
    SetPedDiesWhenInjured(ped, false)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 46, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    if Config.Ped.scenario and Config.Ped.scenario ~= '' then
        TaskStartScenarioInPlace(ped, Config.Ped.scenario, 0, true)
        Wait(100)
        FreezeEntityPosition(ped, true)
        SetEntityCoordsNoOffset(ped, coords.x + 0.0, coords.y + 0.0, pedZ + 0.0, false, false, false)
        SetEntityHeading(ped, heading)
    end

    SetModelAsNoLongerNeeded(hash)

    if Config.UseTarget and Config.TargetResource and GetResourceState(Config.TargetResource) == 'started' then
        Wait(250)
        exports[Config.TargetResource]:AddTargetEntity(ped, {
            options = {
                {
                    icon = 'fas fa-truck-moving',
                    label = (Config.Target and Config.Target.startLabel) or Config.Ped.label or 'Open Trucker Tycoon',
                    action = function()
                        OpenMainMenu()
                    end
                },
                {
                    icon = 'fas fa-clipboard-check',
                    label = (Config.Target and Config.Target.returnLabel) or 'Finish / Return Truck',
                    action = function()
                        if State.active then
                            CompleteJob()
                        else
                            OpenMainMenu()
                        end
                    end
                }
            },
            distance = Config.Ped.interactionDistance or 2.5
        })
    end
end

local function CreateHQBlip()
    if not Config.HQBlip or Config.HQBlip.enabled == false then return end
    local coords = Config.Ped and Config.Ped.coords or (Config.HQ and vector4(Config.HQ.coords.x, Config.HQ.coords.y, Config.HQ.coords.z, Config.HQ.heading or 0.0))
    if not coords then return end

    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, Config.HQBlip.sprite or 477)
    SetBlipScale(blip, Config.HQBlip.scale or 0.8)
    SetBlipColour(blip, Config.HQBlip.colour or 38)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.HQBlip.label or 'Hallowed Hills Trucker HQ')
    EndTextCommandSetBlipName(blip)
end

RegisterCommand(Config.Command, function()
    OpenMainMenu()
end, false)

RegisterCommand(Config.CancelCommand, function()
    if not State.active then
        Notify('You do not have an active trucking job.', 'error')
        return
    end

    CleanupJob(false)
    TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
end, false)

RegisterNetEvent('hh_trucker_tycoon:client:openMenu', OpenMainMenu)
RegisterNetEvent('hh_trucker_tycoon:client:openJobs', OpenJobsMenu)
RegisterNetEvent('hh_trucker_tycoon:client:openGarage', OpenGarageMenu)
RegisterNetEvent('hh_trucker_tycoon:client:openDrivers', OpenDriversMenu)

RegisterNetEvent('hh_trucker_tycoon:client:chooseJob', function(jobId)
    OpenTruckMenu(jobId)
end)

RegisterNetEvent('hh_trucker_tycoon:client:chooseTruck', function(data)
    if type(data) ~= 'table' then return end
    OpenTrailerMenu(data.jobId, data.truckId)
end)

RegisterNetEvent('hh_trucker_tycoon:client:startJob', function(data)
    if type(data) ~= 'table' then return end
    StartJob(data)
end)

RegisterNetEvent('hh_trucker_tycoon:client:hireDriver', function(driverId)
    TriggerServerEvent('hh_trucker_tycoon:server:hireDriver', driverId)
end)

RegisterNetEvent('hh_trucker_tycoon:client:collectDriverEarnings', function()
    TriggerServerEvent('hh_trucker_tycoon:server:collectDriverEarnings')
end)

RegisterNetEvent('hh_trucker_tycoon:client:cancelJob', function()
    if not State.active then
        Notify('No active job to cancel.', 'error')
        return
    end

    CleanupJob(false)
    TriggerServerEvent('hh_trucker_tycoon:server:cancelJob')
end)

RegisterNetEvent('hh_trucker_tycoon:client:completeJob', CompleteJob)

CreateThread(function()
    CreateHQBlip()
    SpawnDispatcherPed()
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local targetActive = Config.UseTarget and Config.TargetResource and GetResourceState(Config.TargetResource) == 'started'

        if Config.Ped.enabled and State.dispatcherPed and DoesEntityExist(State.dispatcherPed) and not targetActive then
            local ped = PlayerPedId()
            local pedCoords = GetEntityCoords(ped)
            local dispatchCoords = GetEntityCoords(State.dispatcherPed)
            local dist = #(pedCoords - dispatchCoords)

            if dist <= 12.0 then
                sleep = 0
                if dist <= (Config.Ped.interactionDistance or 2.5) then
                    DrawText3D(dispatchCoords + vector3(0.0, 0.0, 1.05), '[E] Open Trucker Tycoon')
                    if IsControlJustReleased(0, 38) then
                        OpenMainMenu()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000

        if State.active and State.destination then
            local ped = PlayerPedId()
            local pedCoords = GetEntityCoords(ped)
            local dist = #(pedCoords - State.destination)
            local activeRadius = State.returning and ((Config.ReturnToHQ and Config.ReturnToHQ.radius) or Config.Completion.radius) or Config.Completion.radius

            if dist <= 150.0 then
                sleep = 0
                local markerScale = (State.returning and Config.ReturnToHQ and Config.ReturnToHQ.markerScale) or Config.Completion.markerScale
                DrawMarker(
                    Config.Completion.markerType or 1,
                    State.destination.x, State.destination.y, State.destination.z - 1.0,
                    0.0, 0.0, 0.0,
                    0.0, 0.0, 0.0,
                    markerScale.x, markerScale.y, markerScale.z,
                    130, 60, 255, 150,
                    false, true, 2, false, nil, nil, false
                )

                if dist <= activeRadius then
                    local prompt = State.returning and 'Press ~INPUT_CONTEXT~ to return the Hallowed Hills truck' or ('Press ~INPUT_CONTEXT~ to complete delivery stop %s/%s'):format(State.stopIndex or 1, State.totalStops or 1)
                    if Config.Completion.requirePressE then
                        ShowHelp(prompt)
                        if IsControlJustReleased(0, 38) then
                            CompleteJob()
                        end
                    else
                        CompleteJob()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    if State.dispatcherPed and DoesEntityExist(State.dispatcherPed) then
        DeleteEntity(State.dispatcherPed)
    end

    if State.trailer and DoesEntityExist(State.trailer) then
        DeleteEntity(State.trailer)
    end

    if State.truck and DoesEntityExist(State.truck) then
        DeleteEntity(State.truck)
    end

    RemoveDestinationBlip()
end)
