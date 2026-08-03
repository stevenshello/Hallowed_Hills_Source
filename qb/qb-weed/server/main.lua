local QBCore = exports['qb-core']:GetCoreObject()

-- HH v38: refresh the core object when qb-core is restarted. Generated base/hybrid
-- package definitions are runtime items, so they must be pushed back into qb-core
-- after a core restart or lab resources will not see items such as *_1g.
local function refreshCoreObject()
    local ok, latestCore = pcall(function()
        return exports['qb-core']:GetCoreObject()
    end)
    if ok and latestCore then
        QBCore = latestCore
        return true
    end
    return false
end

local OUTSIDE_BUILDING = QBWeed.OutsideBuilding or '__outside__'
local inventoryMode = QBWeed.Inventory or 'auto'

local function isOxInventory()
    return (inventoryMode == 'ox') or (inventoryMode == 'auto' and GetResourceState('ox_inventory') == 'started')
end

local function notify(src, message, msgType, length)
    TriggerClientEvent('QBCore:Notify', src, message, msgType or 'primary', length or 3500)
end

local function debugPrint(message)
    if QBWeed.Debug then
        print(('[qb-weed][server] %s'):format(message))
    end
end


local function isTotalGrowthMode()
    return tostring(QBWeed.GrowthMode or 'total'):lower() == 'total'
end

local function getStageFromProgress(progress, fallbackStage, highestStage)
    if not isTotalGrowthMode() then
        return tonumber(fallbackStage) or 1
    end

    local p = math.floor(tonumber(progress) or 0)
    if p < 0 then p = 0 end
    if p > 100 then p = 100 end

    local maxStage = tonumber(highestStage) or 7
    if p >= 100 then return maxStage end

    local selected = 1
    for stage = 1, maxStage do
        local def = QBWeed.StageThresholds and QBWeed.StageThresholds[stage]
        if def then
            local min = tonumber(def.min) or 0
            local max = tonumber(def.max) or 99
            if p >= min and p <= max then
                return stage
            end
            if p >= min then selected = stage end
        end
    end

    return math.max(1, math.min(maxStage, selected))
end

local function normalizePlantStages()
    if QBWeed.NormalizeStagesOnStart == false or not isTotalGrowthMode() then return 0 end
    local plants = MySQL.query.await('SELECT id, sort, stage, progress FROM house_plants', {}) or {}
    local changed = 0

    for i = 1, #plants do
        local plant = plants[i]
        local config = QBWeed.Plants[plant.sort]
        if config then
            local highestStage = tonumber(config.highestStage) or 7
            local newStage = getStageFromProgress(plant.progress, plant.stage, highestStage)
            if tonumber(plant.stage) ~= newStage then
                MySQL.update.await('UPDATE house_plants SET stage = ? WHERE id = ?', { newStage, plant.id })
                changed = changed + 1
            end
        end
    end

    if changed > 0 then
        print(('[qb-weed][STAGES] Normalized %s plant stage(s) from total growth progress.'):format(changed))
    end
    return changed
end


local function isWeedAdmin(src, aceCommand)
    if src == 0 then return true end
    return QBCore.Functions.HasPermission(src, 'admin')
        or QBCore.Functions.HasPermission(src, 'god')
        or IsPlayerAceAllowed(src, aceCommand or 'command.weedadmin')
end

local DB_READY = false

local function ensureDatabaseSchema()
    if QBWeed.AutoFixDatabase == false then
        DB_READY = true
        return
    end

    local createOk, createErr = pcall(function()
        MySQL.query.await([[
            CREATE TABLE IF NOT EXISTS `house_plants` (
                `id` int(11) NOT NULL AUTO_INCREMENT,
                `building` varchar(50) DEFAULT NULL,
                `stage` int(11) DEFAULT 1,
                `sort` varchar(50) DEFAULT NULL,
                `gender` varchar(50) DEFAULT NULL,
                `food` int(11) DEFAULT 100,
                `health` int(11) DEFAULT 100,
                `progress` int(11) DEFAULT 0,
                `coords` text DEFAULT NULL,
                `plantid` varchar(50) DEFAULT NULL,
                `pollinated` tinyint(1) NOT NULL DEFAULT 0,
                `pollinated_by` varchar(50) DEFAULT NULL,
                `pollinated_sort` varchar(50) DEFAULT NULL,
                PRIMARY KEY (`id`),
                KEY `building` (`building`),
                KEY `plantid` (`plantid`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
        ]])
    end)

    if not createOk then
        print(('[qb-weed][DB ERROR] Failed creating/checking house_plants table: %s'):format(tostring(createErr)))
        return
    end

    local idColumn = MySQL.single.await([[
        SELECT COLUMN_KEY, EXTRA
        FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'house_plants'
          AND COLUMN_NAME = 'id'
        LIMIT 1
    ]])

    if idColumn then
        local extra = tostring(idColumn.EXTRA or ''):lower()
        local key = tostring(idColumn.COLUMN_KEY or '')

        if not extra:find('auto_increment', 1, true) then
            if key ~= 'PRI' then
                pcall(function()
                    MySQL.query.await('ALTER TABLE `house_plants` ADD PRIMARY KEY (`id`)')
                end)
            end

            local alterOk, alterErr = pcall(function()
                MySQL.query.await('ALTER TABLE `house_plants` MODIFY COLUMN `id` int(11) NOT NULL AUTO_INCREMENT')
            end)

            if alterOk then
                print('[qb-weed][DB FIX] Repaired house_plants.id to AUTO_INCREMENT.')
            else
                print(('[qb-weed][DB ERROR] Could not auto-repair house_plants.id. Run this SQL manually: ALTER TABLE `house_plants` MODIFY COLUMN `id` int(11) NOT NULL AUTO_INCREMENT; | Error: %s'):format(tostring(alterErr)))
            end
        end
    end

    pcall(function() MySQL.query.await('ALTER TABLE `house_plants` ADD INDEX `building` (`building`)') end)
    pcall(function() MySQL.query.await('ALTER TABLE `house_plants` ADD INDEX `plantid` (`plantid`)') end)

    -- HH v15 pollination columns. Add safely for older installs.
    local function ensureColumn(columnName, ddl)
        local exists = MySQL.single.await([[ 
            SELECT COLUMN_NAME
            FROM INFORMATION_SCHEMA.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE()
              AND TABLE_NAME = 'house_plants'
              AND COLUMN_NAME = ?
            LIMIT 1
        ]], { columnName })
        if not exists then
            local ok, err = pcall(function()
                MySQL.query.await(('ALTER TABLE `house_plants` ADD COLUMN %s'):format(ddl))
            end)
            if ok then
                print(('[qb-weed][DB FIX] Added house_plants.%s for pollination.'):format(columnName))
            else
                print(('[qb-weed][DB ERROR] Failed adding pollination column %s: %s'):format(columnName, tostring(err)))
            end
        end
    end

    ensureColumn('pollinated', '`pollinated` tinyint(1) NOT NULL DEFAULT 0')
    ensureColumn('pollinated_by', '`pollinated_by` varchar(50) DEFAULT NULL')
    ensureColumn('pollinated_sort', '`pollinated_sort` varchar(50) DEFAULT NULL')

    DB_READY = true
    debugPrint('Database schema check complete.')
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function hasItem(src, itemName, amount)
    amount = amount or 1
    local Player = getPlayer(src)
    if not Player or not itemName then return false end

    if isOxInventory() then
        local count = exports.ox_inventory:Search(src, 'count', itemName)
        return (count or 0) >= amount
    end

    local item = Player.Functions.GetItemByName(itemName)
    return item and (item.amount or 0) >= amount
end


local function getItemCount(src, itemName)
    itemName = itemKey(itemName)
    if itemName == '' then return 0 end

    local Player = getPlayer(src)
    if not Player then return 0 end

    if isOxInventory() then
        local count = exports.ox_inventory:Search(src, 'count', itemName)
        return tonumber(count) or 0
    end

    local total = 0
    if Player.PlayerData and type(Player.PlayerData.items) == 'table' then
        for _, item in pairs(Player.PlayerData.items) do
            if type(item) == 'table' and tostring(item.name or ''):lower() == itemName then
                total = total + (tonumber(item.amount or item.count) or 0)
            end
        end
        return total
    end

    local item = Player.Functions.GetItemByName(itemName)
    return item and (tonumber(item.amount or item.count) or 0) or 0
end

local function itemKey(itemName)
    return tostring(itemName or ''):lower()
end

local function ensureSharedItem(itemName)
    local key = itemKey(itemName)
    if key == '' then return false end
    QBCore.Shared = QBCore.Shared or {}
    QBCore.Shared.Items = QBCore.Shared.Items or {}

    if QBCore.Shared.Items[key] then return true end

    local defs = QBWeed.ItemDefinitions or {}
    if QBWeed.AutoRegisterItems and defs[key] then
        local added, reason = false, 'export_unavailable'
        local ok = pcall(function()
            added, reason = exports['qb-core']:AddItem(key, defs[key])
        end)
        if ok and (added == true or reason == 'item_exists') then
            -- Keep this resource's local shared object in sync as well as qb-core's central item registry.
            QBCore.Shared.Items[key] = defs[key]
            print(('[qb-weed] Registered shared item through qb-core: %s'):format(key))
            return true
        end
        print(('[qb-weed] Could not register shared item %s through qb-core: %s'):format(key, tostring(reason)))
    end

    return false
end

local function ensureAllWeedItems()
    if not QBWeed.AutoRegisterItems then return end
    for itemName, _ in pairs(QBWeed.ItemDefinitions or {}) do
        ensureSharedItem(itemName)
    end
end

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= 'qb-core' then return end
    if GetCurrentResourceName() == 'qb-core' then return end
    CreateThread(function()
        Wait(1000)
        if not refreshCoreObject() then
            print('[qb-weed][HH ITEMS] Could not reconnect to qb-core after its restart; restart qb-weed manually.')
            return
        end
        ensureAllWeedItems()
        print('[qb-weed][HH ITEMS] Re-registered generated weed package items after qb-core restart, including hybrid 1g items.')
    end)
end)

local function canCarryItem(src, itemName, amount)
    amount = amount or 1
    if isOxInventory() then
        local ok, canCarry = pcall(function()
            return exports.ox_inventory:CanCarryItem(src, itemName, amount)
        end)
        return ok and canCarry == true
    end

    if GetResourceState('qb-inventory') == 'started' then
        local ok, canAdd = pcall(function()
            return exports['qb-inventory']:CanAddItem(src, itemName, amount)
        end)
        if ok and canAdd ~= nil then return canAdd == true end
    end

    return true
end

local function addItem(src, itemName, amount, reason)
    amount = amount or 1

    if not ensureSharedItem(itemName) then
        return false, 'missing_item'
    end

    if not canCarryItem(src, itemName, amount) then
        return false, 'full'
    end

    if isOxInventory() then
        local success = exports.ox_inventory:AddItem(src, itemName, amount)
        if success == true or success == 1 then return true end
        return false, 'full'
    end

    local Player = getPlayer(src)
    if Player and Player.Functions and Player.Functions.AddItem then
        local ok, success = pcall(function()
            return Player.Functions.AddItem(itemName, amount, false, false, reason or 'qb-weed:addItem')
        end)
        if ok and success then
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemKey(itemName)], 'add', amount)
            return true
        end
    end

    if GetResourceState('qb-inventory') == 'started' then
        local ok, success = pcall(function()
            return exports['qb-inventory']:AddItem(src, itemName, amount, false, false, reason or 'qb-weed:addItem')
        end)
        if ok and success ~= false then return true end
    end

    return false, 'full'
end


local function addItemWithInfo(src, itemName, amount, info, reason)
    amount = amount or 1

    if not ensureSharedItem(itemName) then
        return false, 'missing_item'
    end

    if not canCarryItem(src, itemName, amount) then
        return false, 'full'
    end

    if isOxInventory() then
        local success = exports.ox_inventory:AddItem(src, itemName, amount, info or nil)
        if success == true or success == 1 then return true end
        return false, 'full'
    end

    local Player = getPlayer(src)
    if Player and Player.Functions and Player.Functions.AddItem then
        local ok, success = pcall(function()
            return Player.Functions.AddItem(itemName, amount, false, info or false, reason or 'qb-weed:addItemWithInfo')
        end)
        if ok and success then
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemKey(itemName)], 'add', amount)
            return true
        end
    end

    if GetResourceState('qb-inventory') == 'started' then
        local ok, success = pcall(function()
            return exports['qb-inventory']:AddItem(src, itemName, amount, false, info or false, reason or 'qb-weed:addItemWithInfo')
        end)
        if ok and success ~= false then return true end
    end

    return false, 'full'
end

local function removeItem(src, itemName, amount, slot, reason)
    amount = amount or 1
    ensureSharedItem(itemName)

    if isOxInventory() then
        local success = exports.ox_inventory:RemoveItem(src, itemName, amount, nil, slot or nil)
        return success == true or success == 1
    end

    local Player = getPlayer(src)
    if Player and Player.Functions and Player.Functions.RemoveItem then
        local ok, success = pcall(function()
            return Player.Functions.RemoveItem(itemName, amount, slot or false, reason or 'qb-weed:removeItem')
        end)
        if ok and success then
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemKey(itemName)], 'remove', amount)
            return true
        end
    end

    if GetResourceState('qb-inventory') == 'started' then
        local ok, success = pcall(function()
            return exports['qb-inventory']:RemoveItem(src, itemName, amount, slot or false, reason or 'qb-weed:removeItem')
        end)
        return ok and success ~= false
    end

    return false
end

local function decodeCoords(coords)
    if type(coords) == 'table' then return coords end
    local ok, decoded = pcall(json.decode, coords or '{}')
    if not ok or not decoded or not decoded.x or not decoded.y or not decoded.z then return nil end
    return decoded
end

local function getPlayerCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return GetEntityCoords(ped)
end

local function isServerDistanceValidationEnabled()
    -- Some servers/resources do not expose reliable player ped coords server-side.
    -- When disabled, client-side placement + server item/DB validation still runs, but distance checks won't block SQL inserts.
    return QBWeed.ServerDistanceValidation == true
end

local function isNearCoords(src, coords, maxDistance)
    if not coords then return false end
    if not isServerDistanceValidationEnabled() then
        return true
    end

    local plyCoords = getPlayerCoords(src)
    if not plyCoords then
        debugPrint(('Server could not read coords for player %s; distance validation blocked action.'):format(tostring(src)))
        return false
    end

    return #(plyCoords - vector3(coords.x, coords.y, coords.z)) <= (maxDistance or QBWeed.ServerInteractDistance or 6.0)
end

local function refreshClients(building)
    TriggerClientEvent('qb-weed:client:refreshHousePlants', -1, building)
end

local function broadcastSinglePlantUpdate(plant)
    if plant and plant.plantid then
        TriggerClientEvent('qb-weed:client:updateSinglePlant', -1, plant)
    end
end

local function getSeedItemName(sort)
    return ('weed_%s_seed'):format(sort)
end


local function getSharedItemLabel(itemName)
    local shared = QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemKey(itemName)]
    return (shared and shared.label) or tostring(itemName or '')
end


local function getOunceGrams()
    return math.max(1, math.floor(tonumber(QBWeed.Packaging and QBWeed.Packaging.OunceGrams) or 28))
end

local function getRawItemName(sort)
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    local ounceItem = plant and plant.item or ('weed_' .. tostring(sort or ''))
    local suffix = tostring(QBWeed.Packaging and QBWeed.Packaging.RawItemSuffix or '_unprocessed')
    return tostring(ounceItem):lower() .. suffix
end

local function getGramItemName(sort)
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    local ounceItem = plant and plant.item or ('weed_' .. tostring(sort or ''))
    local suffix = tostring(QBWeed.Packaging and QBWeed.Packaging.GramItemSuffix or '_1g')
    return tostring(ounceItem):lower() .. suffix
end

local function cleanPackageLabel(sort)
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    local label = tostring((plant and plant.label) or sort or 'Weed')
    label = label:gsub('%s*2g$', ''):gsub('%s*1oz$', ''):gsub('%s*1g$', '')
    return label
end

local function buildPackageInfo(sort, packageType, gramsPerBag, totalGrams, sourcePlant)
    local plant = QBWeed.Plants and QBWeed.Plants[sort] or {}
    local ounceItem = tostring(plant.item or ('weed_' .. tostring(sort or ''))):lower()
    local label = cleanPackageLabel(sort)
    local info = {
        display = true,
        strain = tostring(sort or ''),
        strain_label = label,
        hh_strain_item = ounceItem,
        hh_source_strain = tostring(sort or ''),
        hh_package = packageType,
        hh_grams_per_nugget = tonumber(gramsPerBag) or 1,
        nugget_size_g = tonumber(gramsPerBag) or 1,
        hh_total_grams = tonumber(totalGrams) or tonumber(gramsPerBag) or 1,
        hh_remaining_grams = tonumber(gramsPerBag) or 1,
    }
    if packageType == 'raw' then
        info.hh_unprocessed = true
        info.raw = true
        info.unit_oz = 1
    elseif packageType == '1oz' then
        info.unit_oz = 1
    else
        info.unit_g = tonumber(gramsPerBag) or 1
    end
    if sourcePlant then
        info.gender = sourcePlant.gender
        info.pollinated = sourcePlant.pollinated
        info.pollinated_by = sourcePlant.pollinated_by
        info.pollinated_sort = sourcePlant.pollinated_sort
        info.quality = math.max(1, math.min(100, math.floor(tonumber(sourcePlant.health) or 1)))
    end
    return info
end

-- HH v38: validate and expose the complete package chain for every registered strain.
-- Every growable strain must have: seed -> raw harvest -> 1oz package -> 1g package.
local function getRequiredStrainItems(sort)
    sort = tostring(sort or ''):lower()
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    if not plant then return nil end
    local ounceItem = tostring(plant.item or ('weed_' .. sort)):lower()
    local rawSuffix = tostring(QBWeed.Packaging and QBWeed.Packaging.RawItemSuffix or '_unprocessed')
    local gramSuffix = tostring(QBWeed.Packaging and QBWeed.Packaging.GramItemSuffix or '_1g')
    return {
        seed = getSeedItemName(sort),
        raw = ounceItem .. rawSuffix,
        ounce = ounceItem,
        gram = ounceItem .. gramSuffix,
    }
end

local function ensureStrainPackageItems(sort)
    local items = getRequiredStrainItems(sort)
    if not items then return false, nil, { 'unknown_strain:' .. tostring(sort or '') } end
    local missing = {}
    for _, itemName in pairs(items) do
        if not ensureSharedItem(itemName) then
            missing[#missing + 1] = itemName
        end
    end
    return #missing == 0, items, missing
end

local function auditStrainPackages()
    local strainCount, packageCount = 0, 0
    local missing = {}
    for sort, _ in pairs(QBWeed.Plants or {}) do
        strainCount = strainCount + 1
        local ok, items, absent = ensureStrainPackageItems(sort)
        if items then
            for _ in pairs(items) do packageCount = packageCount + 1 end
        end
        if not ok then
            for _, itemName in ipairs(absent or {}) do missing[#missing + 1] = itemName end
        end
    end
    if #missing == 0 then
        print(('[qb-weed][HH STRAIN AUDIT] READY: %sx growable strains / %sx seed+raw+1oz+1g item links validated.'):format(strainCount, packageCount))
    else
        print(('[qb-weed][HH STRAIN AUDIT] FAILED: %sx missing package items: %s'):format(#missing, table.concat(missing, ', ')))
    end
    return strainCount, packageCount, missing
end

exports('EnsureWeedPackageItem', function(itemName)
    local key = itemKey(itemName)
    if key == '' or not (QBWeed.ItemDefinitions and QBWeed.ItemDefinitions[key]) then
        return false, 'unknown_package_item'
    end
    return ensureSharedItem(key), key
end)

exports('EnsureWeedStrainPackages', function(sort)
    return ensureStrainPackageItems(sort)
end)

local function isNearStation(src, station)
    if not station or station.ServerDistanceValidation ~= true then
        return true
    end
    local coords = station.Coords
    if not coords then return false end
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local plyCoords = GetEntityCoords(ped)
    return #(plyCoords - vector3(coords.x, coords.y, coords.z)) <= ((station.InteractionDistance or 2.0) + 1.5)
end

local function getProcessingRows(src)
    local rows = {}
    local ounceGrams = getOunceGrams()
    for sort, plant in pairs(QBWeed.Plants or {}) do
        local ounceItem = tostring(plant.item or ('weed_' .. sort)):lower()
        local gramItem = getGramItemName(sort)
        ensureSharedItem(ounceItem)
        ensureSharedItem(gramItem)
        local ounceCount = getItemCount(src, ounceItem)
        local gramCount = getItemCount(src, gramItem)
        if ounceCount > 0 or gramCount > 0 then
            rows[#rows + 1] = {
                sort = sort,
                label = cleanPackageLabel(sort),
                ounceItem = ounceItem,
                gramItem = gramItem,
                ounces = ounceCount,
                grams = gramCount,
                totalGrams = (ounceCount * ounceGrams) + gramCount,
            }
        end
    end
    table.sort(rows, function(a, b) return tostring(a.label) < tostring(b.label) end)
    return rows
end

local function getNamedCross(motherSort, fatherSort)
    local hybrid = QBWeed.HybridBreeding or {}
    local crosses = hybrid.NamedCrosses or {}
    motherSort = tostring(motherSort or ''):lower()
    fatherSort = tostring(fatherSort or ''):lower()
    local row = crosses[motherSort]
    local entry = type(row) == 'table' and row[fatherSort] or nil
    if type(entry) ~= 'table' then return nil end
    local sort = tostring(entry.sort or ''):lower()
    if sort == '' then return nil end
    return entry
end

local function getHybridSort(motherSort, fatherSort)
    local hybrid = QBWeed.HybridBreeding or {}
    if hybrid.Enabled == false or hybrid.NamedHybridSeeds == false then return nil end

    motherSort = tostring(motherSort or ''):lower()
    fatherSort = tostring(fatherSort or ''):lower()
    if motherSort == '' or fatherSort == '' or motherSort == fatherSort then return nil end
    if not QBWeed.Plants[motherSort] or not QBWeed.Plants[fatherSort] then return nil end

    if hybrid.AllowHybridReCross ~= true then
        if QBWeed.Plants[motherSort].isHybrid or QBWeed.Plants[fatherSort].isHybrid then
            return nil
        end
    end

    local namedCross = getNamedCross(motherSort, fatherSort)
    if namedCross then return tostring(namedCross.sort):lower() end

    if hybrid.FallbackRawCrosses == false or hybrid.NamedCrossesOnly == true then
        return nil
    end

    return motherSort .. (hybrid.Separator or '_x_') .. fatherSort
end

local function getHybridSeedItemName(motherSort, fatherSort)
    local hybridSort = getHybridSort(motherSort, fatherSort)
    if not hybridSort or not QBWeed.Plants[hybridSort] then return nil, nil end
    return getSeedItemName(hybridSort), hybridSort
end

-- HH v31: use only pollen sources that can actually create a configured cross seed
-- when preferring cross breeding. This keeps the named-strain catalog controlled while
-- preventing a closer same-strain male from stealing a valid hybrid result.
local function canProduceCrossSeed(motherSort, fatherSort)
    local itemName, hybridSort = getHybridSeedItemName(motherSort, fatherSort)
    return itemName ~= nil and hybridSort ~= nil
end

local function isFertilizerItem(itemName)
    itemName = tostring(itemName or ''):lower()
    if itemName == '' then return false end
    for _, allowed in ipairs(QBWeed.FertilizerItems or { 'weed_nutrition' }) do
        if itemName == tostring(allowed):lower() then
            return true
        end
    end
    return false
end

local function resolveFertilizerItem(src, requestedItem)
    requestedItem = tostring(requestedItem or ''):lower()
    if isFertilizerItem(requestedItem) and hasItem(src, requestedItem, 1) then
        return requestedItem
    end

    for _, itemName in ipairs(QBWeed.FertilizerItems or { 'weed_nutrition' }) do
        local key = tostring(itemName or ''):lower()
        if key ~= '' and hasItem(src, key, 1) then
            return key
        end
    end

    return nil
end


local function getRollingConfig()
    return QBWeed.Rolling or {}
end

local function getRollableWeedItems()
    local rolling = getRollingConfig()
    local order = rolling.PreferredStrainOrder or {}
    local items = {}
    local seen = {}

    for _, itemName in ipairs(order) do
        local key = tostring(itemName or ''):lower()
        if key ~= '' and not seen[key] then
            items[#items + 1] = key
            seen[key] = true
        end
    end

    for sort, plant in pairs(QBWeed.Plants or {}) do
        local itemName = tostring((plant and plant.item) or ('weed_' .. tostring(sort))):lower()
        if itemName ~= '' and not seen[itemName] then
            items[#items + 1] = itemName
            seen[itemName] = true
        end
    end

    return items
end

local function getWeedLabelFromItem(itemName)
    itemName = tostring(itemName or ''):lower()
    for _, plant in pairs(QBWeed.Plants or {}) do
        if plant and tostring(plant.item or ''):lower() == itemName then
            return plant.label or itemName
        end
    end
    local shared = QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemName]
    return (shared and shared.label) or itemName
end

local function findRollableWeed(src)
    local amountNeeded = tonumber((getRollingConfig()).WeedAmount) or 1
    for _, itemName in ipairs(getRollableWeedItems()) do
        if hasItem(src, itemName, amountNeeded) then
            return itemName, getWeedLabelFromItem(itemName)
        end
    end
    return nil, nil
end

local function rollJointForPlayer(src, requestedPaper)
    local rolling = getRollingConfig()
    if rolling.Enabled == false then
        notify(src, 'Joint rolling is disabled.', 'error')
        return
    end

    local paperItem = tostring(requestedPaper or rolling.PaperItem or 'rolling_paper'):lower()
    local jointItem = tostring(rolling.OutputItem or 'joint'):lower()
    local paperAmount = tonumber(rolling.PaperAmount) or 1
    local weedAmount = tonumber(rolling.WeedAmount) or 1
    local outputAmount = tonumber(rolling.OutputAmount) or 1

    ensureSharedItem(paperItem)
    ensureSharedItem(jointItem)

    if not hasItem(src, paperItem, paperAmount) then
        notify(src, 'You need rolling paper.', 'error', 3500)
        return
    end

    local weedItem, weedLabel = findRollableWeed(src)
    if not weedItem then
        notify(src, 'You need harvested weed to roll a joint.', 'error', 4500)
        return
    end

    if not canCarryItem(src, jointItem, outputAmount) then
        notify(src, 'Your pockets are full.', 'error', 3500)
        return
    end

    if not removeItem(src, paperItem, paperAmount, false, 'qb-weed:server:rollJoint-paper') then
        notify(src, 'Could not remove rolling paper.', 'error', 3500)
        return
    end

    if not removeItem(src, weedItem, weedAmount, false, 'qb-weed:server:rollJoint-weed') then
        addItem(src, paperItem, paperAmount, 'qb-weed:server:rollJoint-refund-paper')
        notify(src, 'Could not remove weed. Rolling paper refunded.', 'error', 4500)
        return
    end

    local info = {
        strain = weedLabel or weedItem,
        weed = weedItem,
        rolled = os.time(),
    }

    local added, reason = addItemWithInfo(src, jointItem, outputAmount, info, 'qb-weed:server:rollJoint')
    if not added then
        addItem(src, paperItem, paperAmount, 'qb-weed:server:rollJoint-refund-paper')
        addItem(src, weedItem, weedAmount, 'qb-weed:server:rollJoint-refund-weed')
        notify(src, ('Could not make joint (%s). Items refunded.'):format(tostring(reason)), 'error', 5500)
        return
    end

    notify(src, ('Rolled %sx joint with %s.'):format(outputAmount, weedLabel or weedItem), 'success', 4500)
end


local function resolveSeedForPlant(src, sort, seedItem)
    local strainSeed = getSeedItemName(sort)
    local genericSeed = 'weed_seeds'
    local used = seedItem and tostring(seedItem):lower() or nil

    -- If inventory passed the exact used item, trust that path but support generic weed_seeds too.
    if used and used ~= '' and used ~= 'false' then
        if used == strainSeed then
            if hasItem(src, strainSeed, 1) then return strainSeed end
            return nil, ('missing %s'):format(strainSeed)
        end

        if QBWeed.EnableGenericWeedSeeds and used == genericSeed then
            if hasItem(src, genericSeed, 1) then return genericSeed end
            return nil, ('missing %s'):format(genericSeed)
        end

        return nil, ('used %s but this strain needs %s%s'):format(used, strainSeed, QBWeed.EnableGenericWeedSeeds and ' or weed_seeds' or '')
    end

    -- Some qb-inventory versions do not pass the item name/slot through the usable-item callback.
    -- In that case, find any valid seed the player has.
    if hasItem(src, strainSeed, 1) then return strainSeed end
    if QBWeed.EnableGenericWeedSeeds and hasItem(src, genericSeed, 1) then return genericSeed end

    return nil, ('missing %s%s'):format(strainSeed, QBWeed.EnableGenericWeedSeeds and ' or weed_seeds' or '')
end


local function getPollinationConfig()
    return QBWeed.Pollination or {}
end

local function isPollinationEnabled()
    return getPollinationConfig().Enabled == true
end

local function isMalePlant(plant)
    local gender = tostring((plant and plant.gender) or ''):lower()
    local maleGender = tostring((getPollinationConfig()).MaleGender or 'man'):lower()
    return gender == maleGender or gender == 'male' or gender == 'm' or gender == 'man'
end

local function isFemalePlant(plant)
    local gender = tostring((plant and plant.gender) or ''):lower()
    local femaleGender = tostring((getPollinationConfig()).FemaleGender or 'woman'):lower()
    return gender == femaleGender or gender == 'female' or gender == 'f' or gender == 'woman'
end

local function isPlantPollinated(plant)
    local value = plant and plant.pollinated
    if value == true then return true end
    if value == false or value == nil then return false end
    value = tostring(value):lower()
    return value == '1' or value == 'true' or value == 'yes'
end

local function sameGrowBucket(a, b)
    return tostring((a and a.building) or '') == tostring((b and b.building) or '')
end

local function plantDistance(a, b)
    local ac = decodeCoords(a and a.coords)
    local bc = decodeCoords(b and b.coords)
    if not ac or not bc then return nil end
    return #(vector3(ac.x, ac.y, ac.z) - vector3(bc.x, bc.y, bc.z))
end

local function runPollinationCycle()
    if not isPollinationEnabled() then return 0 end
    if QBWeed.AutoFixDatabase ~= false and not DB_READY then
        ensureDatabaseSchema()
    end

    local poll = getPollinationConfig()
    local distance = tonumber(poll.Distance) or 8.0
    local minMaleGrowth = tonumber(poll.MinMaleGrowth) or 25
    local minFemaleGrowth = tonumber(poll.MinFemaleGrowth) or 25

    local plants = MySQL.query.await('SELECT * FROM house_plants WHERE health > 0', {}) or {}
    local males = {}
    local females = {}

    for i = 1, #plants do
        local plant = plants[i]
        local progress = tonumber(plant.progress) or 0
        if QBWeed.Plants[plant.sort] then
            if isMalePlant(plant) and progress >= minMaleGrowth then
                males[#males + 1] = plant
            elseif isFemalePlant(plant) and progress >= minFemaleGrowth then
                local alreadyPollinated = isPlantPollinated(plant)
                local femaleSort = tostring(plant.sort or ''):lower()
                local currentPollenSort = tostring(plant.pollinated_sort or ''):lower()
                local canUpgradeSameStrain = poll.UpgradeSameStrainPollinationToCross ~= false
                    and alreadyPollinated
                    and (currentPollenSort == '' or currentPollenSort == femaleSort)

                if not alreadyPollinated or canUpgradeSameStrain then
                    females[#females + 1] = plant
                end
            end
        end
    end

    local changed = 0
    for _, female in ipairs(females) do
        local femaleSort = tostring(female.sort or ''):lower()
        local existingPollenSort = tostring(female.pollinated_sort or ''):lower()
        local alreadyPollinated = isPlantPollinated(female)
        local nearestMale = nil
        local nearestDistance = distance + 0.001
        local bestCrossMale = nil
        local bestCrossDistance = distance + 0.001

        for _, male in ipairs(males) do
            if sameGrowBucket(female, male) and tostring(female.plantid) ~= tostring(male.plantid) then
                local dist = plantDistance(female, male)
                if dist and dist <= distance then
                    if dist < nearestDistance then
                        nearestMale = male
                        nearestDistance = dist
                    end

                    local maleSort = tostring(male.sort or ''):lower()
                    if maleSort ~= femaleSort and canProduceCrossSeed(femaleSort, maleSort) and dist < bestCrossDistance then
                        bestCrossMale = male
                        bestCrossDistance = dist
                    end
                end
            end
        end

        local bestMale = nearestMale
        local bestDistance = nearestDistance
        if poll.PreferCrossStrainMale ~= false and bestCrossMale then
            bestMale = bestCrossMale
            bestDistance = bestCrossDistance
        end

        -- A female already pollinated by its own strain may be upgraded to a valid
        -- cross; do not repeatedly rewrite rows if the pollen source did not improve.
        if alreadyPollinated and bestMale and tostring(bestMale.sort or ''):lower() == existingPollenSort then
            bestMale = nil
        end

        if alreadyPollinated and bestMale and tostring(bestMale.sort or ''):lower() == femaleSort then
            bestMale = nil
        end

        if bestMale then
            -- HH v18: use the stable plant identity instead of relying only on SQL id.
            -- Some older/imported house_plants tables can expose id strangely through oxmysql,
            -- causing the debug report to find an eligible pair while the UPDATE affects 0 rows.
            local ok, affectedOrErr = pcall(function()
                local affected = MySQL.update.await([[UPDATE house_plants
                    SET pollinated = 1, pollinated_by = ?, pollinated_sort = ?
                    WHERE plantid = ? AND building = ? AND sort = ?]], {
                    tostring(bestMale.plantid),
                    tostring(bestMale.sort),
                    tostring(female.plantid),
                    tostring(female.building or ''),
                    tostring(female.sort)
                }) or 0

                -- Fallback for tables/resources that somehow changed plantid/building/sort.
                if affected <= 0 and female.id ~= nil then
                    affected = MySQL.update.await([[UPDATE house_plants
                        SET pollinated = 1, pollinated_by = ?, pollinated_sort = ?
                        WHERE id = ?]], {
                        tostring(bestMale.plantid),
                        tostring(bestMale.sort),
                        female.id
                    }) or 0
                end

                return affected
            end)
            if not ok then
                print(('[qb-weed][POLLINATION ERROR] Could not update female plant id=%s plantid=%s. Database columns may be missing/bad. Error: %s'):format(
                    tostring(female.id), tostring(female.plantid), tostring(affectedOrErr)
                ))
            end
            local affected = ok and tonumber(affectedOrErr) or 0
            if affected > 0 then
                changed = changed + affected

                -- HH v19: immediately push the updated row to clients. A normal full refresh can be delayed,
                -- and some oxmysql builds return tinyint(1) as boolean true, so the nearby text looked stale.
                local updatedFemale = MySQL.single.await([[SELECT * FROM house_plants
                    WHERE plantid = ? AND building = ? AND sort = ? LIMIT 1]], {
                    tostring(female.plantid), tostring(female.building or ''), tostring(female.sort)
                })
                if updatedFemale then
                    broadcastSinglePlantUpdate(updatedFemale)
                end

                local actionLabel = alreadyPollinated and 'cross-upgraded' or 'pollinated'
                print(('[qb-weed][POLLINATION] Female %s (%s) %s by male %s (%s), distance %.2fm'):format(
                    tostring(female.plantid), tostring(female.sort), actionLabel, tostring(bestMale.plantid), tostring(bestMale.sort), bestDistance
                ))
            else
                print(('[qb-weed][POLLINATION WARN] Eligible pair found but SQL update affected 0 rows. female id=%s plantid=%s building=%s sort=%s | male plantid=%s sort=%s'):format(
                    tostring(female.id), tostring(female.plantid), tostring(female.building), tostring(female.sort), tostring(bestMale.plantid), tostring(bestMale.sort)
                ))
            end
        end
    end

    if changed > 0 then
        print(('[qb-weed][POLLINATION] Pollinated %s female plant(s).'):format(changed))
        refreshClients()
    end

    return changed
end

local function getPollinationReport()
    local poll = getPollinationConfig()
    local distance = tonumber(poll.Distance) or 8.0
    local minMaleGrowth = tonumber(poll.MinMaleGrowth) or 25
    local minFemaleGrowth = tonumber(poll.MinFemaleGrowth) or 25
    local plants = MySQL.query.await('SELECT * FROM house_plants WHERE health > 0', {}) or {}

    local report = {
        enabled = isPollinationEnabled(),
        distance = distance,
        minMaleGrowth = minMaleGrowth,
        minFemaleGrowth = minFemaleGrowth,
        total = #plants,
        males = 0,
        females = 0,
        eligibleMales = 0,
        eligibleFemales = 0,
        tooYoungMales = 0,
        tooYoungFemales = 0,
        alreadyPollinatedFemales = 0,
        invalidStrain = 0,
        closestAnyPair = nil,
        closestEligiblePair = nil,
        reasons = {},
        last = plants,
    }

    local males = {}
    local females = {}

    for i = 1, #plants do
        local plant = plants[i]
        local progress = tonumber(plant.progress) or 0
        local validStrain = QBWeed.Plants[plant.sort] ~= nil
        if not validStrain then report.invalidStrain = report.invalidStrain + 1 end

        if validStrain and isMalePlant(plant) then
            report.males = report.males + 1
            if progress >= minMaleGrowth then
                report.eligibleMales = report.eligibleMales + 1
                males[#males + 1] = plant
            else
                report.tooYoungMales = report.tooYoungMales + 1
            end
        elseif validStrain and isFemalePlant(plant) then
            report.females = report.females + 1
            if isPlantPollinated(plant) then
                report.alreadyPollinatedFemales = report.alreadyPollinatedFemales + 1
            elseif progress >= minFemaleGrowth then
                report.eligibleFemales = report.eligibleFemales + 1
                females[#females + 1] = plant
            else
                report.tooYoungFemales = report.tooYoungFemales + 1
            end
        end
    end

    -- Closest male/female pair of any growth level, useful when the result is 0.
    for i = 1, #plants do
        local a = plants[i]
        if QBWeed.Plants[a.sort] and isFemalePlant(a) then
            for j = 1, #plants do
                local b = plants[j]
                if QBWeed.Plants[b.sort] and isMalePlant(b) and sameGrowBucket(a, b) and tostring(a.plantid) ~= tostring(b.plantid) then
                    local dist = plantDistance(a, b)
                    if dist and (not report.closestAnyPair or dist < report.closestAnyPair.distance) then
                        report.closestAnyPair = {
                            female = tostring(a.plantid),
                            femaleSort = tostring(a.sort),
                            femaleProgress = tonumber(a.progress) or 0,
                            male = tostring(b.plantid),
                            maleSort = tostring(b.sort),
                            maleProgress = tonumber(b.progress) or 0,
                            distance = dist,
                            inRange = dist <= distance,
                        }
                    end
                end
            end
        end
    end

    for _, female in ipairs(females) do
        for _, male in ipairs(males) do
            if sameGrowBucket(female, male) and tostring(female.plantid) ~= tostring(male.plantid) then
                local dist = plantDistance(female, male)
                if dist and (not report.closestEligiblePair or dist < report.closestEligiblePair.distance) then
                    report.closestEligiblePair = {
                        female = tostring(female.plantid),
                        femaleSort = tostring(female.sort),
                        male = tostring(male.plantid),
                        maleSort = tostring(male.sort),
                        distance = dist,
                        inRange = dist <= distance,
                    }
                end
            end
        end
    end

    if report.total <= 0 then
        report.reasons[#report.reasons + 1] = 'No weed plants exist in SQL.'
    end
    if report.males <= 0 then
        report.reasons[#report.reasons + 1] = 'No male plants found. Plant more seeds or use /weedsetmale on one test plant.'
    end
    if report.females <= 0 then
        report.reasons[#report.reasons + 1] = 'No female plants found. Plant more seeds or use /weedsetfemale on one test plant.'
    end
    if report.eligibleMales <= 0 and report.males > 0 then
        report.reasons[#report.reasons + 1] = ('Male plant(s) are too young. Need %s%%+ growth.'):format(minMaleGrowth)
    end
    if report.eligibleFemales <= 0 and report.females > 0 then
        report.reasons[#report.reasons + 1] = ('Female plant(s) are too young, already pollinated, or both. Need %s%%+ growth and unpollinated.'):format(minFemaleGrowth)
    end
    if report.closestEligiblePair and not report.closestEligiblePair.inRange then
        report.reasons[#report.reasons + 1] = ('Closest eligible male/female pair is %.2fm apart; max is %.2fm.'):format(report.closestEligiblePair.distance, distance)
    elseif not report.closestEligiblePair and report.eligibleMales > 0 and report.eligibleFemales > 0 then
        report.reasons[#report.reasons + 1] = 'Eligible male/female plants are not in the same grow bucket or have bad coords.'
    end

    return report
end

local function buildPollinationDebugLines(report)
    report = report or {}
    local lines = {}
    lines[#lines + 1] = ('Pollination enabled=%s | total=%s | males=%s eligible=%s | females=%s eligible=%s | already=%s | range=%sm | min=%s%%/%s%%'):format(
        tostring(report.enabled),
        tostring(report.total or 0),
        tostring(report.males or 0),
        tostring(report.eligibleMales or 0),
        tostring(report.females or 0),
        tostring(report.eligibleFemales or 0),
        tostring(report.alreadyPollinatedFemales or 0),
        tostring(report.distance or 8.0),
        tostring(report.minMaleGrowth or 25),
        tostring(report.minFemaleGrowth or 25)
    )

    if report.closestAnyPair then
        local p = report.closestAnyPair
        lines[#lines + 1] = ('Closest male/female pair: female %s %s %s%% + male %s %s %s%% | %.2fm | inRange=%s'):format(
            tostring(p.female), tostring(p.femaleSort), tostring(p.femaleProgress),
            tostring(p.male), tostring(p.maleSort), tostring(p.maleProgress),
            tonumber(p.distance) or 0.0, tostring(p.inRange)
        )
    end

    if report.closestEligiblePair then
        local p = report.closestEligiblePair
        lines[#lines + 1] = ('Closest eligible pair: female %s %s + male %s %s | %.2fm | inRange=%s'):format(
            tostring(p.female), tostring(p.femaleSort), tostring(p.male), tostring(p.maleSort), tonumber(p.distance) or 0.0, tostring(p.inRange)
        )
    end

    if report.reasons and #report.reasons > 0 then
        for _, reason in ipairs(report.reasons) do
            lines[#lines + 1] = tostring(reason)
        end
    elseif tonumber(report.eligibleMales or 0) > 0 and tonumber(report.eligibleFemales or 0) > 0 then
        lines[#lines + 1] = 'Eligible plants exist. Run /weedpollinate. If it returns 0, check server console for POLLINATION WARN/ERROR.'
    end

    return lines
end

local function sendPollinationDebug(src, report)
    local lines = buildPollinationDebugLines(report or getPollinationReport())
    if src == 0 then
        for _, line in ipairs(lines) do
            print(('[qb-weed][pollination] %s'):format(line))
        end
        return
    end

    notify(src, lines[1] or 'No pollination data found.', 'primary', 12000)
    TriggerClientEvent('qb-weed:client:pollinationDebugLines', src, lines)
    for _, line in ipairs(lines) do
        print(('[qb-weed][pollination][%s] %s'):format(tostring(src), line))
    end
end

local function canUsePollinationCommand(src, commandType)
    if src == 0 then return true end
    local poll = getPollinationConfig()

    if commandType == 'debug' and poll.DebugCommandsAdminOnly == false then return true end
    if commandType == 'manual' and poll.ManualCheckAdminOnly == false then return true end
    if commandType == 'dev' and QBWeed.DevCommands == true then return true end

    return isWeedAdmin(src, 'command.weedpollination')
end

local function runManualPollination(src)
    if not canUsePollinationCommand(src, 'manual') then
        notify(src, 'No permission.', 'error')
        return
    end

    local affected = runPollinationCycle()
    local report = getPollinationReport()

    if src == 0 then
        print(('[qb-weed] weedpollinate pollinated %s plant(s).'):format(tostring(affected)))
    else
        local msgType = (affected and affected > 0) and 'success' or 'primary'
        notify(src, ('Pollination check complete. Pollinated %s female plant(s).'):format(tostring(affected)), msgType, 7500)
    end

    if affected <= 0 then
        sendPollinationDebug(src, report)
    end

    refreshClients()
end

local function getDealerItem(itemName)
    local dealer = QBWeed.SeedDealer or {}
    for _, item in ipairs(dealer.Items or {}) do
        if item.name == itemName then
            return item
        end
    end
    return nil
end

local function isNearDealer(src)
    local dealer = QBWeed.SeedDealer or {}
    if not dealer.Enabled or not dealer.Coords then return false end
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local plyCoords = GetEntityCoords(ped)
    local coords = dealer.Coords
    return #(plyCoords - vector3(coords.x, coords.y, coords.z)) <= ((dealer.InteractionDistance or 2.0) + 1.5)
end

-- HH v40: payment method is server-validated; clients cannot charge arbitrary accounts.
local function getDealerPaymentMethod(requestedMethod)
    local dealer = QBWeed.SeedDealer or {}
    local requested = tostring(requestedMethod or dealer.DefaultPaymentMethod or 'cash'):lower()
    local methods = dealer.PaymentMethods or {
        { account = 'cash', label = 'Cash' },
        { account = 'bank', label = 'Bank Account' },
    }

    for _, method in ipairs(methods) do
        local account = tostring(method.account or ''):lower()
        if account == requested and (account == 'cash' or account == 'bank') then
            return account, tostring(method.label or account)
        end
    end

    return nil, nil
end


RegisterNetEvent('qb-weed:server:rollJoint', function(paperItem)
    local src = source
    if src == 0 then return end
    rollJointForPlayer(src, paperItem)
end)

RegisterCommand('rolljoint', function(src)
    if src == 0 then
        print('[qb-weed] /rolljoint can only be used in-game.')
        return
    end
    rollJointForPlayer(src, (QBWeed.Rolling and QBWeed.Rolling.PaperItem) or 'rolling_paper')
end, false)

RegisterNetEvent('qb-weed:server:buyDealerItem', function(itemName, amount, requestedPaymentMethod)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    local dealer = QBWeed.SeedDealer or {}
    if not dealer.Enabled then return end

    if not isNearDealer(src) then
        notify(src, 'You are not near the grow supply dealer.', 'error')
        return
    end

    amount = math.floor(tonumber(amount) or 1)
    if amount < 1 then amount = 1 end
    local maxAmount = tonumber(dealer.MaxBuyAmount) or 100
    if maxAmount < 1 then maxAmount = 1 end
    if amount > maxAmount then amount = maxAmount end

    local shopItem = getDealerItem(itemName)
    if not shopItem then
        notify(src, 'That grow supply item is not sold here.', 'error')
        return
    end

    local price = math.floor((tonumber(shopItem.price) or 0) * amount)
    if price < 0 then return end

    local paymentAccount, paymentLabel = getDealerPaymentMethod(requestedPaymentMethod)
    if not paymentAccount then
        notify(src, 'That payment method is not accepted here.', 'error')
        return
    end

    if not Player.Functions.RemoveMoney(paymentAccount, price, 'qb-weed-grow-supply') then
        notify(src, ('You need $%s in your %s.'):format(price, paymentLabel), 'error')
        return
    end

    local added, failReason = addItem(src, shopItem.name, amount, 'qb-weed:dealer')
    if not added then
        Player.Functions.AddMoney(paymentAccount, price, 'qb-weed-grow-supply-refund')
        if failReason == 'missing_item' then
            notify(src, ('Missing item definition for %s in qb-core/shared/items.lua. %s refunded.'):format(shopItem.name, paymentLabel), 'error', 7500)
        else
            notify(src, ('Your pockets are full. %s refunded.'):format(paymentLabel), 'error')
        end
        return
    end

    notify(src, ('Bought %sx %s for $%s using %s.'):format(amount, shopItem.label or shopItem.name, price, paymentLabel), 'success')
end)



QBCore.Functions.CreateCallback('qb-weed:server:getProcessingInventory', function(source, cb)
    cb(getProcessingRows(source))
end)


RegisterCommand('weedpressdebug', function(src)
    if src == 0 then
        print('[qb-weed] /weedpressdebug can only read a player inventory in-game.')
        return
    end
    local cfg = QBWeed.ExtractionPress or {}
    local rows = getProcessingRows(src)
    local totalGrams = 0
    local parts = {}
    for _, row in ipairs(rows) do
        totalGrams = totalGrams + (tonumber(row.totalGrams) or 0)
        if (tonumber(row.ounces) or 0) > 0 or (tonumber(row.grams) or 0) > 0 then
            parts[#parts + 1] = ('%s: %soz/%sg'):format(row.label or row.sort, row.ounces or 0, row.grams or 0)
        end
    end
    local outputItem = tostring(cfg.OutputItem or 'weed_wax'):lower()
    ensureSharedItem(outputItem)
    local canCarry = canCarryItem(src, outputItem, math.max(1, tonumber(cfg.OutputAmount) or 1))
    local msg = ('Press debug: available=%sg | needs=%sg/batch | output=%s x%s | canCarry=%s | %s'):format(totalGrams, tonumber(cfg.InputGrams) or getOunceGrams(), outputItem, tonumber(cfg.OutputAmount) or 1, tostring(canCarry), table.concat(parts, ', '))
    notify(src, msg:sub(1, 240), 'primary', 10000)
    print(('^5[qb-weed][press-debug]^7 src=%s %s'):format(src, msg))
end, false)

RegisterNetEvent('qb-weed:server:processOunceBags', function(sort, amount)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    local cfg = QBWeed.Processing or {}
    if cfg.Enabled == false then
        notify(src, 'Weed processing is disabled.', 'error')
        return
    end
    if not isNearStation(src, cfg) then
        notify(src, 'You are not near the weed processing table.', 'error')
        return
    end

    sort = tostring(sort or ''):lower()
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    if not plant then
        notify(src, 'Unknown strain package.', 'error')
        return
    end

    amount = math.floor(tonumber(amount) or 1)
    if amount < 1 then amount = 1 end
    local maxBatch = tonumber(cfg.MaxBatch) or 100
    if amount > maxBatch then amount = maxBatch end

    local ounceItem = tostring(plant.item or ('weed_' .. sort)):lower()
    local gramItem = getGramItemName(sort)
    local outputPer = math.max(1, math.floor(tonumber(cfg.OutputGramAmount) or getOunceGrams()))
    local outAmount = amount * outputPer

    if getItemCount(src, ounceItem) < amount then
        notify(src, ('You need %sx %s.'):format(amount, getSharedItemLabel(ounceItem)), 'error')
        return
    end
    ensureSharedItem(gramItem)
    if not canCarryItem(src, gramItem, outAmount) then
        notify(src, 'Your pockets are too full for the 1g bags.', 'error')
        return
    end
    if not removeItem(src, ounceItem, amount, false, 'qb-weed:process-ounce-remove') then
        notify(src, ('Could not remove %s.'):format(getSharedItemLabel(ounceItem)), 'error')
        return
    end

    local info = buildPackageInfo(sort, '1g', 1, outAmount, nil)
    local ok, reason = addItemWithInfo(src, gramItem, outAmount, info, 'qb-weed:process-ounce-add-grams')
    if not ok then
        addItem(src, ounceItem, amount, 'qb-weed:process-ounce-rollback')
        notify(src, ('Could not add 1g bags (%s). Ounce bag refunded.'):format(reason or 'unknown'), 'error', 7500)
        return
    end

    notify(src, ('Broke down %sx %s into %sx %s.'):format(amount, getSharedItemLabel(ounceItem), outAmount, getSharedItemLabel(gramItem)), 'success', 6500)
end)

RegisterNetEvent('qb-weed:server:pressWax', function(amount)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    local cfg = QBWeed.ExtractionPress or {}
    if cfg.Enabled == false then
        notify(src, 'Extraction press is disabled.', 'error')
        return
    end
    if not isNearStation(src, cfg) then
        notify(src, 'You are not near the extraction press.', 'error')
        return
    end

    amount = math.floor(tonumber(amount) or 1)
    if amount < 1 then amount = 1 end
    local maxBatch = tonumber(cfg.MaxBatch) or 50
    if amount > maxBatch then amount = maxBatch end

    local inputGrams = math.max(1, math.floor(tonumber(cfg.InputGrams) or getOunceGrams()))
    local needed = amount * inputGrams
    local rows = getProcessingRows(src)
    local available = 0
    for _, row in ipairs(rows) do
        available = available + (tonumber(row.totalGrams) or 0)
    end
    if available < needed then
        notify(src, ('Need %sg of weed bags for the press. You have %sg.'):format(needed, available), 'error', 6500)
        return
    end

    local outputItem = tostring(cfg.OutputItem or 'weed_wax'):lower()
    local outputAmount = amount * math.max(1, math.floor(tonumber(cfg.OutputAmount) or 1))
    ensureSharedItem(outputItem)
    if not canCarryItem(src, outputItem, outputAmount) then
        notify(src, ('Your pockets are too full for %sx %s.'):format(outputAmount, getSharedItemLabel(outputItem)), 'error')
        return
    end

    local remaining = needed
    local ounceGrams = getOunceGrams()
    local consumedText = {}
    local consumedItems = {}

    local function rememberConsumed(itemName, count)
        if count <= 0 then return end
        consumedText[#consumedText + 1] = ('%sx %s'):format(count, getSharedItemLabel(itemName))
        consumedItems[#consumedItems + 1] = { item = itemName, amount = count }
    end

    local function refundConsumed()
        for _, entry in ipairs(consumedItems) do
            addItem(src, entry.item, entry.amount, 'qb-weed:press-refund')
        end
    end

    -- Use exact 1g bags for odd amounts first, then 1oz bags, then more 1g bags.
    -- This lets the press use whatever is available instead of demanding perfect stacks.
    local odd = remaining % ounceGrams
    if odd > 0 then
        for _, row in ipairs(rows) do
            if odd <= 0 then break end
            local count = getItemCount(src, row.gramItem)
            local take = math.min(odd, count)
            if take > 0 then
                if not removeItem(src, row.gramItem, take, false, 'qb-weed:press-remove-odd-grams') then
                    refundConsumed()
                    notify(src, ('Could not remove %s. Inputs refunded.'):format(getSharedItemLabel(row.gramItem)), 'error')
                    return
                end
                rememberConsumed(row.gramItem, take)
                remaining = remaining - take
                odd = odd - take
            end
        end
    end

    for _, row in ipairs(rows) do
        if remaining < ounceGrams then break end
        local take = math.min(math.floor(remaining / ounceGrams), tonumber(row.ounces) or 0)
        if take > 0 then
            if not removeItem(src, row.ounceItem, take, false, 'qb-weed:press-remove-ounce') then
                refundConsumed()
                notify(src, ('Could not remove %s. Inputs refunded.'):format(getSharedItemLabel(row.ounceItem)), 'error')
                return
            end
            rememberConsumed(row.ounceItem, take)
            remaining = remaining - (take * ounceGrams)
        end
    end

    for _, row in ipairs(rows) do
        if remaining <= 0 then break end
        local count = getItemCount(src, row.gramItem)
        local take = math.min(remaining, count)
        if take > 0 then
            if not removeItem(src, row.gramItem, take, false, 'qb-weed:press-remove-grams') then
                refundConsumed()
                notify(src, ('Could not remove %s. Inputs refunded.'):format(getSharedItemLabel(row.gramItem)), 'error')
                return
            end
            rememberConsumed(row.gramItem, take)
            remaining = remaining - take
        end
    end

    if remaining > 0 then
        refundConsumed()
        notify(src, ('Press failed while consuming bags. Missing %sg. Inputs refunded.'):format(remaining), 'error')
        return
    end

    local info = {
        display = true,
        hh_extract = 'wax',
        hh_input_grams = needed,
        hh_batch_count = amount,
        description = ('Pressed from %sg of flower bags'):format(needed),
    }

    local ok, reason = addItemWithInfo(src, outputItem, outputAmount, info, 'qb-weed:press-add-wax')
    if not ok then
        -- Some older qb-inventory builds reject metadata here. Try a plain item add before refunding.
        ok, reason = addItem(src, outputItem, outputAmount, 'qb-weed:press-add-wax-plain-fallback')
    end

    if not ok then
        refundConsumed()
        notify(src, ('Wax output failed (%s). Inputs refunded.'):format(reason or 'unknown'), 'error', 10000)
        print(('[qb-weed][PRESS ERROR] src=%s output=%s amount=%s reason=%s consumed=%s'):format(src, outputItem, outputAmount, tostring(reason), table.concat(consumedText, ', ')))
        return
    end

    notify(src, ('Pressed %sg of weed into %sx %s.'):format(needed, outputAmount, getSharedItemLabel(outputItem)), 'success', 7000)
    if QBWeed.Debug then
        print(('[qb-weed][press] src=%s consumed=%s output=%sx%s'):format(src, table.concat(consumedText, ', '), outputAmount, outputItem))
    end
end)

QBCore.Functions.CreateCallback('qb-weed:server:getBuildingPlants', function(_, cb, building)
    local buildingPlants = {}
    if not building then
        cb(buildingPlants)
        return
    end

    MySQL.query('SELECT * FROM house_plants WHERE building = ?', { building }, function(plants)
        for i = 1, #(plants or {}), 1 do
            buildingPlants[#buildingPlants + 1] = plants[i]
        end
        cb(buildingPlants)
    end)
end)

QBCore.Functions.CreateCallback('qb-weed:server:getWorldPlants', function(source, cb, playerCoords)
    local result
    if QBWeed.LoadLegacyOutsideBuckets then
        result = MySQL.query.await('SELECT * FROM house_plants WHERE building = ? OR building IS NULL OR building = "" OR building = "nil" OR building = "false"', { OUTSIDE_BUILDING }) or {}
    else
        result = MySQL.query.await('SELECT * FROM house_plants WHERE building = ?', { OUTSIDE_BUILDING }) or {}
    end
    local filtered = {}
    local coords = decodeCoords(playerCoords)
    local loadDistance = QBWeed.WorldPlantLoadDistance or 120.0

    if not coords then
        cb(result)
        return
    end

    local check = vector3(coords.x, coords.y, coords.z)
    for i = 1, #result do
        local plantCoords = decodeCoords(result[i].coords)
        if plantCoords and #(check - vector3(plantCoords.x, plantCoords.y, plantCoords.z)) <= loadDistance then
            filtered[#filtered + 1] = result[i]
        end
    end

    cb(filtered)
end)


QBCore.Functions.CreateCallback('qb-weed:server:getDebugStats', function(source, cb, playerCoords)
    local stats = {
        total = 0,
        outside = 0,
        legacy = 0,
        nearby = 0,
        pollinated = 0,
        last = {},
    }

    stats.total = MySQL.scalar.await('SELECT COUNT(*) FROM house_plants', {}) or 0
    stats.outside = MySQL.scalar.await('SELECT COUNT(*) FROM house_plants WHERE building = ?', { OUTSIDE_BUILDING }) or 0
    stats.legacy = MySQL.scalar.await('SELECT COUNT(*) FROM house_plants WHERE building IS NULL OR building = "" OR building = "nil" OR building = "false"', {}) or 0
    stats.pollinated = MySQL.scalar.await('SELECT COUNT(*) FROM house_plants WHERE pollinated = 1', {}) or 0
    stats.last = MySQL.query.await('SELECT id, building, sort, gender, plantid, stage, progress, food, health, pollinated, pollinated_by, pollinated_sort, coords FROM house_plants ORDER BY id DESC LIMIT 8', {}) or {}

    local coords = decodeCoords(playerCoords)
    if coords then
        local allPlants = MySQL.query.await('SELECT coords FROM house_plants', {}) or {}
        local check = vector3(coords.x, coords.y, coords.z)
        local loadDistance = QBWeed.WorldPlantLoadDistance or 120.0
        for i = 1, #allPlants do
            local plantCoords = decodeCoords(allPlants[i].coords)
            if plantCoords and #(check - vector3(plantCoords.x, plantCoords.y, plantCoords.z)) <= loadDistance then
                stats.nearby = stats.nearby + 1
            end
        end
    end

    cb(stats)
end)


QBCore.Functions.CreateCallback('qb-weed:server:getPollinationDebug', function(source, cb)
    cb(getPollinationReport())
end)

RegisterNetEvent('qb-weed:server:requestPollinationDebug', function()
    local src = source
    if not canUsePollinationCommand(src, 'debug') then
        notify(src, 'No permission.', 'error')
        return
    end
    sendPollinationDebug(src, getPollinationReport())
end)

RegisterNetEvent('qb-weed:server:manualPollinate', function()
    local src = source
    runManualPollination(src)
end)

RegisterCommand('weedpolldebug', function(source)
    local src = source
    if not canUsePollinationCommand(src, 'debug') then
        notify(src, 'No permission.', 'error')
        return
    end
    sendPollinationDebug(src, getPollinationReport())
end, false)

RegisterCommand('weedpollinationdebug', function(source)
    local src = source
    if not canUsePollinationCommand(src, 'debug') then
        notify(src, 'No permission.', 'error')
        return
    end
    sendPollinationDebug(src, getPollinationReport())
end, false)

RegisterCommand('weedfixoutside', function(source)
    local src = source
    if not isWeedAdmin(src, 'command.weedfixoutside') then
        notify(src, 'No permission.', 'error')
        return
    end

    local affected = MySQL.update.await('UPDATE house_plants SET building = ? WHERE building IS NULL OR building = "" OR building = "nil" OR building = "false"', { OUTSIDE_BUILDING }) or 0
    if src == 0 then
        print(('[qb-weed] weedfixoutside moved %s legacy/null plants into %s'):format(tostring(affected), OUTSIDE_BUILDING))
    else
        notify(src, ('Moved %s legacy/null weed plants into outside grow bucket.'):format(tostring(affected)), 'success', 7500)
    end
    refreshClients(OUTSIDE_BUILDING)
end, false)


RegisterCommand('weedfixstages', function(source)
    local src = source
    if not isWeedAdmin(src, 'command.weedfixstages') then
        notify(src, 'No permission.', 'error')
        return
    end

    local affected = normalizePlantStages()
    if src == 0 then
        print(('[qb-weed] weedfixstages normalized %s plant stage(s).'):format(tostring(affected)))
    else
        notify(src, ('Normalized %s weed plant stage(s). Run /weedrespawn after this.'):format(tostring(affected)), 'success', 7500)
    end
    refreshClients()
end, false)

RegisterCommand('weedpollinate', function(source)
    runManualPollination(source)
end, false)

local function requestAdminNearestPlantAction(src, action, aceCommand)
    if not isWeedAdmin(src, aceCommand) then
        notify(src, 'No permission.', 'error')
        return
    end

    if src == 0 then
        print(('[qb-weed][HH ADMIN] /weedset%s must be used in-game while standing near a plant.'):format(action == 'ready' and 'ready' or action))
        return
    end

    TriggerClientEvent('qb-weed:client:adminNearestPlantAction', src, action)
end

-- HH admin-only plant test controls. The client no longer registers these publicly.
RegisterCommand('weedsetready', function(source)
    requestAdminNearestPlantAction(source, 'ready', 'command.weedsetready')
end, false)

RegisterCommand('weedsetmale', function(source)
    requestAdminNearestPlantAction(source, 'male', 'command.weedsetgender')
end, false)

RegisterCommand('weedsetfemale', function(source)
    requestAdminNearestPlantAction(source, 'female', 'command.weedsetgender')
end, false)

RegisterCommand('weedset', function(source, args)
    if not (isWeedAdmin(source, 'command.weedsetready') or isWeedAdmin(source, 'command.weedsetgender')) then
        notify(source, 'No permission.', 'error')
        return
    end

    local action = tostring(args[1] or ''):lower()
    if action ~= 'ready' and action ~= 'male' and action ~= 'female' and action ~= 'maxfemale' then
        if source == 0 then
            print('[qb-weed][HH ADMIN] Usage: weedset ready | male | female | maxfemale')
        else
            notify(source, 'Usage: /weedset ready | male | female | maxfemale', 'primary', 5000)
        end
        return
    end

    local aceCommand = (action == 'ready' or action == 'maxfemale') and 'command.weedsetready' or 'command.weedsetgender'
    requestAdminNearestPlantAction(source, action, aceCommand)
end, false)

RegisterNetEvent('qb-weed:server:adminSetReady', function(building, plantName, plantId)
    local src = source
    if not isWeedAdmin(src, 'command.weedsetready') then
        notify(src, 'No permission.', 'error')
        return
    end

    if not building or not plantName or not plantId or not QBWeed.Plants[plantName] then
        notify(src, 'No nearby weed plant selected.', 'error', 5000)
        return
    end

    local highestStage = QBWeed.Plants[plantName].highestStage or 7
    local affected = MySQL.update.await('UPDATE house_plants SET stage = ?, progress = 100, food = 100, health = 100 WHERE plantid = ? AND building = ? AND sort = ?', {
        highestStage,
        tostring(plantId),
        tostring(building),
        tostring(plantName)
    }) or 0

    if affected <= 0 then
        notify(src, 'Could not find that weed plant in SQL.', 'error', 6000)
        return
    end

    notify(src, 'Weed plant forced ready for harvest. Run /weedrespawn if the prop still looks small.', 'success', 6500)
    refreshClients(building)
    TriggerClientEvent('qb-weed:client:forcePlantRefresh', src, building)
end)


-- HH v36: one-step, admin-only yield verification control. It removes random gender from testing.
RegisterNetEvent('qb-weed:server:adminSetMaxFemale', function(building, plantName, plantId)
    local src = source
    if not isWeedAdmin(src, 'command.weedsetready') then
        notify(src, 'No permission.', 'error')
        return
    end

    if not building or not plantName or not plantId or not QBWeed.Plants[plantName] then
        notify(src, 'No nearby weed plant selected.', 'error', 5000)
        return
    end

    local highestStage = QBWeed.Plants[plantName].highestStage or 7
    local femaleGender = getPollinationConfig().FemaleGender or 'woman'
    local affected = MySQL.update.await('UPDATE house_plants SET gender = ?, stage = ?, progress = 100, food = 100, health = 100, pollinated = 0, pollinated_by = NULL, pollinated_sort = NULL WHERE plantid = ? AND building = ? AND sort = ?', {
        femaleGender,
        highestStage,
        tostring(plantId),
        tostring(building),
        tostring(plantName)
    }) or 0

    if affected <= 0 then
        notify(src, 'Could not find that weed plant in SQL.', 'error', 6000)
        return
    end

    local expected = tonumber(QBWeed.QualityYield and QBWeed.QualityYield.HighQualityBags) or 16
    notify(src, ('Yield test ready: female plant at 100%% quality. Harvest should give %sx unprocessed flower.'):format(expected), 'success', 8000)
    print(('[qb-weed][HH YIELD TEST] admin=%s set plantid=%s strain=%s to female quality=100 expected=%sx unprocessed'):format(tostring(src), tostring(plantId), tostring(plantName), tostring(expected)))
    refreshClients(building)
    TriggerClientEvent('qb-weed:client:forcePlantRefresh', src, building)
end)


RegisterNetEvent('qb-weed:server:adminSetGender', function(building, plantName, plantId, gender)
    local src = source
    if not isWeedAdmin(src, 'command.weedsetgender') then
        notify(src, 'No permission.', 'error')
        return
    end

    if not building or not plantName or not plantId or not QBWeed.Plants[plantName] then
        notify(src, 'No nearby weed plant selected.', 'error', 5000)
        return
    end

    local newGender = tostring(gender or ''):lower()
    if newGender == 'male' or newGender == 'm' then newGender = (getPollinationConfig().MaleGender or 'man') end
    if newGender == 'female' or newGender == 'f' then newGender = (getPollinationConfig().FemaleGender or 'woman') end

    local maleGender = tostring(getPollinationConfig().MaleGender or 'man'):lower()
    local femaleGender = tostring(getPollinationConfig().FemaleGender or 'woman'):lower()
    if newGender ~= maleGender and newGender ~= femaleGender then
        notify(src, 'Invalid gender. Use male or female.', 'error', 5000)
        return
    end

    local affected = MySQL.update.await('UPDATE house_plants SET gender = ?, pollinated = 0, pollinated_by = NULL, pollinated_sort = NULL WHERE plantid = ? AND building = ? AND sort = ?', {
        newGender,
        tostring(plantId),
        tostring(building),
        tostring(plantName)
    }) or 0

    if affected <= 0 then
        notify(src, 'Could not find that weed plant in SQL.', 'error', 6000)
        return
    end

    notify(src, ('Nearest weed plant set to %s. Run /weedpollinate when you have a male/female pair above the minimum growth.'):format(newGender), 'success', 7500)
    refreshClients(building)
    TriggerClientEvent('qb-weed:client:forcePlantRefresh', src, building)
end)

RegisterNetEvent('qb-weed:server:placePlant', function(coords, sort, currentHouse, itemslot, seedItem)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    debugPrint(('placePlant received src=%s sort=%s house=%s seedItem=%s coords=%s'):format(tostring(src), tostring(sort), tostring(currentHouse), tostring(seedItem), tostring(coords)))

    if type(sort) ~= 'string' or not QBWeed.Plants[sort] then
        notify(src, Lang:t('error.cant_place_here'), 'error')
        return
    end

    if QBWeed.Plants[sort].legacyOnly == true then
        notify(src, 'This retired legacy strain can no longer be planted. Use the documented strain lines for new grows.', 'error', 7500)
        return
    end

    local building = currentHouse or OUTSIDE_BUILDING
    if building == OUTSIDE_BUILDING and not QBWeed.GrowAnywhere then
        notify(src, Lang:t('error.not_safe_here'), 'error')
        return
    end

    local plantCoords = decodeCoords(coords)
    if not plantCoords then
        notify(src, 'Plant failed: bad plant coordinates. Check F8/client console.', 'error', 6500)
        debugPrint(('placePlant rejected src=%s reason=bad_coords coords=%s'):format(tostring(src), tostring(coords)))
        return
    end

    if not isNearCoords(src, plantCoords, QBWeed.ServerPlantDistance or 8.0) then
        notify(src, 'Plant failed: server distance check blocked it. Set QBWeed.ServerDistanceValidation = false if OneSync/server coords are not working.', 'error', 9000)
        debugPrint(('placePlant rejected src=%s reason=distance plant=%.2f %.2f %.2f'):format(tostring(src), plantCoords.x, plantCoords.y, plantCoords.z))
        return
    end

    local expectedSeed, seedFailReason = resolveSeedForPlant(src, sort, seedItem)
    if not expectedSeed then
        notify(src, ('Plant failed: %s.'):format(seedFailReason or 'missing seed'), 'error', 7500)
        debugPrint(('placePlant rejected src=%s reason=seed_resolve_failed got=%s sort=%s fail=%s'):format(tostring(src), tostring(seedItem), tostring(sort), tostring(seedFailReason)))
        return
    end

    local nearbyPlants = MySQL.query.await('SELECT coords FROM house_plants WHERE building = ?', { building }) or {}
    local newPos = vector3(plantCoords.x, plantCoords.y, plantCoords.z)
    local minDistance = QBWeed.MinPlantSpacing or 1.5
    for i = 1, #nearbyPlants do
        local existingCoords = decodeCoords(nearbyPlants[i].coords)
        if existingCoords and #(newPos - vector3(existingCoords.x, existingCoords.y, existingCoords.z)) < minDistance then
            notify(src, Lang:t('error.too_close_to_another_plant'), 'error')
            return
        end
    end

    -- Generic weed_seeds may not have a reliable slot from older inventory use callbacks.
    local removeSlot = itemslot
    if expectedSeed == 'weed_seeds' then removeSlot = false end
    if not removeItem(src, expectedSeed, 1, removeSlot, 'qb-weed:server:placePlant') then
        notify(src, ('Plant failed: could not remove seed item %s.'):format(expectedSeed), 'error', 6500)
        debugPrint(('placePlant rejected src=%s reason=remove_seed_failed seed=%s slot=%s'):format(tostring(src), tostring(expectedSeed), tostring(itemslot)))
        return
    end

    local gender = (math.random(1, 2) == 1) and 'man' or 'woman'
    local plantId = tostring(math.random(111111, 999999))

    while true do
        local exists = MySQL.scalar.await('SELECT plantid FROM house_plants WHERE plantid = ?', { plantId })
        if not exists then break end
        plantId = tostring(math.random(111111, 999999))
    end

    local insertOk, inserted = pcall(function()
        return MySQL.insert.await('INSERT INTO house_plants (building, coords, gender, sort, plantid, stage, food, health, progress) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', {
            building,
            json.encode({ x = plantCoords.x, y = plantCoords.y, z = plantCoords.z }),
            gender,
            sort,
            plantId,
            1,
            100,
            100,
            0
        })
    end)

    if not insertOk or not inserted then
        addItem(src, expectedSeed, 1, 'qb-weed:server:placePlant-refund')
        notify(src, 'Plant failed to save. Seed refunded. Check server console for SQL error.', 'error', 7500)
        print(('[qb-weed][DB ERROR] Plant insert failed. Seed refunded. Error: %s'):format(tostring(inserted)))
        return
    end

    local savedPlant = MySQL.single.await('SELECT * FROM house_plants WHERE plantid = ? AND building = ?', { plantId, building })

    debugPrint(('Placed plant id=%s sort=%s building=%s at %.2f %.2f %.2f'):format(plantId, sort, building, plantCoords.x, plantCoords.y, plantCoords.z))
    notify(src, 'Plant saved and spawned. If you still do not see it, run /weedreload then /weeddebug.', 'success', 5000)

    if savedPlant then
        TriggerClientEvent('qb-weed:client:spawnSinglePlant', src, savedPlant)
    else
        notify(src, 'Plant saved but could not be read back from SQL. Check house_plants table.', 'error', 7500)
    end

    refreshClients(building)
    TriggerClientEvent('qb-weed:client:forcePlantRefresh', src, building)
end)

RegisterNetEvent('qb-weed:server:removeDeathPlant', function(building, plantId)
    local src = source
    if not building or not plantId then return end

    local result = MySQL.query.await('SELECT * FROM house_plants WHERE plantid = ? AND building = ?', { plantId, building })
    local plant = result and result[1]
    if not plant then
        notify(src, Lang:t('error.this_plant_no_longer_exists'), 'error')
        return
    end

    if tonumber(plant.health) > 0 then return end

    local coords = decodeCoords(plant.coords)
    if not isNearCoords(src, coords, QBWeed.ServerInteractDistance or 6.0) then return end

    MySQL.query('DELETE FROM house_plants WHERE plantid = ? AND building = ?', { plantId, building })
    refreshClients(building)
end)

-- Kept for compatibility with old third-party code. New plant flow removes the seed inside placePlant.
RegisterNetEvent('qb-weed:server:removeSeed', function(itemslot, seed)
    local src = source
    if not seed then return end
    removeItem(src, seed, 1, itemslot, 'qb-weed:server:removeSeed')
end)

-- HH v32: quality-driven crop yield. One harvested raw unit becomes one matching 1oz bag in hh_drugs.
local function getQualityHarvestBags(plant)
    local cfg = QBWeed.QualityYield or {}
    local lowBags = math.max(1, math.floor(tonumber(cfg.LowQualityBags) or tonumber(QBWeed.HarvestBagMin) or 3))
    local highBags = math.max(lowBags, math.floor(tonumber(cfg.HighQualityBags) or tonumber(QBWeed.HarvestBagMax) or 16))
    local minQuality = math.floor(tonumber(cfg.MinQuality) or 1)
    local maxQuality = math.max(minQuality + 1, math.floor(tonumber(cfg.MaxQuality) or 100))
    local quality = math.floor(tonumber(plant and plant.health) or minQuality)
    quality = math.max(minQuality, math.min(maxQuality, quality))

    if cfg.Enabled == false then
        return math.random(lowBags, highBags), quality
    end

    local scale = (quality - minQuality) / (maxQuality - minQuality)
    local bags = math.floor(lowBags + ((highBags - lowBags) * scale) + 0.5)
    return math.max(lowBags, math.min(highBags, bags)), quality
end

RegisterNetEvent('qb-weed:server:harvestPlant', function(building, plantName, plantId)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    if not building or not plantName or not plantId or not QBWeed.Plants[plantName] then
        notify(src, Lang:t('error.this_plant_no_longer_exists'), 'error')
        return
    end

    local result = MySQL.query.await('SELECT * FROM house_plants WHERE plantid = ? AND building = ? AND sort = ?', { plantId, building, plantName })
    local plant = result and result[1]
    if not plant then
        notify(src, Lang:t('error.this_plant_no_longer_exists'), 'error', 3500)
        return
    end

    local coords = decodeCoords(plant.coords)
    if not isNearCoords(src, coords, QBWeed.ServerInteractDistance or 6.0) then
        notify(src, Lang:t('error.cant_place_here'), 'error')
        return
    end

    local highestStage = QBWeed.Plants[plantName].highestStage or 7
    local progress = tonumber(plant.progress) or 0
    local currentStage = getStageFromProgress(progress, plant.stage, highestStage)
    local requireFullProgress = QBWeed.RequireFullProgressForHarvest ~= false
    if currentStage < highestStage or (requireFullProgress and progress < 100) or tonumber(plant.health) <= 0 then
        notify(src, ('This plant is not ready yet. Growth is %s%%. Harvest unlocks at 100%%.'):format(progress), 'error', 5000)
        return
    end

    local poll = getPollinationConfig()
    local isMale = isMalePlant(plant)
    local isFemale = isFemalePlant(plant)
    local pollinated = isPlantPollinated(plant)

    local bagAmount
    local seedAmount
    local harvestQuality

    if isMale then
        bagAmount = math.random(tonumber(poll.MaleBudMin) or 0, tonumber(poll.MaleBudMax) or 2)
        seedAmount = math.random(tonumber(poll.MaleSeedMin) or 1, tonumber(poll.MaleSeedMax) or (QBWeed.MaleSeedMax or 4))
    else
        bagAmount, harvestQuality = getQualityHarvestBags(plant)
        if isFemale and pollinated then
            bagAmount = math.floor(bagAmount * (tonumber(poll.PollinatedBudMultiplier) or 0.60))
            if bagAmount < 1 then bagAmount = 1 end
            seedAmount = math.random(tonumber(poll.PollinatedFemaleSeedMin) or 6, tonumber(poll.PollinatedFemaleSeedMax) or 12)
        elseif isFemale then
            seedAmount = math.random(tonumber(poll.UnpollinatedFemaleSeedMin) or 0, tonumber(poll.UnpollinatedFemaleSeedMax) or (QBWeed.FemaleSeedMax or 2))
        else
            seedAmount = math.random(QBWeed.HarvestSeedMin or 1, QBWeed.FemaleSeedMax or 6)
        end
    end

    local rawWeedItem = getRawItemName(plantName)
    local seedItem = getSeedItemName(plantName)
    local seedLabel = getSharedItemLabel(seedItem)
    local hybridText = ''
    local pollinatedSort = tostring(plant.pollinated_sort or ''):lower()
    local isCrossPollinated = isFemale and pollinated and pollinatedSort ~= '' and pollinatedSort ~= plantName and QBWeed.Plants[pollinatedSort]

    -- HH v20: cross-pollinated females now return named hybrid seeds.
    -- Example: White Widow female + OG Kush male => weed_whitewidow_x_ogkush_seed.
    if isCrossPollinated then
        local crossChance = tonumber(poll.CrossSeedChance) or 100
        local hybridSeedItem, hybridSort = getHybridSeedItemName(plantName, pollinatedSort)
        if hybridSeedItem and hybridSort and math.random(1, 100) <= crossChance then
            seedItem = hybridSeedItem
            seedLabel = getSharedItemLabel(hybridSeedItem)
            local crossMin = tonumber(poll.CrossSeedMin) or tonumber(poll.PollinatedFemaleSeedMin) or 6
            local crossMax = tonumber(poll.CrossSeedMax) or tonumber(poll.PollinatedFemaleSeedMax) or 12
            if crossMax < crossMin then crossMax = crossMin end
            seedAmount = math.random(crossMin, crossMax)
            hybridText = (' Hybrid: %s.'):format(seedLabel)
        else
            hybridText = ' Hybrid seed roll failed; returned parent seeds.'
        end
    end

    -- HH v38: do not create an unprocessable strain harvest. Validate the entire
    -- seed/raw/1oz/1g chain before putting this plant's items into inventory.
    local packagesOk, _, missingPackages = ensureStrainPackageItems(plantName)
    if not packagesOk then
        notify(src, ('This strain is missing package items: %s. Harvest canceled safely.'):format(table.concat(missingPackages or {}, ', ')), 'error', 10000)
        print(('[qb-weed][HH STRAIN AUDIT] Harvest blocked for strain=%s missing=%s'):format(tostring(plantName), table.concat(missingPackages or {}, ', ')))
        return
    end
    if seedAmount > 0 then
        local ok, reason = addItem(src, seedItem, seedAmount, 'qb-weed:server:harvestPlant-seeds')
        if not ok then
            notify(src, ('Could not add seed item %s (%s). Harvest canceled.'):format(seedItem, reason or 'unknown'), 'error', 7500)
            return
        end
    end
    if bagAmount > 0 then
        local ounceGrams = getOunceGrams()
        local packageInfo = buildPackageInfo(plantName, 'raw', ounceGrams, ounceGrams * bagAmount, plant)
        local ok, reason = addItemWithInfo(src, rawWeedItem, bagAmount, packageInfo, 'qb-weed:server:harvestPlant-unprocessed')
        if not ok then
            if seedAmount > 0 then removeItem(src, seedItem, seedAmount, false, 'qb-weed:server:harvestPlant-rollback-seeds') end
            notify(src, ('Could not add unprocessed weed item %s (%s). Harvest canceled and seeds rolled back.'):format(rawWeedItem, reason or 'unknown'), 'error', 7500)
            return
        end
    end

    MySQL.query('DELETE FROM house_plants WHERE plantid = ? AND building = ?', { plantId, building })

    local qualityText = ''
    if harvestQuality and QBWeed.QualityYield and QBWeed.QualityYield.ShowQualityOnHarvest ~= false then
        qualityText = (' Quality: %d%%.'):format(harvestQuality)
    end

    print(('[qb-weed][HH YIELD] src=%s strain=%s quality=%s pollinated=%s output=%sx %s'):format(
        tostring(src), tostring(plantName), tostring(harvestQuality or 'male'), tostring(pollinated), tostring(bagAmount), tostring(rawWeedItem)
    ))

    local harvestNote
    if isMale then
        harvestNote = ('Male plant harvested: breeding seeds only, %sx %s. Female plants produce the 3-16oz flower yield.'):format(seedAmount, seedLabel)
    elseif pollinated then
        harvestNote = ('Pollinated female harvested: %sx unprocessed weed, %sx %s.%s%s'):format(bagAmount, seedAmount, seedLabel, hybridText, qualityText)
    else
        harvestNote = ('Female plant harvested: %sx unprocessed weed, %sx %s.%s'):format(bagAmount, seedAmount, seedLabel, qualityText)
    end
    notify(src, harvestNote, 'success', 6500)
    refreshClients(building)
end)

RegisterNetEvent('qb-weed:server:foodPlant', function(building, amount, plantName, plantId, fertilizerItem)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    if not building or not plantName or not plantId or not QBWeed.Plants[plantName] then return end

    amount = tonumber(amount) or 0
    if amount <= 0 or amount > 75 then return end

    local plantStats = MySQL.query.await('SELECT * FROM house_plants WHERE building = ? AND sort = ? AND plantid = ?', { building, plantName, tostring(plantId) })
    local plant = plantStats and plantStats[1]
    if not plant then
        notify(src, Lang:t('error.this_plant_no_longer_exists'), 'error', 3500)
        return
    end

    local coords = decodeCoords(plant.coords)
    if not isNearCoords(src, coords, QBWeed.ServerInteractDistance or 6.0) then return end

    local feedItem = resolveFertilizerItem(src, fertilizerItem)
    if not feedItem then
        notify(src, 'You need plant fertilizer.', 'error', 3500)
        return
    end

    local oldFood = tonumber(plant.food) or 0
    local updatedFood = math.min(100, oldFood + amount)
    local gained = updatedFood - oldFood

    if gained <= 0 then
        notify(src, Lang:t('error.not_need_nutrition'), 'error', 3500)
        return
    end

    if not removeItem(src, feedItem, 1, false, 'qb-weed:server:foodPlant') then return end

    MySQL.update('UPDATE house_plants SET food = ? WHERE building = ? AND plantid = ?', { updatedFood, building, plantId })
    notify(src, QBWeed.Plants[plantName].label .. ' | Nutrition: ' .. oldFood .. '% + ' .. gained .. '% (' .. updatedFood .. '%)', 'success', 3500)
    refreshClients(building)
end)

RegisterCommand('weeditemaudit', function(src)
    if not isWeedAdmin(src, 'command.weeditemaudit') then
        if src > 0 then notify(src, 'You do not have permission to audit weed items.', 'error') end
        return
    end
    local strains, packages, missing = auditStrainPackages()
    if src > 0 then
        if #missing == 0 then
            notify(src, ('Weed item audit ready: %sx strains / %sx package links valid.'):format(strains, packages), 'success', 7000)
        else
            notify(src, ('Weed item audit failed: %sx missing package items. Check server console.'):format(#missing), 'error', 10000)
        end
    end
end, false)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    print(('[qb-weed][HH] Loaded build: %s | REAL documented strain map: %sx named crosses | Grow supply payments: CASH + BANK | Package audit: ON | Cross seed priority: ON | Plant stacking fix: ON | Female quality yield: %sx to %sx | Male flower yield: 0 | Admin weedset: ON'):format(
        tostring(QBWeed.BuildVersion or 'unknown'),
        tonumber(QBWeed.RealNamedCrossCount) or 0,
        tonumber(QBWeed.QualityYield and QBWeed.QualityYield.LowQualityBags) or 3,
        tonumber(QBWeed.QualityYield and QBWeed.QualityYield.HighQualityBags) or 16
    ))
    print(('[qb-weed][HH] Pollinated plant flower multiplier: %.2f | Full quality output remains available while breeding.'):format(
        tonumber(QBWeed.Pollination and QBWeed.Pollination.PollinatedBudMultiplier) or 1.0
    ))
    ensureDatabaseSchema()
    ensureAllWeedItems()
    auditStrainPackages()
    normalizePlantStages()
    for plantName, plantData in pairs(QBWeed.Plants) do
        if not plantData.legacyOnly then
            QBCore.Functions.CreateUseableItem(getSeedItemName(plantName), function(source, item)
                TriggerClientEvent('qb-weed:client:placePlant', source, plantName, item)
            end)
        end
    end

    -- Compatibility for older qb-weed/qb-core setups that only had a generic weed_seeds item.
    if QBWeed.EnableGenericWeedSeeds then
        ensureSharedItem('weed_seeds')
        QBCore.Functions.CreateUseableItem('weed_seeds', function(source, item)
            TriggerClientEvent('qb-weed:client:placePlant', source, QBWeed.GenericSeedStrain or 'ogkush', item)
        end)
    end

    local rolling = QBWeed.Rolling or {}
    if rolling.Enabled ~= false then
        local paperItem = tostring(rolling.PaperItem or 'rolling_paper'):lower()
        ensureSharedItem(paperItem)
        ensureSharedItem(tostring(rolling.OutputItem or 'joint'):lower())
        QBCore.Functions.CreateUseableItem(paperItem, function(source, item)
            TriggerClientEvent('qb-weed:client:rollJoint', source, item and item.name or paperItem)
        end)
    end

    for _, fertilizerItem in ipairs(QBWeed.FertilizerItems or { 'weed_nutrition' }) do
        local itemName = tostring(fertilizerItem or ''):lower()
        if itemName ~= '' then
            ensureSharedItem(itemName)
            QBCore.Functions.CreateUseableItem(itemName, function(source, item)
                TriggerClientEvent('qb-weed:client:foodPlant', source, item and item.name or itemName)
            end)
        end
    end
end)

CreateThread(function()
    while not DB_READY do Wait(500) end

    local healthTick = false
    local lastPollinationCheck = 0
    while true do
        local plants = MySQL.query.await('SELECT * FROM house_plants', {}) or {}
        for k, plant in pairs(plants) do
            if QBWeed.Plants[plant.sort] then
                if tonumber(plant.health) > 50 then
                    local grow = math.random(QBWeed.Progress.min, QBWeed.Progress.max)
                    local progress = tonumber(plant.progress) or 0
                    local stage = tonumber(plant.stage) or 1
                    local highestStage = QBWeed.Plants[plant.sort].highestStage or 7

                    if isTotalGrowthMode() then
                        local newProgress = math.min(100, progress + grow)
                        local newStage = getStageFromProgress(newProgress, stage, highestStage)
                        if newProgress ~= progress or newStage ~= stage then
                            MySQL.update('UPDATE house_plants SET stage = ?, progress = ? WHERE plantid = ?', { newStage, newProgress, plant.plantid })
                        end
                    else
                        if progress + grow < 100 then
                            MySQL.update('UPDATE house_plants SET progress = ? WHERE plantid = ?', { progress + grow, plant.plantid })
                        elseif stage < highestStage then
                            local newStage = stage + 1
                            local newProgress = 0
                            MySQL.update('UPDATE house_plants SET stage = ?, progress = ? WHERE plantid = ?', { newStage, newProgress, plant.plantid })
                        elseif stage >= highestStage and progress < 100 then
                            MySQL.update('UPDATE house_plants SET progress = 100 WHERE plantid = ?', { plant.plantid })
                        end
                    end
                end

                if healthTick then
                    local plantFood = math.max(0, (tonumber(plant.food) or 0) - QBWeed.FoodUsage)
                    local plantHealth = (plantFood >= 50) and math.min(100, (tonumber(plant.health) or 0) + 1) or math.max(0, (tonumber(plant.health) or 0) - 1)
                    MySQL.update('UPDATE house_plants SET food = ?, health = ? WHERE plantid = ?', { plantFood, plantHealth, plant.plantid })
                end
            else
                print(('[qb-weed] Plant %s has unknown sort "%s". Skipping growth tick.'):format(tostring(plant.plantid), tostring(plant.sort)))
            end
        end

        local poll = getPollinationConfig()
        local pollEverySeconds = (tonumber(poll.CheckEveryMinutes) or 5) * 60
        if isPollinationEnabled() and (os.time() - lastPollinationCheck) >= pollEverySeconds then
            runPollinationCycle()
            lastPollinationCheck = os.time()
        end

        refreshClients()
        healthTick = not healthTick
        Wait((60 * 1000) * QBWeed.GrowthTick)
    end
end)
