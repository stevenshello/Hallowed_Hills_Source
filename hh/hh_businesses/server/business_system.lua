local QBCore = exports['qb-core']:GetCoreObject()

local BUSINESS_TABLE = "hh_player_businesses"
local BusinessCache = {}
local DatabaseReady = false

local function getConfig()
    return Config and Config.PlayerOwnedBusinesses or nil
end

local function getBaggingConfig()
    return Config and Config.WeedBaggingStation or nil
end

local function toLower(value)
    return tostring(value or ""):lower()
end

local function decodeJson(payload, fallback)
    if not payload or payload == "" then
        return fallback or {}
    end
    local ok, data = pcall(json.decode, payload)
    if ok and type(data) == "table" then
        return data
    end
    return fallback or {}
end

local function encodeJson(payload)
    local ok, data = pcall(json.encode, payload or {})
    if ok then
        return data
    end
    return "{}"
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function getCitizenId(src)
    local player = getPlayer(src)
    if not player or not player.PlayerData then
        return nil
    end
    return tostring(player.PlayerData.citizenid or "")
end

local function getBusinessList()
    local cfg = getConfig()
    if not cfg then
        return {}
    end
    return cfg.Businesses or {}
end

local function isBagDebugEnabled()
    return GetConvarInt("hh_business_bag_debug", 1) == 1
end

local function bagDebugLog(src, message)
    if not isBagDebugEnabled() then
        return
    end
    print(("[HH Bagging Debug] src=%s %s"):format(tostring(src), tostring(message or "")))
end

local function getSharedItemUniqueFlag(itemName)
    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items or nil
    local entry = type(shared) == "table" and shared[tostring(itemName or "")] or nil
    if type(entry) == "table" then
        return entry.unique == true
    end
    return nil
end

local function forceSharedItemUnique(itemName)
    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items or nil
    local key = tostring(itemName or "")
    local entry = type(shared) == "table" and shared[key] or nil
    if type(entry) == "table" and entry.unique ~= true then
        entry.unique = true
        return true
    end
    return false
end

local function enforceWeedBagUniqueFlag()
    local metadataSafeItems = {
        "weed_bag",
        "marijuana",
        "weed_wax",
        "hh_wax",
        "wax",
        "joint"
    }

    for _, itemName in ipairs(metadataSafeItems) do
        if forceSharedItemUnique(itemName) then
            bagDebugLog("system", ("forced %s.unique=true for metadata-safe inventory entries"):format(itemName))
        end
    end
end

CreateThread(function()
    Wait(1000)
    enforceWeedBagUniqueFlag()
end)

local function isWeedBrickItem(itemName)
    local key = toLower(itemName)
    return key == "weed_brick" or key:sub(1, 11) == "weed_brick_"
end

local PACKAGING_BAG_ITEM = "empty_weed_bag"
local getInventoryItemsWithSlots

local function getInventoryItemTotalAndSlots(player, itemName)
    local target = tostring(itemName or "")
    local total = 0
    local slotParts = {}
    for _, row in ipairs(getInventoryItemsWithSlots(player)) do
        if tostring(row.name or "") == target then
            local amount = math.max(0, math.floor(tonumber(row.amount) or 0))
            local slot = math.max(0, math.floor(tonumber(row.slot) or 0))
            if amount > 0 then
                total = total + amount
                slotParts[#slotParts + 1] = ("%d:%d"):format(slot, amount)
            end
        end
    end
    table.sort(slotParts)
    return total, table.concat(slotParts, ",")
end

local function floorNumber(value, fallback)
    return math.floor(tonumber(value) or tonumber(fallback) or 0)
end

local function metadataValueForDebug(meta, ...)
    if type(meta) ~= "table" then
        return ""
    end
    for i = 1, select("#", ...) do
        local key = select(i, ...)
        local val = meta[key]
        if val ~= nil and tostring(val) ~= "" then
            return tostring(val)
        end
    end
    return ""
end

local function summarizeMetadataForDebug(meta)
    if type(meta) ~= "table" then
        return "{}"
    end
    local summary = {
        hh_item_class = meta.hh_item_class,
        processed = meta.processed,
        strain_name = metadataValueForDebug(meta, "strain_name", "strainLabel", "hh_strain_label", "brickLabel", "sourceBrickLabel"),
        strain_key = metadataValueForDebug(meta, "strain_key", "strain", "brickType", "sourceBrickType"),
        quality = tonumber(meta.hh_quality or meta.quality),
        bag_size = metadataValueForDebug(meta, "bag_size", "bag_size_label"),
        ounces = tonumber(meta.ounces or meta.total_ounces or meta.unit_oz),
        unit_oz = tonumber(meta.unit_oz),
        sell_price = floorNumber(meta.sell_price, 0),
        buy_price = floorNumber(meta.buy_price, 0),
        player_price = floorNumber(meta.player_price, 0),
        shop_buy_price = floorNumber(meta.shop_buy_price, 0),
        source_item = metadataValueForDebug(meta, "source_item", "source_brick_item")
    }
    local ok, payload = pcall(json.encode, summary)
    if ok then
        return payload
    end
    return tostring(summary)
end

local function summarizeQsSlots(src, itemName)
    local resource = "qs-inventory"
    if GetResourceState(resource) ~= "started" then
        return "qs=off"
    end

    local totalText = "err"
    local slotText = ""
    local okTotal, total = pcall(function()
        return exports[resource]:GetItemTotalAmount(src, itemName)
    end)
    if okTotal then
        totalText = tostring(floorNumber(total, 0))
    end

    local okInv, inv = pcall(function()
        return exports[resource]:GetInventory(src)
    end)
    if okInv and type(inv) == "table" then
        local out = {}
        for _, entry in pairs(inv) do
            if tostring(entry and entry.name or "") == tostring(itemName or "") then
                local info = type(entry.info) == "table" and entry.info or {}
                out[#out + 1] = ("%s:%s:%s:%s"):format(
                    tostring(entry.slot or "?"),
                    tostring(entry.amount or "?"),
                    metadataValueForDebug(info, "bag_size_label", "bag_size"),
                    metadataValueForDebug(info, "strain_name", "strainLabel", "sourceBrickLabel")
                )
            end
        end
        table.sort(out)
        slotText = table.concat(out, ",")
    end

    return ("qs_total=%s qs_slots=[%s]"):format(totalText, slotText)
end

local function summarizeOxSlots(src, itemName)
    local resource = "ox_inventory"
    if GetResourceState(resource) ~= "started" then
        return "ox=off"
    end

    local totalText = "err"
    local slotText = ""
    local okTotal, total = pcall(function()
        return exports[resource]:Search(src, "count", itemName)
    end)
    if okTotal then
        totalText = tostring(floorNumber(total, 0))
    end

    local okInv, inv = pcall(function()
        return exports[resource]:GetInventoryItems(src)
    end)
    if okInv and type(inv) == "table" then
        local out = {}
        for _, entry in pairs(inv) do
            if tostring(entry and entry.name or "") == tostring(itemName or "") then
                local info = type(entry.metadata) == "table" and entry.metadata or {}
                out[#out + 1] = ("%s:%s:%s:%s"):format(
                    tostring(entry.slot or "?"),
                    tostring(entry.count or entry.amount or "?"),
                    metadataValueForDebug(info, "bag_size_label", "bag_size"),
                    metadataValueForDebug(info, "strain_name", "strainLabel", "sourceBrickLabel")
                )
            end
        end
        table.sort(out)
        slotText = table.concat(out, ",")
    end

    return ("ox_total=%s ox_slots=[%s]"):format(totalText, slotText)
end

local function logBagInventoryProbe(src, player, stage, bagItem, emptyBagItem)
    if not isBagDebugEnabled() then
        return
    end

    local bagTotal, bagSlots = getInventoryItemTotalAndSlots(player, bagItem)
    local emptyTotal, emptySlots = getInventoryItemTotalAndSlots(player, emptyBagItem)
    local bagByName = 0
    local emptyByName = 0
    if player and player.Functions and player.Functions.GetItemByName then
        local bagEntry = player.Functions.GetItemByName(bagItem)
        local emptyEntry = player.Functions.GetItemByName(emptyBagItem)
        bagByName = floorNumber(bagEntry and bagEntry.amount, 0)
        emptyByName = floorNumber(emptyEntry and emptyEntry.amount, 0)
    end

    bagDebugLog(src, ("%s qb_slots bag=%d[%s] empty=%d[%s] qb_getbyname bag=%d empty=%d"):format(
        tostring(stage),
        bagTotal,
        bagSlots,
        emptyTotal,
        emptySlots,
        bagByName,
        emptyByName
    ))
    bagDebugLog(src, ("%s %s"):format(tostring(stage), summarizeQsSlots(src, bagItem)))
    bagDebugLog(src, ("%s %s"):format(tostring(stage), summarizeQsSlots(src, emptyBagItem)))
    bagDebugLog(src, ("%s %s"):format(tostring(stage), summarizeOxSlots(src, bagItem)))
    bagDebugLog(src, ("%s %s"):format(tostring(stage), summarizeOxSlots(src, emptyBagItem)))
end

local function tryQbInventoryAddItem(src, itemName, amount, metadata)
    local resource = "qb-inventory"
    if GetResourceState(resource) ~= "started" then
        return false, "qb_inventory_off"
    end

    local qty = math.max(1, math.floor(tonumber(amount) or 0))
    if qty < 1 then
        return false, "invalid_qty"
    end

    local ok, result = pcall(function()
        return exports[resource]:AddItem(src, itemName, qty, false, metadata, "hh_bagging_fallback")
    end)
    if not ok then
        return false, "export_error"
    end
    if result == nil then
        -- Some inventory forks don't return a bool on success.
        return true, "no_result"
    end
    return result == true, tostring(result)
end

local function getBagSizeConfig(packageKey)
    local key = toLower(packageKey)
    if key == "eighth" then
        return { key = key, item = "weed_bag", label = "1/8 oz", ounces = 0.125 }
    elseif key == "quarter" then
        return { key = key, item = "weed_bag", label = "1/4 oz", ounces = 0.25 }
    elseif key == "half" then
        return { key = key, item = "weed_bag", label = "1/2 oz", ounces = 0.5 }
    elseif key == "oz" then
        return { key = key, item = "weed_bag", label = "1 oz", ounces = 1.0 }
    end
    return nil
end

local function normalizeBrickOunces(info)
    local oz = tonumber(type(info) == "table" and (info.ounces or info.total_ounces or info.unit_oz) or nil)
    if not oz or oz <= 0 then
        oz = 16.0
    end
    if oz < 0.01 then
        oz = 0.01
    end
    return math.floor((oz * 100) + 0.5) / 100
end

local function resolveBrickBaseSell(info, currentOz)
    local baseOz = tonumber(type(info) == "table" and info.bagging_base_oz or nil)
    local baseSell = tonumber(type(info) == "table" and info.bagging_base_sell or nil)
    if not baseOz or baseOz <= 0 or not baseSell or baseSell <= 0 then
        baseOz = tonumber(currentOz) or 16.0
        baseSell = tonumber(type(info) == "table" and (info.sell_price or info.market_value) or nil)
    end
    if not baseOz or baseOz <= 0 then
        baseOz = 16.0
    end
    if not baseSell or baseSell <= 0 then
        local quality = tonumber(type(info) == "table" and (info.hh_quality or info.quality) or nil) or 50
        if quality < 1 then quality = 1 end
        if quality > 100 then quality = 100 end
        local normalized = (quality - 1) / 99.0
        baseSell = math.floor(1000 + (4000 * normalized) + 0.5)
    end
    return baseOz, baseSell
end

local function getBrickInSlot(player, slot)
    local targetSlot = tonumber(slot)
    if not targetSlot then
        return nil
    end
    for _, row in ipairs(getInventoryItemsWithSlots(player)) do
        if tonumber(row.slot) == targetSlot and isWeedBrickItem(row.name) then
            return row
        end
    end
    return nil
end

local function getBaggingStationDistance(src)
    local cfg = getBaggingConfig()
    if type(cfg) ~= "table" or cfg.Enabled == false then
        return nil, "disabled"
    end
    local c = cfg.coords
    local x, y, z
    if type(c) == "vector4" then
        x, y, z = c.x, c.y, c.z
    elseif type(c) == "vector3" then
        x, y, z = c.x, c.y, c.z
    elseif type(c) == "table" then
        x = c.x or c[1]
        y = c.y or c[2]
        z = c.z or c[3]
    end
    if not (x and y and z) then
        return nil, "missing_coords"
    end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return nil, "invalid_ped"
    end

    local pos = GetEntityCoords(ped)
    local station = vector3(tonumber(x) + 0.0, tonumber(y) + 0.0, tonumber(z) + 0.0)
    return #(pos - station), nil
end

local function getBusinessConfigById(businessId)
    local key = tostring(businessId or "")
    if key == "" then
        return nil
    end
    for _, business in ipairs(getBusinessList()) do
        if tostring(business.id or "") == key then
            return business
        end
    end
    return nil
end

-- HH v3: self-serve sales are finished retail products only.
local function isWeedShopKioskProduct(itemName)
    local item = toLower(itemName)
    if item == "" or isWeedBrickItem(item) then
        return false
    end
    if item == "weed_seeds" or item == "empty_weed_bag" or item:sub(-5) == "_seed" then
        return false
    end
    return item == "weed_wax"
        or item == "hh_wax"
        or item == "wax"
        or item == "joint"
        or item:sub(1, 6) == "joint_"
        or item:sub(1, 5) == "weed_"
        or item == "marijuana"
        or item == "weed_bag"
end

local KioskLocationWarnings = {}

-- HH v6: FiveM config coordinates can arrive here as table, vector userdata,
-- vector3, or vector4 depending on runtime/build. Read the coordinates safely
-- instead of treating an unreadable vector as "player is not at the kiosk".
local function parseBusinessPoint(raw)
    if raw == nil then
        return nil
    end

    local ok, x, y, z = pcall(function()
        return tonumber(raw.x or raw[1]), tonumber(raw.y or raw[2]), tonumber(raw.z or raw[3])
    end)
    if not ok or not x or not y or not z then
        return nil
    end

    return vector3(x, y, z)
end

local function isNearCustomerPurchasePoint(src, businessCfg)
    local ped = GetPlayerPed(src)
    if not ped or ped <= 0 or not DoesEntityExist(ped) then
        return false, "invalid_player"
    end

    local playerCoords = GetEntityCoords(ped)
    -- Leave enough room for the player to pick a stock row from the NUI after
    -- stepping away from the target point, while still blocking remote purchases.
    local allowedDistance = math.max(10.0, (tonumber(businessCfg and (businessCfg.selfServeKioskDistance or businessCfg.kioskDistance)) or 2.0) + 2.0)
    local candidates = {
        businessCfg and businessCfg.selfServeKioskCoords,
        businessCfg and businessCfg.kioskCoords,
        businessCfg and businessCfg.tillCoords
    }

    local nearestDistance = nil
    local readablePoints = 0
    for _, raw in ipairs(candidates) do
        local point = parseBusinessPoint(raw)
        if point then
            readablePoints = readablePoints + 1
            local distance = #(playerCoords - point)
            nearestDistance = nearestDistance and math.min(nearestDistance, distance) or distance
            if distance <= allowedDistance then
                return true, "near_kiosk"
            end
        end
    end

    if readablePoints == 0 then
        local warningKey = tostring(businessCfg and businessCfg.id or "unknown")
        if KioskLocationWarnings[warningKey] ~= true then
            KioskLocationWarnings[warningKey] = true
            print(("[HH Businesses] WARNING: no server-readable purchase point for business '%s'; allowing till purchases until coordinates are configured/readable."):format(warningKey))
        end
        -- Preserve the original working till behavior rather than making the
        -- kiosk unusable when server-side coordinate data is not readable.
        return true, "no_readable_point"
    end

    return false, ("too_far:%.2f"):format(tonumber(nearestDistance) or -1.0)
end

local function getBusinessJobName(businessCfg)
    local jobName = toLower(businessCfg and businessCfg.jobName or "")
    if jobName == "" then
        return nil
    end
    if not (QBCore and QBCore.Shared and QBCore.Shared.Jobs and QBCore.Shared.Jobs[jobName]) then
        return nil
    end
    return jobName
end

local function getItemLabel(itemName)
    local key = tostring(itemName or "")
    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[key]
    if type(shared) == "table" and tostring(shared.label or "") ~= "" then
        return tostring(shared.label)
    end
    return key
end

local function getBusinessStaffGrade(businessCfg)
    return math.max(0, math.floor(tonumber(businessCfg and businessCfg.staffGrade or 0) or 0))
end

local function getBusinessOwnerGrade(businessCfg)
    local configured = math.max(0, math.floor(tonumber(businessCfg and businessCfg.ownerGrade) or -1))
    if configured >= 0 then
        return configured
    end
    local jobName = getBusinessJobName(businessCfg)
    local job = jobName and QBCore.Shared.Jobs[jobName] or nil
    local highest = 0
    if job and type(job.grades) == "table" then
        for gradeKey in pairs(job.grades) do
            local level = math.max(0, math.floor(tonumber(gradeKey) or 0))
            if level > highest then
                highest = level
            end
        end
    end
    return highest
end

local function canUseBusinessAdminPermission(src)
    if src == 0 then
        return true
    end
    if QBCore and QBCore.Functions and QBCore.Functions.HasPermission then
        local ok, allowed = pcall(function()
            return QBCore.Functions.HasPermission(src, 'admin')
                or QBCore.Functions.HasPermission(src, 'god')
                or QBCore.Functions.HasPermission(src, 'superadmin')
        end)
        if ok and allowed then
            return true
        end
    end
    if IsPlayerAceAllowed and (IsPlayerAceAllowed(src, 'hallowed_hills.admin') or IsPlayerAceAllowed(src, 'command.hhbizclearowner')) then
        return true
    end
    return false
end

local function copyTable(raw)
    local out = {}
    if type(raw) ~= "table" then
        return out
    end
    for k, v in pairs(raw) do
        out[k] = v
    end
    return out
end

local function getMetadataValueCaseInsensitive(info, ...)
    if type(info) ~= "table" then
        return nil
    end

    local keys = { ... }
    for _, rawKey in ipairs(keys) do
        local key = tostring(rawKey or "")
        if key ~= "" and info[key] ~= nil then
            return info[key]
        end
    end

    for rawKey, value in pairs(info) do
        local lowered = tostring(rawKey or ""):lower()
        for _, requested in ipairs(keys) do
            if lowered == tostring(requested or ""):lower() then
                return value
            end
        end
    end

    return nil
end

local function normalizeStrainKey(strainValue)
    local key = toLower(strainValue)
    if key == "" then
        return ""
    end
    if key:sub(1, 11) == "weed_brick_" then
        return "weed_" .. key:sub(12)
    end
    if key:sub(1, 5) == "weed_" then
        return key
    end
    return ""
end

local function normalizeTillItemMetadata(itemName, rawInfo)
    local meta = copyTable(type(rawInfo) == "table" and rawInfo or nil)
    if next(meta) == nil then
        return meta
    end

    local quality = tonumber(getMetadataValueCaseInsensitive(
        meta,
        "quality",
        "hh_quality",
        "hh_quality_percent",
        "sourceHybridQuality",
        "source_hybrid_quality",
        "sourceQuality",
        "source_quality"
    ))
    if quality then
        if quality < 1 then quality = 1 end
        if quality > 100 then quality = 100 end
        if meta.quality == nil then meta.quality = quality end
        if meta.hh_quality == nil then meta.hh_quality = quality end
    end

    local generation = tonumber(getMetadataValueCaseInsensitive(meta, "generation", "sourceGeneration", "source_generation", "hh_generation"))
    if generation then
        generation = math.max(1, math.floor(generation))
        if meta.generation == nil then meta.generation = generation end
    end

    local strainLabel = tostring(getMetadataValueCaseInsensitive(
        meta,
        "strain_name",
        "strainName",
        "strainLabel",
        "hh_strain_label",
        "brickLabel",
        "sourceBrickLabel",
        "source_brick_label",
        "hh_brick_label"
    ) or "")
    if strainLabel ~= "" then
        if meta.strain_name == nil or tostring(meta.strain_name) == "" then
            meta.strain_name = strainLabel
        end
        if meta.strainLabel == nil or tostring(meta.strainLabel) == "" then
            meta.strainLabel = strainLabel
        end
    end

    local strainRaw = tostring(getMetadataValueCaseInsensitive(
        meta,
        "strain_key",
        "strainKey",
        "strain",
        "source_strain",
        "sourceStrain",
        "brickType",
        "sourceBrickType",
        "source_brick_type",
        "hh_brick_type"
    ) or "")
    local normalized = normalizeStrainKey(strainRaw)
    if normalized ~= "" then
        if meta.strain_key == nil or tostring(meta.strain_key) == "" then
            meta.strain_key = normalized
        end
        if meta.strain == nil or tostring(meta.strain) == "" then
            meta.strain = normalized
        end
    end

    -- Preserve ounces when newer brick metadata stores only press-required/net-consumed values.
    if isWeedBrickItem(itemName) and tonumber(meta.ounces) == nil then
        local fallbackOz = tonumber(getMetadataValueCaseInsensitive(meta, "press_required_oz", "press_net_consumed_oz", "unit_oz", "total_ounces"))
        if fallbackOz and fallbackOz > 0 then
            meta.ounces = fallbackOz
            if meta.unit_oz == nil then
                meta.unit_oz = fallbackOz
            end
            if meta.total_ounces == nil then
                meta.total_ounces = fallbackOz
            end
        end
    end

    return meta
end

-- HH v5: seed stacks may use the generic price catalog row, but their UI
-- label must still identify the real strain carried by that item/metadata.
local function cleanWeedStrainDisplayLabel(rawLabel)
    local value = tostring(rawLabel or "")
    value = value:gsub("^%s+", ""):gsub("%s+$", "")
    value = value:gsub("%s+[Ss]eeds?$", "")
    value = value:gsub("%s+1[Oo][Zz]$", "")
    value = value:gsub("%s+[Uu]nprocessed.*$", "")
    return value
end

local function resolveWeedSeedDisplay(itemName, metadata)
    local key = toLower(itemName)
    if key ~= "weed_seeds" and key:sub(-5) ~= "_seed" then
        return nil, nil
    end

    local metaLabel = tostring(getMetadataValueCaseInsensitive(
        metadata,
        "strain_name",
        "strainName",
        "strainLabel",
        "strain_label",
        "hh_strain_label",
        "source_strain_label",
        "sourceStrainLabel"
    ) or "")
    local strainLabel = cleanWeedStrainDisplayLabel(metaLabel)

    if strainLabel == "" and key ~= "weed_seeds" then
        local sharedSeedLabel = getItemLabel(itemName)
        if sharedSeedLabel ~= tostring(itemName or "") then
            strainLabel = cleanWeedStrainDisplayLabel(sharedSeedLabel)
        end
    end

    if strainLabel == "" then
        local rawStrainKey = tostring(getMetadataValueCaseInsensitive(
            metadata,
            "strain_key",
            "strainKey",
            "strain",
            "source_strain",
            "sourceStrain"
        ) or "")
        local normalized = normalizeStrainKey(rawStrainKey)
        if normalized ~= "" then
            local flowerLabel = getItemLabel(normalized)
            if flowerLabel ~= normalized then
                strainLabel = cleanWeedStrainDisplayLabel(flowerLabel)
            end
        end
    end

    if strainLabel == "" and key ~= "weed_seeds" then
        local flowerItem = key:sub(1, #key - 5)
        local flowerLabel = getItemLabel(flowerItem)
        if flowerLabel ~= flowerItem then
            strainLabel = cleanWeedStrainDisplayLabel(flowerLabel)
        end
    end

    if key == "weed_seeds" and strainLabel == "" then
        -- Current qb-weed v40 compatibility seeds grow the configured default:
        -- OG Kush. These old generic stacks never carried a separate strain id.
        strainLabel = "OG Kush"
        return "OG Kush Seeds (Legacy Generic)", strainLabel
    end

    if strainLabel ~= "" then
        return strainLabel .. " Seeds", strainLabel
    end

    return "Weed Seeds", ""
end

local function getBrickVariantKeyFromMetadata(metadata)
    local raw = tostring(getMetadataValueCaseInsensitive(
        metadata,
        "brickType",
        "sourceBrickType",
        "source_brick_type",
        "hh_brick_type",
        "strain_key",
        "strainKey",
        "strain"
    ) or "")
    local key = toLower(raw)
    if key == "" then
        return ""
    end
    if key:sub(1, 11) == "weed_brick_" then
        return key
    end
    if key:sub(1, 5) == "weed_" then
        return "weed_brick_" .. key:sub(6)
    end
    return ""
end

local function isWeedPricedItem(itemName)
    local key = toLower(itemName)
    return key == "marijuana"
        or key == "weed_bag"
        or key == "weed_seeds"
        or key == "weed_brick"
        or key == "weed_wax"
        or key == "hh_wax"
        or key == "wax"
        or key == "joint"
        or key:sub(1, 5) == "weed_"
        or key:sub(1, 6) == "joint_"
        or key:sub(1, 11) == "weed_brick_"
end

local function buildCatalogItemMetadata(entry)
    local itemName = tostring(entry and entry.item or "")
    if itemName == "" or not isWeedPricedItem(itemName) then
        return nil
    end

    local info = copyTable(type(entry) == "table" and entry.metadata or nil)
    local strainKey = tostring(entry and (entry.strainKey or entry.strain_key or entry.strain) or "")
    if strainKey ~= "" and (info.strain_key == nil or tostring(info.strain_key) == "") then
        info.strain_key = strainKey
    end
    if info.quality == nil and tonumber(entry and entry.quality) then
        info.quality = tonumber(entry.quality)
    end
    if info.generation == nil and tonumber(entry and entry.generation) then
        info.generation = tonumber(entry.generation)
    end

    local exportState = GetResourceState('hh_drugs')
    if exportState == 'started' then
        local ok, metadata = pcall(function()
            return exports['hh_drugs']:BuildWeedMetadata(itemName, info)
        end)
        if ok and type(metadata) == "table" then
            return metadata
        end
    end

    return next(info) and info or nil
end

local getCatalogEntry

local function getCatalogEntryForInventoryItem(catalog, itemName, metadata)
    local key = toLower(itemName)
    local exact = getCatalogEntry(catalog, itemName)
    if exact then
        return exact
    end

    -- Current qb-weed / HH lab products often arrive as dynamic metadata items
    -- instead of one static catalog name. Treat them as buyback-compatible
    -- variants so the shop can buy/sell metadata batches without flattening them.
    if key == "marijuana" or key == "weed_bag" then
        return getCatalogEntry(catalog, "marijuana") or getCatalogEntry(catalog, "weed_bag")
    end

    if key == "weed_wax" or key == "hh_wax" or key == "wax" then
        return getCatalogEntry(catalog, "weed_wax") or getCatalogEntry(catalog, "hh_wax") or getCatalogEntry(catalog, "wax")
    end

    if key == "joint" or key:sub(1, 6) == "joint_" then
        return getCatalogEntry(catalog, "joint")
    end

    if key == "weed_seeds" or key:sub(-5) == "_seed" then
        return getCatalogEntry(catalog, "weed_seeds")
    end

    if isWeedBrickItem(itemName) then
        local variantKey = getBrickVariantKeyFromMetadata(metadata)
        if variantKey ~= "" then
            local byVariant = getCatalogEntry(catalog, variantKey)
            if byVariant then
                return byVariant
            end
        end

        local genericBrick = getCatalogEntry(catalog, "weed_brick")
        if genericBrick then
            return genericBrick
        end

        for _, entry in ipairs(catalog or {}) do
            if isWeedBrickItem(entry.item) then
                return entry
            end
        end
    end

    -- Accept qb-weed harvested flower and generated hybrid flower names, for example:
    -- weed_ogkush, weed_whitewidow, weed_whiteog, weed_whitewidow_x_ogkush.
    if key:sub(1, 5) == "weed_" and key:sub(-5) ~= "_seed" and not isWeedBrickItem(itemName) then
        return getCatalogEntry(catalog, "marijuana") or getCatalogEntry(catalog, "weed_bag")
    end

    return nil
end

local function resolveCatalogUnitPrice(entry, metadata, fallbackSell)
    local baseSell = math.max(0, math.floor(tonumber(fallbackSell or 0) or 0))
    local itemName = tostring(entry and entry.item or "")
    if itemName == "" or not isWeedPricedItem(itemName) then
        return baseSell
    end

    local exportState = GetResourceState('hh_drugs')
    if exportState == 'started' then
        local ok, pricing = pcall(function()
            return exports['hh_drugs']:ComputeWeedMetadataPrice(itemName, metadata or {})
        end)
        if ok and type(pricing) == "table" then
            local dynamicSell = math.max(0, math.floor(tonumber(pricing.sellPrice or 0) or 0))
            if dynamicSell > 0 then
                return dynamicSell
            end
        end
    end

    return baseSell
end

local function resolveCatalogUnitBuyPrice(entry, metadata, fallbackBuy)
    local baseBuy = math.max(0, math.floor(tonumber(fallbackBuy or 0) or 0))
    local itemName = tostring(entry and entry.item or "")
    if itemName == "" or not isWeedPricedItem(itemName) then
        return baseBuy
    end

    local exportState = GetResourceState('hh_drugs')
    if exportState == 'started' then
        local ok, pricing = pcall(function()
            return exports['hh_drugs']:ComputeWeedMetadataPrice(itemName, metadata or {})
        end)
        if ok and type(pricing) == "table" then
            local dynamicBuy = math.max(0, math.floor(tonumber(pricing.buyPrice or 0) or 0))
            if dynamicBuy > 0 then
                return dynamicBuy
            end
        end
    end

    return baseBuy
end

local function normalizeCatalogEntry(raw)
    local item = tostring(raw and raw.item or "")
    if item == "" then
        return nil
    end
    return {
        item = item,
        label = tostring(raw.label or item),
        buyPrice = math.max(0, math.floor(tonumber(raw.buyPrice or 0) or 0)),
        sellPrice = math.max(0, math.floor(tonumber(raw.sellPrice or 0) or 0)),
        maxOrder = math.max(1, math.floor(tonumber(raw.maxOrder or 100) or 100)),
        metadata = copyTable(type(raw and raw.metadata) == "table" and raw.metadata or nil),
        strainKey = tostring(raw and (raw.strainKey or raw.strain_key or raw.strain) or ""),
        quality = tonumber(raw and raw.quality),
        generation = tonumber(raw and raw.generation)
    }
end

local function normalizeCatalog(rawCatalog)
    local out = {}
    for _, raw in ipairs(type(rawCatalog) == "table" and rawCatalog or {}) do
        local entry = normalizeCatalogEntry(raw)
        if entry then
            out[#out + 1] = entry
        end
    end
    return out
end

local function ensureBusinessCatalogEntries(catalog, businessCfg)
    local out = {}
    for _, entry in ipairs(type(catalog) == "table" and catalog or {}) do
        out[#out + 1] = entry
    end

    local businessId = toLower(businessCfg and businessCfg.id or "")
    if businessId == "weed_shop" then
        local hasBrickEntry = false
        local hasPackagingEntry = false
        local hasMarijuanaEntry = false
        -- Wax can exist under more than one item id across the HH/qb-weed chain.
        -- Track each alias separately; one wax catalog row must not hide another
        -- item id already stored in the shop database.
        local hasWeedWaxEntry = false
        local hasHHWaxEntry = false
        local hasLegacyWaxEntry = false
        local hasJointEntry = false
        local weedBagTemplate = nil
        for _, entry in ipairs(out) do
            local itemKey = toLower(entry and entry.item or "")
            if isWeedBrickItem(entry and entry.item) then
                hasBrickEntry = true
            end
            if itemKey == "weed_bag" and not weedBagTemplate then
                weedBagTemplate = entry
            end
            if itemKey == "marijuana" then
                hasMarijuanaEntry = true
            end
            if itemKey == "weed_wax" then
                hasWeedWaxEntry = true
            elseif itemKey == "hh_wax" then
                hasHHWaxEntry = true
            elseif itemKey == "wax" then
                hasLegacyWaxEntry = true
            end
            if itemKey == "joint" then
                hasJointEntry = true
            end
            if itemKey == PACKAGING_BAG_ITEM then
                hasPackagingEntry = true
            end
        end

        if not hasMarijuanaEntry then
            out[#out + 1] = {
                item = "marijuana",
                label = "Marijuana",
                buyPrice = 1,   -- Dynamic metadata pricing overrides this.
                sellPrice = 1,
                maxOrder = 2500,
                metadata = {},
                strainKey = "",
                quality = nil,
                generation = nil,
                virtual = true
            }
        end

        local function addVirtualWaxEntry(itemName)
            out[#out + 1] = {
                item = itemName,
                label = "Weed Wax",
                buyPrice = 1,   -- Dynamic metadata pricing overrides this.
                sellPrice = 1,
                maxOrder = 1200,
                metadata = {},
                strainKey = "",
                quality = nil,
                generation = nil,
                virtual = true
            }
        end

        -- Keep all wax aliases valid for existing saved store stock. Previously,
        -- a configured hh_wax/wax row suppressed weed_wax, causing displayed
        -- weed_wax batches to fail with "Invalid stock item" on withdrawal.
        if not hasWeedWaxEntry then
            addVirtualWaxEntry("weed_wax")
        end
        if not hasHHWaxEntry then
            addVirtualWaxEntry("hh_wax")
        end
        if not hasLegacyWaxEntry then
            addVirtualWaxEntry("wax")
        end

        if not hasJointEntry then
            out[#out + 1] = {
                item = "joint",
                label = "Joint",
                buyPrice = 1,   -- Dynamic metadata pricing overrides this.
                sellPrice = 1,
                maxOrder = 2500,
                metadata = {},
                strainKey = "",
                quality = nil,
                generation = nil,
                virtual = true
            }
        end

        if not hasBrickEntry then
            out[#out + 1] = {
                item = "weed_brick",
                label = "Weed Brick",
                buyPrice = 1,   -- Dynamic metadata pricing overrides this.
                sellPrice = 0,  -- Buyback-only by default unless configured.
                maxOrder = 1,
                metadata = {},
                strainKey = "",
                quality = nil,
                generation = nil,
                virtual = true
            }
        end

        if not hasPackagingEntry then
            local fallbackBuy = math.max(1, math.floor(tonumber(weedBagTemplate and weedBagTemplate.buyPrice) or 2))
            local fallbackMaxOrder = math.max(1, math.floor(tonumber(weedBagTemplate and weedBagTemplate.maxOrder) or 2000))
            out[#out + 1] = {
                item = PACKAGING_BAG_ITEM,
                label = "Weed Bag (Empty)",
                buyPrice = fallbackBuy,
                sellPrice = 0,
                maxOrder = fallbackMaxOrder,
                metadata = {},
                strainKey = "",
                quality = nil,
                generation = nil,
                virtual = true
            }
        end
    end

    return out
end

getCatalogEntry = function(catalog, itemName)
    local key = tostring(itemName or "")
    for _, entry in ipairs(catalog or {}) do
        if tostring(entry.item) == key then
            return entry
        end
    end
    return nil
end

getInventoryItemsWithSlots = function(player)
    local out = {}
    local items = player and player.PlayerData and player.PlayerData.items or nil
    if type(items) ~= "table" then
        return out
    end

    for slotKey, entry in pairs(items) do
        if type(entry) == "table" then
            local itemName = tostring(entry.name or "")
            local amount = math.max(0, math.floor(tonumber(entry.amount or entry.count) or 0))
            local slot = tonumber(entry.slot) or tonumber(slotKey) or 0
            if itemName ~= "" and amount > 0 and slot > 0 then
                out[#out + 1] = {
                    name = itemName,
                    amount = amount,
                    slot = slot,
                    info = copyTable(type(entry.info) == "table" and entry.info or nil)
                }
            end
        end
    end

    table.sort(out, function(a, b)
        return tonumber(a.slot or 0) < tonumber(b.slot or 0)
    end)
    return out
end

local function findInventorySlotEntry(player, itemName, slot)
    local targetItem = tostring(itemName or "")
    local targetSlot = tonumber(slot)
    if targetItem == "" or not targetSlot then
        return nil
    end
    for _, row in ipairs(getInventoryItemsWithSlots(player)) do
        if row.name == targetItem and tonumber(row.slot) == targetSlot then
            return row
        end
    end
    return nil
end

local function buildSellableInventoryRows(player, catalog)
    local rows = {}
    local inventory = getInventoryItemsWithSlots(player)
    if #inventory == 0 then
        return rows
    end

    for _, inv in ipairs(inventory) do
        local metadata = normalizeTillItemMetadata(inv.name, inv.info)
        local entry = getCatalogEntryForInventoryItem(catalog, inv.name, metadata)
        local unitPrice = 0
        if entry then
            unitPrice = resolveCatalogUnitBuyPrice(entry, metadata, entry.buyPrice)
        end

        if entry and math.max(0, math.floor(tonumber(entry.buyPrice) or 0)) > 0 then
            if unitPrice > 0 then
                local retailUnitPrice = resolveCatalogUnitPrice(entry, metadata, entry.sellPrice)
                if retailUnitPrice < 0 then
                    retailUnitPrice = 0
                end
                local bagSize = tostring(metadata.bag_size_label or metadata.bag_size or "")
                local strain = tostring(
                    metadata.brickLabel
                    or metadata.sourceBrickLabel
                    or metadata.hh_brick_label
                    or metadata.strain_name
                    or metadata.strainLabel
                    or metadata.hh_strain_label
                    or metadata.strain_key
                    or metadata.strain
                    or ""
                )
                local quality = tonumber(metadata.hh_quality or metadata.hh_quality_percent or metadata.quality or metadata.sourceHybridQuality or metadata.source_hybrid_quality)
                local seedDisplayLabel, seedStrain = resolveWeedSeedDisplay(inv.name, metadata)
                if seedDisplayLabel then
                    strain = seedStrain or strain
                end
                rows[#rows + 1] = {
                    item = inv.name,
                    label = seedDisplayLabel or tostring(entry.label or inv.name),
                    slot = tonumber(inv.slot) or 0,
                    amount = math.max(1, math.floor(tonumber(inv.amount) or 1)),
                    unitPrice = unitPrice,
                    totalPrice = unitPrice * math.max(1, math.floor(tonumber(inv.amount) or 1)),
                    retailUnitPrice = retailUnitPrice,
                    retailTotalPrice = retailUnitPrice * math.max(1, math.floor(tonumber(inv.amount) or 1)),
                    bagSize = bagSize,
                    strain = strain,
                    quality = quality,
                    metadata = metadata
                }
            end
        end
    end

    return rows
end

local function normalizeStock(raw)
    local out = {}
    if type(raw) ~= "table" then
        return out
    end
    for itemName, amount in pairs(raw) do
        local item = tostring(itemName or "")
        local count = math.max(0, math.floor(tonumber(amount) or 0))
        if item ~= "" and count > 0 then
            out[item] = count
        end
    end
    return out
end

local function normalizeStockBatches(raw)
    local out = {}
    if type(raw) ~= "table" then
        return out
    end
    for itemName, rows in pairs(raw) do
        local item = tostring(itemName or "")
        if item ~= "" and type(rows) == "table" then
            local list = {}
            for _, row in ipairs(rows) do
                if type(row) == "table" then
                    local count = math.max(0, math.floor(tonumber(row.count or row.amount) or 0))
                    if count > 0 then
                        list[#list + 1] = {
                            count = count,
                            metadata = copyTable(type(row.metadata) == "table" and row.metadata or nil)
                        }
                    end
                end
            end
            if #list > 0 then
                out[item] = list
            end
        end
    end
    return out
end

local function stockPayloadFromJson(raw)
    local decoded = decodeJson(raw, {})
    if type(decoded) ~= "table" then
        return { stock = {}, stockBatches = {} }
    end

    if type(decoded.stock) == "table" or type(decoded.stockBatches) == "table" then
        return {
            stock = normalizeStock(decoded.stock),
            stockBatches = normalizeStockBatches(decoded.stockBatches)
        }
    end

    return {
        stock = normalizeStock(decoded),
        stockBatches = {}
    }
end

local function addStockBatch(stockBatches, itemName, amount, metadata)
    if type(stockBatches) ~= "table" then
        return
    end
    local item = tostring(itemName or "")
    local qty = math.max(0, math.floor(tonumber(amount) or 0))
    if item == "" or qty < 1 then
        return
    end

    local list = stockBatches[item]
    if type(list) ~= "table" then
        list = {}
        stockBatches[item] = list
    end

    list[#list + 1] = {
        count = qty,
        metadata = copyTable(type(metadata) == "table" and metadata or nil)
    }
end

local function summarizeStockVariants(catalog, stock, stockBatches)
    local out = {}
    if type(stockBatches) ~= "table" then
        return out
    end

    for itemName, rows in pairs(stockBatches) do
        local totalInStock = math.max(0, math.floor(tonumber(type(stock) == "table" and stock[itemName] or 0) or 0))
        if totalInStock > 0 and type(rows) == "table" then
            for idx, row in ipairs(rows) do
                local count = math.max(0, math.floor(tonumber(type(row) == "table" and row.count or 0) or 0))
                if count > 0 then
                    local metadata = normalizeTillItemMetadata(itemName, type(row) == "table" and row.metadata or nil)
                    local entry = getCatalogEntryForInventoryItem(catalog, itemName, metadata) or getCatalogEntry(catalog, itemName)
                    local label = tostring((entry and entry.label) or getItemLabel(itemName) or itemName)
                    local seedDisplayLabel, seedStrain = resolveWeedSeedDisplay(itemName, metadata)
                    if seedDisplayLabel then
                        label = seedDisplayLabel
                    end
                    local unitPrice = resolveCatalogUnitPrice(entry or { item = itemName, sellPrice = 0 }, metadata, entry and entry.sellPrice or 0)
                    out[#out + 1] = {
                        item = itemName,
                        batchIndex = idx,
                        count = count,
                        label = label,
                        unitPrice = unitPrice,
                        strain = seedStrain or tostring(
                            metadata.strain_name
                            or metadata.strainLabel
                            or metadata.hh_strain_label
                            or metadata.brickLabel
                            or metadata.sourceBrickLabel
                            or metadata.strain_key
                            or metadata.strain
                            or ""
                        ),
                        quality = tonumber(metadata.hh_quality or metadata.hh_quality_percent or metadata.quality),
                        metadata = metadata
                    }
                end
            end
        end
    end

    table.sort(out, function(a, b)
        if tostring(a.item or "") == tostring(b.item or "") then
            return math.floor(tonumber(a.batchIndex) or 0) < math.floor(tonumber(b.batchIndex) or 0)
        end
        return tostring(a.item or "") < tostring(b.item or "")
    end)

    return out
end

local function buildStockWithdrawalPlan(state, itemName, qty, defaultMetadata, preferredBatchIndex)
    local item = tostring(itemName or "")
    local requestQty = math.max(1, math.floor(tonumber(qty) or 0))
    local available = math.max(0, math.floor(tonumber(type(state.stock) == "table" and state.stock[item] or 0) or 0))
    if item == "" or requestQty < 1 or available < requestQty then
        return nil
    end

    local batches = normalizeStockBatches(type(state.stockBatches) == "table" and state.stockBatches or nil)
    local list = type(batches[item]) == "table" and batches[item] or {}
    local updated = {}
    for _, row in ipairs(list) do
        updated[#updated + 1] = {
            count = math.max(0, math.floor(tonumber(row.count) or 0)),
            metadata = copyTable(type(row.metadata) == "table" and row.metadata or nil)
        }
    end

    local plan = {}
    local remaining = requestQty
    local preferred = tonumber(preferredBatchIndex)

    local function takeFromIndex(i)
        if remaining < 1 then
            return
        end
        local row = updated[i]
        if type(row) ~= "table" then
            return
        end
        local rowCount = math.max(0, math.floor(tonumber(row.count) or 0))
        if rowCount < 1 then
            return
        end
        local take = math.min(rowCount, remaining)
        if take > 0 then
            plan[#plan + 1] = {
                count = take,
                metadata = normalizeTillItemMetadata(item, row.metadata)
            }
            row.count = rowCount - take
            remaining = remaining - take
        end
    end

    if preferred and preferred > 0 then
        takeFromIndex(preferred)
    end

    for idx = 1, #updated do
        if remaining < 1 then
            break
        end
        if not preferred or idx ~= preferred then
            takeFromIndex(idx)
        end
    end

    if remaining > 0 then
        plan[#plan + 1] = {
            count = remaining,
            metadata = normalizeTillItemMetadata(item, defaultMetadata)
        }
        remaining = 0
    end

    local compact = {}
    for _, row in ipairs(updated) do
        local rowCount = math.max(0, math.floor(tonumber(row.count) or 0))
        if rowCount > 0 then
            compact[#compact + 1] = {
                count = rowCount,
                metadata = copyTable(type(row.metadata) == "table" and row.metadata or nil)
            }
        end
    end

    return {
        item = item,
        qty = requestQty,
        chunks = plan,
        updatedBatches = compact
    }
end

local function getStockUsed(stock)
    local used = 0
    for _, amount in pairs(stock or {}) do
        used = used + math.max(0, math.floor(tonumber(amount) or 0))
    end
    return used
end

local function getDistanceBetweenPlayers(srcA, srcB)
    local pedA = GetPlayerPed(srcA)
    local pedB = GetPlayerPed(srcB)
    if not pedA or pedA == 0 or not pedB or pedB == 0 then
        return nil
    end
    if not DoesEntityExist(pedA) or not DoesEntityExist(pedB) then
        return nil
    end
    local posA = GetEntityCoords(pedA)
    local posB = GetEntityCoords(pedB)
    return #(posA - posB)
end

local function canChargePlayer(player, amount, preferred)
    if not player or amount < 1 then
        return nil
    end
    local preferredType = tostring(preferred or "bank")
    local tryOrder = { preferredType }
    if preferredType ~= "cash" then
        tryOrder[#tryOrder + 1] = "cash"
    end
    if preferredType ~= "bank" then
        tryOrder[#tryOrder + 1] = "bank"
    end

    for _, moneyType in ipairs(tryOrder) do
        local ok = player.Functions.RemoveMoney(moneyType, amount, ("hh-business-charge-%s"):format(moneyType))
        if ok then
            return moneyType
        end
    end

    return nil
end

local function getOnlinePlayers()
    if QBCore and QBCore.Functions and QBCore.Functions.GetPlayers then
        local players = QBCore.Functions.GetPlayers()
        if type(players) == "table" then
            return players
        end
    end
    local players = {}
    for _, playerId in ipairs(GetPlayers()) do
        players[#players + 1] = tonumber(playerId) or 0
    end
    return players
end

local function isBusinessStaff(citizenid, businessCfg, src)
    if not citizenid or citizenid == "" then
        return false
    end
    local jobName = getBusinessJobName(businessCfg)
    if jobName then
        local player = (src and getPlayer(src)) or QBCore.Functions.GetPlayerByCitizenId(citizenid)
        if player and player.PlayerData and player.PlayerData.job and toLower(player.PlayerData.job.name) == jobName then
            return true
        end
    end
    for _, id in ipairs(type(businessCfg and businessCfg.staffCitizenIds) == "table" and businessCfg.staffCitizenIds or {}) do
        if tostring(id) == citizenid then
            return true
        end
    end
    return false
end

local function initDatabase()
    if DatabaseReady then
        return true
    end
    if not (MySQL and MySQL.query and MySQL.query.await) then
        return false
    end

    local ok = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `business_id` VARCHAR(64) NOT NULL,
                `owner_citizenid` VARCHAR(64) NULL,
                `balance` BIGINT NOT NULL DEFAULT 0,
                `stock_json` LONGTEXT NULL,
                `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
                `updated_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (`business_id`)
            )
        ]]):format(BUSINESS_TABLE))
    end)
    DatabaseReady = ok
    return ok
end

local function ensureBusinessState(businessId)
    local key = tostring(businessId or "")
    if key == "" then
        return nil
    end

    local cached = BusinessCache[key]
    if cached then
        return cached
    end
    if not initDatabase() then
        return nil
    end

    local businessCfg = getBusinessConfigById(key)
    if not businessCfg then
        return nil
    end

    local ownerFromConfig = tostring(businessCfg.ownerCitizenId or "")
    if ownerFromConfig == "" then
        ownerFromConfig = nil
    end

    local row = MySQL.single.await(("SELECT business_id, owner_citizenid, balance, stock_json FROM `%s` WHERE business_id = ? LIMIT 1"):format(BUSINESS_TABLE), { key })
    if not row then
        local newState = {
            businessId = key,
            ownerCitizenId = ownerFromConfig,
            balance = 0,
            stock = {},
            stockBatches = {}
        }
        MySQL.insert.await(("INSERT INTO `%s` (business_id, owner_citizenid, balance, stock_json) VALUES (?,?,?,?)"):format(BUSINESS_TABLE), {
            key,
            newState.ownerCitizenId,
            0,
            encodeJson({ stock = newState.stock, stockBatches = newState.stockBatches })
        })
        BusinessCache[key] = newState
        return newState
    end

    local stockPayload = stockPayloadFromJson(row.stock_json)
    local state = {
        businessId = key,
        ownerCitizenId = tostring(row.owner_citizenid or ""),
        balance = math.max(0, math.floor(tonumber(row.balance) or 0)),
        stock = stockPayload.stock,
        stockBatches = stockPayload.stockBatches
    }

    if state.ownerCitizenId == "" and ownerFromConfig then
        state.ownerCitizenId = ownerFromConfig
        MySQL.update.await(("UPDATE `%s` SET owner_citizenid = ? WHERE business_id = ?"):format(BUSINESS_TABLE), {
            state.ownerCitizenId, key
        })
    end

    BusinessCache[key] = state
    return state
end

local function saveBusinessState(state)
    if not state or not state.businessId or state.businessId == "" then
        return false
    end
    if not initDatabase() then
        return false
    end

    state.balance = math.max(0, math.floor(tonumber(state.balance) or 0))
    state.stock = normalizeStock(state.stock)
    state.stockBatches = normalizeStockBatches(state.stockBatches)

    local ok = pcall(function()
        MySQL.update.await(("UPDATE `%s` SET owner_citizenid = ?, balance = ?, stock_json = ? WHERE business_id = ?"):format(BUSINESS_TABLE), {
            (state.ownerCitizenId and state.ownerCitizenId ~= "" and state.ownerCitizenId) or nil,
            state.balance,
            encodeJson({ stock = state.stock, stockBatches = state.stockBatches }),
            state.businessId
        })
    end)
    if ok then
        BusinessCache[state.businessId] = state
    end
    return ok
end

local function getBusinessCapacity(businessCfg)
    local cfg = getConfig()
    local fallback = math.max(1, math.floor(tonumber(cfg and cfg.DefaultStockCapacity or 500) or 500))
    return math.max(1, math.floor(tonumber(businessCfg and businessCfg.stockCapacity or fallback) or fallback))
end

local function getBusinessMoneyType()
    local cfg = getConfig()
    local moneyType = tostring(cfg and cfg.MoneyType or "bank")
    if moneyType == "" then
        moneyType = "bank"
    end
    return moneyType
end

local function getOrderLeadTimeMs(businessCfg)
    local cfg = getConfig()
    local globalMs = math.max(0, math.floor(tonumber(cfg and cfg.OrderLeadTimeMs or 0) or 0))
    return math.max(0, math.floor(tonumber(businessCfg and businessCfg.orderLeadTimeMs or globalMs) or globalMs))
end

local function canOrderCatalogItem(businessCfg, itemName)
    local biz = toLower(businessCfg and businessCfg.id or "")
    local item = toLower(itemName)
    if biz == "weed_shop" then
        return item == PACKAGING_BAG_ITEM or item == "weed_seeds"
    end
    return true
end

local function isOwnerOrStaff(src, state, businessCfg)
    local citizenid = getCitizenId(src)
    if not citizenid or citizenid == "" then
        return false
    end
    if state and tostring(state.ownerCitizenId or "") ~= "" and tostring(state.ownerCitizenId) == citizenid then
        return true
    end
    return isBusinessStaff(citizenid, businessCfg, src)
end

local function makeTillSnapshot(src, state, businessCfg)
    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    for _, entry in ipairs(catalog) do
        local metadata = buildCatalogItemMetadata(entry)
        local dynamicSell = resolveCatalogUnitPrice(entry, metadata, entry.sellPrice)
        if dynamicSell > 0 then
            entry.sellPrice = dynamicSell
        end
    end
    local stock = normalizeStock(state.stock)
    local stockBatches = normalizeStockBatches(state.stockBatches)
    local stockUsed = getStockUsed(stock)
    local capacity = getBusinessCapacity(businessCfg)
    local ownerCitizenId = tostring(state.ownerCitizenId or "")
    local cid = getCitizenId(src) or ""
    return {
        businessId = state.businessId,
        label = tostring(businessCfg.label or state.businessId),
        jobName = getBusinessJobName(businessCfg),
        ownerCitizenId = ownerCitizenId,
        isOwner = ownerCitizenId ~= "" and ownerCitizenId == cid,
        isStaff = isBusinessStaff(cid, businessCfg, src),
        stock = stock,
        stockBatches = stockBatches,
        stockVariants = summarizeStockVariants(catalog, stock, stockBatches),
        stockUsed = stockUsed,
        stockCapacity = capacity,
        catalog = catalog,
        purchaseEnabled = (getConfig() and getConfig().PurchaseEnabled) == true,
        purchasePrice = math.max(0, math.floor(tonumber(businessCfg.purchasePrice or 0) or 0))
    }
end

QBCore.Functions.CreateCallback('hh_business:server:getTillData', function(src, cb, businessId)
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        cb(nil)
        return
    end
    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        cb(nil)
        return
    end
    local state = ensureBusinessState(businessId)
    if not state then
        cb(nil)
        return
    end
    cb(makeTillSnapshot(src, state, businessCfg))
end)

QBCore.Functions.CreateCallback('hh_business:server:getManageData', function(src, cb, businessId)
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        cb(nil)
        return
    end
    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        cb(nil)
        return
    end
    local state = ensureBusinessState(businessId)
    if not state then
        cb(nil)
        return
    end
    local snap = makeTillSnapshot(src, state, businessCfg)
    local player = getPlayer(src)
    local playerJob = player and player.PlayerData and player.PlayerData.job or nil
    local jobName = getBusinessJobName(businessCfg)
    local canManageEmployees = false
    if snap.isOwner then
        canManageEmployees = true
    elseif jobName and playerJob and toLower(playerJob.name) == jobName and playerJob.isboss == true then
        canManageEmployees = true
    end
    snap.balance = math.max(0, math.floor(tonumber(state.balance) or 0))
    snap.orderLeadTimeMs = getOrderLeadTimeMs(businessCfg)
    snap.canManageEmployees = canManageEmployees
    snap.staffGrade = getBusinessStaffGrade(businessCfg)
    snap.ownerGrade = getBusinessOwnerGrade(businessCfg)
    cb(snap)
end)

local function setBusinessJobForCitizen(citizenid, businessCfg, grade)
    local cid = tostring(citizenid or "")
    if cid == "" then
        return false, "invalid_citizenid"
    end
    local jobName = getBusinessJobName(businessCfg)
    if not jobName then
        return false, "job_not_configured"
    end
    local targetGrade = math.max(0, math.floor(tonumber(grade) or 0))
    local online = QBCore.Functions.GetPlayerByCitizenId(cid)
    if online then
        local ok = online.Functions.SetJob(jobName, targetGrade)
        if not ok then
            return false, "set_job_failed"
        end
        return true, "online"
    end
    local offline = QBCore.Functions.GetOfflinePlayerByCitizenId(cid)
    if not offline then
        return false, "player_not_found"
    end
    local ok = offline.Functions.SetJob(jobName, targetGrade)
    if not ok then
        return false, "set_job_failed"
    end
    offline.Functions.Save()
    return true, "offline"
end

local function setUnemployedForCitizen(citizenid)
    local cid = tostring(citizenid or "")
    if cid == "" then
        return false, "invalid_citizenid"
    end
    local online = QBCore.Functions.GetPlayerByCitizenId(cid)
    if online then
        local ok = online.Functions.SetJob("unemployed", 0)
        if not ok then
            return false, "set_job_failed"
        end
        return true, "online"
    end
    local offline = QBCore.Functions.GetOfflinePlayerByCitizenId(cid)
    if not offline then
        return false, "player_not_found"
    end
    local ok = offline.Functions.SetJob("unemployed", 0)
    if not ok then
        return false, "set_job_failed"
    end
    offline.Functions.Save()
    return true, "offline"
end

local function setBusinessEmployeeGrade(citizenid, businessCfg, grade)
    local targetGrade = math.max(0, math.floor(tonumber(grade) or getBusinessStaffGrade(businessCfg)))
    return setBusinessJobForCitizen(citizenid, businessCfg, targetGrade)
end

local function resolveCitizenIdFromIdentifier(rawIdentifier)
    local identifier = tostring(rawIdentifier or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if identifier == "" then
        return nil, "empty_identifier"
    end

    local maybeSrc = tonumber(identifier)
    if maybeSrc and maybeSrc > 0 then
        local targetById = getPlayer(maybeSrc)
        if targetById and targetById.PlayerData then
            return tostring(targetById.PlayerData.citizenid or ""), ("serverid:%d"):format(maybeSrc)
        end
    end

    local targetByCid = QBCore.Functions.GetPlayerByCitizenId(identifier)
    if targetByCid and targetByCid.PlayerData then
        return tostring(targetByCid.PlayerData.citizenid or ""), "citizenid-online"
    end

    local needle = toLower(identifier)
    for _, src in ipairs(getOnlinePlayers()) do
        local p = getPlayer(src)
        local ci = p and p.PlayerData and p.PlayerData.charinfo or nil
        if ci then
            local full = ("%s %s"):format(tostring(ci.firstname or ""), tostring(ci.lastname or "")):gsub("^%s+", ""):gsub("%s+$", "")
            if toLower(full) == needle then
                return tostring(p.PlayerData.citizenid or ""), ("name:%s"):format(full)
            end
        end
    end

    local row = MySQL.single.await('SELECT citizenid FROM players WHERE citizenid = ? LIMIT 1', { identifier })
    if row and tostring(row.citizenid or "") ~= "" then
        return tostring(row.citizenid), "citizenid-offline"
    end

    return nil, "not_found"
end

local function canManageBusinessEmployees(src, state, businessCfg)
    local player = getPlayer(src)
    if not player or not player.PlayerData then
        return false
    end
    local cid = tostring(player.PlayerData.citizenid or "")
    if cid ~= "" and tostring(state.ownerCitizenId or "") == cid then
        return true
    end
    local jobName = getBusinessJobName(businessCfg)
    if not jobName then
        return false
    end
    local job = player.PlayerData.job
    return job and toLower(job.name) == jobName and job.isboss == true
end

QBCore.Functions.CreateCallback('hh_business:server:getSellableProducts', function(src, cb, businessId)
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        cb(nil)
        return
    end

    local player = getPlayer(src)
    if not player then
        cb(nil)
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        cb(nil)
        return
    end

    local state = ensureBusinessState(businessId)
    if not state then
        cb(nil)
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local rows = buildSellableInventoryRows(player, catalog)

    cb({
        businessId = state.businessId,
        label = tostring(businessCfg.label or state.businessId),
        balance = math.max(0, math.floor(tonumber(state.balance) or 0)),
        stockUsed = getStockUsed(state.stock),
        stockCapacity = getBusinessCapacity(businessCfg),
        items = rows
    })
end)

RegisterNetEvent('hh_business:server:purchaseBusiness', function(businessId)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end
    if cfg.PurchaseEnabled ~= true then
        TriggerClientEvent('QBCore:Notify', src, "Business purchasing is disabled.", "error")
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business id.", "error")
        return
    end

    local state = ensureBusinessState(businessId)
    if not state then
        TriggerClientEvent('QBCore:Notify', src, "Business state unavailable.", "error")
        return
    end

    if tostring(state.ownerCitizenId or "") ~= "" then
        TriggerClientEvent('QBCore:Notify', src, "This business is already owned.", "error")
        return
    end

    local price = math.max(0, math.floor(tonumber(businessCfg.purchasePrice or 0) or 0))
    local moneyType = getBusinessMoneyType()
    if price > 0 then
        local paid = player.Functions.RemoveMoney(moneyType, price, ("hh-business-purchase-%s"):format(tostring(businessCfg.id or "")))
        if not paid then
            TriggerClientEvent('QBCore:Notify', src, ("Not enough money. Need $%d"):format(price), "error")
            return
        end
    end

    state.ownerCitizenId = citizenid
    if not saveBusinessState(state) then
        if price > 0 then
            player.Functions.AddMoney(moneyType, price, ("hh-business-purchase-refund-%s"):format(tostring(businessCfg.id or "")))
        end
        TriggerClientEvent('QBCore:Notify', src, "Failed to save business ownership. Refunded.", "error")
        return
    end

    local ownerGrade = getBusinessOwnerGrade(businessCfg)
    local assigned, assignedReason = false, "unknown"
    local ownerJobName = getBusinessJobName(businessCfg)
    if ownerJobName and player and player.Functions and player.Functions.SetJob then
        assigned = player.Functions.SetJob(ownerJobName, ownerGrade) == true
        assignedReason = assigned and "online-direct" or "online-direct-failed"
    end
    if not assigned then
        assigned, assignedReason = setBusinessJobForCitizen(citizenid, businessCfg, ownerGrade)
    end
    if assigned then
        TriggerClientEvent('QBCore:Notify', src, ("You now own %s and were assigned to %s job grade %d"):format(
            tostring(businessCfg.label or businessCfg.id),
            tostring(getBusinessJobName(businessCfg) or "business"),
            ownerGrade
        ), "success")
    else
        TriggerClientEvent('QBCore:Notify', src, ("You now own %s"):format(tostring(businessCfg.label or businessCfg.id)), "success")
        print(("[HH Business] Could not auto-assign owner job for %s (%s): %s"):format(
            tostring(citizenid),
            tostring(businessId),
            tostring(assignedReason or "unknown")
        ))
    end
end)

RegisterNetEvent('hh_business:server:hireEmployee', function(businessId, targetIdentifier, targetGrade)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end
    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end
    if not canManageBusinessEmployees(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to manage employees here.", "error")
        return
    end
    local resolvedCitizenId, resolvedBy = resolveCitizenIdFromIdentifier(targetIdentifier)
    if not resolvedCitizenId or resolvedCitizenId == "" then
        TriggerClientEvent('QBCore:Notify', src, "Could not find that player (use server ID, online name, or citizenid).", "error")
        return
    end
    local grade = math.max(0, math.floor(tonumber(targetGrade) or getBusinessStaffGrade(businessCfg)))
    local ok, reason = setBusinessJobForCitizen(resolvedCitizenId, businessCfg, grade)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to hire employee: %s"):format(tostring(reason or "unknown")), "error")
        return
    end
    TriggerClientEvent('QBCore:Notify', src, ("Employee hired (%s) grade %d via %s"):format(resolvedCitizenId, grade, tostring(resolvedBy or "resolver")), "success")
end)

RegisterNetEvent('hh_business:server:fireEmployee', function(businessId, targetIdentifier)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end
    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end
    if not canManageBusinessEmployees(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to manage employees here.", "error")
        return
    end
    local resolvedCitizenId, resolvedBy = resolveCitizenIdFromIdentifier(targetIdentifier)
    if not resolvedCitizenId or resolvedCitizenId == "" then
        TriggerClientEvent('QBCore:Notify', src, "Could not find that player (use server ID, online name, or citizenid).", "error")
        return
    end
    local ownerCid = tostring(state.ownerCitizenId or "")
    if ownerCid ~= "" and ownerCid == resolvedCitizenId then
        TriggerClientEvent('QBCore:Notify', src, "You cannot fire the current business owner.", "error")
        return
    end
    local ok, reason = setUnemployedForCitizen(resolvedCitizenId)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to fire employee: %s"):format(tostring(reason or "unknown")), "error")
        return
    end
    TriggerClientEvent('QBCore:Notify', src, ("Employee removed (%s) via %s"):format(resolvedCitizenId, tostring(resolvedBy or "resolver")), "success")
end)

RegisterNetEvent('hh_business:server:setEmployeeGrade', function(businessId, targetIdentifier, targetGrade)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end
    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end
    if not canManageBusinessEmployees(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to manage employees here.", "error")
        return
    end
    local resolvedCitizenId, resolvedBy = resolveCitizenIdFromIdentifier(targetIdentifier)
    if not resolvedCitizenId or resolvedCitizenId == "" then
        TriggerClientEvent('QBCore:Notify', src, "Could not find that player (use server ID, online name, or citizenid).", "error")
        return
    end
    local ownerCid = tostring(state.ownerCitizenId or "")
    if ownerCid ~= "" and ownerCid == resolvedCitizenId then
        TriggerClientEvent('QBCore:Notify', src, "Use owner transfer flow for owner role changes.", "error")
        return
    end
    local grade = math.max(0, math.floor(tonumber(targetGrade) or getBusinessStaffGrade(businessCfg)))
    local ok, reason = setBusinessEmployeeGrade(resolvedCitizenId, businessCfg, grade)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to set employee grade: %s"):format(tostring(reason or "unknown")), "error")
        return
    end
    TriggerClientEvent('QBCore:Notify', src, ("Employee grade updated (%s -> %d) via %s"):format(resolvedCitizenId, grade, tostring(resolvedBy or "resolver")), "success")
end)

RegisterNetEvent('hh_business:server:signOnBusinessJob', function(businessId)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    if not player or not citizenid or citizenid == "" then
        return
    end

    if not isOwnerOrStaff(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to sign onto this business job.", "error")
        return
    end

    local isOwner = tostring(state.ownerCitizenId or "") ~= "" and tostring(state.ownerCitizenId) == citizenid
    local targetGrade = isOwner and getBusinessOwnerGrade(businessCfg) or getBusinessStaffGrade(businessCfg)
    local ok, reason = setBusinessJobForCitizen(citizenid, businessCfg, targetGrade)
    if not ok then
        TriggerClientEvent('QBCore:Notify', src, ("Failed to sign on: %s"):format(tostring(reason or "unknown")), "error")
        return
    end

    TriggerClientEvent('QBCore:Notify', src, ("Signed on as %s grade %d"):format(
        tostring(getBusinessJobName(businessCfg) or "business"),
        targetGrade
    ), "success")
end)

RegisterNetEvent('hh_business:server:sellToTill', function(businessId, itemName, slot, quantity)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local item = tostring(itemName or "")
    local targetSlot = tonumber(slot)
    local reqQty = math.max(1, math.floor(tonumber(quantity) or 0))
    if item == "" or not targetSlot then
        TriggerClientEvent('QBCore:Notify', src, "Invalid item selection.", "error")
        return
    end

    local invEntry = findInventorySlotEntry(player, item, targetSlot)
    if not invEntry then
        TriggerClientEvent('QBCore:Notify', src, "Item no longer in that slot.", "error")
        return
    end

    local metadata = normalizeTillItemMetadata(invEntry.name, invEntry.info)
    local entry = getCatalogEntryForInventoryItem(catalog, invEntry.name, metadata)
    if not entry then
        TriggerClientEvent('QBCore:Notify', src, "This shop does not buy that item.", "error")
        return
    end
    local qty = math.max(1, math.min(reqQty, math.max(1, math.floor(tonumber(invEntry.amount) or 1))))
    local unitPrice = resolveCatalogUnitBuyPrice(entry, metadata, entry.buyPrice)
    local totalPrice = math.max(0, math.floor(unitPrice * qty))
    if totalPrice < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Shop pricing not configured for this item.", "error")
        return
    end

    local currentBalance = math.max(0, math.floor(tonumber(state.balance) or 0))
    if currentBalance < totalPrice then
        TriggerClientEvent('QBCore:Notify', src, ("Shop cannot afford this right now ($%d short)."):format(totalPrice - currentBalance), "error")
        return
    end

    local stock = normalizeStock(state.stock)
    local stockBatches = normalizeStockBatches(state.stockBatches)
    local previousStockBatches = normalizeStockBatches(state.stockBatches)
    local capacity = getBusinessCapacity(businessCfg)
    local used = getStockUsed(stock)
    if used + qty > capacity then
        TriggerClientEvent('QBCore:Notify', src, ("Shop storage full (%d/%d used)."):format(used, capacity), "error")
        return
    end

    local removed = player.Functions.RemoveItem(item, qty, targetSlot)
    if not removed then
        TriggerClientEvent('QBCore:Notify', src, "Failed to remove item from inventory.", "error")
        return
    end

    local stockKey = tostring(invEntry.name or item)
    local previousStockCount = math.max(0, math.floor(tonumber(stock[stockKey]) or 0))
    stock[stockKey] = previousStockCount + qty
    addStockBatch(stockBatches, stockKey, qty, metadata)
    local previousBalance = currentBalance
    state.stock = stock
    state.stockBatches = stockBatches
    state.balance = previousBalance - totalPrice

    if not saveBusinessState(state) then
        state.stock[stockKey] = previousStockCount
        state.stockBatches = previousStockBatches
        state.balance = previousBalance
        player.Functions.AddItem(item, qty, targetSlot, metadata)
        TriggerClientEvent('QBCore:Notify', src, "Sale failed to save. Item returned.", "error")
        return
    end

    local moneyType = getBusinessMoneyType()
    player.Functions.AddMoney(moneyType, totalPrice, ("hh-business-buyback-%s"):format(item))

    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "remove", qty)
    end

    local soldLabel = select(1, resolveWeedSeedDisplay(item, metadata)) or tostring(entry.label or item)
    TriggerClientEvent('QBCore:Notify', src, ("Sold %dx %s for $%d"):format(qty, soldLabel, totalPrice), "success")
end)

RegisterNetEvent('hh_business:server:buyAtTill', function(businessId, itemName, quantity, batchIndex)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    local state = ensureBusinessState(businessId)
    if not state then
        TriggerClientEvent('QBCore:Notify', src, "Business not available.", "error")
        return
    end

    -- Do not allow remote/event-trigger purchases away from the physical counter or kiosk.
    local nearPurchasePoint, proximityReason = isNearCustomerPurchasePoint(src, businessCfg)
    if not nearPurchasePoint then
        print(("[HH Businesses] Blocked remote till purchase: src=%s business=%s reason=%s"):format(tostring(src), tostring(businessId), tostring(proximityReason)))
        TriggerClientEvent('QBCore:Notify', src, "You must be at the shop kiosk to purchase products.", "error")
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local item = tostring(itemName or "")
    local qty = math.max(1, math.floor(tonumber(quantity) or 0))
    local entry = getCatalogEntry(catalog, item)
    if not entry and toLower(businessCfg.id or "") == "weed_shop" then
        -- Stored qb-weed strains/hybrids and wax aliases are valid retail batches.
        entry = getCatalogEntryForInventoryItem(catalog, item, {})
    end
    if not entry then
        TriggerClientEvent('QBCore:Notify', src, "Invalid product.", "error")
        return
    end

    if toLower(businessCfg.id or "") == "weed_shop" and not isWeedShopKioskProduct(item) then
        TriggerClientEvent('QBCore:Notify', src, "This product is not available from the self-serve kiosk.", "error")
        return
    end

    local inStock = math.max(0, math.floor(tonumber(state.stock[item]) or 0))
    if inStock < qty then
        TriggerClientEvent('QBCore:Notify', src, ("Not enough %s in stock."):format(entry.label), "error")
        return
    end

    local itemMetadata = buildCatalogItemMetadata(entry)
    local plan = buildStockWithdrawalPlan(state, item, qty, itemMetadata, batchIndex)
    if not plan or type(plan.chunks) ~= "table" or #plan.chunks == 0 then
        TriggerClientEvent('QBCore:Notify', src, "Unable to prepare stock withdrawal.", "error")
        return
    end
    local totalPrice = 0
    for _, chunk in ipairs(plan.chunks) do
        local chunkQty = math.max(1, math.floor(tonumber(chunk.count) or 1))
        local chunkPrice = resolveCatalogUnitPrice(entry, chunk.metadata, entry.sellPrice)
        totalPrice = totalPrice + math.max(0, math.floor(chunkPrice * chunkQty))
    end
    if totalPrice < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Product pricing not configured.", "error")
        return
    end

    local chargedType = canChargePlayer(player, totalPrice, getBusinessMoneyType())
    if not chargedType then
        TriggerClientEvent('QBCore:Notify', src, ("You need $%d to buy this order."):format(totalPrice), "error")
        return
    end

    local addedChunks = {}
    for _, chunk in ipairs(plan.chunks) do
        local chunkQty = math.max(1, math.floor(tonumber(chunk.count) or 1))
        local added = player.Functions.AddItem(item, chunkQty, false, chunk.metadata)
        if not added then
            for _, rollback in ipairs(addedChunks) do
                player.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
            end
            player.Functions.AddMoney(chargedType, totalPrice, "hh-business-refund-till")
            TriggerClientEvent('QBCore:Notify', src, "Not enough inventory space.", "error")
            return
        end
        addedChunks[#addedChunks + 1] = { count = chunkQty, metadata = chunk.metadata }
    end

    local previousStockBatches = normalizeStockBatches(state.stockBatches)
    state.stock[item] = inStock - qty
    if state.stock[item] <= 0 then
        state.stock[item] = nil
    end
    state.stockBatches = normalizeStockBatches(state.stockBatches)
    if #plan.updatedBatches > 0 then
        state.stockBatches[item] = plan.updatedBatches
    else
        state.stockBatches[item] = nil
    end
    state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) + totalPrice
    if not saveBusinessState(state) then
        state.stock[item] = inStock
        state.stockBatches = previousStockBatches
        state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) - totalPrice
        for _, rollback in ipairs(addedChunks) do
            player.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
        end
        player.Functions.AddMoney(chargedType, totalPrice, "hh-business-refund-save")
        TriggerClientEvent('QBCore:Notify', src, "Order failed to save. Refunded.", "error")
        return
    end

    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "add", qty)
    end
    TriggerClientEvent('QBCore:Notify', src, ("Purchased %dx %s for $%d using %s."):format(qty, entry.label, totalPrice, chargedType), "success")
end)

RegisterNetEvent('hh_business:server:takeFromTillStock', function(businessId, itemName, quantity, batchIndex)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    if not isOwnerOrStaff(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to withdraw stock.", "error")
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local item = tostring(itemName or "")
    local qty = math.max(1, math.floor(tonumber(quantity) or 0))
    local entry = getCatalogEntry(catalog, item)
    if not entry and toLower(businessCfg.id or "") == "weed_shop" then
        -- Stock variants are produced from saved metadata batches. Resolve
        -- accepted weed/wax aliases and hybrid names the same way the menu does.
        entry = getCatalogEntryForInventoryItem(catalog, item, {})
    end
    if not entry and isWeedBrickItem(item) then
        local genericBrick = getCatalogEntry(catalog, "weed_brick")
        if genericBrick then
            entry = copyTable(genericBrick)
            entry.item = item
            if tostring(entry.label or "") == "" then
                entry.label = getItemLabel(item)
            end
        else
            entry = {
                item = item,
                label = getItemLabel(item),
                buyPrice = 1,
                sellPrice = 0,
                maxOrder = 1,
                metadata = {}
            }
        end
    end
    if item == "" or not entry then
        TriggerClientEvent('QBCore:Notify', src, "Invalid stock item.", "error")
        return
    end

    local inStock = math.max(0, math.floor(tonumber(state.stock[item]) or 0))
    if inStock < qty then
        TriggerClientEvent('QBCore:Notify', src, ("Not enough %s in stock."):format(entry.label), "error")
        return
    end

    local itemMetadata = buildCatalogItemMetadata(entry)
    local plan = buildStockWithdrawalPlan(state, item, qty, itemMetadata, batchIndex)
    if not plan or type(plan.chunks) ~= "table" or #plan.chunks == 0 then
        TriggerClientEvent('QBCore:Notify', src, "Unable to prepare stock withdrawal.", "error")
        return
    end

    local addedChunks = {}
    for _, chunk in ipairs(plan.chunks) do
        local chunkQty = math.max(1, math.floor(tonumber(chunk.count) or 1))
        local added = player.Functions.AddItem(item, chunkQty, false, chunk.metadata)
        if not added then
            for _, rollback in ipairs(addedChunks) do
                player.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
            end
            TriggerClientEvent('QBCore:Notify', src, "Not enough inventory space.", "error")
            return
        end
        addedChunks[#addedChunks + 1] = { count = chunkQty, metadata = chunk.metadata }
    end

    local previousStockBatches = normalizeStockBatches(state.stockBatches)
    state.stock[item] = inStock - qty
    if state.stock[item] <= 0 then
        state.stock[item] = nil
    end
    state.stockBatches = normalizeStockBatches(state.stockBatches)
    if #plan.updatedBatches > 0 then
        state.stockBatches[item] = plan.updatedBatches
    else
        state.stockBatches[item] = nil
    end

    if not saveBusinessState(state) then
        state.stock[item] = inStock
        state.stockBatches = previousStockBatches
        for _, rollback in ipairs(addedChunks) do
            player.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
        end
        TriggerClientEvent('QBCore:Notify', src, "Failed to update store stock. Item returned to store.", "error")
        return
    end

    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "add", qty)
    end
    TriggerClientEvent('QBCore:Notify', src, ("Withdrew %dx %s from store stock."):format(qty, entry.label), "success")
end)

RegisterNetEvent('hh_business:server:billCustomer', function(businessId, targetId, itemName, quantity, sourceSlot)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local seller = getPlayer(src)
    local targetSrc = tonumber(targetId)
    local buyer = targetSrc and getPlayer(targetSrc) or nil
    if not seller or not buyer or not targetSrc then
        TriggerClientEvent('QBCore:Notify', src, "Invalid customer.", "error")
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    if not isOwnerOrStaff(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to bill for this business.", "error")
        return
    end

    local distanceLimit = math.max(2.0, tonumber(cfg.BillingDistance) or 8.0)
    local dist = getDistanceBetweenPlayers(src, targetSrc)
    if dist and dist > distanceLimit then
        TriggerClientEvent('QBCore:Notify', src, "Customer is too far away.", "error")
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local item = tostring(itemName or "")
    local qty = math.max(1, math.floor(tonumber(quantity) or 0))
    local slot = math.floor(tonumber(sourceSlot) or 0)

    local isWeedShopDirect = toLower(businessCfg.id or "") == "weed_shop" and slot > 0
    local entry = nil
    if isWeedShopDirect then
        -- For weed shop staff billing, allow current qb-weed/HH lab products and dynamic hybrid item names.
        -- The actual inventory slot and metadata decide the product and price.
    else
        entry = getCatalogEntry(catalog, item)
        if not entry and toLower(businessCfg.id or "") == "weed_shop" then
            -- Permit accepted stored wax/flower aliases shown in till stock.
            entry = getCatalogEntryForInventoryItem(catalog, item, {})
        end
        if not entry then
            TriggerClientEvent('QBCore:Notify', src, "Invalid product.", "error")
            return
        end
    end

    if isWeedShopDirect then
        local invEntry = findInventorySlotEntry(seller, item, slot)
        if not invEntry then
            TriggerClientEvent('QBCore:Notify', src, "Item not found in that inventory slot.", "error")
            return
        end

        local itemMetadata = normalizeTillItemMetadata(invEntry.name, invEntry.info)
        entry = getCatalogEntryForInventoryItem(catalog, invEntry.name, itemMetadata)
        if not entry then
            TriggerClientEvent('QBCore:Notify', src, "This weed product is not accepted by the shop.", "error")
            return
        end

        qty = math.max(1, math.min(qty, math.max(1, math.floor(tonumber(invEntry.amount) or 1))))
        local unitPrice = resolveCatalogUnitPrice(entry, itemMetadata, entry.sellPrice)
        local totalPrice = math.max(0, math.floor(unitPrice * qty))
        if totalPrice < 1 then
            TriggerClientEvent('QBCore:Notify', src, "Product pricing not configured.", "error")
            return
        end

        local chargedType = canChargePlayer(buyer, totalPrice, getBusinessMoneyType())
        if not chargedType then
            TriggerClientEvent('QBCore:Notify', src, ("Customer cannot afford $%d."):format(totalPrice), "error")
            TriggerClientEvent('QBCore:Notify', targetSrc, ("You need $%d for this order."):format(totalPrice), "error")
            return
        end

        local removedFromSeller = seller.Functions.RemoveItem(item, qty, slot)
        if not removedFromSeller then
            buyer.Functions.AddMoney(chargedType, totalPrice, "hh-business-bill-refund-remove")
            TriggerClientEvent('QBCore:Notify', src, "Failed to move billed item from inventory.", "error")
            TriggerClientEvent('QBCore:Notify', targetSrc, "Billing failed. Refunded.", "error")
            return
        end

        local addedToBuyer = buyer.Functions.AddItem(item, qty, false, itemMetadata)
        if not addedToBuyer then
            seller.Functions.AddItem(item, qty, false, itemMetadata)
            buyer.Functions.AddMoney(chargedType, totalPrice, "hh-business-bill-refund-space")
            TriggerClientEvent('QBCore:Notify', src, "Customer inventory is full.", "error")
            TriggerClientEvent('QBCore:Notify', targetSrc, "Not enough inventory space.", "error")
            return
        end

        state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) + totalPrice
        if not saveBusinessState(state) then
            buyer.Functions.RemoveItem(item, qty)
            seller.Functions.AddItem(item, qty, false, itemMetadata)
            state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) - totalPrice
            buyer.Functions.AddMoney(chargedType, totalPrice, "hh-business-bill-refund-save-direct")
            TriggerClientEvent('QBCore:Notify', src, "Billing failed to save. Payment refunded.", "error")
            TriggerClientEvent('QBCore:Notify', targetSrc, "Billing failed. Refunded.", "error")
            return
        end

        if QBCore.Shared.Items[item] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "remove", qty)
            TriggerClientEvent("inventory:client:ItemBox", targetSrc, QBCore.Shared.Items[item], "add", qty)
        end
        TriggerClientEvent('QBCore:Notify', src, ("Sold %dx %s for $%d"):format(qty, entry.label, totalPrice), "success")
        TriggerClientEvent('QBCore:Notify', targetSrc, ("You bought %dx %s for $%d"):format(qty, entry.label, totalPrice), "success")
        return
    end

    local inStock = math.max(0, math.floor(tonumber(state.stock[item]) or 0))
    if inStock < qty then
        TriggerClientEvent('QBCore:Notify', src, ("Not enough %s in stock."):format(entry.label), "error")
        return
    end

    local itemMetadata = buildCatalogItemMetadata(entry)
    local plan = buildStockWithdrawalPlan(state, item, qty, itemMetadata, nil)
    if not plan or type(plan.chunks) ~= "table" or #plan.chunks == 0 then
        TriggerClientEvent('QBCore:Notify', src, "Unable to prepare stock sale.", "error")
        return
    end
    local totalPrice = 0
    for _, chunk in ipairs(plan.chunks) do
        local chunkQty = math.max(1, math.floor(tonumber(chunk.count) or 1))
        local chunkPrice = resolveCatalogUnitPrice(entry, chunk.metadata, entry.sellPrice)
        totalPrice = totalPrice + math.max(0, math.floor(chunkPrice * chunkQty))
    end
    if totalPrice < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Product pricing not configured.", "error")
        return
    end

    local chargedType = canChargePlayer(buyer, totalPrice, getBusinessMoneyType())
    if not chargedType then
        TriggerClientEvent('QBCore:Notify', src, ("Customer cannot afford $%d."):format(totalPrice), "error")
        TriggerClientEvent('QBCore:Notify', targetSrc, ("You need $%d for this order."):format(totalPrice), "error")
        return
    end

    local addedChunks = {}
    for _, chunk in ipairs(plan.chunks) do
        local chunkQty = math.max(1, math.floor(tonumber(chunk.count) or 1))
        local added = buyer.Functions.AddItem(item, chunkQty, false, chunk.metadata)
        if not added then
            for _, rollback in ipairs(addedChunks) do
                buyer.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
            end
            buyer.Functions.AddMoney(chargedType, totalPrice, "hh-business-bill-refund")
            TriggerClientEvent('QBCore:Notify', src, "Customer inventory is full.", "error")
            TriggerClientEvent('QBCore:Notify', targetSrc, "Not enough inventory space.", "error")
            return
        end
        addedChunks[#addedChunks + 1] = { count = chunkQty, metadata = chunk.metadata }
    end

    local previousStockBatches = normalizeStockBatches(state.stockBatches)
    state.stock[item] = inStock - qty
    if state.stock[item] <= 0 then
        state.stock[item] = nil
    end
    state.stockBatches = normalizeStockBatches(state.stockBatches)
    if #plan.updatedBatches > 0 then
        state.stockBatches[item] = plan.updatedBatches
    else
        state.stockBatches[item] = nil
    end
    state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) + totalPrice
    if not saveBusinessState(state) then
        state.stock[item] = inStock
        state.stockBatches = previousStockBatches
        state.balance = math.max(0, math.floor(tonumber(state.balance) or 0)) - totalPrice
        for _, rollback in ipairs(addedChunks) do
            buyer.Functions.RemoveItem(item, rollback.count, false, rollback.metadata)
        end
        buyer.Functions.AddMoney(chargedType, totalPrice, "hh-business-bill-refund-save")
        TriggerClientEvent('QBCore:Notify', src, "Billing failed to save. Payment refunded.", "error")
        TriggerClientEvent('QBCore:Notify', targetSrc, "Billing failed. Refunded.", "error")
        return
    end

    if QBCore.Shared.Items[item] then
        TriggerClientEvent("inventory:client:ItemBox", targetSrc, QBCore.Shared.Items[item], "add", qty)
    end
    TriggerClientEvent('QBCore:Notify', src, ("Sold %dx %s for $%d"):format(qty, entry.label, totalPrice), "success")
    TriggerClientEvent('QBCore:Notify', targetSrc, ("You bought %dx %s for $%d"):format(qty, entry.label, totalPrice), "success")
end)

RegisterNetEvent('hh_business:server:orderStock', function(businessId, itemName, quantity)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end
    if not isOwnerOrStaff(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to order stock for this business.", "error")
        return
    end

    local catalog = ensureBusinessCatalogEntries(normalizeCatalog(businessCfg.catalog), businessCfg)
    local item = tostring(itemName or "")
    local qty = math.max(1, math.floor(tonumber(quantity) or 0))
    local entry = getCatalogEntry(catalog, item)
    if not entry then
        TriggerClientEvent('QBCore:Notify', src, "Invalid stock item.", "error")
        return
    end
    if not canOrderCatalogItem(businessCfg, item) then
        TriggerClientEvent('QBCore:Notify', src, "This item cannot be ordered. It must be sourced from customer sell-ins.", "error")
        return
    end
    if qty > entry.maxOrder then
        TriggerClientEvent('QBCore:Notify', src, ("Max order for %s is %d"):format(entry.label, entry.maxOrder), "error")
        return
    end

    local stock = normalizeStock(state.stock)
    local capacity = getBusinessCapacity(businessCfg)
    local used = getStockUsed(stock)
    if used + qty > capacity then
        TriggerClientEvent('QBCore:Notify', src, ("Not enough stock room (%d/%d used)."):format(used, capacity), "error")
        return
    end

    local totalCost = math.max(0, math.floor(entry.buyPrice * qty))
    if totalCost < 1 then
        TriggerClientEvent('QBCore:Notify', src, "Supply price not configured for this item.", "error")
        return
    end

    local moneyType = getBusinessMoneyType()
    local paid = player.Functions.RemoveMoney(moneyType, totalCost, ("hh-business-order-%s"):format(item))
    if not paid then
        TriggerClientEvent('QBCore:Notify', src, ("You need $%d to order this stock."):format(totalCost), "error")
        return
    end

    local delayMs = getOrderLeadTimeMs(businessCfg)
    TriggerClientEvent('QBCore:Notify', src, ("Stock order placed: %dx %s ($%d)"):format(qty, entry.label, totalCost), "success")

    SetTimeout(delayMs, function()
        local current = ensureBusinessState(businessId)
        if not current then
            return
        end
        local currentStock = normalizeStock(current.stock)
        local currentBatches = normalizeStockBatches(current.stockBatches)
        local currentUsed = getStockUsed(currentStock)
        local maxCapacity = getBusinessCapacity(businessCfg)
        local addAmount = math.min(qty, math.max(0, maxCapacity - currentUsed))
        if addAmount < 1 then
            local ownerId = tostring(current.ownerCitizenId or "")
            if ownerId ~= "" then
                for _, playerId in ipairs(getOnlinePlayers()) do
                    local cid = getCitizenId(playerId)
                    if cid == ownerId then
                        TriggerClientEvent('QBCore:Notify', playerId, ("Order failed: %s storage is full."):format(tostring(businessCfg.label or businessId)), "error")
                    end
                end
            end
            return
        end

        currentStock[item] = math.max(0, math.floor(tonumber(currentStock[item]) or 0)) + addAmount
        current.stock = currentStock
        addStockBatch(currentBatches, item, addAmount, buildCatalogItemMetadata(entry))
        current.stockBatches = currentBatches
        saveBusinessState(current)

        local ownerId = tostring(current.ownerCitizenId or "")
        if ownerId ~= "" then
            for _, playerId in ipairs(getOnlinePlayers()) do
                local cid = getCitizenId(playerId)
                if cid == ownerId then
                    TriggerClientEvent('QBCore:Notify', playerId, ("Stock delivered: +%dx %s"):format(addAmount, entry.label), "success")
                end
            end
        end
    end)
end)

RegisterNetEvent('hh_business:server:withdrawBalance', function(businessId, amount)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end
    if not isOwnerOrStaff(src, state, businessCfg) then
        TriggerClientEvent('QBCore:Notify', src, "You are not allowed to withdraw business funds.", "error")
        return
    end

    local requested = math.max(1, math.floor(tonumber(amount) or 0))
    local currentBalance = math.max(0, math.floor(tonumber(state.balance) or 0))
    if requested > currentBalance then
        TriggerClientEvent('QBCore:Notify', src, ("Business only has $%d"):format(currentBalance), "error")
        return
    end

    state.balance = currentBalance - requested
    if not saveBusinessState(state) then
        TriggerClientEvent('QBCore:Notify', src, "Failed to withdraw funds.", "error")
        return
    end

    player.Functions.AddMoney(getBusinessMoneyType(), requested, ("hh-business-withdraw-%s"):format(tostring(businessId)))
    TriggerClientEvent('QBCore:Notify', src, ("Withdrew $%d from %s"):format(requested, tostring(businessCfg.label or businessId)), "success")
end)

RegisterNetEvent('hh_business:server:depositBalance', function(businessId, amount)
    local src = source
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local businessCfg = getBusinessConfigById(businessId)
    local state = ensureBusinessState(businessId)
    if not businessCfg or not state then
        TriggerClientEvent('QBCore:Notify', src, "Invalid business.", "error")
        return
    end

    local requested = math.max(1, math.floor(tonumber(amount) or 0))
    local chargedType = canChargePlayer(player, requested, getBusinessMoneyType())
    if not chargedType then
        TriggerClientEvent('QBCore:Notify', src, ("You need $%d to deposit."):format(requested), "error")
        return
    end

    local previousBalance = math.max(0, math.floor(tonumber(state.balance) or 0))
    state.balance = previousBalance + requested
    if not saveBusinessState(state) then
        state.balance = previousBalance
        player.Functions.AddMoney(chargedType, requested, ("hh-business-deposit-refund-%s"):format(tostring(businessId)))
        TriggerClientEvent('QBCore:Notify', src, "Deposit failed to save. Refunded.", "error")
        return
    end

    TriggerClientEvent('QBCore:Notify', src, ("Deposited $%d into %s"):format(requested, tostring(businessCfg.label or businessId)), "success")
end)

QBCore.Functions.CreateCallback('hh_business:server:getBaggableBricks', function(src, cb)
    local out = { bricks = {} }
    local cfg = getBaggingConfig()
    if type(cfg) ~= "table" or cfg.Enabled == false then
        cb(out)
        return
    end

    local player = getPlayer(src)
    if not player then
        cb(out)
        return
    end

    for _, row in ipairs(getInventoryItemsWithSlots(player)) do
        if isWeedBrickItem(row.name) and tonumber(row.amount) and tonumber(row.amount) > 0 then
            local info = copyTable(row.info)
            local availableOz = normalizeBrickOunces(info)
            local _, baseSell = resolveBrickBaseSell(info, availableOz)
            local quality = tonumber(info.hh_quality or info.quality) or 50
            if quality < 1 then quality = 1 end
            if quality > 100 then quality = 100 end

            out.bricks[#out.bricks + 1] = {
                slot = tonumber(row.slot) or 0,
                item = row.name,
                amount = math.max(1, math.floor(tonumber(row.amount) or 1)),
                availableOz = availableOz,
                quality = quality,
                strainName = tostring(info.strain_name or info.strainLabel or info.strain_key or info.strain or "Unknown Strain"),
                sellPrice = math.max(1, math.floor(tonumber(info.sell_price) or baseSell)),
                metadata = info
            }
        end
    end

    table.sort(out.bricks, function(a, b)
        return tonumber(a.slot or 0) < tonumber(b.slot or 0)
    end)

    cb(out)
end)

RegisterNetEvent('hh_business:server:bagBrickAtStation', function(slot, packageKey, quantity)
    local src = source
    local player = getPlayer(src)
    if not player then
        bagDebugLog(src, "abort=no_player")
        return
    end

    local cfg = getBaggingConfig()
    if type(cfg) ~= "table" or cfg.Enabled == false then
        bagDebugLog(src, "abort=bagging_disabled")
        TriggerClientEvent('QBCore:Notify', src, "Bagging station is disabled.", "error")
        return
    end

    local distance, distErr = getBaggingStationDistance(src)
    if distErr or not distance then
        bagDebugLog(src, ("abort=distance_check_failed err=%s distance=%s"):format(tostring(distErr), tostring(distance)))
        TriggerClientEvent('QBCore:Notify', src, "You must be at the bagging station.", "error")
        return
    end
    local maxDistance = tonumber(cfg.distance) or 2.0
    if distance > (maxDistance + 1.0) then
        bagDebugLog(src, ("abort=too_far distance=%.2f max=%.2f"):format(distance, (maxDistance + 1.0)))
        TriggerClientEvent('QBCore:Notify', src, "Move closer to the bagging station.", "error")
        return
    end

    local bagDef = getBagSizeConfig(packageKey)
    if not bagDef then
        bagDebugLog(src, ("abort=invalid_package packageKey=%s"):format(tostring(packageKey)))
        TriggerClientEvent('QBCore:Notify', src, "Invalid bag size selected.", "error")
        return
    end
    if not (QBCore.Shared.Items and QBCore.Shared.Items[bagDef.item]) then
        bagDebugLog(src, ("abort=missing_item_definition item=%s"):format(tostring(bagDef.item)))
        TriggerClientEvent('QBCore:Notify', src, ("Missing item definition: %s"):format(bagDef.item), "error")
        return
    end

    local qty = math.max(1, math.floor(tonumber(quantity) or 1))
    local targetSlot = tonumber(slot)
    if not targetSlot then
        bagDebugLog(src, ("abort=invalid_slot slot=%s"):format(tostring(slot)))
        TriggerClientEvent('QBCore:Notify', src, "Invalid brick slot.", "error")
        return
    end

    local brick = getBrickInSlot(player, targetSlot)
    if not brick then
        bagDebugLog(src, ("abort=no_brick_in_slot slot=%s"):format(tostring(targetSlot)))
        TriggerClientEvent('QBCore:Notify', src, "No weed brick found in that slot.", "error")
        return
    end

    local sourceMeta = copyTable(brick.info)
    local currentOz = normalizeBrickOunces(sourceMeta)
    local maxPossible = math.floor((currentOz / bagDef.ounces) + 1e-6)
    if maxPossible < 1 then
        bagDebugLog(src, ("abort=insufficient_ounces currentOz=%.2f bagOz=%.3f"):format(currentOz, bagDef.ounces))
        TriggerClientEvent('QBCore:Notify', src, ("Not enough ounces for %s."):format(bagDef.label), "error")
        return
    end
    if qty > maxPossible then
        bagDebugLog(src, ("abort=qty_exceeds_possible qty=%d maxPossible=%d"):format(qty, maxPossible))
        TriggerClientEvent('QBCore:Notify', src, ("You can only make up to %d %s bags from this brick."):format(maxPossible, bagDef.label), "error")
        return
    end

    local baseOz, baseSell = resolveBrickBaseSell(sourceMeta, currentOz)
    local perOz = math.max(1.0, baseSell / math.max(0.01, baseOz))
    local usedOz = bagDef.ounces * qty
    local remainingOz = currentOz - usedOz
    if remainingOz < 0 then
        remainingOz = 0
    end

    local bagSell = math.max(1, math.floor((perOz * bagDef.ounces) + 0.5))
    local bagBuy = math.max(1, math.floor((bagSell * 0.6) + 0.5))
    local remainingSell = math.max(1, math.floor((perOz * math.max(remainingOz, 0.01)) + 0.5))
    local remainingBuy = math.max(1, math.floor((remainingSell * 0.6) + 0.5))

    local bagMeta = copyTable(sourceMeta)
    local resolvedStrainName = tostring(
        sourceMeta.strain_name
        or sourceMeta.strainLabel
        or sourceMeta.hh_strain_label
        or sourceMeta.brickLabel
        or sourceMeta.sourceBrickLabel
        or "Unknown Strain"
    )
    local resolvedStrainKey = tostring(
        sourceMeta.strain_key
        or sourceMeta.strain
        or sourceMeta.sourceBrickType
        or sourceMeta.brickType
        or ""
    )
    bagMeta.hh_item_class = "weed"
    bagMeta.processed = true
    bagMeta.strain_name = resolvedStrainName
    bagMeta.strainLabel = resolvedStrainName
    if resolvedStrainKey ~= "" then
        bagMeta.strain_key = resolvedStrainKey
        bagMeta.strain = resolvedStrainKey
    end
    bagMeta.ounces = bagDef.ounces
    bagMeta.total_ounces = bagDef.ounces
    bagMeta.unit_oz = bagDef.ounces
    bagMeta.bag_oz = bagDef.ounces
    bagMeta.market_value = bagSell
    bagMeta.sell_price = bagSell
    bagMeta.buy_price = bagBuy
    bagMeta.player_price = bagSell
    bagMeta.shop_buy_price = bagBuy
    bagMeta.source_item = tostring(brick.name)
    bagMeta.source_brick_item = tostring(brick.name)
    bagMeta.bag_size = bagDef.key
    bagMeta.bag_size_label = bagDef.label
    bagMeta.bagging_base_oz = nil
    bagMeta.bagging_base_sell = nil

    local remainingMeta = nil
    if remainingOz > 0.001 then
        remainingMeta = copyTable(sourceMeta)
        remainingMeta.hh_item_class = "brick"
        remainingMeta.ounces = math.floor((remainingOz * 100) + 0.5) / 100
        remainingMeta.total_ounces = remainingMeta.ounces
        remainingMeta.unit_oz = remainingMeta.ounces
        remainingMeta.market_value = remainingSell
        remainingMeta.sell_price = remainingSell
        remainingMeta.buy_price = remainingBuy
        remainingMeta.bagging_base_oz = baseOz
        remainingMeta.bagging_base_sell = baseSell
    end

    local bagSupply = player.Functions.GetItemByName(PACKAGING_BAG_ITEM)
    local bagSupplyAmount = math.max(0, math.floor(tonumber(bagSupply and bagSupply.amount or 0) or 0))
    local uniqueBefore = getSharedItemUniqueFlag(bagDef.item)
    local forcedUnique = forceSharedItemUnique(bagDef.item)
    local uniqueAfter = getSharedItemUniqueFlag(bagDef.item)
    bagDebugLog(src, ("itemdef item=%s uniqueBefore=%s forcedUnique=%s uniqueAfter=%s qbInvState=%s"):format(
        tostring(bagDef.item),
        tostring(uniqueBefore),
        tostring(forcedUnique),
        tostring(uniqueAfter),
        tostring(GetResourceState("qb-inventory"))
    ))
    bagDebugLog(src, ("out_item item=%s qty=%d meta=%s"):format(
        tostring(bagDef.item),
        qty,
        summarizeMetadataForDebug(bagMeta)
    ))
    local preBagCount, preBagSlots = getInventoryItemTotalAndSlots(player, bagDef.item)
    local preEmptyCount, preEmptySlots = getInventoryItemTotalAndSlots(player, PACKAGING_BAG_ITEM)
    bagDebugLog(src, ("start slot=%d brick=%s qty=%d package=%s preBag=%d[%s] preEmpty=%d[%s]"):format(
        targetSlot,
        tostring(brick.name),
        qty,
        tostring(bagDef.key),
        preBagCount,
        preBagSlots,
        preEmptyCount,
        preEmptySlots
    ))
    logBagInventoryProbe(src, player, "probe_before", bagDef.item, PACKAGING_BAG_ITEM)
    if bagSupplyAmount < qty then
        bagDebugLog(src, ("abort=not_enough_empty_bags have=%d need=%d"):format(bagSupplyAmount, qty))
        TriggerClientEvent('QBCore:Notify', src, ("Need %d empty weed bag(s)."):format(qty), "error")
        return
    end

    local removed = player.Functions.RemoveItem(brick.name, 1, targetSlot)
    if not removed then
        bagDebugLog(src, ("abort=remove_brick_failed item=%s slot=%d"):format(tostring(brick.name), targetSlot))
        TriggerClientEvent('QBCore:Notify', src, "Failed to consume weed brick.", "error")
        return
    end
    if QBCore.Shared.Items[brick.name] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[brick.name], "remove", 1)
    end

    local removedBags = player.Functions.RemoveItem(PACKAGING_BAG_ITEM, qty)
    if not removedBags then
        bagDebugLog(src, ("abort=remove_empty_bags_failed qty=%d"):format(qty))
        player.Functions.AddItem(brick.name, 1, false, sourceMeta)
        if QBCore.Shared.Items[brick.name] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[brick.name], "add", 1)
        end
        TriggerClientEvent('QBCore:Notify', src, "Failed to consume empty weed bags.", "error")
        return
    end
    logBagInventoryProbe(src, player, "probe_after_empty_remove", bagDef.item, PACKAGING_BAG_ITEM)
    if QBCore.Shared.Items[PACKAGING_BAG_ITEM] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[PACKAGING_BAG_ITEM], "remove", qty)
    end

    local bagBeforeAdd = preBagCount
    local addCallResult = player.Functions.AddItem(bagDef.item, qty, false, bagMeta)
    Wait(0)
    player = getPlayer(src) or player
    local bagAfterAddCall = select(1, getInventoryItemTotalAndSlots(player, bagDef.item))
    local addedDelta = math.max(0, bagAfterAddCall - bagBeforeAdd)
    bagDebugLog(src, ("after_add_call addCallResult=%s delta=%d before=%d after=%d"):format(
        tostring(addCallResult),
        addedDelta,
        bagBeforeAdd,
        bagAfterAddCall
    ))

    if addedDelta < qty then
        local missing = qty - addedDelta
        local fallbackOk, fallbackDetail = tryQbInventoryAddItem(src, bagDef.item, missing, bagMeta)
        Wait(0)
        player = getPlayer(src) or player
        local afterFallback = select(1, getInventoryItemTotalAndSlots(player, bagDef.item))
        addedDelta = math.max(0, afterFallback - bagBeforeAdd)
        bagDebugLog(src, ("fallback_add missing=%d ok=%s detail=%s afterFallback=%d totalDelta=%d"):format(
            missing,
            tostring(fallbackOk),
            tostring(fallbackDetail),
            afterFallback,
            addedDelta
        ))
    end

    local bagAdded = addedDelta >= qty
    local postBagCount, postBagSlots = getInventoryItemTotalAndSlots(player, bagDef.item)
    local postEmptyCount, postEmptySlots = getInventoryItemTotalAndSlots(player, PACKAGING_BAG_ITEM)
    bagDebugLog(src, ("after_add bagAdded=%s postBag=%d[%s] postEmpty=%d[%s]"):format(
        tostring(bagAdded),
        postBagCount,
        postBagSlots,
        postEmptyCount,
        postEmptySlots
    ))
    logBagInventoryProbe(src, player, "probe_after_bag_add", bagDef.item, PACKAGING_BAG_ITEM)
    if not bagAdded then
        local rollbackBagQty = math.max(0, math.min(qty, addedDelta))
        if rollbackBagQty > 0 then
            player.Functions.RemoveItem(bagDef.item, rollbackBagQty)
        end
        player.Functions.AddItem(PACKAGING_BAG_ITEM, qty)
        player.Functions.AddItem(brick.name, 1, false, sourceMeta)
        if QBCore.Shared.Items[PACKAGING_BAG_ITEM] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[PACKAGING_BAG_ITEM], "add", qty)
        end
        if rollbackBagQty > 0 and QBCore.Shared.Items[bagDef.item] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[bagDef.item], "remove", rollbackBagQty)
        end
        if QBCore.Shared.Items[brick.name] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[brick.name], "add", 1)
        end
        TriggerClientEvent('QBCore:Notify', src, "Not enough inventory space for baggies.", "error")
        return
    end
    if QBCore.Shared.Items[bagDef.item] then
        TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[bagDef.item], "add", qty)
    end

    if remainingMeta then
        local brickAdded = player.Functions.AddItem(brick.name, 1, false, remainingMeta)
        bagDebugLog(src, ("remaining_brick_add=%s remainingOz=%.2f"):format(tostring(brickAdded), remainingOz))
        if not brickAdded then
            local rollbackBagQty = math.max(0, math.min(qty, addedDelta))
            if rollbackBagQty > 0 then
                player.Functions.RemoveItem(bagDef.item, rollbackBagQty)
            end
            player.Functions.AddItem(PACKAGING_BAG_ITEM, qty)
            player.Functions.AddItem(brick.name, 1, false, sourceMeta)
            if rollbackBagQty > 0 and QBCore.Shared.Items[bagDef.item] then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[bagDef.item], "remove", rollbackBagQty)
            end
            if QBCore.Shared.Items[PACKAGING_BAG_ITEM] then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[PACKAGING_BAG_ITEM], "add", qty)
            end
            if QBCore.Shared.Items[brick.name] then
                TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[brick.name], "add", 1)
            end
            TriggerClientEvent('QBCore:Notify', src, "Not enough inventory space for the remaining brick.", "error")
            return
        end
        if QBCore.Shared.Items[brick.name] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[brick.name], "add", 1)
        end
    end

    local finalBagCount, finalBagSlots = getInventoryItemTotalAndSlots(player, bagDef.item)
    bagDebugLog(src, ("success finalBag=%d[%s]"):format(finalBagCount, finalBagSlots))
    logBagInventoryProbe(src, player, "probe_success", bagDef.item, PACKAGING_BAG_ITEM)
    TriggerClientEvent('QBCore:Notify', src, ("Packaged %dx %s from brick (%soz remaining)."):format(qty, bagDef.label, string.format("%.2f", remainingOz)), "success")
end)

exports('GetBusinessState', function(businessId)
    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        return nil
    end
    local state = ensureBusinessState(businessId)
    if not state then
        return nil
    end
    return {
        businessId = state.businessId,
        ownerCitizenId = tostring(state.ownerCitizenId or ""),
        balance = math.max(0, math.floor(tonumber(state.balance) or 0)),
        stock = normalizeStock(state.stock),
        stockUsed = getStockUsed(state.stock),
        stockCapacity = getBusinessCapacity(businessCfg)
    }
end)

exports('AddBusinessStock', function(businessId, itemName, amount)
    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        return false, "invalid_business"
    end
    local state = ensureBusinessState(businessId)
    if not state then
        return false, "state_unavailable"
    end

    local item = tostring(itemName or "")
    local qty = math.max(1, math.floor(tonumber(amount) or 0))
    if item == "" then
        return false, "invalid_item"
    end

    local stock = normalizeStock(state.stock)
    local capacity = getBusinessCapacity(businessCfg)
    local used = getStockUsed(stock)
    if used + qty > capacity then
        return false, "stock_full"
    end

    stock[item] = math.max(0, math.floor(tonumber(stock[item]) or 0)) + qty
    state.stock = stock
    if not saveBusinessState(state) then
        return false, "save_failed"
    end
    return true, "ok"
end)

RegisterCommand('hhbizclearowner', function(source, args)
    local src = source
    if not canUseBusinessAdminPermission(src) then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, "No permission.", "error")
        else
            print("[HH Business] No permission to run hhbizclearowner.")
        end
        return
    end
    local businessId = tostring(args[1] or "weed_shop")
    local businessCfg = getBusinessConfigById(businessId)
    if not businessCfg then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, "Invalid business id.", "error")
        else
            print(("[HH Business] Invalid business id: %s"):format(businessId))
        end
        return
    end
    local state = ensureBusinessState(businessId)
    if not state then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, "Business state unavailable.", "error")
        else
            print(("[HH Business] State unavailable for %s"):format(businessId))
        end
        return
    end
    local oldOwner = tostring(state.ownerCitizenId or "")
    state.ownerCitizenId = ""
    if not saveBusinessState(state) then
        if src ~= 0 then
            TriggerClientEvent('QBCore:Notify', src, "Failed to clear owner.", "error")
        else
            print(("[HH Business] Failed to clear owner for %s"):format(businessId))
        end
        return
    end
    local msg = ("Cleared owner for %s (old owner: %s)"):format(businessId, oldOwner ~= "" and oldOwner or "none")
    if src ~= 0 then
        TriggerClientEvent('QBCore:Notify', src, msg, "success")
    end
    print(("[HH Business] %s"):format(msg))
end, false)

CreateThread(function()
    local cfg = getConfig()
    if not cfg or cfg.Enabled ~= true then
        return
    end

    local attempts = 0
    while attempts < 60 do
        if initDatabase() then
            break
        end
        attempts = attempts + 1
        Wait(500)
    end

    if not DatabaseReady then
        print("^1[HH Business]^7 Failed to initialize business database table.")
        return
    end

    for _, business in ipairs(getBusinessList()) do
        local businessId = tostring(business.id or "")
        if businessId ~= "" then
            ensureBusinessState(businessId)
        end
    end
end)
