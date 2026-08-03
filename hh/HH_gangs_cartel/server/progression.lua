local QBCore = exports['qb-core']:GetCoreObject()

GangProgression = GangProgression or {}
GangProgression.__index = GangProgression

local PERIODS = { 'daily', 'weekly', 'monthly' }
local QUEST_GROUPS = { 'civ', 'police', 'ems' }
local QUEST_GROUP_SET = { civ = true, police = true, ems = true }
local QUEST_CACHE = {}
local QUEST_BY_ID = {}
local QUEST_BY_PERIOD = {}
local QUEST_LOGIC_VERSION = '2026-03-25-role-shared-personal-organ'
local EMS_ORGAN_STATE = {
    seq = 0,
    active = nil
}

local function dbg(msg)
    if Config and Config.Debug then
        print(('[GangProgression] %s'):format(tostring(msg)))
    end
end

local function toInt(v, fallback)
    local n = math.floor(tonumber(v) or tonumber(fallback) or 0)
    return n
end

local function decodeJson(payload)
    if type(payload) ~= 'string' or payload == '' then return {} end
    local ok, data = pcall(json.decode, payload)
    if not ok or type(data) ~= 'table' then return {} end
    return data
end

local function encodeJson(payload)
    if type(payload) ~= 'table' then payload = {} end
    return json.encode(payload)
end

local function getCitizenId(src)
    local Player = QBCore.Functions.GetPlayer(src)
    return Player and Player.PlayerData and Player.PlayerData.citizenid or nil
end

local function getGangIdForSource(src)
    if not GangDB or not GangDB.getSelfGang then return nil end
    local gangData = GangDB:getSelfGang(src)
    return gangData and gangData.id or nil
end

local function resolveGangId(ownerOrId)
    local raw = tostring(ownerOrId or '')
    if raw == '' then
        return nil
    end

    local lowered = string.lower(raw)
    if lowered == 'neutral' or lowered == 'police' or lowered:sub(1, 4) == 'leo:' then
        return nil
    end

    local byId = MySQL.single.await('SELECT id FROM gc_gangs WHERE id = ? LIMIT 1', { raw })
    if byId and byId.id then
        return tostring(byId.id)
    end

    local byLabel = MySQL.single.await('SELECT id FROM gc_gangs WHERE LOWER(label) = LOWER(?) LIMIT 1', { raw })
    if byLabel and byLabel.id then
        return tostring(byLabel.id)
    end

    return nil
end

local function toLowerString(v)
    return string.lower(tostring(v or ''))
end

local function listHasValue(list, value)
    local wanted = toLowerString(value)
    if wanted == '' or type(list) ~= 'table' then return false end
    for _, item in ipairs(list) do
        if toLowerString(item) == wanted then
            return true
        end
    end
    return false
end

local function getQuestGroupForSource(src)
    local Player = QBCore.Functions.GetPlayer(src)
    local jobData = Player and Player.PlayerData and Player.PlayerData.job or {}
    local jobName = jobData and jobData.name or ''
    -- Character-role locked pools:
    -- police job -> police quests only
    -- ems/ambulance job -> ems quests only
    -- all other jobs -> civ quests only
    if listHasValue(Config and Config.PoliceJobs or {}, jobName) then
        return 'police'
    end
    if listHasValue(Config and Config.EmsJobs or {}, jobName) then
        return 'ems'
    end
    return 'civ'
end

local function getQuestGroupFromOwnerId(ownerId)
    local prefix = tostring(ownerId or ''):match('^([^:]+):')
    if prefix and QUEST_GROUP_SET[prefix] then
        return prefix
    end
    return nil
end

local function getQuestOwnerForSource(src)
    -- Quest ownership is always player identity, segmented by quest group.
    local citizenId = getCitizenId(src)
    if citizenId and tostring(citizenId) ~= '' then
        local group = getQuestGroupForSource(src)
        return ('%s:%s'):format(tostring(group), tostring(citizenId)), group
    end

    return nil, nil
end

local function isCivilianOwnerId(ownerId)
    return getQuestGroupFromOwnerId(ownerId) ~= nil
end

local function buildEmptyQuestPools()
    local pools = {}
    for _, period in ipairs(PERIODS) do
        pools[period] = {}
        for _, group in ipairs(QUEST_GROUPS) do
            pools[period][group] = {}
        end
    end
    return pools
end

local function safeTableCount(t)
    local n = 0
    for _ in pairs(t or {}) do
        n = n + 1
    end
    return n
end

local function makeQuestCacheKey(gangId, period)
    return ('%s::%s'):format(tostring(gangId), tostring(period))
end

local function getWantedCount(period)
    if period == 'daily' then
        return math.max(0, toInt(Config and Config.QuestRotation and Config.QuestRotation.DailyCount, 3))
    elseif period == 'weekly' then
        return math.max(0, toInt(Config and Config.QuestRotation and Config.QuestRotation.WeeklyCount, 3))
    elseif period == 'monthly' then
        return math.max(0, toInt(Config and Config.QuestRotation and Config.QuestRotation.MonthlyCount, 2))
    end
    return 0
end

local function lerpInt(minVal, maxVal, t)
    local minN = tonumber(minVal) or 0
    local maxN = tonumber(maxVal) or minN
    local clampedT = math.max(0.0, math.min(1.0, tonumber(t) or 0.0))
    return math.floor(minN + ((maxN - minN) * clampedT) + 0.5)
end

local function getQuestMoneyFromDefinition(quest)
    if type(quest) ~= 'table' then
        return 0
    end

    local explicit = tonumber(quest.money)
    if explicit and explicit >= 0 then
        return math.max(0, math.floor(explicit))
    end

    local bands = Config and Config.QuestMoneyBands or {}
    local low = bands.low or {}
    local mid = bands.mid or {}
    local high = bands.high or {}

    local lowMin = math.max(1000, toInt(low.min, 1000))
    local lowMax = math.max(lowMin, toInt(low.max, 5000))
    local lowTargetMax = math.max(1, toInt(low.targetMax, 25))

    local midMin = math.max(17500, toInt(mid.min, 17500))
    local midMax = math.max(midMin, toInt(mid.max, 45000))
    local midTargetMax = math.max(lowTargetMax + 1, toInt(mid.targetMax, 120))

    local highMin = math.max(50000, toInt(high.min, 50000))
    local highMax = math.max(highMin, toInt(high.max, 150000))
    local highTargetMax = math.max(midTargetMax + 1, toInt(high.targetMax, 300))

    local target = math.max(1, toInt(quest.target, 1))
    if target <= lowTargetMax then
        local t = (target - 1) / math.max(1, (lowTargetMax - 1))
        return lerpInt(lowMin, lowMax, t)
    elseif target <= midTargetMax then
        local t = (target - lowTargetMax) / math.max(1, (midTargetMax - lowTargetMax))
        return lerpInt(midMin, midMax, t)
    else
        local capped = math.min(target, highTargetMax)
        local t = (capped - midTargetMax) / math.max(1, (highTargetMax - midTargetMax))
        return lerpInt(highMin, highMax, t)
    end
end

local function getPoolSize(period, questGroup)
    local group = QUEST_GROUP_SET[tostring(questGroup or '')] and tostring(questGroup) or 'civ'
    local byPeriod = QUEST_BY_PERIOD[tostring(period or '')] or {}
    local pool = byPeriod[group] or {}
    if group ~= 'civ' and #pool == 0 then
        pool = byPeriod.civ or {}
    end
    return #pool
end

local function joinQuestIds(ids)
    local list = {}
    for _, id in ipairs(ids or {}) do
        list[#list + 1] = tostring(id)
    end
    return table.concat(list, ',')
end

local function periodKey(period)
    if period == 'daily' then
        return os.date('!%Y-%m-%d')
    elseif period == 'weekly' then
        return os.date('!%Y-W%W')
    elseif period == 'monthly' then
        return os.date('!%Y-%m')
    end
    return os.date('!%Y-%m-%d')
end

local function hashString(input)
    local hash = 2166136261
    local text = tostring(input or '')
    for i = 1, #text do
        hash = hash ~ string.byte(text, i)
        hash = (hash * 16777619) % 2147483647
    end
    return math.abs(hash)
end

local function buildQuestPools()
    QUEST_BY_ID = {}
    QUEST_BY_PERIOD = buildEmptyQuestPools()

    local catalog = (Config and Config.QuestCatalog) or {}
    local function parseQuestGroups(quest)
        local groups = {}
        if type(quest.roles) == 'table' then
            for k, v in pairs(quest.roles) do
                if type(k) == 'number' then
                    local role = toLowerString(v)
                    if QUEST_GROUP_SET[role] then groups[role] = true end
                elseif v == true then
                    local role = toLowerString(k)
                    if QUEST_GROUP_SET[role] then groups[role] = true end
                end
            end
        elseif type(quest.roles) == 'string' then
            local role = toLowerString(quest.roles)
            if QUEST_GROUP_SET[role] then groups[role] = true end
        end
        if next(groups) == nil and type(quest.role) == 'string' then
            local role = toLowerString(quest.role)
            if QUEST_GROUP_SET[role] then groups[role] = true end
        end
        if next(groups) == nil then
            groups.civ = true
        end
        return groups
    end

    for idx, quest in ipairs(catalog) do
        if type(quest) == 'table' and quest.id and quest.period and quest.category then
            local questPeriod = tostring(quest.period)
            local questGroups = parseQuestGroups(quest)
            local q = {
                id = tostring(quest.id),
                label = tostring(quest.label or quest.id),
                period = questPeriod,
                category = tostring(quest.category),
                target = math.max(1, toInt(quest.target, 1)),
                xp = math.max(0, toInt(quest.xp, 0)),
                money = math.max(0, toInt(getQuestMoneyFromDefinition(quest), 0)),
                roles = questGroups,
                -- Quests are XP-only rewards (no gang points).
                points = 0
            }
            QUEST_BY_ID[q.id] = q
            if QUEST_BY_PERIOD[q.period] then
                for role, allowed in pairs(q.roles) do
                    if allowed and QUEST_BY_PERIOD[q.period][role] then
                        local pool = QUEST_BY_PERIOD[q.period][role]
                        pool[#pool + 1] = q
                    end
                end
            else
                dbg(('Skipped quest with invalid period at index %d: id=%s period=%s'):format(
                    idx, tostring(q.id), tostring(q.period)
                ))
            end
        else
            dbg(('Skipped invalid quest entry at index %d'):format(idx))
        end
    end

    dbg(('Quest pools initialized: daily(c/p/e)=%d/%d/%d weekly(c/p/e)=%d/%d/%d monthly(c/p/e)=%d/%d/%d'):format(
        #(QUEST_BY_PERIOD.daily.civ or {}), #(QUEST_BY_PERIOD.daily.police or {}), #(QUEST_BY_PERIOD.daily.ems or {}),
        #(QUEST_BY_PERIOD.weekly.civ or {}), #(QUEST_BY_PERIOD.weekly.police or {}), #(QUEST_BY_PERIOD.weekly.ems or {}),
        #(QUEST_BY_PERIOD.monthly.civ or {}), #(QUEST_BY_PERIOD.monthly.police or {}), #(QUEST_BY_PERIOD.monthly.ems or {})
    ))
end

local function getPoolForGroup(period, questGroup)
    local group = QUEST_GROUP_SET[tostring(questGroup or '')] and tostring(questGroup) or 'civ'
    local byPeriod = QUEST_BY_PERIOD[tostring(period or '')] or {}
    local pool = byPeriod[group] or {}
    if group ~= 'civ' and #pool == 0 then
        group = 'civ'
        pool = byPeriod[group] or {}
    end
    return pool, group
end

local function pickQuestIdsDeterministic(period, count, questGroup)
    local pool, effectiveGroup = getPoolForGroup(period, questGroup)
    local wanted = math.min(math.max(0, toInt(count, 0)), #pool)
    local picked = {}
    if wanted <= 0 then
        return picked
    end

    -- Server-wide rotation seed per quest group: all civs share civ quests,
    -- all police share police quests, all ems share ems quests.
    local seed = hashString(('global|%s|%s|%s'):format(tostring(effectiveGroup), tostring(period), periodKey(period)))
    local candidates = {}
    for i = 1, #pool do
        candidates[i] = pool[i]
    end

    for _ = 1, wanted do
        if #candidates == 0 then break end
        seed = ((seed * 1103515245) + 12345) % 2147483647
        local idx = (seed % #candidates) + 1
        picked[#picked + 1] = candidates[idx].id
        table.remove(candidates, idx)
    end

    return picked
end

local function nextResetEpoch(period)
    local now = os.time()
    local t = os.date('!*t', now)
    if period == 'daily' then
        t.hour = 0
        t.min = 0
        t.sec = 0
        return os.time(t) + 86400
    elseif period == 'weekly' then
        t.hour = 0
        t.min = 0
        t.sec = 0
        local wday = t.wday -- 1 Sunday
        local daysUntilMonday = (9 - wday) % 7
        if daysUntilMonday == 0 then daysUntilMonday = 7 end
        return os.time(t) + (daysUntilMonday * 86400)
    elseif period == 'monthly' then
        t.day = 1
        t.hour = 0
        t.min = 0
        t.sec = 0
        t.month = t.month + 1
        if t.month > 12 then
            t.month = 1
            t.year = t.year + 1
        end
        return os.time(t)
    end
    return now + 86400
end

local function ensureSchema()
    local function safeQuery(sql, params)
        local ok, result = pcall(MySQL.query.await, sql, params or {})
        if not ok then
            dbg(('Schema query failed: %s'):format(tostring(result)))
            return nil
        end
        return result
    end

    local function addColumnIfMissing(tableName, columnName, definition)
        local rows = safeQuery([[
            SELECT 1
            FROM INFORMATION_SCHEMA.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE()
              AND TABLE_NAME = ?
              AND COLUMN_NAME = ?
            LIMIT 1
        ]], { tableName, columnName })
        if rows and rows[1] then
            return
        end
        safeQuery(('ALTER TABLE `%s` ADD COLUMN `%s` %s'):format(tableName, columnName, definition))
    end

    addColumnIfMissing('gc_gangs', 'gang_xp', 'INT NOT NULL DEFAULT 0')
    addColumnIfMissing('gc_gangs', 'gang_level', 'INT NOT NULL DEFAULT 1')
    addColumnIfMissing('gc_gangs', 'gang_points_spent', 'INT NOT NULL DEFAULT 0')
    addColumnIfMissing('gc_gangs', 'gang_points_bonus', 'INT NOT NULL DEFAULT 0')

    safeQuery([[
        CREATE TABLE IF NOT EXISTS `gc_gang_quests` (
            `gang_id` VARCHAR(64) NOT NULL,
            `period_type` VARCHAR(16) NOT NULL,
            `period_key` VARCHAR(32) NOT NULL,
            `assignments_json` LONGTEXT NULL,
            `progress_json` LONGTEXT NULL,
            `completed_json` LONGTEXT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`gang_id`, `period_type`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
end

local function getXpPerLevel()
    return math.max(1, toInt(Config and Config.Progression and Config.Progression.XpPerLevel, 100))
end

local function getLevelBaseXp()
    return math.max(1, toInt(Config and Config.Progression and Config.Progression.LevelBaseXp, getXpPerLevel()))
end

local function getLevelStepXp()
    return math.max(0, toInt(Config and Config.Progression and Config.Progression.LevelStepXp, 50))
end

local function getMaxLevel()
    return math.max(1, toInt(Config and Config.Progression and Config.Progression.MaxLevel, 500))
end

local function getPointsPerLevel()
    return math.max(1, toInt(Config and Config.Progression and Config.Progression.PointsPerLevel, 1))
end

local function xpNeededForCurrentLevel(level)
    local lvl = math.max(1, toInt(level, 1))
    return getLevelBaseXp() + ((lvl - 1) * getLevelStepXp())
end

local function totalXpToReachLevel(level)
    local wanted = math.max(1, toInt(level, 1))
    local total = 0
    for lvl = 1, (wanted - 1) do
        total = total + xpNeededForCurrentLevel(lvl)
    end
    return total
end

local function levelFromXp(xp)
    local totalXp = math.max(0, toInt(xp, 0))
    local lvl = 1
    local maxLevel = getMaxLevel()
    while lvl < maxLevel do
        local needed = xpNeededForCurrentLevel(lvl)
        if totalXp < needed then
            break
        end
        totalXp = totalXp - needed
        lvl = lvl + 1
    end
    return lvl
end

local function getGangProgression(gangId)
    if not gangId then return nil end
    local row = MySQL.single.await([[
        SELECT id, COALESCE(gang_xp, 0) AS gang_xp, COALESCE(gang_level, 1) AS gang_level,
               COALESCE(gang_points_spent, 0) AS gang_points_spent, COALESCE(gang_points_bonus, 0) AS gang_points_bonus
        FROM gc_gangs
        WHERE id = ?
        LIMIT 1
    ]], { gangId })
    if not row then return nil end

    local xp = math.max(0, toInt(row.gang_xp, 0))
    local computedLevel = levelFromXp(xp)
    local level = math.max(1, toInt(row.gang_level, computedLevel))
    if level ~= computedLevel then
        level = computedLevel
        MySQL.update.await('UPDATE gc_gangs SET gang_level = ? WHERE id = ?', { level, gangId })
    end

    local spent = math.max(0, toInt(row.gang_points_spent, 0))
    local bonus = math.max(0, toInt(row.gang_points_bonus, 0))
    local totalPoints = (level * getPointsPerLevel()) + bonus
    local available = math.max(0, totalPoints - spent)
    local xpAtCurrentLevelStart = totalXpToReachLevel(level)
    local xpIntoLevel = math.max(0, xp - xpAtCurrentLevelStart)
    local nextLevelRequirement = xpNeededForCurrentLevel(level)
    local nextLevelXp = level >= getMaxLevel() and xp or totalXpToReachLevel(level + 1)

    return {
        gangId = tostring(gangId),
        xp = xp,
        level = level,
        xpIntoLevel = xpIntoLevel,
        nextLevelRequirement = nextLevelRequirement,
        levelBaseXp = getLevelBaseXp(),
        levelStepXp = getLevelStepXp(),
        pointsSpent = spent,
        pointsBonus = bonus,
        pointsTotal = totalPoints,
        pointsAvailable = available,
        nextLevelXp = nextLevelXp
    }
end

local function notifyGang(gangId, message, ntype)
    if not gangId or not message then return end
    local rows = MySQL.query.await('SELECT identifier FROM gc_gang_members WHERE gang_id = ?', { gangId }) or {}
    if #rows == 0 then return end

    local byCid = {}
    for _, row in ipairs(rows) do
        byCid[tostring(row.identifier)] = true
    end

    for _, pid in ipairs(GetPlayers()) do
        local src = tonumber(pid)
        local cid = getCitizenId(src)
        if cid and byCid[cid] then
            TriggerClientEvent('QBCore:Notify', src, tostring(message), ntype or 'primary')
            TriggerClientEvent('gc:refreshGangData', src)
        end
    end
end

local function addGangLog(gangId, text)
    if not gangId or not text then return end
    if GangDB and GangDB.addLog then
        GangDB:addLog(gangId, text)
    else
        MySQL.insert.await('INSERT INTO gc_gang_logs (gang_id, entry) VALUES (?, ?)', { gangId, text })
    end
end

local function awardBonusPoints(gangId, amount, reason)
    local pts = math.max(0, toInt(amount, 0))
    if pts <= 0 then return false end

    MySQL.update.await('UPDATE gc_gangs SET gang_points_bonus = COALESCE(gang_points_bonus, 0) + ? WHERE id = ?', {
        pts, gangId
    })
    addGangLog(gangId, ('Gang points bonus +%d (%s)'):format(pts, tostring(reason or 'reward')))
    return true
end

local function spendPoints(gangId, amount, reason)
    local cost = math.max(0, toInt(amount, 0))
    if cost <= 0 then
        return true, nil, getGangProgression(gangId)
    end

    local p = getGangProgression(gangId)
    if not p then
        return false, 'Gang progression not found.'
    end
    if p.pointsAvailable < cost then
        return false, ('Need %d gang points (have %d).'):format(cost, p.pointsAvailable), p
    end

    MySQL.update.await('UPDATE gc_gangs SET gang_points_spent = COALESCE(gang_points_spent, 0) + ? WHERE id = ?', {
        cost, gangId
    })
    addGangLog(gangId, ('Gang points spent -%d (%s)'):format(cost, tostring(reason or 'upgrade')))
    return true, nil, getGangProgression(gangId)
end

local function addXp(gangId, amount, reason)
    local gain = math.max(0, toInt(amount, 0))
    if gain <= 0 then
        return false, 'xp_gain_zero'
    end

    local before = getGangProgression(gangId)
    if not before then
        return false, 'gang_not_found'
    end

    local newXp = before.xp + gain
    local newLevel = levelFromXp(newXp)

    MySQL.update.await('UPDATE gc_gangs SET gang_xp = ?, gang_level = ? WHERE id = ?', {
        newXp, newLevel, gangId
    })
    addGangLog(gangId, ('Gang XP +%d (%s)'):format(gain, tostring(reason or 'activity')))

    local after = getGangProgression(gangId)
    if after and after.level > before.level then
        notifyGang(gangId, ('Gang leveled up: %d -> %d'):format(before.level, after.level), 'success')
    end
    return true, nil, after
end

local function addPlayerBankMoney(src, amount, reason)
    local rewardSrc = tonumber(src) or 0
    local cash = math.max(0, toInt(amount, 0))
    if rewardSrc <= 0 then
        return false, 'invalid_source'
    end
    if cash <= 0 then
        return false, 'cash_gain_zero'
    end

    local Player = QBCore.Functions.GetPlayer(rewardSrc)
    if not Player then
        return false, 'player_not_found'
    end

    Player.Functions.AddMoney('bank', cash, tostring(reason or 'gang-quest-reward'))
    TriggerClientEvent('QBCore:Notify', rewardSrc, ('Quest reward: +$%d to your bank'):format(cash), 'success')
    return true
end

local function resolveRewardSource(meta, explicitSource)
    local src = tonumber(explicitSource) or 0
    if src > 0 then
        return src
    end
    if type(meta) ~= 'table' then
        return 0
    end
    src = tonumber(meta.rewardSrc) or tonumber(meta.src) or tonumber(meta.playerSrc) or tonumber(meta.capper) or tonumber(meta.killer) or 0
    if src > 0 then
        return src
    end
    return 0
end

local function upsertQuestState(gangId, period, key, assignments, progress, completed)
    MySQL.update.await([[
        INSERT INTO gc_gang_quests (gang_id, period_type, period_key, assignments_json, progress_json, completed_json)
        VALUES (?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            period_key = VALUES(period_key),
            assignments_json = VALUES(assignments_json),
            progress_json = VALUES(progress_json),
            completed_json = VALUES(completed_json)
    ]], {
        tostring(gangId),
        tostring(period),
        tostring(key),
        encodeJson(assignments),
        encodeJson(progress),
        encodeJson(completed)
    })
end

local function assignmentsEqual(a, b)
    local lenA = #(a or {})
    local lenB = #(b or {})
    if lenA ~= lenB then
        return false
    end
    for i = 1, lenA do
        if tostring(a[i]) ~= tostring(b[i]) then
            return false
        end
    end
    return true
end

local function filterQuestProgressForAssignments(progress, completed, assignments)
    local srcProgress = type(progress) == 'table' and progress or {}
    local srcCompleted = type(completed) == 'table' and completed or {}
    local nextProgress, nextCompleted = {}, {}
    for _, questId in ipairs(assignments or {}) do
        local id = tostring(questId)
        nextProgress[id] = math.max(0, toInt(srcProgress[id], 0))
        nextCompleted[id] = srcCompleted[id] == true
    end
    return nextProgress, nextCompleted
end

local function ensurePeriodState(gangId, period)
    local cacheKey = makeQuestCacheKey(gangId, period)
    local currentKey = periodKey(period)
    local cached = QUEST_CACHE[cacheKey]
    if cached and cached.periodKey == currentKey then
        return cached
    end

    local wanted = getWantedCount(period)
    local ownerQuestGroup = getQuestGroupFromOwnerId(gangId) or 'civ'
    local effectiveQuestGroup = ownerQuestGroup
    local poolSize = getPoolSize(period, effectiveQuestGroup)
    if poolSize <= 0 and effectiveQuestGroup ~= 'civ' then
        effectiveQuestGroup = 'civ'
        poolSize = getPoolSize(period, effectiveQuestGroup)
    end
    if poolSize <= 0 and ((Config and Config.QuestCatalog and #Config.QuestCatalog > 0) or false) then
        dbg(('Quest pool empty in ensurePeriodState(gang=%s period=%s); rebuilding pools now.'):format(
            tostring(gangId), tostring(period)
        ))
        buildQuestPools()
        poolSize = getPoolSize(period, effectiveQuestGroup)
    end

    dbg(('ensurePeriodState owner=%s group=%s effective=%s period=%s key=%s wanted=%d pool=%d'):format(
        tostring(gangId), tostring(ownerQuestGroup), tostring(effectiveQuestGroup), tostring(period), tostring(currentKey), wanted, poolSize
    ))

    local row = MySQL.single.await([[
        SELECT period_key, assignments_json, progress_json, completed_json
        FROM gc_gang_quests
        WHERE gang_id = ? AND period_type = ?
        LIMIT 1
    ]], { gangId, period })

    local expectedAssignments = pickQuestIdsDeterministic(period, wanted, effectiveQuestGroup)
    local state
    if row and tostring(row.period_key or '') == currentKey then
        state = {
            gangId = tostring(gangId),
            period = period,
            periodKey = currentKey,
            assignments = decodeJson(row.assignments_json),
            progress = decodeJson(row.progress_json),
            completed = decodeJson(row.completed_json)
        }

        local validAssignments = {}
        local seen = {}
        for _, questId in ipairs(state.assignments or {}) do
            local id = tostring(questId)
            local def = QUEST_BY_ID[id]
            if def and def.period == period and def.roles and def.roles[effectiveQuestGroup] and not seen[id] then
                seen[id] = true
                validAssignments[#validAssignments + 1] = id
            end
        end

        local desired = math.min(wanted, getPoolSize(period, effectiveQuestGroup))
        dbg(('Existing quest row gang=%s period=%s rowKey=%s assignmentsRaw=%d valid=%d desired=%d'):format(
            tostring(gangId),
            tostring(period),
            tostring(row.period_key),
            #state.assignments,
            #validAssignments,
            desired
        ))

        -- Auto-heal stale/empty rows so quests appear immediately after config updates.
        local mustReassign = (not assignmentsEqual(validAssignments, expectedAssignments))
        if Config and Config.Debug then
            dbg(('Quest assignment check owner=%s period=%s expected=[%s] current=[%s] reassign=%s'):format(
                tostring(gangId),
                tostring(period),
                joinQuestIds(expectedAssignments),
                joinQuestIds(validAssignments),
                tostring(mustReassign)
            ))
        end
        if mustReassign then
            state.assignments = expectedAssignments
            state.progress, state.completed = filterQuestProgressForAssignments(state.progress, state.completed, state.assignments)
            dbg(('Regenerated %s quests for gang %s (wanted=%d had=%d)'):format(
                tostring(period), tostring(gangId), wanted, #validAssignments
            ))
            upsertQuestState(gangId, period, currentKey, state.assignments, state.progress, state.completed)
        else
            state.assignments = validAssignments
        end
    else
        local assignmentIds = expectedAssignments
        state = {
            gangId = tostring(gangId),
            period = period,
            periodKey = currentKey,
            assignments = assignmentIds,
            progress = {},
            completed = {}
        }
        dbg(('Created new quest row gang=%s period=%s assignments=%d wanted=%d pool=%d'):format(
            tostring(gangId), tostring(period), #assignmentIds, wanted, getPoolSize(period, effectiveQuestGroup)
        ))
        upsertQuestState(gangId, period, currentKey, state.assignments, state.progress, state.completed)
    end

    dbg(('ensurePeriodState result gang=%s period=%s assignments=%d'):format(
        tostring(gangId), tostring(period), #(state.assignments or {})
    ))

    QUEST_CACHE[cacheKey] = state
    return state
end

local function progressQuestCategory(gangId, category, amount, meta, explicitRewardSource)
    local gain = math.max(0, toInt(amount, 0))
    if gain <= 0 then return end
    if not Config or not Config.QuestRotation or Config.QuestRotation.Enabled == false then return end
    local ownerType = isCivilianOwnerId(gangId) and 'personal' or 'gang'
    local ownerQuestGroup = getQuestGroupFromOwnerId(gangId) or 'civ'

    local completedNow = {}
    for _, period in ipairs(PERIODS) do
        local state = ensurePeriodState(gangId, period)
        local changed = false
        for _, questId in ipairs(state.assignments or {}) do
            local def = QUEST_BY_ID[tostring(questId)]
            if def and def.category == category and state.completed[def.id] ~= true then
                local current = math.max(0, toInt(state.progress[def.id], 0))
                local nextValue = current + gain
                state.progress[def.id] = nextValue
                changed = true
                if nextValue >= def.target then
                    state.completed[def.id] = true
                    completedNow[#completedNow + 1] = def
                end
            end
        end

        if changed then
            upsertQuestState(gangId, period, state.periodKey, state.assignments, state.progress, state.completed)
        end
    end

    if #completedNow > 0 then
        local rewardSrc = resolveRewardSource(meta, explicitRewardSource)
        local targetGangXpId = nil
        if ownerQuestGroup == 'civ' then
            if ownerType == 'gang' then
                targetGangXpId = gangId
            elseif rewardSrc > 0 then
                targetGangXpId = getGangIdForSource(rewardSrc)
            end
        end

        for _, quest in ipairs(completedNow) do
            if targetGangXpId then
                addXp(targetGangXpId, quest.xp, ('quest:%s'):format(quest.id))
            end
            local cashReward = math.max(0, toInt(quest.money, getQuestMoneyFromDefinition(quest)))
            local payoutInfo = ''
            if cashReward > 0 then
                local paid, why = addPlayerBankMoney(rewardSrc, cashReward, ('quest:%s'):format(quest.id))
                if paid then
                    local playerName = GetPlayerName(rewardSrc) or ('ID ' .. tostring(rewardSrc))
                    payoutInfo = (', +$%d to %s bank'):format(cashReward, tostring(playerName))
                    if targetGangXpId then
                        addGangLog(targetGangXpId, ('Member quest payout +$%d to %s (%s)'):format(
                            cashReward, tostring(playerName), tostring(quest.id)
                        ))
                    end
                else
                    payoutInfo = (', +$%d bank payout failed (%s)'):format(cashReward, tostring(why or 'unknown'))
                    if targetGangXpId then
                        addGangLog(targetGangXpId, ('Member quest payout failed +$%d (%s)'):format(cashReward, tostring(why or 'unknown')))
                    end
                end
            end
            local xpShown = targetGangXpId and toInt(quest.xp, 0) or 0
            local text = ('Quest complete: %s (+%d XP%s)'):format(quest.label, xpShown, payoutInfo)
            if targetGangXpId then
                notifyGang(targetGangXpId, text, 'success')
            elseif rewardSrc > 0 then
                TriggerClientEvent('QBCore:Notify', rewardSrc, text, 'success')
            end
        end
    end
end

local function snapshotForGang(gangId)
    local ownerQuestGroup = getQuestGroupFromOwnerId(gangId) or 'civ'
    local progression
    if isCivilianOwnerId(gangId) then
        progression = {
            gangId = tostring(gangId),
            xp = 0,
            level = 1,
            xpIntoLevel = 0,
            nextLevelRequirement = 0,
            levelBaseXp = 0,
            levelStepXp = 0,
            pointsSpent = 0,
            pointsBonus = 0,
            pointsTotal = 0,
            pointsAvailable = 0,
            nextLevelXp = 0
        }
    else
        progression = getGangProgression(gangId)
        if not progression then
            dbg(('snapshotForGang failed: no progression for gang=%s'):format(tostring(gangId)))
            return nil
        end
    end

    local quests = {
        daily = {},
        weekly = {},
        monthly = {}
    }

    for _, period in ipairs(PERIODS) do
        local state = ensurePeriodState(gangId, period)
        dbg(('snapshotForGang period=%s assignments=%d progressKeys=%d completedKeys=%d'):format(
            tostring(period),
            #(state.assignments or {}),
            safeTableCount(state.progress),
            safeTableCount(state.completed)
        ))
        for _, questId in ipairs(state.assignments or {}) do
            local def = QUEST_BY_ID[tostring(questId)]
            if def then
                local xpReward = ownerQuestGroup == 'civ' and toInt(def.xp, 0) or 0
                quests[period][#quests[period] + 1] = {
                    id = def.id,
                    label = def.label,
                    category = def.category,
                    target = def.target,
                    progress = math.max(0, toInt(state.progress[def.id], 0)),
                    completed = state.completed[def.id] == true,
                    xpReward = xpReward,
                    moneyReward = def.money,
                    pointReward = def.points
                }
            end
        end
        dbg(('snapshotForGang rendered period=%s quests=%d'):format(
            tostring(period), #quests[period]
        ))
    end

    dbg(('snapshotForGang complete gang=%s level=%d xp=%d daily=%d weekly=%d monthly=%d'):format(
        tostring(gangId),
        toInt(progression.level, 1),
        toInt(progression.xp, 0),
        #quests.daily,
        #quests.weekly,
        #quests.monthly
    ))

    return {
        progression = progression,
        quests = quests,
        resetsAt = {
            daily = nextResetEpoch('daily'),
            weekly = nextResetEpoch('weekly'),
            monthly = nextResetEpoch('monthly')
        }
    }
end

function GangProgression:getSnapshotForGang(gangId)
    return snapshotForGang(gangId)
end

function GangProgression:getSnapshotForSource(src)
    local ownerId, ownerType = getQuestOwnerForSource(src)
    if not ownerId then
        dbg(('getSnapshotForSource no owner found for src=%s'):format(tostring(src)))
        return nil
    end
    if Config and Config.Debug then
        dbg(('getSnapshotForSource src=%s owner=%s type=%s'):format(
            tostring(src), tostring(ownerId), tostring(ownerType)
        ))
    end
    return snapshotForGang(ownerId)
end

function GangProgression:addXpToGang(gangId, amount, reason)
    return addXp(gangId, amount, reason)
end

function GangProgression:addXpToSource(src, amount, reason)
    local gangId = getGangIdForSource(src)
    if not gangId then return false, 'not_in_gang' end
    return addXp(gangId, amount, reason)
end

function GangProgression:progressCategoryForGang(gangId, category, amount, meta)
    if Config and Config.Debug then
        dbg(('progressCategoryForGang ignored (civilian-only quests). gangId=%s category=%s'):format(
            tostring(gangId), tostring(category)
        ))
    end
    return false, 'quests_are_civilian_only'
end

function GangProgression:progressCategoryForSource(src, category, amount, meta)
    local ownerId, ownerType = getQuestOwnerForSource(src)
    if not ownerId then return false, 'owner_not_found' end
    if Config and Config.Debug then
        dbg(('progressCategoryForSource src=%s owner=%s type=%s category=%s amount=%s'):format(
            tostring(src), tostring(ownerId), tostring(ownerType), tostring(category), tostring(amount)
        ))
    end
    progressQuestCategory(ownerId, tostring(category or ''), amount, meta, src)
    return true
end

function GangProgression:canAffordRequirementBySource(src, requirement)
    local req = type(requirement) == 'table' and requirement or {}
    local gangId = getGangIdForSource(src)
    if not gangId then
        return false, 'You must be in a gang for this upgrade.', nil
    end
    local p = getGangProgression(gangId)
    if not p then
        return false, 'Gang progression data unavailable.', nil
    end

    local needLevel = math.max(0, toInt(req.level, 0))
    local needPoints = math.max(0, toInt(req.points, 0))
    if p.level < needLevel then
        return false, ('Gang level %d required (current %d).'):format(needLevel, p.level), p
    end
    if p.pointsAvailable < needPoints then
        return false, ('Need %d gang points (current %d).'):format(needPoints, p.pointsAvailable), p
    end
    return true, nil, p
end

function GangProgression:spendPointsBySource(src, amount, reason)
    local gangId = getGangIdForSource(src)
    if not gangId then
        return false, 'You must be in a gang.'
    end
    local ok, err, p = spendPoints(gangId, amount, reason)
    if ok then
        notifyGang(gangId, ('Gang points spent: %d (%s)'):format(toInt(amount, 0), tostring(reason or 'upgrade')), 'primary')
    end
    return ok, err, p
end

function GangProgression:awardBonusPointsBySource(src, amount, reason)
    local gangId = getGangIdForSource(src)
    if not gangId then
        return false, 'You must be in a gang.'
    end
    local ok = awardBonusPoints(gangId, amount, reason)
    if ok then
        notifyGang(gangId, ('Gang points reward: +%d (%s)'):format(toInt(amount, 0), tostring(reason or 'reward')), 'success')
    end
    return ok
end

function GangProgression:onZoneCaptured(newOwner, zoneId, capperSrc)
    local capper = tonumber(capperSrc) or 0
    if capper > 0 then
        local Player = QBCore.Functions.GetPlayer(capper)
        local jobName = Player and Player.PlayerData and Player.PlayerData.job and Player.PlayerData.job.name or ''
        local onDuty = Player and Player.PlayerData and Player.PlayerData.job and Player.PlayerData.job.onduty == true
        if listHasValue(Config and Config.PoliceJobs or {}, jobName) and onDuty then
            dbg(('onZoneCaptured: skipping gang XP for LEO capper src=%s job=%s zone=%s'):format(
                tostring(capper), tostring(jobName), tostring(zoneId)
            ))
            return
        end
    end

    -- Prefer the capper's gang ID when available.
    -- This is the most reliable source for "which gang should get XP".
    local targetGangId = nil
    if capper > 0 then
        targetGangId = getGangIdForSource(capper)
    end

    if not targetGangId then
        local owner = tostring(newOwner or '')
        targetGangId = resolveGangId(owner)
    end

    if not targetGangId then
        dbg(('onZoneCaptured: no valid gang target for owner=%s capper=%s zone=%s'):format(
            tostring(newOwner), tostring(capper), tostring(zoneId)
        ))
        return
    end

    local xp = toInt(Config and Config.Progression and Config.Progression.CaptureZoneXp, 12)
    addXp(targetGangId, xp, ('zone_capture:%s'):format(tostring(zoneId)))

    local questOwnerId = getQuestOwnerForSource(capperSrc)
    if questOwnerId then
        progressQuestCategory(questOwnerId, 'zone_capture', 1, { zoneId = zoneId, capper = capperSrc, rewardSrc = capperSrc }, capperSrc)
    end
end

function GangProgression:onZoneKill(killerSrc, zoneId)
    local gangId = getGangIdForSource(killerSrc)
    if not gangId then return end
    local xp = toInt(Config and Config.Progression and Config.Progression.CaptureZoneKillXp, 4)
    addXp(gangId, xp, ('zone_kill:%s'):format(tostring(zoneId)))
    local questOwnerId = getQuestOwnerForSource(killerSrc)
    if questOwnerId then
        progressQuestCategory(questOwnerId, 'zone_kill', 1, { zoneId = zoneId, killer = killerSrc, rewardSrc = killerSrc }, killerSrc)
    end
end

function GangProgression:onTruckUnloaded(src, zoneId)
    local gangId = getGangIdForSource(src)
    if not gangId then return end
    local xp = toInt(Config and Config.Progression and Config.Progression.TruckUnloadXp, 6)
    addXp(gangId, xp, ('truck_unload:%s'):format(tostring(zoneId)))
    local questOwnerId = getQuestOwnerForSource(src)
    if questOwnerId then
        progressQuestCategory(questOwnerId, 'truck_unload', 1, { zoneId = zoneId, rewardSrc = src }, src)
    end
end

function GangProgression:onTruckTurnedIn(src, zoneId)
    local gangId = getGangIdForSource(src)
    if not gangId then return end
    local xp = toInt(Config and Config.Progression and Config.Progression.TruckTurnInXp, 10)
    addXp(gangId, xp, ('truck_turnin:%s'):format(tostring(zoneId)))
    local questOwnerId = getQuestOwnerForSource(src)
    if questOwnerId then
        progressQuestCategory(questOwnerId, 'truck_turnin', 1, { zoneId = zoneId, rewardSrc = src }, src)
    end
end

RegisterNetEvent('hh_gangquests:server:progressForPlayer', function(category, amount, meta, explicitSrc)
    local src = source
    if src == 0 then
        src = tonumber(explicitSrc) or 0
    end
    if src and src > 0 then
        GangProgression:progressCategoryForSource(src, category, amount, meta)
    end
end)

-- Standalone quest UI integration point (separate from gang UI).
RegisterNetEvent('hh_quests:server:requestSnapshot', function()
    local src = source
    local snapshot = GangProgression:getSnapshotForSource(src)
    TriggerClientEvent('hh_quests:client:receiveSnapshot', src, snapshot)
end)

AddEventHandler('hh_gangquests:server:progressForPlayerRaw', function(src, category, amount, meta)
    src = tonumber(src) or 0
    if src > 0 then
        GangProgression:progressCategoryForSource(src, category, amount, meta)
    end
end)

AddEventHandler('hh_gangquests:server:addXpForPlayerRaw', function(src, amount, reason)
    src = tonumber(src) or 0
    if src > 0 then
        GangProgression:addXpToSource(src, amount, reason)
    end
end)

-- Generic objective hooks for external resources (gas stations / ped robberies).
local function progressFromSource(category, amount, meta, explicitSrc)
    local src = tonumber(explicitSrc) or tonumber(source) or 0
    if src > 0 then
        GangProgression:progressCategoryForSource(src, category, amount or 1, meta)
    end
end

local function progressForRoleSource(requiredRole, category, amount, meta, explicitSrc)
    local src = tonumber(explicitSrc) or tonumber(source) or 0
    if src <= 0 then
        return
    end
    local role = getQuestGroupForSource(src)
    if role ~= tostring(requiredRole) then
        if Config and Config.Debug then
            dbg(('Role-locked quest ignored src=%s need=%s have=%s category=%s'):format(
                tostring(src), tostring(requiredRole), tostring(role), tostring(category)
            ))
        end
        return
    end
    GangProgression:progressCategoryForSource(src, category, amount or 1, meta)
end

local function getOnlineSourcesByQuestGroup(groupName)
    local wanted = tostring(groupName or '')
    local found = {}
    for _, pid in ipairs(GetPlayers()) do
        local src = tonumber(pid) or 0
        if src > 0 and getQuestGroupForSource(src) == wanted then
            found[#found + 1] = src
        end
    end
    return found
end

local function notifyQuestGroup(groupName, message, notifyType)
    if not message or message == '' then return end
    local targets = getOnlineSourcesByQuestGroup(groupName)
    for _, src in ipairs(targets) do
        TriggerClientEvent('QBCore:Notify', src, tostring(message), notifyType or 'primary')
    end
end

local function randomItem(list)
    if type(list) ~= 'table' or #list == 0 then
        return nil
    end
    return list[math.random(1, #list)]
end

local function normalizeRoutePoint(v)
    if type(v) == 'vector4' then
        return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, h = v.w + 0.0 }
    elseif type(v) == 'vector3' then
        return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, h = nil }
    elseif type(v) == 'table' then
        local x = tonumber(v.x) or tonumber(v[1]) or 0.0
        local y = tonumber(v.y) or tonumber(v[2]) or 0.0
        local z = tonumber(v.z) or tonumber(v[3]) or 0.0
        local h = tonumber(v.h) or tonumber(v.w) or tonumber(v.heading) or tonumber(v[4])
        return { x = x, y = y, z = z, h = h }
    end
    return nil
end

local function getOrganConfig()
    local cfg = Config and Config.EmsOrganTransplant or {}
    local vehicleModels = {}
    if type(cfg.VehicleModels) == 'table' then
        for _, modelName in ipairs(cfg.VehicleModels) do
            if type(modelName) == 'string' and modelName ~= '' then
                vehicleModels[#vehicleModels + 1] = modelName
            end
        end
    end
    if #vehicleModels == 0 then
        vehicleModels = { 'ambulance' }
    end

    local routes = {}
    if type(cfg.Routes) == 'table' then
        for _, route in ipairs(cfg.Routes) do
            if type(route) == 'table' then
                local spawnPoint = normalizeRoutePoint(route.spawn or route.pickup or route.from or route[1])
                local dropoffPoint = normalizeRoutePoint(route.dropoff or route.to or route[2])
                if spawnPoint and dropoffPoint then
                    routes[#routes + 1] = {
                        spawn = spawnPoint,
                        dropoff = dropoffPoint
                    }
                end
            end
        end
    end

    return {
        enabled = cfg.Enabled == true,
        intervalMin = math.max(60, toInt(cfg.SpawnIntervalMinSec, 900)),
        intervalMax = math.max(120, toInt(cfg.SpawnIntervalMaxSec, 1800)),
        payoutMin = math.max(0, toInt(cfg.PayoutMin, 18000)),
        payoutMax = math.max(math.max(0, toInt(cfg.PayoutMin, 18000)), toInt(cfg.PayoutMax, 35000)),
        spawnPoints = type(cfg.SpawnPoints) == 'table' and cfg.SpawnPoints or {},
        dropoffPoints = type(cfg.DropoffPoints) == 'table' and cfg.DropoffPoints or {},
        routes = routes,
        vehicleModels = vehicleModels,
        vehicleHeading = tonumber(cfg.VehicleSpawnHeading) or 0.0,
        deliveryRadius = math.max(3.0, tonumber(cfg.DeliveryRadius) or 12.0),
        requireVehicle = cfg.RequireVehicle ~= false
    }
end

local function cloneVec3(v)
    if type(v) == 'vector3' then
        return vector3(v.x + 0.0, v.y + 0.0, v.z + 0.0)
    elseif type(v) == 'table' then
        local x = tonumber(v.x) or tonumber(v[1]) or 0.0
        local y = tonumber(v.y) or tonumber(v[2]) or 0.0
        local z = tonumber(v.z) or tonumber(v[3]) or 0.0
        return vector3(x, y, z)
    end
    return vector3(0.0, 0.0, 0.0)
end

local function isAllowedOrganVehicle(cfg, vehicleEntity)
    if vehicleEntity == nil or vehicleEntity == 0 then
        return false
    end
    if type(cfg) ~= 'table' then
        return true
    end

    local allowedModels = cfg.vehicleModels
    if type(allowedModels) ~= 'table' or #allowedModels == 0 then
        return true
    end

    local modelHash = GetEntityModel(vehicleEntity)
    if not modelHash or modelHash == 0 then
        return false
    end

    for _, model in ipairs(allowedModels) do
        local hash = nil
        if type(model) == 'number' then
            hash = model
        elseif type(model) == 'string' and model ~= '' then
            hash = joaat(model)
        end
        if hash and hash == modelHash then
            return true
        end
    end

    return false
end

local function emitOrganMissionSnapshotToSource(src)
    src = tonumber(src) or 0
    if src <= 0 then return end
    TriggerClientEvent('hh_quests:client:organMissionState', src, EMS_ORGAN_STATE.active)
end

local function broadcastOrganMissionSnapshot()
    local targets = getOnlineSourcesByQuestGroup('ems')
    for _, src in ipairs(targets) do
        emitOrganMissionSnapshotToSource(src)
    end
end

local function createOrganMission()
    local cfg = getOrganConfig()
    if not cfg.enabled then
        return nil
    end
    local route = nil
    if #cfg.routes > 0 then
        route = randomItem(cfg.routes)
    end

    if not route and (#cfg.spawnPoints == 0 or #cfg.dropoffPoints == 0) then
        dbg('EMS organ mission skipped: missing spawn/dropoff points.')
        return nil
    end
    EMS_ORGAN_STATE.seq = EMS_ORGAN_STATE.seq + 1
    local spawn = nil
    local dropoff = nil
    local spawnHeading = nil
    local dropoffHeading = nil

    if route then
        spawn = vector3(route.spawn.x + 0.0, route.spawn.y + 0.0, route.spawn.z + 0.0)
        dropoff = vector3(route.dropoff.x + 0.0, route.dropoff.y + 0.0, route.dropoff.z + 0.0)
        spawnHeading = tonumber(route.spawn.h)
        dropoffHeading = tonumber(route.dropoff.h)
    else
        spawn = cloneVec3(randomItem(cfg.spawnPoints))
        dropoff = cloneVec3(randomItem(cfg.dropoffPoints))
    end

    return {
        id = ('organ_%d_%d'):format(os.time(), EMS_ORGAN_STATE.seq),
        createdAt = os.time(),
        spawn = { x = spawn.x, y = spawn.y, z = spawn.z, h = spawnHeading },
        dropoff = { x = dropoff.x, y = dropoff.y, z = dropoff.z, h = dropoffHeading },
        vehicleModels = cfg.vehicleModels,
        vehicleHeading = cfg.vehicleHeading,
        deliveryRadius = cfg.deliveryRadius,
        requireVehicle = cfg.requireVehicle,
        claimedBy = nil,
        claimedCitizenId = nil,
        claimedAt = nil
    }
end

local function spawnOrganMissionIfNeeded()
    local cfg = getOrganConfig()
    if not cfg.enabled then
        return false
    end
    if EMS_ORGAN_STATE.active ~= nil then
        return false
    end
    local mission = createOrganMission()
    if not mission then
        return false
    end
    EMS_ORGAN_STATE.active = mission
    notifyQuestGroup('ems', 'Dispatch: Organ transplant pickup available. Open your quest menu for route.', 'primary')
    broadcastOrganMissionSnapshot()
    if Config and Config.Debug then
        dbg(('Spawned EMS organ mission id=%s'):format(tostring(mission.id)))
    end
    return true
end

local POLICE_DISPATCH_TO_QUEST = {
    arrest = 'police_arrest',
    police_arrest = 'police_arrest',
    seize_drug_drop = 'police_seize_drug_drop',
    police_seize_drug_drop = 'police_seize_drug_drop',
    seize_cartel_truck = 'police_seize_cartel_truck',
    police_seize_cartel_truck = 'police_seize_cartel_truck',
    seize_robbery_item = 'police_seize_robbery_item',
    police_seize_robbery_item = 'police_seize_robbery_item',
    collect_evidence = 'police_collect_evidence',
    police_collect_evidence = 'police_collect_evidence'
}

local EMS_DISPATCH_TO_QUEST = {
    revive = 'ems_revive',
    ems_revive = 'ems_revive',
    treat = 'ems_treat',
    ems_treat = 'ems_treat',
    transport = 'ems_transport',
    ems_transport = 'ems_transport',
    organ_delivery = 'ems_organ_delivery',
    ems_organ_delivery = 'ems_organ_delivery'
}

local function mapDispatchTypeToQuestCategory(role, dispatchType)
    local key = toLowerString(dispatchType)
    if role == 'police' then
        return POLICE_DISPATCH_TO_QUEST[key]
    elseif role == 'ems' then
        return EMS_DISPATCH_TO_QUEST[key]
    end
    return nil
end

RegisterNetEvent('hh_gangquests:server:markGasStationRobbery', function(meta, explicitSrc)
    progressFromSource('gas_station_robbery', 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_gangquests:server:markPedRobbery', function(meta, explicitSrc)
    progressFromSource('rob_ped', 1, meta, explicitSrc)
end)

-- Role-specific police quest hooks
RegisterNetEvent('hh_quests:server:markPoliceArrest', function(meta, explicitSrc)
    progressForRoleSource('police', 'police_arrest', 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markPoliceDrugDropSeize', function(meta, explicitSrc)
    progressForRoleSource('police', 'police_seize_drug_drop', 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markPoliceCartelTruckSeize', function(meta, explicitSrc)
    progressForRoleSource('police', 'police_seize_cartel_truck', 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markPoliceRobberyItemSeize', function(amount, meta, explicitSrc)
    progressForRoleSource('police', 'police_seize_robbery_item', tonumber(amount) or 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markPoliceEvidenceCollect', function(amount, meta, explicitSrc)
    progressForRoleSource('police', 'police_collect_evidence', tonumber(amount) or 1, meta, explicitSrc)
end)

-- Role-specific EMS quest hooks
RegisterNetEvent('hh_quests:server:markEmsRevive', function(amount, meta, explicitSrc)
    progressForRoleSource('ems', 'ems_revive', tonumber(amount) or 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markEmsTreat', function(amount, meta, explicitSrc)
    progressForRoleSource('ems', 'ems_treat', tonumber(amount) or 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markEmsTransport', function(amount, meta, explicitSrc)
    progressForRoleSource('ems', 'ems_transport', tonumber(amount) or 1, meta, explicitSrc)
end)

RegisterNetEvent('hh_quests:server:markEmsOrganDelivery', function(amount, meta, explicitSrc)
    progressForRoleSource('ems', 'ems_organ_delivery', tonumber(amount) or 1, meta, explicitSrc)
end)

-- Generic dispatch completion bridge for existing external dispatch resources.
RegisterNetEvent('hh_quests:server:markDispatchComplete', function(dispatchType, amount, meta, explicitSrc)
    local src = tonumber(explicitSrc) or tonumber(source) or 0
    if src <= 0 then
        return
    end
    local role = getQuestGroupForSource(src)
    local category = mapDispatchTypeToQuestCategory(role, dispatchType)
    if not category then
        if Config and Config.Debug then
            dbg(('Dispatch quest mapping missing role=%s type=%s src=%s'):format(
                tostring(role), tostring(dispatchType), tostring(src)
            ))
        end
        return
    end
    progressForRoleSource(role, category, tonumber(amount) or 1, meta, src)
end)

-- EMS organ transplant mission server lifecycle.
RegisterNetEvent('hh_quests:server:organMissionRequest', function()
    local src = source
    if getQuestGroupForSource(src) ~= 'ems' then
        return
    end
    emitOrganMissionSnapshotToSource(src)
end)

RegisterNetEvent('hh_quests:server:organMissionClaim', function(missionId)
    local src = source
    if getQuestGroupForSource(src) ~= 'ems' then
        return
    end
    local mission = EMS_ORGAN_STATE.active
    if type(mission) ~= 'table' then
        TriggerClientEvent('QBCore:Notify', src, 'No active organ mission right now.', 'error')
        return
    end
    if tostring(mission.id) ~= tostring(missionId) then
        TriggerClientEvent('QBCore:Notify', src, 'That organ mission is no longer active.', 'error')
        emitOrganMissionSnapshotToSource(src)
        return
    end
    if mission.claimedBy and tonumber(mission.claimedBy) ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Another EMS already claimed this transplant route.', 'error')
        return
    end
    mission.claimedBy = src
    mission.claimedCitizenId = getCitizenId(src)
    mission.claimedAt = os.time()
    notifyQuestGroup('ems', ('Organ mission claimed by %s'):format(GetPlayerName(src) or ('ID ' .. tostring(src))), 'primary')
    broadcastOrganMissionSnapshot()
end)

RegisterNetEvent('hh_quests:server:organMissionDeliver', function(missionId)
    local src = source
    if getQuestGroupForSource(src) ~= 'ems' then
        return
    end
    local mission = EMS_ORGAN_STATE.active
    if type(mission) ~= 'table' then
        TriggerClientEvent('QBCore:Notify', src, 'No active organ mission to deliver.', 'error')
        return
    end
    if tostring(mission.id) ~= tostring(missionId) then
        TriggerClientEvent('QBCore:Notify', src, 'That organ mission is no longer active.', 'error')
        emitOrganMissionSnapshotToSource(src)
        return
    end
    if mission.claimedBy and tonumber(mission.claimedBy) ~= src then
        TriggerClientEvent('QBCore:Notify', src, 'Only the claiming EMS can complete this transplant route.', 'error')
        return
    end

    local cfg = getOrganConfig()
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Unable to verify delivery position.', 'error')
        return
    end

    local coords = GetEntityCoords(ped)
    local dropoff = vector3(
        tonumber(mission.dropoff and mission.dropoff.x) or 0.0,
        tonumber(mission.dropoff and mission.dropoff.y) or 0.0,
        tonumber(mission.dropoff and mission.dropoff.z) or 0.0
    )
    if #(coords - dropoff) > cfg.deliveryRadius then
        TriggerClientEvent('QBCore:Notify', src, 'You must deliver to the hospital drop-off point.', 'error')
        return
    end

    if cfg.requireVehicle then
        local vehicle = GetVehiclePedIsIn(ped, false)
        if not vehicle or vehicle == 0 then
            TriggerClientEvent('QBCore:Notify', src, 'You must deliver using the EMS transplant vehicle.', 'error')
            return
        end
        if GetPedInVehicleSeat(vehicle, -1) ~= ped then
            TriggerClientEvent('QBCore:Notify', src, 'You must be driving the transplant vehicle to complete delivery.', 'error')
            return
        end
        if not isAllowedOrganVehicle(cfg, vehicle) then
            TriggerClientEvent('QBCore:Notify', src, 'Wrong vehicle for organ delivery route.', 'error')
            return
        end

        local vehicleCoords = GetEntityCoords(vehicle)
        if #(vehicleCoords - dropoff) > cfg.deliveryRadius then
            TriggerClientEvent('QBCore:Notify', src, 'Bring the EMS truck into the hospital delivery zone.', 'error')
            return
        end
    end

    local payout = math.random(cfg.payoutMin, cfg.payoutMax)
    local paid, why = addPlayerBankMoney(src, payout, 'ems-organ-transplant')
    if not paid then
        TriggerClientEvent('QBCore:Notify', src, ('Organ delivery failed payout (%s)'):format(tostring(why or 'unknown')), 'error')
        return
    end

    progressForRoleSource('ems', 'ems_organ_delivery', 1, { missionId = mission.id, source = 'organ_mission' }, src)
    progressForRoleSource('ems', 'ems_transport', 1, { missionId = mission.id, source = 'organ_mission' }, src)

    EMS_ORGAN_STATE.active = nil
    notifyQuestGroup('ems', ('Organ transplant delivered by %s (+$%d).'):format(
        GetPlayerName(src) or ('ID ' .. tostring(src)),
        payout
    ), 'success')
    broadcastOrganMissionSnapshot()
end)

AddEventHandler('qb-storerobbery:server:markGasQuest', function(explicitSrc, meta)
    progressFromSource('gas_station_robbery', 1, meta, explicitSrc)
end)

AddEventHandler('tropic-lootpeds:server:pedRobbed', function(explicitSrc, meta)
    progressFromSource('rob_ped', 1, meta, explicitSrc)
end)

AddEventHandler('tropic-lootpeds-main:server:pedRobbed', function(explicitSrc, meta)
    progressFromSource('rob_ped', 1, meta, explicitSrc)
end)

-- Capture-zone kill XP/quest tracking.
RegisterNetEvent('baseevents:onPlayerKilled', function(killerId, deathData)
    local victimSrc = source
    local killerSrc = tonumber(killerId) or 0
    if killerSrc <= 0 or killerSrc == victimSrc then
        return
    end

    local killerGang = getGangIdForSource(killerSrc)
    local victimGang = getGangIdForSource(victimSrc)
    if not killerGang or not victimGang or tostring(killerGang) == tostring(victimGang) then
        return
    end

    if not Zones or not Zones.getAllStates then
        return
    end

    local killerPed = GetPlayerPed(killerSrc)
    local victimPed = GetPlayerPed(victimSrc)
    if not killerPed or killerPed == 0 or not victimPed or victimPed == 0 then
        return
    end

    local killerCoords = GetEntityCoords(killerPed)
    local victimCoords = GetEntityCoords(victimPed)
    if not killerCoords or not victimCoords then
        return
    end

    local states = Zones:getAllStates() or {}
    for zoneId, s in pairs(states) do
        local center = s.center
        local radius = tonumber(s.radius) or 0.0
        if center and radius > 0.0 then
            local kDist = #(killerCoords - center)
            local vDist = #(victimCoords - center)
            local campaignZoneId = tostring((Config.CartelCampaign and Config.CartelCampaign.DefaultZoneId) or 'drug_yard')
            if kDist <= radius and vDist <= radius and (s.capturing ~= nil or tostring(zoneId) == campaignZoneId) then
                GangProgression:onZoneKill(killerSrc, zoneId)
                if tostring(zoneId) == campaignZoneId and Zones and Zones.addCampaignInfluence then
                    local influence = math.max(0, math.floor(tonumber(Config.CartelCampaign and Config.CartelCampaign.ZoneKillInfluence) or 0))
                    if influence > 0 then
                        Zones:addCampaignInfluence(zoneId, killerGang, influence, 'zone_kill')
                    end
                end
                break
            end
        end
    end
end)

exports('GetGangProgressionBySource', function(src)
    return GangProgression:getSnapshotForSource(tonumber(src) or 0)
end)

exports('GetGangProgressionByGangId', function(gangId)
    return GangProgression:getSnapshotForGang(tostring(gangId or ''))
end)

exports('CanGangAffordRequirementBySource', function(src, requirement)
    return GangProgression:canAffordRequirementBySource(tonumber(src) or 0, requirement)
end)

exports('SpendGangPointsBySource', function(src, amount, reason)
    return GangProgression:spendPointsBySource(tonumber(src) or 0, amount, reason)
end)

exports('ProgressQuestBySource', function(src, category, amount, meta)
    return GangProgression:progressCategoryForSource(tonumber(src) or 0, category, amount, meta)
end)

exports('MarkPoliceEvidenceCollect', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then
        return false, 'invalid_source'
    end
    progressForRoleSource('police', 'police_collect_evidence', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkPoliceArrest', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('police', 'police_arrest', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkPoliceDrugDropSeize', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('police', 'police_seize_drug_drop', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkPoliceCartelTruckSeize', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('police', 'police_seize_cartel_truck', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkPoliceRobberyItemSeize', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('police', 'police_seize_robbery_item', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkEmsRevive', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('ems', 'ems_revive', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkEmsTreat', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('ems', 'ems_treat', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkEmsTransport', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('ems', 'ems_transport', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkEmsOrganDelivery', function(src, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    progressForRoleSource('ems', 'ems_organ_delivery', tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('MarkDispatchComplete', function(src, dispatchType, amount, meta)
    local sourceId = tonumber(src) or 0
    if sourceId <= 0 then return false, 'invalid_source' end
    local role = getQuestGroupForSource(sourceId)
    local category = mapDispatchTypeToQuestCategory(role, dispatchType)
    if not category then return false, 'unsupported_dispatch_type' end
    progressForRoleSource(role, category, tonumber(amount) or 1, meta, sourceId)
    return true
end)

exports('GetActiveEmsOrganMission', function()
    return EMS_ORGAN_STATE.active
end)

exports('AddGangXpBySource', function(src, amount, reason)
    return GangProgression:addXpToSource(tonumber(src) or 0, amount, reason)
end)

exports('AddGangXpByGangId', function(gangId, amount, reason)
    return GangProgression:addXpToGang(tostring(gangId or ''), amount, reason)
end)

exports('AwardGangPointsBySource', function(src, amount, reason)
    return GangProgression:awardBonusPointsBySource(tonumber(src) or 0, amount, reason)
end)

local function runGangQuestDebug(src)
    src = tonumber(src) or 0
    if src <= 0 then return end

    local ownerId, ownerType = getQuestOwnerForSource(src)
    if not ownerId then
        print(('[GangProgression] gangquestdebug src=%s no owner found'):format(tostring(src)))
        TriggerClientEvent('QBCore:Notify', src, 'No owner found for quest debug.', 'error')
        return
    end

    local wantedDaily = getWantedCount('daily')
    local wantedWeekly = getWantedCount('weekly')
    local wantedMonthly = getWantedCount('monthly')
    local poolDaily = getPoolSize('daily', ownerType)
    local poolWeekly = getPoolSize('weekly', ownerType)
    local poolMonthly = getPoolSize('monthly', ownerType)
    print(('[GangProgression] gangquestdebug v=%s src=%s owner=%s type=%s wanted(d/w/m)=%d/%d/%d pool(d/w/m)=%d/%d/%d'):format(
        tostring(QUEST_LOGIC_VERSION), tostring(src), tostring(ownerId), tostring(ownerType), wantedDaily, wantedWeekly, wantedMonthly, poolDaily, poolWeekly, poolMonthly
    ))

    local snapshot = snapshotForGang(ownerId)
    if snapshot and snapshot.quests then
        local daily = snapshot.quests.daily or {}
        local weekly = snapshot.quests.weekly or {}
        local monthly = snapshot.quests.monthly or {}
        print(('[GangProgression] gangquestdebug snapshot owner=%s level=%s xp=%s daily=%d weekly=%d monthly=%d'):format(
            tostring(ownerId),
            tostring(snapshot.progression and snapshot.progression.level or 'nil'),
            tostring(snapshot.progression and snapshot.progression.xp or 'nil'),
            #daily, #weekly, #monthly
        ))
        print(('[GangProgression] gangquestdebug ids owner=%s daily=[%s] weekly=[%s] monthly=[%s]'):format(
            tostring(ownerId),
            joinQuestIds((function() local t={} for _,q in ipairs(daily) do t[#t+1]=q.id end return t end)()),
            joinQuestIds((function() local t={} for _,q in ipairs(weekly) do t[#t+1]=q.id end return t end)()),
            joinQuestIds((function() local t={} for _,q in ipairs(monthly) do t[#t+1]=q.id end return t end)())
        ))
        TriggerClientEvent('QBCore:Notify', src, ('Quest debug d/w/m: %d/%d/%d'):format(#daily, #weekly, #monthly), 'primary')
    else
        print(('[GangProgression] gangquestdebug snapshot missing for src=%s owner=%s'):format(tostring(src), tostring(ownerId)))
        TriggerClientEvent('QBCore:Notify', src, 'Quest snapshot missing. Check server logs.', 'error')
    end
end

local function runGangQuestRegen(src)
    src = tonumber(src) or 0
    if src <= 0 then return end

    local ownerId = getQuestOwnerForSource(src)
    if not ownerId then
        TriggerClientEvent('QBCore:Notify', src, 'No owner found for quest regeneration.', 'error')
        return
    end

    MySQL.update.await('DELETE FROM gc_gang_quests WHERE gang_id = ?', { tostring(ownerId) })
    QUEST_CACHE[makeQuestCacheKey(ownerId, 'daily')] = nil
    QUEST_CACHE[makeQuestCacheKey(ownerId, 'weekly')] = nil
    QUEST_CACHE[makeQuestCacheKey(ownerId, 'monthly')] = nil
    buildQuestPools()

    local snapshot = snapshotForGang(ownerId)
    local d = snapshot and snapshot.quests and snapshot.quests.daily and #snapshot.quests.daily or 0
    local w = snapshot and snapshot.quests and snapshot.quests.weekly and #snapshot.quests.weekly or 0
    local m = snapshot and snapshot.quests and snapshot.quests.monthly and #snapshot.quests.monthly or 0
    print(('[GangProgression] gangquestregen v=%s src=%s owner=%s regenerated d/w/m=%d/%d/%d'):format(
        tostring(QUEST_LOGIC_VERSION), tostring(src), tostring(ownerId), d, w, m
    ))
    TriggerClientEvent('gc:refreshGangData', src)
    TriggerClientEvent('QBCore:Notify', src, ('Quests regenerated: %d/%d/%d'):format(d, w, m), 'success')
end

local function hasOrganMissionAdminPermission(src)
    src = tonumber(src) or 0
    if src == 0 then
        return true
    end
    if not QBCore or not QBCore.Functions or type(QBCore.Functions.HasPermission) ~= 'function' then
        -- If permission helper is unavailable, allow to avoid hard-locking admin testing.
        return true
    end
    return QBCore.Functions.HasPermission(src, 'admin') or QBCore.Functions.HasPermission(src, 'god')
end

local function runOrganMissionSpawn(src, replaceActive)
    src = tonumber(src) or 0
    if not hasOrganMissionAdminPermission(src) then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, 'No permission for organ mission test command.', 'error')
        end
        return
    end

    if replaceActive == true then
        EMS_ORGAN_STATE.active = nil
    end

    if EMS_ORGAN_STATE.active ~= nil then
        local id = tostring(EMS_ORGAN_STATE.active.id or 'unknown')
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, ('Organ mission already active: %s'):format(id), 'primary')
        else
            print(('[GangProgression] organmissionspawn skipped, active mission=%s'):format(id))
        end
        broadcastOrganMissionSnapshot()
        return
    end

    local ok = spawnOrganMissionIfNeeded()
    if ok and EMS_ORGAN_STATE.active then
        local id = tostring(EMS_ORGAN_STATE.active.id or 'unknown')
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, ('Spawned EMS organ mission: %s'):format(id), 'success')
        else
            print(('[GangProgression] organmissionspawn created mission=%s'):format(id))
        end
    else
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, 'Failed to spawn EMS organ mission (check config points).', 'error')
        else
            print('[GangProgression] organmissionspawn failed')
        end
    end
end

local function runOrganMissionStatus(src)
    src = tonumber(src) or 0
    if not hasOrganMissionAdminPermission(src) then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, 'No permission for organ mission test command.', 'error')
        end
        return
    end

    local mission = EMS_ORGAN_STATE.active
    if type(mission) ~= 'table' then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, 'No active EMS organ mission.', 'primary')
        else
            print('[GangProgression] organmissionstatus: none active')
        end
        return
    end

    local status = ('Active mission id=%s claimedBy=%s spawn=(%.2f, %.2f, %.2f) dropoff=(%.2f, %.2f, %.2f)'):format(
        tostring(mission.id or 'unknown'),
        tostring(mission.claimedBy or 'none'),
        tonumber(mission.spawn and mission.spawn.x) or 0.0,
        tonumber(mission.spawn and mission.spawn.y) or 0.0,
        tonumber(mission.spawn and mission.spawn.z) or 0.0,
        tonumber(mission.dropoff and mission.dropoff.x) or 0.0,
        tonumber(mission.dropoff and mission.dropoff.y) or 0.0,
        tonumber(mission.dropoff and mission.dropoff.z) or 0.0
    )

    if src > 0 then
        TriggerClientEvent('QBCore:Notify', src, status, 'primary', 9000)
    else
        print(('[GangProgression] organmissionstatus: %s'):format(status))
    end
end

RegisterCommand('gangquestdebug', function(src)
    runGangQuestDebug(src)
end, false)

RegisterCommand('gangquestregen', function(src)
    runGangQuestRegen(src)
end, false)

-- EMS organ mission test commands:
-- /organmissionspawn            -> spawn only if none active
-- /organmissionspawn replace    -> replace active mission with a fresh one
-- /organmissionstatus           -> prints current active mission details
RegisterCommand('organmissionspawn', function(src, args)
    local mode = tostring((args and args[1]) or ''):lower()
    local replace = (mode == 'replace' or mode == 'force' or mode == 'new')
    runOrganMissionSpawn(src, replace)
end, false)

RegisterCommand('organmissionstatus', function(src)
    runOrganMissionStatus(src)
end, false)

-- Standalone quest menu command hook (client UI listens for this).
RegisterCommand('quests', function(src)
    src = tonumber(src) or 0
    if src > 0 then
        TriggerClientEvent('hh_quests:client:open', src)
    end
end, false)

RegisterNetEvent('hh_gangquests:server:requestQuestDebug', function()
    runGangQuestDebug(source)
end)

RegisterNetEvent('hh_gangquests:server:requestQuestRegen', function()
    runGangQuestRegen(source)
end)

CreateThread(function()
    ensureSchema()
    buildQuestPools()
    print(('[GangProgression] Quest logic init version=%s role_rotation=true groups=civ,police,ems'):format(
        tostring(QUEST_LOGIC_VERSION)
    ))
    dbg('Progression + quest system initialized.')
end)

CreateThread(function()
    while true do
        local cfg = getOrganConfig()
        local minSec = cfg.intervalMin
        local maxSec = cfg.intervalMax
        if maxSec < minSec then
            maxSec = minSec
        end
        local waitSec = math.random(minSec, maxSec)
        Wait(waitSec * 1000)
        if cfg.enabled then
            spawnOrganMissionIfNeeded()
        end
    end
end)
