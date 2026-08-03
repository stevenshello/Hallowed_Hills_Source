-- Hallowed Hills Client Script
-- Resource Gathering System
-- Gang Hideout System
-- Processing System
-- Growing System

local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = {}
local IsGathering = false
local IsProcessing = false
local IsGrowing = false
local GangData = {}

-- Initialize tables to prevent nil value errors
local createdZones = {}
local createdTargets = {}
local createdPolyzones = {}
local RequestedIpls = {}
local CurrentProcessBucket = 0
local ActiveProcessInterior = nil
local ProcessDoorZones = {}
local ProcessInteriorTestEnabled = false
local QuestSnapshotCache = nil

local function isLegacyProcessInteriorModeEnabled()
    return (Config and Config.ProcessInteriorTesting and Config.ProcessInteriorTesting.LegacyMode) == true
end

-- ADD THESE 3 LINES HERE:
local receivedInitialZones = false
local activeZoneStatus = {
    gathering = {},
    processing = {},
    growing = {},
    processDoors = {}
}

-- Zone registry to store zone data for qb-target events
local ZoneRegistry = {
    gathering = {},
    processing = {},
    processDoors = {}
}
local ProcessingZoneCache = {}
local spawnedProcessingEntities = {}
local ActiveWeedPlantVisuals = {}
local spawnedWeedPlantEntities = {}
local spawnProcessingEntityForZone
local usesCoordinateProcessingTarget

local SIMPLE_WEED_LAB_PROCESS_TYPES = {
    marijuana = true,
    weed_mix = true,
    weed_brick = true,
    weed_wax = true,
    weed_roll = true,
    weed_joint = true
}

local WeedPlantStageProps = {
    [1] = 'bkr_prop_weed_01_small_01c',
    [2] = 'bkr_prop_weed_01_small_01b',
    [3] = 'bkr_prop_weed_01_small_01a',
    [4] = 'bkr_prop_weed_med_01b',
    [5] = 'bkr_prop_weed_lrg_01a',
    [6] = 'bkr_prop_weed_lrg_01b',
    [7] = 'bkr_prop_weed_lrg_01b'
}

local WeedPlantStageLabels = {
    [1] = 'Seedling',
    [2] = 'Sprouting',
    [3] = 'Young',
    [4] = 'Vegetative',
    [5] = 'Flowering',
    [6] = 'Mature',
    [7] = 'Ready'
}

local DefaultProcessingModels = {
    heroin = "bkr_ware01_methkit_basic",
    heroine_brick = "bkr_prop_coke_press_01aa",
    cocaine = "bkr_prop_coke_table01a",
    coke_brick = "bkr_prop_coke_press_01aa",
    marijuana = "bkr_ware01_methkit_basic",
    weed_mix = "bkr_ware01_methkit_basic",
    weed_brick = "bkr_prop_coke_press_01aa",
    weed_joint = "bkr_ware01_methkit_basic",
    lsd = "v_ret_ml_tableb",
    moonshine = "bkr_ware01_methkit_basic",
    fentanyl = "bkr_ware01_methkit_basic",
    fentanyl_brick = "bkr_prop_coke_press_01aa",
    meth = "bkr_ware01_methkit_basic",
    meth_brick = "bkr_prop_coke_press_01aa",
    crack = "bkr_ware01_methkit_basic",
    crack_brick = "bkr_prop_coke_press_01aa",
    xtc = "v_ret_ml_tableb",
    oil = "prop_ind_mech_04a",
    gas = "prop_compressor_01",
    diamond = "gr_prop_gr_vertmill_01b",
    blooddiamond = "gr_prop_gr_vertmill_01b",
    coal = "prop_ind_mech_04a",
    metal = "v_29_arcfurnace",
    nplate = "v_29_arcfurnace",
    iron = "v_29_arcfurnace",
    earth = "v_29_arcfurnace",
    steel = "v_29_arcfurnace",
    cloth = "bkr_prop_weed_drying_01a",
    ruby = "gr_prop_gr_vertmill_01b",
    uranium = "bkr_prop_meth_pseudoephedrine"
}

-- Normalize coords in case they come across the network as tables
local function normalizeCoords(coords)
    if type(coords) == "vector3" then
        return coords
    end
    if type(coords) == "table" then
        local x = coords.x or coords[1]
        local y = coords.y or coords[2]
        local z = coords.z or coords[3]
        if x and y and z then
            return vector3(tonumber(x), tonumber(y), tonumber(z))
        end
    end
    return nil
end

local function getZoneInteractionCoords(zoneData)
    local points = {}

    if type(zoneData) ~= "table" then
        return points
    end

    if type(zoneData.interactCoords) == "table" and #zoneData.interactCoords > 0 then
        for _, entry in ipairs(zoneData.interactCoords) do
            local normalized = normalizeCoords(entry)
            if normalized then
                points[#points + 1] = normalized
            end
        end
    end

    if #points == 0 then
        local fallback = normalizeCoords(zoneData.coords)
        if fallback then
            points[1] = fallback
        end
    end

    return points
end

local function removeTargetZonesByPrefix(prefix, registryTable, statusTable)
    if not prefix or prefix == "" then
        return
    end

    local keysToRemove = {}
    for zoneKey, _ in pairs(createdTargets) do
        if type(zoneKey) == "string" and (zoneKey == prefix or zoneKey:sub(1, #prefix + 1) == (prefix .. "_")) then
            keysToRemove[#keysToRemove + 1] = zoneKey
        end
    end

    for _, zoneKey in ipairs(keysToRemove) do
        if exports['qb-target'] and createdTargets[zoneKey] ~= "marker" then
            exports['qb-target']:RemoveZone(zoneKey)
        end
        createdTargets[zoneKey] = nil
        if registryTable then
            registryTable[zoneKey] = nil
        end
        if statusTable then
            statusTable[zoneKey] = nil
        end
    end
end

local function requestIplOnce(iplName)
    local name = tostring(iplName or "")
    if name == "" then return end
    if RequestedIpls[name] then return end
    RequestIpl(name)
    RequestedIpls[name] = true
    print("^2[Hallowed Hills Client]^7 DEBUG: Requested IPL: " .. name)
end

local function getProcessInteriorConfig(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then return nil end
    if not (Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table") then
        return nil
    end
    local direct = Config.ProcessInteriorTesting.Types[key]
    if direct then
        return direct
    end

    local aliases = {
        heroine_brick = "heroin",
        coke_brick = "cocaine",
        meth_brick = "meth",
        crack_brick = "crack",
        fentanyl_brick = "fentanyl",
    }

    local aliasKey = aliases[key]
    if aliasKey then
        return Config.ProcessInteriorTesting.Types[aliasKey]
    end

    return nil
end

local function getCurrentProcessBucket()
    local localBucket = tonumber(CurrentProcessBucket) or 0
    local stateBucket = LocalPlayer and LocalPlayer.state and tonumber(LocalPlayer.state.hhProcessBucket) or nil
    if stateBucket ~= nil then
        -- When the replicated state exists, trust it directly.
        -- Falling back to a stale local bucket here can leave players stuck in
        -- the wrong interaction instance after shell/interior transitions.
        return stateBucket
    end
    return localBucket
end

local function getProcessingZoneBucket(zoneData)
    if type(zoneData) ~= "table" then return nil end

    local directBucket = tonumber(zoneData.bucket or zoneData.instanceBucket)
    if directBucket and directBucket > 0 then
        return math.floor(directBucket)
    end

    local interiorCfg = getProcessInteriorConfig(zoneData.processType)
    if interiorCfg and interiorCfg.bucket then
        local cfgBucket = tonumber(interiorCfg.bucket)
        if cfgBucket and cfgBucket > 0 then
            return math.floor(cfgBucket)
        end
    end

    return nil
end

local function canAccessProcessingZone(zoneData)
    local requiredBucket = getProcessingZoneBucket(zoneData)
    if not requiredBucket then
        return true
    end
    -- Coordinate-based weed stations should still show interaction;
    -- server-side checks remain authoritative for distance/instance.
    if usesCoordinateProcessingTarget(zoneData and zoneData.processType) then
        return true
    end
    return getCurrentProcessBucket() == requiredBucket
end

local function normalizeModelHash(modelValue)
    if type(modelValue) == "number" then
        return modelValue
    end

    if type(modelValue) == "string" then
        local cleaned = modelValue:gsub("`", "")
        if cleaned ~= "" then
            return joaat(cleaned)
        end
    end

    return nil
end

local function getProcessingPropHash(zoneData)
    local interiorCfg = getProcessInteriorConfig(zoneData and zoneData.processType)
    local processKey = tostring(zoneData and zoneData.processType or ""):lower()

    local model = zoneData and zoneData.machineModel
    if not model and interiorCfg then
        model = interiorCfg.machineModel
    end
    if not model then
        model = DefaultProcessingModels[processKey]
    end

    return normalizeModelHash(model), model
end

local function getProcessingStationSignature(zoneData)
    if type(zoneData) ~= "table" then
        return nil
    end

    local point = normalizeCoords(zoneData.coords)
    if not point then
        local points = getZoneInteractionCoords(zoneData)
        point = points[1]
    end
    if not point then
        return nil
    end

    local modelHash = getProcessingPropHash(zoneData)
    local modelKey = tonumber(modelHash) or 0
    return string.format("%d:%.4f:%.4f:%.4f", modelKey, point.x, point.y, point.z)
end

local function splitZonesByStation(zones)
    local grouped = {}
    if type(zones) ~= "table" then
        return grouped
    end

    for _, zoneData in ipairs(zones) do
        if type(zoneData) == "table" and zoneData.name then
            local key = getProcessingStationSignature(zoneData) or ("zone:" .. tostring(zoneData.name))
            grouped[key] = grouped[key] or {}
            grouped[key][#grouped[key] + 1] = zoneData
        end
    end

    return grouped
end

local function buildProcessLabel(displayName)
    local base = tostring(displayName or "Station")
    if base:lower():sub(1, 8) == "process " then
        return base
    end
    return "Process " .. base
end

local function isBrickProcessType(processType)
    local key = tostring(processType or ""):lower()
    if key == "heroine_brick" or key == "coke_brick" then
        return true
    end
    return key:sub(-6) == "_brick"
end

local function getProcessGroupKey(processType)
    local key = tostring(processType or ""):lower()
    if key == "heroine_brick" then
        return "heroin"
    end
    if key == "coke_brick" then
        return "cocaine"
    end
    if key == "weed_mix" or key == "weed_joint" or key == "weed_brick" then
        return "marijuana"
    end
    if key == "diamond" or key == "blooddiamond" or key == "ruby" then
        return "legal_gems"
    end
    if key == "metal" or key == "nplate" or key == "iron" or key == "earth" or key == "steel" or key == "rubber" then
        return "legal_metals"
    end
    if key == "oil" or key == "gas" or key == "coal" then
        return "legal_energy"
    end
    if key:sub(-6) == "_brick" then
        return key:sub(1, #key - 6)
    end
    return key
end

usesCoordinateProcessingTarget = function(processType)
    local key = tostring(processType or ""):lower()
    return key == "marijuana" or key == "weed_mix"
end

local function loadModelWithTimeout(modelHash, timeoutMs)
    if not modelHash or modelHash == 0 then
        return false
    end
    if HasModelLoaded(modelHash) then
        return true
    end

    RequestModel(modelHash)
    local timeoutAt = GetGameTimer() + (timeoutMs or 5000)

    while not HasModelLoaded(modelHash) and GetGameTimer() < timeoutAt do
        Wait(0)
    end

    return HasModelLoaded(modelHash)
end

local function getWeedPlantStage(plant)
    if type(plant) ~= "table" then
        return 1
    end
    if plant.ready == true then
        return 7
    end
    local progress = tonumber(plant.progress) or 0
    if progress < 0 then progress = 0 end
    if progress > 100 then progress = 100 end
    local stage = math.floor(progress / (100.0 / 7.0)) + 1
    if stage < 1 then stage = 1 end
    if stage > 6 then stage = 6 end
    return stage
end

local function deleteWeedPlantEntity(plantId)
    local record = spawnedWeedPlantEntities[plantId]
    if not record then
        return
    end
    local entity = type(record) == "table" and record.entity or record
    if entity and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
    spawnedWeedPlantEntities[plantId] = nil
end

local function clearWeedPlantEntities()
    local plantIds = {}
    for plantId, _ in pairs(spawnedWeedPlantEntities) do
        plantIds[#plantIds + 1] = plantId
    end
    for _, plantId in ipairs(plantIds) do
        deleteWeedPlantEntity(plantId)
    end
end

local function ensureWeedPlantEntity(plant)
    if type(plant) ~= "table" or not plant.id then
        return
    end
    local coords = normalizeCoords(plant.coords)
    if not coords then
        deleteWeedPlantEntity(plant.id)
        return
    end

    local stage = getWeedPlantStage(plant)
    local modelName = WeedPlantStageProps[stage] or WeedPlantStageProps[1]
    local modelHash = joaat(modelName)
    local current = spawnedWeedPlantEntities[plant.id]
    if current and current.stage == stage and current.entity and DoesEntityExist(current.entity) then
        SetEntityCoordsNoOffset(current.entity, coords.x, coords.y, coords.z - 1.0, false, false, false)
        PlaceObjectOnGroundProperly(current.entity)
        return
    end

    deleteWeedPlantEntity(plant.id)
    if not loadModelWithTimeout(modelHash, 5000) then
        print(("^1[Hallowed Hills Client]^7 Weed plant model failed to load: %s"):format(modelName))
        return
    end

    local entity = CreateObject(modelHash, coords.x, coords.y, coords.z - 1.0, false, false, false)
    if not entity or entity == 0 then
        SetModelAsNoLongerNeeded(modelHash)
        return
    end

    SetEntityAsMissionEntity(entity, true, true)
    FreezeEntityPosition(entity, true)
    SetEntityInvincible(entity, true)
    PlaceObjectOnGroundProperly(entity)
    SetModelAsNoLongerNeeded(modelHash)

    spawnedWeedPlantEntities[plant.id] = {
        entity = entity,
        stage = stage
    }
end

local function refreshWeedPlantEntities()
    local seen = {}
    for _, plant in ipairs(ActiveWeedPlantVisuals) do
        if plant and plant.id then
            seen[plant.id] = true
            ensureWeedPlantEntity(plant)
        end
    end

    local stale = {}
    for plantId, _ in pairs(spawnedWeedPlantEntities) do
        if not seen[plantId] then
            stale[#stale + 1] = plantId
        end
    end
    for _, plantId in ipairs(stale) do
        deleteWeedPlantEntity(plantId)
    end
end

local function drawWeedPlantText(coords, lines)
    local onScreen, screenX, screenY = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then
        return
    end

    SetTextScale(0.30, 0.30)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(235, 255, 235, 230)
    SetTextCentre(true)
    SetTextDropshadow(1, 0, 0, 0, 180)
    SetTextEdge(1, 0, 0, 0, 180)
    SetTextOutline()
    BeginTextCommandDisplayText("STRING")
    AddTextComponentSubstringPlayerName(table.concat(lines, "\n"))
    EndTextCommandDisplayText(screenX, screenY)
end

local function formatPlantSeconds(seconds)
    local total = math.max(0, math.floor(tonumber(seconds) or 0))
    local mins = math.floor(total / 60)
    local secs = total % 60
    return ("%dm %02ds"):format(mins, secs)
end

local function buildWeedPlantInfoLines(plant)
    local stage = getWeedPlantStage(plant)
    local progress = tonumber(plant.progress) or 0
    local sex = tostring(plant.sex or "unknown")
    local quality = math.floor(tonumber(plant.quality) or 0)
    local food = math.floor(tonumber(plant.food) or 0)
    local health = math.floor(tonumber(plant.health) or 100)
    local generation = math.floor(tonumber(plant.generation) or 1)
    local harvests = math.floor(tonumber(plant.harvests) or 1)
    local status = plant.ready and "Ready to harvest" or ("Growing: " .. formatPlantSeconds(plant.secondsRemaining))

    local lines = {
        ("~g~%s~s~ [%s]"):format(tostring(plant.strainLabel or plant.strain or "Weed Plant"), sex:sub(1, 1):upper()),
        ("Stage: ~b~%s~s~ | Progress: ~b~%d%%~s~"):format(WeedPlantStageLabels[stage] or "Growing", math.floor(progress + 0.5)),
        ("Quality: ~b~%d~s~ | Food: ~b~%d%%~s~ | Health: ~b~%d%%~s~"):format(quality, food, health),
        ("Gen: ~b~%d~s~ | Harvests: ~b~%d~s~"):format(generation, harvests),
        status
    }

    if plant.fertilized == true then
        lines[#lines + 1] = ("~y~Pollinated~s~: %s x %s"):format(tostring(plant.parentFemale or "?"), tostring(plant.parentMale or "?"))
    end

    return lines
end

local function destroySpawnedProcessingEntity(zoneName)
    local record = spawnedProcessingEntities[zoneName]
    if not record then
        return
    end
    local entity = (type(record) == "table" and record.entity) or record
    if not entity then
        spawnedProcessingEntities[zoneName] = nil
        ZoneRegistry.processing[zoneName] = nil
        activeZoneStatus.processing[zoneName] = nil
        return
    end

    local linkedZones = {}
    for linkedZoneName, linkedRecord in pairs(spawnedProcessingEntities) do
        local linkedEntity = (type(linkedRecord) == "table" and linkedRecord.entity) or linkedRecord
        if linkedEntity == entity then
            linkedZones[#linkedZones + 1] = linkedZoneName
        end
    end

    if exports['qb-target'] then
        pcall(function()
            exports['qb-target']:RemoveTargetEntity(entity)
        end)
    end

    if DoesEntityExist(entity) then
        DeleteEntity(entity)
    end

    for _, linkedZoneName in ipairs(linkedZones) do
        spawnedProcessingEntities[linkedZoneName] = nil
        ZoneRegistry.processing[linkedZoneName] = nil
        activeZoneStatus.processing[linkedZoneName] = nil
    end
end

local function clearSpawnedProcessingEntities()
    local zoneNames = {}
    for zoneName, _ in pairs(spawnedProcessingEntities) do
        zoneNames[#zoneNames + 1] = zoneName
    end
    for _, zoneName in ipairs(zoneNames) do
        destroySpawnedProcessingEntity(zoneName)
    end
end

local function cloneZoneData(zoneData)
    if type(zoneData) ~= "table" then
        return nil
    end

    local copied = {}
    for key, value in pairs(zoneData) do
        copied[key] = value
    end
    return copied
end

local function findCachedProcessingZoneByType(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then
        return nil
    end

    for _, zoneData in pairs(ProcessingZoneCache) do
        if tostring(zoneData and zoneData.processType or ""):lower() == key then
            return zoneData
        end
    end

    return nil
end

local function getConfiguredProcessingZoneByType(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then
        return nil
    end
    if not (Config and type(Config.ProcessingZones) == "table") then
        return nil
    end

    for _, zoneData in ipairs(Config.ProcessingZones) do
        if tostring(zoneData and zoneData.processType or ""):lower() == key then
            local copied = cloneZoneData(zoneData)
            if copied then
                copied.processType = key
                copied.name = tostring(copied.name or key)

                local interiorCfg = getProcessInteriorConfig(key)
                if interiorCfg then
                    copied.bucket = copied.bucket or interiorCfg.bucket
                    copied.ipl = copied.ipl or interiorCfg.ipl
                    copied.machineModel = copied.machineModel or interiorCfg.machineModel
                    if not copied.heading and interiorCfg.inside then
                        copied.heading = interiorCfg.inside.w
                    end
                end

                local points = getZoneInteractionCoords(copied)
                if #points > 0 then
                    copied.coords = points[1]
                end

                return copied
            end
        end
    end

    return nil
end

local function ensureProcessingZoneCachedForType(processType)
    local zoneData = findCachedProcessingZoneByType(processType)
    if zoneData then
        return zoneData
    end

    zoneData = getConfiguredProcessingZoneByType(processType)
    if zoneData and zoneData.name then
        ProcessingZoneCache[zoneData.name] = zoneData
    end
    return zoneData
end

local function forceSpawnProcessingForType(processType)
    local zoneData = ensureProcessingZoneCachedForType(processType)
    if not zoneData then
        return false, "No processing zone configured"
    end

    if usesCoordinateProcessingTarget(zoneData.processType) then
        return true, nil
    end

    local requiredBucket = getProcessingZoneBucket(zoneData)
    if requiredBucket and requiredBucket > 0 and getCurrentProcessBucket() ~= requiredBucket then
        return false, ("Bucket mismatch (%d != %d)"):format(getCurrentProcessBucket(), requiredBucket)
    end

    local groupKey = getProcessGroupKey(zoneData.processType)
    local groupedZones = {}

    for _, candidate in pairs(ProcessingZoneCache) do
        local candidateBucket = getProcessingZoneBucket(candidate)
        if candidateBucket and candidateBucket == requiredBucket and getProcessGroupKey(candidate.processType) == groupKey then
            groupedZones[#groupedZones + 1] = candidate
        end
    end

    if #groupedZones == 0 then
        groupedZones[1] = zoneData
    end

    for _, groupedZone in ipairs(groupedZones) do
        destroySpawnedProcessingEntity(groupedZone.name)
    end

    local anySpawned = false
    local stationGroups = splitZonesByStation(groupedZones)
    for _, stationZones in pairs(stationGroups) do
        local anchorZone = stationZones[1]
        for _, candidate in ipairs(stationZones) do
            if not isBrickProcessType(candidate.processType) then
                anchorZone = candidate
                break
            end
        end

        local ok = spawnProcessingEntityForZone(anchorZone, stationZones)
        if ok then
            anySpawned = true
        end
    end

    if not anySpawned then
        return false, "No station spawned"
    end

    return true, nil
end

spawnProcessingEntityForZone = function(zoneData, optionZones)
    if type(zoneData) ~= "table" or not zoneData.name then
        return false, "Invalid zone data"
    end

    -- Bucket-based zones are handled by processing_interiors.lua
    local zoneBucket = getProcessingZoneBucket(zoneData)
    if zoneBucket and zoneBucket > 0 then
        -- Treat as success to avoid false "failed to spawn" logs in bucket interiors.
        return true, "Bucket-based zone - handled by interior system"
    end

    local point = normalizeCoords(zoneData.coords)
    if not point then
        local points = getZoneInteractionCoords(zoneData)
        point = points[1]
    end
    if not point then
        return false, "No spawn coordinates"
    end

    local modelHash, modelName = getProcessingPropHash(zoneData)
    if not modelHash then
        return false, "No machine model"
    end
    if not loadModelWithTimeout(modelHash, 5000) then
        return false, ("Model failed to load: %s"):format(tostring(modelName or modelHash))
    end

    local interiorCfg = getProcessInteriorConfig(zoneData.processType)
    local heading = tonumber(zoneData.heading)
        or tonumber(interiorCfg and interiorCfg.inside and interiorCfg.inside.w)
        or 0.0
    local distance = math.max(tonumber(zoneData.radius) or 2.0, 2.0)
    local effectiveZones = {}
    if type(optionZones) == "table" and #optionZones > 0 then
        for _, optionZone in ipairs(optionZones) do
            if type(optionZone) == "table" and optionZone.name then
                effectiveZones[#effectiveZones + 1] = optionZone
            end
        end
    end
    if #effectiveZones == 0 then
        effectiveZones[1] = zoneData
    end

    local entity = CreateObjectNoOffset(modelHash, point.x, point.y, point.z, false, false, false)
    if not entity or entity == 0 then
        SetModelAsNoLongerNeeded(modelHash)
        return false, "Failed to create entity"
    end

    SetEntityAsMissionEntity(entity, true, true)
    SetEntityHeading(entity, heading)
    FreezeEntityPosition(entity, true)
    SetEntityInvincible(entity, true)
    SetEntityCoordsNoOffset(entity, point.x, point.y, point.z, false, false, false)
    SetModelAsNoLongerNeeded(modelHash)

    -- IMPORTANT: Processing interaction is marker + E only.
    -- We intentionally do NOT register qb-target options for these entities.

    for _, optionZone in ipairs(effectiveZones) do
        if optionZone.name then
            spawnedProcessingEntities[optionZone.name] = { entity = entity }
            ZoneRegistry.processing[optionZone.name] = optionZone
            activeZoneStatus.processing[optionZone.name] = true
        end
    end

    if not spawnedProcessingEntities[zoneData.name] then
        spawnedProcessingEntities[zoneData.name] = { entity = entity }
        ZoneRegistry.processing[zoneData.name] = zoneData
        activeZoneStatus.processing[zoneData.name] = true
    end

    return true, nil
end

local function refreshBucketScopedProcessingProps()
    clearSpawnedProcessingEntities()

    local currentBucket = getCurrentProcessBucket()
    if currentBucket <= 0 then
        return
    end

    local grouped = {}
    for _, zoneData in pairs(ProcessingZoneCache) do
        local zoneBucket = getProcessingZoneBucket(zoneData)
        if zoneBucket and zoneBucket == currentBucket and not usesCoordinateProcessingTarget(zoneData.processType) then
            local groupKey = getProcessGroupKey(zoneData.processType)
            grouped[groupKey] = grouped[groupKey] or { zones = {} }
            table.insert(grouped[groupKey].zones, zoneData)
        end
    end

    for _, groupData in pairs(grouped) do
        if type(groupData.zones) == "table" and #groupData.zones > 0 then
            local stationGroups = splitZonesByStation(groupData.zones)
            for _, stationZones in pairs(stationGroups) do
                local anchorZone = stationZones[1]
                for _, candidate in ipairs(stationZones) do
                    if not isBrickProcessType(candidate.processType) then
                        anchorZone = candidate
                        break
                    end
                end

                local ok, err = spawnProcessingEntityForZone(anchorZone, stationZones)
                if not ok then
                    print("^1[Hallowed Hills Client]^7 DEBUG: Failed to spawn processing prop for station anchored by " .. tostring(anchorZone.name) .. " - " .. tostring(err))
                end
            end
        end
    end
end

local function ensureProcessingIplLoaded(zoneData)
    if type(zoneData) ~= "table" then return end

    -- Highest priority: explicit IPL on the processing zone itself.
    if zoneData.ipl and tostring(zoneData.ipl) ~= "" then
        requestIplOnce(zoneData.ipl)
        return
    end

    -- Fallback: process type IPL from Config.ProcessInteriorTesting.Types.
    local interiorCfg = getProcessInteriorConfig(zoneData.processType)
    if interiorCfg and interiorCfg.ipl and tostring(interiorCfg.ipl) ~= "" then
        requestIplOnce(interiorCfg.ipl)
    end
end

local function preloadConfiguredProcessIpls()
    if not (Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table") then
        return
    end
    for _, cfg in pairs(Config.ProcessInteriorTesting.Types) do
        if cfg and cfg.ipl then
            requestIplOnce(cfg.ipl)
        end
    end
end

local function clearProcessDoorZones()
    if not exports['qb-target'] then
        ProcessDoorZones = {}
        return
    end

    for zoneName, _ in pairs(ProcessDoorZones) do
        pcall(function()
            exports['qb-target']:RemoveZone(zoneName)
        end)
    end

    ProcessDoorZones = {}
end

local function enterProcessInterior(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then
        return
    end

    local data = getProcessInteriorConfig(key)
    if not data or not data.entry or not data.inside then
        QBCore.Functions.Notify(("No interior config for process type: %s"):format(key), "error")
        return
    end

    if data.ipl and data.ipl ~= "" then
        requestIplOnce(data.ipl)
    end

    local targetBucket = tonumber(data.bucket) or 0
    if targetBucket <= 0 then
        local zoneData = ensureProcessingZoneCachedForType(key)
        targetBucket = tonumber(zoneData and getProcessingZoneBucket(zoneData)) or 0
    end
    if targetBucket > 0 then
        CurrentProcessBucket = targetBucket
    end

    TriggerServerEvent('hh:processInstanceSet', key)

    local ped = PlayerPedId()
    DoScreenFadeOut(250)
    while not IsScreenFadedOut() do Wait(0) end
    SetEntityCoords(ped, data.inside.x, data.inside.y, data.inside.z, false, false, false, true)
    SetEntityHeading(ped, tonumber(data.inside.w) or 0.0)
    ActiveProcessInterior = key
    Wait(100)
    DoScreenFadeIn(250)

    CreateThread(function()
        local spawned = false
        for _ = 1, 20 do
            local ok, err = forceSpawnProcessingForType(key)
            if ok then
                spawned = true
                break
            end

            if not tostring(err or ""):find("Bucket mismatch", 1, true) then
                break
            end

            Wait(100)
        end

        if not spawned then
            refreshBucketScopedProcessingProps()
        end
    end)
end

local function registerProcessDoorZones()
    clearProcessDoorZones()

    if not ProcessInteriorTestEnabled then
        return
    end

    if not (Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table") then
        return
    end

    if not exports['qb-target'] then
        print("^1[Hallowed Hills Client]^7 DEBUG: qb-target unavailable, cannot create process doors")
        return
    end

    local debugDoors = Config.ProcessInteriorTesting.DebugDoors == true

    for key, data in pairs(Config.ProcessInteriorTesting.Types) do
        if data and data.entry and data.inside then
            local entryPoint = vector3(data.entry.x, data.entry.y, data.entry.z)
            local zoneName = ("hh_process_door_%s"):format(key)
            local width = tonumber(data.entryWidth) or 1.6
            local length = tonumber(data.entryLength) or 1.6
            local minZ = tonumber(data.entryMinZ) or (data.entry.z - 1.0)
            local maxZ = tonumber(data.entryMaxZ) or (data.entry.z + 2.0)
            local heading = tonumber(data.entry.w) or 0.0
            local label = tostring(data.label or key)

            exports['qb-target']:AddBoxZone(
                zoneName,
                entryPoint,
                width,
                length,
                {
                    name = zoneName,
                    heading = heading,
                    debugPoly = debugDoors,
                    minZ = minZ,
                    maxZ = maxZ
                },
                {
                    options = {
                        {
                            type = "client",
                            event = "hh:enterProcessInterior",
                            icon = "fas fa-door-open",
                            label = ("Enter %s"):format(label),
                            args = { processType = key },
                            key = 38
                        }
                    },
                    distance = 2.5
                }
            )

            ProcessDoorZones[zoneName] = true
        end
    end
end

-- Use config radius to size zones so they match expected coordinates/areas
local function getZoneSizing(zoneData, fallbackRadius)
    local radius = tonumber(zoneData.radius) or fallbackRadius or 2.0
    if radius < 1.0 then radius = 1.0 end
    local size = math.max(radius * 2.0, 2.0)
    local distance = math.max(radius, 2.5)
    return radius, size, distance
end

local function registerMarkerZonePoints(zoneType, zoneData, zoneKeyPrefix, interactionCoords)
    if type(zoneData) ~= "table" or type(zoneType) ~= "string" or zoneType == "" then
        return 0
    end

    local registry = ZoneRegistry[zoneType]
    local status = activeZoneStatus[zoneType]
    if type(registry) ~= "table" or type(status) ~= "table" then
        return 0
    end

    removeTargetZonesByPrefix(zoneKeyPrefix, registry, status)

    local points = interactionCoords or {}
    local createdCount = 0
    for index, point in ipairs(points) do
        local zoneKey = (#points > 1) and (zoneKeyPrefix .. "_" .. index) or zoneKeyPrefix
        local zoneCopy = {}
        for k, v in pairs(zoneData) do
            zoneCopy[k] = v
        end
        zoneCopy.coords = point
        zoneCopy.zoneKey = zoneKey
        zoneCopy.baseZoneName = zoneData.name

        createdTargets[zoneKey] = "marker"
        registry[zoneKey] = zoneCopy
        status[zoneKey] = true
        createdCount = createdCount + 1
    end

    return createdCount
end

local function registerProcessDoorMarker(zoneData, doorCoords)
    if type(zoneData) ~= "table" or type(zoneData.processType) ~= "string" then
        return false
    end

    local processKey = tostring(zoneData.processType or ""):lower()
    if SIMPLE_WEED_LAB_PROCESS_TYPES[processKey] then
        -- The weed lab entry/exit is owned by processing_interiors.lua and its
        -- stations are owned by hh_simple_weed_lab.lua. Do not create an extra
        -- process-door marker from the old processing zone path.
        return false
    end

    local interiorCfg = getProcessInteriorConfig(zoneData.processType)
    if not (interiorCfg and interiorCfg.entry and interiorCfg.inside) then
        return false
    end

    -- For door markers, always prefer the configured world entry point.
    -- Some processing zones (like marijuana) use interior coords for the
    -- processing station, which would place a marker in the wrong location.
    local point = normalizeCoords(interiorCfg.entry) or normalizeCoords(doorCoords)
    if not point then
        return false
    end

    local zoneKey = "hh_processdoor_" .. tostring(zoneData.name or zoneData.processType)
    removeTargetZonesByPrefix(zoneKey, ZoneRegistry.processDoors, activeZoneStatus.processDoors)

    local label = tostring(interiorCfg.label or zoneData.displayName or zoneData.processLabel or zoneData.processType or "Processing Lab")
    local doorZone = {
        name = zoneKey,
        processType = zoneData.processType,
        label = label,
        coords = point,
        radius = math.max(1.5, tonumber(zoneData.radius) or 2.0)
    }

    createdTargets[zoneKey] = "marker"
    ZoneRegistry.processDoors[zoneKey] = doorZone
    activeZoneStatus.processDoors[zoneKey] = true
    return true
end

-- Load translations
local Translations = {}
if LoadResourceFile then
    local file = LoadResourceFile('hh_core', 'locales/en.lua')
    if file then
        print("^2[Hallowed Hills Client]^7 Successfully loaded locales file")
        -- Create a new environment for the loaded chunk
        local env = {}
        setmetatable(env, {__index = _ENV})
        -- Load and execute the file in the new environment
        local chunk, err = load(file, nil, 't', env)
        if chunk then
            chunk()
            -- Copy the Translations table from the loaded environment
            if env.Translations then
                Translations = env.Translations
                print("^2[Hallowed Hills Client]^7 Translations loaded: " .. json.encode(Translations))
            else
                print("^1[Hallowed Hills Client]^7 No Translations table found in loaded file")
            end
        else
            print("^1[Hallowed Hills Client]^7 Error loading locales: " .. err)
        end
    else
        print("^1[Hallowed Hills Client]^7 Could not load locales file")
    end
end

-- Fallback Lang implementation if qb-locale is not available
if not Lang then
    Lang = {
        t = function(key, vars)
            if not Translations then return key end
            local str = Translations[key] or key
            if vars then
                for k,v in pairs(vars) do
                    str = str:gsub("{"..k.."}", tostring(v))
                end
            end
            return str
        end
    }
end

-- Fix Lang function call issue
local function safeLang(key, vars)
    if Lang and Lang.t then
        return Lang.t(key, vars)
    elseif Translations and Translations[key] then
        local str = Translations[key]
        if vars then
            for k, v in pairs(vars) do
                str = str:gsub("{" .. k .. "}", tostring(v))
            end
        end
        return str
    else
        return key
    end
end

local function getGatherScenario(resourceData)
    local tool = tostring(resourceData.requiredTool or ""):lower()
    local res = tostring(resourceData.resource or ""):lower()

    if tool:find("pickaxe", 1, true)
        or res:find("ore", 1, true)
        or res:find("metal", 1, true)
        or res:find("iron", 1, true)
        or res:find("coal", 1, true)
        or res:find("uranium", 1, true)
        or res:find("meteorite", 1, true)
        or res:find("ruby", 1, true)
        or res:find("diamond", 1, true) then
        return "WORLD_HUMAN_HAMMERING"
    end

    if tool:find("axe", 1, true)
        or res:find("timber", 1, true)
        or res:find("wood", 1, true)
        or res:find("lumber", 1, true)
        or res:find("rubber", 1, true) then
        return "WORLD_HUMAN_HAMMERING"
    end

    return "WORLD_HUMAN_GARDENER_PLANT"
end

-- ADD THIS HELPER FUNCTION HERE:
-- Helper function to check if a zone is active
function zoneIsActive(zoneType, zoneName)
    return activeZoneStatus[zoneType] and activeZoneStatus[zoneType][zoneName] or false
end

-- Wait for dependencies to be ready before initializing
Citizen.CreateThread(function()
    -- Wait for qb-core to be fully loaded
    while not QBCore do
        Citizen.Wait(1)
        QBCore = exports['qb-core']:GetCoreObject()
    end
    
    -- Wait for qb-target to be ready
    while not exports['qb-target'] do
        Citizen.Wait(1)
    end
    
    print("^2[Hallowed Hills Client]^7 All dependencies loaded, initializing...")
    
    -- Now initialize the Hallowed Hills system
    InitializeHallowedHills()
end)

-- Event Handlers
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    Wait(1500) -- Wait for dependencies to be ready
    StartHallowedHills()
    TriggerServerEvent('hh:syncProcessBucketState')
    -- We don't create zones here anymore, we wait for the server to tell us
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerData = {}
    ActiveWeedPlantVisuals = {}
    clearWeedPlantEntities()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerData.job = JobInfo
end)

-- Resource lifecycle handlers for proper initialization
AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        Wait(1500) -- Wait for resource to fully load
        StartHallowedHills()
        TriggerServerEvent('hh:syncProcessBucketState')
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end
    clearSpawnedProcessingEntities()
    clearWeedPlantEntities()
    clearProcessDoorZones()
end)

function InitializeHallowedHills()
    print("^2[Hallowed Hills Client]^7 Hallowed Hills system initialized successfully")
    -- We don't create zones here anymore, we wait for the server to tell us
end

-- Bootstrap function to initialize all systems
local HHStarted = false

function StartHallowedHills()
    if HHStarted then return end
    HHStarted = true
    
    print("^2[Hallowed Hills Client]^7 Initializing Hallowed Hills systems...")
    preloadConfiguredProcessIpls()
    ProcessInteriorTestEnabled = isLegacyProcessInteriorModeEnabled()
    registerProcessDoorZones()
    TriggerServerEvent('hh:syncProcessBucketState')
    
    -- Initialize all systems
    exports[GetCurrentResourceName()]:createAllBlips()
    TriggerServerEvent('hh:server:requestWeedPlantVisuals')
    
    print("^2[Hallowed Hills Client]^7 Hallowed Hills systems initialized successfully")
end

RegisterNetEvent('hh:client:updateWeedPlantVisuals')
AddEventHandler('hh:client:updateWeedPlantVisuals', function(plants)
    ActiveWeedPlantVisuals = type(plants) == "table" and plants or {}
    refreshWeedPlantEntities()
end)

RegisterNetEvent('hh:processBucketUpdated')
AddEventHandler('hh:processBucketUpdated', function(bucket)
    CurrentProcessBucket = tonumber(bucket) or 0
    refreshBucketScopedProcessingProps()
end)

Citizen.CreateThread(function()
    while true do
        Wait(15000)
        if HHStarted then
            TriggerServerEvent('hh:server:requestWeedPlantVisuals')
        end
    end
end)

Citizen.CreateThread(function()
    local plantUseCooldownAt = 0
    while true do
        local waitMs = 1000
        if #ActiveWeedPlantVisuals > 0 then
            local ped = PlayerPedId()
            local playerCoords = GetEntityCoords(ped)
            for _, plant in ipairs(ActiveWeedPlantVisuals) do
                local coords = normalizeCoords(plant.coords)
                if coords then
                    local dist = #(playerCoords - coords)
                    if dist <= 45.0 then
                        ensureWeedPlantEntity(plant)
                    end
                    if dist <= 7.5 then
                        waitMs = 0
                        drawWeedPlantText(vector3(coords.x, coords.y, coords.z + 1.15), buildWeedPlantInfoLines(plant))
                        if plant.ready == true and dist <= 2.0 then
                            BeginTextCommandDisplayHelp("STRING")
                            AddTextComponentSubstringPlayerName("Press ~INPUT_CONTEXT~ to harvest")
                            EndTextCommandDisplayHelp(0, false, true, -1)
                            if IsControlJustReleased(0, 38) and GetGameTimer() >= plantUseCooldownAt then
                                plantUseCooldownAt = GetGameTimer() + 1500
                                TriggerServerEvent('hh:server:harvestNearestWeedPlant')
                            end
                        end
                    end
                end
            end
        end
        Wait(waitMs)
    end
end)





-- Note: CreateAllTargets and CreateAllPolyzones functions removed
-- Zones are now managed by server events only

-- Debug notification handler to track all notifications
local originalNotify = QBCore.Functions.Notify
QBCore.Functions.Notify = function(text, type, length)
    print("^2[Hallowed Hills Client]^7 DEBUG: Notification triggered - Type: " .. (type or "default") .. ", Text: " .. text)
    if originalNotify then
        originalNotify(text, type, length)
    end
end

-- Load Config
if LoadResourceFile then
    local configFile = LoadResourceFile('hh_core', 'Config/config.lua')
    if configFile then
        print("^2[Hallowed Hills Client]^7 Loading config file...")
        -- Create a new environment for the loaded chunk
        local env = {}
        setmetatable(env, {__index = _ENV})
        -- Load and execute the file in the new environment
        local chunk, err = load(configFile, nil, 't', env)
        if chunk then
            chunk()
            -- Copy the Config table from the loaded environment
            if env.Config then
                Config = env.Config
                print("^2[Hallowed Hills Client]^7 Config loaded successfully")
            else
                print("^1[Hallowed Hills Client]^7 No Config table found in config file")
            end
        else
            print("^1[Hallowed Hills Client]^7 Error loading config: " .. err)
        end
    else
        print("^1[Hallowed Hills Client]^7 Could not load config file")
    end
end

-- Fallback if config not loaded
if not Config then
    Config = {
        GatherZones = {},
        ProcessingZones = {},
        Processing = {
            weed = {
                growTime = 600,
                growTimeUpgradeDecrease = 60,
                waterDecreaseRate = 5,
                waterDecreaseRateUpgradeBonus = 1,
                yieldDecreaseFromWaterBelowAmount = 50,
                yieldIncreaseAtWaterPercent = 90,
                lightBreakChance = 10
            }
        }
    }
    print("^1[Hallowed Hills Client]^7 Using fallback config")
end

-- Initialize Blips
-- Blips are now handled automatically by the blips/main.lua script
-- No need for manual initialization here

-- Resource Gathering
RegisterNetEvent('gc_gangs:doGatherAnimation', function(resourceData, serverGatherDuration)
    if HHIsAllowedGatherZone and not HHIsAllowedGatherZone(resourceData) then return end
    local zoneName = resourceData and resourceData.name
    if not zoneName then
        return
    end

    if IsGathering then
        TriggerServerEvent('gc_gangs:gatherCancelled', zoneName, 'client_busy')
        return
    end

    IsGathering = true

    local gatherTime = tonumber(serverGatherDuration) or tonumber(resourceData.gatherTime) or math.random(5000, 10000)
    if gatherTime < 1000 then
        gatherTime = 1000
    end
    print(("^2[Hallowed Hills Client]^7 DEBUG: Gather animation start zone=%s durationMs=%d"):format(
        tostring(zoneName),
        gatherTime
    ))

    local resourceLabel = tostring(resourceData.resource or "resource")

    -- Start progress bar notification at bottom of screen
    local startedProgress = pcall(function()
        exports[GetCurrentResourceName()]:startProgressBar('civilian', resourceLabel .. ' Gathering')
    end)

    -- Show notification
    QBCore.Functions.Notify(safeLang('gathering_resource', {resource = resourceLabel}), 'primary')

    -- Play animation based on resource/tool type
    local scenario = getGatherScenario(resourceData or {})
    TaskStartScenarioInPlace(PlayerPedId(), scenario, 0, true)

    -- Wait for gathering to complete
    Wait(gatherTime)

    -- Stop animation
    ClearPedTasks(PlayerPedId())

    print(("^2[Hallowed Hills Client]^7 DEBUG: Sending gatherCompleted zone=%s"):format(tostring(zoneName)))
    TriggerServerEvent('gc_gangs:gatherCompleted', zoneName)
    IsGathering = false

    if startedProgress then
        pcall(function()
            exports[GetCurrentResourceName()]:stopProgressBar()
        end)
    end
end)

-- Gang Hideout Spawning
RegisterNetEvent('gc_gangs:spawnHideout', function(coords)
    -- This would spawn the hideout object at the given coordinates
    -- Implementation depends on your hideout system
    print("Spawning hideout at: " .. json.encode(coords))
end)

-- Upgrade Effects
RegisterNetEvent('gc_gangs:upgradePurchased', function(upgradeName)
    -- Handle visual effects for upgrades
    if upgradeName == "window_covers" then
        -- Close windows
    elseif upgradeName == "security_system" then
        -- Activate security system
    elseif upgradeName == "booby_trap" then
        -- Set up traps
    end
end)

-- Processing System
RegisterNetEvent('gc_gangs:startProcessing', function(processType, processingTime, zoneName)
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(processType) then return end
    if _G.HH_ProgressBarHandlersActive then return end
    if IsProcessing then return end
    
    IsProcessing = true
    
    -- Show notification
    QBCore.Functions.Notify(safeLang('processing_started', {item = processType}), 'primary')

    if LocalPlayer and LocalPlayer.state then
        if LocalPlayer.state.inv_busy then
            LocalPlayer.state:set('inv_busy', false, true)
        end
        if LocalPlayer.state.invBusy then
            LocalPlayer.state:set('invBusy', false, true)
        end
    end
    TriggerEvent('inventory:client:busy:status', false)
    
    -- Start progress bar
    local success = QBCore.Functions.Progressbar("processing", safeLang('processing_started', {item = processType}), processingTime, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success
        -- Note: The server will handle the actual processing and item distribution
        TriggerServerEvent('gc_gangs:processCompleted', zoneName)
        if LocalPlayer and LocalPlayer.state then
            if LocalPlayer.state.inv_busy then
                LocalPlayer.state:set('inv_busy', false, true)
            end
            if LocalPlayer.state.invBusy then
                LocalPlayer.state:set('invBusy', false, true)
            end
        end
        TriggerEvent('inventory:client:busy:status', false)
        IsProcessing = false
    end, function()
        -- Cancelled
        TriggerServerEvent('gc_gangs:processCancelled', zoneName, 'client_cancel')
        QBCore.Functions.Notify(safeLang('processing_failed'), 'error')
        if LocalPlayer and LocalPlayer.state then
            if LocalPlayer.state.inv_busy then
                LocalPlayer.state:set('inv_busy', false, true)
            end
            if LocalPlayer.state.invBusy then
                LocalPlayer.state:set('invBusy', false, true)
            end
        end
        TriggerEvent('inventory:client:busy:status', false)
        IsProcessing = false
    end)
end)

-- Processing Completed Handler
RegisterNetEvent('gc_gangs:processingCompleted')
AddEventHandler('gc_gangs:processingCompleted', function(processType, resultItem, amount, quality, brickLabel)
    -- Handle processing completion with random quality and strain
    if brickLabel then
        -- Brick processing with quality-based brick type
        QBCore.Functions.Notify("Processing completed: " .. brickLabel .. " x" .. amount .. " (" .. quality .. "% Quality)", "success")
        print("^2[Hallowed Hills Client]^7 Brick processing completed: " .. brickLabel .. " x" .. amount .. " (Quality: " .. quality .. "%)")
    elseif quality then
        -- Marijuana processing with random quality and strain
        local qualityText = ""
        if quality >= 90 then
            qualityText = "Excellent Quality"
        elseif quality >= 70 then
            qualityText = "Good Quality"
        elseif quality >= 50 then
            qualityText = "Average Quality"
        elseif quality >= 30 then
            qualityText = "Poor Quality"
        else
            qualityText = "Low Quality"
        end
        
        QBCore.Functions.Notify("Processing completed: " .. resultItem .. " x" .. amount .. " (" .. qualityText .. " - " .. quality .. "%)", "success")
        print("^2[Hallowed Hills Client]^7 Marijuana processing completed: " .. resultItem .. " x" .. amount .. " (Quality: " .. quality .. "%)")
    else
        -- Standard processing
        QBCore.Functions.Notify("Processing completed: " .. resultItem .. " x" .. amount, "success")
        print("^2[Hallowed Hills Client]^7 Processing completed: " .. processType .. " -> " .. resultItem .. " x" .. amount)
    end
end)

-- Processing Failed Handler
RegisterNetEvent('gc_gangs:processingFailed')
AddEventHandler('gc_gangs:processingFailed', function(processType, reason)
    -- This will be handled by the server-side notification
    print("^1[Hallowed Hills Client]^7 Processing failed: " .. processType .. " - " .. reason)
end)

-- Processing Station Required Handler
RegisterNetEvent('gc_gangs:processingStationRequired')
AddEventHandler('gc_gangs:processingStationRequired', function()
    -- This will be handled by the server-side notification
    print("^1[Hallowed Hills Client]^7 Processing station required")
end)

-- Processing Started Handler
RegisterNetEvent('gc_gangs:processingStarted')
AddEventHandler('gc_gangs:processingStarted', function(processType, processingTime)
    -- This will be handled by the server-side notification
    print("^2[Hallowed Hills Client]^7 Processing started: " .. processType .. " for " .. processingTime .. " seconds")
end)

-- Growing System
RegisterNetEvent('gc_gangs:startGrowth', function(plantType, amount)
    if IsGrowing then return end
    
    IsGrowing = true
    
    -- Show notification
    QBCore.Functions.Notify(safeLang('planting_started', {plant = plantType}), 'primary')
    
    -- Start progress bar
    local growTime = Config.Processing.weed.growTime
    if GangData.upgrades and GangData.upgrades.weed_growth_speed_1 then
        growTime = growTime - Config.Processing.weed.growTimeUpgradeDecrease
    end
    if GangData.upgrades and GangData.upgrades.weed_growth_speed_2 then
        growTime = growTime - Config.Processing.weed.growTimeUpgradeDecrease
    end
    
    local success = exports['qb-core']:Progressbar("growing", safeLang('planting_started', {plant = plantType}), growTime, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = "amb@world_human_gardener_plant@male@base",
        anim = "base",
        flags = 16,
    }, {}, {}, function()
        -- Success
        QBCore.Functions.Notify(safeLang('planting_completed', {amount = amount, plant = plantType}), 'success')
        
        -- Update plant status
        TriggerServerEvent('gc_gangs:updatePlantGrowth', plantType, true)
        IsGrowing = false
    end, function()
        -- Cancelled
        QBCore.Functions.Notify(safeLang('planting_failed'), 'error')
        IsGrowing = false
    end)
end)

-- UI Management
RegisterNetEvent('gc_gangs:updateGangUI', function(gangData)
    GangData = gangData
    -- Update UI elements with new gang data
end)

-- Marker + E interactions are used for gathering and processing zones.
-- This avoids qb-target/Alt-cursor dependency for core gameplay loops.

-- Receive all zone data from server and spawn them
RegisterNetEvent('hh:spawnAllZones')
AddEventHandler('hh:spawnAllZones', function(gatheringData, processingData, growingData)
    print("^2[Hallowed Hills Client]^7 Received broadcast of all zones")
    -- Zones are now managed by individual spawn/despawn events
    -- This event is kept for backward compatibility but no longer needed
end)

-- Event Handlers for Targets and Polyzones
RegisterNetEvent('hh:gather')
AddEventHandler('hh:gather', function(data)
    local zoneName = data and (data.zone or (data.args and data.args.zone))
    local zone = ZoneRegistry.gathering[zoneName]

    if not zone then
        print("^1[Hallowed Hills Client]^7 No gathering zone found for " .. tostring(zoneName))
        return
    end
    if HHIsAllowedGatherZone and not HHIsAllowedGatherZone(zone) then return end

    TriggerServerEvent('gc_gangs:gatherResource', zone)
end)

local function beginProcessingWithCartelChoice(zone, choice)
    if type(zone) ~= "table" then
        return
    end
    TriggerServerEvent('gc_gangs:processItem', zone.processType, zone, {
        cartelChoice = tostring(choice or "none")
    })
end

local function openCartelProcessingMenu(zone, context)
    if GetResourceState('qb-menu') ~= 'started' then
        QBCore.Functions.Notify('Cartel fee menu requires qb-menu.', 'error')
        return
    end

    local ownerName = tostring((type(context) == "table" and context.ownerName) or "Unknown Gang")
    local bankFee = math.max(0, math.floor(tonumber(type(context) == "table" and context.baseBankFee or 0) or 0))
    local taxPercent = math.max(0, math.floor((tonumber(type(context) == "table" and context.productTaxPercent or 0) or 0) * 100 + 0.5))
    local trackerSeconds = math.max(60, math.floor(tonumber(type(context) == "table" and context.trackingDurationSeconds or 600) or 600))
    local trackerMinutes = math.max(1, math.floor((trackerSeconds / 60) + 0.5))

    exports['qb-menu']:openMenu({
        {
            header = ("%s controls this territory"):format(ownerName),
            txt = ("Processing requires $%d in bank. Paying fees takes %d%% from the finished product, not your cash."):format(bankFee, taxPercent),
            isMenuHeader = true
        },
        {
            header = "Pay Fees",
            txt = ("Start processing and give %d%% of the output to %s."):format(taxPercent, ownerName),
            params = {
                event = "hh:client:selectCartelProcessingChoice",
                args = { zone = zone.name, choice = "pay" }
            }
        },
        {
            header = "Don't Pay Fees",
            txt = ("Start processing without paying %s. Their gang will get your live map tracker for %d minutes."):format(ownerName, trackerMinutes),
            params = {
                event = "hh:client:selectCartelProcessingChoice",
                args = { zone = zone.name, choice = "refuse" }
            }
        },
        {
            header = "Close",
            params = { event = "qb-menu:closeMenu" }
        }
    })
end


local function resolveProcessingZoneForEvent(zoneName)
    if not zoneName then return nil end
    local zone = ZoneRegistry.processing[zoneName]
    if zone then return zone end

    local rawName = tostring(zoneName or '')
    local stripped = rawName:gsub('^hh_process_', '')
    zone = ZoneRegistry.processing[stripped]
    if zone then return zone end

    local strippedLower = stripped:lower()
    for _, candidate in pairs(ZoneRegistry.processing or {}) do
        if type(candidate) == 'table' then
            local names = {
                tostring(candidate.name or ''):lower(),
                tostring(candidate.displayName or ''):lower(),
                tostring(candidate.label or ''):lower(),
                tostring(candidate.processType or ''):lower()
            }
            for _, value in ipairs(names) do
                if value ~= '' and value == strippedLower then
                    return candidate
                end
            end
        end
    end

    -- If the marker event arrives before the registry was hydrated, recover from Config.
    if Config and type(Config.ProcessingZones) == 'table' then
        for _, candidate in ipairs(Config.ProcessingZones) do
            if type(candidate) == 'table' then
                local names = {
                    tostring(candidate.name or ''):lower(),
                    tostring(candidate.displayName or ''):lower(),
                    tostring(candidate.label or ''):lower(),
                    tostring(candidate.processType or ''):lower()
                }
                for _, value in ipairs(names) do
                    if value ~= '' and value == strippedLower then
                        if not HHIsAllowedProcessingZone or HHIsAllowedProcessingZone(candidate) then
                            ZoneRegistry.processing[zoneName] = candidate
                            ZoneRegistry.processing[stripped] = candidate
                            return candidate
                        end
                        return nil, 'filtered'
                    end
                end
            end
        end
    end

    if HHIsAllowedProcessingZone and not HHIsAllowedProcessingZone({ name = stripped, displayName = stripped, processType = stripped }) then
        return nil, 'filtered'
    end

    return nil, nil
end

RegisterNetEvent('hh:process')
AddEventHandler('hh:process', function(data)
    local zoneName = data and (data.zone or (data.args and data.args.zone))
    local zone, missReason = resolveProcessingZoneForEvent(zoneName)

    if not zone then
        -- Split resources can both receive legacy marker events. If this resource
        -- filters that process type out, ignore it quietly instead of spamming F8.
        if missReason ~= 'filtered' then
            print("^1[Hallowed Hills Client]^7 No processing zone found for " .. tostring(zoneName))
        end
        return
    end
    if HHIsAllowedProcessingZone and not HHIsAllowedProcessingZone(zone) then return end

    if not canAccessProcessingZone(zone) then
        QBCore.Functions.Notify("This station is not available in your current instance.", "error")
        return
    end

    QBCore.Functions.TriggerCallback('hallowed_hills:server:getCartelProcessingContext', function(context)
        if type(context) ~= "table" then
            QBCore.Functions.Notify("Processing check failed.", "error")
            return
        end

        if context.allowed == false then
            QBCore.Functions.Notify(tostring(context.message or "You cannot process here right now."), "error")
            return
        end

        if context.promptRequired == true then
            openCartelProcessingMenu(zone, context)
            return
        end

        beginProcessingWithCartelChoice(zone, context.defaultChoice or "none")
    end, zone.name, zone.processType, {
        hhShellStation = zone.hhShellStation == true,
        hhInteriorStation = zone.hhInteriorStation == true
    })
end)

RegisterNetEvent('hh:client:selectCartelProcessingChoice', function(data)
    local zoneName = data and data.zone
    local choice = data and data.choice
    local zone = zoneName and ZoneRegistry.processing[zoneName] or nil
    if not zone then
        QBCore.Functions.Notify("Processing zone no longer exists.", "error")
        return
    end

    beginProcessingWithCartelChoice(zone, choice or "none")
end)

RegisterNetEvent('hh:enterProcessInterior')
AddEventHandler('hh:enterProcessInterior', function(data)
    local processType = data and (data.processType or (data.args and data.args.processType))
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(processType) then return end
    enterProcessInterior(processType)
end)

-- Server-Driven Zone Management Event Handlers
-- These events are triggered by the server to dynamically manage zones

-- Spawn Gathering Zone Event
RegisterNetEvent('hh:spawnGatheringZone')
AddEventHandler('hh:spawnGatheringZone', function(zoneData)
    if HHIsAllowedGatherZone and not HHIsAllowedGatherZone(zoneData) then return end
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to spawn gathering zone: " .. zoneData.name)
    print("^2[Hallowed Hills Client]^7 DEBUG: Zone data: " .. json.encode(zoneData))

    local interactionCoords = getZoneInteractionCoords(zoneData)
    if #interactionCoords == 0 then
        print("^1[Hallowed Hills Client]^7 DEBUG: Invalid interaction coords for gathering zone: " .. tostring(zoneData.name))
        return
    end
    zoneData.coords = interactionCoords[1]
    
    local zoneKeyPrefix = "hh_gather_" .. zoneData.name
    local createdCount = registerMarkerZonePoints("gathering", zoneData, zoneKeyPrefix, interactionCoords)

    if createdCount > 0 then
        receivedInitialZones = true
        print("^2[Hallowed Hills Client]^7 DEBUG: Successfully spawned gathering marker zone: " .. zoneData.name .. " (" .. createdCount .. " points)")
    else
        print("^1[Hallowed Hills Client]^7 DEBUG: No marker points created for gathering zone: " .. zoneData.name)
    end

    createdPolyzones[zoneData.name] = true
    print("^2[Hallowed Hills Client]^7 DEBUG: Marker mode active for gathering zone: " .. zoneData.name)
end)

-- Spawn Processing Zone Event
RegisterNetEvent('hh:spawnProcessingZone')
AddEventHandler('hh:spawnProcessingZone', function(zoneData)
    if HHIsAllowedProcessingZone and not HHIsAllowedProcessingZone(zoneData) then return end
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to spawn processing zone: " .. zoneData.name)
    print("^2[Hallowed Hills Client]^7 DEBUG: Zone data: " .. json.encode(zoneData))
    ensureProcessingIplLoaded(zoneData)

    local worldDoorCoords = normalizeCoords(zoneData.coords)
    local interactionCoords = getZoneInteractionCoords(zoneData)
    if #interactionCoords == 0 then
        print("^1[Hallowed Hills Client]^7 DEBUG: Invalid interaction coords for processing zone: " .. tostring(zoneData.name))
        return
    end
    zoneData.coords = interactionCoords[1]
    ProcessingZoneCache[zoneData.name] = zoneData
    registerProcessDoorMarker(zoneData, worldDoorCoords)

    local zoneBucket = getProcessingZoneBucket(zoneData)
    if zoneBucket and not usesCoordinateProcessingTarget(zoneData.processType) then
        local zoneKeyPrefix = "hh_process_" .. zoneData.name
        local markerCount = registerMarkerZonePoints("processing", zoneData, zoneKeyPrefix, interactionCoords)

        if zoneBucket == getCurrentProcessBucket() then
            refreshBucketScopedProcessingProps()
        end
        createdPolyzones[zoneData.name] = true
        receivedInitialZones = true
        print("^2[Hallowed Hills Client]^7 DEBUG: Processing marker zone registered (bucket scoped): " .. zoneData.name .. " (bucket " .. zoneBucket .. ", points " .. tostring(markerCount) .. ")")
        return
    end

    destroySpawnedProcessingEntity(zoneData.name)
    local zoneKeyPrefix = "hh_process_" .. zoneData.name
    local createdCount = registerMarkerZonePoints("processing", zoneData, zoneKeyPrefix, interactionCoords)

    if createdCount > 0 then
        receivedInitialZones = true
        print("^2[Hallowed Hills Client]^7 DEBUG: Successfully spawned processing marker zone: " .. zoneData.name .. " (" .. createdCount .. " points)")
    else
        print("^1[Hallowed Hills Client]^7 DEBUG: No marker points created for processing zone: " .. zoneData.name)
    end

    createdPolyzones[zoneData.name] = true
    print("^2[Hallowed Hills Client]^7 DEBUG: Marker mode active for processing zone: " .. zoneData.name)
end)

-- Spawn Growing Zone Event
RegisterNetEvent('hh:spawnGrowingZone')
AddEventHandler('hh:spawnGrowingZone', function(zoneData)
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to spawn growing zone: " .. zoneData.name)
    
    -- Growing zones would be set up here when implemented
    print("^2[Hallowed Hills Client]^7 DEBUG: Growing zone setup not yet implemented: " .. zoneData.name)
    
    -- For now, just mark it as created to prevent errors
createdTargets["hh_grow_" .. zoneData.name] = true
activeZoneStatus.growing["hh_grow_" .. zoneData.name] = true
createdPolyzones["hh_grow_" .. zoneData.name] = true

end)

-- Despawn Gathering Zone Event
RegisterNetEvent('hh:despawnGatheringZone')
AddEventHandler('hh:despawnGatheringZone', function(zoneName)
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to despawn gathering zone: " .. zoneName)

    removeTargetZonesByPrefix("hh_gather_" .. zoneName, ZoneRegistry.gathering, activeZoneStatus.gathering)
    print("^2[Hallowed Hills Client]^7 DEBUG: Successfully despawned gathering zone: " .. zoneName)

    createdPolyzones[zoneName] = false
end)

-- Despawn Processing Zone Event
RegisterNetEvent('hh:despawnProcessingZone')
AddEventHandler('hh:despawnProcessingZone', function(zoneName)
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to despawn processing zone: " .. zoneName)
    ProcessingZoneCache[zoneName] = nil
    destroySpawnedProcessingEntity(zoneName)

    removeTargetZonesByPrefix("hh_process_" .. zoneName, ZoneRegistry.processing, activeZoneStatus.processing)
    removeTargetZonesByPrefix("hh_processdoor_" .. zoneName, ZoneRegistry.processDoors, activeZoneStatus.processDoors)
    print("^2[Hallowed Hills Client]^7 DEBUG: Successfully despawned processing zone: " .. zoneName)

    createdPolyzones[zoneName] = false
    refreshBucketScopedProcessingProps()
end)

-- Despawn Growing Zone Event
RegisterNetEvent('hh:despawnGrowingZone')
AddEventHandler('hh:despawnGrowingZone', function(zoneName)
    print("^2[Hallowed Hills Client]^7 DEBUG: Server requested to despawn growing zone: " .. zoneName)
    
    -- Remove qb-target
    if exports['qb-target'] then
        exports['qb-target']:RemoveZone("hh_grow_" .. zoneName)
        createdTargets["hh_grow_" .. zoneName] = nil
activeZoneStatus.growing["hh_grow_" .. zoneName] = nil

        print("^2[Hallowed Hills Client]^7 DEBUG: Successfully despawned growing zone: " .. zoneName)
    else
        print("^1[Hallowed Hills Client]^7 DEBUG: qb-target not available, cannot despawn growing zone: " .. zoneName)
    end
    
    -- Remove polyzone (handled automatically by polyzone system)
    createdPolyzones[zoneName] = false
end)

-- Debug command to check qb-target status
RegisterCommand('debug_qb_target', function(source, args, rawCommand)
    print("^2[Hallowed Hills Client]^7 DEBUG: Checking qb-target status...")
    if exports['qb-target'] then
        print("^2[Hallowed Hills Client]^7 DEBUG: qb-target is available")
        
        -- Get player coordinates for test zone
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        
        -- Test creating a simple test zone at player location (without debugPoly)
        print("^2[Hallowed Hills Client]^7 DEBUG: Creating test zone at player location: " .. json.encode(playerCoords))
        exports['qb-target']:AddBoxZone(
            "test_zone",
            playerCoords,
            2.0,
            2.0,
            {
                name = "test_zone",
                heading = 0,
                debugPoly = false, -- Disable debugPoly to prevent raycast errors
                minZ = playerCoords.z - 1.0,
                maxZ = playerCoords.z + 1.0
            },
            {
                options = {
                    {
                        type = "client",
                        event = "test:event",
                        icon = "fas fa-question",
                        label = "Test Button"
                    }
                },
                distance = 2.5
            }
        )
        print("^2[Hallowed Hills Client]^7 DEBUG: Test zone created at player location (no debugPoly)")
    else
        print("^1[Hallowed Hills Client]^7 DEBUG: qb-target is NOT available")
    end
end, false)

-- Debug command to test qb-target interaction
RegisterCommand('debug_test_interaction', function(source, args, rawCommand)
    print("^2[Hallowed Hills Client]^7 DEBUG: Testing qb-target interaction...")
    
    -- Get player coordinates for test zone
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    
    -- Register test zones in the registry so the handlers can find them
    ZoneRegistry.gathering["test_zone"] = {
        name = "test_zone",
        resource = "debug",
        coords = playerCoords
    }
    
    ZoneRegistry.processing["test_zone"] = {
        name = "test_zone",
        processType = "debug",
        coords = playerCoords
    }
    
    -- Test the event handler
    TriggerEvent('hh:gather', { zone = "test_zone" })
    TriggerEvent('hh:process', { zone = "test_zone" })
    
    print("^2[Hallowed Hills Client]^7 DEBUG: Test events triggered")
end, false)

-- Debug command to check zone status
RegisterCommand('debug_check_zones', function(source, args, rawCommand)
    print("^2[Hallowed Hills Client]^7 DEBUG: Checking zone status via command")
    TriggerServerEvent('check_zones')
end, false)

-- Debug command to check player proximity
RegisterCommand('debug_check_proximity', function(source, args, rawCommand)
    local targetPlayerId = tonumber(args[1]) or source
    print("^2[Hallowed Hills Client]^7 DEBUG: Checking proximity for player " .. targetPlayerId .. " via command")
    TriggerServerEvent('debug_proximity', targetPlayerId)
end, false)

local function findNearestZoneInteraction(zoneType, playerCoords, maxDrawDistance, filterFn)
    local registry = ZoneRegistry[zoneType]
    local status = activeZoneStatus[zoneType]
    if type(registry) ~= "table" or type(status) ~= "table" then
        return nil, nil, nil
    end

    local closestKey, closestZone, closestDistance
    local maxDist = tonumber(maxDrawDistance) or 20.0

    for zoneKey, zoneData in pairs(registry) do
        if status[zoneKey] then
            if filterFn and not filterFn(zoneData) then
                goto continue_zone_scan
            end
            local point = normalizeCoords(zoneData.coords)
            if point then
                local zoneRadius = math.max(1.25, tonumber(zoneData.radius) or 2.0)
                local drawDistance = math.max(maxDist, zoneRadius + 2.0)
                local dist = #(playerCoords - point)
                if dist <= drawDistance and (not closestDistance or dist < closestDistance) then
                    closestDistance = dist
                    closestZone = zoneData
                    closestKey = zoneKey
                end
            end
        end
        ::continue_zone_scan::
    end

    return closestKey, closestZone, closestDistance
end

Citizen.CreateThread(function()
    local useCooldownUntil = 0

    while true do
        local waitMs = 500
        local ped = PlayerPedId()
        local playerCoords = GetEntityCoords(ped)

        local gatherKey, gatherZone, gatherDist = findNearestZoneInteraction("gathering", playerCoords, 18.0)
        local processKey, processZone, processDist = findNearestZoneInteraction("processing", playerCoords, 18.0, function(zone)
            return canAccessProcessingZone(zone)
        end)
        if not processZone then
            processKey, processZone, processDist = findNearestZoneInteraction("processing", playerCoords, 18.0)
        end
        local doorKey, doorZone, doorDist = findNearestZoneInteraction("processDoors", playerCoords, 24.0)

        local chosenType, chosenKey, chosenZone, chosenDist
        local candidates = {}
        if gatherZone then
            candidates[#candidates + 1] = { kind = "gathering", key = gatherKey, zone = gatherZone, dist = gatherDist }
        end
        if processZone then
            candidates[#candidates + 1] = { kind = "processing", key = processKey, zone = processZone, dist = processDist }
        end
        if doorZone then
            candidates[#candidates + 1] = { kind = "processDoors", key = doorKey, zone = doorZone, dist = doorDist }
        end

        local interactionPriority = {
            processDoors = 1,
            gathering = 2,
            processing = 3
        }

        for _, candidate in ipairs(candidates) do
            if not chosenDist then
                chosenType, chosenKey, chosenZone, chosenDist = candidate.kind, candidate.key, candidate.zone, candidate.dist
            else
                local betterDistance = candidate.dist < (chosenDist - 0.01)
                local sameDistance = math.abs(candidate.dist - chosenDist) <= 0.01
                local betterPriority = sameDistance and ((interactionPriority[candidate.kind] or 99) < (interactionPriority[chosenType] or 99))

                if betterDistance or betterPriority then
                    chosenType, chosenKey, chosenZone, chosenDist = candidate.kind, candidate.key, candidate.zone, candidate.dist
                end
            end
        end

        if chosenZone and chosenKey and chosenDist then
            waitMs = 0

            local point = normalizeCoords(chosenZone.coords)
            local zoneRadius = math.max(1.25, tonumber(chosenZone.radius) or 2.0)
            local markerScale = math.min(2.0, math.max(0.8, zoneRadius * 0.35))
            local canUse = chosenDist <= zoneRadius
            local markerR, markerG, markerB = 50, 200, 120
            local prompt = "Press ~INPUT_CONTEXT~ to interact"

            if chosenType == "gathering" then
                if chosenZone.requirePlanting == true then
                    prompt = "Press ~INPUT_CONTEXT~ to plant / harvest"
                    markerR, markerG, markerB = 120, 220, 120
                else
                    prompt = ("Press ~INPUT_CONTEXT~ to gather %s"):format(tostring(chosenZone.resource or "resource"))
                    markerR, markerG, markerB = 90, 180, 255
                end
            elseif chosenType == "processing" then
                prompt = ("Press ~INPUT_CONTEXT~ to process %s"):format(tostring(chosenZone.displayName or chosenZone.processLabel or chosenZone.processType or "items"))
                markerR, markerG, markerB = 255, 170, 80
                if not canAccessProcessingZone(chosenZone) then
                    canUse = false
                    prompt = "Wrong instance for this processing station"
                end
            elseif chosenType == "processDoors" then
                prompt = ("Press ~INPUT_CONTEXT~ to enter %s"):format(tostring(chosenZone.label or chosenZone.processType or "Processing Lab"))
                markerR, markerG, markerB = 80, 210, 255
            end

            DrawMarker(1, point.x, point.y, point.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, markerScale, markerScale, 0.8, markerR, markerG, markerB, 175, false, false, 2, false, nil, nil, false)

            if canUse then
                BeginTextCommandDisplayHelp("STRING")
                AddTextComponentSubstringPlayerName(prompt)
                EndTextCommandDisplayHelp(0, false, true, -1)
                if IsControlJustReleased(0, 38) and GetGameTimer() >= useCooldownUntil then
                    useCooldownUntil = GetGameTimer() + 700
                    if chosenType == "gathering" then
                        TriggerEvent('hh:gather', { zone = chosenKey })
                    elseif chosenType == "processDoors" then
                        TriggerEvent('hh:enterProcessInterior', { processType = chosenZone.processType })
                    else
                        TriggerEvent('hh:process', { zone = chosenKey })
                    end
                end
            end
        end

        Wait(waitMs)
    end
end)

-- Commands
RegisterCommand('gang', function(source, args, rawCommand)
    -- Open gang management UI
    openGangUI()
end, false)

RegisterCommand('hideout', function(source, args, rawCommand)
    -- Open hideout management UI
    openHideoutUI()
end, false)

RegisterCommand('upgrade', function(source, args, rawCommand)
    -- Open upgrade shop UI
    openUpgradeUI()
end, false)

RegisterCommand('seedshop', function(source, args, rawCommand)
    -- Open seed shop UI
    openSeedShopUI()
end, false)

RegisterCommand('gather', function(source, args, rawCommand)
    -- Open resource gathering UI
    openGatherUI()
end, false)

RegisterCommand('process', function(source, args, rawCommand)
    -- Open processing UI
    openProcessingUI()
end, false)

RegisterCommand('grow', function(source, args, rawCommand)
    -- Open growing UI
    openGrowingUI()
end, false)

RegisterCommand('talents', function(source, args, rawCommand)
    -- Open talent tree UI
    openTalentTreeUI()
end, false)

local function formatQuestMoney(amount)
    local n = math.floor(tonumber(amount) or 0)
    local sign = n < 0 and "-" or ""
    n = math.abs(n)
    local s = tostring(n)
    while true do
        local replaced, count = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
        s = replaced
        if count == 0 then break end
    end
    return sign .. s
end

local function toQuestList(snapshot, period)
    if type(snapshot) ~= "table" or type(snapshot.quests) ~= "table" then
        return {}
    end
    local list = snapshot.quests[period]
    if type(list) ~= "table" then
        return {}
    end
    return list
end

local function openStandaloneQuestMenu(snapshot)
    if GetResourceState('qb-menu') ~= 'started' then
        QBCore.Functions.Notify('Quest menu requires qb-menu.', 'error')
        return
    end

    local progression = type(snapshot) == "table" and type(snapshot.progression) == "table" and snapshot.progression or {}
    local level = tonumber(progression.level) or 1
    local xp = tonumber(progression.xp) or 0
    local xpNext = tonumber(progression.xpNext) or 100
    local points = tonumber(progression.points) or 0

    local menu = {
        { header = "Quest Board", isMenuHeader = true },
        { header = ("Level %d | XP %d/%d | Points %d"):format(level, xp, xpNext, points), isMenuHeader = true },
    }

    local periods = {
        { key = "daily", label = "Daily Quests" },
        { key = "weekly", label = "Weekly Quests" },
        { key = "monthly", label = "Monthly Quests" }
    }

    for _, period in ipairs(periods) do
        menu[#menu + 1] = { header = period.label, isMenuHeader = true }
        local quests = toQuestList(snapshot, period.key)
        if #quests == 0 then
            menu[#menu + 1] = {
                header = "No quests assigned",
                txt = "Check back after quest rotation.",
                disabled = true
            }
        else
            for _, quest in ipairs(quests) do
                local label = tostring(quest.label or quest.id or "Quest")
                local target = math.max(1, math.floor(tonumber(quest.target) or 1))
                local progress = math.max(0, math.floor(tonumber(quest.progress) or 0))
                local percent = math.min(100, math.floor((progress / target) * 100))
                local rewardXp = math.max(0, math.floor(tonumber(quest.xpReward) or tonumber(quest.xp) or 0))
                local rewardMoney = math.max(0, math.floor(tonumber(quest.moneyReward) or tonumber(quest.money) or 0))
                local completed = quest.completed == true and " | Completed" or ""

                menu[#menu + 1] = {
                    header = ("%s [%d/%d - %d%%%s]"):format(label, progress, target, percent, completed),
                    txt = ("Rewards: +%d XP, $%s"):format(rewardXp, formatQuestMoney(rewardMoney)),
                    disabled = true
                }
            end
        end
    end

    menu[#menu + 1] = {
        header = "Close",
        params = { event = "qb-menu:closeMenu" }
    }

    exports['qb-menu']:openMenu(menu)
end

local function requestAndOpenStandaloneQuestMenu()
    if not (QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback) then
        return
    end

    QBCore.Functions.TriggerCallback('hh_quests:server:getSnapshot', function(snapshot)
        QuestSnapshotCache = snapshot or { quests = { daily = {}, weekly = {}, monthly = {} }, progression = {} }
        openStandaloneQuestMenu(QuestSnapshotCache)
    end)
end

RegisterNetEvent('hh_quests:client:open', function()
    requestAndOpenStandaloneQuestMenu()
end)

RegisterNetEvent('hh_quests:client:receiveSnapshot', function(snapshot)
    QuestSnapshotCache = snapshot or { quests = { daily = {}, weekly = {}, monthly = {} }, progression = {} }
    openStandaloneQuestMenu(QuestSnapshotCache)
end)

RegisterCommand('questsmenu', function()
    requestAndOpenStandaloneQuestMenu()
end, false)

RegisterCommand('+hh_openquests_menu', function()
    requestAndOpenStandaloneQuestMenu()
end, false)

RegisterCommand('-hh_openquests_menu', function()
end, false)

RegisterKeyMapping('+hh_openquests_menu', 'Open Quest Board', 'keyboard', 'F11')

-- UI Functions
function openGangUI()
    -- Create gang management UI
    -- This would use your preferred UI framework (e.g., NUI, ESX UI, etc.)
end

function openHideoutUI()
    -- Create hideout management UI
end

function openUpgradeUI()
    -- Create upgrade shop UI
    -- Display available upgrades based on gang level and points
end

function openSeedShopUI()
    -- Create seed shop UI
    -- Display available seeds, fertilizer, and water
end

function openGatherUI()
    -- Create resource gathering UI
    -- Display available gathering zones and requirements
end

function openProcessingUI()
    -- Create processing UI
    -- Display available processing options
end

function openGrowingUI()
    -- Create growing UI
    -- Display plant status and actions
end

function openTalentTreeUI()
    -- Open the existing HH_talenttree UI
    TriggerServerEvent('hd_talenttree:requestData')
end

-- Talent Tree Integration Functions
-- These functions integrate with the HH_talenttree resource for skill progression
-- Client-side functions that request server-side talent checks

local TalentCache = {}

RegisterNetEvent("hh:talentResult", function(key, value)
    TalentCache[key] = value
end)

local function RequestTalentCheck(key, payload)
    TalentCache[key] = nil
    TriggerServerEvent("hh:checkTalent", key, payload)

    local timeout = GetGameTimer() + 3000
    while TalentCache[key] == nil and GetGameTimer() < timeout do
        Wait(0)
    end

    return TalentCache[key] == true
end

-- Check if player has required talent level
-- @param talentTree The talent tree name (e.g., "civilian", "global", "illegal")
-- @param talentId The talent ID to check
-- @param requiredLevel The minimum level required (default: 1)
-- @return boolean Whether player meets requirements
function hasPlayerTalent(talentTree, talentId, requiredLevel)
    return RequestTalentCheck("talent:"..talentTree..":"..talentId, {
        type = "talent",
        tree = talentTree,
        id = talentId,
        level = requiredLevel or 1
    })
end

function hasPlayerFeatureAccess(featureType)
    return RequestTalentCheck("feature:"..featureType, {
        type = "feature",
        feature = featureType
    })
end

function hasRequiredTalent(talentType)
    return RequestTalentCheck("required:"..talentType, {
        type = "required",
        talent = talentType
    })
end

function addPlayerTalentXP(talentTree, amount, source)
    -- This function is client-side but needs server-side execution
    -- For now, we'll trigger a server event to handle XP addition
    TriggerServerEvent("hh:addTalentXP", talentTree, amount)
    return true -- Assume success for client-side logic
end

-- Plant Growth Simulation
Citizen.CreateThread(function()
    while true do
        Wait(10000) -- Check every 10 seconds
        
        if GangData.plants then
            for plantType, plantData in pairs(GangData.plants) do
                if plantData.amount > 0 then
                    -- Decrease water
                    plantData.water = plantData.water - Config.Processing.weed.waterDecreaseRate
                    
                    -- Check for water decrease bonus
                    if GangData.upgrades and GangData.upgrades.weed_water_1 then
                        plantData.water = plantData.water + Config.Processing.weed.waterDecreaseRateUpgradeBonus
                    end
                    if GangData.upgrades and GangData.upgrades.weed_water_2 then
                        plantData.water = plantData.water + Config.Processing.weed.waterDecreaseRateUpgradeBonus
                    end
                    
                    -- Decrease growth if water is too low
                    if plantData.water < Config.Processing.weed.yieldDecreaseFromWaterBelowAmount then
                        plantData.growth = plantData.growth - 1
                    end
                    
                    -- Increase growth if water is sufficient
                    if plantData.water >= Config.Processing.weed.yieldIncreaseAtWaterPercent then
                        plantData.growth = plantData.growth + 1
                    end
                    
                    -- Check if ready for harvest
                    if plantData.growth >= 100 then
                        plantData.ready = true
                    end
                    
                    -- Check for light break
                    if math.random(1, 100) <= Config.Processing.weed.lightBreakChance then
                        -- Light broke
                        plantData.growth = plantData.growth - 10
                    end
                end
            end
            
            -- Update server with plant data
            TriggerServerEvent('gc_gangs:updatePlants', GangData.plants)
        end
    end
end)

-- Export functions for other scripts
exports('getGangData', function()
    return GangData
end)

exports('hasUpgrade', function(upgradeName)
    return GangData.upgrades and GangData.upgrades[upgradeName] or false
end)

exports('getPlantStatus', function(plantType)
    return GangData.plants and GangData.plants[plantType] or nil
end)

-- Blueprint integration is loaded via fxmanifest client_scripts.

-- Public processing interior instance testing (manual teleport + enter/exit)
ProcessInteriorTestEnabled = isLegacyProcessInteriorModeEnabled()
local ProcessInteriorManualMarkersEnabled = ProcessInteriorTestEnabled and (Config and Config.ProcessInteriorTesting and Config.ProcessInteriorTesting.ManualMarkers) == true

local function GetProcessInteriorTests()
    if not Config or type(Config.ProcessInteriorTesting) ~= "table" then
        return {}
    end
    if type(Config.ProcessInteriorTesting.Types) ~= "table" then
        return {}
    end
    return Config.ProcessInteriorTesting.Types
end

local function ShowHelpText(msg)
    BeginTextCommandDisplayHelp("STRING")
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function getInteriorExitPoints(data)
    local points = {}

    local function pushPoint(point)
        local pointType = type(point)
        if (pointType == "table" or pointType == "vector3" or pointType == "vector4") and point.x and point.y and point.z then
            points[#points + 1] = point
        end
    end

    if data and type(data.insideExits) == "table" then
        for _, point in ipairs(data.insideExits) do
            pushPoint(point)
        end
    end

    if data and data.insideExit then
        pushPoint(data.insideExit)
    end

    if #points == 0 and data and data.inside then
        pushPoint(data.inside)
    end

    return points
end

local function getNearestInteriorExitPoint(playerCoords, data)
    local nearestPoint, nearestDistance = nil, nil
    for _, point in ipairs(getInteriorExitPoints(data)) do
        local distance = #(playerCoords - vector3(point.x, point.y, point.z))
        if not nearestDistance or distance < nearestDistance then
            nearestDistance = distance
            nearestPoint = point
        end
    end
    return nearestPoint, nearestDistance
end

RegisterCommand('hhprocesstest', function(_, args)
    if not isLegacyProcessInteriorModeEnabled() then
        QBCore.Functions.Notify("Legacy process interior markers are disabled. Set Config.ProcessInteriorTesting.LegacyMode = true to use hhprocesstest.", "error")
        return
    end

    local mode = tostring(args[1] or ""):lower()
    if mode == "off" then
        ProcessInteriorTestEnabled = false
        ProcessInteriorManualMarkersEnabled = false
        clearProcessDoorZones()
        QBCore.Functions.Notify("Process interior test disabled.", "primary")
        return
    end
    if mode == "on" or mode == "" then
        ProcessInteriorTestEnabled = true
        ProcessInteriorManualMarkersEnabled = true
        registerProcessDoorZones()
        QBCore.Functions.Notify("Process interior test enabled. Use door targets or press E at a marker.", "success")
        return
    end
    if mode == "list" then
        local tests = GetProcessInteriorTests()
        local count = 0
        for key, data in pairs(tests) do
            if data and data.entry then
                print(("[hhprocesstest] %s entry: /tp %.2f %.2f %.2f"):format(
                    key,
                    data.entry.x, data.entry.y, data.entry.z
                ))
                count = count + 1
            end
        end
        if count == 0 then
            QBCore.Functions.Notify("No process test entries configured in Config.ProcessInteriorTesting.Types", "error")
            return
        end
        QBCore.Functions.Notify("Process test entries printed to F8 console.", "primary")
        return
    end
end, false)

Citizen.CreateThread(function()
    while true do
        local waitMs = 750

        if isLegacyProcessInteriorModeEnabled() and ProcessInteriorTestEnabled and ProcessInteriorManualMarkersEnabled then
            local ped = PlayerPedId()
            local pcoords = GetEntityCoords(ped)
            local tests = GetProcessInteriorTests()

            if ActiveProcessInterior then
                local data = tests[ActiveProcessInterior]
                if data and data.entry and data.inside then
                    local exitPoint, d = getNearestInteriorExitPoint(pcoords, data)
                    if exitPoint and d and d < 8.0 then
                        waitMs = 0
                        DrawMarker(1, exitPoint.x, exitPoint.y, exitPoint.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.8, 255, 50, 50, 180, false, false, 2, false, nil, nil, false)
                        if d < 2.0 then
                            ShowHelpText("Press ~INPUT_CONTEXT~ to exit test interior")
                            if IsControlJustReleased(0, 38) then
                                DoScreenFadeOut(250)
                                while not IsScreenFadedOut() do Wait(0) end
                                SetEntityCoords(ped, data.entry.x, data.entry.y, data.entry.z, false, false, false, true)
                                SetEntityHeading(ped, data.entry.w)
                                TriggerServerEvent('hh:processInstanceReset')
                                ActiveProcessInterior = nil
                                Wait(100)
                                DoScreenFadeIn(250)
                            end
                        end
                    end
                else
                    ActiveProcessInterior = nil
                end
            else
                for key, data in pairs(tests) do
                    if data and data.entry and data.inside then
                        local d = #(pcoords - vector3(data.entry.x, data.entry.y, data.entry.z))
                        if d < 8.0 then
                            waitMs = 0
                            DrawMarker(1, data.entry.x, data.entry.y, data.entry.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 0.8, 50, 200, 255, 180, false, false, 2, false, nil, nil, false)
                            if d < 2.0 then
                                ShowHelpText(("Press ~INPUT_CONTEXT~ to enter %s"):format(data.label or key))
                                if IsControlJustReleased(0, 38) then
                                    enterProcessInterior(key)
                                end
                            end
                            break
                        end
                    end
                end
            end
        end

        Wait(waitMs)
    end
end)
