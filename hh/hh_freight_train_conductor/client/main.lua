local QBCore = nil
local activeTrain = nil
local activeTrainNetId = nil
local currentSpeedMph = 0.0
local manualDriveEnabled = false
local exitStopHandled = false
local dispatchPed = nil
local dispatchTargetAdded = false
local activeTrainTargetAdded = false
local activeSpawnForward = true
local lastTrackControlAt = 0
local dispatchBlip = nil
local stationBlips = {}
local activeFreightJob = nil
local lastJobHubPayload = nil
local nextAutoServiceAllowedAt = 0


local function debugPrint(msg)
    if Config.Debug then
        print(('[hh_freight_train_conductor][client] %s'):format(msg))
    end
end

local function getCore()
    if QBCore then return QBCore end
    if Config.UseQBCoreNotify and GetResourceState('qb-core') == 'started' then
        local ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and core then
            QBCore = core
        end
    end
    return QBCore
end

local function notify(message, msgType)
    local core = getCore()
    if core and core.Functions and core.Functions.Notify then
        core.Functions.Notify(message, msgType or 'primary')
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(message)
    EndTextCommandThefeedPostTicker(false, false)
end

RegisterNetEvent('hh_freight_train_conductor:client:notify', function(message, msgType)
    notify(message, msgType)
end)

local function drawText3D(x, y, z, text)
    local onScreen, sx, sy = World3dToScreen2d(x, y, z)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    DrawText(sx, sy)

    local factor = (#text) / 370
    DrawRect(sx, sy + 0.0125, 0.015 + factor, 0.03, 0, 0, 0, 120)
end

local function drawTopLeft(text)
    SetTextFont(4)
    SetTextScale(0.35, 0.35)
    SetTextColour(255, 255, 255, 225)
    SetTextOutline()
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(0.015, 0.73)
end

local function mphToGameSpeed(mph)
    -- GTA train speed is close enough to meters-per-second for command tuning.
    return tonumber(mph or 0.0) * 0.44704
end

local function clamp(value, minValue, maxValue)
    value = tonumber(value or 0.0) or 0.0
    if value < minValue then return minValue end
    if value > maxValue then return maxValue end
    return value
end

local function shallowCopyTable(tbl)
    local out = {}
    if type(tbl) == 'table' then
        for k, v in pairs(tbl) do
            out[k] = v
        end
    end
    return out
end

local function mergeSpawnOptions(base, override)
    local out = shallowCopyTable(base)
    if type(override) == 'table' then
        for k, v in pairs(override) do
            out[k] = v
        end
    end
    return out
end

local function normalizeHeading(heading)
    heading = tonumber(heading or 0.0) or 0.0
    heading = heading % 360.0
    if heading < 0.0 then heading = heading + 360.0 end
    return heading
end

local function headingDifference(a, b)
    a = normalizeHeading(a)
    b = normalizeHeading(b)
    local diff = math.abs(a - b) % 360.0
    if diff > 180.0 then diff = 360.0 - diff end
    return diff
end

local function bearingBetweenCoords(fromCoords, toCoords)
    if not fromCoords or not toCoords then return nil end
    local dx = (tonumber(toCoords.x) or 0.0) - (tonumber(fromCoords.x) or 0.0)
    local dy = (tonumber(toCoords.y) or 0.0) - (tonumber(fromCoords.y) or 0.0)
    if math.abs(dx) < 0.001 and math.abs(dy) < 0.001 then return nil end

    -- GTA/FiveM heading: 0 = north/+Y, 90 = east/+X.
    return normalizeHeading(math.deg(math.atan(dx, dy)))
end

local function resolveSpawnFacingOptions(stationIndex, spawnOptions)
    spawnOptions = shallowCopyTable(spawnOptions or {})

    local autoCfg = Config.Job and Config.Job.autoFaceNextStop
    local autoEnabled = true
    if type(autoCfg) == 'table' then
        autoEnabled = autoCfg.enabled ~= false
    elseif autoCfg == false then
        autoEnabled = false
    else
        autoCfg = {}
    end

    if spawnOptions.autoFaceNextStop == false or spawnOptions.lockSpawnDirection == true then
        return spawnOptions
    end

    local faceStationIndex = spawnOptions.faceStationIndex or spawnOptions.faceStation or spawnOptions.nextStationIndex
    if not autoEnabled and spawnOptions.autoFaceNextStop ~= true then
        return spawnOptions
    end
    if not faceStationIndex then
        return spawnOptions
    end

    local station = Config.Stations and Config.Stations[tonumber(stationIndex) or 0]
    local nextStation = Config.Stations and Config.Stations[tonumber(faceStationIndex) or 0]
    if not station or not station.coords or not nextStation or not nextStation.coords then
        return spawnOptions
    end

    local targetHeading = bearingBetweenCoords(station.coords, nextStation.coords)
    if not targetHeading then
        return spawnOptions
    end

    local baseHeading = normalizeHeading(station.coords.w or 0.0)
    local oppositeHeading = normalizeHeading(baseHeading + 180.0)
    local baseDiff = headingDifference(baseHeading, targetHeading)
    local oppositeDiff = headingDifference(oppositeHeading, targetHeading)
    local chosenHeading = baseDiff <= oppositeDiff and baseHeading or oppositeHeading

    local preferTrackHeading = true
    local snapWithin = 95.0
    local defaultSpawnForward = true
    if type(autoCfg) == 'table' then
        preferTrackHeading = autoCfg.preferTrackHeading ~= false
        snapWithin = tonumber(autoCfg.snapToTrackWithinDegrees) or snapWithin
        defaultSpawnForward = autoCfg.defaultSpawnForward ~= false
    end

    if not preferTrackHeading or math.min(baseDiff, oppositeDiff) > snapWithin then
        chosenHeading = targetHeading
    end

    -- CreateMissionTrain's final cab direction depends on BOTH the rail segment and
    -- the forward boolean. Some Darnel departures need the same track heading but the
    -- opposite train direction, so route configs can override/flip spawnForward.
    if spawnOptions.spawnForward ~= nil then
        defaultSpawnForward = spawnOptions.spawnForward == true
    end
    if spawnOptions.flipSpawnForward == true or spawnOptions.invertSpawnForward == true then
        defaultSpawnForward = not defaultSpawnForward
    end

    spawnOptions.heading = normalizeHeading(chosenHeading + (tonumber(spawnOptions.autoFaceHeadingOffset or 0.0) or 0.0))
    spawnOptions.headingOffset = 0.0
    spawnOptions.spawnForward = defaultSpawnForward
    spawnOptions._autoFacedStationIndex = tonumber(faceStationIndex) or faceStationIndex

    return spawnOptions
end

local function loadModel(modelName)
    local model = joaat(modelName)
    if not IsModelInCdimage(model) then
        debugPrint(('model missing from cdimage: %s'):format(modelName))
        return false
    end

    RequestModel(model)
    local timeout = GetGameTimer() + 7000
    while not HasModelLoaded(model) do
        Wait(0)
        if GetGameTimer() > timeout then
            debugPrint(('timed out loading model: %s'):format(modelName))
            return false
        end
    end

    return true
end

local function loadTrainModels()
    for _, modelName in ipairs(Config.TrainModelsToLoad or {}) do
        loadModel(modelName)
    end
end

local function unloadTrainModels()
    for _, modelName in ipairs(Config.TrainModelsToLoad or {}) do
        SetModelAsNoLongerNeeded(joaat(modelName))
    end
end

local function setupTrainTracks()
    -- Main freight tracks. Some maps/resources need these switched on before mission trains behave.
    SwitchTrainTrack(0, true)
    SwitchTrainTrack(3, true)
    SetTrainTrackSpawnFrequency(0, 120000)
    SetTrainTrackSpawnFrequency(3, 120000)
    SetRandomTrains(false)
end

local function stationByIndex(index)
    index = tonumber(index or 1) or 1
    return Config.Stations[index], index
end

local function setActiveTrainSpeed(mph)
    if not activeTrain or not DoesEntityExist(activeTrain) then return end

    currentSpeedMph = tonumber(mph or 0.0) or 0.0
    local gameSpeed = mphToGameSpeed(currentSpeedMph)
    SetTrainSpeed(activeTrain, gameSpeed)
    SetTrainCruiseSpeed(activeTrain, gameSpeed)
end

local function rightVectorFromHeading(heading)
    local rad = math.rad(normalizeHeading(heading or 0.0))
    return math.cos(rad), -math.sin(rad)
end

local function getOffsetCoordsFromHeading(coords, heading, side, distance, zOffset)
    local rx, ry = rightVectorFromHeading(heading)
    local multiplier = side == 'left' and -1.0 or 1.0
    return {
        x = coords.x + (rx * distance * multiplier),
        y = coords.y + (ry * distance * multiplier),
        z = coords.z + (tonumber(zOffset or 0.0) or 0.0)
    }
end

local function deleteTrainEntityOnly(train)
    if train and DoesEntityExist(train) then
        SetTrainSpeed(train, 0.0)
        SetTrainCruiseSpeed(train, 0.0)
        DeleteMissionTrain(train)
    end
end


local function removeTrainCabTarget()
    if activeTrain and activeTrainTargetAdded and GetResourceState('qb-target') == 'started' then
        pcall(function()
            exports['qb-target']:RemoveTargetEntity(activeTrain)
        end)
    end
    activeTrainTargetAdded = false
end

local function deleteActiveTrain(showNotify)
    removeTrainCabTarget()

    if activeTrain and DoesEntityExist(activeTrain) then
        SetTrainSpeed(activeTrain, 0.0)
        SetTrainCruiseSpeed(activeTrain, 0.0)
        DeleteMissionTrain(activeTrain)
    end

    activeTrain = nil
    activeTrainNetId = nil
    currentSpeedMph = 0.0
    manualDriveEnabled = false
    exitStopHandled = false
    nextAutoServiceAllowedAt = 0

    if showNotify then
        notify(('%s: active freight train deleted.'):format(Config.BrandName), 'success')
    end
end

local function autoDeleteTrainAfterJobEnd()
    local deleteCfg = Config.Job and Config.Job.deleteTrainOnCompletion or {}

    if deleteCfg.enabled == false then
        setActiveTrainSpeed(0.0)
        notify(('%s: contract finished. Train held at the yard.'):format(Config.BrandName), 'success')
        return
    end

    if not activeTrain or not DoesEntityExist(activeTrain) then
        return
    end

    local trainToDelete = activeTrain
    local delaySeconds = tonumber(deleteCfg.delaySeconds or 6.0) or 6.0
    if delaySeconds < 0.0 then delaySeconds = 0.0 end
    local delayMs = math.floor(delaySeconds * 1000)

    setActiveTrainSpeed(0.0)
    manualDriveEnabled = false
    exitStopHandled = false

    if deleteCfg.notifyCountdown ~= false and delaySeconds > 0.0 then
        notify(('%s: contract finished. Train will be cleared in %d seconds.'):format(Config.BrandName, math.ceil(delaySeconds)), 'success')
    end

    CreateThread(function()
        if delayMs > 0 then
            Wait(delayMs)
        end

        if activeTrain ~= trainToDelete or not DoesEntityExist(trainToDelete) then
            return
        end

        local ped = PlayerPedId()
        if deleteCfg.ejectPlayer ~= false and IsPedInVehicle(ped, trainToDelete, false) then
            local offset = deleteCfg.safeExitOffset or { x = 4.0, y = -2.0, z = 1.0 }
            TaskLeaveVehicle(ped, trainToDelete, 0)
            Wait(tonumber(deleteCfg.exitWaitMs or 1500) or 1500)

            if IsPedInVehicle(ped, trainToDelete, false) then
                ClearPedTasksImmediately(ped)
                local drop = GetOffsetFromEntityInWorldCoords(
                    trainToDelete,
                    tonumber(offset.x or 4.0) or 4.0,
                    tonumber(offset.y or -2.0) or -2.0,
                    tonumber(offset.z or 1.0) or 1.0
                )
                SetEntityCoords(ped, drop.x, drop.y, drop.z, false, false, false, true)
            end
        end

        if activeTrain == trainToDelete and DoesEntityExist(trainToDelete) then
            deleteActiveTrain(false)
            if deleteCfg.notifyDeleted ~= false then
                notify(('%s: train returned to the rail yard and was deleted.'):format(Config.BrandName), 'success')
            end
        end
    end)
end

local function applyTrainSpeed(mph)
    if not activeTrain or not DoesEntityExist(activeTrain) then
        notify(('%s: no active train. Use /%s first.'):format(Config.BrandName, Config.Commands.spawn), 'error')
        return
    end

    mph = tonumber(mph or 0.0) or 0.0
    mph = clamp(mph, 0.0, Config.MaxCommandSpeedMph or 80.0)
    setActiveTrainSpeed(mph)

    notify(('%s: train speed set to %.0f MPH.'):format(Config.BrandName, mph), 'primary')
end

local function playerIsDrivingTrain()
    if not activeTrain or not DoesEntityExist(activeTrain) then return false end
    local ped = PlayerPedId()
    return IsPedInVehicle(ped, activeTrain, false)
end

local function warpPlayerToTrain(fallbackCoords)
    if not activeTrain or not DoesEntityExist(activeTrain) then return false end

    local ped = PlayerPedId()
    SetPedIntoVehicle(ped, activeTrain, -1)
    Wait(450)

    if IsPedInVehicle(ped, activeTrain, false) then
        exitStopHandled = false
        return true
    end

    -- Some freight variations/maps refuse an actual seat. Put player near the cab so they can retry.
    if fallbackCoords then
        SetEntityCoords(ped, fallbackCoords.x + 2.0, fallbackCoords.y + 2.0, fallbackCoords.z + 1.0, false, false, false, true)
        SetEntityHeading(ped, fallbackCoords.w or 0.0)
    else
        local coords = GetEntityCoords(activeTrain)
        SetEntityCoords(ped, coords.x + 2.0, coords.y + 2.0, coords.z + 1.0, false, false, false, true)
    end

    return false
end

local function enableManualDrive(enabled, notifyUser)
    if enabled and (not activeTrain or not DoesEntityExist(activeTrain)) then
        notify(('%s: no active train. Spawn one first.'):format(Config.BrandName), 'error')
        return
    end

    manualDriveEnabled = enabled == true
    exitStopHandled = false

    if manualDriveEnabled then
        setActiveTrainSpeed(currentSpeedMph or 0.0)
        if notifyUser then
            notify(('%s: manual drive enabled. W speeds up, S slows/reverses, Space emergency brake. Speed holds after you let go.'):format(Config.BrandName), 'success')
        end
    elseif notifyUser then
        notify(('%s: manual drive disabled. Use /%s 25 for cruise speed.'):format(Config.BrandName, Config.Commands.speed), 'primary')
    end
end


local function enterActiveTrainCab()
    if not activeTrain or not DoesEntityExist(activeTrain) then
        notify(('%s: no active train cab found. Spawn the freight train first.'):format(Config.BrandName), 'error')
        return false
    end

    local gotSeat = warpPlayerToTrain()
    if gotSeat then
        enableManualDrive(true, true)
        notify(('%s: entered freight cab. Manual drive is live.'):format(Config.BrandName), 'success')
        return true
    end

    enableManualDrive(true, false)
    notify(('%s: tried to enter cab, but this train variation refused the seat. Try another TrainVariation if it keeps happening.'):format(Config.BrandName), 'error')
    return false
end

local function addTrainCabTarget()
    local cab = Config.CabEntry or {}
    if cab.enabled == false or cab.useQbTarget == false then return end
    if not activeTrain or not DoesEntityExist(activeTrain) then return end
    if GetResourceState('qb-target') ~= 'started' then return end

    removeTrainCabTarget()

    local ok = pcall(function()
        exports['qb-target']:AddTargetEntity(activeTrain, {
            options = {
                {
                    icon = cab.icon or 'fas fa-train',
                    label = cab.label or 'Enter Freight Cab',
                    action = function()
                        enterActiveTrainCab()
                    end
                }
            },
            distance = cab.interactionDistance or 4.0
        })
    end)

    activeTrainTargetAdded = ok
    if not ok then
        debugPrint('failed to add qb-target cab entry; E-key fallback remains active')
    end
end

local function respawnActiveTrainAtCoords(coords, heading, spawnForward, driveMode, restoreSpeedMph, silent)
    if not coords then return false end

    setupTrainTracks()
    loadTrainModels()

    removeTrainCabTarget()
    local oldTrain = activeTrain
    if oldTrain and DoesEntityExist(oldTrain) then
        deleteTrainEntityOnly(oldTrain)
    end

    local train = CreateMissionTrain(Config.TrainVariation or 0, coords.x, coords.y, coords.z, spawnForward ~= false)
    if not train or train == 0 or not DoesEntityExist(train) then
        activeTrain = nil
        activeTrainNetId = nil
        unloadTrainModels()
        return false
    end

    activeTrain = train
    activeTrainNetId = NetworkGetNetworkIdFromEntity(train)
    activeSpawnForward = spawnForward ~= false
    SetEntityAsMissionEntity(activeTrain, true, true)
    SetVehicleHasBeenOwnedByPlayer(activeTrain, true)
    SetEntityHeading(activeTrain, normalizeHeading(heading or 0.0))
    SetVehicleEngineOn(activeTrain, true, true, false)
    addTrainCabTarget()

    local speedToRestore = tonumber(restoreSpeedMph or 0.0) or 0.0
    setActiveTrainSpeed(speedToRestore)

    if driveMode ~= false then
        warpPlayerToTrain({ x = coords.x, y = coords.y, z = coords.z, w = heading or 0.0 })
        enableManualDrive(true, false)
    end

    if not silent then
        notify(('%s: train repositioned on the rail.'):format(Config.BrandName), 'success')
    end

    unloadTrainModels()
    return true
end

local function switchActiveTrainTrack(side)
    local cfg = Config.TrackSwitch or {}
    if cfg.enabled == false then
        notify(('%s: track switch controls are disabled in config.'):format(Config.BrandName), 'error')
        return false
    end

    if not activeTrain or not DoesEntityExist(activeTrain) then
        notify(('%s: no active train to switch tracks.'):format(Config.BrandName), 'error')
        return false
    end

    side = tostring(side or ''):lower()
    if side ~= 'left' and side ~= 'right' then
        notify(('Usage: /%s left or /%s right'):format(Config.Commands.track or 'hhfreighttrack', Config.Commands.track or 'hhfreighttrack'), 'primary')
        return false
    end

    local now = GetGameTimer()
    local cooldown = tonumber(cfg.cooldownMs or 4500) or 4500
    if now - (lastTrackControlAt or 0) < cooldown then
        notify(('%s: rail switcher is cooling down.'):format(Config.BrandName), 'error')
        return false
    end

    local maxSpeed = tonumber(cfg.maxSwitchSpeedMph or 25.0) or 25.0
    if math.abs(currentSpeedMph or 0.0) > maxSpeed then
        notify(('%s: slow below %.0f MPH before switching to the next track.'):format(Config.BrandName, maxSpeed), 'error')
        return false
    end

    lastTrackControlAt = now

    local coords = GetEntityCoords(activeTrain)
    local heading = GetEntityHeading(activeTrain)
    local savedSpeed = cfg.restoreSpeedAfterSwitch ~= false and (currentSpeedMph or 0.0) or 0.0
    local wasManual = manualDriveEnabled == true
    local offsets = cfg.lateralOffsets or { 4.25, 6.0, 8.0, 10.0, 12.5 }
    local zOffset = tonumber(cfg.zOffset or 0.25) or 0.25

    setActiveTrainSpeed(0.0)

    for _, offset in ipairs(offsets) do
        local shifted = getOffsetCoordsFromHeading(coords, heading, side, tonumber(offset) or 6.0, zOffset)
        local ok = respawnActiveTrainAtCoords(shifted, heading, activeSpawnForward, wasManual, savedSpeed, true)
        if ok then
            if cfg.notify ~= false then
                notify(('%s: switched to the %s-side rail.'):format(Config.BrandName, side), 'success')
            end
            return true
        end
    end

    -- If every offset fails, try to put the train back where it started instead of leaving the player trainless.
    respawnActiveTrainAtCoords({ x = coords.x, y = coords.y, z = coords.z + zOffset }, heading, activeSpawnForward, wasManual, 0.0, true)
    notify(('%s: could not find/snap to the %s-side rail here. Try again closer to a parallel track.'):format(Config.BrandName, side), 'error')
    return false
end

local function flipActiveTrainDirection()
    local cfg = Config.TrackSwitch or {}
    if cfg.enabled == false then
        notify(('%s: direction controls are disabled in config.'):format(Config.BrandName), 'error')
        return false
    end

    if not activeTrain or not DoesEntityExist(activeTrain) then
        notify(('%s: no active train to turn around.'):format(Config.BrandName), 'error')
        return false
    end

    local now = GetGameTimer()
    local cooldown = tonumber(cfg.cooldownMs or 4500) or 4500
    if now - (lastTrackControlAt or 0) < cooldown then
        notify(('%s: rail controls are cooling down.'):format(Config.BrandName), 'error')
        return false
    end

    local maxSpeed = tonumber(cfg.maxSwitchSpeedMph or 25.0) or 25.0
    if math.abs(currentSpeedMph or 0.0) > maxSpeed then
        notify(('%s: slow below %.0f MPH before changing train direction.'):format(Config.BrandName, maxSpeed), 'error')
        return false
    end

    lastTrackControlAt = now

    local coords = GetEntityCoords(activeTrain)
    local heading = normalizeHeading((GetEntityHeading(activeTrain) or 0.0) + 180.0)
    local savedSpeed = cfg.restoreSpeedAfterSwitch ~= false and math.abs(currentSpeedMph or 0.0) or 0.0
    local wasManual = manualDriveEnabled == true
    local spawnForward = not (activeSpawnForward ~= false)

    setActiveTrainSpeed(0.0)
    local ok = respawnActiveTrainAtCoords({ x = coords.x, y = coords.y, z = coords.z + (tonumber(cfg.zOffset or 0.25) or 0.25) }, heading, spawnForward, wasManual, savedSpeed, true)
    if ok then
        notify(('%s: train direction changed.'):format(Config.BrandName), 'success')
        return true
    end

    notify(('%s: direction change failed here.'):format(Config.BrandName), 'error')
    return false
end

local function spawnFreightTrain(stationIndex, driveMode, spawnOptions)
    spawnOptions = spawnOptions or {}
    local station, index = stationByIndex(stationIndex)
    if not station or not station.coords then
        notify(('%s: station %s does not exist.'):format(Config.BrandName, tostring(stationIndex)), 'error')
        return
    end

    spawnOptions = resolveSpawnFacingOptions(index, spawnOptions)

    deleteActiveTrain(false)
    setupTrainTracks()
    loadTrainModels()

    local c = station.coords
    local spawnForward = Config.SpawnDirectionForward ~= false
    if spawnOptions.spawnForward ~= nil then
        spawnForward = spawnOptions.spawnForward == true
    end

    local train = CreateMissionTrain(Config.TrainVariation or 0, c.x, c.y, c.z, spawnForward)

    if not train or train == 0 or not DoesEntityExist(train) then
        notify(('%s: train failed to spawn. Try another Config.TrainVariation.'):format(Config.BrandName), 'error')
        debugPrint(('CreateMissionTrain failed at %.4f %.4f %.4f'):format(c.x, c.y, c.z))
        unloadTrainModels()
        return
    end

    activeTrain = train
    activeTrainNetId = NetworkGetNetworkIdFromEntity(train)
    activeSpawnForward = spawnForward ~= false
    SetEntityAsMissionEntity(activeTrain, true, true)
    SetVehicleHasBeenOwnedByPlayer(activeTrain, true)

    local heading = tonumber(spawnOptions.heading or c.w or 0.0) or 0.0
    heading = heading + (tonumber(spawnOptions.headingOffset or 0.0) or 0.0)
    heading = heading % 360.0
    SetEntityHeading(activeTrain, heading)
    if spawnOptions._autoFacedStationIndex then
        debugPrint(('auto-facing train from station %s toward station %s at heading %.1f'):format(tostring(index), tostring(spawnOptions._autoFacedStationIndex), heading))
        CreateThread(function()
            Wait(250)
            if activeTrain and DoesEntityExist(activeTrain) then
                SetEntityHeading(activeTrain, heading)
            end
        end)
    end
    SetVehicleEngineOn(activeTrain, true, true, false)
    addTrainCabTarget()

    local defaultSpeed = tonumber(Config.DefaultSpawnSpeedMph or 0.0) or 0.0
    setActiveTrainSpeed(defaultSpeed)

    local shouldDrive = driveMode == true
    if Config.WarpPlayerIntoTrain or shouldDrive then
        local gotSeat = warpPlayerToTrain(c)
        if shouldDrive and not gotSeat then
            notify(('%s: train spawned, but this freight variation refused the seat. Try TrainVariation 1/2/3/4/6.'):format(Config.BrandName), 'error')
        end
    end

    enableManualDrive(shouldDrive, false)

    if spawnOptions.silent ~= true then
        if shouldDrive then
            notify(('%s: spawned freight at station %d. Manual drive is live.'):format(Config.BrandName, index), 'success')
            notify('Controls: W speed up | S slow down/reverse | Space emergency brake | speed holds when you let go.', 'primary')
        else
            notify(('%s: spawned freight train at station %d. Use /%s 25 or /%s to drive manually.'):format(Config.BrandName, index, Config.Commands.speed, Config.Commands.drive), 'success')
        end
    end

    unloadTrainModels()
end

local function saveCurrentStationMark(label)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)

    -- If the player is driving the train, save the train heading instead. That makes station spawn angles cleaner.
    if activeTrain and DoesEntityExist(activeTrain) and IsPedInVehicle(ped, activeTrain, false) then
        coords = GetEntityCoords(activeTrain)
        heading = GetEntityHeading(activeTrain)
    end

    TriggerServerEvent('hh_freight_train_conductor:server:saveStationMark', {
        label = label or 'Freight Station',
        x = coords.x,
        y = coords.y,
        z = coords.z,
        w = heading
    })
end

local function showControls()
    local labels = (Config.TrackSwitch and Config.TrackSwitch.labels) or {}
    notify(('Freight controls: /hhfreightdrive 1. W speed up, S slow/reverse, Space emergency. Speed holds. %s/%s switch to nearby track, %s turns train around. Commands: /%s left|right and /%s.'):format(
        labels.left or 'Left Arrow',
        labels.right or 'Right Arrow',
        labels.flipDirection or 'H',
        Config.Commands.track or 'hhfreighttrack',
        Config.Commands.flip or 'hhfreightflip'
    ), 'primary')
end

local function formatMoney(amount)
    amount = math.floor(tonumber(amount) or 0)
    local left, num, right = string.match(tostring(amount), '^([^%d]*%d)(%d*)(.-)$')
    return '$' .. (left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right):gsub('^%$,', '$')
end

local function stationName(index)
    local station = Config.Stations and Config.Stations[tonumber(index) or 0]
    return station and station.label or ('Station ' .. tostring(index))
end

local function routePathText(route)
    if not route or type(route.stops) ~= 'table' then return 'No stops configured' end
    local names = {}
    for _, stationIndex in ipairs(route.stops) do
        names[#names + 1] = stationName(stationIndex)
    end
    return table.concat(names, ' → ')
end

local function jobTitle()
    return (Config.Job and Config.Job.title) or 'Freight Train Conductor'
end

local function isAutoServiceEnabled()
    local auto = Config.Job and Config.Job.autoStop or {}
    return auto.enabled ~= false and auto.autoServiceStop == true
end

local function getActiveJobStopInfo()
    if activeFreightJob and activeFreightJob.turningAround then return nil end
    if not activeFreightJob or not activeFreightJob.route or type(activeFreightJob.route.stops) ~= 'table' then return nil end
    if not activeTrain or not DoesEntityExist(activeTrain) then return nil end

    local stopIndex = activeFreightJob.nextStopIndex or 2
    local stationIndex = activeFreightJob.route.stops[stopIndex]
    local station = Config.Stations and Config.Stations[stationIndex]
    if not station or not station.coords then return nil end

    local trainCoords = GetEntityCoords(activeTrain)
    local c = station.coords
    local dist = #(trainCoords - vector3(c.x, c.y, c.z))

    return {
        stopIndex = stopIndex,
        stationIndex = stationIndex,
        station = station,
        dist = dist,
        coords = { x = trainCoords.x, y = trainCoords.y, z = trainCoords.z }
    }
end

local function getStationAssistTargetSpeed()
    local auto = Config.Job and Config.Job.autoStop or {}
    if auto.enabled == false then return nil end

    local info = getActiveJobStopInfo()
    if not info then return nil end

    local startDistance = tonumber(auto.startDistance) or 220.0
    if info.dist > startDistance then return nil end

    local crawlDistance = tonumber(auto.crawlDistance) or 75.0
    local fullStopDistance = tonumber(auto.fullStopDistance) or 26.0
    local crawlSpeed = tonumber(auto.crawlSpeedMph) or 8.0
    local routeMax = tonumber(activeFreightJob.route.maxSpeedMph) or (Config.ManualDrive and Config.ManualDrive.maxForwardMph) or 80.0
    local maxApproach = math.min(routeMax, tonumber(auto.maxApproachSpeedMph) or 45.0)
    local target = maxApproach
    local forceStop = false

    if info.dist <= fullStopDistance then
        target = 0.0
        forceStop = true
    elseif info.dist <= crawlDistance then
        local span = math.max(1.0, crawlDistance - fullStopDistance)
        local t = math.max(0.0, math.min(1.0, (info.dist - fullStopDistance) / span))
        target = crawlSpeed * t
    else
        local span = math.max(1.0, startDistance - crawlDistance)
        local t = math.max(0.0, math.min(1.0, (info.dist - crawlDistance) / span))
        target = crawlSpeed + ((maxApproach - crawlSpeed) * t)
    end

    return {
        targetSpeed = math.max(0.0, target),
        dist = info.dist,
        station = info.station,
        stationIndex = info.stationIndex,
        stopIndex = info.stopIndex,
        forceStop = forceStop,
        brakeRate = tonumber(auto.brakeMphPerSecond) or 28.0,
        forceStopUnderMph = tonumber(auto.forceStopUnderMph) or 1.2
    }
end

local function ownedDriverCount(profile, driverId)
    profile = profile or {}
    local drivers = profile.drivers or {}
    local owned = drivers[driverId]
    if type(owned) == 'table' then
        return tonumber(owned.count) or 0
    end
    return 0
end

local function setJobWaypointForStop(stopIndex)
    if not Config.Job or Config.Job.autoSetWaypoint == false then return end
    if not activeFreightJob or not activeFreightJob.route then return end

    local stationIndex = activeFreightJob.route.stops[stopIndex]
    local station = Config.Stations and Config.Stations[stationIndex]
    if station and station.coords then
        SetNewWaypoint(station.coords.x, station.coords.y)
    end
end


local function getTurnAroundConfigForStop(route, completedStopIndex)
    local turnGlobal = Config.Job and Config.Job.turnAround or {}
    if turnGlobal.enabled == false then return nil end
    if not route or type(route.turnAroundStops) ~= 'table' then return nil end

    local turn = route.turnAroundStops[completedStopIndex] or route.turnAroundStops[tostring(completedStopIndex)]
    if turn == true then turn = {} end
    if type(turn) ~= 'table' then return nil end

    return turn
end

local function beginRouteTurnAround(completedStopIndex, nextStopIndex)
    if not activeFreightJob or not activeFreightJob.route then return false end

    local turn = getTurnAroundConfigForStop(activeFreightJob.route, completedStopIndex)
    if not turn then return false end

    local turnGlobal = Config.Job and Config.Job.turnAround or {}
    local stationIndex = turn.station or activeFreightJob.route.stops[completedStopIndex]
    local station = Config.Stations and Config.Stations[stationIndex]
    if not station or not station.coords then return false end

    local wasManual = manualDriveEnabled == true
    activeFreightJob.turningAround = true
    setActiveTrainSpeed(0.0)
    manualDriveEnabled = false

    if turnGlobal.notify ~= false then
        notify(('%s: %s. Turning the train around for the return leg.'):format(Config.BrandName, turn.label or 'terminal reached'), 'primary')
    end

    CreateThread(function()
        local delaySeconds = tonumber(turn.delaySeconds or turnGlobal.serviceDelaySeconds or 3.0) or 3.0
        if delaySeconds > 0.0 then
            Wait(math.floor(delaySeconds * 1000))
        end

        if not activeFreightJob or not activeFreightJob.route then return end

        local reverseDefault = turnGlobal.reverseSpawnDirection ~= false
        local spawnForward = Config.SpawnDirectionForward ~= false
        if reverseDefault then spawnForward = not spawnForward end
        if turn.spawnForward ~= nil then spawnForward = turn.spawnForward == true end

        local headingOffset = tonumber(turn.headingOffset or turnGlobal.defaultHeadingOffset or 180.0) or 180.0

        spawnFreightTrain(stationIndex, turnGlobal.keepPlayerInCab ~= false or wasManual, {
            silent = true,
            spawnForward = spawnForward,
            headingOffset = headingOffset,
            faceStationIndex = activeFreightJob and activeFreightJob.route and activeFreightJob.route.stops[nextStopIndex or activeFreightJob.nextStopIndex],
            autoFaceNextStop = true
        })

        setActiveTrainSpeed(0.0)

        if activeFreightJob then
            activeFreightJob.turningAround = false
            activeFreightJob.pending = false
            activeFreightJob.nextStopIndex = nextStopIndex or activeFreightJob.nextStopIndex
            setJobWaypointForStop(activeFreightJob.nextStopIndex)

            local nextStationIndex = activeFreightJob.route.stops[activeFreightJob.nextStopIndex]
            notify(('%s: train turned around. Next stop is %s.'):format(Config.BrandName, stationName(nextStationIndex)), 'success')
        end
    end)

    return true
end

local function getTrainJobCoords()
    if activeTrain and DoesEntityExist(activeTrain) then
        local coords = GetEntityCoords(activeTrain)
        return { x = coords.x, y = coords.y, z = coords.z }
    end

    local pcoords = GetEntityCoords(PlayerPedId())
    return { x = pcoords.x, y = pcoords.y, z = pcoords.z }
end

local function requestJobMenu()
    TriggerServerEvent('hh_freight_train_conductor:server:requestJobMenu')
end

local function openRailControlsMenu()
    if GetResourceState('qb-menu') ~= 'started' then
        notify(('Rail controls: /%s left, /%s right, /%s.'):format(
            Config.Commands.track or 'hhfreighttrack',
            Config.Commands.track or 'hhfreighttrack',
            Config.Commands.flip or 'hhfreightflip'
        ), 'primary')
        return
    end

    local cfg = Config.TrackSwitch or {}
    local labels = cfg.labels or {}
    local menu = {
        {
            header = '🛤️ Freight Rail Controls',
            txt = ('Switch near parallel rails at low speed. Keys: %s/%s switch track | %s turn around.'):format(
                labels.left or 'Left Arrow',
                labels.right or 'Right Arrow',
                labels.flipDirection or 'H'
            ),
            isMenuHeader = true
        },
        {
            header = 'Switch to Left-Side Track',
            txt = 'Moves the active train to the nearby rail on the left side when one exists.',
            params = { event = 'hh_freight_train_conductor:client:switchTrack', args = { side = 'left' } }
        },
        {
            header = 'Switch to Right-Side Track',
            txt = 'Moves the active train to the nearby rail on the right side when one exists.',
            params = { event = 'hh_freight_train_conductor:client:switchTrack', args = { side = 'right' } }
        },
        {
            header = 'Turn Train Around',
            txt = 'Flips the active train direction on the current rail.',
            params = { event = 'hh_freight_train_conductor:client:flipDirection' }
        },
        {
            header = 'Back',
            txt = 'Return to conductor job hub.',
            params = { event = 'hh_freight_train_conductor:client:openJobHub', args = lastJobHubPayload or {} }
        }
    }

    exports['qb-menu']:openMenu(menu)
end

local function openDispatchMenu()
    if Config.Job and Config.Job.enabled ~= false then
        requestJobMenu()
        return
    end

    local stationIndex = (Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1
    spawnFreightTrain(stationIndex, Config.ManualDrive and Config.ManualDrive.autoEnableWhenSpawnedFromNpc == true)
end

local function openFreightJobHub(payload)
    payload = payload or {}
    lastJobHubPayload = payload

    local profile = payload.profile or {}
    local level = tonumber(profile.level) or 1
    local xpInto = tonumber(profile.xpIntoLevel) or 0
    local xpNext = tonumber(profile.xpForNext) or 0
    local totalEarned = tonumber(profile.totalEarned) or 0
    local routesDone = tonumber(profile.routesCompleted) or 0
    local interval = (Config.Job and Config.Job.driverPayoutIntervalMinutes) or 20

    if GetResourceState('qb-menu') ~= 'started' then
        notify(('%s: qb-menu is not started. Use /%s route_id to start a contract, or /%s for scout train.'):format(
            Config.BrandName,
            (Config.Job and Config.Job.routeCommand) or 'hhfreightroute',
            Config.Commands.drive
        ), 'error')
        return
    end

    local xpLine = level >= ((Config.Job and Config.Job.maxLevel) or 30) and 'MAX LEVEL' or (('%s / %s XP to next level'):format(xpInto, xpNext))
    local activeTxt = payload.activeJob and ('Active contract: ' .. tostring(payload.activeJob.routeId)) or 'No active contract'

    local menu = {
        {
            header = '🚂 ' .. jobTitle(),
            txt = ('Level %d | %s | Earned %s | Routes %d'):format(level, xpLine, formatMoney(totalEarned), routesDone),
            isMenuHeader = true
        },
        {
            header = 'Conductor Contracts',
            txt = activeTxt .. ' | Drive routes, auto-stop at stations, get bank pay + XP.',
            params = {
                event = 'hh_freight_train_conductor:client:openContractsMenu',
                args = payload
            }
        },
        {
            header = 'Hireable Conductors / Drivers',
            txt = ('Drivers auto-pay directly to bank every %d minutes while you are online.'):format(interval),
            params = {
                event = 'hh_freight_train_conductor:client:openDriversMenu',
                args = payload
            }
        },
        {
            header = 'Spawn Scout / Manual Freight Train',
            txt = 'Free-drive the loop for testing, marking, or exploring rails.',
            params = {
                event = 'hh_freight_train_conductor:client:dispatchSpawnDrive',
                args = { station = (Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1 }
            }
        },
        {
            header = 'Enter Active Train Cab',
            txt = 'Use after exiting your train.',
            params = { event = 'hh_freight_train_conductor:client:dispatchEnterCab' }
        },
        {
            header = 'Rail Controls / Track Switcher',
            txt = 'Switch to the rail next to you or turn the train around at low speed.',
            params = { event = 'hh_freight_train_conductor:client:openRailControls' }
        },
        {
            header = 'Stop Active Train',
            txt = 'Emergency stop / hold position.',
            params = { event = 'hh_freight_train_conductor:client:dispatchStop' }
        },
        {
            header = 'Delete Active Train',
            txt = 'Removes train and cancels local active route display.',
            params = { event = 'hh_freight_train_conductor:client:dispatchDelete' }
        },
        {
            header = 'Close',
            txt = '',
            params = { event = 'qb-menu:client:closeMenu' }
        }
    }

    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('hh_freight_train_conductor:client:openJobHub', function(payload)
    openFreightJobHub(payload)
end)

RegisterNetEvent('hh_freight_train_conductor:client:openContractsMenu', function(payload)
    payload = payload or lastJobHubPayload or {}
    local profile = payload.profile or {}
    local level = tonumber(profile.level) or 1

    if GetResourceState('qb-menu') ~= 'started' then return end

    local menu = {
        {
            header = '📦 Freight Train Conductor Contracts',
            txt = ('Your Level: %d | Station assist auto-slows, stops, and services under %.0f MPH.'):format(level, (Config.Job and Config.Job.maxCompleteSpeedMph) or 5.0),
            isMenuHeader = true
        }
    }

    for _, route in ipairs(payload.routes or ((Config.Job and Config.Job.routes) or {})) do
        local locked = level < (route.requiredLevel or 1)
        local payPreview = ((#(route.stops or {}) - 1) * (route.payPerStop or 0)) + (route.completionBonus or 0)
        menu[#menu + 1] = {
            header = locked and ('🔒 ' .. (route.label or route.id)) or ('🚂 ' .. (route.label or route.id)),
            txt = locked and
                (('Unlocks at level %d | %s'):format(route.requiredLevel or 1, route.description or '')) or
                (('%s | Base pay about %s + XP | Stops: %d'):format(route.description or '', formatMoney(payPreview), math.max(0, #(route.stops or {}) - 1))),
            disabled = locked,
            params = locked and nil or {
                event = 'hh_freight_train_conductor:client:startContractFromMenu',
                args = { routeId = route.id }
            }
        }
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to conductor job hub.',
        params = {
            event = 'hh_freight_train_conductor:client:openJobHub',
            args = payload
        }
    }

    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('hh_freight_train_conductor:client:openDriversMenu', function(payload)
    payload = payload or lastJobHubPayload or {}
    local profile = payload.profile or {}
    local level = tonumber(profile.level) or 1
    local interval = (Config.Job and Config.Job.driverPayoutIntervalMinutes) or 20

    if GetResourceState('qb-menu') ~= 'started' then return end

    local menu = {
        {
            header = '👷 Hireable Conductor Drivers',
            txt = ('Auto-pay to bank every %d minutes while you are online. No collect screen. No custom DB.'):format(interval),
            isMenuHeader = true
        }
    }

    for _, driver in ipairs(payload.drivers or ((Config.Job and Config.Job.drivers) or {})) do
        local count = ownedDriverCount(profile, driver.id)
        local maxHires = driver.maxHires or 1
        local locked = level < (driver.requiredLevel or 1)
        local full = count >= maxHires
        local disabled = locked or full
        local status = locked and ('Unlocks at level ' .. tostring(driver.requiredLevel or 1)) or (full and 'Max hired' or 'Available')

        menu[#menu + 1] = {
            header = (disabled and '🔒 ' or '✅ ') .. (driver.label or driver.id),
            txt = ('%s | Owned %d/%d | Cost %s | Pays %s every %d min | %s'):format(
                driver.description or '',
                count,
                maxHires,
                formatMoney(driver.hireCost or 0),
                formatMoney(driver.payout or 0),
                interval,
                status
            ),
            disabled = disabled,
            params = disabled and nil or {
                event = 'hh_freight_train_conductor:client:hireDriverFromMenu',
                args = { driverId = driver.id }
            }
        }
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to conductor job hub.',
        params = {
            event = 'hh_freight_train_conductor:client:openJobHub',
            args = payload
        }
    }

    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('hh_freight_train_conductor:client:startContractFromMenu', function(data)
    if not data or not data.routeId then return end
    TriggerServerEvent('hh_freight_train_conductor:server:startRoute', data.routeId)
end)

RegisterNetEvent('hh_freight_train_conductor:client:hireDriverFromMenu', function(data)
    if not data or not data.driverId then return end
    TriggerServerEvent('hh_freight_train_conductor:server:hireDriver', data.driverId)
end)

RegisterNetEvent('hh_freight_train_conductor:client:startFreightRoute', function(route, jobState, profile)
    if not route or type(route.stops) ~= 'table' or #route.stops < 2 then
        notify(('%s: route config is broken.'):format(Config.BrandName), 'error')
        return
    end

    activeFreightJob = {
        route = route,
        nextStopIndex = (jobState and jobState.nextStopIndex) or 2,
        pending = false
    }

    -- Job starts always spawn at the Darnel Bros start/end yard unless overridden in config.
    -- Fuel/quarry/etc. station coordinates stay untouched; this only controls the first train spawn.
    local startStation = route.startStation or (Config.Job and Config.Job.startStation) or ((Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1) or route.stops[1]
    local nextStationIndex = route.stops[activeFreightJob.nextStopIndex or 2]
    local startSpawnOptions = mergeSpawnOptions(Config.Job and Config.Job.startSpawn or {}, route.startSpawn or {})
    -- Do not blindly use the first stop for facing. Some routes start at Darnel but
    -- need the cab aimed down the fuel/quarry rail branch instead of the docks branch.
    if not startSpawnOptions.faceStationIndex and not startSpawnOptions.faceStation and not startSpawnOptions.nextStationIndex then
        startSpawnOptions.faceStationIndex = route.startFaceStationIndex or nextStationIndex
    end
    startSpawnOptions.autoFaceNextStop = true
    spawnFreightTrain(startStation, true, startSpawnOptions)

    if route.maxSpeedMph and Config.ManualDrive then
        Config.ManualDrive.maxForwardMph = route.maxSpeedMph
    end

    setJobWaypointForStop(activeFreightJob.nextStopIndex)

    local nextStationIndex = route.stops[activeFreightJob.nextStopIndex]
    notify(('%s: drive to %s. Station assist will slow, stop, and auto-service the load.'):format(
        Config.BrandName,
        stationName(nextStationIndex)
    ), 'primary')
end)

RegisterNetEvent('hh_freight_train_conductor:client:routeStopResult', function(result)
    result = result or {}
    local completedStopIndex = activeFreightJob and activeFreightJob.nextStopIndex or nil

    if activeFreightJob then
        activeFreightJob.pending = false
    end

    if not result.ok then
        -- Server-side cooldown rejections used to make auto-service spam notifications every frame.
        -- Back off locally before the next auto-confirm attempt.
        local cooldownMs = tonumber(result.cooldownMs) or 1750
        nextAutoServiceAllowedAt = GetGameTimer() + math.max(500, cooldownMs)
        return
    end

    local jobCooldown = ((Config.Job and Config.Job.stopCooldownSeconds) or 8) * 1000
    nextAutoServiceAllowedAt = GetGameTimer() + math.max(1000, math.floor(jobCooldown) + 250)

    if result.finished then
        activeFreightJob = nil
        autoDeleteTrainAfterJobEnd()
        return
    end

    if activeFreightJob then
        activeFreightJob.nextStopIndex = result.nextStopIndex or activeFreightJob.nextStopIndex
        setJobWaypointForStop(activeFreightJob.nextStopIndex)

        local turned = false
        if completedStopIndex then
            turned = beginRouteTurnAround(completedStopIndex, activeFreightJob.nextStopIndex)
        end

        if not turned then
            local nextStationIndex = activeFreightJob.route.stops[activeFreightJob.nextStopIndex]
            notify(('%s: next stop is %s. Station assist armed.'):format(Config.BrandName, stationName(nextStationIndex)), 'primary')
        end
    end
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchSpawnDrive', function(data)
    activeFreightJob = nil
    spawnFreightTrain(data and data.station or ((Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1), true)
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchSpawn', function(data)
    activeFreightJob = nil
    spawnFreightTrain(data and data.station or ((Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1), false)
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchEnterCab', function()
    enterActiveTrainCab()
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchManualOn', function()
    if not activeTrain or not DoesEntityExist(activeTrain) then
        spawnFreightTrain((Config.DispatchNpc and Config.DispatchNpc.defaultStation) or 1, true)
        return
    end

    enterActiveTrainCab()
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchSpeed', function(data)
    enableManualDrive(false, false)
    applyTrainSpeed(data and data.speed or 0.0)
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchStop', function()
    setActiveTrainSpeed(0.0)
    notify(('%s: train stopped.'):format(Config.BrandName), 'primary')
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchDelete', function()
    activeFreightJob = nil
    TriggerServerEvent('hh_freight_train_conductor:server:cancelRoute')
    deleteActiveTrain(true)
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchTeleport', function(data)
    local station, index = stationByIndex(data and data.station or 1)
    if not station or not station.coords then
        notify(('%s: station %s does not exist.'):format(Config.BrandName, tostring(data and data.station or 1)), 'error')
        return
    end

    local c = station.coords
    SetEntityCoords(PlayerPedId(), c.x, c.y, c.z + 1.0, false, false, false, true)
    SetEntityHeading(PlayerPedId(), c.w or 0.0)
    notify(('%s: teleported to station %d.'):format(Config.BrandName, index), 'success')
end)

RegisterNetEvent('hh_freight_train_conductor:client:dispatchMark', function()
    saveCurrentStationMark('Freight Station')
end)

RegisterNetEvent('hh_freight_train_conductor:client:openRailControls', function()
    openRailControlsMenu()
end)

RegisterNetEvent('hh_freight_train_conductor:client:switchTrack', function(data)
    switchActiveTrainTrack(data and data.side or 'right')
end)

RegisterNetEvent('hh_freight_train_conductor:client:flipDirection', function()
    flipActiveTrainDirection()
end)

local function startFreightJobLoop()
    CreateThread(function()
        while true do
            local sleep = 1000

            if activeFreightJob and activeFreightJob.turningAround then
                sleep = 0
                drawTopLeft(('~p~%s~s~\nTurning train around on the track...'):format(Config.BrandName))
            elseif activeFreightJob and activeFreightJob.route and type(activeFreightJob.route.stops) == 'table' then
                sleep = 0
                local stopIndex = activeFreightJob.nextStopIndex or 2
                local stationIndex = activeFreightJob.route.stops[stopIndex]
                local station = Config.Stations and Config.Stations[stationIndex]

                if station and station.coords then
                    local c = station.coords
                    DrawMarker(1, c.x, c.y, c.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 7.5, 7.5, 1.5, 160, 80, 255, 130, false, true, 2, nil, nil, false)

                    local trainCoords = getTrainJobCoords()
                    local dist = #(vector3(trainCoords.x, trainCoords.y, trainCoords.z) - vector3(c.x, c.y, c.z))
                    local requiredDist = (Config.Job and Config.Job.stopCompletionDistance) or 32.0
                    local maxSpeed = (Config.Job and Config.Job.maxCompleteSpeedMph) or 5.0
                    local speedOk = math.abs(currentSpeedMph or 0.0) <= maxSpeed
                    local stationLabel = station.label or ('Station ' .. tostring(stationIndex))

                    if dist <= 180.0 then
                        local remaining = math.max(0, #activeFreightJob.route.stops - stopIndex)
                        local routeLabel = activeFreightJob.route.label or 'Conductor Contract'
                        local text = ('%s\nStop: %s\nDistance: %.0fm | Remaining: %d'):format(routeLabel, stationLabel, dist, remaining)
                        local autoService = isAutoServiceEnabled()

                        if dist <= requiredDist then
                            if speedOk then
                                if autoService then
                                    local nowMs = GetGameTimer()
                                    if nowMs < (nextAutoServiceAllowedAt or 0) then
                                        local waitLeft = math.ceil(((nextAutoServiceAllowedAt or nowMs) - nowMs) / 1000)
                                        text = text .. ('\nCrew is resetting for the next stop... %ss'):format(waitLeft)
                                    else
                                        text = text .. '\nAuto loading / unloading freight...'
                                        if not activeFreightJob.pending then
                                            activeFreightJob.pending = true
                                            nextAutoServiceAllowedAt = nowMs + 1500
                                            setActiveTrainSpeed(0.0)
                                            TriggerServerEvent('hh_freight_train_conductor:server:completeRouteStop', activeFreightJob.route.id, stopIndex, trainCoords)
                                        end
                                    end
                                else
                                    text = text .. '\n[E] Load / unload freight'
                                    if not activeFreightJob.pending and IsControlJustReleased(0, 38) then
                                        activeFreightJob.pending = true
                                        setActiveTrainSpeed(0.0)
                                        TriggerServerEvent('hh_freight_train_conductor:server:completeRouteStop', activeFreightJob.route.id, stopIndex, trainCoords)
                                    end
                                end
                            else
                                text = text .. ('\nStation assist braking - slow below %.0f MPH'):format(maxSpeed)
                            end
                        else
                            text = text .. '\nStation assist will slow the train as you approach.'
                        end

                        drawText3D(c.x, c.y, c.z + 2.0, text)
                    end
                end
            end

            Wait(sleep)
        end
    end)
end

local function createStationBlips()
    if not Config.Blips or not Config.Blips.enabled then return end

    for _, blip in ipairs(stationBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
    stationBlips = {}

    for index, station in ipairs(Config.Stations or {}) do
        if station.coords then
            local c = station.coords
            local blip = AddBlipForCoord(c.x, c.y, c.z)
            SetBlipSprite(blip, Config.Blips.sprite or 795)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, Config.Blips.scale or 0.75)
            SetBlipColour(blip, Config.Blips.color or 5)
            SetBlipAsShortRange(blip, Config.Blips.shortRange ~= false)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString(('%s %d: %s'):format(Config.BrandName, index, station.label or 'Station'))
            EndTextCommandSetBlipName(blip)
            stationBlips[#stationBlips + 1] = blip
        end
    end
end

local function createDispatchBlip()
    if dispatchBlip and DoesBlipExist(dispatchBlip) then
        RemoveBlip(dispatchBlip)
        dispatchBlip = nil
    end

    local npc = Config.DispatchNpc
    if not npc or not npc.enabled or not npc.blip or not npc.blip.enabled or not npc.coords then return end

    local c = npc.coords
    dispatchBlip = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(dispatchBlip, npc.blip.sprite or 795)
    SetBlipDisplay(dispatchBlip, 4)
    SetBlipScale(dispatchBlip, npc.blip.scale or 0.70)
    SetBlipColour(dispatchBlip, npc.blip.color or 5)
    SetBlipAsShortRange(dispatchBlip, npc.blip.shortRange ~= false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(npc.label or 'Freight Dispatcher')
    EndTextCommandSetBlipName(dispatchBlip)
end

local function removeDispatchTarget()
    if dispatchPed and dispatchTargetAdded and GetResourceState('qb-target') == 'started' then
        pcall(function()
            exports['qb-target']:RemoveTargetEntity(dispatchPed)
        end)
    end
    dispatchTargetAdded = false
end

local function deleteDispatchNpc()
    removeDispatchTarget()

    if dispatchPed and DoesEntityExist(dispatchPed) then
        DeleteEntity(dispatchPed)
    end
    dispatchPed = nil

    if dispatchBlip and DoesBlipExist(dispatchBlip) then
        RemoveBlip(dispatchBlip)
        dispatchBlip = nil
    end
end

local function addDispatchTarget()
    local npc = Config.DispatchNpc
    if not npc or not npc.useQbTarget or not dispatchPed or not DoesEntityExist(dispatchPed) then return end
    if GetResourceState('qb-target') ~= 'started' then return end

    local ok = pcall(function()
        exports['qb-target']:AddTargetEntity(dispatchPed, {
            options = {
                {
                    icon = 'fas fa-train',
                    label = npc.label or 'Freight Dispatcher',
                    action = function()
                        openDispatchMenu()
                    end
                }
            },
            distance = npc.interactionDistance or 2.5
        })
    end)

    dispatchTargetAdded = ok
    if not ok then
        debugPrint('failed to add qb-target entity; E-key fallback remains active')
    end
end

local function createDispatchNpc()
    local npc = Config.DispatchNpc
    if not npc or not npc.enabled or not npc.coords then return end

    deleteDispatchNpc()

    local modelName = npc.model or 's_m_m_lsmetro_01'
    if not loadModel(modelName) then
        notify(('%s: dispatch NPC model failed to load: %s'):format(Config.BrandName, modelName), 'error')
        return
    end

    local c = npc.coords
    local z = c.z + (npc.spawnZOffset or -1.0)
    dispatchPed = CreatePed(0, joaat(modelName), c.x, c.y, z, c.w or 0.0, false, false)

    if not dispatchPed or dispatchPed == 0 or not DoesEntityExist(dispatchPed) then
        notify(('%s: dispatch NPC failed to spawn.'):format(Config.BrandName), 'error')
        SetModelAsNoLongerNeeded(joaat(modelName))
        return
    end

    SetEntityHeading(dispatchPed, c.w or 0.0)
    SetEntityAsMissionEntity(dispatchPed, true, true)
    FreezeEntityPosition(dispatchPed, true)
    SetEntityInvincible(dispatchPed, true)
    SetBlockingOfNonTemporaryEvents(dispatchPed, true)

    if npc.scenario and npc.scenario ~= '' then
        TaskStartScenarioInPlace(dispatchPed, npc.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(joaat(modelName))
    addDispatchTarget()
    createDispatchBlip()
end

local function startDispatchEKeyLoop()
    CreateThread(function()
        while true do
            local sleep = 1000
            local npc = Config.DispatchNpc

            if npc and npc.enabled and npc.coords and dispatchPed and DoesEntityExist(dispatchPed) then
                local ped = PlayerPedId()
                local pcoords = GetEntityCoords(ped)
                local c = npc.coords
                local dist = #(pcoords - vector3(c.x, c.y, c.z))

                if dist <= (npc.drawTextDistance or 10.0) then
                    sleep = 0
                    drawText3D(c.x, c.y, c.z + 0.35, ('[E] %s'):format(npc.label or 'Freight Dispatcher'))

                    if dist <= (npc.interactionDistance or 2.5) and IsControlJustReleased(0, 38) then
                        openDispatchMenu()
                    end
                end
            end

            Wait(sleep)
        end
    end)
end


local function startCabEntryFallbackLoop()
    CreateThread(function()
        while true do
            local sleep = 1000
            local cab = Config.CabEntry or {}

            if cab.enabled ~= false and cab.eKeyFallback ~= false and activeTrain and DoesEntityExist(activeTrain) then
                local ped = PlayerPedId()
                if not IsPedInVehicle(ped, activeTrain, false) then
                    local pcoords = GetEntityCoords(ped)
                    local tcoords = GetEntityCoords(activeTrain)
                    local dist = #(pcoords - tcoords)

                    if dist <= (cab.drawTextDistance or 8.0) then
                        sleep = 0
                        drawText3D(tcoords.x, tcoords.y, tcoords.z + (cab.drawTextZOffset or 1.35), ('[E] %s'):format(cab.label or 'Enter Freight Cab'))

                        if dist <= (cab.interactionDistance or 4.0) and IsControlJustReleased(0, 38) then
                            enterActiveTrainCab()
                        end
                    end
                end
            end

            Wait(sleep)
        end
    end)
end

local function startManualDriveLoop()
    CreateThread(function()
        local lastTick = GetGameTimer()

        while true do
            local sleep = 750

            if manualDriveEnabled and activeTrain and DoesEntityExist(activeTrain) and Config.ManualDrive and Config.ManualDrive.enabled then
                sleep = 0
                local now = GetGameTimer()
                local dt = math.max(0.0, math.min((now - lastTick) / 1000.0, 0.15))
                lastTick = now

                local ped = PlayerPedId()
                local inTrain = IsPedInVehicle(ped, activeTrain, false)

                if not inTrain then
                    if Config.ManualDrive.stopOnExit and not exitStopHandled then
                        setActiveTrainSpeed(0.0)
                        exitStopHandled = true
                    end

                    if Config.ManualDrive.showHud then
                        drawTopLeft(('~p~%s~s~\nManual train ready - get in the engine cab. Speed: %.0f MPH'):format(Config.BrandName, currentSpeedMph))
                    end
                else
                    exitStopHandled = false

                    local accelControl = Config.ManualDrive.controls and Config.ManualDrive.controls.accelerate or 71
                    local brakeControl = Config.ManualDrive.controls and Config.ManualDrive.controls.brake or 72
                    local handbrakeControl = Config.ManualDrive.controls and Config.ManualDrive.controls.handbrake or 76
                    local hornControl = Config.ManualDrive.controls and Config.ManualDrive.controls.horn or 86

                    local throttle = IsControlPressed(0, accelControl)
                    local brake = IsControlPressed(0, brakeControl)
                    local eBrake = IsControlPressed(0, handbrakeControl)

                    local trackCfg = Config.TrackSwitch or {}
                    if trackCfg.enabled ~= false and trackCfg.controls then
                        if IsControlJustReleased(0, trackCfg.controls.left or 174) then
                            switchActiveTrainTrack('left')
                        elseif IsControlJustReleased(0, trackCfg.controls.right or 175) then
                            switchActiveTrainTrack('right')
                        elseif IsControlJustReleased(0, trackCfg.controls.flipDirection or 74) then
                            flipActiveTrainDirection()
                        end
                    end

                    if throttle then
                        currentSpeedMph = currentSpeedMph + ((Config.ManualDrive.accelerationMphPerSecond or 7.5) * dt)
                    elseif brake then
                        currentSpeedMph = currentSpeedMph - ((Config.ManualDrive.brakeMphPerSecond or 15.0) * dt)
                    elseif Config.ManualDrive.holdCruiseSpeed == false then
                        local drag = (Config.ManualDrive.naturalDragMphPerSecond or 0.35) * dt
                        if currentSpeedMph > 0.0 then
                            currentSpeedMph = math.max(0.0, currentSpeedMph - drag)
                        elseif currentSpeedMph < 0.0 then
                            currentSpeedMph = math.min(0.0, currentSpeedMph + drag)
                        end
                    end

                    if eBrake then
                        local brakeAmount = (Config.ManualDrive.emergencyBrakeMphPerSecond or 45.0) * dt
                        if currentSpeedMph > 0.0 then
                            currentSpeedMph = math.max(0.0, currentSpeedMph - brakeAmount)
                        elseif currentSpeedMph < 0.0 then
                            currentSpeedMph = math.min(0.0, currentSpeedMph + brakeAmount)
                        end
                    end

                    local assist = getStationAssistTargetSpeed()
                    if assist then
                        if currentSpeedMph > assist.targetSpeed then
                            currentSpeedMph = math.max(assist.targetSpeed, currentSpeedMph - ((assist.brakeRate or 28.0) * dt))
                        end

                        if assist.forceStop and currentSpeedMph <= (assist.forceStopUnderMph or 1.2) then
                            currentSpeedMph = 0.0
                        end
                    end

                    local maxForward = Config.ManualDrive.maxForwardMph or 80.0
                    local maxReverse = Config.ManualDrive.allowReverse and (Config.ManualDrive.maxReverseMph or 12.0) or 0.0
                    currentSpeedMph = clamp(currentSpeedMph, -maxReverse, maxForward)
                    setActiveTrainSpeed(currentSpeedMph)

                    if IsControlPressed(0, hornControl) then
                        StartVehicleHorn(activeTrain, 250, joaat('NORMAL'), false)
                    end

                    if Config.ManualDrive.showHud then
                        local assist = getStationAssistTargetSpeed()
                        local assistLine = assist and ('\nStation Assist: %.0fm | target %.0f MPH'):format(assist.dist or 0.0, assist.targetSpeed or 0.0) or ''
                        local trackCfg = Config.TrackSwitch or {}
                        local labels = trackCfg.labels or {}
                        local railLine = ''
                        if trackCfg.enabled ~= false then
                            railLine = ('\n%s/%s track switch | %s turn around'):format(labels.left or 'Left Arrow', labels.right or 'Right Arrow', labels.flipDirection or 'H')
                        end
                        drawTopLeft(('~p~%s~s~\nManual Drive: %.0f MPH%s\nW speed up  |  S slow/reverse  |  Space emergency%s\n/%s name = save station'):format(
                            Config.BrandName,
                            currentSpeedMph,
                            assistLine,
                            railLine,
                            Config.Commands.mark
                        ))
                    end
                end
            else
                lastTick = GetGameTimer()
            end

            Wait(sleep)
        end
    end)
end

CreateThread(function()
    Wait(1000)
    getCore()
    createStationBlips()
    setupTrainTracks()
    createDispatchNpc()
    startDispatchEKeyLoop()
    startCabEntryFallbackLoop()
    startManualDriveLoop()
    startFreightJobLoop()
end)

RegisterCommand(Config.Commands.spawn, function(_, args)
    spawnFreightTrain(args[1] or 1, false)
end, false)

RegisterCommand(Config.Commands.drive, function(_, args)
    if not activeTrain or not DoesEntityExist(activeTrain) then
        spawnFreightTrain(args[1] or 1, true)
        return
    end

    enterActiveTrainCab()
end, false)

RegisterCommand(Config.Commands.enter, function()
    enterActiveTrainCab()
end, false)

RegisterCommand(Config.Commands.delete, function()
    activeFreightJob = nil
    TriggerServerEvent('hh_freight_train_conductor:server:cancelRoute')
    deleteActiveTrain(true)
end, false)

RegisterCommand(Config.Commands.speed, function(_, args)
    enableManualDrive(false, false)
    applyTrainSpeed(args[1] or 0.0)
end, false)

RegisterCommand(Config.Commands.stop, function()
    setActiveTrainSpeed(0.0)
    notify(('%s: train stopped.'):format(Config.BrandName), 'primary')
end, false)

RegisterCommand(Config.Commands.controls, function()
    showControls()
end, false)

if Config.Commands.track then
    RegisterCommand(Config.Commands.track, function(_, args)
        switchActiveTrainTrack(args and args[1] or '')
    end, false)
end

if Config.Commands.flip then
    RegisterCommand(Config.Commands.flip, function()
        flipActiveTrainDirection()
    end, false)
end

RegisterCommand(Config.Commands.tp, function(_, args)
    local station, index = stationByIndex(args[1] or 1)
    if not station or not station.coords then
        notify(('%s: station %s does not exist.'):format(Config.BrandName, tostring(args[1])), 'error')
        return
    end

    local c = station.coords
    SetEntityCoords(PlayerPedId(), c.x, c.y, c.z + 1.0, false, false, false, true)
    SetEntityHeading(PlayerPedId(), c.w or 0.0)
    notify(('%s: teleported to station %d.'):format(Config.BrandName, index), 'success')
end, false)

RegisterCommand(Config.Commands.mark, function(_, args)
    local label = table.concat(args or {}, ' ')
    if label == nil or label == '' then
        label = 'Freight Station'
    end

    saveCurrentStationMark(label)
end, false)

if Config.Job and Config.Job.menuCommand then
    RegisterCommand(Config.Job.menuCommand, function()
        requestJobMenu()
    end, false)
end

if Config.Job and Config.Job.routeCommand then
    RegisterCommand(Config.Job.routeCommand, function(_, args)
        local routeId = args and args[1]
        if not routeId or routeId == '' then
            notify(('Usage: /%s route_id'):format(Config.Job.routeCommand), 'primary')
            return
        end

        TriggerServerEvent('hh_freight_train_conductor:server:startRoute', routeId)
    end, false)
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    deleteActiveTrain(false)
    deleteDispatchNpc()

    for _, blip in ipairs(stationBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
    stationBlips = {}
end)
