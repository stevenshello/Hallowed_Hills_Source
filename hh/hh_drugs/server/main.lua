-- ==============================
-- Hallowed Hills Zone Management
-- ==============================

local QBCore = exports['qb-core']:GetCoreObject()

-- Split-resource compatibility: skill/progression helpers now live in hh_progression.
-- The old monolith called these as globals, so keep global wrappers here.
local function hhCallProgressionExport(exportName, ...)
    if not GetResourceState or GetResourceState('hh_progression') ~= 'started' then
        return nil
    end

    local args = { ... }
    local ok, result = pcall(function()
        local exportFn = exports['hh_progression'] and exports['hh_progression'][exportName]
        if type(exportFn) ~= 'function' then return nil end
        return exportFn(table.unpack(args))
    end)

    if ok then return result end
    print(('^3[Hallowed Hills]^7 hh_progression export %s failed: %s'):format(tostring(exportName), tostring(result)))
    return nil
end

function getPlayerSkillLevel(playerId, skillType)
    return tonumber(hhCallProgressionExport('getPlayerSkillLevel', playerId, skillType)) or 1
end

function getPlayerSkillData(playerId, skillType)
    local data = hhCallProgressionExport('getPlayerSkillData', playerId, skillType)
    if type(data) == 'table' then return data end
    return { level = 1, xp = 0 }
end

function getPlayerSkillBonuses(playerId)
    local bonuses = hhCallProgressionExport('getPlayerSkillBonuses', playerId)
    if type(bonuses) == 'table' then return bonuses end
    return {
        mining = { yield = 0, speed = 0 },
        gathering = { yield = 0, speed = 0 },
        drug_manufacturing = { yield = 0, speed = 0 },
        metalworking = { yield = 0, speed = 0 },
        agriculture = { yield = 0, speed = 0, quality = 0 },
        processing = { speed = 0 },
        crafting = { speed = 0, yield = 0 }
    }
end

function canUseSkill(playerId, skillType, requiredLevel)
    local allowed = hhCallProgressionExport('canUseSkill', playerId, skillType, requiredLevel)
    if allowed ~= nil then return allowed == true end
    return getPlayerSkillLevel(playerId, skillType) >= (tonumber(requiredLevel) or 1)
end

function addSkillXP(playerId, skillType, amount)
    return hhCallProgressionExport('addSkillXP', playerId, skillType, amount) == true
end

function setPlayerSkillLevel(playerId, skillType, level)
    return hhCallProgressionExport('setPlayerSkillLevel', playerId, skillType, level) == true
end


local activeZones = {} -- key: zoneType_name, value: boolean
local zoneCheckInterval = 100000 -- milliseconds (100s)
local proximityRadius = 100.0 -- distance to check for players
local activeActions = {} -- key: playerId, value: { gathering = {zone, expires}, processing = {zone, expires} }
local plantedGatherState = {} -- key: playerId, value: { [zoneName] = { remaining = number, seed = itemName } }
local plantedLastPositionState = {} -- key: playerId, value: { [zoneName] = { x = number, y = number, z = number } }
local persistedPlantedGatherState = {} -- key: citizenid, value: planted crop state table
local PLANTED_GROWTH_STATE_FILE = "planted_growth_state.json"
local DEFAULT_PLANT_SPACING_METERS = 5.0
local SeedToWeedStrain = {}
local DEFAULT_WEED_SEED_LIST = {
    "weed_seeds"
}
local methCookSessions = {} -- [src] = { acetone=2..5, phosphoric_acid=2..5, sudafed=2..5 }
local brickPressDebugEnabled = GetConvarInt('hh_brick_debug', 0) == 1
local brickPressDebugVerbose = GetConvarInt('hh_brick_debug_verbose', 0) == 1
local mixDebugEnabled = GetConvarInt('hh_mix_debug', 0) == 1
local mixDebugVerbose = GetConvarInt('hh_mix_debug_verbose', 0) == 1
local weedOzDebugEnabled = GetConvarInt('hh_weed_oz_debug', 0) == 1
local weedOzDebugVerbose = GetConvarInt('hh_weed_oz_debug_verbose', 1) == 1
local weedOzDebugWatchAll = GetConvarInt('hh_weed_oz_watch_all', 1) == 1
local weedOzWatchers = {}
local weedOzLastSnapshots = {}
local formatCentiOz
local getProcessedStrainItemFromHarvest

local function getDebugSourceLabel(src)
    src = tonumber(src) or 0
    if src < 1 then
        return "console"
    end
    return ("%s(%d)"):format(tostring(GetPlayerName(src) or "unknown"), src)
end

local function brickDebugLog(src, message, force)
    if not force and not brickPressDebugEnabled then
        return
    end
    print(("^3[Hallowed Hills Brick Debug]^7 [%s] %s"):format(
        getDebugSourceLabel(src),
        tostring(message or "")
    ))
end

local function mixDebugLog(src, message, force)
    if not force and not mixDebugEnabled then
        return
    end
    print(("^5[Hallowed Hills Mix Debug]^7 [%s] %s"):format(
        getDebugSourceLabel(src),
        tostring(message or "")
    ))
end

local function weedOzDebugLog(src, message, force)
    if not force and not weedOzDebugEnabled then
        return
    end
    print(("^6[Hallowed Hills Weed Oz Debug]^7 [%s] %s"):format(
        getDebugSourceLabel(src),
        tostring(message or "")
    ))
end

local function getMethRequirementsForPlayer(src)
    local req = methCookSessions[src]
    if req then
        return req
    end
    req = {
        acetone = math.random(2, 5),
        phosphoric_acid = math.random(2, 5),
        sudafed = math.random(2, 5)
    }
    methCookSessions[src] = req
    return req
end

local function getDrugManufacturingLevelSafe(src)
    local level = 1
    if type(getPlayerSkillLevel) == "function" then
        level = tonumber(getPlayerSkillLevel(src, "drug_manufacturing")) or 1
    end
    if level < 1 then
        level = 1
    end
    return level
end

local function getMethOutputForLevel(level)
    if level < 10 then return math.random(10, 15) end
    if level < 20 then return math.random(12, 16) end
    if level < 30 then return math.random(13, 17) end
    if level < 40 then return math.random(14, 18) end
    if level < 50 then return math.random(16, 19) end
    if level < 60 then return math.random(17, 20) end
    return math.random(19, 22)
end

local zoneTypes = {
    {type = "gathering", configKey = "GatherZones", spawnEvent = "hh:spawnGatheringZone", despawnEvent = "hh:despawnGatheringZone"},
    {type = "processing", configKey = "ProcessingZones", spawnEvent = "hh:spawnProcessingZone", despawnEvent = "hh:despawnProcessingZone"},
    {type = "growing", configKey = "GrowingZones", spawnEvent = "hh:spawnGrowingZone", despawnEvent = "hh:despawnGrowingZone"}
}

-- Ensure Config is loaded on the server (shared scripts can load after server scripts)
local function ensureConfig()
    if Config and Config.GatherZones and Config.ProcessingZones then
        return true
    end
    if not LoadResourceFile then
        print("^1[Hallowed Hills Server]^7 LoadResourceFile not available, cannot load Config")
        Config = Config or {}
        return false
    end

    local configFile = LoadResourceFile('hh_core', "Config/config.lua")
    if not configFile then
        print("^1[Hallowed Hills Server]^7 Could not load Config/config.lua")
        Config = Config or {}
        return false
    end

    local env = {}
    setmetatable(env, { __index = _ENV })
    local chunk, err = load(configFile, nil, "t", env)
    if not chunk then
        print("^1[Hallowed Hills Server]^7 Error loading config: " .. tostring(err))
        Config = Config or {}
        return false
    end

    local ok, execErr = pcall(chunk)
    if not ok then
        print("^1[Hallowed Hills Server]^7 Error executing config: " .. tostring(execErr))
        Config = Config or {}
        return false
    end

    if env.Config then
        Config = env.Config
        print("^2[Hallowed Hills Server]^7 Config loaded successfully")
        return true
    end

    print("^1[Hallowed Hills Server]^7 No Config table found in config file")
    Config = Config or {}
    return false
end

local function getNowMs()
    if GetGameTimer then
        return GetGameTimer()
    end
    return math.floor(os.clock() * 1000)
end

local function getActionState(src)
    if not activeActions[src] then
        activeActions[src] = { gathering = nil, processing = nil }
    end
    return activeActions[src]
end

local function isActionLocked(state, actionType)
    if not state or not state[actionType] then return false end
    local expires = state[actionType].expires
    if expires and getNowMs() >= expires then
        state[actionType] = nil
        return false
    end
    return true
end

local function clearAction(src, actionType, zoneName)
    local state = activeActions[src]
    if not state or not state[actionType] then return end
    if zoneName == nil or state[actionType].zone == zoneName then
        state[actionType] = nil
    end
end

local function getPlayerCitizenId(player)
    if type(player) ~= "table" then return nil end
    local cid = player.PlayerData and player.PlayerData.citizenid
    if cid == nil then return nil end
    cid = tostring(cid)
    if cid == "" then return nil end
    return cid
end

local function sanitizePlantPosition(rawPos)
    if type(rawPos) ~= "table" then
        return nil
    end
    local x = tonumber(rawPos.x or rawPos[1])
    local y = tonumber(rawPos.y or rawPos[2])
    local z = tonumber(rawPos.z or rawPos[3])
    if not x or not y or not z then
        return nil
    end
    return { x = x, y = y, z = z }
end

local function normalizePlantSex(rawSex, fallbackSex)
    local value = rawSex
    if value == nil then
        value = fallbackSex
    end

    if type(value) == "string" then
        local key = tostring(value):lower()
        if key == "male" or key == "m" then
            return "male"
        end
        if key == "female" or key == "f" then
            return "female"
        end
    end

    if type(value) == "number" then
        if value == 1 then
            return "male"
        end
        if value == 2 then
            return "female"
        end
    end

    if type(value) == "boolean" then
        return value and "male" or "female"
    end

    return (math.random(1, 2) == 1) and "male" or "female"
end

local function normalizeStrainItemKey(rawStrain)
    local key = tostring(rawStrain or ""):lower()
    if key == "" then
        return ""
    end
    if key == "weed_seeds" or key == "joint" or key == "weed_brick" or key == "marijuana" then
        return ""
    end
    if key:sub(1, 11) == "weed_brick_" then
        key = "weed_" .. key:sub(12)
    elseif key:sub(1, 6) == "joint_" then
        key = "weed_" .. key:sub(7)
    end
    if key:sub(-5) == "_seed" then
        key = key:sub(1, -6)
    end
    if key:sub(-7) == "_strain" then
        key = key:sub(1, -8)
    end
    if key:sub(1, 5) ~= "weed_" then
        key = "weed_" .. key
    end
    return key
end

local function getMetadataValueCaseInsensitive(info, ...)
    if type(info) ~= "table" then
        return nil
    end

    local keys = { ... }
    for _, key in ipairs(keys) do
        if key ~= nil and info[key] ~= nil then
            return info[key]
        end
    end

    for _, key in ipairs(keys) do
        local target = tostring(key or ""):lower()
        if target ~= "" then
            for rawKey, value in pairs(info) do
                if tostring(rawKey or ""):lower() == target then
                    return value
                end
            end
        end
    end
    return nil
end

local function resolveStrainKeyFromInfo(itemName, info, fallback)
    local data = type(info) == "table" and info or {}
    local candidates = {
        getMetadataValueCaseInsensitive(data, "strainLabel", "strain_label"),
        getMetadataValueCaseInsensitive(data, "strain_key", "strainKey", "strain"),
        getMetadataValueCaseInsensitive(data, "source_strain", "sourceStrain"),
        getMetadataValueCaseInsensitive(data, "harvest_strain", "harvestStrain"),
        getMetadataValueCaseInsensitive(data, "strain_name", "strainName"),
        getMetadataValueCaseInsensitive(data, "parent_female", "parentFemale"),
        getMetadataValueCaseInsensitive(data, "parent_male", "parentMale"),
        itemName
    }

    for _, candidate in ipairs(candidates) do
        local key = normalizeStrainItemKey(candidate)
        if key ~= "" then
            return key
        end
    end

    local parentStrains = getMetadataValueCaseInsensitive(data, "parentStrains", "parent_strains")
    if type(parentStrains) == "table" then
        for _, parent in ipairs(parentStrains) do
            local key = normalizeStrainItemKey(parent)
            if key ~= "" then
                return key
            end
        end
    elseif type(parentStrains) == "string" then
        for token in parentStrains:gmatch("[^,%s]+") do
            local key = normalizeStrainItemKey(token)
            if key ~= "" then
                return key
            end
        end
    end

    local fallbackKey = normalizeStrainItemKey(fallback)
    if fallbackKey ~= "" then
        return fallbackKey
    end

    return "weed_ogkush"
end

local function chooseStrainKeyFromPool(pool)
    if type(pool) ~= "table" then
        return nil
    end

    local candidates = {}
    for _, entry in ipairs(pool) do
        local key = normalizeStrainItemKey(entry)
        if key ~= "" then
            candidates[#candidates + 1] = key
        end
    end

    if #candidates < 1 then
        return nil
    end
    return candidates[math.random(#candidates)]
end

local function getConfiguredMetadataStrainPool()
    local sources = {
        Config and Config.DrugItems and Config.DrugItems.WeedStrains,
        Config and Config.DrugItems and Config.DrugItems.ProcessedWeedStrains,
        Config and Config.DrugItems and Config.DrugItems.WeedMixPool
    }

    local out = {}
    local seen = {}
    for _, pool in ipairs(sources) do
        if type(pool) == "table" then
            for _, entry in ipairs(pool) do
                local key = normalizeStrainItemKey(entry)
                if key ~= "" and not seen[key] then
                    seen[key] = true
                    out[#out + 1] = key
                end
            end
        end
    end

    if #out < 1 then
        return { "weed_ogkush" }
    end
    return out
end

local function getRandomConfiguredMetadataStrain()
    local pool = getConfiguredMetadataStrainPool()
    return pool[math.random(#pool)] or "weed_ogkush"
end

local function buildHybridStrainKey(parentA, parentB)
    local a = normalizeStrainItemKey(parentA)
    local b = normalizeStrainItemKey(parentB)
    if a == "" then return b end
    if b == "" then return a end

    local sa = a:sub(6)
    local sb = b:sub(6)
    if sb < sa then
        sa, sb = sb, sa
    end
    return ("weed_%s_x_%s"):format(sa, sb)
end

local function prettyLabelFromStrainKey(strainKey)
    local cleaned = tostring(strainKey or ""):gsub("^weed_", "")
    local words = {}
    for part in cleaned:gmatch("[^_]+") do
        words[#words + 1] = part:sub(1, 1):upper() .. part:sub(2)
    end
    return table.concat(words, " ")
end

local function sanitizeReadyHarvestEntry(rawGrow, fallbackSeed, fallbackStrain, fallbackQuality, fallbackSex)
    if type(rawGrow) ~= "table" then
        return nil
    end

    local quality = tonumber(rawGrow.quality)
    if quality == nil then
        quality = tonumber(fallbackQuality) or 50
    end
    if quality < 1 then quality = 1 end
    if quality > 100 then quality = 100 end

    local out = {
        seed = tostring(rawGrow.seed or fallbackSeed or "weed_seeds"),
        strain = normalizeStrainItemKey(rawGrow.strain or fallbackStrain or "weed_ogkush"),
        quality = quality,
        food = math.max(0, math.min(100, math.floor(tonumber(rawGrow.food or rawGrow.nutrition or rawGrow.fertilizer) or 45))),
        health = math.max(0, math.min(100, math.floor(tonumber(rawGrow.health) or 100))),
        averageFood = math.max(0, math.min(100, math.floor(tonumber(rawGrow.averageFood or rawGrow.food or rawGrow.nutrition or rawGrow.fertilizer) or 45))),
        sex = normalizePlantSex(rawGrow.sex or rawGrow.gender or rawGrow.plantSex, fallbackSex),
        fertilized = rawGrow.fertilized == true,
        pollinated_by = normalizeStrainItemKey(rawGrow.pollinated_by or rawGrow.parent_male),
        parent_female = normalizeStrainItemKey(rawGrow.parent_female or rawGrow.strain or fallbackStrain),
        generation = math.max(1, math.floor(tonumber(rawGrow.generation) or 1))
    }

    local explicitPosition = sanitizePlantPosition(rawGrow.position or rawGrow.coords)
    local legacyPosition = sanitizePlantPosition({
        x = rawGrow.plantX,
        y = rawGrow.plantY,
        z = rawGrow.plantZ
    })
    local position = explicitPosition or legacyPosition
    if position then
        out.position = position
    end

    if out.parent_female == "" then
        out.parent_female = out.strain
    end

    return out
end

local function sanitizeActiveGrow(rawGrow, fallbackSeed, fallbackStrain, fallbackQuality, fallbackSex)
    if type(rawGrow) ~= "table" then
        return nil
    end

    local readyAt = math.floor(tonumber(rawGrow.readyAt or rawGrow.growAt or rawGrow.time) or 0)
    if readyAt <= 0 then
        return nil
    end

    local harvests = math.floor(tonumber(rawGrow.harvests or rawGrow.remaining or 1) or 1)
    if harvests < 1 then
        harvests = 1
    end

    local quality = tonumber(rawGrow.quality)
    if quality == nil then
        quality = tonumber(fallbackQuality) or 50
    end
    if quality < 1 then quality = 1 end
    if quality > 100 then quality = 100 end

    local out = {
        readyAt = readyAt,
        harvests = harvests,
        seed = tostring(rawGrow.seed or fallbackSeed or "weed_seeds"),
        strain = normalizeStrainItemKey(rawGrow.strain or fallbackStrain or "weed_ogkush"),
        quality = quality,
        food = math.max(0, math.min(100, math.floor(tonumber(rawGrow.food or rawGrow.nutrition or rawGrow.fertilizer) or 45))),
        health = math.max(0, math.min(100, math.floor(tonumber(rawGrow.health) or 100))),
        averageFood = math.max(0, math.min(100, math.floor(tonumber(rawGrow.averageFood or rawGrow.food or rawGrow.nutrition or rawGrow.fertilizer) or 45))),
        lastFoodProgress = math.max(0, math.min(100, math.floor(tonumber(rawGrow.lastFoodProgress or rawGrow.progress) or 0))),
        sex = normalizePlantSex(rawGrow.sex or rawGrow.gender or rawGrow.plantSex, fallbackSex),
        generation = math.max(1, math.floor(tonumber(rawGrow.generation) or 1)),
        parent_female = normalizeStrainItemKey(rawGrow.parent_female),
        parent_male = normalizeStrainItemKey(rawGrow.parent_male)
    }

    local explicitPosition = sanitizePlantPosition(rawGrow.position or rawGrow.coords)
    local legacyPosition = sanitizePlantPosition({
        x = rawGrow.plantX,
        y = rawGrow.plantY,
        z = rawGrow.plantZ
    })
    local position = explicitPosition or legacyPosition
    if position then
        out.position = position
    end

    return out
end

local function sanitizePlantedCrop(raw)
    if type(raw) ~= "table" then return nil end

    local plantPositions = {}
    if type(raw.plantPositions) == "table" then
        for _, entry in ipairs(raw.plantPositions) do
            local sanitized = sanitizePlantPosition(entry)
            if sanitized then
                plantPositions[#plantPositions + 1] = sanitized
            end
        end
    end

    local singlePosition = sanitizePlantPosition({
        x = raw.plantX,
        y = raw.plantY,
        z = raw.plantZ
    })
    if #plantPositions == 0 and singlePosition then
        plantPositions[#plantPositions + 1] = singlePosition
    end

    local activeGrows = {}
    if type(raw.activeGrows) == "table" then
        for _, grow in ipairs(raw.activeGrows) do
            local sanitizedGrow = sanitizeActiveGrow(grow, raw.seed, raw.strain, raw.quality, raw.sex)
            if sanitizedGrow then
                activeGrows[#activeGrows + 1] = sanitizedGrow
            end
        end
    elseif type(raw.growthQueue) == "table" then
        -- Backward compatibility: migrate legacy timestamp queue to per-grow entries.
        for _, readyAt in ipairs(raw.growthQueue) do
            local readyAtNumber = math.floor(tonumber(readyAt) or 0)
            if readyAtNumber > 0 then
                local migrated = sanitizeActiveGrow({
                    readyAt = readyAtNumber,
                    harvests = 1
                }, raw.seed, raw.strain, raw.quality, raw.sex)
                if migrated then
                    activeGrows[#activeGrows + 1] = migrated
                end
            end
        end
    end

    local readyHarvests = {}
    if type(raw.readyHarvests) == "table" then
        for _, entry in ipairs(raw.readyHarvests) do
            local ready = sanitizeReadyHarvestEntry(entry, raw.seed, raw.strain, raw.quality, raw.sex)
            if ready then
                readyHarvests[#readyHarvests + 1] = ready
            end
        end
    end

    local remaining = tonumber(raw.remaining) or 0
    remaining = math.max(0, math.floor(remaining))
    if #readyHarvests == 0 and remaining > 0 then
        for _ = 1, remaining do
            local migratedReady = sanitizeReadyHarvestEntry({
                seed = raw.seed,
                strain = raw.strain,
                quality = raw.quality,
                sex = raw.sex or raw.gender or raw.plantSex,
                position = singlePosition
            }, raw.seed, raw.strain, raw.quality, raw.sex)
            if migratedReady then
                readyHarvests[#readyHarvests + 1] = migratedReady
            end
        end
    end
    remaining = #readyHarvests

    if remaining <= 0 and #activeGrows <= 0 then
        return nil
    end

    local primaryPosition = plantPositions[#plantPositions] or singlePosition
    local inferredCropSex = raw.sex or raw.gender or raw.plantSex
    if inferredCropSex == nil and #activeGrows > 0 then
        inferredCropSex = activeGrows[#activeGrows].sex
    end

    local out = {
        remaining = remaining,
        seed = tostring(raw.seed or "weed_seeds"),
        strain = normalizeStrainItemKey(raw.strain or "weed_ogkush"),
        quality = tonumber(raw.quality) or 50,
        food = math.max(0, math.min(100, math.floor(tonumber(raw.food or raw.nutrition or raw.fertilizer) or 45))),
        health = math.max(0, math.min(100, math.floor(tonumber(raw.health) or 100))),
        sex = normalizePlantSex(inferredCropSex),
        generation = math.max(1, math.floor(tonumber(raw.generation) or 1)),
        plantX = primaryPosition and primaryPosition.x or nil,
        plantY = primaryPosition and primaryPosition.y or nil,
        plantZ = primaryPosition and primaryPosition.z or nil,
        plantPositions = plantPositions,
        activeGrows = activeGrows,
        readyHarvests = readyHarvests
    }
    if out.quality < 1 then out.quality = 1 end
    if out.quality > 100 then out.quality = 100 end
    if out.seed == "" then out.seed = "weed_seeds" end
    if out.strain == "" then out.strain = "weed_ogkush" end
    return out
end

local function getPlayerPlantCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return nil
    end
    local coords = GetEntityCoords(ped)
    if not coords then
        return nil
    end
    return {
        x = tonumber(coords.x) or 0.0,
        y = tonumber(coords.y) or 0.0,
        z = tonumber(coords.z) or 0.0
    }
end

local function getLastPlantPosition(src, zoneName)
    local srcState = plantedLastPositionState[src]
    if type(srcState) ~= "table" then
        return nil
    end
    local entry = srcState[zoneName]
    if type(entry) ~= "table" then
        return nil
    end
    local x = tonumber(entry.x)
    local y = tonumber(entry.y)
    local z = tonumber(entry.z)
    if not x or not y or not z then
        return nil
    end
    return { x = x, y = y, z = z }
end

local function setLastPlantPosition(src, zoneName, coords)
    if type(zoneName) ~= "string" or zoneName == "" or type(coords) ~= "table" then
        return
    end
    local x = tonumber(coords.x)
    local y = tonumber(coords.y)
    local z = tonumber(coords.z)
    if not x or not y or not z then
        return
    end
    plantedLastPositionState[src] = plantedLastPositionState[src] or {}
    plantedLastPositionState[src][zoneName] = { x = x, y = y, z = z }
end

local function getDistanceBetweenPlantCoords(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return nil
    end
    local ax, ay, az = tonumber(a.x), tonumber(a.y), tonumber(a.z)
    local bx, by, bz = tonumber(b.x), tonumber(b.y), tonumber(b.z)
    if not ax or not ay or not az or not bx or not by or not bz then
        return nil
    end
    return #(vector3(ax, ay, az) - vector3(bx, by, bz))
end

local function getPlantPositionsForCrop(crop)
    local points = {}
    if type(crop) ~= "table" then
        return points
    end

    if type(crop.plantPositions) == "table" then
        for _, entry in ipairs(crop.plantPositions) do
            local sanitized = sanitizePlantPosition(entry)
            if sanitized then
                points[#points + 1] = sanitized
            end
        end
    end

    if #points == 0 then
        local fallback = sanitizePlantPosition({
            x = crop.plantX,
            y = crop.plantY,
            z = crop.plantZ
        })
        if fallback then
            points[1] = fallback
        end
    end

    return points
end

local function appendPlantPositionToCrop(crop, coords)
    if type(crop) ~= "table" then
        return
    end
    local sanitized = sanitizePlantPosition(coords)
    if not sanitized then
        return
    end
    crop.plantPositions = getPlantPositionsForCrop(crop)
    crop.plantPositions[#crop.plantPositions + 1] = sanitized
    crop.plantX = sanitized.x
    crop.plantY = sanitized.y
    crop.plantZ = sanitized.z
end

local function isFarEnoughFromExistingPlants(crop, coords, minPlantDistance)
    if minPlantDistance <= 0 then
        return true, nil
    end
    local sanitizedCurrent = sanitizePlantPosition(coords)
    if not sanitizedCurrent then
        return true, nil
    end

    for _, existing in ipairs(getPlantPositionsForCrop(crop)) do
        local dist = getDistanceBetweenPlantCoords(sanitizedCurrent, existing)
        if dist and dist < minPlantDistance then
            return false, dist
        end
    end
    return true, nil
end

local function getUnixNowMs()
    return os.time() * 1000
end

local function getActiveGrowEntries(crop)
    local grows = {}
    if type(crop) ~= "table" then
        return grows
    end

    if type(crop.activeGrows) == "table" then
        for _, entry in ipairs(crop.activeGrows) do
            local sanitized = sanitizeActiveGrow(entry, crop.seed, crop.strain, crop.quality, crop.sex)
            if sanitized then
                grows[#grows + 1] = sanitized
            end
        end
    elseif type(crop.growthQueue) == "table" then
        -- Auto-migrate legacy queue format.
        for _, readyAt in ipairs(crop.growthQueue) do
            local readyAtNum = math.floor(tonumber(readyAt) or 0)
            if readyAtNum > 0 then
                local migrated = sanitizeActiveGrow({
                    readyAt = readyAtNum,
                    harvests = 1
                }, crop.seed, crop.strain, crop.quality, crop.sex)
                if migrated then
                    grows[#grows + 1] = migrated
                end
            end
        end
    end

    crop.activeGrows = grows
    crop.growthQueue = nil
    return grows
end

local function getReadyHarvestEntries(crop)
    local ready = {}
    if type(crop) ~= "table" then
        return ready
    end

    if type(crop.readyHarvests) == "table" then
        for _, entry in ipairs(crop.readyHarvests) do
            local sanitized = sanitizeReadyHarvestEntry(entry, crop.seed, crop.strain, crop.quality, crop.sex)
            if sanitized then
                ready[#ready + 1] = sanitized
            end
        end
    end

    local legacyRemaining = math.max(0, math.floor(tonumber(crop.remaining) or 0))
    if #ready == 0 and legacyRemaining > 0 then
        for _ = 1, legacyRemaining do
            local migrated = sanitizeReadyHarvestEntry({
                seed = crop.seed,
                strain = crop.strain,
                quality = crop.quality,
                sex = crop.sex,
                generation = crop.generation,
                position = sanitizePlantPosition({
                    x = crop.plantX,
                    y = crop.plantY,
                    z = crop.plantZ
                })
            }, crop.seed, crop.strain, crop.quality, crop.sex)
            if migrated then
                ready[#ready + 1] = migrated
            end
        end
    end

    crop.readyHarvests = ready
    crop.remaining = #ready
    return ready
end

local function popReadyHarvestEntry(crop)
    local ready = getReadyHarvestEntries(crop)
    if #ready < 1 then
        crop.remaining = 0
        return nil
    end
    local harvested = table.remove(ready, 1)
    crop.readyHarvests = ready
    crop.remaining = #ready
    return harvested
end

local function getPendingGrowHarvestCount(crop)
    local total = 0
    for _, grow in ipairs(getActiveGrowEntries(crop)) do
        total = total + math.max(1, math.floor(tonumber(grow.harvests) or 1))
    end
    return total
end

local function getNextActiveGrowReadyAt(crop)
    local nextReadyAt = nil
    for _, grow in ipairs(getActiveGrowEntries(crop)) do
        local readyAt = math.floor(tonumber(grow.readyAt) or 0)
        if readyAt > 0 and (not nextReadyAt or readyAt < nextReadyAt) then
            nextReadyAt = readyAt
        end
    end
    return nextReadyAt
end

local function appendActiveGrow(crop, harvestCount, readyAtMs, growMeta)
    if type(crop) ~= "table" then
        return
    end
    local count = math.max(0, math.floor(tonumber(harvestCount) or 0))
    if count <= 0 then
        return
    end
    local readyAt = math.max(1, math.floor(tonumber(readyAtMs) or 0))
    local meta = type(growMeta) == "table" and growMeta or {}
    local entry = sanitizeActiveGrow({
        readyAt = readyAt,
        harvests = count,
        seed = meta.seed,
        strain = meta.strain,
        quality = meta.quality,
        food = meta.food,
        health = meta.health,
        averageFood = meta.averageFood,
        lastFoodProgress = meta.lastFoodProgress,
        sex = meta.sex,
        generation = meta.generation or crop.generation,
        parent_female = meta.parent_female,
        parent_male = meta.parent_male,
        position = meta.position
    }, crop.seed, crop.strain, crop.quality, crop.sex)
    if not entry then
        return
    end

    local grows = getActiveGrowEntries(crop)
    grows[#grows + 1] = entry
    crop.activeGrows = grows
    crop.growthQueue = nil
end

function HHGetWeedPlantZoneConfig(zoneName)
    local key = tostring(zoneName or "")
    if key == "__outside__" then
        return {
            name = "__outside__",
            requirePlanting = true,
            resource = "cannabis0"
        }
    end
    if Config and type(Config.GatherZones) == "table" then
        for _, zone in ipairs(Config.GatherZones) do
            if type(zone) == "table" and tostring(zone.name or "") == key then
                return zone
            end
        end
    end
    return nil
end

function HHGetWeedGrowthDurationMs(zoneName)
    local zone = HHGetWeedPlantZoneConfig(zoneName) or {}
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local growthDurationMs = tonumber(zone.plantGrowthTime)
        or tonumber(zone.growthTime)
        or tonumber(weedCfg.PlantGrowthTimeMs)
        or tonumber(zone.gatherTime)
        or 600000
    if growthDurationMs < 1000 then growthDurationMs = 1000 end
    return growthDurationMs
end

function HHGetWeedGrowProgressPct(grow, zoneName, nowMs)
    if type(grow) ~= "table" then return 0 end
    local readyAt = math.floor(tonumber(grow.readyAt) or 0)
    if readyAt <= 0 then return 0 end
    local duration = HHGetWeedGrowthDurationMs(zoneName)
    local plantedAt = readyAt - duration
    local now = math.floor(tonumber(nowMs) or getUnixNowMs())
    local progress = math.floor((((now - plantedAt) / duration) * 100) + 0.5)
    if progress < 0 then progress = 0 end
    if progress > 100 then progress = 100 end
    return progress
end

function HHApplyWeedNutritionDrain(grow, zoneName, nowMs)
    if type(grow) ~= "table" then return grow end
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local progress = HHGetWeedGrowProgressPct(grow, zoneName, nowMs)
    local lastProgress = math.max(0, math.min(100, math.floor(tonumber(grow.lastFoodProgress) or 0)))
    if progress > lastProgress then
        local drainPerPct = tonumber(weedCfg.PlantFoodDrainPerGrowthPct) or 0.70
        local drain = (progress - lastProgress) * drainPerPct
        local food = tonumber(grow.food) or tonumber(weedCfg.PlantStartingFood) or 45
        food = math.max(0, math.min(tonumber(weedCfg.PlantMaxFood) or 100, food - drain))
        grow.food = math.floor(food + 0.5)
        grow.lastFoodProgress = progress
    end

    local foodNow = tonumber(grow.food) or tonumber(weedCfg.PlantStartingFood) or 45
    grow.health = math.max(0, math.min(100, math.floor(tonumber(grow.health) or 100)))
    if progress >= 45 and foodNow < 25 then
        grow.health = math.max(0, grow.health - 1)
    elseif foodNow >= 70 then
        grow.health = math.min(100, grow.health + 1)
    end

    local averageFood = tonumber(grow.averageFood) or foodNow
    grow.averageFood = math.max(0, math.min(100, math.floor(((averageFood * 3) + foodNow) / 4 + 0.5)))
    return grow
end

local function materializeReadyHarvests(crop, nowMs, pollinationRadius, zoneName)
    if type(crop) ~= "table" then
        return 0, nil
    end
    local activeGrows = getActiveGrowEntries(crop)
    if #activeGrows == 0 then
        return 0, nil
    end

    local now = math.floor(tonumber(nowMs) or getUnixNowMs())
    local radius = tonumber(pollinationRadius) or 5.0
    if radius < 0 then radius = 0 end
    local matured = 0
    local maturedEntries = {}
    local pending = {}
    local nextReadyAt = nil
    local readyEntries = getReadyHarvestEntries(crop)

    for _, grow in ipairs(activeGrows) do
        HHApplyWeedNutritionDrain(grow, zoneName, now)
        local readyAtNum = math.floor(tonumber(grow.readyAt) or 0)
        if readyAtNum > 0 and readyAtNum <= now then
            maturedEntries[#maturedEntries + 1] = grow
        elseif readyAtNum > 0 then
            pending[#pending + 1] = grow
            if not nextReadyAt or readyAtNum < nextReadyAt then
                nextReadyAt = readyAtNum
            end
        end
    end

    local maleCandidates = {}
    local function addMaleCandidate(entry)
        if type(entry) ~= "table" then return end
        local sex = normalizePlantSex(entry.sex, crop.sex)
        if sex ~= "male" then return end
        local pos = sanitizePlantPosition(entry.position)
            or sanitizePlantPosition({ x = entry.plantX, y = entry.plantY, z = entry.plantZ })
        if not pos then return end
        maleCandidates[#maleCandidates + 1] = {
            strain = normalizeStrainItemKey(entry.strain or crop.strain),
            position = pos
        }
    end

    for _, entry in ipairs(readyEntries) do addMaleCandidate(entry) end
    for _, entry in ipairs(pending) do addMaleCandidate(entry) end
    for _, entry in ipairs(maturedEntries) do addMaleCandidate(entry) end

    local function detectPollination(femaleEntry)
        if radius <= 0 then
            return false, ""
        end
        if type(femaleEntry) ~= "table" then
            return false, ""
        end
        local femalePos = sanitizePlantPosition(femaleEntry.position)
            or sanitizePlantPosition({ x = femaleEntry.plantX, y = femaleEntry.plantY, z = femaleEntry.plantZ })
        if not femalePos then
            return false, ""
        end

        for _, male in ipairs(maleCandidates) do
            local dist = getDistanceBetweenPlantCoords(femalePos, male.position)
            if dist and dist <= radius then
                return true, tostring(male.strain or "")
            end
        end
        return false, ""
    end

    for _, grow in ipairs(maturedEntries) do
        local harvests = math.max(1, math.floor(tonumber(grow.harvests) or 1))
        local sex = normalizePlantSex(grow.sex, crop.sex)
        local pollinated = false
        local maleStrain = ""
        if sex == "female" then
            pollinated, maleStrain = detectPollination(grow)
        end

        for _ = 1, harvests do
            local readyEntry = sanitizeReadyHarvestEntry({
                seed = grow.seed,
                strain = grow.strain,
                quality = grow.quality,
                sex = sex,
                fertilized = pollinated,
                pollinated_by = maleStrain,
                parent_female = grow.parent_female or grow.strain,
                parent_male = grow.parent_male or maleStrain,
                generation = grow.generation,
                food = grow.food,
                health = grow.health,
                averageFood = grow.averageFood,
                position = grow.position
            }, crop.seed, crop.strain, crop.quality, crop.sex)
            if readyEntry then
                readyEntries[#readyEntries + 1] = readyEntry
                matured = matured + 1
            end
        end
    end

    crop.activeGrows = pending
    crop.readyHarvests = readyEntries
    crop.remaining = #readyEntries
    crop.growthQueue = nil

    return matured, nextReadyAt
end

local function savePlantedGrowthState()
    if not SaveResourceFile then
        return false
    end
    local payload = json.encode(persistedPlantedGatherState or {})
    if not payload or payload == "" then
        payload = "{}"
    end
    SaveResourceFile(GetCurrentResourceName(), PLANTED_GROWTH_STATE_FILE, payload, -1)
    return true
end

local function loadPlantedGrowthState()
    persistedPlantedGatherState = {}
    if not LoadResourceFile then
        return false
    end

    local raw = LoadResourceFile(GetCurrentResourceName(), PLANTED_GROWTH_STATE_FILE)
    if not raw or raw == "" then
        return true
    end

    local ok, decoded = pcall(json.decode, raw)
    if not ok or type(decoded) ~= "table" then
        print("^1[Hallowed Hills Server]^7 Failed to decode planted growth persistence file.")
        return false
    end

    for citizenid, zones in pairs(decoded) do
        if type(citizenid) == "string" and type(zones) == "table" then
            local cleanedZones = {}
            for zoneName, crop in pairs(zones) do
                if type(zoneName) == "string" and zoneName ~= "" then
                    local cleanedCrop = sanitizePlantedCrop(crop)
                    if cleanedCrop then
                        cleanedZones[zoneName] = cleanedCrop
                    end
                end
            end
            if next(cleanedZones) then
                persistedPlantedGatherState[citizenid] = cleanedZones
            end
        end
    end
    return true
end

local function getPersistedPlantedStateCounts()
    local playerCount = 0
    local cropCount = 0
    for _, zones in pairs(persistedPlantedGatherState or {}) do
        if type(zones) == "table" then
            playerCount = playerCount + 1
            for _, crop in pairs(zones) do
                if type(crop) == "table" then
                    cropCount = cropCount + 1
                end
            end
        end
    end
    return playerCount, cropCount
end

hydratePlantedStateForSource = function(src, player)
    local citizenid = getPlayerCitizenId(player)
    if not citizenid then return end

    local persisted = persistedPlantedGatherState[citizenid]
    if type(persisted) ~= "table" then return end

    plantedGatherState[src] = plantedGatherState[src] or {}
    for zoneName, crop in pairs(persisted) do
        if plantedGatherState[src][zoneName] == nil then
            local cleaned = sanitizePlantedCrop(crop)
            if cleaned then
                plantedGatherState[src][zoneName] = cleaned
                if cleaned.plantX and cleaned.plantY and cleaned.plantZ then
                    setLastPlantPosition(src, zoneName, {
                        x = cleaned.plantX,
                        y = cleaned.plantY,
                        z = cleaned.plantZ
                    })
                end
            end
        end
    end
end

local function persistPlantedStateForSource(src, player)
    local citizenid = getPlayerCitizenId(player)
    if not citizenid then return end

    local sourceState = plantedGatherState[src]
    if type(sourceState) ~= "table" then
        persistedPlantedGatherState[citizenid] = nil
        savePlantedGrowthState()
        return
    end

    local cleanedZones = {}
    for zoneName, crop in pairs(sourceState) do
        if type(zoneName) == "string" and zoneName ~= "" then
            local cleaned = sanitizePlantedCrop(crop)
            if cleaned then
                cleanedZones[zoneName] = cleaned
            end
        end
    end

    if next(cleanedZones) then
        persistedPlantedGatherState[citizenid] = cleanedZones
    else
        persistedPlantedGatherState[citizenid] = nil
    end
    savePlantedGrowthState()
end

-- Check if any player is near a zone
local function isPlayerNearZone(zoneCoords, radius)
    local players = GetPlayers()
    for _, playerId in ipairs(players) do
        local ped = GetPlayerPed(playerId)
        if DoesEntityExist(ped) then
            local playerCoords = GetEntityCoords(ped)
            local distance = #(playerCoords - zoneCoords)
            if distance <= radius then
                return true, playerId
            end
        end
    end
    return false, nil
end

local function findZoneByName(zoneList, zoneName)
    if type(zoneList) ~= "table" or not zoneName then return nil end
    for _, zone in ipairs(zoneList) do
        if zone.name == zoneName then
            return zone
        end
    end
    return nil
end

local function normalizeZoneCoords(coords)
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

local function getZoneInteractionCoords(zone)
    local points = {}
    if type(zone) ~= "table" then
        return points
    end

    if type(zone.interactCoords) == "table" and #zone.interactCoords > 0 then
        for _, entry in ipairs(zone.interactCoords) do
            local point = normalizeZoneCoords(entry)
            if point then
                points[#points + 1] = point
            end
        end
    end

    if #points == 0 then
        local fallback = normalizeZoneCoords(zone.coords)
        if fallback then
            points[1] = fallback
        end
    end

    return points
end

local function getDistanceToZone(srcCoords, zone)
    local points = getZoneInteractionCoords(zone)
    if #points == 0 then
        return math.huge
    end

    local best = math.huge
    for _, point in ipairs(points) do
        local dist = #(srcCoords - point)
        if dist < best then
            best = dist
        end
    end

    return best
end

local function isIllegalKeyword(value)
    if not Config or not Config.XP or not Config.XP.IllegalKeywords then return false end
    local s = tostring(value or ""):lower()
    for _, keyword in ipairs(Config.XP.IllegalKeywords) do
        if s:find(keyword, 1, true) then
            return true
        end
    end
    return false
end

local MINING_GATHER_ZONE_NAMES = {
    uranium_1 = true,
    ruby_1 = true,
    oil_field_1 = true,
    steel_1 = true,
    ironmarker = true,
    blood_mine = true,
    coal_1 = true,
    earth_1 = true,
    sulfur_1 = true
}

local MINING_GATHER_RESOURCES = {
    uranium_unprocessed = true,
    ruby_unprocessed = true,
    oil_unprocessed = true,
    steel_unprocessed = true,
    iron_ore = true,
    unprocessed_diamond = true,
    coal_ore = true,
    earth_unprocessed = true,
    sulfur = true
}

local function resolveGatherSkillType(zone)
    local zoneName = tostring(zone and zone.name or ""):lower()
    local resource = tostring(zone and zone.resource or ""):lower()

    if MINING_GATHER_ZONE_NAMES[zoneName] or MINING_GATHER_RESOURCES[resource] then
        return "mining"
    end

    if resource:find("timber", 1, true)
        or resource:find("rubber", 1, true)
        or zoneName:find("timber", 1, true)
        or zoneName:find("rubber", 1, true) then
        return "agriculture"
    end

    return "gathering"
end

local function getGatherRequiredLevel(zone, skillType)
    local miningLevel = tonumber(zone and zone.miningLevel) or 0
    local farmingLevel = tonumber(zone and zone.farmingLevel) or 0
    local gatheringLevel = tonumber(zone and zone.gatheringLevel) or nil

    if skillType == "mining" then
        return miningLevel
    end

    if skillType == "gathering" then
        return gatheringLevel or farmingLevel
    end

    if skillType == "agriculture" then
        return farmingLevel
    end

    return 0
end

local function normalizeGatherZoneForOverrides(zone)
    if type(zone) ~= "table" then
        return zone
    end

    local zoneName = tostring(zone.name or ""):lower()
    if zoneName == "cotton_1" then
        zone.resource = "cotton"
        zone.requirePlanting = false
    end

    return zone
end

local function getRequiredGatherTalent(zone)
    if not zone or type(zone) ~= "table" then return nil, 1 end

    local talentPath = zone.requiredTalent or zone.requiredPerk
    if not talentPath and zone.requiredTalentTree and zone.requiredTalentId then
        talentPath = tostring(zone.requiredTalentTree) .. "." .. tostring(zone.requiredTalentId)
    end

    local talentLevel = tonumber(zone.requiredTalentLevel) or 1
    if not talentPath or tostring(talentPath) == "" then
        return nil, talentLevel
    end

    return tostring(talentPath), talentLevel
end

local function canUseGatherTalent(src, zone)
    local talentPath, talentLevel = getRequiredGatherTalent(zone)
    if not talentPath then
        -- Explicit moonshine gate from talent tree (illegal.moonshine_1).
        local zoneName = tostring(zone and zone.name or ""):lower()
        local resource = tostring(zone and zone.resource or ""):lower()
        local processType = tostring(zone and zone.processType or ""):lower()
        local moonshineZone = zoneName:find("moonshine", 1, true)
            or zoneName:find("mash", 1, true)
            or resource:find("mash", 1, true)
            or processType == "moonshine"
        if moonshineZone
            and GetResourceState("HH_talenttree") == "started"
            and exports["HH_talenttree"]
            and exports["HH_talenttree"].CanGatherMoonshine then
            local ok, allowed = pcall(function()
                return exports["HH_talenttree"]:CanGatherMoonshine(src)
            end)
            if ok and allowed ~= true then
                return false, "Requires talent: illegal.moonshine_1"
            end
        end
        return true
    end

    if GetResourceState("HH_talenttree") ~= "started" then
        return false, "Talent system unavailable."
    end

    if not (exports["HH_talenttree"] and exports["HH_talenttree"].HasTalent) then
        return false, "Talent check export missing."
    end

    local ok, hasTalent = pcall(function()
        return exports["HH_talenttree"]:HasTalent(src, talentPath, talentLevel)
    end)

    if not ok then
        return false, "Talent check failed."
    end

    if hasTalent ~= true then
        return false, ("Requires talent: %s"):format(talentPath)
    end

    return true
end

local function getTalentGatherExtraChancePct(src, gatherType)
    if GetResourceState("HH_talenttree") ~= "started" then
        return 0
    end
    if not (exports["HH_talenttree"] and exports["HH_talenttree"].GetGatherExtraChancePct) then
        return 0
    end
    local ok, value = pcall(function()
        return exports["HH_talenttree"]:GetGatherExtraChancePct(src, gatherType)
    end)
    if not ok then return 0 end
    return math.max(0, math.floor(tonumber(value) or 0))
end

local function getTalentProcessingSpeedBonusPct(src)
    if GetResourceState("HH_talenttree") ~= "started" then
        return 0
    end
    if not (exports["HH_talenttree"] and exports["HH_talenttree"].GetProcessingSpeedBonusPct) then
        return 0
    end
    local ok, value = pcall(function()
        return exports["HH_talenttree"]:GetProcessingSpeedBonusPct(src)
    end)
    if not ok then return 0 end
    return math.max(0, math.floor(tonumber(value) or 0))
end

local function getTalentProcessingCostMultiplier(src)
    if GetResourceState("HH_talenttree") ~= "started" then
        return 1.0
    end
    if not (exports["HH_talenttree"] and exports["HH_talenttree"].GetProcessingCostMultiplier) then
        return 1.0
    end
    local ok, value = pcall(function()
        return exports["HH_talenttree"]:GetProcessingCostMultiplier(src)
    end)
    if not ok then return 1.0 end
    local mult = tonumber(value) or 1.0
    if mult < 0 then mult = 0 end
    return mult
end

local function resolveGatherXP(zone)
    if not (Config and Config.XP and Config.XP.Gathering) then
        return nil, 0
    end

    local tree = zone.talentTree
    if not tree then
        tree = Config.XP.Gathering.activityTree
            or (isIllegalKeyword(zone.resource) and Config.XP.Gathering.illegalTree or Config.XP.Gathering.defaultTree)
    end

    local tool = tostring(zone.requiredTool or ""):lower()
    local isMining = tool:find("pickaxe", 1, true) or tool:find("axe", 1, true)
    local amount = tonumber(zone.xp) or (isMining and Config.XP.Gathering.mining or Config.XP.Gathering.farming)

    return tree, amount or 0
end

local function resolveProcessingXP(zone)
    if not (Config and Config.XP and Config.XP.Processing) then
        return nil, 0
    end

    local processType = tostring(zone.processType or ""):lower()
    local typeCfg = Config.XP.Processing.types and Config.XP.Processing.types[processType] or nil

    local tree = zone.talentTree
        or (typeCfg and typeCfg.activityTree)
        or Config.XP.Processing.activityTree
        or (typeCfg and typeCfg.tree)
    if not tree then
        if isIllegalKeyword(processType) then
            tree = (Config.XP.Gathering and Config.XP.Gathering.illegalTree) or "illegal"
        else
            tree = (Config.XP.Gathering and Config.XP.Gathering.defaultTree) or "civilian"
        end
    end

    local amount = tonumber(zone.xp) or (typeCfg and typeCfg.amount) or (Config.XP.Processing.default and Config.XP.Processing.default.amount) or 0
    return tree, amount
end

HHCartelControl = HHCartelControl or {}

function HHCartelControl.getConfig()
    return (Config and Config.CartelControl) or {}
end

function HHCartelControl.isEnabled()
    return HHCartelControl.getConfig().Enabled == true
end

function HHCartelControl.getPlayerGangId(src)
    if GetResourceState("HH_gangs_cartel") ~= "started" then
        return nil
    end

    local ok, gangData = pcall(function()
        return exports["HH_gangs_cartel"]:GetPlayerGangData(src)
    end)
    if ok and type(gangData) == "table" and tostring(gangData.id or "") ~= "" then
        return tostring(gangData.id)
    end
    return nil
end

function HHCartelControl.getZoneOwnerData()
    local cfg = HHCartelControl.getConfig()
    local zoneId = tostring(cfg.ZoneId or "")
    if zoneId == "" or GetResourceState("HH_gangs_cartel") ~= "started" then
        return nil
    end

    local ok, ownerData = pcall(function()
        return exports["HH_gangs_cartel"]:GetZoneOwnerData(zoneId)
    end)
    if ok and type(ownerData) == "table" then
        return ownerData
    end
    return nil
end

function HHCartelControl.buildContext(src, processKey)
    local key = tostring(processKey or ""):lower()
    local cfg = HHCartelControl.getConfig()
    local context = {
        allowed = true,
        protected = false,
        promptRequired = false,
        defaultChoice = "none",
        baseBankFee = math.max(0, math.floor(tonumber(cfg.BaseBankFee) or 0)),
        productTaxPercent = math.max(0, tonumber(cfg.ProductTaxPercent) or 0),
        trackingDurationSeconds = math.max(60, math.floor(tonumber(cfg.TrackingDurationSeconds) or 900)),
        zoneId = tostring(cfg.ZoneId or ""),
        ownerId = nil,
        ownerName = nil,
        ownerType = "neutral"
    }

    if not HHCartelControl.isEnabled() or key == "" or not isIllegalKeyword(key) then
        return context
    end

    context.protected = true
    local ownerData = HHCartelControl.getZoneOwnerData()
    if type(ownerData) ~= "table" then
        return context
    end

    local ownerId = tostring(ownerData.ownerId or "neutral")
    local ownerType = string.lower(tostring(ownerData.ownerType or "neutral"))
    local ownerIdLower = string.lower(ownerId)
    if ownerId == "" or ownerIdLower == "neutral" or ownerType == "leo" or ownerIdLower == "police" or ownerIdLower:sub(1, 4) == "leo:" then
        return context
    end

    context.ownerId = ownerId
    context.ownerName = tostring(ownerData.ownerName or ownerId)
    context.ownerType = ownerType

    local playerGangId = HHCartelControl.getPlayerGangId(src)
    if playerGangId ~= nil and playerGangId == ownerId then
        context.defaultChoice = "owner"
        return context
    end

    context.promptRequired = true
    context.defaultChoice = "pay"
    return context
end

function HHCartelControl.getBankBalance(player)
    local money = player and player.PlayerData and player.PlayerData.money or {}
    return math.max(0, math.floor(tonumber(money and money.bank) or 0))
end

function HHCartelControl.tryChargeBaseFee(src, player, processKey)
    local context = HHCartelControl.buildContext(src, processKey)
    local fee = math.max(0, math.floor(tonumber(context.baseBankFee) or 0))
    if fee <= 0 then
        return true, fee
    end

    local bankBalance = HHCartelControl.getBankBalance(player)
    if bankBalance < fee then
        TriggerClientEvent('QBCore:Notify', src, ("You need $%d in your bank to process items"):format(fee), "error")
        return false, fee
    end

    local paid = player and player.Functions and player.Functions.RemoveMoney and player.Functions.RemoveMoney('bank', fee, ('hallowed_hills_processing:%s'):format(tostring(processKey or "unknown")))
    if not paid then
        TriggerClientEvent('QBCore:Notify', src, ("You need $%d in your bank to process items"):format(fee), "error")
        return false, fee
    end

    return true, fee
end

function HHCartelControl.getUnitCashValue(itemName, itemInfo)
    local cfg = HHCartelControl.getConfig()
    local taxMap = type(cfg.TaxCashPerUnit) == "table" and cfg.TaxCashPerUnit or {}
    local key = tostring(itemName or ""):lower()
    local direct = math.max(0, math.floor(tonumber(taxMap[key]) or 0))
    if direct > 0 then
        return direct
    end

    local info = type(itemInfo) == "table" and itemInfo or {}
    local sell = tonumber(info.sell_price or info.market_value or info.player_price) or 0
    return math.max(0, math.floor(sell))
end

function HHCartelControl.startTracker(targetSrc, ownerId, ownerName)
    local target = tonumber(targetSrc) or 0
    local gangId = tostring(ownerId or "")
    if target < 1 or gangId == "" or GetResourceState("HH_gangs_cartel") ~= "started" then
        return false
    end

    local ok, members = pcall(function()
        return exports["HH_gangs_cartel"]:GetGangOnlineMemberSources(gangId)
    end)
    if not ok or type(members) ~= "table" or #members < 1 then
        return false
    end

    local trackerId = ("territory:%s:%d:%d"):format(gangId, target, os.time())
    local targetName = tostring(GetPlayerName(target) or ("ID %d"):format(target))
    local duration = math.max(60, math.floor(tonumber(HHCartelControl.getConfig().TrackingDurationSeconds) or 900))
    for _, memberSrc in ipairs(members) do
        TriggerClientEvent('hh_gangs_cartel:client:startTerritoryTracker', tonumber(memberSrc), trackerId, target, targetName, tostring(ownerName or gangId), duration)
    end

    return true
end

if QBCore and QBCore.Functions and QBCore.Functions.CreateCallback then
    QBCore.Functions.CreateCallback('hallowed_hills:server:getCartelProcessingContext', function(source, cb, zoneName, processType, zoneMeta)
        local context = HHCartelControl.buildContext(source, processType)
        if type(zoneMeta) == "table" and (zoneMeta.hhShellStation == true or zoneMeta.hhInteriorStation == true) then
            context.protected = false
            context.promptRequired = false
            context.defaultChoice = "owner"
            context.ownerId = nil
            context.ownerName = nil
            context.baseBankFee = 0
            context.productTaxPercent = 0
        end
        context.zoneName = tostring(zoneName or "")
        cb(context)
    end)
end

local TalentXP = {}

function TalentXP.getPlayerRewardTree()
    if Config and Config.XP and Config.XP.Player and Config.XP.Player.tree then
        return tostring(Config.XP.Player.tree)
    end
    return "global"
end

function TalentXP.getPlayerRewardAmount(amount)
    local baseAmount = tonumber(amount) or 0
    if baseAmount <= 0 then
        return 0
    end

    local multiplier = 1.0
    if Config and Config.XP and Config.XP.Player and Config.XP.Player.amountMultiplier ~= nil then
        multiplier = tonumber(Config.XP.Player.amountMultiplier) or 1.0
    end

    return math.max(1, math.floor(baseAmount * multiplier))
end

function TalentXP.awardToTree(src, tree, amount)
    if not (Config and Config.XP and Config.XP.Enabled) then
        return false, 0
    end
    if not tree or not amount or amount <= 0 then
        return false, 0
    end

    local baseMultiplier = 1.0
    if GetCurrentXPMultiplier then
        baseMultiplier = tonumber(GetCurrentXPMultiplier()) or 1.0
    end
    local multiplier = tonumber(baseMultiplier) or 1.0
    local finalAmount = math.max(1, math.floor((tonumber(amount) or 0) * multiplier))

    if GetResourceState("HH_talenttree") == "started" then
        if exports["HH_talenttree"] and exports["HH_talenttree"].AddTalentXP then
            local ok = exports["HH_talenttree"]:AddTalentXP(src, tree, finalAmount)
            if ok then
                TriggerClientEvent("hallowed_hills:xpPulse", src, tree)
            else
                print(("^1[Hallowed Hills Server]^7 Failed to award talent XP src=%s tree=%s amount=%d"):format(
                    tostring(src),
                    tostring(tree),
                    tonumber(finalAmount) or 0
                ))
            end
            return ok == true, finalAmount
        else
            print("^1[Hallowed Hills Server]^7 HH_talenttree export AddTalentXP not found, skipping XP award")
            return false, 0
        end
    else
        print("^1[Hallowed Hills Server]^7 HH_talenttree resource not available, skipping XP award")
        return false, 0
    end
end

function TalentXP.awardAction(src, specificTree, amount, label)
    if not (Config and Config.XP and Config.XP.Enabled) then
        return false
    end

    local rewardTree = TalentXP.getPlayerRewardTree()
    local rewardAmount = TalentXP.getPlayerRewardAmount(amount)
    if rewardTree == "" or rewardAmount <= 0 then
        return false
    end

    local ok, finalAmount = TalentXP.awardToTree(src, rewardTree, rewardAmount)
    if ok then
        local actionLabel = tostring(label or "Action")
        TriggerClientEvent('QBCore:Notify', src, ("Player XP: %s +%d (%s)"):format(rewardTree, finalAmount, actionLabel), 'success')
        return true
    end

    return false
end

local function getAwardTiming()
    if Config and Config.XP and Config.XP.AwardTiming then
        return tostring(Config.XP.AwardTiming):lower()
    end
    return "click"
end

-- ==============================
-- Inventory Helpers
-- ==============================
local function getPlayer(src)
    if not (QBCore and QBCore.Functions and QBCore.Functions.GetPlayer) then return nil end
    return QBCore.Functions.GetPlayer(src)
end

local function itemExists(itemName)
    return QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemName] ~= nil
end

local function resolveConfiguredWaxItem(preferredItem)
    local preferred = tostring(preferredItem or "hh_wax")
    if preferred ~= "" and itemExists(preferred) then
        return preferred
    end

    local fallbackCandidates = {
        "hh_wax",
        "weed_wax",
        "wax",
        "marijuana"
    }
    for _, candidate in ipairs(fallbackCandidates) do
        if itemExists(candidate) then
            return candidate
        end
    end

    return nil
end

getItemLabel = function(itemName)
    if itemExists(itemName) then
        return QBCore.Shared.Items[itemName].label or itemName
    end
    return itemName
end

local function computeMarketPriceFromMetadata(itemName, info)
    local key = tostring(itemName or ""):lower()
    local itemClass = "generic"
    local basePrice = 40

    if key == "weed_seeds" or key:sub(-5) == "_seed" then
        itemClass = "seed"
        basePrice = 35
    elseif key == "weed_wax" or key == "hh_wax" or key == "wax" then
        itemClass = "wax"
        basePrice = 180
    elseif key == "weed_brick" or key:sub(1, 11) == "weed_brick_" then
        itemClass = "brick"
        basePrice = 450
    elseif key == "joint" or key:sub(1, 6) == "joint_" then
        itemClass = "joint"
        basePrice = 75
    elseif key == "weed_bag" then
        itemClass = "weed"
        local unitOz = tonumber(type(info) == "table" and (info.unit_oz or info.ounces or info.total_ounces) or nil) or 0.25
        if unitOz < 0.01 then unitOz = 0.01 end
        if unitOz > 16.0 then unitOz = 16.0 end
        basePrice = math.max(20, math.floor((480 * unitOz) + 0.5))
    elseif key == "marijuana" or key:sub(1, 5) == "weed_" then
        itemClass = "weed"
        basePrice = 120
    end

    local quality = tonumber(type(info) == "table" and (info.quality or info.hh_quality or info.hh_quality_percent) or nil) or 50
    if quality < 1 then quality = 1 end
    if quality > 100 then quality = 100 end
    local generation = math.max(1, math.floor(tonumber(type(info) == "table" and info.generation or nil) or 1))

    if itemClass == "brick" then
        local minBrickPrice = 1000
        local isPrivateShellBrick = type(info) == "table" and (info.hh_private_shell == true or info.private_shell == true)
        local maxBrickPrice = isPrivateShellBrick and 7000 or 5000
        local normalized = (quality - 1) / 99.0
        if normalized < 0 then normalized = 0 end
        if normalized > 1 then normalized = 1 end
        local finalBrickPrice = math.floor(minBrickPrice + ((maxBrickPrice - minBrickPrice) * normalized) + 0.5)
        return finalBrickPrice, itemClass, quality, generation
    end

    local hybridBoost = (type(info) == "table" and (info.hybrid == true or tostring(info.strain_key or ""):find("_x_", 1, true))) and 1.20 or 1.0
    local fertilizedPenalty = (type(info) == "table" and info.fertilized == true and itemClass ~= "seed") and 0.85 or 1.0

    local qualityMult = 0.6 + (quality / 100.0)
    local generationMult = 1.0 + math.min(0.50, generation * 0.05)
    local finalPrice = math.floor(basePrice * qualityMult * generationMult * hybridBoost * fertilizedPenalty + 0.5)
    if finalPrice < 1 then finalPrice = 1 end
    return finalPrice, itemClass, quality, generation
end

local function enrichMetadataForEconomy(itemName, info)
    local key = tostring(itemName or ""):lower()
    if key == "" then
        return info
    end
    local isWeedFamily = (key == "weed_seeds")
        or (key == "marijuana")
        or (key == "weed_brick")
        or (key == "weed_wax")
        or (key == "hh_wax")
        or (key == "wax")
        or (key == "joint")
        or (key:sub(1, 5) == "weed_")
        or (key:sub(1, 6) == "joint_")
    if not isWeedFamily then
        return info
    end

    local meta = {}
    if type(info) == "table" then
        for k, v in pairs(info) do
            meta[k] = v
        end
    end

    local explicitStrain = normalizeStrainItemKey(meta.strain_key or meta.strain or meta.source_strain or meta.harvest_strain)
    local labelStrain = normalizeStrainItemKey(getMetadataValueCaseInsensitive(meta, "strainLabel", "strain_label", "strain_name", "strainName"))
    local parentStrain = normalizeStrainItemKey(resolveStrainKeyFromInfo(itemName, meta, ""))
    local strainKey = explicitStrain

    -- For mixed marijuana outputs, prefer explicit strain labels when present.
    if key == "marijuana" and labelStrain ~= "" then
        strainKey = labelStrain
    end
    if strainKey == "" and parentStrain ~= "" then
        strainKey = parentStrain
    end
    if strainKey == "" then
        strainKey = normalizeStrainItemKey(itemName)
    end
    if key == "weed_seeds" and strainKey == "" then
        strainKey = normalizeStrainItemKey(meta.parent_female or meta.parent_male or meta.pollinated_by)
    end
    if key == "weed_seeds" and strainKey == "" then
        strainKey = getRandomConfiguredMetadataStrain()
    end
    if key == "marijuana" and strainKey == "" then
        strainKey = "weed_ogkush"
    end
    if strainKey ~= "" then
        meta.strain_key = strainKey
        meta.strain = strainKey
        meta.strain_name = meta.strain_name or prettyLabelFromStrainKey(strainKey)
    end

    local marketValue, itemClass, quality, generation = computeMarketPriceFromMetadata(itemName, meta)
    meta.hh_item_class = meta.hh_item_class or itemClass
    meta.hh_quality = meta.hh_quality or quality
    meta.quality = tonumber(meta.quality) or quality
    meta.generation = math.max(1, math.floor(tonumber(meta.generation) or generation))
    meta.market_value = math.max(1, math.floor(tonumber(meta.market_value) or marketValue))
    meta.sell_price = math.max(1, math.floor(tonumber(meta.sell_price) or meta.market_value))
    meta.buy_price = math.max(1, math.floor(tonumber(meta.buy_price) or math.floor(meta.market_value * 0.6 + 0.5)))
    meta.hh_dynamic_pricing = true

    return meta
end

local function getItemAmount(player, itemName)
    if not player then return 0 end
    local target = tostring(itemName or "")
    if target == "" then return 0 end

    local total = 0
    local items = player.PlayerData and player.PlayerData.items or nil
    if type(items) == "table" then
        for _, entry in pairs(items) do
            if type(entry) == "table" and tostring(entry.name or "") == target then
                total = total + math.max(0, math.floor(tonumber(entry.amount or entry.count) or 0))
            end
        end
    end

    if total > 0 then
        return total
    end

    if not player.Functions or not player.Functions.GetItemByName then
        return 0
    end

    local item = player.Functions.GetItemByName(target)
    if not item then return 0 end
    return math.max(0, math.floor(tonumber(item.amount or item.count) or 0))
end

local function hasItem(player, itemName, amount)
    amount = tonumber(amount) or 1
    return getItemAmount(player, itemName) >= amount
end

local function hasMethRequirements(player, req)
    local a = getItemAmount(player, "acetone")
    local p = getItemAmount(player, "phosphoric_acid")
    local s = getItemAmount(player, "sudafed")
    if a < req.acetone or p < req.phosphoric_acid or s < req.sudafed then
        return false, ("Need %dx acetone, %dx phosphoric_acid, %dx sudafed"):format(req.acetone, req.phosphoric_acid, req.sudafed)
    end
    return true, nil
end

local function cloneInfoTable(input)
    local out = {}
    if type(input) ~= "table" then
        return out
    end
    for k, v in pairs(input) do
        out[k] = v
    end
    return out
end

local function addItem(player, itemName, amount, src, info)
    if not player then return false end
    amount = tonumber(amount) or 1
    if amount < 1 then return false end

    local itemInfo = enrichMetadataForEconomy(itemName, info or {})
    local sharedItem = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemName] or nil
    local isUnique = type(sharedItem) == "table" and sharedItem.unique == true

    if isUnique then
        -- Ensure unique items always create separate inventory entries/slots.
        for i = 1, amount do
            local uniqueInfo = cloneInfoTable(itemInfo)
            uniqueInfo.hh_instance_id = ("%s:%s:%d:%d:%d"):format(
                tostring(itemName),
                tostring(src or 0),
                os.time(),
                math.random(100000, 999999),
                i
            )

            local okOne = player.Functions.AddItem(itemName, 1, false, uniqueInfo)
            if not okOne then
                return false
            end
            if src and itemExists(itemName) then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[itemName], "add", 1)
            end
        end
        return true
    end

    local ok = player.Functions.AddItem(itemName, amount, false, itemInfo)
    if ok and src and itemExists(itemName) then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[itemName], "add", amount)
    end
    return ok == true
end

local function canAddItemNow(src, itemName, amount, info, removeSlot, removeCount)
    local playerSrc = tonumber(src)
    local item = tostring(itemName or "")
    local count = math.max(0, math.floor(tonumber(amount) or 0))
    if playerSrc == nil or playerSrc <= 0 or item == "" or count < 1 then
        return true, nil
    end

    local slotId = tonumber(removeSlot)
    local takeCount = math.max(0, math.floor(tonumber(removeCount) or 0))

    if GetResourceState('qb-inventory') ~= 'started' or not exports['qb-inventory'] then
        return true, nil
    end

    if slotId and takeCount > 0 then
        local Player = getPlayer(playerSrc)
        if Player and Player.PlayerData and type(Player.PlayerData.items) == "table" then
            local currentItems = Player.PlayerData.items
            local removedEntry = currentItems[slotId]
            if type(removedEntry) == "table" then
                local removedAmount = math.max(0, math.floor(tonumber(removedEntry.amount) or 0))
                local removedWeightPerItem = tonumber(removedEntry.weight) or 0
                local removedWeight = removedWeightPerItem * math.min(removedAmount, takeCount)

                local addSharedItem = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[tostring(item):lower()] or nil
                if type(addSharedItem) ~= "table" then
                    return false, "item"
                end

                local addWeightPerItem = tonumber(addSharedItem.weight) or 0
                if (tostring(item):lower() == "marijuana" or tostring(item):lower() == "cannabis0") and type(info) == "table" then
                    local unitOz = tonumber(info.unit_oz or info.oz_per_unit or info.ounces_per_unit)
                    local weightPerOunce = tonumber(info.weight_per_ounce or info.raw_weight_per_ounce) or 5000
                    if unitOz and unitOz > 0 and weightPerOunce > 0 then
                        addWeightPerItem = math.max(1, math.floor((unitOz * weightPerOunce) + 0.5))
                    end
                end
                local addedWeight = addWeightPerItem * count

                local totalWeightOk, totalWeight = pcall(function()
                    return exports['qb-inventory']:GetTotalWeight(currentItems)
                end)
                local maxWeightOk, maxWeight = pcall(function()
                    return exports['qb-inventory']:GetPlayerMaxWeight(playerSrc)
                end)
                if totalWeightOk and maxWeightOk then
                    local netWeight = (tonumber(totalWeight) or 0) - removedWeight + addedWeight
                    if netWeight > (tonumber(maxWeight) or 0) then
                        return false, "weight"
                    end
                end

                local slotsOk, slotsUsed, maxSlots = pcall(function()
                    return exports['qb-inventory']:GetSlots(playerSrc)
                end)
                if slotsOk then
                    local freedSlot = removedAmount <= takeCount
                    if (tonumber(slotsUsed) or 0) >= (tonumber(maxSlots) or 0) and not freedSlot then
                        local canStack = false
                        for currentSlot, currentItem in pairs(currentItems) do
                            if tonumber(currentSlot) ~= slotId and type(currentItem) == "table" and tostring(currentItem.name or ""):lower() == tostring(item):lower() then
                                canStack = true
                                break
                            end
                        end
                        if not canStack then
                            return false, "slots"
                        end
                    end
                end

                return true, nil
            end
        end
    end

    local ok, canAdd, reason = pcall(function()
        return exports['qb-inventory']:CanAddItem(playerSrc, item, count, info)
    end)
    if ok then
        return canAdd == true, reason
    end

    return true, nil
end

exports('ComputeWeedMetadataPrice', function(itemName, info)
    local meta = enrichMetadataForEconomy(itemName, info or {})
    local sell = tonumber(type(meta) == "table" and meta.sell_price or nil) or 0
    local buy = tonumber(type(meta) == "table" and meta.buy_price or nil) or 0
    return {
        sellPrice = math.max(0, math.floor(sell)),
        buyPrice = math.max(0, math.floor(buy)),
        metadata = meta
    }
end)

exports('BuildWeedMetadata', function(itemName, info)
    return enrichMetadataForEconomy(itemName, info or {})
end)

local function removeItem(player, itemName, amount, src)
    if not player then return false end
    amount = tonumber(amount) or 1
    local ok = player.Functions.RemoveItem(itemName, amount)
    if ok and src and itemExists(itemName) then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[itemName], "remove", amount)
    end
    return ok == true
end

local function removeItemBySlot(player, itemName, amount, slot, src)
    if not player then return false end
    amount = tonumber(amount) or 1
    slot = tonumber(slot)

    local expected = tostring(itemName or "")
    local currentSlotName = ""
    local items = player.PlayerData and player.PlayerData.items or {}
    if type(items) == "table" and slot then
        local direct = items[slot]
        if type(direct) == "table" and tostring(direct.name or "") ~= "" then
            currentSlotName = tostring(direct.name)
        else
            for _, entry in pairs(items) do
                if type(entry) == "table" and tonumber(entry.slot) == slot then
                    currentSlotName = tostring(entry.name or "")
                    break
                end
            end
        end
    end

    local ok
    if currentSlotName ~= "" and currentSlotName ~= expected then
        if mixDebugEnabled then
            mixDebugLog(src, ("removeItemBySlot mismatch slot=%s expected=%s found=%s; fallback remove by name"):format(
                tostring(slot), tostring(expected), tostring(currentSlotName)
            ))
        end
        ok = player.Functions.RemoveItem(itemName, amount)
    else
        ok = player.Functions.RemoveItem(itemName, amount, slot)
    end

    if ok and src and itemExists(itemName) then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[itemName], "remove", amount)
    end
    return ok == true
end

local function getInventoryItems(player)
    local out = {}
    local items = player and player.PlayerData and player.PlayerData.items or nil
    if type(items) ~= "table" then
        return out
    end

    for slotKey, entry in pairs(items) do
        if type(entry) == "table" and tostring(entry.name or "") ~= "" then
            local slot = tonumber(entry.slot) or tonumber(slotKey) or 0
            out[#out + 1] = {
                name = tostring(entry.name),
                amount = math.max(0, math.floor(tonumber(entry.amount or entry.count) or 0)),
                slot = slot,
                info = type(entry.info) == "table" and entry.info or {}
            }
        end
    end

    table.sort(out, function(a, b) return a.slot < b.slot end)
    return out
end

local function safeWeedOzNumber(value)
    local n = tonumber(value)
    if not n then
        return nil
    end
    return math.floor((n * 100) + 0.5) / 100
end

local function resolveWeedOzUnitAndTotal(item)
    local info = type(item and item.info) == "table" and item.info or {}
    local amount = math.max(1, math.floor(tonumber(item and item.amount) or 1))

    local unitOz = safeWeedOzNumber(getMetadataValueCaseInsensitive(info, "unit_oz", "oz_per_unit", "ounces_per_unit"))
    local totalOz = safeWeedOzNumber(getMetadataValueCaseInsensitive(info, "ounces", "total_ounces"))
    if (not unitOz or unitOz <= 0) and totalOz and totalOz > 0 then
        unitOz = safeWeedOzNumber(totalOz / amount)
    end

    return unitOz, totalOz
end

local function buildMarijuanaSnapshot(player)
    local rows = {}
    local hashParts = {}
    local totalAmount = 0
    local totalOz = 0.0

    for _, inv in ipairs(getInventoryItems(player)) do
        if tostring(inv.name or "") == "marijuana" and math.max(0, math.floor(tonumber(inv.amount) or 0)) > 0 then
            local info = type(inv.info) == "table" and inv.info or {}
            local amount = math.max(0, math.floor(tonumber(inv.amount) or 0))
            local slot = math.max(0, math.floor(tonumber(inv.slot) or 0))
            local unitOz, itemTotalOz = resolveWeedOzUnitAndTotal(inv)
            local resolvedTotalOz = itemTotalOz
            if not resolvedTotalOz and unitOz and unitOz > 0 then
                resolvedTotalOz = safeWeedOzNumber(unitOz * amount)
            end
            local strain = resolveStrainKeyFromInfo("marijuana", info)
            local quality = safeWeedOzNumber(getMetadataValueCaseInsensitive(info, "quality", "hh_quality", "hh_quality_percent"))

            totalAmount = totalAmount + amount
            totalOz = totalOz + (tonumber(resolvedTotalOz) or 0.0)

            local line = ("slot=%s amount=%d unit_oz=%s total_oz=%s strain=%s quality=%s has_unit=%s has_total=%s pressed_change=%s"):format(
                tostring(slot),
                amount,
                tostring(unitOz or "nil"),
                tostring(resolvedTotalOz or "nil"),
                tostring(strain),
                tostring(quality or "nil"),
                tostring(getMetadataValueCaseInsensitive(info, "unit_oz", "oz_per_unit", "ounces_per_unit") ~= nil),
                tostring(getMetadataValueCaseInsensitive(info, "ounces", "total_ounces") ~= nil),
                tostring(info.pressed_change == true)
            )

            rows[#rows + 1] = line
            hashParts[#hashParts + 1] = ("%s|%d|%s|%s|%s|%s|%s"):format(
                tostring(slot),
                amount,
                tostring(unitOz or "nil"),
                tostring(resolvedTotalOz or "nil"),
                tostring(strain),
                tostring(quality or "nil"),
                tostring(info.pressed_change == true)
            )
        end
    end

    table.sort(rows)
    table.sort(hashParts)
    local hash = table.concat(hashParts, "||")
    return {
        hash = hash,
        rows = rows,
        slots = #rows,
        amount = totalAmount,
        ounces = math.floor((totalOz * 100) + 0.5) / 100
    }
end

local function logMarijuanaSnapshot(debugSrc, targetSrc, player, tag, forceRows)
    local snap = buildMarijuanaSnapshot(player)
    weedOzDebugLog(debugSrc, ("%s target=%s slots=%d amount=%d total_oz=%s hash_len=%d"):format(
        tostring(tag or "snapshot"),
        getDebugSourceLabel(targetSrc),
        tonumber(snap.slots) or 0,
        tonumber(snap.amount) or 0,
        tostring(snap.ounces),
        string.len(snap.hash or "")
    ), true)

    if weedOzDebugVerbose or forceRows then
        if #snap.rows == 0 then
            weedOzDebugLog(debugSrc, "  <no marijuana stacks>", true)
        else
            for _, line in ipairs(snap.rows) do
                weedOzDebugLog(debugSrc, "  " .. line, true)
            end
        end
    end

    return snap
end

local function getFirstItemInfoByName(player, itemName)
    local target = tostring(itemName or "")
    if target == "" then
        return {}
    end

    for _, item in ipairs(getInventoryItems(player)) do
        if item.name == target then
            return type(item.info) == "table" and item.info or {}
        end
    end

    return {}
end

local function findSeedItemForPlanting(player, seedItems)
    if type(seedItems) ~= "table" or #seedItems < 1 then
        return nil, nil, {}
    end

    local allowed = {}
    for _, itemName in ipairs(seedItems) do
        local key = tostring(itemName or "")
        if key ~= "" then
            allowed[key] = true
        end
    end

    local fallbackChoice = nil
    for _, item in ipairs(getInventoryItems(player)) do
        local name = tostring(item.name or "")
        if allowed[name] and tonumber(item.amount or 0) > 0 then
            local info = type(item.info) == "table" and item.info or {}
            local hasMetadataStrain = tostring(getMetadataValueCaseInsensitive(info, "strain", "strain_key", "source_strain") or "") ~= ""
            if hasMetadataStrain then
                return name, item.slot, info
            end
            if not fallbackChoice then
                fallbackChoice = { name = name, slot = item.slot, info = info }
            end
        end
    end

    if fallbackChoice then
        return fallbackChoice.name, fallbackChoice.slot, fallbackChoice.info
    end

    return nil, nil, {}
end

local function consumeItemAcrossSlots(player, itemName, amount, src)
    local target = tostring(itemName or "")
    local remaining = math.max(0, math.floor(tonumber(amount) or 0))
    if target == "" or remaining < 1 then
        return false
    end

    for _, item in ipairs(getInventoryItems(player)) do
        if item.name == target and remaining > 0 then
            local take = math.min(remaining, math.max(0, math.floor(tonumber(item.amount) or 0)))
            if take > 0 then
                if not removeItemBySlot(player, target, take, item.slot, src) then
                    return false
                end
                remaining = remaining - take
            end
        end
    end

    return remaining <= 0
end

local function getCannabisStrainTotals(player)
    local totals = {}
    for _, item in ipairs(getInventoryItems(player)) do
        if item.name == "cannabis0" and item.amount > 0 then
            local info = item.info or {}
            local strain = tostring(getMetadataValueCaseInsensitive(info, "strain", "strain_key", "source_strain") or "weed_ogkush"):lower()
            if strain == "" then strain = "weed_ogkush" end
            local quality = tonumber(getMetadataValueCaseInsensitive(info, "quality", "hh_quality", "hh_quality_percent")) or 50

            local bucket = totals[strain]
            if not bucket then
                bucket = {
                    count = 0,
                    qualityWeighted = 0,
                    qualityCount = 0,
                    slots = {}
                }
                totals[strain] = bucket
            end

            bucket.count = bucket.count + item.amount
            bucket.qualityWeighted = bucket.qualityWeighted + (quality * item.amount)
            bucket.qualityCount = bucket.qualityCount + item.amount
            bucket.slots[#bucket.slots + 1] = {
                slot = item.slot,
                amount = item.amount
            }
        end
    end
    return totals
end

local function pickCannabisStrainForPound(player, requiredCount)
    local totals = getCannabisStrainTotals(player)
    local bestStrain = nil
    local bestCount = 0
    for strain, data in pairs(totals) do
        local count = math.max(0, math.floor(tonumber(data.count) or 0))
        if count >= requiredCount and count > bestCount then
            bestStrain = strain
            bestCount = count
        end
    end
    return bestStrain, totals
end

local function consumeCannabisStrain(player, strain, requiredCount, src)
    local totals = getCannabisStrainTotals(player)
    local bucket = totals[tostring(strain or ""):lower()]
    if not bucket then
        return false, "No strain data found", nil
    end
    if (tonumber(bucket.count) or 0) < requiredCount then
        return false, ("Need %dx %s nuggets"):format(requiredCount, tostring(strain)), nil
    end

    local remaining = requiredCount
    for _, slotData in ipairs(bucket.slots or {}) do
        if remaining <= 0 then break end
        local take = math.min(remaining, math.max(0, math.floor(tonumber(slotData.amount) or 0)))
        if take > 0 then
            if not removeItemBySlot(player, "cannabis0", take, slotData.slot, src) then
                return false, "Failed to consume cannabis nuggets", nil
            end
            remaining = remaining - take
        end
    end

    if remaining > 0 then
        return false, "Failed to consume full pound", nil
    end

    local avgQuality = 50
    if (tonumber(bucket.qualityCount) or 0) > 0 then
        avgQuality = math.floor((tonumber(bucket.qualityWeighted) or 0) / (tonumber(bucket.qualityCount) or 1) + 0.5)
    end
    return true, nil, avgQuality
end

local function getItemUnitOunces(item)
    if type(item) ~= "table" then
        return 1.0
    end

    local info = type(item.info) == "table" and item.info or {}
    local amount = math.max(1, math.floor(tonumber(item.amount) or 1))
    local itemName = tostring(item.name or "")

    local unitFromMeta = tonumber(info.unit_oz) or tonumber(info.oz_per_unit) or tonumber(info.ounces_per_unit)
    local unitOz = unitFromMeta
    if not unitOz and tonumber(info.ounces) and tonumber(info.ounces) > 0 then
        unitOz = tonumber(info.ounces) / amount
    end
    if not unitOz or unitOz <= 0 then
        unitOz = 1.0
    end

    if unitOz < 0.01 then
        unitOz = 0.01
    end
    if unitOz > 16.0 then
        unitOz = 16.0
    end

    if weedOzDebugEnabled and itemName == "marijuana" and not unitFromMeta then
        weedOzDebugLog(0, ("unit_fallback slot=%s amount=%d item=%s fallback_unit=%s raw_ounces=%s has_total=%s has_unit=%s"):format(
            tostring(item.slot),
            amount,
            tostring(itemName),
            tostring(unitOz),
            tostring(info.ounces),
            tostring(info.total_ounces ~= nil),
            tostring(info.unit_oz ~= nil or info.oz_per_unit ~= nil or info.ounces_per_unit ~= nil)
        ))
    end

    return math.floor((unitOz * 100) + 0.5) / 100
end

local function getSegmentUnitAndConsumedOunces(segmentCount, segmentInfo, segmentStackCount)
    local count = math.max(0, math.floor(tonumber(segmentCount) or 0))
    if count < 1 then
        return 0.0, 0.0
    end

    local info = type(segmentInfo) == "table" and segmentInfo or {}
    local stackCount = math.max(count, math.floor(tonumber(segmentStackCount) or 0))

    local unitOz = tonumber(getMetadataValueCaseInsensitive(info, "unit_oz", "oz_per_unit", "ounces_per_unit"))
    local totalOz = tonumber(getMetadataValueCaseInsensitive(info, "ounces", "total_ounces"))

    if (not unitOz or unitOz <= 0) and totalOz and totalOz > 0 then
        unitOz = totalOz / math.max(1, stackCount)
    end
    if not unitOz or unitOz <= 0 then
        unitOz = 1.0
    end
    if unitOz < 0.01 then
        unitOz = 0.01
    end
    if unitOz > 16.0 then
        unitOz = 16.0
    end
    unitOz = math.floor((unitOz * 100) + 0.5) / 100

    local consumedOz
    if totalOz and totalOz > 0 then
        consumedOz = (totalOz / math.max(1, stackCount)) * count
    else
        consumedOz = unitOz * count
    end
    consumedOz = math.floor((consumedOz * 100) + 0.5) / 100
    if consumedOz < 0 then
        consumedOz = 0
    end

    return unitOz, consumedOz
end

local function normalizeMetadataQualityValue(value)
    local quality = tonumber(value) or 0
    if quality < 0 then quality = 0 end
    if quality > 100 then quality = 100 end
    return math.floor((quality * 100) + 0.5) / 100
end

local WeedBrickMetadataIgnoreKeys = {
    stack_amount = true,
    stack_total = true,
    total_ounces = true,
    total_buds = true,
    buds = true,
    bud_count = true,
    ounces = true,
    press_source_total_oz_before = true,
    press_required_oz = true,
    press_raw_removed_oz = true,
    press_change_oz = true,
    press_net_consumed_oz = true,
    press_remaining_oz_after = true,
    press_selected_units = true,
    press_selection = true,
    ["Source Before (oz)"] = true,
    ["Required (oz)"] = true,
    ["Raw Removed (oz)"] = true,
    ["Change Returned (oz)"] = true,
    ["Net Used (oz)"] = true,
    ["Leftover (oz)"] = true,
    ["Selected Units"] = true,
    ["Press Breakdown"] = true
}

local function encodeWeedBrickMetadataValue(value, depth)
    depth = tonumber(depth) or 0
    local valueType = type(value)
    if valueType == "nil" then return "nil" end
    if valueType == "boolean" then
        return value and "true" or "false"
    end
    if valueType == "number" then
        return tostring(math.floor((value * 10000) + 0.5) / 10000)
    end
    if valueType == "string" then
        return value
    end
    if valueType ~= "table" then
        return tostring(value)
    end
    if depth >= 3 then
        return "<table>"
    end

    local maxIndex = 0
    local keyCount = 0
    local isArray = true
    for key in pairs(value) do
        keyCount = keyCount + 1
        if type(key) ~= "number" or key < 1 or key ~= math.floor(key) then
            isArray = false
            break
        end
        if key > maxIndex then
            maxIndex = key
        end
    end
    if isArray and maxIndex ~= keyCount then
        isArray = false
    end

    if isArray then
        local parts = {}
        for idx = 1, maxIndex do
            parts[#parts + 1] = encodeWeedBrickMetadataValue(value[idx], depth + 1)
        end
        return "[" .. table.concat(parts, ",") .. "]"
    end

    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = tostring(key)
    end
    table.sort(keys)
    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] = key .. "=" .. encodeWeedBrickMetadataValue(value[key], depth + 1)
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function buildWeedBrickMetadataSignature(itemName, info)
    local data = type(info) == "table" and info or {}
    local normalizedItem = tostring(itemName or ""):lower()
    local keys = {}
    for key in pairs(data) do
        local keyName = tostring(key or "")
        local keyNameLower = keyName:lower()
        if keyName ~= "" and not WeedBrickMetadataIgnoreKeys[keyName] and not WeedBrickMetadataIgnoreKeys[keyNameLower] then
            keys[#keys + 1] = keyName
        end
    end
    table.sort(keys)

    local parts = { normalizedItem }
    for _, keyName in ipairs(keys) do
        parts[#parts + 1] = keyName .. "=" .. encodeWeedBrickMetadataValue(data[keyName], 0)
    end
    return table.concat(parts, "|")
end

local function buildWeedBrickBucketKey(itemName, info, strainKey, quality)
    return tostring(strainKey or "weed_ogkush")
end

local function buildWeedBrickSlots(player, allowedSet, preferredStrain)
    local byBucket = {}

    for _, item in ipairs(getInventoryItems(player)) do
        local itemName = tostring(item.name or "")
        if itemName ~= "" then
            local itemKey = tostring(itemName):lower()
            -- Brick press input must be marijuana only to avoid recursive brick->brick loops.
            if itemKey ~= "marijuana" then
                goto continue
            end

            local info = type(item.info) == "table" and item.info or {}
            local strainKey = resolveStrainKeyFromInfo(itemName, info)
            local allowed = (not allowedSet)
                or (allowedSet[itemName] == true)
                or (allowedSet[strainKey] == true)
                or (itemName == "marijuana")

            if allowed and ((not preferredStrain) or (strainKey == preferredStrain)) then
                local unitOz = getItemUnitOunces(item)
                local unitCenti = math.max(1, math.floor((unitOz * 100) + 0.5))
                local amount = math.max(0, math.floor(tonumber(item.amount) or 0))
                if amount > 0 then
                    local quality = normalizeMetadataQualityValue(getMetadataValueCaseInsensitive(info, "quality", "hh_quality", "hh_quality_percent") or 50)
                    local signature = buildWeedBrickMetadataSignature(itemName, info)
                    local bucketKey = buildWeedBrickBucketKey(itemName, info, strainKey, quality)
                    local bucket = byBucket[bucketKey]
                    if not bucket then
                        bucket = {
                            key = bucketKey,
                            itemName = itemName,
                            strainKey = strainKey,
                            quality = quality,
                            signature = signature,
                            qualityWeighted = 0,
                            qualityUnits = 0,
                            variants = {},
                            regularSlots = 0,
                            pressedChangeSlots = 0,
                            totalCenti = 0,
                            slots = {}
                        }
                        byBucket[bucketKey] = bucket
                    end

                    local pressedChange = info.pressed_change == true
                    local slotData = {
                        slot = item.slot,
                        itemName = itemName,
                        strainKey = strainKey,
                        amount = amount,
                        unitOz = unitOz,
                        unitCenti = unitCenti,
                        quality = quality,
                        signature = signature,
                        privateSource = (info.hh_private_shell == true or info.private_shell == true),
                        pressedChange = pressedChange
                    }
                    bucket.totalCenti = bucket.totalCenti + (amount * unitCenti)
                    bucket.qualityWeighted = bucket.qualityWeighted + (quality * amount)
                    bucket.qualityUnits = bucket.qualityUnits + amount
                    bucket.variants[signature] = (bucket.variants[signature] or 0) + 1
                    bucket.slots[#bucket.slots + 1] = slotData
                    if pressedChange then
                        bucket.pressedChangeSlots = bucket.pressedChangeSlots + 1
                    else
                        bucket.regularSlots = bucket.regularSlots + 1
                    end
                end
            end
        end
        ::continue::
    end

    for _, bucket in pairs(byBucket) do
        if (tonumber(bucket.qualityUnits) or 0) > 0 then
            bucket.quality = math.floor(((bucket.qualityWeighted or 0) / bucket.qualityUnits) + 0.5)
        end
        local variantCount = 0
        for _ in pairs(bucket.variants or {}) do
            variantCount = variantCount + 1
        end
        if variantCount > 1 then
            bucket.signature = ("mixed:%d"):format(variantCount)
        end
        table.sort(bucket.slots, function(a, b)
            local aPressed = a.pressedChange == true
            local bPressed = b.pressedChange == true
            if aPressed ~= bPressed then
                return not aPressed
            end
            if a.unitCenti == b.unitCenti then
                return (tonumber(a.slot) or 0) < (tonumber(b.slot) or 0)
            end
            return (tonumber(a.unitCenti) or 0) < (tonumber(b.unitCenti) or 0)
        end)
    end

    return byBucket
end

local function buildWeedBrickAllowedSet()
    local allowedSet = {}
    local allowedPool = (((Config or {}).DrugItems or {}).WeedBrickInputStrains)
        or (((Config or {}).DrugItems or {}).WeedBrickStrains)
        or (((Config or {}).DrugItems or {}).ProcessedWeedStrains)
        or {}
    for _, itemName in ipairs(allowedPool) do
        allowedSet[tostring(itemName)] = true
    end
    return allowedSet
end

local function summarizeWeedBrickBuckets(buckets, targetCenti, includeSlots)
    local rows = {}
    for bucketKey, bucket in pairs(buckets or {}) do
        local totalCenti = math.max(0, math.floor(tonumber(bucket and bucket.totalCenti) or 0))
        local slots = (bucket and bucket.slots) or {}
        rows[#rows + 1] = {
            bucketKey = tostring(bucketKey or "unknown"),
            strain = tostring((bucket and bucket.strainKey) or "unknown"),
            quality = tonumber(bucket and bucket.quality) or 0,
            regularSlots = math.max(0, math.floor(tonumber(bucket and bucket.regularSlots) or 0)),
            pressedChangeSlots = math.max(0, math.floor(tonumber(bucket and bucket.pressedChangeSlots) or 0)),
            signature = tostring((bucket and bucket.signature) or ""),
            totalCenti = totalCenti,
            possibleBricks = math.floor(totalCenti / math.max(1, targetCenti)),
            slots = slots
        }
    end

    table.sort(rows, function(a, b)
        return (a.totalCenti or 0) > (b.totalCenti or 0)
    end)

    local lines = {}
    for _, row in ipairs(rows) do
        lines[#lines + 1] = ("%s q=%.2f total=%soz possible=%d slots=%d regular=%d change=%d sig=%s"):format(
            tostring(row.strain),
            tonumber(row.quality) or 0,
            formatCentiOz(row.totalCenti),
            tonumber(row.possibleBricks) or 0,
            #(row.slots or {}),
            tonumber(row.regularSlots) or 0,
            tonumber(row.pressedChangeSlots) or 0,
            tostring(row.signature):sub(1, 96)
        )
        if includeSlots == true then
            for _, slotData in ipairs(row.slots or {}) do
                lines[#lines + 1] = ("  slot=%s item=%s count=%d unit=%s quality=%s pressed_change=%s sig=%s"):format(
                    tostring(slotData.slot),
                    tostring(slotData.itemName),
                    math.max(0, math.floor(tonumber(slotData.amount) or 0)),
                    tostring(slotData.unitOz),
                    tostring(slotData.quality),
                    tostring(slotData.pressedChange == true),
                    tostring(slotData.signature):sub(1, 96)
                )
            end
        end
    end
    return lines, rows
end

local function solveExactWeedBrickByStrain(strainBucket, targetCenti)
    if type(strainBucket) ~= "table" or type(strainBucket.slots) ~= "table" then
        return nil
    end
    if (tonumber(strainBucket.totalCenti) or 0) < targetCenti then
        return nil
    end

    local slots = {}
    for _, slotData in ipairs(strainBucket.slots or {}) do
        slots[#slots + 1] = slotData
    end
    table.sort(slots, function(a, b)
        local aPressed = a.pressedChange == true
        local bPressed = b.pressedChange == true
        if aPressed ~= bPressed then
            return not aPressed
        end
        if a.unitCenti == b.unitCenti then
            return (tonumber(a.slot) or 0) < (tonumber(b.slot) or 0)
        end
        return (tonumber(a.unitCenti) or 0) < (tonumber(b.unitCenti) or 0)
    end)

    local chunks = {}
    for _, slotData in ipairs(slots) do
        local remaining = math.max(0, math.floor(tonumber(slotData.amount) or 0))
        local take = 1
        while remaining > 0 do
            local chunkCount = math.min(take, remaining)
            local chunkCenti = chunkCount * math.max(1, math.floor(tonumber(slotData.unitCenti) or 1))
            if chunkCenti <= targetCenti then
                chunks[#chunks + 1] = {
                    slot = slotData.slot,
                    count = chunkCount,
                    centi = chunkCenti,
                    unitCenti = slotData.unitCenti,
                    quality = slotData.quality
                }
            end
            remaining = remaining - chunkCount
            take = take * 2
        end
    end

    local reachable = {}
    local fromSum = {}
    local fromChunk = {}
    reachable[0] = true

    for idx, chunk in ipairs(chunks) do
        local weight = chunk.centi
        for sum = targetCenti, weight, -1 do
            if not reachable[sum] and reachable[sum - weight] then
                reachable[sum] = true
                fromSum[sum] = sum - weight
                fromChunk[sum] = idx
            end
        end
        if reachable[targetCenti] then
            break
        end
    end

    if not reachable[targetCenti] then
        return nil
    end

    local perSlotCounts = {}
    local sum = targetCenti
    while sum > 0 do
        local chunkIdx = fromChunk[sum]
        if not chunkIdx then
            return nil
        end
        local chunk = chunks[chunkIdx]
        perSlotCounts[chunk.slot] = (perSlotCounts[chunk.slot] or 0) + chunk.count
        sum = fromSum[sum] or 0
    end

    local selection = {}
    local weightedQuality = 0
    local weightedCount = 0
    local consumedCenti = 0
    for _, slotData in ipairs(slots) do
        local takeCount = math.max(0, math.floor(tonumber(perSlotCounts[slotData.slot]) or 0))
        if takeCount > 0 then
            selection[#selection + 1] = {
                slot = slotData.slot,
                itemName = slotData.itemName,
                count = takeCount,
                unitCenti = slotData.unitCenti,
                quality = slotData.quality,
                strain = slotData.strainKey,
                signature = slotData.signature,
                privateSource = slotData.privateSource == true,
                pressedChange = slotData.pressedChange == true
            }
            consumedCenti = consumedCenti + (takeCount * slotData.unitCenti)
            weightedQuality = weightedQuality + (slotData.quality * takeCount)
            weightedCount = weightedCount + takeCount
        end
    end

    if consumedCenti ~= targetCenti then
        return nil
    end

    local avgQuality = 50
    if weightedCount > 0 then
        avgQuality = math.floor((weightedQuality / weightedCount) + 0.5)
    end

    return {
        selection = selection,
        consumedCenti = consumedCenti,
        avgQuality = avgQuality
    }
end

local function solveSplitWeedBrickByStrain(strainBucket, targetCenti)
    if type(strainBucket) ~= "table" or type(strainBucket.slots) ~= "table" then
        return nil
    end
    if (tonumber(strainBucket.totalCenti) or 0) < targetCenti then
        return nil
    end

    local slots = {}
    for _, slotData in ipairs(strainBucket.slots) do
        slots[#slots + 1] = {
            slot = slotData.slot,
            itemName = slotData.itemName,
            strainKey = slotData.strainKey,
            amount = math.max(0, math.floor(tonumber(slotData.amount) or 0)),
            unitCenti = math.max(1, math.floor(tonumber(slotData.unitCenti) or 1)),
            quality = tonumber(slotData.quality) or 50,
            signature = slotData.signature,
            privateSource = slotData.privateSource == true,
            pressedChange = slotData.pressedChange == true
        }
    end
    table.sort(slots, function(a, b)
        if (a.pressedChange == true) ~= (b.pressedChange == true) then
            return a.pressedChange ~= true
        end
        if a.unitCenti == b.unitCenti then
            return a.slot < b.slot
        end
        return a.unitCenti < b.unitCenti
    end)

    local remaining = targetCenti
    local perSlot = {}
    local weightedQuality = 0
    local weightedCount = 0
    local consumedCenti = 0

    for _, slotData in ipairs(slots) do
        if remaining <= 0 then break end
        local maxTake = math.min(slotData.amount, math.floor(remaining / slotData.unitCenti))
        if maxTake > 0 then
            perSlot[slotData.slot] = maxTake
            remaining = remaining - (maxTake * slotData.unitCenti)
            consumedCenti = consumedCenti + (maxTake * slotData.unitCenti)
            weightedQuality = weightedQuality + (slotData.quality * maxTake)
            weightedCount = weightedCount + maxTake
            slotData.amount = slotData.amount - maxTake
        end
    end

    local changeCenti = 0
    if remaining > 0 then
        local topOff = nil
        for _, slotData in ipairs(slots) do
            if slotData.amount > 0 then
                topOff = slotData
                break
            end
        end
        if not topOff then
            return nil
        end

        perSlot[topOff.slot] = (perSlot[topOff.slot] or 0) + 1
        consumedCenti = consumedCenti + topOff.unitCenti
        weightedQuality = weightedQuality + topOff.quality
        weightedCount = weightedCount + 1
        changeCenti = consumedCenti - targetCenti
        if changeCenti < 0 then
            return nil
        end
    end

    local selection = {}
    for _, slotData in ipairs(slots) do
        local take = math.max(0, math.floor(tonumber(perSlot[slotData.slot]) or 0))
        if take > 0 then
            selection[#selection + 1] = {
                slot = slotData.slot,
                itemName = slotData.itemName,
                count = take,
                unitCenti = slotData.unitCenti,
                quality = slotData.quality,
                strain = slotData.strainKey,
                signature = slotData.signature,
                privateSource = slotData.privateSource == true,
                pressedChange = slotData.pressedChange == true
            }
        end
    end

    local avgQuality = 50
    if weightedCount > 0 then
        avgQuality = math.floor((weightedQuality / weightedCount) + 0.5)
    end

    return {
        selection = selection,
        consumedCenti = consumedCenti,
        avgQuality = avgQuality,
        changeCenti = changeCenti
    }
end

function HH_solveSplitWeedBrickAcrossBuckets(buckets, targetCenti)
    if type(buckets) ~= "table" then
        return nil
    end

    local slots = {}
    local totalAvailableCenti = 0
    for _, bucket in pairs(buckets) do
        for _, slotData in ipairs((bucket and bucket.slots) or {}) do
            local amount = math.max(0, math.floor(tonumber(slotData.amount) or 0))
            local unitCenti = math.max(1, math.floor(tonumber(slotData.unitCenti) or 1))
            if amount > 0 then
                slots[#slots + 1] = {
                    slot = slotData.slot,
                    itemName = slotData.itemName,
                    strainKey = tostring(slotData.strainKey or "weed_ogkush"),
                    amount = amount,
                    unitCenti = unitCenti,
                    quality = tonumber(slotData.quality) or 50,
                    signature = slotData.signature,
                    privateSource = slotData.privateSource == true,
                    pressedChange = slotData.pressedChange == true
                }
                totalAvailableCenti = totalAvailableCenti + (amount * unitCenti)
            end
        end
    end

    if totalAvailableCenti < targetCenti then
        return nil
    end

    table.sort(slots, function(a, b)
        if (a.pressedChange == true) ~= (b.pressedChange == true) then
            return a.pressedChange ~= true
        end
        if a.unitCenti == b.unitCenti then
            if a.strainKey == b.strainKey then
                return (tonumber(a.slot) or 0) < (tonumber(b.slot) or 0)
            end
            return tostring(a.strainKey) < tostring(b.strainKey)
        end
        return a.unitCenti < b.unitCenti
    end)

    local remaining = targetCenti
    local perSlot = {}
    local weightedQuality = 0
    local weightedCount = 0
    local consumedCenti = 0
    local sources = {}

    for _, slotData in ipairs(slots) do
        if remaining <= 0 then break end
        local maxTake = math.min(slotData.amount, math.floor(remaining / slotData.unitCenti))
        if maxTake > 0 then
            perSlot[slotData.slot] = maxTake
            remaining = remaining - (maxTake * slotData.unitCenti)
            consumedCenti = consumedCenti + (maxTake * slotData.unitCenti)
            weightedQuality = weightedQuality + (slotData.quality * maxTake)
            weightedCount = weightedCount + maxTake
            slotData.amount = slotData.amount - maxTake
            sources[slotData.strainKey] = (sources[slotData.strainKey] or 0) + maxTake
        end
    end

    local changeCenti = 0
    if remaining > 0 then
        local topOff = nil
        for _, slotData in ipairs(slots) do
            if slotData.amount > 0 then
                topOff = slotData
                break
            end
        end
        if not topOff then
            return nil
        end

        perSlot[topOff.slot] = (perSlot[topOff.slot] or 0) + 1
        consumedCenti = consumedCenti + topOff.unitCenti
        weightedQuality = weightedQuality + topOff.quality
        weightedCount = weightedCount + 1
        sources[topOff.strainKey] = (sources[topOff.strainKey] or 0) + 1
        changeCenti = consumedCenti - targetCenti
        if changeCenti < 0 then
            return nil
        end
    end

    local selection = {}
    for _, slotData in ipairs(slots) do
        local take = math.max(0, math.floor(tonumber(perSlot[slotData.slot]) or 0))
        if take > 0 then
            selection[#selection + 1] = {
                slot = slotData.slot,
                itemName = slotData.itemName,
                count = take,
                unitCenti = slotData.unitCenti,
                quality = slotData.quality,
                strain = slotData.strainKey,
                signature = slotData.signature,
                privateSource = slotData.privateSource == true,
                pressedChange = slotData.pressedChange == true
            }
        end
    end

    local avgQuality = 50
    if weightedCount > 0 then
        avgQuality = math.floor((weightedQuality / weightedCount) + 0.5)
    end

    local dominantStrain = "weed_ogkush"
    local dominantCount = 0
    local sourceKinds = 0
    for strainKey, count in pairs(sources) do
        sourceKinds = sourceKinds + 1
        local normalizedCount = math.max(0, math.floor(tonumber(count) or 0))
        if normalizedCount > dominantCount then
            dominantCount = normalizedCount
            dominantStrain = tostring(strainKey or dominantStrain)
        end
    end

    return {
        selection = selection,
        consumedCenti = consumedCenti,
        avgQuality = avgQuality,
        changeCenti = changeCenti,
        totalCenti = totalAvailableCenti,
        strain = dominantStrain,
        sourceKinds = sourceKinds,
        sources = sources
    }
end

local function findWeedBrickSolution(player, requiredOunces, preferredStrain, debugSrc)
    local targetCenti = math.max(1, math.floor(((tonumber(requiredOunces) or 16) * 100) + 0.5))
    local allowedSet = buildWeedBrickAllowedSet()

    local buckets = buildWeedBrickSlots(player, allowedSet, preferredStrain)
    if brickPressDebugEnabled and brickPressDebugVerbose then
        local lines = summarizeWeedBrickBuckets(buckets, targetCenti, false)
        brickDebugLog(debugSrc, ("find solution target=%soz preferred=%s strains=%d"):format(
            formatCentiOz(targetCenti),
            tostring(preferredStrain or "any"),
            #lines
        ))
        for i = 1, math.min(#lines, 12) do
            brickDebugLog(debugSrc, lines[i])
        end
    end

    local candidates = {}
    for bucketKey, bucket in pairs(buckets) do
        if (tonumber(bucket.totalCenti) or 0) >= targetCenti then
            candidates[#candidates + 1] = {
                bucketKey = bucketKey,
                strain = tostring(bucket.strainKey or "weed_ogkush"),
                quality = tonumber(bucket.quality) or 0,
                regularSlots = math.max(0, math.floor(tonumber(bucket.regularSlots) or 0)),
                pressedChangeSlots = math.max(0, math.floor(tonumber(bucket.pressedChangeSlots) or 0)),
                totalCenti = tonumber(bucket.totalCenti) or 0
            }
        end
    end
    table.sort(candidates, function(a, b)
        local aRegular = (tonumber(a.regularSlots) or 0) > 0
        local bRegular = (tonumber(b.regularSlots) or 0) > 0
        if aRegular ~= bRegular then
            return aRegular
        end
        if (a.totalCenti or 0) == (b.totalCenti or 0) then
            return tostring(a.bucketKey or "") < tostring(b.bucketKey or "")
        end
        return (a.totalCenti or 0) > (b.totalCenti or 0)
    end)

    for _, candidate in ipairs(candidates) do
        local solved = solveExactWeedBrickByStrain(buckets[candidate.bucketKey], targetCenti)
        if solved then
            solved.strain = candidate.strain
            solved.bucketKey = candidate.bucketKey
            solved.bucketQuality = candidate.quality
            solved.targetCenti = targetCenti
            solved.totalCenti = candidate.totalCenti
            if brickPressDebugEnabled and brickPressDebugVerbose then
                brickDebugLog(debugSrc, ("exact solution strain=%s bucket=%s q=%.2f total=%soz consumed=%soz change=%soz"):format(
                    tostring(candidate.strain),
                    tostring(candidate.bucketKey):sub(1, 96),
                    tonumber(candidate.quality) or 0,
                    formatCentiOz(candidate.totalCenti),
                    formatCentiOz(solved.consumedCenti),
                    formatCentiOz(solved.changeCenti)
                ))
            end
            return solved
        end
    end

    for _, candidate in ipairs(candidates) do
        local solved = solveSplitWeedBrickByStrain(buckets[candidate.bucketKey], targetCenti)
        if solved then
            solved.strain = candidate.strain
            solved.bucketKey = candidate.bucketKey
            solved.bucketQuality = candidate.quality
            solved.targetCenti = targetCenti
            solved.totalCenti = candidate.totalCenti
            solved.exact = false
            if brickPressDebugEnabled and brickPressDebugVerbose then
                brickDebugLog(debugSrc, ("split solution strain=%s bucket=%s q=%.2f total=%soz consumed=%soz change=%soz"):format(
                    tostring(candidate.strain),
                    tostring(candidate.bucketKey):sub(1, 96),
                    tonumber(candidate.quality) or 0,
                    formatCentiOz(candidate.totalCenti),
                    formatCentiOz(solved.consumedCenti),
                    formatCentiOz(solved.changeCenti)
                ))
            end
            return solved
        end
    end

    -- Mixed-strain fallback: allow combining different strains as long as total ounces meet target.
    local mixedSolved = HH_solveSplitWeedBrickAcrossBuckets(buckets, targetCenti)
    if mixedSolved then
        mixedSolved.strain = tostring(mixedSolved.strain or "weed_ogkush")
        mixedSolved.bucketKey = "mixed"
        mixedSolved.bucketQuality = tonumber(mixedSolved.avgQuality) or 50
        mixedSolved.targetCenti = targetCenti
        mixedSolved.totalCenti = math.max(targetCenti, math.floor(tonumber(mixedSolved.totalCenti) or targetCenti))
        mixedSolved.exact = mixedSolved.changeCenti == 0
        if brickPressDebugEnabled and brickPressDebugVerbose then
            brickDebugLog(debugSrc, ("mixed solution q=%.2f total=%soz consumed=%soz change=%soz kinds=%d"):format(
                tonumber(mixedSolved.bucketQuality) or 0,
                formatCentiOz(mixedSolved.totalCenti),
                formatCentiOz(mixedSolved.consumedCenti),
                formatCentiOz(mixedSolved.changeCenti),
                tonumber(mixedSolved.sourceKinds) or 0
            ))
        end
        return mixedSolved
    end

    local bestStrain, bestBucket, bestTotal = nil, nil, 0
    local totalAvailable = 0
    for bucketKey, bucket in pairs(buckets) do
        local total = math.max(0, math.floor(tonumber(bucket.totalCenti) or 0))
        totalAvailable = totalAvailable + total
        if total > bestTotal then
            bestTotal = total
            bestStrain = tostring(bucket.strainKey or "weed_ogkush")
            bestBucket = tostring(bucketKey or "")
        end
    end

    local failDetail = {
        targetCenti = targetCenti,
        bestStrain = bestStrain,
        bestBucket = bestBucket,
        bestTotal = math.max(bestTotal, totalAvailable)
    }
    if brickPressDebugEnabled and brickPressDebugVerbose then
        brickDebugLog(debugSrc, ("no solution target=%soz best=%s bestBucket=%s bestTotal=%soz"):format(
            formatCentiOz(targetCenti),
            tostring(bestStrain or "none"),
            tostring(bestBucket or "none"),
            formatCentiOz(bestTotal)
        ))
    end
    return nil, failDetail
end

local function consumeWeedBrickSolution(player, strain, solution, src)
    if type(solution) ~= "table" or type(solution.selection) ~= "table" then
        return false
    end

    if weedOzDebugEnabled then
        logMarijuanaSnapshot(src, src, player, "consume_before", false)
    end

    for _, take in ipairs(solution.selection) do
        local count = math.max(0, math.floor(tonumber(take.count) or 0))
        if count > 0 then
            local targetSlot = tonumber(take.slot)
            if not targetSlot then
                if brickPressDebugEnabled then
                    brickDebugLog(src, ("consume fail: invalid slot for strain=%s count=%d"):format(
                        tostring(strain or "unknown"),
                        count
                    ))
                end
                return false
            end

            local before = player.Functions.GetItemBySlot(targetSlot)
            local beforeName = tostring(before and before.name or "")
            local beforeAmount = math.max(0, math.floor(tonumber(before and before.amount) or 0))
            if weedOzDebugEnabled and beforeName:lower() == "marijuana" then
                local beforeInfo = type(before.info) == "table" and before.info or {}
                local beforeUnit = getMetadataValueCaseInsensitive(beforeInfo, "unit_oz", "oz_per_unit", "ounces_per_unit")
                local beforeTotal = getMetadataValueCaseInsensitive(beforeInfo, "ounces", "total_ounces")
                weedOzDebugLog(src, ("consume_slot_pre slot=%s amount=%d take=%d unit_oz=%s total_oz=%s strain=%s"):format(
                    tostring(targetSlot),
                    beforeAmount,
                    count,
                    tostring(beforeUnit),
                    tostring(beforeTotal),
                    tostring(resolveStrainKeyFromInfo("marijuana", beforeInfo))
                ), true)
            end
            if beforeName:lower() ~= "marijuana" then
                if brickPressDebugEnabled then
                    brickDebugLog(src, ("consume fail: slot=%s expected=marijuana got=%s count=%d strain=%s"):format(
                        tostring(targetSlot),
                        tostring(beforeName),
                        count,
                        tostring(strain or "unknown")
                    ))
                end
                return false
            end
            if beforeAmount < count then
                if brickPressDebugEnabled then
                    brickDebugLog(src, ("consume fail: slot=%s insufficient amount have=%d need=%d strain=%s"):format(
                        tostring(targetSlot),
                        beforeAmount,
                        count,
                        tostring(strain or "unknown")
                    ))
                end
                return false
            end

            local removed = removeItemBySlot(player, "marijuana", count, targetSlot, src)
            if not removed then
                if brickPressDebugEnabled then
                    brickDebugLog(src, ("consume fail: removeItemBySlot(slot=%s,count=%d,strain=%s) returned false"):format(
                        tostring(targetSlot),
                        count,
                        tostring(strain or "unknown")
                    ))
                end
                return false
            end

            if brickPressDebugEnabled and brickPressDebugVerbose then
                local after = player.Functions.GetItemBySlot(targetSlot)
                local afterName = tostring(after and after.name or "<empty>")
                local afterAmount = math.max(0, math.floor(tonumber(after and after.amount) or 0))
                brickDebugLog(src, ("consume ok: slot=%s before=%s x%d removed=%d after=%s x%d strain=%s pressed_change=%s"):format(
                    tostring(targetSlot),
                    tostring(beforeName),
                    beforeAmount,
                    count,
                    tostring(afterName),
                    afterAmount,
                    tostring(strain or "unknown"),
                    tostring(take.pressedChange == true)
                ))
            end
            if weedOzDebugEnabled then
                local after = player.Functions.GetItemBySlot(targetSlot)
                local afterName = tostring(after and after.name or "<empty>")
                local afterAmount = math.max(0, math.floor(tonumber(after and after.amount) or 0))
                local afterInfo = type(after and after.info) == "table" and after.info or {}
                local afterUnit = getMetadataValueCaseInsensitive(afterInfo, "unit_oz", "oz_per_unit", "ounces_per_unit")
                local afterTotal = getMetadataValueCaseInsensitive(afterInfo, "ounces", "total_ounces")
                weedOzDebugLog(src, ("consume_slot_post slot=%s after=%s x%d unit_oz=%s total_oz=%s strain=%s"):format(
                    tostring(targetSlot),
                    tostring(afterName),
                    afterAmount,
                    tostring(afterUnit),
                    tostring(afterTotal),
                    tostring(resolveStrainKeyFromInfo(afterName, afterInfo))
                ), true)
            end
        end
    end

    if weedOzDebugEnabled then
        logMarijuanaSnapshot(src, src, player, "consume_after", false)
    end

    return true
end

local function formatWeedBrickSelection(selection)
    if type(selection) ~= "table" then
        return ""
    end

    local parts = {}
    for _, take in ipairs(selection) do
        local count = math.max(0, math.floor(tonumber(take and take.count) or 0))
        local unitCenti = math.max(1, math.floor(tonumber(take and take.unitCenti) or 1))
        if count > 0 then
            parts[#parts + 1] = ("slot%s:%dx%.2foz"):format(
                tostring(take.slot or "?"),
                count,
                unitCenti / 100.0
            )
        end
    end

    return table.concat(parts, ", ")
end

function formatCentiOz(centiValue)
    local centi = math.max(0, math.floor(tonumber(centiValue) or 0))
    return ("%.2f"):format(centi / 100.0)
end

local function normalizeIngredientEntry(entry)
    if type(entry) ~= "table" then return nil end
    if entry.anyOf then
        return {
            anyOf = entry.anyOf,
            count = tonumber(entry.count or entry[2] or 1) or 1,
            label = entry.label
        }
    end
    local itemName = entry.item or entry[1]
    if not itemName then return nil end
    return {
        item = itemName,
        count = tonumber(entry.count or entry[2] or 1) or 1,
        label = entry.label
    }
end

local function resolveAnyOf(player, anyOf, count)
    if type(anyOf) ~= "table" then return nil end
    for _, itemName in ipairs(anyOf) do
        if hasItem(player, itemName, count) then
            return itemName
        end
    end
    return nil
end

local function resolveRequiredIngredients(player, requiredIngredients)
    local resolved = {}
    for _, entry in ipairs(requiredIngredients or {}) do
        local norm = normalizeIngredientEntry(entry)
        if norm then
            if norm.anyOf then
                local chosen = resolveAnyOf(player, norm.anyOf, norm.count)
                if not chosen then
                    local label = norm.label or table.concat(norm.anyOf, " / ")
                    return nil, ("Missing %dx %s"):format(norm.count, label)
                end
                table.insert(resolved, { item = chosen, count = norm.count })
            else
                if not hasItem(player, norm.item, norm.count) then
                    return nil, ("Missing %dx %s"):format(norm.count, getItemLabel(norm.item))
                end
                table.insert(resolved, { item = norm.item, count = norm.count })
            end
        end
    end
    return resolved, nil
end

local function buildMixMetadataPreview(info)
    local data = type(info) == "table" and info or {}
    local preview = {
        strain_key = getMetadataValueCaseInsensitive(data, "strain_key", "strainKey"),
        strain = getMetadataValueCaseInsensitive(data, "strain"),
        source_strain = getMetadataValueCaseInsensitive(data, "source_strain", "sourceStrain"),
        harvest_strain = getMetadataValueCaseInsensitive(data, "harvest_strain", "harvestStrain"),
        strainLabel = getMetadataValueCaseInsensitive(data, "strainLabel", "strain_label"),
        strain_name = getMetadataValueCaseInsensitive(data, "strain_name", "strainName"),
        quality = getMetadataValueCaseInsensitive(data, "quality", "hh_quality", "hh_quality_percent"),
        unit_oz = getMetadataValueCaseInsensitive(data, "unit_oz", "oz_per_unit", "ounces_per_unit"),
        ounces = getMetadataValueCaseInsensitive(data, "ounces", "total_ounces"),
        source_item = getMetadataValueCaseInsensitive(data, "source_item"),
        processed = getMetadataValueCaseInsensitive(data, "processed"),
        mixed = getMetadataValueCaseInsensitive(data, "mixed")
    }

    local keys = {}
    for k in pairs(data) do
        keys[#keys + 1] = tostring(k)
    end
    table.sort(keys)
    preview._keys = keys

    local ok, encoded = pcall(function()
        return json.encode(preview)
    end)
    if ok and type(encoded) == "string" then
        return encoded
    end
    return tostring(preview.strain_key or preview.strain or "no_metadata")
end

local function isTruthyFlag(value)
    if value == true then
        return true
    end
    if type(value) == "number" then
        return value ~= 0
    end
    if type(value) == "string" then
        local lowered = tostring(value):lower()
        return lowered == "true" or lowered == "1" or lowered == "yes" or lowered == "y"
    end
    return false
end

local function isMixedMarijuanaItem(itemName, info)
    local itemKey = tostring(itemName or ""):lower()
    if itemKey ~= "marijuana" then
        return false
    end
    local data = type(info) == "table" and info or {}
    if isTruthyFlag(getMetadataValueCaseInsensitive(data, "mixed", "is_mixed", "hh_mixed", "isMixed", "Mixed")) then
        return true
    end

    local mixBatch = tonumber(getMetadataValueCaseInsensitive(data, "mix_batch", "mixBatch", "Mix_batch", "MixBatch"))
    if mixBatch and mixBatch > 0 then
        return true
    end

    local parentStrains = getMetadataValueCaseInsensitive(data, "parentStrains", "parent_strains", "ParentStrains")
    if type(parentStrains) == "table" and #parentStrains > 0 then
        return true
    end

    return false
end

local resolveMixInputStrainKey

local function dumpWeedMixFailureDiagnostics(player, pool, neededDistinct, debugSrc, reason)
    if not player then
        return
    end

    local allowed = {}
    if type(pool) == "table" then
        for _, itemName in ipairs(pool) do
            local key = tostring(itemName or ""):lower()
            if key ~= "" then
                allowed[key] = true
                local normalized = normalizeStrainItemKey(key)
                if normalized ~= "" then
                    allowed[normalized] = true
                end
            end
        end
    end

    local poolSize = type(pool) == "table" and #pool or 0
    mixDebugLog(debugSrc, ("MIX_FAIL reason=%s needDistinct=%s poolSize=%d"):format(
        tostring(reason or "unknown"),
        tostring(neededDistinct or "n/a"),
        poolSize
    ), true)

    local grouped = {}
    local candidateSlots = 0
    for _, inv in ipairs(getInventoryItems(player)) do
        local itemName = tostring(inv.name or "")
        local amount = math.max(0, math.floor(tonumber(inv.amount) or 0))
        if itemName ~= "" and amount > 0 then
            local info = type(inv.info) == "table" and inv.info or {}
            local resolvedStrain, strainSource = resolveMixInputStrainKey(itemName, info)
            local isMixedOutput = isMixedMarijuanaItem(itemName, info)
            local isAllowed = allowed[itemName] == true
                or (resolvedStrain ~= "" and allowed[resolvedStrain] == true)
                or (itemName == "marijuana" and not isMixedOutput)
            if itemName == "marijuana" and isMixedOutput then
                isAllowed = false
            end

            if isAllowed then
                candidateSlots = candidateSlots + 1
                local groupKey = resolvedStrain ~= "" and resolvedStrain or ("item:" .. itemName)
                local bucket = grouped[groupKey]
                if not bucket then
                    bucket = { amount = 0, slots = 0 }
                    grouped[groupKey] = bucket
                end
                bucket.amount = bucket.amount + amount
                bucket.slots = bucket.slots + 1

                mixDebugLog(debugSrc, ("MIX_SLOT slot=%s item=%s amount=%d resolvedStrain=%s source=%s allowed=%s metadata=%s"):format(
                    tostring(inv.slot),
                    tostring(itemName),
                    amount,
                    tostring(resolvedStrain ~= "" and resolvedStrain or "none"),
                    tostring(strainSource),
                    tostring(isAllowed),
                    buildMixMetadataPreview(info)
                ), true)
            end
        end
    end

    local rows = {}
    for strain, bucket in pairs(grouped) do
        rows[#rows + 1] = {
            strain = strain,
            amount = tonumber(bucket.amount) or 0,
            slots = tonumber(bucket.slots) or 0
        }
    end
    table.sort(rows, function(a, b)
        if a.amount == b.amount then
            return tostring(a.strain) < tostring(b.strain)
        end
        return a.amount > b.amount
    end)

    mixDebugLog(debugSrc, ("MIX_SUMMARY candidateSlots=%d distinctBuckets=%d"):format(candidateSlots, #rows), true)
    for _, row in ipairs(rows) do
        mixDebugLog(debugSrc, ("MIX_BUCKET strain=%s amount=%d slots=%d"):format(
            tostring(row.strain),
            tonumber(row.amount) or 0,
            tonumber(row.slots) or 0
        ), true)
    end
end

resolveMixInputStrainKey = function(itemName, info)
    local itemKey = tostring(itemName or ""):lower()
    local data = type(info) == "table" and info or {}

    local candidates = {
        { value = getMetadataValueCaseInsensitive(data, "strain_key", "strainKey"), source = "meta.strain_key" },
        { value = getMetadataValueCaseInsensitive(data, "strain", "source_strain", "sourceStrain"), source = "meta.strain/source" },
        { value = getMetadataValueCaseInsensitive(data, "harvest_strain", "harvestStrain", "processed_strain", "processedStrain"), source = "meta.harvest/processed" },
        { value = getMetadataValueCaseInsensitive(data, "strainLabel", "strain_label", "strain_name", "strainName"), source = "meta.label/name" }
    }

    for _, candidate in ipairs(candidates) do
        local key = normalizeStrainItemKey(candidate.value)
        if key ~= "" then
            return key, candidate.source
        end
    end

    local mappedHarvest = getProcessedStrainItemFromHarvest(itemKey)
    if mappedHarvest ~= "" then
        return mappedHarvest, "item.harvest_map"
    end

    if itemKey == "marijuana" or itemKey == "cannabis0" or itemKey:sub(1, 5) == "weed_" or itemKey:sub(-7) == "_strain" then
        local normalized = normalizeStrainItemKey(itemKey)
        if normalized ~= "" then
            return normalized, "item.name"
        end
    end

    if itemKey == "marijuana" then
        return "weed_ogkush", "fallback.marijuana_og"
    end

    return "", "none"
end

local function rollbackRemovedWeedMixItems(player, removed, src)
    for i = #removed, 1, -1 do
        local entry = removed[i]
        local itemName = tostring(entry and entry.item or "")
        local count = math.max(0, math.floor(tonumber(entry and entry.count) or 0))
        local info = type(entry and entry.info) == "table" and entry.info or {}
        if itemName ~= "" and count > 0 then
            local ok = addItem(player, itemName, count, src, info)
            if not ok then
                mixDebugLog(src, ("MIX_ROLLBACK_FAIL item=%s count=%d"):format(itemName, count), true)
            end
        end
    end
end

local function consumeWeedMixResolvedWithRollback(player, resolved, src)
    local removed = {}
    local consumedInfos = {}

    for _, entry in ipairs(resolved or {}) do
        local entryInfo = type(entry.info) == "table" and entry.info or getFirstItemInfoByName(player, entry.item)
        if not consumedInfos[entry.item] then
            consumedInfos[entry.item] = entryInfo
        end
        entry._consumed_info = entryInfo
        entry._consumed_slots = {}

        if not (type(entry.slots) == "table" and #entry.slots > 0) then
            rollbackRemovedWeedMixItems(player, removed, src)
            return false, ("Invalid consume plan for %s"):format(getItemLabel(entry.item)), consumedInfos
        end

        for _, take in ipairs(entry.slots) do
            local takeItem = tostring(take.item or entry.item or "")
            local takeCount = math.max(0, math.floor(tonumber(take.count) or 0))
            local takeSlot = tonumber(take.slot)
            local takeInfo = type(take.info) == "table" and take.info or entryInfo
            local takeStackCount = math.max(takeCount, math.floor(tonumber(take.stack_count or take.source_count) or takeCount))

            if takeItem == "" or takeCount < 1 or not takeSlot then
                rollbackRemovedWeedMixItems(player, removed, src)
                return false, ("Invalid consume plan for %s"):format(getItemLabel(entry.item)), consumedInfos
            end

            if not removeItemBySlot(player, takeItem, takeCount, takeSlot, src) then
                rollbackRemovedWeedMixItems(player, removed, src)
                return false, ("Failed to remove %s"):format(getItemLabel(takeItem)), consumedInfos
            end

            removed[#removed + 1] = {
                item = takeItem,
                count = takeCount,
                info = takeInfo,
                stack_count = takeStackCount
            }
            entry._consumed_slots[#entry._consumed_slots + 1] = {
                item = takeItem,
                slot = takeSlot,
                count = takeCount,
                info = takeInfo,
                stack_count = takeStackCount
            }
        end
    end

    return true, nil, consumedInfos
end

local function rollbackConsumedProcessingEntries(player, consumedEntries, src)
    for i = #consumedEntries, 1, -1 do
        local entry = consumedEntries[i]
        local itemName = tostring(entry and entry.item or "")
        local count = math.max(0, math.floor(tonumber(entry and entry.count) or 0))
        local info = type(entry and entry.info) == "table" and entry.info or {}
        if itemName ~= "" and count > 0 then
            local ok = addItem(player, itemName, count, src, info)
            if not ok then
                mixDebugLog(src, ("PROCESS_ROLLBACK_FAIL item=%s count=%d"):format(itemName, count), true)
            end
        end
    end
end

local function consumeResolvedIngredientsWithRollback(player, resolved, src)
    local consumedInfos = {}
    local consumedEntries = {}

    for _, entry in ipairs(resolved or {}) do
        local entryInfo = type(entry.info) == "table" and entry.info or getFirstItemInfoByName(player, entry.item)
        if not consumedInfos[entry.item] then
            consumedInfos[entry.item] = entryInfo
        end
        entry._consumed_info = entryInfo
        entry._consumed_slots = {}

        if type(entry.slots) == "table" and #entry.slots > 0 then
            for _, take in ipairs(entry.slots) do
                local takeItem = tostring(take.item or entry.item or "")
                local takeCount = math.max(0, math.floor(tonumber(take.count) or 0))
                local takeSlot = tonumber(take.slot)
                local takeInfo = type(take.info) == "table" and take.info or entryInfo
                if takeItem == "" or takeCount < 1 or not takeSlot then
                    rollbackConsumedProcessingEntries(player, consumedEntries, src)
                    return false, ("Invalid consume plan for %s"):format(getItemLabel(entry.item)), nil, nil
                end
                if not removeItemBySlot(player, takeItem, takeCount, takeSlot, src) then
                    rollbackConsumedProcessingEntries(player, consumedEntries, src)
                    return false, ("Failed to remove %s"):format(getItemLabel(takeItem)), nil, nil
                end
                consumedEntries[#consumedEntries + 1] = {
                    item = takeItem,
                    count = takeCount,
                    info = takeInfo
                }
                entry._consumed_slots[#entry._consumed_slots + 1] = {
                    item = takeItem,
                    slot = takeSlot,
                    count = takeCount,
                    info = takeInfo
                }
            end
        else
            if not consumeItemAcrossSlots(player, entry.item, entry.count, src) then
                rollbackConsumedProcessingEntries(player, consumedEntries, src)
                return false, ("Failed to remove %s"):format(getItemLabel(entry.item)), nil, nil
            end
            local consumedCount = math.max(1, math.floor(tonumber(entry.count) or 1))
            consumedEntries[#consumedEntries + 1] = {
                item = entry.item,
                count = consumedCount,
                info = entryInfo
            }
            entry._consumed_slots[#entry._consumed_slots + 1] = {
                item = entry.item,
                slot = nil,
                count = consumedCount,
                info = entryInfo
            }
        end
    end

    return true, nil, consumedInfos, consumedEntries
end

local function resolveMixIngredients(player, pool, count, distinct, debugSrc)
    count = tonumber(count) or 2
    if type(pool) ~= "table" or #pool == 0 then
        if mixDebugEnabled then
            mixDebugLog(debugSrc, "resolveMixIngredients: missing mix pool")
        end
        return nil, "Missing mix pool"
    end

    local available = {}
    for _, itemName in ipairs(pool) do
        local amt = getItemAmount(player, itemName)
        if amt > 0 then
            table.insert(available, { item = itemName, amount = amt })
        end
        if mixDebugEnabled and mixDebugVerbose then
            mixDebugLog(debugSrc, ("pool check item=%s amount=%d"):format(tostring(itemName), tonumber(amt) or 0))
        end
    end

    if distinct then
        if #available < count then
            if mixDebugEnabled then
                mixDebugLog(debugSrc, ("distinct fail: need=%d found=%d"):format(count, #available))
            end
            dumpWeedMixFailureDiagnostics(player, pool, count, debugSrc, ("distinct fail: need=%d found=%d"):format(count, #available))
            return nil, ("Need %d different strains"):format(count)
        end
        local resolved = {}
        for i = 1, count do
            table.insert(resolved, { item = available[i].item, count = 1 })
        end
        if mixDebugEnabled then
            mixDebugLog(debugSrc, ("distinct ok: selected=%d"):format(#resolved))
        end
        return resolved, nil
    end

    local total = 0
    for _, entry in ipairs(available) do total = total + entry.amount end
    if total < count then
        if mixDebugEnabled then
            mixDebugLog(debugSrc, ("total fail: need=%d total=%d"):format(count, total))
        end
        dumpWeedMixFailureDiagnostics(player, pool, count, debugSrc, ("total fail: need=%d total=%d"):format(count, total))
        return nil, ("Need %d strains"):format(count)
    end

    local resolved = {}
    local remaining = count
    for _, entry in ipairs(available) do
        if remaining <= 0 then break end
        local take = math.min(remaining, entry.amount)
        table.insert(resolved, { item = entry.item, count = take })
        remaining = remaining - take
    end
    if mixDebugEnabled then
        mixDebugLog(debugSrc, ("non-distinct ok: selectedEntries=%d count=%d"):format(#resolved, count))
    end
    return resolved, nil
end

local function resolveWeedBatchMixIngredients(player, pool, distinctCount, debugSrc)
    local needed = math.max(2, math.floor(tonumber(distinctCount) or 2))
    if type(pool) ~= "table" or #pool == 0 then
        if mixDebugEnabled then
            mixDebugLog(debugSrc, "resolveWeedBatchMixIngredients: missing mix pool")
        end
        return nil, "Missing mix pool", 0
    end

    local allowed = {}
    for _, itemName in ipairs(pool) do
        local key = tostring(itemName or "")
        if key ~= "" then
            allowed[key] = true
        end
    end

    local grouped = {}
    for _, inv in ipairs(getInventoryItems(player)) do
        local itemName = tostring(inv.name or "")
        local amount = math.max(0, math.floor(tonumber(inv.amount) or 0))
        if itemName ~= "" and amount > 0 then
            local info = type(inv.info) == "table" and inv.info or {}
            local strainKey, strainSource = resolveMixInputStrainKey(itemName, info)
            local isMixedOutput = isMixedMarijuanaItem(itemName, info)
            local isAllowed = allowed[itemName] == true
                or (strainKey ~= "" and allowed[strainKey] == true)
                or (itemName == "marijuana" and not isMixedOutput)
            if itemName == "marijuana" and isMixedOutput then
                isAllowed = false
            end
            if mixDebugEnabled and mixDebugVerbose then
                mixDebugLog(debugSrc, ("inv slot=%s item=%s amount=%d strain=%s source=%s quality=%s mixed=%s allowed=%s"):format(
                    tostring(inv.slot),
                    tostring(itemName),
                    amount,
                    tostring(strainKey),
                    tostring(strainSource),
                    tostring(info.quality or info.hh_quality or ""),
                    tostring(isMixedOutput),
                    tostring(isAllowed)
                ))
            end
            if isAllowed then
                if strainKey == "" then
                    strainKey = "weed_ogkush"
                end
                local bucket = grouped[strainKey]
                if not bucket then
                    bucket = {
                        strain = strainKey,
                        amount = 0,
                        slots = {},
                        itemName = itemName,
                        info = info
                    }
                    grouped[strainKey] = bucket
                end
                bucket.amount = bucket.amount + amount
                bucket.slots[#bucket.slots + 1] = {
                    slot = inv.slot,
                    item = itemName,
                    count = amount,
                    info = info
                }
            end
        end
    end

    local available = {}
    for _, bucket in pairs(grouped) do
        available[#available + 1] = bucket
    end

    if mixDebugEnabled then
        mixDebugLog(debugSrc, ("weed batch grouped strains=%d needed=%d"):format(#available, needed))
        if mixDebugVerbose then
            for _, bucket in ipairs(available) do
                mixDebugLog(debugSrc, (" grouped strain=%s amount=%d slots=%d"):format(
                    tostring(bucket.strain),
                    tonumber(bucket.amount) or 0,
                    #(bucket.slots or {})
                ))
            end
        end
    end

    if #available < needed then
        if mixDebugEnabled then
            mixDebugLog(debugSrc, ("weed batch fail: only %d strains available, need %d"):format(#available, needed))
        end
        dumpWeedMixFailureDiagnostics(player, pool, needed, debugSrc, ("weed batch fail: only %d strains available, need %d"):format(#available, needed))
        return nil, ("Need %d different strains"):format(needed), 0
    end

    table.sort(available, function(a, b)
        if a.amount == b.amount then
            return tostring(a.strain) < tostring(b.strain)
        end
        return a.amount > b.amount
    end)

    local batchCount = nil
    local resolved = {}
    for i = 1, needed do
        local entry = available[i]
        if not entry then break end
        resolved[#resolved + 1] = {
            item = entry.itemName,
            count = 0,
            strain_key = entry.strain,
            info = entry.info,
            slots = {}
        }
        local amount = math.max(0, math.floor(tonumber(entry.amount) or 0))
        if not batchCount or amount < batchCount then
            batchCount = amount
        end
    end

    batchCount = math.max(0, math.floor(tonumber(batchCount) or 0))
    if batchCount < 1 or #resolved < needed then
        if mixDebugEnabled then
            mixDebugLog(debugSrc, ("weed batch fail: batchCount=%d resolved=%d needed=%d"):format(batchCount, #resolved, needed))
        end
        dumpWeedMixFailureDiagnostics(player, pool, needed, debugSrc, ("weed batch fail: batchCount=%d resolved=%d needed=%d"):format(batchCount, #resolved, needed))
        return nil, "Not enough strain quantity to mix.", 0
    end

    for idx, entry in ipairs(resolved) do
        entry.count = batchCount
        local source = available[idx]
        if source and type(source.slots) == "table" then
            local remaining = batchCount
            for _, slotData in ipairs(source.slots) do
                if remaining <= 0 then break end
                local take = math.min(remaining, math.max(0, math.floor(tonumber(slotData.count) or 0)))
                if take > 0 then
                    entry.slots[#entry.slots + 1] = {
                        slot = slotData.slot,
                        item = slotData.item,
                        count = take,
                        info = slotData.info,
                        stack_count = math.max(1, math.floor(tonumber(slotData.count) or take))
                    }
                    remaining = remaining - take
                end
            end
            if remaining > 0 then
                if mixDebugEnabled then
                    mixDebugLog(debugSrc, ("weed batch fail: strain=%s slot removal missing=%d"):format(
                        tostring(entry.strain_key or "unknown"),
                        remaining
                    ))
                end
                dumpWeedMixFailureDiagnostics(player, pool, needed, debugSrc, ("weed batch fail: slot removal missing=%d strain=%s"):format(
                    remaining,
                    tostring(entry.strain_key or "unknown")
                ))
                return nil, "Failed to build strain slot removal plan.", 0
            end
        end
    end

    if mixDebugEnabled then
        mixDebugLog(debugSrc, ("weed batch ok: distinct=%d batchCount=%d"):format(#resolved, batchCount))
    end
    return resolved, nil, batchCount
end

local function chooseResultItem(zone)
    if zone and type(zone.resultPool) == "table" and #zone.resultPool > 0 then
        return zone.resultPool[math.random(#zone.resultPool)]
    end
    return zone and zone.resultItem or nil
end

local function hasExplicitStrainMetadata(info)
    if type(info) ~= "table" then
        return false
    end
    local candidates = {
        getMetadataValueCaseInsensitive(info, "strain_key", "strainKey", "strain"),
        getMetadataValueCaseInsensitive(info, "source_strain", "sourceStrain"),
        getMetadataValueCaseInsensitive(info, "harvest_strain", "harvestStrain"),
        getMetadataValueCaseInsensitive(info, "strainLabel", "strain_label"),
        getMetadataValueCaseInsensitive(info, "strain_name", "strainName")
    }
    for _, candidate in ipairs(candidates) do
        local key = normalizeStrainItemKey(candidate)
        if key ~= "" then
            return true
        end
    end
    return false
end

local function resolveExplicitStrainFromMetadata(info)
    if type(info) ~= "table" then
        return ""
    end

    local candidates = {
        getMetadataValueCaseInsensitive(info, "strain_key", "strainKey", "strain"),
        getMetadataValueCaseInsensitive(info, "source_strain", "sourceStrain"),
        getMetadataValueCaseInsensitive(info, "harvest_strain", "harvestStrain"),
        getMetadataValueCaseInsensitive(info, "processed_strain", "processedStrain"),
        getMetadataValueCaseInsensitive(info, "strainLabel", "strain_label"),
        getMetadataValueCaseInsensitive(info, "strain_name", "strainName")
    }

    for _, candidate in ipairs(candidates) do
        local key = normalizeStrainItemKey(candidate)
        if key ~= "" then
            return key
        end
    end

    return ""
end

local function resolveMarijuanaOutputStrain(sourceItemName, sourceInfo, pool)
    local sourceName = tostring(sourceItemName or ""):lower()
    local info = type(sourceInfo) == "table" and sourceInfo or {}
    local explicitStrain = resolveExplicitStrainFromMetadata(info)
    if explicitStrain ~= "" then
        local mapped = getProcessedStrainItemFromHarvest(explicitStrain)
        if mapped ~= "" then
            explicitStrain = mapped
        end
        return explicitStrain
    end

    local sourceMapped = getProcessedStrainItemFromHarvest(sourceName)
    if sourceMapped ~= "" then
        return sourceMapped
    end

    local sourceNormalized = normalizeStrainItemKey(sourceName)
    if sourceNormalized ~= "" then
        return sourceNormalized
    end

    local hasPool = type(pool) == "table" and #pool > 0
    if hasPool then
        local picked = resolveStrainKeyFromInfo(pool[math.random(#pool)], {})
        if picked ~= "" then
            return picked
        end
    end

    return "weed_ogkush"
end

local function chooseConfiguredItemFromPool(pool)
    if type(pool) ~= "table" then
        return nil
    end

    local candidates = {}
    for _, itemName in ipairs(pool) do
        if itemExists(itemName) then
            candidates[#candidates + 1] = itemName
        end
    end

    if #candidates < 1 then
        return nil
    end

    return candidates[math.random(#candidates)]
end

local function validateResultItems(zone)
    if not zone then return true end
    if type(zone.resultPool) == "table" then
        for _, itemName in ipairs(zone.resultPool) do
            if not itemExists(itemName) then
                return false, itemName
            end
        end
    end
    if zone.resultItem and not itemExists(zone.resultItem) then
        return false, zone.resultItem
    end
    return true, nil
end

local function buildSeedToWeedStrainMap()
    local out = {}

    for seedItem, strainItem in pairs(SeedToWeedStrain) do
        local seedKey = tostring(seedItem or ""):lower()
        local strainKey = tostring(strainItem or ""):lower()
        if seedKey ~= "" and strainKey ~= "" then
            out[seedKey] = strainKey
        end
    end

    local sharedItems = QBCore and QBCore.Shared and QBCore.Shared.Items
    if type(sharedItems) == "table" then
        for itemName, _ in pairs(sharedItems) do
            local key = tostring(itemName or ""):lower()
            if key:sub(1, 5) == "weed_" and key:sub(-5) == "_seed" and key ~= "weed_seeds" then
                local mapped = key:sub(1, -6)
                if mapped ~= "" then
                    out[key] = mapped
                end
            end
        end
    end

    return out
end

local function getDynamicWeedSeedItems()
    local out = {}
    local seen = {}
    local seedMap = buildSeedToWeedStrainMap()

    for seedItem, _ in pairs(seedMap) do
        if itemExists(seedItem) and not seen[seedItem] then
            seen[seedItem] = true
            out[#out + 1] = seedItem
        end
    end

    if itemExists("weed_seeds") and not seen["weed_seeds"] then
        out[#out + 1] = "weed_seeds"
        seen["weed_seeds"] = true
    end

    table.sort(out)
    if #out > 0 then
        return out
    end

    return DEFAULT_WEED_SEED_LIST
end

local function getZoneSeedList(zone)
    if type(zone) == "table" and type(zone.plantingSeeds) == "table" and #zone.plantingSeeds > 0 then
        return zone.plantingSeeds
    end

    if Config and Config.DrugItems and type(Config.DrugItems.PlantingSeeds) == "table" and #Config.DrugItems.PlantingSeeds > 0 then
        return Config.DrugItems.PlantingSeeds
    end

    return getDynamicWeedSeedItems()
end

local function getMetadataParentStrains(seedInfo)
    local out = {}
    local seen = {}
    if type(seedInfo) ~= "table" then
        return out
    end

    local function addParent(raw)
        local key = normalizeStrainItemKey(raw)
        if key == "" or seen[key] then
            return
        end
        seen[key] = true
        out[#out + 1] = key
    end

    if type(seedInfo.parent_strains) == "table" then
        for _, parent in ipairs(seedInfo.parent_strains) do
            addParent(parent)
        end
    elseif type(seedInfo.parent_strains) == "string" then
        for part in tostring(seedInfo.parent_strains):gmatch("[^,|]+") do
            addParent(part)
        end
    end

    addParent(seedInfo.parent_female)
    addParent(seedInfo.parent_male)
    addParent(seedInfo.pollinated_by)

    return out
end

local function resolveMetadataSeedStrain(seedInfo)
    if type(seedInfo) ~= "table" then
        return ""
    end

    local directCandidates = {
        seedInfo.strain_key,
        seedInfo.strain,
        seedInfo.source_strain,
        seedInfo.harvest_strain,
        seedInfo.processed_strain
    }

    for _, raw in ipairs(directCandidates) do
        local key = normalizeStrainItemKey(raw)
        if key ~= "" then
            return key
        end
    end

    local parents = getMetadataParentStrains(seedInfo)
    if #parents > 0 then
        local chosenParent = chooseStrainKeyFromPool(parents)
        if chosenParent and chosenParent ~= "" then
            return chosenParent
        end
    end

    return ""
end

local function choosePlantedWeedStrain(seedItem, zone, seedInfo)
    local seedKey = tostring(seedItem or ""):lower()
    local seedMap = buildSeedToWeedStrainMap()

    local metadataSeedStrain = resolveMetadataSeedStrain(seedInfo)
    local isLegacyDefaultSeed = false
    if seedKey == "weed_seeds" and metadataSeedStrain == "weed_ogkush" then
        local hasParentMeta = type(seedInfo) == "table" and (
            tostring(seedInfo.parent_female or "") ~= ""
            or tostring(seedInfo.parent_male or "") ~= ""
            or tostring(seedInfo.pollinated_by or "") ~= ""
            or (type(seedInfo.parent_strains) == "table" and #seedInfo.parent_strains > 0)
            or seedInfo.hybrid == true
            or (tonumber(seedInfo.generation) or 1) > 1
        )
        isLegacyDefaultSeed = not hasParentMeta
    end

    if metadataSeedStrain ~= "" and not isLegacyDefaultSeed then
        return metadataSeedStrain
    end

    if seedKey ~= "" and seedKey ~= "weed_seeds" then
        local mappedSeedStrain = normalizeStrainItemKey(seedMap[seedKey])
        if mappedSeedStrain ~= "" then
            return mappedSeedStrain
        end
    end

    local pool = (type(zone) == "table" and type(zone.plantingResultPool) == "table" and zone.plantingResultPool)
        or (Config and Config.DrugItems and Config.DrugItems.WeedMixPool)
        or (Config and Config.DrugItems and Config.DrugItems.ProcessedWeedStrains)
        or (Config and Config.DrugItems and Config.DrugItems.WeedStrains)
        or {}
    if #pool > 0 then
        local chosen = chooseStrainKeyFromPool(pool)
        if chosen and chosen ~= "" then
            return chosen
        end
    end

    local mapped = normalizeStrainItemKey(seedMap[seedKey])
    if mapped ~= "" then
        return mapped
    end

    return "weed_ogkush"
end

getHarvestStrainItemFromProcessed = function(strainItem)
    -- Metadata mode: keep harvested flower as a single physical item and store
    -- strain identity in metadata instead of item name variants.
    return "cannabis0"
end

getProcessedStrainItemFromHarvest = function(itemName)
    local key = tostring(itemName or ""):lower()
    if key == "" then
        return ""
    end

    local mapped = Config and Config.DrugItems and Config.DrugItems.HarvestToProcessed
    if type(mapped) == "table" and mapped[key] then
        return tostring(mapped[key])
    end

    if key:sub(-7) == "_strain" then
        return key:sub(1, -8)
    end

    if key:sub(1, 5) == "weed_" then
        return key
    end

    return ""
end

function buildWeedPlantVisualsForSource(src, player)
    if not player then
        player = getPlayer(src)
    end
    if not player then
        return {}
    end

    hydratePlantedStateForSource(src, player)

    local visuals = {}
    local nowMs = getUnixNowMs()
    local sourceState = plantedGatherState[src]
    if type(sourceState) ~= "table" then
        return visuals
    end

    local function addVisual(zoneName, entry, ready, harvestCount)
        if type(entry) ~= "table" then return end
        local position = sanitizePlantPosition(entry.position)
            or sanitizePlantPosition({ x = entry.plantX, y = entry.plantY, z = entry.plantZ })
        if not position then return end

        local readyAt = math.floor(tonumber(entry.readyAt) or 0)
        local progress = 100
        if not ready and readyAt > nowMs then
            HHApplyWeedNutritionDrain(entry, zoneName, nowMs)
            progress = HHGetWeedGrowProgressPct(entry, zoneName, nowMs)
            if progress > 99 then progress = 99 end
        end

        local strain = normalizeStrainItemKey(entry.strain or "")
        visuals[#visuals + 1] = {
            id = ("%s:%.2f:%.2f:%.2f"):format(tostring(zoneName), position.x, position.y, position.z),
            zone = tostring(zoneName or ""),
            coords = position,
            ready = ready == true,
            readyAt = readyAt,
            secondsRemaining = (not ready and readyAt > nowMs) and math.max(0, math.floor((readyAt - nowMs) / 1000)) or 0,
            progress = progress,
            harvests = math.max(1, math.floor(tonumber(harvestCount or entry.harvests) or 1)),
            food = math.max(0, math.min(100, math.floor(tonumber(entry.food) or 0))),
            health = math.max(0, math.min(100, math.floor(tonumber(entry.health) or 100))),
            seed = tostring(entry.seed or "weed_seeds"),
            seedLabel = getItemLabel(entry.seed or "weed_seeds"),
            strain = strain,
            strainLabel = getItemLabel(getHarvestStrainItemFromProcessed(strain) ~= "" and getHarvestStrainItemFromProcessed(strain) or strain),
            sex = normalizePlantSex(entry.sex),
            quality = math.max(1, math.min(100, math.floor(tonumber(entry.quality) or 50))),
            generation = math.max(1, math.floor(tonumber(entry.generation) or 1)),
            fertilized = entry.fertilized == true,
            parentFemale = normalizeStrainItemKey(entry.parent_female or entry.strain),
            parentMale = normalizeStrainItemKey(entry.parent_male or entry.pollinated_by),
        }
    end

    for zoneName, crop in pairs(sourceState) do
        local zone = HHGetWeedPlantZoneConfig(zoneName)
        if zone and zone.requirePlanting == true then
            local readyByPosition = {}
            for _, readyEntry in ipairs(getReadyHarvestEntries(crop)) do
                local position = sanitizePlantPosition(readyEntry.position)
                    or sanitizePlantPosition({ x = readyEntry.plantX, y = readyEntry.plantY, z = readyEntry.plantZ })
                if position then
                    local key = ("%.2f:%.2f:%.2f"):format(position.x, position.y, position.z)
                    local grouped = readyByPosition[key]
                    if not grouped then
                        readyByPosition[key] = { entry = readyEntry, count = 1 }
                    else
                        grouped.count = grouped.count + 1
                    end
                end
            end
            for _, grouped in pairs(readyByPosition) do
                addVisual(zoneName, grouped.entry, true, grouped.count)
            end

            for _, grow in ipairs(getActiveGrowEntries(crop)) do
                addVisual(zoneName, grow, tonumber(grow.readyAt) and tonumber(grow.readyAt) <= nowMs, grow.harvests)
            end
        end
    end

    persistPlantedStateForSource(src, player)

    table.sort(visuals, function(a, b)
        return tostring(a.id or "") < tostring(b.id or "")
    end)
    return visuals
end

function pushWeedPlantVisuals(src, player)
    src = tonumber(src)
    if not src or src <= 0 then return end
    TriggerClientEvent('hh:client:updateWeedPlantVisuals', src, buildWeedPlantVisualsForSource(src, player))
end

function HHGetOutsideWeedPlantZone(seedItem)
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    return {
        name = "__outside__",
        requirePlanting = true,
        resource = "cannabis0",
        radius = 3.0,
        plantingSeeds = { tostring(seedItem or "weed_seeds") },
        plantingFertilizer = nil,
        plantingFertilizerCount = 0,
        plantingMinDistance = tonumber(weedCfg.PlantingMinDistanceMeters) or DEFAULT_PLANT_SPACING_METERS,
        plantYield = tonumber(weedCfg.PlantHarvestsPerSeed) or 1,
        plantGrowthTime = tonumber(weedCfg.PlantGrowthTimeMs) or 600000,
        plantingActionTime = tonumber(weedCfg.PlantingActionTimeMs) or 5000
    }
end

local function randomFloat(minValue, maxValue)
    local minNum = tonumber(minValue) or 0.0
    local maxNum = tonumber(maxValue) or minNum
    if maxNum < minNum then
        minNum, maxNum = maxNum, minNum
    end
    if math.abs(maxNum - minNum) < 0.00001 then
        return minNum
    end
    return minNum + (math.random() * (maxNum - minNum))
end

local function getPlantedWeedYieldAmounts(plantedCrop)
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local yieldCfg = weedCfg.PlantYieldModel or {}

    local chances = type(yieldCfg.PlantSizeChances) == "table" and yieldCfg.PlantSizeChances or {}
    local smallChance = math.max(0, math.floor(tonumber(chances.small) or 35))
    local avgChance = math.max(0, math.floor(tonumber(chances.average) or 45))
    local sizeRoll = math.random(1, 100)
    local sizeKey = "large"
    if sizeRoll <= smallChance then
        sizeKey = "small"
    elseif sizeRoll <= (smallChance + avgChance) then
        sizeKey = "average"
    end

    local budRanges = type(yieldCfg.BudRanges) == "table" and yieldCfg.BudRanges or {}
    local budRange = type(budRanges[sizeKey]) == "table" and budRanges[sizeKey] or nil
    local budMin = math.max(1, math.floor(tonumber(budRange and budRange[1]) or (sizeKey == "small" and 10 or (sizeKey == "average" and 30 or 80))))
    local budMax = math.max(budMin, math.floor(tonumber(budRange and budRange[2]) or (sizeKey == "small" and 30 or (sizeKey == "average" and 80 or 150))))
    local buds = math.random(budMin, budMax)

    local ounceRanges = type(yieldCfg.OunceRanges) == "table" and yieldCfg.OunceRanges or {}
    local ounceRange = type(ounceRanges[sizeKey]) == "table" and ounceRanges[sizeKey] or nil
    local ounceMin = tonumber(ounceRange and ounceRange[1]) or (sizeKey == "small" and 2 or (sizeKey == "average" and 8 or 16))
    local ounceMax = tonumber(ounceRange and ounceRange[2]) or (sizeKey == "small" and 8 or (sizeKey == "average" and 24 or 48))
    local rolledOunces = randomFloat(ounceMin, ounceMax)

    local strain = tostring(plantedCrop and plantedCrop.strain or ""):lower()
    local strainCfg = type(yieldCfg.StrainMultipliers) == "table" and yieldCfg.StrainMultipliers[strain] or nil
    local strainMultMin = tonumber(strainCfg and (strainCfg.min or strainCfg[1])) or 1.0
    local strainMultMax = tonumber(strainCfg and (strainCfg.max or strainCfg[2])) or strainMultMin
    local strainMultiplier = randomFloat(strainMultMin, strainMultMax)

    local quality = tonumber(plantedCrop and plantedCrop.quality) or 50
    if quality < 1 then quality = 1 end
    if quality > 100 then quality = 100 end
    local qualityVariancePct = tonumber(yieldCfg.QualityVariancePct) or 0.20
    if qualityVariancePct < 0 then qualityVariancePct = 0 end
    local qualityOffset = ((quality - 50) / 50.0) * qualityVariancePct
    local qualityMultiplier = math.max(0.50, 1.0 + qualityOffset)

    local jackpotChance = math.max(0, math.floor(tonumber(yieldCfg.JackpotChancePct) or 0))
    local jackpotMultiplier = 1.0
    if jackpotChance > 0 and math.random(100) <= jackpotChance then
        jackpotMultiplier = randomFloat(tonumber(yieldCfg.JackpotMin) or 1.05, tonumber(yieldCfg.JackpotMax) or 1.20)
    end

    local finalOunces = rolledOunces * strainMultiplier * qualityMultiplier * jackpotMultiplier
    if finalOunces < 1 then finalOunces = 1 end
    local maxHarvestOunces = tonumber(weedCfg.MaxHarvestOunces or yieldCfg.OunceMax)
    if maxHarvestOunces and maxHarvestOunces > 0 and finalOunces > maxHarvestOunces then
        finalOunces = maxHarvestOunces
    end

    local finalBuds = math.max(1, math.floor((buds * strainMultiplier * qualityMultiplier) + 0.5))
    if finalBuds < 10 then finalBuds = 10 end
    if finalBuds > 150 then finalBuds = 150 end

    return finalBuds, finalOunces, sizeKey
end

local function ensurePlantedGatherState(src, zone, player)
    if type(zone) ~= "table" or zone.requirePlanting ~= true then
        return true, nil, false
    end
    if not player then
        return false, "Player unavailable", false
    end

    local zoneName = tostring(zone.name or "")
    if zoneName == "" then
        return false, "Invalid planting zone", false
    end

    local minPlantDistance = tonumber(zone.plantingMinDistance or zone.minPlantDistance)
    if not minPlantDistance then
        local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
        minPlantDistance = tonumber(weedCfg.PlantingMinDistanceMeters)
    end
    if not minPlantDistance or minPlantDistance <= 0 then
        minPlantDistance = DEFAULT_PLANT_SPACING_METERS
    end

    local currentPlantCoords = getPlayerPlantCoords(src)

    hydratePlantedStateForSource(src, player)
    plantedGatherState[src] = plantedGatherState[src] or {}
    local crop = plantedGatherState[src][zoneName]
    local existingRemaining = crop and #getReadyHarvestEntries(crop) or 0
    local existingQueued = crop and getPendingGrowHarvestCount(crop) or 0
    local existingPlantCount = existingRemaining + existingQueued

    if existingPlantCount > 0 then
        if not currentPlantCoords then
            return true, nil, false
        end
        local isFarEnough = isFarEnoughFromExistingPlants(crop, currentPlantCoords, minPlantDistance)
        if not isFarEnough then
            print(("^3[Hallowed Hills Server]^7 DEBUG: Plant spacing check blocked new plant for src=%s zone=%s (need %.1fm)"):format(
                tostring(src),
                tostring(zoneName),
                tonumber(minPlantDistance) or DEFAULT_PLANT_SPACING_METERS
            ))
            return true, nil, false
        end
    end

    local seedList = getZoneSeedList(zone)
    local selectedSeed, selectedSeedSlot, selectedSeedInfo = findSeedItemForPlanting(player, seedList)
    if not selectedSeed then
        return false, "You need a weed seed to plant first.", false
    end
    selectedSeedInfo = type(selectedSeedInfo) == "table" and selectedSeedInfo or {}

    local fertilizerItem = tostring(zone.plantingFertilizer or "fertilizer")
    local fertilizerCount = tonumber(zone.plantingFertilizerCount or 1) or 1
    if fertilizerItem ~= "" and fertilizerCount > 0 and not hasItem(player, fertilizerItem, fertilizerCount) then
        return false, ("Missing %dx %s"):format(fertilizerCount, getItemLabel(fertilizerItem)), false
    end

    local seedBefore = getItemAmount(player, selectedSeed)
    local fertilizerBefore = (fertilizerItem ~= "" and fertilizerCount > 0) and getItemAmount(player, fertilizerItem) or 0

    local removedSeed = false
    if selectedSeedSlot and tonumber(selectedSeedSlot) then
        removedSeed = removeItemBySlot(player, selectedSeed, 1, selectedSeedSlot, src)
    end
    if not removedSeed then
        removedSeed = removeItem(player, selectedSeed, 1, src)
    end

    if not removedSeed then
        print(("^1[Hallowed Hills Server]^7 DEBUG: Seed remove failed src=%s zone=%s item=%s before=%d"):format(
            tostring(src),
            tostring(zoneName),
            tostring(selectedSeed),
            tonumber(seedBefore) or 0
        ))
        return false, ("Failed to consume %s"):format(getItemLabel(selectedSeed)), false
    end

    if fertilizerItem ~= "" and fertilizerCount > 0 then
        if not removeItem(player, fertilizerItem, fertilizerCount, src) then
            addItem(player, selectedSeed, 1, src, selectedSeedInfo)
            print(("^1[Hallowed Hills Server]^7 DEBUG: Fertilizer remove failed src=%s zone=%s item=%s need=%d before=%d (seed refunded=%s)"):format(
                tostring(src),
                tostring(zoneName),
                tostring(fertilizerItem),
                fertilizerCount,
                tonumber(fertilizerBefore) or 0,
                tostring(selectedSeed)
            ))
            return false, ("Failed to consume %s"):format(getItemLabel(fertilizerItem)), false
        end
    end

    local seedAfter = getItemAmount(player, selectedSeed)
    local fertilizerAfter = (fertilizerItem ~= "" and fertilizerCount > 0) and getItemAmount(player, fertilizerItem) or 0
    print(("^2[Hallowed Hills Server]^7 DEBUG: Plant consume src=%s zone=%s seed=%s %d->%d fert=%s %d->%d"):format(
        tostring(src),
        tostring(zoneName),
        tostring(selectedSeed),
        tonumber(seedBefore) or 0,
        tonumber(seedAfter) or 0,
        tostring(fertilizerItem ~= "" and fertilizerItem or "none"),
        tonumber(fertilizerBefore) or 0,
        tonumber(fertilizerAfter) or 0
    ))

    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local startingFood = math.max(0, math.min(100, math.floor(tonumber(weedCfg.PlantStartingFood) or 45)))
    local startingHealth = math.max(0, math.min(100, math.floor(tonumber(weedCfg.PlantStartingHealth) or 100)))
    local defaultYield = tonumber(weedCfg.PlantHarvestsPerSeed)
        or tonumber(Config and Config.Processing and Config.Processing.weed and Config.Processing.weed.yield)
        or 1
    local harvests = tonumber(zone.plantYield or zone.plantHarvests or defaultYield) or defaultYield
    if harvests < 1 then harvests = 1 end
    local plantedStrain = choosePlantedWeedStrain(selectedSeed, zone, selectedSeedInfo)
    local plantedQuality = math.random(1, 100)
    local plantedSex = normalizePlantSex(nil)
    local plantedGeneration = math.max(1, math.floor(tonumber(selectedSeedInfo.generation) or 1))
    local growthDurationMs = tonumber(zone.plantGrowthTime)
        or tonumber(zone.growthTime)
        or tonumber(weedCfg.PlantGrowthTimeMs)
        or tonumber(zone.gatherTime)
        or 600000
    local configuredGrowthMs = tonumber(weedCfg.PlantGrowthTimeMs)
    if configuredGrowthMs and configuredGrowthMs >= 1000 and growthDurationMs > configuredGrowthMs then
        growthDurationMs = configuredGrowthMs
    end
    if growthDurationMs < 1000 then growthDurationMs = 1000 end
    local growthReadyAt = getUnixNowMs() + growthDurationMs

    if crop and existingPlantCount > 0 then
        local newTotalRemaining = existingPlantCount + harvests
        local oldQuality = tonumber(crop.quality) or plantedQuality
        local blendedQuality = math.floor((((oldQuality * existingPlantCount) + (plantedQuality * harvests)) / math.max(1, newTotalRemaining)) + 0.5)
        if blendedQuality < 1 then blendedQuality = 1 end
        if blendedQuality > 100 then blendedQuality = 100 end

        crop.remaining = existingRemaining
        crop.seed = selectedSeed
        if not crop.strain or crop.strain == "" then
            crop.strain = plantedStrain
        end
        crop.quality = blendedQuality
        crop.sex = normalizePlantSex(crop.sex, plantedSex)
        crop.generation = math.max(1, math.floor(tonumber(crop.generation) or plantedGeneration))
        appendActiveGrow(crop, harvests, growthReadyAt, {
            seed = selectedSeed,
            strain = plantedStrain,
            quality = plantedQuality,
            food = startingFood,
            health = startingHealth,
            averageFood = startingFood,
            lastFoodProgress = 0,
            sex = plantedSex,
            generation = plantedGeneration,
            parent_female = selectedSeedInfo.parent_female,
            parent_male = selectedSeedInfo.parent_male,
            position = currentPlantCoords
        })
        appendPlantPositionToCrop(crop, currentPlantCoords)
        if currentPlantCoords then
            setLastPlantPosition(src, zoneName, currentPlantCoords)
        end
        plantedGatherState[src][zoneName] = crop
        persistPlantedStateForSource(src, player)
        pushWeedPlantVisuals(src, player)
        print(("^2[Hallowed Hills Server]^7 DEBUG: Added extra plant for src=%s zone=%s plants=%d harvests=%d"):format(
            tostring(src),
            tostring(zoneName),
            #getPlantPositionsForCrop(crop),
            (tonumber(crop.remaining) or 0) + getPendingGrowHarvestCount(crop)
        ))
        return true, ("Planted %s. Total plants in area: %d | Ready in %dm"):format(
            getItemLabel(selectedSeed),
            #getPlantPositionsForCrop(crop),
            math.max(1, math.floor((growthDurationMs / 60000) + 0.5))
        ), true
    end

    local newCrop = {
        remaining = 0,
        seed = selectedSeed,
        strain = plantedStrain,
        quality = plantedQuality,
        food = startingFood,
        health = startingHealth,
        sex = plantedSex,
        generation = plantedGeneration,
        plantX = nil,
        plantY = nil,
        plantZ = nil,
        plantPositions = {},
        activeGrows = {},
        readyHarvests = {}
    }
    appendActiveGrow(newCrop, harvests, growthReadyAt, {
        seed = selectedSeed,
        strain = plantedStrain,
        quality = plantedQuality,
        food = startingFood,
        health = startingHealth,
        averageFood = startingFood,
        lastFoodProgress = 0,
        sex = plantedSex,
        generation = plantedGeneration,
        parent_female = selectedSeedInfo.parent_female,
        parent_male = selectedSeedInfo.parent_male,
        position = currentPlantCoords
    })
    appendPlantPositionToCrop(newCrop, currentPlantCoords)
    plantedGatherState[src][zoneName] = newCrop
    if currentPlantCoords then
        setLastPlantPosition(src, zoneName, currentPlantCoords)
    end
    persistPlantedStateForSource(src, player)
    pushWeedPlantVisuals(src, player)
    print(("^2[Hallowed Hills Server]^7 DEBUG: Created first plant for src=%s zone=%s harvests=%d"):format(
        tostring(src),
        tostring(zoneName),
        harvests
    ))

    return true, ("Planted %s (%s). Ready in %dm"):format(
        getItemLabel(selectedSeed),
        getItemLabel(plantedStrain),
        math.max(1, math.floor((growthDurationMs / 60000) + 0.5))
    ), true
end

function HHFindNearestPlayerWeedPlant(src, maxDistance)
    local player = getPlayer(src)
    if not player then return nil end
    hydratePlantedStateForSource(src, player)

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    local playerCoords = GetEntityCoords(ped)
    local sourceState = plantedGatherState[src]
    if type(sourceState) ~= "table" then return nil end

    local best = nil
    local bestDist = tonumber(maxDistance) or 3.0
    for zoneName, crop in pairs(sourceState) do
        for _, grow in ipairs(getActiveGrowEntries(crop)) do
            HHApplyWeedNutritionDrain(grow, zoneName, getUnixNowMs())
            local pos = sanitizePlantPosition(grow.position)
            if pos then
                local dist = #(playerCoords - vector3(pos.x, pos.y, pos.z))
                if dist <= bestDist then
                    bestDist = dist
                    best = { player = player, zoneName = zoneName, crop = crop, entry = grow, ready = false, distance = dist }
                end
            end
        end
        for _, readyEntry in ipairs(getReadyHarvestEntries(crop)) do
            local pos = sanitizePlantPosition(readyEntry.position)
            if pos then
                local dist = #(playerCoords - vector3(pos.x, pos.y, pos.z))
                if dist <= bestDist then
                    bestDist = dist
                    best = { player = player, zoneName = zoneName, crop = crop, entry = readyEntry, ready = true, distance = dist }
                end
            end
        end
    end
    return best
end

function HHFeedNearestWeedPlant(src, itemName)
    local nearest = HHFindNearestPlayerWeedPlant(src, 3.0)
    if not nearest or not nearest.entry then
        TriggerClientEvent('QBCore:Notify', src, "No planted weed plant nearby.", "error")
        return
    end

    local player = nearest.player
    local usedItem = tostring(itemName or "fertilizer")
    if not hasItem(player, usedItem, 1) then
        TriggerClientEvent('QBCore:Notify', src, ("Missing %s"):format(getItemLabel(usedItem)), "error")
        return
    end
    if not removeItem(player, usedItem, 1, src) then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to use %s"):format(getItemLabel(usedItem)), "error")
        return
    end

    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local maxFood = tonumber(weedCfg.PlantMaxFood) or 100
    local gain = tonumber(weedCfg.PlantFertilizerFoodGain) or 35
    local currentFood = tonumber(nearest.entry.food) or tonumber(weedCfg.PlantStartingFood) or 45
    nearest.entry.food = math.max(0, math.min(maxFood, math.floor(currentFood + gain + 0.5)))
    nearest.entry.health = math.max(0, math.min(100, math.floor((tonumber(nearest.entry.health) or 100) + 8)))

    persistPlantedStateForSource(src, player)
    pushWeedPlantVisuals(src, player)
    TriggerClientEvent('QBCore:Notify', src, ("Fed plant: food %d%%, health %d%%"):format(nearest.entry.food, nearest.entry.health), "success")
end

function HHTryPlantOutsideWeedSeed(src, seedItem)
    local player = getPlayer(src)
    if not player then return end
    local zone = HHGetOutsideWeedPlantZone(seedItem)
    local ok, msg, didPlant = ensurePlantedGatherState(src, zone, player)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, msg or "Could not plant seed.", "error")
        return
    end
    if didPlant then
        TriggerClientEvent('QBCore:Notify', src, msg or "Seed planted.", "success")
    else
        TriggerClientEvent('QBCore:Notify', src, "Move farther away from your other plants before planting another seed.", "error")
    end
end

function HHTryHarvestNearestWeedPlant(src)
    local player = getPlayer(src)
    if not player then return end
    hydratePlantedStateForSource(src, player)

    local nearest = HHFindNearestPlayerWeedPlant(src, 3.0)
    if not nearest or not nearest.crop then
        TriggerClientEvent('QBCore:Notify', src, "No planted weed plant nearby.", "error")
        return
    end

    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local matured = materializeReadyHarvests(nearest.crop, getUnixNowMs(), tonumber(weedCfg.PollinationRadiusMeters) or 10.0, nearest.zoneName)
    if matured and matured > 0 then
        persistPlantedStateForSource(src, player)
        pushWeedPlantVisuals(src, player)
    end

    nearest = HHFindNearestPlayerWeedPlant(src, 3.0)
    if not nearest or nearest.ready ~= true then
        TriggerClientEvent('QBCore:Notify', src, "This plant is not ready for harvest yet.", "error")
        return
    end
    if not hasItem(player, "empty_weed_bag", 1) then
        TriggerClientEvent('QBCore:Notify', src, "You need an empty weed bag to harvest.", "error")
        return
    end
    if not removeItem(player, "empty_weed_bag", 1, src) then
        TriggerClientEvent('QBCore:Notify', src, "Failed to use an empty weed bag.", "error")
        return
    end

    local harvestedPlant = popReadyHarvestEntry(nearest.crop)
    if not harvestedPlant then
        TriggerClientEvent('QBCore:Notify', src, "No harvest-ready plant found.", "error")
        return
    end

    local plantFood = tonumber(harvestedPlant.averageFood or harvestedPlant.food) or 45
    local plantHealth = tonumber(harvestedPlant.health) or 100
    local harvestedQuality = tonumber(harvestedPlant.quality) or tonumber(nearest.crop.quality) or math.random(1, 100)
    if plantFood >= 75 then
        harvestedQuality = harvestedQuality + math.floor(tonumber(weedCfg.PlantHighFoodQualityBonus) or 20)
    elseif plantFood < (tonumber(weedCfg.PlantMinimumFoodAtHarvest) or 20) then
        harvestedQuality = harvestedQuality - math.floor(tonumber(weedCfg.PlantLowFoodQualityPenalty) or 35)
    elseif plantFood < 45 then
        harvestedQuality = harvestedQuality - 15
    end
    if plantHealth < 50 then harvestedQuality = harvestedQuality - 10 end
    if harvestedQuality < 1 then harvestedQuality = 1 end
    if harvestedQuality > 100 then harvestedQuality = 100 end

    local rolledBuds, rolledOunces = getPlantedWeedYieldAmounts({
        strain = harvestedPlant.strain or nearest.crop.strain,
        quality = harvestedQuality
    })
    local budCount = math.max(10, math.min(150, math.floor(tonumber(rolledBuds) or 10)))
    local processedStrain = getProcessedStrainItemFromHarvest(harvestedPlant.strain or nearest.crop.strain)
    if processedStrain == "" then processedStrain = "weed_ogkush" end
    local totalOunces = math.floor(((tonumber(rolledOunces) or 1.0) * 100) + 0.5) / 100
    if totalOunces <= 0 then totalOunces = 1.0 end
    local gramsPerBud = math.floor((((totalOunces * 28.3495) / math.max(1, budCount)) * 100) + 0.5) / 100

    addItem(player, "weed_bag", 1, src, {
        grown = true,
        bagged = true,
        seed = harvestedPlant.seed or nearest.crop.seed,
        strain = processedStrain,
        source_strain = processedStrain,
        harvest_strain = "cannabis0",
        sex = normalizePlantSex(harvestedPlant.sex, nearest.crop.sex),
        fertilized = false,
        generation = math.max(1, math.floor(tonumber(harvestedPlant.generation) or tonumber(nearest.crop.generation) or 1)),
        quality = harvestedQuality,
        food = math.max(0, math.min(100, math.floor(plantFood))),
        health = math.max(0, math.min(100, math.floor(plantHealth))),
        buds = budCount,
        bud_count = budCount,
        ounces = totalOunces,
        unit_oz = totalOunces,
        weight_per_ounce = tonumber(weedCfg.RawCannabisWeightPerOunce) or 5000,
        nugget_size_g = gramsPerBud,
        market_value = math.max(1, math.floor((50 + harvestedQuality) * 1.15))
    })

    local pendingCount = getPendingGrowHarvestCount(nearest.crop)
    if (tonumber(nearest.crop.remaining) or 0) <= 0 and pendingCount <= 0 then
        plantedGatherState[src][nearest.zoneName] = nil
    end
    persistPlantedStateForSource(src, player)
    pushWeedPlantVisuals(src, player)
    TriggerClientEvent('QBCore:Notify', src, ("Harvested Weed Bag: %.1foz | Quality %d%%"):format(totalOunces, harvestedQuality), "success")
end

local function getRequiredProcessBucket(zone)
    if type(zone) ~= "table" then return nil end

    local directBucket = tonumber(zone.bucket or zone.instanceBucket)
    if directBucket and directBucket > 0 then
        return math.floor(directBucket)
    end

    local processType = tostring(zone.processType or ""):lower()
    if processType == "" then
        return nil
    end

    local cfg = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types[processType]

    if cfg and cfg.bucket then
        local cfgBucket = tonumber(cfg.bucket)
        if cfgBucket and cfgBucket > 0 then
            return math.floor(cfgBucket)
        end
    end

    return nil
end

local function canPlayerUseProcessingZone(src, zone)
    local requiredBucket = getRequiredProcessBucket(zone)
    if not requiredBucket then
        return true, nil, tonumber(GetPlayerRoutingBucket(src)) or 0
    end

    local processType = tostring(zone and zone.processType or ""):lower()
    if processType ~= "" then
        local ok, allowed = pcall(function()
            return exports['hh_private_shells']:CanUseShellBusinessProcessing(src, processType)
        end)
        if ok and allowed == true then
            return true, requiredBucket, tonumber(GetPlayerRoutingBucket(src)) or 0
        end

        local privateOk, privateAllowed = pcall(function()
            return exports['hh_private_shells']:CanUsePrivateProcessInstance(src, processType)
        end)
        if privateOk and privateAllowed == true then
            return true, requiredBucket, tonumber(GetPlayerRoutingBucket(src)) or 0
        end
    end

    local playerBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    return playerBucket == requiredBucket, requiredBucket, playerBucket
end

local bucketStateCache = {}
-- HH v15: occupants tracked for safe evacuation during an interior resource stop.
local activeProcessingInteriorBySource = {}

local function pushProcessBucketState(src, bucket)
    src = tonumber(src)
    if not src then return end

    local normalized = tonumber(bucket) or 0
    if bucketStateCache[src] == normalized then
        return
    end

    bucketStateCache[src] = normalized
    TriggerClientEvent('hh:processBucketUpdated', src, normalized)

    local ok, playerRef = pcall(function()
        return Player(src)
    end)
    if ok and playerRef and playerRef.state then
        playerRef.state:set('hhProcessBucket', normalized, true)
    end
end

local function syncProcessBucketState(src)
    src = tonumber(src)
    if not src then return end
    pushProcessBucketState(src, tonumber(GetPlayerRoutingBucket(src)) or 0)
end

-- Spawn a zone
local function spawnZone(zoneType, zoneData, events)
    local key = zoneType .. "_" .. zoneData.name
    if activeZones[key] then return end -- already active

    -- Spawn immediately without proximity check for initial load
    TriggerClientEvent(events.spawnEvent, -1, zoneData)
    activeZones[key] = true
    print("^2[Hallowed Hills Server]^7 DEBUG: Initial spawn of " .. zoneType .. " zone '" .. zoneData.name .. "'")
end

-- Despawn a zone - MODIFIED: Only despawn growing zones based on proximity
local function despawnZone(zoneType, zoneData, events)
    local key = zoneType .. "_" .. zoneData.name
    if not activeZones[key] then return end -- already inactive
    
    -- KEEP GATHERING AND PROCESSING ZONES PERMANENTLY
    -- Only check proximity for growing zones
    if zoneType == "growing" then
        local players = GetPlayers()
        if #players == 0 then
            return -- Don't despawn if there are no players in the server
        end
        
        local isNear, _ = isPlayerNearZone(zoneData.coords, proximityRadius)
        if not isNear then
            TriggerClientEvent(events.despawnEvent, -1, zoneData.name)
            activeZones[key] = false
            print("^2[Hallowed Hills Server]^7 DEBUG: Despawned growing zone '" .. zoneData.name .. "' (no players nearby)")
        end
    else
        -- Gathering and processing zones stay active permanently
        -- No despawning
    end
end

-- Initial spawn of all zones
function InitialSpawnAllZones()
    print("^2[Hallowed Hills Server]^7 Performing initial spawn of all zones...")
    if not ensureConfig() then
        print("^1[Hallowed Hills Server]^7 Config not ready; skipping initial spawn")
        return
    end
    
    local totalZones = 0
    for _, zType in ipairs(zoneTypes) do
        local zones = Config[zType.configKey] or {}
        for _, zone in ipairs(zones) do
            spawnZone(zType.type, zone, zType)
            totalZones = totalZones + 1
        end
    end
    
    print("^2[Hallowed Hills Server]^7 Initial spawn complete. Total zones: " .. totalZones)
end

function syncActiveZonesForPlayer(playerId, reason)
    local src = tonumber(playerId)
    if not src or src <= 0 then
        return
    end

    if not ensureConfig() then
        print("^1[Hallowed Hills Server]^7 Config not ready; skipping player zone sync")
        return
    end

    syncProcessBucketState(src)

    local player = getPlayer(src)
    if player then
        hydratePlantedStateForSource(src, player)
        pushWeedPlantVisuals(src, player)
    end

    local synced = 0
    for _, zType in ipairs(zoneTypes) do
        local zones = Config[zType.configKey] or {}
        for _, zone in ipairs(zones) do
            local key = zType.type .. "_" .. zone.name
            if activeZones[key] then
                TriggerClientEvent(zType.spawnEvent, src, zone)
                synced = synced + 1
            end
        end
    end

    print(("^2[Hallowed Hills Server]^7 Zone sync -> player %s (%s), zones=%d"):format(
        tostring(src),
        tostring(reason or "manual"),
        synced
    ))
end

-- Main loop for proximity-based management
function InitializeZoneManagement()
    print("^2[Hallowed Hills Server]^7 Starting zone management loop...")

    Citizen.CreateThread(function()
        -- Wait a bit before starting proximity checks to let initial spawn complete
        Citizen.Wait(5000)
        
        while true do
            Citizen.Wait(zoneCheckInterval)
            
            for _, zType in ipairs(zoneTypes) do
                if not ensureConfig() then
                    break
                end
                local zones = Config[zType.configKey] or {}
                for _, zone in ipairs(zones) do
                    -- Only perform proximity checks for despawning
                    despawnZone(zType.type, zone, zType)
                    
                    -- For respawning based on proximity (if zone was previously despawned)
                    -- Only check growing zones for respawning
                    if zType.type == "growing" then
                        local key = zType.type .. "_" .. zone.name
                        if not activeZones[key] then
                            local isNear, playerId = isPlayerNearZone(zone.coords, proximityRadius)
                            if isNear then
                                TriggerClientEvent(zType.spawnEvent, -1, zone)
                                activeZones[key] = true
                                print("^2[Hallowed Hills Server]^7 DEBUG: Respawned growing zone '" .. zone.name .. "' (player " .. playerId .. " nearby)")
                            end
                        end
                    end
                end
            end

            -- Debug: log active zone count
            local activeCount, totalCount = 0, 0
            for _, zType in ipairs(zoneTypes) do
                local zones = Config[zType.configKey] or {}
                for _, zone in ipairs(zones) do
                    totalCount = totalCount + 1
                    if activeZones[zType.type .. "_" .. zone.name] then
                        activeCount = activeCount + 1
                    end
                end
            end
            print("^2[Hallowed Hills Server]^7 DEBUG: Active zones: " .. activeCount .. "/" .. totalCount)
        end
    end)
end

-- Gathering handler (server-authoritative)
RegisterNetEvent('gc_gangs:gatherResource', function(zoneData)
    local src = source
    if type(zoneData) ~= "table" or not zoneData.name then return end
    if HHIsAllowedGatherZone and not HHIsAllowedGatherZone(zoneData) then return end

    local zone = findZoneByName(Config.GatherZones, zoneData.name)
    if not zone then return end
    zone = normalizeGatherZoneForOverrides(zone)

    local state = getActionState(src)
    local requiresGatherLock = zone.requirePlanting ~= true
    if not requiresGatherLock and isActionLocked(state, "gathering") then
        local active = state.gathering or {}
        if active.plantedAction == true then
            local remainingMs = math.max(0, math.floor((tonumber(active.expires) or 0) - getNowMs()))
            local remainingSec = math.floor((remainingMs / 1000) + 0.5)
            TriggerClientEvent('QBCore:Notify', src, ("You are already gathering (%ds left)"):format(remainingSec), "error")
            return
        end
        local lockedZone = state.gathering and state.gathering.zone or "unknown"
        clearAction(src, "gathering")
        print(("^3[Hallowed Hills Server]^7 DEBUG: Cleared legacy gather lock for planted flow src=%s previousZone=%s"):format(
            tostring(src),
            tostring(lockedZone)
        ))
    end
    if requiresGatherLock and isActionLocked(state, "gathering") then
        local active = state.gathering or {}
        local remainingMs = math.max(0, math.floor((tonumber(active.expires) or 0) - getNowMs()))
        local remainingSec = math.floor((remainingMs / 1000) + 0.5)
        print(("^3[Hallowed Hills Server]^7 DEBUG: Gather blocked (already gathering) src=%s currentZone=%s lockedZone=%s remainingMs=%d"):format(
            tostring(src),
            tostring(zoneData and zoneData.name or "unknown"),
            tostring(active.zone or "unknown"),
            remainingMs
        ))
        TriggerClientEvent('QBCore:Notify', src, ("You are already gathering (%ds left)"):format(remainingSec), "error")
        return
    end

    local ped = GetPlayerPed(src)
    if ped and DoesEntityExist(ped) then
        local dist = getDistanceToZone(GetEntityCoords(ped), zone)
        local maxDist = (tonumber(zone.radius) or 2.0) + 3.0
        if dist > maxDist then
            TriggerClientEvent('QBCore:Notify', src, "You are too far from the gathering zone", "error")
            return
        end
    end

    if zone.requiredTool then
        local hasTool = true
        if QBCore and QBCore.Functions and QBCore.Functions.GetPlayer then
            local Player = QBCore.Functions.GetPlayer(src)
            if Player and Player.Functions and Player.Functions.GetItemByName then
                hasTool = Player.Functions.GetItemByName(zone.requiredTool) ~= nil
            end
        end
        if not hasTool then
            TriggerClientEvent('QBCore:Notify', src, "You need a " .. zone.requiredTool .. " to gather this resource", "error")
            return
        end
    end

    -- Determine skill type and bonuses
    local skillType = resolveGatherSkillType(zone)
    local requiredSkillLevel = getGatherRequiredLevel(zone, skillType)
    if requiredSkillLevel > 0 then
        local playerSkillLevel = tonumber(getPlayerSkillLevel(src, skillType)) or 1
        if playerSkillLevel < requiredSkillLevel then
            TriggerClientEvent('QBCore:Notify', src, ("Requires %s level %d (Current: %d)"):format(skillType, requiredSkillLevel, playerSkillLevel), "error")
            return
        end
    end

    local canUseTalent, denyReason = canUseGatherTalent(src, zone)
    if not canUseTalent then
        TriggerClientEvent('QBCore:Notify', src, denyReason or "Required talent not unlocked.", "error")
        return
    end

    local Player = getPlayer(src)
    local plantedActionPerformed = false
    if zone.requirePlanting == true then
        local plantedOk, plantedMsg, didPlant = ensurePlantedGatherState(src, zone, Player)
        if not plantedOk then
            TriggerClientEvent('QBCore:Notify', src, plantedMsg or "You need to plant first.", "error")
            return
        end
        plantedActionPerformed = didPlant == true
        if plantedMsg and plantedMsg ~= "" then
            TriggerClientEvent('QBCore:Notify', src, plantedMsg, "success")
        end
    end

    local skillBonuses = getPlayerSkillBonuses(src)
    local skillBonusData = skillBonuses[skillType] or { speed = 0, yield = 0 }
    
    -- Apply skill bonuses to gather time
    local gatherDuration = tonumber(zone.gatherTime)
        or (Config and Config.GatherTime)
        or math.random(5000, 10000)

    -- For plant-required gather zones, use a short interaction timer.
    -- Long growth windows should not lock the player as "already gathering".
    if zone.requirePlanting == true then
        local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
        local plantingActionMs = tonumber(zone.plantingActionTime)
            or tonumber(weedCfg.PlantingActionTimeMs)
            or 5000
        if plantingActionMs < 1000 then
            plantingActionMs = 1000
        end
        if gatherDuration ~= plantingActionMs then
            print(("^3[Hallowed Hills Server]^7 DEBUG: Overriding planting gather duration for zone=%s from %dms to %dms"):format(
                tostring(zone.name),
                tonumber(gatherDuration) or 0,
                tonumber(plantingActionMs) or 0
            ))
        end
        gatherDuration = plantingActionMs
    end
    if gatherDuration < 1000 then gatherDuration = 1000 end

    -- Apply skill speed bonus
    local speedBonus = skillBonusData.speed or 0
    if speedBonus > 0 then
        gatherDuration = gatherDuration - math.floor(gatherDuration * (speedBonus / 100))
    end

    if requiresGatherLock or plantedActionPerformed then
        state.gathering = {
            zone = zone.name,
            skillType = skillType,
            expires = getNowMs() + gatherDuration + 500,
            plantedAction = plantedActionPerformed == true
        }
        print(("^2[Hallowed Hills Server]^7 DEBUG: Gather state set src=%s zone=%s durationMs=%d expiresAt=%d planted=%s"):format(
            tostring(src),
            tostring(zone.name),
            gatherDuration,
            tonumber(state.gathering.expires) or 0,
            tostring(plantedActionPerformed == true)
        ))
    else
        print(("^2[Hallowed Hills Server]^7 DEBUG: Gather lock bypassed for planted zone src=%s zone=%s durationMs=%d"):format(
            tostring(src),
            tostring(zone.name),
            gatherDuration
        ))
    end

    TriggerClientEvent('gc_gangs:doGatherAnimation', src, zone, gatherDuration)
end)

RegisterNetEvent('gc_gangs:gatherCompleted', function(zoneName)
    local src = source
    if not zoneName then return end
    if HHIsAllowedGatherZone and not HHIsAllowedGatherZone(zoneName) then return end

    local zone = findZoneByName(Config.GatherZones, zoneName)
    if not zone then return end
    zone = normalizeGatherZoneForOverrides(zone)

    local state = getActionState(src)
    local gatherSkillType = resolveGatherSkillType(zone)
    local plantedActionPerformed = false
    if zone.requirePlanting ~= true then
        if not isActionLocked(state, "gathering") or (state.gathering and state.gathering.zone ~= zoneName) then
            local locked = isActionLocked(state, "gathering")
            local lockedZone = state and state.gathering and state.gathering.zone or "none"
            print(("^3[Hallowed Hills Server]^7 DEBUG: Gather completion ignored src=%s zone=%s locked=%s lockedZone=%s"):format(
                tostring(src),
                tostring(zoneName),
                tostring(locked),
                tostring(lockedZone)
            ))
            return
        end

        gatherSkillType = (state.gathering and state.gathering.skillType) or gatherSkillType
        clearAction(src, "gathering", zoneName)
        print(("^2[Hallowed Hills Server]^7 DEBUG: Gather lock cleared by completion src=%s zone=%s"):format(
            tostring(src),
            tostring(zoneName)
        ))
    elseif state and state.gathering and state.gathering.zone == zoneName then
        gatherSkillType = (state.gathering and state.gathering.skillType) or gatherSkillType
        plantedActionPerformed = state.gathering.plantedAction == true
        clearAction(src, "gathering", zoneName)
    end

    local ped = GetPlayerPed(src)
    if ped and DoesEntityExist(ped) then
        local dist = getDistanceToZone(GetEntityCoords(ped), zone)
        local maxDist = (tonumber(zone.radius) or 2.0) + 3.0
        if dist > maxDist then return end
    end

    local Player = getPlayer(src)
    if not Player then return end

    local function awardPlantingActionXP()
        if not plantedActionPerformed then
            return
        end

        local tree, amount = resolveGatherXP(zone)
        TalentXP.awardAction(src, tree, amount, "Planting")
        addSkillXP(src, gatherSkillType, math.max(1, math.floor(tonumber(zone.amount) or 1)))
        plantedActionPerformed = false
    end

    local plantedCrop = nil
    local harvestedPlant = nil
    if zone.requirePlanting == true then
        hydratePlantedStateForSource(src, Player)
        local playerCrops = plantedGatherState[src]
        local crop = playerCrops and playerCrops[zone.name]
        if not crop then
            awardPlantingActionXP()
            TriggerClientEvent('QBCore:Notify', src, "No planted crop available. Plant seeds first.", "error")
            return
        end

        local nowMs = getUnixNowMs()
        local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
        local pollinationRadius = tonumber(zone.pollinationRadius)
            or tonumber(zone.pollinationRadiusMeters)
            or tonumber(weedCfg.PollinationRadiusMeters)
            or 5.0
        local matured, nextReadyAt = materializeReadyHarvests(crop, nowMs, pollinationRadius, zone.name)
        if matured > 0 then
            TriggerClientEvent('QBCore:Notify', src, ("Plant matured: %d harvest ready"):format(matured), "success")
            print(("^2[Hallowed Hills Server]^7 DEBUG: Plant growth matured src=%s zone=%s matured=%d ready=%d pending=%d"):format(
                tostring(src),
                tostring(zone.name),
                matured,
                tonumber(crop.remaining) or 0,
                getPendingGrowHarvestCount(crop)
            ))
        end

        local remaining = #getReadyHarvestEntries(crop)
        if remaining <= 0 then
            persistPlantedStateForSource(src, Player)
            pushWeedPlantVisuals(src, Player)
            awardPlantingActionXP()
            if nextReadyAt then
                local waitSeconds = math.max(1, math.floor(((nextReadyAt - nowMs) / 1000) + 0.5))
                local waitMinutes = math.floor(waitSeconds / 60)
                local waitRemainderSeconds = waitSeconds % 60
                TriggerClientEvent('QBCore:Notify', src, ("Plant still growing: %dm %02ds"):format(waitMinutes, waitRemainderSeconds), "primary")
            else
                TriggerClientEvent('QBCore:Notify', src, "No planted crop available. Plant seeds first.", "error")
            end
            return
        end

        if not hasItem(Player, "empty_weed_bag", 1) then
            persistPlantedStateForSource(src, Player)
            pushWeedPlantVisuals(src, Player)
            awardPlantingActionXP()
            TriggerClientEvent('QBCore:Notify', src, "You need an empty weed bag to harvest.", "error")
            return
        end
        if not removeItem(Player, "empty_weed_bag", 1, src) then
            persistPlantedStateForSource(src, Player)
            pushWeedPlantVisuals(src, Player)
            awardPlantingActionXP()
            TriggerClientEvent('QBCore:Notify', src, "Failed to use an empty weed bag.", "error")
            return
        end

        plantedCrop = crop

        harvestedPlant = popReadyHarvestEntry(crop)
        if not harvestedPlant then
            persistPlantedStateForSource(src, Player)
            pushWeedPlantVisuals(src, Player)
            awardPlantingActionXP()
            TriggerClientEvent('QBCore:Notify', src, "No harvest-ready plant found.", "error")
            return
        end

        local pendingCount = getPendingGrowHarvestCount(crop)
        if crop.remaining <= 0 and pendingCount <= 0 then
            playerCrops[zone.name] = nil
            TriggerClientEvent('QBCore:Notify', src, "Crop depleted. Plant again to keep harvesting.", "primary")
        elseif crop.remaining <= 0 and pendingCount > 0 then
            local nextReadyAt = getNextActiveGrowReadyAt(crop)
            local waitSeconds = math.max(1, math.floor(((tonumber(nextReadyAt) or nowMs) - nowMs) / 1000 + 0.5))
            local waitMinutes = math.floor(waitSeconds / 60)
            local waitRemainderSeconds = waitSeconds % 60
            TriggerClientEvent('QBCore:Notify', src, ("Current plant harvested. Next ready in %dm %02ds"):format(waitMinutes, waitRemainderSeconds), "primary")
        end
        persistPlantedStateForSource(src, Player)
        pushWeedPlantVisuals(src, Player)
    end

    awardPlantingActionXP()

    local itemName = zone.resource
    if tostring(zone.name or ""):lower() == "cotton_1" and tostring(itemName or ""):lower() ~= "cotton" then
        print(("[Hallowed Hills Server] gather override: zone=%s resource=%s -> cotton"):format(
            tostring(zone.name),
            tostring(itemName)
        ))
        itemName = "cotton"
    end
    local itemAmount = tonumber(zone.amount) or 1
    local xpSourceAmount = itemAmount
    if itemAmount < 1 then itemAmount = 1 end

    if not itemName or itemName == "" then
        TriggerClientEvent('QBCore:Notify', src, "This resource has no item configured.", "error")
        return
    end

    local gatherInfo = nil
    if zone.requirePlanting == true and itemName == "cannabis0" and plantedCrop then
        local harvestedSex = normalizePlantSex(harvestedPlant and harvestedPlant.sex, plantedCrop.sex)
        local harvestedQuality = tonumber(harvestedPlant and harvestedPlant.quality) or tonumber(plantedCrop.quality) or math.random(1, 100)
        local plantFood = tonumber(harvestedPlant and (harvestedPlant.averageFood or harvestedPlant.food)) or tonumber(plantedCrop.food) or 45
        local plantHealth = tonumber(harvestedPlant and harvestedPlant.health) or tonumber(plantedCrop.health) or 100
        local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
        if plantFood >= 75 then
            harvestedQuality = harvestedQuality + math.floor(tonumber(weedCfg.PlantHighFoodQualityBonus) or 20)
        elseif plantFood < (tonumber(weedCfg.PlantMinimumFoodAtHarvest) or 20) then
            harvestedQuality = harvestedQuality - math.floor(tonumber(weedCfg.PlantLowFoodQualityPenalty) or 35)
        elseif plantFood < 45 then
            harvestedQuality = harvestedQuality - 15
        end
        if plantHealth < 50 then
            harvestedQuality = harvestedQuality - 10
        end
        if harvestedQuality < 1 then harvestedQuality = 1 end
        if harvestedQuality > 100 then harvestedQuality = 100 end
        local harvestedGeneration = math.max(1, math.floor(tonumber(harvestedPlant and harvestedPlant.generation) or tonumber(plantedCrop.generation) or 1))

        local rolledBuds, rolledOunces = getPlantedWeedYieldAmounts(plantedCrop)
        local budCount = math.max(10, math.min(150, math.floor(tonumber(rolledBuds) or 10)))
        local sourceStrainRaw = harvestedPlant and harvestedPlant.strain or plantedCrop.strain
        local processedStrain = getProcessedStrainItemFromHarvest(sourceStrainRaw)
        if processedStrain == "" then
            processedStrain = "weed_ogkush"
        end
        local harvestStrain = getHarvestStrainItemFromProcessed(processedStrain)
        local totalOunces = tonumber(rolledOunces) or 0
        local unitOz = math.floor((totalOunces * 100) + 0.5) / 100
        if unitOz <= 0 then unitOz = 1.0 end
        local gramsPerBud = 0.0
        if totalOunces > 0 and budCount > 0 then
            gramsPerBud = (totalOunces * 28.3495) / budCount
            gramsPerBud = math.floor((gramsPerBud * 100) + 0.5) / 100
        end

        local isFertilized = false
        if isFertilized then
            local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
            local femaleStrain = normalizeStrainItemKey(processedStrain)
            local maleStrain = normalizeStrainItemKey(harvestedPlant and (harvestedPlant.pollinated_by or harvestedPlant.parent_male))
            if maleStrain == "" then
                maleStrain = femaleStrain
            end
            local hybridKey = buildHybridStrainKey(femaleStrain, maleStrain)
            local hybridName = prettyLabelFromStrainKey(hybridKey)
            local seedMin = math.max(1, math.floor(tonumber(weedCfg.PollinatedSeedYieldMin) or 2))
            local seedMax = math.max(seedMin, math.floor(tonumber(weedCfg.PollinatedSeedYieldMax) or 5))
            local seedAmount = math.random(seedMin, seedMax)
            local marketValue = math.max(1, math.floor((60 + (harvestedQuality * 2)) * (1 + (harvestedGeneration * 0.05))))

            itemName = "weed_seeds"
            itemAmount = seedAmount
            gatherInfo = {
                grown = true,
                seed = true,
                hybrid = true,
                sex = harvestedSex,
                fertilized = true,
                seed_item = itemName,
                source_seed = harvestedPlant and harvestedPlant.seed or plantedCrop.seed,
                source_strain = femaleStrain,
                strain = hybridKey,
                strain_key = hybridKey,
                strain_name = hybridName,
                parent_female = femaleStrain,
                parent_male = maleStrain,
                parent_strains = { femaleStrain, maleStrain },
                generation = harvestedGeneration + 1,
                quality = harvestedQuality,
                market_value = marketValue
            }
        else
            -- One planted seed produces one metadata weed bag.
            itemName = "weed_bag"
            itemAmount = 1
            gatherInfo = {
                grown = true,
                bagged = true,
                seed = harvestedPlant and harvestedPlant.seed or plantedCrop.seed,
                strain = processedStrain,
                source_strain = processedStrain,
                harvest_strain = harvestStrain,
                sex = harvestedSex,
                fertilized = false,
                generation = harvestedGeneration,
                quality = harvestedQuality,
                food = math.max(0, math.min(100, math.floor(plantFood))),
                health = math.max(0, math.min(100, math.floor(plantHealth))),
                market_value = math.max(1, math.floor((50 + harvestedQuality) * (1 + (harvestedGeneration * 0.03)))),
                buds = budCount,
                bud_count = budCount,
                ounces = totalOunces,
                unit_oz = unitOz,
                weight_per_ounce = tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000,
                nugget_size_g = gramsPerBud
            }
        end
    end

    if not itemExists(itemName) then
        local normalizedStrain = normalizeStrainItemKey(itemName)
        if normalizedStrain ~= "" and itemExists("cannabis0") then
            itemName = "cannabis0"
            if type(gatherInfo) == "table" then
                gatherInfo.strain = normalizeStrainItemKey(gatherInfo.strain or normalizedStrain)
                gatherInfo.strain_key = gatherInfo.strain or normalizedStrain
                gatherInfo.source_strain = normalizeStrainItemKey(gatherInfo.source_strain or normalizedStrain)
                gatherInfo.harvest_strain = "cannabis0"
            end
        end
    end

    if not itemExists(itemName) then
        TriggerClientEvent('QBCore:Notify', src, ("Item not configured: %s"):format(itemName), "error")
        return
    end

    -- Apply skill yield bonus
    local skillBonuses = getPlayerSkillBonuses(src)
    local skillBonusData = skillBonuses[gatherSkillType] or { yield = 0, speed = 0 }
    local yieldBonus = skillBonusData.yield or 0
    local isPlantedHarvest = zone.requirePlanting == true and gatherInfo ~= nil
    local actualAmount = itemAmount
    if not isPlantedHarvest and yieldBonus > 0 then
        local extraItems = math.floor(itemAmount * (yieldBonus / 100))
        actualAmount = itemAmount + extraItems
    end

    -- Talent-based extra gather chance (gather_1..4 / mine_1..4).
    if not isPlantedHarvest then
        local talentChance = getTalentGatherExtraChancePct(src, gatherSkillType)
        if talentChance > 0 and math.random(1, 100) <= talentChance then
            actualAmount = actualAmount + 1
        end
    end

    if gatherInfo and tonumber(gatherInfo.ounces) and not isPlantedHarvest then
        local unitOz = (tonumber(gatherInfo.ounces) or 0) / math.max(1, actualAmount)
        gatherInfo.unit_oz = math.floor((unitOz * 100) + 0.5) / 100
    end

    addItem(Player, itemName, actualAmount, src, gatherInfo)

    if zone.requirePlanting == true and gatherInfo and tonumber(gatherInfo.ounces) then
        TriggerClientEvent('QBCore:Notify', src, ("Harvested %s: %.1foz (~%d buds)"):format(
            getItemLabel(itemName),
            gatherInfo.ounces,
            tonumber(gatherInfo.bud_count) or 0
        ), "success")
    elseif zone.requirePlanting == true and gatherInfo and gatherInfo.seed == true then
        TriggerClientEvent('QBCore:Notify', src, ("Harvested %dx %s (%s)"):format(
            tonumber(actualAmount) or tonumber(itemAmount) or 1,
            getItemLabel(itemName),
            tostring(gatherInfo.strain_name or gatherInfo.strain_key or "Hybrid")
        ), "success")
    end

    -- Award player/talent XP on successful gather completion.
    local tree, amount = resolveGatherXP(zone)
    TalentXP.awardAction(src, tree, amount, "Gathering")
    
    -- Award skill XP
    addSkillXP(src, gatherSkillType, xpSourceAmount)
end)

RegisterNetEvent('gc_gangs:gatherCancelled', function(zoneName, reason)
    local src = source
    if zoneName and HHIsAllowedGatherZone and not HHIsAllowedGatherZone(zoneName) then return end
    local state = activeActions[src]
    if not state or not state.gathering then
        return
    end

    local activeZoneName = state.gathering.zone
    if zoneName and zoneName ~= "" and activeZoneName ~= zoneName then
        return
    end

    clearAction(src, "gathering", activeZoneName)
    print(("^3[Hallowed Hills Server]^7 Gather lock cleared for src=%s zone=%s reason=%s"):format(
        tostring(src),
        tostring(activeZoneName),
        tostring(reason or "client_cancel")
    ))
end)

-- Processing handler (server-authoritative)
RegisterNetEvent('gc_gangs:processItem', function(processType, zoneData, processingMeta)
    local src = source
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(processType) then return end
    local zoneName = type(zoneData) == "table" and zoneData.name or nil
    local zone = zoneName and findZoneByName(Config.ProcessingZones, zoneName) or nil

    if not zone and processType then
        for _, z in ipairs(Config.ProcessingZones or {}) do
            if z.processType == processType then
                zone = z
                break
            end
        end
    end
    if not zone then return end
    local processKey = tostring(zone.processType or processType or ""):lower()
    local cartelChoice = tostring(type(processingMeta) == "table" and processingMeta.cartelChoice or "none")
    local cartelContext = HHCartelControl.buildContext(src, processKey)
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local weedPressBaseOz = math.max(1, math.floor(tonumber(weedCfg.BrickInputCount) or 16))
    local weedPressRequiredOz = weedPressBaseOz
    local weedPressBatchCount = 1
    local weedPressStrain = nil
    local reservedResolved = nil
    local reservedConsumedInfos = nil
    local reservedConsumedEntries = nil
    local reservedMixBatchCount = nil

    if processKey == "meth" then
        local Player = getPlayer(src)
        if not Player then return end
        local req = getMethRequirementsForPlayer(src)
        local okReq, errReq = hasMethRequirements(Player, req)
        if not okReq then
            TriggerClientEvent('QBCore:Notify', src, errReq or "Missing meth ingredients", "error")
            return
        end
    end

    if processKey == "weed_brick" then
        local Player = getPlayer(src)
        if not Player then return end

        local maxBatchCap = math.max(1, math.floor(tonumber(zone.maxBatchCount or weedCfg.BrickMaxBatchPerPress) or 9999))
        local solvedSingle, detail = findWeedBrickSolution(Player, weedPressBaseOz, nil, src)
        if not solvedSingle then
            local required = (detail and tonumber(detail.targetCenti) or (weedPressBaseOz * 100)) / 100.0
            local bestOz = ((detail and tonumber(detail.bestTotal)) or 0) / 100.0
            if bestOz > 0 then
                TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total for one brick. You currently have %.2foz available."):format(
                    required,
                    bestOz
                ), "error")
            else
                TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total marijuana for one brick."):format(required), "error")
            end
            return
        end

        local bestTotalCenti = math.max(0, math.floor(tonumber((detail and detail.bestTotal) or solvedSingle.totalCenti) or 0))
        local maxByInventory = math.max(1, math.floor(bestTotalCenti / (weedPressBaseOz * 100)))
        local desiredBatchCount = math.max(1, math.min(maxBatchCap, maxByInventory))

        local solved, solvedDetail = nil, nil
        for batch = desiredBatchCount, 1, -1 do
            local requiredOz = weedPressBaseOz * batch
            solved, solvedDetail = findWeedBrickSolution(Player, requiredOz, nil, src)
            if solved then
                weedPressBatchCount = batch
                weedPressRequiredOz = requiredOz
                break
            end
        end

        if not solved then
            local fallbackDetail = solvedDetail or detail
            local required = (fallbackDetail and tonumber(fallbackDetail.targetCenti) or (weedPressRequiredOz * 100)) / 100.0
            local bestOz = ((fallbackDetail and tonumber(fallbackDetail.bestTotal)) or 0) / 100.0
            if bestOz > 0 then
                TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total for this press. You currently have %.2foz available."):format(
                    required,
                    bestOz
                ), "error")
            else
                TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total marijuana for the press."):format(required), "error")
            end
            return
        end
        weedPressStrain = tostring(solved.strain or "")
    end

    local shellStationPoint = nil
    local shellStationRadius = nil
    local shellStationAllowed = false
    local interiorStationPoint = nil
    local interiorStationRadius = nil
    local interiorStationAllowed = false
    if type(zoneData) == "table" and zoneData.hhShellStation == true then
        local requestedProcessType = tostring(zoneData.processType or processType or zone.processType or ""):lower()
        shellStationPoint = normalizeZoneCoords(zoneData.coords)
        shellStationRadius = tonumber(zoneData.radius)
        if requestedProcessType ~= "" then
            local ok, allowed = pcall(function()
                return exports['hh_private_shells']:CanUseShellBusinessProcessing(src, requestedProcessType)
            end)
            shellStationAllowed = ok and allowed == true
        end
    end

    if type(zoneData) == "table" and zoneData.hhInteriorStation == true then
        local requestedProcessType = tostring(zoneData.processType or processType or zone.processType or ""):lower()
        local configuredProcessType = tostring(zone.processType or ""):lower()
        if requestedProcessType ~= "" and requestedProcessType == configuredProcessType then
            local requiredBucket = getRequiredProcessBucket(zone)
            local currentBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
            if requiredBucket and currentBucket == requiredBucket then
                interiorStationPoint = normalizeZoneCoords(zoneData.coords)
                interiorStationRadius = tonumber(zoneData.radius)
                interiorStationAllowed = interiorStationPoint ~= nil
            end
        end
    end

    if shellStationAllowed or interiorStationAllowed then
        cartelContext.protected = false
        cartelContext.promptRequired = false
        cartelContext.defaultChoice = "owner"
        cartelContext.ownerId = nil
        cartelContext.ownerName = nil
        cartelContext.baseBankFee = 0
        cartelContext.productTaxPercent = 0
    end

    local bucketOk, requiredBucket, playerBucket = canPlayerUseProcessingZone(src, zone)
    if not bucketOk then
        TriggerClientEvent('QBCore:Notify', src, ("Wrong instance for this processor (need bucket %d, current %d)"):format(requiredBucket, playerBucket), "error")
        return
    end

    local state = getActionState(src)
    if isActionLocked(state, "processing") then
        TriggerClientEvent('QBCore:Notify', src, "You are already processing", "error")
        return
    end

    local ped = GetPlayerPed(src)
    if ped and DoesEntityExist(ped) then
        local pedCoords = GetEntityCoords(ped)
        if shellStationAllowed and shellStationPoint then
            local dist = #(pedCoords - shellStationPoint)
            local maxDist = (shellStationRadius or tonumber(zone.radius) or 2.0) + 3.0
            if dist > maxDist then
                TriggerClientEvent('QBCore:Notify', src, "You need to be at a processing station to do this", "error")
                return
            end
        elseif interiorStationAllowed and interiorStationPoint then
            local dist = #(pedCoords - interiorStationPoint)
            local maxDist = (interiorStationRadius or tonumber(zone.radius) or 2.0) + 3.0
            if dist > maxDist then
                TriggerClientEvent('QBCore:Notify', src, "You need to be at a processing station to do this", "error")
                return
            end
        else
            local dist = getDistanceToZone(pedCoords, zone)
            local maxDist = (tonumber(zone.radius) or 2.0) + 3.0
            if dist > maxDist then
                TriggerClientEvent('QBCore:Notify', src, "You need to be at a processing station to do this", "error")
                return
            end
        end
    end

    local enforce = zone.enforceIngredients == true and processKey ~= "meth" and processKey ~= "weed_brick"
    if enforce then
        local Player = getPlayer(src)
        if not Player then return end

        local ok, err, resolved, mixBatchCount
        if zone.mixPool then
            if processKey == "weed_mix" then
                resolved, err, mixBatchCount = resolveWeedBatchMixIngredients(Player, zone.mixPool, zone.mixCount, src)
            else
                resolved, err = resolveMixIngredients(Player, zone.mixPool, zone.mixCount, zone.mixDistinct, src)
            end
        else
            resolved, err = resolveRequiredIngredients(Player, zone.requiredIngredients)
        end
        ok = resolved ~= nil

        if not ok then
            if processKey == "weed_mix" then
                dumpWeedMixFailureDiagnostics(Player, zone.mixPool, zone.mixCount, src, err or "weed mix precheck failed")
            end
            TriggerClientEvent('QBCore:Notify', src, err or "Missing required ingredients", "error")
            return
        end

        local valid, badItem = true, nil
        if processKey ~= "marijuana" and processKey ~= "weed_mix" then
            valid, badItem = validateResultItems(zone)
        end
        if not valid then
            TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(badItem or "unknown"), "error")
            return
        end

        local consumedOk, consumeErr, consumedInfos, consumedEntries = consumeResolvedIngredientsWithRollback(Player, resolved, src)
        if not consumedOk then
            TriggerClientEvent('QBCore:Notify', src, consumeErr or "Failed to reserve processing inputs", "error")
            return
        end

        reservedResolved = resolved
        reservedConsumedInfos = consumedInfos
        reservedConsumedEntries = consumedEntries
        reservedMixBatchCount = mixBatchCount
    end

    local Player = getPlayer(src)
    if not Player then return end

    if cartelContext.promptRequired == true and cartelChoice ~= "pay" and cartelChoice ~= "refuse" then
        TriggerClientEvent('QBCore:Notify', src, ("Processing in %s requires a fee choice first."):format(tostring(cartelContext.ownerName or "the controlling gang")), "error")
        return
    end

    do
        local activeChoice = cartelContext.promptRequired == true and cartelChoice or cartelContext.defaultChoice
        local shouldCharge = cartelContext.protected == true and (activeChoice == "pay" or activeChoice == "none")

        if shouldCharge then
            local costMultiplier = getTalentProcessingCostMultiplier(src)
            local baseFee = math.max(0, math.floor(tonumber(cartelContext.baseBankFee) or 0))
            local effectiveFee = math.max(0, math.floor((baseFee * costMultiplier) + 0.5))
            local feeCfg = HHCartelControl.getConfig()
            local originalFee = feeCfg.BaseBankFee
            feeCfg.BaseBankFee = effectiveFee
            local paid = HHCartelControl.tryChargeBaseFee(src, Player, processKey)
            feeCfg.BaseBankFee = originalFee
            if not paid then
                if reservedConsumedEntries then
                    rollbackConsumedProcessingEntries(Player, reservedConsumedEntries, src)
                end
                return
            end
        end
    end

    -- Processing XP is awarded only on successful completion in gc_gangs:processCompleted.
    -- Do not pre-award XP on start/click, otherwise canceled runs can still gain XP.
    
    -- Determine skill type and bonuses
    local skillType = "processing" -- Default for processing
    local skillBonuses = getPlayerSkillBonuses(src)
    
    -- Apply skill bonuses to processing time
    local processingTime = tonumber(zone.baseTime) or 5000
    if processingTime < 500 then processingTime = 500 end

    if processKey == "meth" then
        processingTime = 300000
    elseif processKey == "heroin"
        or processKey == "cocaine"
        or processKey == "crack"
        or processKey == "fentanyl"
        or processKey == "moonshine"
        or processKey == "heroine_brick"
        or processKey == "coke_brick"
        or processKey == "meth_brick"
        or processKey == "crack_brick"
        or processKey == "fentanyl_brick" then
        processingTime = math.min(processingTime, 60000)
    end

    -- Apply processing speed from talent tree only (no crafting-skill stacking).
    local talentSpeedBonus = getTalentProcessingSpeedBonusPct(src)
    local totalSpeedBonus = math.max(0, math.min(75, talentSpeedBonus))
    if totalSpeedBonus > 0 then
        processingTime = processingTime - math.floor(processingTime * (totalSpeedBonus / 100))
    end
    if processingTime < 1000 then
        processingTime = 1000
    end

    state.processing = {
        zone = zone.name,
        expires = getNowMs() + processingTime + 1000,
        shellStation = shellStationAllowed and shellStationPoint ~= nil,
        shellCoords = shellStationPoint,
        shellRadius = shellStationRadius,
        interiorStation = interiorStationAllowed and interiorStationPoint ~= nil,
        interiorCoords = interiorStationPoint,
        interiorRadius = interiorStationRadius,
        methReq = (processKey == "meth") and methCookSessions[src] or nil,
        weedPressStrain = (processKey == "weed_brick") and weedPressStrain or nil,
        weedPressRequiredOz = (processKey == "weed_brick") and weedPressRequiredOz or nil,
        weedPressBatchCount = (processKey == "weed_brick") and weedPressBatchCount or nil,
        reservedResolved = reservedResolved,
        reservedConsumedInfos = reservedConsumedInfos,
        reservedConsumedEntries = reservedConsumedEntries,
        reservedMixBatchCount = reservedMixBatchCount,
        cartel = cartelContext.protected == true and {
            ownerId = cartelContext.ownerId,
            ownerName = cartelContext.ownerName,
            ownerType = cartelContext.ownerType,
            choice = cartelContext.promptRequired == true and cartelChoice or cartelContext.defaultChoice,
            taxPercent = tonumber(cartelContext.productTaxPercent) or 0
        } or nil
    }

    if type(state.processing.cartel) == "table" and state.processing.cartel.choice == "refuse" then
        HHCartelControl.startTracker(src, state.processing.cartel.ownerId, state.processing.cartel.ownerName)
    end

    local displayName = zone.displayName or zone.processLabel or zone.processType or processType
    local distancePoint = nil
    local distanceRadius = tonumber(Config and Config.ProcessingCancelDistance) or 35.0
    if shellStationAllowed and shellStationPoint then
        distancePoint = shellStationPoint
    elseif interiorStationAllowed and interiorStationPoint then
        distancePoint = interiorStationPoint
    else
        distancePoint = normalizeZoneCoords(zone.coords)
    end
    TriggerClientEvent('gc_gangs:startProcessing', src, displayName, processingTime, zone.name, distancePoint, distanceRadius)
end)

local function tryStorePrivateProcessResult(src, zone, resultItem, resultAmount, itemInfo)
    local processKey = tostring(zone and zone.processType or ""):lower()
    local itemName = tostring(resultItem or "")
    local amount = math.max(0, math.floor(tonumber(resultAmount) or 0))
    if processKey == "" or itemName == "" or amount < 1 then
        return false
    end

    local ok, stored, reason = pcall(function()
        return exports['hh_private_shells']:StorePrivateProcessedOutput(src, processKey, itemName, amount, itemInfo or {})
    end)
    if not ok then
        return false
    end
    if stored == true then
        return true
    end
    if reason == "storage_full" or reason == "save_failed" then
        return true
    end
    return false
end

local function resolveWaxOutputFromZone(zone, sourceItemName)
    if not zone or zone.waxOutput ~= true then
        return nil, nil, nil
    end

    local sourceKey = tostring(sourceItemName or ""):lower()
    local processKey = tostring(zone.processType or ""):lower()
    local isBrickSource = (sourceKey == "weed_brick") or (sourceKey:sub(1, 11) == "weed_brick_")
    local isBrickProcess = (processKey == "weed_brick") or (zone.namedBrickType == true)
    if not isBrickSource and not isBrickProcess then
        return nil, nil, nil
    end

    local waxItem = resolveConfiguredWaxItem(zone.waxItem or "hh_wax")
    if not waxItem or waxItem == "" then
        return nil, nil, nil
    end
    local minYield = math.max(1, math.floor(tonumber(zone.waxYieldMin) or tonumber(zone.resultAmount) or 1))
    local maxYield = math.max(1, math.floor(tonumber(zone.waxYieldMax) or minYield))
    if minYield > maxYield then
        minYield, maxYield = maxYield, minYield
    end

    local waxAmount = math.random(minYield, maxYield)
    local itemInfo = {
        sourceBrick = tostring(sourceItemName or ""),
        convertedToWax = true
    }
    return waxItem, waxAmount, itemInfo
end

local function getWeedProcessingYield(processingState)
    local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
    local isPrivateFlow = type(processingState) == "table" and processingState.shellStation == true

    local minYield = tonumber(isPrivateFlow and weedCfg.ProcessYieldPrivateMin or weedCfg.ProcessYieldPublicMin) or (isPrivateFlow and 20 or 10)
    local maxYield = tonumber(isPrivateFlow and weedCfg.ProcessYieldPrivateMax or weedCfg.ProcessYieldPublicMax) or (isPrivateFlow and 25 or 15)

    minYield = math.max(1, math.floor(minYield))
    maxYield = math.max(1, math.floor(maxYield))
    if minYield > maxYield then
        minYield, maxYield = maxYield, minYield
    end

    return math.random(minYield, maxYield)
end

local function applyPrivateShellQualityFloor(processingState, value)
    local isPrivateFlow = type(processingState) == "table" and processingState.shellStation == true
    local q = tonumber(value)
    if not q then
        q = isPrivateFlow and 95 or 50
    end
    q = math.floor(q + 0.5)

    if isPrivateFlow then
        if q < 95 then q = 95 end
        if q > 100 then q = 100 end
    else
        if q < 1 then q = 1 end
        if q > 100 then q = 100 end
    end

    return q
end

local function grantOptionalWaxByproduct(src, Player, zone, sourceItemName, sourceInfo, shouldNotify)
    local waxItem, waxAmount, waxInfo = resolveWaxOutputFromZone(zone, sourceItemName)
    if not waxItem or not waxAmount or waxAmount < 1 then
        return false, 0, nil
    end

    local scaleWithBatch = type(sourceInfo) == "table" and sourceInfo.scale_wax_by_batch == true
    if scaleWithBatch then
        local batchCount = math.max(1, math.floor(tonumber(type(sourceInfo) == "table" and (sourceInfo.press_batch_count or sourceInfo.sourceBrickCount) or 1) or 1))
        if batchCount > 1 then
            waxAmount = waxAmount * batchCount
        end
    end

    if not itemExists(waxItem) then
        TriggerClientEvent('QBCore:Notify', src, ("Wax item not configured: %s"):format(waxItem), "error")
        return false, 0, waxItem
    end

    local waxItemInfo = {}
    if type(sourceInfo) == "table" then
        for k, v in pairs(sourceInfo) do
            waxItemInfo[k] = v
        end
    end
    for k, v in pairs(waxInfo or {}) do
        waxItemInfo[k] = v
    end

    local deliveredToWarehouse = tryStorePrivateProcessResult(src, zone, waxItem, waxAmount, waxItemInfo)
    if not deliveredToWarehouse then
        local okAdd = addItem(Player, waxItem, waxAmount, src, waxItemInfo)
        if not okAdd then
            TriggerClientEvent('QBCore:Notify', src, ("Failed to add wax byproduct: %s"):format(getItemLabel(waxItem)), "error")
            return false, 0, waxItem
        end
    end

    if shouldNotify ~= false then
        TriggerClientEvent('QBCore:Notify', src, ("Brick press byproduct: +%dx %s"):format(waxAmount, getItemLabel(waxItem)), "success")
    end
    return true, waxAmount, waxItem
end

RegisterNetEvent('gc_gangs:processCompleted', function(zoneName)
    local src = source
    if not zoneName then return end

    local zone = findZoneByName(Config.ProcessingZones, zoneName)
    if not zone then return end
    if HHIsAllowedProcessingZone and not HHIsAllowedProcessingZone(zone) then return end

    local function rollbackReservedInputsIfNeeded(processingStateRef, notifyMessage)
        local Player = getPlayer(src)
        if Player and type(processingStateRef) == "table" and type(processingStateRef.reservedConsumedEntries) == "table" and #processingStateRef.reservedConsumedEntries > 0 then
            rollbackConsumedProcessingEntries(Player, processingStateRef.reservedConsumedEntries, src)
            if notifyMessage and notifyMessage ~= "" then
                TriggerClientEvent('QBCore:Notify', src, notifyMessage, "error")
            end
        end
    end

    local bucketOk = canPlayerUseProcessingZone(src, zone)
    if not bucketOk then
        clearAction(src, "processing", zoneName)
        return
    end

    local state = getActionState(src)
    if not isActionLocked(state, "processing") or (state.processing and state.processing.zone ~= zoneName) then
        return
    end

    local processingState = state.processing
    clearAction(src, "processing", zoneName)
    local cancelDistance = math.max(1.0, tonumber(Config and Config.ProcessingCancelDistance) or 35.0)

    local ped = GetPlayerPed(src)
    if ped and DoesEntityExist(ped) then
        local pedCoords = GetEntityCoords(ped)
        if processingState and processingState.shellStation == true then
            local shellPoint = normalizeZoneCoords(processingState.shellCoords)
            local shellRadius = tonumber(processingState.shellRadius)
            if not shellPoint then
                rollbackReservedInputsIfNeeded(processingState, "Processing canceled. Inputs were returned.")
                return
            end
            local dist = #(pedCoords - shellPoint)
            local maxDist = math.max(cancelDistance, (shellRadius or tonumber(zone.radius) or 2.0) + 3.0)
            if dist > maxDist then
                rollbackReservedInputsIfNeeded(processingState, "You moved too far from the processor. Inputs were returned.")
                return
            end
        elseif processingState and processingState.interiorStation == true then
            local interiorPoint = normalizeZoneCoords(processingState.interiorCoords)
            local interiorRadius = tonumber(processingState.interiorRadius)
            if not interiorPoint then
                rollbackReservedInputsIfNeeded(processingState, "Processing canceled. Inputs were returned.")
                return
            end
            local dist = #(pedCoords - interiorPoint)
            local maxDist = math.max(cancelDistance, (interiorRadius or tonumber(zone.radius) or 2.0) + 3.0)
            if dist > maxDist then
                rollbackReservedInputsIfNeeded(processingState, "You moved too far from the processor. Inputs were returned.")
                return
            end
        else
            local dist = getDistanceToZone(pedCoords, zone)
            local maxDist = math.max(cancelDistance, (tonumber(zone.radius) or 2.0) + 3.0)
            if dist > maxDist then
                rollbackReservedInputsIfNeeded(processingState, "You moved too far from the processor. Inputs were returned.")
                return
            end
        end
    end

    local function awardProcessingXPByOutputUnits(outputUnits)
        local units = math.max(1, math.floor(tonumber(outputUnits) or 1))
        local tree, baseAmount = resolveProcessingXP(zone)
        local unitsToAward = units

        if unitsToAward > 0 then
            TalentXP.awardAction(src, tree, (tonumber(baseAmount) or 0) * unitsToAward, "Processing")
            if type(addSkillXP) == "function" then
                addSkillXP(src, "processing", unitsToAward)
            end
        end
    end

    local function sumOutputEntries(entries)
        local total = 0
        for _, entry in ipairs(entries or {}) do
            total = total + math.max(0, math.floor(tonumber(entry and entry.amount) or 0))
        end
        return total
    end

    local function applyCartelTaxToEntries(entries, reasonKey)
        local processedEntries = {}
        for i = 1, #(entries or {}) do
            local entry = entries[i]
            local amount = math.max(0, math.floor(tonumber(entry and entry.amount) or 0))
            if amount > 0 and tostring(entry and entry.item or "") ~= "" then
                processedEntries[#processedEntries + 1] = {
                    item = tostring(entry.item),
                    amount = amount,
                    info = type(entry.info) == "table" and entry.info or nil
                }
            end
        end

        local cartel = type(processingState) == "table" and type(processingState.cartel) == "table" and processingState.cartel or nil
        if not cartel or tostring(cartel.choice or "") ~= "pay" then
            return processedEntries, 0, 0
        end

        -- No product cut on weed mixing/brick press outputs.
        local processTypeKey = tostring(zone and zone.processType or ""):lower()
        local reasonKeyLower = tostring(reasonKey or ""):lower()
        if processTypeKey == "weed_mix"
            or processTypeKey == "weed_brick"
            or (zone and zone.namedBrickType == true)
            or reasonKeyLower == "weed_mix"
            or reasonKeyLower == "weed_mix_batch"
            or reasonKeyLower == "weed_brick"
            or reasonKeyLower == "named_brick" then
            return processedEntries, 0, 0
        end

        local ownerIdStr = string.lower(tostring(cartel.ownerId or ""))
        local ownerTypeStr = string.lower(tostring(cartel.ownerType or ""))
        if ownerTypeStr == "leo" or ownerIdStr == "" or ownerIdStr == "neutral" or ownerIdStr == "police" or ownerIdStr:sub(1, 4) == "leo:" then
            return processedEntries, 0, 0
        end

        local totalUnits = sumOutputEntries(processedEntries)
        local taxUnits = math.floor(totalUnits * math.max(0, tonumber(cartel.taxPercent) or 0))
        if totalUnits <= 1 or taxUnits <= 0 then
            return processedEntries, 0, 0
        end

        local remainingTax = math.min(taxUnits, totalUnits - 1)
        local taxedUnits = 0
        local taxedCash = 0

        for i = #processedEntries, 1, -1 do
            if remainingTax <= 0 then
                break
            end

            local entry = processedEntries[i]
            local entryAmount = math.max(0, math.floor(tonumber(entry.amount) or 0))
            if entryAmount > 0 then
                local seize = math.min(entryAmount, remainingTax)
                if seize > 0 then
                    entry.amount = entryAmount - seize
                    taxedUnits = taxedUnits + seize
                    taxedCash = taxedCash + (HHCartelControl.getUnitCashValue(entry.item, entry.info) * seize)
                    remainingTax = remainingTax - seize
                end
            end

            if entry.amount <= 0 then
                table.remove(processedEntries, i)
            end
        end

        if taxedCash > 0 and tostring(cartel.ownerId or "") ~= "" and GetResourceState("HH_gangs_cartel") == "started" then
            pcall(function()
                exports["HH_gangs_cartel"]:AddGangBankMoney(cartel.ownerId, taxedCash, ("%s:%s"):format(tostring(reasonKey or zone.processType or zoneName or "process"), tostring(zone.name or "unknown")), cartel.zoneId)
            end)
        end

        if taxedUnits > 0 then
            TriggerClientEvent('QBCore:Notify', src, ("%s collected %d taxed item(s) from your batch."):format(tostring(cartel.ownerName or "The controlling gang"), taxedUnits), "primary")
        end

        return processedEntries, taxedUnits, taxedCash
    end

    local function deliverOutputEntries(player, entries)
        for _, entry in ipairs(entries or {}) do
            local itemName = tostring(entry and entry.item or "")
            local amount = math.max(0, math.floor(tonumber(entry and entry.amount) or 0))
            if itemName ~= "" and amount > 0 then
                local info = type(entry.info) == "table" and entry.info or nil
                local deliveredToWarehouse = tryStorePrivateProcessResult(src, zone, itemName, amount, info)
                if not deliveredToWarehouse then
                    local ok = addItem(player, itemName, amount, src, info)
                    if not ok then
                        TriggerClientEvent('QBCore:Notify', src, ("Failed to add %s"):format(getItemLabel(itemName)), "error")
                        return false
                    end
                end
            end
        end
        return true
    end

    if tostring(zone.processType or ""):lower() == "meth" then
        local Player = getPlayer(src)
        if not Player then return end

        local req = (processingState and processingState.methReq) or methCookSessions[src] or getMethRequirementsForPlayer(src)
        local okReq, errReq = hasMethRequirements(Player, req)
        if not okReq then
            TriggerClientEvent('QBCore:Notify', src, errReq or "Missing meth ingredients", "error")
            return
        end

        if not removeItem(Player, "acetone", req.acetone, src) then return end
        if not removeItem(Player, "phosphoric_acid", req.phosphoric_acid, src) then return end
        if not removeItem(Player, "sudafed", req.sudafed, src) then return end

        local level = getDrugManufacturingLevelSafe(src)
        local amount = getMethOutputForLevel(level)
        local resultItem = "meth_brick_70p"

        if not itemExists(resultItem) then
            TriggerClientEvent('QBCore:Notify', src, "Result item not configured: meth_brick_70p", "error")
            return
        end

        local outputEntries = {
            { item = resultItem, amount = amount }
        }
        outputEntries = applyCartelTaxToEntries(outputEntries, "meth")
        if not deliverOutputEntries(Player, outputEntries) then
            return
        end

        local skillXP = math.max(1, math.floor((req.acetone + req.phosphoric_acid + req.sudafed) / 3))
        if type(addSkillXP) == "function" then
            addSkillXP(src, "drug_manufacturing", skillXP)
        end

        methCookSessions[src] = nil
        awardProcessingXPByOutputUnits(amount)
        local deliveredAmount = sumOutputEntries(outputEntries)
        TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount)
        TriggerClientEvent('QBCore:Notify', src, ("Meth cooked! Used %d/%d/%d, got %d bricks"):format(req.acetone, req.phosphoric_acid, req.sudafed, deliveredAmount), "success")
        return
    end

    if zone.enforceIngredients == true then
        local Player = getPlayer(src)
        if not Player then return end
        local processTypeKey = tostring(zone.processType or ""):lower()

        if processTypeKey == "weed_brick" then
            local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
            local baseRequiredOz = math.max(1, math.floor(tonumber(weedCfg.BrickInputCount) or 16))
            local maxIterations = math.max(1, math.floor(tonumber(zone.maxPressIterations) or 5000))
            local resultItem = "weed_brick"

            if not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result brick not configured: %s"):format(resultItem), "error")
                return
            end

            local producedTotal = 0
            local waxTotal = 0
            local producedByStrain = {}
            local lastQuality = 50
            local brickOutputs = {}

            if brickPressDebugEnabled then
                local allowedSet = buildWeedBrickAllowedSet()
                local targetCenti = math.max(1, math.floor((baseRequiredOz * 100) + 0.5))
                local buckets = buildWeedBrickSlots(Player, allowedSet, nil)
                local lines = summarizeWeedBrickBuckets(buckets, targetCenti, brickPressDebugVerbose)
                brickDebugLog(src, ("press start required=%soz maxIterations=%d"):format(
                    formatCentiOz(targetCenti),
                    maxIterations
                ))
                for i = 1, math.min(#lines, brickPressDebugVerbose and 100 or 8) do
                    brickDebugLog(src, lines[i])
                end
            end

            for iteration = 1, maxIterations do
                local solved, detail = findWeedBrickSolution(Player, baseRequiredOz, nil, src)
                if not solved then
                    if brickPressDebugEnabled then
                        brickDebugLog(src, ("iteration=%d no solution bestStrain=%s bestBucket=%s bestTotal=%soz"):format(
                            iteration,
                            tostring(detail and detail.bestStrain or "none"),
                            tostring(detail and detail.bestBucket or "none"),
                            formatCentiOz(detail and detail.bestTotal or 0)
                        ))
                    end
                    if producedTotal == 0 then
                        local required = (detail and tonumber(detail.targetCenti) or (baseRequiredOz * 100)) / 100.0
                        local bestOz = ((detail and tonumber(detail.bestTotal)) or 0) / 100.0
                        if bestOz > 0 then
                            TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total for one brick. You currently have %.2foz available."):format(
                                required,
                                bestOz
                            ), "error")
                        else
                            TriggerClientEvent('QBCore:Notify', src, ("Need %.2foz total marijuana for one brick."):format(required), "error")
                        end
                        return
                    end
                    break
                end

                local strainItem = tostring(solved.strain or "")
                if strainItem == "" then
                    break
                end

                if not consumeWeedBrickSolution(Player, strainItem, solved, src) then
                    if producedTotal == 0 then
                        TriggerClientEvent('QBCore:Notify', src, "Failed to consume strain ounces for press.", "error")
                        return
                    end
                    break
                end

                local targetCenti = math.max(1, math.floor(tonumber(solved.targetCenti) or (baseRequiredOz * 100)))
                local totalBeforeCenti = math.max(targetCenti, math.floor(tonumber(solved.totalCenti) or targetCenti))
                local rawRemovedCenti = math.max(targetCenti, math.floor(tonumber(solved.consumedCenti) or targetCenti))
                local changeCenti = math.max(0, math.floor(tonumber(solved.changeCenti) or 0))
                local netConsumedCenti = math.max(0, rawRemovedCenti - changeCenti)
                local remainingAfterCenti = math.max(0, totalBeforeCenti - netConsumedCenti)
                local selectedUnits = 0
                local selectedPrivateSource = false
                for _, take in ipairs(solved.selection or {}) do
                    selectedUnits = selectedUnits + math.max(0, math.floor(tonumber(take and take.count) or 0))
                    if type(take) == "table" and take.privateSource == true then
                        selectedPrivateSource = true
                    end
                end
                local selectionSummary = formatWeedBrickSelection(solved.selection)
                if brickPressDebugEnabled and brickPressDebugVerbose then
                    brickDebugLog(src, ("iteration=%d strain=%s bucket=%s q=%.2f total=%soz consumed=%soz change=%soz selected=%d"):format(
                        iteration,
                        tostring(strainItem),
                        tostring(solved.bucketKey or "n/a"):sub(1, 96),
                        tonumber(solved.bucketQuality) or 0,
                        formatCentiOz(totalBeforeCenti),
                        formatCentiOz(rawRemovedCenti),
                        formatCentiOz(changeCenti),
                        selectedUnits
                    ))
                    brickDebugLog(src, ("iteration=%d selection=%s"):format(iteration, selectionSummary))
                end

                if changeCenti > 0 then
                    local changeOz = changeCenti / 100.0
                    local changeInfo = {
                        quality = applyPrivateShellQualityFloor(processingState, tonumber(solved.avgQuality) or 50),
                        strain = strainItem,
                        strain_key = strainItem,
                        hh_private_shell = selectedPrivateSource == true,
                        processed = true,
                        pressed_change = true,
                        unit_oz = changeOz,
                        ounces = changeOz,
                        press_source_total_oz_before = totalBeforeCenti / 100.0,
                        press_required_oz = targetCenti / 100.0,
                        press_raw_removed_oz = rawRemovedCenti / 100.0,
                        press_change_oz = changeOz,
                        press_net_consumed_oz = netConsumedCenti / 100.0,
                        press_remaining_oz_after = remainingAfterCenti / 100.0,
                        press_selected_units = selectedUnits,
                        press_selection = selectionSummary,
                        ["Source Before (oz)"] = formatCentiOz(totalBeforeCenti),
                        ["Required (oz)"] = formatCentiOz(targetCenti),
                        ["Raw Removed (oz)"] = formatCentiOz(rawRemovedCenti),
                        ["Change Returned (oz)"] = formatCentiOz(changeCenti),
                        ["Net Used (oz)"] = formatCentiOz(netConsumedCenti),
                        ["Leftover (oz)"] = formatCentiOz(remainingAfterCenti),
                        ["Selected Units"] = tostring(selectedUnits),
                        ["Press Breakdown"] = selectionSummary
                    }
                    local okChange = addItem(Player, "marijuana", 1, src, changeInfo)
                    if not okChange then
                        TriggerClientEvent('QBCore:Notify', src, ("Press change (%.2foz) could not be returned; inventory full."):format(changeOz), "error")
                    end
                end

                local quality = applyPrivateShellQualityFloor(processingState, tonumber(solved.avgQuality) or 50)
                local pressedOz = targetCenti / 100.0
                lastQuality = quality
                local itemInfo = {
                    quality = quality,
                    strain = strainItem,
                    strain_key = strainItem,
                    hh_private_shell = selectedPrivateSource == true,
                    processed = true,
                    pressed = true,
                    sourceStrain = strainItem,
                    ounces = pressedOz,
                    unit_oz = pressedOz,
                    press_source_total_oz_before = totalBeforeCenti / 100.0,
                    press_required_oz = targetCenti / 100.0,
                    press_raw_removed_oz = rawRemovedCenti / 100.0,
                    press_change_oz = changeCenti / 100.0,
                    press_net_consumed_oz = netConsumedCenti / 100.0,
                    press_remaining_oz_after = remainingAfterCenti / 100.0,
                    press_selected_units = selectedUnits,
                    press_selection = selectionSummary,
                    leftover_oz = remainingAfterCenti / 100.0,
                    ["Source Before (oz)"] = formatCentiOz(totalBeforeCenti),
                    ["Required (oz)"] = formatCentiOz(targetCenti),
                    ["Raw Removed (oz)"] = formatCentiOz(rawRemovedCenti),
                    ["Change Returned (oz)"] = formatCentiOz(changeCenti),
                    ["Net Used (oz)"] = formatCentiOz(netConsumedCenti),
                    ["Leftover (oz)"] = formatCentiOz(remainingAfterCenti),
                    ["Selected Units"] = tostring(selectedUnits),
                    ["Press Breakdown"] = selectionSummary
                }

                brickOutputs[#brickOutputs + 1] = {
                    item = resultItem,
                    amount = 1,
                    info = itemInfo
                }

                producedTotal = producedTotal + 1
                producedByStrain[strainItem] = (producedByStrain[strainItem] or 0) + 1
            end

            if producedTotal <= 0 then
                TriggerClientEvent('QBCore:Notify', src, "No valid strain selected for pressing.", "error")
                return
            end

            local waxSourceInfo = {
                sourceBrick = resultItem,
                sourceBrickCount = producedTotal,
                sourceHybridQuality = lastQuality,
                press_batch_count = producedTotal,
                scale_wax_by_batch = false
            }
            local waxOk, waxAmount = grantOptionalWaxByproduct(src, Player, zone, resultItem, waxSourceInfo, false)
            if waxOk then
                waxTotal = waxTotal + math.max(0, math.floor(tonumber(waxAmount) or 0))
            end
            local uniqueStrains = 0
            for _, _ in pairs(producedByStrain) do
                uniqueStrains = uniqueStrains + 1
            end
            if brickPressDebugEnabled then
                brickDebugLog(src, ("press complete bricks=%d strains=%d wax=%d"):format(
                    producedTotal,
                    uniqueStrains,
                    waxTotal
                ))
            end

            brickOutputs = applyCartelTaxToEntries(brickOutputs, "weed_brick")
            if not deliverOutputEntries(Player, brickOutputs) then
                return
            end
            local deliveredBricks = sumOutputEntries(brickOutputs)

            awardProcessingXPByOutputUnits(producedTotal)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredBricks, lastQuality)
            local waxSuffix = waxTotal > 0 and (" +%d %s"):format(waxTotal, getItemLabel(resolveConfiguredWaxItem(zone.waxItem or "hh_wax") or "hh_wax")) or ""
            TriggerClientEvent('QBCore:Notify', src, ("Press complete: +%dx %s across %d strain(s)%s"):format(
                deliveredBricks,
                getItemLabel(resultItem),
                uniqueStrains,
                waxSuffix
            ), "success")
            return
        end

        if processTypeKey == "marijuana" then
            local rawSlots = {}
            for _, inv in ipairs(getInventoryItems(Player)) do
                local itemName = tostring(inv.name or "")
                local amount = math.max(0, math.floor(tonumber(inv.amount) or 0))
                if itemName == "cannabis0" and amount > 0 then
                    rawSlots[#rawSlots + 1] = {
                        slot = tonumber(inv.slot),
                        amount = amount,
                        info = type(inv.info) == "table" and inv.info or {}
                    }
                end
            end

            if #rawSlots < 1 then
                TriggerClientEvent('QBCore:Notify', src, "Missing required ingredients", "error")
                return
            end

            local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
            local fallbackMin = math.max(1, math.floor(tonumber(weedCfg.ProcessFromHarvestMin) or 10))
            local fallbackMax = math.max(fallbackMin, math.floor(tonumber(weedCfg.ProcessFromHarvestMax) or 150))
            local resultItem = "marijuana"
            local producedTotal = 0
            local processedStacks = 0
            local producedByStrain = {}

            for _, raw in ipairs(rawSlots) do
                local slot = tonumber(raw.slot)
                local removeCount = math.max(0, math.floor(tonumber(raw.amount) or 0))
                local sourceInfo = type(raw.info) == "table" and raw.info or {}
                if slot and removeCount > 0 then
                    local strainPool = zone.resultPool or Config.DrugItems.ProcessedWeedStrains or Config.DrugItems.WeedMixPool or {}
                    local chosenStrain = resolveMarijuanaOutputStrain("cannabis0", sourceInfo, strainPool)

                    local quality = tonumber(sourceInfo.quality or sourceInfo.hh_quality or sourceInfo.hh_quality_percent) or math.random(1, 100)
                    quality = applyPrivateShellQualityFloor(processingState, quality)
                    local privateShellSource = (sourceInfo.hh_private_shell == true or sourceInfo.private_shell == true)
                    local budCount = tonumber(sourceInfo.bud_count or sourceInfo.buds)
                    local resultAmount = nil
                    if budCount and budCount > 0 then
                        resultAmount = math.max(1, math.floor(budCount + 0.5))
                    else
                        resultAmount = removeCount
                        if resultAmount < 1 then
                            resultAmount = math.random(fallbackMin, fallbackMax)
                        end
                    end

                    local totalSourceOz = tonumber(sourceInfo.ounces)
                    local sourceUnitOz = tonumber(sourceInfo.unit_oz)
                    if (not totalSourceOz or totalSourceOz <= 0) and sourceUnitOz and sourceUnitOz > 0 then
                        totalSourceOz = sourceUnitOz * removeCount
                    end
                    if not totalSourceOz or totalSourceOz <= 0 then
                        totalSourceOz = 1.0 * removeCount
                    end

                    local processedUnitOz = totalSourceOz / math.max(1, resultAmount)
                    processedUnitOz = math.floor((processedUnitOz * 100) + 0.5) / 100
                    if processedUnitOz <= 0 then processedUnitOz = 0.01 end

                    local itemInfo = {
                        quality = quality,
                        strain = chosenStrain,
                        strain_key = chosenStrain,
                        hh_private_shell = privateShellSource,
                        source_strain = chosenStrain,
                        source_item = "cannabis0",
                        processed = true,
                        unit_oz = processedUnitOz,
                        ounces = processedUnitOz * resultAmount,
                        weight_per_ounce = tonumber(sourceInfo.weight_per_ounce or sourceInfo.raw_weight_per_ounce) or tonumber(weedCfg.RawCannabisWeightPerOunce) or 5000
                    }
                    if tonumber(sourceInfo.nugget_size_g) then
                        itemInfo.nugget_size_g = tonumber(sourceInfo.nugget_size_g)
                    end

                    if not itemExists(resultItem) then
                        TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(resultItem), "error")
                        return
                    end

                    local deliveredToWarehouse = tryStorePrivateProcessResult(src, zone, resultItem, resultAmount, itemInfo)
                    if not deliveredToWarehouse then
                        local canCarry, carryReason = canAddItemNow(src, resultItem, resultAmount, itemInfo, slot, removeCount)
                        if not canCarry then
                            local reasonText = (carryReason == "slots")
                                and "Not enough inventory slots for processed weed."
                                or "Not enough inventory weight for processed weed."
                            TriggerClientEvent('QBCore:Notify', src, reasonText, "error")
                            return
                        end
                    end

                    if not removeItemBySlot(Player, "cannabis0", removeCount, slot, src) then
                        TriggerClientEvent('QBCore:Notify', src, "Failed to consume cannabis for processing.", "error")
                        return
                    end

                    if not deliveredToWarehouse then
                        local ok = addItem(Player, resultItem, resultAmount, src, itemInfo)
                        if not ok then
                            addItem(Player, "cannabis0", removeCount, src, sourceInfo)
                            TriggerClientEvent('QBCore:Notify', src, ("Failed to add %s"):format(getItemLabel(resultItem)), "error")
                            return
                        end
                    end

                    producedTotal = producedTotal + resultAmount
                    processedStacks = processedStacks + 1
                    producedByStrain[chosenStrain] = (producedByStrain[chosenStrain] or 0) + resultAmount
                end
            end

            if producedTotal <= 0 then
                TriggerClientEvent('QBCore:Notify', src, "No cannabis was processed.", "error")
                return
            end

            local uniqueStrains = 0
            for _ in pairs(producedByStrain) do
                uniqueStrains = uniqueStrains + 1
            end

            local rawMarijuanaTaxEntries = {
                { item = resultItem, amount = producedTotal }
            }
            local _, taxedUnits = applyCartelTaxToEntries(rawMarijuanaTaxEntries, "marijuana")
            if taxedUnits > 0 then
                removeItem(Player, resultItem, taxedUnits, src)
            end
            local deliveredTotal = math.max(0, producedTotal - taxedUnits)

            awardProcessingXPByOutputUnits(producedTotal)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredTotal)
            TriggerClientEvent('QBCore:Notify', src, ("Drying complete: +%dx %s from %d stack(s), %d strain(s)"):format(
                deliveredTotal,
                getItemLabel(resultItem),
                processedStacks,
                uniqueStrains
            ), "success")
            return
        end

        if processTypeKey == "weed_mix" then
            local maxIterations = math.max(1, math.floor(tonumber(zone.maxMixIterations) or 5000))
            local producedTotal = 0
            local producedBatches = 0
            local lastQuality = 50
            local lastLabel = nil
            local lastErr = nil

            for _ = 1, maxIterations do
                local resolved, err, mixBatchCount = resolveWeedBatchMixIngredients(Player, zone.mixPool, zone.mixCount, src)
                if not resolved then
                    lastErr = err
                    break
                end

                local consumedInfos = {}
                local consumeOk, consumeErr
                consumeOk, consumeErr, consumedInfos = consumeWeedMixResolvedWithRollback(Player, resolved, src)
                if not consumeOk then
                    if mixDebugEnabled then
                        mixDebugLog(src, ("weed_mix consume rollback: %s"):format(tostring(consumeErr or "unknown")), true)
                    end
                    lastErr = "Need 2 different strains"
                    break
                end

                local weightedQuality = 0
                local weightedUnits = 0
                local weightedUnitOz = 0
                local consumedTotalOz = 0
                local parentStrains = {}
                local privateShellSourceFound = false

                for _, entry in ipairs(resolved or {}) do
                    local segments = (type(entry._consumed_slots) == "table" and #entry._consumed_slots > 0) and entry._consumed_slots or nil
                    if not segments then
                        segments = {{
                            item = entry.item,
                            count = math.max(1, math.floor(tonumber(entry.count) or 1)),
                            info = (type(entry._consumed_info) == "table" and entry._consumed_info) or consumedInfos[tostring(entry.item or "")] or {}
                        }}
                    end

                    for _, segment in ipairs(segments) do
                        local itemName = tostring(segment.item or entry.item or "")
                        local segmentCount = math.max(1, math.floor(tonumber(segment.count) or 1))
                        local segmentStackCount = math.max(segmentCount, math.floor(tonumber(segment.stack_count or segment.source_count) or segmentCount))
                        local info = type(segment.info) == "table" and segment.info or {}
                        if info.hh_private_shell == true or info.private_shell == true then
                            privateShellSourceFound = true
                        end
                        local q = tonumber(getMetadataValueCaseInsensitive(info, "quality", "hh_quality", "hh_quality_percent")) or 50
                        local unitOz, consumedOz = getSegmentUnitAndConsumedOunces(segmentCount, info, segmentStackCount)

                        local parentKey = resolveStrainKeyFromInfo(
                            tostring(getMetadataValueCaseInsensitive(info, "strain_key", "strain", "source_strain") or entry.strain_key or itemName),
                            info,
                            tostring(entry.strain_key or "")
                        )

                        for _ = 1, segmentCount do
                            parentStrains[#parentStrains + 1] = parentKey
                        end
                        weightedQuality = weightedQuality + (q * segmentCount)
                        weightedUnitOz = weightedUnitOz + (unitOz * segmentCount)
                        weightedUnits = weightedUnits + segmentCount
                        consumedTotalOz = consumedTotalOz + consumedOz
                    end
                end

                local avgQuality = 50
                if weightedUnits > 0 then
                    avgQuality = math.floor((weightedQuality / weightedUnits) + 0.5)
                end
                avgQuality = applyPrivateShellQualityFloor(processingState, avgQuality)

                local mixedUnitOz = 1.0
                if weightedUnits > 0 then
                    mixedUnitOz = weightedUnitOz / weightedUnits
                end
                mixedUnitOz = math.floor((mixedUnitOz * 100) + 0.5) / 100
                if mixedUnitOz <= 0 then mixedUnitOz = 1.0 end

                local resultPool = zone.resultPool or (Config and Config.DrugItems and Config.DrugItems.WeedBrickStrains) or {}
                local mixedStrainKey = "weed_ogkush"
                local mixedLabel = nil
                if type(resultPool) == "table" and #resultPool > 0 then
                    mixedStrainKey = resolveStrainKeyFromInfo(resultPool[math.random(#resultPool)], {})
                    mixedLabel = prettyLabelFromStrainKey(mixedStrainKey)
                else
                    local generatedKey
                    generatedKey, mixedLabel = generateHybridName(parentStrains, avgQuality)
                    mixedStrainKey = resolveStrainKeyFromInfo(generatedKey, {})
                end
                if mixedLabel and mixedLabel ~= "" then
                    local labelKey = resolveStrainKeyFromInfo(mixedLabel, {})
                    if labelKey ~= "" and (mixedStrainKey == "" or mixedStrainKey == "weed_ogkush") then
                        mixedStrainKey = labelKey
                    end
                end
                local finalMixedLabel = tostring(mixedLabel or "")
                if finalMixedLabel == "" then
                    finalMixedLabel = prettyLabelFromStrainKey(mixedStrainKey)
                end

                local resultItem = "marijuana"
                local resultAmount = math.max(1, math.floor(tonumber(mixBatchCount) or 1))
                local mixedTotalOz = math.floor((consumedTotalOz * 100) + 0.5) / 100
                if mixedTotalOz <= 0 then
                    mixedTotalOz = math.floor(((mixedUnitOz * resultAmount) * 100) + 0.5) / 100
                end
                if resultAmount > 0 then
                    mixedUnitOz = math.floor(((mixedTotalOz / resultAmount) * 100) + 0.5) / 100
                end
                if mixedUnitOz <= 0 then mixedUnitOz = 1.0 end
                local itemInfo = {
                    quality = avgQuality,
                    parentStrains = parentStrains,
                    hh_private_shell = privateShellSourceFound,
                    processed = true,
                    mixed = true,
                    strain = mixedStrainKey,
                    strain_key = mixedStrainKey,
                    source_strain = mixedStrainKey,
                    strainLabel = finalMixedLabel,
                    strain_name = finalMixedLabel,
                    mix_batch = resultAmount,
                    unit_oz = mixedUnitOz,
                    ounces = mixedTotalOz,
                    weight_per_ounce = tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000,
                    total_ounces = mixedTotalOz
                }

                local deliveredToWarehouse = tryStorePrivateProcessResult(src, zone, resultItem, resultAmount, itemInfo)
                if not deliveredToWarehouse then
                    local ok = addItem(Player, resultItem, resultAmount, src, itemInfo)
                    if not ok then
                        TriggerClientEvent('QBCore:Notify', src, ("Failed to add %s"):format(getItemLabel(resultItem)), "error")
                        return
                    end
                end

                producedTotal = producedTotal + resultAmount
                producedBatches = producedBatches + 1
                lastQuality = avgQuality
                lastLabel = finalMixedLabel
            end

            if producedTotal <= 0 then
                TriggerClientEvent('QBCore:Notify', src, lastErr or "Missing required ingredients", "error")
                return
            end

            local mixedTaxEntries = {
                { item = "marijuana", amount = producedTotal }
            }
            local _, taxedUnits = applyCartelTaxToEntries(mixedTaxEntries, "weed_mix_batch")
            if taxedUnits > 0 then
                removeItem(Player, "marijuana", taxedUnits, src)
            end
            local deliveredTotal = math.max(0, producedTotal - taxedUnits)

            awardProcessingXPByOutputUnits(producedTotal)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, "marijuana", deliveredTotal, lastQuality, lastLabel)
            TriggerClientEvent('QBCore:Notify', src, ("Mixing complete: +%dx %s across %d batch(es)"):format(
                deliveredTotal,
                getItemLabel("marijuana"),
                producedBatches
            ), "success")
            return
        end

        local processTypeKey = tostring(zone.processType or ""):lower()
        local resolved, err, mixBatchCount
        local consumedInfos = {}
        local hasReservedInputs = processingState and type(processingState.reservedResolved) == "table"

        if hasReservedInputs then
            resolved = processingState.reservedResolved
            consumedInfos = type(processingState.reservedConsumedInfos) == "table" and processingState.reservedConsumedInfos or {}
            mixBatchCount = tonumber(processingState.reservedMixBatchCount) or nil
        else
            if zone.mixPool then
                if processTypeKey == "weed_mix" then
                    resolved, err, mixBatchCount = resolveWeedBatchMixIngredients(Player, zone.mixPool, zone.mixCount, src)
                else
                    resolved, err = resolveMixIngredients(Player, zone.mixPool, zone.mixCount, zone.mixDistinct, src)
                end
            else
                resolved, err = resolveRequiredIngredients(Player, zone.requiredIngredients)
            end

            if not resolved then
                if processTypeKey == "weed_mix" then
                    dumpWeedMixFailureDiagnostics(Player, zone.mixPool, zone.mixCount, src, err or "weed mix resolve failed")
                end
                TriggerClientEvent('QBCore:Notify', src, err or "Missing required ingredients", "error")
                return
            end

            local consumedOk, consumeErr
            consumedOk, consumeErr, consumedInfos = consumeResolvedIngredientsWithRollback(Player, resolved, src)
            if not consumedOk then
                TriggerClientEvent('QBCore:Notify', src, consumeErr or "Failed to consume required ingredients", "error")
                return
            end
        end

        local resultItem, resultAmount, quality
        if processTypeKey == "marijuana" then
            local sourceItemName = tostring((resolved[1] and resolved[1].item) or "cannabis0")
            local sourceInfo = (resolved[1] and type(resolved[1]._consumed_info) == "table" and resolved[1]._consumed_info)
                or consumedInfos[sourceItemName]
                or {}
            local pool = zone.resultPool or Config.DrugItems.ProcessedWeedStrains or Config.DrugItems.WeedMixPool or {}
            local chosenStrain = resolveMarijuanaOutputStrain(sourceItemName, sourceInfo, pool)

            quality = tonumber(sourceInfo.quality) or math.random(1, 100)
            quality = applyPrivateShellQualityFloor(processingState, quality)
            local privateShellSource = (sourceInfo.hh_private_shell == true or sourceInfo.private_shell == true)
            resultItem = "marijuana"
            local budCount = tonumber(sourceInfo.bud_count or sourceInfo.buds)
            if budCount and budCount > 0 then
                resultAmount = math.floor(budCount + 0.5)
                if resultAmount < 10 then resultAmount = 10 end
                if resultAmount > 150 then resultAmount = 150 end
            else
                local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
                local fallbackMin = math.max(1, math.floor(tonumber(weedCfg.ProcessFromHarvestMin) or 10))
                local fallbackMax = math.max(fallbackMin, math.floor(tonumber(weedCfg.ProcessFromHarvestMax) or 150))
                resultAmount = math.random(fallbackMin, fallbackMax)
            end

            local totalSourceOz = tonumber(sourceInfo.ounces)
            local sourceUnitOz = tonumber(sourceInfo.unit_oz)
            if (not totalSourceOz or totalSourceOz <= 0) and sourceUnitOz and sourceUnitOz > 0 then
                totalSourceOz = sourceUnitOz * math.max(1, math.floor(tonumber(resultAmount) or 1))
            end
            if not totalSourceOz or totalSourceOz <= 0 then
                totalSourceOz = 1.0 * math.max(1, math.floor(tonumber(resultAmount) or 1))
            end

            local processedUnitOz = totalSourceOz / math.max(1, math.floor(tonumber(resultAmount) or 1))
            processedUnitOz = math.floor((processedUnitOz * 100) + 0.5) / 100
            if processedUnitOz <= 0 then processedUnitOz = 0.01 end

            local itemInfo = {
                quality = quality,
                strain = chosenStrain,
                strain_key = chosenStrain,
                hh_private_shell = privateShellSource,
                source_strain = chosenStrain,
                source_item = sourceItemName,
                processed = true,
                unit_oz = processedUnitOz,
                ounces = processedUnitOz * math.max(1, math.floor(tonumber(resultAmount) or 1)),
                weight_per_ounce = tonumber(sourceInfo.weight_per_ounce or sourceInfo.raw_weight_per_ounce) or tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000
            }
            if tonumber(sourceInfo.nugget_size_g) then
                itemInfo.nugget_size_g = tonumber(sourceInfo.nugget_size_g)
            end

            if not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(resultItem), "error")
                return
            end

                local outputEntries = {
                    { item = resultItem, amount = resultAmount, info = itemInfo }
                }
                outputEntries = applyCartelTaxToEntries(outputEntries, "random_marijuana")
                if not deliverOutputEntries(Player, outputEntries) then
                    return
                end
                local deliveredAmount = sumOutputEntries(outputEntries)

                awardProcessingXPByOutputUnits(resultAmount)
                TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount, quality)
                TriggerClientEvent('QBCore:Notify', src, ("Drying complete: +%dx %s"):format(deliveredAmount, getItemLabel(resultItem)), "success")
        elseif zone.randomStrain and zone.randomQuality then
            -- Random strain and quality system for marijuana processing
            local strains = zone.resultPool or Config.DrugItems.WeedMixPool or {}
            if #strains == 0 then
                TriggerClientEvent('QBCore:Notify', src, "No weed strains available for random selection.", "error")
                return
            end
            
            -- Randomly select metadata strain key; keep physical item generic.
            local randomStrain = resolveStrainKeyFromInfo(strains[math.random(#strains)], {})
            resultItem = "marijuana"
            
            -- Random quality between 1-100%
            quality = applyPrivateShellQualityFloor(processingState, math.random(1, 100))
            resultAmount = tonumber(zone.resultAmount) or 1
            
            -- Add quality info to item info
            local itemInfo = {
                quality = quality,
                strain = randomStrain,
                strain_key = randomStrain,
                hh_private_shell = (type(processingState) == "table" and processingState.shellStation == true),
                processed = true
            }
            
            if not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(resultItem), "error")
                return
            end

            local outputEntries = {
                { item = resultItem, amount = resultAmount, info = itemInfo }
            }
            outputEntries = applyCartelTaxToEntries(outputEntries, "random_marijuana")
            if not deliverOutputEntries(Player, outputEntries) then
                return
            end
            local deliveredAmount = sumOutputEntries(outputEntries)

            awardProcessingXPByOutputUnits(resultAmount)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount, quality)
            
        elseif zone.mixPool then
            -- Strain mixing: combine base strains into advanced weed_* strain names
            local weightedQuality = 0
            local weightedUnits = 0
            local weightedUnitOz = 0
            local consumedTotalOz = 0
            local parentStrains = {}
            local privateShellSourceFound = false

            for _, entry in ipairs(resolved or {}) do
                local segments = (type(entry._consumed_slots) == "table" and #entry._consumed_slots > 0) and entry._consumed_slots or nil
                if not segments then
                    segments = {{
                        item = entry.item,
                        count = math.max(1, math.floor(tonumber(entry.count) or 1)),
                        info = (type(entry._consumed_info) == "table" and entry._consumed_info) or consumedInfos[tostring(entry.item or "")] or {}
                    }}
                end

                for _, segment in ipairs(segments) do
                    local itemName = tostring(segment.item or entry.item or "")
                    local segmentCount = math.max(1, math.floor(tonumber(segment.count) or 1))
                    local segmentStackCount = math.max(segmentCount, math.floor(tonumber(segment.stack_count or segment.source_count) or segmentCount))
                    local info = type(segment.info) == "table" and segment.info or {}
                    if info.hh_private_shell == true or info.private_shell == true then
                        privateShellSourceFound = true
                    end
                    local q = tonumber(getMetadataValueCaseInsensitive(info, "quality", "hh_quality", "hh_quality_percent")) or 50
                    local unitOz, consumedOz = getSegmentUnitAndConsumedOunces(segmentCount, info, segmentStackCount)

                    local parentKey = resolveStrainKeyFromInfo(
                        tostring(getMetadataValueCaseInsensitive(info, "strain_key", "strain", "source_strain") or entry.strain_key or itemName),
                        info,
                        tostring(entry.strain_key or "")
                    )

                    for _ = 1, segmentCount do
                        parentStrains[#parentStrains + 1] = parentKey
                    end
                    weightedQuality = weightedQuality + (q * segmentCount)
                    weightedUnitOz = weightedUnitOz + (unitOz * segmentCount)
                    weightedUnits = weightedUnits + segmentCount
                    consumedTotalOz = consumedTotalOz + consumedOz
                end
            end

            local avgQuality = 50
            if weightedUnits > 0 then
                avgQuality = math.floor((weightedQuality / weightedUnits) + 0.5)
            end
            avgQuality = applyPrivateShellQualityFloor(processingState, avgQuality)

            local mixedUnitOz = 1.0
            if weightedUnits > 0 then
                mixedUnitOz = weightedUnitOz / weightedUnits
            end
            mixedUnitOz = math.floor((mixedUnitOz * 100) + 0.5) / 100
            if mixedUnitOz <= 0 then mixedUnitOz = 1.0 end

            local mixedLabel = nil
            local resultPool = zone.resultPool or (Config and Config.DrugItems and Config.DrugItems.WeedBrickStrains) or {}
            local mixedStrainKey = "weed_ogkush"
            if processTypeKey == "weed_mix" and type(resultPool) == "table" and #resultPool > 0 then
                mixedStrainKey = resolveStrainKeyFromInfo(resultPool[math.random(#resultPool)], {})
                mixedLabel = prettyLabelFromStrainKey(mixedStrainKey)
            else
                local generatedKey
                generatedKey, mixedLabel = generateHybridName(parentStrains, avgQuality)
                mixedStrainKey = resolveStrainKeyFromInfo(generatedKey, {})
            end
            if mixedLabel and mixedLabel ~= "" then
                local labelKey = resolveStrainKeyFromInfo(mixedLabel, {})
                if labelKey ~= "" and (mixedStrainKey == "" or mixedStrainKey == "weed_ogkush") then
                    mixedStrainKey = labelKey
                end
            end
            local finalMixedLabel = tostring(mixedLabel or "")
            if finalMixedLabel == "" then
                finalMixedLabel = prettyLabelFromStrainKey(mixedStrainKey)
            end

            resultItem = "marijuana"
            if processTypeKey == "weed_mix" then
                resultAmount = math.max(1, math.floor(tonumber(mixBatchCount) or 1))
            else
                resultAmount = tonumber(zone.resultAmount) or 1
                if resultAmount < 1 then resultAmount = 1 end
            end

            local mixedTotalOz = math.floor((consumedTotalOz * 100) + 0.5) / 100
            if mixedTotalOz <= 0 then
                mixedTotalOz = math.floor(((mixedUnitOz * resultAmount) * 100) + 0.5) / 100
            end
            if resultAmount > 0 then
                mixedUnitOz = math.floor(((mixedTotalOz / resultAmount) * 100) + 0.5) / 100
            end
            if mixedUnitOz <= 0 then mixedUnitOz = 1.0 end

            local itemInfo = {
                quality = avgQuality,
                parentStrains = parentStrains,
                hh_private_shell = privateShellSourceFound,
                processed = true,
                mixed = true,
                strain = mixedStrainKey,
                strain_key = mixedStrainKey,
                source_strain = mixedStrainKey,
                strainLabel = finalMixedLabel,
                strain_name = finalMixedLabel,
                mix_batch = math.max(1, math.floor(tonumber(mixBatchCount) or resultAmount or 1)),
                unit_oz = mixedUnitOz,
                ounces = mixedTotalOz,
                weight_per_ounce = tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000,
                total_ounces = mixedTotalOz
            }

            if resultItem == "" or not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(tostring(resultItem)), "error")
                return
            end

            local outputEntries = {
                { item = resultItem, amount = resultAmount, info = itemInfo }
            }
            outputEntries = applyCartelTaxToEntries(outputEntries, "weed_mix")
            if not deliverOutputEntries(Player, outputEntries) then
                return
            end
            local deliveredAmount = sumOutputEntries(outputEntries)

            awardProcessingXPByOutputUnits(resultAmount)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount, avgQuality, finalMixedLabel)
            
        elseif zone.namedBrickType then
            -- Creative hybrid naming system based on parent strains
            local hybridQuality = 50 -- Default quality if not available
            local parentStrains = {}
            local privateShellSourceFound = false

            -- Derive quality/parent strains from the actual consumed weed inputs.
            if type(resolved) == "table" and #resolved > 0 then
                local weightedTotal = 0
                local weightedCount = 0
                for _, entry in ipairs(resolved) do
                    local itemName = tostring(entry.item or "")
                    local entryCount = math.max(1, math.floor(tonumber(entry.count) or 1))
                    if itemName ~= "" then
                        local info = (type(entry._consumed_info) == "table" and entry._consumed_info) or consumedInfos[itemName]
                        if type(info) == "table" and (info.hh_private_shell == true or info.private_shell == true) then
                            privateShellSourceFound = true
                        end
                        parentStrains[#parentStrains + 1] = resolveStrainKeyFromInfo(tostring(entry.strain_key or itemName), info or {})
                        local q = tonumber(info and info.quality) or 50
                        weightedTotal = weightedTotal + (q * entryCount)
                        weightedCount = weightedCount + entryCount
                    end
                end
                if weightedCount > 0 then
                    hybridQuality = math.floor(weightedTotal / weightedCount)
                end
            else
                -- Fallback for legacy flow
                local hybridItem = Player.Functions.GetItemByName("marijuana")
                if hybridItem and hybridItem.info then
                    hybridQuality = tonumber(hybridItem.info.quality) or hybridQuality
                    parentStrains = hybridItem.info.parentStrains or {}
                    privateShellSourceFound = hybridItem.info.hh_private_shell == true or hybridItem.info.private_shell == true
                end
            end
            hybridQuality = applyPrivateShellQualityFloor(processingState, hybridQuality)
            
            -- Generate creative hybrid name based on parent strains
            local brickType, brickLabel = generateHybridName(parentStrains, hybridQuality)
            
            resultItem = "weed_brick"
            resultAmount = tonumber(zone.resultAmount) or 1
            
            -- Add brick info to item info
            local itemInfo = {
                quality = hybridQuality,
                brickType = brickType,
                brickLabel = brickLabel,
                parentStrains = parentStrains,
                hh_private_shell = privateShellSourceFound,
                processed = true,
                strain = resolveStrainKeyFromInfo(brickType, {}),
                strain_key = resolveStrainKeyFromInfo(brickType, {})
            }
            
            if not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(resultItem), "error")
                return
            end

            local outputEntries = {
                { item = resultItem, amount = resultAmount, info = itemInfo }
            }
            outputEntries = applyCartelTaxToEntries(outputEntries, "named_brick")
            if not deliverOutputEntries(Player, outputEntries) then
                return
            end
            local deliveredAmount = sumOutputEntries(outputEntries)

            local waxSourceInfo = {
                sourceBrickLabel = brickLabel,
                sourceHybridQuality = hybridQuality,
                sourceBrickType = brickType
            }
            grantOptionalWaxByproduct(src, Player, zone, resultItem, waxSourceInfo)

            awardProcessingXPByOutputUnits(resultAmount)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount, hybridQuality, brickLabel)
            
        else
            -- Standard processing logic
            resultItem = chooseResultItem(zone)
            resultAmount = tonumber(zone.resultAmount) or 1
            if resultAmount < 1 then resultAmount = 1 end

            if not resultItem or resultItem == "" then
                TriggerClientEvent('QBCore:Notify', src, "Processing result not configured.", "error")
                return
            end

            if not itemExists(resultItem) then
                TriggerClientEvent('QBCore:Notify', src, ("Result item not configured: %s"):format(resultItem), "error")
                return
            end

            local outputEntries = {
                { item = resultItem, amount = resultAmount }
            }
            outputEntries = applyCartelTaxToEntries(outputEntries, "standard")
            if not deliverOutputEntries(Player, outputEntries) then
                return
            end
            local deliveredAmount = sumOutputEntries(outputEntries)

            grantOptionalWaxByproduct(src, Player, zone, resultItem, nil)

            awardProcessingXPByOutputUnits(resultAmount)
            TriggerClientEvent('gc_gangs:processingCompleted', src, zone.processType or zoneName, resultItem, deliveredAmount)
        end
    end
end)

RegisterNetEvent('gc_gangs:processCancelled', function(zoneName, reason)
    local src = source
    local state = activeActions[src]
    if not state or not state.processing then
        return
    end

    local processingState = state.processing
    local activeZoneName = processingState.zone
    if zoneName and zoneName ~= "" and activeZoneName and activeZoneName ~= zoneName then
        return
    end

    clearAction(src, "processing", activeZoneName)
    local Player = getPlayer(src)
    if Player and type(processingState.reservedConsumedEntries) == "table" and #processingState.reservedConsumedEntries > 0 then
        rollbackConsumedProcessingEntries(Player, processingState.reservedConsumedEntries, src)
        TriggerClientEvent('QBCore:Notify', src, "Processing canceled. Inputs were returned.", "primary")
    end
    print(("^3[Hallowed Hills Server]^7 Processing lock cleared for src=%s zone=%s reason=%s"):format(
        tostring(src),
        tostring(activeZoneName or zoneName or "unknown"),
        tostring(reason or "client_cancel")
    ))
end)

AddEventHandler('playerDropped', function()
    activeActions[source] = nil
    bucketStateCache[source] = nil
    plantedGatherState[source] = nil
    plantedLastPositionState[source] = nil
    methCookSessions[source] = nil
    activeProcessingInteriorBySource[source] = nil
end)

-- Skill XP Event Handlers
RegisterNetEvent('hallowed_hills:skillGather', function(skillType, amount)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end
    
    -- Award skill XP based on the skill type
    if skillType == "mining" then
        local skillData = getPlayerSkillData(src, "mining")
        if skillData then
            local newLevel = skillData.level + 1
            local success = setPlayerSkillLevel(src, "mining", newLevel)
            if success then
                TriggerClientEvent('QBCore:Notify', src, "Mining skill increased to level " .. newLevel, "success")
            end
        end
    end
end)

RegisterNetEvent('hallowed_hills:skillProcess', function(skillType, amount)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end
    
    -- Award skill XP based on the skill type
    if skillType == "processing" then
        local skillData = getPlayerSkillData(src, "processing")
        if skillData then
            local newLevel = skillData.level + 1
            local success = setPlayerSkillLevel(src, "processing", newLevel)
            if success then
                TriggerClientEvent('QBCore:Notify', src, "Processing skill increased to level " .. newLevel, "success")
            end
        end
    end
end)

-- Force spawn all zones
RegisterCommand('force_spawn_zones', function(source)
    if source ~= 0 then print("^1[Hallowed Hills Server]^7 Can only run from console") return end
    if not ensureConfig() then
        print("^1[Hallowed Hills Server]^7 Config not ready; cannot force spawn zones")
        return
    end
    for _, zType in ipairs(zoneTypes) do
        local zones = Config[zType.configKey] or {}
        for _, zone in ipairs(zones) do
            TriggerClientEvent(zType.spawnEvent, -1, zone)
            activeZones[zType.type .. "_" .. zone.name] = true
        end
    end
    print("^2[Hallowed Hills Server]^7 DEBUG: All zones force spawned")
end, false)

-- Force check zones (active/inactive)
RegisterCommand('check_zones', function(source)
    if source ~= 0 then print("^1[Hallowed Hills Server]^7 Can only run from console") return end
    if not ensureConfig() then
        print("^1[Hallowed Hills Server]^7 Config not ready; cannot check zones")
        return
    end
    for _, zType in ipairs(zoneTypes) do
        local zones = Config[zType.configKey] or {}
        for _, zone in ipairs(zones) do
            local key = zType.type .. "_" .. zone.name
            local status = activeZones[key] and "^2ACTIVE^7" or "^1INACTIVE^7"
            print("^2[Hallowed Hills Server]^7 " .. zType.type .. " zone '" .. zone.name .. "': " .. status)
        end
    end
end, false)

RegisterCommand('charselect', function(source)
    local src = tonumber(source) or 0
    if src <= 0 then
        print("^1[Hallowed Hills Server]^7 /charselect can only be used by an in-game player")
        return
    end

    local Player = getPlayer(src)
    if not Player then
        TriggerClientEvent('QBCore:Notify', src, 'Player not loaded yet.', 'error')
        return
    end

    -- Save/logout from QB player context first.
    local loggedOut = false
    if Player.Functions and type(Player.Functions.Logout) == 'function' then
        if type(Player.Functions.Save) == 'function' then
            pcall(function()
                Player.Functions.Save()
            end)
        end
        pcall(function()
            Player.Functions.Logout()
        end)
        loggedOut = true
    elseif QBCore and QBCore.Player and type(QBCore.Player.Logout) == 'function' then
        pcall(function()
            QBCore.Player.Logout(src)
        end)
        loggedOut = true
    end

    -- Ask multicharacter UI to open using common event names.
    SetTimeout(650, function()
        TriggerClientEvent('qb-multicharacter:client:chooseChar', src)
        TriggerClientEvent('qb-multicharacter:client:openUI', src)
        TriggerClientEvent('qb-multicharacter:client:showCharMenu', src)
    end)

    if not loggedOut then
        TriggerClientEvent('QBCore:Notify', src, 'Could not call QB logout function. Tried opening character UI anyway.', 'error')
    end
end, false)

RegisterNetEvent('hh:syncProcessBucketState', function()
    local src = source
    syncProcessBucketState(src)
end)

RegisterNetEvent('hh:server:requestWeedPlantVisuals', function()
    local src = source
    pushWeedPlantVisuals(src)
end)

RegisterNetEvent('hh:server:harvestNearestWeedPlant', function()
    HHTryHarvestNearestWeedPlant(source)
end)

function HHRegisterWeedUsables()
    if not (QBCore and QBCore.Functions and QBCore.Functions.CreateUseableItem) then
        return
    end

    local seen = {}
    for _, seedItem in ipairs(getDynamicWeedSeedItems()) do
        local key = tostring(seedItem or "")
        if key ~= "" and not seen[key] then
            seen[key] = true
            QBCore.Functions.CreateUseableItem(key, function(source)
                HHTryPlantOutsideWeedSeed(source, key)
            end)
        end
    end

    for _, fertilizerItem in ipairs({ "weed_nutrition", "fertilizer", "plant_fertilizer" }) do
        if not seen[fertilizerItem] then
            seen[fertilizerItem] = true
            QBCore.Functions.CreateUseableItem(fertilizerItem, function(source)
                HHFeedNearestWeedPlant(source, fertilizerItem)
            end)
        end
    end
end

-- Add this to your server startup
AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        print("^2[Hallowed Hills Server]^7 Starting Hallowed Hills system...")
        
        -- Wait for Config to load
        Citizen.Wait(2000)
        if not ensureConfig() then
            print("^1[Hallowed Hills Server]^7 Config not ready; startup deferred")
            return
        end

        local persistedOk = loadPlantedGrowthState()
        local persistedPlayers, persistedCrops = getPersistedPlantedStateCounts()
        print(("^2[Hallowed Hills Server]^7 Planted state load: ok=%s players=%d crops=%d"):format(
            tostring(persistedOk),
            persistedPlayers,
            persistedCrops
        ))
        if persistedOk then
            local normalizedSaved = savePlantedGrowthState()
            print(("^2[Hallowed Hills Server]^7 Planted state normalized save=%s"):format(
                tostring(normalizedSaved)
            ))
        end

        HHRegisterWeedUsables()
        
        -- Initial spawn of all zones
        InitialSpawnAllZones()
        
        -- Start proximity-based management
        InitializeZoneManagement()

        for _, playerId in ipairs(GetPlayers()) do
            syncProcessBucketState(playerId)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    local evacuated = 0
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        local state = src and activeProcessingInteriorBySource[src] or nil
        if src and state and state.entry then
            pcall(function()
                exports['hh_private_shells']:ClearInteriorStateForRestart(src)
            end)
            SetPlayerRoutingBucket(src, 0)
            syncProcessBucketState(src)
            TriggerClientEvent('hh_processing:client:teleportToCoords', src, state.entry, "Processing interiors restarted. You were returned outside.")
            activeProcessingInteriorBySource[src] = nil
            evacuated = evacuated + 1
        end
    end
    print(("^3[Hallowed Hills Processing]^7 Resource stopping: evacuated %d player(s) from processing interiors."):format(evacuated))

    local saved = savePlantedGrowthState()
    local persistedPlayers, persistedCrops = getPersistedPlantedStateCounts()
    print(("^2[Hallowed Hills Server]^7 Planted state save: ok=%s players=%d crops=%d"):format(
        tostring(saved),
        persistedPlayers,
        persistedCrops
    ))
end)

-- Also spawn zones when a player joins
AddEventHandler('playerJoining', function()
    local playerId = source
    print("^2[Hallowed Hills Server]^7 Player " .. playerId .. " joining, spawning zones...")
    
    -- Wait a moment for player to fully connect
    Citizen.Wait(3000)
    syncActiveZonesForPlayer(playerId, "playerJoining")
end)

RegisterNetEvent('hh:requestZoneSync', function()
    local src = source
    syncActiveZonesForPlayer(src, "clientRequest")
end)

Citizen.CreateThread(function()
    while true do
        Citizen.Wait(3000)
        for _, playerId in ipairs(GetPlayers()) do
            syncProcessBucketState(playerId)
        end
    end
end)

-- Talent Check Handler (SERVER-SIDE)
-- This handles all talent checks requested by the client
RegisterNetEvent("hh:checkTalent", function(key, payload)
    local src = source
    local allowed = false

    -- Check if HH_talenttree resource is available
    if GetResourceState("HH_talenttree") ~= "started" then
        TriggerClientEvent("hh:talentResult", src, key, true)
        return
    end

    if not (exports["HH_talenttree"] and exports["HH_talenttree"].HasTalent) then
        print("^1[Hallowed Hills Server]^7 HH_talenttree export HasTalent not found, allowing talent check by default")
        TriggerClientEvent("hh:talentResult", src, key, true)
        return
    end

    if payload.type == "talent" then
        -- HH_talenttree uses "tree.node" full path format
        local fullPath = tostring(payload.tree or "") .. "." .. tostring(payload.id or "")
        allowed = exports["HH_talenttree"]:HasTalent(
            src,
            fullPath,
            payload.level
        )

    elseif payload.type == "feature" then
        -- HH_talenttree does not support features; treat feature as full path if it includes "."
        local feature = tostring(payload.feature or "")
        if feature:find("%.") then
            allowed = exports["HH_talenttree"]:HasTalent(src, feature, 1)
        else
            allowed = true
        end

    elseif payload.type == "required" then
        -- Default to civilian tree unless payload includes tree.node
        local talent = tostring(payload.talent or "")
        if not talent:find("%.") then
            talent = "civilian." .. talent
        end
        allowed = exports["HH_talenttree"]:HasTalent(src, talent, 1)
    end

    TriggerClientEvent("hh:talentResult", src, key, allowed == true)
end)

-- Talent XP Handler (SERVER-SIDE)
-- This handles XP addition requested by the client
RegisterNetEvent("hh:addTalentXP", function(talentTree, amount)
    local src = source
    local baseAmount = tonumber(amount) or 0
    if baseAmount <= 0 then return end
    
    -- Check if HH_talenttree resource is available
    if GetResourceState("HH_talenttree") == "started" then
        if exports["HH_talenttree"] and exports["HH_talenttree"].AddTalentXP then
            local mult = tonumber(GetCurrentXPMultiplier and GetCurrentXPMultiplier() or 1.0) or 1.0
            local finalAmount = math.max(1, math.floor(baseAmount * mult))
            local success = exports["HH_talenttree"]:AddTalentXP(src, talentTree, finalAmount)
            if success then
                print("^2[Hallowed Hills Server]^7 Awarded " .. finalAmount .. " XP to player " .. src .. " in tree " .. talentTree)
            else
                print("^1[Hallowed Hills Server]^7 Failed to award " .. finalAmount .. " XP to player " .. src .. " in tree " .. talentTree)
            end
        else
            print("^1[Hallowed Hills Server]^7 HH_talenttree export AddTalentXP not found, skipping XP award")
        end
    else
        print("^1[Hallowed Hills Server]^7 HH_talenttree resource not available, skipping XP award")
    end
end)

-- XP Rate Management (SERVER-SIDE)
-- Global XP multiplier system for Hallowed Hills
local xpMultiplier = 1.0
local xpRateActive = false
local xpRateEndTime = 0
local xpRateToken = 0
local xpRateTableReady = false
local xpRateLoaded = false
local XP_RATE_TABLE_NAME = "hallowed_hills_xp_rate"
local xpRateColumnMeta = nil
local xpRatePersistenceAvailable = nil
local xpRatePersistenceWarned = false

local function canPersistXPRate()
    if xpRatePersistenceAvailable ~= nil then
        return xpRatePersistenceAvailable
    end

    xpRatePersistenceAvailable = (MySQL and MySQL.query and MySQL.query.await) and true or false
    if not xpRatePersistenceAvailable and not xpRatePersistenceWarned then
        print("^3[Hallowed Hills Server]^7 MySQL unavailable; XP rate will run in-memory only (no persistence).")
        xpRatePersistenceWarned = true
    end

    return xpRatePersistenceAvailable
end

local function detectXPRateColumns(forceRefresh)
    if xpRateColumnMeta and not forceRefresh then
        return xpRateColumnMeta
    end
    if not canPersistXPRate() then
        return nil
    end

    local rows = MySQL.query.await(("SHOW COLUMNS FROM `%s`"):format(XP_RATE_TABLE_NAME))
    local meta = { fields = {}, types = {} }
    for _, row in ipairs(rows or {}) do
        local field = tostring(row.Field or ""):lower()
        local columnType = tostring(row.Type or ""):lower()
        if field ~= "" then
            meta.fields[field] = true
            meta.types[field] = columnType
        end
    end

    xpRateColumnMeta = meta
    return meta
end

local function toStoredEndTime(epochSeconds)
    local meta = xpRateColumnMeta
    local endType = meta and meta.types and meta.types["end_time"] or ""
    local epoch = math.floor(tonumber(epochSeconds) or 0)
    if endType:find("datetime", 1, true) or endType:find("timestamp", 1, true) or endType:find("date", 1, true) then
        return os.date("%Y-%m-%d %H:%M:%S", epoch)
    end
    return epoch
end

local function fromStoredEndTime(value)
    if value == nil then return 0 end
    local numeric = tonumber(value)
    if numeric then
        return math.floor(numeric)
    end

    local text = tostring(value)
    local y, mo, d, h, mi, s = text:match("^(%d+)%-(%d+)%-(%d+)%s+(%d+):(%d+):(%d+)$")
    if y then
        return os.time({
            year = tonumber(y),
            month = tonumber(mo),
            day = tonumber(d),
            hour = tonumber(h),
            min = tonumber(mi),
            sec = tonumber(s)
        }) or 0
    end

    local y2, mo2, d2 = text:match("^(%d+)%-(%d+)%-(%d+)$")
    if y2 then
        return os.time({
            year = tonumber(y2),
            month = tonumber(mo2),
            day = tonumber(d2),
            hour = 23,
            min = 59,
            sec = 59
        }) or 0
    end

    return 0
end

local function notifySource(src, message, msgType)
    if src == 0 then
        print(("[Hallowed Hills] %s"):format(message))
        return
    end
    TriggerClientEvent('QBCore:Notify', src, message, msgType or 'primary')
end

local function hasXPRatePermission(src)
    if src == 0 then return true end
    if QBCore and QBCore.Functions and QBCore.Functions.HasPermission then
        local ok, allowed = pcall(function()
            return QBCore.Functions.HasPermission(src, 'admin')
                or QBCore.Functions.HasPermission(src, 'god')
                or QBCore.Functions.HasPermission(src, 'superadmin')
        end)
        if ok and allowed then return true end
    end
    if IsPlayerAceAllowed and (IsPlayerAceAllowed(src, 'hallowed_hills.admin') or IsPlayerAceAllowed(src, 'command.setxprate')) then
        return true
    end
    return false
end

local function hasBrickDebugPermission(src)
    if src == 0 then return true end
    if hasXPRatePermission(src) then return true end
    if IsPlayerAceAllowed and (IsPlayerAceAllowed(src, 'hallowed_hills.debug') or IsPlayerAceAllowed(src, 'command.hhbrickdebug')) then
        return true
    end
    return false
end

local function setBrickDebugState(enabled, verbose)
    if enabled ~= nil then
        brickPressDebugEnabled = enabled == true
    end
    if verbose ~= nil then
        brickPressDebugVerbose = verbose == true
    end
    return brickPressDebugEnabled, brickPressDebugVerbose
end

local function setMixDebugState(enabled, verbose)
    if enabled ~= nil then
        mixDebugEnabled = enabled == true
    end
    if verbose ~= nil then
        mixDebugVerbose = verbose == true
    end
    return mixDebugEnabled, mixDebugVerbose
end

local function parseMultiplier(rawValue)
    local s = tostring(rawValue or ''):lower():gsub('%s+', '')
    s = s:gsub('x', '')
    local value = tonumber(s)
    if not value or value <= 0 then return nil end
    return value
end

local function parseDurationMinutes(rawValue)
    local s = tostring(rawValue or ''):lower():gsub('%s+', '')
    local num, unit = s:match('^(%d+)([smhd]?)$')
    if not num then return nil end
    local value = tonumber(num)
    if not value or value <= 0 then return nil end

    if unit == '' or unit == 'm' then
        return value
    elseif unit == 'h' then
        return value * 60
    elseif unit == 'd' then
        return value * 1440
    elseif unit == 's' then
        return math.max(1, math.ceil(value / 60))
    end
    return nil
end

local function ensureXPRateTable()
    if xpRateTableReady then return true end
    if not canPersistXPRate() then
        return false
    end

    local ok, err = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `id` TINYINT UNSIGNED NOT NULL,
                `multiplier` DECIMAL(8,3) NOT NULL DEFAULT 1.000,
                `active` TINYINT(1) NOT NULL DEFAULT 0,
                `end_time` BIGINT NOT NULL DEFAULT 0,
                `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`)
            )
        ]]):format(XP_RATE_TABLE_NAME))
    end)

    if not ok then
        print(("^1[Hallowed Hills Server]^7 Failed to ensure XP rate table: %s"):format(tostring(err)))
        return false
    end

    local meta = detectXPRateColumns(true)
    if not (meta and meta.fields and meta.fields["multiplier"] and meta.fields["end_time"]) then
        print("^1[Hallowed Hills Server]^7 XP rate table schema is missing required columns (`multiplier`, `end_time`).")
        return false
    end

    xpRateTableReady = true
    return true
end

local function saveXPRateState()
    if not canPersistXPRate() then
        return true
    end
    if not ensureXPRateTable() then return false end
    local meta = detectXPRateColumns()
    if not meta then
        return false
    end

    local multiplier = tonumber(xpMultiplier) or 1.0
    local active = xpRateActive and 1 or 0
    local endTimeValue = toStoredEndTime(xpRateEndTime)
    local fields = meta.fields or {}

    -- Preferred path for current schema (id + upsert).
    if fields["id"] and fields["active"] then
        local ok = pcall(function()
            MySQL.query.await(([[
                INSERT INTO `%s` (id, multiplier, active, end_time)
                VALUES (1, ?, ?, ?)
                ON DUPLICATE KEY UPDATE
                    multiplier = VALUES(multiplier),
                    active = VALUES(active),
                    end_time = VALUES(end_time),
                    updated_at = CURRENT_TIMESTAMP
            ]]):format(XP_RATE_TABLE_NAME), { multiplier, active, endTimeValue })
        end)
        if ok then
            return true
        end
    end

    -- Legacy fallback: table without `id` and/or `active`.
    local setParts = { "`multiplier` = ?", "`end_time` = ?" }
    local updateParams = { multiplier, endTimeValue }
    if fields["active"] then
        table.insert(setParts, "`active` = ?")
        table.insert(updateParams, active)
    end
    if fields["updated_at"] then
        table.insert(setParts, "`updated_at` = CURRENT_TIMESTAMP")
    end

    local okUpdate, updateErr = pcall(function()
        MySQL.query.await(("UPDATE `%s` SET %s"):format(XP_RATE_TABLE_NAME, table.concat(setParts, ", ")), updateParams)
    end)
    if not okUpdate then
        print(("^1[Hallowed Hills Server]^7 Failed to update XP rate state: %s"):format(tostring(updateErr)))
        return false
    end

    local hasRows = MySQL.query.await(("SELECT 1 FROM `%s` LIMIT 1"):format(XP_RATE_TABLE_NAME))
    if hasRows and hasRows[1] then
        return true
    end

    local insertCols = { "multiplier", "end_time" }
    local insertVals = { "?", "?" }
    local insertParams = { multiplier, endTimeValue }
    if fields["active"] then
        table.insert(insertCols, "active")
        table.insert(insertVals, "?")
        table.insert(insertParams, active)
    end

    local okInsert, insertErr = pcall(function()
        MySQL.query.await(
            ("INSERT INTO `%s` (%s) VALUES (%s)"):format(
                XP_RATE_TABLE_NAME,
                table.concat(insertCols, ", "),
                table.concat(insertVals, ", ")
            ),
            insertParams
        )
    end)

    if not okInsert then
        print(("^1[Hallowed Hills Server]^7 Failed to insert XP rate state: %s"):format(tostring(insertErr)))
        return false
    end

    return true
end

local function scheduleXPRateExpiry(notifyOnEnd)
    xpRateToken = xpRateToken + 1
    local myToken = xpRateToken

    if not xpRateActive then
        return
    end

    local remainingSeconds = (tonumber(xpRateEndTime) or 0) - os.time()
    if remainingSeconds <= 0 then
        xpMultiplier = 1.0
        xpRateActive = false
        xpRateEndTime = 0
        saveXPRateState()
        if notifyOnEnd then
            TriggerClientEvent('QBCore:Notify', -1, 'XP Rate has ended!', 'error')
        end
        return
    end

    Citizen.SetTimeout(remainingSeconds * 1000, function()
        if myToken ~= xpRateToken then return end
        xpMultiplier = 1.0
        xpRateActive = false
        xpRateEndTime = 0
        saveXPRateState()
        if notifyOnEnd then
            TriggerClientEvent('QBCore:Notify', -1, 'XP Rate has ended!', 'error')
        end
    end)
end

local function loadPersistedXPRate()
    if not canPersistXPRate() then
        xpMultiplier = 1.0
        xpRateActive = false
        xpRateEndTime = 0
        xpRateLoaded = true
        return true
    end

    if not ensureXPRateTable() then return false end
    local meta = detectXPRateColumns()
    if not meta then return false end
    local fields = meta.fields or {}

    local rows = nil
    local ok, err = pcall(function()
        if fields["id"] then
            rows = MySQL.query.await(("SELECT multiplier, active, end_time FROM `%s` WHERE id = 1 LIMIT 1"):format(XP_RATE_TABLE_NAME))
            if rows and rows[1] then
                return
            end
        end

        local orderBy = fields["updated_at"] and " ORDER BY updated_at DESC" or ""
        local selectActive = fields["active"] and ", active" or ""
        rows = MySQL.query.await(("SELECT multiplier, end_time%s FROM `%s`%s LIMIT 1"):format(selectActive, XP_RATE_TABLE_NAME, orderBy))
    end)
    if not ok then
        print(("^1[Hallowed Hills Server]^7 Failed to load XP rate state: %s"):format(tostring(err)))
        return false
    end

    local row = rows and rows[1] or nil
    if not row then
        xpMultiplier = 1.0
        xpRateActive = false
        xpRateEndTime = 0
        saveXPRateState()
        xpRateLoaded = true
        return true
    end

    local persistedMultiplier = tonumber(row.multiplier) or 1.0
    local persistedEndTime = fromStoredEndTime(row.end_time)
    local persistedActive = fields["active"] and (tonumber(row.active) == 1) or (persistedEndTime > os.time())

    if persistedActive and persistedEndTime > os.time() then
        xpMultiplier = persistedMultiplier
        xpRateActive = true
        xpRateEndTime = persistedEndTime
        scheduleXPRateExpiry(true)
        local remaining = math.ceil((persistedEndTime - os.time()) / 60)
        print(("^2[Hallowed Hills Server]^7 Restored XP rate: %.2fx (%d minutes remaining)"):format(xpMultiplier, remaining))
        xpRateLoaded = true
        return true
    end

    xpMultiplier = 1.0
    xpRateActive = false
    xpRateEndTime = 0
    saveXPRateState()
    xpRateLoaded = true
    return true
end

-- Function to get current XP multiplier
function GetCurrentXPMultiplier()
    if not xpRateLoaded then
        loadPersistedXPRate()
    end
    local now = os.time()
    if xpRateActive and now < xpRateEndTime then
        return xpMultiplier
    end
    if xpRateActive then
        xpMultiplier = 1.0
        xpRateActive = false
        xpRateEndTime = 0
        xpRateToken = xpRateToken + 1
        saveXPRateState()
    end
    return 1.0
end

-- Function to set XP rate
function SetXPRate(multiplier, durationMinutes)
    if not xpRateLoaded then
        local ok = loadPersistedXPRate()
        if not ok then
            return false, "Failed to initialize XP rate persistence."
        end
    end
    if not multiplier or multiplier < 0 then
        return false, "Invalid multiplier"
    end
    
    xpMultiplier = tonumber(multiplier) or 1.0
    xpRateActive = true
    durationMinutes = math.max(1, math.floor(tonumber(durationMinutes) or 0))
    xpRateEndTime = os.time() + (durationMinutes * 60)
    if not saveXPRateState() then
        return false, "Failed to persist XP rate to database."
    end
    
    -- Notify all players
    TriggerClientEvent('QBCore:Notify', -1, 'XP Rate Active: ' .. xpMultiplier .. 'x for ' .. durationMinutes .. ' minutes!', 'success')
    
    -- Schedule deactivation
    scheduleXPRateExpiry(true)
    
    return true
end

-- Function to get XP rate status
function GetXPRateStatus()
    if not xpRateLoaded then
        loadPersistedXPRate()
    end
    local now = os.time()
    if xpRateActive and now < xpRateEndTime then
        local remaining = math.ceil((xpRateEndTime - now) / 60)
        return {
            active = true,
            multiplier = xpMultiplier,
            remainingMinutes = remaining
        }
    end
    return {
        active = false,
        multiplier = 1.0,
        remainingMinutes = 0
    }
end

local function handleSetXPRate(source, args)
    local src = source
    if not hasXPRatePermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end

    if #args < 2 then
        notifySource(src, 'Usage: /setxprate [multiplier e.g. 2x] [duration e.g. 24h, 90m, 1d]', 'error')
        return
    end

    local multiplier = parseMultiplier(args[1])
    local durationMinutes = parseDurationMinutes(args[2])
    if not multiplier then
        notifySource(src, 'Invalid multiplier. Example: 2x', 'error')
        return
    end
    if not durationMinutes then
        notifySource(src, 'Invalid duration. Use values like 24h, 90m, or 1d.', 'error')
        return
    end

    local success, reason = SetXPRate(multiplier, durationMinutes)
    if not success then
        notifySource(src, reason or 'Failed to set XP rate.', 'error')
        return
    end

    local hours = math.floor(durationMinutes / 60)
    local mins = durationMinutes % 60
    local durationText = hours > 0 and (mins > 0 and (hours .. 'h ' .. mins .. 'm') or (hours .. 'h')) or (durationMinutes .. 'm')
    print(('Player %s set XP rate to %.2fx for %s'):format(tostring(src), multiplier, durationText))
end

-- Admin command to set XP rate
RegisterCommand('setxprate', function(source, args, rawCommand)
    handleSetXPRate(source, args)
end, false)

RegisterCommand('setxpboost', function(source, args, rawCommand)
    handleSetXPRate(source, args)
end, false)

-- Admin command to check XP rate status
RegisterCommand('xprate', function(source, args, rawCommand)
    local src = source
    if not hasXPRatePermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end
    
    local status = GetXPRateStatus()
    if status.active then
        notifySource(src, 'XP Rate: ' .. status.multiplier .. 'x (Remaining: ' .. status.remainingMinutes .. ' minutes)', 'success')
    else
        notifySource(src, 'No XP rate active (1x)', 'primary')
    end
end, false)

RegisterCommand('xpratedebug', function(source, args, rawCommand)
    local src = source
    if not hasXPRatePermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end

    local status = GetXPRateStatus()
    local now = os.time()
    local summary = ("XP debug | loaded=%s active=%s mult=%.2f end=%d now=%d"):format(
        tostring(xpRateLoaded),
        tostring(status.active),
        tonumber(status.multiplier) or 1.0,
        tonumber(xpRateEndTime) or 0,
        now
    )
    notifySource(src, summary, 'primary')
    print("^3[Hallowed Hills Server]^7 " .. summary)

    local meta = detectXPRateColumns(true)
    if not meta then
        notifySource(src, 'XP debug: could not inspect DB schema', 'error')
        return
    end

    local fields = meta.fields or {}
    local rows = nil
    local ok, err = pcall(function()
        local orderBy = fields["updated_at"] and " ORDER BY updated_at DESC" or ""
        local selectActive = fields["active"] and ", active" or ""
        rows = MySQL.query.await(("SELECT multiplier, end_time%s FROM `%s`%s LIMIT 1"):format(selectActive, XP_RATE_TABLE_NAME, orderBy))
    end)
    if not ok then
        notifySource(src, 'XP debug DB query failed: ' .. tostring(err), 'error')
        print("^1[Hallowed Hills Server]^7 XP debug DB query failed: " .. tostring(err))
        return
    end

    local row = rows and rows[1] or nil
    if not row then
        notifySource(src, 'XP debug DB row: <none>', 'primary')
        print("^3[Hallowed Hills Server]^7 XP debug DB row: <none>")
        return
    end

    local dbEnd = fromStoredEndTime(row.end_time)
    local dbActive = fields["active"] and (tonumber(row.active) == 1) or (dbEnd > now)
    local dbMsg = ("XP debug DB | active=%s mult=%s end_raw=%s end_epoch=%d"):format(
        tostring(dbActive),
        tostring(row.multiplier),
        tostring(row.end_time),
        dbEnd
    )
    notifySource(src, dbMsg, 'primary')
    print("^3[Hallowed Hills Server]^7 " .. dbMsg)
end, false)

RegisterCommand('hhmixdebug', function(source, args, rawCommand)
    local src = source
    if not hasBrickDebugPermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end

    local action = tostring(args[1] or "status"):lower()
    if action == "on" then
        setMixDebugState(true, nil)
        notifySource(src, ("Mix debug enabled (verbose=%s)."):format(tostring(mixDebugVerbose)), 'success')
        return
    end
    if action == "off" then
        setMixDebugState(false, nil)
        notifySource(src, 'Mix debug disabled.', 'success')
        return
    end
    if action == "verbose" then
        local raw = tostring(args[2] or ""):lower()
        if raw == "on" or raw == "1" or raw == "true" then
            setMixDebugState(nil, true)
        elseif raw == "off" or raw == "0" or raw == "false" then
            setMixDebugState(nil, false)
        else
            setMixDebugState(nil, not mixDebugVerbose)
        end
        notifySource(src, ("Mix debug verbose=%s"):format(tostring(mixDebugVerbose)), 'success')
        return
    end
    if action == "status" then
        notifySource(src, ("Mix debug status: enabled=%s verbose=%s"):format(
            tostring(mixDebugEnabled),
            tostring(mixDebugVerbose)
        ), 'primary')
        return
    end
    if action == "dump" then
        local targetId = tonumber(args[2]) or src
        local player = getPlayer(targetId)
        if not player then
            notifySource(src, ("Player %s is not online."):format(tostring(targetId)), 'error')
            return
        end

        local grouped = {}
        for _, inv in ipairs(getInventoryItems(player)) do
            local itemName = tostring(inv.name or "")
            local amount = math.max(0, math.floor(tonumber(inv.amount) or 0))
            if itemName == "marijuana" and amount > 0 then
                local info = type(inv.info) == "table" and inv.info or {}
                local strain = resolveStrainKeyFromInfo(itemName, info)
                local unitOz = tonumber(info.unit_oz) or 0
                local bucket = grouped[strain]
                if not bucket then
                    bucket = { count = 0, slots = 0, totalOz = 0.0 }
                    grouped[strain] = bucket
                end
                bucket.count = bucket.count + amount
                bucket.slots = bucket.slots + 1
                bucket.totalOz = bucket.totalOz + (unitOz * amount)
                mixDebugLog(src, ("dump slot=%s item=%s amount=%d strain=%s quality=%s unit_oz=%s"):format(
                    tostring(inv.slot),
                    tostring(itemName),
                    amount,
                    tostring(strain),
                    tostring(info.quality or info.hh_quality or ""),
                    tostring(unitOz)
                ), true)
            end
        end

        local rows = {}
        for strain, bucket in pairs(grouped) do
            rows[#rows + 1] = {
                strain = strain,
                count = bucket.count,
                slots = bucket.slots,
                totalOz = bucket.totalOz
            }
        end
        table.sort(rows, function(a, b) return (a.count or 0) > (b.count or 0) end)
        mixDebugLog(src, ("dump grouped strains=%d target=%s"):format(#rows, getDebugSourceLabel(targetId)), true)
        for _, row in ipairs(rows) do
            mixDebugLog(src, (" grouped strain=%s count=%d slots=%d total_oz=%.2f"):format(
                tostring(row.strain),
                tonumber(row.count) or 0,
                tonumber(row.slots) or 0,
                tonumber(row.totalOz) or 0.0
            ), true)
        end
        notifySource(src, ("Mix debug dump printed for %s."):format(getDebugSourceLabel(targetId)), 'success')
        return
    end

    notifySource(src, 'Usage: /hhmixdebug [on|off|status|verbose on/off|dump <id>]', 'error')
end, false)

RegisterCommand('hhweedozdebug', function(source, args, rawCommand)
    local src = source
    if not hasBrickDebugPermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end

    local action = tostring(args[1] or "status"):lower()
    if action == "on" then
        weedOzDebugEnabled = true
        notifySource(src, ("Weed oz debug enabled (verbose=%s watchAll=%s)."):format(
            tostring(weedOzDebugVerbose),
            tostring(weedOzDebugWatchAll)
        ), 'success')
        return
    end
    if action == "off" then
        weedOzDebugEnabled = false
        notifySource(src, 'Weed oz debug disabled.', 'success')
        return
    end
    if action == "verbose" then
        local raw = tostring(args[2] or ""):lower()
        if raw == "on" or raw == "1" or raw == "true" then
            weedOzDebugVerbose = true
        elseif raw == "off" or raw == "0" or raw == "false" then
            weedOzDebugVerbose = false
        else
            weedOzDebugVerbose = not weedOzDebugVerbose
        end
        notifySource(src, ("Weed oz debug verbose=%s"):format(tostring(weedOzDebugVerbose)), 'success')
        return
    end
    if action == "watchall" then
        local raw = tostring(args[2] or ""):lower()
        if raw == "on" or raw == "1" or raw == "true" then
            weedOzDebugWatchAll = true
        elseif raw == "off" or raw == "0" or raw == "false" then
            weedOzDebugWatchAll = false
        else
            weedOzDebugWatchAll = not weedOzDebugWatchAll
        end
        notifySource(src, ("Weed oz debug watchAll=%s"):format(tostring(weedOzDebugWatchAll)), 'success')
        return
    end
    if action == "watch" then
        local targetId = tonumber(args[2]) or src
        local player = getPlayer(targetId)
        if not player then
            notifySource(src, ("Player %s is not online."):format(tostring(targetId)), 'error')
            return
        end
        weedOzWatchers[targetId] = true
        local snap = logMarijuanaSnapshot(src, targetId, player, "watch_start", true)
        weedOzLastSnapshots[targetId] = snap.hash or ""
        notifySource(src, ("Weed oz watch enabled for %s"):format(getDebugSourceLabel(targetId)), 'success')
        return
    end
    if action == "unwatch" then
        local targetId = tonumber(args[2]) or src
        weedOzWatchers[targetId] = nil
        weedOzLastSnapshots[targetId] = nil
        notifySource(src, ("Weed oz watch disabled for %s"):format(getDebugSourceLabel(targetId)), 'success')
        return
    end
    if action == "dump" then
        local targetId = tonumber(args[2]) or src
        local player = getPlayer(targetId)
        if not player then
            notifySource(src, ("Player %s is not online."):format(tostring(targetId)), 'error')
            return
        end
        logMarijuanaSnapshot(src, targetId, player, "manual_dump", true)
        notifySource(src, ("Weed oz dump printed for %s"):format(getDebugSourceLabel(targetId)), 'success')
        return
    end
    if action == "status" then
        local watchCount = 0
        for _ in pairs(weedOzWatchers) do
            watchCount = watchCount + 1
        end
        notifySource(src, ("Weed oz debug status: enabled=%s verbose=%s watchAll=%s watchers=%d"):format(
            tostring(weedOzDebugEnabled),
            tostring(weedOzDebugVerbose),
            tostring(weedOzDebugWatchAll),
            watchCount
        ), 'primary')
        return
    end

    notifySource(src, 'Usage: /hhweedozdebug [on|off|status|verbose on/off|watchall on/off|watch <id>|unwatch <id>|dump <id>]', 'error')
end, false)

RegisterCommand('hhbrickdebug', function(source, args, rawCommand)
    local src = source
    if not hasBrickDebugPermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end

    local action = tostring(args[1] or "status"):lower()
    if action == "on" then
        setBrickDebugState(true, nil)
        notifySource(src, ("Brick debug enabled (verbose=%s)."):format(tostring(brickPressDebugVerbose)), 'success')
        return
    end
    if action == "off" then
        setBrickDebugState(false, nil)
        notifySource(src, 'Brick debug disabled.', 'success')
        return
    end
    if action == "verbose" then
        local raw = tostring(args[2] or ""):lower()
        if raw == "on" or raw == "1" or raw == "true" then
            setBrickDebugState(nil, true)
        elseif raw == "off" or raw == "0" or raw == "false" then
            setBrickDebugState(nil, false)
        else
            setBrickDebugState(nil, not brickPressDebugVerbose)
        end
        notifySource(src, ("Brick debug verbose=%s"):format(tostring(brickPressDebugVerbose)), 'success')
        return
    end
    if action == "status" then
        notifySource(src, ("Brick debug status: enabled=%s verbose=%s"):format(
            tostring(brickPressDebugEnabled),
            tostring(brickPressDebugVerbose)
        ), 'primary')
        return
    end
    if action == "dump" then
        local targetId = tonumber(args[2]) or src
        local player = getPlayer(targetId)
        if not player then
            notifySource(src, ("Player %s is not online."):format(tostring(targetId)), 'error')
            return
        end

        local weedCfg = ((Config or {}).DrugSettings or {}).Weed or {}
        local baseRequiredOz = math.max(1, math.floor(tonumber(weedCfg.BrickInputCount) or 16))
        local targetCenti = math.max(1, math.floor((baseRequiredOz * 100) + 0.5))
        local buckets = buildWeedBrickSlots(player, buildWeedBrickAllowedSet(), nil)
        local lines, rows = summarizeWeedBrickBuckets(buckets, targetCenti, brickPressDebugVerbose)

        brickDebugLog(src, ("dump target=%s required=%soz strains=%d"):format(
            getDebugSourceLabel(targetId),
            formatCentiOz(targetCenti),
            #rows
        ), true)
        local lineCap = brickPressDebugVerbose and 250 or 30
        for i = 1, math.min(#lines, lineCap) do
            brickDebugLog(src, lines[i], true)
        end

        local solved, detail = findWeedBrickSolution(player, baseRequiredOz, nil, src)
        if solved then
            brickDebugLog(src, ("dump next solution strain=%s bucket=%s q=%.2f total=%soz consumed=%soz change=%soz exact=%s"):format(
                tostring(solved.strain or "unknown"),
                tostring(solved.bucketKey or "n/a"):sub(1, 96),
                tonumber(solved.bucketQuality) or 0,
                formatCentiOz(solved.totalCenti),
                formatCentiOz(solved.consumedCenti),
                formatCentiOz(solved.changeCenti),
                tostring(solved.exact ~= false)
            ), true)
        else
            brickDebugLog(src, ("dump no-solution best=%s bestBucket=%s bestTotal=%soz target=%soz"):format(
                tostring(detail and detail.bestStrain or "none"),
                tostring(detail and detail.bestBucket or "none"),
                formatCentiOz(detail and detail.bestTotal or 0),
                formatCentiOz(detail and detail.targetCenti or targetCenti)
            ), true)
        end
        notifySource(src, ("Brick debug dump printed for %s."):format(getDebugSourceLabel(targetId)), 'success')
        return
    end

    notifySource(src, 'Usage: /hhbrickdebug [on|off|status|verbose on/off|dump <id>]', 'error')
end, false)

CreateThread(function()
    while true do
        Wait(weedOzDebugEnabled and 2000 or 7000)

        if not weedOzDebugEnabled then
            goto continue
        end

        local seen = {}
        for _, rawId in ipairs(GetPlayers()) do
            local targetId = tonumber(rawId) or 0
            if targetId > 0 and (weedOzDebugWatchAll or weedOzWatchers[targetId] == true) then
                seen[targetId] = true
                local player = getPlayer(targetId)
                if player then
                    local snap = buildMarijuanaSnapshot(player)
                    local prevHash = tostring(weedOzLastSnapshots[targetId] or "")
                    local newHash = tostring(snap.hash or "")
                    if prevHash ~= newHash then
                        weedOzDebugLog(targetId, ("watch_change target=%s slots=%d amount=%d total_oz=%s prev_hash_len=%d new_hash_len=%d"):format(
                            getDebugSourceLabel(targetId),
                            tonumber(snap.slots) or 0,
                            tonumber(snap.amount) or 0,
                            tostring(snap.ounces),
                            string.len(prevHash),
                            string.len(newHash)
                        ), true)
                        if weedOzDebugVerbose then
                            if #snap.rows == 0 then
                                weedOzDebugLog(targetId, "  <no marijuana stacks>", true)
                            else
                                for _, line in ipairs(snap.rows) do
                                    weedOzDebugLog(targetId, "  " .. line, true)
                                end
                            end
                        end
                        weedOzLastSnapshots[targetId] = newHash
                    end
                end
            end
        end

        for targetId, _ in pairs(weedOzLastSnapshots) do
            if not seen[targetId] and not weedOzWatchers[targetId] then
                weedOzLastSnapshots[targetId] = nil
            end
            if not weedOzDebugWatchAll and not weedOzWatchers[targetId] then
                weedOzLastSnapshots[targetId] = nil
            end
        end

        ::continue::
    end
end)

-- Admin command to reset XP rate to 1x
RegisterCommand('resetxprate', function(source, args, rawCommand)
    local src = source
    if not hasXPRatePermission(src) then
        notifySource(src, 'You do not have permission to use this command.', 'error')
        return
    end
    
    xpMultiplier = 1.0
    xpRateActive = false
    xpRateEndTime = 0
    xpRateToken = xpRateToken + 1
    saveXPRateState()
    
    TriggerClientEvent('QBCore:Notify', -1, 'XP Rate has been reset to 1x!', 'success')
    print('Admin ' .. src .. ' reset XP rate to 1x')
end, false)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    print("^2[Hallowed Hills Server]^7 XP persistence module active (build 2026-02-18).")
    xpRateLoaded = false
    Citizen.CreateThread(function()
        for _ = 1, 30 do
            if loadPersistedXPRate() then
                return
            end
            Wait(1000)
        end
        print("^1[Hallowed Hills Server]^7 Failed to restore XP rate after retries.")
    end)
end)

-- Generate creative hybrid names based on parent strains
function generateHybridName(parentStrains, quality)
    local function toStrainKey(name)
        local cleaned = tostring(name or "")
            :gsub("[^%w%s_]", "")
            :gsub("%s+", "_")
            :lower()
        return "weed_" .. cleaned
    end

    local function ensureConfiguredStrain(name, fallbackTier)
        local candidate = toStrainKey(name)
        if itemExists(candidate) then
            return candidate, name
        end

        local tierFallback = {
            premium = "weed_ghost_orchid",
            high = "weed_phantom_velvet",
            medium = "weed_frosted_nebula",
            low = "weed_silver_mirage",
            poor = "weed_lost_widow"
        }
        local fallbackItem = tierFallback[fallbackTier] or "weed_faded_ak"
        local fallbackLabel = getItemLabel(fallbackItem)
        return fallbackItem, fallbackLabel
    end

    -- Strain name mappings
    local strainNames = {
        ["weed_whitewidow"] = "White Widow",
        ["weed_skunk"] = "Skunk",
        ["weed_purplehaze"] = "Purple Haze",
        ["weed_ogkush"] = "OG Kush",
        ["weed_amnesia"] = "Amnesia",
        ["weed_ak47"] = "AK47",
        ["weed_og"] = "OG Kush",
        ["weed_sour"] = "Sour Diesel",
        ["weed_hybrid"] = "Hybrid"
    }
    
    -- Quality tiers
    local qualityTier
    if quality >= 90 then qualityTier = "premium"
    elseif quality >= 70 then qualityTier = "high"
    elseif quality >= 50 then qualityTier = "medium"
    elseif quality >= 30 then qualityTier = "low"
    else qualityTier = "poor"
    end
    
    -- If we have parent strains, create a specific hybrid name
    if #parentStrains >= 2 then
        local strain1 = strainNames[parentStrains[1]] or "Unknown"
        local strain2 = strainNames[parentStrains[2]] or "Unknown"
        
        -- Generate creative names based on parent combinations
        local hybridNames = {
            -- White Widow combinations
            ["White Widow+Skunk"] = {
                premium = "Ghost Orchid",
                high = "Phantom Velvet", 
                medium = "Frosted Nebula",
                low = "Silver Mirage",
                poor = "Widow's Shadow"
            },
            ["White Widow+Purple Haze"] = {
                premium = "Spectral Haze",
                high = "Velvet Specter",
                medium = "Purple Requiem",
                low = "Widow's Aura",
                poor = "Hazy Phantom"
            },
            ["White Widow+OG Kush"] = {
                premium = "Neon Phantom",
                high = "Kush Specter",
                medium = "Widow's Embrace",
                low = "Ghostly Kush",
                poor = "Pale OG"
            },
            ["White Widow+Amnesia"] = {
                premium = "Amnesiac Ghost",
                high = "Forgotten Phantom",
                medium = "Widow's Memory",
                low = "Hazy Amnesia",
                poor = "Lost Widow"
            },
            ["White Widow+AK47"] = {
                premium = "AK47 Phantom",
                high = "Widow's Arsenal",
                medium = "Combat Specter",
                low = "Military Widow",
                poor = "Faded AK"
            },
            
            -- Skunk combinations
            ["Skunk+Purple Haze"] = {
                premium = "Hazy Skunk",
                high = "Purple Stench",
                medium = "Skunky Haze",
                low = "Faded Skunk",
                poor = "Stale Haze"
            },
            ["Skunk+OG Kush"] = {
                premium = "Kush Skunk",
                high = "Skunky Kush",
                medium = "Green Skunk",
                low = "Mild Skunk",
                poor = "Weak Kush"
            },
            ["Skunk+Amnesia"] = {
                premium = "Amnesiac Skunk",
                high = "Forgotten Stench",
                medium = "Skunky Memory",
                low = "Faded Amnesia",
                poor = "Stale Skunk"
            },
            ["Skunk+AK47"] = {
                premium = "AK47 Skunk",
                high = "Combat Stench",
                medium = "Military Skunk",
                low = "Faded AK",
                poor = "Weak Skunk"
            },
            
            -- Purple Haze combinations
            ["Purple Haze+OG Kush"] = {
                premium = "Royal Kush",
                high = "Purple Kush",
                medium = "Hazy Kush",
                low = "Faded Purple",
                poor = "Pale Haze"
            },
            ["Purple Haze+Amnesia"] = {
                premium = "Amnesiac Haze",
                high = "Purple Memory",
                medium = "Hazy Amnesia",
                low = "Faded Haze",
                poor = "Lost Purple"
            },
            ["Purple Haze+AK47"] = {
                premium = "AK47 Haze",
                high = "Purple AK",
                medium = "Hazy AK",
                low = "Faded AK",
                poor = "Weak Haze"
            },
            
            -- OG Kush combinations
            ["OG Kush+Amnesia"] = {
                premium = "Amnesiac Kush",
                high = "Kush Memory",
                medium = "OG Amnesia",
                low = "Faded Kush",
                poor = "Lost OG"
            },
            ["OG Kush+AK47"] = {
                premium = "AK47 Kush",
                high = "Combat Kush",
                medium = "Military OG",
                low = "Faded AK",
                poor = "Weak Kush"
            },
            
            -- Amnesia + AK47
            ["Amnesia+AK47"] = {
                premium = "AK47 Amnesia",
                high = "Combat Memory",
                medium = "Amnesiac AK",
                low = "Faded AK",
                poor = "Lost Amnesia"
            }
        }
        
        -- Create key for lookup (sort to handle order variations)
        local key1 = strain1 .. "+" .. strain2
        local key2 = strain2 .. "+" .. strain1
        local hybridData = hybridNames[key1] or hybridNames[key2]
        
        if hybridData then
            local hybridName = hybridData[qualityTier] or "Mystery Hybrid"
            return ensureConfiguredStrain(hybridName, qualityTier)
        end
    end
    
    -- Fallback for unknown combinations or single strain
    local fallbackNames = {
        premium = "Ghost Orchid",
        high = "Phantom Velvet", 
        medium = "Frosted Nebula",
        low = "Silver Mirage",
        poor = "Lost Widow"
    }
    
    local fallbackName = fallbackNames[qualityTier] or "Faded AK"
    return ensureConfiguredStrain(fallbackName, qualityTier)
end

-- Blueprint gating system is loaded via fxmanifest.lua

-- Export functions for other scripts
exports('GetCurrentXPMultiplier', GetCurrentXPMultiplier)
exports('SetXPRate', SetXPRate)
exports('GetXPRateStatus', GetXPRateStatus)

local function handleSetSkillCommand(source, args)
    local src = source
    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /setskill [skill] [level] OR /setskills [level]', 'error')
        return
    end

    local skillType = "crafting"
    local level = nil

    if #args == 1 then
        level = tonumber(args[1])
    else
        skillType = tostring(args[1]):lower()
        if skillType == "woodworking" then
            skillType = "drug_manufacturing"
        end
        level = tonumber(args[2])
    end
    
    -- Validate skill type
    local validSkills = {
        mining = true,
        gathering = true,
        drug_manufacturing = true,
        metalworking = true,
        agriculture = true,
        processing = true,
        crafting = true
    }
    
    if not validSkills[skillType] then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid skill. Valid skills: mining, gathering, drug_manufacturing, metalworking, agriculture, processing, crafting', 'error')
        return
    end
    
    if not level or level < 1 or level > 100 then
        TriggerClientEvent('QBCore:Notify', src, 'Level must be between 1 and 100', 'error')
        return
    end
    
    -- Use the proper setPlayerSkillLevel function from crafting_skills.lua
    local success = setPlayerSkillLevel(src, skillType, level)
    if success then
        local finalLevel = getPlayerSkillLevel(src, skillType)
        local skillName = Config.CraftingSkills[skillType].name
        TriggerClientEvent('QBCore:Notify', src, skillName .. ' skill set to level ' .. finalLevel, 'success')
        print('Admin set player ' .. src .. ' ' .. skillType .. ' skill to level ' .. finalLevel)
    else
        TriggerClientEvent('QBCore:Notify', src, 'Failed to set skill level', 'error')
    end
end

-- Testing command to set crafting skill level
RegisterCommand('setskill', function(source, args)
    handleSetSkillCommand(source, args)
end, false)

-- Backward-compatible alias
RegisterCommand('setskills', function(source, args)
    handleSetSkillCommand(source, args)
end, false)

-- Command to check current skill levels
RegisterCommand('checkskills', function(source, args)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local orderedSkills = {
        "mining",
        "gathering",
        "drug_manufacturing",
        "metalworking",
        "agriculture",
        "processing",
        "crafting"
    }
    local msg = "Your Skills:\n"

    for _, skillType in ipairs(orderedSkills) do
        if Config.CraftingSkills[skillType] then
            local skillData = getPlayerSkillData(src, skillType)
            local level = tonumber(skillData and skillData.level) or 1
            local currentXP = tonumber(skillData and skillData.xp) or 0
            local skillName = (Config.CraftingSkills[skillType] and Config.CraftingSkills[skillType].name) or skillType

            if level >= 100 then
                msg = msg .. skillName .. ": Level " .. level .. " (MAX)\n"
            else
                local xpToNext = math.max(1, level * 100)
                msg = msg .. skillName .. ": Level " .. level .. " (" .. currentXP .. "/" .. xpToNext .. " XP)\n"
            end
        end
    end

    TriggerClientEvent('QBCore:Notify', src, msg, 'primary')
end, false)

RegisterCommand('hhspawnrandweed', function(source, args)
    local src = tonumber(source) or 0
    local target = src
    local amountIndex = 1

    if src == 0 then
        target = tonumber(args[1]) or 0
        amountIndex = 2
    end

    if target <= 0 then
        if src == 0 then
            print("^1[Hallowed Hills Server]^7 Usage: hhspawnrandweed <playerId> [amount] [processed|harvest]")
        else
            TriggerClientEvent('QBCore:Notify', src, 'Usage: /hhspawnrandweed [amount] [processed|harvest]', 'error')
        end
        return
    end

    local Player = QBCore.Functions.GetPlayer(target)
    if not Player then
        if src == 0 then
            print("^1[Hallowed Hills Server]^7 Target player is not online.")
        else
            TriggerClientEvent('QBCore:Notify', src, 'Player not found.', 'error')
        end
        return
    end

    if not itemExists("marijuana") then
        TriggerClientEvent('QBCore:Notify', target, 'Item not configured: marijuana', 'error')
        return
    end

    local mode = "processed"
    local firstArg = tostring(args[amountIndex] or "")
    local firstAsNumber = tonumber(firstArg)
    if firstAsNumber == nil and firstArg ~= "" then
        local lowered = firstArg:lower()
        if lowered == "harvest" or lowered == "raw" or lowered == "input" then
            mode = "harvest"
        elseif lowered == "processed" or lowered == "output" then
            mode = "processed"
        end
    end

    local amount = math.max(1, math.floor(firstAsNumber or 1))
    local modeIndex = amountIndex + 1
    if firstAsNumber == nil then
        modeIndex = amountIndex
    end
    local modeArg = tostring(args[modeIndex] or "")
    if modeArg ~= "" then
        local lowered = modeArg:lower()
        if lowered == "harvest" or lowered == "raw" or lowered == "input" then
            mode = "harvest"
        elseif lowered == "processed" or lowered == "output" then
            mode = "processed"
        end
    end

    if amount > 500 then amount = 500 end

    local spawnItem = "marijuana"
    local randomStrain = "weed_ogkush"
    local harvestItem = "weed_ogkush_strain"
    local randomQuality = math.random(1, 100)
    local randomUnitOz = math.random(40, 200) / 100.0 -- 0.40 - 2.00 oz per unit

    if mode == "harvest" then
        local harvestPool = (Config and Config.DrugItems and Config.DrugItems.HarvestWeedStrains) or {}
        if type(harvestPool) ~= "table" or #harvestPool == 0 then
            harvestPool = { "weed_ogkush_strain" }
        end
        harvestItem = tostring(harvestPool[math.random(#harvestPool)] or "weed_ogkush_strain")
        randomStrain = harvestItem:gsub("_strain$", "")
        if randomStrain == "" then
            randomStrain = "weed_ogkush"
        end
        if itemExists(harvestItem) then
            spawnItem = harvestItem
        elseif itemExists("cannabis0") then
            spawnItem = "cannabis0"
            harvestItem = "cannabis0"
        else
            TriggerClientEvent('QBCore:Notify', target, 'No harvest weed item configured (expected *_strain or cannabis0).', 'error')
            if src == 0 then
                print("^1[Hallowed Hills Server]^7 No harvest weed item configured (expected *_strain or cannabis0).")
            end
            return
        end
    else
        local pool = (Config and Config.DrugItems and (Config.DrugItems.ProcessedWeedStrains or Config.DrugItems.WeedMixPool)) or {}
        if type(pool) ~= "table" or #pool == 0 then
            pool = { "weed_ogkush" }
        end
        local randomPoolEntry = pool[math.random(#pool)]
        randomStrain = resolveStrainKeyFromInfo(randomPoolEntry, {})
        if randomStrain == "" then
            randomStrain = "weed_ogkush"
        end
        local mappedHarvest = (Config and Config.DrugItems and Config.DrugItems.ProcessedToHarvest and Config.DrugItems.ProcessedToHarvest[randomStrain]) or (randomStrain .. "_strain")
        if tostring(mappedHarvest or "") ~= "" then
            harvestItem = tostring(mappedHarvest)
        end
    end

    local itemInfo = {
        quality = randomQuality,
        hh_quality = randomQuality,
        strain = randomStrain,
        strain_key = randomStrain,
        source_strain = randomStrain,
        harvest_strain = harvestItem,
        processed = (mode ~= "harvest"),
        unit_oz = randomUnitOz,
        ounces = randomUnitOz * amount,
        weight_per_ounce = tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000,
        hh_spawn_test = true
    }

    local ok = addItem(Player, spawnItem, amount, target, itemInfo)
    if not ok then
        TriggerClientEvent('QBCore:Notify', target, ('Could not add %s (inventory full/overweight).'):format(tostring(spawnItem)), 'error')
        if src > 0 and src ~= target then
            TriggerClientEvent('QBCore:Notify', src, 'Target inventory is full/overweight.', 'error')
        elseif src == 0 then
            print(("[Hallowed Hills Server] Could not add %s: target inventory full/overweight."):format(tostring(spawnItem)))
        end
        return
    end

    TriggerClientEvent('QBCore:Notify', target, ("Spawned %dx %s (%s) | strain=%s | quality=%d%% | unit_oz=%.2f"):format(
        amount, tostring(spawnItem), tostring(mode), tostring(randomStrain), randomQuality, randomUnitOz
    ), 'success')

    if src > 0 and src ~= target then
        TriggerClientEvent('QBCore:Notify', src, ("Spawned %dx random %s weed for ID %d"):format(amount, tostring(mode), target), 'success')
    elseif src == 0 then
        print(("[Hallowed Hills Server] Spawned %dx random %s weed for ID %d (item=%s strain=%s quality=%d unit_oz=%.2f)"):format(
            amount, tostring(mode), target, tostring(spawnItem), tostring(randomStrain), randomQuality, randomUnitOz
        ))
    end
end, false)

-- Public processing interior instance testing
DefaultProcessInstanceBuckets = {
    heroin = 9301,
    heroine_brick = 9301,
    lsd = 9303,
    moonshine = 9304,
    blooddiamond = 9340,
    cocaine = 9306,
    coke_brick = 9306,
    marijuana = 9308,
    weed_mix = 9308,
    weed_brick = 9308,
    weed_joint = 9308,
    oil = 9341,
    gas = 9341,
    diamond = 9340,
    coal = 9341,
    metal = 9342,
    nplate = 9342,
    iron = 9342,
    rubber = 9342,
    earth = 9342,
    steel = 9342,
    cloth = 9322,
    ruby = 9340,
    uranium = 9324,
    meth = 9325,
    meth_brick = 9325,
    crack = 9327,
    crack_brick = 9327,
    xtc = 9303,
    fentanyl = 9331,
    fentanyl_brick = 9331
}

function getProcessInstanceBucket(processType)
    local key = tostring(processType or ""):lower()
    if key == "" then return nil end

    local cfg = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types[key]

    if cfg and cfg.bucket then
        local configuredBucket = tonumber(cfg.bucket)
        if configuredBucket and configuredBucket > 0 then
            return math.floor(configuredBucket)
        end
    end

    return DefaultProcessInstanceBuckets[key]
end

function getProcessTypeLabel(processType)
    local key = tostring(processType or ""):lower()
    local cfg = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types[key]

    if cfg and cfg.label and tostring(cfg.label) ~= "" then
        return tostring(cfg.label)
    end
    return key
end

function collectProcessInteriorPoints(interiorData)
    local points = {}
    if type(interiorData) ~= "table" then
        return points
    end

    local function pushPoint(raw)
        local point = normalizeZoneCoords(raw)
        if point then
            points[#points + 1] = point
        end
    end

    pushPoint(interiorData.inside)
    pushPoint(interiorData.insideExit)
    if type(interiorData.insideExits) == "table" then
        for _, value in ipairs(interiorData.insideExits) do
            pushPoint(value)
        end
    end

    return points
end

function collectPrivateShellInteriorPoints()
    local points = {}
    local cfg = Config and Config.PrivateOwnedShells or nil
    if type(cfg) ~= "table" then
        return points
    end

    local function pushPoint(raw)
        local point = normalizeZoneCoords(raw)
        if point then
            points[#points + 1] = point
        end
    end

    pushPoint(cfg.ShellSpawn)
    pushPoint(cfg.ShellExit)
    pushPoint(cfg.ManagementPoint)
    pushPoint(cfg.IllegalPortal)
    pushPoint(cfg.StorageCoords)
    return points
end

function isPlayerNearAnyInteriorPoint(src, points, radius)
    if type(points) ~= "table" or #points == 0 then
        return false
    end
    local ped = GetPlayerPed(src)
    if not ped or not DoesEntityExist(ped) then
        return false
    end
    local coords = GetEntityCoords(ped)
    local maxDist = tonumber(radius) or 30.0
    for _, point in ipairs(points) do
        if #(coords - point) <= maxDist then
            return true
        end
    end
    return false
end

function getPrivateShellRecoveryEntry()
    local cfg = Config and Config.PrivateOwnedShells or nil
    local entries = cfg and cfg.EntryPoints or nil
    if type(entries) == "table" and #entries > 0 and entries[1] and entries[1].coords then
        return entries[1].coords
    end
    return nil
end

RegisterNetEvent('hh:server:recoverFromInterior', function(scope, processType)
    local src = source
    activeProcessingInteriorBySource[src] = nil
    local scopeKey = tostring(scope or ""):lower()
    local processKey = tostring(processType or ""):lower()

    local targetCoords = nil
    local allowed = false

    if scopeKey == "process" and processKey ~= "" then
        local interiorData = Config
            and Config.ProcessInteriorTesting
            and Config.ProcessInteriorTesting.Types
            and Config.ProcessInteriorTesting.Types[processKey]
        if type(interiorData) == "table" and interiorData.entry then
            local points = collectProcessInteriorPoints(interiorData)
            if isPlayerNearAnyInteriorPoint(src, points, 35.0) then
                targetCoords = interiorData.entry
                allowed = true
            end
        end
    elseif scopeKey == "private" then
        local points = collectPrivateShellInteriorPoints()
        if isPlayerNearAnyInteriorPoint(src, points, 35.0) then
            targetCoords = getPrivateShellRecoveryEntry()
            allowed = targetCoords ~= nil
        end
    end

    local targetPoint = normalizeZoneCoords(targetCoords)
    if not allowed or not targetPoint then
        return
    end

    if scopeKey == "process" then
        pcall(function()
            exports['hh_private_shells']:ClearInteriorStateForRestart(src)
        end)
    end

    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketState(src)
    TriggerClientEvent('hh_processing:client:teleportToCoords', src, targetCoords, "Server restarted while you were in an interior. You were returned outside.")
end)

RegisterNetEvent('hh:processInstanceSet', function(processType)
    local src = source
    local key = tostring(processType or ""):lower()
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(key) then return end
    local bucket = getProcessInstanceBucket(key)
    if not bucket then
        TriggerClientEvent('QBCore:Notify', src, ("No instance bucket for process type: %s"):format(key), 'error')
        return
    end

    SetPlayerRoutingBucket(src, bucket)
    syncProcessBucketState(src)
    TriggerClientEvent('QBCore:Notify', src, ("Instance set: %s (bucket %d)"):format(getProcessTypeLabel(key), bucket), 'success')
end)

RegisterNetEvent('hh:processInstanceReset', function()
    local src = source
    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketState(src)
    TriggerClientEvent('QBCore:Notify', src, 'Returned to public world instance', 'primary')
end)

-- Server handlers for processing_interiors.lua enter/exit events
RegisterNetEvent('hh_processing:server:enterInterior', function(processType)
    local src = source
    local key = tostring(processType or ""):lower()
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(key) then return end
    
    local interiorData = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types[key]
    
    if not interiorData then
        TriggerClientEvent('QBCore:Notify', src, ("Invalid processing facility: %s"):format(tostring(processType)), 'error')
        return
    end
    
    local targetBucket = getProcessInstanceBucket(key)
    local instanceType = "public"

    local privateOk, privateBucket = pcall(function()
        return exports['hh_private_shells']:GetPrivateProcessBucket(src, key)
    end)
    if privateOk then
        local resolved = tonumber(privateBucket)
        if resolved and resolved > 0 then
            targetBucket = math.floor(resolved)
            instanceType = "private"
        end
    end

    if targetBucket then
        SetPlayerRoutingBucket(src, targetBucket)
        syncProcessBucketState(src)
    end
    
    activeProcessingInteriorBySource[src] = {
        processType = key,
        entry = interiorData.entry,
        bucket = tonumber(targetBucket) or (tonumber(GetPlayerRoutingBucket(src)) or 0)
    }

    -- Trigger client teleport after bucket assignment
    TriggerClientEvent('hh_processing:client:teleportToInterior', src, {
        processType = key,
        bucket = tonumber(targetBucket) or (tonumber(GetPlayerRoutingBucket(src)) or 0),
        instanceType = instanceType,
        location = getProcessTypeLabel(key)
    })
end)

-- HH v14: always-available weed lab recovery exit. V13 relied on the client
-- hhProcessBucket statebag to reveal its bucket-0 marker; when that statebag
-- remained stale, the marker stayed hidden. This route is position-validated
-- on the server and works from bucket 0, the normal lab bucket, or a stale
-- instance bucket. A private-shell return is preserved when one exists.
RegisterNetEvent('hh_processing:server:safeWeedLabExit', function()
    local src = source
    activeProcessingInteriorBySource[src] = nil
    local interiorData = Config
        and Config.ProcessInteriorTesting
        and Config.ProcessInteriorTesting.Types
        and Config.ProcessInteriorTesting.Types.marijuana

    if type(interiorData) ~= 'table' or not interiorData.entry then
        TriggerClientEvent('QBCore:Notify', src, 'Weed lab recovery exit is not configured.', 'error')
        return
    end

    local points = collectProcessInteriorPoints(interiorData)
    if not isPlayerNearAnyInteriorPoint(src, points, 15.0) then
        TriggerClientEvent('QBCore:Notify', src, 'You must be at the weed lab exit to use this door.', 'error')
        return
    end

    local shellReturn = nil
    local ok, result = pcall(function()
        return exports['hh_private_shells']:ConsumeIllegalShellReturn(src, 'marijuana')
    end)
    if ok and type(result) == 'table' then
        shellReturn = result
    end

    if not shellReturn then
        local fallbackOk, fallbackResult = pcall(function()
            return exports['hh_private_shells']:GetActiveShellIllegalReturn(src)
        end)
        if fallbackOk and type(fallbackResult) == 'table' then
            shellReturn = fallbackResult
        end
    end

    if shellReturn and shellReturn.coords then
        SetPlayerRoutingBucket(src, tonumber(shellReturn.bucket) or 0)
        syncProcessBucketState(src)
        TriggerClientEvent('hh_processing:client:teleportToCoords', src, shellReturn.coords, 'Exited weed lab. Returned to your private shell.')
        print(('^3[Hallowed Hills Weed Lab]^7 Recovery exit used by player %s to private shell'):format(tostring(src)))
        return
    end

    local fromBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketState(src)
    TriggerClientEvent('hh_processing:client:teleportToCoords', src, interiorData.entry, 'Exited weed lab. You were returned outside.')
    print(('^3[Hallowed Hills Weed Lab]^7 Recovery exit used by player %s from bucket %d'):format(tostring(src), fromBucket))
end)

-- Retain the v13 event name for a client that was not fully reloaded yet.
RegisterNetEvent('hh_processing:server:emergencyWeedLabExit', function()
    local src = source
    TriggerClientEvent('QBCore:Notify', src, 'Weed lab exit updated. Please reconnect if the marker is missing.', 'primary')
end)

RegisterNetEvent('hh_processing:server:exitInterior', function(processType, exitIndex)
    local src = source
    activeProcessingInteriorBySource[src] = nil
    local key = tostring(processType or ""):lower()
    if HHIsAllowedProcessingType and not HHIsAllowedProcessingType(key) then return end

    local shellReturn = nil
    local ok, result = pcall(function()
        return exports['hh_private_shells']:ConsumeIllegalShellReturn(src, key)
    end)
    if ok and type(result) == "table" then
        shellReturn = result
    end

    if not shellReturn then
        local fallbackOk, fallbackResult = pcall(function()
            return exports['hh_private_shells']:GetActiveShellIllegalReturn(src)
        end)
        if fallbackOk and type(fallbackResult) == "table" then
            shellReturn = fallbackResult
        end
    end

    if shellReturn and shellReturn.coords then
        SetPlayerRoutingBucket(src, tonumber(shellReturn.bucket) or 0)
        syncProcessBucketState(src)
        TriggerClientEvent('hh_processing:client:teleportToCoords', src, shellReturn.coords, "Returned to your private shell.")
        return
    end

    -- Reset routing bucket
    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketState(src)

    -- Trigger client teleport after bucket reset
    TriggerClientEvent('hh_processing:client:teleportToExit', src, key, exitIndex or 1)
end)
