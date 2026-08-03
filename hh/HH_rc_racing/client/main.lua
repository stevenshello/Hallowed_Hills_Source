local QBCore = exports['qb-core']:GetCoreObject()

local activeRace = nil
local activeVehicle = nil
local checkpointBlip = nil
local raceThreadRunning = false

local function debugLog(message)
    if Config.Debug then
        print(('[HH_rc_racing] %s'):format(message))
    end
end

local function clearCheckpointBlip()
    if checkpointBlip and DoesBlipExist(checkpointBlip) then
        RemoveBlip(checkpointBlip)
    end
    checkpointBlip = nil
end

local function setupCheckpointBlip(coords)
    clearCheckpointBlip()
    checkpointBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(checkpointBlip, 1)
    SetBlipColour(checkpointBlip, 5)
    SetBlipScale(checkpointBlip, 0.8)
    SetBlipRoute(checkpointBlip, true)
    SetBlipRouteColour(checkpointBlip, 5)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('RC Checkpoint')
    EndTextCommandSetBlipName(checkpointBlip)
end

local function cleanupRaceState(deleteVehicle)
    clearCheckpointBlip()
    if deleteVehicle and activeVehicle and DoesEntityExist(activeVehicle) then
        DeleteVehicle(activeVehicle)
    end
    activeVehicle = nil
    activeRace = nil
    raceThreadRunning = false
end

local function safeNotify(message, notifyType, length)
    QBCore.Functions.Notify(message, notifyType or 'primary', length or 6000)
end

local function requestModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then
        return nil
    end
    RequestModel(hash)
    local timeout = GetGameTimer() + 7000
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do
        Wait(0)
    end
    if not HasModelLoaded(hash) then
        return nil
    end
    return hash
end

local function spawnRaceVehicle(data)
    local start = data.startGrid
    local index = data.participantIndex or 1
    local row = math.floor((index - 1) / 2)
    local lane = (index % 2 == 0) and 1 or -1
    local sideOffset = lane * 1.8
    local backOffset = row * 3.6

    local spawnCoords = GetOffsetFromCoordAndHeadingInWorldCoords(start.x, start.y, start.z, start.w, sideOffset, -backOffset, 0.0)
    local model = requestModel(data.vehicleModel)
    if not model then
        safeNotify(('RC model %s is missing.'):format(tostring(data.vehicleModel)), 'error', 9000)
        return false
    end

    local vehicle = CreateVehicle(model, spawnCoords.x, spawnCoords.y, spawnCoords.z, start.w, true, false)
    SetModelAsNoLongerNeeded(model)

    if not DoesEntityExist(vehicle) then
        safeNotify('Failed to spawn RC vehicle.', 'error')
        return false
    end

    SetVehicleOnGroundProperly(vehicle)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleNumberPlateText(vehicle, data.vehiclePlate or 'RCRACE')
    SetVehicleFuelLevel(vehicle, 100.0)
    SetVehicleDirtLevel(vehicle, 0.0)

    local ped = PlayerPedId()
    TaskWarpPedIntoVehicle(ped, vehicle, -1)
    FreezeEntityPosition(vehicle, true)

    activeVehicle = vehicle
    return true
end

local function getCurrentCheckpoint()
    if not activeRace then return nil end
    return activeRace.checkpoints[activeRace.currentCheckpoint]
end

local function beginRaceLoop()
    if raceThreadRunning then return end
    raceThreadRunning = true

    CreateThread(function()
        local ped = PlayerPedId()
        local leaveVehicleTicks = 0

        while activeRace do
            Wait(0)

            local checkpoint = getCurrentCheckpoint()
            if not checkpoint then
                TriggerServerEvent('hh_rc_racing:server:forfeit', activeRace.raceId)
                cleanupRaceState(true)
                return
            end

            DrawMarker(
                1,
                checkpoint.x, checkpoint.y, checkpoint.z - 1.0,
                0.0, 0.0, 0.0,
                0.0, 0.0, 0.0,
                2.5, 2.5, 1.5,
                84, 204, 255, 180,
                false, false, 2, false, nil, nil, false
            )

            if not activeVehicle or not DoesEntityExist(activeVehicle) then
                safeNotify('Race vehicle missing. Race forfeited.', 'error')
                TriggerServerEvent('hh_rc_racing:server:forfeit', activeRace.raceId)
                cleanupRaceState(false)
                return
            end

            if GetVehiclePedIsIn(ped, false) ~= activeVehicle or GetPedInVehicleSeat(activeVehicle, -1) ~= ped then
                leaveVehicleTicks = leaveVehicleTicks + 1
                if leaveVehicleTicks > 250 then
                    safeNotify('You left your RC car. Race forfeited.', 'error')
                    TriggerServerEvent('hh_rc_racing:server:forfeit', activeRace.raceId)
                    cleanupRaceState(false)
                    return
                end
            else
                leaveVehicleTicks = 0
            end

            local playerCoords = GetEntityCoords(ped)
            local distance = #(playerCoords - vector3(checkpoint.x, checkpoint.y, checkpoint.z))
            if distance <= (activeRace.checkpointRadius or 10.0) then
                activeRace.currentCheckpoint = activeRace.currentCheckpoint + 1

                if activeRace.currentCheckpoint > #activeRace.checkpoints then
                    if activeRace.currentLap < activeRace.laps then
                        activeRace.currentLap = activeRace.currentLap + 1
                        activeRace.currentCheckpoint = 1
                        safeNotify(('Lap %d/%d'):format(activeRace.currentLap, activeRace.laps), 'success', 3500)
                        setupCheckpointBlip(activeRace.checkpoints[activeRace.currentCheckpoint])
                    else
                        local finishMs = GetGameTimer() - activeRace.startedTick
                        TriggerServerEvent('hh_rc_racing:server:finish', activeRace.raceId, finishMs)
                        safeNotify(('Finished! Time: %0.2fs'):format(finishMs / 1000.0), 'success', 8000)
                        cleanupRaceState(false)
                        return
                    end
                else
                    setupCheckpointBlip(activeRace.checkpoints[activeRace.currentCheckpoint])
                end
            end
        end
    end)
end

local function runCountdown(seconds)
    for i = seconds, 1, -1 do
        safeNotify(('RC race starts in %d...'):format(i), 'primary', 900)
        Wait(1000)
    end
end

RegisterNetEvent('hh_rc_racing:client:startRace', function(data)
    if not data or not data.raceId then return end

    if activeRace then
        TriggerServerEvent('hh_rc_racing:server:forfeit', activeRace.raceId)
        cleanupRaceState(true)
    end

    if not spawnRaceVehicle(data) then
        TriggerServerEvent('hh_rc_racing:server:forfeit', data.raceId)
        return
    end

    activeRace = {
        raceId = data.raceId,
        trackLabel = data.trackLabel or data.trackKey or 'RC Race',
        checkpoints = data.checkpoints or {},
        laps = math.max(1, tonumber(data.laps) or 1),
        currentLap = 1,
        currentCheckpoint = 1,
        checkpointRadius = tonumber(data.checkpointRadius) or (Config.CheckpointRadius or 10.0),
        startedTick = 0
    }

    setupCheckpointBlip(activeRace.checkpoints[1])

    local freezeMs = tonumber(data.freezeAfterSpawnMs) or (Config.FreezeAfterSpawnMs or 3000)
    local countdown = math.max(1, tonumber(data.countdownSeconds) or 7)
    if freezeMs < (countdown * 1000) then
        freezeMs = countdown * 1000
    end

    FreezeEntityPosition(activeVehicle, true)
    runCountdown(countdown)
    Wait(math.max(0, freezeMs - (countdown * 1000)))
    FreezeEntityPosition(activeVehicle, false)
    SetVehicleForwardSpeed(activeVehicle, 0.0)

    activeRace.startedTick = GetGameTimer()
    safeNotify(('GO! %s'):format(activeRace.trackLabel), 'success', 2500)
    beginRaceLoop()
    debugLog(('Started race %s on %s'):format(activeRace.raceId, activeRace.trackLabel))
end)

RegisterNetEvent('hh_rc_racing:client:raceEnded', function(raceId, reason)
    if not activeRace or activeRace.raceId ~= raceId then
        return
    end
    safeNotify(('Race ended (%s).'):format(reason or 'finished'), 'primary', 6000)
    cleanupRaceState(false)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    cleanupRaceState(false)
end)
