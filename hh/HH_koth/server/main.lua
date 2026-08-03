
local QBCore = exports['qb-core']:GetCoreObject()

local sessionActive = false
local currentFlagIndex = nil
local roundEndsAt = 0
local ownerGang = nil
local holdScores = {}
local holdScoreLabels = {}
local nextHoldTickAt = 0
local lastFlagIndex = 0
local roundPool = {}
local forceSessionOverride = false
local announcedWindowCountdownKeys = {}
local announceAll

local lastCashPurchasesByCitizen = {}
local recentKillAwards = {}
local pendingRespawnKitsByCitizen = {}
local blackmarketTierCacheByCitizen = {}

local function dprint(...)
    if not Config.Debug then return end
    local args = { ... }
    local out = '^3[HH_KOTH]^7 '
    for i = 1, #args do
        out = out .. tostring(args[i]) .. ' '
    end
    print(out)
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function getCitizenId(src)
    local player = getPlayer(src)
    if not player or not player.PlayerData then
        return nil
    end
    return player.PlayerData.citizenid
end

local function getPlayerGang(src)
    if GetResourceState('HH_gangs_cartel') ~= 'started' then
        return nil, 'gangs_unavailable'
    end

    local ok, gangData = pcall(function()
        return exports['HH_gangs_cartel']:GetPlayerGangData(src)
    end)

    if not ok or type(gangData) ~= 'table' or not gangData.id then
        return nil, 'not_in_gang'
    end

    return {
        id = tostring(gangData.id),
        label = tostring(gangData.label or ('Gang ' .. tostring(gangData.id)))
    }, nil
end

local function isWindowOpen(nowTs)
    local cfg = Config.ActiveWindow or {}
    if cfg.Enabled == false then
        return true
    end

    local duration = math.max(1, tonumber(cfg.DurationMinutes) or 60)
    local startHour = math.max(0, math.min(23, tonumber(cfg.StartHour) or 20))
    local startMinute = math.max(0, math.min(59, tonumber(cfg.StartMinute) or 0))

    local dt = os.date('*t', nowTs or os.time())
    local nowMinutes = (dt.hour * 60) + dt.min
    local startMinutes = (startHour * 60) + startMinute
    local endMinutes = (startMinutes + duration) % 1440

    if duration >= 1440 then
        return true
    end

    if endMinutes > startMinutes then
        return nowMinutes >= startMinutes and nowMinutes < endMinutes
    end

    return nowMinutes >= startMinutes or nowMinutes < endMinutes
end

local function getCurrentWindowEnd(nowTs)
    local cfg = Config.ActiveWindow or {}
    if cfg.Enabled == false then
        return 0
    end

    local now = nowTs or os.time()
    local dt = os.date('*t', now)
    local startHour = math.max(0, math.min(23, tonumber(cfg.StartHour) or 20))
    local startMinute = math.max(0, math.min(59, tonumber(cfg.StartMinute) or 0))
    local duration = math.max(1, tonumber(cfg.DurationMinutes) or 60)

    local startToday = os.time({
        year = dt.year, month = dt.month, day = dt.day,
        hour = startHour, min = startMinute, sec = 0
    })

    local endToday = startToday + (duration * 60)
    if now < startToday then
        return endToday
    end
    if now >= startToday and now < endToday then
        return endToday
    end

    return endToday + 86400
end

local function getNextWindowStart(nowTs)
    local cfg = Config.ActiveWindow or {}
    if cfg.Enabled == false then
        return 0
    end

    local now = nowTs or os.time()
    local dt = os.date('*t', now)
    local startHour = math.max(0, math.min(23, tonumber(cfg.StartHour) or 20))
    local startMinute = math.max(0, math.min(59, tonumber(cfg.StartMinute) or 0))

    local startToday = os.time({
        year = dt.year, month = dt.month, day = dt.day,
        hour = startHour, min = startMinute, sec = 0
    })

    if now <= startToday then
        return startToday
    end

    return startToday + 86400
end

local function formatAnnouncementClock(ts)
    local stamp = tonumber(ts) or 0
    if stamp <= 0 then
        return ''
    end
    return os.date('%I:%M %p', stamp)
end

local function sendKothAnnouncement(target, title, message, ntype, durationMs)
    local cfg = Config.Announcements or {}
    local resolvedTitle = tostring(title or (cfg.Title or 'KOTH EVENT'))
    local resolvedMessage = tostring(message or '')
    local resolvedType = tostring(ntype or 'primary')
    local resolvedDuration = math.max(1000, math.floor(tonumber(durationMs) or tonumber(cfg.DurationMs) or 9000))
    local fullMessage = ('%s: %s'):format(resolvedTitle, resolvedMessage)

    if cfg.UseTxAdminAnnouncementEvent == true then
        -- txAdmin custom announcement handlers only run when txAdmin itself
        -- emits the announcement, so use the txAdmin broadcast command here.
        local sanitized = fullMessage:gsub('[\r\n]+', ' '):gsub('"', "'")
        ExecuteCommand(('txaBroadcast %s'):format(sanitized))
    end

    if cfg.FallbackToQbNotify == true then
        TriggerClientEvent('QBCore:Notify', target, resolvedMessage, resolvedType)
    end

    if cfg.FallbackToClientBanner == true then
        TriggerClientEvent('hh_koth:client:showAnnouncement', target, {
            title = resolvedTitle,
            message = resolvedMessage,
            ntype = resolvedType,
            durationMs = resolvedDuration
        })
    end
end

local function processWindowCountdownAnnouncements(nowTs)
    local announceCfg = Config.ActiveWindowAnnouncements or {}
    if announceCfg.Enabled == false then
        return
    end

    local activeCfg = Config.ActiveWindow or {}
    if activeCfg.Enabled == false then
        return
    end

    if forceSessionOverride and sessionActive then
        return
    end

    local now = nowTs or os.time()
    local nextStart = getNextWindowStart(now)
    if nextStart <= 0 then
        return
    end

    local secondsUntil = nextStart - now
    if secondsUntil <= 0 then
        return
    end

    local hourMarks = announceCfg.HoursBeforeStart or {}
    for _, hoursRaw in ipairs(hourMarks) do
        local hours = math.max(1, math.floor(tonumber(hoursRaw) or 0))
        local upper = hours * 3600
        local lower = math.max(0, upper - 60)
        if secondsUntil <= upper and secondsUntil > lower then
            local announceKey = tostring(nextStart) .. ':h:' .. tostring(hours)
            if not announcedWindowCountdownKeys[announceKey] then
                announcedWindowCountdownKeys[announceKey] = true
                local startLabel = formatAnnouncementClock(nextStart)
                local msg = ('KOTH starts in %d hour%s (%s server time).'):format(
                    hours,
                    hours == 1 and '' or 's',
                    startLabel ~= '' and startLabel or 'soon'
                )
                announceAll(msg, 'primary')
                dprint('Window countdown announcement sent', 'hours=', hours, 'nextStart=', nextStart)
            end
            return
        end
    end

    local minuteMarks = announceCfg.MinutesBeforeStart or {}
    for _, minutesRaw in ipairs(minuteMarks) do
        local minutes = math.max(1, math.floor(tonumber(minutesRaw) or 0))
        local upper = minutes * 60
        local lower = math.max(0, upper - 60)
        if secondsUntil <= upper and secondsUntil > lower then
            local announceKey = tostring(nextStart) .. ':m:' .. tostring(minutes)
            if not announcedWindowCountdownKeys[announceKey] then
                announcedWindowCountdownKeys[announceKey] = true
                local startLabel = formatAnnouncementClock(nextStart)
                local msg = ('KOTH starts in %d minute%s (%s server time).'):format(
                    minutes,
                    minutes == 1 and '' or 's',
                    startLabel ~= '' and startLabel or 'soon'
                )
                announceAll(msg, 'primary')
                dprint('Window countdown announcement sent', 'minutes=', minutes, 'nextStart=', nextStart)
            end
            return
        end
    end
end

local function getCurrentFlag()
    if not currentFlagIndex then
        return nil
    end
    return Config.Flags[currentFlagIndex]
end

local function notify(src, msg, ntype)
    TriggerClientEvent('QBCore:Notify', src, tostring(msg or ''), ntype or 'primary')
end

local function notifyAll(msg, ntype)
    TriggerClientEvent('QBCore:Notify', -1, tostring(msg or ''), ntype or 'primary')
end

announceAll = function(msg, ntype, title, durationMs)
    local text = tostring(msg or '')
    sendKothAnnouncement(-1, title, text, ntype, durationMs)
end

local function getLevelFromXp(xp)
    local v = math.max(0, math.floor(tonumber(xp) or 0))
    local levels = Config.TraderLevels or {}
    local level = 1
    local nextXp = 0

    for i = 1, #levels do
        local row = levels[i]
        local req = tonumber(row.xpRequired) or 0
        local lvl = tonumber(row.level) or i
        if v >= req then
            level = lvl
        elseif nextXp == 0 then
            nextXp = req
        end
    end

    return level, nextXp
end

local function decodeJsonTable(raw)
    if type(raw) ~= 'string' or raw == '' then
        return {}
    end
    local ok, parsed = pcall(json.decode, raw)
    if not ok or type(parsed) ~= 'table' then
        return {}
    end
    return parsed
end

local function deepCopyTable(source)
    if type(source) ~= 'table' then
        return source
    end
    local out = {}
    for k, v in pairs(source) do
        if type(v) == 'table' then
            out[k] = deepCopyTable(v)
        else
            out[k] = v
        end
    end
    return out
end

local function vector4ToNet(v, label)
    return {
        x = tonumber(v.x) or 0.0,
        y = tonumber(v.y) or 0.0,
        z = tonumber(v.z) or 0.0,
        w = tonumber(v.w) or 0.0,
        label = tostring(label or '')
    }
end

local function ensureDb()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hh_koth_warpoints` (
            `gang_id` VARCHAR(64) NOT NULL,
            `warpoints` INT NOT NULL DEFAULT 0,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`gang_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hh_koth_player_progress` (
            `citizenid` VARCHAR(64) NOT NULL,
            `trader_xp` INT NOT NULL DEFAULT 0,
            `trader_level` INT NOT NULL DEFAULT 1,
            `kits_json` LONGTEXT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hh_koth_player_warpoint_spend` (
            `citizenid` VARCHAR(64) NOT NULL,
            `gang_id` VARCHAR(64) NOT NULL,
            `spent` INT NOT NULL DEFAULT 0,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`citizenid`, `gang_id`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
end

local function ensureGangWarpointsRow(gangId)
    MySQL.insert.await(
        'INSERT INTO hh_koth_warpoints (gang_id, warpoints) VALUES (?, 0) ON DUPLICATE KEY UPDATE gang_id = gang_id',
        { tostring(gangId) }
    )
end

local function getGangWarpoints(gangId)
    if not gangId then return 0 end
    local id = tostring(gangId)
    ensureGangWarpointsRow(id)
    local row = MySQL.single.await('SELECT warpoints FROM hh_koth_warpoints WHERE gang_id = ? LIMIT 1', { id })
    return math.max(0, math.floor(tonumber(row and row.warpoints) or 0))
end

local function addGangWarpoints(gangId, amount, reason)
    local id = tostring(gangId or '')
    local delta = math.floor(tonumber(amount) or 0)
    if id == '' or delta == 0 then
        return getGangWarpoints(id)
    end

    ensureGangWarpointsRow(id)
    MySQL.update.await(
        'UPDATE hh_koth_warpoints SET warpoints = GREATEST(0, warpoints + ?) WHERE gang_id = ?',
        { delta, id }
    )
    local now = getGangWarpoints(id)
    dprint('warpoints', id, delta, reason or 'none', '=>', now)
    return now
end

local function spendGangWarpoints(gangId, amount)
    local id = tostring(gangId or '')
    local cost = math.max(0, math.floor(tonumber(amount) or 0))
    if id == '' or cost <= 0 then
        return false, getGangWarpoints(id)
    end

    ensureGangWarpointsRow(id)
    local changed = MySQL.update.await(
        'UPDATE hh_koth_warpoints SET warpoints = warpoints - ? WHERE gang_id = ? AND warpoints >= ?',
        { cost, id, cost }
    )
    if not changed or changed < 1 then
        return false, getGangWarpoints(id)
    end
    return true, getGangWarpoints(id)
end

local function ensurePlayerWarpointSpendRow(citizenid, gangId)
    local cid = tostring(citizenid or '')
    local gid = tostring(gangId or '')
    if cid == '' or gid == '' then
        return
    end

    MySQL.insert.await(
        'INSERT INTO hh_koth_player_warpoint_spend (citizenid, gang_id, spent) VALUES (?, ?, 0) ON DUPLICATE KEY UPDATE citizenid = citizenid',
        { cid, gid }
    )
end

local function getPlayerWarpointSpend(citizenid, gangId)
    local cid = tostring(citizenid or '')
    local gid = tostring(gangId or '')
    if cid == '' or gid == '' then
        return 0
    end

    ensurePlayerWarpointSpendRow(cid, gid)
    local row = MySQL.single.await(
        'SELECT spent FROM hh_koth_player_warpoint_spend WHERE citizenid = ? AND gang_id = ? LIMIT 1',
        { cid, gid }
    )
    return math.max(0, math.floor(tonumber(row and row.spent) or 0))
end

local function getPlayerWarpoints(citizenid, gangId)
    local cid = tostring(citizenid or '')
    local gid = tostring(gangId or '')
    if cid == '' or gid == '' then
        return 0
    end

    local total = getGangWarpoints(gid)
    local spent = getPlayerWarpointSpend(cid, gid)
    return math.max(0, total - spent)
end

local function spendPlayerWarpoints(citizenid, gangId, amount)
    local cid = tostring(citizenid or '')
    local gid = tostring(gangId or '')
    local cost = math.max(0, math.floor(tonumber(amount) or 0))
    if cid == '' or gid == '' or cost <= 0 then
        return false, getPlayerWarpoints(cid, gid)
    end

    local available = getPlayerWarpoints(cid, gid)
    if available < cost then
        return false, available
    end

    ensurePlayerWarpointSpendRow(cid, gid)
    MySQL.update.await(
        'UPDATE hh_koth_player_warpoint_spend SET spent = GREATEST(0, spent + ?) WHERE citizenid = ? AND gang_id = ?',
        { cost, cid, gid }
    )
    return true, getPlayerWarpoints(cid, gid)
end

local function refundPlayerWarpoints(citizenid, gangId, amount)
    local cid = tostring(citizenid or '')
    local gid = tostring(gangId or '')
    local value = math.max(0, math.floor(tonumber(amount) or 0))
    if cid == '' or gid == '' or value <= 0 then
        return getPlayerWarpoints(cid, gid)
    end

    ensurePlayerWarpointSpendRow(cid, gid)
    MySQL.update.await(
        'UPDATE hh_koth_player_warpoint_spend SET spent = GREATEST(0, spent - ?) WHERE citizenid = ? AND gang_id = ?',
        { value, cid, gid }
    )
    return getPlayerWarpoints(cid, gid)
end
local function normalizeKitItems(items)
    if type(items) ~= 'table' then return {} end
    local merged = {}

    for _, row in ipairs(items) do
        local item = tostring((row and row.item) or '')
        local amount = math.max(0, math.floor(tonumber(row and row.amount) or 0))
        if item ~= '' and amount > 0 then
            merged[item] = (merged[item] or 0) + amount
        end
    end

    local out = {}
    for item, amount in pairs(merged) do
        out[#out + 1] = { item = item, amount = amount }
    end
    table.sort(out, function(a, b) return a.item < b.item end)
    return out
end

local function getProgress(citizenid)
    local cid = tostring(citizenid or '')
    if cid == '' then
        return nil
    end

    local row = MySQL.single.await('SELECT trader_xp, trader_level, kits_json FROM hh_koth_player_progress WHERE citizenid = ? LIMIT 1', { cid })
    if not row then
        MySQL.insert.await(
            'INSERT INTO hh_koth_player_progress (citizenid, trader_xp, trader_level, kits_json) VALUES (?, 0, 1, ?)',
            { cid, '[]' }
        )
        row = { trader_xp = 0, trader_level = 1, kits_json = '[]' }
    end

    local xp = math.max(0, math.floor(tonumber(row.trader_xp) or 0))
    local level, nextXp = getLevelFromXp(xp)
    local kits = decodeJsonTable(row.kits_json)
    if type(kits) ~= 'table' then kits = {} end

    if tonumber(row.trader_level) ~= level then
        MySQL.update.await(
            'UPDATE hh_koth_player_progress SET trader_level = ? WHERE citizenid = ?',
            { level, cid }
        )
    end

    return {
        citizenid = cid,
        xp = xp,
        level = level,
        nextXp = nextXp,
        kits = kits
    }
end

local function saveProgress(progress)
    if type(progress) ~= 'table' or not progress.citizenid then
        return false
    end
    local kits = progress.kits
    if type(kits) ~= 'table' then kits = {} end
    MySQL.update.await(
        'UPDATE hh_koth_player_progress SET trader_xp = ?, trader_level = ?, kits_json = ? WHERE citizenid = ?',
        {
            math.max(0, math.floor(tonumber(progress.xp) or 0)),
            math.max(1, math.floor(tonumber(progress.level) or 1)),
            json.encode(kits),
            tostring(progress.citizenid)
        }
    )
    return true
end

local function addTraderXp(citizenid, amount)
    local cid = tostring(citizenid or '')
    local delta = math.floor(tonumber(amount) or 0)
    if cid == '' or delta <= 0 then
        local p = getProgress(cid)
        return p and p.xp or 0, p and p.level or 1, p and p.nextXp or 0
    end

    local progress = getProgress(cid)
    if not progress then
        return 0, 1, 0
    end

    progress.xp = progress.xp + delta
    progress.level, progress.nextXp = getLevelFromXp(progress.xp)
    saveProgress(progress)
    return progress.xp, progress.level, progress.nextXp
end

local function findCashShopItem(itemId)
    local id = tostring(itemId or '')
    for _, item in ipairs(Config.CashShopItems or {}) do
        if tostring(item.id or '') == id then
            return item
        end
    end
    return nil
end

local function isWeaponShopItem(itemName)
    local name = tostring(itemName or '')
    return string.sub(name, 1, 7) == 'weapon_'
end

local function isAmmoShopItem(itemName)
    local name = tostring(itemName or '')
    return string.find(name, '_mag_', 1, true) ~= nil
end

local function usesBlackmarketTier(itemName)
    return isWeaponShopItem(itemName) or isAmmoShopItem(itemName)
end

local function parseExternalTierValue(raw)
    if type(raw) == 'number' then
        return math.max(0, math.floor(raw))
    end
    if type(raw) == 'string' then
        local v = tonumber(raw)
        if v then
            return math.max(0, math.floor(v))
        end
    end
    if type(raw) == 'table' then
        local fields = { 'tier', 'level', 'trader_level', 'blackmarketTier', 'blackmarket_level', 'currentTier' }
        for _, key in ipairs(fields) do
            local v = tonumber(raw[key])
            if v then
                return math.max(0, math.floor(v))
            end
        end
    end
    return nil
end

local function callBlackmarketExport(resourceName, exportName, src, cid)
    local ok, result = pcall(function()
        return exports[resourceName][exportName](src, cid)
    end)
    if ok then
        local tier = parseExternalTierValue(result)
        if tier then
            return tier
        end
    end

    ok, result = pcall(function()
        return exports[resourceName][exportName](src)
    end)
    if ok then
        local tier = parseExternalTierValue(result)
        if tier then
            return tier
        end
    end

    ok, result = pcall(function()
        return exports[resourceName][exportName](cid)
    end)
    if ok then
        local tier = parseExternalTierValue(result)
        if tier then
            return tier
        end
    end

    return nil
end

local function getExternalBlackmarketTier(src, cid)
    local cfg = Config.BlackmarketTierProvider or {}
    if cfg.Enabled == false then
        return nil, 'provider_disabled'
    end

    local resourceName = tostring(cfg.Resource or 'HH_qb-methlab')
    if resourceName == '' then
        return nil, 'no_resource'
    end
    if GetResourceState(resourceName) ~= 'started' then
        return nil, 'resource_not_started'
    end

    local cacheKey = tostring(cid or '')
    local nowTs = os.time()
    local cached = blackmarketTierCacheByCitizen[cacheKey]
    if cacheKey ~= '' and cached and tonumber(cached.expiresAt) and cached.expiresAt > nowTs then
        return tonumber(cached.tier), tostring(cached.source or ('export:' .. tostring(cached.exportName or '?')))
    end

    local candidates = cfg.ExportCandidates or {}
    for _, exportName in ipairs(candidates) do
        local exportId = tostring(exportName or '')
        if exportId ~= '' then
            local tier = callBlackmarketExport(resourceName, exportId, src, cid)
            if tier then
                local sourceLabel = ('%s:%s'):format(resourceName, exportId)
                if cacheKey ~= '' then
                    blackmarketTierCacheByCitizen[cacheKey] = {
                        tier = tier,
                        source = sourceLabel,
                        exportName = exportId,
                        expiresAt = nowTs + 5
                    }
                end
                return tier, sourceLabel
            end
        end
    end

    return nil, 'no_valid_export_response'
end

local function getResolvedBlackmarketTier(src, cid, fallbackLevel)
    local fallback = math.max(1, math.floor(tonumber(fallbackLevel) or 1))
    local cfg = Config.BlackmarketTierProvider or {}
    local externalTier, externalSource = getExternalBlackmarketTier(src, cid)
    if externalTier then
        dprint('blackmarket tier resolved', 'src=', src, 'cid=', cid, 'tier=', externalTier, 'source=', externalSource)
        return externalTier, tostring(externalSource or 'external')
    end

    if cfg.StrictExternal == true then
        dprint('blackmarket tier unavailable (strict mode)', 'src=', src, 'cid=', cid, 'reason=', externalSource)
        return 0, 'external_unavailable'
    end

    dprint('blackmarket tier fallback to local', 'src=', src, 'cid=', cid, 'fallback=', fallback, 'reason=', externalSource)
    return fallback, 'koth_local_fallback'
end

local function findWarpointShopItem(itemId)
    local id = tostring(itemId or '')
    for _, item in ipairs(Config.WarpointShopItems or {}) do
        if tostring(item.id or '') == id then
            return item
        end
    end
    return nil
end

local function findKitPreset(kitId)
    local id = tostring(kitId or '')
    for _, kit in ipairs(Config.KitPresets or {}) do
        if tostring(kit.id or '') == id then
            return kit
        end
    end
    return nil
end

local function getTraderById(traderId)
    local id = tostring(traderId or '')
    if id == '' then
        return nil
    end

    for _, trader in ipairs(Config.Traders or {}) do
        if tostring(trader.id or '') == id then
            return trader
        end
    end

    return nil
end

local function addItemsToPlayer(player, items, reason)
    if not player or type(items) ~= 'table' then
        return false, 'invalid_player'
    end

    local src = tonumber(player.PlayerData and player.PlayerData.source) or 0
    local added = {}
    local normalized = normalizeKitItems(items)

    for _, row in ipairs(normalized) do
        local ok = player.Functions.AddItem(row.item, row.amount, false, nil, reason or 'hh_koth')
        if not ok then
            for i = 1, #added do
                local a = added[i]
                player.Functions.RemoveItem(a.item, a.amount, false, 'hh_koth_rollback')
            end
            return false, row.item
        end

        added[#added + 1] = { item = row.item, amount = row.amount }

        local shared = QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[row.item]
        if shared then
            TriggerClientEvent('inventory:client:ItemBox', src, shared, 'add', row.amount)
        end
    end

    return true, nil
end

local function trackLastCashPurchase(citizenid, items, totalPrice)
    local cid = tostring(citizenid or '')
    if cid == '' then return end
    local normalized = normalizeKitItems(items)
    if #normalized < 1 then return end

    local bucket = lastCashPurchasesByCitizen[cid]
    if not bucket then
        bucket = { items = {}, total = 0 }
        lastCashPurchasesByCitizen[cid] = bucket
    end

    for _, row in ipairs(normalized) do
        bucket.items[row.item] = (bucket.items[row.item] or 0) + row.amount
    end
    bucket.total = math.max(0, math.floor(tonumber(bucket.total) or 0) + math.max(0, math.floor(tonumber(totalPrice) or 0)))
end

local function getLastCashPurchaseAsKit(citizenid)
    local cid = tostring(citizenid or '')
    local bucket = lastCashPurchasesByCitizen[cid]
    if not bucket or type(bucket.items) ~= 'table' then
        return nil
    end

    local items = {}
    for item, amount in pairs(bucket.items) do
        local qty = math.max(0, math.floor(tonumber(amount) or 0))
        if item ~= '' and qty > 0 then
            items[#items + 1] = { item = item, amount = qty }
        end
    end
    table.sort(items, function(a, b) return a.item < b.item end)

    if #items < 1 then
        return nil
    end

    return {
        items = items,
        priceCash = math.max(0, math.floor(tonumber(bucket.total) or 0))
    }
end

local function queueRespawnKitForCitizen(citizenid)
    local cid = tostring(citizenid or '')
    if cid == '' then
        return false, 'missing_cid'
    end

    local kit = getLastCashPurchaseAsKit(cid)
    if not kit or type(kit.items) ~= 'table' or #kit.items < 1 then
        pendingRespawnKitsByCitizen[cid] = nil
        return false, 'no_recent_kit'
    end

    pendingRespawnKitsByCitizen[cid] = {
        items = normalizeKitItems(kit.items),
        createdAt = os.time()
    }
    return true, nil
end

local function shuffleIndexes(count)
    local out = {}
    for i = 1, count do
        out[i] = i
    end
    for i = count, 2, -1 do
        local j = math.random(1, i)
        out[i], out[j] = out[j], out[i]
    end
    return out
end

local function nextFlagIndex()
    local total = #(Config.Flags or {})
    if total < 1 then
        return nil
    end

    if (Config.FlagOrder or {}).RandomEachRound then
        if #roundPool < 1 then
            roundPool = shuffleIndexes(total)
            if total > 1 and roundPool[1] == lastFlagIndex then
                roundPool[1], roundPool[2] = roundPool[2], roundPool[1]
            end
        end
        local idx = table.remove(roundPool, 1)
        lastFlagIndex = idx or 0
        return idx
    end

    local idx = (lastFlagIndex % total) + 1
    lastFlagIndex = idx
    return idx
end

local function buildStatePayload()
    local now = os.time()
    local flag = getCurrentFlag()
    local playableNow = sessionActive and (forceSessionOverride or isWindowOpen(now))
    return {
        serverNow = now,
        windowOpen = playableNow,
        windowEndsAt = getCurrentWindowEnd(now),
        sessionActive = sessionActive,
        forceSessionOverride = forceSessionOverride == true,
        currentFlagIndex = currentFlagIndex,
        currentFlag = flag and vector4ToNet(flag.coords, flag.label) or nil,
        ownerGang = ownerGang and deepCopyTable(ownerGang) or nil,
        holdScores = deepCopyTable(holdScores),
        holdScoreLabels = deepCopyTable(holdScoreLabels),
        roundEndsAt = roundEndsAt
    }
end

local function broadcastState()
    TriggerClientEvent('hh_koth:client:syncState', -1, buildStatePayload())
end

local function sendState(src)
    TriggerClientEvent('hh_koth:client:syncState', src, buildStatePayload())
end
local function awardWinnerBonus()
    local winnerId = nil
    local winnerScore = 0

    for gangId, score in pairs(holdScores) do
        local s = math.max(0, math.floor(tonumber(score) or 0))
        if s > winnerScore then
            winnerId = tostring(gangId)
            winnerScore = s
        end
    end

    if not winnerId or winnerScore <= 0 then
        announceAll('KOTH round ended with no winner.', 'error')
        return
    end

    local amount = math.max(0, math.floor(tonumber((Config.Rewards or {}).WinnerBonusWarPoints) or 0))
    if amount > 0 then
        addGangWarpoints(winnerId, amount, 'winner_bonus')
    end

    local winnerLabel = winnerId
    if ownerGang and tostring(ownerGang.id) == winnerId then
        winnerLabel = tostring(ownerGang.label or winnerId)
    end

    announceAll(('KOTH winner: %s (+%d warpoints)'):format(winnerLabel, amount), 'success')
end

local function startRound()
    local idx = nextFlagIndex()
    if not idx then
        dprint('No flags configured.')
        return
    end

    currentFlagIndex = idx
    ownerGang = nil
    holdScores = {}
    holdScoreLabels = {}
    roundEndsAt = os.time() + math.max(5, math.floor(tonumber((Config.Flag or {}).RoundSeconds) or 300))
    nextHoldTickAt = os.time() + math.max(1, math.floor(tonumber((Config.Flag or {}).HoldTickSeconds) or 10))

    local f = getCurrentFlag()
    announceAll(('KOTH active flag: %s. Capture and defend it.'):format(tostring(f and f.label or ('Flag ' .. tostring(idx)))), 'primary')
    broadcastState()
end

local function stopSession(reason)
    if not sessionActive then return end
    sessionActive = false
    forceSessionOverride = false
    currentFlagIndex = nil
    roundEndsAt = 0
    ownerGang = nil
    holdScores = {}
    holdScoreLabels = {}
    nextHoldTickAt = 0
    roundPool = {}

    if reason == 'window_closed' then
        announceAll('KOTH window is now closed for today.', 'error')
    else
        announceAll('KOTH session ended.', 'error')
    end
    broadcastState()
end

local function startSession()
    if sessionActive then return end
    if not isWindowOpen(os.time()) then return end
    sessionActive = true
    forceSessionOverride = false
    announceAll('KOTH is now active for 1 hour.', 'success')
    startRound()
end

local function forceStartSession()
    if sessionActive then return end
    sessionActive = true
    forceSessionOverride = true
    announceAll('KOTH has been force-started by admin.', 'success')
    startRound()
end

local function evaluateWindow()
    if forceSessionOverride and sessionActive then
        return
    end

    local open = isWindowOpen(os.time())
    if open and not sessionActive then
        startSession()
        return
    end
    if (not open) and sessionActive then
        stopSession('window_closed')
    end
end

local function hasKothAdminPermission(src)
    if src == 0 then
        return true
    end

    local qbHasPerm = false
    if QBCore and QBCore.Functions and QBCore.Functions.HasPermission then
        qbHasPerm =
            QBCore.Functions.HasPermission(src, 'admin')
            or QBCore.Functions.HasPermission(src, 'god')
            or QBCore.Functions.HasPermission(src, 'superadmin')
    end

    if qbHasPerm then
        return true
    end

    if IsPlayerAceAllowed(src, 'command.startkoth') then
        return true
    end

    if IsPlayerAceAllowed(src, 'hh.koth.admin') then
        return true
    end

    return false
end

local function isPlayerNearActiveFlag(src, distanceLimit)
    local flag = getCurrentFlag()
    if not flag then
        return false
    end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return false
    end

    local p = GetEntityCoords(ped)
    local f = flag.coords
    local dist = #(vector3(p.x, p.y, p.z) - vector3(f.x, f.y, f.z))
    return dist <= (tonumber(distanceLimit) or 5.0)
end

local function isInActiveRadius(src)
    return isPlayerNearActiveFlag(src, tonumber((Config.Flag or {}).Radius) or 120.0)
end

local function awardKill(victimSrc, killerSrc)
    local killer = tonumber(killerSrc) or 0
    local victim = tonumber(victimSrc) or 0
    if killer <= 0 or victim <= 0 or killer == victim then
        return
    end
    if not sessionActive or not currentFlagIndex then
        return
    end
    if not (forceSessionOverride or isWindowOpen(os.time())) then
        return
    end

    local key = tostring(killer) .. ':' .. tostring(victim)
    local nowMs = GetGameTimer()
    local expiry = recentKillAwards[key] or 0
    if nowMs < expiry then
        return
    end
    recentKillAwards[key] = nowMs + 3000

    if not isInActiveRadius(killer) or not isInActiveRadius(victim) then
        return
    end

    local killerGang = select(1, getPlayerGang(killer))
    local victimGang = select(1, getPlayerGang(victim))
    if not killerGang then
        return
    end
    if victimGang and tostring(victimGang.id) == tostring(killerGang.id) then
        return
    end

    local killPoints = math.max(0, math.floor(tonumber((Config.Rewards or {}).KillWarPoints) or 0))
    if killPoints > 0 then
        addGangWarpoints(killerGang.id, killPoints, 'kill')
        notify(killer, ('Kill bonus: +%d warpoints for your gang'):format(killPoints), 'success')
    end

    local killerCid = getCitizenId(killer)
    if killerCid then
        addTraderXp(killerCid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Kill) or 0)))
    end
end

local function getRoundTimeLeft()
    if not sessionActive then
        return 0
    end
    return math.max(0, math.floor(roundEndsAt - os.time()))
end

local function buildTraderData(src)
    local cid = getCitizenId(src)
    local progress = cid and getProgress(cid) or { xp = 0, level = 1, nextXp = 0, kits = {} }
    local blackmarketTier, blackmarketTierSource = getResolvedBlackmarketTier(src, cid, progress.level)
    local gang = select(1, getPlayerGang(src))
    local warpoints = (cid and gang) and getPlayerWarpoints(cid, gang.id) or 0
    local now = os.time()
    local windowOpen = sessionActive and (forceSessionOverride or isWindowOpen(now))

    local cashItems = {}
    for _, row in ipairs(Config.CashShopItems or {}) do
        local req = math.max(1, math.floor(tonumber(row.level) or 1))
        local tiered = usesBlackmarketTier(row.item)
        cashItems[#cashItems + 1] = {
            id = tostring(row.id or ''),
            label = tostring(row.label or row.item or 'Item'),
            item = tostring(row.item or ''),
            amount = math.max(1, math.floor(tonumber(row.amount) or 1)),
            priceCash = math.max(0, math.floor(tonumber(row.priceCash) or 0)),
            level = req,
            tier = req,
            usesTier = tiered == true,
            locked = tiered and (blackmarketTier < req) or false
        }
    end

    local wpItems = {}
    for _, row in ipairs(Config.WarpointShopItems or {}) do
        wpItems[#wpItems + 1] = {
            id = tostring(row.id or ''),
            label = tostring(row.label or row.item or 'Item'),
            item = tostring(row.item or ''),
            amount = math.max(1, math.floor(tonumber(row.amount) or 1)),
            priceWarpoints = math.max(0, math.floor(tonumber(row.priceWarpoints) or 0))
        }
    end

    local presets = {}
    for _, row in ipairs(Config.KitPresets or {}) do
        local req = math.max(1, math.floor(tonumber(row.level) or 1))
        presets[#presets + 1] = {
            id = tostring(row.id or ''),
            label = tostring(row.label or 'Kit'),
            level = req,
            priceCash = math.max(0, math.floor(tonumber(row.priceCash) or 0)),
            locked = progress.level < req
        }
    end

    local savedKits = {}
    for _, row in ipairs(progress.kits or {}) do
        local kitId = tostring(row.id or '')
        if kitId ~= '' then
            savedKits[#savedKits + 1] = {
                id = kitId,
                label = tostring(row.label or 'Saved Kit'),
                priceCash = math.max(0, math.floor(tonumber(row.priceCash) or 0))
            }
        end
    end

    return {
        ok = true,
        windowOpen = windowOpen,
        windowEndsAt = getCurrentWindowEnd(now),
        sessionActive = sessionActive,
        currentFlag = getCurrentFlag() and vector4ToNet(getCurrentFlag().coords, getCurrentFlag().label) or nil,
        roundTimeLeft = getRoundTimeLeft(),
        gang = gang,
        warpoints = warpoints,
        blackmarketTier = blackmarketTier,
        blackmarketTierSource = blackmarketTierSource,
        traderXp = progress.xp,
        traderLevel = progress.level,
        nextLevelXp = progress.nextXp,
        cashItems = cashItems,
        warpointItems = wpItems,
        kitPresets = presets,
        savedKits = savedKits
    }
end

local function requireGang(src)
    local gang, err = getPlayerGang(src)
    if not gang then
        local msg = Config.Locale and Config.Locale.NeedGang or 'You must be in a gang.'
        return nil, err, msg
    end
    return gang, nil, nil
end

local function removeCash(player, amount)
    local price = math.max(0, math.floor(tonumber(amount) or 0))
    if price <= 0 then
        return true
    end
    return player.Functions.RemoveMoney('cash', price, 'hh_koth_purchase') == true
end

local function isKothPlayableNow()
    return sessionActive and (forceSessionOverride or isWindowOpen(os.time()))
end

local function addCash(player, amount)
    local value = math.max(0, math.floor(tonumber(amount) or 0))
    if value <= 0 then return end
    player.Functions.AddMoney('cash', value, 'hh_koth_refund')
end
lib.callback.register('hh_koth:server:getState', function(source)
    local payload = buildStatePayload()
    local cid = getCitizenId(source)
    local gang = select(1, getPlayerGang(source))
    payload.yourGang = gang
    payload.yourWarpoints = (cid and gang) and getPlayerWarpoints(cid, gang.id) or 0
    return payload
end)

lib.callback.register('hh_koth:server:getTraderData', function(source)
    return buildTraderData(source)
end)

lib.callback.register('hh_koth:server:completeCapture', function(source, flagIndex)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local expected = tonumber(flagIndex) or 0
    if expected < 1 or expected ~= currentFlagIndex then
        return { ok = false, msg = Config.Locale and Config.Locale.NoActiveFlag or 'No active flag.' }
    end

    local gang, _, msg = requireGang(source)
    if not gang then
        return { ok = false, msg = msg }
    end

    local nearDistance = math.max(3.0, (tonumber((Config.Flag or {}).InteractionDistance) or 3.0) + 2.0)
    if not isPlayerNearActiveFlag(source, nearDistance) then
        return { ok = false, msg = Config.Locale and Config.Locale.NotNearFlag or 'You are not close enough.' }
    end

    ownerGang = deepCopyTable(gang)
    holdScores[tostring(gang.id)] = holdScores[tostring(gang.id)] or 0
    holdScoreLabels[tostring(gang.id)] = tostring(gang.label or gang.id)

    local capturePoints = math.max(0, math.floor(tonumber((Config.Rewards or {}).CaptureWarPoints) or 0))
    if capturePoints > 0 then
        addGangWarpoints(gang.id, capturePoints, 'capture')
    end

    local cid = getCitizenId(source)
    if cid then
        addTraderXp(cid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Capture) or 0)))
    end

    announceAll(('%s captured %s (+%d warpoints)'):format(gang.label, tostring((getCurrentFlag() and getCurrentFlag().label) or 'flag'), capturePoints), 'success')
    broadcastState()
    return { ok = true, msg = Config.Locale and Config.Locale.CaptureSuccess or 'Captured.' }
end)

lib.callback.register('hh_koth:server:buyCashItem', function(source, itemId)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local player = getPlayer(source)
    if not player then
        return { ok = false, msg = 'Player unavailable.' }
    end

    local gang, _, msg = requireGang(source)
    if not gang then
        return { ok = false, msg = msg }
    end

    local row = findCashShopItem(itemId)
    if not row then
        return { ok = false, msg = 'Invalid item.' }
    end

    local cid = getCitizenId(source)
    local progress = cid and getProgress(cid) or nil
    local level = progress and progress.level or 1
    local blackmarketTier, blackmarketTierSource = getResolvedBlackmarketTier(source, cid, level)
    local req = math.max(1, math.floor(tonumber(row.level) or 1))
    if usesBlackmarketTier(row.item) and blackmarketTier < req then
        if blackmarketTier <= 0 and blackmarketTierSource == 'external_unavailable' then
            return { ok = false, msg = 'Blackmarket tier is unavailable right now. Try again in a moment.' }
        end
        return { ok = false, msg = ('Requires blackmarket tier %d.'):format(req) }
    end

    local price = math.max(0, math.floor(tonumber(row.priceCash) or 0))
    if not removeCash(player, price) then
        return { ok = false, msg = 'Not enough cash.' }
    end

    local ok, failedItem = addItemsToPlayer(player, {
        { item = tostring(row.item or ''), amount = math.max(1, math.floor(tonumber(row.amount) or 1)) }
    }, 'hh_koth_cash_shop')

    if not ok then
        addCash(player, price)
        return { ok = false, msg = ('Inventory full (failed on %s).'):format(tostring(failedItem or 'item')) }
    end

    if cid then
        trackLastCashPurchase(cid, {
            { item = tostring(row.item or ''), amount = math.max(1, math.floor(tonumber(row.amount) or 1)) }
        }, price)
        addTraderXp(cid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Purchase) or 0)))
    end

    return { ok = true, msg = Config.Locale and Config.Locale.PurchaseSuccess or 'Purchase completed.', warpoints = (cid and getPlayerWarpoints(cid, gang.id) or 0) }
end)

lib.callback.register('hh_koth:server:buyWarpointItem', function(source, itemId)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local player = getPlayer(source)
    if not player then
        return { ok = false, msg = 'Player unavailable.' }
    end

    local gang, _, msg = requireGang(source)
    if not gang then
        return { ok = false, msg = msg }
    end

    local row = findWarpointShopItem(itemId)
    if not row then
        return { ok = false, msg = 'Invalid item.' }
    end

    local cid = getCitizenId(source)
    if not cid then
        return { ok = false, msg = 'Character not loaded.' }
    end

    local cost = math.max(0, math.floor(tonumber(row.priceWarpoints) or 0))
    local spent, remaining = spendPlayerWarpoints(cid, gang.id, cost)
    if not spent then
        return { ok = false, msg = Config.Locale and Config.Locale.WarpointsSpendFail or 'Not enough warpoints.', warpoints = remaining }
    end

    local ok, failedItem = addItemsToPlayer(player, {
        { item = tostring(row.item or ''), amount = math.max(1, math.floor(tonumber(row.amount) or 1)) }
    }, 'hh_koth_warpoint_shop')

    if not ok then
        refundPlayerWarpoints(cid, gang.id, cost)
        return { ok = false, msg = ('Inventory full (failed on %s).'):format(tostring(failedItem or 'item')), warpoints = getPlayerWarpoints(cid, gang.id) }
    end

    if cid then
        addTraderXp(cid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Purchase) or 0)))
    end

    return { ok = true, msg = Config.Locale and Config.Locale.PurchaseSuccess or 'Purchase completed.', warpoints = getPlayerWarpoints(cid, gang.id) }
end)

lib.callback.register('hh_koth:server:buyPresetKit', function(source, kitId)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local player = getPlayer(source)
    if not player then
        return { ok = false, msg = 'Player unavailable.' }
    end

    local _, _, msg = requireGang(source)
    if msg then
        return { ok = false, msg = msg }
    end

    local kit = findKitPreset(kitId)
    if not kit then
        return { ok = false, msg = 'Invalid kit.' }
    end

    local cid = getCitizenId(source)
    local progress = cid and getProgress(cid) or nil
    local level = progress and progress.level or 1
    local req = math.max(1, math.floor(tonumber(kit.level) or 1))
    if level < req then
        return { ok = false, msg = ('Requires trader level %d.'):format(req) }
    end

    local price = math.max(0, math.floor(tonumber(kit.priceCash) or 0))
    if not removeCash(player, price) then
        return { ok = false, msg = 'Not enough cash.' }
    end

    local items = normalizeKitItems(kit.items or {})
    local ok, failedItem = addItemsToPlayer(player, items, 'hh_koth_kit_purchase')
    if not ok then
        addCash(player, price)
        return { ok = false, msg = ('Inventory full (failed on %s).'):format(tostring(failedItem or 'item')) }
    end

    if cid then
        trackLastCashPurchase(cid, items, price)
        addTraderXp(cid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Purchase) or 0)))
    end

    return { ok = true, msg = Config.Locale and Config.Locale.PurchaseSuccess or 'Purchase completed.' }
end)
lib.callback.register('hh_koth:server:saveLastPurchaseKit', function(source, customLabel)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local cid = getCitizenId(source)
    if not cid then
        return { ok = false, msg = 'Character not loaded.' }
    end

    local purchase = getLastCashPurchaseAsKit(cid)
    if not purchase then
        return { ok = false, msg = 'No recent cash purchases to save as a kit.' }
    end

    local progress = getProgress(cid)
    if not progress then
        return { ok = false, msg = 'Unable to load progress.' }
    end

    local label = tostring(customLabel or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if label == '' then
        label = ('Saved Kit %d'):format((#(progress.kits or {})) + 1)
    end
    if #label > 32 then
        label = label:sub(1, 32)
    end

    progress.kits = progress.kits or {}
    local maxKits = math.max(1, math.floor(tonumber(Config.MaxSavedKitsPerPlayer) or 8))
    while #progress.kits >= maxKits do
        table.remove(progress.kits, 1)
    end

    progress.kits[#progress.kits + 1] = {
        id = ('saved_%d_%d'):format(os.time(), math.random(100, 999)),
        label = label,
        priceCash = purchase.priceCash,
        items = purchase.items
    }

    saveProgress(progress)
    return { ok = true, msg = 'Saved kit from your recent purchases.' }
end)

lib.callback.register('hh_koth:server:buySavedKit', function(source, kitId)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local player = getPlayer(source)
    if not player then
        return { ok = false, msg = 'Player unavailable.' }
    end

    local _, _, msg = requireGang(source)
    if msg then
        return { ok = false, msg = msg }
    end

    local cid = getCitizenId(source)
    if not cid then
        return { ok = false, msg = 'Character not loaded.' }
    end

    local progress = getProgress(cid)
    if not progress or type(progress.kits) ~= 'table' then
        return { ok = false, msg = 'No saved kits found.' }
    end

    local found = nil
    for _, kit in ipairs(progress.kits) do
        if tostring(kit.id or '') == tostring(kitId or '') then
            found = kit
            break
        end
    end

    if not found then
        return { ok = false, msg = 'Saved kit not found.' }
    end

    local price = math.max(0, math.floor(tonumber(found.priceCash) or 0))
    if not removeCash(player, price) then
        return { ok = false, msg = 'Not enough cash.' }
    end

    local items = normalizeKitItems(found.items or {})
    local ok, failedItem = addItemsToPlayer(player, items, 'hh_koth_saved_kit_purchase')
    if not ok then
        addCash(player, price)
        return { ok = false, msg = ('Inventory full (failed on %s).'):format(tostring(failedItem or 'item')) }
    end

    trackLastCashPurchase(cid, items, price)
    addTraderXp(cid, math.max(0, math.floor(tonumber((Config.TraderXp or {}).Purchase) or 0)))

    return { ok = true, msg = Config.Locale and Config.Locale.PurchaseSuccess or 'Purchase completed.' }
end)

lib.callback.register('hh_koth:server:teleportPlayer', function(source, target)
    local t = tostring(target or '')
    local coords = nil

    if t == 'koth' then
        if not isKothPlayableNow() then
            return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
        end
        local flag = getCurrentFlag()
        if flag then
            coords = flag.coords
        else
            coords = Config.Teleports and Config.Teleports.FallbackKoth or nil
        end
    elseif string.sub(t, 1, 11) == 'koth_trader' then
        if not isKothPlayableNow() then
            return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
        end

        local trader = getTraderById(t)
        if trader and trader.coords then
            coords = trader.coords
        else
            return { ok = false, msg = 'KOTH spawn point unavailable.' }
        end
    elseif t == 'rebel' then
        coords = Config.Teleports and Config.Teleports.Rebel or nil
    else
        return { ok = false, msg = 'Invalid destination.' }
    end

    if not coords then
        return { ok = false, msg = 'Destination unavailable.' }
    end

    TriggerClientEvent('hh_koth:client:teleportTo', source, vector4ToNet(coords))
    return { ok = true, msg = 'Teleporting...' }
end)

RegisterNetEvent('hh_koth:server:queueRespawnKitRestore', function()
    local src = source
    if not src or src <= 0 then
        return
    end

    if not isKothPlayableNow() then
        return
    end

    if not isInActiveRadius(src) then
        return
    end

    local cid = getCitizenId(src)
    if not cid then
        return
    end

    local ok, reason = queueRespawnKitForCitizen(cid)
    if Config.Debug then
        dprint('queueRespawnKitRestore', cid, ok and 'queued' or ('skip:' .. tostring(reason or 'unknown')))
    end
end)

lib.callback.register('hh_koth:server:restoreRespawnKit', function(source)
    local src = source
    local player = getPlayer(src)
    if not player then
        return { ok = false, msg = 'Player unavailable.' }
    end

    local cid = getCitizenId(src)
    if not cid then
        return { ok = false, msg = 'Character not loaded.' }
    end

    local pending = pendingRespawnKitsByCitizen[cid]
    if not pending or type(pending.items) ~= 'table' or #pending.items < 1 then
        return { ok = true, msg = 'No KOTH kit queued for restore.' }
    end

    -- Consume first to prevent duplicate grants.
    pendingRespawnKitsByCitizen[cid] = nil

    local ok, failedItem = addItemsToPlayer(player, pending.items, 'hh_koth_respawn_restore')
    if not ok then
        -- Re-queue so player can retry if inventory failed for any reason.
        pendingRespawnKitsByCitizen[cid] = pending
        return { ok = false, msg = ('Kit restore failed (inventory full at %s).'):format(tostring(failedItem or 'item')) }
    end

    return { ok = true, msg = 'KOTH kit restored.' }
end)

lib.callback.register('hh_koth:server:spawnKuruma', function(source, traderId)
    if not isKothPlayableNow() then
        return { ok = false, msg = Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive.' }
    end

    local _, _, msg = requireGang(source)
    if msg then
        return { ok = false, msg = msg }
    end

    local ped = GetPlayerPed(source)
    if not ped or ped == 0 then
        return { ok = false, msg = 'Unable to locate player ped.' }
    end

    local sx, sy, sz, heading = nil, nil, nil, nil
    local traderKey = tostring(traderId or '')
    local spawnByTrader = ((Config.Kuruma or {}).SpawnByTrader or {})
    local traderSpawn = traderKey ~= '' and spawnByTrader[traderKey] or nil

    if traderSpawn then
        sx = tonumber(traderSpawn.x) or 0.0
        sy = tonumber(traderSpawn.y) or 0.0
        sz = tonumber(traderSpawn.z) or 0.0
        heading = tonumber(traderSpawn.w) or 0.0
    else
        local p = GetEntityCoords(ped)
        heading = GetEntityHeading(ped)
        local dist = math.max(2.5, tonumber((Config.Kuruma or {}).SpawnDistance) or 6.0)
        local rad = math.rad(heading)
        sx = p.x + (math.cos(rad) * dist)
        sy = p.y + (math.sin(rad) * dist)
        sz = p.z + 0.5
    end

    local modelName = tostring((Config.Kuruma or {}).Model or 'kuruma2')
    local modelHash = GetHashKey(modelName)
    local vehicle = CreateVehicleServerSetter(modelHash, 'automobile', sx, sy, sz, heading)
    if not vehicle or vehicle == 0 then
        return { ok = false, msg = 'Vehicle spawn failed.' }
    end

    local plate = ('KOTH%03d'):format(math.random(0, 999))
    SetVehicleNumberPlateText(vehicle, plate)

    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    TriggerClientEvent('vehiclekeys:client:SetOwner', source, plate)
    TriggerClientEvent('hh_koth:client:warpIntoVehicle', source, netId)

    return { ok = true, msg = 'Kuruma spawned.', netId = netId }
end)

AddEventHandler('baseevents:onPlayerKilled', function(killerId)
    awardKill(source, killerId)
end)

RegisterNetEvent('hh_koth:server:playerKillConfirmed', function(victimSrc)
    awardKill(victimSrc, source)
end)

RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
    sendState(source)
end)

AddEventHandler('playerJoining', function()
    local src = source
    SetTimeout(3000, function()
        if GetPlayerEndpoint(src) then
            sendState(src)
        end
    end)
end)

RegisterCommand('startkoth', function(source)
    local src = source
    if not hasKothAdminPermission(src) then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'You do not have permission to use /startkoth', 'error')
        else
            print('^1[HH_KOTH]^7 Permission denied for startkoth')
        end
        return
    end

    if sessionActive then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'KOTH is already active.', 'error')
        else
            print('^3[HH_KOTH]^7 KOTH is already active.')
        end
        return
    end

    forceStartSession()

    if src ~= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'KOTH force-started.', 'success')
    else
        print('^2[HH_KOTH]^7 KOTH force-started from console.')
    end
end, false)

RegisterCommand('testkothannounce', function(source, args)
    local src = source
    if not hasKothAdminPermission(src) then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, 'You do not have permission to use /testkothannounce', 'error')
        else
            print('^1[HH_KOTH]^7 Permission denied for testkothannounce')
        end
        return
    end

    local msg = table.concat(args or {}, ' ')
    if msg == '' then
        msg = 'KOTH announcement test.'
    end

    announceAll(msg, 'primary')

    if src ~= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Sent test KOTH announcement.', 'success')
    else
        print('^2[HH_KOTH]^7 Sent test KOTH announcement.')
    end
end, false)

CreateThread(function()
    ensureDb()
    math.randomseed(os.time() + GetGameTimer())
    Wait(1000)
    evaluateWindow()
    processWindowCountdownAnnouncements(os.time())

    while true do
        Wait(5000)
        evaluateWindow()
        processWindowCountdownAnnouncements(os.time())
    end
end)

CreateThread(function()
    while true do
        Wait(1000)

        if sessionActive and currentFlagIndex then
            local now = os.time()
            if now >= roundEndsAt then
                awardWinnerBonus()
                if forceSessionOverride or isWindowOpen(now) then
                    startRound()
                else
                    stopSession('window_closed')
                end
            elseif ownerGang and now >= nextHoldTickAt then
                nextHoldTickAt = now + math.max(1, math.floor(tonumber((Config.Flag or {}).HoldTickSeconds) or 10))
                local gangId = tostring(ownerGang.id)
                holdScores[gangId] = (holdScores[gangId] or 0) + 1
                holdScoreLabels[gangId] = tostring(ownerGang.label or gangId)

                local holdReward = math.max(0, math.floor(tonumber((Config.Rewards or {}).HoldTickWarPoints) or 0))
                if holdReward > 0 then
                    addGangWarpoints(gangId, holdReward, 'hold_tick')
                end

                broadcastState()
            end
        end

        local nowMs = GetGameTimer()
        for key, expiry in pairs(recentKillAwards) do
            if nowMs >= expiry then
                recentKillAwards[key] = nil
            end
        end
    end
end)

exports('GetGangWarpoints', function(gangId)
    return getGangWarpoints(gangId)
end)

exports('AddGangWarpoints', function(gangId, amount, reason)
    return addGangWarpoints(gangId, amount, reason)
end)

exports('GetKothState', function()
    return buildStatePayload()
end)
