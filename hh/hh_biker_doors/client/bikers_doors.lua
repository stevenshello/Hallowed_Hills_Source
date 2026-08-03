local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = QBCore.Functions.GetPlayerData()
local BIKER_DOORS_ACTIVE = true
local BIKER_DOORS_REASON = 'ok'
local DoorsConfig = (Config and Config.BikerDoors) or _G.HH_BikerDoorsConfig

if not DoorsConfig then
    DoorsConfig = {
        Enabled = true,
        Debug = true,
        RequiredJob = 'bikers',
        SearchRadius = 140.0,
        InteractDistance = 2.0,
        SearchRefreshMs = 3000,
        Doors = {
            { key = 'pawn_main', model = 'k4mb1_door_pawn_main', minGrade = 0, label = 'Pawn Main Door', requiredJob = 'bikers' },
            { key = 'offdoor_247', model = 'v_ilev_247_offdorr', minGrade = 0, label = 'Pawn Office Door', requiredJob = 'bikers' },
            { key = 'fib_door3', model = 'v_ilev_fib_door3', minGrade = 2, label = 'Pawn Secure Door', requiredJob = 'bikers' },
            { key = 'bk_safegate', model = 'v_ilev_bk_safegate', minGrade = 2, label = 'Pawn Safe Gate', requiredJob = 'bikers' },
            { key = 'cf_officedoor', model = 'v_ilev_cf_officedoor', minGrade = 2, label = 'Pawn Manager Door', requiredJob = 'bikers' },
        }
    }
    BIKER_DOORS_REASON = 'Config missing, using built-in defaults'
elseif DoorsConfig.Enabled ~= true then
    BIKER_DOORS_ACTIVE = false
    BIKER_DOORS_REASON = 'DoorsConfig.Enabled is false'
end

print(('[HallowedHills][BikerDoors] client loaded (active=%s, reason=%s)'):format(tostring(BIKER_DOORS_ACTIVE), BIKER_DOORS_REASON))

local doorByKey = {}
local lastScanAt = 0
local interactDistance = DoorsConfig.InteractDistance or 2.0
local searchRefreshMs = DoorsConfig.SearchRefreshMs or 3000
local discoverDistance = DoorsConfig.SearchRadius or 35.0
local debugEnabled = DoorsConfig.Debug == true
local loggedDoorMiss = {}
local loggedNearestEntity = {}
local modelNameByHash = {}

local function toVector3Like(value)
    if not value then
        return nil
    end
    if type(value) == "vector3" then
        return value
    end
    if type(value) == "vector4" then
        return vector3(value.x, value.y, value.z)
    end
    if type(value) == "table" then
        local x = value.x or value[1]
        local y = value.y or value[2]
        local z = value.z or value[3]
        if x and y and z then
            return vector3(tonumber(x), tonumber(y), tonumber(z))
        end
    end
    return nil
end

local function dbg(msg)
    if debugEnabled then
        print(('[HallowedHills][BikerDoors] %s'):format(msg))
    end
end

local function resolveModelName(hash)
    return modelNameByHash[hash] or ('unknown_%s'):format(hash)
end

local function findNearestObject(playerCoords, maxDistance)
    local objects = GetGamePool('CObject')
    local nearestObj, nearestDist, nearestHash
    local radius = maxDistance or discoverDistance

    for i = 1, #objects do
        local obj = objects[i]
        local coords = GetEntityCoords(obj)
        local dist = #(playerCoords - coords)
        if dist <= radius and (not nearestDist or dist < nearestDist) then
            nearestObj = obj
            nearestDist = dist
            nearestHash = GetEntityModel(obj)
        end
    end

    if not nearestObj then
        return nil
    end

    return nearestObj, nearestDist, nearestHash, resolveModelName(nearestHash)
end

local function draw3DText(coords, text)
    local onScreen, worldX, worldY = World3dToScreen2d(coords.x, coords.y, coords.z)
    local camCoords = GetGameplayCamCoord()
    local scale = 200 / (GetGameplayCamFov() * #(camCoords - coords))
    if onScreen then
        SetTextScale(0.8, 0.45 * scale)
        SetTextFont(4)
        SetTextColour(255, 255, 255, 255)
        SetTextEdge(2, 0, 0, 0, 150)
        SetTextOutline()
        SetTextCentre(1)
        BeginTextCommandDisplayText('STRING')
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(worldX, worldY)
    end
end

local function getCurrentJobName()
    return tostring((((PlayerData or {}).job or {}).name) or "")
end

local function canUseDoor(door)
    if not BIKER_DOORS_ACTIVE then
        return false, BIKER_DOORS_REASON
    end
    local requiredJob = tostring(door.requiredJob or DoorsConfig.RequiredJob or "bikers")
    if getCurrentJobName() ~= requiredJob then
        local requiredJobLabel = requiredJob
        local sharedJob = QBCore and QBCore.Shared and QBCore.Shared.Jobs and QBCore.Shared.Jobs[requiredJob]
        if sharedJob and tostring(sharedJob.label or "") ~= "" then
            requiredJobLabel = tostring(sharedJob.label)
        end
        return false, ('%s only'):format(requiredJobLabel)
    end
    local grade = ((((PlayerData or {}).job or {}).grade or {}).level) or 0
    if grade < (door.minGrade or 0) then
        return false, ('Grade %d+ required'):format(door.minGrade or 0)
    end
    return true
end

local function getDoorSearchOriginAndRadius(door, playerCoords)
    local origin = toVector3Like(door.searchOrigin) or toVector3Like(DoorsConfig.SearchCenter) or playerCoords
    local radius = tonumber(door.searchRadius) or tonumber(DoorsConfig.SearchRadius) or discoverDistance
    if radius < 1.0 then
        radius = discoverDistance
    end
    return origin, radius
end

local function applyDoorState(door)
    if not (door and door.found and door.doorHash and IsDoorRegisteredWithSystem(door.doorHash)) then
        return
    end

    if door.locked then
        DoorSystemSetDoorState(door.doorHash, 4, false, false)
        DoorSystemSetDoorState(door.doorHash, 1, false, false)
        DoorSystemSetOpenRatio(door.doorHash, 0.0, true, true)
    else
        DoorSystemSetDoorState(door.doorHash, 0, false, false)
    end
end

local function registerDoorSystem(door)
    if not (door and door.object and DoesEntityExist(door.object)) then return end
    local coords = GetEntityCoords(door.object)
    door.objCoords = vector3(coords.x, coords.y, coords.z)
    door.promptCoords = vector3(coords.x, coords.y, coords.z + 1.0)
    door.doorHash = ('hh_bikerdoor_%s'):format(door.key)

    if not IsDoorRegisteredWithSystem(door.doorHash) then
        AddDoorToSystem(door.doorHash, door.modelHash, door.objCoords.x, door.objCoords.y, door.objCoords.z, false, false, false)
    end

    door.found = true
    applyDoorState(door)
    dbg(('Registered door %s at %.2f %.2f %.2f'):format(door.key, door.objCoords.x, door.objCoords.y, door.objCoords.z))
end

local function findDoorObject(door, playerCoords)
    if door.object and DoesEntityExist(door.object) then
        return true
    end

    local origin, radius = getDoorSearchOriginAndRadius(door, playerCoords)
    local obj = GetClosestObjectOfType(
        origin.x, origin.y, origin.z,
        radius,
        door.modelHash,
        false, false, false
    )

    if obj and obj ~= 0 then
        door.object = obj
        registerDoorSystem(door)
        return true
    end

    return false
end

local function scanDoors(playerCoords)
    for _, door in pairs(doorByKey) do
        if not door.found or not (door.object and DoesEntityExist(door.object)) then
            door.found = false
            door.object = nil
            local found = findDoorObject(door, playerCoords)
            if found then
                loggedDoorMiss[door.key] = nil
            elseif debugEnabled and not loggedDoorMiss[door.key] then
                loggedDoorMiss[door.key] = true
                local origin, radius = getDoorSearchOriginAndRadius(door, playerCoords)
                local obj, dist, hash, modelName = findNearestObject(origin, radius)
                if obj then
                    local entityKey = ('%s_%s'):format(hash, obj)
                    if not loggedNearestEntity[entityKey] then
                        loggedNearestEntity[entityKey] = true
                        dbg(('Door %s not found. Nearest object once: entity=%s hash=%s model=%s dist=%.2f')
                            :format(door.key, obj, hash, modelName, dist))
                    else
                        dbg(('Door %s not found. Nearest object already logged once (entity=%s).')
                            :format(door.key, obj))
                    end
                else
                    dbg(('Door %s not found. No object within %.1f units.'):format(door.key, radius))
                end
            end
        end
    end
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    if BIKER_DOORS_ACTIVE then
        TriggerServerEvent('hallowed_hills:bikerdoors:server:requestStates')
    end
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerData.job = job
end)

RegisterNetEvent('hallowed_hills:bikerdoors:client:syncStates', function(states)
    if type(states) ~= 'table' then return end
    for key, locked in pairs(states) do
        local door = doorByKey[key]
        if door then
            door.locked = locked and true or false
            applyDoorState(door)
        end
    end
end)

RegisterNetEvent('hallowed_hills:bikerdoors:client:setState', function(doorKey, locked)
    local door = doorByKey[doorKey]
    if not door then return end
    door.locked = locked and true or false
    applyDoorState(door)
end)

CreateThread(function()
    if not BIKER_DOORS_ACTIVE then
        return
    end
    for _, def in ipairs(DoorsConfig.Doors or {}) do
        local modelHash = joaat(def.model)
        modelNameByHash[modelHash] = def.model
        doorByKey[def.key] = {
            key = def.key,
            label = def.label or def.key,
            model = def.model,
            modelHash = modelHash,
            minGrade = def.minGrade or 0,
            requiredJob = tostring(def.requiredJob or DoorsConfig.RequiredJob or "bikers"),
            searchOrigin = toVector3Like(def.searchOrigin),
            searchRadius = tonumber(def.searchRadius),
            locked = true,
            found = false,
            object = nil,
            doorHash = nil,
            objCoords = nil,
            promptCoords = nil
        }
    end

    Wait(1500)
    TriggerServerEvent('hallowed_hills:bikerdoors:server:requestStates')
end)

RegisterCommand('bikerdoornearest', function()
    if not BIKER_DOORS_ACTIVE then
        print(('[HallowedHills][BikerDoors] /bikerdoornearest ignored: %s'):format(BIKER_DOORS_REASON))
        TriggerEvent('QBCore:Notify', ('Biker doors inactive: %s'):format(BIKER_DOORS_REASON), 'error')
        return
    end
    local ped = PlayerPedId()
    local playerCoords = GetEntityCoords(ped)
    local obj, dist, hash, modelName = findNearestObject(playerCoords, 60.0)
    if obj then
        dbg(('Nearest object probe: entity=%s hash=%s model=%s dist=%.2f'):format(obj, hash, modelName, dist))
        TriggerEvent('QBCore:Notify', ('Nearest object: %s (hash %s, entity %s, %.1fm)')
            :format(modelName, hash, obj, dist), 'primary')
    else
        dbg('Nearest object probe: no object found in 60.0 units.')
        TriggerEvent('QBCore:Notify', 'No nearby object found in 60 units.', 'error')
    end
end, false)
RegisterCommand('hhdoornearest', function()
    ExecuteCommand('bikerdoornearest')
end, false)

RegisterCommand('bikerdoordebug', function()
    debugEnabled = not debugEnabled
    loggedDoorMiss = {}
    loggedNearestEntity = {}
    TriggerEvent('QBCore:Notify', ('Biker door debug: %s'):format(debugEnabled and 'ON' or 'OFF'), 'primary')
end, false)
RegisterCommand('hhdoordebug', function()
    ExecuteCommand('bikerdoordebug')
end, false)

CreateThread(function()
    Wait(2500)
    print('[HallowedHills][BikerDoors] Commands registered: /bikerdoornearest /bikerdoordebug /hhdoornearest /hhdoordebug')
    TriggerEvent('chat:addSuggestion', '/bikerdoornearest', 'Show nearest object id/hash/model for biker door debug')
    TriggerEvent('chat:addSuggestion', '/bikerdoordebug', 'Toggle biker door debug logs')
    TriggerEvent('chat:addSuggestion', '/hhdoornearest', 'Alias for /bikerdoornearest')
    TriggerEvent('chat:addSuggestion', '/hhdoordebug', 'Alias for /bikerdoordebug')
end)

CreateThread(function()
    if not BIKER_DOORS_ACTIVE then
        return
    end
    while true do
        local ped = PlayerPedId()
        local playerCoords = GetEntityCoords(ped)
        local now = GetGameTimer()
        if now - lastScanAt >= searchRefreshMs then
            scanDoors(playerCoords)
            lastScanAt = now
        end

        local closestDoor = nil
        local closestDist = interactDistance + 0.5

        for _, door in pairs(doorByKey) do
            if door.found and door.promptCoords then
                local dist = #(playerCoords - door.promptCoords)
                if dist < closestDist then
                    closestDoor = door
                    closestDist = dist
                end
            end
        end

        if closestDoor then
            local canUse, reason = canUseDoor(closestDoor)
            local action = closestDoor.locked and 'Unlock Door' or 'Lock Door'
            local prompt = canUse and ('~g~[E]~w~ %s'):format(action) or ('~r~%s~w~'):format(reason)
            draw3DText(closestDoor.promptCoords, prompt)

            if canUse and IsControlJustReleased(0, 38) then
                TriggerServerEvent('hallowed_hills:bikerdoors:server:toggle', closestDoor.key)
                Wait(250)
            else
                Wait(0)
            end
        else
            Wait(250)
        end
    end
end)
