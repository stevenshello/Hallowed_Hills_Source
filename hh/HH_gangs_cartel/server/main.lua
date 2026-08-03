-- Hotfix 2 (kick/kickMemberByCitizenId fix) applied 2025-09-07 21:29:45
-- HD Gangs Cartel (QB)  Hotfix 1 applied 2025-09-07 21:21:49.
-- NOTE: Any NUI callbacks must live in client/*.lua (RegisterNUICallback client-side only).
local QBCore = exports['qb-core']:GetCoreObject()

-- GangDB is loaded before us in fxmanifest.lua, so it's already available
print('^2[Gangs]^7 Initializing gang system...')

local function debugPrint(...)
    if not Config.Debug then
        return
    end
    local args = {...}
    local str = '^3[Gangs Debug]^7 '
    for i = 1, #args do
        local arg = args[i]
        if type(arg) == 'table' then
            str = str .. json.encode(arg) .. ' '
        else
            str = str .. tostring(arg) .. ' '
        end
    end
    print(str)
end

local function toLowerString(value)
    return string.lower(tostring(value or ''))
end

local function getTruckStaticId(truckType)
    if not truckType then
        return ''
    end
    local staticId = truckType.staticId or truckType.id or truckType.model
    return tostring(staticId or '')
end

local function matchesTruckTypeKey(truckType, key)
    if not truckType then
        return false
    end
    local wanted = string.lower(tostring(key or ''))
    if wanted == '' then
        return false
    end
    local staticId = string.lower(getTruckStaticId(truckType))
    local id = string.lower(tostring(truckType.id or ''))
    local model = string.lower(tostring(truckType.model or ''))
    return (staticId ~= '' and wanted == staticId)
        or (id ~= '' and wanted == id)
        or (model ~= '' and wanted == model)
end

local function isPoliceJob(jobName)
    local target = toLowerString(jobName)
    if target == '' then
        return false
    end

    for _, allowed in ipairs(Config.PoliceJobs or {}) do
        if target == toLowerString(allowed) then
            return true
        end
    end

    return false
end

local function getPoliceOwnerKey(jobName)
    return ('leo:%s'):format(toLowerString(jobName))
end

local function isLeoOwnerKey(ownerKey)
    local key = tostring(ownerKey or '')
    if key == 'police' then
        return true
    end
    return key:sub(1, 4) == 'leo:'
end

local function getZoneConfig(zoneId)
    for _, zone in ipairs(Config.Zones or {}) do
        if tostring(zone.id) == tostring(zoneId) then
            return zone
        end
    end
    return nil
end

local function getFactionContext(src)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then
        return nil, 'no_player'
    end

    local jobName = toLowerString(player.PlayerData and player.PlayerData.job and player.PlayerData.job.name)
    local onDuty = player.PlayerData and player.PlayerData.job and player.PlayerData.job.onduty == true

    -- LEO context only while on duty.
    -- Off-duty police/gtf can still participate as their gang.
    if isPoliceJob(jobName) and onDuty then
        return {
            kind = 'leo',
            ownerKey = getPoliceOwnerKey(jobName),
            displayName = (Config.PoliceJobLabels and Config.PoliceJobLabels[jobName]) or jobName,
            jobName = jobName,
            player = player
        }, nil
    end

    local gangData = GangDB and GangDB:getSelfGang(src) or nil
    if gangData and gangData.id then
        return {
            kind = 'gang',
            ownerKey = tostring(gangData.id),
            displayName = gangData.label or ('Gang #' .. tostring(gangData.id)),
            gangData = gangData,
            player = player
        }, nil
    end

    return nil, 'no_faction'
end

local function isPlayerArmed(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return false
    end

    local weapon = GetSelectedPedWeapon(ped)
    if not weapon or weapon == 0 then
        return false
    end

    return weapon ~= GetHashKey('WEAPON_UNARMED')
end

local function notifyAllPlayers(message, ntype)
    local msg = tostring(message or '')
    if msg == '' then
        return
    end
    TriggerClientEvent('QBCore:Notify', -1, msg, ntype or 'info')
    TriggerClientEvent('gc:announceHint', -1, msg)
end

local function getCharacterNameFromPlayer(player)
    if not (player and player.PlayerData) then
        return nil
    end

    local charinfo = player.PlayerData.charinfo or {}
    local fullName = (tostring(charinfo.firstname or '') .. ' ' .. tostring(charinfo.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    if fullName ~= '' then
        return fullName
    end

    return GetPlayerName(player.PlayerData.source)
end

local function getCharacterNameBySource(src)
    local player = QBCore.Functions.GetPlayer(src)
    return getCharacterNameFromPlayer(player) or GetPlayerName(src)
end

local function findOnlinePlayerByName(query)
    local wanted = tostring(query or ''):lower():gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
    if wanted == '' then
        return nil
    end

    local bestSource = nil
    local bestScore = math.huge

    for _, pid in ipairs(GetPlayers()) do
        local sourceId = tonumber(pid)
        local player = QBCore.Functions.GetPlayer(sourceId)
        if player and player.PlayerData then
            local candidates = {}
            local charName = getCharacterNameFromPlayer(player)
            if charName and charName ~= '' then
                candidates[#candidates + 1] = tostring(charName)
            end
            candidates[#candidates + 1] = tostring(GetPlayerName(sourceId) or '')

            local charinfo = player.PlayerData.charinfo or {}
            if charinfo.firstname then candidates[#candidates + 1] = tostring(charinfo.firstname) end
            if charinfo.lastname then candidates[#candidates + 1] = tostring(charinfo.lastname) end

            for _, candidate in ipairs(candidates) do
                local normalized = candidate:lower():gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
                if normalized == wanted then
                    return sourceId
                end
                local startPos = normalized:find(wanted, 1, true)
                if startPos then
                    local score = (#normalized - #wanted) + startPos
                    if score < bestScore then
                        bestScore = score
                        bestSource = sourceId
                    end
                end
            end
        end
    end

    return bestSource
end

local randomSeeded = false

local function ensureRandomSeed(force)
    if randomSeeded and not force then
        return
    end

    local nowSec = tonumber(os.time()) or 0
    local cpuMicros = math.floor((tonumber(os.clock()) or 0) * 1000000)
    local gameMs = 0
    if GetGameTimer then
        gameMs = tonumber(GetGameTimer()) or 0
    end
    local addrNoise = tonumber(tostring({}):match('0x(%x+)') or '0', 16) or 0

    local seedA = (nowSec + cpuMicros + gameMs + (addrNoise % 2147483629)) % 2147483646
    local seedB = (math.floor(nowSec / 2) + cpuMicros + (addrNoise % 2147483587)) % 2147483646
    if seedA <= 0 then seedA = 1 end
    if seedB <= 0 then seedB = 1 end

    math.randomseed(seedA, seedB)
    for _ = 1, 6 do
        math.random()
    end

    randomSeeded = true
    if Config.Debug then
        debugPrint('Random seed initialized:', seedA, seedB, 'nowSec:', nowSec, 'gameMs:', gameMs)
    end
end

-- Global (automatic) truck missions: only one active at once.
local globalTruckMissions = {}
local globalTruckMissionsByType = {}
local globalTruckMissionsBySpawn = {}
local pendingGlobalTruckSpawns = {}
local pendingGlobalTruckSpawnsByIndex = {}
local pendingGlobalTruckTypes = {}
local nextGlobalTruckSpawnAtByType = {}
local globalTruckRespawnQueue = {}
local nextGlobalTruckSchedulerAt = 0
local lastSpawnIndexByType = {}
local spawnedAutoTruckPlayers = {}
local autoTruckPresenceStartedAt = 0

-- Test truck tracking for /gangspawntruck (multi-truck spawns).
local pendingTestTruckSpawns = {}
local pendingTestTruckSpawnsByIndex = {}
local activeTestTrucks = {}
local activeTestTrucksByType = {}
local activeTestTrucksBySpawn = {}

local function registerActiveTestTruck(typeId, zoneId, spawnIndex, netId, label)
    if not netId then
        return
    end
    local info = {
        typeId = tostring(typeId or ''),
        zoneId = tostring(zoneId or ''),
        spawnIndex = tonumber(spawnIndex) or 0,
        label = tostring(label or 'Truck')
    }
    activeTestTrucks[netId] = info
    if info.typeId ~= '' then
        activeTestTrucksByType[info.typeId] = netId
    end
    if info.spawnIndex > 0 then
        activeTestTrucksBySpawn[info.spawnIndex] = netId
    end
    if info.spawnIndex > 0 and pendingTestTruckSpawnsByIndex[info.spawnIndex] == zoneId then
        pendingTestTruckSpawnsByIndex[info.spawnIndex] = nil
    end
end

local function clearActiveTestTruck(netId)
    if not netId then
        return
    end
    local info = activeTestTrucks[netId]
    if not info then
        return
    end
    activeTestTrucks[netId] = nil
    if info.typeId ~= '' and activeTestTrucksByType[info.typeId] == netId then
        activeTestTrucksByType[info.typeId] = nil
    end
    if info.spawnIndex > 0 and activeTestTrucksBySpawn[info.spawnIndex] == netId then
        activeTestTrucksBySpawn[info.spawnIndex] = nil
    end
end

local function cleanupStaleTestTruck(netId, zoneId)
    clearActiveTestTruck(netId)
    if Zones and Zones.onTruckSpawned and zoneId then
        Zones:onTruckSpawned(zoneId, nil)
    end
end

-- Authoritative unload sessions keyed by player source + zone.
-- This avoids client/server race conditions where zone unload state may clear before callback arrives.
local unloadSessions = {}
local activeDrugZoneMissions = {}
local drugZoneMissionCooldowns = {}

local function setUnloadSession(src, zoneId, durationSec)
    local sourceId = tonumber(src)
    if not sourceId or sourceId <= 0 then
        return
    end

    local key = tostring(zoneId or '')
    if key == '' then
        return
    end

    unloadSessions[sourceId] = unloadSessions[sourceId] or {}
    unloadSessions[sourceId][key] = {
        endsAt = os.time() + math.max(1, tonumber(durationSec) or tonumber(Config.UnloadTimer) or 1)
    }
end

local function getUnloadSession(src, zoneId)
    local sourceId = tonumber(src)
    local key = tostring(zoneId or '')
    if not sourceId or sourceId <= 0 or key == '' then
        return nil
    end

    local playerSessions = unloadSessions[sourceId]
    if not playerSessions then
        return nil
    end

    return playerSessions[key]
end

local function clearUnloadSession(src, zoneId)
    local sourceId = tonumber(src)
    local key = tostring(zoneId or '')
    if not sourceId or sourceId <= 0 or key == '' then
        return
    end

    local playerSessions = unloadSessions[sourceId]
    if not playerSessions then
        return
    end

    playerSessions[key] = nil
    if next(playerSessions) == nil then
        unloadSessions[sourceId] = nil
    end
end

local function clearUnloadSessionsForSource(src)
    local sourceId = tonumber(src)
    if not sourceId or sourceId <= 0 then
        return
    end
    unloadSessions[sourceId] = nil
end

local function getDrugMissionConfig()
    local campaignCfg = Config.CartelCampaign or {}
    return campaignCfg.DrugMissions or {}
end

local function getDrugMissionZoneId()
    local missionCfg = getDrugMissionConfig()
    local campaignCfg = Config.CartelCampaign or {}
    return tostring(missionCfg.ZoneId or campaignCfg.DefaultZoneId or 'drug_yard')
end

local function isPlayerInZone(src, zoneId)
    local zoneCfg = getZoneConfig(zoneId)
    if not zoneCfg or not zoneCfg.center then
        return false
    end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return false
    end

    local coords = GetEntityCoords(ped)
    if not coords then
        return false
    end

    return #(coords - zoneCfg.center) <= (tonumber(zoneCfg.radius) or 0.0)
end

local function vectorFromConfig(value)
    if not value then
        return nil
    end

    if type(value) == 'vector3' then
        return value
    end

    if type(value) == 'vector4' then
        return vector3(value.x, value.y, value.z)
    end

    if type(value) == 'table' and value.x and value.y and value.z then
        return vector3(tonumber(value.x) or 0.0, tonumber(value.y) or 0.0, tonumber(value.z) or 0.0)
    end

    return nil
end

local function headingFromConfig(value, fallback)
    if type(value) == 'vector4' then
        return tonumber(value.w) or tonumber(fallback) or 0.0
    end

    if type(value) == 'table' then
        return tonumber(value.w or value.heading or value.h) or tonumber(fallback) or 0.0
    end

    return tonumber(fallback) or 0.0
end

local function getRandomDrugMissionDefinition()
    local missionCfg = getDrugMissionConfig()
    local missionTypes = missionCfg.Types or {}
    if #missionTypes > 0 then
        local selected = missionTypes[math.random(1, #missionTypes)]
        if selected and type(selected) == 'table' then
            return selected
        end
    end
    return { id = 'default_gather', kind = 'gather', label = 'Run cartel drug operation' }
end

local function getDrugMissionReturnCoords(zoneId)
    local zoneCfg = getZoneConfig(zoneId)
    return zoneCfg and (zoneCfg.flagPos or zoneCfg.center) or nil
end

local function cleanupDrugMissionVehicle(session)
    local netId = tonumber(session and session.vehicleNetId)
    if not netId then
        return
    end

    TriggerClientEvent('gc:removeDrugMissionVehicle', -1, netId)

    local entity = NetworkGetEntityFromNetworkId(netId)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        DeleteEntity(entity)
    end
end

local function clearDrugZoneMission(src, zoneId)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then
        return
    end

    local session = activeDrugZoneMissions[sourceId]
    if not session then
        return
    end

    if zoneId and tostring(session.zoneId or '') ~= tostring(zoneId or '') then
        return
    end

    cleanupDrugMissionVehicle(session)
    activeDrugZoneMissions[sourceId] = nil
end

local function getDrugZoneMissionSession(src, zoneId)
    local sourceId = tonumber(src) or 0
    local wantedZone = tostring(zoneId or '')
    local session = activeDrugZoneMissions[sourceId]
    if session and (wantedZone == '' or tostring(session.zoneId or '') == wantedZone) then
        return session, sourceId
    end

    local context = getFactionContext(src)
    local gangId = context and context.gangData and tostring(context.gangData.id or '') or ''
    if gangId == '' then
        return nil, sourceId
    end

    for ownerSrc, activeSession in pairs(activeDrugZoneMissions) do
        if tostring(activeSession.gangId or '') == gangId and (wantedZone == '' or tostring(activeSession.zoneId or '') == wantedZone) then
            return activeSession, ownerSrc
        end
    end

    return nil, sourceId
end

local function clearGlobalTruckMissionState()
    globalTruckMissions = {}
    globalTruckMissionsByType = {}
    globalTruckMissionsBySpawn = {}
    pendingGlobalTruckSpawns = {}
    pendingGlobalTruckSpawnsByIndex = {}
    pendingGlobalTruckTypes = {}
    nextGlobalTruckSpawnAtByType = {}
    globalTruckRespawnQueue = {}
    nextGlobalTruckSchedulerAt = 0
end

local function getAutoTruckStartupDelaySeconds()
    local delay = tonumber((Config.GlobalTruckMissions or {}).SpawnOnRestartDelaySec) or 60
    return math.max(0, math.floor(delay))
end

local function getConfiguredTruckTypes()
    return ((Config.GlobalTruckMissions or {}).TruckTypes) or {}
end

local function getGlobalTruckCapacity()
    local truckTypes = getConfiguredTruckTypes()
    local configuredMax = tonumber((Config.GlobalTruckMissions or {}).MaxActiveTrucks) or 0
    if configuredMax < #truckTypes then
        configuredMax = #truckTypes
    end
    if configuredMax <= 0 then
        configuredMax = #truckTypes
    end
    return configuredMax
end

local function getGlobalTruckTypeDefinition(typeId)
    local wanted = tostring(typeId or '')
    if wanted == '' then
        return nil
    end

    for _, truckType in ipairs(getConfiguredTruckTypes()) do
        if getTruckStaticId(truckType) == wanted then
            return truckType
        end
    end

    return nil
end

local function isTruckTypeQueued(typeId)
    local wanted = tostring(typeId or '')
    if wanted == '' then
        return false
    end

    for _, queuedTypeId in ipairs(globalTruckRespawnQueue) do
        if tostring(queuedTypeId) == wanted then
            return true
        end
    end

    return false
end

local function enqueueGlobalTruckType(typeId)
    local wanted = tostring(typeId or '')
    if wanted == '' then
        return false
    end
    if not getGlobalTruckTypeDefinition(wanted) then
        return false
    end
    if globalTruckMissionsByType[wanted] or pendingGlobalTruckTypes[wanted] or isTruckTypeQueued(wanted) then
        return false
    end

    globalTruckRespawnQueue[#globalTruckRespawnQueue + 1] = wanted
    return true
end

local function removeQueuedGlobalTruckType(typeId)
    local wanted = tostring(typeId or '')
    if wanted == '' then
        return
    end

    for idx = #globalTruckRespawnQueue, 1, -1 do
        if tostring(globalTruckRespawnQueue[idx]) == wanted then
            table.remove(globalTruckRespawnQueue, idx)
        end
    end
end

local function primeGlobalTruckQueue()
    local typeIds = {}
    globalTruckRespawnQueue = {}

    for _, truckType in ipairs(getConfiguredTruckTypes()) do
        local typeId = getTruckStaticId(truckType)
        if typeId ~= '' then
            typeIds[#typeIds + 1] = typeId
        end
    end

    for idx = #typeIds, 2, -1 do
        local swapIndex = math.random(1, idx)
        typeIds[idx], typeIds[swapIndex] = typeIds[swapIndex], typeIds[idx]
    end

    for _, typeId in ipairs(typeIds) do
        enqueueGlobalTruckType(typeId)
    end
end

local function scheduleNextGlobalTruckSpawn(delaySeconds)
    local intervalMinutes = tonumber((Config.GlobalTruckMissions or {}).SpawnIntervalMinutes) or 60
    local minIntervalMinutes = (1 / 60)
    if intervalMinutes < minIntervalMinutes then
        intervalMinutes = minIntervalMinutes
    end
    local defaultDelay = math.max(1, math.floor(intervalMinutes * 60))
    local delay = math.max(1, tonumber(delaySeconds) or defaultDelay)
    nextGlobalTruckSchedulerAt = os.time() + delay
end

local function getGlobalTruckRespawnDelaySeconds()
    local intervalMinutes = tonumber((Config.GlobalTruckMissions or {}).SpawnIntervalMinutes) or 60
    local minIntervalMinutes = (1 / 60)
    if intervalMinutes < minIntervalMinutes then
        intervalMinutes = minIntervalMinutes
    end
    return math.max(1, math.floor(intervalMinutes * 60))
end

local function isGlobalTruckTypeOnCooldown(typeId)
    local key = tostring(typeId or '')
    if key == '' then
        return false, 0
    end

    local nextSpawnAt = tonumber(nextGlobalTruckSpawnAtByType[key]) or 0
    if nextSpawnAt > os.time() then
        return true, nextSpawnAt
    end

    return false, nextSpawnAt
end

local function setNextGlobalTruckSpawnAt(typeId, delaySeconds)
    local key = tostring(typeId or '')
    if key == '' then
        return
    end

    local delay = math.max(1, tonumber(delaySeconds) or getGlobalTruckRespawnDelaySeconds())
    nextGlobalTruckSpawnAtByType[key] = os.time() + delay
end

local function countActiveGlobalTrucks()
    local count = 0
    for _, _ in pairs(globalTruckMissions) do
        count = count + 1
    end
    return count
end

local function isNetworkVehicleMissingOrDestroyed(netId)
    local numericNetId = tonumber(netId)
    if not numericNetId or numericNetId <= 0 then
        return true, false
    end

    local entity = NetworkGetEntityFromNetworkId(numericNetId)
    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return true, false
    end

    local okDead, isDead = pcall(IsEntityDead, entity)
    if okDead and isDead then
        return false, true
    end

    local okHealth, health = pcall(GetEntityHealth, entity)
    if okHealth and tonumber(health) and tonumber(health) <= 0 then
        return false, true
    end

    return false, false
end

local function registerActiveGlobalTruck(info)
    if not info or not info.zoneId or not info.netId then
        return
    end
    local zoneId = tostring(info.zoneId)
    globalTruckMissions[zoneId] = info
    if info.typeId and info.typeId ~= '' then
        globalTruckMissionsByType[info.typeId] = zoneId
        pendingGlobalTruckTypes[info.typeId] = nil
        nextGlobalTruckSpawnAtByType[info.typeId] = nil
        removeQueuedGlobalTruckType(info.typeId)
    end
    if info.spawnIndex and info.spawnIndex > 0 then
        globalTruckMissionsBySpawn[info.spawnIndex] = zoneId
        if pendingGlobalTruckSpawnsByIndex[info.spawnIndex] == zoneId then
            pendingGlobalTruckSpawnsByIndex[info.spawnIndex] = nil
        end
    end
end

local function clearActiveGlobalTruck(zoneId, startCooldown)
    if not zoneId then
        return
    end
    local key = tostring(zoneId)
    local info = globalTruckMissions[key]
    if not info then
        return
    end
    globalTruckMissions[key] = nil
    if info.typeId and globalTruckMissionsByType[info.typeId] == key then
        globalTruckMissionsByType[info.typeId] = nil
    end
    if info.spawnIndex and globalTruckMissionsBySpawn[info.spawnIndex] == key then
        globalTruckMissionsBySpawn[info.spawnIndex] = nil
    end
    if startCooldown and info.typeId and info.typeId ~= '' then
        setNextGlobalTruckSpawnAt(info.typeId)
        enqueueGlobalTruckType(info.typeId)
        if countActiveGlobalTrucks() < getGlobalTruckCapacity() then
            scheduleNextGlobalTruckSpawn()
        end
    end
    return info
end

local function resolveTruckBlipCoords(spawnIndex, netId)
    local numericNetId = tonumber(netId)
    if numericNetId and numericNetId > 0 then
        local entity = NetworkGetEntityFromNetworkId(numericNetId)
        if entity and entity ~= 0 and DoesEntityExist(entity) then
            local coords = GetEntityCoords(entity)
            if coords then
                return { x = coords.x, y = coords.y, z = coords.z }
            end
        end
    end

    local idx = tonumber(spawnIndex) or 0
    local spList = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
    if idx > 0 and spList[idx] and spList[idx].coords then
        local c = spList[idx].coords
        return { x = c.x, y = c.y, z = c.z }
    end

    return nil
end

local function syncActiveTruckBlipsToPlayer(src)
    local target = tonumber(src)
    if not target or target <= 0 or not GetPlayerName(target) then
        return 0
    end

    local sent = 0

    for zoneId, info in pairs(globalTruckMissions or {}) do
        local netId = info and tonumber(info.netId) or nil
        if netId and netId > 0 then
            local label = tostring((info and info.typeLabel) or 'Truck')
            local coords = resolveTruckBlipCoords(info and info.spawnIndex, netId)
            TriggerClientEvent('gc:createTruckBlipFromNetId', target, netId, zoneId, label, coords)
            sent = sent + 1
        end
    end

    for netId, info in pairs(activeTestTrucks or {}) do
        local numericNetId = tonumber(netId)
        if numericNetId and numericNetId > 0 then
            local zoneId = tostring((info and info.zoneId) or '')
            local label = tostring((info and info.label) or 'Truck')
            local coords = resolveTruckBlipCoords(info and info.spawnIndex, numericNetId)
            TriggerClientEvent('gc:createTruckBlipFromNetId', target, numericNetId, zoneId, label, coords)
            sent = sent + 1
        end
    end

    if Config.Debug then
        debugPrint('Synced active truck blips to player:', target, 'count:', sent)
    end
    return sent
end

local function broadcastActiveTruckBlipCoords()
    for zoneId, info in pairs(globalTruckMissions or {}) do
        local netId = info and tonumber(info.netId) or nil
        if netId and netId > 0 then
            local label = tostring((info and info.typeLabel) or 'Truck')
            local coords = resolveTruckBlipCoords(info and info.spawnIndex, netId)
            if coords then
                TriggerClientEvent('gc:updateTruckBlipCoords', -1, netId, zoneId, label, coords)
            end
        end
    end

    for netId, info in pairs(activeTestTrucks or {}) do
        local numericNetId = tonumber(netId)
        if numericNetId and numericNetId > 0 then
            local zoneId = tostring((info and info.zoneId) or '')
            local label = tostring((info and info.label) or 'Truck')
            local coords = resolveTruckBlipCoords(info and info.spawnIndex, numericNetId)
            if coords then
                TriggerClientEvent('gc:updateTruckBlipCoords', -1, numericNetId, zoneId, label, coords)
            end
        end
    end
end

local function getOnlinePlayerCount()
    local players = GetPlayers()
    if not players then
        return 0
    end
    return #players
end

local function countSpawnReadyPlayers()
    local count = 0
    for key, _ in pairs(spawnedAutoTruckPlayers) do
        local src = tonumber(key)
        if src and src > 0 and GetPlayerName(src) then
            count = count + 1
        else
            spawnedAutoTruckPlayers[key] = nil
        end
    end
    return count
end

local function resetAutoTruckPresenceTimer(reason)
    local hadTimer = (autoTruckPresenceStartedAt > 0) or (nextGlobalTruckSchedulerAt > 0)
    autoTruckPresenceStartedAt = 0
    nextGlobalTruckSchedulerAt = 0
    if Config.Debug and hadTimer and tostring(reason or 'unknown') ~= 'scheduler_tick' then
        debugPrint('Auto truck timer reset:', tostring(reason or 'unknown'))
    end
end

local function armAutoTruckPresenceTimer(reason)
    autoTruckPresenceStartedAt = os.time()
    nextGlobalTruckSchedulerAt = autoTruckPresenceStartedAt + getAutoTruckStartupDelaySeconds()
end

local function refreshAutoTruckPresenceState(reason)
    local activeCount = countSpawnReadyPlayers()
    if activeCount <= 0 then
        resetAutoTruckPresenceTimer(reason or 'no_players')
        return false, 0
    end

    if autoTruckPresenceStartedAt <= 0 or nextGlobalTruckSchedulerAt <= 0 then
        armAutoTruckPresenceTimer(reason or 'players_available')
    end

    return true, activeCount
end

local function spawnTruckOnServer(model, coords, heading)
    if not coords then
        return nil, 'invalid_coords'
    end

    local hash = GetHashKey(tostring(model or 'mule'))
    local vehicle = CreateVehicle(hash, coords.x, coords.y, coords.z + 1.0, tonumber(heading) or 0.0, true, true)
    if not vehicle or vehicle == 0 then
        return nil, 'create_failed'
    end

    if DoesEntityExist(vehicle) then
        SetEntityAsMissionEntity(vehicle, true, true)
        SetVehicleDoorsLocked(vehicle, 0)
        SetVehicleEngineOn(vehicle, false, false, false)
    end

    local netId = nil
    for _ = 1, 20 do
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            netId = NetworkGetNetworkIdFromEntity(vehicle)
        end
        if netId and netId ~= 0 then
            break
        end
        Wait(50)
    end

    if not netId or netId == 0 then
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            DeleteEntity(vehicle)
        end
        return nil, 'no_netid'
    end

    if SetNetworkIdExistsOnAllMachines then
        pcall(SetNetworkIdExistsOnAllMachines, netId, true)
    end
    if SetNetworkIdCanMigrate then
        pcall(SetNetworkIdCanMigrate, netId, true)
    end

    return netId, nil
end

local function getRandomOnlinePlayerSource()
    local players = GetPlayers()
    if not players or #players == 0 then
        return nil
    end

    local idx = math.random(1, #players)
    return tonumber(players[idx])
end

local function pickRandomTruckType()
    local list = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.TruckTypes) or {}
    if #list == 0 then
        return nil
    end
    local available = {}
    for _, item in ipairs(list) do
        local typeId = getTruckStaticId(item)
        if typeId ~= '' and not globalTruckMissionsByType[typeId] and not pendingGlobalTruckTypes[typeId] then
            available[#available + 1] = item
        end
    end
    if #available == 0 then
        return nil
    end
    return available[math.random(1, #available)]
end

local function pickRandomTruckSpawnPoint()
    local cfg = Config.GlobalTruckMissions or {}
    local points = cfg.SpawnPoints or {}
    if #points > 0 then
        return points[math.random(1, #points)]
    end

    local fallbacks = {}
    for _, zone in ipairs(Config.Zones or {}) do
        if zone.truckSpawn then
            fallbacks[#fallbacks + 1] = {
                label = zone.label or tostring(zone.id),
                coords = zone.truckSpawn,
                heading = zone.truckSpawnHeading or 0.0
            }
        end
    end

    if #fallbacks == 0 then
        return nil
    end

    return fallbacks[math.random(1, #fallbacks)]
end

local function pickFreeSpawnIndex()
    ensureRandomSeed()
    local spawnPoints = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
    local available = {}
    for idx, _ in ipairs(spawnPoints) do
        if not activeTestTrucksBySpawn[idx]
            and not pendingTestTruckSpawnsByIndex[idx]
            and not globalTruckMissionsBySpawn[idx]
            and not pendingGlobalTruckSpawnsByIndex[idx] then
            available[#available + 1] = idx
        end
    end
    if #available == 0 then
        return nil
    end
    return available[math.random(1, #available)]
end

local function pickNextSpawnIndexForType(typeId)
    local spawnPoints = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
    local total = #spawnPoints
    if total == 0 then
        return nil
    end

    local startIndex = tonumber(lastSpawnIndexByType[typeId]) or 0
    for offset = 1, total do
        local idx = ((startIndex + offset - 1) % total) + 1
        if not activeTestTrucksBySpawn[idx]
            and not pendingTestTruckSpawnsByIndex[idx]
            and not globalTruckMissionsBySpawn[idx]
            and not pendingGlobalTruckSpawnsByIndex[idx] then
            lastSpawnIndexByType[typeId] = idx
            return idx
        end
    end

    return nil
end

local function spawnTestTruck(typeDef, spawnIndex)
    local autoCfg = Config.GlobalTruckMissions or {}
    local spawnPoints = autoCfg.SpawnPoints or {}
    local sp = spawnPoints[spawnIndex]
    if not sp or not sp.coords then
        return false, 'invalid_spawn_point'
    end

    local zoneId = tostring(typeDef.targetZoneId or '')
    local zoneDef = getZoneConfig(zoneId)
    if zoneId == '' or not zoneDef then
        return false, 'invalid_target_zone'
    end

    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local zoneState = states and states[zoneId] or nil
    if zoneState and zoneState.truckNetId then
        return false, 'zone_truck_already_present'
    end
    if pendingGlobalTruckSpawns[zoneId] or globalTruckMissions[zoneId] then
        return false, 'global_truck_already_present'
    end

    if pendingTestTruckSpawns[zoneId] then
        return false, 'spawn_pending'
    end
    if pendingTestTruckSpawnsByIndex[spawnIndex] then
        return false, 'spawn_point_pending'
    end

    local model = tostring(typeDef.model or zoneDef.truckModel or 'mule')
    local label = tostring(typeDef.label or 'Supply Truck')
    local netId, err = spawnTruckOnServer(model, sp.coords, tonumber(sp.heading) or 0.0)
    if not netId then
        return false, err or 'spawn_failed'
    end

    if Zones and Zones.onTruckSpawned then
        Zones:onTruckSpawned(zoneId, netId)
    end
    registerActiveTestTruck(getTruckStaticId(typeDef), zoneId, tonumber(spawnIndex) or 0, netId, label)
    TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, zoneId, label, sp.coords)
    debugPrint('Test truck spawned (server-owned):', getTruckStaticId(typeDef), 'zone:', zoneId, 'netId:', netId)

    return true
end

local function spawnSingleTestTruckByType(typeId)
    local autoCfg = Config.GlobalTruckMissions or {}
    local truckTypes = autoCfg.TruckTypes or {}
    local truckType = nil
    for _, t in ipairs(truckTypes) do
        if matchesTruckTypeKey(t, typeId) then
            truckType = t
            break
        end
    end
    if not truckType then
        return false, 'invalid_truck_type'
    end
    local staticId = string.lower(getTruckStaticId(truckType))
    if staticId ~= '' and activeTestTrucksByType[staticId] then
        return false, 'already_active'
    end
    local spawnIndex = pickNextSpawnIndexForType(staticId)
    if not spawnIndex then
        return false, 'no_free_spawn_points'
    end
    return spawnTestTruck(truckType, spawnIndex)
end

local function buildTruckCleanupPayload()
    local models = {}
    local points = {}
    local radius = 120.0

    local truckTypes = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.TruckTypes) or {}
    for _, truck in ipairs(truckTypes) do
        if truck.model and tostring(truck.model) ~= '' then
            models[#models + 1] = tostring(truck.model)
        end
    end

    local spawnPoints = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
    for _, sp in ipairs(spawnPoints) do
        if sp.coords then
            points[#points + 1] = sp.coords
        end
    end

    for _, zone in ipairs(Config.Zones or {}) do
        if zone.flagPos then
            points[#points + 1] = zone.flagPos
        elseif zone.center then
            points[#points + 1] = zone.center
        end
    end

    return {
        models = models,
        points = points,
        radius = radius
    }
end

local function startAutomaticTruckMission(forcedTypeId, bypassEnabled)
    ensureRandomSeed()
    local autoCfg = Config.GlobalTruckMissions or {}
    if (not autoCfg.Enabled) and (not bypassEnabled) then
        return false, 'disabled'
    end

    local maxActive = getGlobalTruckCapacity()
    if countActiveGlobalTrucks() >= maxActive then
        return false, 'max_active'
    end

    local truckTypes = getConfiguredTruckTypes()
    if #truckTypes == 0 then
        return false, 'no_truck_types'
    end

    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local truckType = nil
    local targetZoneId = nil
    local targetZone = nil
    local lastReason = 'no_truck_types'

    local function isTypeEligible(candidate)
        local typeKey = getTruckStaticId(candidate)
        if typeKey ~= '' and (globalTruckMissionsByType[typeKey] or pendingGlobalTruckTypes[typeKey]) then
            lastReason = 'type_already_active'
            return false
        end
        if typeKey ~= '' then
            local coolingDown = isGlobalTruckTypeOnCooldown(typeKey)
            if coolingDown then
                lastReason = 'type_cooldown_active'
                return false
            end
        end

        local zoneId = tostring(candidate.targetZoneId or '')
        local zoneDef = getZoneConfig(zoneId)
        if zoneId == '' or not zoneDef then
            lastReason = 'invalid_target_zone'
            return false
        end

        local zoneState = states and states[zoneId] or nil
        if zoneState and zoneState.truckNetId then
            lastReason = 'zone_truck_already_present'
            return false
        end

        if pendingGlobalTruckSpawns[zoneId] or globalTruckMissions[zoneId] then
            lastReason = 'spawn_pending'
            return false
        end

        truckType = candidate
        targetZoneId = zoneId
        targetZone = zoneDef
        return true
    end

    if forcedTypeId and tostring(forcedTypeId) ~= '' then
        for _, item in ipairs(truckTypes) do
            if matchesTruckTypeKey(item, forcedTypeId) then
                if not isTypeEligible(item) then
                    return false, lastReason
                end
                break
            end
        end
        if not truckType then
            return false, 'invalid_truck_type'
        end
    else
        while #globalTruckRespawnQueue > 0 do
            local queuedTypeId = tostring(globalTruckRespawnQueue[1] or '')
            if queuedTypeId == '' then
                table.remove(globalTruckRespawnQueue, 1)
            else
                local queuedType = getGlobalTruckTypeDefinition(queuedTypeId)
                if not queuedType then
                    table.remove(globalTruckRespawnQueue, 1)
                elseif isTypeEligible(queuedType) then
                    break
                elseif lastReason == 'type_already_active' then
                    table.remove(globalTruckRespawnQueue, 1)
                else
                    return false, lastReason
                end
            end
        end

        if not truckType then
            return false, 'no_missing_truck_types'
        end
    end

    local spawnIndex = pickNextSpawnIndexForType(getTruckStaticId(truckType))
    if not spawnIndex then
        return false, 'no_free_spawn_points'
    end

    local spawnPoints = autoCfg.SpawnPoints or {}
    local spawnPoint = spawnPoints[spawnIndex]
    if not spawnPoint or not spawnPoint.coords then
        return false, 'no_spawn_points'
    end

    local spawnVec = spawnPoint.coords
    local model = tostring(truckType.model or targetZone.truckModel or 'mule')

    local typeId = getTruckStaticId(truckType)
    if typeId == '' then
        typeId = tostring(model or '')
    end
    local typeLabel = tostring(truckType.label or 'Supply Truck')
    local targetZoneLabel = tostring(targetZone.label or targetZoneId)

    local netId, spawnErr = spawnTruckOnServer(model, spawnVec, tonumber(spawnPoint.heading) or 0.0)
    if not netId then
        return false, spawnErr or 'spawn_failed'
    end

    registerActiveGlobalTruck({
        zoneId = tostring(targetZoneId),
        netId = netId,
        typeId = typeId,
        label = typeLabel,
        targetZoneLabel = targetZoneLabel,
        spawnIndex = tonumber(spawnIndex) or 0,
        typeLabel = typeLabel,
        spawnedAt = os.time()
    })

    if Zones and Zones.onTruckSpawned then
        Zones:onTruckSpawned(targetZoneId, netId)
    end

    TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, targetZoneId, typeLabel, spawnVec)
    notifyAllPlayers(('%s Truck is live at %s. Deliver to %s and unload it.'):format(
        typeLabel,
        tostring(spawnPoint.label or 'a random location'),
        targetZoneLabel
    ), 'primary')

    return true
end

local function spawnDueAutomaticTruckMissions()
    local hasPlayers = refreshAutoTruckPresenceState('scheduler_tick')
    if not hasPlayers then
        return
    end

    local maxActive = getGlobalTruckCapacity()
    if countActiveGlobalTrucks() >= maxActive then
        nextGlobalTruckSchedulerAt = 0
        return
    end

    if #globalTruckRespawnQueue == 0 then
        return
    end

    local now = os.time()
    if nextGlobalTruckSchedulerAt > now then
        return
    end

    local ok, why = startAutomaticTruckMission()
    if ok then
        if countActiveGlobalTrucks() < maxActive and #globalTruckRespawnQueue > 0 then
            scheduleNextGlobalTruckSpawn()
        else
            nextGlobalTruckSchedulerAt = 0
        end
    elseif why ~= 'max_active' and why ~= 'no_missing_truck_types' then
        scheduleNextGlobalTruckSpawn(30)
    end

    if Config.Debug and (ok or (why ~= 'type_already_active' and why ~= 'type_cooldown_active')) then
        debugPrint('Auto truck spawn check:', ok, why, 'queue:', json.encode(globalTruckRespawnQueue))
    end
end

-- Server-side event handlers
RegisterNetEvent('gc:createGang', function(label)
    local src = source
    if GangDB and label then
        local cleanedLabel = tostring(label or ''):gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
        local existingGang = GangDB:getSelfGang(src)
        if existingGang and existingGang.id then
            TriggerClientEvent('QBCore:Notify', src, ('You are already in a gang (%s). Leave it first.'):format(existingGang.label or existingGang.id), 'error')
            return
        end

        if cleanedLabel == '' or #cleanedLabel < 3 or #cleanedLabel > 30 then
            TriggerClientEvent('QBCore:Notify', src, 'Gang name must be between 3 and 30 characters.', 'error')
            return
        end

        local duplicateGang = GangDB:findGangByLabel(cleanedLabel)
        if duplicateGang and duplicateGang.id then
            TriggerClientEvent('QBCore:Notify', src, ('Gang name "%s" is already taken.'):format(duplicateGang.label or cleanedLabel), 'error')
            return
        end

        local player = QBCore.Functions.GetPlayer(src)
        if player then
            local cashAmount = player.PlayerData.money.cash or 0
            local bankAmount = player.PlayerData.money.bank or 0
            local totalMoney = cashAmount + bankAmount

            if totalMoney >= Config.CreateGangCost then
                -- Try to take from cash first, then bank if needed
                local remainingCost = Config.CreateGangCost
                local cashToTake = math.min(cashAmount, remainingCost)

                if cashToTake > 0 then
                    player.Functions.RemoveMoney('cash', cashToTake, 'gang-creation')
                    remainingCost = remainingCost - cashToTake
                end

                if remainingCost > 0 then
                    player.Functions.RemoveMoney('bank', remainingCost, 'gang-creation')
                end

                local gangId, createReason = GangDB:createGang(cleanedLabel, src)
                if gangId then
                    -- Hard-enforce creator as Owner (rank 1) for this new gang.
                    local creatorCid = player.PlayerData.citizenid
                    if creatorCid then
                        MySQL.update.await('UPDATE gc_gang_members SET `rank` = 2 WHERE gang_id = ? AND identifier <> ?', { gangId, creatorCid })
                        MySQL.insert.await('INSERT INTO gc_gang_members (gang_id, identifier, `rank`) VALUES (?, ?, 1) ON DUPLICATE KEY UPDATE `rank` = 1', { gangId, creatorCid })
                        GangDB:addLog(gangId, ('Owner assigned to creator %s'):format(creatorCid))
                    end

                    TriggerClientEvent('QBCore:Notify', src, ('Gang "%s" created successfully!'):format(cleanedLabel), 'success')
                    TriggerClientEvent('gc:notify', src, 'Gang created successfully!')
                    TriggerClientEvent('gc:refreshGangData', src)
                else
                    if createReason == 'duplicate_label' then
                        TriggerClientEvent('QBCore:Notify', src, ('Gang name "%s" is already taken.'):format(cleanedLabel), 'error')
                    else
                        TriggerClientEvent('QBCore:Notify', src, 'Failed to create gang, please try again', 'error')
                    end
                    -- Refund money on failure
                    remainingCost = Config.CreateGangCost
                    cashToTake = math.min(cashAmount, remainingCost)
                    if cashToTake > 0 then
                        player.Functions.AddMoney('cash', cashToTake, 'gang-creation-refund')
                        remainingCost = remainingCost - cashToTake
                    end
                    if remainingCost > 0 then
                        player.Functions.AddMoney('bank', remainingCost, 'gang-creation-refund')
                    end
                end
            else
                TriggerClientEvent('QBCore:Notify', src, ('You need $%s total (cash + bank) to create a gang. You currently have $%s'):format(
                    Config.CreateGangCost, totalMoney), 'error')
            end
        end
    end
end)

RegisterNetEvent('gc:setFreq', function(freq)
    local src = source
    if GangDB then
        local gangData = GangDB:getSelfGang(src)
        if gangData and gangData.id then
            if GangDB:hasPerm(gangData.id, src, 'set_freq') then
                GangDB:setFrequency(gangData.id, freq)
                TriggerClientEvent('QBCore:Notify', src, 'Frequency updated', 'success')
            else
                TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to set frequency', 'error')
            end
        end
    end
end)

RegisterNetEvent('gc:invite', function(target)
    local src = source
    debugPrint(' INVITE ATTEMPT: from player:', GetPlayerName(src), 'to player:', GetPlayerName(target), 'target ID:', target)
    if GangDB then
        local gangData = GangDB:getSelfGang(src)
        debugPrint(' INVITER GANG DATA: ', json.encode({hasGang = gangData ~= nil, gangId = gangData and gangData.id, gangLabel = gangData and gangData.label}))
        if gangData and gangData.id then
            if GangDB:hasPerm(gangData.id, src, 'invite') then
                debugPrint(' INVITER HAS INVITE PERMISSION')
                local targetPlayer = QBCore.Functions.GetPlayer(tonumber(target))
                if not targetPlayer then
                    TriggerClientEvent('QBCore:Notify', src, 'Target player is not online', 'error')
                    return
                end

                if tonumber(target) == tonumber(src) then
                    TriggerClientEvent('QBCore:Notify', src, 'You cannot invite yourself', 'error')
                    return
                end

                local targetGang = GangDB:getSelfGang(tonumber(target))
                if targetGang and targetGang.id then
                    TriggerClientEvent('QBCore:Notify', src, ('%s is already in a gang'):format(getCharacterNameFromPlayer(targetPlayer) or GetPlayerName(tonumber(target))), 'error')
                    return
                end

                local addResult = GangDB:addInviteBySrc(gangData.id, target)
                debugPrint(' INVITE ADDED TO DATABASE')
                if not addResult then
                    TriggerClientEvent('QBCore:Notify', src, 'Failed to create gang invite', 'error')
                    return
                end

                local invitesForTarget = GangDB:getInvitesBySrc(target)
                debugPrint(' INVITES RETRIEVED FOR TARGET:', json.encode(invitesForTarget))
                local inviterName = GangDB:getDisplayNameBySource(src) or GetPlayerName(src)
                local targetName = getCharacterNameFromPlayer(targetPlayer) or GetPlayerName(tonumber(target))

                -- Send notification to inviter
                TriggerClientEvent('QBCore:Notify', src, ('Invited %s to %s'):format(targetName, gangData.label), 'success')
                debugPrint(' SENT NOTIFICATION TO INVITER')

                -- Critical: Send the invite update to the target player
                TriggerClientEvent('gc:updateInvites', target, invitesForTarget)
                TriggerClientEvent('gc:receiveInvite', target, {
                    gangId = tostring(gangData.id),
                    gangLabel = gangData.label,
                    inviterName = inviterName,
                    invites = invitesForTarget
                })
                debugPrint(' TRIGGERED gc:updateInvites TO TARGET:', target, GetPlayerName(target), '- Invite count:', #invitesForTarget)

                -- Send notification to target
                TriggerClientEvent('QBCore:Notify', target, ('%s invited you to %s. Use /gang to review it.'):format(inviterName, gangData.label), 'info')
                debugPrint(' SENT NOTIFICATION TO TARGET')
            else
                debugPrint(' INVITER MISSING PERMISSION TO INVITE')
                TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to invite players', 'error')
            end
        else
            debugPrint(' INVITER NOT IN A GANG')
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang', 'error')
        end
    else
        debugPrint(' GangDB not available')
        TriggerClientEvent('QBCore:Notify', src, 'Gang system not available', 'error')
    end
end)

RegisterNetEvent('gc:acceptInvite', function(gangId)
    local src = source
    if GangDB then
        if GangDB:acceptInviteBySrc(gangId, src) then
            TriggerClientEvent('QBCore:Notify', src, 'Welcome to the gang!', 'success')
        else
            TriggerClientEvent('QBCore:Notify', src, 'Invite not found or expired', 'error')
        end
    end
end)

RegisterNetEvent('gc:leaveGang', function()
    local src = source
    debugPrint('Leave gang request from: ' .. GetPlayerName(src))

    if GangDB then
        local success = GangDB:leaveGang(src)
        if success then
            TriggerClientEvent('QBCore:Notify', src, 'Left gang successfully', 'success')
            debugPrint(' Leave gang successful for player:', src)

            -- Close the gang menu and refresh to show creation interface
            TriggerClientEvent('gc:resetGangMenu', src)
        else
            TriggerClientEvent('QBCore:Notify', src, 'Failed to leave gang', 'error')
            debugPrint(' Leave gang failed for player:', src)
        end
    else
        debugPrint('GangDB not available yet')
        TriggerClientEvent('QBCore:Notify', src, 'Gang system not ready, please try again', 'error')
    end
end)

RegisterNetEvent('gc:kickMember', function(targetCitizenId)
    local src = source
    debugPrint('Processing kick member request - Source:', src, 'Target CitizenID:', targetCitizenId)

    if GangDB then
        -- Get citizenid of the player calling this (kicker)
        local player = QBCore.Functions.GetPlayer(src)
        if not player then
            debugPrint(' Kicker player not found')
            return
        end

        local srcCitizenId = player.PlayerData.citizenid
        debugPrint('Kicker CitizenID:', srcCitizenId)

        -- Find the target player by citizenid to get their source for notification
        local targetPlayer = nil
        for _, pid in ipairs(GetPlayers()) do
            local playerCheck = QBCore.Functions.GetPlayer(tonumber(pid))
            if playerCheck and playerCheck.PlayerData.citizenid == targetCitizenId then
                targetPlayer = playerCheck
                debugPrint('Target player found online:', GetPlayerName(tonumber(pid)))
                break
            end
        end

        local gangData = GangDB:getSelfGang(src)
        if not gangData then
            debugPrint(' No gang data found for kicker')
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang', 'error')
            return
        end

        if not GangDB:hasPerm(gangData.id, src, 'set_ranks') then
            debugPrint(' No permission to kick members')
            TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to kick members', 'error')
            return
        end

        debugPrint('Attempting to kick member:', targetCitizenId, 'from gang:', gangData.id)

        if GangDB:kickMemberByCitizenId(gangData.id, targetCitizenId) then
            debugPrint(' Member kicked successfully')
            TriggerClientEvent('QBCore:Notify', src, 'Member kicked from gang', 'success')
            GangDB:addLog(gangData.id, (GetPlayerName(src) or 'Player') .. ' kicked member ' .. targetCitizenId)
            -- Notify target player if they're online
            if targetPlayer then
                debugPrint('Notifying kicked player online')
                TriggerClientEvent('QBCore:Notify', targetPlayer.PlayerData.source, 'You have been kicked from the gang', 'error')
            end
        else
            debugPrint(' Failed to kick member - kickMemberByCitizenId returned false')
            TriggerClientEvent('QBCore:Notify', src, 'Failed to kick member', 'error')
        end
    else
        debugPrint(' GangDB not available')
        TriggerClientEvent('QBCore:Notify', src, 'Gang system not ready', 'error')
    end
end)

RegisterNetEvent('gc:setMemberRankByCitizenId', function(citizenid, rank)
    local src = source
    if GangDB then
        local gangData = GangDB:getSelfGang(src)
        if gangData and GangDB:hasPerm(gangData.id, src, 'set_ranks') then
            local target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
            if target then
                if GangDB:setRankBySrc(gangData.id, target.PlayerData.source, rank) then
                    TriggerClientEvent('QBCore:Notify', src, 'Member rank updated', 'success')
                    TriggerClientEvent('QBCore:Notify', target.PlayerData.source, 'Your gang rank has been updated', 'info')
                    TriggerClientEvent('gc:refreshGangData', src)
                else
                    TriggerClientEvent('QBCore:Notify', src, 'Failed to update rank', 'error')
                end
            else
                if GangDB:setRankByCitizenId(gangData.id, citizenid, rank) then
                    TriggerClientEvent('QBCore:Notify', src, 'Member rank updated (offline member)', 'success')
                    TriggerClientEvent('gc:refreshGangData', src)
                else
                    TriggerClientEvent('QBCore:Notify', src, 'Failed to update rank for offline member', 'error')
                end
            end
        end
    end
end)

RegisterNetEvent('gc:setPermission', function(rankId, key, value)
    local src = source
    if not GangDB then return end

    local gangData = GangDB:getSelfGang(src)
    if not gangData or not gangData.id then
        TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang', 'error')
        return
    end

    if not GangDB:hasPerm(gangData.id, src, 'set_ranks') then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have permission to edit rank permissions', 'error')
        return
    end

    rankId = tonumber(rankId)
    if not rankId or not Config.Ranks[rankId] then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid rank selected', 'error')
        return
    end

    if type(key) ~= 'string' or key == '' then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid permission key', 'error')
        return
    end

    local rankData = GangDB:getRankPermissions(gangData.id, rankId) or {}
    rankData[key] = (value == true)

    if GangDB:setPermissions(gangData.id, rankId, rankData) then
        TriggerClientEvent('QBCore:Notify', src, 'Rank permissions updated', 'success')
        TriggerClientEvent('gc:refreshGangData', src)
    else
        TriggerClientEvent('QBCore:Notify', src, 'Failed to update rank permissions', 'error')
    end
end)

RegisterNetEvent('gc:inviteByName', function(name)
    local src = source
    if not GangDB then return end

    local gangData = GangDB:getSelfGang(src)
    if not gangData or not gangData.id then
        TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang', 'error')
        return
    end

    if not GangDB:hasPerm(gangData.id, src, 'invite') then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have permission to invite', 'error')
        return
    end

    local wanted = tostring(name or ''):lower():gsub('^%s+', ''):gsub('%s+$', ''):gsub('%s+', ' ')
    if wanted == '' then
        TriggerClientEvent('QBCore:Notify', src, 'Enter a valid player name', 'error')
        return
    end

    local found = findOnlinePlayerByName(wanted)

    if not found then
        TriggerClientEvent('QBCore:Notify', src, 'No online player matched that name', 'error')
        return
    end

    if tonumber(found) == tonumber(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You cannot invite yourself', 'error')
        return
    end

    local targetPlayer = QBCore.Functions.GetPlayer(found)
    if not targetPlayer then
        TriggerClientEvent('QBCore:Notify', src, 'Target player is not online', 'error')
        return
    end

    local targetGang = GangDB:getSelfGang(found)
    if targetGang and targetGang.id then
        TriggerClientEvent('QBCore:Notify', src, ('%s is already in a gang'):format(getCharacterNameFromPlayer(targetPlayer) or GetPlayerName(found)), 'error')
        return
    end

    if GangDB:addInviteBySrc(gangData.id, found) then
        local invitesForTarget = GangDB:getInvitesBySrc(found)
        local inviterName = GangDB:getDisplayNameBySource(src) or GetPlayerName(src)
        local targetName = getCharacterNameFromPlayer(targetPlayer) or GetPlayerName(found)
        TriggerClientEvent('gc:updateInvites', found, invitesForTarget)
        TriggerClientEvent('gc:receiveInvite', found, {
            gangId = tostring(gangData.id),
            gangLabel = gangData.label,
            inviterName = inviterName,
            invites = invitesForTarget
        })
        TriggerClientEvent('QBCore:Notify', src, ('Invited %s to %s'):format(targetName, gangData.label), 'success')
        TriggerClientEvent('QBCore:Notify', found, ('%s invited you to %s. Use /gang to review it.'):format(inviterName, gangData.label), 'info')
    else
        TriggerClientEvent('QBCore:Notify', src, 'Failed to add invite', 'error')
    end
end)

RegisterNetEvent('gc:getGangData', function()
    local src = source
    if not GangDB then return end
    local gangData = GangDB:getSelfGang(src)
    local invites = GangDB:getInvitesBySrc(src)
    TriggerClientEvent('gc:updateGang', src, gangData)
    TriggerClientEvent('gc:updateInvites', src, invites)
end)

RegisterNetEvent('gc:deposit', function(amount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    amount = math.floor(tonumber(amount) or 0)
    if player and amount and amount > 0 then
        local gangData = GangDB and GangDB:getSelfGang(src) or nil
        if not gangData then
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang', 'error')
            return
        end

        local cashAmount = player.PlayerData.money.cash or 0
        local bankAmount = player.PlayerData.money.bank or 0
        local totalMoney = cashAmount + bankAmount

        if totalMoney >= amount then
            -- First try to take from cash
            local amountTaken = 0
            local cashTaken = math.min(cashAmount, amount)
            if cashTaken > 0 then
                player.Functions.RemoveMoney('cash', cashTaken, 'gang-deposit')
                amountTaken = amountTaken + cashTaken
            end

            -- Take remaining from bank if needed
            local remainingAmount = amount - amountTaken
            if remainingAmount > 0 then
                player.Functions.RemoveMoney('bank', remainingAmount, 'gang-deposit')
                amountTaken = amountTaken + remainingAmount
            end

            -- Add to gang bank - use the amount that was actually taken
            if GangDB then
                GangDB:addCash(gangData.id, amountTaken)
                GangDB:addLog(gangData.id, ('%s deposited $%d into the gang bank ($%d cash, $%d bank)'):format(GetPlayerName(src) or 'Player', amountTaken, cashTaken, remainingAmount))
                TriggerClientEvent('QBCore:Notify', src, ('Deposited $%s into gang bank'):format(amountTaken), 'success')

                -- Show breakdown if money came from both accounts
                if cashTaken > 0 and remainingAmount > 0 then
                    TriggerClientEvent('QBCore:Notify', src, ('$' .. cashTaken .. ' from cash, $' .. remainingAmount .. ' from bank'), 'info')
                elseif cashTaken > 0 then
                    TriggerClientEvent('QBCore:Notify', src, 'Money deposited from cash', 'info')
                elseif remainingAmount > 0 then
                    TriggerClientEvent('QBCore:Notify', src, 'Money deposited from bank', 'info')
                end
            end
        else
            TriggerClientEvent('QBCore:Notify', src, ('Not enough money (need $%s, you have $%s cash + $%s bank)'):format(amount, cashAmount, bankAmount), 'error')
        end
    end
end)

RegisterNetEvent('gc:withdraw', function(amount)
    local src = source
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return end
    if GangDB then
        local gangData = GangDB:getSelfGang(src)
        if gangData and GangDB:hasPerm(gangData.id, src, 'manage_storage') then
            if GangDB:removeMoney(gangData.id, amount) then
                local player = QBCore.Functions.GetPlayer(src)
                if player then
                    player.Functions.AddMoney('cash', amount, 'gang-withdraw')
                    GangDB:addLog(gangData.id, ('%s withdrew $%d from the gang bank'):format(GetPlayerName(src) or 'Player', amount))
                    TriggerClientEvent('QBCore:Notify', src, ('Withdrawn $%s from gang bank'):format(amount), 'success')
                end
            else
                TriggerClientEvent('QBCore:Notify', src, 'Not enough money in gang bank', 'error')
            end
        else
            TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to withdraw', 'error')
        end
    end
end)

RegisterCommand('debugzones', function(source)
    local src = source
    debugPrint('==== ZONE DEBUG COMMAND ====')
    debugPrint('Player:', GetPlayerName(src))

    local gangData = GangDB:getSelfGang(src)
    if gangData then
        debugPrint('Player gang ID:', tostring(gangData.id))
        debugPrint('String conversion:', tostring(gangData.id))

        if Zones then
            local allStates = Zones:getAllStates()
            debugPrint('All zone states:')

            for zoneId, zoneState in pairs(allStates) do
                debugPrint('Zone:', zoneId, '- Owner:', zoneState.owner, '- Type:', type(zoneState.owner))
                debugPrint('  Player Gang Comparison:', tostring(gangData.id), '==', tostring(zoneState.owner), '=', (tostring(gangData.id) == tostring(zoneState.owner)))

                if zoneState.owner and tostring(zoneState.owner) == tostring(gangData.id) then
                    debugPrint('   OWNERSHIP MATCH!')
                else
                    debugPrint('   NO OWNERSHIP MATCH')
                end
            end
        end
    else
        debugPrint('Player not in a gang')
    end

    debugPrint('==== END ZONE DEBUG ====')
end, false)

local function hasGangAdminPermission(src)
    if src == 0 then return true end
    if not QBCore or not QBCore.Functions or not QBCore.Functions.HasPermission then
        return false
    end
    return QBCore.Functions.HasPermission(src, 'admin') or QBCore.Functions.HasPermission(src, 'god')
end

RegisterCommand('debugtrueowner', function(source, args)
    local src = source

    local zoneId = tostring(args[1] or (Config.CartelCampaign and Config.CartelCampaign.DefaultZoneId) or 'drug_yard')
    local states = Zones and Zones.getAllStates and Zones:getAllStates() or {}
    local state = states[zoneId]
    local special = type(state) == 'table' and type(state.special) == 'table' and state.special or {}
    local now = os.time()

    local lines = {
        ('[TrueOwnerDebug] zone=%s'):format(zoneId),
        ('runtime controller=%s (%s)'):format(tostring(state and state.owner or 'nil'), tostring(state and state.ownerName or '')),
        ('runtime trueOwner=%s until=%s remaining=%ss'):format(tostring(special.trueOwner or 'nil'), tostring(special.ownerUntil or 0), tostring(math.max(0, (tonumber(special.ownerUntil) or 0) - now)))
    }

    local dbRows = MySQL.query.await('SELECT owner_id, owner_until, contest_active, contest_controller, contest_end FROM gc_zone_special_state WHERE zone_id = ? LIMIT 1', { zoneId }) or {}
    local row = dbRows[1]
    if row then
        lines[#lines + 1] = ('db owner_id=%s owner_until=%s remaining=%ss contest_active=%s controller=%s contest_remaining=%ss'):format(
            tostring(row.owner_id or 'nil'),
            tostring(row.owner_until or 0),
            tostring(math.max(0, (tonumber(row.owner_until) or 0) - now)),
            tostring(row.contest_active or 0),
            tostring(row.contest_controller or 'nil'),
            tostring(math.max(0, (tonumber(row.contest_end) or 0) - now))
        )
    else
        lines[#lines + 1] = 'db row=nil'
    end

    print(('^3%s^7'):format(table.concat(lines, ' | ')))
    if src ~= 0 then
        TriggerClientEvent('chat:addMessage', src, {
            color = { 52, 211, 153 },
            args = { 'TrueOwnerDebug', table.concat(lines, ' | ') }
        })
    end
end, false)

RegisterCommand('setgangowner', function(source, args)
    local src = source
    if not hasGangAdminPermission(src) then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'You do not have permission to use /setgangowner', 'error')
        end
        return
    end

    if not GangDB then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'Gang system not ready', 'error')
        end
        return
    end

    local targetSrc = tonumber(args[1]) or src
    if src == 0 and not targetSrc then
        print('^1[Gangs]^7 Usage (console): setgangowner <targetServerId> [gangId]')
        return
    end

    local targetPlayer = QBCore.Functions.GetPlayer(targetSrc)
    if not targetPlayer then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'Target player is not online', 'error')
        else
            print('^1[Gangs]^7 Target player is not online')
        end
        return
    end

    local targetCid = targetPlayer.PlayerData.citizenid
    local gangId = tonumber(args[2])

    if not gangId then
        local targetGang = GangDB:getSelfGang(targetSrc)
        if not targetGang or not targetGang.id then
            if src ~= 0 then
                TriggerClientEvent('QBCore:Notify', src, 'Target player is not in a gang', 'error')
            else
                print('^1[Gangs]^7 Target player is not in a gang')
            end
            return
        end
        gangId = tonumber(targetGang.id)
    end

    local owners = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ? AND `rank` = 1', { gangId }) or {}
    for _, row in ipairs(owners) do
        if row.identifier and row.identifier ~= targetCid then
            GangDB:setRankByCitizenId(gangId, row.identifier, 2)
        end
    end

    local ok = GangDB:setRankByCitizenId(gangId, targetCid, 1)
    if not ok then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'Failed to set owner rank. Verify target is in that gang.', 'error')
        else
            print('^1[Gangs]^7 Failed to set owner rank. Verify target is in that gang.')
        end
        return
    end

    GangDB:addLog(gangId, ('Owner transferred to %s (%s)'):format(GetPlayerName(targetSrc) or 'Unknown', targetCid))
    TriggerClientEvent('gc:refreshGangData', targetSrc)

    local msg = ('%s is now Owner of gang %s'):format(GetPlayerName(targetSrc) or targetCid, gangId)
    if src ~= 0 then
        TriggerClientEvent('QBCore:Notify', src, msg, 'success')
    else
        print('^2[Gangs]^7 ' .. msg)
    end
    TriggerClientEvent('QBCore:Notify', targetSrc, 'Your gang rank was set to Owner', 'success')
end, false)

RegisterCommand('setgangprogress', function(source, args)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)

    debugPrint(' setgangprogress command called by:', GetPlayerName(src))
    debugPrint(' Args count:', #args)
    for i, arg in ipairs(args) do
        debugPrint(' Arg', i, ':', tostring(arg))
    end

    -- TEMPORARILY DISABLED PERMISSION CHECK FOR TESTING
    local hasPermission = true
    debugPrint(' Admin permission check result:', hasPermission)

    if hasPermission then
        if #args < 4 then
            TriggerClientEvent('QBCore:Notify', src, 'Usage: /setgangprogress [gangId] [taskKey] [amount] [overwrite]', 'error')
            TriggerClientEvent('QBCore:Notify', src, 'Examples:', 'primary')
            TriggerClientEvent('QBCore:Notify', src, '/setgangprogress 1 members 5 true (set exact)', 'primary')
            TriggerClientEvent('QBCore:Notify', src, '/setgangprogress 1 deposit 50000 false (add to current)', 'primary')
            return
        end

        local gangId = args[1]
        local taskKey = args[2]
        local amount = tonumber(args[3]) or 0
        local overwrite = args[4]:lower() == 'true'

        debugPrint(' Setting gang progress:', {gangId = tostring(gangId), taskKey = taskKey, amount = amount, overwrite = overwrite})

        if not GangDB then
            debugPrint('  GangDB not available')
            TriggerClientEvent('QBCore:Notify', src, ' Gang system not available', 'error')
            return
        end

        -- Check if gang exists first
        local gangExistsQuery = MySQL.query.await('SELECT id, label, tasks FROM gc_gangs WHERE id = ?', {tonumber(gangId)})
        if not gangExistsQuery or not gangExistsQuery[1] then
            debugPrint('  Gang', gangId, 'does not exist in database')
            TriggerClientEvent('QBCore:Notify', src, (' Gang with ID %s does not exist'):format(tostring(gangId)), 'error')
            return
        end

        local gangInfo = gangExistsQuery[1]
        debugPrint('  Gang found - ID:', gangId, 'Label:', tostring(gangInfo.label))
        debugPrint('  Current tasks raw:', tostring(gangInfo.tasks))

        -- Initialize tasks if null
        local currentTasks = {}
        if gangInfo.tasks and gangInfo.tasks ~= '' then
            local success, result = pcall(json.decode, gangInfo.tasks)
            if success then
                currentTasks = result
                debugPrint('  Successfully decoded current tasks:', json.encode(currentTasks))
            else
                debugPrint('  Failed to decode tasks JSON, initializing empty tasks')
                currentTasks = {}
            end
        else
            debugPrint('  Tasks column is null or empty, initializing empty tasks')
            currentTasks = {}
        end

        -- Show current progress for this task
        local currentProgress = currentTasks[taskKey] or 0
        debugPrint(' Current progress for task', taskKey, ':', tostring(currentProgress))
        debugPrint(' All current tasks:', json.encode(currentTasks))

        if overwrite then
            -- Setting exact value
            debugPrint('  Setting exact value:', amount, 'for task:', taskKey)
            GangDB:setGangTaskProgress(tonumber(gangId), taskKey, amount)

            -- Verify the update worked
            debugPrint('  Verifying database update...')
            local verifyQuery = MySQL.query.await('SELECT tasks FROM gc_gangs WHERE id = ?', {tonumber(gangId)})
            if verifyQuery and verifyQuery[1] and verifyQuery[1].tasks then
                local success, verifyTasks = pcall(json.decode, verifyQuery[1].tasks)
                if success and verifyTasks then
                    local newProgress = verifyTasks[taskKey] or 0
                    debugPrint('  Verification successful - New progress for', taskKey, ':', newProgress)
                    if newProgress == amount then
                        TriggerClientEvent('QBCore:Notify', src, (' Gang %s task "%s" set to %s'):format(tostring(gangId), taskKey, tostring(amount)), 'success')
                    else
                        TriggerClientEvent('QBCore:Notify', src, (' Progress updated but verification shows: %s (expected %s)'):format(newProgress, amount), 'warning')
                    end
                else
                    debugPrint('  Failed to verify update - could not decode tasks')
                    TriggerClientEvent('QBCore:Notify', src, ' Progress may have been updated but verification failed', 'warning')
                end
            else
                debugPrint('  Verification query failed')
            end

        else
            debugPrint('  Adding to current progress:', amount, '+', currentProgress, '=', (currentProgress + amount))
            GangDB:progressTask(tonumber(gangId), taskKey, amount)
            TriggerClientEvent('QBCore:Notify', src, (' Added %s to gang %s task "%s"'):format(tostring(amount), tostring(gangId), taskKey), 'success')
        end

        debugPrint('  Gang progress update completed')

    -- Check and automatically set official status if all tasks are complete
    if overwrite then
        debugPrint('  Checking if gang should become official...')
        local updatedTasks = currentTasks
        updatedTasks[taskKey] = amount

        -- Check if all required tasks are now complete
        local tasksComplete = true
        local requiredTasks = Config.GangTasks or {}
        debugPrint('  Checking', #requiredTasks, 'required tasks for official status')

        for _, taskConfig in ipairs(requiredTasks) do
            local currentValue = updatedTasks[taskConfig.key] or 0
            local requiredValue = taskConfig.target or 0

            debugPrint('  Task', taskConfig.key, ':', currentValue, '/', requiredValue)

            if currentValue < requiredValue then
                tasksComplete = false
                break
            end
        end

        if tasksComplete then
            debugPrint('  All tasks complete! Gang is now OFFICIAL')
            TriggerClientEvent('QBCore:Notify', src, (' Gang %s is now OFFICIAL!'):format(tostring(gangId)), 'success', 7000)
        else
            debugPrint('  Tasks incomplete, gang remains unofficial')
        end
    end

        -- Force refresh gang data for ALL members of this gang
        debugPrint('  Force refreshing gang data for all members...')
        local membersQuery = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', {tonumber(gangId)})
        if membersQuery then
            debugPrint('  Found', #membersQuery, 'gang members to refresh')

            for _, member in ipairs(membersQuery) do
                -- Find the player source for each member
                for _, playerSrc in ipairs(GetPlayers()) do
                    local player = QBCore.Functions.GetPlayer(tonumber(playerSrc))
                    if player and player.PlayerData.citizenid == member.identifier then
                        debugPrint('  Refreshing for player:', GetPlayerName(tonumber(playerSrc)), 'CID:', member.identifier)

                        -- Check if all tasks are now complete
                        local gangData = GangDB:getSelfGang(tonumber(playerSrc))
                        if gangData then
                            debugPrint('  Gang data retrieved for player, official status:', tostring(gangData.official))
                            if gangData.official then
                                debugPrint('  Gang is now OFFICIAL!')
                                TriggerClientEvent('QBCore:Notify', playerSrc, ' Congratulations! Your gang is now OFFICIAL!', 'success', 7000)
                            end
                        end

                        TriggerClientEvent('gc:refreshGangData', tonumber(playerSrc))
                        debugPrint('  Sent refresh event to player')
                        break
                    end
                end
            end
        else
            debugPrint('  No members found for gang', gangId)
        end

    else
        TriggerClientEvent('QBCore:Notify', src, ' You don\'t have permission to use this command', 'error')
    end
end, false)

-- === ZONE CAPTURE EVENT HANDLERS ===

-- Handle zone capture start
RegisterNetEvent('gc:startCapture')
AddEventHandler('gc:startCapture', function(zoneId)
    local src = source
    debugPrint('Zone capture started by:', GetPlayerName(src), 'for zone:', zoneId)

    local context, reason = getFactionContext(src)
    if not context then
        if reason == 'no_player' then
            TriggerClientEvent('QBCore:Notify', src, 'Player not found', 'error')
        else
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang or police faction', 'error')
        end
        return
    end

    if context.kind == 'gang' and not GangDB:hasPerm(context.gangData.id, src, 'capture_zone') then
        TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to capture zones', 'error')
        return
    end

    if not isPlayerArmed(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You must have a gun in your hand to capture this zone.', 'error')
        return
    end

    local captureBy = context.ownerKey
    debugPrint('Attempting capture by:', captureBy, 'for source:', src)

    -- Start the capture process
    if Zones and Zones.startCapture then
        local ok, result = Zones:startCapture(zoneId, captureBy, src)
        if ok then
            local captureDuration = (type(result) == 'table' and tonumber(result.duration)) or (Config.CaptureDuration or 1)
            TriggerClientEvent('gc:startCaptureProgress', src, captureDuration, zoneId)
            TriggerClientEvent('QBCore:Notify', src, 'Capture started! Stay in the zone for ' .. captureDuration .. ' seconds', 'success')
            debugPrint(' Capture started for zone:', zoneId, 'by:', captureBy)
        else
            debugPrint(' Capture failed to start - reason:', tostring(result))
            TriggerClientEvent('QBCore:Notify', src, 'Could not start capture: ' .. tostring(result or 'unknown'), 'error')
        end
    else
        debugPrint(' Zones module not available')
        TriggerClientEvent('QBCore:Notify', src, 'Zone capture system not available', 'error')
    end
end)

-- Handle truck unload start (timer)
RegisterNetEvent('gc:startUnload')
AddEventHandler('gc:startUnload', function(zoneId)
    local src = source
    debugPrint('Truck unload start request by:', GetPlayerName(src), 'for zone:', zoneId)

    local context, reason = getFactionContext(src)
    if not context then
        if reason == 'no_player' then
            TriggerClientEvent('QBCore:Notify', src, 'Player not found', 'error')
        else
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang or police faction', 'error')
        end
        return
    end

    if context.kind == 'gang' then
        if not GangDB:hasPerm(context.gangData.id, src, 'start_mission') then
            TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to unload trucks', 'error')
            return
        end

        if not context.gangData.official then
            TriggerClientEvent('QBCore:Notify', src, 'Your gang must be OFFICIAL to unload trucks!', 'error')
            return
        end
    end

    if Zones and Zones.isTruckZone and not Zones:isTruckZone(zoneId) then
        TriggerClientEvent('QBCore:Notify', src, 'Truck missions are disabled for this zone', 'error')
        return
    end

    local allowAnyOwner = false

    if Zones and Zones.startUnload then
        local success, unloadReason = Zones:startUnload(zoneId, src, context.ownerKey, Config.UnloadTimer, allowAnyOwner)
        if success then
            setUnloadSession(src, zoneId, Config.UnloadTimer)
            TriggerClientEvent('gc:startUnloadProgress', src, Config.UnloadTimer, zoneId)
            debugPrint('Truck unload started for zone:', zoneId, 'owner:', context.ownerKey, 'allowAnyOwner:', allowAnyOwner)
        else
            debugPrint('Truck unload start failed:', unloadReason)
            if unloadReason == 'not_owner' then
                TriggerClientEvent('QBCore:Notify', src, 'You must capture and own this zone before unloading the truck.', 'error')
            else
                TriggerClientEvent('QBCore:Notify', src, 'Cannot unload truck here: ' .. (unloadReason or 'unknown error'), 'error')
            end
        end
    else
        debugPrint('Zones.startUnload not available')
        TriggerClientEvent('QBCore:Notify', src, 'Unload system not available', 'error')
    end
end)

RegisterNetEvent('gc:cancelUnload')
AddEventHandler('gc:cancelUnload', function(zoneId)
    local src = source
    clearUnloadSession(src, zoneId)
    if Zones and Zones.cancelUnload then
        Zones:cancelUnload(zoneId, src, nil)
    end
end)

-- Handle truck unloading (called after progress bar completes)
RegisterNetEvent('gc:unloadTruck')
AddEventHandler('gc:unloadTruck', function(zoneId)
    local src = source
    debugPrint('Truck unload completion by:', GetPlayerName(src), 'for zone:', zoneId)

    local context, reason = getFactionContext(src)
    if not context then
        if reason == 'no_player' then
            TriggerClientEvent('QBCore:Notify', src, 'Player not found', 'error')
        else
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang or police faction', 'error')
        end
        return
    end

    if context.kind == 'gang' then
        if not GangDB:hasPerm(context.gangData.id, src, 'start_mission') then
            TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to unload trucks', 'error')
            return
        end

        if not context.gangData.official then
            clearUnloadSession(src, zoneId)
            TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
            TriggerClientEvent('QBCore:Notify', src, 'Your gang must be OFFICIAL to unload trucks!', 'error')
            return
        end
    end

    local session = getUnloadSession(src, zoneId)
    if not session then
        TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
        TriggerClientEvent('QBCore:Notify', src, 'No active unloading timer found', 'error')
        return
    end

    local now = os.time()
    if now < (tonumber(session.endsAt) or 0) then
        local secondsLeft = math.max(1, (tonumber(session.endsAt) or now) - now)
        TriggerClientEvent('QBCore:Notify', src, ('Unloading still in progress (%ds remaining).'):format(secondsLeft), 'error')
        return
    end

    local unloading = Zones and Zones.getUnloading(zoneId)
    if unloading and tonumber(unloading.capper) ~= tonumber(src) then
        TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
        TriggerClientEvent('QBCore:Notify', src, 'Another player is handling this unload.', 'error')
        return
    end

    local allowAnyOwner = false
    local statesBeforeUnload = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local zoneStateBeforeUnload = statesBeforeUnload and statesBeforeUnload[zoneId] or nil
    local unloadingTruckNetId = zoneStateBeforeUnload and zoneStateBeforeUnload.truckNetId or nil

        if Zones and Zones.onTruckUnloaded then
            if Zones:onTruckUnloaded(zoneId, context.ownerKey, 0, allowAnyOwner) then
                if Zones and Zones.onTruckTurnedIn then
                    local finalized = Zones:onTruckTurnedIn(zoneId, context.ownerKey, allowAnyOwner)
                    if not finalized then
                        debugPrint('Immediate truck finalization failed for zone:', zoneId, 'owner:', context.ownerKey)
                    end
                end
                clearUnloadSession(src, zoneId)
                TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
            TriggerClientEvent('QBCore:Notify', src, 'Truck unloaded successfully.', 'success')
            if GangProgression and GangProgression.onTruckUnloaded then
                GangProgression:onTruckUnloaded(src, zoneId)
            end
            debugPrint('Truck unloaded for zone:', zoneId, 'owner:', context.ownerKey)

            -- Despawn truck immediately after successful unload.
            if unloadingTruckNetId then
                debugPrint('Unload cleanup dispatch for truck netId:', unloadingTruckNetId, 'zone:', zoneId)
                TriggerClientEvent('gc:removeTruckBlip', -1, unloadingTruckNetId)
                TriggerClientEvent('gc:deleteTruckVehicle', -1, unloadingTruckNetId)
                local unloadEntity = NetworkGetEntityFromNetworkId(unloadingTruckNetId)
                if unloadEntity and unloadEntity ~= 0 then
                    DeleteEntity(unloadEntity)
                end
                if Zones and Zones.onTruckSpawned then
                    Zones:onTruckSpawned(zoneId, nil)
                end
                clearActiveTestTruck(unloadingTruckNetId)
                clearActiveGlobalTruck(zoneId, true)
                debugPrint('Truck despawned after unload:', unloadingTruckNetId, 'zone:', zoneId)

                -- Race-safety resend: if any delayed create event arrives, clear visuals again.
                local cleanupNetId = unloadingTruckNetId
                local cleanupZoneId = tostring(zoneId or '')
                CreateThread(function()
                    Wait(1500)
                    TriggerClientEvent('gc:removeTruckBlip', -1, cleanupNetId)
                    if cleanupZoneId ~= '' then
                        TriggerClientEvent('gc:removeTruckBlipsForZone', -1, cleanupZoneId)
                    end
                end)
            end
            -- Safety cleanup for any stale client blips tied to this zone.
            TriggerClientEvent('gc:removeTruckBlipsForZone', -1, zoneId)

            -- Grant mission rewards: Random weapons and cash
            local player = context.player
            if player then
                if Config.TruckMissionRewards and Config.TruckMissionRewards.enableRandomWeapons then
                    local weaponsGiven = 0
                    local minWeapons = tonumber(Config.TruckMissionRewards.weaponCountMin) or 5
                    local maxWeapons = tonumber(Config.TruckMissionRewards.weaponCountMax) or 10
                    if maxWeapons < minWeapons then
                        maxWeapons = minWeapons
                    end

                    local weaponPool = Config.AssaultWeaponLoot or {}
                    local weaponCount = math.random(minWeapons, maxWeapons)

                    for i = 1, weaponCount do
                        if #weaponPool > 0 then
                            local totalWeight = 0
                            for _, weaponItem in ipairs(weaponPool) do
                                totalWeight = totalWeight + (weaponItem.weight or 1)
                            end

                            local random = math.random(1, totalWeight)
                            local cumulative = 0
                            local selectedWeapon = nil

                            for _, weaponItem in ipairs(weaponPool) do
                                cumulative = cumulative + (weaponItem.weight or 1)
                                if random <= cumulative then
                                    selectedWeapon = weaponItem.name
                                    break
                                end
                            end

                            if selectedWeapon then
                                local added = player.Functions.AddItem(selectedWeapon, 1)
                                if added ~= false then
                                    weaponsGiven = weaponsGiven + 1
                                end
                            end
                        end
                    end

                    if weaponsGiven > 0 then
                        TriggerClientEvent('QBCore:Notify', src, ('Received %d assault rifle(s)!'):format(weaponsGiven), 'success')
                    end
                end

                local cashAmount = (Config.TruckMissionRewards and Config.TruckMissionRewards.cashAmount) or 20000
                if context.kind == 'gang' then
                    if Zones and Zones.applySpecialRevenue then
                        Zones:applySpecialRevenue(zoneId, context.gangData.id, cashAmount, 'truck_unload', 'truck')
                    else
                        GangDB:addZoneIncome(context.gangData.id, cashAmount)
                    end

                    if Zones and Zones.addCampaignInfluence then
                        local zoneCfg = getZoneConfig(zoneId) or {}
                        local specialCfg = zoneCfg.specialTerritory or {}
                        local campaignCfg = Config.CartelCampaign or {}
                        local influence = tonumber(specialCfg.truckInfluence or campaignCfg.TruckInfluence) or 0
                        if influence > 0 then
                            Zones:addCampaignInfluence(zoneId, context.gangData.id, influence, 'truck_unload')
                        end
                    end

                    GangDB:addLog(context.gangData.id, GetPlayerName(src) .. ' completed truck mission (+$' .. cashAmount .. ' to gang bank)')
                    TriggerClientEvent('QBCore:Notify', src, ('Cargo sold! $%s added to gang bank'):format(cashAmount), 'success')
                else
                    player.Functions.AddMoney('bank', cashAmount, 'cartel-truck-mission')
                    TriggerClientEvent('QBCore:Notify', src, ('Mission payout: $%s added to your bank'):format(cashAmount), 'success')
                end
            else
                TriggerClientEvent('QBCore:Notify', src, 'Failed to process rewards - player not found', 'error')
            end
        else
            clearUnloadSession(src, zoneId)
            TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
            TriggerClientEvent('QBCore:Notify', src, 'Cannot unload truck here', 'error')
        end
    else
        clearUnloadSession(src, zoneId)
        TriggerClientEvent('gc:stopUnloadProgress', src, zoneId)
        debugPrint('Zones.onTruckUnloaded not available')
    end
end)

RegisterNetEvent('gc:startDrugZoneMission')
AddEventHandler('gc:startDrugZoneMission', function(zoneId)
    local src = source
    local missionCfg = getDrugMissionConfig()
    if missionCfg.Enabled ~= true then
        TriggerClientEvent('QBCore:Notify', src, 'Cartel drug missions are disabled.', 'error')
        return
    end

    local targetZoneId = getDrugMissionZoneId()
    local requestedZoneId = tostring(zoneId or '')
    if requestedZoneId == '' then
        requestedZoneId = targetZoneId
    end
    if requestedZoneId ~= targetZoneId then
        TriggerClientEvent('QBCore:Notify', src, 'Drug missions are only available at the drug territory.', 'error')
        return
    end

    local context, reason = getFactionContext(src)
    if not context or context.kind ~= 'gang' then
        TriggerClientEvent('QBCore:Notify', src, reason == 'no_player' and 'Player not found' or 'You must be in a gang to run cartel drug missions.', 'error')
        return
    end

    if not GangDB:hasPerm(context.gangData.id, src, 'start_mission') then
        TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to start missions.', 'error')
        return
    end

    if missionCfg.RequireOfficialGang ~= false and not context.gangData.official then
        TriggerClientEvent('QBCore:Notify', src, 'Your gang must be OFFICIAL to run cartel drug missions!', 'error')
        return
    end

    local states = Zones and Zones.getAllStates and Zones:getAllStates() or {}
    local zoneState = states[requestedZoneId]
    if not zoneState or tostring(zoneState.owner or 'neutral') ~= tostring(context.gangData.id) then
        TriggerClientEvent('QBCore:Notify', src, 'Your gang must control the drug territory to run this mission.', 'error')
        return
    end

    if not isPlayerInZone(src, requestedZoneId) then
        TriggerClientEvent('QBCore:Notify', src, 'Stay inside the drug territory to start this mission.', 'error')
        return
    end

    local gangKey = tostring(context.gangData.id)
    local now = os.time()
    local cooldown = math.max(0, math.floor(tonumber(missionCfg.CooldownSeconds) or 0))
    local nextAt = tonumber(drugZoneMissionCooldowns[gangKey]) or 0
    if nextAt > now then
        TriggerClientEvent('QBCore:Notify', src, ('Cartel mission cooldown: %ds remaining.'):format(nextAt - now), 'error')
        return
    end

    if activeDrugZoneMissions[src] then
        TriggerClientEvent('QBCore:Notify', src, 'You already have an active cartel mission.', 'error')
        return
    end

    local missionDef = getRandomDrugMissionDefinition()
    local missionKind = tostring(missionDef.kind or 'gather')
    local label = tostring(missionDef.label or 'Run cartel drug operation')
    local returnCoords = getDrugMissionReturnCoords(requestedZoneId)
    local vehicleNetId = nil

    if missionKind == 'vehicle' then
        local spawnCoords = vectorFromConfig(missionDef.spawn)
        if not spawnCoords then
            TriggerClientEvent('QBCore:Notify', src, 'Drug mission vehicle spawn is not configured.', 'error')
            return
        end

        vehicleNetId = spawnTruckOnServer(missionDef.vehicleModel or missionCfg.VehicleModel or 'speedo', spawnCoords, headingFromConfig(missionDef.spawn, missionDef.heading))
        if not vehicleNetId then
            TriggerClientEvent('QBCore:Notify', src, 'Could not spawn the drug mission vehicle.', 'error')
            return
        end
    elseif missionKind == 'gather' then
        if not vectorFromConfig(missionDef.pickup) then
            TriggerClientEvent('QBCore:Notify', src, 'Drug mission pickup is not configured.', 'error')
            return
        end
    else
        missionKind = 'gather'
    end

    activeDrugZoneMissions[src] = {
        zoneId = requestedZoneId,
        gangId = gangKey,
        label = label,
        kind = missionKind,
        missionId = tostring(missionDef.id or label),
        startedAt = now,
        vehicleNetId = vehicleNetId,
        cargoLabel = tostring(missionDef.cargoLabel or 'drug cargo'),
        pickupCollected = missionKind == 'vehicle',
        returnCoords = returnCoords,
        vehicleCoords = vectorFromConfig(missionDef.spawn)
    }
    drugZoneMissionCooldowns[gangKey] = now + cooldown

    TriggerClientEvent('gc:startDrugZoneMissionClient', src, {
        zoneId = requestedZoneId,
        kind = missionKind,
        label = label,
        vehicleNetId = vehicleNetId,
        vehicleCoords = vectorFromConfig(missionDef.spawn),
        cargoLabel = activeDrugZoneMissions[src].cargoLabel,
        pickupLabel = tostring(missionDef.pickupLabel or 'package'),
        pickupCoords = vectorFromConfig(missionDef.pickup),
        returnCoords = returnCoords,
        collectSeconds = tonumber(missionDef.collectSeconds) or tonumber(missionCfg.CollectSeconds) or 8,
        pickupRadius = tonumber(missionCfg.PickupRadius) or 3.0,
        returnRadius = tonumber(missionCfg.VehicleReturnRadius) or 18.0
    })

    if missionKind == 'vehicle' then
        TriggerClientEvent('QBCore:Notify', src, ('Cartel mission started. Pick up the loaded %s and bring it back.'):format(tostring(missionDef.vehicleModel or 'vehicle')), 'primary')
    else
        TriggerClientEvent('QBCore:Notify', src, 'Cartel mission started. Collect the package and bring it back.', 'primary')
    end
end)

RegisterNetEvent('gc:cancelDrugZoneMission')
AddEventHandler('gc:cancelDrugZoneMission', function(zoneId)
    clearDrugZoneMission(source, zoneId)
end)

RegisterNetEvent('gc:collectDrugZoneMissionPickup')
AddEventHandler('gc:collectDrugZoneMissionPickup', function(zoneId)
    local src = source
    local session = getDrugZoneMissionSession(src, zoneId)
    if not session or tostring(session.zoneId or '') ~= tostring(zoneId or '') then
        TriggerClientEvent('QBCore:Notify', src, 'No active cartel pickup found.', 'error')
        return
    end

    if tostring(session.kind or '') ~= 'gather' then
        return
    end

    session.pickupCollected = true
    TriggerClientEvent('gc:drugZoneMissionPickupCollected', src, session.zoneId)
    TriggerClientEvent('QBCore:Notify', src, 'Package collected. Bring it back to the drug yard.', 'success')
end)

RegisterNetEvent('gc:completeDrugZoneMission')
AddEventHandler('gc:completeDrugZoneMission', function(zoneId)
    local src = source
    local session, sessionOwnerSrc = getDrugZoneMissionSession(src, zoneId)
    if not session or tostring(session.zoneId or '') ~= tostring(zoneId or '') then
        TriggerClientEvent('gc:stopDrugZoneMissionProgress', src, zoneId)
        TriggerClientEvent('QBCore:Notify', src, 'No active cartel mission found.', 'error')
        return
    end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        TriggerClientEvent('QBCore:Notify', src, 'Mission failed: player not found.', 'error')
        return
    end

    local context = getFactionContext(src)
    if not context or context.kind ~= 'gang' or tostring(context.gangData.id) ~= tostring(session.gangId) then
        clearDrugZoneMission(sessionOwnerSrc or src, session.zoneId)
        TriggerClientEvent('gc:stopDrugZoneMissionProgress', src, session.zoneId)
        TriggerClientEvent('QBCore:Notify', src, 'Mission failed: gang ownership changed.', 'error')
        return
    end

    local states = Zones and Zones.getAllStates and Zones:getAllStates() or {}
    local zoneState = states[session.zoneId]
    if not zoneState or tostring(zoneState.owner or 'neutral') ~= tostring(session.gangId) then
        clearDrugZoneMission(sessionOwnerSrc or src, session.zoneId)
        TriggerClientEvent('gc:stopDrugZoneMissionProgress', src, session.zoneId)
        TriggerClientEvent('QBCore:Notify', src, 'Mission failed: your gang no longer controls the drug territory.', 'error')
        return
    end

    local returnCoords = session.returnCoords or getDrugMissionReturnCoords(session.zoneId)
    local returnRadius = tonumber((getDrugMissionConfig() or {}).VehicleReturnRadius) or 18.0
    if returnCoords and #(GetEntityCoords(ped) - returnCoords) > returnRadius then
        TriggerClientEvent('QBCore:Notify', src, 'Bring the mission back to the drug yard turn-in point.', 'error')
        return
    end

    if tostring(session.kind or '') == 'vehicle' then
        local missionNetId = tonumber(session.vehicleNetId)
        local vehicle = GetVehiclePedIsIn(ped, false)
        if not vehicle or vehicle == 0 then
            TriggerClientEvent('QBCore:Notify', src, 'You must be driving the loaded drug vehicle.', 'error')
            return
        end

        if GetPedInVehicleSeat(vehicle, -1) ~= ped then
            TriggerClientEvent('QBCore:Notify', src, 'You must be the driver to turn in the drug vehicle.', 'error')
            return
        end

        if not missionNetId or NetworkGetNetworkIdFromEntity(vehicle) ~= missionNetId then
            TriggerClientEvent('QBCore:Notify', src, 'This is not the loaded drug vehicle.', 'error')
            return
        end
    elseif session.pickupCollected ~= true then
        TriggerClientEvent('QBCore:Notify', src, 'Collect the mission package first.', 'error')
        return
    end

    local missionCfg = getDrugMissionConfig()
    local campaignCfg = Config.CartelCampaign or {}
    local reward = math.max(0, math.floor(tonumber(missionCfg.RewardCash) or 0))
    local influence = math.max(0, math.floor(tonumber(missionCfg.Influence or campaignCfg.DrugMissionInfluence) or 0))

    if reward > 0 then
        if Zones and Zones.applySpecialRevenue then
            Zones:applySpecialRevenue(session.zoneId, session.gangId, reward, 'drug_zone_mission', 'mission')
        else
            GangDB:addZoneIncome(session.gangId, reward)
        end
    end

    if influence > 0 and Zones and Zones.addCampaignInfluence then
        Zones:addCampaignInfluence(session.zoneId, session.gangId, influence, 'drug_zone_mission')
    end

    if GangDB and GangDB.addLog then
        GangDB:addLog(session.gangId, ('%s completed drug territory mission "%s" (+$%d, +%d influence)'):format(GetPlayerName(src) or ('ID ' .. tostring(src)), tostring(session.label or 'Drug Mission'), reward, influence))
    end

    clearDrugZoneMission(sessionOwnerSrc or src, session.zoneId)
    TriggerClientEvent('gc:finishDrugZoneMissionClient', src, session.zoneId)
    TriggerClientEvent('QBCore:Notify', src, ('Drug mission complete. $%d cartel revenue generated.'):format(reward), 'success')
end)

-- Handle truck mission start
RegisterNetEvent('gc:startTruckMission')
AddEventHandler('gc:startTruckMission', function(zoneId)
    local src = source
    if Config.GlobalTruckMissions and Config.GlobalTruckMissions.Enabled then
        TriggerClientEvent('QBCore:Notify', src, 'Truck missions are automatic on a timed interval. Watch for the global truck alert.', 'primary')
        return
    end

    local context, reason = getFactionContext(src)
    if not context then
        if reason == 'no_player' then
            TriggerClientEvent('QBCore:Notify', src, 'Player not found', 'error')
        else
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang or police faction', 'error')
        end
        return
    end

    if context.kind == 'gang' then
        if not GangDB:hasPerm(context.gangData.id, src, 'start_mission') then
            TriggerClientEvent('QBCore:Notify', src, 'You don\'t have permission to start truck missions', 'error')
            return
        end

        if not context.gangData.official then
            TriggerClientEvent('QBCore:Notify', src, 'Your gang must be OFFICIAL to start truck missions!', 'error')
            return
        end
    end

    if Zones and Zones.isTruckZone and not Zones:isTruckZone(zoneId) then
        TriggerClientEvent('QBCore:Notify', src, 'Truck missions are disabled for this zone', 'error')
        return
    end

    local zoneDef = getZoneConfig(zoneId)
    if not zoneDef then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid zone for truck mission', 'error')
        return
    end

    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local zoneState = states and states[zoneId] or nil
    if zoneState and zoneState.truckNetId then
        TriggerClientEvent('QBCore:Notify', src, 'Truck mission already active for this zone', 'error')
        return
    end

    if context.kind == 'gang' and zoneState and tostring(zoneState.owner) ~= tostring(context.ownerKey) then
        TriggerClientEvent('QBCore:Notify', src, 'Your gang doesn\'t own this zone', 'error')
        return
    end

    local model = (Zones and Zones.getZoneTruckModel and Zones:getZoneTruckModel(zoneId)) or zoneDef.truckModel or 'mule'
    if Zones and Zones.onTruckSpawned then
        local spawnCoords = zoneDef.truckSpawn or zoneDef.center
        local spawnHeading = tonumber(zoneDef.truckSpawnHeading) or 0.0
        local netId, spawnErr = spawnTruckOnServer(model, spawnCoords, spawnHeading)
        if not netId then
            TriggerClientEvent('QBCore:Notify', src, ('Truck spawn failed: %s'):format(tostring(spawnErr or 'unknown')), 'error')
            return
        end

        Zones:onTruckSpawned(zoneId, netId)
        TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, zoneId, 'Truck Mission', spawnCoords)
        TriggerClientEvent('QBCore:Notify', src, 'Truck mission started! Load the truck and drive to the flagpole to complete.', 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, 'Truck system not available', 'error')
    end
end)

-- Server-only hook: TriggerEvent('gc:majorRobberyPayout', grossAmount, 'bank'|'jewelry'|...)
AddEventHandler('gc:majorRobberyPayout', function(grossAmount, meta)
    local src = source
    if src and tonumber(src) and tonumber(src) > 0 then
        print(('[Gangs] Blocked client-triggered gc:majorRobberyPayout from %s'):format(src))
        return
    end

    if not Zones or not Zones.registerMajorRobberyPayout then
        return
    end

    local ok, info = Zones:registerMajorRobberyPayout(grossAmount, meta)
    if Config.Debug then
        debugPrint('Major robbery payout hook:', tostring(ok), info)
    end
end)

-- Server-only hook:
-- TriggerEvent('gc:majorRobberyLootPayout', lootEntries, 'bank'|'jewelry'|..., options)
-- lootEntries supports:
--  - array entries: { item='goldbar', amount=20, unitValue=30000 }
--  - map entries: { goldbar = 20, rolex = 5 } with options.itemValues map for unit values
AddEventHandler('gc:majorRobberyLootPayout', function(lootEntries, meta, options)
    local src = source
    if src and tonumber(src) and tonumber(src) > 0 then
        print(('[Gangs] Blocked client-triggered gc:majorRobberyLootPayout from %s'):format(src))
        return
    end

    if not Zones or not Zones.registerMajorRobberyLootPayout then
        return
    end

    local ok, info = Zones:registerMajorRobberyLootPayout(lootEntries, meta, options)
    if Config.Debug then
        debugPrint('Major robbery loot payout hook:', tostring(ok), info)
    end
end)

-- Handle truck vehicle spawn confirmation from client
RegisterServerEvent('gc:truckVehicleSpawned')
AddEventHandler('gc:truckVehicleSpawned', function(zoneId, netId, spawnCoords)
    local src = source
    debugPrint('Truck vehicle spawn confirmed from client - Zone:', zoneId, 'NetID:', netId, 'Source:', src)

    local pendingGlobal = pendingGlobalTruckSpawns[zoneId]
    if pendingGlobal then
        if tonumber(src) ~= tonumber(pendingGlobal.hostSrc) then
            debugPrint('Ignoring truck spawn confirmation from unexpected source:', src)
            return
        end

        pendingGlobalTruckSpawns[zoneId] = nil
        if pendingGlobal.spawnIndex and pendingGlobalTruckSpawnsByIndex[pendingGlobal.spawnIndex] == zoneId then
            pendingGlobalTruckSpawnsByIndex[pendingGlobal.spawnIndex] = nil
        end

        local info = {
            zoneId = tostring(zoneId),
            netId = netId,
            typeId = tostring(pendingGlobal.typeId or ''),
            typeLabel = tostring(pendingGlobal.label or 'Truck'),
            targetZoneLabel = tostring(pendingGlobal.targetZoneLabel or zoneId),
            spawnIndex = tonumber(pendingGlobal.spawnIndex) or 0,
            spawnedAt = os.time()
        }
        registerActiveGlobalTruck(info)

        if Zones and Zones.onTruckSpawned then
            Zones:onTruckSpawned(zoneId, netId)
        end

        local spawnCoordsResolved = nil
        local spIndex = tonumber(info.spawnIndex) or 0
        local spList = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
        if spIndex > 0 and spList[spIndex] and spList[spIndex].coords then
            spawnCoordsResolved = spList[spIndex].coords
        end
        if not spawnCoordsResolved and spawnCoords and spawnCoords.x then
            spawnCoordsResolved = spawnCoords
        end
        TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, zoneId, info.typeLabel, spawnCoordsResolved)
        notifyAllPlayers(('%s Truck is live. Deliver to %s and unload it.'):format(
            tostring(info.typeLabel or 'Truck'),
            tostring(info.targetZoneLabel or zoneId)
        ), 'primary')
        return
    end

    -- Test truck flow
    local pendingTest = pendingTestTruckSpawns[zoneId]
    if pendingTest then
        pendingTestTruckSpawns[zoneId] = nil
        if pendingTest.spawnIndex and pendingTestTruckSpawnsByIndex[pendingTest.spawnIndex] == zoneId then
            pendingTestTruckSpawnsByIndex[pendingTest.spawnIndex] = nil
        end
        if Zones and Zones.onTruckSpawned then
            Zones:onTruckSpawned(zoneId, netId)
        end
        registerActiveTestTruck(pendingTest.typeId, zoneId, pendingTest.spawnIndex, netId, pendingTest.label)
        local testCoords = nil
        local spIndex = tonumber(pendingTest.spawnIndex) or 0
        local spList = (Config.GlobalTruckMissions and Config.GlobalTruckMissions.SpawnPoints) or {}
        if spIndex > 0 and spList[spIndex] and spList[spIndex].coords then
            testCoords = spList[spIndex].coords
        end
        if not testCoords and spawnCoords and spawnCoords.x then
            testCoords = spawnCoords
        end
        TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, zoneId, pendingTest.label, testCoords)
        debugPrint('Test truck spawned:', pendingTest.typeId, 'zone:', zoneId, 'netId:', netId)
        return
    end

    -- Manual/fallback mission flow
    if Zones.onTruckSpawned then
        Zones:onTruckSpawned(zoneId, netId)
        TriggerClientEvent('gc:createTruckBlipFromNetId', -1, netId, zoneId, 'Truck Mission')
    end
end)

RegisterNetEvent('gc:createTruckBlipPlaceholder', function(zoneId, label)
    debugPrint('Received placeholder blip request - waiting for real netID')
end)

RegisterNetEvent('gc:requestActiveTruckBlips', function()
    local src = source
    local count = syncActiveTruckBlipsToPlayer(src)
    if Config.Debug then
        debugPrint('Handled gc:requestActiveTruckBlips for source:', src, 'count:', count)
    end
end)

-- Notify all players of messages
RegisterNetEvent('gc:notifyAll')
AddEventHandler('gc:notifyAll', function(message)
    -- Only send to all players if sent from server (src == 0) to prevent spam
    if source == 0 then
        TriggerClientEvent('QBCore:Notify', -1, message, 'info')
    end
end)

-- Mission ready notification
RegisterNetEvent('gc:missionReadyComplete')
AddEventHandler('gc:missionReadyComplete', function(zoneId, gangId)
    debugPrint('Mission ready notification for zone:', zoneId, 'gang:', gangId)

    if GangDB then
        -- Find gang members and notify them
        if GangDB.getMembers then
            -- This would need to be implemented to notify gang members when mission is ready
            debugPrint('TODO: Notify gang members that mission is ready for zone:', zoneId)
        end
    end
end)

-- Handle truck mission completion (turn in after defense)
RegisterNetEvent('gc:missionComplete')
AddEventHandler('gc:missionComplete', function(zoneId)
    local src = source
    debugPrint('Truck mission complete turn-in by:', GetPlayerName(src), 'for zone:', zoneId)

    local context, reason = getFactionContext(src)
    if not context then
        if reason == 'no_player' then
            TriggerClientEvent('QBCore:Notify', src, 'Player not found', 'error')
        else
            TriggerClientEvent('QBCore:Notify', src, 'You are not in a gang or police faction', 'error')
        end
        return
    end

    local globalInfo = globalTruckMissions[tostring(zoneId)]
    local allowAnyOwner = false
    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local zoneState = states and states[zoneId] or nil
    local truckNetId = zoneState and zoneState.truckNetId or nil

    if Zones and Zones.canTurnInTruck and Zones.canTurnInTruck(zoneId, context.ownerKey, allowAnyOwner) then
        if Zones:onTruckTurnedIn(zoneId, context.ownerKey, allowAnyOwner) then
            TriggerClientEvent('QBCore:Notify', src, 'Truck turned in! Zone is now available again.', 'success')
            if GangProgression and GangProgression.onTruckTurnedIn then
                GangProgression:onTruckTurnedIn(src, zoneId)
            end

            if truckNetId then
                TriggerClientEvent('gc:removeTruckBlip', -1, truckNetId)
                TriggerClientEvent('gc:deleteTruckVehicle', -1, truckNetId)
                local turnInEntity = NetworkGetEntityFromNetworkId(truckNetId)
                if turnInEntity and turnInEntity ~= 0 then
                    DeleteEntity(turnInEntity)
                end
            end
            -- Safety cleanup for stale zone-linked blips after turn-in.
            TriggerClientEvent('gc:removeTruckBlipsForZone', -1, zoneId)

            if globalInfo then
                notifyAllPlayers(('%s successfully secured the %s Truck at %s.'):format(
                    tostring(context.displayName or context.ownerKey),
                    tostring(globalInfo.typeLabel or 'truck'),
                    tostring(globalInfo.targetZoneLabel or zoneId)
                ), 'success')
                clearActiveGlobalTruck(zoneId, true)
            end
        else
            TriggerClientEvent('QBCore:Notify', src, 'Cannot turn in truck - conditions not met', 'error')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, 'Cannot turn in truck here', 'error')
    end
end)

RegisterNetEvent('gc:truckVehicleDestroyed')
AddEventHandler('gc:truckVehicleDestroyed', function(zoneId, netId)
    local reportedZoneId = tostring(zoneId or '')
    local reportedNetId = tonumber(netId) or 0
    local globalZoneId = nil
    local globalInfo = nil

    if reportedZoneId ~= '' then
        globalInfo = globalTruckMissions[reportedZoneId]
        if globalInfo then
            globalZoneId = reportedZoneId
        end
    end

    if not globalZoneId and reportedNetId > 0 then
        for activeZoneId, info in pairs(globalTruckMissions) do
            if tonumber(info.netId) == reportedNetId then
                globalZoneId = tostring(activeZoneId)
                globalInfo = info
                break
            end
        end
    end

    if globalZoneId then
        debugPrint('Truck destruction reported for global mission:', globalZoneId, 'netId:', reportedNetId)
        if reportedNetId > 0 then
            TriggerClientEvent('gc:removeTruckBlip', -1, reportedNetId)
            TriggerClientEvent('gc:deleteTruckVehicle', -1, reportedNetId)
        end
        TriggerClientEvent('gc:removeTruckBlipsForZone', -1, globalZoneId)
        if Zones and Zones.onTruckSpawned then
            Zones:onTruckSpawned(globalZoneId, nil)
        end
        clearActiveGlobalTruck(globalZoneId, true)
        notifyAllPlayers(('%s Truck was destroyed. It has been queued to respawn.'):format(
            tostring((globalInfo and globalInfo.typeLabel) or 'Truck')
        ), 'error')
        return
    end

    local testInfo = nil
    if reportedNetId > 0 then
        testInfo = activeTestTrucks[reportedNetId]
    end
    if testInfo then
        debugPrint('Truck destruction reported for test mission:', testInfo.zoneId, 'netId:', reportedNetId)
        TriggerClientEvent('gc:removeTruckBlip', -1, reportedNetId)
        if testInfo.zoneId then
            TriggerClientEvent('gc:removeTruckBlipsForZone', -1, testInfo.zoneId)
            if Zones and Zones.onTruckSpawned then
                Zones:onTruckSpawned(testInfo.zoneId, nil)
            end
        end
        clearActiveTestTruck(reportedNetId)
    end
end)

CreateThread(function()
    local autoCfg = Config.GlobalTruckMissions or {}
    if not autoCfg.Enabled then
        return
    end

    -- Cleanup any stale truck entities and state on resource start.
    if Zones and Zones.getAllStates then
        local states = Zones:getAllStates()
        if states then
            for zoneId, state in pairs(states) do
                if state and state.truckNetId then
                    local netId = state.truckNetId
                    TriggerClientEvent('gc:removeTruckBlip', -1, netId)
                    TriggerClientEvent('gc:deleteTruckVehicle', -1, netId)
                    TriggerClientEvent('gc:removeTruckBlipsForZone', -1, zoneId)
                    local staleEntity = NetworkGetEntityFromNetworkId(netId)
                    if staleEntity and staleEntity ~= 0 then
                        DeleteEntity(staleEntity)
                    end
                    if Zones.onTruckSpawned then
                        Zones:onTruckSpawned(zoneId, nil)
                    end
                    debugPrint('Cleanup: removed stale truck', netId, 'from zone', zoneId)
                end
            end
        end
    end
    clearGlobalTruckMissionState()
    primeGlobalTruckQueue()
    -- Ask clients to cleanup any leftover truck entities by model/area.
    TriggerClientEvent('gc:cleanupTruckEntities', -1, buildTruckCleanupPayload())

    refreshAutoTruckPresenceState('resource_start')
    spawnDueAutomaticTruckMissions()

    local intervalMs = 1000
    while true do
        Wait(intervalMs)
        spawnDueAutomaticTruckMissions()
    end
end)

CreateThread(function()
    while true do
        Wait(5000)

        for zoneId, pending in pairs(pendingGlobalTruckSpawns) do
            if pending and pending.createdAt and (os.time() - pending.createdAt) >= 120 then
                debugPrint('Clearing stale pending global truck spawn for zone:', zoneId)
                pendingGlobalTruckSpawns[zoneId] = nil
                if pending.spawnIndex and pendingGlobalTruckSpawnsByIndex[pending.spawnIndex] == zoneId then
                    pendingGlobalTruckSpawnsByIndex[pending.spawnIndex] = nil
                end
        if pending.typeId and pendingGlobalTruckTypes[pending.typeId] then
            pendingGlobalTruckTypes[pending.typeId] = nil
        end
                if Zones and Zones.onTruckSpawned then
                    Zones:onTruckSpawned(zoneId, nil)
                end
            end
        end

        -- Cleanup stale pending test spawns (no confirmation)
        for zoneId, pending in pairs(pendingTestTruckSpawns) do
            if pending and pending.createdAt and (os.time() - pending.createdAt) >= 120 then
                debugPrint('Clearing stale test truck spawn pending for zone:', zoneId)
                pendingTestTruckSpawns[zoneId] = nil
                if pending.spawnIndex and pendingTestTruckSpawnsByIndex[pending.spawnIndex] == zoneId then
                    pendingTestTruckSpawnsByIndex[pending.spawnIndex] = nil
                end
            end
        end

        local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
        local onlineCount = getOnlinePlayerCount()
        local serverEmpty = onlineCount <= 0
        for zoneId, info in pairs(globalTruckMissions) do
            local zoneState = states and states[zoneId] or nil
            local defenseActive = zoneState and zoneState.truckDefenseEndsAt and (zoneState.truckDefenseEndsAt > os.time())
            local netId = zoneState and zoneState.truckNetId or info.netId
            local entityMissing, entityDestroyed = isNetworkVehicleMissingOrDestroyed(netId)

            if pendingGlobalTruckSpawns[zoneId] then
                -- A spawn is in progress; keep mission state intact.
            elseif (entityMissing or entityDestroyed) and netId then
                if serverEmpty then
                    if Config.Debug then
                        debugPrint('Preserving active truck mission while server empty (vehicle unresolved):', zoneId, 'netId:', netId)
                    end
                else
                    debugPrint('Clearing stale active truck mission (vehicle missing or destroyed):', zoneId, 'netId:', netId, 'destroyed:', entityDestroyed)
                    if netId then
                        TriggerClientEvent('gc:removeTruckBlip', -1, netId)
                        TriggerClientEvent('gc:deleteTruckVehicle', -1, netId)
                    end
                    TriggerClientEvent('gc:removeTruckBlipsForZone', -1, zoneId)
                    if Zones and Zones.onTruckSpawned then
                        Zones:onTruckSpawned(zoneId, nil)
                    end
                    clearActiveGlobalTruck(zoneId, true)
                    if entityDestroyed and info and info.typeLabel then
                        notifyAllPlayers(('%s Truck was destroyed. It has been queued to respawn.'):format(
                            tostring(info.typeLabel or 'Truck')
                        ), 'error')
                    end
                end
            elseif not zoneState or ((not zoneState.truckNetId) and (not defenseActive)) then
                if serverEmpty then
                    if Config.Debug then
                        debugPrint('Preserving active truck mission while server empty (no zone truck id):', zoneId)
                    end
                else
                    debugPrint('Clearing stale active truck mission (no truck net ID on zone):', zoneId)
                    if netId then
                        TriggerClientEvent('gc:removeTruckBlip', -1, netId)
                    end
                    TriggerClientEvent('gc:removeTruckBlipsForZone', -1, zoneId)
                    clearActiveGlobalTruck(zoneId, true)
                end
            end
        end

        for netId, info in pairs(activeTestTrucks) do
            local entityMissing, entityDestroyed = isNetworkVehicleMissingOrDestroyed(netId)
            if entityMissing or entityDestroyed then
                if serverEmpty then
                    if Config.Debug then
                        debugPrint('Preserving test truck while server empty (vehicle unresolved):', netId, 'zone:', info and info.zoneId or 'unknown')
                    end
                else
                    debugPrint('Clearing stale test truck (vehicle missing or destroyed):', netId, 'zone:', info and info.zoneId or 'unknown', 'destroyed:', entityDestroyed)
                    TriggerClientEvent('gc:removeTruckBlip', -1, netId)
                    TriggerClientEvent('gc:deleteTruckVehicle', -1, netId)
                    if info and info.zoneId then
                        TriggerClientEvent('gc:removeTruckBlipsForZone', -1, info.zoneId)
                    end
                    if info and info.zoneId and Zones and Zones.onTruckSpawned then
                        Zones:onTruckSpawned(info.zoneId, nil)
                    end
                    clearActiveTestTruck(netId)
                end
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(5000)
        broadcastActiveTruckBlipCoords()
    end
end)

-- Session cleanup: prevent stale unload sessions from persisting across edge cases.
AddEventHandler('playerDropped', function()
    clearUnloadSessionsForSource(source)
    clearDrugZoneMission(source)
    spawnedAutoTruckPlayers[source] = nil
    refreshAutoTruckPresenceState('player_dropped')
end)

RegisterNetEvent('baseevents:onPlayerDied', function()
    clearUnloadSessionsForSource(source)
    clearDrugZoneMission(source)
end)

CreateThread(function()
    while true do
        Wait(60000)
        local now = os.time()
        for src, zoneMap in pairs(unloadSessions) do
            local keepSource = GetPlayerName(src) ~= nil
            if not keepSource then
                unloadSessions[src] = nil
            else
                for zoneId, session in pairs(zoneMap) do
                    if now > ((tonumber(session.endsAt) or now) + 600) then
                        zoneMap[zoneId] = nil
                    end
                end
                if next(zoneMap) == nil then
                    unloadSessions[src] = nil
                end
            end
        end
    end
end)

AddEventHandler('playerJoined', function()
    local src = source
    debugPrint('Player joined:', GetPlayerName(src))
    CreateThread(function()
        Wait(1000)
        syncActiveTruckBlipsToPlayer(src)
    end)
end)

RegisterNetEvent('gc:playerSpawnReady', function()
    local src = tonumber(source) or 0
    if src <= 0 or not GetPlayerName(src) then
        return
    end

    if not spawnedAutoTruckPlayers[src] then
        spawnedAutoTruckPlayers[src] = true
        refreshAutoTruckPresenceState('player_spawn_ready')
        if Config.Debug then
            debugPrint('Player marked spawn-ready for auto truck timer:', src, GetPlayerName(src))
        end
    end
end)

-- Paycheck timer thread
CreateThread(function()
    print('^2[Gangs]^7  Starting gang payroll timer...')

    while true do
        -- Wait for the configured interval (15 minutes default)
        local interval = (Config.GangPaycheckInterval or 15) * 60 * 1000 -- Convert to milliseconds
        Wait(interval)

        -- Process payroll if enabled
        if Config.GangPaycheckEnabled and GangDB then
                        print('^2[Gangs]^7  Testing gang progress update for gang ID 12')
            GangDB:setGangTaskProgress(12, 'members', 5)
            print('^2[Gangs]^7  Testing complete - checking gang 12 status')

            print('^2[Gangs]^7  Payroll timer triggered - processing gang payroll...')
            GangDB:processGangPayroll()

            -- Log completion
            local payrollInfo = GangDB:getPayrollInfo()
            print('^2[Gangs]^7 ' .. (' Next payroll in %d minutes (base pay: $%d, player scaling: %s)')
                :format(payrollInfo.interval,
                        payrollInfo.basePay,
                        payrollInfo.scaleByPlayers and 'enabled' or 'disabled'))
        end
    end
end)

-- Immediate payroll command for testing
RegisterCommand('processpayroll', function(source, args, raw)
    if GangDB then
        print('^2[Gangs]^7  Manually processing gang payroll...')
        GangDB:processGangPayroll()
        TriggerClientEvent('QBCore:Notify', source, 'Gang payroll processed manually', 'success')
    else
        print('^2[Gangs]^7  GangDB not available')
        TriggerClientEvent('QBCore:Notify', source, 'Gang system not available', 'error')
    end
end, true)

-- Admin test command:
-- /spawngangtruck [drugs|weapons|nuclear]
RegisterCommand('spawngangtruck', function(source, args)
    local src = tonumber(source) or 0
    local requestedType = (args and args[1] and tostring(args[1]):lower()) or nil

    if requestedType and requestedType ~= '' then
        local ok, reason = spawnSingleTestTruckByType(requestedType)
        if ok then
            local msg = ('Spawned %s truck.'):format(requestedType)
            if src > 0 then
                TriggerClientEvent('QBCore:Notify', src, msg, 'success')
            else
                print(('[Gangs] %s'):format(msg))
            end
        else
            local msg = ('Failed to spawn truck: %s'):format(tostring(reason))
            if src > 0 then
                TriggerClientEvent('QBCore:Notify', src, msg, 'error')
            else
                print(('[Gangs] %s'):format(msg))
            end
        end
        return
    end

    -- No type provided: fall back to spawning all 3 test trucks.
    ExecuteCommand('gangspawntruck')
end, true)

-- Debug command for auto scheduler path:
-- /autotrucknow [drugs|weapons|nuclear]
RegisterCommand('autotrucknow', function(source, args)
    local src = tonumber(source) or 0
    local requestedType = (args and args[1] and tostring(args[1]):lower()) or nil
    local ok, reason = startAutomaticTruckMission(requestedType, true)

    if src > 0 then
        if ok then
            TriggerClientEvent('QBCore:Notify', src, 'Auto truck flow triggered successfully.', 'success')
        else
            TriggerClientEvent('QBCore:Notify', src, ('Auto truck failed: %s'):format(tostring(reason or 'unknown')), 'error')
        end
    else
        if ok then
            print('[Gangs] Auto truck flow triggered successfully.')
        else
            print(('[Gangs] Auto truck failed: %s'):format(tostring(reason or 'unknown')))
        end
    end
end, true)

-- Spawn all 3 truck types for testing, one per type and one per spawn location.
RegisterCommand('gangspawntruck', function(source, args)
    local src = tonumber(source) or 0

    local autoCfg = Config.GlobalTruckMissions or {}
    local truckTypes = autoCfg.TruckTypes or {}
    if #truckTypes == 0 then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, 'No truck types configured.', 'error')
        end
        return
    end

    -- Spawn only one truck per command (next available type).
    local spawnedType = nil
    for _, truckType in ipairs(truckTypes) do
        local typeId = getTruckStaticId(truckType)
        if typeId ~= '' and not activeTestTrucksByType[typeId] then
            local spawnIndex = pickFreeSpawnIndex()
            if spawnIndex then
                local ok, reason = spawnTestTruck(truckType, spawnIndex)
                if ok then
                    spawnedType = typeId
                else
                    debugPrint('Test spawn failed for type', typeId, reason)
                end
            end
            break
        end
    end

    if src > 0 then
        if spawnedType then
            TriggerClientEvent('QBCore:Notify', src, ('Spawned %s truck.'):format(spawnedType), 'success')
        else
            TriggerClientEvent('QBCore:Notify', src, 'No available truck types or spawn points.', 'error')
        end
    else
        if spawnedType then
            print(('[Gangs] Spawned %s truck.'):format(spawnedType))
        else
            print('[Gangs] No available truck types or spawn points.')
        end
    end
end, true)

-- Clear all active/pending truck state (test + global) and force-remove truck vehicles/blips.
RegisterCommand('cleargangtrucks', function(source, args)
    local src = tonumber(source) or 0
    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    if states then
        for zoneId, state in pairs(states) do
            if state and state.truckNetId then
                local netId = state.truckNetId
                TriggerClientEvent('gc:removeTruckBlip', -1, netId)
                TriggerClientEvent('gc:deleteTruckVehicle', -1, netId)
                if Zones and Zones.onTruckSpawned then
                    Zones:onTruckSpawned(zoneId, nil)
                end
            end
        end
    end

    for netId, _ in pairs(activeTestTrucks or {}) do
        TriggerClientEvent('gc:removeTruckBlip', -1, netId)
        TriggerClientEvent('gc:deleteTruckVehicle', -1, netId)
    end

    clearGlobalTruckMissionState()
    pendingTestTruckSpawns = {}
    pendingTestTruckSpawnsByIndex = {}
    activeTestTrucks = {}
    activeTestTrucksByType = {}
    activeTestTrucksBySpawn = {}

    if src > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Cleared all gang trucks and reset spawn state.', 'success')
    else
        print('[Gangs] Cleared all gang trucks and reset spawn state.')
    end
end, true)

-- Debug helper to see which zones are flagged as having trucks.
RegisterCommand('gangtruckstatus', function(source, args)
    local src = tonumber(source) or 0
    local states = Zones and Zones.getAllStates and Zones:getAllStates() or nil
    local activeZones = {}
    if states then
        for zoneId, state in pairs(states) do
            if state and state.truckNetId then
                activeZones[#activeZones + 1] = string.format('%s=%s', tostring(zoneId), tostring(state.truckNetId))
            end
        end
    end
    local msg = '[Gangs] Active truck zones: ' .. (#activeZones > 0 and table.concat(activeZones, ', ') or 'none')
    if src > 0 then
        TriggerClientEvent('QBCore:Notify', src, msg, 'primary')
    else
        print(msg)
    end
end, true)

-- Debug command to initialize gang tasks (for broken gangs)
RegisterCommand('fixgangtasks', function(source, args)
    local src = source

    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /fixgangtasks [gangId]', 'error')
        return
    end

    local gangId = args[1]
    local player = QBCore.Functions.GetPlayer(src)

    debugPrint('Fixing gang tasks for gang ID:', gangId)

    -- Check if gang exists
    local gangExistsQuery = MySQL.query.await('SELECT id, label, tasks FROM gc_gangs WHERE id = ?', {gangId})
    if not gangExistsQuery or not gangExistsQuery[1] then
        TriggerClientEvent('QBCore:Notify', src, (' Gang with ID %s does not exist in database'):format(gangId), 'error')
        debugPrint(' Gang', gangId, 'does not exist in gc_gangs table')
        return
    end

    local gangInfo = gangExistsQuery[1]
    debugPrint(' Gang found - ID:', gangId, 'Label:', gangInfo.label)
    debugPrint(' Current tasks raw:', gangInfo.tasks)

    -- Initialize tasks structure
    local defaultTasks = json.encode({
        members = 0,
        cash = 0,
        zone_income = 0
    })

    -- Update the gang with initialized tasks
    local updateResult = MySQL.update.await('UPDATE gc_gangs SET tasks = ? WHERE id = ?', {defaultTasks, gangId})

    if updateResult and updateResult > 0 then
        TriggerClientEvent('QBCore:Notify', src, (' Fixed gang %s tasks structure'):format(gangId), 'success')
        debugPrint(' Successfully initialized tasks for gang', gangId)

        -- Refresh gang data for all members
        local membersQuery = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', {gangId})
        if membersQuery then
            for _, member in ipairs(membersQuery) do
                for _, playerSrc in ipairs(GetPlayers()) do
                    local player = QBCore.Functions.GetPlayer(tonumber(playerSrc))
                    if player and player.PlayerData.citizenid == member.identifier then
                        TriggerClientEvent('QBCore:Notify', playerSrc, 'Gang tasks structure has been fixed!', 'info')
                        TriggerClientEvent('gc:refreshGangData', playerSrc)
                        debugPrint('Refreshed gang menu for:', GetPlayerName(playerSrc))
                        break
                    end
                end
            end
        end
    else
        TriggerClientEvent('QBCore:Notify', src, ' Failed to fix gang tasks structure', 'error')
        debugPrint(' Failed to update gang tasks for gang', gangId)
    end
end, true)

-- Debug command to show gang database structure
RegisterCommand('checkgangdb', function(source, args)
    local src = source

    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /checkgangdb [gangId]', 'error')
        return
    end

    local gangId = args[1]
    local player = QBCore.Functions.GetPlayer(src)

    debugPrint('Checking gang DB structure for gang ID:', gangId)

    local fullGangQuery = MySQL.query.await('SELECT * FROM gc_gangs WHERE id = ?', {gangId})
    if not fullGangQuery or not fullGangQuery[1] then
        TriggerClientEvent('QBCore:Notify', src, (' Gang with ID %s does not exist'):format(gangId), 'error')
        debugPrint(' Gang', gangId, 'does not exist in gc_gangs table')
        return
    end

    local gangInfo = fullGangQuery[1]
    debugPrint('=== GANG DB STRUCTURE FOR ID', gangId, '===')
    debugPrint('ID:', gangInfo.id)
    debugPrint('Label:', gangInfo.label)
    debugPrint('Freq:', gangInfo.freq)
    debugPrint('Cash:', gangInfo.cash)
    debugPrint('Tasks:', gangInfo.tasks)
    debugPrint('Zone Income Total:', gangInfo.zone_income_total or 'NULL')
    debugPrint('Tasks Type:', type(gangInfo.tasks))

    -- Also check if tasks are parsable
    if gangInfo.tasks then
        local success, parsedTasks = pcall(json.decode, gangInfo.tasks)
        if success then
            debugPrint('Tasks are valid JSON:', json.encode(parsedTasks))
        else
            debugPrint(' Tasks are NOT valid JSON!')
        end
    else
        debugPrint(' Tasks column is NULL!')
    end

    TriggerClientEvent('QBCore:Notify', src, 'Gang database check completed - see console for details', 'info')
end, true)

-- Quick test command to set gang progress for testing
RegisterCommand('testgangprogress', function(source, args)
    local src = source
    debugPrint(' Quick test command executed by:', GetPlayerName(src))

    -- Test setting gang ID 12 members to 5
    if GangDB then
        debugPrint(' Setting gang 12 member progress to 5...')
        GangDB:setGangTaskProgress(12, 'members', 5)

        -- Verify
        debugPrint(' Verifying update...')
        local verifyQuery = MySQL.query.await('SELECT tasks FROM gc_gangs WHERE id = ?', {12})
        if verifyQuery and verifyQuery[1] and verifyQuery[1].tasks then
            local success, tasks = pcall(json.decode, verifyQuery[1].tasks)
            if success and tasks then
                debugPrint('  Verification successful - member progress:', tasks.members or 0)
                TriggerClientEvent('QBCore:Notify', src, ' Test completed! Gang 12 members set to: ' .. tostring(tasks.members or 0), 'success')
            end
        end
    else
        debugPrint('  GangDB not available')
        TriggerClientEvent('QBCore:Notify', src, ' Gang system not available', 'error')
    end
end, true)

-- Force make a gang official
RegisterCommand('forceofficial', function(source, args)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)

    debugPrint(' forceofficial command called by:', GetPlayerName(src))
    debugPrint(' Args count:', #args)

    if not GangDB then
        debugPrint('  GangDB not available')
        TriggerClientEvent('QBCore:Notify', src, ' Gang system not available', 'error')
        return
    end

    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /forceofficial [gangId]', 'error')
        return
    end

    local gangId = args[1]
    debugPrint(' Forcing gang', gangId, 'to be official...')

    -- Force set all tasks to their target values
    local requiredTasks = Config.GangTasks or {}
    debugPrint(' Setting', #requiredTasks, 'tasks to completion...')

    for _, taskConfig in ipairs(requiredTasks) do
        local targetValue = taskConfig.target or 0
        debugPrint(' Setting task', taskConfig.key, 'to', targetValue)
        GangDB:setGangTaskProgress(tonumber(gangId), taskConfig.key, targetValue)
    end

    debugPrint('  Force official command completed')

    -- Trigger refresh for all members
    local membersQuery = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', {tonumber(gangId)})
    if membersQuery then
        debugPrint('  Refreshing', #membersQuery, 'gang members...')

        for _, member in ipairs(membersQuery) do
            for _, playerSrc in ipairs(GetPlayers()) do
                local player = QBCore.Functions.GetPlayer(tonumber(playerSrc))
                if player and player.PlayerData.citizenid == member.identifier then
                    TriggerClientEvent('QBCore:Notify', playerSrc, ' Your gang has been forced to OFFICIAL status!', 'success', 7000)
                    TriggerClientEvent('gc:refreshGangData', tonumber(playerSrc))
                    debugPrint('  Refreshed player:', GetPlayerName(tonumber(playerSrc)))
                    break
                end
            end
        end
    end

    TriggerClientEvent('QBCore:Notify', src, (' Gang %s has been forced to OFFICIAL status!'):format(tostring(gangId)), 'success')
end, true)

-- Check official status directly
RegisterCommand('checkofficial', function(source, args)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)

    debugPrint(' checkofficial command called by:', GetPlayerName(src))

    if not GangDB then
        debugPrint('  GangDB not available')
        TriggerClientEvent('QBCore:Notify', src, ' Gang system not available', 'error')
        return
    end

    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /checkofficial [gangId]', 'error')
        return
    end

    local gangId = args[1]
    debugPrint(' Checking official status for gang', gangId)

    -- Get gang data from database
    local gangQuery = MySQL.query.await('SELECT tasks FROM gc_gangs WHERE id = ?', {tonumber(gangId)})
    if not gangQuery or not gangQuery[1] then
        debugPrint('  Gang not found')
        TriggerClientEvent('QBCore:Notify', src, (' Gang %s not found'):format(tostring(gangId)), 'error')
        return
    end

    local gangTasks = gangQuery[1].tasks
    debugPrint(' Raw tasks data:', tostring(gangTasks))

    -- Check official status using GangDB function
    local isOfficial = GangDB:isOfficial(tonumber(gangId))
    debugPrint(' Database official status:', tostring(isOfficial))

    -- Also check tasks manually
    local requiredTasks = Config.GangTasks or {}
    local tasksMet = 0
    local manualCheck = true

    if gangTasks and gangTasks ~= '' then
        local success, tasks = pcall(json.decode, gangTasks)
        if success and tasks then
            debugPrint(' Task values:')
            for _, taskConfig in ipairs(requiredTasks) do
                local currentValue = tasks[taskConfig.key] or 0
                local requiredValue = taskConfig.target or 0
                local taskMet = currentValue >= requiredValue
                debugPrint('  -', taskConfig.key, ':', currentValue, '/', requiredValue, '(met:', taskMet, ')')

                if taskMet then
                    tasksMet = tasksMet + 1
                else
                    manualCheck = false
                end
            end
        else
            debugPrint('  Failed to decode tasks JSON')
            manualCheck = false
        end
    else
        debugPrint('  Tasks field is null or empty')
        manualCheck = false
    end

    debugPrint(' Summary:')
    debugPrint('  - Database says official:', tostring(isOfficial))
    debugPrint('  - Manual check:', tostring(manualCheck))
    debugPrint('  - Tasks met:', tasksMet, '/', #requiredTasks)

    TriggerClientEvent('QBCore:Notify', src, (' Gang %s official status check completed - see console'):format(tostring(gangId)), 'info')
end, true)







