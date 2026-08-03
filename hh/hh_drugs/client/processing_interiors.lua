-- Hallowed Hills Processing Interior Zones
-- Client-side qb-target zone creation for processing plant entry/exit points

local MOD = "processing_interiors"
local interiorZonesCreated = false
local entryZones = {}
local entryMarkers = {}
local exitZones = {} -- Stores arrays of zone names per processType
local exitMarkers = {}
-- HH v14: persistent weed-lab recovery exit markers.
-- They are deliberately independent of the tracked routing bucket/statebag.
-- A stale statebag was the v13 failure: a player physically trapped in bucket 0
-- could still carry hhProcessBucket=9308 client-side, hiding the only exit.
local bucketZeroEmergencyExitMarkers = {}
local findProcessingZoneByType

local SIMPLE_WEED_LAB_TYPES = {
    marijuana = true,
    weed_mix = true,
    weed_brick = true,
    weed_wax = true,
    weed_roll = true,
    weed_joint = true
}

-- Helper function to create a unique zone name
local function getEntryZoneName(processType)
    return "hh_process_entry_" .. tostring(processType)
end

local function getExitZoneName(processType, index)
    return "hh_process_exit_" .. tostring(processType) .. "_" .. tostring(index)
end

-- Helper to extract vector3 from vector4
local function toVector3(coords)
    if not coords then return nil end
    if type(coords) == "vector3" then
        return coords
    end
    if type(coords) == "vector4" then
        return vector3(coords.x, coords.y, coords.z)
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

-- Get all exit points from interior data
local function getInteriorExitPoints(interiorData)
    local points = {}

    if not interiorData then return points end

    -- Add all points from insideExits array
    if type(interiorData.insideExits) == "table" then
        for _, point in ipairs(interiorData.insideExits) do
            local pointType = type(point)
            if (pointType == "vector3" or pointType == "vector4" or pointType == "table") and point.x and point.y and point.z then
                points[#points + 1] = point
            end
        end
    end

    -- Add insideExit if not already in insideExits
    if interiorData.insideExit then
        local exitPoint = interiorData.insideExit
        local exitType = type(exitPoint)
        if (exitType == "vector3" or exitType == "vector4" or exitType == "table") and exitPoint.x and exitPoint.y and exitPoint.z then
            local alreadyAdded = false
            for _, existing in ipairs(points) do
                if existing.x == exitPoint.x and existing.y == exitPoint.y and existing.z == exitPoint.z then
                    alreadyAdded = true
                    break
                end
            end
            if not alreadyAdded then
                points[#points + 1] = exitPoint
            end
        end
    end

    return points
end

-- Types that should NOT have their own entry zone (they are interact zones inside main interiors)
-- These have entry = nil in config and share buckets with their parent processor
local INTERACT_ONLY_TYPES = {
    ["heroine_brick"] = true,    -- Inside heroin interior (bucket 9301)
    ["coke_brick"] = true,       -- Inside cocaine interior (bucket 9306)
    ["crack_brick"] = true,      -- Inside crack interior (bucket 9327)
    ["fentanyl_brick"] = true,   -- Inside fentanyl interior (bucket 9331)
    ["weed_mix"] = true,         -- Inside marijuana interior (bucket 9308)
    ["weed_brick"] = true,       -- Inside marijuana interior (bucket 9308)
    ["xtc"] = true,              -- Inside LSD interior (bucket 9303)
}

-- Create entry zones for all processing types
local function createProcessingEntryZones()
    if interiorZonesCreated then 
        print(("[HH][%s] Zones already created, skipping"):format(MOD))
        return 
    end
    
    -- Wait until Config is fully loaded
    local waitCount = 0
    while not Config or not Config.ProcessInteriorTesting or not Config.ProcessInteriorTesting.Types do
        Wait(100)
        waitCount = waitCount + 1
        if waitCount > 50 then
            print(("[HH][%s] Timeout waiting for Config, aborting zone creation"):format(MOD))
            return
        end
    end
    
    if not Config.ProcessInteriorTesting.Enabled then
        print(("[HH][%s] ProcessInteriorTesting is disabled"):format(MOD))
        return
    end
    
    local types = Config.ProcessInteriorTesting.Types
    if not types or next(types) == nil then
        print(("[HH][%s] No processing interior types configured"):format(MOD))
        return
    end
    
    local zoneCount = 0
    entryMarkers = {}
    local useEntryQbTarget = false
    
    for processType, data in pairs(types) do
        -- Skip interact-only types (brick press, mixing, etc.) - they don't have their own interiors
        if INTERACT_ONLY_TYPES[processType] then
            print(("[HH][%s] Skipping entry zone for %s (interact-only type)"):format(MOD, processType))
        elseif data and data.entry then
            local zoneName = getEntryZoneName(processType)
            
            -- Remove existing zone if any
            if GetResourceState('qb-target') == "started" then
                exports['qb-target']:RemoveZone(zoneName)
            end
            
            local entryCoords = data.entry
            local point = toVector3(entryCoords)
            
            if point then
                local heading = 0
                if type(entryCoords) == "vector4" then
                    heading = entryCoords.w or 0
                elseif type(entryCoords) == "table" then
                    heading = entryCoords.w or entryCoords[4] or 0
                end
                
                entryMarkers[processType] = {
                    processType = processType,
                    label = data.label or ("Enter " .. processType .. " Facility"),
                    coords = point,
                    radius = 2.5
                }
                zoneCount = zoneCount + 1

                if useEntryQbTarget and GetResourceState('qb-target') == "started" then
                    local success, err = pcall(function()
                        exports['qb-target']:AddBoxZone(
                            zoneName,
                            point,
                            2.0, 2.0,
                            {
                                name = zoneName,
                                heading = heading,
                                debugPoly = Config.DebugZones or false,
                                minZ = point.z - 1.5,
                                maxZ = point.z + 2.5
                            },
                            {
                                options = {
                                    {
                                        type = "client",
                                        event = "hh_processing:enterInterior",
                                        icon = "fas fa-door-open",
                                        label = data.label or ("Enter " .. processType .. " Facility"),
                                        processType = processType,
                                        key = 38
                                    }
                                },
                                distance = 3.0
                            }
                        )
                    end)

                    if success then
                        entryZones[processType] = zoneName
                        print(("[HH][%s] Created entry zone (qb-target) for %s at %s (heading %.1f)"):format(MOD, processType, tostring(point), heading))
                    else
                        print(("[HH][%s] FAILED to create entry zone for %s: %s"):format(MOD, processType, tostring(err)))
                    end
                else
                    entryZones[processType] = nil
                    print(("[HH][%s] Created entry marker for %s at %s (heading %.1f)"):format(MOD, processType, tostring(point), heading))
                end
            else
                print(("[HH][%s] Could not parse entry coords for %s"):format(MOD, processType))
            end
        end
    end
    
    interiorZonesCreated = true
    print(("[HH][%s] Created %d processing entry markers"):format(MOD, zoneCount))
end

-- Create exit zones inside interior (called when player enters)
local function createInteriorExitZones(processType, interiorData)
    if not interiorData then return end
    
    local exitPoints = getInteriorExitPoints(interiorData)
    if #exitPoints == 0 then
        print(("[HH][%s] No exit points found for %s"):format(MOD, processType))
        return
    end
    
    -- Remove existing exit zones for this processType
    if exitZones[processType] then
        for _, zoneName in ipairs(exitZones[processType]) do
            if GetResourceState('qb-target') == "started" then
                exports['qb-target']:RemoveZone(zoneName)
            end
        end
    end
    exitZones[processType] = {}
    exitMarkers[processType] = {}
    local useExitQbTarget = false
    
    local createdCount = 0
    for index, exitCoords in ipairs(exitPoints) do
        local zoneName = getExitZoneName(processType, index)
        
        -- Remove existing zone if any
        if GetResourceState('qb-target') == "started" then
            exports['qb-target']:RemoveZone(zoneName)
        end
        
        local point = toVector3(exitCoords)
        if point then
            local heading = 0
            if type(exitCoords) == "vector4" then
                heading = exitCoords.w or 0
            elseif type(exitCoords) == "table" then
                heading = exitCoords.w or exitCoords[4] or 0
            end
            
            table.insert(exitMarkers[processType], {
                processType = processType,
                exitIndex = index,
                label = "Exit Facility",
                coords = point,
                radius = 2.5
            })
            createdCount = createdCount + 1

            if useExitQbTarget and GetResourceState('qb-target') == "started" then
                local success, err = pcall(function()
                    exports['qb-target']:AddBoxZone(
                        zoneName,
                        point,
                        2.0, 2.0,
                        {
                            name = zoneName,
                            heading = heading,
                            debugPoly = Config.DebugZones or false,
                            minZ = point.z - 1.5,
                            maxZ = point.z + 2.5
                        },
                        {
                            options = {
                                {
                                    type = "client",
                                    event = "hh_processing:exitInterior",
                                    icon = "fas fa-sign-out-alt",
                                    label = "Exit Facility",
                                    processType = processType,
                                    exitIndex = index,
                                    key = 38
                                }
                            },
                            distance = 3.0
                        }
                    )
                end)

                if success then
                    table.insert(exitZones[processType], zoneName)
                    print(("[HH][%s] Created exit zone %d (qb-target) for %s at %s (heading %.1f)"):format(MOD, index, processType, tostring(point), heading))
                else
                    print(("[HH][%s] FAILED to create exit zone %d for %s: %s"):format(MOD, index, processType, tostring(err)))
                end
            else
                print(("[HH][%s] Created exit marker %d for %s at %s (heading %.1f)"):format(MOD, index, processType, tostring(point), heading))
            end
        end
    end
    
    print(("[HH][%s] Created %d exit markers for %s"):format(MOD, createdCount, processType))
end

-- HH v14: build a permanent weed-lab recovery exit marker.
-- Normal exitMarkers only exist after a clean enter event. This recovery marker
-- is always eligible while a player is physically at the lab exit, regardless
-- of a stale/missing client routing-bucket statebag.
local function createBucketZeroWeedLabEmergencyExitMarkers()
    bucketZeroEmergencyExitMarkers = {}

    local interiorData = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types.marijuana

    if not interiorData then
        print(("[HH][%s] Weed lab bucket-0 emergency exit skipped: marijuana interior config not found"):format(MOD))
        return
    end

    local exitPoints = getInteriorExitPoints(interiorData)
    for index, exitCoords in ipairs(exitPoints) do
        local point = toVector3(exitCoords)
        if point then
            bucketZeroEmergencyExitMarkers[#bucketZeroEmergencyExitMarkers + 1] = {
                processType = 'marijuana',
                exitIndex = index,
                label = 'Exit Weed Lab',
                coords = point,
                radius = 2.5,
                emergencyBucketZeroOnly = true
            }
        end
    end

    print(("[HH][%s] Created %d always-available recovery exit marker(s) for the weed lab"):format(MOD, #bucketZeroEmergencyExitMarkers))
end

local function getTrackedProcessBucket()
    return tonumber(LocalPlayer and LocalPlayer.state and LocalPlayer.state.hhProcessBucket) or 0
end

-- Store spawned machines for cleanup
local spawnedMachines = {}
-- Store processing zones (for processors without machines)
local processingZones = {}
-- Track which buckets have been initialized to prevent duplicate machines
local initializedBuckets = {}
local recoveryCheckRan = false

local function getInteriorTypeConfig(processType)
    if not Config or not Config.ProcessInteriorTesting or not Config.ProcessInteriorTesting.Types then
        return nil
    end
    return Config.ProcessInteriorTesting.Types[tostring(processType or ""):lower()]
end

local function pushRecoveryCandidate(candidates, scope, key, coords)
    local point = toVector3(coords)
    if not point then
        return
    end
    candidates[#candidates + 1] = {
        scope = scope,
        key = tostring(key or ""):lower(),
        point = point
    }
end

local function buildRecoveryCandidates()
    local candidates = {}

    local types = Config and Config.ProcessInteriorTesting and Config.ProcessInteriorTesting.Types or nil
    if type(types) == "table" then
        for processType, data in pairs(types) do
            pushRecoveryCandidate(candidates, "process", processType, data and data.inside)
            pushRecoveryCandidate(candidates, "process", processType, data and data.insideExit)
            if type(data and data.insideExits) == "table" then
                for _, point in ipairs(data.insideExits) do
                    pushRecoveryCandidate(candidates, "process", processType, point)
                end
            end
        end
    end

    -- Private warehouse shell recovery is owned by hh_private_shells v2.
    -- This resource evacuates drug-processing interiors only.

    return candidates
end

local function findInteriorRecoveryMatch()
    local ped = PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return nil
    end

    local playerCoords = GetEntityCoords(ped)
    local best = nil
    for _, candidate in ipairs(buildRecoveryCandidates()) do
        local dist = #(playerCoords - candidate.point)
        if dist <= 35.0 and (not best or dist < best.dist) then
            best = {
                scope = candidate.scope,
                key = candidate.key,
                dist = dist
            }
        end
    end

    return best
end

local function resolveProcessExteriorForRestart(match)
    if not match or match.scope ~= "process" then
        return nil
    end

    local data = getInteriorTypeConfig(match.key)
    return data and data.entry or nil
end

local function evacuateLocalProcessingInteriorDuringStop()
    local match = findInteriorRecoveryMatch()
    local target = resolveProcessExteriorForRestart(match)
    local point = toVector3(target)
    if not point then
        return false
    end

    local heading = 0.0
    local targetType = type(target)
    if targetType == "vector4" or targetType == "table" then
        heading = tonumber(target.w or target[4]) or 0.0
    end

    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, point.x, point.y, point.z, false, false, false)
    SetEntityHeading(ped, heading)
    return true
end

local function runInteriorRecoveryCheck()
    if recoveryCheckRan then
        return
    end
    recoveryCheckRan = true

    if not LocalPlayer.state.isLoggedIn then
        return
    end

    local waitCount = 0
    while (not Config or not Config.ProcessInteriorTesting or not Config.PrivateOwnedShells) and waitCount < 50 do
        Wait(100)
        waitCount = waitCount + 1
    end

    Wait(1500)
    local match = findInteriorRecoveryMatch()
    if not match then
        return
    end

    TriggerServerEvent('hh:server:recoverFromInterior', match.scope, match.key)
end

local function getBucketForProcess(processType, zoneData)
    local directBucket = zoneData and tonumber(zoneData.bucket or zoneData.instanceBucket) or nil
    if directBucket and directBucket > 0 then
        return math.floor(directBucket)
    end

    local cfg = getInteriorTypeConfig(processType)
    local cfgBucket = cfg and tonumber(cfg.bucket) or nil
    if cfgBucket and cfgBucket > 0 then
        return math.floor(cfgBucket)
    end

    return nil
end

-- Find processors that share the same bucket using processing zone definitions.
-- This keeps machine target options aligned with actual processable zone types.
local function getProcessorsSharingBucket(targetBucket)
    local sharedProcessors = {}
    local seen = {}

    if Config and type(Config.ProcessingZones) == "table" then
        for _, zone in ipairs(Config.ProcessingZones) do
            if type(zone) == "table" then
                local processType = tostring(zone.processType or ""):lower()
                if processType ~= "" and not SIMPLE_WEED_LAB_TYPES[processType] then
                    local zoneBucket = getBucketForProcess(processType, zone)
                    if zoneBucket and zoneBucket == targetBucket and not seen[processType] then
                        local cfg = getInteriorTypeConfig(processType)
                        sharedProcessors[#sharedProcessors + 1] = {
                            processType = processType,
                            data = cfg,
                            label = zone.displayName or zone.name or processType
                        }
                        seen[processType] = true
                    end
                end
            end
        end
    end

    if #sharedProcessors > 0 then
        return sharedProcessors
    end

    if not Config or not Config.ProcessInteriorTesting or not Config.ProcessInteriorTesting.Types then
        return sharedProcessors
    end

    for processType, data in pairs(Config.ProcessInteriorTesting.Types) do
        processType = tostring(processType or ""):lower()
        if data and data.bucket == targetBucket and not SIMPLE_WEED_LAB_TYPES[processType] and not seen[processType] then
            sharedProcessors[#sharedProcessors + 1] = {
                processType = processType,
                data = data,
                label = (data and data.label) or processType
            }
            seen[processType] = true
        end
    end

    return sharedProcessors
end

local function collectMachineDefinitions(interiorCfg)
    local defs = {}
    if type(interiorCfg) ~= "table" then
        return defs
    end

    if type(interiorCfg.machines) == "table" then
        for _, entry in ipairs(interiorCfg.machines) do
            if type(entry) == "table" and entry.model then
                defs[#defs + 1] = {
                    model = entry.model,
                    coords = entry.coords or entry.machineCoords or interiorCfg.inside
                }
            end
        end
    end

    if #defs == 0 and interiorCfg.machineModel then
        defs[1] = {
            model = interiorCfg.machineModel,
            coords = interiorCfg.machineCoords or interiorCfg.inside
        }
    end

    return defs
end

local function buildTargetOptions(sharedProcessors, fallbackProcessType, fallbackLabel)
    local options = {}
    local seen = {}

    for _, processor in ipairs(sharedProcessors or {}) do
        local key = tostring(processor.processType or ""):lower()
        if key ~= "" and not seen[key] then
            local label = (processor.data and processor.data.label) or processor.label or key
            options[#options + 1] = {
                type = "client",
                event = "hh_processing:startProcessing",
                icon = "fas fa-industry",
                label = tostring(label),
                processType = key
            }
            seen[key] = true
        end
    end

    if #options == 0 then
        options[1] = {
            type = "client",
            event = "hh_processing:startProcessing",
            icon = "fas fa-industry",
            label = tostring(fallbackLabel or fallbackProcessType),
            processType = tostring(fallbackProcessType or "")
        }
    end

    return options
end

local function isBrickProcessType(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then return false end
    return key:sub(-6) == "_brick"
end

local BRICK_PRESS_MODEL_HASH = GetHashKey("bkr_prop_coke_press_01aa")
local ARC_FURNACE_MODEL_HASH = GetHashKey("v_29_arcfurnace")
local ARC_FURNACE_FALLBACK_HASH = GetHashKey("prop_ind_mech_04a")

local function normalizeModelHash(modelValue)
    if type(modelValue) == "number" then
        return math.floor(modelValue)
    end

    if type(modelValue) == "string" then
        local cleaned = modelValue:gsub("`", "")
        if cleaned ~= "" then
            return GetHashKey(cleaned)
        end
    end

    return nil
end

local function isBrickPressModel(modelValue)
    local hash = normalizeModelHash(modelValue)
    return hash ~= nil and hash == BRICK_PRESS_MODEL_HASH
end

local function selectOptionsForMachine(targetOptions, machineModel)
    if type(targetOptions) ~= "table" or #targetOptions == 0 then
        return targetOptions
    end

    if not isBrickPressModel(machineModel) then
        local filtered = {}
        for _, option in ipairs(targetOptions) do
            if not isBrickProcessType(option and option.processType) then
                filtered[#filtered + 1] = option
            end
        end
        if #filtered > 0 then
            return filtered
        end
        return targetOptions
    end

    local brickOptions = {}
    for _, option in ipairs(targetOptions) do
        if isBrickProcessType(option and option.processType) then
            brickOptions[#brickOptions + 1] = option
        end
    end
    if #brickOptions > 0 then
        return brickOptions
    end

    return targetOptions
end

local function buildOptionsForProcessTypes(processTypes)
    local options = {}
    local seen = {}
    for _, processType in ipairs(processTypes or {}) do
        local key = tostring(processType or ""):lower()
        if key ~= "" and not seen[key] then
            local cfg = getInteriorTypeConfig(key)
            local label = tostring((cfg and cfg.label) or key)
            options[#options + 1] = {
                type = "client",
                event = "hh_processing:startProcessing",
                icon = "fas fa-industry",
                label = label,
                processType = key
            }
            seen[key] = true
        end
    end
    return options
end

local function hasConfiguredProcessingZone(processType)
    if not Config or type(Config.ProcessingZones) ~= "table" then
        return false
    end

    local key = tostring(processType or ""):lower()
    for _, zone in ipairs(Config.ProcessingZones) do
        if tostring(zone and zone.processType or ""):lower() == key then
            return true
        end
    end

    return false
end

local function spawnFallbackProcessingZone(processType, interiorData)
    local spawnPoint = interiorData and interiorData.inside
    if not spawnPoint then return end

    local point = toVector3(spawnPoint)
    if not point then return end

    local heading = 0
    if type(spawnPoint) == "vector4" then
        heading = spawnPoint.w or 0
    elseif type(spawnPoint) == "table" then
        heading = spawnPoint.w or spawnPoint[4] or 0
    end

    local zoneName = "hh_process_station_" .. tostring(processType)
    exports['qb-target']:RemoveZone(zoneName)

    local success, err = pcall(function()
        exports['qb-target']:AddBoxZone(
            zoneName,
            point,
            2.0, 2.0,
            {
                name = zoneName,
                heading = heading,
                debugPoly = Config.DebugZones or false,
                minZ = point.z - 1.5,
                maxZ = point.z + 2.5
            },
            {
                options = {
                    {
                        type = "client",
                        event = "hh_processing:startProcessing",
                        icon = "fas fa-industry",
                        label = "Process " .. (interiorData.label or processType),
                        processType = processType
                    }
                },
                distance = 3.0
            }
        )
    end)

    if success then
        processingZones[processType] = zoneName
        print(("[HH][%s] Created fallback processing zone for %s at %s (heading %.1f)"):format(MOD, processType, tostring(point), heading))
    else
        print(("[HH][%s] FAILED to create fallback processing zone for %s: %s"):format(MOD, processType, tostring(err)))
    end
end

-- Spawn processing machines inside interior (CLIENT-SIDE for proper bucket visibility)
local function spawnProcessingMachines(processType, interiorData)
    if not interiorData then return end

    local key = tostring(processType or ""):lower()
    if SIMPLE_WEED_LAB_TYPES[key] then
        -- Weed lab stations are handled by hh_simple_weed_lab.lua. The old monolith
        -- machine/fallback processing path spawned the leftover brick press marker.
        return
    end

    local targetBucket = tonumber(interiorData.bucket) or nil

    if targetBucket and initializedBuckets[targetBucket] then
        print(("[HH][%s] Bucket %d already initialized - skipping duplicate machine spawn for %s"):format(MOD, targetBucket, key))
        return
    end

    local sharedProcessors = targetBucket and getProcessorsSharingBucket(targetBucket) or {
        {
            processType = key,
            data = interiorData,
            label = interiorData.label or key
        }
    }
    local targetOptions = buildTargetOptions(sharedProcessors, key, interiorData.label or key)

    local machineDefs = {}
    local seenMachines = {}

    local function pushMachineDefs(fromProcessType, cfg)
        for _, entry in ipairs(collectMachineDefinitions(cfg)) do
            local point = toVector3(entry.coords)
            if entry.model and point then
                local mappedProcessType = tostring(fromProcessType or key):lower()
                local modelHash = normalizeModelHash(entry.model)
                local signature = modelHash and ("model:%s"):format(tostring(modelHash)) or ("model:none:%s"):format(mappedProcessType)
                local machineDef = seenMachines[signature]
                if not machineDef then
                    machineDef = {
                        model = entry.model,
                        coords = entry.coords,
                        processTypes = {},
                        processSeen = {}
                    }
                    seenMachines[signature] = machineDef
                    machineDefs[#machineDefs + 1] = machineDef
                end

                if mappedProcessType ~= "" and not machineDef.processSeen[mappedProcessType] then
                    machineDef.processSeen[mappedProcessType] = true
                    machineDef.processTypes[#machineDef.processTypes + 1] = mappedProcessType
                end
            end
        end
    end

    pushMachineDefs(key, interiorData)
    for _, processor in ipairs(sharedProcessors) do
        local pType = tostring(processor.processType or ""):lower()
        if pType ~= "" and pType ~= key then
            pushMachineDefs(pType, getInteriorTypeConfig(pType))
        end
    end

    if #machineDefs == 0 then
        if hasConfiguredProcessingZone(key) then
            print(("[HH][%s] No physical machines configured for %s - using processing zones only"):format(MOD, key))
        else
            spawnFallbackProcessingZone(key, interiorData)
        end
        if targetBucket then
            initializedBuckets[targetBucket] = true
        end
        return
    end

    local storageKey = targetBucket or key
    spawnedMachines[storageKey] = spawnedMachines[storageKey] or {}

    local spawnedCount = 0
    for _, machineDef in ipairs(machineDefs) do
        local spawnPoint = machineDef.coords
        local point = toVector3(spawnPoint)
        if point then
            local heading = 0
            if type(spawnPoint) == "vector4" then
                heading = spawnPoint.w or 0
            elseif type(spawnPoint) == "table" then
                heading = spawnPoint.w or spawnPoint[4] or 0
            end

            local modelHash = type(machineDef.model) == "number" and machineDef.model or GetHashKey(tostring(machineDef.model))
            RequestModel(modelHash)

            local waitCount = 0
            while not HasModelLoaded(modelHash) and waitCount < 100 do
                Wait(100)
                waitCount = waitCount + 1
            end

            local machine = nil
            if HasModelLoaded(modelHash) then
                machine = CreateObjectNoOffset(modelHash, point.x, point.y, point.z, false, false, false)
            elseif modelHash == ARC_FURNACE_MODEL_HASH then
                -- Arc furnace can be streamed by interior IPL; try create even when RequestModel reports not loaded.
                machine = CreateObjectNoOffset(modelHash, point.x, point.y, point.z, false, false, false)
                print(("[HH][%s] Arc furnace fallback create attempt for %s at %s"):format(
                    MOD, tostring((machineDef.processTypes and machineDef.processTypes[1]) or key), tostring(point)))
            else
                print(("[HH][%s] FAILED to load model %s for %s"):format(MOD, tostring(machineDef.model), tostring((machineDef.processTypes and machineDef.processTypes[1]) or key)))
            end

            if (not machine or machine == 0 or not DoesEntityExist(machine)) and modelHash == ARC_FURNACE_MODEL_HASH then
                RequestModel(ARC_FURNACE_FALLBACK_HASH)
                local fallbackWait = 0
                while not HasModelLoaded(ARC_FURNACE_FALLBACK_HASH) and fallbackWait < 100 do
                    Wait(50)
                    fallbackWait = fallbackWait + 1
                end
                if HasModelLoaded(ARC_FURNACE_FALLBACK_HASH) then
                    machine = CreateObjectNoOffset(ARC_FURNACE_FALLBACK_HASH, point.x, point.y, point.z, false, false, false)
                    if machine and machine ~= 0 and DoesEntityExist(machine) then
                        print(("[HH][%s] Arc furnace fallback model spawned for %s at %s"):format(
                            MOD, tostring((machineDef.processTypes and machineDef.processTypes[1]) or key), tostring(point)))
                    end
                end
                SetModelAsNoLongerNeeded(ARC_FURNACE_FALLBACK_HASH)
            end

            if machine and machine ~= 0 and DoesEntityExist(machine) then
                SetEntityAsMissionEntity(machine, true, true)
                SetEntityCoordsNoOffset(machine, point.x, point.y, point.z, false, false, false)
                SetEntityHeading(machine, heading)
                SetEntityVisible(machine, true, false)
                FreezeEntityPosition(machine, true)

                table.insert(spawnedMachines[storageKey], machine)

                local machineOptions = nil
                if isBrickPressModel(machineDef.model) then
                    machineOptions = selectOptionsForMachine(targetOptions, machineDef.model)
                else
                    machineOptions = buildOptionsForProcessTypes(machineDef.processTypes)
                    if #machineOptions == 0 then
                        machineOptions = selectOptionsForMachine(targetOptions, machineDef.model)
                    end
                end

                local machineOptionsWithCoords = {}
                for idx, option in ipairs(machineOptions or {}) do
                    local opt = {}
                    for k, v in pairs(option or {}) do
                        opt[k] = v
                    end
                    opt.num = opt.num or idx
                    opt.stationX = point.x
                    opt.stationY = point.y
                    opt.stationZ = point.z
                    local optionZone = findProcessingZoneByType(opt.processType)
                    opt.stationRadius = tonumber(optionZone and optionZone.radius) or 2.0
                    machineOptionsWithCoords[#machineOptionsWithCoords + 1] = opt
                end

                exports['qb-target']:AddTargetEntity(machine, {
                    options = machineOptionsWithCoords,
                    distance = 3.0
                })

                spawnedCount = spawnedCount + 1
                print(("[HH][%s] Spawned machine %s at %s (heading %.1f) with %d options"):format(
                    MOD, tostring(machineDef.model), tostring(point), heading, #machineOptionsWithCoords))
            elseif machine ~= nil then
                print(("[HH][%s] FAILED to create machine entity for %s"):format(MOD, tostring((machineDef.processTypes and machineDef.processTypes[1]) or key)))
            end

            SetModelAsNoLongerNeeded(modelHash)
        end
    end

    if targetBucket then
        initializedBuckets[targetBucket] = true
    end

    if spawnedCount == 0 then
        print(("[HH][%s] No machines spawned for %s"):format(MOD, key))
    end
end

-- Remove spawned machines when exiting interior
local function removeSpawnedMachines(processType)
    local interiorData = Config.ProcessInteriorTesting.Types[processType]
    local targetBucket = interiorData and interiorData.bucket
    
    -- Remove processing zones (for processors without machines)
    if processingZones[processType] then
        exports['qb-target']:RemoveZone(processingZones[processType])
        processingZones[processType] = nil
        print(("[HH][%s] Removed processing zone for %s"):format(MOD, processType))
    end
    
    -- Remove spawned machines - use bucket as key if available
    local storageKey = targetBucket or processType
    if spawnedMachines[storageKey] then
        for _, machine in ipairs(spawnedMachines[storageKey]) do
            if DoesEntityExist(machine) then
                DeleteObject(machine)
            end
        end
        spawnedMachines[storageKey] = nil
        print(("[HH][%s] Removed machines for %s (bucket %s)"):format(MOD, processType, tostring(storageKey)))
    end
    
    -- Reset the bucket initialization flag so it can be re-initialized
    if targetBucket and initializedBuckets[targetBucket] then
        initializedBuckets[targetBucket] = nil
        print(("[HH][%s] Reset initialization flag for bucket %d"):format(MOD, targetBucket))
    end
end

-- Remove exit zones when player leaves interior
local function removeInteriorExitZones(processType)
    if not exitZones[processType] and not exitMarkers[processType] then return end
    
    if exitZones[processType] then
        for _, zoneName in ipairs(exitZones[processType]) do
            if GetResourceState('qb-target') == "started" then
                exports['qb-target']:RemoveZone(zoneName)
            end
        end
    end
    exitZones[processType] = nil
    exitMarkers[processType] = nil
    print(("[HH][%s] Removed exit markers/zones for %s"):format(MOD, processType))
end

local function removeAllInteriorExitZones()
    for processType, _ in pairs(exitZones) do
        removeInteriorExitZones(processType)
    end
end

local function removeAllProcessingZones()
    for processType, zoneName in pairs(processingZones) do
        exports['qb-target']:RemoveZone(zoneName)
        print(("[HH][%s] Removed processing zone for %s"):format(MOD, processType))
    end
    processingZones = {}
end

local function removeAllTrackedMachines()
    for storageKey, machines in pairs(spawnedMachines) do
        for _, machine in ipairs(machines) do
            if DoesEntityExist(machine) then
                DeleteObject(machine)
            end
        end
        print(("[HH][%s] Removed machine set for key %s"):format(MOD, tostring(storageKey)))
    end
    spawnedMachines = {}
    initializedBuckets = {}
end

local function resetInteriorRuntimeState()
    removeAllInteriorExitZones()
    removeAllProcessingZones()
    removeAllTrackedMachines()
end

findProcessingZoneByType = function(processType)
    if not Config or type(Config.ProcessingZones) ~= "table" then
        return nil
    end

    local key = tostring(processType or ""):lower()
    if key == "" then
        return nil
    end

    for _, zone in ipairs(Config.ProcessingZones) do
        if tostring(zone and zone.processType or ""):lower() == key then
            return zone
        end
    end

    return nil
end

RegisterNetEvent('hh_processing:startProcessing', function(data)
    local processType = type(data) == "table" and data.processType or data
    local key = tostring(processType or ""):lower()
    if key == "" then return end

    -- Weed lab stations are owned by hh_simple_weed_lab.lua.
    -- Do not let the old processing bridge double-fire or look up removed brick/wax stations.
    if key == "marijuana" or key == "weed_mix" or key == "weed_wax" or key == "weed_roll" or key == "weed_brick" then
        return
    end

    local zone = findProcessingZoneByType(key)
    if not zone then
        TriggerEvent('QBCore:Notify', "No processing zone configured for " .. key, "error")
        return
    end

    local stationPoint = nil
    local stationRadius = nil

    if type(data) == "table" then
        stationPoint = toVector3(data.stationCoords or data.coords)
        if not stationPoint and data.stationX and data.stationY and data.stationZ then
            stationPoint = vector3(tonumber(data.stationX), tonumber(data.stationY), tonumber(data.stationZ))
        end
        stationRadius = tonumber(data.stationRadius or data.radius)
    end

    if not stationPoint then
        local interiorCfg = getInteriorTypeConfig(key)
        local stationCoordsRaw = interiorCfg and (interiorCfg.machineCoords or interiorCfg.inside) or nil
        stationPoint = toVector3(stationCoordsRaw)
    end

    stationRadius = stationRadius or tonumber(zone.radius) or 2.0

    local zoneData = {
        name = zone.name,
        processType = key,
        hhInteriorStation = true,
        radius = stationRadius
    }

    if stationPoint then
        zoneData.coords = { x = stationPoint.x, y = stationPoint.y, z = stationPoint.z }
    end

    TriggerServerEvent('gc_gangs:processItem', key, zoneData)
end)

-- Handle entering a processing interior
RegisterNetEvent('hh_processing:enterInterior', function(data)
    -- qb-target passes the entire option table
    local processType = type(data) == "table" and data.processType or data
    if not processType then return end
    
    local interiorData = Config.ProcessInteriorTesting.Types[processType]
    if not interiorData then
        TriggerEvent('QBCore:Notify', "Invalid processing facility: " .. tostring(processType), "error")
        return
    end
    
    if not interiorData.inside then
        TriggerEvent('QBCore:Notify', "No interior spawn point configured", "error")
        return
    end
    
    -- Request server to handle bucket assignment and teleport
    TriggerServerEvent('hh_processing:server:enterInterior', processType)
end)

local function showInteriorEntryHint(context, processType, interiorData)
    local scope = tostring(context and context.instanceType or "public"):lower()
    if scope ~= "private" then
        scope = "public"
    end

    local bucket = tonumber(context and context.bucket) or 0
    local location = tostring((context and context.location) or (interiorData and interiorData.label) or processType or "processing")
    TriggerEvent('QBCore:Notify', ("You have entered %s bucket %d - %s"):format(scope, bucket, location), "primary")
end

-- Handle teleport into interior (called from server after bucket assignment)
RegisterNetEvent('hh_processing:client:teleportToInterior', function(data)
    local processType = type(data) == "table" and tostring(data.processType or "") or tostring(data or "")
    if processType == "" then return end

    local interiorData = Config.ProcessInteriorTesting.Types[processType]
    if not interiorData or not interiorData.inside then return end

    local iplName = tostring(interiorData.ipl or "")
    if iplName ~= "" then
        RequestIpl(iplName)
    end
    
    local spawnCoords = interiorData.inside
    local point = toVector3(spawnCoords)
    if not point then return end
    
    local heading = 0
    if type(spawnCoords) == "vector4" then
        heading = spawnCoords.w or 0
    elseif type(spawnCoords) == "table" then
        heading = spawnCoords.w or spawnCoords[4] or 0
    end
    
    DoScreenFadeOut(500)
    Wait(500)
    
    SetEntityCoords(PlayerPedId(), point)
    SetEntityHeading(PlayerPedId(), heading)
    
    Wait(500)
    DoScreenFadeIn(500)

    -- Ensure stale zones/machines from previous interiors never overlap.
    resetInteriorRuntimeState()

    -- Create exit zones inside the interior for ALL exit points
    createInteriorExitZones(processType, interiorData)
    
    -- Spawn processing machines inside the interior (CLIENT-SIDE for proper bucket visibility)
    spawnProcessingMachines(processType, interiorData)
    
    showInteriorEntryHint(type(data) == "table" and data or nil, processType, interiorData)
end)

-- Handle exiting a processing interior
RegisterNetEvent('hh_processing:exitInterior', function(data)
    -- qb-target passes the entire option table
    local processType = type(data) == "table" and data.processType or data
    local exitIndex = type(data) == "table" and data.exitIndex or 1
    if not processType then return end
    
    local interiorData = Config.ProcessInteriorTesting.Types[processType]
    if not interiorData then
        TriggerEvent('QBCore:Notify', "Invalid processing facility: " .. tostring(processType), "error")
        return
    end
    
    -- Request server to handle bucket reset and teleport
    TriggerServerEvent('hh_processing:server:exitInterior', processType, exitIndex)
end)

-- Handle teleport out of interior (called from server after bucket reset)
RegisterNetEvent('hh_processing:client:teleportToExit', function(processType, exitIndex)
    local interiorData = Config.ProcessInteriorTesting.Types[processType]
    if not interiorData then return end
    
    -- Always teleport back to the entry coordinates (the door outside)
    local exitCoords = interiorData.entry
    
    if not exitCoords then
        TriggerEvent('QBCore:Notify', "No entry point configured for exit", "error")
        return
    end
    
    local point = toVector3(exitCoords)
    if not point then
        TriggerEvent('QBCore:Notify', "Invalid entry coordinates", "error")
        return
    end
    
    local heading = 0
    if type(exitCoords) == "vector4" then
        heading = exitCoords.w or 0
    elseif type(exitCoords) == "table" then
        heading = exitCoords.w or exitCoords[4] or 0
    end
    
    -- Clear all interior runtime targets before leaving.
    resetInteriorRuntimeState()
    
    DoScreenFadeOut(500)
    Wait(500)
    
    SetEntityCoords(PlayerPedId(), point)
    SetEntityHeading(PlayerPedId(), heading)
    
    Wait(500)
    DoScreenFadeIn(500)
    
    TriggerEvent('QBCore:Notify', "Exited " .. (interiorData.label or processType), "primary")
    TriggerServerEvent('hh:requestZoneSync')
end)

RegisterNetEvent('hh_processing:client:teleportToCoords', function(coords, notifyText)
    local point = toVector3(coords)
    if not point then return end

    local heading = 0
    if type(coords) == "vector4" then
        heading = coords.w or 0
    elseif type(coords) == "table" then
        heading = coords.w or coords[4] or 0
    end

    resetInteriorRuntimeState()

    DoScreenFadeOut(500)
    Wait(500)

    SetEntityCoords(PlayerPedId(), point)
    SetEntityHeading(PlayerPedId(), heading)

    Wait(500)
    DoScreenFadeIn(500)

    if notifyText and tostring(notifyText) ~= "" then
        TriggerEvent('QBCore:Notify', tostring(notifyText), "primary")
    end
    TriggerServerEvent('hh:requestZoneSync')
end)

-- Clean up all spawned machines (call on resource start to clear leftovers from previous session)
local function cleanupAllMachines()
    -- First, clean up tracked machines
    for processType, machines in pairs(spawnedMachines) do
        for _, machine in ipairs(machines) do
            if DoesEntityExist(machine) then
                DeleteObject(machine)
            end
        end
    end
    spawnedMachines = {}
    
    -- Also scan for ALL leftover machines by model (in case resource restarted without proper cleanup)
    -- Common machine models used in processing (these are the actual model names used in config)
    local machineModels = {
        "bkr_ware01_methkit_basic",  -- Meth lab kit (most common)
        "bkr_prop_coke_press_01aa",  -- Brick press
        "bkr_prop_coke_table01a",    -- Cocaine table
        "v_ret_ml_tableb",           -- Table for LSD/XTC
        "prop_ind_mech_04a",         -- Industrial machine
        "prop_compressor_01",        -- Compressor
        "gr_prop_gr_vertmill_01b",   -- Vertical mill
        "v_29_arcfurnace",           -- Arc furnace
        "prop_tool_bench02",         -- Tool bench
    }
    
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local cleanupRadius = 500.0
    local totalCleaned = 0
    
    for _, modelName in ipairs(machineModels) do
        local modelHash = GetHashKey(modelName)
        
        -- Find ALL objects of this model type, not just the closest one
        local foundObjects = {}
        local nearbyObject = GetClosestObjectOfType(playerCoords.x, playerCoords.y, playerCoords.z, cleanupRadius, modelHash, false, false, false)
        
        -- Keep finding objects until we've found all of them
        local safetyCounter = 0
        while nearbyObject and DoesEntityExist(nearbyObject) and safetyCounter < 50 do
            -- Check if we already found this one
            local alreadyFound = false
            for _, obj in ipairs(foundObjects) do
                if obj == nearbyObject then
                    alreadyFound = true
                    break
                end
            end
            
            if not alreadyFound then
                table.insert(foundObjects, nearbyObject)
            end
            
            -- Get the next closest object (excluding the ones we already found)
            -- Move slightly to find the next object
            local objCoords = GetEntityCoords(nearbyObject)
            nearbyObject = GetClosestObjectOfType(objCoords.x + 0.1, objCoords.y + 0.1, objCoords.z, cleanupRadius, modelHash, false, false, false)
            
            safetyCounter = safetyCounter + 1
            
            -- Break if we're getting the same object back
            if nearbyObject and alreadyFound then
                break
            end
        end
        
        -- Delete all found objects of this model
        for _, obj in ipairs(foundObjects) do
            if DoesEntityExist(obj) then
                -- Make it a mission entity so we can delete it
                SetEntityAsMissionEntity(obj, true, true)
                DeleteObject(obj)
                totalCleaned = totalCleaned + 1
                print(("[HH][%s] Cleaned up leftover machine: %s"):format(MOD, modelName))
            end
        end
    end
    
    print(("[HH][%s] Cleaned up %d leftover machines"):format(MOD, totalCleaned))
end

Citizen.CreateThread(function()
    local useCooldownUntil = 0

    while true do
        local waitMs = 750

        local hasEntryMarkers = next(entryMarkers) ~= nil
        local hasExitMarkers = false
        for _, list in pairs(exitMarkers) do
            if type(list) == "table" and #list > 0 then
                hasExitMarkers = true
                break
            end
        end
        local hasWeedLabRecoveryExit = #bucketZeroEmergencyExitMarkers > 0

        if LocalPlayer and LocalPlayer.state and LocalPlayer.state.isLoggedIn and (hasEntryMarkers or hasExitMarkers or hasWeedLabRecoveryExit) then
            local ped = PlayerPedId()
            local pcoords = GetEntityCoords(ped)
            local closest = nil

            for _, marker in pairs(entryMarkers) do
                local point = marker.coords
                if point then
                    local dist = #(pcoords - point)
                    if dist <= 20.0 and (not closest or dist < closest.dist) then
                        closest = {
                            processType = marker.processType,
                            label = marker.label,
                            point = point,
                            dist = dist,
                            radius = tonumber(marker.radius) or 2.5
                        }
                    end
                end
            end

            for processType, markerList in pairs(exitMarkers) do
                if type(markerList) == "table" then
                    for _, marker in ipairs(markerList) do
                        local point = marker.coords
                        if point then
                            local dist = #(pcoords - point)
                            if dist <= 20.0 and (not closest or dist < closest.dist) then
                                closest = {
                                    processType = processType,
                                    label = marker.label or "Exit Facility",
                                    point = point,
                                    dist = dist,
                                    radius = tonumber(marker.radius) or 2.5,
                                    exitIndex = tonumber(marker.exitIndex) or 1,
                                    isExit = true
                                }
                            end
                        end
                    end
                end
            end

            -- HH v14 recovery exit: never trust the client statebag to decide
            -- whether a trapped player may see an exit. The server validates the
            -- player's actual position before moving them out of the interior.
            for _, marker in ipairs(bucketZeroEmergencyExitMarkers) do
                local point = marker.coords
                if point then
                    local dist = #(pcoords - point)
                    if dist <= 20.0 and (not closest or dist < closest.dist) then
                        closest = {
                            processType = marker.processType,
                            label = marker.label or "Exit Weed Lab",
                            point = point,
                            dist = dist,
                            radius = tonumber(marker.radius) or 2.5,
                            exitIndex = tonumber(marker.exitIndex) or 1,
                            isExit = true,
                            isWeedLabRecoveryExit = true
                        }
                    end
                end
            end

            if closest then
                waitMs = 0
                local markerScale = 1.0
                local r, g, b = 80, 210, 255
                if closest.isExit then
                    r, g, b = 255, 120, 120
                end
                DrawMarker(1, closest.point.x, closest.point.y, closest.point.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, markerScale, markerScale, 0.8, r, g, b, 175, false, false, 2, false, nil, nil, false)

                if closest.dist <= closest.radius then
                    BeginTextCommandDisplayHelp("STRING")
                    if closest.isWeedLabRecoveryExit then
                        AddTextComponentSubstringPlayerName("Press ~INPUT_CONTEXT~ to exit weed lab")
                    elseif closest.isExit then
                        AddTextComponentSubstringPlayerName("Press ~INPUT_CONTEXT~ to exit facility")
                    else
                        AddTextComponentSubstringPlayerName(("Press ~INPUT_CONTEXT~ to enter %s"):format(tostring(closest.label or closest.processType or "Processing Facility")))
                    end
                    EndTextCommandDisplayHelp(0, false, true, -1)

                    if IsControlJustReleased(0, 38) and GetGameTimer() >= useCooldownUntil then
                        useCooldownUntil = GetGameTimer() + 700
                        if closest.isWeedLabRecoveryExit then
                            TriggerServerEvent('hh_processing:server:safeWeedLabExit')
                        elseif closest.isExit then
                            TriggerEvent('hh_processing:exitInterior', { processType = closest.processType, exitIndex = closest.exitIndex })
                        else
                            TriggerEvent('hh_processing:enterInterior', { processType = closest.processType })
                        end
                    end
                end
            end
        end

        Wait(waitMs)
    end
end)

-- Initialize zones on resource start
Citizen.CreateThread(function()
    -- Wait for QBCore to be ready
    while not LocalPlayer.state.isLoggedIn do
        Wait(100)
    end
    
    -- Clean up any leftover machines from previous session
    cleanupAllMachines()
    
    -- Additional wait for Config to populate
    Wait(1000)
    
    createProcessingEntryZones()
    createBucketZeroWeedLabEmergencyExitMarkers()
    runInteriorRecoveryCheck()
end)

-- Re-create zones on player load
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1500) -- Wait for Config to be loaded
    interiorZonesCreated = false -- Reset flag to allow recreation
    createProcessingEntryZones()
    createBucketZeroWeedLabEmergencyExitMarkers()
    recoveryCheckRan = false
    runInteriorRecoveryCheck()
end)

-- Cleanup on resource stop
AddEventHandler('onClientResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        -- Run locally before targets/machines disappear.
        evacuateLocalProcessingInteriorDuringStop()

        -- Remove all entry zones
        for processType, zoneName in pairs(entryZones) do
            exports['qb-target']:RemoveZone(zoneName)
        end
        
        -- Remove all exit zones
        for processType, zoneNames in pairs(exitZones) do
            for _, zoneName in ipairs(zoneNames) do
                exports['qb-target']:RemoveZone(zoneName)
            end
        end
        
        -- Remove all spawned machines
        for processType, machines in pairs(spawnedMachines) do
            for _, machine in ipairs(machines) do
                if DoesEntityExist(machine) then
                    DeleteObject(machine)
                end
            end
        end
        
        print(("[HH][%s] Cleaned up all zones and machines"):format(MOD))
    end
end)
