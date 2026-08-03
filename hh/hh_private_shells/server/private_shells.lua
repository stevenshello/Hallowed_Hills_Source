local QBCore = exports['qb-core']:GetCoreObject()

local TABLE_NAME = "hh_private_shells"
local STORAGE_TABLE_NAME = "hh_private_shell_storage"
local STORAGE_LOG_TABLE_NAME = "hh_private_shell_storage_logs"
local LEGACY_TABLE_NAME = "hallowed_hills_private_shells"
local LEGACY_WAREHOUSE_TABLE = "hd_private_warehouses"

local ShellCache = {}
local StorageCache = {}
local ActiveShellBySource = {}
local BuzzRequestById = {}
local BuzzRequestSeq = 0
local LastBuzzBySource = {}
local GangLabelCacheByOwnerKey = {}
local IllegalReturnBySource = {}
local ActiveDrugMissionByOwner = {}
local ActiveDrugMissionBySource = {}
local ActiveWeedGrowByOwner = {}
local ActiveWorkerByOwner = {}
local WORKER_HIRE_COST = 50000
local WORKER_MAX_COUNT = 5
local PRIVATE_WEED_MAX_BRICKS = 3
local PRIVATE_WEED_QUALITY_MIN = 95
local PRIVATE_WEED_QUALITY_MAX = 100
local PRIVATE_WEED_FULL_CYCLE_MS = 1200000
local WORKER_UNLOCKS_FILE = "worker_unlocks.json"
local DatabaseReady = false
local saveOwnership
local loadOwnership
local GangOwnerKeyCache = {}
local WorkerUnlockCache = nil

local STORAGE_UPGRADE_STEPS = { 500, 1000, 1500, 2000, 2500, 3500 }
local MISSION_BASE_BRICK_PRICES = {
    -- Brick values are treated as ounce pricing.
    coke_brick = 1500,
    weed_brick = 5000,
    meth_brick_35p = 700,
    meth_brick_70p = 900,
    meth_brick_99 = 1300,
    heroine_brick = 800,
    crack_brick = 500,
    fentanyl_brick = 600,
   
}

local function getConfig()
    return Config and Config.PrivateOwnedShells or nil
end

local function isEnabled()
    local c = getConfig()
    return c and c.Enabled == true
end

local function debugEnabled()
    local c = getConfig()
    return c and c.Debug == true
end

local function syncProcessBucketStateForSource(src, bucket)
    src = tonumber(src)
    if not src then
        return
    end

    local normalized = tonumber(bucket) or 0
    TriggerClientEvent('hh:processBucketUpdated', src, normalized)

    local ok, playerRef = pcall(function()
        return Player(src)
    end)
    if ok and playerRef and playerRef.state then
        playerRef.state:set('hhProcessBucket', normalized, true)
    end
end

local dprint
local getGangLabelForOwnerKey

local function allowLicenseOwnershipAdoption()
    local c = getConfig()
    return c and c.AllowLicenseOwnershipAdoption == true
end

local function useGangMembershipFallback()
    local c = getConfig()
    return c and c.UseGangMembershipFallback == true
end

local function useGangCartelOwnership()
    local c = getConfig()
    return c == nil or c.UseGangCartelOwnership ~= false
end

local function getGangPointGatingConfig()
    local c = getConfig() or {}
    return {
        enabled = c.GangXpUpgradeGatingEnabled ~= false,
        applyToPersonal = c.GangXpUpgradeGatingApplyToPersonal == true,
        resource = tostring(c.GangXpUpgradeGatingResource or "HH_gangs_cartel"),
        legalProcessorPoints = math.max(0, math.floor(tonumber(c.GangXpLegalProcessorPoints) or 1)),
        illegalProcessorPoints = math.max(0, math.floor(tonumber(c.GangXpIllegalProcessorPoints) or 2)),
        workerTierPoints = math.max(0, math.floor(tonumber(c.GangXpWorkerPointsPerTier) or 1))
    }
end

local function hasHomeOwnershipTalent(src)
    if GetResourceState("HH_talenttree") ~= "started" then
        return true
    end

    local talentExports = exports["HH_talenttree"]
    if not talentExports then
        return true
    end

    if talentExports.HasHomeOwnership then
        local ok, allowed = pcall(function()
            return talentExports:HasHomeOwnership(src)
        end)
        if ok then
            return allowed == true
        end
        return false
    end

    if talentExports.HasTalent then
        local ok, allowed = pcall(function()
            return talentExports:HasTalent(src, "civilian.home_1", 1)
        end)
        if ok then
            return allowed == true
        end
        return false
    end

    return true
end

local function getProcessingTalentSpeedBonusPct(src)
    if type(src) ~= "number" or src <= 0 then
        return 0
    end
    if GetResourceState("HH_talenttree") ~= "started" then
        return 0
    end

    local talentExports = exports["HH_talenttree"]
    if not talentExports or not talentExports.GetProcessingSpeedBonusPct then
        return 0
    end

    local ok, bonus = pcall(function()
        return talentExports:GetProcessingSpeedBonusPct(src)
    end)
    if not ok then
        return 0
    end
    return math.max(0, math.min(75, math.floor(tonumber(bonus) or 0)))
end

local function shouldGateUpgradeWithGangPoints(ownerKey)
    local cfg = getGangPointGatingConfig()
    if cfg.enabled ~= true then
        return false
    end
    local key = tostring(ownerKey or "")
    local isGangKey = key:sub(1, 5) == "gang:" or key:sub(1, 7) == "gangid:"
    if isGangKey then
        return true
    end
    return cfg.applyToPersonal == true
end

local function getGangProgressionExports()
    local cfg = getGangPointGatingConfig()
    local seen = {}
    local candidates = {
        tostring(cfg.resource or ""),
        "HH_gangs_cartel",
        "HH_gangs_cart"
    }

    for _, resourceName in ipairs(candidates) do
        local name = tostring(resourceName or "")
        if name ~= "" and not seen[name] then
            seen[name] = true
            if GetResourceState(name) == "started" then
                local ex = exports[name]
                if ex then
                    return ex, name
                end
            end
        end
    end

    return nil, tostring(cfg.resource or "")
end

local function invokeGangPointExport(methodNames, ...)
    local ex, resourceName = getGangProgressionExports()
    if not ex then
        return false, nil, nil, nil, ("Gang progression resource not started: %s"):format(tostring(resourceName))
    end

    local args = { ... }
    for _, methodName in ipairs(methodNames) do
        local fn = ex[methodName]
        if fn then
            local okPlain, a1, b1, c1 = pcall(fn, table.unpack(args))
            if okPlain then
                dprint(("invokeGangPointExport: resource=%s method=%s called=true"):format(
                    tostring(resourceName), tostring(methodName)
                ))
                return true, a1, b1, c1, nil
            end

            dprint(("invokeGangPointExport: resource=%s method=%s failed=%s"):format(
                tostring(resourceName), tostring(methodName), tostring(a1)
            ))
        end
    end

    return false, nil, nil, nil, ("Gang progression export missing on resource: %s"):format(tostring(resourceName))
end

local function getGangIdForCitizenIdDb(citizenid)
    local key = tostring(citizenid or "")
    if key == "" then
        return nil
    end
    if not (MySQL and MySQL.single and MySQL.single.await) then
        return nil
    end

    local row = nil
    pcall(function()
        row = MySQL.single.await([[
            SELECT gang_id
            FROM gc_gang_members
            WHERE identifier = ?
            ORDER BY id DESC
            LIMIT 1
        ]], { key })
    end)
    local gangId = tostring(row and row.gang_id or "")
    if gangId == "" then
        return nil
    end
    return gangId
end

local function getGangIdForSourceFromExports(src)
    local called, gangData = invokeGangPointExport({ "GetPlayerGangData" }, src)
    if called and type(gangData) == "table" then
        local gangId = tostring(gangData.id or "")
        if gangId ~= "" then
            dprint(("getGangIdForSourceFromExports: src=%s source=export gangId=%s"):format(tostring(src), tostring(gangId)))
            return gangId
        end
    end

    local cid = nil
    local player = QBCore and QBCore.Functions and QBCore.Functions.GetPlayer and QBCore.Functions.GetPlayer(src) or nil
    if player and player.PlayerData and player.PlayerData.citizenid then
        cid = tostring(player.PlayerData.citizenid)
    end
    local fallbackGangId = getGangIdForCitizenIdDb(cid)
    if fallbackGangId then
        dprint(("getGangIdForSourceFromExports: src=%s cid=%s source=db gangId=%s"):format(
            tostring(src), tostring(cid), tostring(fallbackGangId)
        ))
        return fallbackGangId
    end

    dprint(("getGangIdForSourceFromExports: src=%s cid=%s source=none called=%s"):format(
        tostring(src), tostring(cid), tostring(called)
    ))
    return nil
end

local function getGangPointsPerLevelFallback()
    local c = getConfig() or {}
    return math.max(1, math.floor(tonumber(c.GangXpPointsPerLevelFallback) or 1))
end

local function getGangPointSnapshotByGangId(gangId)
    local key = tostring(gangId or "")
    if key == "" then
        return nil
    end

    local called, snapshot = invokeGangPointExport({ "GetGangProgressionByGangId" }, key)
    if called and type(snapshot) == "table" then
        local p = type(snapshot.progression) == "table" and snapshot.progression or snapshot
        local available = tonumber(p.pointsAvailable)
        if available ~= nil then
            return {
                pointsAvailable = math.max(0, math.floor(available)),
                pointsTotal = math.max(0, math.floor(tonumber(p.pointsTotal) or 0)),
                pointsSpent = math.max(0, math.floor(tonumber(p.pointsSpent) or 0)),
                level = math.max(1, math.floor(tonumber(p.level) or 1))
            }
        end
    end

    if not (MySQL and MySQL.single and MySQL.single.await) then
        return nil
    end

    local row = nil
    pcall(function()
        row = MySQL.single.await([[
            SELECT
                COALESCE(gang_level, 1) AS gang_level,
                COALESCE(gang_points_spent, 0) AS gang_points_spent,
                COALESCE(gang_points_bonus, 0) AS gang_points_bonus
            FROM gc_gangs
            WHERE id = ?
            LIMIT 1
        ]], { key })
    end)
    if not row then
        return nil
    end

    local level = math.max(1, math.floor(tonumber(row.gang_level) or 1))
    local pointsPerLevel = getGangPointsPerLevelFallback()
    local bonus = math.max(0, math.floor(tonumber(row.gang_points_bonus) or 0))
    local spent = math.max(0, math.floor(tonumber(row.gang_points_spent) or 0))
    local total = math.max(0, (level * pointsPerLevel) + bonus)
    local available = math.max(0, total - spent)
    return {
        pointsAvailable = available,
        pointsTotal = total,
        pointsSpent = spent,
        level = level
    }
end

local function spendGangPointsByGangIdFallback(gangId, points, reason)
    local key = tostring(gangId or "")
    local cost = math.max(0, math.floor(tonumber(points) or 0))
    if key == "" then
        return false, "Gang id is missing.", nil
    end
    if cost < 1 then
        return true, nil, getGangPointSnapshotByGangId(key)
    end

    local snapshot = getGangPointSnapshotByGangId(key)
    if not snapshot then
        return false, "Gang progression data unavailable.", nil
    end
    if snapshot.pointsAvailable < cost then
        return false, ("Need %d gang points (current %d)."):format(cost, snapshot.pointsAvailable), snapshot
    end

    local ok = false
    pcall(function()
        MySQL.update.await(
            "UPDATE gc_gangs SET gang_points_spent = COALESCE(gang_points_spent, 0) + ? WHERE id = ?",
            { cost, key }
        )
        ok = true
    end)
    if not ok then
        return false, "Failed to spend gang points.", snapshot
    end

    if MySQL and MySQL.insert and MySQL.insert.await then
        pcall(function()
            MySQL.insert.await("INSERT INTO gc_gang_logs (gang_id, entry) VALUES (?, ?)", {
                key,
                ("Gang points spent -%d (%s)"):format(cost, tostring(reason or "shell_upgrade"))
            })
        end)
    end

    return true, nil, getGangPointSnapshotByGangId(key)
end

local function refundGangPointsByGangIdFallback(gangId, points, reason)
    local key = tostring(gangId or "")
    local amount = math.max(0, math.floor(tonumber(points) or 0))
    if key == "" or amount < 1 then
        return true
    end

    local ok = false
    pcall(function()
        MySQL.update.await(
            "UPDATE gc_gangs SET gang_points_bonus = COALESCE(gang_points_bonus, 0) + ? WHERE id = ?",
            { amount, key }
        )
        ok = true
    end)
    if not ok then
        return false
    end

    if MySQL and MySQL.insert and MySQL.insert.await then
        pcall(function()
            MySQL.insert.await("INSERT INTO gc_gang_logs (gang_id, entry) VALUES (?, ?)", {
                key,
                ("Gang points refund +%d (%s)"):format(amount, tostring(reason or "shell_upgrade_refund"))
            })
        end)
    end

    return true
end

local function canAffordGangUpgradePoints(src, ownerKey, pointsRequired)
    local required = math.max(0, math.floor(tonumber(pointsRequired) or 0))
    if required < 1 or not shouldGateUpgradeWithGangPoints(ownerKey) then
        return true, nil, nil
    end

    dprint(("canAffordGangUpgradePoints:start src=%s ownerKey=%s required=%s"):format(
        tostring(src), tostring(ownerKey), tostring(required)
    ))

    local called, okAfford, errMsg, snapshot, callErr = invokeGangPointExport(
        { "CanGangAffordRequirement", "CanGangAffordRequirementBySource" },
        src,
        { points = required }
    )
    dprint(("canAffordGangUpgradePoints:export src=%s called=%s ok=%s err=%s callErr=%s"):format(
        tostring(src), tostring(called), tostring(okAfford), tostring(errMsg), tostring(callErr)
    ))
    if called and okAfford == true then
        return true, nil, snapshot
    end

    local gangId = getGangIdForSourceFromExports(src)
    if not gangId then
        if not called then
            return false, tostring(callErr or "You must be in a gang for this upgrade."), nil
        end
        return false, tostring(errMsg or ("Need %d gang points."):format(required)), snapshot
    end

    local fallbackSnapshot = getGangPointSnapshotByGangId(gangId)
    if not fallbackSnapshot then
        if not called then
            return false, tostring(callErr or "Gang progression unavailable."), nil
        end
        return false, tostring(errMsg or "Gang progression unavailable."), snapshot
    end
    if fallbackSnapshot.pointsAvailable < required then
        return false, ("Need %d gang points (current %d)."):format(required, fallbackSnapshot.pointsAvailable), fallbackSnapshot
    end

    dprint(("canAffordGangUpgradePoints:fallback src=%s gangId=%s required=%s available=%s exportCalled=%s exportErr=%s"):format(
        tostring(src), tostring(gangId), tostring(required), tostring(fallbackSnapshot.pointsAvailable), tostring(called), tostring(errMsg or callErr)
    ))
    return true, nil, fallbackSnapshot
end

local function spendGangUpgradePoints(src, ownerKey, pointsRequired, reason)
    local required = math.max(0, math.floor(tonumber(pointsRequired) or 0))
    if required < 1 or not shouldGateUpgradeWithGangPoints(ownerKey) then
        return true, nil, nil
    end

    dprint(("spendGangUpgradePoints:start src=%s ownerKey=%s required=%s reason=%s"):format(
        tostring(src), tostring(ownerKey), tostring(required), tostring(reason)
    ))

    local called, okSpend, errMsg, snapshot, callErr = invokeGangPointExport(
        { "SpendGangPoints", "SpendGangPointsBySource" },
        src,
        required,
        tostring(reason or "shell_upgrade")
    )
    dprint(("spendGangUpgradePoints:export src=%s called=%s ok=%s err=%s callErr=%s"):format(
        tostring(src), tostring(called), tostring(okSpend), tostring(errMsg), tostring(callErr)
    ))
    if called and okSpend == true then
        return true, nil, snapshot
    end

    local gangId = getGangIdForSourceFromExports(src)
    if not gangId then
        if not called then
            return false, tostring(callErr or "You must be in a gang."), nil
        end
        return false, tostring(errMsg or "You must be in a gang."), snapshot
    end

    local okFallback, fallbackErr, fallbackSnapshot = spendGangPointsByGangIdFallback(gangId, required, reason)
    if not okFallback then
        if not called then
            return false, tostring(callErr or fallbackErr or "Failed to spend gang points."), fallbackSnapshot
        end
        return false, tostring(fallbackErr or errMsg or "Failed to spend gang points."), fallbackSnapshot or snapshot
    end

    dprint(("spendGangUpgradePoints:fallback src=%s gangId=%s required=%s exportCalled=%s exportErr=%s"):format(
        tostring(src), tostring(gangId), tostring(required), tostring(called), tostring(errMsg or callErr)
    ))
    return true, nil, fallbackSnapshot
end

local function refundGangUpgradePoints(src, ownerKey, pointsToRefund, reason)
    local points = math.max(0, math.floor(tonumber(pointsToRefund) or 0))
    if points < 1 or not shouldGateUpgradeWithGangPoints(ownerKey) then
        return true
    end

    local called, okRefund, errMsg, _, callErr = invokeGangPointExport(
        { "AwardGangPointsBySource", "AwardGangPoints" },
        src,
        points,
        tostring(reason or "shell_upgrade_refund")
    )
    if called and okRefund == true then
        return true
    end

    local gangId = getGangIdForSourceFromExports(src)
    if gangId and refundGangPointsByGangIdFallback(gangId, points, reason) then
        dprint(("refundGangUpgradePoints:fallback src=%s gangId=%s points=%s exportCalled=%s exportErr=%s"):format(
            tostring(src), tostring(gangId), tostring(points), tostring(called), tostring(errMsg or callErr)
        ))
        return true
    end

    dprint(("refundGangUpgradePoints: src=%s ownerKey=%s points=%s callErr=%s err=%s"):format(
        tostring(src), tostring(ownerKey), tostring(points), tostring(callErr), tostring(errMsg)
    ))
    return false
end

dprint = function(message)
    if debugEnabled() then
        print(("[HH Shell Debug] %s"):format(tostring(message)))
    end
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

local function getLicense(src)
    local player = getPlayer(src)
    if player and player.PlayerData and player.PlayerData.license then
        local lic = tostring(player.PlayerData.license)
        if lic ~= "" then
            return lic
        end
    end
    local fromId = GetPlayerIdentifierByType(src, "license")
    if fromId and tostring(fromId) ~= "" then
        return tostring(fromId)
    end
    return nil
end

local function toLower(value)
    return tostring(value or ""):lower()
end

local function isGangOwnerKey(ownerKey)
    local key = tostring(ownerKey or "")
    return key:sub(1, 5) == "gang:" or key:sub(1, 7) == "gangid:"
end

local function getPlayerFullName(src)
    local player = getPlayer(src)
    local ci = player and player.PlayerData and player.PlayerData.charinfo or nil
    local first = tostring(ci and ci.firstname or "")
    local last = tostring(ci and ci.lastname or "")
    local combined = ("%s %s"):format(first, last):gsub("^%s+", ""):gsub("%s+$", "")
    if combined ~= "" then
        return combined
    end

    local fallback = GetPlayerName(src)
    if fallback and tostring(fallback) ~= "" then
        return tostring(fallback)
    end

    return ("ID %s"):format(tostring(src))
end

local function getPlayerGangLabel(src)
    local player = getPlayer(src)
    local gang = player and player.PlayerData and player.PlayerData.gang or nil
    local label = tostring(gang and (gang.label or gang.name) or "")
    local normalized = toLower(label)
    if normalized == "" or normalized == "none" or normalized == "no gang" or normalized == "nogang" then
        return "No Gang"
    end
    return label
end

local function normalizeWorkerCount(value)
    local count = math.floor(tonumber(value) or 1)
    if count < 1 then
        count = 1
    end
    if count > WORKER_MAX_COUNT then
        count = WORKER_MAX_COUNT
    end
    return count
end

local function getItemLabel(itemName)
    if QBCore and QBCore.Shared and QBCore.Shared.Items then
        local item = QBCore.Shared.Items[tostring(itemName or "")]
        if item and item.label then
            return tostring(item.label)
        end
    end
    return tostring(itemName or "")
end

local function isConfiguredItem(itemName)
    local key = tostring(itemName or "")
    if key == "" then
        return false
    end
    return QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[key] ~= nil
end

local function resolveConfiguredWaxItem(preferredItem)
    local preferred = tostring(preferredItem or "hh_wax")
    if preferred ~= "" and isConfiguredItem(preferred) then
        return preferred
    end

    local fallbackCandidates = {
        "hh_wax",
        "weed_wax",
        "wax",
        "marijuana"
    }
    for _, candidate in ipairs(fallbackCandidates) do
        if isConfiguredItem(candidate) then
            return candidate
        end
    end

    return nil
end

local function getGangName(src)
    local player = getPlayer(src)
    local gang = player and player.PlayerData and player.PlayerData.gang or nil
    local name = toLower(gang and (gang.name or gang.label) or "")
    if name == "" or name == "none" or name == "no gang" or name == "nogang" then
        return nil
    end
    return name
end

local function lookupGangOwnerKeyFromCartel(src, citizenid)
    if not useGangCartelOwnership() then
        return nil, nil
    end

    local gangId = tostring(getGangIdForSourceFromExports(src) or "")
    if gangId == "" then
        dprint(("lookupGangOwnerKeyFromCartel: src=%s cid=%s found=false"):format(tostring(src), tostring(citizenid)))
        return nil, nil
    end

    local ownerKey = ("gangid:%s"):format(gangId)
    local gangName = toLower(getGangLabelForOwnerKey(ownerKey) or ("id:%s"):format(gangId))
    dprint(("lookupGangOwnerKeyFromCartel: src=%s cid=%s gang=%s ownerKey=%s"):format(
        tostring(src), tostring(citizenid), tostring(gangName), tostring(ownerKey)
    ))
    return ownerKey, gangName
end

local function lookupGangByMembership(citizenid)
    local key = tostring(citizenid or "")
    if key == "" then
        return nil, nil
    end

    if not (MySQL and MySQL.query and MySQL.query.await) then
        return nil, nil
    end

    local ownerKey = nil
    local gangName = nil
    local ok = pcall(function()
        local rows = MySQL.query.await(([[
            SELECT gm.gang_id, g.label
            FROM `gc_gang_members` gm
            LEFT JOIN `gc_gangs` g ON g.id = gm.gang_id
            WHERE gm.identifier = ?
            ORDER BY gm.id DESC
            LIMIT 1
        ]]), { key })
        local row = rows and rows[1] or nil
        if row and row.gang_id then
            ownerKey = ("gangid:%s"):format(tostring(row.gang_id))
            gangName = toLower(row.label or "")
            if gangName == "" then
                gangName = ("id:%s"):format(tostring(row.gang_id))
            end
        end
    end)

    if not ok or not ownerKey then
        dprint(("lookupGangByMembership: cid=%s found=false"):format(key))
        return nil, nil
    end

    dprint(("lookupGangByMembership: cid=%s gang=%s ownerKey=%s"):format(key, tostring(gangName), tostring(ownerKey)))
    return ownerKey, gangName
end

local function resolveGangOwnerKey(gangName)
    local normalized = toLower(gangName)
    if normalized == "" then
        return nil
    end

    local cached = GangOwnerKeyCache[normalized]
    if cached and cached ~= "" then
        dprint(("resolveGangOwnerKey: gang=%s cached=%s"):format(normalized, cached))
        return cached
    end

    local ownerKey = ("gang:%s"):format(normalized)
    if MySQL and MySQL.query and MySQL.query.await then
        pcall(function()
            local rows = MySQL.query.await(
                "SELECT id FROM `gc_gangs` WHERE LOWER(label) = ? OR LOWER(freq) = ? LIMIT 1",
                { normalized, normalized }
            )
            local row = rows and rows[1] or nil
            if row and row.id then
                ownerKey = ("gangid:%s"):format(tostring(row.id))
            end
        end)
    end

    GangOwnerKeyCache[normalized] = ownerKey
    dprint(("resolveGangOwnerKey: gang=%s resolved=%s"):format(normalized, ownerKey))
    return ownerKey
end

getGangLabelForOwnerKey = function(ownerKey)
    local key = tostring(ownerKey or "")
    if key == "" then
        return nil
    end

    local cached = GangLabelCacheByOwnerKey[key]
    if cached and cached ~= "" then
        return cached
    end

    if key:sub(1, 5) == "gang:" then
        local label = key:sub(6)
        if label ~= "" then
            GangLabelCacheByOwnerKey[key] = label
            return label
        end
        return nil
    end

    if key:sub(1, 7) == "gangid:" then
        local gangId = key:sub(8)
        if gangId == "" then
            return nil
        end
        if not (MySQL and MySQL.query and MySQL.query.await) then
            return nil
        end

        local label = nil
        pcall(function()
            local rows = MySQL.query.await("SELECT label FROM `gc_gangs` WHERE id = ? LIMIT 1", { gangId })
            local row = rows and rows[1] or nil
            if row and row.label then
                label = tostring(row.label)
            end
        end)

        if label and label ~= "" then
            GangLabelCacheByOwnerKey[key] = label
            return label
        end
        return nil
    end

    return nil
end

local function getGangNormalizedForOwnerKey(ownerKey)
    local key = tostring(ownerKey or "")
    if key:sub(1, 5) == "gang:" then
        return toLower(key:sub(6))
    end
    if key:sub(1, 7) == "gangid:" then
        return toLower(getGangLabelForOwnerKey(key) or "")
    end
    return ""
end

local function getGangIdForOwnerKey(ownerKey)
    local key = tostring(ownerKey or "")
    if key:sub(1, 7) == "gangid:" then
        local gangId = key:sub(8)
        if gangId ~= "" then
            return gangId
        end
    end

    if key:sub(1, 5) ~= "gang:" then
        return nil
    end

    local normalized = toLower(key:sub(6))
    if normalized == "" or not (MySQL and MySQL.query and MySQL.query.await) then
        return nil
    end

    local gangId = nil
    pcall(function()
        local rows = MySQL.query.await(
            "SELECT id FROM `gc_gangs` WHERE LOWER(label) = ? OR LOWER(freq) = ? LIMIT 1",
            { normalized, normalized }
        )
        local row = rows and rows[1] or nil
        if row and row.id then
            gangId = tostring(row.id)
        end
    end)
    return gangId
end

local function logCartelGangStorageActivity(ownerKey, src, action, item, count)
    local gangId = getGangIdForOwnerKey(ownerKey)
    if not gangId then
        return
    end

    local actorName = "Warehouse system"
    if src and tonumber(src) then
        local player = getPlayer(src)
        if player and player.PlayerData and player.PlayerData.charinfo then
            local ci = player.PlayerData.charinfo
            actorName = tostring((ci.firstname or "") .. " " .. (ci.lastname or "")):gsub("^%s+", ""):gsub("%s+$", "")
        end
        if actorName == "" then
            actorName = GetPlayerName(src) or "Player"
        end
    end

    local verb = "updated"
    if action == "store" then
        verb = "deposited"
    elseif action == "take" then
        verb = "withdrew"
    elseif action == "system_store" then
        verb = "added"
    end

    local label = getItemLabel(item)
    local entry = ("%s %s %dx %s %s the gang warehouse"):format(
        actorName,
        verb,
        math.max(1, math.floor(tonumber(count) or 1)),
        tostring(label or item or "item"),
        action == "take" and "from" or "to"
    )

    invokeGangPointExport({ "LogGangActivity" }, gangId, entry)
end

local function getOwnershipKey(src, citizenid)
    local cartelOwnerKey, cartelGangName = lookupGangOwnerKeyFromCartel(src, citizenid)
    if cartelOwnerKey and cartelOwnerKey ~= "" then
        dprint(("getOwnershipKey: src=%s cid=%s gang=cartel:%s ownerKey=%s"):format(
            tostring(src), tostring(citizenid), tostring(cartelGangName), tostring(cartelOwnerKey)
        ))
        return cartelOwnerKey, cartelGangName
    end

    local gangName = getGangName(src)
    if gangName then
        local key = resolveGangOwnerKey(gangName)
        dprint(("getOwnershipKey: src=%s cid=%s gang=%s ownerKey=%s"):format(tostring(src), tostring(citizenid), tostring(gangName), tostring(key)))
        return key, gangName
    end

    if useGangMembershipFallback() then
        local memberOwnerKey, memberGangName = lookupGangByMembership(citizenid)
        if memberOwnerKey and memberOwnerKey ~= "" then
            dprint(("getOwnershipKey: src=%s cid=%s gang=membership:%s ownerKey=%s"):format(
                tostring(src), tostring(citizenid), tostring(memberGangName), tostring(memberOwnerKey)
            ))
            return memberOwnerKey, memberGangName
        end
    end

    local fallback = tostring(citizenid or "")
    dprint(("getOwnershipKey: src=%s cid=%s gang=none ownerKey=%s"):format(tostring(src), tostring(citizenid), fallback))
    return fallback, nil
end

local function decodeJson(payload)
    if not payload or payload == "" then
        return {}
    end
    local ok, data = pcall(json.decode, payload)
    if not ok or type(data) ~= "table" then
        return {}
    end
    return data
end

local function encodeJson(payload)
    if type(payload) ~= "table" then
        payload = {}
    end
    return json.encode(payload)
end

local function normalizeWorkerUnlockCache(raw)
    local out = {}
    if type(raw) ~= "table" then
        return out
    end

    for ownerKey, byProcess in pairs(raw) do
        local owner = tostring(ownerKey or "")
        if owner ~= "" and type(byProcess) == "table" then
            local normalizedByProcess = {}
            for processType, count in pairs(byProcess) do
                local p = toLower(processType)
                local workers = math.floor(tonumber(count) or 0)
                if p ~= "" and workers > 0 then
                    if workers > WORKER_MAX_COUNT then
                        workers = WORKER_MAX_COUNT
                    end
                    normalizedByProcess[p] = workers
                end
            end
            if next(normalizedByProcess) then
                out[owner] = normalizedByProcess
            end
        end
    end

    return out
end

local function ensureWorkerUnlockCache()
    if type(WorkerUnlockCache) == "table" then
        return WorkerUnlockCache
    end

    local payload = {}
    local ok, raw = pcall(function()
        return LoadResourceFile(GetCurrentResourceName(), WORKER_UNLOCKS_FILE)
    end)
    if ok and type(raw) == "string" and raw ~= "" then
        payload = decodeJson(raw)
    end

    WorkerUnlockCache = normalizeWorkerUnlockCache(payload)
    return WorkerUnlockCache
end

local function saveWorkerUnlockCache()
    local cache = ensureWorkerUnlockCache()
    local payload = normalizeWorkerUnlockCache(cache)
    local ok, _ = pcall(function()
        SaveResourceFile(GetCurrentResourceName(), WORKER_UNLOCKS_FILE, encodeJson(payload), -1)
    end)
    return ok == true
end

local function getUnlockedWorkers(ownerKey, processType)
    local owner = tostring(ownerKey or "")
    local key = toLower(processType)
    if owner == "" or key == "" then
        return 0
    end

    local cache = ensureWorkerUnlockCache()
    local ownerMap = type(cache[owner]) == "table" and cache[owner] or nil
    if not ownerMap then
        return 0
    end

    local workers = math.floor(tonumber(ownerMap[key]) or 0)
    if workers < 0 then workers = 0 end
    if workers > WORKER_MAX_COUNT then workers = WORKER_MAX_COUNT end
    return workers
end

local function setUnlockedWorkers(ownerKey, processType, workers)
    local owner = tostring(ownerKey or "")
    local key = toLower(processType)
    local count = math.floor(tonumber(workers) or 0)
    if owner == "" or key == "" then
        return false
    end

    if count < 0 then count = 0 end
    if count > WORKER_MAX_COUNT then count = WORKER_MAX_COUNT end

    local cache = ensureWorkerUnlockCache()
    cache[owner] = type(cache[owner]) == "table" and cache[owner] or {}

    if count <= 0 then
        cache[owner][key] = nil
        if not next(cache[owner]) then
            cache[owner] = nil
        end
    else
        cache[owner][key] = count
    end

    return saveWorkerUnlockCache()
end

local function getStorageUpgradeSteps()
    local c = getConfig()
    local configured = c and c.StorageUpgradeSteps or nil
    if type(configured) == "table" and #configured > 0 then
        local out = {}
        for _, value in ipairs(configured) do
            local amount = tonumber(value) or 0
            if amount > 0 then
                out[#out + 1] = math.floor(amount)
            end
        end
        if #out > 0 then
            return out
        end
    end
    return STORAGE_UPGRADE_STEPS
end

local function getStorageBaseCapacity()
    local c = getConfig()
    return math.max(1, math.floor(tonumber(c and c.StorageBaseCapacity) or 1000))
end

local function getStorageCapacityForLevel(level)
    local lvl = math.max(0, math.floor(tonumber(level) or 0))
    local capacity = getStorageBaseCapacity()
    local steps = getStorageUpgradeSteps()
    for i = 1, math.min(lvl, #steps) do
        capacity = capacity + steps[i]
    end
    return capacity
end

local function getStorageMaxLevel()
    return #getStorageUpgradeSteps()
end

local function normalizeStorageInventory(raw)
    local out = {}
    if type(raw) ~= "table" then
        return out
    end
    for itemName, amount in pairs(raw) do
        local name = tostring(itemName or "")
        local count = math.floor(tonumber(amount) or 0)
        if name ~= "" and count > 0 then
            out[name] = count
        end
    end
    return out
end

local function getStorageUsed(inventory)
    local total = 0
    for _, amount in pairs(type(inventory) == "table" and inventory or {}) do
        total = total + math.max(0, math.floor(tonumber(amount) or 0))
    end
    return total
end

local function isBrickItem(itemName)
    local key = toLower(itemName)
    return key:find("brick", 1, true) ~= nil
end

local function resolveWeedBrickPrice(itemName)
    local key = toLower(itemName)
    if key == "weed_brick" then
        return 180
    end

    local function has(token)
        return key:find(token, 1, true) ~= nil
    end

    if has("ghost") or has("phantom") or has("spectral") or has("widow") or has("enchanted") or has("mystic") then
        return 420
    end
    if has("royal") or has("purple") or has("velvet") or has("neon") or has("arsenal") or has("military") or has("combat") then
        return 360
    end
    if has("ak47") or has("kush") or has("haze") or has("amnesiac") or has("memory") then
        return 300
    end
    if has("skunk") or has("faded") or has("lost") or has("forgotten") or has("pale") or has("mystery") then
        return 240
    end
    if has("basic") or has("cheap") or has("unknown") then
        return 180
    end
    return 260
end

local function getMissionBrickPrice(itemName)
    local key = toLower(itemName)
    local direct = tonumber(MISSION_BASE_BRICK_PRICES[key])
    if direct and direct > 0 then
        return math.floor(direct)
    end
    if key == "weedbrick" or key == "weed_brick" then
        return resolveWeedBrickPrice(key)
    end
    if key:sub(1, 11) == "weed_brick_" or key:find("weed_brick", 1, true) ~= nil or key:find("weedbrick", 1, true) ~= nil then
        return resolveWeedBrickPrice(key)
    end
    return 0
end

local function isMissionSellableBrick(itemName)
    return getMissionBrickPrice(itemName) > 0
end

local function getMissionItemWeight(itemName)
    local key = tostring(itemName or "")
    if key == "" then
        return 1
    end

    local configured = Config and Config.Items and Config.Items[key]
    if type(configured) == "table" then
        local configuredWeight = math.floor(tonumber(configured.weight) or 0)
        if configuredWeight > 0 then
            return configuredWeight
        end
    end

    if key:sub(1, 11) == "weed_brick_" and type(Config and Config.Items and Config.Items["weed_brick"]) == "table" then
        local baseWeight = math.floor(tonumber(Config.Items["weed_brick"].weight) or 0)
        if baseWeight > 0 then
            return baseWeight
        end
    end

    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[key]
    if type(shared) == "table" then
        local sharedWeight = math.floor(tonumber(shared.weight) or 0)
        if sharedWeight > 0 then
            return sharedWeight
        end
    end

    return 100
end

local function getMissionPlayerInventoryCounts(player)
    local out = {}
    if not player or not player.PlayerData then
        return out
    end

    local items = player.PlayerData.items
    for _, inv in pairs(type(items) == "table" and items or {}) do
        local itemName = tostring(inv and inv.name or "")
        local amount = math.max(0, math.floor(tonumber(inv and (inv.amount or inv.count) or 0) or 0))
        if itemName ~= "" and amount > 0 and isMissionSellableBrick(itemName) then
            out[itemName] = (out[itemName] or 0) + amount
        end
    end

    return out
end

local function getMissionPlayerInventoryRawCounts(player)
    local out = {}
    if not player or not player.PlayerData then
        return out
    end

    local items = player.PlayerData.items
    for _, inv in pairs(type(items) == "table" and items or {}) do
        local itemName = tostring(inv and inv.name or "")
        local amount = math.max(0, math.floor(tonumber(inv and (inv.amount or inv.count) or 0) or 0))
        if itemName ~= "" and amount > 0 then
            out[itemName] = (out[itemName] or 0) + amount
        end
    end

    return out
end

local function getMissionItemSlots(player, itemName)
    local target = tostring(itemName or "")
    local out = {}
    local items = player and player.PlayerData and player.PlayerData.items or nil
    if type(items) ~= "table" or target == "" then
        return out
    end

    for slotKey, entry in pairs(items) do
        if type(entry) == "table" and tostring(entry.name or "") == target then
            local amount = math.max(0, math.floor(tonumber(entry.amount or entry.count) or 0))
            local slot = tonumber(entry.slot) or tonumber(slotKey) or 0
            if amount > 0 and slot > 0 then
                out[#out + 1] = {
                    slot = slot,
                    amount = amount
                }
            end
        end
    end

    table.sort(out, function(a, b)
        return (tonumber(a.slot) or 0) < (tonumber(b.slot) or 0)
    end)
    return out
end

local function removeMissionItemAcrossSlots(player, itemName, amount, src)
    local target = tostring(itemName or "")
    local need = math.max(0, math.floor(tonumber(amount) or 0))
    if not player or target == "" or need < 1 then
        return false
    end

    local slots = getMissionItemSlots(player, target)
    local remaining = need
    local removedTotal = 0

    for _, row in ipairs(slots) do
        if remaining <= 0 then
            break
        end
        local slot = tonumber(row.slot) or 0
        local available = math.max(0, math.floor(tonumber(row.amount) or 0))
        if slot > 0 and available > 0 then
            local take = math.min(available, remaining)
            local ok = player.Functions.RemoveItem(target, take, slot)
            if not ok then
                if removedTotal > 0 then
                    player.Functions.AddItem(target, removedTotal)
                    if QBCore.Shared.Items[target] then
                        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[target], "add", removedTotal)
                    end
                end
                return false
            end

            removedTotal = removedTotal + take
            remaining = remaining - take
            if QBCore.Shared.Items[target] then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[target], "remove", take)
            end
        end
    end

    if remaining > 0 then
        if removedTotal > 0 then
            player.Functions.AddItem(target, removedTotal)
            if QBCore.Shared.Items[target] then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[target], "add", removedTotal)
            end
        end
        return false
    end

    return true
end

local function getStorageUpgradePrice(nextLevel)
    local c = getConfig()
    local idx = math.max(1, math.floor(tonumber(nextLevel) or 1))
    if type(c and c.StorageUpgradePrices) == "table" then
        local configured = tonumber(c.StorageUpgradePrices[idx])
        if configured and configured >= 0 then
            return math.floor(configured)
        end
    end
    return math.max(0, math.floor(tonumber(c and c.LegalUpgradePrice) or 1500000))
end

local function getMissionConfig()
    local c = getConfig()
    local mission = c and c.DrugMission or {}
    local spawn = mission.PlaneSpawn or vector4(-966.0246, -2996.8157, 13.9451, 65.4686)
    local destination = mission.Destination or vector4(4509.3916, -4510.7915, 4.0928, 153.9797)
    return {
        enabled = mission.Enabled ~= false,
        requiredCops = math.max(0, math.floor(tonumber(mission.RequiredCops) or 2)),
        alertChance = math.max(0, math.min(100, math.floor(tonumber(mission.AlertChance) or 50))),
        loadLimit = math.max(1, math.floor(tonumber(mission.LoadLimit) or 600)),
        unloadDurationMs = math.max(1000, math.floor(tonumber(mission.UnloadDurationMs) or 300000)),
        planeModel = mission.PlaneModel or `cuban800`,
        planeSpawn = spawn,
        destination = destination,
        destinationRadius = math.max(50.0, tonumber(mission.DestinationRadius) or 250.0)
    }
end

local function normalizeOwnedMap(map)
    local out = {}
    if type(map) ~= "table" then
        return out
    end
    for k, v in pairs(map) do
        if v then
            out[tostring(k)] = true
        end
    end
    return out
end

local function parseOwnsShell(value)
    local valueType = type(value)
    if valueType == "boolean" then
        return value == true
    end
    if valueType == "number" then
        return tonumber(value) ~= nil and tonumber(value) ~= 0
    end
    if valueType == "string" then
        local trimmed = value:match("^%s*(.-)%s*$") or value
        local lower = toLower(trimmed)
        if lower == "true" or lower == "t" or lower == "yes" or lower == "y" then
            return true
        end
        local n = tonumber(trimmed)
        return n ~= nil and n ~= 0
    end
    return false
end

local function pickBestOwnershipRow(rows)
    if type(rows) ~= "table" or #rows == 0 then
        return nil, 0
    end

    local best = nil
    local bestScore = -1
    for _, row in ipairs(rows) do
        local score = 0
        if parseOwnsShell(row and row.owns_shell) then
            score = score + 100
        end

        local legalLen = #(tostring(row and row.legal_businesses or ""))
        local illegalLen = #(tostring(row and row.illegal_businesses or ""))
        score = score + legalLen + illegalLen

        if score > bestScore then
            bestScore = score
            best = row
        end
    end

    return best, #rows
end

local function splitCsv(raw)
    local out = {}
    local value = tostring(raw or "")
    if value == "" then
        return out
    end
    for token in value:gmatch("[^,%s]+") do
        out[#out + 1] = token
    end
    return out
end

local function normalizeLegacyOwned(rawValue, businessList)
    local result = {}
    local raw = tostring(rawValue or "")
    if raw == "" then
        return result
    end

    local decoded = nil
    local trimmed = raw:match("^%s*(.-)%s*$") or raw
    if trimmed:sub(1, 1) == "{" or trimmed:sub(1, 1) == "[" then
        local ok, parsed = pcall(json.decode, trimmed)
        if ok and type(parsed) == "table" then
            decoded = parsed
        end
    end

    local function markToken(token)
        local t = toLower(token)
        if t == "" then return end
        for _, business in ipairs(businessList or {}) do
            local bid = tostring(business and business.id or "")
            local ptype = toLower(business and business.processType or "")
            if bid ~= "" and (toLower(bid) == t or ptype == t) then
                result[bid] = true
                return
            end
        end
    end

    if decoded then
        if #decoded > 0 then
            for _, entry in ipairs(decoded) do
                markToken(entry)
            end
        else
            for k, v in pairs(decoded) do
                if v then
                    markToken(k)
                end
            end
        end
        return result
    end

    for _, token in ipairs(splitCsv(raw)) do
        markToken(token)
    end

    return result
end

local function getShellBucket(citizenid)
    local c = getConfig()
    local base = tonumber(c and c.BucketBase) or 9600

    local hash = 0
    local id = tostring(citizenid or "")
    for i = 1, #id do
        hash = (hash * 33 + string.byte(id, i)) % 3000
    end

    local bucket = base + hash
    local types = Config and Config.ProcessInteriorTesting and Config.ProcessInteriorTesting.Types or nil
    if type(types) == "table" then
        local isolateOffset = tonumber(c and c.ShellBucketIsolationOffset) or 30000
        if isolateOffset < 1 then
            isolateOffset = 30000
        end

        local attempts = 0
        local collides = true
        while collides and attempts < 6 do
            collides = false
            for _, processCfg in pairs(types) do
                local processBucket = tonumber(processCfg and processCfg.bucket)
                if processBucket and math.floor(processBucket) == bucket then
                    bucket = bucket + isolateOffset
                    collides = true
                    break
                end
            end
            attempts = attempts + 1
        end
    end

    return bucket
end

local function getPrivateProcessBucket(ownerKey, processType)
    local c = getConfig()
    local base = tonumber(c and c.PrivateProcessBucketBase) or 15000
    local payload = ("%s:%s"):format(tostring(ownerKey or ""), toLower(processType))

    local hash = 0
    for i = 1, #payload do
        hash = (hash * 33 + string.byte(payload, i)) % 30000
    end
    return base + hash
end

local function ensureTable()
    if not (MySQL and MySQL.query and MySQL.query.await) then
        return false
    end

    local ok = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `citizenid` VARCHAR(64) NOT NULL,
                `owns_shell` TINYINT(1) NOT NULL DEFAULT 0,
                `legal_businesses` LONGTEXT NULL,
                `illegal_businesses` LONGTEXT NULL,
                PRIMARY KEY (`citizenid`)
            )
        ]]):format(TABLE_NAME))
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `owner_key` VARCHAR(64) NOT NULL,
                `storage_level` INT NOT NULL DEFAULT 0,
                `inventory_json` LONGTEXT NULL,
                PRIMARY KEY (`owner_key`)
            )
        ]]):format(STORAGE_TABLE_NAME))
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `id` INT NOT NULL AUTO_INCREMENT,
                `owner_key` VARCHAR(64) NOT NULL,
                `actor_citizenid` VARCHAR(64) NULL,
                `actor_name` VARCHAR(128) NULL,
                `action` VARCHAR(16) NOT NULL,
                `item` VARCHAR(64) NOT NULL,
                `count` INT NOT NULL DEFAULT 0,
                `note` TEXT NULL,
                `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (`id`),
                INDEX `idx_owner_created` (`owner_key`, `created_at`)
            )
        ]]):format(STORAGE_LOG_TABLE_NAME))
    end)

    return ok
end

local function addStorageAudit(ownerKey, src, action, item, count, note)
    ownerKey = tostring(ownerKey or "")
    action = tostring(action or "")
    item = tostring(item or ""):lower()
    count = math.max(0, math.floor(tonumber(count) or 0))
    if ownerKey == "" or action == "" or item == "" or count < 1 then
        return false
    end

    if DatabaseReady ~= true then
        if not (MySQL and MySQL.query and MySQL.query.await) then
            return false
        end
        DatabaseReady = ensureTable() == true
        if DatabaseReady ~= true then
            return false
        end
    end

    local actorCid = nil
    local actorName = nil
    if src and tonumber(src) then
        actorCid = getCitizenId(src)
        local player = getPlayer(src)
        if player and player.PlayerData and player.PlayerData.charinfo then
            local ci = player.PlayerData.charinfo
            actorName = tostring((ci.firstname or "") .. " " .. (ci.lastname or "")):gsub("^%s+", ""):gsub("%s+$", "")
        end
        if not actorName or actorName == "" then
            actorName = GetPlayerName(src)
        end
    end

    pcall(function()
        MySQL.insert.await(
            ("INSERT INTO `%s` (owner_key, actor_citizenid, actor_name, action, item, count, note) VALUES (?, ?, ?, ?, ?, ?, ?)"):format(STORAGE_LOG_TABLE_NAME),
            { ownerKey, actorCid, actorName, action, item, count, note }
        )
    end)

    logCartelGangStorageActivity(ownerKey, src, action, item, count)

    return true
end

local function fetchStorageAudit(ownerKey, limit)
    ownerKey = tostring(ownerKey or "")
    limit = math.max(1, math.min(200, math.floor(tonumber(limit) or 50)))
    if ownerKey == "" then
        return {}
    end

    if DatabaseReady ~= true then
        if not (MySQL and MySQL.query and MySQL.query.await) then
            return {}
        end
        DatabaseReady = ensureTable() == true
        if DatabaseReady ~= true then
            return {}
        end
    end

    local rows = {}
    pcall(function()
        rows = MySQL.query.await(
            ("SELECT actor_name, actor_citizenid, action, item, count, note, created_at FROM `%s` WHERE owner_key = ? ORDER BY id DESC LIMIT ?"):format(STORAGE_LOG_TABLE_NAME),
            { ownerKey, limit }
        ) or {}
    end)
    return rows or {}
end

local function hasDatabase()
    return MySQL and MySQL.query and MySQL.query.await
end

local function isDatabaseReady()
    return DatabaseReady == true and hasDatabase()
end

local function initializeDatabase()
    if DatabaseReady then
        return true
    end
    if not hasDatabase() then
        return false
    end

    local ok = ensureTable()
    DatabaseReady = ok == true
    return DatabaseReady
end

local function buildDefaultStorage()
    return {
        level = 0,
        inventory = {}
    }
end

local function loadStorage(ownerKey, forceRefresh)
    ownerKey = tostring(ownerKey or "")
    if ownerKey == "" then
        return buildDefaultStorage()
    end

    if not isDatabaseReady() and not initializeDatabase() then
        return buildDefaultStorage()
    end

    local cached = StorageCache[ownerKey]
    if cached and forceRefresh ~= true then
        return cached
    end

    local row = nil
    pcall(function()
        local rows = MySQL.query.await(("SELECT * FROM `%s` WHERE owner_key = ? LIMIT 1"):format(STORAGE_TABLE_NAME), { ownerKey })
        row = rows and rows[1] or nil
    end)

    local payload = buildDefaultStorage()
    if row then
        payload.level = math.max(0, math.floor(tonumber(row.storage_level) or 0))
        payload.inventory = normalizeStorageInventory(decodeJson(row.inventory_json))
    end

    local maxLevel = getStorageMaxLevel()
    if payload.level > maxLevel then
        payload.level = maxLevel
    end

    StorageCache[ownerKey] = payload
    return payload
end

local function saveStorage(ownerKey)
    ownerKey = tostring(ownerKey or "")
    local payload = StorageCache[ownerKey]
    if ownerKey == "" or type(payload) ~= "table" then
        return false
    end
    if not isDatabaseReady() and not initializeDatabase() then
        return false
    end

    local ok = pcall(function()
        local level = math.max(0, math.floor(tonumber(payload.level) or 0))
        local maxLevel = getStorageMaxLevel()
        if level > maxLevel then
            level = maxLevel
            payload.level = level
        end
        payload.inventory = normalizeStorageInventory(payload.inventory)

        MySQL.query.await(
            ("UPDATE `%s` SET storage_level = ?, inventory_json = ? WHERE owner_key = ?"):format(STORAGE_TABLE_NAME),
            { level, encodeJson(payload.inventory), ownerKey }
        )

        MySQL.query.await(([[
            INSERT INTO `%s` (owner_key, storage_level, inventory_json)
            SELECT ?, ?, ?
            WHERE NOT EXISTS (
                SELECT 1 FROM `%s` WHERE owner_key = ?
            )
        ]]):format(STORAGE_TABLE_NAME, STORAGE_TABLE_NAME), {
            ownerKey,
            level,
            encodeJson(payload.inventory),
            ownerKey
        })
    end)
    return ok == true
end

local function getStorageSnapshot(ownerKey, forceRefresh)
    local storage = loadStorage(ownerKey, forceRefresh == true)
    local level = math.max(0, math.floor(tonumber(storage.level) or 0))
    local capacity = getStorageCapacityForLevel(level)
    local used = getStorageUsed(storage.inventory)
    local maxLevel = getStorageMaxLevel()
    local nextLevel = level + 1
    local nextIncrease = 0
    local steps = getStorageUpgradeSteps()
    if nextLevel <= #steps then
        nextIncrease = steps[nextLevel]
    end
    return {
        level = level,
        maxLevel = maxLevel,
        capacity = capacity,
        used = used,
        free = math.max(0, capacity - used),
        canUpgrade = nextLevel <= maxLevel,
        nextLevel = nextLevel <= maxLevel and nextLevel or nil,
        nextIncrease = nextIncrease,
        nextPrice = nextLevel <= maxLevel and getStorageUpgradePrice(nextLevel) or nil,
        inventory = storage.inventory
    }
end

local function getZoneByProcessType(processType)
    local key = toLower(processType)
    for _, zone in ipairs((Config and Config.ProcessingZones) or {}) do
        if toLower(zone and zone.processType) == key then
            return zone
        end
    end
    return nil
end

local function storageHasReq(inv, reqs)
    for _, req in ipairs(reqs or {}) do
        local have = math.floor(tonumber(inv[req.item]) or 0)
        if have < (tonumber(req.count) or 1) then
            return false, req.item, req.count
        end
    end
    return true
end

local function storageConsumeReq(inv, reqs)
    for _, req in ipairs(reqs or {}) do
        local item = tostring(req.item)
        local count = math.max(1, math.floor(tonumber(req.count) or 1))
        inv[item] = math.max(0, math.floor(tonumber(inv[item]) or 0) - count)
        if inv[item] <= 0 then
            inv[item] = nil
        end
    end
end

local function storageAddItem(inv, item, count)
    local name = tostring(item or "")
    if name == "" then
        return
    end
    local amount = math.max(1, math.floor(tonumber(count) or 1))
    inv[name] = math.max(0, math.floor(tonumber(inv[name]) or 0)) + amount
end

local function loadLegacyOwnership(citizenid)
    if not hasDatabase() then
        return nil
    end

    local c = getConfig()
    local legalBusinesses = c and c.LegalBusinesses or {}
    local illegalBusinesses = c and c.IllegalBusinesses or {}

    local payload = nil

    local legacyOk = pcall(function()
        local rows = MySQL.query.await(("SELECT upgrades_legal, upgrades_illegal FROM `%s` WHERE citizenid = ? LIMIT 1"):format(LEGACY_TABLE_NAME), { citizenid })
        local row = rows and rows[1] or nil
        if row then
            payload = {
                ownsShell = true,
                legal = normalizeLegacyOwned(row.upgrades_legal, legalBusinesses),
                illegal = normalizeLegacyOwned(row.upgrades_illegal, illegalBusinesses)
            }
        end
    end)

    if payload then
        return payload
    end

    local warehouseOk = pcall(function()
        local rows = MySQL.query.await(("SELECT warehouse_id FROM `%s` WHERE owner_citizenid = ? LIMIT 1"):format(LEGACY_WAREHOUSE_TABLE), { citizenid })
        local row = rows and rows[1] or nil
        if row then
            payload = {
                ownsShell = true,
                legal = {},
                illegal = {}
            }
        end
    end)

    if not legacyOk and not warehouseOk then
        return nil
    end

    return payload
end

local function adoptOwnershipFromLicense(src, ownerKey)
    if not hasDatabase() then
        return nil
    end

    if not allowLicenseOwnershipAdoption() then
        dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s disabled_by_config=true"):format(tostring(src), tostring(ownerKey)))
        return nil
    end

    local license = getLicense(src)
    if not license or license == "" then
        return nil
    end

    local payload = nil

    pcall(function()
        local rows = MySQL.query.await(([[
            SELECT h.owns_shell, h.legal_businesses, h.illegal_businesses
            FROM `%s` h
            INNER JOIN `players` p ON p.citizenid = h.citizenid
            WHERE p.license = ? AND h.owns_shell = 1
            ORDER BY p.id DESC
            LIMIT 1
        ]]):format(TABLE_NAME), { license })
        local row = rows and rows[1] or nil
        if row then
            payload = {
                ownsShell = parseOwnsShell(row.owns_shell),
                legal = normalizeOwnedMap(decodeJson(row.legal_businesses)),
                illegal = normalizeOwnedMap(decodeJson(row.illegal_businesses))
            }
        end
    end)

    if payload and payload.ownsShell then
        ShellCache[ownerKey] = payload
        if saveOwnership(ownerKey) then
            dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s source=hh_private_shells adopted=true"):format(tostring(src), ownerKey))
            return payload
        end
        dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s source=hh_private_shells save_failed=true"):format(tostring(src), ownerKey))
        ShellCache[ownerKey] = nil
    end

    pcall(function()
        local rows = MySQL.query.await(([[
            SELECT l.upgrades_legal, l.upgrades_illegal
            FROM `%s` l
            INNER JOIN `players` p ON p.citizenid = l.citizenid
            WHERE p.license = ?
            ORDER BY l.updated_at DESC, l.id DESC
            LIMIT 1
        ]]):format(LEGACY_TABLE_NAME), { license })
        local row = rows and rows[1] or nil
        if row then
            local c = getConfig()
            payload = {
                ownsShell = true,
                legal = normalizeLegacyOwned(row.upgrades_legal, c and c.LegalBusinesses or {}),
                illegal = normalizeLegacyOwned(row.upgrades_illegal, c and c.IllegalBusinesses or {})
            }
        end
    end)

    if payload and payload.ownsShell then
        ShellCache[ownerKey] = payload
        if saveOwnership(ownerKey) then
            dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s source=legacy adopted=true"):format(tostring(src), ownerKey))
            return payload
        end
        dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s source=legacy save_failed=true"):format(tostring(src), ownerKey))
        ShellCache[ownerKey] = nil
    end

    dprint(("adoptOwnershipFromLicense: src=%s ownerKey=%s adopted=false"):format(tostring(src), ownerKey))
    return nil
end

local function cloneOwnedMap(map)
    local out = {}
    for k, v in pairs(type(map) == "table" and map or {}) do
        if v then
            out[tostring(k)] = true
        end
    end
    return out
end

local function migratePersonalOwnershipToKey(src, citizenid, ownerKey)
    if tostring(ownerKey or "") == "" or tostring(citizenid or "") == "" then
        return nil
    end
    if tostring(ownerKey) == tostring(citizenid) then
        return nil
    end

    local personal = loadOwnership(citizenid, true)
    if personal and personal.ownsShell then
        local migrated = {
            ownsShell = true,
            legal = cloneOwnedMap(personal.legal),
            illegal = cloneOwnedMap(personal.illegal)
        }
        ShellCache[ownerKey] = migrated
        if saveOwnership(ownerKey) then
            return migrated
        end
        ShellCache[ownerKey] = nil
    end

    local adopted = adoptOwnershipFromLicense(src, ownerKey)
    if adopted and adopted.ownsShell then
        return adopted
    end

    return nil
end

loadOwnership = function(ownerKey, forceRefresh)
    ownerKey = tostring(ownerKey or "")
    if ownerKey == "" then
        return {
            ownsShell = false,
            legal = {},
            illegal = {}
        }
    end

    if not isDatabaseReady() and not initializeDatabase() then
        return {
            ownsShell = false,
            legal = {},
            illegal = {}
        }
    end

    local cached = ShellCache[ownerKey]
    if cached and forceRefresh ~= true then
        dprint(("loadOwnership: ownerKey=%s source=cache owns=%s"):format(ownerKey, tostring(cached.ownsShell)))
        return cached
    end

    local isGangKey = ownerKey:sub(1, 5) == "gang:" or ownerKey:sub(1, 7) == "gangid:"
    local row = nil
    local rowCount = 0
    local ok = pcall(function()
        local rows = MySQL.query.await(("SELECT * FROM `%s` WHERE citizenid = ?"):format(TABLE_NAME), { ownerKey }) or {}
        row, rowCount = pickBestOwnershipRow(rows)
    end)
    if not ok then
        row = nil
        rowCount = 0
    end

    local payload = {
        ownsShell = row and parseOwnsShell(row.owns_shell) or false,
        legal = row and normalizeOwnedMap(decodeJson(row.legal_businesses)) or {},
        illegal = row and normalizeOwnedMap(decodeJson(row.illegal_businesses)) or {}
    }

    if not row and not isGangKey then
        local legacyPayload = loadLegacyOwnership(ownerKey)
        if legacyPayload then
            payload = legacyPayload
        end
    end

    ShellCache[ownerKey] = payload
    if not row and payload.ownsShell then
        saveOwnership(ownerKey)
    end
    dprint(("loadOwnership: ownerKey=%s queryOk=%s row=%s owns=%s legal=%d illegal=%d"):format(
        ownerKey,
        tostring(ok),
        tostring(row ~= nil),
        tostring(payload.ownsShell),
        type(payload.legal) == "table" and (function() local n=0 for _ in pairs(payload.legal) do n=n+1 end return n end)() or 0,
        type(payload.illegal) == "table" and (function() local n=0 for _ in pairs(payload.illegal) do n=n+1 end return n end)() or 0
    ))
    dprint(("loadOwnership: ownerKey=%s rowCount=%s selectedOwnsRaw=%s selectedOwnsParsed=%s"):format(
        ownerKey,
        tostring(rowCount),
        tostring(row and row.owns_shell or "nil"),
        tostring(row and parseOwnsShell(row.owns_shell) or false)
    ))
    return payload
end

saveOwnership = function(ownerKey)
    ownerKey = tostring(ownerKey or "")
    local payload = ShellCache[ownerKey]
    if ownerKey == "" or not payload then
        return false
    end
    if not isDatabaseReady() and not initializeDatabase() then
        return false
    end

    local ok = pcall(function()
        local ownsValue = payload.ownsShell and 1 or 0
        local legalValue = encodeJson(payload.legal)
        local illegalValue = encodeJson(payload.illegal)

        -- Update all matching rows first (handles duplicate-row tables safely).
        MySQL.query.await(
            ("UPDATE `%s` SET owns_shell = ?, legal_businesses = ?, illegal_businesses = ? WHERE citizenid = ?"):format(TABLE_NAME),
            { ownsValue, legalValue, illegalValue, ownerKey }
        )

        -- Insert only if row does not exist.
        MySQL.query.await(([[
            INSERT INTO `%s` (citizenid, owns_shell, legal_businesses, illegal_businesses)
            SELECT ?, ?, ?, ?
            WHERE NOT EXISTS (
                SELECT 1 FROM `%s` WHERE citizenid = ?
            )
        ]]):format(TABLE_NAME, TABLE_NAME), {
            ownerKey,
            ownsValue,
            legalValue,
            illegalValue,
            ownerKey
        })
    end)

    dprint(("saveOwnership: ownerKey=%s ok=%s owns=%s"):format(ownerKey, tostring(ok), tostring(payload.ownsShell)))
    return ok == true
end

local function findEntryById(entries, entryId)
    if type(entries) ~= "table" or #entries == 0 then
        return nil
    end
    local wanted = tostring(entryId or "")
    if wanted ~= "" then
        for _, entry in ipairs(entries) do
            if tostring(entry and entry.id or "") == wanted then
                return entry
            end
        end
    end
    return entries[1]
end

local function findBusinessById(list, businessId)
    local wanted = tostring(businessId or "")
    if wanted == "" or type(list) ~= "table" then
        return nil
    end
    for _, business in ipairs(list) do
        if tostring(business and business.id or "") == wanted then
            return business
        end
    end
    return nil
end

local function collectBusinessProcessSet(business, expandByBucket)
    local processSet = {}

    local function addProcess(value)
        local key = toLower(value)
        if key ~= "" then
            processSet[key] = true
        end
    end

    if type(business) ~= "table" then
        return processSet
    end

    addProcess(business.processType)
    if type(business.processTypes) == "table" then
        for _, value in ipairs(business.processTypes) do
            addProcess(value)
        end
    end

    if expandByBucket == true then
        local typesCfg = Config and Config.ProcessInteriorTesting and Config.ProcessInteriorTesting.Types or nil
        local primaryKey = toLower(business.processType)
        local primaryCfg = typesCfg and typesCfg[primaryKey] or nil
        local bucket = primaryCfg and tonumber(primaryCfg.bucket) or nil
        if bucket and typesCfg then
            for processKey, processCfg in pairs(typesCfg) do
                if tonumber(processCfg and processCfg.bucket) == bucket then
                    addProcess(processKey)
                end
            end
        end
    end

    return processSet
end

local function ownsBusinessByProcess(ownedMap, list, processType, expandByBucket)
    local key = toLower(processType)
    if key == "" then
        return false
    end

    for _, business in ipairs(list or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and ownedMap[businessId] then
            local processSet = collectBusinessProcessSet(business, expandByBucket)
            if processSet[key] then
                return true
            end
        end
    end

    return false
end

local function isPlayerInOwnedShell(src, ownerKey)
    local state = ActiveShellBySource[src]
    if not state then
        dprint(("isPlayerInOwnedShell: src=%s ownerKey=%s state=nil"):format(tostring(src), tostring(ownerKey)))
        return false, nil
    end
    local activeOwnerKey = tostring(state.ownerKey or state.citizenid or "")
    if activeOwnerKey ~= tostring(ownerKey or "") then
        dprint(("isPlayerInOwnedShell: src=%s ownerKey=%s activeOwnerKey=%s mismatch=true"):format(tostring(src), tostring(ownerKey), activeOwnerKey))
        return false, nil
    end

    local playerBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    local expectedBucket = tonumber(state.bucket) or -1
    if playerBucket ~= expectedBucket then
        dprint(("isPlayerInOwnedShell: src=%s ownerKey=%s bucket=%s expected=%s mismatch=true"):format(tostring(src), tostring(ownerKey), tostring(playerBucket), tostring(expectedBucket)))
        return false, nil
    end

    return true, state
end

local function getOwnerKeyFromShellState(src)
    local state = ActiveShellBySource[tonumber(src)]
    if not state then
        return nil, nil
    end
    local ownerKey = tostring(state.ownerKey or state.citizenid or "")
    if ownerKey == "" then
        return nil, nil
    end
    return ownerKey, state
end

local function countOnlineCops()
    local count = 0
    local cops = {}
    local players = QBCore.Functions.GetPlayers() or {}
    for _, playerId in ipairs(players) do
        local p = getPlayer(playerId)
        local job = p and p.PlayerData and p.PlayerData.job or nil
        local name = toLower(job and job.name or "")
        local jtype = toLower(job and job.type or "")
        local onDuty = (job and job.onduty) ~= false
        local isCop = (jtype == "leo")
            or name == "police"
            or name == "sheriff"
            or name == "state"
            or name == "bcso"
        if isCop and onDuty then
            count = count + 1
            cops[#cops + 1] = tonumber(playerId)
        end
    end
    return count, cops
end

local function notifyCops(message)
    local _, cops = countOnlineCops()
    for _, copId in ipairs(cops) do
        TriggerClientEvent('QBCore:Notify', copId, message, "error")
        TriggerClientEvent('hh_shells:client:policeDrugMissionAlert', copId, message)
    end
end

local function clearDrugMission(ownerKey, reason)
    ownerKey = tostring(ownerKey or "")
    if ownerKey == "" then
        return
    end

    local mission = ActiveDrugMissionByOwner[ownerKey]
    ActiveDrugMissionByOwner[ownerKey] = nil
    if mission and mission.ownerSrc then
        ActiveDrugMissionBySource[tonumber(mission.ownerSrc)] = nil
        if reason and reason ~= "" then
            TriggerClientEvent('QBCore:Notify', tonumber(mission.ownerSrc), reason, "error")
        end
    end
    TriggerClientEvent('hh_shells:client:clearGlobalMissionZone', -1, ownerKey)
end

-- =====================================================
-- PRIVATE SHELL BUZZER (GUEST ENTRY REQUESTS)
-- =====================================================
local function cleanupExpiredBuzzRequests()
    local now = os.time()
    for requestId, req in pairs(BuzzRequestById) do
        local createdAt = tonumber(req and req.createdAt) or 0
        if createdAt <= 0 or (now - createdAt) > 120 then
            BuzzRequestById[requestId] = nil
        end
    end
end

local function collectActiveBuzzTargets()
    local targetsByOwnerKey = {}
    for activeSrc, state in pairs(ActiveShellBySource) do
        local ownerKey = tostring(state and state.ownerKey or "")
        if ownerKey ~= "" and isGangOwnerKey(ownerKey) then
            local entry = targetsByOwnerKey[ownerKey]
            if not entry then
                entry = {
                    ownerKey = ownerKey,
                    gangLabel = getPlayerGangLabel(tonumber(activeSrc) or 0),
                    insideCount = 0
                }
                if entry.gangLabel == "" or entry.gangLabel == "No Gang" then
                    entry.gangLabel = getGangLabelForOwnerKey(ownerKey) or ownerKey
                end
                targetsByOwnerKey[ownerKey] = entry
            end
            entry.insideCount = (tonumber(entry.insideCount) or 0) + 1
        end
    end

    local out = {}
    for _, entry in pairs(targetsByOwnerKey) do
        out[#out + 1] = entry
    end
    table.sort(out, function(a, b)
        return tostring(a.gangLabel or "") < tostring(b.gangLabel or "")
    end)
    return out
end

local function getOnlineGangMembersForOwnerKey(ownerKey)
    local normalized = getGangNormalizedForOwnerKey(ownerKey)
    if normalized == "" then
        return {}
    end

    local players = QBCore.Functions.GetPlayers() or {}
    local out = {}
    for _, playerId in ipairs(players) do
        local pid = tonumber(playerId)
        if pid then
            local g = getGangName(pid)
            if g and toLower(g) == normalized then
                out[#out + 1] = pid
            end
        end
    end
    return out
end

local function getActiveShellSourcesForOwnerKey(ownerKey)
    local key = tostring(ownerKey or "")
    if key == "" then
        return {}
    end
    local out = {}
    for activeSrc, state in pairs(ActiveShellBySource) do
        if tostring(state and state.ownerKey or "") == key then
            local sid = tonumber(activeSrc)
            if sid then
                out[#out + 1] = sid
            end
        end
    end
    return out
end

local function sendBuzzRequest(src, entryId, targetOwnerKey)
    cleanupExpiredBuzzRequests()

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local now = os.time()
    local last = tonumber(LastBuzzBySource[src]) or 0
    if last > 0 and (now - last) < 3 then
        TriggerClientEvent('QBCore:Notify', src, "Please wait before buzzing again.", "error")
        return
    end
    LastBuzzBySource[src] = now

    local entry = findEntryById(c.EntryPoints, entryId)
    local entryLabel = entry and entry.label or "Private Warehouse"

    local visitorName = getPlayerFullName(src)
    local visitorGang = getPlayerGangLabel(src)

    local targetKey = tostring(targetOwnerKey or "")
    if targetKey == "" or not isGangOwnerKey(targetKey) then
        TriggerClientEvent('QBCore:Notify', src, "Invalid gang target.", "error")
        return
    end

    -- Prefer notifying members who are actually inside the target warehouse instance.
    -- Fallback to online gang members (label-based) for "call them to come answer" behavior.
    local recipients = getActiveShellSourcesForOwnerKey(targetKey)
    if #recipients == 0 then
        recipients = getOnlineGangMembersForOwnerKey(targetKey)
    end
    if #recipients == 0 then
        TriggerClientEvent('QBCore:Notify', src, "No one is inside to answer right now.", "error")
        return
    end

    BuzzRequestSeq = BuzzRequestSeq + 1
    local requestId = BuzzRequestSeq
    BuzzRequestById[requestId] = {
        requestId = requestId,
        createdAt = now,
        entryId = tostring(entryId or ""),
        entryLabel = tostring(entryLabel or "Private Warehouse"),
        targetOwnerKey = targetKey,
        visitorSrc = tonumber(src) or 0,
        visitorName = visitorName,
        visitorGang = visitorGang
    }

    local payload = {
        requestId = requestId,
        entryId = tostring(entryId or ""),
        entryLabel = tostring(entryLabel or "Private Warehouse"),
        visitorName = visitorName,
        visitorGang = visitorGang
    }

    for _, targetSrc in ipairs(recipients) do
        TriggerClientEvent('hh_shells:client:incomingBuzz', targetSrc, payload)
    end

    dprint(("buzz: src=%s targetOwnerKey=%s entryId=%s recipients=%d visitor=%s gang=%s"):format(
        tostring(src), tostring(targetKey), tostring(entryId), #recipients, tostring(visitorName), tostring(visitorGang)
    ))
    TriggerClientEvent('QBCore:Notify', src, "Buzz sent.", "success")
end

QBCore.Functions.CreateCallback('hh_shells:server:getState', function(src, cb)
    if not isEnabled() then
        cb(nil)
        return
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        cb(nil)
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    dprint(("getState: src=%s cid=%s ownerKey=%s"):format(tostring(src), tostring(citizenid), tostring(ownerKey)))
    local data = loadOwnership(ownerKey, true)
    if not data.ownsShell then
        local migrated = migratePersonalOwnershipToKey(src, citizenid, ownerKey)
        if migrated then
            data = migrated
        end
    end
    if not data.ownsShell then
        local adopted = adoptOwnershipFromLicense(src, ownerKey)
        if adopted then
            data = adopted
        end
    end
    local storage = getStorageSnapshot(ownerKey, true)
    cb({
        ownsShell = data.ownsShell == true,
        legalOwned = data.legal,
        illegalOwned = data.illegal,
        storage = storage
    })
end)

local function syncGangWarehouseBlipsForOwnerKey(ownerKey, reason, targetSrc)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local payload = {
        reason = tostring(reason or "sync"),
        ownerKey = tostring(ownerKey or ""),
        ownsShell = true,
        entries = c.EntryPoints or {}
    }

    if targetSrc then
        TriggerClientEvent('hh_shells:client:syncGangWarehouseBlips', targetSrc, payload)
        return
    end

    -- Broadcast to any online players whose ownership key resolves to this gang ownerKey.
    local players = QBCore.Functions.GetPlayers() or {}
    for _, pid in ipairs(players) do
        local srcId = tonumber(pid)
        if srcId then
            local cid = getCitizenId(srcId)
            if cid then
                local okOwnerKey = tostring(getOwnershipKey(srcId, cid) or "")
                if okOwnerKey ~= "" and okOwnerKey == tostring(ownerKey or "") then
                    TriggerClientEvent('hh_shells:client:syncGangWarehouseBlips', srcId, payload)
                end
            end
        end
    end
end

RegisterNetEvent('hh_shells:server:requestGangWarehouseBlips', function(reason)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end

    if not isDatabaseReady() and not initializeDatabase() then
        TriggerClientEvent('hh_shells:client:syncGangWarehouseBlips', src, { reason = tostring(reason or "db_not_ready"), ownsShell = false })
        return
    end

    local ownerKey = tostring(getOwnershipKey(src, citizenid) or "")
    if ownerKey == "" or not isGangOwnerKey(ownerKey) then
        TriggerClientEvent('hh_shells:client:syncGangWarehouseBlips', src, { reason = tostring(reason or "no_gang"), ownerKey = ownerKey, ownsShell = false })
        return
    end

    local data = loadOwnership(ownerKey, true)
    if not (data and data.ownsShell == true) then
        TriggerClientEvent('hh_shells:client:syncGangWarehouseBlips', src, { reason = tostring(reason or "not_owned"), ownerKey = ownerKey, ownsShell = false })
        return
    end

    syncGangWarehouseBlipsForOwnerKey(ownerKey, tostring(reason or "requested"), src)
end)

QBCore.Functions.CreateCallback('hh_shells:server:canSeeWarehouseBlip', function(src, cb)
    if not isEnabled() then
        cb(false)
        return
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        cb(false)
        return
    end

    local ownerKey = tostring(getOwnershipKey(src, citizenid) or "")
    local isGangOwnerKey = ownerKey:sub(1, 5) == "gang:" or ownerKey:sub(1, 7) == "gangid:"
    if not isGangOwnerKey then
        cb(false)
        return
    end

    local data = loadOwnership(ownerKey, true)
    cb(data and data.ownsShell == true)
end)

QBCore.Functions.CreateCallback('hh_shells:server:getBuzzTargets', function(src, cb, entryId)
    if not isEnabled() then
        cb({})
        return
    end
    local _ = entryId -- reserved (door-specific tenant lists can be implemented later if needed)
    cb(collectActiveBuzzTargets())
end)

RegisterNetEvent('hh_shells:server:buzzEntry', function(entryId, targetOwnerKey)
    local src = source
    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end
    sendBuzzRequest(src, entryId, targetOwnerKey)
end)

RegisterNetEvent('hh_shells:server:buzzGangByName', function(entryId, gangName)
    local src = source
    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end

    local wanted = tostring(gangName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if wanted == "" then
        TriggerClientEvent('QBCore:Notify', src, "Enter a gang name to buzz.", "error")
        return
    end

    local ownerKey = resolveGangOwnerKey(wanted)
    if not ownerKey then
        TriggerClientEvent('QBCore:Notify', src, "Unknown gang.", "error")
        return
    end

    sendBuzzRequest(src, entryId, ownerKey)
end)

RegisterNetEvent('hh_shells:server:acceptBuzz', function(requestId)
    local src = source
    cleanupExpiredBuzzRequests()

    local id = tonumber(requestId)
    if not id then
        return
    end
    local req = BuzzRequestById[id]
    if not req then
        TriggerClientEvent('QBCore:Notify', src, "This buzz request is no longer valid.", "error")
        return
    end

    local acceptState = ActiveShellBySource[src]
    if not acceptState or tostring(acceptState.ownerKey or "") ~= tostring(req.targetOwnerKey or "") then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your gang warehouse to allow entry.", "error")
        return
    end

    local playerBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    local expectedBucket = tonumber(acceptState.bucket) or -1
    if playerBucket ~= expectedBucket then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your gang warehouse to allow entry.", "error")
        return
    end

    local visitorSrc = tonumber(req.visitorSrc) or 0
    local visitorPlayer = visitorSrc > 0 and getPlayer(visitorSrc) or nil
    local visitorCid = visitorSrc > 0 and getCitizenId(visitorSrc) or nil
    if not visitorPlayer or not visitorCid then
        BuzzRequestById[id] = nil
        TriggerClientEvent('QBCore:Notify', src, "Visitor is no longer online.", "error")
        return
    end

    local c = getConfig()
    local bucket = tonumber(acceptState.bucket) or 0
    if bucket <= 0 then
        TriggerClientEvent('QBCore:Notify', src, "Invalid shell bucket.", "error")
        return
    end

    SetPlayerRoutingBucket(visitorSrc, bucket)
    syncProcessBucketStateForSource(visitorSrc, bucket)
    ActiveShellBySource[visitorSrc] = {
        ownerKey = tostring(req.targetOwnerKey or ""),
        citizenid = visitorCid,
        bucket = bucket,
        entryId = tostring(req.entryId or ""),
        guest = true
    }

    TriggerClientEvent('hh_shells:client:teleportToShell', visitorSrc, {
        entryId = tostring(req.entryId or ""),
        entryLabel = tostring(req.entryLabel or "Private Warehouse"),
        bucket = bucket,
        shellIpl = c and c.ShellIpl or nil,
        shellSpawn = c and c.ShellSpawn or nil,
        shellExit = c and c.ShellExit or nil,
        managementPoint = c and c.ManagementPoint or nil,
        illegalPortal = c and c.IllegalPortal or nil,
        legalOwned = {},
        illegalOwned = {},
        storage = nil,
        isGuest = true
    })

    BuzzRequestById[id] = nil
    TriggerClientEvent('QBCore:Notify', src, "Entry granted.", "success")
    TriggerClientEvent('QBCore:Notify', visitorSrc, "You were allowed into the warehouse.", "success")
end)

RegisterNetEvent('hh_shells:server:useEntry', function(entryId)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end
    local ownerKey, ownerGang = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        return
    end
    dprint(("useEntry:start src=%s cid=%s gang=%s ownerKey=%s entryId=%s"):format(
        tostring(src), tostring(citizenid), tostring(ownerGang), tostring(ownerKey), tostring(entryId)
    ))

    if not isDatabaseReady() and not initializeDatabase() then
        TriggerClientEvent('QBCore:Notify', src, "Private shell database is not ready yet. Try again in a few seconds.", "error")
        return
    end

    local entry = findEntryById(c.EntryPoints, entryId)
    if not entry or not entry.coords then
        return
    end

    local data = loadOwnership(ownerKey, true)
    if not data.ownsShell then
        local migrated = migratePersonalOwnershipToKey(src, citizenid, ownerKey)
        if migrated then
            data = migrated
        end
    end
    if not data.ownsShell then
        local adopted = adoptOwnershipFromLicense(src, ownerKey)
        if adopted then
            data = adopted
        end
    end
    dprint(("useEntry:ownership src=%s ownerKey=%s owns=%s"):format(tostring(src), tostring(ownerKey), tostring(data.ownsShell)))
    local purchasedNow = false
    if not data.ownsShell then
        if not hasHomeOwnershipTalent(src) then
            TriggerClientEvent('QBCore:Notify', src, "You need the Home Ownership talent before purchasing a private shell.", "error")
            return
        end

        local moneyType = tostring(c.MoneyType or "bank")
        local shellPrice = tonumber(c.ShellPrice) or 10000000
        if shellPrice > 0 then
            local paid = player.Functions.RemoveMoney(moneyType, shellPrice, "hh-private-shell-purchase")
            if not paid then
                TriggerClientEvent('QBCore:Notify', src, "Not enough money to buy this shell.", "error")
                return
            end
        end

        data.ownsShell = true
        local saved = saveOwnership(ownerKey)
        if not saved then
            data.ownsShell = false
            player.Functions.AddMoney(moneyType, shellPrice, "hh-private-shell-purchase-refund")
            TriggerClientEvent('QBCore:Notify', src, "Purchase failed to save. You were refunded.", "error")
            return
        end
        purchasedNow = true
        if ownerGang then
            TriggerClientEvent('QBCore:Notify', src, ("Private shell purchased for gang: %s"):format(ownerGang), "success")
        else
            TriggerClientEvent('QBCore:Notify', src, "Private shell purchased.", "success")
        end
    end

    if isGangOwnerKey(ownerKey) and data.ownsShell == true then
        if purchasedNow then
            -- After purchase, broadcast to online gang members so the blip appears without relogging.
            syncGangWarehouseBlipsForOwnerKey(ownerKey, "purchase", nil)
        else
            -- On normal entry, just sync the caller.
            syncGangWarehouseBlipsForOwnerKey(ownerKey, "enter", src)
        end
    end

    local bucket = getShellBucket(ownerKey)
    SetPlayerRoutingBucket(src, bucket)
    syncProcessBucketStateForSource(src, bucket)
    ActiveShellBySource[src] = {
        ownerKey = ownerKey,
        citizenid = citizenid,
        bucket = bucket,
        entryId = tostring(entry.id or "")
    }
    dprint(("useEntry:entered src=%s ownerKey=%s bucket=%s"):format(tostring(src), tostring(ownerKey), tostring(bucket)))

    TriggerClientEvent('hh_shells:client:teleportToShell', src, {
        entryId = tostring(entry.id or ""),
        entryLabel = tostring(entry.label or "Private Warehouse"),
        bucket = tonumber(bucket) or 0,
        shellIpl = c.ShellIpl,
        shellSpawn = c.ShellSpawn,
        shellExit = c.ShellExit,
        managementPoint = c.ManagementPoint,
        illegalPortal = c.IllegalPortal,
        legalOwned = data.legal,
        illegalOwned = data.illegal,
        storage = getStorageSnapshot(ownerKey, true)
    })
end)

-- HH v2: restart-safe evacuation for private shell interiors.
local function getShellExteriorReturnCoords(src)
    local c = getConfig()
    if not c or type(c.EntryPoints) ~= "table" or #c.EntryPoints == 0 then
        return nil
    end

    local state = ActiveShellBySource[tonumber(src)]
    local entry = findEntryById(c.EntryPoints, state and state.entryId or nil)
    if not entry then
        entry = c.EntryPoints[1]
    end
    return entry and entry.coords or nil
end

local function parseShellCoords(raw)
    local valueType = type(raw)
    if valueType ~= "table" and valueType ~= "vector3" and valueType ~= "vector4" then
        return nil
    end

    local x = tonumber(raw.x or raw[1])
    local y = tonumber(raw.y or raw[2])
    local z = tonumber(raw.z or raw[3])
    if not x or not y or not z then
        return nil
    end
    return { x = x, y = y, z = z }
end

local function isSourceNearPrivateShellInterior(src, radius)
    local c = getConfig()
    if not c then
        return false
    end

    local ped = GetPlayerPed(src)
    if not ped or ped <= 0 then
        return false
    end

    local playerCoords = GetEntityCoords(ped)
    local maxDistance = tonumber(radius) or 45.0
    local maxDistanceSq = maxDistance * maxDistance
    local points = {
        c.ShellSpawn,
        c.ShellExit,
        c.ManagementPoint,
        c.IllegalPortal,
        c.StorageCoords
    }

    for _, raw in ipairs(points) do
        local point = parseShellCoords(raw)
        if point then
            local dx = tonumber(playerCoords.x) - point.x
            local dy = tonumber(playerCoords.y) - point.y
            local dz = tonumber(playerCoords.z) - point.z
            if ((dx * dx) + (dy * dy) + (dz * dz)) <= maxDistanceSq then
                return true
            end
        end
    end

    return false
end

local function evacuatePrivateShellPlayer(src, reason)
    src = tonumber(src)
    if not src then
        return false
    end

    local coords = getShellExteriorReturnCoords(src)
    if not coords then
        return false
    end

    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketStateForSource(src, 0)
    ActiveShellBySource[src] = nil
    IllegalReturnBySource[src] = nil
    TriggerClientEvent('hh_shells:client:forceEvacuate', src, coords, reason or "Interior restarted. You were returned outside.")
    return true
end

exports('ClearInteriorStateForRestart', function(src)
    src = tonumber(src)
    if not src then
        return false
    end

    ActiveShellBySource[src] = nil
    IllegalReturnBySource[src] = nil
    return true
end)

RegisterNetEvent('hh_shells:server:recoverIfInsideInterior', function()
    local src = source
    if not isSourceNearPrivateShellInterior(src, 50.0) then
        return
    end

    if evacuatePrivateShellPlayer(src, "You were found inside a restarted private interior and returned outside.") then
        print(("^3[Hallowed Hills Shells]^7 Recovery evacuation completed for src=%s"):format(tostring(src)))
    end
end)

RegisterNetEvent('hh_shells:server:leaveShell', function()
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local state = ActiveShellBySource[src]
    local fallbackEntry = findEntryById(c.EntryPoints, state and state.entryId or nil)
    local entryCoords = fallbackEntry and fallbackEntry.coords or nil

    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketStateForSource(src, 0)
    ActiveShellBySource[src] = nil
    IllegalReturnBySource[src] = nil
    TriggerClientEvent('hh_shells:client:teleportToEntry', src, entryCoords)
end)

RegisterNetEvent('hh_shells:server:purchaseBusiness', function(kind, businessId)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end
    local ownerKey = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        return
    end
    dprint(("purchaseBusiness:start src=%s cid=%s ownerKey=%s kind=%s businessId=%s"):format(
        tostring(src), tostring(citizenid), tostring(ownerKey), tostring(kind), tostring(businessId)
    ))

    if not isDatabaseReady() and not initializeDatabase() then
        TriggerClientEvent('QBCore:Notify', src, "Private shell database is not ready yet. Try again in a few seconds.", "error")
        return
    end

    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local data = loadOwnership(ownerKey, true)
    if not data.ownsShell then
        local migrated = migratePersonalOwnershipToKey(src, citizenid, ownerKey)
        if migrated then
            data = migrated
        end
    end
    if not data.ownsShell then
        local adopted = adoptOwnershipFromLicense(src, ownerKey)
        if adopted then
            data = adopted
        end
    end
    if not data.ownsShell then
        dprint(("purchaseBusiness:denied src=%s ownerKey=%s reason=not_owner"):format(tostring(src), tostring(ownerKey)))
        TriggerClientEvent('QBCore:Notify', src, "You do not own this shell.", "error")
        return
    end

    local isIllegalBusiness = toLower(kind) == "illegal"
    local businessList = isIllegalBusiness and c.IllegalBusinesses or c.LegalBusinesses
    local business = findBusinessById(businessList, businessId)
    if not business then
        return
    end

    local ownedMap = isIllegalBusiness and data.illegal or data.legal
    local businessKey = tostring(business.id or "")
    if businessKey == "" then
        return
    end

    if ownedMap[businessKey] then
        dprint(("purchaseBusiness:denied src=%s ownerKey=%s business=%s reason=already_owned"):format(tostring(src), tostring(ownerKey), businessKey))
        TriggerClientEvent('QBCore:Notify', src, "You already own this business.", "error")
        return
    end

    local upgradePrice = tonumber(isIllegalBusiness and c.IllegalUpgradePrice or c.LegalUpgradePrice) or 1500000
    local moneyType = tostring(c.MoneyType or "bank")
    local pointCfg = getGangPointGatingConfig()
    local pointCost = isIllegalBusiness and pointCfg.illegalProcessorPoints or pointCfg.legalProcessorPoints
    local pointsSpent = 0

    if pointCost > 0 and shouldGateUpgradeWithGangPoints(ownerKey) then
        dprint(("purchaseBusiness:point_gate src=%s ownerKey=%s business=%s cost=%s"):format(
            tostring(src), tostring(ownerKey), tostring(businessKey), tostring(pointCost)
        ))
        local canAfford, reason = canAffordGangUpgradePoints(src, ownerKey, pointCost)
        if not canAfford then
            TriggerClientEvent('QBCore:Notify', src, tostring(reason or ("Need %d gang points for this upgrade."):format(pointCost)), "error")
            return
        end

        local spent, spendErr = spendGangUpgradePoints(src, ownerKey, pointCost, ("shell_business:%s"):format(businessKey))
        if not spent then
            TriggerClientEvent('QBCore:Notify', src, tostring(spendErr or "Failed to spend gang points for this upgrade."), "error")
            return
        end
        pointsSpent = pointCost
    end

    local paid = player.Functions.RemoveMoney(moneyType, upgradePrice, ("hh-private-shell-business-%s"):format(businessKey))
    if not paid then
        if pointsSpent > 0 then
            refundGangUpgradePoints(src, ownerKey, pointsSpent, ("shell_business_refund:%s"):format(businessKey))
        end
        dprint(("purchaseBusiness:denied src=%s ownerKey=%s business=%s reason=insufficient_funds"):format(tostring(src), tostring(ownerKey), businessKey))
        TriggerClientEvent('QBCore:Notify', src, "Not enough money.", "error")
        return
    end

    ownedMap[businessKey] = true
    local saved = saveOwnership(ownerKey)
    if not saved then
        ownedMap[businessKey] = nil
        player.Functions.AddMoney(moneyType, upgradePrice, ("hh-private-shell-business-%s-refund"):format(businessKey))
        if pointsSpent > 0 then
            refundGangUpgradePoints(src, ownerKey, pointsSpent, ("shell_business_refund:%s"):format(businessKey))
        end
        TriggerClientEvent('QBCore:Notify', src, "Purchase failed to save. You were refunded.", "error")
        return
    end

    dprint(("purchaseBusiness:success src=%s ownerKey=%s business=%s"):format(tostring(src), tostring(ownerKey), businessKey))
    TriggerClientEvent('hh_shells:client:refreshOwnedBusinesses', src, data.legal, data.illegal, getStorageSnapshot(ownerKey, true))
    if pointsSpent > 0 then
        TriggerClientEvent('QBCore:Notify', src, ("Purchased %s (-%d gang point%s)"):format(
            tostring(business.label or businessKey), pointsSpent, pointsSpent == 1 and "" or "s"
        ), "success")
    else
        TriggerClientEvent('QBCore:Notify', src, ("Purchased %s"):format(tostring(business.label or businessKey)), "success")
    end
end)

QBCore.Functions.CreateCallback('hh_shells:server:canUseIllegalProcess', function(src, cb, processType)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        cb(false)
        return
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        cb(false)
        return
    end
    local ownerKey = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        cb(false)
        return
    end

    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        cb(false)
        return
    end

    local data = loadOwnership(ownerKey, true)
    local allowed = ownsBusinessByProcess(data.illegal, c.IllegalBusinesses or {}, processType, false)
    cb(allowed == true)
end)

RegisterNetEvent('hh_shells:server:markIllegalReturn', function(processType)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end
    local ownerKey = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        return
    end

    local inShell, shellState = isPlayerInOwnedShell(src, ownerKey)
    if not inShell or not shellState then
        IllegalReturnBySource[src] = nil
        return
    end

    local data = loadOwnership(ownerKey, true)
    local allowed = ownsBusinessByProcess(data.illegal, c.IllegalBusinesses or {}, processType, false)
    if not allowed then
        IllegalReturnBySource[src] = nil
        return
    end

    IllegalReturnBySource[src] = {
        processType = toLower(processType),
        coords = c.IllegalPortal,
        bucket = tonumber(shellState.bucket) or 0
    }
end)

exports('ConsumeIllegalShellReturn', function(src, processType)
    src = tonumber(src)
    if not src then
        return nil
    end

    local payload = IllegalReturnBySource[src]
    if not payload then
        return nil
    end

    local requiredProcess = toLower(processType)
    local payloadProcess = toLower(payload.processType)
    if requiredProcess ~= "" and payloadProcess ~= "" and payloadProcess ~= requiredProcess then
        dprint(("ConsumeIllegalShellReturn: src=%s process_mismatch payload=%s required=%s using_payload=true"):format(
            tostring(src), tostring(payloadProcess), tostring(requiredProcess)
        ))
    end

    IllegalReturnBySource[src] = nil
    return payload
end)

exports('GetActiveShellIllegalReturn', function(src)
    src = tonumber(src)
    if not src then
        return nil
    end

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return nil
    end

    local state = ActiveShellBySource[src]
    if not state then
        return nil
    end

    return {
        coords = c.IllegalPortal,
        bucket = tonumber(state.bucket) or 0
    }
end)

exports('CanUseShellBusinessProcessing', function(src, processType)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return false
    end

    src = tonumber(src)
    if not src then
        return false
    end

    local state = ActiveShellBySource[src]
    if not state then
        return false
    end

    local playerBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    local expectedBucket = tonumber(state.bucket) or -1
    if playerBucket ~= expectedBucket then
        return false
    end

    local ownerKey = tostring(state.ownerKey or state.citizenid or "")
    local data = loadOwnership(ownerKey, true)
    return ownsBusinessByProcess(data.legal, c.LegalBusinesses or {}, processType, true)
end)

exports('GetPrivateProcessBucket', function(src, processType)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return nil
    end

    src = tonumber(src)
    if not src then
        return nil
    end

    local state = ActiveShellBySource[src]
    if not state then
        return nil
    end

    local currentBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    local shellBucket = tonumber(state.bucket) or -1
    if currentBucket ~= shellBucket then
        return nil
    end

    local ownerKey = tostring(state.ownerKey or state.citizenid or "")
    if ownerKey == "" then
        return nil
    end

    local key = toLower(processType)
    if key == "" then
        return nil
    end

    local data = loadOwnership(ownerKey, true)
    local legalAllowed = ownsBusinessByProcess(data.legal, c.LegalBusinesses or {}, key, true)
    local illegalAllowed = ownsBusinessByProcess(data.illegal, c.IllegalBusinesses or {}, key, true)
    if not (legalAllowed or illegalAllowed) then
        return nil
    end

    return getPrivateProcessBucket(ownerKey, key)
end)

exports('CanUsePrivateProcessInstance', function(src, processType)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return false
    end

    src = tonumber(src)
    if not src then
        return false
    end

    local state = ActiveShellBySource[src]
    if not state then
        return false
    end

    local ownerKey = tostring(state.ownerKey or state.citizenid or "")
    if ownerKey == "" then
        return false
    end

    local key = toLower(processType)
    if key == "" then
        return false
    end

    local expectedBucket = getPrivateProcessBucket(ownerKey, key)
    local currentBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    if currentBucket ~= expectedBucket then
        return false
    end

    local data = loadOwnership(ownerKey, true)
    local legalAllowed = ownsBusinessByProcess(data.legal, c.LegalBusinesses or {}, key, true)
    local illegalAllowed = ownsBusinessByProcess(data.illegal, c.IllegalBusinesses or {}, key, true)
    return legalAllowed or illegalAllowed
end)

exports('StorePrivateProcessedOutput', function(src, processType, itemName, amount, info)
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return false, "disabled"
    end

    src = tonumber(src)
    local key = toLower(processType)
    local item = tostring(itemName or "")
    local count = math.max(0, math.floor(tonumber(amount) or 0))
    if not src or key == "" or item == "" or count < 1 then
        return false, "invalid"
    end

    local state = ActiveShellBySource[src]
    if not state then
        return false, "no_shell_state"
    end

    local ownerKey = tostring(state.ownerKey or state.citizenid or "")
    if ownerKey == "" then
        return false, "no_owner"
    end

    local currentBucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    local expectedBucket = getPrivateProcessBucket(ownerKey, key)
    if currentBucket ~= expectedBucket then
        return false, "not_private_process_bucket"
    end

    local ownership = loadOwnership(ownerKey, true)
    local illegalAllowed = ownsBusinessByProcess(ownership.illegal, c.IllegalBusinesses or {}, key, true)
    if not illegalAllowed then
        return false, "not_illegal_process"
    end

    local storage = loadStorage(ownerKey, true)
    local capacity = getStorageCapacityForLevel(storage.level)
    local used = getStorageUsed(storage.inventory)
    if used + count > capacity then
        TriggerClientEvent('QBCore:Notify', src, ("Warehouse storage full (%d/%d). Upgrade storage at management."):format(used, capacity), "error")
        return false, "storage_full"
    end

    storage.inventory[item] = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0)) + count
    StorageCache[ownerKey] = storage
    if not saveStorage(ownerKey) then
        storage.inventory[item] = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0)) - count
        if storage.inventory[item] <= 0 then
            storage.inventory[item] = nil
        end
        StorageCache[ownerKey] = storage
        return false, "save_failed"
    end

    local fresh = getStorageSnapshot(ownerKey, true)
    TriggerClientEvent('hh_shells:client:refreshWarehouseState', src, fresh)
    TriggerClientEvent('QBCore:Notify', src, ("Stored %dx %s in warehouse (%d/%d)"):format(count, getItemLabel(item), fresh.used, fresh.capacity), "success")
    addStorageAudit(ownerKey, nil, "system_store", item, count, ("process:%s"):format(key))
    return true, "stored"
end)

QBCore.Functions.CreateCallback('hh_shells:server:getWarehouseState', function(src, cb)
    if not isEnabled() then
        cb(nil)
        return
    end
    local citizenid = getCitizenId(src)
    if not citizenid then
        cb(nil)
        return
    end
    local ownerKey = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        cb(nil)
        return
    end
    cb(getStorageSnapshot(ownerKey, true))
end)

RegisterNetEvent('hh_shells:server:storeToWarehouse', function(itemName, amount)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local item = tostring(itemName or ""):lower()
    local count = math.max(1, math.floor(tonumber(amount) or 0))
    if item == "" or count < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Invalid storage input.", "error")
        return
    end

    if not (QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item]) then
        TriggerClientEvent('QBCore:Notify', src, ("Unknown item: %s"):format(item), "error")
        return
    end

    local invItem = player.Functions.GetItemByName(item)
    local have = math.floor(tonumber(invItem and (invItem.amount or invItem.count) or 0) or 0)
    if have < count then
        TriggerClientEvent('QBCore:Notify', src, ("You need %dx %s"):format(count, getItemLabel(item)), "error")
        return
    end

    local storage = loadStorage(ownerKey, true)
    local capacity = getStorageCapacityForLevel(storage.level)
    local used = getStorageUsed(storage.inventory)
    if used + count > capacity then
        TriggerClientEvent('QBCore:Notify', src, ("Warehouse full (%d/%d)."):format(used, capacity), "error")
        return
    end

    local removed = player.Functions.RemoveItem(item, count)
    if not removed then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to remove %s from inventory."):format(getItemLabel(item)), "error")
        return
    end
    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "remove", count)
    end

    storage.inventory[item] = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0)) + count
    StorageCache[ownerKey] = storage
    if not saveStorage(ownerKey) then
        storage.inventory[item] = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0)) - count
        if storage.inventory[item] <= 0 then
            storage.inventory[item] = nil
        end
        StorageCache[ownerKey] = storage
        player.Functions.AddItem(item, count)
        if QBCore.Shared.Items[item] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "add", count)
        end
        TriggerClientEvent('QBCore:Notify', src, "Failed to save warehouse state. Item was returned.", "error")
        return
    end

    local fresh = getStorageSnapshot(ownerKey, true)
    TriggerClientEvent('hh_shells:client:refreshWarehouseState', src, fresh)
    TriggerClientEvent('QBCore:Notify', src, ("Stored %dx %s in warehouse (%d/%d)"):format(count, getItemLabel(item), fresh.used, fresh.capacity), "success")
    addStorageAudit(ownerKey, src, "store", item, count, "player_store")
end)

RegisterNetEvent('hh_shells:server:takeFromWarehouse', function(itemName, amount)
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local item = tostring(itemName or ""):lower()
    local count = math.max(1, math.floor(tonumber(amount) or 0))
    if item == "" or count < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Invalid storage input.", "error")
        return
    end

    if not (QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item]) then
        TriggerClientEvent('QBCore:Notify', src, ("Unknown item: %s"):format(item), "error")
        return
    end

    local storage = loadStorage(ownerKey, true)
    local have = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0))
    if have < count then
        TriggerClientEvent('QBCore:Notify', src, ("Warehouse only has %dx %s"):format(have, getItemLabel(item)), "error")
        return
    end

    storage.inventory[item] = have - count
    if storage.inventory[item] <= 0 then
        storage.inventory[item] = nil
    end
    StorageCache[ownerKey] = storage
    if not saveStorage(ownerKey) then
        storage.inventory[item] = have
        StorageCache[ownerKey] = storage
        TriggerClientEvent('QBCore:Notify', src, "Failed to save warehouse state.", "error")
        return
    end

    local added = player.Functions.AddItem(item, count)
    if not added then
        storage.inventory[item] = math.max(0, math.floor(tonumber(storage.inventory[item]) or 0)) + count
        StorageCache[ownerKey] = storage
        saveStorage(ownerKey)
        TriggerClientEvent('QBCore:Notify', src, ("Not enough inventory space for %s"):format(getItemLabel(item)), "error")
        return
    end

    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "add", count)
    end

    local fresh = getStorageSnapshot(ownerKey, true)
    TriggerClientEvent('hh_shells:client:refreshWarehouseState', src, fresh)
    TriggerClientEvent('QBCore:Notify', src, ("Withdrew %dx %s from warehouse (%d/%d)"):format(count, getItemLabel(item), fresh.used, fresh.capacity), "success")
    addStorageAudit(ownerKey, src, "take", item, count, "player_take")
end)

exports('GetPrivateShellWarehouseForSrc', function(src, opts)
    if not isEnabled() then
        return nil
    end

    src = tonumber(src)
    if not src then
        return nil
    end

    local citizenid = getCitizenId(src)
    if not citizenid then
        return nil
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    if not ownerKey or ownerKey == "" then
        return nil
    end

    local limit = 50
    if type(opts) == "table" and opts.limit ~= nil then
        limit = tonumber(opts.limit) or limit
    end

    return {
        ownerKey = ownerKey,
        storage = getStorageSnapshot(ownerKey, true),
        logs = fetchStorageAudit(ownerKey, limit)
    }
end)

RegisterNetEvent('hh_shells:server:upgradeWarehouseStorage', function()
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local data = loadOwnership(ownerKey, true)
    if not data.ownsShell then
        TriggerClientEvent('QBCore:Notify', src, "You do not own this shell.", "error")
        return
    end

    local storage = loadStorage(ownerKey, true)
    local maxLevel = getStorageMaxLevel()
    local currentLevel = math.max(0, math.floor(tonumber(storage.level) or 0))
    if currentLevel >= maxLevel then
        TriggerClientEvent('QBCore:Notify', src, "Warehouse storage is already maxed.", "primary")
        return
    end

    local nextLevel = currentLevel + 1
    local price = getStorageUpgradePrice(nextLevel)
    local moneyType = tostring(c.MoneyType or "bank")
    if price > 0 then
        local paid = player.Functions.RemoveMoney(moneyType, price, ("hh-shell-storage-upgrade-%d"):format(nextLevel))
        if not paid then
            TriggerClientEvent('QBCore:Notify', src, "Not enough money.", "error")
            return
        end
    end

    storage.level = nextLevel
    StorageCache[ownerKey] = storage
    if not saveStorage(ownerKey) then
        if price > 0 then
            player.Functions.AddMoney(moneyType, price, ("hh-shell-storage-upgrade-refund-%d"):format(nextLevel))
        end
        TriggerClientEvent('QBCore:Notify', src, "Failed to save storage upgrade. You were refunded.", "error")
        return
    end

    local snap = getStorageSnapshot(ownerKey, true)
    TriggerClientEvent('hh_shells:client:refreshWarehouseState', src, snap)
    TriggerClientEvent('QBCore:Notify', src, ("Warehouse storage upgraded to level %d (%d capacity)"):format(snap.level, snap.capacity), "success")
end)

local function getMethOutputForLevel(level)
    if level < 10 then return math.random(10, 15) end
    if level < 20 then return math.random(12, 16) end
    if level < 30 then return math.random(13, 17) end
    if level < 40 then return math.random(14, 18) end
    if level < 50 then return math.random(16, 19) end
    if level < 60 then return math.random(17, 20) end
    return math.random(19, 22)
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

local function getPrivateWeedGrowYield()
    local c = getConfig() or {}
    local weedCfg = ((c.DrugSettings or {}).Weed) or {}
    local yieldCfg = weedCfg.PlantYieldModel or {}
    local maxBricks = math.max(1, math.floor(tonumber(weedCfg.PrivateMaxBrickYield) or PRIVATE_WEED_MAX_BRICKS))
    local brickInputOz = math.max(1, math.floor(tonumber(weedCfg.BrickInputCount) or 16))
    local maxPrivateOunces = brickInputOz * maxBricks

    local ounceMin = math.max(1, math.floor(tonumber(yieldCfg.OunceMin) or 16))
    local ounceMax = math.max(1, math.floor(tonumber(yieldCfg.OunceMax) or 48))
    if ounceMin > ounceMax then
        ounceMin, ounceMax = ounceMax, ounceMin
    end

    local gramsPerOunce = tonumber(yieldCfg.GramsPerOunce) or 28.3495
    if gramsPerOunce <= 0 then gramsPerOunce = 28.3495 end

    local gramsPerRawUnit = tonumber(yieldCfg.GramsPerRawUnit) or 2.0
    if gramsPerRawUnit <= 0 then gramsPerRawUnit = 2.0 end

    local pool = ((c.DrugItems or {}).WeedMixPool) or ((c.DrugItems or {}).ProcessedWeedStrains) or ((c.DrugItems or {}).WeedStrains) or {}
    local strain = (#pool > 0) and tostring(pool[math.random(#pool)]) or "weed_ogkush"
    local quality = math.random(PRIVATE_WEED_QUALITY_MIN, PRIVATE_WEED_QUALITY_MAX)

    local rolledOunces = math.random(ounceMin, ounceMax)
    local strainCfg = type(yieldCfg.StrainMultipliers) == "table" and yieldCfg.StrainMultipliers[tostring(strain):lower()] or nil
    local strainMultMin = tonumber(strainCfg and (strainCfg.min or strainCfg[1])) or 1.0
    local strainMultMax = tonumber(strainCfg and (strainCfg.max or strainCfg[2])) or strainMultMin
    local strainMultiplier = randomFloat(strainMultMin, strainMultMax)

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
    if finalOunces > maxPrivateOunces then
        finalOunces = maxPrivateOunces
    end

    local amount = math.max(1, math.floor(((finalOunces * gramsPerOunce) / gramsPerRawUnit) + 0.5))
    return amount, finalOunces, strain, quality, maxBricks
end

local function resolvePrivateWeedBrickItem(strain)
    local key = toLower(strain)
    if key:sub(1, 5) == "weed_" then
        key = key:sub(6)
    end
    key = key:gsub("[^%w_]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")
    if key == "" then
        return "weed_brick"
    end

    local namedItem = ("weed_brick_%s"):format(key)
    if QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[namedItem] then
        return namedItem
    end
    return "weed_brick"
end

RegisterNetEvent('hh_shells:server:startWeedGrow', function()
    local src = source
    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    local own = loadOwnership(ownerKey, true)
    local allowed = ownsBusinessByProcess(own.illegal, (c and c.IllegalBusinesses) or {}, "marijuana", true)
    if not allowed then
        TriggerClientEvent('QBCore:Notify', src, "You do not own a weed business.", "error")
        return
    end

    if ActiveWeedGrowByOwner[ownerKey] then
        TriggerClientEvent('QBCore:Notify', src, "Weed grow already running.", "error")
        return
    end

    local weedCfg = ((c.DrugSettings or {}).Weed) or {}
    local growthMs = math.max(1000, math.floor(tonumber(weedCfg.PlantGrowthTimeMs) or 600000))
    local growthSeconds = math.max(1, math.floor((growthMs + 999) / 1000))
    local growthMinutes = math.max(1, math.floor((growthMs / 60000) + 0.5))

    ActiveWeedGrowByOwner[ownerKey] = {
        ownerSrc = src,
        endsAt = os.time() + growthSeconds
    }
    TriggerClientEvent('QBCore:Notify', src, ("Weed grow started (%d minutes)."):format(growthMinutes), "success")

    SetTimeout(growthMs, function()
        local job = ActiveWeedGrowByOwner[ownerKey]
        if not job then
            return
        end
        ActiveWeedGrowByOwner[ownerKey] = nil

        local amount, ounces, strain, quality, maxBricks = getPrivateWeedGrowYield()
        local player = getPlayer(job.ownerSrc)
        if player then
            local unitOz = (tonumber(ounces) or 0) / math.max(1, math.floor(tonumber(amount) or 1))
            unitOz = math.floor((unitOz * 100) + 0.5) / 100
            local itemInfo = {
                grown = true,
                strain = strain,
                quality = quality,
                hh_private_shell = true,
                ounces = ounces,
                unit_oz = unitOz,
                weight_per_ounce = tonumber((((Config or {}).DrugSettings or {}).Weed or {}).RawCannabisWeightPerOunce) or 5000,
                source = "private_weed_grow"
            }
            player.Functions.AddItem("cannabis0", amount, false, itemInfo)
            if QBCore.Shared.Items["cannabis0"] then
                TriggerClientEvent("inventory:client:ItemBox", job.ownerSrc, QBCore.Shared.Items["cannabis0"], "add", amount)
            end
            TriggerClientEvent('QBCore:Notify', job.ownerSrc, ("Weed grow finished: %.1foz %s (+%d cannabis0, max %d bricks)"):format(
                ounces,
                strain,
                amount,
                math.max(1, math.floor(tonumber(maxBricks) or PRIVATE_WEED_MAX_BRICKS))
            ), "success")
            return
        end

        local storage = loadStorage(ownerKey, true)
        storageAddItem(storage.inventory, "cannabis0", amount)
        StorageCache[ownerKey] = storage
        saveStorage(ownerKey)
    end)
end)

local function resolveWorkerRequirements(processKey, zone, inventory)
    if processKey == "marijuana" then
        local c = getConfig() or {}
        local weedCfg = ((c.DrugSettings or {}).Weed) or {}
        local seedCount = math.max(1, math.floor(tonumber(weedCfg.SeedsPerCycle) or 1))
        local reqs = {
            { item = "weed_seeds", count = seedCount }
        }
        local fertilizerCount = math.max(0, math.floor(tonumber(weedCfg.FertilizerPerCycle) or 0))
        if fertilizerCount > 0 then
            reqs[#reqs + 1] = { item = "fertilizer", count = fertilizerCount }
        end
        return reqs
    end

    if processKey == "meth" then
        local reqs = {
            { item = "acetone", count = math.random(2, 5) },
            { item = "phosphoric_acid", count = math.random(2, 5) },
            { item = "sudafed", count = math.random(2, 5) }
        }
        return reqs
    end

    local reqs = {}
    for _, entry in ipairs(zone.requiredIngredients or {}) do
        local itemName = entry.item or entry[1]
        local count = math.max(1, math.floor(tonumber(entry.count or entry[2] or 1) or 1))
        if not itemName and type(entry.anyOf) == "table" and #entry.anyOf > 0 then
            for _, opt in ipairs(entry.anyOf) do
                local have = math.floor(tonumber(inventory[tostring(opt)]) or 0)
                if have >= count then
                    itemName = tostring(opt)
                    break
                end
            end
            if not itemName then
                itemName = tostring(entry.anyOf[1])
            end
        end
        if itemName then
            reqs[#reqs + 1] = { item = tostring(itemName), count = count }
        end
    end
    return reqs
end

local function resolveWorkerOutput(processKey, zone, ownerSrc)
    local outputItem = tostring(zone.resultItem or "")
    local outputAmount = math.max(1, math.floor(tonumber(zone.resultAmount) or 1))
    local outputContext = nil
    if processKey == "marijuana" then
        local rawUnits, ounces, strain, quality, maxBricks = getPrivateWeedGrowYield()
        local c = getConfig() or {}
        local weedCfg = ((c.DrugSettings or {}).Weed) or {}
        local brickInputOz = math.max(1, math.floor(tonumber(weedCfg.BrickInputCount) or 16))
        local brickCount = math.floor((tonumber(ounces) or 0) / brickInputOz)
        if brickCount < 1 then
            brickCount = 1
        end
        if brickCount > maxBricks then
            brickCount = maxBricks
        end
        outputItem = resolvePrivateWeedBrickItem(strain)
        outputAmount = brickCount
        outputContext = {
            ounces = tonumber(ounces) or 0,
            strain = tostring(strain or "weed_ogkush"),
            quality = tonumber(quality) or PRIVATE_WEED_QUALITY_MIN,
            maxBricks = math.max(1, math.floor(tonumber(maxBricks) or PRIVATE_WEED_MAX_BRICKS)),
            rawUnits = math.max(1, math.floor(tonumber(rawUnits) or 1))
        }
    end

    if processKey == "meth" then
        outputItem = "meth_brick_70p"
        local level = 1
        local sourceId = tonumber(ownerSrc) or 0
        if sourceId > 0 then
            local okLevel, outLevel = pcall(function()
                return exports['hh_progression']:getPlayerSkillLevel(sourceId, "drug_manufacturing")
            end)
            if okLevel and tonumber(outLevel) then
                level = tonumber(outLevel)
            end
        end
        outputAmount = getMethOutputForLevel(level)
    end

    return outputItem, outputAmount, outputContext
end

local function resolveWorkerWaxByproduct(zone, sourceItemName)
    if not zone or zone.waxOutput ~= true then
        return nil, 0
    end

    local sourceKey = tostring(sourceItemName or ""):lower()
    local processKey = tostring(zone.processType or ""):lower()
    local isBrickSource = (sourceKey == "weed_brick") or (sourceKey:sub(1, 11) == "weed_brick_")
    local isBrickProcess = (processKey == "weed_brick") or (zone.namedBrickType == true)
    if not isBrickSource and not isBrickProcess then
        return nil, 0
    end

    local waxItem = resolveConfiguredWaxItem(zone.waxItem or "hh_wax")
    if not waxItem or waxItem == "" then
        return nil, 0
    end
    local minYield = math.max(1, math.floor(tonumber(zone.waxYieldMin) or 1))
    local maxYield = math.max(1, math.floor(tonumber(zone.waxYieldMax) or minYield))
    if minYield > maxYield then
        minYield, maxYield = maxYield, minYield
    end

    local waxAmount = math.random(minYield, maxYield)
    return waxItem, waxAmount
end

local function stopWorkerJob(ownerKey, notifyMsg, notifyType)
    local job = ActiveWorkerByOwner[ownerKey]
    if not job then
        return
    end
    ActiveWorkerByOwner[ownerKey] = nil
    local ownerSrc = tonumber(job.ownerSrc) or 0
    if ownerSrc > 0 then
        TriggerClientEvent('hh_shells:client:refreshWarehouseState', ownerSrc, getStorageSnapshot(ownerKey, true))
        if notifyMsg and notifyMsg ~= "" then
            TriggerClientEvent('QBCore:Notify', ownerSrc, notifyMsg, notifyType or "error")
        end
    end
end

local function runWorkerCycle(ownerKey)
    local job = ActiveWorkerByOwner[ownerKey]
    if not job then
        return
    end

    local processKey = tostring(job.processType or ""):lower()
    local zone = getZoneByProcessType(processKey)
    if not zone then
        stopWorkerJob(ownerKey, "Worker stopped: process configuration missing.", "error")
        return
    end

    local storage = loadStorage(ownerKey, true)
    local reqs = job.pendingReqs or resolveWorkerRequirements(processKey, zone, storage.inventory)
    job.pendingReqs = nil

    local okReq, missItem, missCount = storageHasReq(storage.inventory, reqs)
    if not okReq then
        stopWorkerJob(ownerKey, ("Worker stopped: missing %dx %s in storage."):format(tonumber(missCount) or 1, tostring(missItem or "item")), "error")
        return
    end

    storageConsumeReq(storage.inventory, reqs)
    StorageCache[ownerKey] = storage
    if not saveStorage(ownerKey) then
        stopWorkerJob(ownerKey, "Worker stopped: failed to save consumed ingredients.", "error")
        return
    end

    local workers = normalizeWorkerCount(job.workers)
    local durationMs = math.max(1000, math.floor((tonumber(zone.baseTime) or 60000) / workers))
    if processKey == "marijuana" then
        durationMs = math.max(1000, math.floor(PRIVATE_WEED_FULL_CYCLE_MS / workers))
    elseif processKey == "meth" then
        durationMs = math.max(1000, math.floor(300000 / workers))
    end

    -- Match main processing behavior: talent speed bonus only (max 75%).
    local speedBonusPct = getProcessingTalentSpeedBonusPct(tonumber(job.ownerSrc) or 0)
    if speedBonusPct > 0 then
        durationMs = durationMs - math.floor(durationMs * (speedBonusPct / 100))
        if durationMs < 1000 then
            durationMs = 1000
        end
    end

    SetTimeout(durationMs, function()
        local current = ActiveWorkerByOwner[ownerKey]
        if not current then
            return
        end
        if tostring(current.processType or ""):lower() ~= processKey then
            return
        end

        local outItem, outAmount, outContext = resolveWorkerOutput(processKey, zone, current.ownerSrc)
        if outItem == "" or outAmount < 1 then
            stopWorkerJob(ownerKey, "Worker stopped: output item not configured.", "error")
            return
        end

        local st = loadStorage(ownerKey, true)
        local capacity = getStorageCapacityForLevel(st.level)
        local used = getStorageUsed(st.inventory)
        local free = math.max(0, capacity - used)
        if free < 1 then
            stopWorkerJob(ownerKey, "Worker stopped: warehouse storage is full.", "error")
            return
        end

        local storedAmount = math.min(outAmount, free)
        storageAddItem(st.inventory, outItem, storedAmount)

        local waxItem, waxAmount = resolveWorkerWaxByproduct(zone, outItem)
        local storedWaxAmount = 0
        if waxItem and waxAmount > 0 then
            local freeAfterPrimary = math.max(0, free - storedAmount)
            if freeAfterPrimary > 0 then
                storedWaxAmount = math.min(waxAmount, freeAfterPrimary)
                storageAddItem(st.inventory, waxItem, storedWaxAmount)
            end
        end

        StorageCache[ownerKey] = st
        if not saveStorage(ownerKey) then
            stopWorkerJob(ownerKey, "Worker stopped: failed to save output.", "error")
            return
        end

        local ownerSrc = tonumber(current.ownerSrc) or 0
        if ownerSrc > 0 then
            TriggerClientEvent('hh_shells:client:refreshWarehouseState', ownerSrc, getStorageSnapshot(ownerKey, true))
            if processKey == "marijuana" and type(outContext) == "table" then
                local ounces = tonumber(outContext.ounces) or 0
                local quality = tonumber(outContext.quality) or PRIVATE_WEED_QUALITY_MIN
                local strain = tostring(outContext.strain or "weed")
                TriggerClientEvent('QBCore:Notify', ownerSrc, ("Weed full-cycle complete: +%d %s (strain %s, %.1foz, Q%d)"):format(
                    storedAmount,
                    outItem,
                    strain,
                    ounces,
                    math.floor(quality + 0.5)
                ), "success")
            elseif storedWaxAmount > 0 then
                TriggerClientEvent('QBCore:Notify', ownerSrc, ("Worker produced +%d %s and +%d %s"):format(storedAmount, outItem, storedWaxAmount, waxItem), "success")
            else
                TriggerClientEvent('QBCore:Notify', ownerSrc, ("Worker produced +%d %s"):format(storedAmount, outItem), "success")
            end
        end

        if storedAmount < outAmount then
            stopWorkerJob(ownerKey, ("Worker stopped: storage full (%d/%d stored)."):format(storedAmount, outAmount), "error")
            return
        end

        runWorkerCycle(ownerKey)
    end)
end

RegisterNetEvent('hh_shells:server:startWorkerProcess', function(processType, workerCount)
    local src = source
    local key = toLower(processType)
    if key == "" then
        return
    end

    local workers = normalizeWorkerCount(workerCount)

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local currentJob = ActiveWorkerByOwner[ownerKey]
    if currentJob then
        TriggerClientEvent('QBCore:Notify', src, ("Worker already running for %s. Stop it first."):format(tostring(currentJob.processType or "process")), "error")
        return
    end

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local own = loadOwnership(ownerKey, true)
    local allowed = ownsBusinessByProcess(own.illegal, (c and c.IllegalBusinesses) or {}, key, true)
    if not allowed then
        TriggerClientEvent('QBCore:Notify', src, "You do not own that illegal business.", "error")
        return
    end

    local zone = getZoneByProcessType(key)
    if not zone then
        TriggerClientEvent('QBCore:Notify', src, "No processing zone config for this type.", "error")
        return
    end

    local storage = loadStorage(ownerKey, true)
    local reqs = resolveWorkerRequirements(key, zone, storage.inventory)
    local okReq, missItem, missCount = storageHasReq(storage.inventory, reqs)
    if not okReq then
        TriggerClientEvent('QBCore:Notify', src, ("Missing %dx %s in storage to start production."):format(tonumber(missCount) or 1, tostring(missItem or "item")), "error")
        return
    end

    local outItem, outAmount = resolveWorkerOutput(key, zone, src)
    if outItem == "" or outAmount < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Worker output item is not configured.", "error")
        return
    end

    local capacity = getStorageCapacityForLevel(storage.level)
    local used = getStorageUsed(storage.inventory)
    if used >= capacity then
        TriggerClientEvent('QBCore:Notify', src, "Warehouse is full. Clear space before starting production.", "error")
        return
    end

    local unlockedWorkers = getUnlockedWorkers(ownerKey, key)
    if workers > unlockedWorkers then
        local nextTier = math.min(WORKER_MAX_COUNT, unlockedWorkers + 1)
        if workers ~= nextTier then
            TriggerClientEvent('QBCore:Notify', src, ("Worker tiers must be unlocked in order. Unlock %dx first."):format(nextTier), "error")
            return
        end
    end

    local unlockCost = 0
    local newWorkerTiers = math.max(0, workers - unlockedWorkers)
    if newWorkerTiers > 0 then
        unlockCost = WORKER_HIRE_COST * newWorkerTiers
    end

    local pointCfg = getGangPointGatingConfig()
    local workerPointCost = newWorkerTiers * math.max(0, pointCfg.workerTierPoints or 0)
    local workerPointsSpent = 0

    if workerPointCost > 0 and shouldGateUpgradeWithGangPoints(ownerKey) then
        local canAfford, reason = canAffordGangUpgradePoints(src, ownerKey, workerPointCost)
        if not canAfford then
            TriggerClientEvent('QBCore:Notify', src, tostring(reason or ("Need %d gang points to unlock that worker tier."):format(workerPointCost)), "error")
            return
        end
        local spent, spendErr = spendGangUpgradePoints(src, ownerKey, workerPointCost, ("shell_worker_unlock:%s:%d"):format(key, workers))
        if not spent then
            TriggerClientEvent('QBCore:Notify', src, tostring(spendErr or "Failed to spend gang points for worker unlock."), "error")
            return
        end
        workerPointsSpent = workerPointCost
    end

    local moneyType = tostring((c and c.MoneyType) or "bank")
    if unlockCost > 0 then
        local paid = player.Functions.RemoveMoney(moneyType, unlockCost, ("hh-shell-worker-unlock-%s-%d"):format(key, workers))
        if not paid then
            if workerPointsSpent > 0 then
                refundGangUpgradePoints(src, ownerKey, workerPointsSpent, ("shell_worker_unlock_refund:%s:%d"):format(key, workers))
            end
            TriggerClientEvent('QBCore:Notify', src, ("Not enough money to unlock %dx workers. Need $%d."):format(workers, unlockCost), "error")
            return
        end
        local savedUnlock = setUnlockedWorkers(ownerKey, key, workers)
        if not savedUnlock then
            player.Functions.AddMoney(moneyType, unlockCost, ("hh-shell-worker-unlock-refund-%s-%d"):format(key, workers))
            if workerPointsSpent > 0 then
                refundGangUpgradePoints(src, ownerKey, workerPointsSpent, ("shell_worker_unlock_refund:%s:%d"):format(key, workers))
            end
            TriggerClientEvent('QBCore:Notify', src, "Failed to save worker unlock. You were refunded.", "error")
            return
        end
        if workerPointsSpent > 0 then
            TriggerClientEvent('QBCore:Notify', src, ("Unlocked %dx workers for %s permanently ($%d, -%d gang point%s)."):format(
                workers, key, unlockCost, workerPointsSpent, workerPointsSpent == 1 and "" or "s"
            ), "success")
        else
            TriggerClientEvent('QBCore:Notify', src, ("Unlocked %dx workers for %s permanently ($%d)."):format(workers, key, unlockCost), "success")
        end
    end

    ActiveWorkerByOwner[ownerKey] = {
        ownerKey = ownerKey,
        ownerSrc = src,
        processType = key,
        workers = workers,
        unlockCost = unlockCost,
        pendingReqs = reqs
    }

    TriggerClientEvent('hh_shells:client:refreshWarehouseState', src, getStorageSnapshot(ownerKey, true))
    local startMsg = ("Started %s production with %dx workers."):format(key, workers)
    if key == "marijuana" then
        startMsg = ("Started marijuana full-cycle production with %dx workers (20 min base, auto-bricking to storage)."):format(workers)
    end
    if unlockCost > 0 then
        TriggerClientEvent('QBCore:Notify', src, ("%s (One-time unlock paid)"):format(startMsg), "success")
    else
        TriggerClientEvent('QBCore:Notify', src, ("%s (No unlock fee)"):format(startMsg), "success")
    end
    runWorkerCycle(ownerKey)
end)

RegisterNetEvent('hh_shells:server:stopWorkerProcess', function(processType)
    local src = source
    local citizenid = getCitizenId(src)
    if not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local job = ActiveWorkerByOwner[ownerKey]
    if not job then
        TriggerClientEvent('QBCore:Notify', src, "No active worker production to stop.", "error")
        return
    end

    local requested = tostring(processType or ""):lower()
    local active = tostring(job.processType or ""):lower()
    if requested ~= "" and requested ~= active then
        TriggerClientEvent('QBCore:Notify', src, ("Active production is %s, not %s."):format(active, requested), "error")
        return
    end

    stopWorkerJob(ownerKey, ("Stopped %s production."):format(active), "primary")
end)

RegisterNetEvent('hh_shells:server:startDrugMission', function()
    local src = source
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end

    local missionCfg = getMissionConfig()
    if not missionCfg.enabled then
        TriggerClientEvent('QBCore:Notify', src, "Drug missions are disabled.", "error")
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local ownerKey = getOwnershipKey(src, citizenid)
    local inShell = isPlayerInOwnedShell(src, ownerKey)
    if not inShell then
        TriggerClientEvent('QBCore:Notify', src, "You must be inside your private shell.", "error")
        return
    end

    local ownership = loadOwnership(ownerKey, true)
    if not ownership.ownsShell then
        TriggerClientEvent('QBCore:Notify', src, "You do not own this shell.", "error")
        return
    end

    if ActiveDrugMissionByOwner[ownerKey] then
        TriggerClientEvent('QBCore:Notify', src, "Your gang already has an active drug mission.", "error")
        return
    end

    local copCount = countOnlineCops()
    if copCount < missionCfg.requiredCops then
        TriggerClientEvent('QBCore:Notify', src, ("Need at least %d cops on duty (current %d)."):format(missionCfg.requiredCops, copCount), "error")
        return
    end

    ActiveDrugMissionByOwner[ownerKey] = {
        ownerKey = ownerKey,
        ownerSrc = src,
        status = "ready_to_load",
        loaded = false,
        alerted = false,
        exposed = (math.random(100) <= missionCfg.alertChance),
        cargo = {},
        cargoUnits = 0,
        cargoWeight = 0,
        createdAt = os.time(),
        destination = missionCfg.destination,
        destinationRadius = missionCfg.destinationRadius
    }
    ActiveDrugMissionBySource[src] = ownerKey

    SetPlayerRoutingBucket(src, 0)
    syncProcessBucketStateForSource(src, 0)
    TriggerClientEvent('hh_shells:client:startDrugMission', src, {
        ownerKey = ownerKey,
        planeModel = missionCfg.planeModel,
        planeSpawn = missionCfg.planeSpawn,
        destination = missionCfg.destination,
        destinationRadius = missionCfg.destinationRadius,
        loadLimit = missionCfg.loadLimit,
        unloadDurationMs = missionCfg.unloadDurationMs
    })
    if ActiveDrugMissionByOwner[ownerKey] and ActiveDrugMissionByOwner[ownerKey].exposed == true then
        TriggerClientEvent('hh_shells:client:showGlobalMissionZone', -1, ownerKey, missionCfg.destination, missionCfg.destinationRadius)
    else
        TriggerClientEvent('hh_shells:client:clearGlobalMissionZone', -1, ownerKey)
    end
    TriggerClientEvent('QBCore:Notify', src, ("Drug mission started. Plane is waiting at the airport. Max load weight: %d."):format(missionCfg.loadLimit), "success")
end)

RegisterNetEvent('hh_shells:server:loadDrugPlane', function(netId)
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if not ownerKey or ownerKey == "" then
        TriggerClientEvent('QBCore:Notify', src, "No active drug mission.", "error")
        return
    end

    local mission = ActiveDrugMissionByOwner[ownerKey]
    if not mission or (mission.status ~= "ready_to_load" and mission.status ~= "loaded") then
        TriggerClientEvent('QBCore:Notify', src, "Plane cannot be loaded right now.", "error")
        return
    end

    local player = getPlayer(src)
    if not player then
        TriggerClientEvent('QBCore:Notify', src, "Unable to load mission cargo from inventory.", "error")
        return
    end

    local cfg = getMissionConfig()
    local limitWeight = cfg.loadLimit
    local existingCargo = type(mission.cargo) == "table" and mission.cargo or {}
    local existingUnits = math.max(0, math.floor(tonumber(mission.cargoUnits) or 0))
    local existingWeight = math.max(0, math.floor(tonumber(mission.cargoWeight) or 0))
    if existingWeight >= limitWeight then
        TriggerClientEvent('QBCore:Notify', src, ("Plane is already full (%d/%d weight)."):format(existingWeight, limitWeight), "error")
        return
    end

    local rawInventoryCounts = getMissionPlayerInventoryRawCounts(player)
    local inventoryCounts = getMissionPlayerInventoryCounts(player)

    local rawBrickDebug = {}
    for itemName, amount in pairs(rawInventoryCounts) do
        local key = toLower(itemName)
        if key:find("brick", 1, true) ~= nil or key:find("weed", 1, true) ~= nil then
            rawBrickDebug[#rawBrickDebug + 1] = ("%s x%d"):format(itemName, math.max(0, math.floor(tonumber(amount) or 0)))
        end
    end
    table.sort(rawBrickDebug)
    if #rawBrickDebug > 0 then
        dprint(("loadDrugPlane:raw_inventory src=%s -> %s"):format(
            tostring(src),
            table.concat(rawBrickDebug, "; ")
        ))
    else
        dprint(("loadDrugPlane:raw_inventory src=%s -> no weed/brick-like items"):format(tostring(src)))
    end

    local keys = {}
    for itemName, amount in pairs(inventoryCounts) do
        local count = math.max(0, math.floor(tonumber(amount) or 0))
        if count > 0 and isMissionSellableBrick(itemName) then
            keys[#keys + 1] = tostring(itemName)
        end
    end
    table.sort(keys, function(a, b)
        local wa = getMissionItemWeight(a)
        local wb = getMissionItemWeight(b)
        local pa = getMissionBrickPrice(a) / math.max(1, wa)
        local pb = getMissionBrickPrice(b) / math.max(1, wb)
        if pa == pb then
            return a < b
        end
        return pa > pb
    end)

    local candidateDebug = {}
    for _, itemName in ipairs(keys) do
        local available = math.max(0, math.floor(tonumber(inventoryCounts[itemName]) or 0))
        local itemWeight = math.max(1, getMissionItemWeight(itemName))
        candidateDebug[#candidateDebug + 1] = ("%s x%d (w:%d each total:%d)"):format(
            itemName,
            available,
            itemWeight,
            (available * itemWeight)
        )
    end
    if #candidateDebug > 0 then
        dprint(("loadDrugPlane:candidates src=%s owner=%s limit=%d -> %s"):format(
            tostring(src),
            tostring(ownerKey),
            limitWeight,
            table.concat(candidateDebug, "; ")
        ))
    else
        dprint(("loadDrugPlane:candidates src=%s owner=%s limit=%d -> none"):format(
            tostring(src),
            tostring(ownerKey),
            limitWeight
        ))
        if #rawBrickDebug > 0 then
            TriggerClientEvent('QBCore:Notify', src, ("Debug inv items: %s"):format(table.concat(rawBrickDebug, ", ")), "primary")
        end
    end

    local remainingWeight = math.max(0, limitWeight - existingWeight)
    local cargoUnits = 0
    local cargoWeight = 0
    for _, itemName in ipairs(keys) do
        if remainingWeight <= 0 then break end
        local available = math.max(0, math.floor(tonumber(inventoryCounts[itemName]) or 0))
        if available > 0 then
            local itemWeight = math.max(1, getMissionItemWeight(itemName))
            local maxByWeight = math.floor(remainingWeight / itemWeight)
            local take = math.min(available, maxByWeight)
            local slotDebug = {}
            for _, row in ipairs(getMissionItemSlots(player, itemName)) do
                slotDebug[#slotDebug + 1] = ("%s:%s"):format(tostring(row.slot), tostring(row.amount))
            end
            dprint(("loadDrugPlane:try src=%s item=%s available=%d itemWeight=%d remaining=%d maxByWeight=%d take=%d"):format(
                tostring(src),
                tostring(itemName),
                available,
                itemWeight,
                remainingWeight,
                maxByWeight,
                take
            ))
            dprint(("loadDrugPlane:slots src=%s item=%s slots=[%s]"):format(
                tostring(src),
                tostring(itemName),
                table.concat(slotDebug, ",")
            ))
            if take > 0 then
                local removed = removeMissionItemAcrossSlots(player, itemName, take, src)
                if not removed then
                    dprint(("loadDrugPlane:remove_failed src=%s item=%s take=%d"):format(
                        tostring(src),
                        tostring(itemName),
                        take
                    ))
                    TriggerClientEvent('QBCore:Notify', src, ("Failed to remove %s from your inventory."):format(getItemLabel(itemName)), "error")
                    return
                end

                existingCargo[itemName] = math.max(0, math.floor(tonumber(existingCargo[itemName]) or 0)) + take
                cargoUnits = cargoUnits + take
                local addedWeight = take * itemWeight
                cargoWeight = cargoWeight + addedWeight
                remainingWeight = remainingWeight - addedWeight
                inventoryCounts[itemName] = available - take
                dprint(("loadDrugPlane:loaded src=%s item=%s take=%d addedWeight=%d newRemaining=%d"):format(
                    tostring(src),
                    tostring(itemName),
                    take,
                    addedWeight,
                    remainingWeight
                ))
            end
        end
    end

    if cargoUnits < 1 then
        if #keys > 0 then
            local firstItem = tostring(keys[1] or "")
            local firstCount = math.max(0, math.floor(tonumber(inventoryCounts[firstItem]) or 0))
            local firstWeight = math.max(1, getMissionItemWeight(firstItem))
            TriggerClientEvent('QBCore:Notify', src, ("Debug: %s x%d in inv, %d wt each, limit %d"):format(
                firstItem,
                firstCount,
                firstWeight,
                limitWeight
            ), "primary")
        end
        dprint(("loadDrugPlane:no_cargo src=%s owner=%s limit=%d"):format(
            tostring(src),
            tostring(ownerKey),
            limitWeight
        ))
        TriggerClientEvent('QBCore:Notify', src, ("No additional sellable bricks fit in remaining %d weight."):format(remainingWeight), "error")
        return
    end

    mission.status = "loaded"
    mission.loaded = true
    mission.cargo = existingCargo
    mission.cargoUnits = existingUnits + cargoUnits
    mission.cargoWeight = existingWeight + cargoWeight
    mission.planeNetId = tonumber(netId) or 0
    ActiveDrugMissionByOwner[ownerKey] = mission

    local projected = 0
    for itemName, qty in pairs(mission.cargo) do
        projected = projected + (math.max(0, math.floor(tonumber(qty) or 0)) * getMissionBrickPrice(itemName))
    end
    dprint(("loadDrugPlane:success src=%s owner=%s addedUnits=%d addedWeight=%d totalUnits=%d totalWeight=%d projected=%d"):format(
        tostring(src),
        tostring(ownerKey),
        cargoUnits,
        cargoWeight,
        mission.cargoUnits,
        mission.cargoWeight,
        projected
    ))

    TriggerClientEvent('hh_shells:client:onDrugPlaneLoaded', src, {
        units = mission.cargoUnits,
        weight = mission.cargoWeight,
        weightLimit = limitWeight,
        addedUnits = cargoUnits,
        addedWeight = cargoWeight,
        projectedPayout = projected
    })
end)

RegisterNetEvent('hh_shells:server:drugMissionTakeoff', function()
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if not ownerKey or ownerKey == "" then
        return
    end
    local mission = ActiveDrugMissionByOwner[ownerKey]
    if not mission or mission.status ~= "loaded" then
        return
    end
    if mission.alerted then
        return
    end

    mission.alerted = true
    mission.status = "in_flight"
    ActiveDrugMissionByOwner[ownerKey] = mission

    if mission.exposed == true then
        local dispatchMessage = "Suspicious activity at the airport, last seen loading a plane of naughty goodies."
        notifyCops(dispatchMessage)
        TriggerClientEvent('hh_shells:client:policeDrugMissionLocation', -1, mission.destination, mission.destinationRadius)
    end
end)

RegisterNetEvent('hh_shells:server:drugMissionStartUnload', function()
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if not ownerKey or ownerKey == "" then
        return
    end
    local mission = ActiveDrugMissionByOwner[ownerKey]
    if not mission then
        return
    end
    if mission.status == "loaded" or mission.status == "in_flight" then
        mission.status = "unloading"
        ActiveDrugMissionByOwner[ownerKey] = mission
    end
end)

RegisterNetEvent('hh_shells:server:completeDrugMission', function()
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if not ownerKey or ownerKey == "" then
        TriggerClientEvent('QBCore:Notify', src, "No active mission to complete.", "error")
        return
    end

    local mission = ActiveDrugMissionByOwner[ownerKey]
    if not mission or (mission.status ~= "unloading" and mission.status ~= "in_flight" and mission.status ~= "loaded") then
        TriggerClientEvent('QBCore:Notify', src, "Mission is not in a completable state.", "error")
        return
    end

    local payout = 0
    local totalUnits = 0
    local totalWeight = 0
    for itemName, amount in pairs(mission.cargo or {}) do
        local qty = math.max(0, math.floor(tonumber(amount) or 0))
        if qty > 0 then
            payout = payout + (qty * getMissionBrickPrice(itemName))
            totalUnits = totalUnits + qty
            totalWeight = totalWeight + (qty * math.max(1, getMissionItemWeight(itemName)))
        end
    end

    if payout < 1 or totalUnits < 1 then
        clearDrugMission(ownerKey, "Mission failed: no valid cargo payout.")
        return
    end

    local player = getPlayer(src)
    if not player then
        clearDrugMission(ownerKey, nil)
        return
    end

    local moneyType = tostring((getConfig() and getConfig().MoneyType) or "bank")
    player.Functions.AddMoney(moneyType, payout, "hh-private-shell-drug-mission-sale")
    TriggerClientEvent('QBCore:Notify', src, ("Drug mission complete: sold %d bricks (%d weight) for $%d"):format(totalUnits, totalWeight, payout), "success")
    TriggerClientEvent('hh_shells:client:drugMissionComplete', src, payout)

    clearDrugMission(ownerKey, nil)
end)

RegisterNetEvent('hh_shells:server:failDrugMission', function(reason)
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if not ownerKey or ownerKey == "" then
        return
    end

    local text = tostring(reason or "")
    if text == "" then
        text = "Drug mission failed. Cargo lost."
    end
    clearDrugMission(ownerKey, text)
    TriggerClientEvent('hh_shells:client:drugMissionFailed', src, text)
end)

RegisterCommand('hhshellclearbiz', function(source, args)
    local mode = toLower(args and args[1] or "all")
    if mode ~= "all" and mode ~= "legal" and mode ~= "illegal" then
        mode = "all"
    end

    if not isEnabled() then
        if source > 0 then
            TriggerClientEvent('QBCore:Notify', source, "Private shells are disabled.", "error")
        end
        return
    end

    if not isDatabaseReady() and not initializeDatabase() then
        if source > 0 then
            TriggerClientEvent('QBCore:Notify', source, "Private shell database is not ready yet.", "error")
        else
            print("^1[Hallowed Hills Shells]^7 hhshellclearbiz failed: database not ready")
        end
        return
    end

    local ownerKey = nil
    local src = tonumber(source) or 0
    if src > 0 then
        local citizenid = getCitizenId(src)
        if not citizenid then
            TriggerClientEvent('QBCore:Notify', src, "Unable to resolve your character.", "error")
            return
        end
        ownerKey = tostring(getOwnershipKey(src, citizenid) or "")
    else
        ownerKey = tostring(args and args[2] or "")
        if ownerKey == "" then
            print("^3[Hallowed Hills Shells]^7 Usage from console: hhshellclearbiz [all|legal|illegal] [ownerKey]")
            return
        end
    end

    if ownerKey == "" then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, "No ownership key found for this character.", "error")
        end
        return
    end

    local own = loadOwnership(ownerKey, true)
    if mode == "all" or mode == "legal" then
        own.legal = {}
    end
    if mode == "all" or mode == "illegal" then
        own.illegal = {}
    end

    local saved = saveOwnership(ownerKey)
    if not saved then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, "Failed to clear shell business unlocks.", "error")
        else
            print(("^1[Hallowed Hills Shells]^7 hhshellclearbiz failed for ownerKey=%s"):format(tostring(ownerKey)))
        end
        return
    end

    if src > 0 then
        TriggerClientEvent('hh_shells:client:refreshOwnedBusinesses', src, own.legal, own.illegal, getStorageSnapshot(ownerKey, true))
        TriggerClientEvent('QBCore:Notify', src, ("Cleared %s shell business unlocks for %s"):format(mode, ownerKey), "success")
    else
        print(("^2[Hallowed Hills Shells]^7 Cleared %s shell business unlocks for ownerKey=%s"):format(mode, tostring(ownerKey)))
    end
end, false)

RegisterCommand('hhshellgivepoints', function(source, args)
    local amount = math.floor(tonumber(args and args[1]) or 0)
    if amount < 1 then
        if source > 0 then
            TriggerClientEvent('QBCore:Notify', source, "Usage: /hhshellgivepoints [amount] (optional: [playerId])", "error")
        else
            print("^3[Hallowed Hills Shells]^7 Usage: hhshellgivepoints [amount] [playerId]")
        end
        return
    end

    local src = tonumber(source) or 0
    local targetSrc = src
    local explicitTarget = tonumber(args and args[2] or 0) or 0
    if explicitTarget > 0 then
        targetSrc = explicitTarget
    end

    if src == 0 and targetSrc <= 0 then
        print("^3[Hallowed Hills Shells]^7 Console usage: hhshellgivepoints [amount] [playerId]")
        return
    end

    local targetPlayer = targetSrc > 0 and getPlayer(targetSrc) or nil
    if targetSrc > 0 and not targetPlayer then
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, "Target player is not online.", "error")
        else
            print(("^1[Hallowed Hills Shells]^7 hhshellgivepoints failed: target src %s offline"):format(tostring(targetSrc)))
        end
        return
    end

    local gangId = getGangIdForSourceFromExports(targetSrc)
    if not gangId then
        if targetSrc > 0 then
            local cid = getCitizenId(targetSrc)
            gangId = getGangIdForCitizenIdDb(cid)
        end
    end
    if not gangId then
        local errText = "No gang detected for target player."
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, errText, "error")
        else
            print(("^1[Hallowed Hills Shells]^7 hhshellgivepoints failed: %s"):format(errText))
        end
        return
    end

    local reason = ("shell_test_grant:%d"):format(amount)
    local called, okAward, awardErr = invokeGangPointExport(
        { "AwardGangPointsBySource", "AwardGangPoints" },
        targetSrc,
        amount,
        reason
    )

    local awarded = called and okAward == true
    if not awarded then
        awarded = refundGangPointsByGangIdFallback(gangId, amount, reason)
    end

    if not awarded then
        local errText = tostring(awardErr or "Failed to grant gang points.")
        if src > 0 then
            TriggerClientEvent('QBCore:Notify', src, errText, "error")
        else
            print(("^1[Hallowed Hills Shells]^7 hhshellgivepoints failed: %s"):format(errText))
        end
        return
    end

    local snapshot = getGangPointSnapshotByGangId(gangId)
    local available = snapshot and snapshot.pointsAvailable or -1
    local targetName = targetSrc > 0 and (GetPlayerName(targetSrc) or ("ID " .. tostring(targetSrc))) or ("gang " .. tostring(gangId))
    local msg = ("Granted %d gang point%s to %s (gang %s). Available now: %s"):format(
        amount,
        amount == 1 and "" or "s",
        targetName,
        tostring(gangId),
        available >= 0 and tostring(available) or "unknown"
    )

    if targetSrc > 0 then
        TriggerClientEvent('QBCore:Notify', targetSrc, ("Gang points +%d (testing)"):format(amount), "success")
        TriggerClientEvent('gc:refreshGangData', targetSrc)
    end
    if src > 0 then
        TriggerClientEvent('QBCore:Notify', src, msg, "success")
    else
        print(("^2[Hallowed Hills Shells]^7 %s"):format(msg))
    end
    dprint(("hhshellgivepoints: src=%s target=%s gang=%s amount=%s available=%s called=%s"):format(
        tostring(src), tostring(targetSrc), tostring(gangId), tostring(amount), tostring(available), tostring(called)
    ))
end, false)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    local evacuated = 0
    for _, playerId in ipairs(GetPlayers()) do
        local src = tonumber(playerId)
        local tracked = src and (ActiveShellBySource[src] ~= nil or IllegalReturnBySource[src] ~= nil)
        local inside = src and isSourceNearPrivateShellInterior(src, 50.0)

        if src and (tracked or inside) and evacuatePrivateShellPlayer(src, "Private interiors restarted. You were returned outside.") then
            evacuated = evacuated + 1
        end
    end

    print(("^3[Hallowed Hills Shells]^7 Resource stopping: evacuated %d player(s) from private interiors."):format(evacuated))
end)

AddEventHandler('playerDropped', function()
    local src = source
    local ownerKey = ActiveDrugMissionBySource[src]
    if ownerKey and ownerKey ~= "" then
        clearDrugMission(ownerKey, nil)
        ActiveDrugMissionBySource[src] = nil
    end
    ActiveShellBySource[src] = nil
    IllegalReturnBySource[src] = nil
end)

CreateThread(function()
    local attempts = 0
    while attempts < 120 and not DatabaseReady do
        if initializeDatabase() then
            break
        end
        attempts = attempts + 1
        Wait(500)
    end

    if not DatabaseReady then
        print("^1[Hallowed Hills Shells]^7 Failed to initialize SQL table for private shells.")
    end
end)
