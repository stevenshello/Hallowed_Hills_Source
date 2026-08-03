local ChairHashes = {}
local OverrideHashes = {}
local MultiSeatHashes = {}

local isSitting = false
local currentSeatKey = nil
local currentTarget = nil
local currentTargetCoords = nil
local pendingSeats = nil
local debugEnabled = Config.Debug

local function notify(msg)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function buildHashes()
    ChairHashes = {}
    OverrideHashes = {}
    MultiSeatHashes = {}

    for _, modelName in ipairs(Config.ChairModels or {}) do
        ChairHashes[GetHashKey(modelName)] = modelName
    end

    for modelName, data in pairs(Config.ModelOverrides or {}) do
        local hash = GetHashKey(modelName)
        OverrideHashes[hash] = data
        ChairHashes[hash] = modelName
    end

    for modelName, data in pairs(Config.MultiSeatModels or {}) do
        local hash = GetHashKey(modelName)
        MultiSeatHashes[hash] = data
        ChairHashes[hash] = modelName
    end
end

local function rotationToDirection(rotation)
    local adjustedRotation = vector3(
        math.rad(rotation.x),
        math.rad(rotation.y),
        math.rad(rotation.z)
    )

    return vector3(
        -math.sin(adjustedRotation.z) * math.abs(math.cos(adjustedRotation.x)),
        math.cos(adjustedRotation.z) * math.abs(math.cos(adjustedRotation.x)),
        math.sin(adjustedRotation.x)
    )
end

local function raycastFromCamera(distance)
    local camCoord = GetGameplayCamCoord()
    local camRot = GetGameplayCamRot(2)
    local direction = rotationToDirection(camRot)
    local destination = camCoord + (direction * distance)

    local rayHandle = StartShapeTestRay(
        camCoord.x, camCoord.y, camCoord.z,
        destination.x, destination.y, destination.z,
        -1,
        PlayerPedId(),
        0
    )

    local _, hit, endCoords, _, entityHit = GetShapeTestResult(rayHandle)
    if hit == 1 and entityHit and entityHit ~= 0 then
        return entityHit, endCoords
    end

    return nil, nil
end

local function drawText3D(coords, text)
    local onScreen, x, y = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end

    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 225)
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(x, y)

    local factor = string.len(text) / 370
    DrawRect(x, y + 0.0125, 0.018 + factor, 0.03, 0, 0, 0, 110)
end

local function isUsableChair(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
    if GetEntityType(entity) ~= 3 then return false end -- object only

    if Config.AllowAnyObject then
        return true
    end

    local model = GetEntityModel(entity)
    return ChairHashes[model] ~= nil
end

local function getBaseSeatKey(entity)
    local coords = GetEntityCoords(entity)
    local model = GetEntityModel(entity)

    -- Rounded coords make the lock stable without needing the object to be networked.
    return ('%s:%.2f:%.2f:%.2f'):format(model, coords.x, coords.y, coords.z)
end

local function getSlotLocalX(slotIndex, seatCount, seatSpacing)
    if seatCount <= 1 then
        return 0.0
    end

    -- Centers two seats at -spacing/2 and +spacing/2.
    -- Centers three seats at -spacing, 0, +spacing.
    local center = (seatCount + 1) / 2.0
    return (slotIndex - center) * seatSpacing
end

local function getSeatCandidates(entity)
    local model = GetEntityModel(entity)
    local modelName = ChairHashes[model] or 'unknown'

    local override = OverrideHashes[model] or {}
    local multi = MultiSeatHashes[model] or {}

    local seatCount = override.seatCount or multi.seatCount or 1
    local seatSpacing = override.seatSpacing or multi.seatSpacing or 0.80

    if Config.AllowAnyObject and not MultiSeatHashes[model] and not OverrideHashes[model] then
        seatCount = 1
    end

    local baseSeatOffset = override.seatOffset or multi.seatOffset or Config.SeatOffset or vector3(0.0, 0.0, 0.0)

    local headingOffset = override.headingOffset
    if headingOffset == nil then headingOffset = multi.headingOffset end
    if headingOffset == nil then headingOffset = Config.HeadingOffset or 180.0 end

    local heading = (GetEntityHeading(entity) + headingOffset) % 360.0
    local baseKey = getBaseSeatKey(entity)
    local pedCoords = GetEntityCoords(PlayerPedId())

    local candidates = {}

    for i = 1, seatCount do
        local localX = getSlotLocalX(i, seatCount, seatSpacing)
        local seatCoords = GetOffsetFromEntityInWorldCoords(
            entity,
            baseSeatOffset.x + localX,
            baseSeatOffset.y,
            baseSeatOffset.z
        )

        candidates[#candidates + 1] = {
            key = ('%s:slot:%s'):format(baseKey, i),
            slot = i,
            seatCount = seatCount,
            x = seatCoords.x,
            y = seatCoords.y,
            z = seatCoords.z,
            heading = heading,
            model = model,
            modelName = modelName,
            distance = #(pedCoords - seatCoords)
        }
    end

    -- Ask the server for the closest slot first, then the next closest.
    table.sort(candidates, function(a, b)
        return a.distance < b.distance
    end)

    return candidates
end

local function findClosestChair()
    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)
    local closestEntity = nil
    local closestDistance = (Config.MaxSitDistance or 2.0) + 0.001

    for _, object in ipairs(GetGamePool('CObject')) do
        if isUsableChair(object) then
            local coords = GetEntityCoords(object)
            local distance = #(pedCoords - coords)

            if distance < closestDistance then
                closestDistance = distance
                closestEntity = object
            end
        end
    end

    return closestEntity
end

local function getTargetChair()
    local ped = PlayerPedId()
    local pedCoords = GetEntityCoords(ped)

    local entity = nil
    local hitCoords = nil

    entity, hitCoords = raycastFromCamera(Config.RaycastDistance or 3.0)

    if entity and isUsableChair(entity) then
        local coords = GetEntityCoords(entity)
        if #(pedCoords - coords) <= (Config.MaxSitDistance or 2.0) then
            return entity, coords
        end
    end

    if Config.UseClosestChairFallback and not Config.AllowAnyObject then
        entity = findClosestChair()
        if entity then
            return entity, GetEntityCoords(entity)
        end
    end

    return nil, nil
end

local function standUp()
    if not isSitting then return end

    local ped = PlayerPedId()

    FreezeEntityPosition(ped, false)
    ClearPedTasksImmediately(ped)

    if currentSeatKey then
        TriggerServerEvent('hh_sitanywhere:server:leaveSeat', currentSeatKey)
    end

    currentSeatKey = nil
    isSitting = false

    -- Small nudge forward so the player does not get stuck inside a chair.
    local coords = GetEntityCoords(ped)
    local forward = GetEntityForwardVector(ped)
    SetEntityCoordsNoOffset(ped, coords.x + forward.x * 0.35, coords.y + forward.y * 0.35, coords.z, false, false, false)
end

local function sitNow(data)
    if isSitting then return end

    local ped = PlayerPedId()

    if IsPedInAnyVehicle(ped, false) then
        notify('You cannot sit while inside a vehicle.')
        TriggerServerEvent('hh_sitanywhere:server:leaveSeat', data.key)
        return
    end

    if IsPedRagdoll(ped) or IsEntityDead(ped) then
        TriggerServerEvent('hh_sitanywhere:server:leaveSeat', data.key)
        return
    end

    currentSeatKey = data.key
    isSitting = true

    ClearPedTasksImmediately(ped)
    SetEntityCoordsNoOffset(ped, data.x, data.y, data.z, false, false, false)
    SetEntityHeading(ped, data.heading)

    TaskStartScenarioAtPosition(
        ped,
        Config.Scenario,
        data.x,
        data.y,
        data.z,
        data.heading,
        -1,
        true,
        true
    )

    if Config.FreezeWhileSitting then
        Wait(500)
        if isSitting then
            FreezeEntityPosition(ped, true)
        end
    end
end

local function trySit(entity)
    if isSitting or pendingSeats then return end
    if not entity or not DoesEntityExist(entity) then return end

    local candidates = getSeatCandidates(entity)
    if #candidates < 1 then return end

    pendingSeats = {}
    local candidateKeys = {}

    for _, data in ipairs(candidates) do
        pendingSeats[data.key] = data
        candidateKeys[#candidateKeys + 1] = data.key

        if debugEnabled then
            print(('[hh_sitanywhere] candidate | model=%s name=%s slot=%s/%s key=%s heading=%.2f coords=%.2f %.2f %.2f distance=%.2f'):format(
                data.model,
                data.modelName,
                data.slot,
                data.seatCount,
                data.key,
                data.heading,
                data.x,
                data.y,
                data.z,
                data.distance
            ))
        end
    end

    TriggerServerEvent('hh_sitanywhere:server:requestSeat', candidateKeys)

    SetTimeout(1500, function()
        if pendingSeats then
            pendingSeats = nil
            notify('Seat request timed out.')
        end
    end)
end

RegisterNetEvent('hh_sitanywhere:client:seatApproved', function(key)
    if not pendingSeats or not pendingSeats[key] then return end

    local data = pendingSeats[key]
    pendingSeats = nil
    sitNow(data)
end)

RegisterNetEvent('hh_sitanywhere:client:seatDenied', function()
    pendingSeats = nil
    notify('All seats are taken.')
end)

RegisterCommand(Config.StandCommand or 'stand', function()
    standUp()
end, false)

RegisterCommand(Config.DebugCommand or 'sitdebug', function()
    debugEnabled = not debugEnabled
    notify(('Sit debug: %s'):format(debugEnabled and 'on' or 'off'))
end, false)

RegisterCommand('sit', function()
    if isSitting then
        standUp()
        return
    end

    local entity = getTargetChair()
    if entity then
        trySit(entity)
    else
        notify('No usable chair found. Aim at a chair or stand closer.')
    end
end, false)

CreateThread(function()
    buildHashes()

    while true do
        if isSitting then
            Wait(0)

            if Config.DrawPrompt then
                local ped = PlayerPedId()
                local coords = GetEntityCoords(ped)
                drawText3D(vector3(coords.x, coords.y, coords.z + 0.55), Config.StandText or '[X] Stand')
            end

            if IsControlJustReleased(0, Config.StandControl or 73) then
                standUp()
            end
        else
            Wait(200)
            currentTarget, currentTargetCoords = getTargetChair()
        end
    end
end)

CreateThread(function()
    while true do
        Wait(0)

        if not isSitting and currentTarget and DoesEntityExist(currentTarget) then
            local coords = currentTargetCoords or GetEntityCoords(currentTarget)
            local model = GetEntityModel(currentTarget)
            local modelName = ChairHashes[model] or 'unknown'
            local multi = MultiSeatHashes[model]
            local slotText = ''

            if multi then
                slotText = (' | seats: %s'):format(multi.seatCount or 2)
            end

            if Config.DrawPrompt then
                drawText3D(vector3(coords.x, coords.y, coords.z + 0.85), Config.PromptText or '[E] Sit')
            end

            if debugEnabled then
                drawText3D(vector3(coords.x, coords.y, coords.z + 1.05), ('model: %s | %s%s'):format(model, modelName, slotText))
            end

            if IsControlJustReleased(0, Config.SitControl or 38) then
                trySit(currentTarget)
            end
        else
            Wait(150)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    if isSitting then
        FreezeEntityPosition(PlayerPedId(), false)
        ClearPedTasksImmediately(PlayerPedId())

        if currentSeatKey then
            TriggerServerEvent('hh_sitanywhere:server:leaveSeat', currentSeatKey)
        end
    end
end)
