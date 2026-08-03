local CFG = Config or {}
local HASHES = {
    carrier = {},
    truckBed = {},
    hitch = {},
    small = {},
    sideBySideBike = {},
    noSideBySide = {},
    carrierOverride = {},
    flatTowOverride = {},
    rampOverride = {}
}

local function deepCopy(value)
    if type(value) ~= 'table' then return value end
    local out = {}
    for k, v in pairs(value) do out[k] = deepCopy(v) end
    return out
end

local function deepMerge(base, extra)
    local out = deepCopy(base or {})
    for k, v in pairs(extra or {}) do
        if k ~= 'models' and k ~= 'inherit' then
            if type(v) == 'table' and type(out[k]) == 'table' then
                out[k] = deepMerge(out[k], v)
            else
                out[k] = deepCopy(v)
            end
        end
    end
    return out
end

local function buildHashes()
    for _, name in ipairs(CFG.TrailerCarrierModels or {}) do HASHES.carrier[GetHashKey(name)] = true end
    for _, name in ipairs(CFG.TruckBedModels or {}) do HASHES.truckBed[GetHashKey(name)] = true end
    for _, name in ipairs(CFG.TrailerHitchModels or {}) do HASHES.hitch[GetHashKey(name)] = true end
    for _, name in ipairs(CFG.SmallVehicleModels or {}) do HASHES.small[GetHashKey(name)] = true end
    for _, name in ipairs(CFG.SideBySideBikeModels or {}) do HASHES.sideBySideBike[GetHashKey(name)] = true end
    for _, name in ipairs(CFG.NoSideBySideModels or {}) do HASHES.noSideBySide[GetHashKey(name)] = true end

    for _, entry in ipairs(((CFG.Ramps or {}).modelOverrides) or {}) do
        for _, name in ipairs(entry.models or {}) do
            HASHES.rampOverride[GetHashKey(name)] = entry
        end
    end

    for _, entry in ipairs(((CFG.Placement or {}).modelOverrides) or {}) do
        local base = ((CFG.CarrierProfiles or {})[entry.inherit or '']) or {}
        local merged = deepMerge(base, entry)
        for _, name in ipairs(entry.models or {}) do
            HASHES.carrierOverride[GetHashKey(name)] = merged
        end
    end

    local flatTowOverrideSources = {}
    if (CFG.FlatTow or {}).modelOverrides then
        flatTowOverrideSources[#flatTowOverrideSources + 1] = CFG.FlatTow.modelOverrides
    end
    if (CFG.Placement or {}).flatTowOverrides and (CFG.Placement.flatTowOverrides ~= (CFG.FlatTow or {}).modelOverrides) then
        flatTowOverrideSources[#flatTowOverrideSources + 1] = CFG.Placement.flatTowOverrides
    end

    for _, source in ipairs(flatTowOverrideSources) do
        for _, entry in ipairs(source or {}) do
            for _, name in ipairs(entry.models or {}) do
                HASHES.flatTowOverride[GetHashKey(name)] = entry
            end
        end
    end
end

CreateThread(function()
    Wait(100)
    buildHashes()
end)

local function cfg(path, default)
    local cur = CFG
    for key in string.gmatch(path, '[^%.]+') do
        if type(cur) ~= 'table' or cur[key] == nil then return default end
        cur = cur[key]
    end
    return cur
end

local function notify(message, ntype)
    ntype = ntype or 'primary'
    if GetResourceState('qb-core') == 'started' then
        TriggerEvent('QBCore:Notify', message, ntype)
    else
        local color = '^3'
        if ntype == 'success' then color = '^2' elseif ntype == 'error' then color = '^1' end
        TriggerEvent('chat:addMessage', { args = { color .. (CFG.Brand or 'HH Trailers'), message } })
    end
end

local function draw3DText(x, y, z, text, scale)
    scale = scale or 0.32
    SetDrawOrigin(x, y, z, 0)
    SetTextFont(0)
    SetTextProportional(1)
    SetTextScale(scale, scale)
    SetTextColour(255, 255, 255, 220)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function requestControl(entity, tries, waitMs)
    tries = tries or cfg('General.requestControlTries', 60)
    waitMs = waitMs or cfg('General.requestControlWaitMs', 25)
    if not DoesEntityExist(entity) then return false end
    NetworkRequestControlOfEntity(entity)
    local count = 0
    while not NetworkHasControlOfEntity(entity) and count < tries do
        NetworkRequestControlOfEntity(entity)
        Wait(waitMs)
        count = count + 1
    end
    return NetworkHasControlOfEntity(entity)
end

local function speedOf(entity)
    if not DoesEntityExist(entity) then return 0.0 end
    local v = GetEntityVelocity(entity)
    return math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

local function getDims(entity)
    local minDim, maxDim = GetModelDimensions(GetEntityModel(entity))
    local length = math.abs((maxDim.y or 0.0) - (minDim.y or 0.0))
    local width = math.abs((maxDim.x or 0.0) - (minDim.x or 0.0))
    local height = math.abs((maxDim.z or 0.0) - (minDim.z or 0.0))
    return minDim, maxDim, length, width, height
end

local function isSmallLoadVehicle(vehicle)
    if not DoesEntityExist(vehicle) then return false end
    local model = GetEntityModel(vehicle)
    if HASHES.small[model] then return true end
    local class = GetVehicleClass(vehicle)
    return (CFG.SmallVehicleClasses or {})[class] == true
end

local function canUseSideBySideSlot(vehicle)
    if not DoesEntityExist(vehicle) then return false end

    local model = GetEntityModel(vehicle)
    if HASHES.noSideBySide[model] then return false end

    local _, _, _, width = getDims(vehicle)
    local maxWidth = cfg('Loading.sideBySideMaxWidth', 1.10)
    if maxWidth and width and width > maxWidth then return false end

    if HASHES.sideBySideBike[model] then return true end

    local class = GetVehicleClass(vehicle)
    return (CFG.SideBySideBikeClasses or {})[class] == true
end

local function isNativeTrailerCandidate(vehicle)
    if not DoesEntityExist(vehicle) or not IsEntityAVehicle(vehicle) then return false end
    local model = GetEntityModel(vehicle)
    if HASHES.hitch[model] then return true end
    local class = GetVehicleClass(vehicle)
    if class == 11 then return true end -- utility/trailer-ish customs often land here
    local _, _, length, width = getDims(vehicle)
    return length > 5.8 and width > 1.75
end

local function getCarrierProfile(vehicle)
    if not DoesEntityExist(vehicle) or not IsEntityAVehicle(vehicle) then return nil, nil end
    local model = GetEntityModel(vehicle)
    if HASHES.carrierOverride[model] then
        return 'model_override', HASHES.carrierOverride[model]
    end
    if HASHES.truckBed[model] then
        return 'truck_bed', (CFG.CarrierProfiles or {}).truck_bed
    end
    if HASHES.carrier[model] or HASHES.hitch[model] then
        return 'trailer', (CFG.CarrierProfiles or {}).trailer
    end
    if cfg('AllowGenericLargeCarriers', true) then
        local _, _, length, width = getDims(vehicle)
        local min = CFG.GenericLargeCarrierMinimum or { length = 5.2, width = 1.75 }
        if length >= (min.length or 5.2) and width >= (min.width or 1.75) then
            return 'generic_large', (CFG.CarrierProfiles or {}).generic_large
        end
    end
    return nil, nil
end

local function isCarrier(vehicle)
    local _, profile = getCarrierProfile(vehicle)
    return profile ~= nil
end

local function headingLerp(a, b, t)
    local delta = ((b - a + 540.0) % 360.0) - 180.0
    return (a + delta * t) % 360.0
end

local function smoothstep(t)
    if t < 0.0 then t = 0.0 elseif t > 1.0 then t = 1.0 end
    return t * t * (3.0 - 2.0 * t)
end

local function groundZAt(x, y, zStart)
    local ray = StartShapeTestRay(x, y, zStart + 3.0, x, y, zStart - 25.0, 1, 0, 0)
    local _, hit, hitPos = GetShapeTestResult(ray)
    if hit == 1 or hit == true then return hitPos.z end
    return zStart
end

local function deckWorldPoint(carrier, slot)
    local localX = slot.x or 0.0
    local localY = slot.y or 0.0
    local extraZ = slot.z or 0.0

    -- v3.1: use configured slot offsets by default. The old deck raycast can miss
    -- custom trailer decks and place vehicles way up in the air. Config wins now.
    if cfg('Loading.useConfiguredSlotOffsets', true) then
        local pt = GetOffsetFromEntityInWorldCoords(carrier, localX, localY, extraZ)
        return vector3(pt.x, pt.y, pt.z)
    end

    local minDim, maxDim = GetModelDimensions(GetEntityModel(carrier))
    local above = GetOffsetFromEntityInWorldCoords(carrier, localX, localY, (maxDim.z or 1.0) + 2.0)
    local below = GetOffsetFromEntityInWorldCoords(carrier, localX, localY, (minDim.z or -1.0) - 2.0)
    local ray = StartShapeTestRay(above.x, above.y, above.z, below.x, below.y, below.z, 511, carrier, 0)
    local _, hit, hitPos = GetShapeTestResult(ray)
    local baseZ = above.z
    if hit == 1 or hit == true then baseZ = hitPos.z end
    return vector3(above.x, above.y, baseZ + extraZ)
end

local function getAttachedVehiclesOnCarrier(carrier)
    local found = {}
    if not DoesEntityExist(carrier) then return found end
    local carrierNet = NetworkGetNetworkIdFromEntity(carrier)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= carrier and DoesEntityExist(vehicle) then
            local state = Entity(vehicle).state
            if state and state.hhCarrier == carrierNet then
                found[#found + 1] = vehicle
            end
        end
    end
    return found
end

local function isVehicleAlreadyLoaded(vehicle)
    if not DoesEntityExist(vehicle) then return false end
    local state = Entity(vehicle).state
    return state and state.hhCarrier ~= nil
end

local function isSlotOccupied(carrier, slotName)
    local carrierNet = NetworkGetNetworkIdFromEntity(carrier)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= carrier and DoesEntityExist(vehicle) then
            local state = Entity(vehicle).state
            if state and state.hhCarrier == carrierNet and state.hhSlot == slotName then return true end
        end
    end
    return false
end

local function canSlotAccept(slot, small, loadVehicle)
    if slot.sideBySideOnly and cfg('Loading.sideBySideBikesOnly', true) then
        if not canUseSideBySideSlot(loadVehicle) then return false end
    end

    local accepts = slot.accepts or 'any'
    if accepts == 'any' then return true end
    if accepts == 'small' and small then return true end
    if accepts == 'car' and not small then return true end
    return false
end

local function chooseSlot(carrier, loadVehicle, requestedSlot)
    local _, profile = getCarrierProfile(carrier)
    if not profile or not profile.slots then return nil, nil end
    local small = isSmallLoadVehicle(loadVehicle)
    if small and not profile.allowSmall then return nil, 'small_not_allowed' end
    if not small and not profile.allowCars then return nil, 'cars_not_allowed' end

    if requestedSlot and requestedSlot ~= '' then
        local key = requestedSlot:lower()
        if key == 'left' then key = 'bike_left' end
        if key == 'right' then key = 'bike_right' end
        if key == 'center' then key = small and 'bike_center' or 'car_center' end
        local slot = profile.slots[key]
        if not slot then return nil, 'bad_slot' end
        if slot.sideBySideOnly and cfg('Loading.sideBySideBikesOnly', true) and not canUseSideBySideSlot(loadVehicle) then
            return nil, 'side_by_side_bikes_only'
        end
        if not canSlotAccept(slot, small, loadVehicle) then return nil, 'slot_wrong_vehicle' end
        if isSlotOccupied(carrier, key) then return nil, 'slot_occupied' end
        return key, slot
    end

    local order = {}
    if small then
        if cfg('Loading.allowTwoBikesSideBySide', true) and canUseSideBySideSlot(loadVehicle) then
            order = { 'bike_left', 'bike_right', 'bike_center', 'car_center' }
        else
            -- Quads/ATVs still load, just not side-by-side. They use center only.
            order = { 'bike_center', 'car_center' }
        end
    else
        order = { 'car_center' }
    end

    for _, key in ipairs(order) do
        local slot = profile.slots[key]
        if slot and canSlotAccept(slot, small, loadVehicle) and not isSlotOccupied(carrier, key) then
            return key, slot
        end
    end
    return nil, 'slot_occupied'
end

local function setPairCollision(a, b, enabled)
    if DoesEntityExist(a) and DoesEntityExist(b) then
        SetEntityNoCollisionEntity(a, b, not enabled)
        SetEntityNoCollisionEntity(b, a, not enabled)
    end
end


local findNearestCarrier

local function getRampProfile(vehicle)
    if not DoesEntityExist(vehicle) then return nil end
    local override = HASHES.rampOverride[GetEntityModel(vehicle)]
    if override then return override end
    return {
        doors = cfg('Ramps.defaultDoors', { 5, 4 }),
        extras = cfg('Ramps.defaultExtras', {})
    }
end

local function vehicleHasDoorSafe(vehicle, door)
    if not DoesEntityExist(vehicle) then return false end
    if type(DoesVehicleHaveDoor) == 'function' then
        local ok, result = pcall(DoesVehicleHaveDoor, vehicle, door)
        if ok then return result == true end
    end
    -- Some custom vehicles do not report doors properly. Try configured door anyway.
    return true
end

local function setRampState(carrier, open, silent)
    if not cfg('Ramps.enabled', true) then
        if not silent then notify('Trailer ramps are disabled in config.', 'error') end
        return false
    end
    if not DoesEntityExist(carrier) or not isCarrier(carrier) then
        if not silent then notify('No trailer or ramp-capable carrier found.', 'error') end
        return false
    end
    if cfg('Ramps.onlyWhenStopped', true) and speedOf(carrier) > cfg('General.maxOperateSpeed', 0.75) then
        if not silent then notify('Stop before folding trailer ramps.', 'error') end
        return false
    end

    requestControl(carrier)
    local profile = getRampProfile(carrier) or {}
    local didAnything = false

    for _, door in ipairs(profile.doors or {}) do
        if vehicleHasDoorSafe(carrier, door) then
            if open then
                SetVehicleDoorOpen(carrier, door, false, false)
            else
                SetVehicleDoorShut(carrier, door, false)
            end
            didAnything = true
        end
    end

    for _, extra in ipairs(profile.extras or {}) do
        local extraId = type(extra) == 'table' and extra.id or extra
        if extraId and DoesExtraExist(carrier, extraId) then
            local enabledWhenOpen = true
            if type(extra) == 'table' and extra.enabledWhenOpen ~= nil then enabledWhenOpen = extra.enabledWhenOpen end
            local shouldEnable = open and enabledWhenOpen or ((not open) and (not enabledWhenOpen))
            -- SetVehicleExtra disable flag: false/0 shows the extra, true/1 hides it.
            SetVehicleExtra(carrier, extraId, shouldEnable and 0 or 1)
            didAnything = true
        end
    end

    Entity(carrier).state:set('hhRampsOpen', open == true, true)
    if not silent then
        if open then notify('Trailer ramps folded down.', 'success') else notify('Trailer ramps folded up.', 'success') end
    end
    return didAnything
end

local function performRamps(carrier, action)
    if not DoesEntityExist(carrier) or not isCarrier(carrier) then
        carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    end
    if not DoesEntityExist(carrier) or not isCarrier(carrier) then notify('No trailer or truck bed found.', 'error') return end

    action = (action or 'toggle'):lower()
    if action == 'down' or action == 'open' or action == 'lower' then
        setRampState(carrier, true, false)
    elseif action == 'up' or action == 'close' or action == 'raise' or action == 'fold' then
        setRampState(carrier, false, false)
    else
        local state = Entity(carrier).state
        setRampState(carrier, not (state and state.hhRampsOpen == true), false)
    end
end

findNearestCarrier = function(radius, exclude)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local best, bestDist = 0, radius or cfg('General.maxCarrierDistance', 5.0)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= exclude and isCarrier(vehicle) then
            local d = #(GetEntityCoords(vehicle) - pos)
            if d < bestDist then
                best = vehicle
                bestDist = d
            end
        end
    end
    return best
end

local function findNearestTrailerForHitch(radius, exclude)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local best, bestDist = 0, radius or cfg('TrailerConnect.maxDistance', 7.5)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= exclude and isNativeTrailerCandidate(vehicle) then
            local d = #(GetEntityCoords(vehicle) - pos)
            if d < bestDist then
                best = vehicle
                bestDist = d
            end
        end
    end
    return best
end

local function findVehicleToLoad(carrier)
    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        local current = GetVehiclePedIsIn(ped, false)
        if current ~= carrier then return current end
    end

    local carrierPos = GetEntityCoords(carrier)
    local best, bestDist = 0, cfg('General.maxLoadVehicleDistance', 8.5)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= carrier and DoesEntityExist(vehicle) and not isVehicleAlreadyLoaded(vehicle) then
            local d = #(GetEntityCoords(vehicle) - carrierPos)
            if d < bestDist then
                best = vehicle
                bestDist = d
            end
        end
    end
    return best
end

local function attachLoadedVehicle(carrier, vehicle, slotName, slot, finalWorld)
    if not cfg('Loading.attachAfterLoad', true) then return end
    local localPos = GetOffsetFromEntityGivenWorldCoords(carrier, finalWorld.x, finalWorld.y, finalWorld.z)
    local rotZ = slot.heading or 0.0
    AttachEntityToEntity(vehicle, carrier, 0, localPos.x, localPos.y, localPos.z, 0.0, 0.0, rotZ, false, true, false, false, 2, true)
    Entity(vehicle).state:set('hhCarrier', NetworkGetNetworkIdFromEntity(carrier), true)
    Entity(vehicle).state:set('hhSlot', slotName, true)
    Entity(vehicle).state:set('hhStrapped', true, true)
    Entity(vehicle).state:set('hhLoadedBy', GetPlayerServerId(PlayerId()), true)
end

local function clearLoadedState(vehicle)
    if not DoesEntityExist(vehicle) then return end
    local state = Entity(vehicle).state
    if state then
        state:set('hhCarrier', nil, true)
        state:set('hhSlot', nil, true)
        state:set('hhStrapped', nil, true)
        state:set('hhLoadedBy', nil, true)
    end
end

local function vehicleEmptyEnough(vehicle)
    if not cfg('General.requireEmptyVehicleToLoad', false) then return true end
    if GetPedInVehicleSeat(vehicle, -1) ~= 0 then return false end
    if GetVehicleNumberOfPassengers(vehicle) > 0 then return false end
    return true
end

local function performLoad(carrier, requestedSlot)
    if not cfg('Loading.enabled', true) then notify('Loading is disabled in config.', 'error') return end
    if not DoesEntityExist(carrier) or not isCarrier(carrier) then notify('No usable trailer or truck bed found.', 'error') return end

    local ped = PlayerPedId()
    local loadVehicle = findVehicleToLoad(carrier)
    if loadVehicle == 0 then notify('No vehicle found to strap down.', 'error') return end
    if loadVehicle == carrier then notify('Cannot load the carrier onto itself. Physics would file a complaint.', 'error') return end
    if isVehicleAlreadyLoaded(loadVehicle) then notify('That vehicle is already strapped down.', 'error') return end
    if cfg('General.stoppedOnly', true) and (speedOf(carrier) > cfg('General.maxOperateSpeed', 0.75) or speedOf(loadVehicle) > cfg('General.maxOperateSpeed', 0.75)) then
        notify('Stop both vehicles before loading.', 'error')
        return
    end
    if not vehicleEmptyEnough(loadVehicle) then notify('Empty the vehicle before loading it.', 'error') return end
    if #(GetEntityCoords(ped) - GetEntityCoords(carrier)) > cfg('General.maxCarrierDistance', 5.0) + 1.5 then
        notify('Get closer to the trailer or truck bed.', 'error')
        return
    end

    local slotName, slotOrReason = chooseSlot(carrier, loadVehicle, requestedSlot)
    if not slotName then
        if slotOrReason == 'cars_not_allowed' then
            notify('Truck beds are set for bikes/quads only. Use a trailer for cars.', 'error')
        elseif slotOrReason == 'slot_occupied' then
            notify('No empty strap slot is available.', 'error')
        elseif slotOrReason == 'bad_slot' then
            notify('Unknown slot. Try left, right, or center.', 'error')
        elseif slotOrReason == 'side_by_side_bikes_only' then
            notify('Only bikes can use left/right side-by-side slots. Quads/ATVs use center.', 'error')
        else
            notify('That vehicle does not fit that strap slot.', 'error')
        end
        return
    end
    local slot = slotOrReason

    if cfg('Ramps.autoOpenForLoad', true) then
        setRampState(carrier, true, true)
        Wait(cfg('Ramps.actionDelayMs', 650))
    end

    requestControl(carrier)
    requestControl(loadVehicle)

    if cfg('Loading.freezeCarrierDuringWinch', true) then FreezeEntityPosition(carrier, true) end
    if cfg('Loading.disableCollisionWhileMoving', true) then setPairCollision(carrier, loadVehicle, false) end

    SetVehicleEngineOn(loadVehicle, false, true, false)
    FreezeEntityPosition(loadVehicle, true)

    local start = GetEntityCoords(loadVehicle)
    local target = deckWorldPoint(carrier, slot)
    local heading = (GetEntityHeading(carrier) + (slot.heading or 0.0)) % 360.0
    local startHeading = GetEntityHeading(loadVehicle)
    local profile = select(2, getCarrierProfile(carrier))
    local backDistance = (profile and profile.rampBackDistance) or cfg('Loading.defaultUnloadBackDistance', 6.5)
    local rampStartRaw = GetOffsetFromEntityInWorldCoords(carrier, slot.x or 0.0, (slot.y or 0.0) - backDistance, 0.0)
    local rampStartZ = groundZAt(rampStartRaw.x, rampStartRaw.y, target.z + 2.0) + 0.15
    local rampStart = vector3(rampStartRaw.x, rampStartRaw.y, rampStartZ)
    local rampMid = GetOffsetFromEntityInWorldCoords(carrier, slot.x or 0.0, ((slot.y or 0.0) - (backDistance * 0.45)), 0.35)
    local mid = vector3(rampMid.x, rampMid.y, math.max(rampMid.z, target.z + 0.25))

    local duration = cfg('Loading.winchDurationMs', 3500)
    local t0 = GetGameTimer()
    local tEnd = t0 + duration
    while GetGameTimer() < tEnd do
        local t = (GetGameTimer() - t0) / (duration + 0.001)
        local s = smoothstep(t)
        local x, y, z, h
        if s < 0.34 then
            local k = smoothstep(s / 0.34)
            x = start.x + (rampStart.x - start.x) * k
            y = start.y + (rampStart.y - start.y) * k
            z = start.z + (rampStart.z - start.z) * k
            h = headingLerp(startHeading, heading, k)
        elseif s < 0.72 then
            local k = smoothstep((s - 0.34) / 0.38)
            x = rampStart.x + (mid.x - rampStart.x) * k
            y = rampStart.y + (mid.y - rampStart.y) * k
            z = rampStart.z + (mid.z - rampStart.z) * k + (cfg('Loading.liftZ', 1.05) * 0.10)
            h = heading
        else
            local k = smoothstep((s - 0.72) / 0.28)
            x = mid.x + (target.x - mid.x) * k
            y = mid.y + (target.y - mid.y) * k
            z = mid.z + (target.z - mid.z) * k
            h = heading
        end
        SetEntityCoordsNoOffset(loadVehicle, x, y, z, false, false, false)
        SetEntityHeading(loadVehicle, h)
        Wait(0)
    end

    SetEntityCoordsNoOffset(loadVehicle, target.x, target.y, target.z, false, false, false)
    SetEntityHeading(loadVehicle, heading)
    FreezeEntityPosition(loadVehicle, false)
    SetVehicleOnGroundProperly(loadVehicle)
    attachLoadedVehicle(carrier, loadVehicle, slotName, slot, target)

    if cfg('Loading.disableCollisionWhileMoving', true) then Wait(800) setPairCollision(carrier, loadVehicle, true) end
    if cfg('Loading.freezeCarrierDuringWinch', true) then FreezeEntityPosition(carrier, false) end

    if cfg('Ramps.autoCloseAfterLoad', true) then
        Wait(cfg('Ramps.actionDelayMs', 650))
        setRampState(carrier, false, true)
    end

    notify(('Vehicle strapped into %s.'):format(slot.label or slotName), 'success')
end

local function unloadVehicleFromCarrier(carrier, vehicle)
    if not DoesEntityExist(carrier) or not DoesEntityExist(vehicle) then return false end
    local state = Entity(vehicle).state
    local slotName = state and state.hhSlot or 'car_center'
    local _, profile = getCarrierProfile(carrier)
    local slot = profile and profile.slots and profile.slots[slotName] or { x = 0.0, y = 0.0, z = 0.2, heading = 0.0 }

    requestControl(carrier)
    requestControl(vehicle)
    if cfg('Loading.freezeCarrierDuringWinch', true) then FreezeEntityPosition(carrier, true) end
    if cfg('Loading.disableCollisionWhileMoving', true) then setPairCollision(carrier, vehicle, false) end

    DetachEntity(vehicle, true, true)
    FreezeEntityPosition(vehicle, true)

    local start = GetEntityCoords(vehicle)
    local heading = (GetEntityHeading(carrier) + (slot.heading or 0.0)) % 360.0
    local profileBack = (profile and profile.rampBackDistance) or cfg('Loading.defaultUnloadBackDistance', 6.5)
    local back = GetOffsetFromEntityInWorldCoords(carrier, slot.x or 0.0, (slot.y or 0.0) - profileBack, 0.0)
    local finalZ = groundZAt(back.x, back.y, start.z + 2.0) + 0.14
    local duration = cfg('Loading.unloadDurationMs', 3000)
    local t0 = GetGameTimer()
    local tEnd = t0 + duration

    while GetGameTimer() < tEnd do
        local t = (GetGameTimer() - t0) / (duration + 0.001)
        local s = smoothstep(t)
        local x = start.x + (back.x - start.x) * s
        local y = start.y + (back.y - start.y) * s
        local z = start.z + ((cfg('Loading.liftZ', 1.05) * 0.25) * (1.0 - s))
        if s > 0.92 then z = finalZ end
        SetEntityCoordsNoOffset(vehicle, x, y, z, false, false, false)
        SetEntityHeading(vehicle, heading)
        Wait(0)
    end

    SetEntityCoordsNoOffset(vehicle, back.x, back.y, finalZ, false, false, false)
    SetEntityHeading(vehicle, heading)
    FreezeEntityPosition(vehicle, false)
    SetVehicleOnGroundProperly(vehicle)
    clearLoadedState(vehicle)

    if cfg('Loading.disableCollisionWhileMoving', true) then Wait(800) setPairCollision(carrier, vehicle, true) end
    if cfg('Loading.freezeCarrierDuringWinch', true) then FreezeEntityPosition(carrier, false) end
    return true
end

local function performUnload(carrier, unloadAll)
    if not DoesEntityExist(carrier) or not isCarrier(carrier) then notify('No trailer or truck bed found.', 'error') return end
    if cfg('General.stoppedOnly', true) and speedOf(carrier) > cfg('General.maxOperateSpeed', 0.75) then
        notify('Stop before unloading.', 'error')
        return
    end

    local loaded = getAttachedVehiclesOnCarrier(carrier)
    if #loaded == 0 then notify('No strapped vehicle found on this carrier.', 'error') return end

    if cfg('Ramps.autoOpenForLoad', true) then
        setRampState(carrier, true, true)
        Wait(cfg('Ramps.actionDelayMs', 650))
    end

    local count = 0
    for _, vehicle in ipairs(loaded) do
        if unloadVehicleFromCarrier(carrier, vehicle) then count = count + 1 end
        if not unloadAll then break end
        Wait(250)
    end

    if cfg('Ramps.autoCloseAfterLoad', true) then
        Wait(cfg('Ramps.actionDelayMs', 650))
        setRampState(carrier, false, true)
    end

    if count > 0 then
        if count == 1 then notify('Vehicle unstrapped and unloaded.', 'success')
        else notify(('Unloaded %d strapped vehicles.'):format(count), 'success') end
    end
end

local function getTowVehicle()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return 0 end
    return GetVehiclePedIsIn(ped, false)
end

local function getNativeTrailer(towVehicle)
    local ok, trailer = GetVehicleTrailerVehicle(towVehicle)
    if ok and trailer and trailer ~= 0 and DoesEntityExist(trailer) then return trailer end
    return 0
end

local function getFallbackAttachedTo(towVehicle, stateName)
    if not DoesEntityExist(towVehicle) then return 0 end
    local towNet = NetworkGetNetworkIdFromEntity(towVehicle)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= towVehicle and DoesEntityExist(vehicle) then
            local state = Entity(vehicle).state
            if state and state[stateName] == towNet then return vehicle end
        end
    end
    return 0
end

local function hasAnyTow(towVehicle)
    if getNativeTrailer(towVehicle) ~= 0 then return true end
    if getFallbackAttachedTo(towVehicle, 'hhEntityTowHost') ~= 0 then return true end
    if getFallbackAttachedTo(towVehicle, 'hhFlatTowHost') ~= 0 then return true end
    return false
end

local function getFlatTowGap()
    return cfg('FlatTow.positioning.gap', cfg('FlatTow.gap', 0.45))
end

local function resolveAutoTowY(entity, token, role)
    local minDim, maxDim, length = getDims(entity)
    local rearBound = (minDim and minDim.y) or -(length * 0.5)
    local frontBound = (maxDim and maxDim.y) or (length * 0.5)

    local rearInset = cfg('FlatTow.positioning.autoOffsets.rearInset', 0.0) or 0.0
    local rearExtra = cfg('FlatTow.positioning.autoOffsets.rearExtra', 0.0) or 0.0
    local frontInset = cfg('FlatTow.positioning.autoOffsets.frontInset', 0.0) or 0.0
    local frontExtra = cfg('FlatTow.positioning.autoOffsets.frontExtra', 0.05) or 0.05
    local gap = getFlatTowGap()

    if token == 'autoRear' then
        -- Use the real model rear bound. The old logic used half the length from model center,
        -- which was wrong on models with off-center origins.
        return rearBound + rearInset - gap - rearExtra
    elseif token == 'autoRearBumper' then
        return rearBound + rearInset - rearExtra
    elseif token == 'autoFront' then
        return frontBound - frontInset + frontExtra
    elseif token == 'autoFrontBumper' then
        return frontBound - frontInset
    end

    if role == 'tow' then
        return rearBound + rearInset - gap - rearExtra
    end

    return frontBound - frontInset + frontExtra
end

local function resolveTowOffset(entity, offset, fallback, role)
    offset = offset or fallback or {}
    local out = {
        x = offset.x or 0.0,
        y = offset.y or 0.0,
        z = offset.z or 0.35
    }

    if type(out.y) == 'string' then
        out.y = resolveAutoTowY(entity, out.y, role)
    elseif type(out.y) ~= 'number' then
        out.y = resolveAutoTowY(entity, nil, role)
    end

    -- Small final nudge values for per-model tuning while still using autoRear/autoFront.
    -- Negative yAdjust moves rear hitch points farther back; positive yAdjust moves front tongue points farther forward.
    if type(offset.xAdjust) == 'number' then out.x = out.x + offset.xAdjust end
    if type(offset.yAdjust) == 'number' then out.y = out.y + offset.yAdjust end
    if type(offset.zAdjust) == 'number' then out.z = out.z + offset.zAdjust end

    -- Tow-truck safety: keep configured wheel-lift hitch points behind the rear model bound.
    -- This prevents an aggressive closer/forward tune from placing the towed vehicle inside the tow truck.
    local wantsRearClamp = offset.clampToRearBounds == true or offset.minBehindRear ~= nil or offset.maxBehindRear ~= nil
    if role == 'tow' and wantsRearClamp and cfg('FlatTow.positioning.towHitchSafety.enabled', true) then
        local minBehind = offset.minBehindRear or cfg('FlatTow.positioning.towHitchSafety.minBehindRear', nil)
        local maxBehind = offset.maxBehindRear or cfg('FlatTow.positioning.towHitchSafety.maxBehindRear', nil)

        if type(minBehind) == 'number' or type(maxBehind) == 'number' then
            local minDim = getDims(entity)
            local rearBound = (minDim and minDim.y) or out.y

            if type(minBehind) == 'number' then
                local closestSafeY = rearBound - minBehind
                if out.y > closestSafeY then out.y = closestSafeY end
            end

            if type(maxBehind) == 'number' then
                local farthestSafeY = rearBound - maxBehind
                if out.y < farthestSafeY then out.y = farthestSafeY end
            end
        end
    end

    return out
end

local function getFlatTowOverride(entity)
    if not DoesEntityExist(entity) then return nil end
    return HASHES.flatTowOverride[GetEntityModel(entity)]
end

local function getFlatTowOffsets(towVehicle, towedVehicle)
    local towOverride = getFlatTowOverride(towVehicle) or {}
    local towedOverride = getFlatTowOverride(towedVehicle) or {}
    local towHitch = resolveTowOffset(towVehicle, towOverride.towHitchOffset or cfg('FlatTow.towHitchOffset', nil), { x = 0.0, y = 'autoRear', z = 0.35 }, 'tow')
    local towedTongue = resolveTowOffset(towedVehicle, towedOverride.towedTongueOffset or cfg('FlatTow.towedTongueOffset', nil), { x = 0.0, y = 'autoFront', z = 0.35 }, 'towed')
    return towHitch, towedTongue
end

local function maybeNative(name, ...)
    local fn = _G and _G[name]
    if type(fn) == 'function' then
        pcall(fn, ...)
    end
end

local function applyFlatTowNeutral(vehicle, hardSettle)
    if not DoesEntityExist(vehicle) then return end
    if not cfg('FlatTow.freeRolling.enabled', true) then return end

    -- Do not freeze the towed vehicle. It needs live physics so the wheels can roll and
    -- the physical tow bar can pivot instead of dragging a locked brick.
    FreezeEntityPosition(vehicle, false)

    if cfg('FlatTow.freeRolling.forceDynamic', true) then SetEntityDynamic(vehicle, true) end
    if cfg('FlatTow.freeRolling.gravity', true) then maybeNative('SetEntityHasGravity', vehicle, true) end
    if cfg('FlatTow.freeRolling.activatePhysics', true) then maybeNative('ActivatePhysics', vehicle) end

    if cfg('FlatTow.freeRolling.engineOff', true) then
        SetVehicleEngineOn(vehicle, false, true, true)
    end

    if cfg('FlatTow.freeRolling.handbrakeOff', true) then
        SetVehicleHandbrake(vehicle, false)
    end

    if cfg('FlatTow.freeRolling.brakeLightsOff', true) then
        maybeNative('SetVehicleBrakeLights', vehicle, false)
    end

    -- Keep it driveable=false OFF. A surprising number of vehicles act like their brakes
    -- are locked when they are marked undriveable. Neutral means it can roll.
    maybeNative('SetVehicleUndriveable', vehicle, cfg('FlatTow.freeRolling.undriveable', false))

    if cfg('FlatTow.freeRolling.releaseBrakeNative', true) then
        maybeNative('SetVehicleBrake', vehicle, false)
    end

    if cfg('FlatTow.freeRolling.setNeutralGear', true) then
        maybeNative('SetVehicleCurrentGear', vehicle, 0)
        maybeNative('SetVehicleNextGear', vehicle, 0)
        maybeNative('SetVehicleHighGear', vehicle, 0)
    end

    if cfg('FlatTow.freeRolling.releaseClutch', true) then
        maybeNative('SetVehicleClutch', vehicle, 1.0)
    end

    if hardSettle and cfg('FlatTow.freeRolling.putOnGroundOnAttach', true) then
        SetVehicleOnGroundProperly(vehicle)
    end
end

local function attachEntityBehindTow(towVehicle, towedVehicle, stateName, gap, zOffset)
    if not DoesEntityExist(towVehicle) or not DoesEntityExist(towedVehicle) then return false end
    requestControl(towVehicle)
    requestControl(towedVehicle)
    local _, towMax, towLen = getDims(towVehicle)
    local _, _, towedLen = getDims(towedVehicle)
    local y = -((towLen * 0.5) + (towedLen * 0.5) + (gap or getFlatTowGap()))
    local z = zOffset or 0.0
    SetVehicleEngineOn(towedVehicle, false, true, false)
    SetVehicleHandbrake(towedVehicle, stateName ~= 'hhFlatTowHost')
    AttachEntityToEntity(towedVehicle, towVehicle, 0, 0.0, y, z, 0.0, 0.0, 0.0, false, true, false, false, 2, true)
    Entity(towedVehicle).state:set(stateName, NetworkGetNetworkIdFromEntity(towVehicle), true)
    Entity(towedVehicle).state:set('hhTowType', stateName, true)
    Entity(towedVehicle).state:set('hhPivotTow', false, true)
    if stateName == 'hhFlatTowHost' then applyFlatTowNeutral(towedVehicle, true) end
    return true
end

local function attachFlatTowPivot(towVehicle, towedVehicle)
    if not DoesEntityExist(towVehicle) or not DoesEntityExist(towedVehicle) then return false end

    if not cfg('FlatTow.pivotLikeTrailer', true) or cfg('FlatTow.pivotMode', 'physical') == 'fixed' then
        return attachEntityBehindTow(towVehicle, towedVehicle, 'hhFlatTowHost', getFlatTowGap(), cfg('FlatTow.positioning.zOffset', cfg('FlatTow.zOffset', 0.02)))
    end

    requestControl(towVehicle)
    requestControl(towedVehicle)

    local towHitch, towedTongue = getFlatTowOffsets(towVehicle, towedVehicle)
    local setup = GetOffsetFromEntityInWorldCoords(
        towVehicle,
        (towHitch.x or 0.0) - (towedTongue.x or 0.0),
        (towHitch.y or 0.0) - (towedTongue.y or 0.0),
        (towHitch.z or 0.0) - (towedTongue.z or 0.0) + cfg('FlatTow.positioning.zOffset', cfg('FlatTow.zOffset', 0.02))
    )

    SetEntityCoordsNoOffset(towedVehicle, setup.x, setup.y, setup.z, false, false, false)
    SetEntityHeading(towedVehicle, GetEntityHeading(towVehicle))
    SetVehicleOnGroundProperly(towedVehicle)
    applyFlatTowNeutral(towedVehicle, true)

    -- FiveM/GTA physical attach anchor order is weird here:
    -- entity1 is the towed vehicle, entity2 is the tow vehicle, but the first
    -- coordinate set behaves as the tow vehicle anchor and the second behaves
    -- as the towed vehicle anchor. Keep config names human-readable, then feed
    -- the native in the order it actually uses.
    AttachEntityToEntityPhysically(
        towedVehicle, towVehicle,
        0, 0,
        towHitch.x or 0.0, towHitch.y or 0.0, towHitch.z or 0.35,
        towedTongue.x or 0.0, towedTongue.y or 0.0, towedTongue.z or 0.35,
        0.0, 0.0, 0.0,
        cfg('FlatTow.breakForce', 250000.0),
        false, true, cfg('FlatTow.collision', false), true, 2
    )

    Entity(towedVehicle).state:set('hhFlatTowHost', NetworkGetNetworkIdFromEntity(towVehicle), true)
    Entity(towedVehicle).state:set('hhTowType', 'hhFlatTowHost', true)
    Entity(towedVehicle).state:set('hhPivotTow', true, true)
    Entity(towedVehicle).state:set('hhFlatTowBy', GetPlayerServerId(PlayerId()), true)
    applyFlatTowNeutral(towedVehicle, false)
    return true
end

local function clearTowState(vehicle)
    if not DoesEntityExist(vehicle) then return end
    local state = Entity(vehicle).state
    if state then
        state:set('hhEntityTowHost', nil, true)
        state:set('hhFlatTowHost', nil, true)
        state:set('hhTowType', nil, true)
        state:set('hhPivotTow', nil, true)
        state:set('hhFlatTowBy', nil, true)
    end
end

local function performConnectTrailer(targetTrailer)
    if not cfg('TrailerConnect.enabled', true) then notify('Trailer connecting is disabled.', 'error') return end
    local tow = getTowVehicle()
    if tow == 0 then notify('Get in the tow vehicle first.', 'error') return end
    if hasAnyTow(tow) then notify('This vehicle already has something attached.', 'error') return end

    local trailer = targetTrailer or 0
    if trailer == 0 then trailer = findNearestTrailerForHitch(cfg('TrailerConnect.maxDistance', 7.5), tow) end
    if trailer == 0 then notify('No trailer found nearby.', 'error') return end
    if trailer == tow then notify('That is the tow vehicle, boss.', 'error') return end
    if cfg('General.stoppedOnly', true) and (speedOf(tow) > cfg('General.maxOperateSpeed', 0.75) or speedOf(trailer) > cfg('General.maxOperateSpeed', 0.75)) then
        notify('Stop both vehicles before connecting.', 'error')
        return
    end

    requestControl(tow)
    requestControl(trailer)
    AttachVehicleToTrailer(tow, trailer, cfg('TrailerConnect.radius', 1.35))
    Wait(250)

    if getNativeTrailer(tow) == trailer then
        notify('Trailer connected.', 'success')
        return
    end

    if cfg('TrailerConnect.fallbackEntityAttach', true) then
        if attachEntityBehindTow(tow, trailer, 'hhEntityTowHost', cfg('TrailerConnect.gap', 0.35), cfg('TrailerConnect.zOffset', 0.05)) then
            notify('Trailer connected with universal hitch assist.', 'success')
            return
        end
    end

    notify('Could not connect that trailer. Move closer and line up the hitch.', 'error')
end

local function performDisconnect()
    local tow = getTowVehicle()
    if tow == 0 then notify('Get in the tow vehicle first.', 'error') return end
    local any = false

    local nativeTrailer = getNativeTrailer(tow)
    if nativeTrailer ~= 0 then
        requestControl(tow)
        requestControl(nativeTrailer)
        DetachVehicleFromTrailer(tow)
        any = true
    end

    local universalTrailer = getFallbackAttachedTo(tow, 'hhEntityTowHost')
    if universalTrailer ~= 0 then
        requestControl(universalTrailer)
        DetachEntity(universalTrailer, true, true)
        SetVehicleOnGroundProperly(universalTrailer)
        SetVehicleHandbrake(universalTrailer, false)
        clearTowState(universalTrailer)
        any = true
    end

    local flatTow = getFallbackAttachedTo(tow, 'hhFlatTowHost')
    if flatTow ~= 0 then
        requestControl(flatTow)
        DetachEntity(flatTow, true, true)
        SetVehicleOnGroundProperly(flatTow)
        SetVehicleHandbrake(flatTow, false)
        clearTowState(flatTow)
        any = true
    end

    if any then notify('Trailer / flat tow disconnected.', 'success')
    else notify('Nothing is attached to this vehicle.', 'error') end
end

local function findNearestFlatTowTarget(radius, exclude)
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local best, bestDist = 0, radius or cfg('FlatTow.maxDistance', 6.5)
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if vehicle ~= exclude and DoesEntityExist(vehicle) and IsEntityAVehicle(vehicle) then
            if not isVehicleAlreadyLoaded(vehicle) then
                local state = Entity(vehicle).state
                if not (state and (state.hhEntityTowHost or state.hhFlatTowHost)) then
                    local d = #(GetEntityCoords(vehicle) - pos)
                    if d < bestDist then best = vehicle; bestDist = d end
                end
            end
        end
    end
    return best
end

local function performFlatTow(targetVehicle)
    if not cfg('FlatTow.enabled', true) then notify('Flat towing is disabled.', 'error') return end
    local tow = getTowVehicle()
    if tow == 0 then notify('Get in the towing vehicle first.', 'error') return end
    if hasAnyTow(tow) then notify('This vehicle already has something attached.', 'error') return end

    local target = targetVehicle or 0
    if target == 0 then target = findNearestFlatTowTarget(cfg('FlatTow.maxDistance', 6.5), tow) end
    if target == 0 then notify('No vehicle found nearby to flat tow.', 'error') return end
    if target == tow then notify('Cannot flat tow your own tow vehicle.', 'error') return end
    if isVehicleAlreadyLoaded(target) then notify('That vehicle is strapped down already.', 'error') return end
    if cfg('General.stoppedOnly', true) and (speedOf(tow) > cfg('General.maxOperateSpeed', 0.75) or speedOf(target) > cfg('General.maxOperateSpeed', 0.75)) then
        notify('Stop both vehicles before flat towing.', 'error')
        return
    end

    if attachFlatTowPivot(tow, target) then
        if cfg('FlatTow.pivotLikeTrailer', true) and cfg('FlatTow.pivotMode', 'physical') ~= 'fixed' then
            notify('Vehicle flat-towed with pivot tow bar.', 'success')
        else
            notify('Vehicle flat-towed behind you.', 'success')
        end
    else
        notify('Could not flat tow that vehicle.', 'error')
    end
end


local function fnum(v)
    return string.format('%.3f', tonumber(v) or 0.0)
end

local function printFlatTowEntityDebug(entity, label)
    if not DoesEntityExist(entity) then return end
    local minDim, maxDim, length, width, height = getDims(entity)
    local asTow = resolveTowOffset(entity, { x = 0.0, y = 'autoRear', z = cfg('FlatTow.positioning.towHitchOffset.z', 0.35) }, nil, 'tow')
    local asTowed = resolveTowOffset(entity, { x = 0.0, y = 'autoFront', z = cfg('FlatTow.positioning.towedTongueOffset.z', 0.35) }, nil, 'towed')
    local msg = ('[hh_trailers] %s model=%s minY=%s maxY=%s len=%s width=%s height=%s autoRearY=%s autoFrontY=%s'):format(
        label,
        tostring(GetEntityModel(entity)),
        fnum(minDim.y),
        fnum(maxDim.y),
        fnum(length),
        fnum(width),
        fnum(height),
        fnum(asTow.y),
        fnum(asTowed.y)
    )
    print(msg)
end

local function qstr(value)
    return string.format('%q', tostring(value or ''))
end

local function getDebugModelLabel(model)
    local display = tostring(GetDisplayNameFromVehicleModel(model) or '')
    local label = display
    if display ~= '' and display ~= 'CARNOTFOUND' then
        local translated = GetLabelText(display)
        if translated and translated ~= 'NULL' then label = translated end
    end
    if label == '' then label = display end
    return label
end

local function printCarrierLoadDebug(entity)
    if not DoesEntityExist(entity) then return false end

    local profileKey, profile = getCarrierProfile(entity)
    if not profile or not profile.slots then
        print('[hh_trailers] LOAD DEBUG: nearest vehicle is not a usable carrier.')
        return false
    end

    local model = GetEntityModel(entity)
    local minDim, maxDim, length, width, height = getDims(entity)
    local modelLabel = getDebugModelLabel(model)
    local suggestedInherit = 'generic_large'
    if HASHES.truckBed[model] then
        suggestedInherit = 'truck_bed'
    elseif HASHES.carrier[model] or HASHES.hitch[model] then
        suggestedInherit = 'trailer'
    end

    print('============================================================')
    print(('[hh_trailers] LOAD DEBUG modelHash=%s display=%s class=%s profileKey=%s profileLabel=%s'):format(
        tostring(model),
        tostring(modelLabel),
        tostring(GetVehicleClass(entity)),
        tostring(profileKey),
        tostring(profile.label or 'none')
    ))
    print(('[hh_trailers] bounds min={x=%s,y=%s,z=%s} max={x=%s,y=%s,z=%s} length=%s width=%s height=%s'):format(
        fnum(minDim.x), fnum(minDim.y), fnum(minDim.z),
        fnum(maxDim.x), fnum(maxDim.y), fnum(maxDim.z),
        fnum(length), fnum(width), fnum(height)
    ))
    print(('[hh_trailers] rampBackDistance=%s suggestedInherit=%s'):format(fnum(profile.rampBackDistance or cfg('Loading.defaultUnloadBackDistance', 6.5)), suggestedInherit))

    local order = { 'car_center', 'bike_left', 'bike_right', 'bike_center' }
    for _, key in ipairs(order) do
        local slot = profile.slots[key]
        if slot then
            local world = GetOffsetFromEntityInWorldCoords(entity, slot.x or 0.0, slot.y or 0.0, slot.z or 0.0)
            print(('[hh_trailers] slot=%s local={x=%s,y=%s,z=%s,heading=%s} world={x=%s,y=%s,z=%s} accepts=%s sideBySideOnly=%s'):format(
                key,
                fnum(slot.x), fnum(slot.y), fnum(slot.z), fnum(slot.heading),
                fnum(world.x), fnum(world.y), fnum(world.z),
                tostring(slot.accepts or 'any'),
                tostring(slot.sideBySideOnly == true)
            ))
        end
    end

    print('[hh_trailers] COPY/PASTE STARTER OVERRIDE - replace PUT_MODEL_NAME_HERE with the vehicle spawn/model name:')
    print('        {')
    print("            models = { 'PUT_MODEL_NAME_HERE' },")
    print(("            inherit = '%s',"):format(suggestedInherit))
    print(("            label = %s,"):format(qstr((modelLabel ~= '' and modelLabel or 'Custom Carrier') .. ' - Tuned Position')))
    print(("            rampBackDistance = %s,"):format(fnum(profile.rampBackDistance or cfg('Loading.defaultUnloadBackDistance', 6.5))))
    print('            slots = {')
    for index, key in ipairs(order) do
        local slot = profile.slots[key]
        if slot then
            local suffix = index < #order and ',' or ''
            local side = slot.sideBySideOnly and ', sideBySideOnly = true' or ''
            print(("                %s = { label = %s, x = %s, y = %s, z = %s, heading = %s, accepts = '%s'%s }%s"):format(
                key,
                qstr(slot.label or key),
                fnum(slot.x), fnum(slot.y), fnum(slot.z), fnum(slot.heading),
                tostring(slot.accepts or 'any'),
                side,
                suffix
            ))
        end
    end
    print('            }')
    print('        },')
    print('============================================================')
    return true
end

RegisterCommand('hhloaddebug', function()
    local ped = PlayerPedId()
    local carrier = 0

    if IsPedInAnyVehicle(ped, false) then
        local veh = GetVehiclePedIsIn(ped, false)
        if isCarrier(veh) then carrier = veh end
    end

    if carrier == 0 then
        carrier = findNearestCarrier(10.0, nil)
    end

    if carrier == 0 or not DoesEntityExist(carrier) then
        notify('No nearby trailer/truck bed found for load debug.', 'error')
        return
    end

    if printCarrierLoadDebug(carrier) then
        notify('Load-position debug printed to F8 console.', 'primary')
    else
        notify('That vehicle is not using a carrier profile.', 'error')
    end
end, false)

RegisterCommand('hhflatdebug', function()
    local tow = getTowVehicle()
    local target = 0

    if tow ~= 0 then
        target = findNearestFlatTowTarget(10.0, tow)
        printFlatTowEntityDebug(tow, 'TOW VEHICLE')
        if target ~= 0 then printFlatTowEntityDebug(target, 'TOWED TARGET') end
    else
        target = findNearestFlatTowTarget(10.0, 0)
        if target ~= 0 then printFlatTowEntityDebug(target, 'NEAREST VEHICLE') end
    end

    if tow == 0 and target == 0 then
        notify('No nearby vehicle found for flat-tow debug.', 'error')
        return
    end

    if tow ~= 0 and target ~= 0 then
        local towHitch, towedTongue = getFlatTowOffsets(tow, target)
        local minDim = getDims(tow)
        local behindRear = ((minDim and minDim.y) and ((minDim.y or 0.0) - (towHitch.y or 0.0))) or 0.0
        print(('[hh_trailers] ACTIVE FLAT TOW OFFSETS towHitch={x=%s,y=%s,z=%s} towedTongue={x=%s,y=%s,z=%s} hitchBehindRear=%s'):format(
            fnum(towHitch.x), fnum(towHitch.y), fnum(towHitch.z),
            fnum(towedTongue.x), fnum(towedTongue.y), fnum(towedTongue.z),
            fnum(behindRear)
        ))
    end

    notify('Flat-tow debug printed to F8 console.', 'primary')
end, false)

RegisterCommand('hhload', function(_, args)
    local carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    performLoad(carrier, args and args[1] or nil)
end, false)

RegisterCommand('hhstrap', function(_, args)
    local carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    performLoad(carrier, args and args[1] or nil)
end, false)

RegisterCommand('hhunload', function(_, args)
    local carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    local all = args and args[1] and args[1]:lower() == 'all'
    performUnload(carrier, all)
end, false)

RegisterCommand('hhunstrap', function(_, args)
    local carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    local all = args and args[1] and args[1]:lower() == 'all'
    performUnload(carrier, all)
end, false)

RegisterCommand('hhramps', function(_, args)
    local carrier = findNearestCarrier(cfg('General.maxCarrierDistance', 5.0), nil)
    performRamps(carrier, args and args[1] or 'toggle')
end, false)

RegisterCommand('hhtrailerconnect', function()
    performConnectTrailer(nil)
end, false)

RegisterCommand('hhtrailerdisconnect', function()
    performDisconnect()
end, false)

RegisterCommand('hhflattow', function()
    performFlatTow(nil)
end, false)

RegisterCommand('hhflatdetach', function()
    performDisconnect()
end, false)

RegisterCommand('+hh_trailer_load', function()
    ExecuteCommand('hhload')
end, false)
RegisterCommand('-hh_trailer_load', function() end, false)
RegisterKeyMapping('+hh_trailer_load', 'HH Trailers: Load / strap vehicle', 'keyboard', cfg('Keys.load', 'J'))

RegisterCommand('+hh_trailer_unload', function()
    ExecuteCommand('hhunload')
end, false)
RegisterCommand('-hh_trailer_unload', function() end, false)
RegisterKeyMapping('+hh_trailer_unload', 'HH Trailers: Unload / unstrap vehicle', 'keyboard', cfg('Keys.unload', 'U'))

RegisterCommand('+hh_trailer_connect', function()
    ExecuteCommand('hhtrailerconnect')
end, false)
RegisterCommand('-hh_trailer_connect', function() end, false)
RegisterKeyMapping('+hh_trailer_connect', 'HH Trailers: Connect trailer', 'keyboard', cfg('Keys.connect', 'G'))

RegisterCommand('+hh_trailer_disconnect', function()
    ExecuteCommand('hhtrailerdisconnect')
end, false)
RegisterCommand('-hh_trailer_disconnect', function() end, false)
RegisterKeyMapping('+hh_trailer_disconnect', 'HH Trailers: Disconnect trailer / tow', 'keyboard', cfg('Keys.disconnect', 'H'))

RegisterCommand('+hh_flat_tow', function()
    ExecuteCommand('hhflattow')
end, false)
RegisterCommand('-hh_flat_tow', function() end, false)
RegisterKeyMapping('+hh_flat_tow', 'HH Trailers: Flat tow nearest vehicle', 'keyboard', cfg('Keys.flatTow', 'K'))

RegisterCommand('+hh_trailer_ramps', function()
    ExecuteCommand('hhramps toggle')
end, false)
RegisterCommand('-hh_trailer_ramps', function() end, false)
if cfg('Ramps.keyEnabled', true) then
    RegisterKeyMapping('+hh_trailer_ramps', 'HH Trailers: Fold trailer ramps', 'keyboard', cfg('Keys.ramps', 'L'))
end

local function targetInstall()
    if not cfg('Target.enabled', true) then return end
    local qb = GetResourceState('qb-target') == 'started'
    local ox = GetResourceState('ox_target') == 'started'
    local dist = cfg('Target.distance', 4.0)

    if qb then
        exports['qb-target']:AddGlobalVehicle({
            options = {
                {
                    icon = 'fa-solid fa-link',
                    label = 'HH: Connect Trailer',
                    action = function(entity) performConnectTrailer(entity) end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        local tow = getTowVehicle()
                        return tow ~= 0 and entity ~= tow and isNativeTrailerCandidate(entity) and not hasAnyTow(tow)
                    end
                },
                {
                    icon = 'fa-solid fa-truck-ramp-box',
                    label = 'HH: Load / Strap Vehicle',
                    action = function(entity) performLoad(entity, nil) end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        if not isCarrier(entity) then return false end
                        return true
                    end
                },
                {
                    icon = 'fa-solid fa-road',
                    label = 'HH: Fold Trailer Ramps',
                    action = function(entity) performRamps(entity, 'toggle') end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        return cfg('Ramps.enabled', true) and isCarrier(entity)
                    end
                },
                {
                    icon = 'fa-solid fa-dolly',
                    label = 'HH: Unload / Unstrap Vehicle',
                    action = function(entity) performUnload(entity, false) end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        if not isCarrier(entity) then return false end
                        return #getAttachedVehiclesOnCarrier(entity) > 0
                    end
                },
                {
                    icon = 'fa-solid fa-car-burst',
                    label = 'HH: Flat Tow This Vehicle',
                    action = function(entity) performFlatTow(entity) end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        local tow = getTowVehicle()
                        if tow == 0 or entity == tow then return false end
                        if hasAnyTow(tow) then return false end
                        if isVehicleAlreadyLoaded(entity) then return false end
                        return true
                    end
                },
                {
                    icon = 'fa-solid fa-unlink',
                    label = 'HH: Disconnect Trailer / Tow',
                    action = function(_) performDisconnect() end,
                    canInteract = function(entity, distance)
                        if distance > dist then return false end
                        local tow = getTowVehicle()
                        return tow ~= 0 and entity == tow and hasAnyTow(tow)
                    end
                }
            },
            distance = dist
        })
    elseif ox then
        exports.ox_target:addGlobalVehicle({
            {
                name = 'hh_connect_trailer',
                icon = 'fa-solid fa-link',
                label = 'HH: Connect Trailer',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    local tow = getTowVehicle()
                    return tow ~= 0 and entity ~= tow and isNativeTrailerCandidate(entity) and not hasAnyTow(tow)
                end,
                onSelect = function(data) if data and data.entity then performConnectTrailer(data.entity) end end
            },
            {
                name = 'hh_load_strap_vehicle',
                icon = 'fa-solid fa-truck-ramp-box',
                label = 'HH: Load / Strap Vehicle',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    return isCarrier(entity)
                end,
                onSelect = function(data) if data and data.entity then performLoad(data.entity, nil) end end
            },
            {
                name = 'hh_fold_trailer_ramps',
                icon = 'fa-solid fa-road',
                label = 'HH: Fold Trailer Ramps',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    return cfg('Ramps.enabled', true) and isCarrier(entity)
                end,
                onSelect = function(data) if data and data.entity then performRamps(data.entity, 'toggle') end end
            },
            {
                name = 'hh_unload_unstrap_vehicle',
                icon = 'fa-solid fa-dolly',
                label = 'HH: Unload / Unstrap Vehicle',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    if not isCarrier(entity) then return false end
                    return #getAttachedVehiclesOnCarrier(entity) > 0
                end,
                onSelect = function(data) if data and data.entity then performUnload(data.entity, false) end end
            },
            {
                name = 'hh_flat_tow_vehicle',
                icon = 'fa-solid fa-car-burst',
                label = 'HH: Flat Tow This Vehicle',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    local tow = getTowVehicle()
                    if tow == 0 or entity == tow then return false end
                    if hasAnyTow(tow) then return false end
                    if isVehicleAlreadyLoaded(entity) then return false end
                    return true
                end,
                onSelect = function(data) if data and data.entity then performFlatTow(data.entity) end end
            },
            {
                name = 'hh_disconnect_tow',
                icon = 'fa-solid fa-unlink',
                label = 'HH: Disconnect Trailer / Tow',
                distance = dist,
                canInteract = function(entity, distance)
                    if distance > dist then return false end
                    local tow = getTowVehicle()
                    return tow ~= 0 and entity == tow and hasAnyTow(tow)
                end,
                onSelect = function(_) performDisconnect() end
            }
        })
    end
end

CreateThread(function()
    Wait(1500)
    targetInstall()
end)


CreateThread(function()
    while true do
        local neutralEnabled = cfg('FlatTow.freeRolling.enabled', true)
        if neutralEnabled then
            Wait(cfg('FlatTow.freeRolling.maintenanceIntervalMs', 250))
        else
            Wait(1000)
        end

        if cfg('FlatTow.keepTowedEngineOff', true) or neutralEnabled then
            for _, vehicle in ipairs(GetGamePool('CVehicle')) do
                if DoesEntityExist(vehicle) then
                    local state = Entity(vehicle).state
                    if state and state.hhFlatTowHost then
                        if neutralEnabled then
                            applyFlatTowNeutral(vehicle, false)
                        else
                            SetVehicleEngineOn(vehicle, false, true, false)
                            if state.hhPivotTow then
                                SetVehicleHandbrake(vehicle, false)
                                SetEntityDynamic(vehicle, true)
                            end
                        end
                    end
                end
            end
        end
    end
end)

CreateThread(function()
    if not cfg('General.drawHints', true) then return end
    while true do
        Wait(0)
        local ped = PlayerPedId()
        local pos = GetEntityCoords(ped)
        local shown = false

        if IsPedInAnyVehicle(ped, false) then
            local tow = GetVehiclePedIsIn(ped, false)
            local trailer = findNearestTrailerForHitch(4.5, tow)
            if trailer ~= 0 and not hasAnyTow(tow) then
                local at = GetOffsetFromEntityInWorldCoords(trailer, 0.0, -1.5, 0.75)
                draw3DText(at.x, at.y, at.z, ('~w~[%s] Connect Trailer  |  [%s] Flat Tow Nearby'):format(cfg('Keys.connect', 'G'), cfg('Keys.flatTow', 'K')), 0.30)
                shown = true
            elseif hasAnyTow(tow) then
                local at = GetOffsetFromEntityInWorldCoords(tow, 0.0, -2.2, 0.9)
                draw3DText(at.x, at.y, at.z, ('~w~[%s] Disconnect Trailer / Tow'):format(cfg('Keys.disconnect', 'H')), 0.30)
                shown = true
            end
        end

        if not shown then
            local carrier = findNearestCarrier(4.5, nil)
            if carrier ~= 0 then
                local at = GetOffsetFromEntityInWorldCoords(carrier, 0.0, -1.5, 0.8)
                local loaded = #getAttachedVehiclesOnCarrier(carrier)
                if loaded > 0 then
                    draw3DText(at.x, at.y, at.z, ('~w~[%s] Load/Strap  |  [%s] Unload  |  [%s] Ramps'):format(cfg('Keys.load', 'J'), cfg('Keys.unload', 'U'), cfg('Keys.ramps', 'L')), 0.30)
                else
                    draw3DText(at.x, at.y, at.z, ('~w~[%s] Load/Strap Vehicle  |  [%s] Ramps'):format(cfg('Keys.load', 'J'), cfg('Keys.ramps', 'L')), 0.30)
                end
            end
        end
    end
end)
