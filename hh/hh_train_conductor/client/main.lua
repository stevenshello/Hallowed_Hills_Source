local QBCore = exports['qb-core']:GetCoreObject()

local dispatcherPed = nil
local dispatcherBlip = nil
local activeTrainBlip = nil
local activeTrainBlipHidden = false
local activeTrain = nil
local activeRouteId = nil
local activeToken = nil
local currentStopIndex = 1
local currentStopBlip = nil
local routeFinished = false
local servicingStop = false
local profile = { xp = 0, level = 1 }

-- Drivable train state
local manualSpeed = 0.0
local cruiseEnabled = false
local cruiseTargetSpeed = 0.0
local reverseMode = false
local lastCabWarp = 0
local lastAutoStopNotice = 0
local putPlayerInTrainCab = nil
local departureSlowUntil = 0
local departureStopCoords = nil

-- Passenger seat state
local activeJobTrains = {}
local passengerState = {
    active = false,
    owner = nil,
    token = nil,
    netId = nil,
    seatIndex = nil
}

-- Runtime seat tuning only affects this client until the resource restarts.
-- Use /trainseatnudge to test a location, then paste the printed line into config.lua.
local passengerSeatRuntimeOverrides = {}
local showConductorLevel = nil

local function notify(msg, msgType, length)
    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(msg, msgType or 'primary', length or 5000)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(msg)
        EndTextCommandThefeedPostTicker(false, false)
    end
end

local function clamp(value, minValue, maxValue)
    value = tonumber(value) or 0.0
    minValue = tonumber(minValue) or 0.0
    maxValue = tonumber(maxValue) or value
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function loadModel(model, timeout)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then
        return false, hash
    end

    RequestModel(hash)
    local expire = GetGameTimer() + (timeout or 8000)
    while not HasModelLoaded(hash) do
        Wait(25)
        if GetGameTimer() > expire then
            return false, hash
        end
    end
    return true, hash
end


local function loadAnimDict(dict, timeout)
    if not dict or dict == '' then return false end

    RequestAnimDict(dict)
    local expire = GetGameTimer() + (timeout or 5000)
    while not HasAnimDictLoaded(dict) do
        Wait(25)
        if GetGameTimer() > expire then
            return false
        end
    end

    return true
end

local function loadTrainModels()
    local requested = {}
    local requiredOk = true

    local function requestTrainModel(model, timeout, required, label)
        if model == nil then return true end

        local hash = type(model) == 'number' and model or joaat(model)
        if requested[hash] then return true end
        requested[hash] = true

        local ok = loadModel(hash, timeout or 10000)
        if not ok then
            local msg = ('^3[hh_train]^7 train model/carriage failed to preload: %s hash=%s'):format(label or tostring(model), tostring(hash))
            print(msg)
            if required then
                requiredOk = false
            end
            return false
        end

        return true
    end

    for _, model in ipairs(Config.TrainModels or {}) do
        requestTrainModel(model, 10000, false, tostring(model))
    end

    for _, hash in ipairs(Config.ExtraTrainCarriageHashes or {}) do
        requestTrainModel(hash, 10000, false, 'extra carriage')
    end

    for _, hash in ipairs(Config.RequiredLongMetroCarriageHashes or {}) do
        requestTrainModel(hash, 12000, true, 'required long-metro carriage')
    end

    return requiredOk
end

local function draw3DText(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(1)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function drawHelpText(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function getStopServiceCoords(stop)
    if not stop then return nil end
    -- coords = station/platform marker. railCoords/serviceCoords can be used if you tune the exact rail line later.
    return stop.railCoords or stop.serviceCoords or stop.coords
end

local function getStopBlipCoords(stop)
    if not stop then return nil end
    return stop.blipCoords or stop.coords or getStopServiceCoords(stop)
end

local function getStopServiceRadius(stop)
    return tonumber(stop and stop.serviceRadius or Config.ServiceDistance or Config.StopDistance or 35.0) or 95.0
end

local function getStopAssistRadius(stop)
    return tonumber(stop and stop.assistRadius or Config.WrongLineAssistDistance or getStopServiceRadius(stop)) or 180.0
end

local function setManualWaypoint(coords)
    if not Config.UseManualWaypoint or not coords then return end
    SetNewWaypoint(coords.x + 0.0, coords.y + 0.0)
end

local function cleanupStopBlip()
    if currentStopBlip and DoesBlipExist(currentStopBlip) then
        RemoveBlip(currentStopBlip)
    end
    currentStopBlip = nil
end

local function createStopBlip(stop)
    cleanupStopBlip()
    if not Config.ShowStopBlips or not stop then return end

    local blipCoords = getStopBlipCoords(stop)
    if not blipCoords then return end

    local blipCfg = Config.StopBlip or Config.MetroBlip or {}
    if blipCfg.enabled == false then return end

    currentStopBlip = AddBlipForCoord(blipCoords.x, blipCoords.y, blipCoords.z)
    SetBlipSprite(currentStopBlip, blipCfg.sprite or 795)
    SetBlipDisplay(currentStopBlip, 4)
    SetBlipScale(currentStopBlip, blipCfg.scale or 0.78)
    SetBlipColour(currentStopBlip, blipCfg.color or 46)
    SetBlipAsShortRange(currentStopBlip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('%s%s'):format(blipCfg.labelPrefix or 'HH Metro Stop: ', stop.label))
    EndTextCommandSetBlipName(currentStopBlip)

    -- Intentionally no SetBlipRoute here. Manual waypoint only, no forced yellow job route.
    setManualWaypoint(blipCoords)
end


local function cleanupActiveTrainBlip()
    if activeTrainBlip and DoesBlipExist(activeTrainBlip) then
        RemoveBlip(activeTrainBlip)
    end
    activeTrainBlip = nil
end

local function createActiveTrainBlip(train, route)
    cleanupActiveTrainBlip()
    if not Config.ActiveTrainBlip or Config.ActiveTrainBlip.enabled == false then return end
    if activeTrainBlipHidden then return end
    if not train or not DoesEntityExist(train) then return end

    local blipCfg = Config.ActiveTrainBlip
    activeTrainBlip = AddBlipForEntity(train)
    SetBlipSprite(activeTrainBlip, blipCfg.sprite or 795)
    SetBlipDisplay(activeTrainBlip, 4)
    SetBlipScale(activeTrainBlip, blipCfg.scale or 0.90)
    SetBlipColour(activeTrainBlip, blipCfg.color or 46)
    SetBlipAsShortRange(activeTrainBlip, blipCfg.shortRange == true)
    SetBlipAsFriendly(activeTrainBlip, true)

    if blipCfg.flashOnSpawn then
        SetBlipFlashes(activeTrainBlip, true)
        SetTimeout(6500, function()
            if activeTrainBlip and DoesBlipExist(activeTrainBlip) then
                SetBlipFlashes(activeTrainBlip, false)
            end
        end)
    end

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(blipCfg.label or (route and route.label) or 'HH Metro Train')
    EndTextCommandSetBlipName(activeTrainBlip)
end

local function toggleActiveTrainBlip()
    if activeTrainBlip and DoesBlipExist(activeTrainBlip) then
        activeTrainBlipHidden = true
        cleanupActiveTrainBlip()
        notify('Metro train blip hidden.', 'primary')
        return
    end

    activeTrainBlipHidden = false
    local route = activeRouteId and Config.Routes[activeRouteId] or nil
    createActiveTrainBlip(activeTrain, route)
    if activeTrainBlip and DoesBlipExist(activeTrainBlip) then
        notify('Metro train blip shown.', 'success')
    else
        notify('No active metro train found for a blip.', 'error')
    end
end

local function getRoute()
    if not activeRouteId then return nil end
    return Config.Routes[activeRouteId]
end

local function getCurrentStop()
    local route = getRoute()
    if not route or not route.stops then return nil end
    return route.stops[currentStopIndex]
end

local function speedMphToNative(mph)
    return (tonumber(mph) or 0.0) * (Config.MphToNativeSpeed or 0.44704)
end

local function getLevelSpeedCap(level)
    level = tonumber(level or profile.level or 1) or 1
    local routeDefaultCruise = tonumber(Config.CruiseSpeed or 15.0) or 15.0
    local routeDefaultMax = tonumber(Config.MaxManualSpeed or 18.0) or 18.0

    if Config.SpeedLevelingEnabled == false or not Config.LevelSpeedCaps then
        return {
            sourceLevel = level,
            label = 'Unlocked',
            cruise = routeDefaultCruise,
            max = routeDefaultMax
        }
    end

    local selectedLevel = 1
    local selected = Config.LevelSpeedCaps[1]
    for lvl, data in pairs(Config.LevelSpeedCaps) do
        local numLevel = tonumber(lvl) or 1
        if numLevel <= level and numLevel >= selectedLevel then
            selectedLevel = numLevel
            selected = data
        end
    end

    selected = selected or {}
    local cruise = tonumber(selected.cruiseSpeed) or (selected.cruiseMph and speedMphToNative(selected.cruiseMph)) or routeDefaultCruise
    local max = tonumber(selected.maxManualSpeed) or tonumber(selected.maxSpeed) or (selected.maxMph and speedMphToNative(selected.maxMph)) or routeDefaultMax

    return {
        sourceLevel = selectedLevel,
        label = selected.label or ('Level ' .. tostring(selectedLevel)),
        cruise = cruise,
        max = max,
        cruiseMph = selected.cruiseMph,
        maxMph = selected.maxMph
    }
end

local function getRouteMaxSpeed(route)
    route = route or getRoute()
    local routeMax = tonumber((route and route.maxManualSpeed) or Config.MaxManualSpeed or (route and route.cruiseSpeed) or Config.CruiseSpeed or 18.0) or 18.0
    if Config.SpeedLevelingEnabled ~= false then
        local cap = getLevelSpeedCap(profile.level or 1)
        if cap and cap.max then
            routeMax = math.min(routeMax, cap.max)
        end
    end
    return routeMax
end

local function getRouteCruiseSpeed(route)
    route = route or getRoute()
    local routeCruise = tonumber((route and route.cruiseSpeed) or Config.CruiseSpeed or 15.0) or 15.0
    if Config.SpeedLevelingEnabled ~= false then
        local cap = getLevelSpeedCap(profile.level or 1)
        if cap and cap.cruise then
            routeCruise = math.min(routeCruise, cap.cruise)
        end
    end
    return routeCruise
end

local function getTrainSpeedSafe()
    if not activeTrain or not DoesEntityExist(activeTrain) then return 0.0 end
    local ok, speed = pcall(function()
        return GetTrainSpeed(activeTrain)
    end)
    if ok and speed then
        return tonumber(speed) or 0.0
    end
    return manualSpeed
end

local function getDirectionLabel()
    return reverseMode and 'REVERSE' or 'FORWARD'
end

local function getSpeedDisplayUnit()
    return (Config.SpeedDisplayUnit or 'native')
end

local function nativeSpeedToDisplay(speed)
    local value = math.abs(tonumber(speed) or 0.0)
    if getSpeedDisplayUnit() == 'mph' then
        return value * (Config.NativeSpeedToMph or 2.236936)
    end
    return value
end

local function speedDisplayText(speed)
    local unit = getSpeedDisplayUnit()
    if unit == 'mph' then
        return ('%.0f MPH'):format(nativeSpeedToDisplay(speed))
    end
    return ('%.1f'):format(math.abs(tonumber(speed) or 0.0))
end

local function commandSpeedToNative(speed)
    local value = tonumber(speed)
    if not value then return nil end
    local sign = value < 0.0 and -1.0 or 1.0
    value = math.abs(value)
    if (Config.SpeedCommandUnit or Config.SpeedDisplayUnit) == 'mph' then
        value = value * (Config.MphToNativeSpeed or 0.44704)
    end
    return value * sign
end

local function getSignedTrainSpeed(speedMagnitude)
    local magnitude = math.abs(tonumber(speedMagnitude) or 0.0)
    if magnitude <= 0.01 then return 0.0 end
    return reverseMode and -magnitude or magnitude
end

local function applyNativeTrainDirection()
    if not activeTrain or not DoesEntityExist(activeTrain) then return end
    if Config.UseSetTrainDirectionNative == false then return end

    -- Not every artifact exposes this native name. pcall keeps the resource safe either way.
    pcall(function()
        SetTrainDirection(activeTrain, not reverseMode)
    end)
end

local function setTrainMotion(speedMagnitude)
    if not activeTrain or not DoesEntityExist(activeTrain) then return end
    local signedSpeed = getSignedTrainSpeed(speedMagnitude)
    applyNativeTrainDirection()
    SetTrainCruiseSpeed(activeTrain, signedSpeed + 0.0)
    SetTrainSpeed(activeTrain, signedSpeed + 0.0)
end

local function getCurrentStopDistance()
    local stop = getCurrentStop()
    local stopCoords = getStopServiceCoords(stop)
    if not activeTrain or not DoesEntityExist(activeTrain) or not stopCoords then
        return nil, stop, stopCoords, nil
    end

    local trainCoords = GetEntityCoords(activeTrain)
    return #(trainCoords - stopCoords), stop, stopCoords, trainCoords
end

local function canServiceCurrentStop(showMessage)
    local dist, stop = getCurrentStopDistance()
    if not stop then
        if showMessage then notify('No active rail stop found.', 'error') end
        return false
    end

    if not dist then
        if showMessage then notify('No active job train found.', 'error') end
        return false
    end

    local speed = math.abs(getTrainSpeedSafe())
    local serviceRadius = getStopServiceRadius(stop)
    local assistRadius = getStopAssistRadius(stop)
    local maxServiceSpeed = Config.ServiceMaxSpeed or 0.8

    if Config.MustBeStoppedToService and speed > maxServiceSpeed then
        if showMessage then
            notify(('Stop the train first. Current speed: %s'):format(speedDisplayText(speed)), 'error', 5500)
        end
        return false
    end

    if dist <= serviceRadius then
        return true
    end

    if Config.EnableOffLineStopAssist and dist <= assistRadius and speed <= maxServiceSpeed then
        if showMessage then
            notify('Parallel-line station assist active. Servicing this stop from the nearby track.', 'primary', 6500)
        end
        return true
    end

    if showMessage then
        notify(('Too far from %s: %.1fm away. Stop closer or tune railCoords/serviceRadius in config.lua.'):format(stop.label or 'stop', dist), 'error', 8500)
    end

    return false
end

local function printTrainWhere()
    if not Config.DebugTrainPositionCommand then return end

    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)
    local dist, stop, stopCoords, trainCoords = getCurrentStopDistance()

    print(('^5[hh_train]^7 player coords: vector3(%.2f, %.2f, %.2f)'):format(pedCoords.x, pedCoords.y, pedCoords.z))

    if activeTrain and DoesEntityExist(activeTrain) then
        trainCoords = trainCoords or GetEntityCoords(activeTrain)
        print(('^5[hh_train]^7 train coords: vector3(%.2f, %.2f, %.2f) direction=%s speed=%s native=%.2f signedNative=%.2f'):format(trainCoords.x, trainCoords.y, trainCoords.z, getDirectionLabel(), speedDisplayText(getTrainSpeedSafe()), math.abs(getTrainSpeedSafe()), getTrainSpeedSafe()))
    else
        notify('No active job train.', 'error')
        return
    end

    if stop and stopCoords and dist then
        print(('^5[hh_train]^7 current stop: %s | marker/service coords: vector3(%.2f, %.2f, %.2f) | distance=%.2fm | serviceRadius=%.1f | assistRadius=%.1f'):format(stop.label or 'unknown', stopCoords.x, stopCoords.y, stopCoords.z, dist, getStopServiceRadius(stop), getStopAssistRadius(stop)))
        notify(('Train to %s: %.1fm | service %.0fm | assist %.0fm. Details printed in F8.'):format(stop.label or 'stop', dist, getStopServiceRadius(stop), getStopAssistRadius(stop)), 'primary', 9000)
    else
        notify('No current stop data. Details printed in F8.', 'error')
    end
end

local function isDrivingJobTrain()
    if not activeTrain or not DoesEntityExist(activeTrain) then return false end
    local ped = PlayerPedId()
    return GetVehiclePedIsIn(ped, false) == activeTrain and GetPedInVehicleSeat(activeTrain, -1) == ped
end

local function getApproachSlowDistance(route)
    return tonumber(route and route.slowDistance or Config.SlowDistance or 135.0) or 135.0
end

local function getApproachSpeed(route)
    return tonumber(route and route.approachSpeed or Config.ApproachSpeed or 17.88) or 17.88
end

local function shouldAutoSlowNearStops()
    return Config.AutoSlowNearStops ~= false
end

local function shouldHardStopAtWaypoint()
    return Config.AutoHardStopAtWaypoint == true
end

local function shouldAutoStopAtStations()
    return Config.AutoStopAtStations == true
end

local function getAutoStopBrakeDistance(route)
    return tonumber(route and route.autoStopBrakeDistance or Config.AutoStopBrakeDistance or 42.0) or 42.0
end

local function getAutoStopFinalDistance(route)
    return tonumber(route and route.autoStopFinalDistance or Config.AutoStopFinalDistance or Config.StopDistance or 9.0) or 9.0
end

local function getAutoStopCreepSpeed(route)
    return tonumber(route and route.autoStopCreepSpeed or Config.AutoStopCreepSpeed or 3.58) or 3.58
end

local function lerp(a, b, t)
    t = clamp(t or 0.0, 0.0, 1.0)
    return a + ((b - a) * t)
end

local function getGradualStationSpeedLimit(route, trainCoords, stopCoords, dist, maxSpeed)
    local finalDist = getAutoStopFinalDistance(route)
    local brakeDist = math.max(finalDist + 1.0, getAutoStopBrakeDistance(route))
    local slowDist = math.max(brakeDist + 1.0, getApproachSlowDistance(route))
    local approachSpeed = math.min(maxSpeed, getApproachSpeed(route))
    local creepSpeed = math.min(approachSpeed, getAutoStopCreepSpeed(route))

    if shouldAutoStopAtStations() and dist <= finalDist then
        return 0.0
    end

    if shouldAutoStopAtStations() and dist <= brakeDist then
        local t = (dist - finalDist) / (brakeDist - finalDist)
        return math.min(maxSpeed, lerp(creepSpeed, approachSpeed, t))
    end

    if shouldAutoSlowNearStops() and dist <= slowDist then
        local t = (dist - brakeDist) / (slowDist - brakeDist)
        return math.min(maxSpeed, lerp(approachSpeed, maxSpeed, t))
    end

    if Config.DepartureSlowEnabled == true and departureStopCoords and GetGameTimer() <= departureSlowUntil then
        local departureDist = #(trainCoords - departureStopCoords)
        local departureSlowDistance = Config.DepartureSlowDistance or 70.0
        if departureDist <= departureSlowDistance then
            local elapsed = (Config.DepartureSlowTimeMs or 12000) - math.max(0, departureSlowUntil - GetGameTimer())
            local distanceT = departureDist / math.max(1.0, departureSlowDistance)
            local timeT = elapsed / math.max(1.0, Config.DepartureSlowTimeMs or 12000)
            local rampT = math.max(distanceT, timeT * 0.5)
            local departureSpeed = math.min(maxSpeed, route.departureSpeed or Config.DepartureSpeed or approachSpeed)
            return math.min(maxSpeed, lerp(departureSpeed, maxSpeed, rampT))
        end
    end

    return maxSpeed
end

local function getSpeedLimitForCurrentPosition()
    local route = getRoute()
    local maxSpeed = getRouteMaxSpeed(route)

    if not activeTrain or not DoesEntityExist(activeTrain) or not activeRouteId or routeFinished then
        return 0.0
    end

    local stop = getCurrentStop()
    if not stop then return maxSpeed end

    local stopCoords = getStopServiceCoords(stop)
    if not stopCoords then return maxSpeed end

    local trainCoords = GetEntityCoords(activeTrain)
    local dist = #(trainCoords - stopCoords)

    if reverseMode then
        if Config.ReverseMatchForwardSpeed == true then
            return maxSpeed
        end
        -- Legacy behavior: keep reverse capped low for safer backing.
        return math.min(Config.MaxReverseSpeed or 5.5, maxSpeed)
    end

    if shouldHardStopAtWaypoint() and dist <= (Config.StopDistance or 6.0) then
        return 0.0
    end

    return getGradualStationSpeedLimit(route, trainCoords, stopCoords, dist, maxSpeed)
end

local function setCruiseState(enabled, targetSpeed, silent)
    cruiseEnabled = enabled and true or false
    if not cruiseEnabled then
        cruiseTargetSpeed = 0.0
        if activeTrain and DoesEntityExist(activeTrain) then
            setTrainMotion(manualSpeed)
        end
        if not silent then notify('Train cruise control off.', 'primary') end
        return
    end

    if reverseMode and Config.AllowReverseCruise == false then
        cruiseEnabled = false
        cruiseTargetSpeed = 0.0
        if not silent then notify('Reverse cruise is disabled. Use W/S for reverse movement.', 'error') end
        return
    end

    local limit = getSpeedLimitForCurrentPosition()
    if limit <= 0.0 then
        cruiseEnabled = false
        cruiseTargetSpeed = 0.0
        if not silent then notify('Cruise is blocked while stopped at a platform.', 'error') end
        return
    end

    local defaultSpeed = nil
    if reverseMode then
        defaultSpeed = (Config.ReverseMatchForwardSpeed == true) and getRouteCruiseSpeed() or (Config.ReverseCruiseSpeed or 3.5)
    else
        defaultSpeed = getRouteCruiseSpeed()
    end
    cruiseTargetSpeed = clamp(math.abs(targetSpeed or defaultSpeed), Config.MinCruiseSpeed or 2.0, limit)
    manualSpeed = cruiseTargetSpeed
    setTrainMotion(cruiseTargetSpeed)

    if not silent then
        notify(('Train cruise control set to %s %s.'):format(speedDisplayText(cruiseTargetSpeed), getDirectionLabel()), 'success')
    end
end

local function applyTrainSpeed(speed)
    if not activeTrain or not DoesEntityExist(activeTrain) then return end

    local limit = getSpeedLimitForCurrentPosition()
    local maxSpeed = limit > 0.0 and limit or (
        reverseMode
            and ((Config.ReverseMatchForwardSpeed == true) and getRouteMaxSpeed() or (Config.MaxReverseSpeed or 5.5))
            or getRouteMaxSpeed()
    )

    manualSpeed = clamp(math.abs(speed or 0.0), 0.0, maxSpeed)
    if manualSpeed <= 0.01 then manualSpeed = 0.0 end

    setTrainMotion(manualSpeed)
end

local function forceTrainStop()
    cruiseEnabled = false
    cruiseTargetSpeed = 0.0
    manualSpeed = 0.0
    if activeTrain and DoesEntityExist(activeTrain) then
        SetTrainCruiseSpeed(activeTrain, 0.0)
        SetTrainSpeed(activeTrain, 0.0)
    end
end

local function setReverseMode(enabled, silent)
    if not Config.ReverseEnabled then
        if not silent then notify('Train reverse is disabled in config.lua.', 'error') end
        return false
    end

    if not activeTrain or not DoesEntityExist(activeTrain) then
        if not silent then notify('No active job train.', 'error') end
        return false
    end

    if routeFinished then
        if not silent then notify('Route complete. Return/delete the train from the rail menu.', 'primary') end
        return false
    end

    if Config.AutoPutPlayerInTrainCab and not isDrivingJobTrain() then
        putPlayerInTrainCab(true)
    end

    if not isDrivingJobTrain() then
        if not silent then notify('Get in the engine cab first. Use /traincab or third-eye the train.', 'error') end
        return false
    end

    local speed = math.abs(getTrainSpeedSafe())
    local maxToggleSpeed = Config.ReverseToggleMaxSpeed or Config.ServiceMaxSpeed or 0.8
    if Config.ReverseRequiresStopped and speed > maxToggleSpeed then
        if not silent then notify(('Stop the train before changing direction. Current speed: %s'):format(speedDisplayText(speed)), 'error', 6500) end
        return false
    end

    reverseMode = enabled and true or false
    cruiseEnabled = false
    cruiseTargetSpeed = 0.0
    forceTrainStop()
    applyNativeTrainDirection()

    if not silent then
        notify(reverseMode and 'Reverse mode engaged. Use W to back up slowly, S/SPACE to brake.' or 'Forward mode engaged.', reverseMode and 'primary' or 'success', 6500)
    end

    return true
end

local function toggleReverseMode()
    setReverseMode(not reverseMode, false)
end

putPlayerInTrainCab = function(silent)
    if not activeTrain or not DoesEntityExist(activeTrain) then
        if not silent then notify('No active job train to enter.', 'error') end
        return false
    end

    local now = GetGameTimer()
    if now - lastCabWarp < 1000 then return isDrivingJobTrain() end
    lastCabWarp = now

    local ped = PlayerPedId()
    if isDrivingJobTrain() then return true end

    ClearPedTasksImmediately(ped)
    TaskWarpPedIntoVehicle(ped, activeTrain, -1)
    Wait(450)

    if not isDrivingJobTrain() then
        SetPedIntoVehicle(ped, activeTrain, -1)
        Wait(250)
    end

    local ok = isDrivingJobTrain()
    if ok then
        if not silent then notify('You are in the engine cab. W throttle, S brake, B cruise, R reverse.', 'success', 7500) end
    else
        notify('Could not place you in the train cab. Try /traincab while standing closer to the engine.', 'error', 8500)
    end
    return ok
end


local function registerActiveTrainWithServer()
    if not activeTrain or not DoesEntityExist(activeTrain) or not activeToken then return end

    if not NetworkGetEntityIsNetworked(activeTrain) then
        NetworkRegisterEntityAsNetworked(activeTrain)
        Wait(100)
    end

    local netId = NetworkGetNetworkIdFromEntity(activeTrain)
    if netId and netId ~= 0 then
        SetNetworkIdCanMigrate(netId, true)
        TriggerServerEvent('hh_train:server:registerTrain', activeToken, netId, activeRouteId)
        print(('^5[hh_train]^7 registered job train netId=%s for passenger seating'):format(netId))
    else
        print('^1[hh_train]^7 could not get a network id for passenger seating. Passengers may not be able to board this train.')
    end
end

local function getTrainEntityFromNetId(netId)
    netId = tonumber(netId)
    if not netId or netId == 0 then return nil end

    local entity = NetworkGetEntityFromNetworkId(netId)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        return entity
    end

    return nil
end

local function waitForTrainEntity(netId, timeout)
    local expire = GetGameTimer() + (timeout or 3500)
    while GetGameTimer() < expire do
        local entity = getTrainEntityFromNetId(netId)
        if entity then return entity end
        Wait(100)
    end
    return nil
end

local function findActiveJobDataForEntity(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return nil, nil end

    local targetNetId = nil
    if NetworkGetEntityIsNetworked(entity) then
        targetNetId = NetworkGetNetworkIdFromEntity(entity)
    end

    for owner, data in pairs(activeJobTrains or {}) do
        local train = getTrainEntityFromNetId(data.netId)
        if train and train == entity then
            return data, train
        end
        if targetNetId and tonumber(data.netId) == tonumber(targetNetId) then
            return data, entity
        end
    end

    return nil, nil
end

local function findNearestActiveJobTrain(preferredEntity)
    if preferredEntity and DoesEntityExist(preferredEntity) then
        local data, train = findActiveJobDataForEntity(preferredEntity)
        if data and train then
            local dist = #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(train))
            return data, train, dist
        end
    end

    local ped = PlayerPedId()
    local pcoords = GetEntityCoords(ped)
    local nearestData, nearestTrain, nearestDist = nil, nil, nil

    for _, data in pairs(activeJobTrains or {}) do
        local train = getTrainEntityFromNetId(data.netId)
        if train and DoesEntityExist(train) then
            local dist = #(pcoords - GetEntityCoords(train))
            if not nearestDist or dist < nearestDist then
                nearestData = data
                nearestTrain = train
                nearestDist = dist
            end
        end
    end

    -- Conductor fallback if the local train has not propagated through the network registry yet.
    if activeTrain and DoesEntityExist(activeTrain) and activeToken then
        local dist = #(pcoords - GetEntityCoords(activeTrain))
        if not nearestDist or dist < nearestDist then
            nearestData = {
                owner = GetPlayerServerId(PlayerId()),
                token = activeToken,
                routeId = activeRouteId,
                netId = NetworkGetNetworkIdFromEntity(activeTrain),
                seats = {}
            }
            nearestTrain = activeTrain
            nearestDist = dist
        end
    end

    return nearestData, nearestTrain, nearestDist
end

local function getPassengerSeatConfig(seatIndex)
    seatIndex = tonumber(seatIndex) or 1

    if passengerSeatRuntimeOverrides[seatIndex] then
        return passengerSeatRuntimeOverrides[seatIndex]
    end

    local configured = Config.PassengerSeats and Config.PassengerSeats[seatIndex]
    if configured then return configured end

    local profileName = Config.PassengerSeatLocationProfile
    local profiles = Config.PassengerSeatLocationProfiles or {}
    if profileName and profiles[profileName] and profiles[profileName][seatIndex] then
        return profiles[profileName][seatIndex]
    end

    return {
        label = ('Passenger Seat %s'):format(seatIndex),
        carriage = 0,
        offset = vector3(0.0, 0.0, 1.10),
        rot = vector3(0.0, 0.0, 180.0)
    }
end

local function getTrainCarriageSafe(train, carriageIndex)
    if not train or not DoesEntityExist(train) then return nil end

    carriageIndex = tonumber(carriageIndex) or 0
    if carriageIndex <= 0 then return train end
    if not Config.PassengerUseTrainCarriages then return train end

    local ok, carriage = pcall(function()
        return GetTrainCarriage(train, carriageIndex)
    end)

    if ok and carriage and carriage ~= 0 and DoesEntityExist(carriage) then
        return carriage
    end

    return train
end

local function getPassengerAnchorEntity(train, seatIndex)
    local seatCfg = getPassengerSeatConfig(seatIndex or 1)
    return getTrainCarriageSafe(train, seatCfg.carriage or 0) or train
end

local function countTrainCarriages(train, maxCheck)
    if not train or not DoesEntityExist(train) then return 0 end

    local count = 1 -- lead train entity
    for i = 1, (maxCheck or 8) do
        local carriage = nil
        local ok, result = pcall(function()
            return GetTrainCarriage(train, i)
        end)
        if ok then carriage = result end

        if carriage and carriage ~= 0 and DoesEntityExist(carriage) then
            count = count + 1
        end
    end

    return count
end

local function isAllowedMetroLeadModel(train)
    if not train or not DoesEntityExist(train) then return false end
    if Config.RequireMetroLeadModel == false then return true end

    local model = GetEntityModel(train)
    for _, allowed in ipairs(Config.MetroTrainLeadModels or { 'metrotrain' }) do
        local hash = type(allowed) == 'number' and allowed or joaat(allowed)
        if model == hash then
            return true
        end
    end

    return false, model
end

local function playPassengerSeatAnim()
    local anim = Config.PassengerSeatAnim or {}
    local dict = anim.dict or 'timetable@ron@ig_3_couch'
    local name = anim.name or 'base'
    if loadAnimDict(dict, 3500) then
        local blendIn = anim.blendIn or 4.0
        local blendOut = anim.blendOut or -4.0
        TaskPlayAnim(PlayerPedId(), dict, name, blendIn + 0.0, blendOut + 0.0, -1, anim.flag or 1, 0.0, false, false, false)
        return true
    end
    return false
end

local function attachPassengerToTrain(train, seatIndex)
    if not train or not DoesEntityExist(train) then return false end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        TaskLeaveVehicle(ped, GetVehiclePedIsIn(ped, false), 16)
        Wait(850)
    end

    ClearPedTasksImmediately(ped)

    local seatCfg = getPassengerSeatConfig(seatIndex)
    local offset = seatCfg.offset or vector3(0.0, 0.0, 1.10)
    local rot = seatCfg.rot or vector3(0.0, 0.0, 180.0)
    local anchor = getPassengerAnchorEntity(train, seatIndex)

    if not anchor or not DoesEntityExist(anchor) then
        anchor = train
    end

    SetPedCanRagdoll(ped, false)
    SetEntityCollision(ped, false, false)
    AttachEntityToEntity(ped, anchor, 0, offset.x + 0.0, offset.y + 0.0, offset.z + 0.0, rot.x + 0.0, rot.y + 0.0, rot.z + 0.0, false, false, false, false, 2, true)
    playPassengerSeatAnim()

    Wait(200)
    return IsEntityAttachedToEntity(ped, anchor)
end

local function leavePassengerSeat(notifyServer, reason)
    local wasActive = passengerState.active
    local owner = passengerState.owner
    local token = passengerState.token
    local seatIndex = passengerState.seatIndex
    local train = passengerState.netId and getTrainEntityFromNetId(passengerState.netId) or nil

    passengerState = {
        active = false,
        owner = nil,
        token = nil,
        netId = nil,
        seatIndex = nil
    }

    local ped = PlayerPedId()
    DetachEntity(ped, true, true)
    ClearPedTasksImmediately(ped)
    SetPedCanRagdoll(ped, true)
    SetEntityCollision(ped, true, true)

    if train and DoesEntityExist(train) then
        local seatCfg = getPassengerSeatConfig(seatIndex or 1)
        local offset = seatCfg.offset or vector3(0.0, 0.0, 1.10)
        local anchor = getPassengerAnchorEntity(train, seatIndex or 1)
        if not anchor or not DoesEntityExist(anchor) then anchor = train end
        local exitCoords = GetOffsetFromEntityInWorldCoords(anchor, 1.85, offset.y + 0.0, offset.z + 0.15)
        SetEntityCoords(ped, exitCoords.x, exitCoords.y, exitCoords.z, false, false, false, false)
    end

    if notifyServer and owner and token and seatIndex then
        TriggerServerEvent('hh_train:server:releasePassengerSeat', owner, token, seatIndex)
    end

    if wasActive then
        notify(reason or 'You left the passenger seat.', 'primary')
    end
end

local function requestPassengerBoard(requestedSeat, preferredEntity, strictSeat, allowSwitch)
    if not Config.PassengerSeatsEnabled then
        notify('Passenger seats are disabled in config.lua.', 'error')
        return
    end

    if passengerState.active and not allowSwitch then
        notify('You are already seated. Use /trainexit to leave, or use /trainseatmenu to switch seats.', 'primary')
        return
    end

    if isDrivingJobTrain() then
        notify('You are driving the train. Use the cab controls, conductor.', 'primary')
        return
    end

    local data, train, dist = findNearestActiveJobTrain(preferredEntity)
    if not data or not train then
        notify('No active HH job train found nearby.', 'error', 6500)
        return
    end

    local boardDistance = Config.PassengerBoardDistance or 14.0
    if dist and dist > boardDistance then
        notify(('Get closer to the train to board. Distance: %.1fm / %.1fm'):format(dist, boardDistance), 'error', 6500)
        return
    end

    TriggerServerEvent('hh_train:server:requestPassengerSeat', data.owner, requestedSeat, strictSeat == true)
end

local function getPassengerSeatRecord(seats, seat)
    if not seats then return nil end
    return seats[seat] or seats[tostring(seat)]
end

local function printPassengerSeats()
    local data, _, dist = findNearestActiveJobTrain()
    if not data then
        notify('No active HH job train found nearby.', 'error')
        return
    end

    local used = {}
    for seat = 1, (Config.PassengerSeatCount or 8) do
        if getPassengerSeatRecord(data.seats, seat) then used[seat] = true end
    end

    local open = {}
    local taken = {}
    for seat = 1, (Config.PassengerSeatCount or 8) do
        if used[seat] then
            taken[#taken + 1] = tostring(seat)
        else
            open[#open + 1] = tostring(seat)
        end
    end

    notify(('Nearest train %.1fm away | Open seats: %s | Taken: %s'):format(dist or 0.0, #open > 0 and table.concat(open, ', ') or 'none', #taken > 0 and table.concat(taken, ', ') or 'none'), 'primary', 9000)
end

local function openPassengerSeatSelector(preferredEntity)
    if not Config.PassengerSeatsEnabled then
        notify('Passenger seats are disabled in config.lua.', 'error')
        return
    end

    local selectorCfg = Config.PassengerSeatSelector or {}
    if selectorCfg.enabled == false then
        notify('Passenger seat selector is disabled in config.lua.', 'error')
        return
    end

    local data, train, dist = findNearestActiveJobTrain(preferredEntity)
    if not data or not train then
        notify('No active HH job train found nearby.', 'error', 6500)
        return
    end

    local boardDistance = Config.PassengerBoardDistance or 14.0
    if dist and dist > boardDistance then
        notify(('Get closer to the train to choose a seat. Distance: %.1fm / %.1fm'):format(dist, boardDistance), 'error', 6500)
        return
    end

    local seatCount = Config.PassengerSeatCount or 8
    local openCount = 0
    for seat = 1, seatCount do
        if not getPassengerSeatRecord(data.seats, seat) then openCount = openCount + 1 end
    end

    local menu = {
        {
            header = '🚇 HH Metro Passenger Seat Selector',
            txt = ('Train %.1fm away | Open seats: %s/%s'):format(dist or 0.0, openCount, seatCount),
            isMenuHeader = true
        }
    }

    if passengerState.active then
        menu[#menu + 1] = {
            header = ('Current Seat: %s'):format(passengerState.seatIndex or '?'),
            txt = 'Pick another open seat below to switch, or leave your current seat.',
            isMenuHeader = true
        }
        menu[#menu + 1] = {
            header = 'Leave Passenger Seat',
            txt = 'Step off the train safely.',
            params = { event = 'hh_train:client:leavePassengerSeat' }
        }
    else
        menu[#menu + 1] = {
            header = selectorCfg.boardFirstOpenLabel or 'Board First Open Seat',
            txt = 'Let the system place you in the first available passenger seat.',
            params = { event = 'hh_train:client:selectPassengerSeat', args = { seat = nil, strict = false } }
        }
    end

    local myServerId = GetPlayerServerId(PlayerId())
    for seat = 1, seatCount do
        local seatCfg = getPassengerSeatConfig(seat)
        local record = getPassengerSeatRecord(data.seats, seat)
        if record then
            local takenBy = record.name or ('Player ' .. tostring(record.src or '?'))
            if tonumber(record.src) == tonumber(myServerId) then takenBy = 'You' end
            menu[#menu + 1] = {
                header = ('🔒 Seat %s - Taken'):format(seat),
                txt = (selectorCfg.showTakenNames == false) and 'Occupied' or ('Occupied by: ' .. takenBy),
                disabled = true
            }
        else
            local txt = seatCfg.label or ('Passenger Seat ' .. seat)
            if selectorCfg.showSeatLocation then
                local offset = seatCfg.offset or vector3(0.0, 0.0, 1.10)
                local rot = seatCfg.rot or vector3(0.0, 0.0, 180.0)
                txt = ('%s | loc %.2f, %.2f, %.2f | rot %.0f'):format(txt, offset.x + 0.0, offset.y + 0.0, offset.z + 0.0, rot.z + 0.0)
            end
            menu[#menu + 1] = {
                header = ('✅ Seat %s'):format(seat),
                txt = txt,
                params = { event = 'hh_train:client:selectPassengerSeat', args = { seat = seat, strict = true } }
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Close seat selector.',
        params = { event = 'qb-menu:client:closeMenu' }
    }

    if Config.UseQbMenu and GetResourceState('qb-menu') == 'started' then
        exports['qb-menu']:openMenu(menu)
    else
        printPassengerSeats()
        notify(('qb-menu is not started. Use /trainseat 1-%s to pick a seat.'):format(seatCount), 'error', 8500)
    end
end

local function printPassengerSeatPosition(seatIndex)
    if Config.PassengerSeatDebugCommand == false then return end

    seatIndex = tonumber(seatIndex) or 1
    if seatIndex < 1 or seatIndex > (Config.PassengerSeatCount or 8) then
        notify(('Use /trainseatpos 1-%s'):format(Config.PassengerSeatCount or 8), 'error')
        return
    end

    local data, train, dist = findNearestActiveJobTrain()
    if not data or not train or not DoesEntityExist(train) then
        notify('No active HH job train found nearby.', 'error')
        return
    end

    local seatCfg = getPassengerSeatConfig(seatIndex)
    local offset = seatCfg.offset or vector3(0.0, 0.0, 1.10)
    local anchor = getPassengerAnchorEntity(train, seatIndex)
    if not anchor or not DoesEntityExist(anchor) then anchor = train end

    local world = GetOffsetFromEntityInWorldCoords(anchor, offset.x + 0.0, offset.y + 0.0, offset.z + 0.0)
    local anchorCoords = GetEntityCoords(anchor)
    local model = GetEntityModel(anchor)

    print(('^5[hh_train]^7 passenger seat %s label=%s carriage=%s local=vector3(%.2f, %.2f, %.2f) world=vector3(%.2f, %.2f, %.2f) anchor=vector3(%.2f, %.2f, %.2f) anchorModel=%s trainDist=%.1f'):format(
        seatIndex,
        seatCfg.label or ('Seat ' .. seatIndex),
        tostring(seatCfg.carriage or 0),
        offset.x + 0.0, offset.y + 0.0, offset.z + 0.0,
        world.x + 0.0, world.y + 0.0, world.z + 0.0,
        anchorCoords.x + 0.0, anchorCoords.y + 0.0, anchorCoords.z + 0.0,
        tostring(model),
        dist or 0.0
    ))

    notify(('Seat %s position printed to F8. Local offset %.2f, %.2f, %.2f'):format(seatIndex, offset.x + 0.0, offset.y + 0.0, offset.z + 0.0), 'primary', 8500)
end


local function sanitizeConfigString(value)
    value = tostring(value or '')
    value = value:gsub('\\', '\\\\')
    value = value:gsub("'", "\\'")
    return value
end

local function formatSeatConfigLine(seatIndex, seatCfg)
    seatIndex = tonumber(seatIndex) or 1
    seatCfg = seatCfg or getPassengerSeatConfig(seatIndex)
    local offset = seatCfg.offset or vector3(seatCfg.x or 0.0, seatCfg.y or 0.0, seatCfg.z or 1.10)
    local rot = seatCfg.rot or vector3(seatCfg.rotX or 0.0, seatCfg.rotY or 0.0, seatCfg.rotZ or 180.0)
    local label = sanitizeConfigString(seatCfg.label or ('Passenger Seat ' .. seatIndex))
    local x = tonumber(seatCfg.x) or (offset.x + 0.0)
    local y = tonumber(seatCfg.y) or (offset.y + 0.0)
    local z = tonumber(seatCfg.z) or (offset.z + 0.0)
    local rotX = tonumber(seatCfg.rotX) or (rot.x + 0.0)
    local rotY = tonumber(seatCfg.rotY) or (rot.y + 0.0)
    local rotZ = tonumber(seatCfg.rotZ) or (rot.z + 0.0)

    return ("[%d] = { label = '%s', carriage = %s, x = %.2f, y = %.2f, z = %.2f, rotX = %.1f, rotY = %.1f, rotZ = %.1f },"):format(
        seatIndex,
        label,
        tostring(seatCfg.carriage or 0),
        x, y, z,
        rotX, rotY, rotZ
    )
end

local function printPassengerSeatConfigLine(seatIndex)
    seatIndex = tonumber(seatIndex) or tonumber(passengerState.seatIndex) or 1
    if seatIndex < 1 or seatIndex > (Config.PassengerSeatCount or 8) then
        notify(('Use /trainseatcfg 1-%s'):format(Config.PassengerSeatCount or 8), 'error')
        return
    end

    local line = formatSeatConfigLine(seatIndex, getPassengerSeatConfig(seatIndex))
    print(('^5[hh_train]^7 passenger seat config line for config.lua: %s'):format(line))
    notify(('Seat %s config line printed to F8.'):format(seatIndex), 'primary', 8500)
end

local function reattachPassengerSeatIfNeeded(seatIndex)
    if not passengerState.active or tonumber(passengerState.seatIndex) ~= tonumber(seatIndex) then return end

    local train = passengerState.netId and getTrainEntityFromNetId(passengerState.netId) or nil
    if not train or not DoesEntityExist(train) then return end

    local ped = PlayerPedId()
    DetachEntity(ped, true, true)
    ClearPedTasksImmediately(ped)
    Wait(50)
    attachPassengerToTrain(train, seatIndex)
end

local function nudgePassengerSeat(args)
    if Config.PassengerSeatLiveTuneCommand == false then
        notify('Passenger seat live tuning is disabled in config.lua.', 'error')
        return
    end

    local seatIndex = tonumber(args and args[1]) or tonumber(passengerState.seatIndex)
    if not seatIndex or seatIndex < 1 or seatIndex > (Config.PassengerSeatCount or 8) then
        notify(('Usage: /trainseatnudge seat x y z rz  | Example: /trainseatnudge 1 0 -0.20 0.05 0'):format(Config.PassengerSeatCount or 8), 'primary', 9000)
        return
    end

    local dx = tonumber(args and args[2]) or 0.0
    local dy = tonumber(args and args[3]) or 0.0
    local dz = tonumber(args and args[4]) or 0.0
    local drz = tonumber(args and args[5]) or 0.0

    local current = getPassengerSeatConfig(seatIndex)
    local offset = current.offset or vector3(0.0, 0.0, 1.10)
    local rot = current.rot or vector3(0.0, 0.0, 180.0)

    local newX = (tonumber(current.x) or offset.x or 0.0) + dx
    local newY = (tonumber(current.y) or offset.y or 0.0) + dy
    local newZ = (tonumber(current.z) or offset.z or 0.0) + dz
    local newRotX = tonumber(current.rotX) or rot.x or 0.0
    local newRotY = tonumber(current.rotY) or rot.y or 0.0
    local newRotZ = (tonumber(current.rotZ) or rot.z or 0.0) + drz

    passengerSeatRuntimeOverrides[seatIndex] = {
        label = current.label or ('Passenger Seat ' .. seatIndex),
        carriage = current.carriage or 0,
        x = newX,
        y = newY,
        z = newZ,
        rotX = newRotX,
        rotY = newRotY,
        rotZ = newRotZ,
        offset = vector3(newX, newY, newZ),
        rot = vector3(newRotX, newRotY, newRotZ)
    }

    reattachPassengerSeatIfNeeded(seatIndex)

    print(('^5[hh_train]^7 runtime nudged passenger seat %s by x=%.2f y=%.2f z=%.2f rz=%.1f'):format(seatIndex, dx, dy, dz, drz))
    print(('^5[hh_train]^7 paste this into Config.PassengerSeatLocationProfiles.%s: %s'):format(tostring(Config.PassengerSeatLocationProfile or 'active_profile'), formatSeatConfigLine(seatIndex, passengerSeatRuntimeOverrides[seatIndex])))
    notify(('Seat %s nudged. Copy/paste config line printed to F8.'):format(seatIndex), 'success', 8500)
end

local function resetPassengerSeatNudge(seatIndex)
    seatIndex = tonumber(seatIndex) or tonumber(passengerState.seatIndex) or 1
    if seatIndex < 1 or seatIndex > (Config.PassengerSeatCount or 8) then
        notify(('Use /trainseatreset 1-%s'):format(Config.PassengerSeatCount or 8), 'error')
        return
    end

    passengerSeatRuntimeOverrides[seatIndex] = nil
    reattachPassengerSeatIfNeeded(seatIndex)
    print(('^5[hh_train]^7 runtime passenger seat override cleared for seat %s'):format(seatIndex))
    notify(('Seat %s runtime tuning reset.'):format(seatIndex), 'primary')
end

local function hasConductorAccess()
    if Config.RequireJob ~= true then return true end

    local data = QBCore and QBCore.Functions and QBCore.Functions.GetPlayerData and QBCore.Functions.GetPlayerData() or {}
    local job = data.job or {}

    if job.name ~= Config.JobName then return false end
    if Config.RequireOnDuty and not job.onduty then return false end

    return true
end

local function isEntityPartOfLocalTrain(entity)
    if not activeTrain or not DoesEntityExist(activeTrain) then return false end
    if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
    if entity == activeTrain then return true end

    local maxDistance = Config.ConductorTrainTarget and Config.ConductorTrainTarget.sameTrainDistance or 35.0
    return #(GetEntityCoords(entity) - GetEntityCoords(activeTrain)) <= maxDistance
end

local function canEnterCabFromTrainTarget(entity)
    local cfg = Config.ConductorTrainTarget or {}
    if cfg.enabled == false then return false end
    if not activeTrain or not DoesEntityExist(activeTrain) or not activeToken then return false end
    if routeFinished then return false end
    if not hasConductorAccess() then return false end
    return isEntityPartOfLocalTrain(entity)
end

local function enterCabFromTrainTarget(entity)
    if not hasConductorAccess() then
        notify('You are not clocked as a train conductor.', 'error')
        return
    end

    if not isEntityPartOfLocalTrain(entity) then
        notify('This is not your active HH route train. Start a route first, then third-eye your train.', 'error', 6500)
        return
    end

    putPlayerInTrainCab(false)
end

local function registerPassengerTargets()
    if not Config.UseQbTarget or GetResourceState('qb-target') ~= 'started' then return end

    local options = {}
    local cabTarget = Config.ConductorTrainTarget or {}

    if cabTarget.enabled ~= false then
        options[#options + 1] = {
            icon = cabTarget.icon or 'fas fa-train-subway',
            label = cabTarget.label or 'Enter HH Train Cab',
            canInteract = function(entity)
                return canEnterCabFromTrainTarget(entity)
            end,
            action = function(entity)
                enterCabFromTrainTarget(entity)
            end
        }

        if Config.ReverseEnabled then
            options[#options + 1] = {
                icon = 'fas fa-retweet',
                label = 'Toggle HH Train Reverse',
                canInteract = function(entity)
                    return canEnterCabFromTrainTarget(entity)
                end,
                action = function(entity)
                    enterCabFromTrainTarget(entity)
                    Wait(150)
                    toggleReverseMode()
                end
            }
        end
    end

    if Config.PassengerSeatsEnabled then
        local selectorCfg = Config.PassengerSeatSelector or {}
        if selectorCfg.enabled ~= false then
            options[#options + 1] = {
                icon = selectorCfg.icon or 'fas fa-chair',
                label = selectorCfg.label or 'Choose HH Train Seat',
                action = function(entity)
                    openPassengerSeatSelector(entity)
                end
            }
        end

        options[#options + 1] = {
            icon = 'fas fa-chair',
            label = 'Board First Open HH Train Seat',
            action = function(entity)
                requestPassengerBoard(nil, entity)
            end
        }

        options[#options + 1] = {
            icon = 'fas fa-door-open',
            label = 'Leave HH Train Seat',
            canInteract = function()
                return passengerState.active
            end,
            action = function()
                leavePassengerSeat(true)
            end
        }

        options[#options + 1] = {
            icon = 'fas fa-list-ol',
            label = 'Check HH Train Seats',
            action = function()
                printPassengerSeats()
            end
        }
    end

    if #options == 0 then return end

    local passengerDistance = Config.PassengerBoardDistance or 14.0
    local cabDistance = cabTarget.distance or 16.0

    exports['qb-target']:AddTargetModel(Config.TrainTargetModels or Config.PassengerTrainModels or { 'metrotrain' }, {
        options = options,
        distance = math.max(passengerDistance, cabDistance)
    })
end


local function requestTrainDeleteControl(entity, timeout)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return true end

    timeout = tonumber(timeout or Config.TrainDeleteControlTimeout or 1800) or 1800

    if not NetworkGetEntityIsNetworked(entity) then
        pcall(function() NetworkRegisterEntityAsNetworked(entity) end)
        Wait(0)
    end

    local expire = GetGameTimer() + timeout
    while DoesEntityExist(entity) and NetworkGetEntityIsNetworked(entity) and not NetworkHasControlOfEntity(entity) and GetGameTimer() < expire do
        NetworkRequestControlOfEntity(entity)
        Wait(25)
    end

    return (not DoesEntityExist(entity)) or (not NetworkGetEntityIsNetworked(entity)) or NetworkHasControlOfEntity(entity)
end

local function addUniqueTrainEntity(list, seen, entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) and not seen[entity] then
        seen[entity] = true
        list[#list + 1] = entity
    end
end

local function collectTrainEntities(train)
    local entities, seen = {}, {}
    if not train or train == 0 or not DoesEntityExist(train) then return entities end

    addUniqueTrainEntity(entities, seen, train)

    local maxCarriages = tonumber(Config.TrainDeleteMaxCarriages or 16) or 16
    for i = 1, maxCarriages do
        local ok, carriage = pcall(function()
            return GetTrainCarriage(train, i)
        end)
        if ok then
            addUniqueTrainEntity(entities, seen, carriage)
        end
    end

    return entities
end

local function safelyExitLocalPlayerFromTrain(train)
    if not train or train == 0 or not DoesEntityExist(train) then return end

    local ped = PlayerPedId()
    local inVehicle = GetVehiclePedIsIn(ped, false)
    if inVehicle == train or isEntityPartOfLocalTrain(inVehicle) then
        local coords = GetEntityCoords(train)
        ClearPedTasksImmediately(ped)
        Wait(50)
        SetEntityCoords(ped, coords.x + 2.5, coords.y + 2.5, coords.z + 1.0, false, false, false, true)
    end
end

local function deleteSingleTrainEntity(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return true end

    requestTrainDeleteControl(entity, Config.TrainDeleteControlTimeout or 1800)

    pcall(function() SetEntityAsMissionEntity(entity, true, true) end)
    pcall(function() SetEntityCollision(entity, false, false) end)
    pcall(function() FreezeEntityPosition(entity, false) end)
    pcall(function() SetVehicleDoorsLocked(entity, 1) end)
    pcall(function() SetVehicleUndriveable(entity, true) end)

    local retries = tonumber(Config.TrainDeleteRetries or 8) or 8
    local delay = tonumber(Config.TrainDeleteRetryDelay or 90) or 90

    for _ = 1, retries do
        if not DoesEntityExist(entity) then return true end

        requestTrainDeleteControl(entity, Config.TrainDeleteControlTimeout or 1800)
        pcall(function() DeleteVehicle(entity) end)
        pcall(function() DeleteEntity(entity) end)
        Wait(delay)
    end

    return not DoesEntityExist(entity)
end

local function deleteMissionTrainEntity(train, reason, silent)
    if not train or train == 0 or not DoesEntityExist(train) then return true end

    local entities = collectTrainEntities(train)

    pcall(function() SetTrainCruiseSpeed(train, 0.0) end)
    pcall(function() SetTrainSpeed(train, 0.0) end)
    requestTrainDeleteControl(train, Config.TrainDeleteControlTimeout or 1800)

    -- Mission trains sometimes ignore plain DeleteEntity on the lead vehicle.
    -- Try the native first, then also clean every carriage entity we can see.
    pcall(function() DeleteMissionTrain(train) end)
    Wait(100)

    for _, entity in ipairs(entities) do
        deleteSingleTrainEntity(entity)
    end

    -- Re-scan after DeleteMissionTrain; carriages can become visible for one extra frame.
    if train and train ~= 0 and DoesEntityExist(train) then
        local secondPass = collectTrainEntities(train)
        for _, entity in ipairs(secondPass) do
            deleteSingleTrainEntity(entity)
        end
    end

    local ok = true
    for _, entity in ipairs(entities) do
        if entity and entity ~= 0 and DoesEntityExist(entity) then
            ok = false
            break
        end
    end

    if not ok and Config.EmergencyDeleteAllTrainsOnReturn == true then
        pcall(function() DeleteAllTrains() end)
        Wait(150)
        ok = not (train and train ~= 0 and DoesEntityExist(train))
    end

    if not silent then
        if ok then
            notify('HH train cleared from the route.', 'success', 4500)
        else
            notify('Train delete was requested, but one entity resisted. Try /trainforcedelete while standing near it.', 'error', 8000)
        end
    end

    if activeTrain == train then
        activeTrain = nil
    end

    return ok
end

local function getOwnRegisteredTrainEntity()
    local owner = GetPlayerServerId(PlayerId())
    local data = activeJobTrains and activeJobTrains[owner]
    if data and data.netId and ((not activeToken) or data.token == activeToken) then
        local train = getTrainEntityFromNetId(data.netId)
        if train and DoesEntityExist(train) then
            return train, data.netId
        end
    end
    return nil, nil
end

local function deleteTrain(silent)
    forceTrainStop()
    cleanupActiveTrainBlip()

    local train = activeTrain
    if not train or not DoesEntityExist(train) then
        train = getOwnRegisteredTrainEntity()
    end

    if (not train or not DoesEntityExist(train)) and Config.ReturnDeleteNearestDistance then
        local data, nearestTrain, dist = findNearestActiveJobTrain()
        if nearestTrain and dist and dist <= (Config.ReturnDeleteNearestDistance or 45.0) then
            train = nearestTrain
        end
    end

    if train and DoesEntityExist(train) then
        safelyExitLocalPlayerFromTrain(train)
        deleteMissionTrainEntity(train, 'route_return', silent)
    end

    activeTrain = nil
end

local function hardCleanup(notifyServer, reason)
    if passengerState.active then
        leavePassengerSeat(true, 'Train route ended. Passenger seat released.')
    end

    cleanupStopBlip()
    cleanupActiveTrainBlip()
    deleteTrain()
    routeFinished = false
    servicingStop = false
    manualSpeed = 0.0
    activeTrainBlipHidden = false
    cruiseEnabled = false
    cruiseTargetSpeed = 0.0
    reverseMode = false

    if notifyServer and activeToken then
        TriggerServerEvent('hh_train:server:endRoute', activeToken, reason or 'Rail route ended.')
    end

    activeRouteId = nil
    activeToken = nil
    currentStopIndex = 1

    if Config.DisableAmbientTrainsDuringJob then
        SetRandomTrains(true)
    end
end



RegisterNetEvent('hh_train:client:deleteTrainNetId', function(netId, owner)
    netId = tonumber(netId)
    if not netId or netId == 0 then return end

    local train = waitForTrainEntity(netId, Config.TrainDeleteBroadcastWait or 3500)
    if not train or not DoesEntityExist(train) then return end

    -- Every client that can see the train takes a swing at deletion. This fixes
    -- cases where network ownership migrated to a passenger or nearby player.
    deleteMissionTrainEntity(train, 'server_broadcast_delete', true)

    if activeTrain and activeTrain == train then
        activeTrain = nil
        cleanupActiveTrainBlip()
    end
end)

RegisterCommand('trainforcedelete', function()
    local train = activeTrain
    if not train or not DoesEntityExist(train) then
        train = getOwnRegisteredTrainEntity()
    end

    if not train or not DoesEntityExist(train) then
        local _, nearestTrain, dist = findNearestActiveJobTrain()
        if nearestTrain and dist and dist <= (Config.ReturnDeleteNearestDistance or 45.0) then
            train = nearestTrain
        end
    end

    if not train or not DoesEntityExist(train) then
        notify('No active HH train found close enough to force delete.', 'error', 6500)
        return
    end

    deleteMissionTrainEntity(train, 'manual_force_delete', false)
end, false)

local function getRandomStopActivity(stop, route)
    route = route or getRoute()
    local activityIds = nil

    if stop and stop.activities then
        activityIds = stop.activities
    elseif route and route.stopActivities then
        activityIds = route.stopActivities
    else
        activityIds = Config.DefaultStopActivities
    end

    if type(activityIds) == 'string' then
        activityIds = { activityIds }
    end

    if type(activityIds) ~= 'table' or #activityIds == 0 then
        return nil, nil
    end

    local id = activityIds[math.random(#activityIds)]
    local def = Config.StopActivityTypes and Config.StopActivityTypes[id] or nil
    if not def then
        return id, {
            label = tostring(id),
            text = 'Complete station service before departure.',
            scenario = 'WORLD_HUMAN_CLIPBOARD',
            time = Config.StopServiceTime or 5500
        }
    end

    return id, def
end

local function serviceCurrentStop()
    if servicingStop or routeFinished then return end
    local stop = getCurrentStop()
    if not stop then return end

    if not canServiceCurrentStop(true) then return end

    servicingStop = true
    forceTrainStop()

    local route = getRoute()
    local _, activity = getRandomStopActivity(stop, route)
    local serviceTime = tonumber(activity and activity.time or Config.StopServiceTime or 5500) or 5500
    local activityLabel = activity and activity.label or 'Station service'
    local activityText = activity and activity.text or 'Complete station service before departure.'

    local ped = PlayerPedId()
    local playedScenario = false
    if not IsPedInAnyVehicle(ped, false) then
        TaskStartScenarioInPlace(ped, activity and activity.scenario or 'WORLD_HUMAN_CLIPBOARD', 0, true)
        playedScenario = true
    end

    notify(('%s: %s | %s'):format(activityLabel, stop.label, activityText), 'primary', serviceTime)
    Wait(serviceTime)

    if playedScenario then
        ClearPedTasks(ped)
    end

    TriggerServerEvent('hh_train:server:completeStop', activeToken, currentStopIndex)
    servicingStop = false
end

local function resumeTrain()
    local route = getRoute()
    if not route or not activeTrain or not DoesEntityExist(activeTrain) then return end
    if routeFinished then
        notify('Route complete. Return/delete the train from the rail menu.', 'primary')
        return
    end

    registerActiveTrainWithServer()
    activeTrainBlipHidden = false
    createActiveTrainBlip(activeTrain, route)

    if Config.AutoPutPlayerInTrainCab then
        putPlayerInTrainCab(true)
    end

    reverseMode = false
    applyNativeTrainDirection()
    local speed = getRouteCruiseSpeed(route)
    setCruiseState(true, speed, true)
    notify(('Cruise engaged at %s. Press B to toggle cruise or S/SPACE to brake.'):format(speedDisplayText(cruiseTargetSpeed)), 'success', 8500)
end

local function stopTrain()
    if not activeTrain or not DoesEntityExist(activeTrain) then return end
    forceTrainStop()
    notify('Train brake applied.', 'primary')
end

local function toggleTrainCruise()
    if not activeTrain or not DoesEntityExist(activeTrain) then
        notify('No active job train.', 'error')
        return
    end

    if routeFinished then
        notify('Route complete. Return/delete the train from the rail menu.', 'primary')
        return
    end

    if Config.AutoPutPlayerInTrainCab and not isDrivingJobTrain() then
        putPlayerInTrainCab(true)
    end

    if not isDrivingJobTrain() then
        notify('Get in the engine cab first. Use /traincab if needed.', 'error')
        return
    end

    if cruiseEnabled then
        setCruiseState(false)
        return
    end

    local route = getRoute()
    local current = math.abs(getTrainSpeedSafe())
    local fallback = nil
    if reverseMode then
        fallback = (Config.ReverseMatchForwardSpeed == true) and getRouteCruiseSpeed(route) or (Config.ReverseCruiseSpeed or 3.5)
    else
        fallback = getRouteCruiseSpeed(route)
    end
    local target = current
    if target < (Config.MinCruiseSpeed or 3.0) then
        target = manualSpeed > 1.0 and manualSpeed or fallback
    end

    setCruiseState(true, target)
end

local function getRouteTrackType(route)
    return route and route.trackType or Config.DefaultRailType or 'freight'
end

local function shouldShowRoute(route)
    if not route then return false end
    if route.hidden and not Config.ShowHiddenRoutes then return false end
    if getRouteTrackType(route) == 'metro' and not Config.ShowMetroRoutes then return false end
    return true
end

local function getTrainVariationForRoute(route)
    local trackType = getRouteTrackType(route)
    local variation = route and route.trainVariation or Config.DefaultTrainVariation or 0

    if trackType == 'metro' then
        if Config.UseLongMetroConsist then
            return route and route.trainVariation or Config.MetroLongVariation or Config.MetroTrainVariation or 26
        end
        return route and route.trainVariation or Config.MetroTrainVariation or 26
    end

    if Config.ForceFreightVariation and variation == (Config.MetroTrainVariation or 24) then
        variation = Config.FreightTrainVariation or 0
    end

    return variation or Config.FreightTrainVariation or 0
end

local function appendUniqueNumber(list, value)
    value = tonumber(value)
    if not value then return end

    for _, existing in ipairs(list) do
        if tonumber(existing) == value then return end
    end

    list[#list + 1] = value
end

local function buildVariationAttempts(route)
    local attempts = {}
    appendUniqueNumber(attempts, getTrainVariationForRoute(route))

    if getRouteTrackType(route) == 'metro' then
        if Config.UseLongMetroConsist then
            appendUniqueNumber(attempts, Config.MetroLongVariation or 24)
        end

        for _, variation in ipairs(Config.MetroTrainVariationFallbacks or {}) do
            appendUniqueNumber(attempts, variation)
        end
    end

    for _, variation in ipairs(route and route.variationFallbacks or {}) do
        appendUniqueNumber(attempts, variation)
    end

    return attempts
end

local function appendSpawn(list, spawn)
    if not spawn then return end
    list[#list + 1] = spawn
end

local function buildSpawnAttempts(route)
    local attempts = {}
    appendSpawn(attempts, route and route.spawn)

    if Config.UseSpawnFallbacks then
        for _, spawn in ipairs(route and route.spawnFallbacks or {}) do
            appendSpawn(attempts, spawn)
        end

        local fallbackGroup = getRouteTrackType(route)
        local fallbacks = Config.SpawnFallbacks and Config.SpawnFallbacks[fallbackGroup]
        for _, spawn in ipairs(fallbacks or {}) do
            appendSpawn(attempts, spawn)
        end
    end

    return attempts
end

local function spawnTrainForRoute(route)
    local longMetroCarriagesReady = loadTrainModels()

    if Config.DisableAmbientTrainsDuringJob then
        -- This keeps random trains from playing bumper cars with the job train.
        SetRandomTrains(false)
    end

    if Config.ForceMetroDoorsClosed then
        pcall(function() SetTrainsForceDoorsOpen(false) end)
    end

    local direction = route.direction
    if direction == nil then direction = Config.DefaultTrainDirection end

    local spawnAttempts = buildSpawnAttempts(route)
    local variationAttempts = buildVariationAttempts(route)
    if #spawnAttempts == 0 then return nil end
    if #variationAttempts == 0 then variationAttempts = { Config.MetroTrainVariation or 21 } end

    local trackType = getRouteTrackType(route)

    if trackType == 'metro' and Config.SkipLongMetroIfRequiredCarriagesMissing ~= false and not longMetroCarriagesReady then
        local single = Config.MetroSingleCarVariation or 21
        print(('^3[hh_train]^7 long/double metro carriage preload failed; skipping long metro variations and using variation %s so the route still works.'):format(tostring(single)))
        variationAttempts = { single }
        Config.AllowSingleCarMetroFallback = true
    end

    for variationIndex, variation in ipairs(variationAttempts) do
        for index, spawn in ipairs(spawnAttempts) do
            local train = CreateMissionTrain(variation, spawn.x, spawn.y, spawn.z, direction)
            if train and train ~= 0 and DoesEntityExist(train) then
                SetEntityAsMissionEntity(train, true, true)
                SetTrainCruiseSpeed(train, 0.0)
                SetTrainSpeed(train, 0.0)
                SetVehicleDoorsLocked(train, 1)
                SetVehicleDoorsLockedForAllPlayers(train, false)
                SetVehicleEngineOn(train, true, true, false)

                if Config.SetTrainHeadingAfterSpawn then
                    SetEntityHeading(train, spawn.w or 0.0)
                end

                Wait(Config.TrainCarDetectDelay or 700)

                local actual = GetEntityCoords(train)
                local carCount = countTrainCarriages(train, 8)

                local metroLeadOk, metroLeadModel = true, nil
                if trackType == 'metro' then
                    metroLeadOk, metroLeadModel = isAllowedMetroLeadModel(train)
                end

                if trackType == 'metro' and not metroLeadOk then
                    print(('^3[hh_train]^7 rejected metro variation %s because lead model hash=%s is not metrotrain. This variation is freight on this server build; trying next variation...'):format(tostring(variation), tostring(metroLeadModel)))
                    deleteMissionTrainEntity(train, 'rejected metro variation', true)
                elseif trackType == 'metro' and Config.RetrySingleCarMetroVariation ~= false and carCount < (Config.MetroMinimumDetectedCars or 2) then
                    local hasMoreVariations = variationIndex < #variationAttempts
                    local allowSingleFallback = Config.AllowSingleCarMetroFallback == true

                    if hasMoreVariations or not allowSingleFallback then
                        local reason = hasMoreVariations and 'trying next variation...' or 'single-car fallback disabled; refusing open-back metro.'
                        print(('^3[hh_train]^7 metro variation %s spawned only %s car(s); %s'):format(tostring(variation), tostring(carCount), reason))
                        deleteMissionTrainEntity(train, 'rejected single-car metro', true)
                    else
                        print(('^5[hh_train]^7 spawned route=%s track=%s variation=%s spawnAttempt=%s carsDetected=%s requested=vector3(%.2f, %.2f, %.2f) actual=vector3(%.2f, %.2f, %.2f)'):
                            format(activeRouteId or 'unknown', trackType, tostring(variation), index, tostring(carCount), spawn.x, spawn.y, spawn.z, actual.x, actual.y, actual.z))

                        return train
                    end
                else
                    print(('^5[hh_train]^7 spawned route=%s track=%s variation=%s spawnAttempt=%s carsDetected=%s requested=vector3(%.2f, %.2f, %.2f) actual=vector3(%.2f, %.2f, %.2f)'):
                        format(activeRouteId or 'unknown', trackType, tostring(variation), index, tostring(carCount), spawn.x, spawn.y, spawn.z, actual.x, actual.y, actual.z))

                    return train
                end
            end

            Wait(250)
        end
    end

    return nil
end

local function printTrainCars()
    local train = activeTrain
    if not train or not DoesEntityExist(train) then
        local _, nearestTrain = findNearestActiveJobTrain()
        train = nearestTrain
    end

    if not train or not DoesEntityExist(train) then
        notify('No active HH train found to inspect.', 'error')
        return
    end

    local found = {}
    found[#found + 1] = 'lead'
    for i = 1, 8 do
        local carriage = getTrainCarriageSafe(train, i)
        if carriage and carriage ~= train and DoesEntityExist(carriage) then
            found[#found + 1] = tostring(i)
        end
    end

    notify(('Train cars detected: %s | seats can use Car 1 and Car 2 when available.'):format(table.concat(found, ', ')), 'primary', 9000)
    print(('^5[hh_train]^7 train car debug: %s'):format(table.concat(found, ', ')))
end


local function routeEstimatedPayText(route)
    if not route or not route.stops or #route.stops == 0 then return 'Pay varies by stop.' end
    local minTotal, maxTotal = 0, 0
    for _, stop in ipairs(route.stops) do
        minTotal = minTotal + (tonumber(stop.payMin or 0) or 0)
        maxTotal = maxTotal + (tonumber(stop.payMax or 0) or 0)
    end
    local eco = Config.Economy or {}
    local payMult = tonumber(eco.payMultiplier or 1.0) or 1.0
    local bonusMult = tonumber(eco.routeBonusPayMultiplier or payMult) or payMult
    local bonus = tonumber(route.bonusPay or 0) or 0
    minTotal = math.floor((minTotal * payMult) + (bonus * bonusMult) + 0.5)
    maxTotal = math.floor((maxTotal * payMult) + (bonus * bonusMult) + 0.5)
    return ('$%s-$%s est.'):format(minTotal, maxTotal)
end

local function openRouteUnlocksWithProfile(data)
    profile = data or profile
    local currentLevel = tonumber(profile.level or 1) or 1
    local menu = {
        {
            header = '🚆 HH Rail Level Unlocks',
            txt = ('Current Level: %s | XP: %s | Speed cap: %s cruise / %s max'):format(currentLevel, profile.xp or 0, speedDisplayText(getLevelSpeedCap(currentLevel).cruise), speedDisplayText(getLevelSpeedCap(currentLevel).max)),
            isMenuHeader = true
        }
    }

    for _, routeId in ipairs(Config.RouteOrder or {}) do
        local route = Config.Routes and Config.Routes[routeId]
        if route and shouldShowRoute(route) then
            local minLevel = tonumber(route.minLevel or 1) or 1
            local unlocked = currentLevel >= minLevel
            local status = unlocked and '✅' or '🔒'
            local activities = route.stopActivities and table.concat(route.stopActivities, ', ') or table.concat(Config.DefaultStopActivities or {}, ', ')
            menu[#menu + 1] = {
                header = ('%s L%s - %s'):format(status, minLevel, route.label or routeId),
                txt = ('%s | %s stops | %s XP/stop | Bonus XP %s | %s | Duties: %s'):format(route.description or 'Route unlock.', #(route.stops or {}), route.xpPerStop or 0, route.bonusXP or 0, routeEstimatedPayText(route), activities ~= '' and activities or 'standard service'),
                disabled = not unlocked,
                params = unlocked and { event = 'hh_train:client:requestStartRoute', args = routeId } or nil
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Back to Rail Menu',
        params = { event = 'hh_train:client:openMenu' }
    }

    menu[#menu + 1] = {
        header = 'Close',
        params = { event = 'qb-menu:client:closeMenu' }
    }

    if Config.UseQbMenu and GetResourceState('qb-menu') == 'started' then
        exports['qb-menu']:openMenu(menu)
    else
        notify('qb-menu is not started. Route unlocks printed to F8.', 'primary', 6500)
        print(('^5[hh_train]^7 Level %s route unlocks:'):format(currentLevel))
        for _, routeId in ipairs(Config.RouteOrder or {}) do
            local route = Config.Routes and Config.Routes[routeId]
            if route and shouldShowRoute(route) then
                print(('^5[hh_train]^7 L%s %s - %s'):format(route.minLevel or 1, route.label or routeId, route.description or ''))
            end
        end
    end
end

local function openRouteUnlocks()
    if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
        QBCore.Functions.TriggerCallback('hh_train:server:getProfile', function(data)
            openRouteUnlocksWithProfile(data)
        end)
    else
        TriggerServerEvent('hh_train:server:requestProfile')
        Wait(150)
        openRouteUnlocksWithProfile(profile)
    end
end


local latestDriverInfo = nil

local function driverMoneyText(amount)
    return ('$%s'):format(tonumber(amount or 0) or 0)
end

local function getDriverCountFromInfo(info, gradeId)
    if not info or type(info.counts) ~= 'table' then return 0 end
    return tonumber(info.counts[gradeId] or 0) or 0
end

local function openDriverMenuWithInfo(info)
    latestDriverInfo = info or latestDriverInfo or {}
    local enabled = latestDriverInfo.enabled == true
    local level = tonumber(latestDriverInfo.level or profile.level or 1) or 1
    local total = tonumber(latestDriverInfo.total or 0) or 0
    local cap = tonumber(latestDriverInfo.cap or 0) or 0
    local interval = tonumber(latestDriverInfo.intervalMinutes or (Config.HiredDrivers and Config.HiredDrivers.payoutIntervalMinutes) or 20) or 20

    local menu = {
        {
            header = '👷 HH Hireable Train Drivers',
            txt = enabled and ('Level %s | Drivers %s/%s | Every %s min: $%s-$%s | +%s XP'):format(level, total, cap, interval, latestDriverInfo.projectedPayMin or 0, latestDriverInfo.projectedPayMax or 0, latestDriverInfo.projectedXP or 0) or 'Hireable drivers are disabled in config.',
            isMenuHeader = true
        }
    }

    if enabled then
        local cfg = Config.HiredDrivers or {}
        local order = latestDriverInfo.order or cfg.order or {}
        local grades = latestDriverInfo.grades or cfg.grades or {}

        for _, gradeId in ipairs(order) do
            local grade = grades[gradeId]
            if grade then
                local count = getDriverCountFromInfo(latestDriverInfo, gradeId)
                local unlock = tonumber(grade.unlockLevel or 1) or 1
                local locked = level < unlock
                local full = total >= cap
                local title = locked and ('🔒 %s'):format(grade.label or gradeId) or ('Hire %s'):format(grade.label or gradeId)
                local status = ('Owned: %s | Unlock L%s | Cost %s | Pays $%s-$%s / %s min | +%s XP'):format(count, unlock, driverMoneyText(grade.cost), grade.payMin or 0, grade.payMax or 0, interval, grade.xp or 0)
                local disabled = locked or full
                if full and not locked then
                    status = status .. ' | Roster full'
                end
                menu[#menu + 1] = {
                    header = title,
                    txt = ((grade.description or 'Hire another AI rail driver.') .. ' | ' .. status),
                    disabled = disabled,
                    params = not disabled and { event = 'hh_train:client:hireDriver', args = gradeId } or nil
                }

                if count > 0 then
                    menu[#menu + 1] = {
                        header = ('Release One %s'):format(grade.label or gradeId),
                        txt = 'Removes one hired driver. No refund. Use this if you want to rebalance your roster.',
                        params = { event = 'hh_train:client:fireDriver', args = gradeId }
                    }
                end
            end
        end
    end

    menu[#menu + 1] = {
        header = 'Back to Rail Menu',
        params = { event = 'hh_train:client:openMenu' }
    }
    menu[#menu + 1] = {
        header = 'Close',
        params = { event = 'qb-menu:client:closeMenu' }
    }

    if Config.UseQbMenu and GetResourceState('qb-menu') == 'started' then
        exports['qb-menu']:openMenu(menu)
    else
        notify('qb-menu is not started. Driver info printed to F8.', 'primary', 6500)
        print(('^5[hh_train]^7 Drivers %s/%s every %s min projected $%s-$%s XP %s'):format(total, cap, interval, latestDriverInfo.projectedPayMin or 0, latestDriverInfo.projectedPayMax or 0, latestDriverInfo.projectedXP or 0))
    end
end

local function openDriverMenu()
    TriggerServerEvent('hh_train:server:requestDriverInfo')
end

local function closeQbMenu()
    if Config.UseQbMenu and GetResourceState('qb-menu') == 'started' then
        pcall(function() exports['qb-menu']:closeMenu() end)
        TriggerEvent('qb-menu:client:closeMenu')
    end
end

local function openMenuWithProfile(data)
    profile = data or profile

    local currentLevel = tonumber(profile.level or 1) or 1
    local cap = getLevelSpeedCap(currentLevel)
    local menu = {
        {
            header = '🚆 HH Train Dispatcher',
            txt = ('Level %s | XP %s | Cruise cap %s | Max %s'):format(currentLevel, profile.xp or 0, speedDisplayText(cap.cruise), speedDisplayText(cap.max)),
            isMenuHeader = true
        }
    }

    if activeRouteId then
        local route = getRoute()
        local stop = getCurrentStop()
        menu[#menu + 1] = {
            header = 'Current Job',
            txt = ('%s | Stop %s/%s%s'):format(route and route.label or activeRouteId, currentStopIndex or 1, route and #(route.stops or {}) or '?', stop and (' | Next: ' .. (stop.label or 'Station')) or ''),
            isMenuHeader = true
        }

        menu[#menu + 1] = {
            header = 'Enter Engine Cab',
            txt = 'Warp into the driver seat of your active job train.',
            params = { event = 'hh_train:client:enterCab' }
        }
        menu[#menu + 1] = {
            header = 'Service Current Stop',
            txt = 'Use after the train auto-stops at the station.',
            params = { event = 'hh_train:client:serviceStop' }
        }
        menu[#menu + 1] = {
            header = cruiseEnabled and 'Turn Cruise Control Off' or 'Turn Cruise Control On',
            txt = cruiseEnabled and ('Holding %s %s.'):format(speedDisplayText(cruiseTargetSpeed), getDirectionLabel()) or ('Hold your level-capped cruise speed. Keybind: B.'):format(speedDisplayText(getRouteCruiseSpeed())),
            params = { event = 'hh_train:client:toggleCruise' }
        }
        if Config.ReverseEnabled then
            local reverseText = reverseMode and 'Stop and return to forward direction. Keybind: R.' or 'Stop first, then toggle direction. Keybind: R.'
            if not reverseMode and Config.ReverseMatchForwardSpeed == true then
                reverseText = 'Stop first, then reverse at your normal level/route speed cap. Keybind: R.'
            end
            menu[#menu + 1] = {
                header = reverseMode and 'Switch Direction: Forward' or 'Switch Direction: Reverse',
                txt = reverseText,
                params = { event = 'hh_train:client:toggleReverse' }
            }
        end
        menu[#menu + 1] = {
            header = 'Brake / Stop Train',
            txt = 'Applies train brake immediately.',
            params = { event = 'hh_train:client:stopTrain' }
        }
        menu[#menu + 1] = {
            header = 'Where Is My Stop?',
            txt = 'Prints train/stop distance info to F8 for tuning.',
            params = { event = 'hh_train:client:debugWhere' }
        }
        menu[#menu + 1] = {
            header = 'End Job + Delete Train',
            txt = 'Clears passengers, removes blips, deletes the train, and ends the active route.',
            params = { event = 'hh_train:client:endRoute' }
        }
    else
        menu[#menu + 1] = {
            header = 'Start / Select Route',
            txt = 'Open the level-unlocked route list. All routes return to the service station.',
            params = { event = 'hh_train:client:openRouteUnlocks' }
        }
        menu[#menu + 1] = {
            header = 'Conductor Level + Speed Unlocks',
            txt = 'Show current XP, level, route unlocks, and speed cap.',
            params = { event = 'hh_train:client:showConductorLevel' }
        }
    end

    if Config.HiredDrivers and Config.HiredDrivers.enabled then
        local drivers = profile.drivers or {}
        menu[#menu + 1] = {
            header = 'Hireable Train Drivers',
            txt = ('AI drivers: %s/%s | Every %s min | projected $%s-$%s'):format(drivers.total or 0, drivers.cap or 0, drivers.intervalMinutes or (Config.HiredDrivers.payoutIntervalMinutes or 20), drivers.projectedPayMin or 0, drivers.projectedPayMax or 0),
            params = { event = 'hh_train:client:openDriverMenu' }
        }
    end

    menu[#menu + 1] = {
        header = 'Close',
        params = { event = 'qb-menu:client:closeMenu' }
    }

    if Config.UseQbMenu and GetResourceState('qb-menu') == 'started' then
        exports['qb-menu']:openMenu(menu)
    else
        notify('qb-menu is not started. Use /trainroutes, /traincab, /trainservice, /trainreturn.', 'error', 9500)
    end
end

local function buildRouteMenu()
    if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
        QBCore.Functions.TriggerCallback('hh_train:server:getProfile', function(data)
            openMenuWithProfile(data)
        end)
    else
        TriggerServerEvent('hh_train:server:requestProfile')
        Wait(150)
        openMenuWithProfile(profile)
    end
end

local function spawnDispatcher()
    local cfg = Config.Dispatcher
    if not cfg or dispatcherPed then return end

    local ok, model = loadModel(cfg.model, 8000)
    if not ok then
        print(('[%s] Failed to load dispatcher model: %s'):format(Config.ResourcePrefix, tostring(cfg.model)))
        return
    end

    local coords = cfg.coords
    local spawnZ = coords.z
    if cfg.groundSnap ~= false then
        local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 2.0, false)
        if found then spawnZ = groundZ end
    end

    -- Dispatcher height tuning. Negative zOffset fixes floating NPCs without moving the route/train spawn.
    spawnZ = spawnZ + (tonumber(cfg.zOffset or 0.0) or 0.0)

    dispatcherPed = CreatePed(4, model, coords.x, coords.y, spawnZ, coords.w, false, true)
    SetEntityAsMissionEntity(dispatcherPed, true, true)
    SetEntityHeading(dispatcherPed, coords.w)
    SetBlockingOfNonTemporaryEvents(dispatcherPed, true)
    SetPedCanRagdoll(dispatcherPed, false)
    SetPedDiesWhenInjured(dispatcherPed, false)
    SetEntityInvincible(dispatcherPed, true)
    FreezeEntityPosition(dispatcherPed, true)

    if cfg.scenario then
        TaskStartScenarioInPlace(dispatcherPed, cfg.scenario, 0, true)
    end

    if cfg.blip and cfg.blip.enabled then
        dispatcherBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
        SetBlipSprite(dispatcherBlip, cfg.blip.sprite or 795)
        SetBlipDisplay(dispatcherBlip, 4)
        SetBlipScale(dispatcherBlip, cfg.blip.scale or 0.75)
        SetBlipColour(dispatcherBlip, cfg.blip.color or 46)
        SetBlipAsShortRange(dispatcherBlip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(cfg.blip.label or 'HH Rail Authority')
        EndTextCommandSetBlipName(dispatcherBlip)
    end

    if Config.UseQbTarget and GetResourceState('qb-target') == 'started' then
        local targetOptions = {
            {
                icon = 'fas fa-train',
                label = 'Talk to Train Dispatcher',
                action = function()
                    buildRouteMenu()
                end
            }
        }

        if not (Config.DispatcherMenu and Config.DispatcherMenu.cleanTarget == true) and Config.HiredDrivers and Config.HiredDrivers.enabled then
            targetOptions[#targetOptions + 1] = {
                icon = 'fas fa-user-tie',
                label = 'Manage Hired Train Drivers',
                action = function()
                    openDriverMenu()
                end
            }
        end

        exports['qb-target']:AddTargetEntity(dispatcherPed, {
            options = targetOptions,
            distance = 2.5
        })
    end
end

CreateThread(function()
    Wait(1200)
    spawnDispatcher()
    registerPassengerTargets()
    TriggerServerEvent('hh_train:server:requestActiveTrains')
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if dispatcherPed and DoesEntityExist(dispatcherPed) and (not Config.UseQbTarget or GetResourceState('qb-target') ~= 'started') then
            local ped = PlayerPedId()
            local pcoords = GetEntityCoords(ped)
            local dcoords = GetEntityCoords(dispatcherPed)
            local dist = #(pcoords - dcoords)

            if dist < 10.0 then
                sleep = 0
                draw3DText(vector3(dcoords.x, dcoords.y, dcoords.z + 1.05), '~p~HH Rail Authority~s~\nPress ~g~E~s~ to open conductor menu')
                if dist < 2.4 and IsControlJustPressed(0, 38) then
                    buildRouteMenu()
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterNetEvent('hh_train:client:receiveProfile', function(data)
    profile = data or profile
end)

RegisterNetEvent('hh_train:client:openMenu', function()
    buildRouteMenu()
end)

RegisterNetEvent('hh_train:client:openRouteUnlocks', function()
    openRouteUnlocks()
end)

RegisterNetEvent('hh_train:client:showConductorLevel', function()
    if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
        QBCore.Functions.TriggerCallback('hh_train:server:getProfile', function(data)
            showConductorLevel(data)
        end)
    else
        TriggerServerEvent('hh_train:server:requestProfile')
        Wait(150)
        showConductorLevel(profile)
    end
end)

RegisterNetEvent('hh_train:client:debugWhere', function()
    printTrainWhere()
end)


RegisterNetEvent('hh_train:client:openDriverMenu', function()
    openDriverMenu()
end)

RegisterNetEvent('hh_train:client:refreshDriverMenu', function(info)
    openDriverMenuWithInfo(info)
end)

RegisterNetEvent('hh_train:client:hireDriver', function(gradeId)
    TriggerServerEvent('hh_train:server:hireDriver', gradeId)
end)

RegisterNetEvent('hh_train:client:fireDriver', function(gradeId)
    TriggerServerEvent('hh_train:server:fireDriver', gradeId)
end)


RegisterNetEvent('hh_train:client:requestStartRoute', function(routeId)
    if Config.CloseNpcMenuOnRouteStart ~= false then
        closeQbMenu()
    end
    TriggerServerEvent('hh_train:server:startRoute', routeId)
end)

RegisterNetEvent('hh_train:client:startRoute', function(routeId, token)
    local route = Config.Routes[routeId]
    if not route then return end

    hardCleanup(false)

    activeRouteId = routeId
    activeToken = token
    currentStopIndex = 1
    routeFinished = false
    departureSlowUntil = 0
    departureStopCoords = nil
    manualSpeed = 0.0
    cruiseEnabled = false
    cruiseTargetSpeed = 0.0
    reverseMode = false

    activeTrain = spawnTrainForRoute(route)
    if not activeTrain then
        notify('Train spawn failed. Check F8 for missing train carriage hashes. This build preloads the known hashes and falls back to the working metro variation when long cars are unavailable.', 'error', 10000)
        TriggerServerEvent('hh_train:server:endRoute', token, 'Train spawn failed, route cleared.')
        activeRouteId = nil
        activeToken = nil
        return
    end

    registerActiveTrainWithServer()
    activeTrainBlipHidden = false
    createActiveTrainBlip(activeTrain, route)

    if Config.AutoPutPlayerInTrainCab then
        putPlayerInTrainCab(true)
    end

    local firstStop = route.stops[currentStopIndex]
    createStopBlip(firstStop)
    notify(('Train spawned for %s on %s rail. Level %s speed cap: cruise %s / max %s.'):format(route.label, getRouteTrackType(route) == 'metro' and 'metro/subway' or 'surface/freight', profile.level or 1, speedDisplayText(getLevelSpeedCap(profile.level or 1).cruise), speedDisplayText(getLevelSpeedCap(profile.level or 1).max)), 'success', 10000)
end)

RegisterNetEvent('hh_train:client:advanceStop', function(nextStopIndex)
    local route = getRoute()
    if not route then return end

    local previousStop = route.stops[currentStopIndex]
    departureStopCoords = previousStop and getStopServiceCoords(previousStop) or nil
    departureSlowUntil = GetGameTimer() + (Config.DepartureSlowTimeMs or 22000)

    currentStopIndex = nextStopIndex
    local stop = route.stops[currentStopIndex]
    if stop then
        createStopBlip(stop)
        if Config.AutoResumeAfterStop then
            resumeTrain()
        else
            forceTrainStop()
            notify(('Next stop marked: %s. Throttle with W, press B for cruise, or R for reverse if you overshoot.'):format(stop.label), 'primary', 8500)
        end
    end
end)

RegisterNetEvent('hh_train:client:routeFinished', function()
    routeFinished = true
    forceTrainStop()
    cleanupStopBlip()
    cleanupActiveTrainBlip()

    if Config.DeleteTrainOnJobEnd ~= false then
        local delay = tonumber(Config.DeleteTrainOnJobEndDelay or 1500) or 1500
        local thisToken = activeToken
        notify(('Route complete. Auto-deleting train and clearing job in %.1f seconds.'):format(delay / 1000.0), 'success', 6500)
        SetTimeout(delay, function()
            if routeFinished and activeToken and activeToken == thisToken then
                hardCleanup(true, 'Route complete. Train deleted and job cleared.')
            end
        end)
    else
        notify('Route complete. Use End Job + Delete Train from the dispatcher menu or /trainreturn.', 'success', 8500)
    end
end)

RegisterNetEvent('hh_train:client:resumeTrain', resumeTrain)
RegisterNetEvent('hh_train:client:stopTrain', stopTrain)
RegisterNetEvent('hh_train:client:toggleCruise', toggleTrainCruise)
RegisterNetEvent('hh_train:client:toggleReverse', toggleReverseMode)
RegisterNetEvent('hh_train:client:serviceStop', serviceCurrentStop)
RegisterNetEvent('hh_train:client:enterCab', function()
    putPlayerInTrainCab(false)
end)

RegisterNetEvent('hh_train:client:updateActiveTrains', function(trains)
    activeJobTrains = {}
    for _, data in ipairs(trains or {}) do
        if data and data.owner and data.netId then
            activeJobTrains[tonumber(data.owner)] = data
        end
    end
end)

RegisterNetEvent('hh_train:client:passengerSeatsChanged', function(owner, seats)
    owner = tonumber(owner)
    if owner and activeJobTrains[owner] then
        activeJobTrains[owner].seats = seats or {}
    end
end)

RegisterNetEvent('hh_train:client:passengerSeatApproved', function(owner, token, netId, seatIndex)
    owner = tonumber(owner)
    seatIndex = tonumber(seatIndex)

    if passengerState.active then
        leavePassengerSeat(true, 'Switching passenger seats.')
        Wait(250)
    end

    local train = waitForTrainEntity(netId, 4500)
    if not train then
        notify('Could not find the job train entity yet. Try boarding again closer to the train.', 'error', 7500)
        TriggerServerEvent('hh_train:server:releasePassengerSeat', owner, token, seatIndex)
        return
    end

    local dist = #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(train))
    if dist > (Config.PassengerBoardDistance or 14.0) + 3.0 then
        notify('You moved too far from the train before boarding completed.', 'error', 6500)
        TriggerServerEvent('hh_train:server:releasePassengerSeat', owner, token, seatIndex)
        return
    end

    if not attachPassengerToTrain(train, seatIndex) then
        notify('Passenger attach failed. Try standing closer to the train door/platform.', 'error', 7500)
        TriggerServerEvent('hh_train:server:releasePassengerSeat', owner, token, seatIndex)
        return
    end

    passengerState = {
        active = true,
        owner = owner,
        token = token,
        netId = netId,
        seatIndex = seatIndex
    }

    local seatCfg = getPassengerSeatConfig(seatIndex)
    notify(('Boarded HH Metro: %s. Use /trainexit or press F to leave.'):format(seatCfg.label or ('Seat ' .. seatIndex)), 'success', 8500)
end)

RegisterNetEvent('hh_train:client:forceLeavePassengerSeat', function(reason)
    leavePassengerSeat(false, reason or 'Passenger seat released.')
end)

RegisterNetEvent('hh_train:client:boardPassengerSeat', function(data)
    requestPassengerBoard(data and data.seat or nil)
end)

RegisterNetEvent('hh_train:client:openPassengerSeatSelector', function()
    openPassengerSeatSelector()
end)

RegisterNetEvent('hh_train:client:selectPassengerSeat', function(data)
    data = data or {}
    requestPassengerBoard(data.seat, nil, data.strict == true, true)
end)

RegisterNetEvent('hh_train:client:leavePassengerSeat', function()
    leavePassengerSeat(true)
end)

RegisterNetEvent('hh_train:client:checkPassengerSeats', function()
    printPassengerSeats()
end)

RegisterNetEvent('hh_train:client:endRoute', function()
    closeQbMenu()
    hardCleanup(true, 'Train deleted. Route cleared.')
end)

RegisterCommand('trainmenu', function()
    buildRouteMenu()
end, false)

RegisterCommand('trainroute', function(_, args)
    local routeId = args and args[1]
    if not routeId or routeId == '' then
        local routeList = {}
        for _, id in ipairs(Config.RouteOrder or {}) do
            if shouldShowRoute(Config.Routes[id]) then routeList[#routeList + 1] = id end
        end
        notify(('Pick a route: %s'):format(table.concat(routeList, ', ')), 'primary', 9000)
        return
    end

    if Config.Routes[routeId] then
        TriggerServerEvent('hh_train:server:startRoute', routeId)
    else
        local routeList = {}
        for _, id in ipairs(Config.RouteOrder or {}) do
            if shouldShowRoute(Config.Routes[id]) then routeList[#routeList + 1] = id end
        end
        notify(('Unknown route. Use /trainroute with: %s'):format(table.concat(routeList, ', ')), 'error', 9000)
    end
end, false)


RegisterCommand('trainvar', function(_, args)
    local variation = args and tonumber(args[1]) or nil
    if not variation then
        notify('Usage: /trainvar 21  | 24/25/26 spawned freight on this build, so v13 rejects them for metro routes.', 'primary', 9000)
        return
    end

    local route = Config.Routes and Config.Routes.metro_full_loop
    if not route then
        notify('metro_full_loop route is missing.', 'error')
        return
    end

    route.trainVariation = variation
    Config.MetroTrainVariation = variation
    Config.MetroLongVariation = variation
    notify(('Testing train variation %s with metro model validation. Freight-looking results will be rejected.'):format(variation), 'primary', 9000)
    TriggerServerEvent('hh_train:server:startRoute', 'metro_full_loop')
end, false)

RegisterCommand('trainmetro', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_full_loop')
end, false)

RegisterCommand('trainloop', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_full_loop')
end, false)

RegisterCommand('trainoutbound', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_outbound')
end, false)

RegisterCommand('traininbound', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_inbound')
end, false)

RegisterCommand('trainfreight', function()
    TriggerServerEvent('hh_train:server:startRoute', 'freight_supply')
end, false)

RegisterCommand('trainresume', function()
    resumeTrain()
end, false)

RegisterCommand('trainbrake', function()
    stopTrain()
end, false)

RegisterCommand('trainreverse', function()
    toggleReverseMode()
end, false)

RegisterCommand('trainforward', function()
    setReverseMode(false, false)
end, false)

RegisterCommand('trainservice', function()
    serviceCurrentStop()
end, false)

RegisterCommand('trainwhere', function()
    printTrainWhere()
end, false)

RegisterCommand('trainslowdist', function(_, args)
    local meters = tonumber(args and args[1])
    if not meters then
        notify(('Slowdown %.0fm | Auto-stop brake %.0fm | final stop %.0fm | bank payouts=%s'):format(Config.SlowDistance or 135.0, Config.AutoStopBrakeDistance or 42.0, Config.AutoStopFinalDistance or 9.0, tostring(Config.PayType == 'bank')), 'primary', 8000)
        return
    end
    Config.SlowDistance = math.max(25.0, math.min(400.0, meters))
    notify(('Train slowdown distance set to %.0fm for this resource session. Put it in config.lua to make it permanent.'):format(Config.SlowDistance), 'success', 8500)
end, false)

RegisterCommand('trainreturn', function()
    hardCleanup(true, 'Train deleted. Route cleared.')
end, false)

RegisterCommand('traincab', function()
    putPlayerInTrainCab(false)
end, false)

RegisterCommand('trainpassenger', function()
    requestPassengerBoard(nil)
end, false)

RegisterCommand('trainseat', function(_, args)
    local seat = args and tonumber(args[1]) or nil
    if seat and (seat < 1 or seat > (Config.PassengerSeatCount or 8)) then
        notify(('Use /trainseat 1-%s'):format(Config.PassengerSeatCount or 8), 'error')
        return
    end
    requestPassengerBoard(seat, nil, seat ~= nil, true)
end, false)

RegisterCommand('trainseatmenu', function()
    openPassengerSeatSelector()
end, false)

RegisterCommand('trainseatsel', function()
    openPassengerSeatSelector()
end, false)

RegisterCommand('trainseats', function()
    printPassengerSeats()
end, false)

RegisterCommand('trainseatpos', function(_, args)
    printPassengerSeatPosition(args and args[1] or 1)
end, false)

RegisterCommand('trainseatcfg', function(_, args)
    printPassengerSeatConfigLine(args and args[1] or nil)
end, false)

RegisterCommand('trainseatnudge', function(_, args)
    nudgePassengerSeat(args or {})
end, false)

RegisterCommand('trainseatreset', function(_, args)
    resetPassengerSeatNudge(args and args[1] or nil)
end, false)


RegisterCommand('traincars', function()
    if Config.TrainCarDebugCommand == false then return end
    printTrainCars()
end, false)

RegisterCommand('trainblip', function()
    toggleActiveTrainBlip()
end, false)



local function getNextRouteUnlockText(level)
    level = tonumber(level or 1) or 1
    local bestRoute, bestLevel = nil, nil
    for _, routeId in ipairs(Config.RouteOrder or {}) do
        local route = Config.Routes and Config.Routes[routeId]
        if route and shouldShowRoute(route) then
            local minLevel = tonumber(route.minLevel or 1) or 1
            if minLevel > level and (not bestLevel or minLevel < bestLevel) then
                bestLevel = minLevel
                bestRoute = route
            end
        end
    end
    if bestRoute and bestLevel then
        return ('Next route unlock: L%s %s'):format(bestLevel, bestRoute.label or 'Unknown')
    end
    return 'All listed metro routes unlocked.'
end

showConductorLevel = function(data)
    profile = data or profile
    local cap = getLevelSpeedCap(profile.level or 1)
    notify(('Conductor Level %s | XP %s | Rank: %s | Cruise cap %s | Manual max %s | %s'):format(profile.level or 1, profile.xp or 0, cap.label or 'Rail Operator', speedDisplayText(cap.cruise), speedDisplayText(cap.max), getNextRouteUnlockText(profile.level or 1)), 'primary', 11000)
end


RegisterCommand('traindrivers', function()
    openDriverMenu()
end, false)

RegisterCommand('trainhires', function()
    openDriverMenu()
end, false)

RegisterCommand('trainunlocks', function()
    openRouteUnlocks()
end, false)

RegisterCommand('trainroutes', function()
    openRouteUnlocks()
end, false)

RegisterCommand('trainairport', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_airport_connector')
end, false)

RegisterCommand('trainexpress', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_downtown_express')
end, false)

RegisterCommand('trainsecurity', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_late_night_security')
end, false)

RegisterCommand('trainmaintenance', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_maintenance_inspection')
end, false)


RegisterCommand('trainlegendary', function()
    TriggerServerEvent('hh_train:server:startRoute', 'metro_legendary_50mph_service')
end, false)

RegisterCommand('trainlevel', function()
    if QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback then
        QBCore.Functions.TriggerCallback('hh_train:server:getProfile', function(data)
            showConductorLevel(data)
        end)
    else
        TriggerServerEvent('hh_train:server:requestProfile')
        Wait(150)
        showConductorLevel(profile)
    end
end, false)

RegisterCommand('trainexit', function()
    leavePassengerSeat(true)
end, false)

RegisterCommand('traincruise', function(_, args)
    if args and args[1] then
        local speed = commandSpeedToNative(args[1])
        if speed then
            if Config.AutoPutPlayerInTrainCab and not isDrivingJobTrain() then
                putPlayerInTrainCab(true)
            end
            if speed < 0.0 then
                if not reverseMode and not setReverseMode(true, true) then
                    notify('Stop the train first, then use /traincruise -5 for reverse cruise.', 'error', 6500)
                    return
                end
                setCruiseState(true, math.abs(speed))
            else
                if reverseMode and not setReverseMode(false, true) then
                    notify('Stop the train first, then switch back to forward cruise.', 'error', 6500)
                    return
                end
                setCruiseState(true, speed)
            end
            return
        end
    end
    toggleTrainCruise()
end, false)

RegisterCommand('trainspeed', function(_, args)
    local speed = args and commandSpeedToNative(args[1])
    if not speed then
        notify('Usage: /trainspeed 50 or /trainspeed -5 for reverse. Speeds are MPH.', 'primary')
        return
    end
    setCruiseState(false, nil, true)
    if speed < 0.0 then
        if not reverseMode and not setReverseMode(true, true) then
            notify('Stop the train first, then use /trainspeed -5 for reverse.', 'error', 6500)
            return
        end
        applyTrainSpeed(math.abs(speed))
    else
        if reverseMode and not setReverseMode(false, true) then
            notify('Stop the train first, then switch back to forward.', 'error', 6500)
            return
        end
        applyTrainSpeed(speed)
    end
    notify(('Manual train speed set to %s %s.'):format(speedDisplayText(manualSpeed), getDirectionLabel()), 'success')
end, false)

RegisterKeyMapping('traincruise', 'HH Train: Toggle cruise control', 'keyboard', 'B')
RegisterKeyMapping('trainreverse', 'HH Train: Toggle reverse/forward', 'keyboard', 'R')

-- Player-driven train controls.
CreateThread(function()
    while true do
        local sleep = 1000

        if Config.ManualDriveEnabled and activeTrain and DoesEntityExist(activeTrain) and activeRouteId then
            if isDrivingJobTrain() and not servicingStop and not routeFinished then
                sleep = 0

                if Config.ShowTrainControlHelp then
                    local speedText = (' | Dir: %s | Speed: %s%s'):format(getDirectionLabel(), speedDisplayText(manualSpeed), cruiseEnabled and (' | Cruise %s'):format(speedDisplayText(cruiseTargetSpeed)) or '')
                    drawHelpText((Config.TrainControlHelpText or 'W throttle | S brake | B cruise | R reverse') .. speedText)
                end

                local matchReverse = reverseMode and Config.ReverseMatchForwardSpeed == true
                local throttleRate = (reverseMode and not matchReverse)
                    and (Config.ReverseThrottleRate or Config.ManualThrottleRate or 0.10)
                    or (Config.ManualThrottleRate or 0.18)
                local brakeRate = (reverseMode and not matchReverse)
                    and (Config.ReverseBrakeRate or Config.ManualBrakeRate or 0.36)
                    or (Config.ManualBrakeRate or 0.34)
                local emergencyRate = Config.EmergencyBrakeRate or 0.85
                local limit = getSpeedLimitForCurrentPosition()

                if limit <= 0.0 then
                    if manualSpeed > 0.0 or cruiseEnabled then
                        forceTrainStop()
                    end
                elseif IsControlPressed(0, 71) then -- W / vehicle accelerate
                    if cruiseEnabled then setCruiseState(false, nil, true) end
                    applyTrainSpeed(manualSpeed + throttleRate)
                elseif IsControlPressed(0, 72) then -- S / vehicle brake
                    if cruiseEnabled then setCruiseState(false, nil, true) end
                    applyTrainSpeed(manualSpeed - brakeRate)
                elseif IsControlPressed(0, 76) then -- SPACE / handbrake
                    if cruiseEnabled then setCruiseState(false, nil, true) end
                    applyTrainSpeed(manualSpeed - emergencyRate)
                elseif cruiseEnabled then
                    local clampedCruise = clamp(cruiseTargetSpeed, Config.MinCruiseSpeed or 2.0, limit)
                    if clampedCruise ~= cruiseTargetSpeed then
                        cruiseTargetSpeed = clampedCruise
                    end
                    manualSpeed = cruiseTargetSpeed
                    setTrainMotion(cruiseTargetSpeed)
                end
            end
        end

        Wait(sleep)
    end
end)

-- Stop/platform safety and servicing.
CreateThread(function()
    while true do
        local sleep = 1000

        if activeTrain and DoesEntityExist(activeTrain) and activeRouteId and not routeFinished then
            local route = getRoute()
            local stop = getCurrentStop()
            if route and stop then
                sleep = 250
                local stopCoords = getStopServiceCoords(stop)
                local trainCoords = GetEntityCoords(activeTrain)
                local dist = stopCoords and #(trainCoords - stopCoords) or 999999.0
                local speed = math.abs(getTrainSpeedSafe())
                local serviceRadius = getStopServiceRadius(stop)
                local assistRadius = getStopAssistRadius(stop)
                local autoStopBrakeRadius = getAutoStopBrakeDistance(route)
                local autoStopFinalRadius = getAutoStopFinalDistance(route)
                local hardStopRadius = shouldAutoStopAtStations() and autoStopFinalRadius or (Config.StopDistance or 35.0)

                if shouldAutoSlowNearStops() and dist <= getApproachSlowDistance(route) and dist > autoStopBrakeRadius then
                    local gradualLimit = getSpeedLimitForCurrentPosition()
                    if cruiseEnabled and cruiseTargetSpeed > gradualLimit then
                        cruiseTargetSpeed = gradualLimit
                        manualSpeed = gradualLimit
                        setTrainMotion(gradualLimit)
                    elseif manualSpeed > gradualLimit then
                        applyTrainSpeed(gradualLimit)
                    end
                end

                if shouldAutoStopAtStations() and not reverseMode then
                    local creepSpeed = getAutoStopCreepSpeed(route)
                    if dist <= autoStopFinalRadius then
                        if speed > (Config.AutoStopMinTriggerSpeed or 0.35) or manualSpeed > 0.0 or cruiseEnabled then
                            forceTrainStop()
                            local now = GetGameTimer()
                            if Config.AutoStopNotify and now - lastAutoStopNotice > 3500 then
                                lastAutoStopNotice = now
                                notify(('Auto-stopped at %s. Press E to complete station service.'):format(stop.label or 'station'), 'success', 4500)
                            end
                        end
                    elseif dist <= autoStopBrakeRadius then
                        local gradualLimit = math.max(creepSpeed, getSpeedLimitForCurrentPosition())
                        if cruiseEnabled and cruiseTargetSpeed > gradualLimit then
                            cruiseTargetSpeed = gradualLimit
                            manualSpeed = gradualLimit
                            setTrainMotion(gradualLimit)
                        elseif manualSpeed > gradualLimit then
                            applyTrainSpeed(gradualLimit)
                        end
                    end
                end

                local inHardStop = dist <= hardStopRadius
                local inServiceZone = dist <= serviceRadius
                local inAssistZone = Config.EnableOffLineStopAssist and dist <= assistRadius and speed <= (Config.ServiceMaxSpeed or 0.8)

                if shouldHardStopAtWaypoint() and inHardStop and not (reverseMode and Config.ReverseCanExitPlatformStop) then
                    forceTrainStop()
                end

                if inHardStop or inServiceZone or inAssistZone then
                    sleep = 0

                    if Config.DrawStopMarker then
                        DrawMarker(1, stop.coords.x, stop.coords.y, stop.coords.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 7.0, 7.0, 1.0, 120, 70, 255, 115, false, false, 2, false, nil, nil, false)
                    end

                    local actionText = 'Stop train, then press ~g~E~s~ to load/unload'
                    if speed <= (Config.ServiceMaxSpeed or 0.8) then
                        actionText = 'Press ~g~E~s~ to load/unload'
                    end
                    if inAssistZone and not inServiceZone then
                        actionText = actionText .. '\n~y~Nearby/parallel rail assist active~s~'
                    end

                    draw3DText(vector3(stop.coords.x, stop.coords.y, stop.coords.z + 1.5), ('~p~%s~s~\n%s'):format(stop.label, actionText))
                    if IsControlJustPressed(0, 38) then
                        serviceCurrentStop()
                    end
                end
            end
        end

        Wait(sleep)
    end
end)


-- Passenger seat maintenance. Keeps riders attached and lets them exit cleanly.
CreateThread(function()
    while true do
        local sleep = 1000

        if passengerState.active then
            sleep = 0
            local ped = PlayerPedId()
            local train = passengerState.netId and getTrainEntityFromNetId(passengerState.netId) or nil

            if not train or not DoesEntityExist(train) then
                leavePassengerSeat(false, 'The train is no longer available. Passenger seat released.')
            else
                DisableControlAction(0, 30, true) -- move left/right
                DisableControlAction(0, 31, true) -- move forward/back
                DisableControlAction(0, 22, true) -- jump
                DisableControlAction(0, 24, true) -- attack
                DisableControlAction(0, 25, true) -- aim
                DisableControlAction(0, 23, true) -- enter vehicle

                local anchor = getPassengerAnchorEntity(train, passengerState.seatIndex or 1)
                if not anchor or not DoesEntityExist(anchor) then anchor = train end

                if not IsEntityAttachedToEntity(ped, anchor) then
                    attachPassengerToTrain(train, passengerState.seatIndex or 1)
                end

                local anim = Config.PassengerSeatAnim or {}
                local dict = anim.dict or 'timetable@ron@ig_3_couch'
                local name = anim.name or 'base'
                if not IsEntityPlayingAnim(ped, dict, name, 3) then
                    playPassengerSeatAnim()
                end

                drawHelpText(('~p~HH Metro Passenger~s~ | Seat %s | Press ~g~F~s~ or use /trainexit to leave'):format(passengerState.seatIndex or '?'))

                if IsControlJustPressed(0, Config.PassengerExitKey or 75) or IsDisabledControlJustPressed(0, Config.PassengerExitKey or 75) then
                    leavePassengerSeat(true)
                end
            end
        end

        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    if passengerState.active then
        leavePassengerSeat(false, 'Resource stopped. Passenger seat released.')
    end

    if dispatcherPed and DoesEntityExist(dispatcherPed) then
        DeleteEntity(dispatcherPed)
    end

    if dispatcherBlip and DoesBlipExist(dispatcherBlip) then
        RemoveBlip(dispatcherBlip)
    end

    cleanupStopBlip()
    cleanupActiveTrainBlip()

    if Config.DeleteTrainOnResourceStop then
        deleteTrain()
    end
end)
