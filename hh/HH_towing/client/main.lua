local QBCore = exports['qb-core']:GetCoreObject()

local PlayerJob = {}
local JobsDone = 0
local NpcOn = false
local CurrentLocation = {}
local CurrentDropoff = nil
local CurrentBlip = nil
local CurrentBlip2 = nil
local CurrentTow = nil
local CurrentTowVehicles = {}
local NpcVehicles = {}
local DeliveredTowCount = 0
local SelectedDifficulty = Config.DefaultDifficulty or 'roadside'
local SelectedTowVehicle = Config.DefaultTowVehicle or 'towtruck'
local TowProfile = { level = 1, xp = 0, xpForNext = 0, maxLevel = 30 }
local LastVehicle = 0
local VehicleSpawned = false
local NpcVehicle = nil
local selectedVeh = nil
local showMarker = false
local drawDropOff = false
local elementsCreated = false
local DepotPed = nil
local TargetAdded = false
local CreatedBlips = {}
local CreatedZones = {}
local TowHookObjects = {}
local CurrentRouteZone = nil
local PendingStartTowJobAfterSpawn = false
local TowTruckSpawnInProgress = false
local ExternalTowBridgeActive = false
local ScriptJobWaypoint = nil
local CreateZone
local getTowVehicle
local getTowVehicleKey
local destroyCurrentRouteZone
local startNextTowCallRoute
local fixSpawnGround
local getNearestRoadCoordsNear
local deleteTowHookForVehicle
local cleanupTowHooks

local function Notify(message, msgType, length)
    QBCore.Functions.Notify((Config.Branding.NotifyPrefix or '') .. message, msgType or 'primary', length)
end

local function canUseTowJob()
    if not Config.RequiredJob or Config.RequiredJob == false or Config.RequiredJob == '' then
        return true
    end
    local data = QBCore.Functions.GetPlayerData()
    return data and data.job and data.job.name == Config.RequiredJob
end

local function safeRemoveBlip(blip)
    if blip and DoesBlipExist(blip) then
        SetBlipRoute(blip, false)
        RemoveBlip(blip)
    end
end

local function clearGpsRouteCache()
    -- GTA/FiveM can keep drawing the previous route for a moment after a blip is removed.
    -- Clear every route cache we safely can before drawing the next HH route.
    if ClearGpsMultiRoute then ClearGpsMultiRoute() end
    if ClearGpsCustomRoute then ClearGpsCustomRoute() end
end

local function clearPlayerWaypointBlip()
    -- This clears the player's blue/purple map waypoint. It is used when a waypoint has
    -- already been consumed into a tow call, so it will not stick at the pickup car.
    if SetWaypointOff then SetWaypointOff() end
    if ClearGpsPlayerWaypoint then ClearGpsPlayerWaypoint() end
end

local function applyGpsWaypointForJob(coords, force)
    if not coords or not Config.JobGps or Config.JobGps.Enabled == false then return end
    if force ~= true and Config.JobGps.UsePlayerWaypointNative == false then return end

    local x = coords.x + 0.0
    local y = coords.y + 0.0

    ScriptJobWaypoint = vector2(x, y)

    if SetNewWaypoint then
        SetNewWaypoint(x, y)
    end

    -- GTA can be stubborn and leave the old route for a tick, especially after removing a blip route.
    -- Re-apply a few times so the GPS actually moves to the active HH job blip.
    CreateThread(function()
        local repeats = (Config.JobGps and Config.JobGps.ReapplyRepeats) or 4
        local delay = (Config.JobGps and Config.JobGps.ReapplyDelay) or 250
        for _ = 1, repeats do
            Wait(delay)
            if SetNewWaypoint then
                SetNewWaypoint(x, y)
            end
        end
    end)
end

local function isWaypointScriptedJobGps(waypointCoords)
    if not waypointCoords or not ScriptJobWaypoint then return false end
    local dx = (waypointCoords.x + 0.0) - ScriptJobWaypoint.x
    local dy = (waypointCoords.y + 0.0) - ScriptJobWaypoint.y
    return math.sqrt((dx * dx) + (dy * dy)) <= 8.0
end

local function clearPickupRouteBlip()
    if CurrentBlip and DoesBlipExist(CurrentBlip) then
        SetBlipRoute(CurrentBlip, false)
    end
    safeRemoveBlip(CurrentBlip)
    CurrentBlip = nil
    clearGpsRouteCache()
end

local function safeDestroy(zone)
    if zone and zone.destroy then
        zone:destroy()
    end
end

local function addTrackedBlip(blip)
    CreatedBlips[#CreatedBlips + 1] = blip
    return blip
end

local function getRandomVehicleLocation()
    local randomVehicle = math.random(1, #Config.Locations['towspots'])
    while randomVehicle == LastVehicle do
        Wait(10)
        randomVehicle = math.random(1, #Config.Locations['towspots'])
    end
    LastVehicle = randomVehicle
    return randomVehicle
end

local function getRandomTowCallModel()
    if Config.PlayerWaypointTow and Config.PlayerWaypointTow.Models and #Config.PlayerWaypointTow.Models > 0 then
        return Config.PlayerWaypointTow.Models[math.random(1, #Config.PlayerWaypointTow.Models)]
    end

    local randomLocation = getRandomVehicleLocation()
    return Config.Locations['towspots'][randomLocation].model
end


local function getDifficultyConfig(key)
    key = key or SelectedDifficulty or Config.DefaultDifficulty or 'roadside'
    local cfg = Config.Difficulties and Config.Difficulties[key]
    if cfg then return key, cfg end
    local defaultKey = Config.DefaultDifficulty or 'roadside'
    return defaultKey, (Config.Difficulties and Config.Difficulties[defaultKey]) or { label = 'Easy Tow', minLevel = 1, requiredVehicles = 1, payMultiplier = 1.0 }
end

local function getSelectedDifficultyConfig()
    return getDifficultyConfig(SelectedDifficulty)
end

local function playerLevel()
    return tonumber(TowProfile.level) or 1
end

local function getCurrentRequiredVehicleCount()
    return tonumber(CurrentLocation.requiredVehicles) or 1
end

local function countTable(t)
    local count = 0
    for _ in pairs(t or {}) do count = count + 1 end
    return count
end

local function vehicleInEntityTable(t, vehicle)
    if not t or vehicle == 0 then return false end
    for _, existing in pairs(t) do
        if existing == vehicle then return true end
    end
    return false
end

local function getLoadedTowCount()
    local count = 0
    for _, vehicle in pairs(CurrentTowVehicles or {}) do
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            count = count + 1
        end
    end
    return count
end

local function hasLoadedTow()
    return getLoadedTowCount() > 0
end

local function addLoadedTowVehicle(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then return false end
    if vehicleInEntityTable(CurrentTowVehicles, vehicle) then return false end
    CurrentTowVehicles[#CurrentTowVehicles + 1] = vehicle
    CurrentTow = CurrentTow or vehicle
    return true
end

local function removeLoadedTowVehicle(vehicle)
    for i = #CurrentTowVehicles, 1, -1 do
        if CurrentTowVehicles[i] == vehicle or not DoesEntityExist(CurrentTowVehicles[i]) then
            table.remove(CurrentTowVehicles, i)
        end
    end
    CurrentTow = CurrentTowVehicles[1]
end

local function getRandomModelFromList(models, fallback)
    if models and #models > 0 then
        return models[math.random(1, #models)]
    end
    return fallback or getRandomTowCallModel()
end

local function buildDifficultyModels(diffConfig, spotModel)
    local required = tonumber(diffConfig.requiredVehicles) or 1
    if required < 1 then required = 1 end
    if required > 2 then required = 2 end

    local models = {}
    for i = 1, required do
        models[i] = getRandomModelFromList(diffConfig.models, spotModel)
    end
    return models
end

local function currentCallAllowsVehicle(vehicle)
    if not NpcOn or not CurrentLocation then return true end
    if not CurrentLocation.models then
        return CurrentLocation.model and GetEntityModel(vehicle) == joaat(CurrentLocation.model)
    end

    local model = GetEntityModel(vehicle)
    for _, modelName in pairs(CurrentLocation.models) do
        if model == joaat(modelName) then
            return true
        end
    end
    return false
end

local function towProgressText()
    local required = getCurrentRequiredVehicleCount()
    return tostring(getLoadedTowCount()) .. '/' .. tostring(required)
end

local function rotateOffset(base, ox, oy)
    local heading = math.rad(base.w or 0.0)
    local cosH = math.cos(heading)
    local sinH = math.sin(heading)
    return vector3(
        base.x + (ox * cosH) - (oy * sinH),
        base.y + (ox * sinH) + (oy * cosH),
        base.z
    )
end

local function getCrashSpawnCoords(index)
    local base = vector4(CurrentLocation.x, CurrentLocation.y, CurrentLocation.z, CurrentLocation.w or 0.0)
    local _, diffConfig = getDifficultyConfig(CurrentLocation.difficulty)
    local offsets = diffConfig.spawnOffsets or {}
    local offset = offsets[index]

    if not offset then
        local spacing = (Config.MultiTow and Config.MultiTow.SpawnSpacing) or 3.0
        offset = { x = (index == 1 and -spacing or spacing), y = (index - 1) * 3.0, z = 0.0, heading = (index == 1 and 15.0 or 195.0) }
    end

    local pos = rotateOffset(base, offset.x or 0.0, offset.y or 0.0)
    pos = fixSpawnGround(vector3(pos.x, pos.y, pos.z + (offset.z or 0.0)))

    local heading = (base.w or 0.0) + (offset.heading or 0.0)

    if Config.TowCallRoadSpawn and Config.TowCallRoadSpawn.Enabled ~= false then
        local roadCoords = getNearestRoadCoordsNear(pos, {
            maxAttempts = Config.TowCallRoadSpawn.MaxAttempts or 30,
            zOffset = Config.TowCallRoadSpawn.ZOffset or 0.0,
            requireClear = Config.TowCallRoadSpawn.RequireClearRoad == true,
            clearRadius = Config.TowCallRoadSpawn.ClearRadius or 5.0,
            fallbackHeading = heading,
        })

        if roadCoords then
            pos = vector3(roadCoords.x, roadCoords.y, roadCoords.z)
            -- Single-vehicle calls should line up with the road. Multi-vehicle wrecks keep their crash angle offsets.
            if getCurrentRequiredVehicleCount() <= 1 then
                heading = roadCoords.w or heading
            end
        end
    end

    return vector4(pos.x, pos.y, pos.z, heading)
end

local function applyTowCallVehicleDamage(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then return end
    local _, diffConfig = getDifficultyConfig(CurrentLocation.difficulty)

    if diffConfig.mechanicWork == true then
        SetVehicleEngineHealth(vehicle, math.min(GetVehicleEngineHealth(vehicle), -250.0))
        SetVehicleUndriveable(vehicle, true)
        SetVehicleFuelLevel(vehicle, 0.0)
    end

    if not diffConfig.crashDamage then return end

    SetVehicleEngineHealth(vehicle, -4000.0)
    SetVehicleBodyHealth(vehicle, math.random(180, 550) + 0.0)
    SetVehicleDirtLevel(vehicle, 15.0)
    SetVehicleUndriveable(vehicle, true)
    for door = 0, 5 do
        if math.random(1, 100) <= 35 then
            SetVehicleDoorBroken(vehicle, door, true)
        end
    end
    for tyre = 0, 5 do
        if math.random(1, 100) <= 30 then
            SetVehicleTyreBurst(vehicle, tyre, true, 1000.0)
        end
    end
end

local function requestTowProfile(cb)
    QBCore.Functions.TriggerCallback('qb-tow:server:GetTowProfile', function(profile)
        if profile then TowProfile = profile end
        if cb then cb(TowProfile) end
    end)
end

local function getTowVehicleConfig(key)
    if not key then return nil end
    if Config.TowVehicles and Config.TowVehicles[key] then
        return Config.TowVehicles[key]
    end
    if Config.Vehicles and Config.Vehicles[key] then
        return { label = Config.Vehicles[key], minLevel = 1, capacity = 1, attachMode = 'hook' }
    end
    return nil
end

local function getTowVehicleLabel(key)
    local cfg = getTowVehicleConfig(key)
    return (cfg and cfg.label) or (Config.Vehicles and Config.Vehicles[key]) or tostring(key or 'Tow Truck')
end

local function getTowVehicleCapacityByKey(key)
    local cfg = getTowVehicleConfig(key)
    local capacity = tonumber(cfg and cfg.capacity) or 1
    if capacity < 1 then capacity = 1 end
    if capacity > 2 then capacity = 2 end
    -- Hard rule from HH design: only flatbed may ever haul two vehicles.
    if key ~= 'flatbed' and capacity > 1 then capacity = 1 end
    return capacity
end

local function isTowVehicleUnlocked(key, level)
    local cfg = getTowVehicleConfig(key)
    if not cfg then return false end
    level = tonumber(level) or playerLevel()
    return level >= (tonumber(cfg.minLevel) or 1)
end

local function getTowVehicleOrder()
    if Config.VehicleOrder and #Config.VehicleOrder > 0 then return Config.VehicleOrder end
    local order = {}
    for key in pairs(Config.Vehicles or {}) do order[#order + 1] = key end
    table.sort(order)
    return order
end

local function getBestUnlockedTowVehicle()
    local level = playerLevel()
    local best = nil
    for _, key in ipairs(getTowVehicleOrder()) do
        if isTowVehicleUnlocked(key, level) then
            best = key
        end
    end
    return best or Config.DefaultTowVehicle or 'towtruck'
end

local function getSelectedTowVehicleKey()
    if SelectedTowVehicle and isTowVehicleUnlocked(SelectedTowVehicle, playerLevel()) then
        return SelectedTowVehicle
    end
    SelectedTowVehicle = getBestUnlockedTowVehicle()
    return SelectedTowVehicle
end

local function towVehicleCanHandleDifficulty(towKey, diffConfig)
    if not towKey or not diffConfig then return false, 'Invalid tow vehicle.' end
    if not isTowVehicleUnlocked(towKey, playerLevel()) then
        local cfg = getTowVehicleConfig(towKey)
        return false, (cfg and cfg.label or towKey) .. ' unlocks at tow level ' .. tostring((cfg and cfg.minLevel) or 1) .. '.'
    end
    local required = tonumber(diffConfig.requiredVehicles) or 1
    local capacity = getTowVehicleCapacityByKey(towKey)
    if diffConfig.requiresFlatbed == true and towKey ~= 'flatbed' then
        return false, 'This call requires the flatbed. Unlock/select it first.'
    end
    if required > capacity then
        return false, 'This call needs ' .. tostring(required) .. ' vehicles hauled. Only the flatbed can tow two cars.'
    end
    return true
end

local function getActiveOrSelectedTowVehicleKey()
    local towVeh = getTowVehicle and getTowVehicle() or 0
    if towVeh and towVeh ~= 0 and DoesEntityExist(towVeh) then
        local key = getTowVehicleKey(towVeh)
        if key then return key end
    end
    return getSelectedTowVehicleKey()
end

getTowVehicleKey = function(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then return nil end
    local model = GetEntityModel(vehicle)
    for k in pairs(Config.Vehicles or {}) do
        if model == joaat(k) then
            return k
        end
    end
    return nil
end

local function isTowVehicle(vehicle)
    return getTowVehicleKey(vehicle) ~= nil
end

local function getDefaultTowVehicle()
    return getSelectedTowVehicleKey()
end

local function isSpawnClear(coords, clearRadius)
    clearRadius = clearRadius or 6.0
    local nearbyVehicle = GetClosestVehicle(coords.x, coords.y, coords.z, clearRadius, 0, 70)
    return nearbyVehicle == 0 or not DoesEntityExist(nearbyVehicle)
end

local function isRoadSpawnClear(coords)
    local clearRadius = (Config.RoadSpawn and Config.RoadSpawn.ClearRadius) or 6.0
    return isSpawnClear(coords, clearRadius)
end

fixSpawnGround = function(coords)
    local foundGround, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 3.0, false)
    if foundGround then
        return vector3(coords.x, coords.y, groundZ)
    end
    return coords
end

getNearestRoadCoordsNear = function(origin, options)
    options = options or {}
    local maxAttempts = options.maxAttempts or 20
    local zOffset = options.zOffset or 0.0
    local requireClear = options.requireClear == true
    local clearRadius = options.clearRadius or ((Config.RoadSpawn and Config.RoadSpawn.ClearRadius) or 6.0)
    local fallbackHeading = options.fallbackHeading or GetEntityHeading(PlayerPedId())
    local bestFallback = nil

    for attempt = 1, maxAttempts do
        local found, nodeCoords, heading

        if attempt == 1 then
            found, nodeCoords, heading = GetClosestVehicleNodeWithHeading(origin.x, origin.y, origin.z, 1, 3.0, 0)
        else
            found, nodeCoords, heading = GetNthClosestVehicleNodeWithHeading(origin.x, origin.y, origin.z, attempt, 1, 3.0, 0)
        end

        if found and nodeCoords then
            local fixedCoords = fixSpawnGround(vector3(nodeCoords.x, nodeCoords.y, nodeCoords.z + zOffset))
            local spawnCoords = vector4(fixedCoords.x, fixedCoords.y, fixedCoords.z, heading or fallbackHeading)

            if not bestFallback then
                bestFallback = spawnCoords
            end

            if not requireClear or isSpawnClear(fixedCoords, clearRadius) then
                return spawnCoords
            end
        end
    end

    if bestFallback then
        return bestFallback
    end

    local fixedCoords = fixSpawnGround(vector3(origin.x, origin.y, origin.z + zOffset))
    return vector4(fixedCoords.x, fixedCoords.y, fixedCoords.z, fallbackHeading)
end

local function getNearestRoadSpawnCoords()
    if not Config.RoadSpawn or Config.RoadSpawn.Enabled == false then
        local garageCoords = Config.Locations['vehicle'].coords
        return vector4(garageCoords.x, garageCoords.y, garageCoords.z, garageCoords.w or 0.0)
    end

    local origin = GetEntityCoords(PlayerPedId())
    local spawnCoords = getNearestRoadCoordsNear(origin, {
        maxAttempts = Config.RoadSpawn.MaxAttempts or 20,
        zOffset = Config.RoadSpawn.ZOffset or 0.0,
        requireClear = true,
    })

    if spawnCoords then
        return spawnCoords
    end

    local garageCoords = Config.Locations['vehicle'].coords
    return vector4(garageCoords.x, garageCoords.y, garageCoords.z, garageCoords.w or 0.0)
end

local function getTowCallRoadCoords(rawCoords)
    if not rawCoords then return nil end

    local fallbackHeading = rawCoords.w or 0.0
    local fixedOrigin = fixSpawnGround(vector3(rawCoords.x, rawCoords.y, rawCoords.z))

    if not Config.TowCallRoadSpawn or Config.TowCallRoadSpawn.Enabled == false then
        return vector4(fixedOrigin.x, fixedOrigin.y, fixedOrigin.z, fallbackHeading)
    end

    local roadCoords = getNearestRoadCoordsNear(fixedOrigin, {
        maxAttempts = Config.TowCallRoadSpawn.MaxAttempts or 30,
        zOffset = Config.TowCallRoadSpawn.ZOffset or 0.0,
        requireClear = Config.TowCallRoadSpawn.RequireClearRoad == true,
        clearRadius = Config.TowCallRoadSpawn.ClearRadius or 5.0,
        fallbackHeading = fallbackHeading,
    })

    if roadCoords then
        return roadCoords
    end

    return vector4(fixedOrigin.x, fixedOrigin.y, fixedOrigin.z, fallbackHeading)
end

local function getPlayerWaypointTowRoute()
    if not Config.PlayerWaypointTow or Config.PlayerWaypointTow.Enabled == false then
        return nil
    end

    if Config.PlayerWaypointTow.Mode ~= 'pickup' then
        return nil
    end

    local waypointBlip = GetFirstBlipInfoId(8)
    if not waypointBlip or waypointBlip == 0 or not DoesBlipExist(waypointBlip) then
        return nil
    end

    local waypointCoords = GetBlipInfoIdCoord(waypointBlip)
    if not waypointCoords then return nil end

    local spawnCoords
    if Config.PlayerWaypointTow.UseNearestRoad ~= false then
        spawnCoords = getNearestRoadCoordsNear(waypointCoords, {
            maxAttempts = Config.PlayerWaypointTow.MaxRoadNodeAttempts or 20,
            zOffset = Config.PlayerWaypointTow.ZOffset or 0.0,
            requireClear = Config.PlayerWaypointTow.RequireClearRoad ~= false,
            fallbackHeading = 0.0,
        })
    else
        local fixedCoords = fixSpawnGround(vector3(waypointCoords.x, waypointCoords.y, waypointCoords.z))
        spawnCoords = vector4(fixedCoords.x, fixedCoords.y, fixedCoords.z, 0.0)
    end

    if not spawnCoords then return nil end

    return {
        id = Config.PlayerWaypointTow.RouteId or 'player_waypoint',
        name = 'player_waypoint_tow_call',
        model = getRandomTowCallModel(),
        coords = spawnCoords,
        isManual = true,
    }
end

local function getDefaultDropoff()
    local coords = Config.Locations['dropoff'].coords
    return {
        x = coords.x,
        y = coords.y,
        z = coords.z,
        w = coords.w or 0.0,
        label = Config.Locations['dropoff'].label or 'HH Tow Drop Off',
        isManual = false,
    }
end

local function getPlayerWaypointDropoff()
    if not Config.PlayerWaypointTow or Config.PlayerWaypointTow.Enabled == false then
        return nil
    end

    if Config.PlayerWaypointTow.Mode == 'pickup' then
        return nil
    end

    local waypointBlip = GetFirstBlipInfoId(8)
    if not waypointBlip or waypointBlip == 0 or not DoesBlipExist(waypointBlip) then
        return nil
    end

    local waypointCoords = GetBlipInfoIdCoord(waypointBlip)
    if not waypointCoords then return nil end

    -- If HH_towing itself just moved the GPS to a pickup/default job blip, do not
    -- mistake that scripted job GPS marker for the player's custom drop-off.
    if isWaypointScriptedJobGps(waypointCoords) then
        return nil
    end

    local dropCoords
    if Config.PlayerWaypointTow.UseNearestRoad ~= false then
        dropCoords = getNearestRoadCoordsNear(waypointCoords, {
            maxAttempts = Config.PlayerWaypointTow.MaxRoadNodeAttempts or 20,
            zOffset = Config.PlayerWaypointTow.ZOffset or 0.0,
            requireClear = false,
            fallbackHeading = 0.0,
        })
    else
        local fixedCoords = fixSpawnGround(vector3(waypointCoords.x, waypointCoords.y, waypointCoords.z))
        dropCoords = vector4(fixedCoords.x, fixedCoords.y, fixedCoords.z, 0.0)
    end

    if not dropCoords then return nil end

    return {
        -- x/y/z are the actual delivery validation coords. waypointX/Y keep the player's
        -- original purple map marker position so the GPS looks exactly like a player-set waypoint.
        x = dropCoords.x,
        y = dropCoords.y,
        z = dropCoords.z,
        w = dropCoords.w or 0.0,
        waypointX = waypointCoords.x,
        waypointY = waypointCoords.y,
        waypointZ = waypointCoords.z,
        label = 'Custom Tow Drop Off',
        isManual = true,
    }
end

local function setCurrentDropoffFromWaypointOrDefault()
    CurrentDropoff = getPlayerWaypointDropoff() or getDefaultDropoff()

    if CurrentDropoff.isManual then
        -- Keep the player-created waypoint. We save it for validation, but we no
        -- longer delete it at job start because the requested destination is the
        -- actual marker the player placed.
        if Config.PlayerWaypointTow.ClearAtStart == true and Config.PlayerWaypointTow.KeepPlayerCreatedWaypoint ~= true then
            clearPlayerWaypointBlip()
        end
        Notify(Lang:t('mission.player_waypoint_destination'), 'success')
    end
end

local function getActiveDropoff()
    if not CurrentDropoff then
        CurrentDropoff = getDefaultDropoff()
    end
    return CurrentDropoff
end

local function refreshDropoffFromPlayerWaypoint()
    -- Let players set/change the destination after starting the tow call.
    -- This is checked again when the vehicle is strapped down so the GPS can
    -- move to the custom waypoint instead of staying at the pickup car.
    local waypointDropoff = getPlayerWaypointDropoff()
    if waypointDropoff then
        CurrentDropoff = waypointDropoff
        Notify(Lang:t('mission.player_waypoint_destination'), 'success')
        return true
    end
    return false
end

local function syncDropoffWithServer()
    if not NpcOn or not CurrentLocation or not CurrentLocation.id or not CurrentDropoff then return end

    TriggerServerEvent('qb-tow:server:UpdateDropoff', CurrentLocation.id, {
        manual = CurrentDropoff.isManual == true,
        x = CurrentDropoff.x,
        y = CurrentDropoff.y,
        z = CurrentDropoff.z,
        w = CurrentDropoff.w or 0.0,
    })
end

local function forcePlayerWaypointToDropoff(dropoff)
    if not dropoff or not dropoff.isManual then return end
    if not Config.PlayerWaypointTow or Config.PlayerWaypointTow.SetWaypointOnPickup == false then return end

    local waypointX = dropoff.waypointX or dropoff.x
    local waypointY = dropoff.waypointY or dropoff.y

    -- Use the real player-created GTA waypoint. Do not create a fake backup blip
    -- and do not clear the player's marker first. If the player already has a
    -- marker down, keep it. If it was saved earlier and cleared/overridden by the
    -- pickup route, restore it with the native player waypoint call.
    if SetNewWaypoint then
        SetNewWaypoint(waypointX + 0.0, waypointY + 0.0)
    end

    -- Some clients keep the old pickup route for a tick after attach/strap.
    -- Re-apply ONLY the real player waypoint, not a scripted/fake blip route.
    CreateThread(function()
        local repeats = (Config.PlayerWaypointTow and Config.PlayerWaypointTow.RouteRefreshRepeats) or 12
        local delay = (Config.PlayerWaypointTow and Config.PlayerWaypointTow.RouteRefreshDelay) or 250
        for _ = 1, repeats do
            Wait(delay)
            if SetNewWaypoint then
                SetNewWaypoint(waypointX + 0.0, waypointY + 0.0)
            end
        end
    end)
end

deleteTowHookForVehicle = function(vehicle)
    if not vehicle or vehicle == 0 then return end
    local hook = TowHookObjects[vehicle]
    if hook and DoesEntityExist(hook) then
        DeleteEntity(hook)
    end
    TowHookObjects[vehicle] = nil
end

cleanupTowHooks = function()
    for vehicle, hook in pairs(TowHookObjects or {}) do
        if hook and DoesEntityExist(hook) then
            DeleteEntity(hook)
        end
        TowHookObjects[vehicle] = nil
    end
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local timeout = GetGameTimer() + 2500
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do
        Wait(10)
    end
    if not HasModelLoaded(hash) then return nil end
    return hash
end

local function createTowHookForVehicle(towVehicle, targetVehicle, towKey)
    local towCfg = getTowVehicleConfig(towKey)
    if not towCfg or towCfg.attachMode ~= 'hook' then return end
    if not Config.TowHook or Config.TowHook.Enabled == false then return end
    if targetVehicle == 0 or not DoesEntityExist(targetVehicle) then return end

    deleteTowHookForVehicle(targetVehicle)

    local hookHash = loadModel(Config.TowHook.Model or 'prop_rope_hook_01')
    if not hookHash then return end

    local coords = GetEntityCoords(targetVehicle)
    local hook = CreateObjectNoOffset(hookHash, coords.x, coords.y, coords.z, true, true, false)
    if not hook or hook == 0 then return end

    SetEntityAsMissionEntity(hook, true, true)
    local targetBone = GetEntityBoneIndexByName(targetVehicle, Config.TowHook.TargetBone or 'bodyshell')
    if targetBone == -1 then targetBone = 0 end
    local o = Config.TowHook.TargetOffset or {}
    AttachEntityToEntity(hook, targetVehicle, targetBone,
        o.x or 0.0, o.y or -2.65, o.z or 0.35,
        o.rotX or 90.0, o.rotY or 0.0, o.rotZ or 0.0,
        true, true, false, true, 0, true)
    TowHookObjects[targetVehicle] = hook
end

local function getAttachOffsetForSlot(towKey, slot)
    local offset = Config.AttachOffsets[towKey] or Config.AttachOffsets.default
    if offset and offset.slots and offset.slots[slot] then
        local slotOffset = offset.slots[slot]
        return {
            mode = offset.mode,
            bone = slotOffset.bone or offset.bone,
            x = slotOffset.x or offset.x or 0.0,
            y = slotOffset.y or offset.y or 0.0,
            z = slotOffset.z or offset.z or 0.0,
            rotX = slotOffset.rotX or offset.rotX or 0.0,
            rotY = slotOffset.rotY or offset.rotY or 0.0,
            rotZ = slotOffset.rotZ or offset.rotZ or 0.0,
        }
    end
    return offset or Config.AttachOffsets.default
end

getTowVehicle = function()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)

    if vehicle ~= 0 and isTowVehicle(vehicle) then
        return vehicle
    end

    vehicle = GetVehiclePedIsIn(ped, true)
    if vehicle ~= 0 and isTowVehicle(vehicle) then
        return vehicle
    end

    local pedCoords = GetEntityCoords(ped)
    local closest = QBCore.Functions.GetClosestVehicle(pedCoords)
    if closest and closest ~= 0 and DoesEntityExist(closest) and isTowVehicle(closest) then
        if #(pedCoords - GetEntityCoords(closest)) <= (Config.TowVehicleSearchDistance or 12.0) then
            return closest
        end
    end

    return 0
end

local function getVehicleInDirection(coordFrom, coordTo)
    local rayHandle = CastRayPointToPoint(coordFrom.x, coordFrom.y, coordFrom.z, coordTo.x, coordTo.y, coordTo.z, 10, PlayerPedId(), 0)
    local _, _, _, _, vehicle = GetRaycastResult(rayHandle)
    return vehicle
end

local function getTowTargetVehicle(towVehicle)
    local ped = PlayerPedId()
    local coordA = GetEntityCoords(ped)
    local coordB = GetOffsetFromEntityInWorldCoords(ped, 0.0, 6.0, 0.0)
    local targetVehicle = getVehicleInDirection(coordA, coordB)

    if targetVehicle ~= 0 and targetVehicle ~= towVehicle and DoesEntityExist(targetVehicle) then
        return targetVehicle
    end

    local closest = QBCore.Functions.GetClosestVehicle(coordA)
    if closest and closest ~= 0 and closest ~= towVehicle and DoesEntityExist(closest) then
        if #(coordA - GetEntityCoords(closest)) <= 8.0 then
            return closest
        end
    end

    return 0
end

local function drawDropOffMarker()
    CreateThread(function()
        while drawDropOff do
            local dropoff = getActiveDropoff()
            local markerSize = (dropoff.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.DropoffZoneSize) or (Config.DropoffDistance or 25.0)
            DrawMarker(2, dropoff.x, dropoff.y, dropoff.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, math.min(markerSize, 45.0) / 25.0, math.min(markerSize, 45.0) / 30.0, 0.25, 200, 0, 0, 222, false, false, false, true, false, false, false)
            Wait(0)
        end
    end)
end

local function createDropoffRoute()
    local dropoff = getActiveDropoff()

    safeRemoveBlip(CurrentBlip2)
    CurrentBlip2 = nil
    clearGpsRouteCache()

    if dropoff.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.UsePurplePlayerWaypoint ~= false then
        -- Manual destinations are the player's own map waypoint. No fake job blip,
        -- no substitute marker. The purple player-created marker is the destination.
        forcePlayerWaypointToDropoff(dropoff)
        drawDropOff = true
        drawDropOffMarker()
        return
    end

    CurrentBlip2 = AddBlipForCoord(dropoff.x, dropoff.y, dropoff.z)
    SetBlipColour(CurrentBlip2, (Config.JobGps and Config.JobGps.DropoffBlipColour) or 3)
    SetBlipRoute(CurrentBlip2, true)
    SetBlipRouteColour(CurrentBlip2, (Config.JobGps and Config.JobGps.DropoffRouteColour) or 3)
    applyGpsWaypointForJob(vector3(dropoff.x, dropoff.y, dropoff.z), true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(dropoff.label or 'HH Tow Drop Off')
    EndTextCommandSetBlipName(CurrentBlip2)

    drawDropOff = true
    drawDropOffMarker()
end

local function refreshDestinationRouteAfterStrap()
    if not NpcOn then return end

    -- Center strap / bed strap logic can finish through slightly different timing
    -- than the old /tow path. Always re-read the player's current waypoint at the
    -- exact moment the vehicle becomes secured, then rebuild the destination route.
    refreshDropoffFromPlayerWaypoint()
    local dropoff = getActiveDropoff()

    clearPickupRouteBlip()
    Wait(100)

    syncDropoffWithServer()
    createDropoffRoute()

    if dropoff.isManual then
        forcePlayerWaypointToDropoff(dropoff)
        Notify(Lang:t('mission.goto_custom_dropoff'), 'primary', 5000)
    else
        Notify(Lang:t('mission.goto_depot'), 'primary', 5000)
    end
end


local function externalBridgeEnabled()
    return Config.ExternalStrapBridge and Config.ExternalStrapBridge.Enabled ~= false
end

local function resolveVehicleEntity(value)
    if type(value) == 'table' then
        return resolveVehicleEntity(value.vehicle or value.veh or value.entity or value.netId or value.netid or value.networkId)
    end

    local numeric = tonumber(value)
    if not numeric then return 0 end

    if DoesEntityExist(numeric) and (not IsEntityAVehicle or IsEntityAVehicle(numeric)) then
        return numeric
    end

    if NetworkDoesNetworkIdExist(numeric) then
        local veh = NetToVeh(numeric)
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            return veh
        end
    end

    return 0
end

local function towTargetMatchesCurrentCall(vehicle)
    if not NpcOn or not CurrentLocation or not CurrentLocation.model then return false end
    if vehicle == 0 or not DoesEntityExist(vehicle) then return false end

    if Config.ExternalStrapBridge and Config.ExternalStrapBridge.AllowAnyVehicle == true then
        return true
    end

    return currentCallAllowsVehicle(vehicle)
end

local function vehicleIsAttachedToTowVehicle(vehicle, towVehicle)
    if vehicle == 0 or towVehicle == 0 then return false end
    if not DoesEntityExist(vehicle) or not DoesEntityExist(towVehicle) then return false end

    if IsEntityAttachedToEntity and IsEntityAttachedToEntity(vehicle, towVehicle) then
        return true
    end

    if GetEntityAttachedTo then
        local parent = GetEntityAttachedTo(vehicle)
        if parent and parent ~= 0 then
            if parent == towVehicle then
                return true
            end
            if IsEntityAttachedToEntity and IsEntityAttachedToEntity(parent, towVehicle) then
                return true
            end
        end
    end

    return false
end

local function vehicleLooksLoadedOnTowBed(vehicle, towVehicle)
    if not Config.ExternalStrapBridge or Config.ExternalStrapBridge.AllowBedPositionFallback ~= true then
        return false
    end

    if vehicle == 0 or towVehicle == 0 or not DoesEntityExist(vehicle) or not DoesEntityExist(towVehicle) then
        return false
    end

    -- Bed-position fallback is only for flatbed/HH trailers loading. Hook tow trucks are single-car
    -- and should not count random cars sitting behind them as bed-loaded.
    if getTowVehicleKey(towVehicle) ~= 'flatbed' then
        return false
    end

    local bed = Config.ExternalStrapBridge.BedPositionBox or {}
    local pos = GetEntityCoords(vehicle)
    local localPos = GetOffsetFromEntityGivenWorldCoords(towVehicle, pos.x, pos.y, pos.z)

    local halfWidth = tonumber(bed.HalfWidth or 2.4) or 2.4
    local minY = tonumber(bed.MinY or -5.8) or -5.8
    local maxY = tonumber(bed.MaxY or 1.2) or 1.2
    local minZ = tonumber(bed.MinZ or 0.3) or 0.3
    local maxZ = tonumber(bed.MaxZ or 3.2) or 3.2

    return math.abs(localPos.x) <= halfWidth and localPos.y >= minY and localPos.y <= maxY and localPos.z >= minZ and localPos.z <= maxZ
end

local function vehicleIsSecuredByExternalResource(vehicle, towVehicle)
    if vehicleIsAttachedToTowVehicle(vehicle, towVehicle) then
        return true
    end

    return vehicleLooksLoadedOnTowBed(vehicle, towVehicle)
end

local function markExternalVehicleAsCurrentTow(vehicle, sourceName, force)
    if not externalBridgeEnabled() then return false end
    if not NpcOn or not CurrentLocation or not CurrentLocation.id then return false end
    if vehicle == 0 or not DoesEntityExist(vehicle) then return false end
    if vehicleInEntityTable(CurrentTowVehicles, vehicle) then return false end
    if getLoadedTowCount() >= getCurrentRequiredVehicleCount() then return false end

    local towVehicle = getTowVehicle()
    if towVehicle == 0 or not DoesEntityExist(towVehicle) then return false end
    if vehicle == towVehicle then return false end

    local towKey = getTowVehicleKey(towVehicle)
    if getLoadedTowCount() >= getTowVehicleCapacityByKey(towKey) then return false end

    if not towTargetMatchesCurrentCall(vehicle) then
        return false
    end

    if not force and not vehicleIsSecuredByExternalResource(vehicle, towVehicle) then
        return false
    end

    addLoadedTowVehicle(vehicle)
    NpcVehicle = NpcVehicle or vehicle
    VehicleSpawned = true
    SetEntityAsMissionEntity(vehicle, true, true)

    local vehNetID = NetworkGetNetworkIdFromEntity(vehicle)
    TriggerServerEvent('qb-tow:server:RegisterTowVehicle', vehNetID, CurrentLocation.id)

    local loaded = getLoadedTowCount()
    local required = getCurrentRequiredVehicleCount()

    if loaded >= required then
        refreshDestinationRouteAfterStrap()
        destroyCurrentRouteZone()
        if Config.ExternalStrapBridge.NotifyDetected ~= false then
            Notify('All vehicles loaded (' .. tostring(loaded) .. '/' .. tostring(required) .. '). GPS switched to drop-off.', 'success', 4500)
        end
    else
        if Config.MultiTow == nil or Config.MultiTow.LoadedReminder ~= false then
            Notify('Vehicle loaded (' .. tostring(loaded) .. '/' .. tostring(required) .. '). Load the second crash vehicle before heading out.', 'primary', 5500)
        end
    end

    return true
end

destroyCurrentRouteZone = function()
    safeDestroy(CurrentRouteZone)
    CurrentRouteZone = nil
    if CurrentLocation and CurrentLocation.zoneCombo then
        safeDestroy(CurrentLocation.zoneCombo)
        CurrentLocation.zoneCombo = nil
    end
end

local function clearRoute(cleanVehicle)
    cleanupTowHooks()
    safeRemoveBlip(CurrentBlip)
    safeRemoveBlip(CurrentBlip2)
    CurrentBlip = nil
    CurrentBlip2 = nil
    drawDropOff = false
    destroyCurrentRouteZone()

    if cleanVehicle then
        for _, vehicle in pairs(NpcVehicles or {}) do
            if vehicle and DoesEntityExist(vehicle) and not vehicleInEntityTable(CurrentTowVehicles, vehicle) then
                DeleteVehicle(vehicle)
            end
        end
        if NpcVehicle and DoesEntityExist(NpcVehicle) and not vehicleInEntityTable(CurrentTowVehicles, NpcVehicle) then
            DeleteVehicle(NpcVehicle)
        end
    end

    VehicleSpawned = false
    NpcVehicle = nil
    NpcVehicles = {}
    CurrentTowVehicles = {}
    CurrentTow = nil
    DeliveredTowCount = 0
    CurrentLocation = {}
    CurrentDropoff = nil
    ScriptJobWaypoint = nil
end

local function CloseMenuFull()
    exports['qb-menu']:closeMenu()
end

local function OpenTowFleetMenu(backEvent)
    requestTowProfile(function(profile)
        local profileLevel = tonumber(profile.level) or 1
        local towMenu = {
            {
                header = 'HH Tow Fleet',
                txt = 'Choose what truck Start Tow Job will spawn. Current: ' .. getTowVehicleLabel(getSelectedTowVehicleKey()),
                isMenuHeader = true
            }
        }

        for _, key in ipairs(getTowVehicleOrder()) do
            local cfg = getTowVehicleConfig(key)
            if cfg then
                local locked = profileLevel < (tonumber(cfg.minLevel) or 1)
                local selected = key == SelectedTowVehicle
                local header = (selected and '✅ ' or (locked and '🔒 ' or '🚚 ')) .. tostring(cfg.label or key)
                local txt = tostring(cfg.description or '') .. ' | Unlock Lv. ' .. tostring(cfg.minLevel or 1) .. ' | Capacity: ' .. tostring(getTowVehicleCapacityByKey(key))
                if key == 'flatbed' then
                    txt = txt .. ' | Two-car capable'
                else
                    txt = txt .. ' | Single-car only'
                end
                towMenu[#towMenu + 1] = {
                    header = header,
                    txt = txt,
                    disabled = locked,
                    params = {
                        event = 'qb-tow:client:SetTowVehicle',
                        args = { vehicle = key, backEvent = backEvent or 'qb-tow:client:OpenDepotMenu' }
                    }
                }
            end
        end

        towMenu[#towMenu + 1] = {
            header = '⬅ Back',
            txt = '',
            params = { event = backEvent or 'qb-tow:client:OpenDepotMenu' }
        }

        exports['qb-menu']:openMenu(towMenu)
    end)
end

local function MenuGarage()
    OpenTowFleetMenu('qb-tow:client:Vehicle')
end

local function OpenDifficultyMenu()
    requestTowProfile(function(profile)
        local profileLevel = tonumber(profile.level) or 1
        local towMenu = {
            {
                header = 'HH Tow Difficulty',
                txt = 'Level ' .. tostring(profileLevel) .. ' | Current: ' .. ((Config.Difficulties[SelectedDifficulty] and Config.Difficulties[SelectedDifficulty].label) or SelectedDifficulty),
                isMenuHeader = true
            }
        }

        for _, key in ipairs(Config.DifficultyOrder or {}) do
            local diff = Config.Difficulties[key]
            if diff then
                local locked = profileLevel < (diff.minLevel or 1)
                local towKey = getSelectedTowVehicleKey()
                local canTruck, truckReason = towVehicleCanHandleDifficulty(towKey, diff)
                local disabled = locked or not canTruck
                local icon = locked and '🔒 ' or (canTruck and '✅ ' or '⛔ ')
                local extra = ''
                if not locked and not canTruck then extra = ' | ' .. truckReason end
                towMenu[#towMenu + 1] = {
                    header = icon .. diff.label,
                    txt = (diff.description or '') .. ' | Unlock Lv. ' .. tostring(diff.minLevel or 1) .. ' | Vehicles: ' .. tostring(diff.requiredVehicles or 1) .. extra,
                    disabled = disabled,
                    params = {
                        event = 'qb-tow:client:SetDifficulty',
                        args = { difficulty = key }
                    }
                }
            end
        end

        towMenu[#towMenu + 1] = {
            header = '⬅ Back',
            txt = '',
            params = { event = 'qb-tow:client:OpenDepotMenu' }
        }

        exports['qb-menu']:openMenu(towMenu)
    end)
end


local function formatTowDriverSeconds(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return 'soon' end
    local minutes = math.floor(seconds / 60)
    local secs = seconds % 60
    if minutes <= 0 then
        return tostring(secs) .. 's'
    end
    return tostring(minutes) .. 'm ' .. tostring(secs) .. 's'
end

local function OpenDriverMenu()
    QBCore.Functions.TriggerCallback('qb-tow:server:GetDriverProfile', function(data)
        data = data or {}
        if data.enabled == false then
            Notify('Hired drivers are disabled in config.', 'error')
            return
        end

        local active = tonumber(data.activeDrivers) or 0
        local maxSlots = tonumber(data.maxDrivers) or 0
        local interval = tonumber(data.intervalMinutes) or 20
        local estimate = data.estimate or { min = 0, max = 0 }
        local nextText = formatTowDriverSeconds(data.nextPayoutIn or 0)

        local towMenu = {
            {
                header = 'HH Hired Drivers',
                txt = 'Active: ' .. tostring(active) .. '/' .. tostring(maxSlots) .. ' | Est. $' .. tostring(estimate.min or 0) .. '-$' .. tostring(estimate.max or 0) .. ' every ' .. tostring(interval) .. ' min | Next: ' .. nextText,
                isMenuHeader = true
            }
        }

        for _, driver in ipairs(data.drivers or {}) do
            local locked = driver.locked == true
            local hired = driver.hired == true
            local slotsFull = active >= maxSlots and not hired
            local disabled = locked or hired or slotsFull
            local icon = hired and '✅ ' or (locked and '🔒 ' or (slotsFull and '⛔ ' or '💼 '))
            local status
            if hired then
                status = 'Hired | earns $' .. tostring(driver.payMin) .. '-$' .. tostring(driver.payMax) .. ' / ' .. tostring(interval) .. ' min'
            elseif locked then
                status = 'Unlocks at tow level ' .. tostring(driver.minLevel)
            elseif slotsFull then
                status = 'Driver slots full. Level up for more slots.'
            else
                status = 'Hire cost: $' .. tostring(driver.hireCost) .. ' | earns $' .. tostring(driver.payMin) .. '-$' .. tostring(driver.payMax) .. ' / ' .. tostring(interval) .. ' min'
            end

            towMenu[#towMenu + 1] = {
                header = icon .. tostring(driver.label),
                txt = status .. ' | ' .. tostring(driver.description or driver.vehicle or ''),
                disabled = disabled,
                params = {
                    event = 'qb-tow:client:HireDriver',
                    args = { driver = driver.key }
                }
            }
        end

        towMenu[#towMenu + 1] = {
            header = '⬅ Back',
            txt = '',
            params = { event = 'qb-tow:client:OpenDepotMenu' }
        }

        exports['qb-menu']:openMenu(towMenu)
    end)
end

local function OpenDepotMenu()
    if not canUseTowJob() then
        Notify(Lang:t('error.not_allowed'), 'error')
        return
    end

    requestTowProfile(function(profile)
        local npcText = NpcOn and Lang:t('menu.stop_npc') or Lang:t('menu.start_npc')
        local _, diff = getSelectedDifficultyConfig()
        local level = tonumber(profile.level) or 1
        local xp = tonumber(profile.xp) or 0
        local xpForNext = tonumber(profile.xpForNext) or 0
        local xpText = level >= (profile.maxLevel or 30) and 'MAX' or (tostring(xp) .. '/' .. tostring(xpForNext) .. ' XP')

        local towMenu = {
            {
                header = Config.Branding.MenuHeader or 'Tow Depot',
                txt = 'Level ' .. tostring(level) .. ' | ' .. xpText .. ' | Truck: ' .. getTowVehicleLabel(getSelectedTowVehicleKey()) .. ' | Call: ' .. (diff.label or SelectedDifficulty),
                isMenuHeader = true
            },
            {
                header = npcText,
                txt = 'Spawns ' .. getTowVehicleLabel(getSelectedTowVehicleKey()) .. ' if needed. Selected call: ' .. (diff.label or SelectedDifficulty),
                params = { event = 'jobs:client:ToggleNpc' }
            },
            {
                header = 'Choose Tow Truck',
                txt = 'Repo trucks first. Flatbed unlocks later and is the only two-car tow vehicle.',
                params = { event = 'qb-tow:client:OpenTowFleetMenu' }
            },
            {
                header = 'Choose Tow Difficulty',
                txt = 'Repos, roadside/mechanic work, wrecks, flatbed jobs, and level 30 recovery',
                params = { event = 'qb-tow:client:OpenDifficultyMenu' }
            },
            {
                header = 'Tow Stats',
                txt = 'Level ' .. tostring(level) .. ' | Lifetime vehicles: ' .. tostring(profile.lifetimeVehicles or 0),
                params = { event = 'qb-tow:client:ShowTowStats' }
            },
            {
                header = 'Hireable Drivers',
                txt = 'Hire drivers for passive tow income every 20 minutes',
                params = { event = 'qb-tow:client:OpenDriverMenu' }
            },
            {
                header = Lang:t('menu.collect_pay'),
                txt = 'Deposit completed tow pay to your bank',
                params = { event = 'qb-tow:client:PaySlip' }
            },
            {
                header = Lang:t('menu.close_menu'),
                txt = '',
                params = { event = 'qb-menu:client:closeMenu' }
            }
        }

        exports['qb-menu']:openMenu(towMenu)
    end)
end

local function setCurrentTowRoute(routeId, routeData)
    local spot = routeData or Config.Locations['towspots'][routeId]
    if not spot then return false end

    local diffKey, diffConfig = getSelectedDifficultyConfig()
    local towKey = getActiveOrSelectedTowVehicleKey()
    local canTruck, truckReason = towVehicleCanHandleDifficulty(towKey, diffConfig)
    if not canTruck then
        Notify(truckReason or 'Selected tow truck cannot handle this call.', 'error', 6500)
        return false
    end

    local required = tonumber(diffConfig.requiredVehicles) or 1
    if Config.MultiTow and Config.MultiTow.AllowTwoVehicleCrashTows == false and required > 1 then
        required = 1
    end

    local models = buildDifficultyModels(diffConfig, spot.model)

    local pickupCoords = getTowCallRoadCoords(spot.coords) or spot.coords

    CurrentLocation = {
        x = pickupCoords.x,
        y = pickupCoords.y,
        z = pickupCoords.z,
        w = pickupCoords.w or spot.coords.w or 0.0,
        model = models[1] or spot.model,
        models = models,
        requiredVehicles = required,
        difficulty = diffKey,
        difficultyLabel = diffConfig.label or diffKey,
        blipLabel = diffConfig.blipLabel or diffConfig.label or 'HH Tow Call',
        id = routeId,
        name = spot.name or ('towspot_' .. tostring(routeId)),
        isManual = spot.isManual == true,
    }

    CurrentTowVehicles = {}
    NpcVehicles = {}
    CurrentTow = nil
    DeliveredTowCount = 0

    local routePayload = {
        difficulty = diffKey,
        requiredVehicles = required,
        models = models,
        towVehicle = towKey,
        roadSnapped = true,
        x = CurrentLocation.x,
        y = CurrentLocation.y,
        z = CurrentLocation.z,
        w = CurrentLocation.w or 0.0,
    }

    if CurrentLocation.isManual then
        routePayload.manual = true
        routePayload.model = CurrentLocation.model
        routePayload.x = CurrentLocation.x
        routePayload.y = CurrentLocation.y
        routePayload.z = CurrentLocation.z
        routePayload.w = CurrentLocation.w
    end

    if CurrentDropoff then
        routePayload.dropoff = {
            manual = CurrentDropoff.isManual == true,
            x = CurrentDropoff.x,
            y = CurrentDropoff.y,
            z = CurrentDropoff.z,
            w = CurrentDropoff.w or 0.0,
        }
    end

    TriggerServerEvent('qb-tow:server:StartNpcTow', routeId, routePayload)
    return true
end

local function createTowCallBlip()
    CurrentBlip = AddBlipForCoord(CurrentLocation.x, CurrentLocation.y, CurrentLocation.z)
    SetBlipColour(CurrentBlip, (Config.JobGps and Config.JobGps.PickupBlipColour) or 3)
    SetBlipRoute(CurrentBlip, true)
    SetBlipRouteColour(CurrentBlip, (Config.JobGps and Config.JobGps.PickupRouteColour) or 3)
    applyGpsWaypointForJob(vector3(CurrentLocation.x, CurrentLocation.y, CurrentLocation.z), true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(CurrentLocation.blipLabel or (CurrentLocation.isManual and 'Manual HH Tow Call' or 'HH Tow Call'))
    EndTextCommandSetBlipName(CurrentBlip)
end

startNextTowCallRoute = function()
    setCurrentDropoffFromWaypointOrDefault()

    local manualRoute = getPlayerWaypointTowRoute()
    local routeId

    if manualRoute then
        routeId = manualRoute.id
        if not setCurrentTowRoute(routeId, manualRoute) then return false end
        if Config.PlayerWaypointTow.ClearAfterUse ~= false then
            clearPlayerWaypointBlip()
        end
        Notify(Lang:t('mission.player_waypoint_call'), 'success')
    else
        routeId = getRandomVehicleLocation()
        if not setCurrentTowRoute(routeId) then return false end
    end

    CreateZone('towspots', routeId)
    createTowCallBlip()

    local zoneSize = (CurrentLocation.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.ZoneSize) or 50
    local pedCoords = GetEntityCoords(PlayerPedId())
    if #(pedCoords - vector3(CurrentLocation.x, CurrentLocation.y, CurrentLocation.z)) <= zoneSize then
        TriggerEvent('qb-tow:client:SpawnNPCVehicle')
    end

    return true
end

local function startNpcTowCalls()
    clearRoute(true)

    if startNextTowCallRoute() then
        Notify(Lang:t('mission.job_started'), 'success')
    else
        Notify(Lang:t('error.failed'), 'error')
    end
end

local function requestTowTruckForJob()
    if TowTruckSpawnInProgress then
        Notify(Lang:t('error.spawn_in_progress'), 'primary')
        return
    end

    local vehicleInfo = getDefaultTowVehicle()
    if not vehicleInfo then
        Notify(Lang:t('error.invalid_vehicle'), 'error')
        return
    end

    local _, diffConfig = getSelectedDifficultyConfig()
    local canTruck, truckReason = towVehicleCanHandleDifficulty(vehicleInfo, diffConfig)
    if not canTruck then
        Notify(truckReason or 'Selected tow truck cannot handle this call.', 'error', 6500)
        return
    end

    selectedVeh = vehicleInfo
    PendingStartTowJobAfterSpawn = true
    TowTruckSpawnInProgress = true

    TriggerServerEvent('qb-tow:server:DoBail', true, vehicleInfo)
    Notify(Lang:t('mission.spawning_tow_truck'), 'primary')

    CreateThread(function()
        Wait(10000)
        if TowTruckSpawnInProgress then
            TowTruckSpawnInProgress = false
            PendingStartTowJobAfterSpawn = false
            Notify(Lang:t('error.spawn_timeout'), 'error')
        end
    end)
end

CreateZone = function(zoneType, number)
    local coords, heading, boxName, event, label, size

    if zoneType == 'main' then
        event = 'qb-tow:client:PaySlip'
        label = Lang:t('label.payslip')
        coords = vector3(Config.Locations[zoneType].coords.x, Config.Locations[zoneType].coords.y, Config.Locations[zoneType].coords.z)
        heading = Config.Locations[zoneType].coords.w
        boxName = 'hh_tow_main'
        size = 3
    elseif zoneType == 'vehicle' then
        event = 'qb-tow:client:Vehicle'
        label = Lang:t('label.vehicle')
        coords = vector3(Config.Locations[zoneType].coords.x, Config.Locations[zoneType].coords.y, Config.Locations[zoneType].coords.z)
        heading = Config.Locations[zoneType].coords.w
        boxName = 'hh_tow_vehicle'
        size = 5
    elseif zoneType == 'towspots' then
        local spot = Config.Locations[zoneType][number]

        if CurrentLocation and CurrentLocation.id == number then
            spot = {
                name = CurrentLocation.name or ('towspot_' .. tostring(number)),
                coords = vector4(CurrentLocation.x, CurrentLocation.y, CurrentLocation.z, CurrentLocation.w or 0.0),
            }
        end

        if not spot then return end

        event = 'qb-tow:client:SpawnNPCVehicle'
        label = Lang:t('label.npcz')
        coords = vector3(spot.coords.x, spot.coords.y, spot.coords.z)
        heading = spot.coords.w or 0.0
        boxName = spot.name or ('towspot_' .. tostring(number))
        size = (CurrentLocation and CurrentLocation.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.ZoneSize) or 50
    end

    if not coords then return end

    local zone = BoxZone:Create(coords, size, size, {
        minZ = coords.z - 5.0,
        maxZ = coords.z + 5.0,
        name = boxName,
        debugPoly = false,
        heading = heading,
    })

    local zoneCombo = ComboZone:Create({ zone }, { name = boxName, debugPoly = false })
    zoneCombo:onPlayerInOut(function(isPointInside)
        if not isPointInside or not canUseTowJob() then return end

        if zoneType == 'main' then
            TriggerEvent('qb-tow:client:PaySlip')
        elseif zoneType == 'vehicle' then
            TriggerEvent('qb-tow:client:Vehicle')
        elseif zoneType == 'towspots' then
            TriggerEvent('qb-tow:client:SpawnNPCVehicle')
        end
    end)

    if zoneType ~= 'towspots' then
        CreatedZones[#CreatedZones + 1] = zoneCombo
    end

    if zoneType == 'vehicle' then
        local zoneMark = BoxZone:Create(coords, 20, 20, {
            minZ = coords.z - 5.0,
            maxZ = coords.z + 5.0,
            name = boxName .. '_marker',
            debugPoly = false,
            heading = heading,
        })

        local zoneComboV = ComboZone:Create({ zoneMark }, { name = boxName .. '_marker', debugPoly = false })
        zoneComboV:onPlayerInOut(function(isPointInside)
            TriggerEvent('qb-tow:client:ShowMarker', isPointInside)
        end)
        CreatedZones[#CreatedZones + 1] = zoneComboV
    elseif zoneType == 'towspots' then
        CurrentRouteZone = zoneCombo
        CurrentLocation.zoneCombo = zoneCombo
    end
end

local function createDepotPed()
    if not Config.DepotPed.enabled or DepotPed then return end

    local model = joaat(Config.DepotPed.model)
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(10)
    end

    local coords = Config.DepotPed.coords
    DepotPed = CreatePed(0, model, coords.x, coords.y, coords.z - 1.0, coords.w, false, false)
    SetEntityAsMissionEntity(DepotPed, true, true)
    SetBlockingOfNonTemporaryEvents(DepotPed, true)
    SetEntityInvincible(DepotPed, true)
    FreezeEntityPosition(DepotPed, true)

    if Config.DepotPed.scenario and Config.DepotPed.scenario ~= '' then
        TaskStartScenarioInPlace(DepotPed, Config.DepotPed.scenario, 0, true)
    end

    if Config.UseTarget and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddTargetEntity(DepotPed, {
            options = {
                {
                    icon = 'fas fa-map-marker-alt',
                    label = Lang:t('menu.start_stop_npc'),
                    action = function()
                        TriggerEvent('jobs:client:ToggleNpc')
                    end,
                    canInteract = function()
                        return canUseTowJob()
                    end,
                },
                {
                    icon = 'fas fa-dollar-sign',
                    label = Lang:t('menu.collect_pay'),
                    action = function()
                        TriggerEvent('qb-tow:client:PaySlip')
                    end,
                    canInteract = function()
                        return canUseTowJob()
                    end,
                },
            },
            distance = Config.DepotPed.distance or 2.5
        })
        TargetAdded = true
    end

    SetModelAsNoLongerNeeded(model)
end

local function CreateElements()
    if elementsCreated or not canUseTowJob() then return end
    elementsCreated = true

    local TowBlip = addTrackedBlip(AddBlipForCoord(Config.Locations['main'].coords.x, Config.Locations['main'].coords.y, Config.Locations['main'].coords.z))
    SetBlipSprite(TowBlip, 477)
    SetBlipDisplay(TowBlip, 4)
    SetBlipScale(TowBlip, 0.6)
    SetBlipAsShortRange(TowBlip, true)
    SetBlipColour(TowBlip, 15)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(Config.Locations['main'].label)
    EndTextCommandSetBlipName(TowBlip)

    local TowVehBlip = addTrackedBlip(AddBlipForCoord(Config.Locations['vehicle'].coords.x, Config.Locations['vehicle'].coords.y, Config.Locations['vehicle'].coords.z))
    SetBlipSprite(TowVehBlip, 326)
    SetBlipDisplay(TowVehBlip, 4)
    SetBlipScale(TowVehBlip, 0.6)
    SetBlipAsShortRange(TowVehBlip, true)
    SetBlipColour(TowVehBlip, 15)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(Config.Locations['vehicle'].label)
    EndTextCommandSetBlipName(TowVehBlip)

    if Config.DisableAutoPayZone ~= true then
        CreateZone('main')
    end
    CreateZone('vehicle')
    createDepotPed()
end

local function CleanupAll()
    cleanupTowHooks()
    safeRemoveBlip(CurrentBlip)
    safeRemoveBlip(CurrentBlip2)
    CurrentBlip = nil
    CurrentBlip2 = nil

    for _, blip in pairs(CreatedBlips) do
        safeRemoveBlip(blip)
    end
    CreatedBlips = {}

    for _, zone in pairs(CreatedZones) do
        safeDestroy(zone)
    end
    CreatedZones = {}
    destroyCurrentRouteZone()

    if TargetAdded and DepotPed and DoesEntityExist(DepotPed) and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:RemoveTargetEntity(DepotPed, { Lang:t('menu.start_stop_npc'), Lang:t('menu.collect_pay') })
    end
    TargetAdded = false

    if DepotPed and DoesEntityExist(DepotPed) then
        DeletePed(DepotPed)
    end
    DepotPed = nil

    for _, vehicle in pairs(CurrentTowVehicles or {}) do
        if vehicle and DoesEntityExist(vehicle) then
            DetachEntity(vehicle, true, true)
            FreezeEntityPosition(vehicle, false)
        end
    end

    for _, vehicle in pairs(NpcVehicles or {}) do
        if vehicle and DoesEntityExist(vehicle) and not vehicleInEntityTable(CurrentTowVehicles, vehicle) then
            DeleteVehicle(vehicle)
        end
    end

    if NpcVehicle and DoesEntityExist(NpcVehicle) and not vehicleInEntityTable(CurrentTowVehicles, NpcVehicle) then
        DeleteVehicle(NpcVehicle)
    end

    TriggerServerEvent('qb-tow:server:CancelNpcTow')

    JobsDone = 0
    NpcOn = false
    CurrentLocation = {}
    CurrentDropoff = nil
    VehicleSpawned = false
    NpcVehicle = nil
    CurrentTow = nil
    CurrentTowVehicles = {}
    NpcVehicles = {}
    DeliveredTowCount = 0
    drawDropOff = false
    showMarker = false
    elementsCreated = false
end

local function applyAccessState()
    if canUseTowJob() then
        CreateElements()
    else
        CleanupAll()
    end
end

local function deliverVehicle(vehicle)
    if not CurrentLocation or not CurrentLocation.id or vehicle == 0 or not DoesEntityExist(vehicle) then return end

    local vehNetID = NetworkGetNetworkIdFromEntity(vehicle)
    TriggerServerEvent('qb-tow:server:CompleteTow', vehNetID, CurrentLocation.id)

    deleteTowHookForVehicle(vehicle)
    DeleteVehicle(vehicle)
    removeLoadedTowVehicle(vehicle)
    DeliveredTowCount = DeliveredTowCount + 1

    local required = getCurrentRequiredVehicleCount()
    local remaining = required - DeliveredTowCount

    if remaining > 0 then
        Notify('Vehicle delivered. ' .. tostring(remaining) .. ' more crash vehicle(s) to drop off.', 'primary', 5000)
        createDropoffRoute()
        return
    end

    safeRemoveBlip(CurrentBlip2)
    CurrentBlip2 = nil
    JobsDone = JobsDone + required
    VehicleSpawned = false
    NpcVehicle = nil
    NpcVehicles = {}
    CurrentTow = nil
    CurrentTowVehicles = {}
    DeliveredTowCount = 0
    drawDropOff = false

    if CurrentDropoff and CurrentDropoff.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.ClearAfterUse ~= false then
        clearPlayerWaypointBlip()
    end
    CurrentDropoff = nil
    ScriptJobWaypoint = nil

    Notify(Lang:t('mission.delivered_vehicle'), 'success')
    Notify(Lang:t('mission.get_new_vehicle'), 'primary')

    startNextTowCallRoute()
end

CreateThread(function()
    while true do
        if externalBridgeEnabled() and NpcOn and getLoadedTowCount() < getCurrentRequiredVehicleCount() and CurrentLocation and CurrentLocation.id then
            local towVehicle = getTowVehicle()
            if towVehicle ~= 0 and DoesEntityExist(towVehicle) and GetGamePool then
                local towCoords = GetEntityCoords(towVehicle)
                local radius = (Config.ExternalStrapBridge and Config.ExternalStrapBridge.ScanRadius) or 18.0

                for _, vehicle in pairs(GetGamePool('CVehicle')) do
                    if vehicle ~= towVehicle and DoesEntityExist(vehicle) and #(GetEntityCoords(vehicle) - towCoords) <= radius then
                        if markExternalVehicleAsCurrentTow(vehicle, 'scan', false) then
                            break
                        end
                    end
                end
            end

            Wait((Config.ExternalStrapBridge and Config.ExternalStrapBridge.ScanInterval) or 750)
        else
            Wait(1000)
        end
    end
end)

CreateThread(function()
    while true do
        if externalBridgeEnabled() and NpcOn and getLoadedTowCount() > 0 then
            local towVehicle = getTowVehicle()
            local dropoff = getActiveDropoff()
            local dropoffDistance = (dropoff.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.DropoffZoneSize) or (Config.DropoffDistance or 25.0)

            for i = #CurrentTowVehicles, 1, -1 do
                local vehicle = CurrentTowVehicles[i]
                if vehicle and DoesEntityExist(vehicle) then
                    local stillSecured = false
                    if towVehicle ~= 0 and DoesEntityExist(towVehicle) then
                        stillSecured = vehicleIsSecuredByExternalResource(vehicle, towVehicle)
                    end

                    if not stillSecured then
                        local targetPos = GetEntityCoords(vehicle)
                        if #(targetPos - vector3(dropoff.x, dropoff.y, dropoff.z)) < dropoffDistance then
                            deliverVehicle(vehicle)
                        end
                    end
                else
                    table.remove(CurrentTowVehicles, i)
                end
            end

            Wait((Config.ExternalStrapBridge and Config.ExternalStrapBridge.UnstrapScanInterval) or 1000)
        else
            Wait(1000)
        end
    end
end)

RegisterNetEvent('qb-tow:client:SpawnVehicle', function(serverVehicleInfo)
    local vehicleInfo = serverVehicleInfo or selectedVeh or getDefaultTowVehicle()
    if not vehicleInfo or not Config.Vehicles[vehicleInfo] then
        TowTruckSpawnInProgress = false
        PendingStartTowJobAfterSpawn = false
        Notify(Lang:t('error.invalid_vehicle'), 'error')
        return
    end

    local spawnCoords = getNearestRoadSpawnCoords()

    QBCore.Functions.TriggerCallback('QBCore:Server:SpawnVehicle', function(netId)
        TowTruckSpawnInProgress = false

        local veh = NetToVeh(netId)
        if not veh or veh == 0 then
            PendingStartTowJobAfterSpawn = false
            Notify(Lang:t('error.spawn_failed'), 'error')
            return
        end

        SetVehicleNumberPlateText(veh, 'HHTW' .. tostring(math.random(1000, 9999)))
        SetEntityHeading(veh, spawnCoords.w)
        SetVehicleOnGroundProperly(veh)
        if GetResourceState('LegacyFuel') == 'started' then
            exports['LegacyFuel']:SetFuel(veh, 100.0)
        end
        SetVehicleFuelLevel(veh, 100.0)
        SetEntityAsMissionEntity(veh, true, true)
        CloseMenuFull()
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
        TriggerEvent('vehiclekeys:client:SetOwner', QBCore.Functions.GetPlate(veh))
        SetVehicleEngineOn(veh, true, true)
        for i = 1, 9, 1 do
            SetVehicleExtra(veh, i, 0)
        end

        Notify(Lang:t('mission.tow_truck_ready'), 'success')

        if PendingStartTowJobAfterSpawn then
            PendingStartTowJobAfterSpawn = false
            if not NpcOn then
                NpcOn = true
                startNpcTowCalls()
            end
        end
    end, vehicleInfo, spawnCoords, false)
end)

RegisterNetEvent('qb-tow:client:SpawnVehicleDenied', function()
    TowTruckSpawnInProgress = false
    PendingStartTowJobAfterSpawn = false
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerJob = QBCore.Functions.GetPlayerData().job or {}
    requestTowProfile()
    applyAccessState()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerJob = JobInfo or {}
    applyAccessState()
end)

RegisterNetEvent('jobs:client:ToggleNpc', function()
    if not canUseTowJob() then
        Notify(Lang:t('error.not_allowed'), 'error')
        return
    end

    if hasLoadedTow() then
        Notify(Lang:t('error.finish_work'), 'error')
        return
    end

    if NpcOn then
        NpcOn = false
        clearRoute(true)
        TriggerServerEvent('qb-tow:server:CancelNpcTow')
        Notify(Lang:t('mission.job_stopped'), 'primary')
        return
    end

    local existingTowVehicle = getTowVehicle()
    if Config.AutoSpawnTruckOnNpcStart ~= false and existingTowVehicle == 0 then
        requestTowTruckForJob()
        return
    end

    local _, diffConfig = getSelectedDifficultyConfig()
    local towKey = existingTowVehicle ~= 0 and getTowVehicleKey(existingTowVehicle) or getDefaultTowVehicle()
    local canTruck, truckReason = towVehicleCanHandleDifficulty(towKey, diffConfig)
    if not canTruck then
        Notify(truckReason or 'Selected tow truck cannot handle this call.', 'error', 6500)
        return
    end

    NpcOn = true
    startNpcTowCalls()
end)

RegisterNetEvent('qb-tow:client:TowVehicle', function()
    if not canUseTowJob() then
        Notify(Lang:t('error.not_allowed'), 'error')
        return
    end

    local vehicle = getTowVehicle()
    if vehicle == 0 or not isTowVehicle(vehicle) then
        Notify(Lang:t('error.not_towing_vehicle'), 'error')
        return
    end

    if not hasLoadedTow() or (NpcOn and getLoadedTowCount() < getCurrentRequiredVehicleCount()) then
        local targetVehicle = getTowTargetVehicle(vehicle)
        if targetVehicle == 0 or not DoesEntityExist(targetVehicle) then
            Notify(Lang:t('error.no_vehicle_found'), 'error')
            return
        end

        if NpcOn and CurrentLocation and CurrentLocation.model then
            if not currentCallAllowsVehicle(targetVehicle) then
                Notify(Lang:t('error.vehicle_not_correct'), 'error')
                return
            end
        end

        if IsPedInAnyVehicle(PlayerPedId()) then
            Notify(Lang:t('error.exit_vehicle_first'), 'error')
            return
        end

        if vehicle == targetVehicle then return end

        local towPos = GetEntityCoords(vehicle)
        local targetPos = GetEntityCoords(targetVehicle)
        if #(towPos - targetPos) > (Config.TowAttachDistance or 11.0) then
            Notify(Lang:t('error.too_far_away'), 'error')
            return
        end

        local _, diffConfig = getDifficultyConfig(CurrentLocation.difficulty)
        local towKey = getTowVehicleKey(vehicle) or 'default'
        local capacity = getTowVehicleCapacityByKey(towKey)
        if getLoadedTowCount() >= capacity then
            Notify('This tow vehicle is already at capacity. Only the flatbed can tow two cars.', 'error', 6500)
            return
        end
        if (tonumber(CurrentLocation.requiredVehicles) or 1) > capacity then
            Notify('This call needs the flatbed. Hook trucks are single-car only.', 'error', 6500)
            return
        end
        local progressLabel = (diffConfig and diffConfig.prepWorkLabel) or Lang:t('mission.towing_vehicle')
        local progressTime = (diffConfig and tonumber(diffConfig.prepWorkTime)) or 5000

        QBCore.Functions.Progressbar('towing_vehicle', progressLabel, progressTime, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, {
            animDict = 'mini@repair',
            anim = 'fixing_a_ped',
            flags = 16,
        }, {}, {}, function()
            StopAnimTask(PlayerPedId(), 'mini@repair', 'fixing_a_ped', 1.0)

            local attachSlot = getLoadedTowCount() + 1
            local offset = getAttachOffsetForSlot(towKey, attachSlot)
            local boneIndex = GetEntityBoneIndexByName(vehicle, offset.bone or 'bodyshell')
            if boneIndex == -1 then boneIndex = 0 end

            AttachEntityToEntity(targetVehicle, vehicle, boneIndex, offset.x, offset.y, offset.z, offset.rotX, offset.rotY, offset.rotZ, true, true, false, true, 0, true)
            FreezeEntityPosition(targetVehicle, true)
            addLoadedTowVehicle(targetVehicle)
            createTowHookForVehicle(vehicle, targetVehicle, towKey)

            if NpcOn then
                local vehNetID = NetworkGetNetworkIdFromEntity(targetVehicle)
                TriggerServerEvent('qb-tow:server:RegisterTowVehicle', vehNetID, CurrentLocation.id)

                if getLoadedTowCount() >= getCurrentRequiredVehicleCount() then
                    refreshDestinationRouteAfterStrap()
                    destroyCurrentRouteZone()
                else
                    Notify('Vehicle hooked (' .. towProgressText() .. '). Hook/load the second crash vehicle.', 'primary', 5000)
                end
            end

            Notify(Lang:t('mission.vehicle_towed'), 'success')
        end, function()
            StopAnimTask(PlayerPedId(), 'mini@repair', 'fixing_a_ped', 1.0)
            Notify(Lang:t('error.failed'), 'error')
        end)
    else
        QBCore.Functions.Progressbar('untowing_vehicle', Lang:t('mission.untowing_vehicle'), 5000, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, {
            animDict = 'mini@repair',
            anim = 'fixing_a_ped',
            flags = 16,
        }, {}, {}, function()
            StopAnimTask(PlayerPedId(), 'mini@repair', 'fixing_a_ped', 1.0)
            FreezeEntityPosition(CurrentTow, false)
            deleteTowHookForVehicle(CurrentTow)
            Wait(250)

            local unload = Config.UnloadOffset or { boneIndex = 20, x = 0.0, y = -15.0, z = 1.0, rotX = 0.0, rotY = 0.0, rotZ = 0.0 }
            AttachEntityToEntity(CurrentTow, vehicle, unload.boneIndex or 20, unload.x, unload.y, unload.z, unload.rotX, unload.rotY, unload.rotZ, false, false, false, false, unload.boneIndex or 20, true)
            DetachEntity(CurrentTow, true, true)

            if NpcOn then
                local targetPos = GetEntityCoords(CurrentTow)
                local dropoff = getActiveDropoff()
                local dropoffDistance = (dropoff.isManual and Config.PlayerWaypointTow and Config.PlayerWaypointTow.DropoffZoneSize) or (Config.DropoffDistance or 25.0)
                if #(targetPos - vector3(dropoff.x, dropoff.y, dropoff.z)) < dropoffDistance then
                    deliverVehicle(CurrentTow)
                else
                    Notify(Lang:t('error.not_at_dropoff'), 'error')
                    removeLoadedTowVehicle(CurrentTow)
                end
            else
                removeLoadedTowVehicle(CurrentTow)
            end

            safeRemoveBlip(CurrentBlip2)
            CurrentBlip2 = nil
            drawDropOff = false
            Notify(Lang:t('mission.vehicle_takenoff'), 'success')
        end, function()
            StopAnimTask(PlayerPedId(), 'mini@repair', 'fixing_a_ped', 1.0)
            Notify(Lang:t('error.failed'), 'error')
        end)
    end
end)

RegisterNetEvent('qb-tow:client:ForceDropoffWaypoint', function()
    refreshDestinationRouteAfterStrap()
end)

RegisterNetEvent('qb-tow:client:CenterStrapWaypointFix', function()
    refreshDestinationRouteAfterStrap()
end)

RegisterNetEvent('hh-tow:client:CenterStrapWaypointFix', function()
    refreshDestinationRouteAfterStrap()
end)


-- Bridge events for external trailer/strap resources. HH trailers can call any one of these
-- after it straps a vehicle onto the flatbed:
-- TriggerEvent('qb-tow:client:ExternalVehicleStrapped', strappedVehicle)
-- TriggerEvent('qb-tow:client:ExternalVehicleStrapped', NetworkGetNetworkIdFromEntity(strappedVehicle))
RegisterNetEvent('qb-tow:client:ExternalVehicleStrapped', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    markExternalVehicleAsCurrentTow(veh, 'qb-tow-event', true)
end)

RegisterNetEvent('hh-tow:client:ExternalVehicleStrapped', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    markExternalVehicleAsCurrentTow(veh, 'hh-tow-event', true)
end)

RegisterNetEvent('hh_trailers:client:VehicleStrapped', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    markExternalVehicleAsCurrentTow(veh, 'hh-trailers-event', true)
end)

RegisterNetEvent('hh_trailers:client:StrappedVehicle', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    markExternalVehicleAsCurrentTow(veh, 'hh-trailers-event', true)
end)

RegisterNetEvent('hh-trailers:client:VehicleStrapped', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    markExternalVehicleAsCurrentTow(veh, 'hh-trailers-event', true)
end)


-- Manual safety net: if HH trailers uses a strap path we cannot hear, this command forces
-- qb-towjob to treat the active tow-call vehicle on/attached to the flatbed as loaded and
-- switches GPS to the player's created waypoint.
RegisterCommand('hhtowdest', function()
    if not NpcOn then
        Notify('Start a tow job first.', 'error')
        return
    end

    if CurrentTow and DoesEntityExist(CurrentTow) and getLoadedTowCount() >= getCurrentRequiredVehicleCount() then
        refreshDestinationRouteAfterStrap()
        Notify('Destination waypoint refreshed.', 'success')
        return
    end

    local towVehicle = getTowVehicle()
    if towVehicle == 0 or not DoesEntityExist(towVehicle) then
        Notify('No tow truck found nearby.', 'error')
        return
    end

    local towCoords = GetEntityCoords(towVehicle)
    local radius = (Config.ExternalStrapBridge and Config.ExternalStrapBridge.ScanRadius) or 18.0
    local found = false

    if GetGamePool then
        for _, vehicle in pairs(GetGamePool('CVehicle')) do
            if vehicle ~= towVehicle and DoesEntityExist(vehicle) and #(GetEntityCoords(vehicle) - towCoords) <= radius then
                if towTargetMatchesCurrentCall(vehicle) and (vehicleIsSecuredByExternalResource(vehicle, towVehicle) or #(GetEntityCoords(vehicle) - towCoords) <= 8.0) then
                    found = markExternalVehicleAsCurrentTow(vehicle, 'manual-command', true)
                    if found then break end
                end
            end
        end
    end

    if not found then
        refreshDestinationRouteAfterStrap()
        Notify('Waypoint refreshed, but no strapped tow-call vehicle was detected yet.', 'primary', 5000)
    end
end, false)

RegisterCommand('hhtowdrivers', function()
    OpenDriverMenu()
end, false)

exports('ExternalVehicleStrapped', function(vehicleOrNetId)
    local veh = resolveVehicleEntity(vehicleOrNetId)
    return markExternalVehicleAsCurrentTow(veh, 'client-export', true)
end)

exports('RefreshTowDestinationWaypoint', function()
    refreshDestinationRouteAfterStrap()
end)


RegisterNetEvent('qb-tow:client:OpenDepotMenu', function()
    OpenDepotMenu()
end)

RegisterNetEvent('qb-tow:client:OpenDifficultyMenu', function()
    OpenDifficultyMenu()
end)

RegisterNetEvent('qb-tow:client:OpenTowFleetMenu', function()
    OpenTowFleetMenu('qb-tow:client:OpenDepotMenu')
end)

RegisterNetEvent('qb-tow:client:SetTowVehicle', function(data)
    local key = data and data.vehicle
    if not key or not Config.Vehicles[key] then
        Notify(Lang:t('error.invalid_vehicle'), 'error')
        return
    end
    if not isTowVehicleUnlocked(key, playerLevel()) then
        local cfg = getTowVehicleConfig(key)
        Notify((cfg and cfg.label or key) .. ' unlocks at tow level ' .. tostring((cfg and cfg.minLevel) or 1) .. '.', 'error')
        return
    end
    SelectedTowVehicle = key
    selectedVeh = key
    Notify('Selected tow vehicle: ' .. getTowVehicleLabel(key), 'success')
    if data and data.backEvent then
        TriggerEvent(data.backEvent)
    else
        OpenDepotMenu()
    end
end)

RegisterNetEvent('qb-tow:client:OpenDriverMenu', function()
    OpenDriverMenu()
end)

RegisterNetEvent('qb-tow:client:RefreshDriverMenu', function()
    Wait(300)
    OpenDriverMenu()
end)

RegisterNetEvent('qb-tow:client:HireDriver', function(data)
    local key = data and data.driver
    if not key then return end
    TriggerServerEvent('qb-tow:server:HireDriver', key)
end)

RegisterNetEvent('qb-tow:client:SetDifficulty', function(data)
    local key = data and data.difficulty
    if not key or not Config.Difficulties or not Config.Difficulties[key] then
        Notify('Invalid tow difficulty.', 'error')
        return
    end

    requestTowProfile(function(profile)
        local diff = Config.Difficulties[key]
        if (tonumber(profile.level) or 1) < (diff.minLevel or 1) then
            Notify('This difficulty unlocks at tow level ' .. tostring(diff.minLevel or 1) .. '.', 'error')
            return
        end

        local canTruck, truckReason = towVehicleCanHandleDifficulty(getSelectedTowVehicleKey(), diff)
        if not canTruck then
            Notify(truckReason or 'Selected tow truck cannot handle this call.', 'error', 6500)
            return
        end

        SelectedDifficulty = key
        Notify('Tow difficulty set to ' .. (diff.label or key) .. '.', 'success')
        OpenDepotMenu()
    end)
end)

RegisterNetEvent('qb-tow:client:ShowTowStats', function()
    requestTowProfile(function(profile)
        local level = tonumber(profile.level) or 1
        local xp = tonumber(profile.xp) or 0
        local xpForNext = tonumber(profile.xpForNext) or 0
        local maxLevel = tonumber(profile.maxLevel) or 30
        local xpText = level >= maxLevel and 'MAX LEVEL' or (tostring(xp) .. '/' .. tostring(xpForNext) .. ' XP')
        Notify('Tow Level ' .. tostring(level) .. ' | ' .. xpText .. ' | Lifetime vehicles: ' .. tostring(profile.lifetimeVehicles or 0), 'primary', 8000)
    end)
end)

RegisterNetEvent('qb-tow:client:TowProfileUpdated', function(profile)
    if profile then
        local oldLevel = tonumber(TowProfile.level) or 1
        TowProfile = profile
        local newLevel = tonumber(TowProfile.level) or oldLevel
        if newLevel > oldLevel then
            Notify('Tow level up! You are now level ' .. tostring(newLevel) .. '.', 'success', 8000)
        end
    end
end)

RegisterNetEvent('qb-tow:client:TakeOutVehicle', function(data)
    if not canUseTowJob() then
        Notify(Lang:t('error.not_allowed'), 'error')
        return
    end

    local coords = Config.Locations['vehicle'].coords
    local garageCoords = vector3(coords.x, coords.y, coords.z)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)

    if #(pos - garageCoords) <= 12.0 then
        local vehicleInfo = data.vehicle
        if not Config.Vehicles[vehicleInfo] then
            Notify(Lang:t('error.invalid_vehicle'), 'error')
            return
        end
        if not isTowVehicleUnlocked(vehicleInfo, playerLevel()) then
            local cfg = getTowVehicleConfig(vehicleInfo)
            Notify((cfg and cfg.label or vehicleInfo) .. ' unlocks at tow level ' .. tostring((cfg and cfg.minLevel) or 1) .. '.', 'error')
            return
        end
        selectedVeh = vehicleInfo
        SelectedTowVehicle = vehicleInfo
        TriggerServerEvent('qb-tow:server:DoBail', true, vehicleInfo)
    else
        Notify(Lang:t('error.too_far_away'), 'error')
    end
end)

RegisterNetEvent('qb-tow:client:Vehicle', function()
    if not canUseTowJob() then
        Notify(Lang:t('error.not_allowed'), 'error')
        return
    end

    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if not CurrentTow then
        if vehicle and vehicle ~= 0 and isTowVehicle(vehicle) then
            DeleteVehicle(vehicle)
            TriggerServerEvent('qb-tow:server:DoBail', false)
        else
            MenuGarage()
        end
    else
        Notify(Lang:t('error.finish_work'), 'error')
    end
end)

RegisterNetEvent('qb-tow:client:PaySlip', function()
    TriggerServerEvent('qb-tow:server:CollectPay')

    if JobsDone > 0 then
        JobsDone = 0
        NpcOn = false
        clearRoute(false)
    end
end)

RegisterNetEvent('qb-tow:client:SpawnNPCVehicle', function()
    if not NpcOn or not CurrentLocation.model then return end
    if VehicleSpawned then return end

    VehicleSpawned = true
    NpcVehicles = {}

    local required = getCurrentRequiredVehicleCount()
    local models = CurrentLocation.models or { CurrentLocation.model }

    for i = 1, required do
        local spawnCoords = getCrashSpawnCoords(i)
        local model = models[i] or models[1] or CurrentLocation.model

        QBCore.Functions.TriggerCallback('QBCore:Server:SpawnVehicle', function(netId)
            local veh = NetToVeh(netId)
            if not veh or veh == 0 then return end

            SetEntityHeading(veh, spawnCoords.w)
            if GetResourceState('LegacyFuel') == 'started' then
                exports['LegacyFuel']:SetFuel(veh, 0.0)
            end
            SetVehicleFuelLevel(veh, 0.0)
            SetEntityAsMissionEntity(veh, true, true)
            applyTowCallVehicleDamage(veh)
            NpcVehicles[#NpcVehicles + 1] = veh
            NpcVehicle = NpcVehicle or veh
        end, model, spawnCoords, false)
    end

    if required > 1 then
        Notify('Two-car crash scene found. Load both vehicles before going to the drop-off.', 'primary', 6500)
    end
end)

RegisterNetEvent('qb-tow:client:ShowMarker', function(active)
    showMarker = active and canUseTowJob()
end)

CreateThread(function()
    while true do
        if showMarker then
            DrawMarker(2, Config.Locations['vehicle'].coords.x, Config.Locations['vehicle'].coords.y, Config.Locations['vehicle'].coords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.2, 0.15, 200, 0, 0, 222, false, false, false, true, false, false, false)
            Wait(0)
        else
            Wait(1000)
        end
    end
end)

CreateThread(function()
    while true do
        if Config.DepotPed.enabled and Config.DepotPed.fallbackKey and DepotPed and DoesEntityExist(DepotPed) and (not Config.UseTarget or GetResourceState('qb-target') ~= 'started') and canUseTowJob() then
            local pedCoords = GetEntityCoords(PlayerPedId())
            local depotCoords = vector3(Config.DepotPed.coords.x, Config.DepotPed.coords.y, Config.DepotPed.coords.z)
            local dist = #(pedCoords - depotCoords)
            if dist <= (Config.DepotPed.distance or 2.5) then
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName('[E] ' .. (Config.Branding.MenuHeader or 'Tow Depot'))
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) then
                    OpenDepotMenu()
                end
                Wait(0)
            else
                Wait(500)
            end
        else
            Wait(1000)
        end
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    Wait(1000)
    PlayerJob = (QBCore.Functions.GetPlayerData() or {}).job or {}
    requestTowProfile()
    applyAccessState()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    CleanupAll()
end)
