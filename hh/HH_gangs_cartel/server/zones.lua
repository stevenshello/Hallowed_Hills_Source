local QBCore = exports['qb-core']:GetCoreObject()

Zones = Zones or {}
Zones.__index = Zones

local states = {}
local zoneDefById = {}

local SPECIAL_STATE_TABLE = 'gc_zone_special_state'
local specialTableReady = false
local gangNameCache = {}
local UNFRIENDLY_ALERT_MIN_SECONDS = 30
local UNFRIENDLY_ALERT_MAX_SECONDS = 60
local GANG_MEMBER_CACHE_TTL_SECONDS = 15
local gangMemberCache = {}
local zoneUnfriendlyAlertNextAt = {}
local getGangDisplayName

local function tableCount(tbl)
    local count = 0
    for _ in pairs(tbl or {}) do
        count = count + 1
    end
    return count
end

local function dbQuery(query, params)
    local ok, result = pcall(MySQL.query.await, query, params or {})
    if not ok then
        print(('[ZONES] DB query failed: %s'):format(tostring(result)))
        return nil
    end
    return result
end

local function dbUpdate(query, params)
    local ok, result = pcall(MySQL.update.await, query, params or {})
    if not ok then
        print(('[ZONES] DB update failed: %s'):format(tostring(result)))
        return nil
    end
    return result
end

local function getZoneDef(zoneId)
    return zoneDefById[zoneId]
end

local function getTruckTypeLabel(zoneId)
    local target = tostring(zoneId or '')
    if target == '' then
        return 'Truck'
    end

    local autoCfg = (Config and Config.GlobalTruckMissions) or {}
    for _, truckType in ipairs(autoCfg.TruckTypes or {}) do
        if tostring(truckType.targetZoneId or '') == target then
            local label = tostring(truckType.label or '')
            if label ~= '' then
                return label
            end
            break
        end
    end

    local def = getZoneDef(target)
    local zoneLabel = def and tostring(def.label or '') or ''
    if zoneLabel ~= '' then
        local inParens = zoneLabel:match('%(([^%)]+)%)')
        if inParens and inParens ~= '' then
            return inParens
        end
    end

    return 'Truck'
end

local function getSpecialConfig(zoneId)
    local def = getZoneDef(zoneId)
    local cfg = def and def.specialTerritory or nil
    if cfg and cfg.enabled then
        return cfg
    end
    return nil
end

local function isSpecialZone(zoneId)
    return getSpecialConfig(zoneId) ~= nil
end

local function isWeeklyCampaignZone(zoneId)
    local cfg = getSpecialConfig(zoneId)
    return cfg and cfg.weeklyCampaign == true
end

local function isTruckZone(zoneId)
    local def = getZoneDef(zoneId)
    if not def then
        return false
    end
    return def.truckEnabled ~= false
end

function Zones:isTruckZone(zoneId)
    return isTruckZone(zoneId)
end

local function isLeoOwnerId(ownerId)
    local id = string.lower(tostring(ownerId or ''))
    if id == '' then
        return false
    end
    if id == 'police' then
        return true
    end
    if id:sub(1, 4) == 'leo:' then
        return true
    end

    for _, jobName in ipairs((Config and Config.PoliceJobs) or {}) do
        local job = string.lower(tostring(jobName or ''))
        if job ~= '' and id == job then
            return true
        end
    end

    return false
end

local function getLeoDisplayName(ownerId)
    local id = tostring(ownerId or '')
    local jobName = id
    if id:sub(1, 4) == 'leo:' then
        jobName = id:sub(5)
    end

    local labels = (Config and Config.PoliceJobLabels) or {}
    local label = labels[jobName]
    if label and label ~= '' then
        return tostring(label)
    end

    if jobName == 'police' then
        return 'Police'
    end

    if jobName == '' then
        return 'Law Enforcement'
    end

    return ('%s Task Force'):format(string.upper(jobName))
end

local function toTitleCaseWords(value)
    local txt = tostring(value or '')
    if txt == '' then
        return ''
    end

    txt = txt:gsub('_', ' '):gsub('%s+', ' ')
    return (txt:gsub("(%a)([%w']*)", function(first, rest)
        return string.upper(first) .. string.lower(rest)
    end))
end

local function getRobberyPayoutLabel(metadata)
    if type(metadata) == 'table' then
        local direct = metadata.robberyLabel or metadata.location or metadata.name or metadata.label
        if direct and tostring(direct) ~= '' then
            return tostring(direct)
        end
    end

    local raw = tostring(metadata or '')
    if raw == '' then
        return 'A major robbery'
    end

    local lower = string.lower(raw)

    if lower:find('vangelico', 1, true) or lower:find('jewelry', 1, true) or lower:find('jewellery', 1, true) then
        return 'Vangelico Jewelry'
    end

    if lower:find('pacific', 1, true) then
        return 'Pacific Bank'
    end

    if lower:find('paleto', 1, true) then
        return 'Paleto Bank'
    end

    if lower:sub(1, 5) == 'bank:' then
        local bankName = raw:sub(6)
        if bankName ~= '' then
            return toTitleCaseWords(bankName)
        end
        return 'Bank'
    end

    return toTitleCaseWords(raw)
end

local function getCaptureDurationForZone(zoneId, fallbackDuration)
    local cfg = getSpecialConfig(zoneId)
    if cfg then
        return tonumber(cfg.captureInteractionSeconds) or 10
    end
    return tonumber(fallbackDuration) or tonumber(Config.CaptureDuration) or 1
end

local function getCaptureCooldownForZone(zoneId)
    local cfg = getSpecialConfig(zoneId)
    if cfg and cfg.captureCooldownSeconds ~= nil then
        return math.max(0, math.floor(tonumber(cfg.captureCooldownSeconds) or 0))
    end
    return math.max(0, math.floor(tonumber(Config.ZoneCooldown) or 3600))
end

local function ensureSpecialStateShape(s)
    if not s.special then
        s.special = {
            trueOwner = nil,
            ownerUntil = 0,
            contest = nil
        }
        return
    end

    if s.special.trueOwner == nil and s.owner and s.owner ~= 'neutral' then
        s.special.trueOwner = tostring(s.owner)
    end
end

local function ensureSpecialTable()
    if specialTableReady then
        return true
    end

    local created = dbQuery(([[
        CREATE TABLE IF NOT EXISTS `%s` (
            `zone_id` VARCHAR(64) NOT NULL,
            `owner_id` VARCHAR(64) DEFAULT NULL,
            `owner_until` INT NOT NULL DEFAULT 0,
            `contest_active` TINYINT(1) NOT NULL DEFAULT 0,
            `contest_start` INT NOT NULL DEFAULT 0,
            `contest_end` INT NOT NULL DEFAULT 0,
            `contest_holds` LONGTEXT NULL,
            `contest_controller` VARCHAR(64) DEFAULT NULL,
            `contest_controller_since` INT NOT NULL DEFAULT 0,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`zone_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]]):format(SPECIAL_STATE_TABLE))

    specialTableReady = created ~= nil
    return specialTableReady
end

local function loadSpecialState(zoneId, s)
    if not ensureSpecialTable() then
        return
    end

    ensureSpecialStateShape(s)
    local now = os.time()

    local rows = dbQuery(
        ('SELECT owner_id, owner_until, contest_active, contest_start, contest_end, contest_holds, contest_controller, contest_controller_since FROM `%s` WHERE zone_id = ? LIMIT 1')
            :format(SPECIAL_STATE_TABLE),
        { zoneId }
    )

    local row = rows and rows[1] or nil
    if not row then
        return
    end

    local ownerUntil = tonumber(row.owner_until) or 0
    if ownerUntil > now and row.owner_id and row.owner_id ~= '' then
        s.special.trueOwner = tostring(row.owner_id)
        s.special.ownerUntil = ownerUntil
        if not isWeeklyCampaignZone(zoneId) then
            s.owner = tostring(row.owner_id)
        else
            s.owner = 'neutral'
        end
    else
        s.special.trueOwner = nil
        s.special.ownerUntil = 0
        if isWeeklyCampaignZone(zoneId) then
            s.owner = 'neutral'
        end
    end

    local contestActive = tonumber(row.contest_active) == 1
    local contestEnd = tonumber(row.contest_end) or 0
    if contestActive and contestEnd > now then
        local holds = {}
        if row.contest_holds and row.contest_holds ~= '' then
            local ok, decoded = pcall(json.decode, row.contest_holds)
            if ok and type(decoded) == 'table' then
                holds = decoded
            end
        end

        s.special.contest = {
            active = true,
            startsAt = tonumber(row.contest_start) or now,
            endsAt = contestEnd,
            holds = holds,
            controller = (not isWeeklyCampaignZone(zoneId)) and row.contest_controller and tostring(row.contest_controller) or nil,
            controllerSince = now,
            lastPersistAt = now
        }

        if (not isWeeklyCampaignZone(zoneId)) and s.special.contest.controller and s.special.contest.controller ~= '' then
            s.owner = tostring(s.special.contest.controller)
        end
    else
        s.special.contest = nil
    end
end

local function persistSpecialState(zoneId, s)
    if not specialTableReady then
        return
    end
    if not isSpecialZone(zoneId) then
        return
    end

    ensureSpecialStateShape(s)

    local ownerId = nil
    if s.special.trueOwner and s.special.trueOwner ~= 'neutral' then
        ownerId = tostring(s.special.trueOwner)
    elseif (not isWeeklyCampaignZone(zoneId)) and s.owner and s.owner ~= 'neutral' then
        ownerId = tostring(s.owner)
    end

    local contest = s.special.contest
    local contestActive = contest and contest.active and 1 or 0
    local contestStart = contest and tonumber(contest.startsAt) or 0
    local contestEnd = contest and tonumber(contest.endsAt) or 0
    local contestHolds = contest and json.encode(contest.holds or {}) or json.encode({})
    local contestController = contest and contest.controller or nil
    local contestControllerSince = contest and tonumber(contest.controllerSince) or 0

    dbUpdate(
        ([[
            INSERT INTO `%s` (
                zone_id, owner_id, owner_until, contest_active, contest_start, contest_end, contest_holds, contest_controller, contest_controller_since
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE
                owner_id = VALUES(owner_id),
                owner_until = VALUES(owner_until),
                contest_active = VALUES(contest_active),
                contest_start = VALUES(contest_start),
                contest_end = VALUES(contest_end),
                contest_holds = VALUES(contest_holds),
                contest_controller = VALUES(contest_controller),
                contest_controller_since = VALUES(contest_controller_since)
        ]]):format(SPECIAL_STATE_TABLE),
        {
            zoneId,
            ownerId,
            tonumber(s.special.ownerUntil) or 0,
            contestActive,
            contestStart,
            contestEnd,
            contestHolds,
            contestController,
            contestControllerSince
        }
    )
end

local function buildStatesPayload()
    local payload = {}
    local now = os.time()
    for zoneId, state in pairs(states) do
        local currentState = state.owner or 'neutral'
        local specialCfg = getSpecialConfig(zoneId)
        local specialContestActive = false
        if specialCfg then
            ensureSpecialStateShape(state)
            specialContestActive = (not isWeeklyCampaignZone(zoneId)) and state.special.contest and state.special.contest.active == true
        end

        -- Keep special contest zones orange for the full contest period.
        local isCapturing = (state.capturing ~= nil) or specialContestActive
        local displayState = isLeoOwnerId(currentState) and 'police' or currentState
        if state.capturing and state.capturing.by then
            local capState = tostring(state.capturing.by or '')
            if isLeoOwnerId(capState) then
                displayState = 'police'
            else
                displayState = capState
            end
        end

        payload[zoneId] = {
            id = zoneId,
            state = displayState,
            owner = currentState,
            ownerName = getGangDisplayName(currentState),
            trueOwner = specialCfg and state.special and state.special.trueOwner or nil,
            trueOwnerName = (specialCfg and state.special and state.special.trueOwner) and getGangDisplayName(state.special.trueOwner) or nil,
            ownerUntil = specialCfg and state.special and (tonumber(state.special.ownerUntil) or 0) or 0,
            capturing = isCapturing,
            capturingBy = state.capturing and tostring(state.capturing.by or '') or nil,
            capturingName = (state.capturing and state.capturing.by) and getGangDisplayName(state.capturing.by) or nil,
            captureEndsAt = state.capturing and (tonumber(state.capturing.endsAt) or 0) or 0,
            serverNow = now,
            cooldownUntil = state.cooldownUntil or 0,
            label = state.label or zoneId,
            center = { x = state.center.x, y = state.center.y, z = state.center.z },
            radius = state.radius,
            flagPos = { x = state.flagPos.x, y = state.flagPos.y, z = state.flagPos.z }
        }
    end
    return payload
end

local function broadcastStates()
    local payload = buildStatesPayload()
    if tableCount(payload) == 0 then
        return
    end

    if Config and Config.Debug then
        print(('^3[ZONES] Broadcasting %d zones to all clients^7'):format(tableCount(payload)))
    end

    for _, playerId in ipairs(GetPlayers()) do
        TriggerClientEvent('gc:zonesData', tonumber(playerId), payload)
    end
end

local function notifyAll(message)
    TriggerClientEvent('QBCore:Notify', -1, message, 'info')
    TriggerClientEvent('gc:notify', -1, tostring(message))
    TriggerClientEvent('gc:announceHint', -1, message)
    TriggerClientEvent('chat:addMessage', -1, {
        color = { 255, 170, 0 },
        multiline = false,
        args = { '[Territory]', tostring(message) }
    })
end

function getGangDisplayName(gangId)
    local id = tostring(gangId or '')
    if id == '' then
        return 'Unknown gang'
    end
    if isLeoOwnerId(id) then
        return getLeoDisplayName(id)
    end
    if id == 'neutral' then
        return 'Neutral'
    end

    if gangNameCache[id] then
        return gangNameCache[id]
    end

    local rows = dbQuery('SELECT label FROM gc_gangs WHERE id = ? LIMIT 1', { tonumber(id) or id })
    local label = rows and rows[1] and rows[1].label and tostring(rows[1].label) or ''
    if label == '' then
        label = ('Gang #%s'):format(id)
    end

    gangNameCache[id] = label
    return label
end

local function getGangMemberCitizenSet(gangId, forceRefresh)
    local id = tostring(gangId or '')
    if id == '' or id == 'neutral' or isLeoOwnerId(id) then
        return {}
    end

    local now = os.time()
    local cached = gangMemberCache[id]
    if (not forceRefresh) and cached and (tonumber(cached.expiresAt) or 0) > now then
        return cached.members or {}
    end

    local members = {}
    local rows = dbQuery('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', { tonumber(id) or id }) or {}
    for _, row in ipairs(rows) do
        if row.identifier and row.identifier ~= '' then
            members[tostring(row.identifier)] = true
        end
    end

    gangMemberCache[id] = {
        members = members,
        expiresAt = now + GANG_MEMBER_CACHE_TTL_SECONDS
    }

    return members
end

local function notifyGangMembers(gangId, message, ntype)
    local members = getGangMemberCitizenSet(gangId)
    if not members or next(members) == nil then
        return
    end

    for _, playerSrc in ipairs(GetPlayers()) do
        local src = tonumber(playerSrc)
        local player = QBCore.Functions.GetPlayer(src)
        local cid = player and player.PlayerData and player.PlayerData.citizenid or nil
        if cid and members[tostring(cid)] then
            TriggerClientEvent('QBCore:Notify', src, tostring(message), ntype or 'error')
            TriggerClientEvent('gc:announceHint', src, tostring(message))
        end
    end
end

local function isPedAliveForZoneChecks(ped)
    if not ped or ped == 0 then
        return false
    end

    local health = tonumber(GetEntityHealth(ped)) or 0
    if health <= 101 then
        return false
    end

    local okDead, isDead = pcall(IsEntityDead, ped)
    if okDead and isDead then
        return false
    end

    local okFatal, isFatal = pcall(IsPedFatallyInjured, ped)
    if okFatal and isFatal then
        return false
    end

    return true
end

local function hasUnfriendlyPlayersInZone(ownerGangId, zoneId)
    if not ownerGangId or ownerGangId == 'neutral' or isLeoOwnerId(ownerGangId) or not zoneId then
        return false
    end

    local zoneDef = zoneDefById[zoneId]
    if not zoneDef or not zoneDef.center or not zoneDef.radius then
        return false
    end

    local ownerMembers = getGangMemberCitizenSet(ownerGangId)
    if not ownerMembers or next(ownerMembers) == nil then
        return false
    end

    local radiusSquared = zoneDef.radius * zoneDef.radius
    for _, playerSrc in ipairs(GetPlayers()) do
        local src = tonumber(playerSrc)
        local player = QBCore.Functions.GetPlayer(src)
        if player and player.PlayerData then
            local cid = player.PlayerData.citizenid
            if cid and (not ownerMembers[tostring(cid)]) then
                local ped = GetPlayerPed(src)
                if isPedAliveForZoneChecks(ped) then
                    local coords = GetEntityCoords(ped)
                    if coords then
                        local dx = coords.x - zoneDef.center.x
                        local dy = coords.y - zoneDef.center.y
                        local dz = coords.z - zoneDef.center.z
                        local distSquared = dx * dx + dy * dy + dz * dz
                        if distSquared <= radiusSquared then
                            return true
                        end
                    end
                end
            end
        end
    end

    return false
end

local function scheduleNextUnfriendlyAlert(zoneId, now)
    zoneUnfriendlyAlertNextAt[zoneId] = now + math.random(UNFRIENDLY_ALERT_MIN_SECONDS, UNFRIENDLY_ALERT_MAX_SECONDS)
end

local function accrueContestHold(contest, now)
    if not contest or not contest.active then
        return
    end
    if not contest.controller or contest.controller == '' then
        contest.controllerSince = now
        return
    end

    local since = tonumber(contest.controllerSince) or now
    if now <= since then
        return
    end

    local elapsed = now - since
    contest.holds[contest.controller] = (tonumber(contest.holds[contest.controller]) or 0) + elapsed
    contest.controllerSince = now
end

local function getContestLeader(contest)
    local winner, winnerHold = nil, -1
    for gangId, hold in pairs(contest.holds or {}) do
        local h = tonumber(hold) or 0
        if h > winnerHold then
            winner = tostring(gangId)
            winnerHold = h
        elseif h == winnerHold and contest.controller and tostring(gangId) == tostring(contest.controller) then
            winner = tostring(gangId)
        end
    end
    return winner, winnerHold
end

local function finalizeSpecialContest(zoneId, s, winnerGangId, reason)
    local cfg = getSpecialConfig(zoneId)
    if not cfg then
        return false
    end

    ensureSpecialStateShape(s)
    local now = os.time()
    local zoneName = (getZoneDef(zoneId) and getZoneDef(zoneId).label) or tostring(zoneId)

    s.special.contest = nil
    s.capturing = nil
    s.cooldownUntil = now + getCaptureCooldownForZone(zoneId)
    zoneUnfriendlyAlertNextAt[zoneId] = nil

    if winnerGangId and winnerGangId ~= '' then
        s.special.trueOwner = tostring(winnerGangId)
        s.owner = tostring(winnerGangId)
        s.special.ownerUntil = now + (tonumber(cfg.ownerDurationSeconds) or 43200)
        local hours = math.floor((tonumber(cfg.ownerDurationSeconds) or 43200) / 3600)
        if hours >= 168 then
            notifyAll(('%s secured true ownership of %s for %d day(s).'):format(getGangDisplayName(winnerGangId), zoneName, math.floor(hours / 24)))
        else
            notifyAll(('%s secured %s for %d hours.'):format(getGangDisplayName(winnerGangId), zoneName, hours))
        end
    else
        s.special.trueOwner = nil
        s.owner = 'neutral'
        s.special.ownerUntil = 0
        notifyAll(('%s contest ended with no winner. Zone is neutral.'):format(zoneName))
    end

    if Config.Debug then
        print(('[ZONES] Special zone %s finalized winner=%s reason=%s'):format(zoneId, tostring(s.owner), tostring(reason)))
    end

    persistSpecialState(zoneId, s)
    return true
end

local function isCapperValid(zoneId, s)
    local capper = s.capturing and s.capturing.capper
    if not capper then
        return false, 'no_capper'
    end
    if not GetPlayerEndpoint(capper) then
        return false, 'disconnected'
    end

    local playerPed = GetPlayerPed(capper)
    if not playerPed or playerPed == 0 then
        return false, 'no_ped'
    end
    if not isPedAliveForZoneChecks(playerPed) then
        return false, 'capturer_dead'
    end

    local def = zoneDefById[zoneId]
    if not def or not def.center or not def.radius then
        return true
    end

    local playerCoords = GetEntityCoords(playerPed)
    if not playerCoords then
        return false, 'no_position'
    end

    local dx = playerCoords.x - def.center.x
    local dy = playerCoords.y - def.center.y
    local dz = playerCoords.z - def.center.z
    local distSquared = dx * dx + dy * dy + dz * dz
    local radiusSquared = (def.radius or 50.0) * (def.radius or 50.0)

    if distSquared > radiusSquared then
        return false, 'left_zone'
    end

    return true
end

local function abortCapture(zoneId, s, reason)
    if not s.capturing then
        return
    end

    local capper = s.capturing.capper
    s.capturing = nil
    zoneUnfriendlyAlertNextAt[zoneId] = nil

    if (not s.owner or s.owner == '') then
        s.owner = 'neutral'
    end

    if capper and GetPlayerEndpoint(capper) then
        TriggerClientEvent('gc:stopCaptureProgress', capper, zoneId)
        TriggerClientEvent('gc:notify', capper, ('Capture aborted: %s'):format(reason or 'cancelled'))
    end

    broadcastStates()
end

local function finishCapture(zoneId, s)
    if not s.capturing then
        return
    end

    local prevOwner = s.owner
    local newOwner = tostring(s.capturing.by or 'neutral')
    local capperSrc = s.capturing.capper
    local zoneName = (getZoneDef(zoneId) and getZoneDef(zoneId).label) or ('Zone ' .. tostring(zoneId))

    if capperSrc and GetPlayerEndpoint(capperSrc) then
        TriggerClientEvent('gc:stopCaptureProgress', capperSrc, zoneId)
    end

    if isSpecialZone(zoneId) then
        local cfg = getSpecialConfig(zoneId)
        local now = os.time()

        ensureSpecialStateShape(s)

        if isWeeklyCampaignZone(zoneId) and ((not s.special.trueOwner) or s.special.trueOwner == '' or (tonumber(s.special.ownerUntil) or 0) <= now) then
            finalizeSpecialContest(zoneId, s, newOwner, 'initial_weekly_owner')
            broadcastStates()
            TriggerClientEvent('gc:zoneCaptured', -1, zoneId, newOwner, prevOwner, zoneName, getGangDisplayName(newOwner))
            if GangProgression and GangProgression.onZoneCaptured then
                GangProgression:onZoneCaptured(newOwner, zoneId, capperSrc)
            end
            return
        end

        local contest = s.special.contest
        if (not contest) or (not contest.active) or ((tonumber(contest.endsAt) or 0) <= now) then
            contest = {
                active = true,
                startsAt = now,
                endsAt = now + (tonumber(cfg.contestWindowSeconds) or 3600),
                holds = {},
                controller = nil,
                controllerSince = now,
                lastPersistAt = now
            }
            s.special.contest = contest
        end

        accrueContestHold(contest, now)
        contest.controller = newOwner
        contest.controllerSince = now
        contest.holds[newOwner] = (tonumber(contest.holds[newOwner]) or 0) + math.max(1, tonumber(cfg.captureInfluence) or tonumber(cfg.truckInfluence) or 100)
        contest.lastPersistAt = now

        s.owner = newOwner
        s.capturing = nil
        s.cooldownUntil = now + getCaptureCooldownForZone(zoneId)
        zoneUnfriendlyAlertNextAt[zoneId] = nil

        persistSpecialState(zoneId, s)
        if isWeeklyCampaignZone(zoneId) and s.special.trueOwner and tostring(s.special.trueOwner) ~= tostring(newOwner) then
            notifyAll(('%s took street control of %s from %s. Weekly influence is now counting.'):format(
                getGangDisplayName(newOwner),
                zoneName,
                getGangDisplayName(s.special.trueOwner)
            ))
        else
            notifyAll(('%s took control of %s. Hold time is now counting.'):format(getGangDisplayName(newOwner), zoneName))
        end
        broadcastStates()
        TriggerClientEvent('gc:zoneCaptured', -1, zoneId, newOwner, prevOwner, zoneName, getGangDisplayName(newOwner))
        if GangProgression and GangProgression.onZoneCaptured then
            GangProgression:onZoneCaptured(newOwner, zoneId, capperSrc)
        end
        return
    end

    if newOwner == 'gang' and capperSrc and GangDB then
        local gangData = GangDB:getSelfGang(capperSrc)
        if gangData and gangData.id then
            newOwner = tostring(gangData.id)
        end
    end

    s.owner = newOwner
    s.capturing = nil
    s.cooldownUntil = os.time() + getCaptureCooldownForZone(zoneId)
    zoneUnfriendlyAlertNextAt[zoneId] = nil

    if (not isLeoOwnerId(newOwner)) and newOwner ~= 'neutral' and GangDB and GangDB.progressTask then
        GangDB:progressTask(newOwner, 'zone_income', Config.ZoneIncomeBase or 1000)
        if Config.GangTasks then
            for _, task in ipairs(Config.GangTasks) do
                if task.key == 'zones_captured' then
                    GangDB:progressTask(newOwner, 'zones_captured', 1)
                    break
                end
            end
        end
    end

    local ownerName = getGangDisplayName(newOwner)
    notifyAll(('%s has captured %s!'):format(ownerName, zoneName))
    broadcastStates()
    TriggerClientEvent('gc:zoneCaptured', -1, zoneId, newOwner, prevOwner, zoneName, ownerName)
    if GangProgression and GangProgression.onZoneCaptured then
        GangProgression:onZoneCaptured(newOwner, zoneId, capperSrc)
    end
end

function Zones:getAllStates()
    return states
end

function Zones:getZoneTruckModel(zoneId)
    local def = getZoneDef(zoneId)
    if def and def.truckModel then
        return def.truckModel
    end
    return 'mule'
end

function Zones:debugPrintStates()
    print('^3[ZONE DEBUG] Current zone states:^7')
    for zoneId, state in pairs(states) do
        local status = 'NEUTRAL'
        if state.capturing then
            status = ('CAPTURING by %s'):format(state.capturing.by)
        elseif state.owner and state.owner ~= 'neutral' then
            status = ('OWNED by %s'):format(state.owner)
        end

        print(('  %s: %s (center: %.1f, %.1f, %.1f)'):format(
            zoneId, status, state.center.x, state.center.y, state.center.z
        ))

        if state.special and state.special.ownerUntil and state.special.ownerUntil > os.time() then
            print(('    Special owner expires in %d sec'):format(state.special.ownerUntil - os.time()))
        end
    end
end

function Zones:startCapture(zoneId, by, src, duration)
    local s = states[zoneId]
    if not s then
        return false, 'zone_not_found'
    end

    local now = os.time()
    local specialCfg = getSpecialConfig(zoneId)
    local captureBy = tostring(by or '')
    if captureBy == '' then
        return false, 'invalid_capturer'
    end

    if specialCfg then
        if isLeoOwnerId(captureBy) then
            TriggerClientEvent('gc:notify', src, 'Police cannot capture this zone.')
            return false, 'police_not_allowed'
        end

        ensureSpecialStateShape(s)
        if (not isWeeklyCampaignZone(zoneId)) and (tonumber(s.special.ownerUntil) or 0) > now and s.owner and s.owner ~= 'neutral' then
            local remaining = (tonumber(s.special.ownerUntil) or 0) - now
            TriggerClientEvent('gc:notify', src, ('Zone is locked for %d more seconds.'):format(remaining))
            return false, 'owner_lock'
        end
    end

    if s.cooldownUntil and s.cooldownUntil > now then
        local remaining = s.cooldownUntil - now
        TriggerClientEvent('gc:notify', src, ('Zone is on cooldown for %d more seconds.'):format(remaining))
        return false, 'cooldown'
    end

    if s.capturing then
        if tostring(s.capturing.by) == captureBy then
            TriggerClientEvent('gc:notify', src, 'This zone is already being captured by your team.')
            return false, 'already_capturing'
        end
    end

    if s.unloading then
        TriggerClientEvent('gc:notify', src, 'Cannot start capture while unloading is in progress.')
        return false, 'unloading_in_progress'
    end

    local captureDuration = getCaptureDurationForZone(zoneId, duration)
    s.capturing = {
        by = captureBy,
        capper = src,
        startsAt = now,
        endsAt = now + captureDuration
    }

    local zoneName = (getZoneDef(zoneId) and getZoneDef(zoneId).label) or ('Zone ' .. tostring(zoneId))
    local attackerName = getGangDisplayName(captureBy)
    notifyAll(('%s started capturing %s!'):format(attackerName, zoneName))

    broadcastStates()
    return true, { duration = captureDuration }
end

function Zones:startUnload(zoneId, src, ownerKey, duration, allowAnyOwner)
    if not isTruckZone(zoneId) then
        return false, 'truck_disabled'
    end

    local s = states[zoneId]
    if not s then
        return false
    end
    if s.unloading then
        return false, 'already_unloading'
    end
    local ownerId = tostring(ownerKey or '')
    if ownerId == '' then
        return false, 'invalid_owner'
    end
    if (not allowAnyOwner) and (not s.owner or s.owner ~= ownerId) then
        return false, 'not_owner'
    end
    if not s.truckNetId then
        return false, 'no_truck'
    end

    s.unloading = {
        capper = src,
        owner = ownerId,
        startsAt = os.time(),
        endsAt = os.time() + (duration or Config.UnloadTimer or 300)
    }

    broadcastStates()
    return true
end

function Zones:getUnloading(zoneId)
    local s = states[zoneId]
    if not s then
        return nil
    end
    return s.unloading
end

function Zones:cancelUnload(zoneId, src, reason)
    local s = states[zoneId]
    if not s or not s.unloading then
        return false, 'not_unloading'
    end
    if src and s.unloading.capper ~= src then
        return false, 'not_capper'
    end

    local capper = s.unloading.capper
    s.unloading = nil

    if capper and GetPlayerEndpoint(capper) then
        TriggerClientEvent('gc:stopUnloadProgress', capper, zoneId)
        if reason and reason ~= '' then
            TriggerClientEvent('gc:notify', capper, reason)
        end
    end

    broadcastStates()
    return true
end

function Zones:onTruckSpawned(zoneId, netId)
    if not isTruckZone(zoneId) then
        return nil
    end
    local s = states[zoneId]
    if not s then
        return nil
    end
    s.truckNetId = netId
    if netId and tonumber(netId) ~= 0 then
        -- Fresh truck spawn resets prior defense-complete marker for this zone.
        s.truckDefenseReadyNotified = nil
    end
    return netId
end

function Zones:onTruckUnloaded(zoneId, ownerKey, defenseDuration, allowAnyOwner)
    if not isTruckZone(zoneId) then
        return false
    end
    local s = states[zoneId]
    if not s then
        return false
    end
    local ownerId = tostring(ownerKey or '')
    if ownerId == '' then
        return false
    end
    if (not allowAnyOwner) and (not s.owner or s.owner ~= ownerId) then
        return false
    end
    if s.unloading and s.unloading.owner and tostring(s.unloading.owner) ~= ownerId then
        return false
    end
    if not s.truckNetId then
        return false
    end
    -- Clear active unload state immediately on successful completion.
    s.unloading = nil
    s.truckDefenseEndsAt = os.time() + (defenseDuration or (Config.DefenseDuration or 300))
    s.truckDefenseOwner = ownerId
    s.truckDefenseReadyNotified = nil
    broadcastStates()
    return true
end

function Zones:canTurnInTruck(zoneId, ownerKey, allowAnyOwner)
    if not isTruckZone(zoneId) then
        return false
    end
    local s = states[zoneId]
    if not s then
        return false
    end
    local ownerId = tostring(ownerKey or '')
    if ownerId == '' then
        return false
    end
    if allowAnyOwner then
        if not s.truckDefenseOwner or tostring(s.truckDefenseOwner) ~= ownerId then
            return false
        end
    elseif not s.owner or s.owner ~= ownerId then
        return false
    end
    if not s.truckDefenseEndsAt or s.truckDefenseEndsAt > os.time() then
        return false
    end
    return true
end

function Zones:onTruckTurnedIn(zoneId, ownerKey, allowAnyOwner)
    if not isTruckZone(zoneId) then
        return false
    end
    local s = states[zoneId]
    if not s then
        return false
    end
    local ownerId = tostring(ownerKey or '')
    if ownerId == '' then
        return false
    end
    if allowAnyOwner then
        if not s.truckDefenseOwner or tostring(s.truckDefenseOwner) ~= ownerId then
            return false
        end
    elseif not s.owner or s.owner ~= ownerId then
        return false
    end
    if not s.truckDefenseEndsAt or s.truckDefenseEndsAt > os.time() then
        return false
    end

    s.truckNetId = nil
    s.truckDefenseEndsAt = nil
    s.truckDefenseOwner = nil
    s.truckDefenseReadyNotified = nil
    s.cooldownUntil = os.time() + getCaptureCooldownForZone(zoneId)
    broadcastStates()
    return true
end

local function processSpecialZoneTick(zoneId, s, now)
    local cfg = getSpecialConfig(zoneId)
    if not cfg then
        return false
    end

    ensureSpecialStateShape(s)
    local changed = false

    local contest = s.special.contest

    if (tonumber(s.special.ownerUntil) or 0) > 0 and (tonumber(s.special.ownerUntil) or 0) <= now then
        if isWeeklyCampaignZone(zoneId) then
            if contest and contest.active then
                accrueContestHold(contest, now)
            end
            local leader = contest and select(1, getContestLeader(contest)) or nil
            finalizeSpecialContest(zoneId, s, leader or s.special.trueOwner, 'weekly_campaign_ended')
        else
            s.special.trueOwner = nil
            s.special.ownerUntil = 0
            s.owner = 'neutral'
            zoneUnfriendlyAlertNextAt[zoneId] = nil
            persistSpecialState(zoneId, s)
            notifyAll(('%s ownership has expired and is now neutral.'):format((getZoneDef(zoneId) and getZoneDef(zoneId).label) or zoneId))
        end
        changed = true
        contest = s.special.contest
    end

    if contest and contest.active then
        accrueContestHold(contest, now)

        local requiredHold = tonumber(cfg.requiredHoldSeconds) or 1800
        local leader, leaderHold = getContestLeader(contest)

        if (not isWeeklyCampaignZone(zoneId)) and leader and leaderHold >= requiredHold then
            if finalizeSpecialContest(zoneId, s, leader, 'hold_requirement_met') then
                changed = true
            end
        elseif (tonumber(contest.endsAt) or 0) <= now then
            if finalizeSpecialContest(zoneId, s, leader, 'contest_window_ended') then
                changed = true
            end
        elseif now - (tonumber(contest.lastPersistAt) or 0) >= 15 then
            contest.lastPersistAt = now
            persistSpecialState(zoneId, s)
        end
    end

    return changed
end

function Zones:registerMajorRobberyPayout(grossAmount, metadata)
    local amount = math.floor(tonumber(grossAmount) or 0)
    if amount <= 0 then
        return false, 'invalid_amount'
    end

    local now = os.time()
    local robberyLabel = getRobberyPayoutLabel(metadata)
    local payouts = {}

    for zoneId, s in pairs(states) do
        local cfg = getSpecialConfig(zoneId)
        if cfg and cfg.robberyCut and cfg.robberyCut.enabled then
            ensureSpecialStateShape(s)
            local ownerId = tostring(s.special.trueOwner or s.owner or 'neutral')
            local ownerUntil = tonumber(s.special.ownerUntil) or 0

            if ownerId ~= 'neutral' and (not isLeoOwnerId(ownerId)) and ownerUntil > now then
                local minPct = tonumber(cfg.robberyCut.minPercent) or 0.20
                local maxPct = tonumber(cfg.robberyCut.maxPercent) or minPct
                if maxPct < minPct then
                    maxPct = minPct
                end

                local pct = minPct
                if maxPct > minPct then
                    pct = minPct + ((maxPct - minPct) * math.random())
                end

                local cut = math.floor((amount * pct) + 0.5)
                if cut > 0 and GangDB then
                    if GangDB.addRobberyIncome then
                        GangDB:addRobberyIncome(ownerId, cut, robberyLabel)
                    elseif GangDB.addZoneIncome then
                        GangDB:addZoneIncome(ownerId, cut, { robberyLabel = robberyLabel })
                    else
                        GangDB:addCash(ownerId, cut)
                    end

                    if GangDB.addLog then
                        GangDB:addLog(ownerId, ('Revenue zone cut: +$%d from major robbery (%s)'):format(cut, tostring(robberyLabel or metadata or 'unknown')))
                    end
                end

                payouts[#payouts + 1] = {
                    zoneId = zoneId,
                    ownerGangId = ownerId,
                    cut = cut,
                    percent = pct,
                    robbery = robberyLabel
                }
            end
        end
    end

    if #payouts == 0 then
        return false, 'no_active_revenue_owner'
    end

    if Config.Debug then
        print(('[ZONES] Applied robbery cuts for %d active revenue zones (gross=%d)'):format(#payouts, amount))
    end

    return true, payouts
end

local function addGangRevenue(gangId, amount, reason, revenueType)
    local target = tostring(gangId or '')
    local value = math.max(0, math.floor(tonumber(amount) or 0))
    if target == '' or target == 'neutral' or value <= 0 or not GangDB then
        return false
    end

    if revenueType == 'robbery' and GangDB.addRobberyIncome then
        GangDB:addRobberyIncome(target, value, reason)
    elseif GangDB.addZoneIncome then
        GangDB:addZoneIncome(target, value, { robberyLabel = reason })
    elseif GangDB.addCash then
        GangDB:addCash(target, value)
    end

    if GangDB.addLog then
        GangDB:addLog(target, ('Cartel revenue: +$%d (%s)'):format(value, tostring(reason or 'unknown')))
    end
    return true
end

function Zones:addCampaignInfluence(zoneId, gangId, points, reason)
    local zoneKey = tostring(zoneId or '')
    local s = states[zoneKey]
    if not s or not isSpecialZone(zoneKey) then
        return false, 'not_special_zone'
    end

    local target = tostring(gangId or '')
    local value = math.max(0, tonumber(points) or 0)
    if target == '' or target == 'neutral' or isLeoOwnerId(target) or value <= 0 then
        return false, 'invalid_influence'
    end

    ensureSpecialStateShape(s)
    local cfg = getSpecialConfig(zoneKey) or {}
    local now = os.time()
    local contest = s.special.contest
    if not contest or not contest.active or (tonumber(contest.endsAt) or 0) <= now then
        contest = {
            active = true,
            startsAt = now,
            endsAt = now + (tonumber(cfg.contestWindowSeconds) or tonumber(cfg.ownerDurationSeconds) or 604800),
            holds = {},
            controller = (s.owner and tostring(s.owner) ~= 'neutral') and tostring(s.owner) or target,
            controllerSince = now,
            lastPersistAt = now
        }
        s.special.contest = contest
    end

    contest.holds[target] = (tonumber(contest.holds[target]) or 0) + value
    contest.lastPersistAt = now
    persistSpecialState(zoneKey, s)
    return true
end

function Zones:applySpecialRevenue(zoneId, sourceGangId, amount, reason, revenueType)
    local zoneKey = tostring(zoneId or '')
    local value = math.max(0, math.floor(tonumber(amount) or 0))
    if zoneKey == '' or value <= 0 then
        return false, 'invalid_revenue'
    end

    local s = states[zoneKey]
    if not s or not isSpecialZone(zoneKey) then
        return addGangRevenue(sourceGangId, value, reason, revenueType), 'direct'
    end

    ensureSpecialStateShape(s)
    local cfg = getSpecialConfig(zoneKey) or {}
    local campaignCfg = (Config and Config.CartelCampaign) or {}
    local trueOwner = tostring(s.special.trueOwner or '')
    local controller = tostring(s.owner or '')
    if controller == '' or controller == 'neutral' then
        controller = tostring(sourceGangId or '')
    end

    if trueOwner == '' or trueOwner == 'neutral' or isLeoOwnerId(trueOwner) then
        addGangRevenue(controller, value, reason, revenueType)
        return true, { { gangId = controller, amount = value, role = 'controller' } }
    end

    if controller ~= '' and controller ~= 'neutral' and (not isLeoOwnerId(controller)) and controller ~= trueOwner then
        local divisor = math.max(1, tonumber(cfg.revenueInfluenceDivisor or campaignCfg.RevenueInfluenceDivisor) or 1000)
        self:addCampaignInfluence(zoneKey, controller, math.max(1, math.floor(value / divisor)), reason)
    end

    addGangRevenue(trueOwner, value, ('%s true-owner cut'):format(tostring(reason or 'revenue')), revenueType)
    return true, { { gangId = trueOwner, amount = value, role = 'true_owner' } }
end

local function toRoundedNumber(value)
    local n = tonumber(value)
    if not n then
        return nil
    end
    return math.floor(n + 0.5)
end

local function normalizeItemValueMap(rawMap)
    local map = {}
    if type(rawMap) ~= 'table' then
        return map
    end

    for key, value in pairs(rawMap) do
        local normalized = toRoundedNumber(value)
        if normalized and normalized > 0 then
            local itemKey = string.lower(tostring(key or ''))
            if itemKey ~= '' then
                map[itemKey] = normalized
            end
        end
    end

    return map
end

local function getLootEntryValue(entry, keyHint, itemValueMap)
    local name = ''
    local amount = 1
    local unitValue = nil
    local explicitTotal = nil

    if type(entry) == 'table' then
        name = tostring(entry.item or entry.name or entry.id or keyHint or '')
        amount = tonumber(entry.amount or entry.count or entry.qty or entry.quantity or 1) or 1
        unitValue = tonumber(entry.unitValue or entry.value or entry.price or entry.worthEach or entry.unitPrice)
        explicitTotal = tonumber(entry.totalValue or entry.totalWorth or entry.total)
    else
        name = tostring(keyHint or '')
        amount = tonumber(entry) or 0
    end

    local normalizedName = string.lower(name)
    if (not unitValue or unitValue <= 0) and normalizedName ~= '' then
        unitValue = tonumber(itemValueMap[normalizedName] or 0)
    end

    local totalValue = nil
    if explicitTotal and explicitTotal > 0 then
        totalValue = toRoundedNumber(explicitTotal)
    elseif unitValue and unitValue > 0 and amount > 0 then
        totalValue = toRoundedNumber(unitValue * amount)
    end

    if not totalValue or totalValue <= 0 then
        return nil
    end

    return {
        item = normalizedName ~= '' and normalizedName or tostring(keyHint or 'unknown'),
        amount = amount,
        unitValue = toRoundedNumber(unitValue) or 0,
        totalValue = totalValue
    }
end

function Zones:registerMajorRobberyLootPayout(lootEntries, metadata, options)
    if type(lootEntries) ~= 'table' then
        return false, 'invalid_loot_entries'
    end

    local opts = (type(options) == 'table') and options or {}
    local itemValueMap = normalizeItemValueMap(opts.itemValues or {})
    local computedTotal = 0
    local details = {}

    -- Supports both array payloads and map payloads.
    for key, entry in pairs(lootEntries) do
        local valueInfo = getLootEntryValue(entry, key, itemValueMap)
        if valueInfo then
            computedTotal = computedTotal + valueInfo.totalValue
            details[#details + 1] = valueInfo
        end
    end

    local grossOverride = tonumber(opts.grossAmount)
    if grossOverride and grossOverride > 0 then
        computedTotal = toRoundedNumber(grossOverride) or computedTotal
    end

    if computedTotal <= 0 then
        return false, 'computed_total_zero'
    end

    local ok, info = self:registerMajorRobberyPayout(computedTotal, metadata)
    if not ok then
        return false, info
    end

    return true, {
        grossAmount = computedTotal,
        lootDetails = details,
        payouts = info
    }
end

function Zones:tick()
    local now = os.time()
    local changed = false

    for zoneId, s in pairs(states) do
        local zoneChanged = false

        if s.capturing then
            local ok, why = isCapperValid(zoneId, s)
            if not ok then
                abortCapture(zoneId, s, why)
                zoneChanged = true
            elseif s.capturing.endsAt <= now then
                finishCapture(zoneId, s)
                zoneChanged = true
            end
        end

        if processSpecialZoneTick(zoneId, s, now) then
            zoneChanged = true
        end

        if s.cooldownUntil and s.cooldownUntil <= now then
            s.cooldownUntil = nil
            zoneChanged = true
        end

        -- Keep unload state until completion callback arrives; only stale-clean it if callback never comes.
        if s.unloading and (tonumber(s.unloading.endsAt) or 0) > 0 and (tonumber(s.unloading.endsAt) + 30) <= now then
            local capper = s.unloading.capper
            s.unloading = nil
            zoneChanged = true
            if capper and GetPlayerEndpoint(capper) then
                TriggerClientEvent('gc:notify', capper, 'Unload timed out. Try unloading again.')
            end
        end

        if s.truckDefenseEndsAt and s.truckDefenseEndsAt <= now then
            if not s.truckDefenseReadyNotified then
                s.truckDefenseReadyNotified = true
                zoneChanged = true
                TriggerClientEvent('gc:missionReadyComplete', -1, zoneId, s.owner, getTruckTypeLabel(zoneId))
            end
        end

        local ownerGangId = s.owner and tostring(s.owner) or 'neutral'
        if ownerGangId ~= 'neutral' and (not isLeoOwnerId(ownerGangId)) then
            if hasUnfriendlyPlayersInZone(ownerGangId, zoneId) then
                local nextAt = tonumber(zoneUnfriendlyAlertNextAt[zoneId]) or 0
                if now >= nextAt then
                    local zoneName = (getZoneDef(zoneId) and getZoneDef(zoneId).label) or tostring(zoneId)
                    notifyGangMembers(ownerGangId, ('Someone unfriendly is on our capture zone: %s'):format(zoneName), 'error')
                    scheduleNextUnfriendlyAlert(zoneId, now)
                end
            else
                zoneUnfriendlyAlertNextAt[zoneId] = nil
            end
        else
            zoneUnfriendlyAlertNextAt[zoneId] = nil
        end

        if zoneChanged then
            changed = true
        end
    end

    if changed then
        broadcastStates()
    end
end

local function hasGangMembersInZone(gangId, zoneId)
    if not gangId or isLeoOwnerId(gangId) or not zoneId then
        return false
    end

    local members = getGangMemberCitizenSet(gangId)
    local zoneDef = zoneDefById[zoneId]
    if not zoneDef or not zoneDef.center or not zoneDef.radius then
        return false
    end

    for _, playerSrc in ipairs(GetPlayers()) do
        local playerId = tonumber(playerSrc)
        local player = QBCore.Functions.GetPlayer(playerId)
        local cid = player and player.PlayerData and player.PlayerData.citizenid or nil
        if cid and members[tostring(cid)] then
            local ped = GetPlayerPed(playerId)
            if isPedAliveForZoneChecks(ped) then
                local coords = GetEntityCoords(ped)
                if coords then
                    local dx = coords.x - zoneDef.center.x
                    local dy = coords.y - zoneDef.center.y
                    local dz = coords.z - zoneDef.center.z
                    local distSquared = dx * dx + dy * dy + dz * dz
                    local radiusSquared = zoneDef.radius * zoneDef.radius
                    if distSquared <= radiusSquared then
                        return true
                    end
                end
            end
        end
    end

    return false
end

RegisterNetEvent('gc:requestZoneData', function()
    local src = source
    TriggerClientEvent('gc:zonesData', src, buildStatesPayload())
end)

RegisterNetEvent('gc:requestZones', function()
    local src = source
    TriggerClientEvent('gc:zonesData', src, buildStatesPayload())
end)

RegisterCommand('zoneDebug', function()
    Zones:debugPrintStates()
end, true)

RegisterCommand('zonedebug', function()
    Zones:debugPrintStates()
end, false)

RegisterCommand('zonetest', function()
    print(('^2[ZONE TEST] Zone count: %d'):format(tableCount(states)))
    for zoneId, s in pairs(states) do
        print(('  %s owner=%s'):format(zoneId, tostring(s.owner)))
    end
end, false)

CreateThread(function()
    if not Config or not Config.Zones then
        Config = Config or {}
        Config.Zones = {}
    end

    local hasSpecialZones = false
    for _, z in ipairs(Config.Zones) do
        if z.specialTerritory and z.specialTerritory.enabled then
            hasSpecialZones = true
            break
        end
    end

    if hasSpecialZones then
        ensureSpecialTable()
    end

    for _, z in ipairs(Config.Zones) do
        states[z.id] = states[z.id] or {
            owner = 'neutral',
            center = z.center or vector3(0, 0, 0),
            radius = z.radius or 50.0,
            flagPos = z.flagPos or z.assetPos or z.center,
            label = z.label or tostring(z.id)
        }

        zoneDefById[z.id] = z

        if isSpecialZone(z.id) then
            ensureSpecialStateShape(states[z.id])
            loadSpecialState(z.id, states[z.id])
        end
    end

    if Config.Debug then
        print(('^2[ZONES] Initialized %d zones^7'):format(tableCount(states)))
    end

    broadcastStates()
end)

CreateThread(function()
    while true do
        Wait(1000)
        Zones:tick()
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    for zoneId, s in pairs(states) do
        if s.capturing then
            local isOriginalCapper = s.capturing.capper == src
            local captureBy = tostring(s.capturing.by or '')
            local capturingGangId = (captureBy ~= '' and (not isLeoOwnerId(captureBy))) and captureBy or nil

            if isOriginalCapper and capturingGangId then
                if not hasGangMembersInZone(capturingGangId, zoneId) then
                    abortCapture(zoneId, s, 'all_gang_members_left_zone_disconnect')
                else
                    s.capturing.originalCapperGone = true
                    broadcastStates()
                end
            elseif s.unloading and s.unloading.capper == src then
                Zones:cancelUnload(zoneId, src, nil)
            end
        elseif s.unloading and s.unloading.capper == src then
            Zones:cancelUnload(zoneId, src, nil)
        end
    end
end)

RegisterNetEvent('baseevents:onPlayerDied', function()
    local src = source
    for zoneId, s in pairs(states) do
        if s.capturing then
            local isOriginalCapper = s.capturing.capper == src

            if isOriginalCapper then
                abortCapture(zoneId, s, 'capturer_died')
            elseif s.unloading and s.unloading.capper == src then
                Zones:cancelUnload(zoneId, src, 'Unload aborted due to death.')
            end
        elseif s.unloading and s.unloading.capper == src then
            Zones:cancelUnload(zoneId, src, 'Unload aborted due to death.')
        end
    end
end)
