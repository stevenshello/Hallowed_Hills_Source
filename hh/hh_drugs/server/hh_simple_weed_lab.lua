-- Hallowed Hills weed lab station flow
-- qb-weed creates strain package items; this resource performs lab conversions.

local QBCore = exports['qb-core']:GetCoreObject()

-- HH v12: qb-weed creates base and hybrid weed package items at runtime.
-- Always refresh the live qb-core item registry before a lab conversion so newly
-- registered hybrid 1oz/1g items are visible here without restart-order issues.
local function refreshSharedItems()
    local ok, items = pcall(function()
        return exports['qb-core']:GetSharedItems()
    end)
    if ok and type(items) == 'table' then
        QBCore.Shared = QBCore.Shared or {}
        QBCore.Shared.Items = items
        return true
    end
    return false
end

local LAB_BUCKET = 9308
local OUNCE_GRAMS = 28
local BRICK_OUNCES = 16
local BRICK_GRAMS = OUNCE_GRAMS * BRICK_OUNCES

local Stations = {
    ounce_process = { label = 'Weed 1oz Processing', coords = vector3(1039.1407, -3206.5381, -38.1663), radius = 5.0 },
    brick_press = { label = 'Weed Brick Press', coords = vector3(1034.6504, -3206.7688, -38.1763), radius = 5.0 },
    wax_extract = { label = 'Wax Extraction Bucket', coords = vector3(1034.3154, -3203.8149, -38.1779), radius = 5.0 },
    bagging = { label = 'Weed Bagging Station', coords = vector3(1037.1274, -3203.8149, -38.1716), radius = 5.0 },
    weed_roll = { label = 'Weed Rolling Table', coords = vector3(1031.9500, -3205.2600, -38.1779), radius = 5.0 }
}

local function notify(src, msg, msgType)
    TriggerClientEvent('QBCore:Notify', src, msg, msgType or 'primary')
end

local function getPlayer(src)
    return QBCore and QBCore.Functions and QBCore.Functions.GetPlayer(src) or nil
end

local function itemExists(name)
    name = tostring(name or ''):lower()
    return name ~= '' and QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[name] ~= nil
end

local function itemLabel(name)
    name = tostring(name or ''):lower()
    local item = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[name]
    return item and item.label or name
end

local function prettyStrainLabel(value)
    local label = tostring(value or '')
    label = label:gsub('^weed_', ''):gsub('_unprocessed$', ''):gsub('_1g$', '')
    label = label:gsub('_', ' ')
    label = label:gsub('(%a)([%w]*)', function(first, rest) return first:upper() .. rest end)
    return label ~= '' and label or 'Cannabis'
end

local function strainLabelFromSource(sourceItem, targetName)
    local info = type(sourceItem and sourceItem.info) == 'table' and sourceItem.info or {}
    local label = info.strain_label or info.Strain_label or info.strainLabel
    if label and tostring(label) ~= '' then return tostring(label) end
    local sourceName = sourceItem and sourceItem.name or targetName
    return prettyStrainLabel(sourceName)
end

local function packageImageFromSource(sourceItem)
    local sourceName = tostring(sourceItem and sourceItem.name or ''):lower()
    local shared = QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[sourceName]
    return (shared and shared.image) or 'weed_ogkush.png'
end

local function registerRuntimePackageItem(name, packageType, sourceItem)
    name = tostring(name or ''):lower()
    if name == '' then return false end
    if itemExists(name) then return true end
    local baseLabel = strainLabelFromSource(sourceItem, name)
    local suffix = packageType == '1g' and ' 1g' or (packageType == 'raw' and ' Unprocessed Weed' or ' 1oz')
    local definition = {
        name = name,
        label = baseLabel .. suffix,
        weight = packageType == '1g' and 10 or 280,
        type = 'item',
        image = packageImageFromSource(sourceItem),
        unique = false,
        useable = false,
        shouldClose = true,
        combinable = nil,
        description = ('HH weed strain package: %s%s'):format(baseLabel, suffix),
    }
    local ok, added, reason = pcall(function()
        return exports['qb-core']:AddItem(name, definition)
    end)
    refreshSharedItems()
    if itemExists(name) then
        print(('[hh_drugs][HH WEED LAB] Runtime registered missing %s package item: %s'):format(packageType, name))
        return true
    end
    print(('[hh_drugs][HH WEED LAB] Failed runtime registration item=%s type=%s ok=%s added=%s reason=%s'):format(name, tostring(packageType), tostring(ok), tostring(added), tostring(reason)))
    return false
end

local function ensureStrainPackageItem(name, packageType, sourceItem)
    name = tostring(name or ''):lower()
    refreshSharedItems()
    if itemExists(name) then return true end

    -- Current configured strains should be provided by qb-weed's complete catalog.
    if GetResourceState('qb-weed') == 'started' then
        pcall(function()
            exports['qb-weed']:EnsureWeedPackageItem(name)
        end)
        refreshSharedItems()
        if itemExists(name) then return true end
    end

    -- Legacy/custom strain already in inventory: register the derived package
    -- on demand so an old hybrid never gets trapped at a lab station.
    return registerRuntimePackageItem(name, packageType, sourceItem)
end

local function cloneInfo(info)
    local out = {}
    if type(info) == 'table' then
        for k, v in pairs(info) do out[k] = v end
    end
    return out
end

local function inventoryItems(Player)
    local items = Player and Player.PlayerData and Player.PlayerData.items or {}
    local out = {}
    for slot, item in pairs(items) do
        if type(item) == 'table' and item.name and tonumber(item.amount or 0) > 0 then
            local copy = item
            copy.slot = copy.slot or slot
            out[#out + 1] = copy
        end
    end
    table.sort(out, function(a, b) return tonumber(a.slot or 0) < tonumber(b.slot or 0) end)
    return out
end

local function isUnprocessedItem(name)
    local key = tostring(name or ''):lower()
    return key == 'cannabis0' or key:match('^weed_.+_unprocessed$') ~= nil
end

local function isGramBagItem(name)
    return tostring(name or ''):lower():match('^weed_.+_1g$') ~= nil
end

local function isOunceBagItem(name)
    local key = tostring(name or ''):lower()
    if key:sub(1, 5) ~= 'weed_' then return false end
    if key == 'weed_bag' or key == 'weed_brick' or key == 'weed_wax' or key == 'weed_nutrition' or key == 'weed_seeds' then return false end
    if key:find('_seed', 1, true) or key:find('_unprocessed', 1, true) or key:find('_1g', 1, true) then return false end
    if key:find('brick', 1, true) or key:find('wax', 1, true) or key:find('nutrition', 1, true) then return false end
    return true
end

local function findFirst(Player, predicate)
    for _, item in ipairs(inventoryItems(Player)) do
        if predicate(item) then return item end
    end
    return nil
end

local function countByName(Player, wantedName)
    wantedName = tostring(wantedName or ''):lower()
    local total = 0
    for _, item in ipairs(inventoryItems(Player)) do
        if tostring(item.name or ''):lower() == wantedName then
            total = total + math.max(0, math.floor(tonumber(item.amount) or 0))
        end
    end
    return total
end

local function findGroupedSource(Player, predicate, minimum)
    local grouped = {}
    for _, item in ipairs(inventoryItems(Player)) do
        local name = tostring(item.name or ''):lower()
        if predicate(name) then
            grouped[name] = grouped[name] or { name = name, amount = 0, first = item }
            grouped[name].amount = grouped[name].amount + math.max(0, math.floor(tonumber(item.amount) or 0))
        end
    end
    for _, entry in pairs(grouped) do
        if entry.amount >= minimum then return entry end
    end
    return nil
end

local function removeOneStack(Player, src, item, amount)
    if not item then return false end
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    if Player.Functions.RemoveItem(item.name, amount, item.slot) then
        local shared = QBCore.Shared.Items[tostring(item.name):lower()]
        if shared then TriggerClientEvent('inventory:client:ItemBox', src, shared, 'remove', amount) end
        return true
    end
    return false
end

local function removeAcrossSlots(Player, src, name, amount)
    name = tostring(name or ''):lower()
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    if countByName(Player, name) < amount then return nil end
    local remaining = amount
    local removed = {}
    for _, item in ipairs(inventoryItems(Player)) do
        if remaining <= 0 then break end
        if tostring(item.name or ''):lower() == name then
            local take = math.min(remaining, math.max(0, math.floor(tonumber(item.amount) or 0)))
            if take > 0 then
                if not removeOneStack(Player, src, item, take) then
                    return nil
                end
                removed[#removed + 1] = { name = name, amount = take, info = cloneInfo(item.info) }
                remaining = remaining - take
            end
        end
    end
    if remaining > 0 then return nil end
    return removed
end

local function addItem(Player, src, name, amount, info)
    name = tostring(name or ''):lower()
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    if not itemExists(name) then
        notify(src, ('Missing item definition: %s. Make sure updated qb-weed starts before hh_drugs.'):format(name), 'error')
        return false
    end
    if Player.Functions.AddItem(name, amount, false, info or {}) then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[name], 'add', amount)
        return true
    end
    notify(src, ('Inventory full or too heavy for %s.'):format(itemLabel(name)), 'error')
    return false
end

local function refundRemoved(Player, src, entries)
    for _, entry in ipairs(entries or {}) do
        Player.Functions.AddItem(entry.name, entry.amount, false, entry.info or {})
    end
end

local function cleanOunceItem(value)
    local key = tostring(value or ''):lower()
    if key == '' then return nil end
    key = key:gsub('_unprocessed$', ''):gsub('_1g$', '')
    if key:sub(1, 5) ~= 'weed_' then key = 'weed_' .. key end
    if isOunceBagItem(key) then return key end
    return nil
end

local function ounceFromRaw(item)
    local name = tostring(item and item.name or ''):lower()
    if name:match('^weed_.+_unprocessed$') then
        return cleanOunceItem(name)
    end
    local info = type(item and item.info) == 'table' and item.info or {}
    return cleanOunceItem(info.hh_strain_item or info.strain_item or info.strain_key or info.strain or 'weed_ogkush')
end

local function gramFromOunce(ounceItem)
    local key = cleanOunceItem(ounceItem)
    return key and (key .. '_1g') or nil
end

local function makeInfo(sourceItem, extra)
    local info = cloneInfo(sourceItem and sourceItem.info or {})
    if type(extra) == 'table' then
        for k, v in pairs(extra) do info[k] = v end
    end
    info.hh_weed_lab = true
    info.metadata_version = 'hh_weed_chain_v2'
    return info
end

local function stationDistance(src, station)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return #(GetEntityCoords(ped) - station.coords)
end

local function syncLabBucketState(src)
    local ok, playerRef = pcall(function() return Player(src) end)
    if ok and playerRef and playerRef.state then playerRef.state:set('hhProcessBucket', LAB_BUCKET, true) end
    TriggerClientEvent('hh:processBucketUpdated', src, LAB_BUCKET)
end

local function checkStation(src, stationId)
    stationId = tostring(stationId or ''):lower()
    local station = Stations[stationId]
    if not station then return false end
    local dist = stationDistance(src, station)
    if not dist or dist > (station.radius or 5.0) then
        notify(src, 'Move closer to the station.', 'error')
        return false
    end
    local bucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    if bucket ~= LAB_BUCKET and bucket == 0 and dist <= ((station.radius or 5.0) + 1.0) then
        SetPlayerRoutingBucket(src, LAB_BUCKET)
        syncLabBucketState(src)
        bucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    end
    if bucket ~= LAB_BUCKET then
        notify(src, ('Wrong lab instance. Enter through the weed lab door first. Current bucket: %d'):format(bucket), 'error')
        return false
    end
    return true
end

local function doOunceProcess(src, Player)
    local raw = findFirst(Player, function(item) return isUnprocessedItem(item.name) end)
    if not raw then return notify(src, 'You need unprocessed weed from harvested plants.', 'error') end
    local ounceItem = ounceFromRaw(raw)
    if not ounceItem or not ensureStrainPackageItem(ounceItem, '1oz', raw) then
        return notify(src, 'This raw weed strain could not create its 1oz package item. Processing canceled safely.', 'error')
    end
    local gramItem = gramFromOunce(ounceItem)
    if not gramItem or not ensureStrainPackageItem(gramItem, '1g', raw) then
        return notify(src, 'This raw weed strain could not create its 1g bag item. Processing canceled safely.', 'error')
    end

    -- HH v10: process the complete same-metadata harvest stack in one interaction.
    -- A quality plant produces 3-16 raw units in qb-weed; converting only one per E press
    -- made the yield increase look like it never happened.
    local processAmount = math.max(1, math.floor(tonumber(raw.amount) or 1))
    if not removeOneStack(Player, src, raw, processAmount) then
        return notify(src, 'Could not remove unprocessed weed.', 'error')
    end

    local info = makeInfo(raw, {
        hh_unprocessed = nil,
        raw = nil,
        hh_package = '1oz',
        hh_source_raw_item = raw.name,
        hh_strain_item = ounceItem,
        hh_gram_item = gramItem,
        hh_batch_ounces = processAmount,
        hh_total_grams = OUNCE_GRAMS * processAmount,
        hh_remaining_grams = OUNCE_GRAMS,
        processed = true,
        unit_oz = 1,
        ounces = 1,
    })
    if not addItem(Player, src, ounceItem, processAmount, info) then
        Player.Functions.AddItem(raw.name, processAmount, false, raw.info or {})
        return
    end
    notify(src, ('Processed %dx %s into %dx %s.'):format(processAmount, itemLabel(raw.name), processAmount, itemLabel(ounceItem)), 'success')
    print(('[hh_drugs][HH WEED LAB] src=%s processed %sx %s into %sx %s'):format(tostring(src), tostring(processAmount), tostring(raw.name), tostring(processAmount), tostring(ounceItem)))
end

local function doBrickPress(src, Player)
    local source = findGroupedSource(Player, isOunceBagItem, BRICK_OUNCES)
    if not source then
        return notify(src, ('You need %dx matching 1oz weed bags for one brick.'):format(BRICK_OUNCES), 'error')
    end
    if not itemExists('weed_brick') then return notify(src, 'Missing item definition: weed_brick.', 'error') end
    local removed = removeAcrossSlots(Player, src, source.name, BRICK_OUNCES)
    if not removed then return notify(src, 'Could not remove the matching 1oz bags.', 'error') end
    local info = makeInfo(source.first, {
        hh_package = 'brick',
        hh_source_ounce_item = source.name,
        hh_strain_item = source.name,
        hh_gram_item = gramFromOunce(source.name),
        hh_brick_ounces = BRICK_OUNCES,
        hh_total_grams = BRICK_GRAMS,
        hh_remaining_grams = BRICK_GRAMS,
        processed = true,
        pressed = true,
        unit_oz = BRICK_OUNCES,
        ounces = BRICK_OUNCES,
    })
    if not addItem(Player, src, 'weed_brick', 1, info) then
        refundRemoved(Player, src, removed)
        return
    end
    notify(src, ('Pressed %dx %s into 1x Weed Brick.'):format(BRICK_OUNCES, itemLabel(source.name)), 'success')
end

local function doWaxExtract(src, Player)
    local source = findGroupedSource(Player, isOunceBagItem, 1)
    local inputName, inputAmount, gramSource
    if source then
        inputName, inputAmount, gramSource = source.name, 1, gramFromOunce(source.name)
    else
        source = findGroupedSource(Player, isGramBagItem, OUNCE_GRAMS)
        if source then
            inputName, inputAmount, gramSource = source.name, OUNCE_GRAMS, source.name
        end
    end
    if not source then return notify(src, 'You need 1x 1oz bag or 28 matching 1g bags to extract wax.', 'error') end
    local waxItem = itemExists('hh_wax') and 'hh_wax' or (itemExists('weed_wax') and 'weed_wax' or nil)
    if not waxItem then return notify(src, 'Missing wax item definition: hh_wax or weed_wax.', 'error') end
    local removed = removeAcrossSlots(Player, src, inputName, inputAmount)
    if not removed then return notify(src, 'Could not remove the weed for extraction.', 'error') end
    local info = makeInfo(source.first, {
        hh_package = 'wax',
        hh_extract = 'wax',
        hh_source_item = inputName,
        hh_gram_item = gramSource,
        hh_input_grams = OUNCE_GRAMS,
        hh_total_grams = OUNCE_GRAMS,
        extracted = true,
    })
    if not addItem(Player, src, waxItem, 4, info) then
        refundRemoved(Player, src, removed)
        return
    end
    notify(src, ('Extracted %s into 4x %s.'):format(itemLabel(inputName), itemLabel(waxItem)), 'success')
end

local function doBagging(src, Player)
    local source = findGroupedSource(Player, isOunceBagItem, 1)
    local inputName, inputAmount, outputName, outputAmount, sourceLabel
    if source then
        inputName, inputAmount = source.name, 1
        outputName, outputAmount = gramFromOunce(source.name), OUNCE_GRAMS
        sourceLabel = itemLabel(source.name)
    else
        local brick = findFirst(Player, function(item) return tostring(item.name or ''):lower() == 'weed_brick' end)
        if not brick then return notify(src, 'You need a 1oz weed bag or a Weed Brick to bag.', 'error') end
        local info = type(brick.info) == 'table' and brick.info or {}
        outputName = tostring(info.hh_gram_item or ''):lower()
        if outputName == '' then outputName = gramFromOunce(info.hh_source_ounce_item or info.hh_strain_item) end
        if not outputName then return notify(src, 'This older brick has no strain data and cannot be bagged safely.', 'error') end
        source = { first = brick, name = 'weed_brick' }
        inputName, inputAmount, outputAmount = 'weed_brick', 1, BRICK_GRAMS
        sourceLabel = 'Weed Brick'
    end
    if not ensureStrainPackageItem(outputName, '1g', source.first) then
        return notify(src, ('Missing 1g bag item %s. Package registration failed; product was not consumed.'):format(outputName), 'error')
    end
    if countByName(Player, 'empty_weed_bag') < outputAmount then
        return notify(src, ('You need %dx Empty Weed Bags for %s.'):format(outputAmount, sourceLabel), 'error')
    end
    local removedProduct = removeAcrossSlots(Player, src, inputName, inputAmount)
    if not removedProduct then return notify(src, 'Could not remove weed product for bagging.', 'error') end
    local removedBags = removeAcrossSlots(Player, src, 'empty_weed_bag', outputAmount)
    if not removedBags then
        refundRemoved(Player, src, removedProduct)
        return notify(src, 'Could not remove empty weed bags. Product refunded.', 'error')
    end
    local info = makeInfo(source.first, {
        hh_package = '1g',
        hh_source_item = inputName,
        hh_gram_item = outputName,
        hh_total_grams = outputAmount,
        hh_remaining_grams = 1,
        bagged = true,
        unit_g = 1,
        grams = 1,
    })
    if not addItem(Player, src, outputName, outputAmount, info) then
        refundRemoved(Player, src, removedProduct)
        refundRemoved(Player, src, removedBags)
        return
    end
    notify(src, ('Bagged %s into %dx %s.'):format(sourceLabel, outputAmount, itemLabel(outputName)), 'success')
end

local function doRoll(src, Player)
    if not itemExists('joint') then return notify(src, 'Missing joint in qb-core/shared/items.lua.', 'error') end
    local weed = findFirst(Player, function(item)
        local name = tostring(item.name or ''):lower()
        return isGramBagItem(name) or name == 'marijuana'
    end)
    local paper = findFirst(Player, function(item) return tostring(item.name or ''):lower() == 'rolling_paper' end)
    if not weed then return notify(src, 'You need a 1g weed bag.', 'error') end
    if not paper then return notify(src, 'You need rolling paper.', 'error') end
    if not removeOneStack(Player, src, weed, 1) then return notify(src, 'Could not remove weed bag.', 'error') end
    if not removeOneStack(Player, src, paper, 1) then
        Player.Functions.AddItem(weed.name, 1, false, weed.info or {})
        return notify(src, 'Could not remove rolling paper. Weed refunded.', 'error')
    end
    local info = makeInfo(weed, { hh_package = 'joint', rolled = true, source_item = weed.name, rolled_at = os.time() })
    if not addItem(Player, src, 'joint', 1, info) then
        Player.Functions.AddItem(weed.name, 1, false, weed.info or {})
        Player.Functions.AddItem(paper.name, 1, false, paper.info or {})
        return
    end
    notify(src, 'Rolled 1x Joint.', 'success')
end

RegisterNetEvent('hh_weedlab_simple:convert', function(stationId)
    local src = source
    refreshSharedItems()
    stationId = tostring(stationId or ''):lower()
    if not checkStation(src, stationId) then return end
    local Player = getPlayer(src)
    if not Player then return end
    if stationId == 'ounce_process' then return doOunceProcess(src, Player) end
    if stationId == 'brick_press' then return doBrickPress(src, Player) end
    if stationId == 'wax_extract' then return doWaxExtract(src, Player) end
    if stationId == 'bagging' then return doBagging(src, Player) end
    if stationId == 'weed_roll' then return doRoll(src, Player) end
end)

RegisterCommand('hhbucket', function(src)
    if src <= 0 then return end
    local bucket = tonumber(GetPlayerRoutingBucket(src)) or 0
    notify(src, ('Current routing bucket: %d'):format(bucket), bucket == LAB_BUCKET and 'success' or 'primary')
end, false)
