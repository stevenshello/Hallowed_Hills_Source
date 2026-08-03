-- Local Functions

local function InitializeInventory(inventoryId, data)
    Inventories[inventoryId] = {
        items = {},
        isOpen = false,
        openers = {},
        label = data and data.label or inventoryId,
        maxweight = data and data.maxweight or Config.StashSize.maxweight,
        slots = data and data.slots or Config.StashSize.slots
    }
    return Inventories[inventoryId]
end

local function SyncSharedStash(identifier)
    if type(identifier) ~= 'string' then return end
    local inventory = Inventories[identifier]
    if not inventory then return end
    if type(inventory.openers) == 'table' then
        for src, _ in pairs(inventory.openers) do
            TriggerClientEvent('qb-inventory:client:updateOtherInventory', tonumber(src), inventory.items)
        end
    end
end


local function GetBackpackConfig()
    return Config.BackpackSystem or {}
end

local function GetPlayerBackpackBonus(player)
    local backpackConfig = GetBackpackConfig()
    if backpackConfig.Enabled == false then
        return 0
    end

    local metadata = player and player.PlayerData and player.PlayerData.metadata or {}
    local bonus = tonumber(metadata.backpack_weight_bonus) or 0
    if bonus < 0 then
        bonus = 0
    end
    return math.floor(bonus)
end

local function GetTalentCarryWeightBonus(player)
    if GetResourceState('HH_talenttree') ~= 'started' then
        return 0
    end

    local source = player and player.PlayerData and player.PlayerData.source
    if not source then
        return 0
    end

    local ok, bonus = pcall(function()
        return exports['HH_talenttree']:GetCarryWeightBonus(source)
    end)
    if not ok then
        return 0
    end

    bonus = tonumber(bonus) or 0
    if bonus < 0 then
        bonus = 0
    end
    return math.floor(bonus)
end

function GetPlayerMaxWeight(playerOrSource)
    local player = playerOrSource
    if type(playerOrSource) ~= 'table' then
        player = QBCore.Functions.GetPlayer(playerOrSource)
    end

    local baseWeight = tonumber(Config.MaxWeight) or 0
    if not player then
        return baseWeight
    end

    return baseWeight + GetPlayerBackpackBonus(player) + GetTalentCarryWeightBonus(player)
end

exports('GetPlayerMaxWeight', GetPlayerMaxWeight)

local function IsBackpackAccessBlocked(targetPlayer)
    if not targetPlayer then return false end

    local backpackConfig = GetBackpackConfig()
    local metadata = targetPlayer.PlayerData and targetPlayer.PlayerData.metadata or {}
    local isLocked = metadata.backpack_locked == true
    if not isLocked then
        return false
    end

    if backpackConfig.ProtectOnlyWhenDead == false then
        return true
    end

    return metadata.isdead == true or metadata.inlaststand == true
end

local function GetFirstFreeSlot(items, maxSlots)
    for i = 1, maxSlots do
        if items[i] == nil then
            return i
        end
    end
    return nil
end

local MetadataStackItems = {
    cannabis0 = true,
    marijuana = true,
    weed_brick = true,
    hh_wax = true,
    joint = true,
    weed_seeds = true
}

local MetadataStackIgnoreKeys = {
    stack_amount = true,
    stack_total = true,
    total_ounces = true,
    total_buds = true,
    buds = true,
    bud_count = true,
    ounces = true
}

local MetadataStackAliasKeys = {
    strain = true,
    strain_key = true,
    source_strain = true,
    harvest_strain = true,
    quality = true,
    hh_quality = true,
    hh_quality_percent = true
}

local StackDebugEnabled = GetConvarInt('qb_inventory_stack_debug', 0) == 1

local function stackDebugLog(message)
    if not StackDebugEnabled then return end
    print(('[qb-inventory][stack-debug] %s'):format(tostring(message)))
end

local function roundTo(value, decimals)
    local number = tonumber(value)
    if not number then return nil end
    local power = 10 ^ (decimals or 0)
    return math.floor((number * power) + 0.5) / power
end

local function getMetadataValueCaseInsensitive(info, ...)
    if type(info) ~= 'table' then return nil end
    local keys = { ... }
    for _, key in ipairs(keys) do
        if key ~= nil and info[key] ~= nil then
            return info[key]
        end
    end
    for _, key in ipairs(keys) do
        local target = tostring(key or ''):lower()
        if target ~= '' then
            for rawKey, value in pairs(info) do
                if tostring(rawKey or ''):lower() == target then
                    return value
                end
            end
        end
    end
    return nil
end

local function encodeMetadataSignatureValue(value, depth)
    depth = tonumber(depth) or 0
    local valueType = type(value)
    if valueType == 'nil' then return 'nil' end
    if valueType == 'boolean' then
        return value and 'true' or 'false'
    end
    if valueType == 'number' then
        return tostring(roundTo(value, 4))
    end
    if valueType == 'string' then
        return tostring(value)
    end
    if valueType ~= 'table' then
        return tostring(value)
    end
    if depth >= 3 then
        return '<table>'
    end

    local maxIndex = 0
    local keyCount = 0
    local isArray = true
    for key in pairs(value) do
        keyCount = keyCount + 1
        if type(key) ~= 'number' or key < 1 or key ~= math.floor(key) then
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
        for index = 1, maxIndex do
            parts[#parts + 1] = encodeMetadataSignatureValue(value[index], depth + 1)
        end
        return '[' .. table.concat(parts, ',') .. ']'
    end

    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = {
            original = key,
            normalized = tostring(key):lower()
        }
    end
    table.sort(keys, function(a, b)
        return tostring(a.normalized) < tostring(b.normalized)
    end)
    local parts = {}
    for _, keyInfo in ipairs(keys) do
        parts[#parts + 1] = tostring(keyInfo.normalized) .. '=' .. encodeMetadataSignatureValue(value[keyInfo.original], depth + 1)
    end
    return '{' .. table.concat(parts, ',') .. '}'
end

local function usesMetadataStack(itemName)
    local key = tostring(itemName or ''):lower()
    return MetadataStackItems[key] == true
end

local function normalizeMetadataStrain(info)
    if type(info) ~= 'table' then return '' end
    local strain = getMetadataValueCaseInsensitive(info, 'strain_key', 'strain', 'source_strain', 'harvest_strain') or ''
    return tostring(strain):lower()
end

local function normalizeMetadataQuality(info)
    if type(info) ~= 'table' then return nil end
    local quality = tonumber(getMetadataValueCaseInsensitive(info, 'quality', 'hh_quality', 'hh_quality_percent'))
    if not quality then return nil end
    if quality < 0 then quality = 0 end
    return roundTo(quality, 2)
end

local function metadataStackSignature(itemName, info)
    if not usesMetadataStack(itemName) then return nil end

    local data = type(info) == 'table' and info or {}
    local normalized = {}

    local strain = normalizeMetadataStrain(data)
    if strain ~= '' then
        normalized.__strain = strain
    end

    local quality = normalizeMetadataQuality(data)
    if quality ~= nil then
        normalized.__quality = ('%.2f'):format(quality)
    end

    for key, value in pairs(data) do
        local keyName = tostring(key or '')
        local keyNameLower = keyName:lower()
        if keyName ~= ''
            and not MetadataStackIgnoreKeys[keyName]
            and not MetadataStackIgnoreKeys[keyNameLower]
            and not MetadataStackAliasKeys[keyName]
            and not MetadataStackAliasKeys[keyNameLower]
        then
            local valueType = type(value)
            if valueType == 'number' then
                normalized[keyNameLower] = tostring(roundTo(value, 4))
            elseif valueType == 'boolean' then
                normalized[keyNameLower] = value and 'true' or 'false'
            elseif valueType == 'string' then
                normalized[keyNameLower] = tostring(value)
            elseif valueType == 'table' then
                normalized[keyNameLower] = encodeMetadataSignatureValue(value, 0)
            end
        end
    end

    local keys = {}
    for k in pairs(normalized) do
        keys[#keys + 1] = k
    end
    table.sort(keys)

    local parts = { tostring(itemName or ''):lower() }
    for _, keyName in ipairs(keys) do
        parts[#parts + 1] = keyName .. '=' .. tostring(normalized[keyName])
    end
    return table.concat(parts, '|')
end

local function canStackByMetadata(itemName, existingInfo, incomingInfo)
    local normalizedItem = tostring(itemName or ''):lower()

    if normalizedItem == 'weed_brick' then
        local existingStrain = normalizeMetadataStrain(existingInfo)
        local incomingStrain = normalizeMetadataStrain(incomingInfo)
        local existingQuality = normalizeMetadataQuality(existingInfo)
        local incomingQuality = normalizeMetadataQuality(incomingInfo)

        -- For bricks, always require explicit strain + quality match.
        if existingStrain == '' or incomingStrain == '' or existingQuality == nil or incomingQuality == nil then
            return false
        end
        if existingStrain ~= incomingStrain then
            return false
        end
        if ('%.2f'):format(existingQuality) ~= ('%.2f'):format(incomingQuality) then
            return false
        end
    end

    local existingSignature = metadataStackSignature(itemName, existingInfo)
    local incomingSignature = metadataStackSignature(itemName, incomingInfo)
    if not existingSignature or not incomingSignature then
        return true
    end
    return existingSignature == incomingSignature
end

local function GetFirstSlotByItemWithMetadata(items, itemName, info)
    if not items then return nil end
    local target = tostring(itemName or ''):lower()
    for slot, item in pairs(items) do
        if tostring(item and item.name or ''):lower() == target then
            if canStackByMetadata(target, item.info, info) then
                return tonumber(slot)
            end
        end
    end
    return nil
end

local function readTotalOunces(info, amount)
    if type(info) ~= 'table' then return nil end
    local ounces = tonumber(getMetadataValueCaseInsensitive(info, 'ounces', 'total_ounces'))
    if ounces and ounces >= 0 then
        return ounces
    end
    local unitOz = tonumber(getMetadataValueCaseInsensitive(info, 'unit_oz', 'oz_per_unit', 'ounces_per_unit'))
    if unitOz and unitOz >= 0 then
        local qty = math.max(0, math.floor(tonumber(amount) or 0))
        return unitOz * qty
    end
    return nil
end

local function readUnitOunces(info, amount)
    if type(info) ~= 'table' then return nil end
    local unitOz = tonumber(getMetadataValueCaseInsensitive(info, 'unit_oz', 'oz_per_unit', 'ounces_per_unit'))
    if unitOz and unitOz >= 0 then
        return unitOz
    end

    local totalOunces = readTotalOunces(info, amount)
    if not totalOunces then
        return nil
    end

    local qty = math.max(1, math.floor(tonumber(amount) or 0))
    return totalOunces / qty
end

local function getMetadataWeightOverride(itemName, info, amount)
    local key = tostring(itemName or ''):lower()
    if key ~= 'cannabis0' and key ~= 'marijuana' then
        return nil
    end

    local unitOz = readUnitOunces(info, amount)
    if not unitOz or unitOz <= 0 then
        return nil
    end

    local weightPerOunce = tonumber(getMetadataValueCaseInsensitive(info, 'weight_per_ounce', 'raw_weight_per_ounce')) or 5000
    return math.max(1, math.floor((unitOz * weightPerOunce) + 0.5))
end

local function getEffectiveItemWeight(itemName, itemData, info, amount)
    local overrideWeight = getMetadataWeightOverride(itemName, info, amount)
    if overrideWeight and overrideWeight > 0 then
        return overrideWeight
    end

    return tonumber(itemData and itemData.weight) or 0
end

function NormalizeInventoryItems(items)
    local normalized = {}
    if type(items) ~= 'table' then
        return normalized
    end

    for slot, item in pairs(items) do
        if type(item) == 'table' then
            local itemName = tostring(item.name or ''):lower()
            local itemInfo = QBCore.Shared.Items[itemName]
            if itemInfo then
                local amount = tonumber(item.amount) or 1
                local info = type(item.info) == 'table' and item.info or {}
                normalized[slot] = {
                    name = itemInfo.name,
                    amount = amount,
                    info = info,
                    label = itemInfo.label,
                    description = itemInfo.description or '',
                    weight = getEffectiveItemWeight(itemName, itemInfo, info, amount),
                    type = itemInfo.type,
                    unique = itemInfo.unique,
                    useable = itemInfo.useable,
                    image = itemInfo.image,
                    shouldClose = itemInfo.shouldClose,
                    slot = tonumber(item.slot) or tonumber(slot) or slot,
                    combinable = itemInfo.combinable
                }
            end
        end
    end

    return normalized
end

exports('NormalizeInventoryItems', NormalizeInventoryItems)

local function readBudCount(info)
    if type(info) ~= 'table' then return nil end
    local buds = tonumber(getMetadataValueCaseInsensitive(info, 'bud_count', 'buds', 'total_buds'))
    if not buds then return nil end
    return math.max(0, math.floor(buds + 0.5))
end

local function mergeStackMetadata(itemName, existingInfo, incomingInfo, existingAmount, addedAmount)
    local merged = {}
    if type(existingInfo) == 'table' then
        for k, v in pairs(existingInfo) do
            merged[k] = v
        end
    end
    if type(incomingInfo) == 'table' then
        for k, v in pairs(incomingInfo) do
            if merged[k] == nil then
                merged[k] = v
            end
        end
    end

    local strain = normalizeMetadataStrain(merged)
    if strain == '' then
        strain = normalizeMetadataStrain(incomingInfo)
    end
    if strain == '' then
        strain = normalizeMetadataStrain(existingInfo)
    end
    if strain ~= '' and usesMetadataStack(itemName) then
        merged.strain_key = strain
        merged.strain = strain
    end

    local quality = normalizeMetadataQuality(merged)
    if quality == nil then
        quality = normalizeMetadataQuality(incomingInfo)
    end
    if quality == nil then
        quality = normalizeMetadataQuality(existingInfo)
    end
    if quality ~= nil and usesMetadataStack(itemName) then
        merged.quality = quality
        merged.hh_quality = quality
    end

    local oldAmount = math.max(0, math.floor(tonumber(existingAmount) or 0))
    local addAmount = math.max(0, math.floor(tonumber(addedAmount) or 0))
    local newAmount = oldAmount + addAmount

    local oldOunces = readTotalOunces(existingInfo, oldAmount)
    local addOunces = readTotalOunces(incomingInfo, addAmount)
    if oldOunces or addOunces then
        local totalOunces = math.max(0, (oldOunces or 0) + (addOunces or 0))
        merged.ounces = roundTo(totalOunces, 2)
        if newAmount > 0 then
            merged.unit_oz = roundTo(totalOunces / newAmount, 2)
        end
        merged.total_ounces = merged.ounces
    end

    local oldBuds = readBudCount(existingInfo)
    local addBuds = readBudCount(incomingInfo)
    if oldBuds or addBuds then
        local totalBuds = math.max(0, (oldBuds or 0) + (addBuds or 0))
        merged.bud_count = totalBuds
        merged.buds = totalBuds
        merged.total_buds = totalBuds
    end

    if usesMetadataStack(itemName) then
        merged.stack_amount = newAmount
        merged.stack_total = newAmount
    end

    return merged
end

function SetStackDebug(enabled)
    StackDebugEnabled = enabled == true
    stackDebugLog(('stack debug %s'):format(StackDebugEnabled and 'enabled' or 'disabled'))
    return StackDebugEnabled
end

exports('SetStackDebug', SetStackDebug)

exports('GetStackDebug', function()
    return StackDebugEnabled
end)

function DumpMetadataStacks(identifier, itemName)
    local targetItem = tostring(itemName or 'weed_brick'):lower()
    local inventory
    local player = QBCore.Functions.GetPlayer(identifier)

    if player then
        inventory = player.PlayerData.items
    elseif Inventories[identifier] then
        inventory = Inventories[identifier].items
    elseif Drops[identifier] then
        inventory = Drops[identifier].items
    end

    local out = {}
    if type(inventory) ~= 'table' then
        return out
    end

    for slot, entry in pairs(inventory) do
        if type(entry) == 'table' and tostring(entry.name or ''):lower() == targetItem then
            local info = type(entry.info) == 'table' and entry.info or {}
            out[#out + 1] = {
                slot = tonumber(slot) or tonumber(entry.slot) or 0,
                amount = math.max(0, math.floor(tonumber(entry.amount) or 0)),
                strain = normalizeMetadataStrain(info),
                quality = normalizeMetadataQuality(info),
                signature = metadataStackSignature(targetItem, info) or '',
                unit_oz = tonumber(info.unit_oz),
                ounces = tonumber(info.ounces),
                stack_amount = tonumber(info.stack_amount)
            }
        end
    end

    table.sort(out, function(a, b)
        return (tonumber(a.slot) or 0) < (tonumber(b.slot) or 0)
    end)
    return out
end

exports('DumpMetadataStacks', DumpMetadataStacks)

local function SetupShopItems(shopItems)
    local items = {}
    local slot = 1
    if shopItems and next(shopItems) then
        for _, item in pairs(shopItems) do
            local itemInfo = QBCore.Shared.Items[item.name:lower()]
            if itemInfo then
                items[slot] = {
                    name = itemInfo['name'],
                    amount = tonumber(item.amount),
                    info = item.info or {},
                    label = itemInfo['label'],
                    description = itemInfo['description'] or '',
                    weight = itemInfo['weight'],
                    type = itemInfo['type'],
                    unique = itemInfo['unique'],
                    useable = itemInfo['useable'],
                    price = item.price,
                    image = itemInfo['image'],
                    slot = slot,
                }
                slot = slot + 1
            end
        end
    end
    return items
end

-- Exported Functions

function LoadInventory(source, citizenid)
    local inventory = MySQL.prepare.await('SELECT inventory FROM players WHERE citizenid = ?', { citizenid })
    local loadedInventory = {}
    local missingItems = {}
    inventory = json.decode(inventory)
    if not inventory or not next(inventory) then return loadedInventory end

    for _, item in pairs(inventory) do
        if item then
            local itemInfo = QBCore.Shared.Items[item.name:lower()]
            if itemInfo then
                loadedInventory[item.slot] = NormalizeInventoryItems({ [item.slot] = item })[item.slot]
            else
                missingItems[#missingItems + 1] = item.name:lower()
            end
        end
    end

    if #missingItems > 0 then
        print(('The following items were removed for player %s as they no longer exist: %s'):format(source and GetPlayerName(source) or citizenid, table.concat(missingItems, ', ')))
    end

    return loadedInventory
end

exports('LoadInventory', LoadInventory)

function SaveInventory(source, offline)
    local PlayerData
    if offline then
        PlayerData = source
    else
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player then return end
        PlayerData = Player.PlayerData
    end

    local items = PlayerData.items
    local ItemsJson = {}

    if items and next(items) then
        for slot, item in pairs(items) do
            if item then
                ItemsJson[#ItemsJson + 1] = {
                    name = item.name,
                    amount = item.amount,
                    info = item.info,
                    type = item.type,
                    slot = slot,
                }
            end
        end
        MySQL.prepare('UPDATE players SET inventory = ? WHERE citizenid = ?', { json.encode(ItemsJson), PlayerData.citizenid })
    else
        MySQL.prepare('UPDATE players SET inventory = ? WHERE citizenid = ?', { '[]', PlayerData.citizenid })
    end
end

exports('SaveInventory', SaveInventory)

-- Sets the items in a inventory.
--- @param identifier string The identifier of the player or inventory.
--- @param items table The items to set in the inventory.
--- @param reason string The reason for setting the items.
function SetInventory(identifier, items, reason)
    local player = QBCore.Functions.GetPlayer(identifier)
    items = NormalizeInventoryItems(items)

    print('Setting inventory for ' .. identifier)

    if not player and not Inventories[identifier] and not Drops[identifier] then
        print('SetInventory: Inventory not found')
        return
    end

    if player then
        player.Functions.SetPlayerData('items', items)
        if not player.Offline then
            local logMessage = string.format('**%s (citizenid: %s | id: %s)** items set: %s', GetPlayerName(identifier), player.PlayerData.citizenid, identifier, json.encode(items))
            TriggerEvent('qb-log:server:CreateLog', 'playerinventory', 'SetInventory', 'blue', logMessage)
        end
    elseif Drops[identifier] then
        Drops[identifier].items = items
    elseif Inventories[identifier] then
        Inventories[identifier].items = items
    end

    local invName = player and GetPlayerName(identifier) .. ' (' .. identifier .. ')' or identifier
    local setReason = reason or 'No reason specified'
    local resourceName = GetInvokingResource() or 'qb-inventory'
    TriggerEvent(
        'qb-log:server:CreateLog',
        'playerinventory',
        'Inventory Set',
        'blue',
        '**Inventory:** ' .. invName .. '\n' ..
        '**Items:** ' .. json.encode(items) .. '\n' ..
        '**Reason:** ' .. setReason .. '\n' ..
        '**Resource:** ' .. resourceName
    )
    SyncSharedStash(identifier)
end

exports('SetInventory', SetInventory)

-- Sets the value of a specific key in the data of an item for a player.
--- @param source number The player's server ID.
--- @param itemName string The name of the item.
--- @param key string The key to set the value for.
--- @param val any The value to set for the key.
--- @param slot number (optional) The slot number of the item. If not provided, it will search by name.
--- @return boolean|nil - Returns true if the value was set successfully, false otherwise.
function SetItemData(source, itemName, key, val, slot)
    if not itemName or not key then return false end
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local item
    if slot then
        item = Player.PlayerData.items[tonumber(slot)]
        if not item or item.name:lower() ~= itemName:lower() then return false end
    else
        item = GetItemByName(source, itemName)
        if not item then return false end
    end
    item[key] = val
    Player.PlayerData.items[item.slot] = item
    Player.Functions.SetPlayerData('items', Player.PlayerData.items)
    return true
end

exports('SetItemData', SetItemData)

function UseItem(itemName, ...)
    local itemData = QBCore.Functions.CanUseItem(itemName)
    if tostring(itemName):lower() == 'id_card' then
        local src = select(1, ...)
        local hasCallback = type(itemData) == 'table' and itemData.func ~= nil
        local callbackResource = hasCallback and (itemData.resource or 'unknown') or 'none'
        print(('[qb-inventory][id_card debug] source=%s callback_registered=%s callback_resource=%s'):format(
            tostring(src),
            tostring(hasCallback),
            tostring(callbackResource)
        ))
    end
    if type(itemData) == 'table' and itemData.func then
        itemData.func(...)
    end
end

exports('UseItem', UseItem)

-- Retrieves the slots in the items table that contain a specific item.
--- @param items table The table containing the items.
--- @param itemName string The name of the item to search for.
--- @return table A table containing the slots where the item was found.
function GetSlotsByItem(items, itemName)
    local slotsFound = {}
    if not items then return slotsFound end
    for slot, item in pairs(items) do
        if item.name:lower() == itemName:lower() then
            slotsFound[#slotsFound + 1] = slot
        end
    end
    return slotsFound
end

exports('GetSlotsByItem', GetSlotsByItem)

-- Retrieves the first slot number that contains an item with the specified name.
--- @param items table The table of items to search through.
--- @param itemName string The name of the item to search for.
--- @return number|nil - The slot number of the first matching item, or nil if no match is found.
function GetFirstSlotByItem(items, itemName)
    if not items then return end
    for slot, item in pairs(items) do
        if item.name:lower() == itemName:lower() then
            return tonumber(slot)
        end
    end
    return nil
end

exports('GetFirstSlotByItem', GetFirstSlotByItem)

--- Retrieves an item from a player's inventory based on the specified slot.
--- @param source number The player's server ID.
--- @param slot number The slot number of the item.
--- @return table|nil - item data if found, or nil if not found.
function GetItemBySlot(source, slot)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local items = Player.PlayerData.items
    return items[tonumber(slot)]
end

exports('GetItemBySlot', GetItemBySlot)

function GetTotalWeight(items)
    if not items then return 0 end
    local weight = 0
    for _, item in pairs(items) do
        local amount = item.amount
        if type(amount) ~= 'number' then
            amount = 1
        end

        weight = weight + (item.weight * amount)
    end
    return tonumber(weight)
end

exports('GetTotalWeight', GetTotalWeight)

-- Retrieves an item from a player's inventory by its name.
--- @param source number - The player's server ID.
--- @param item string - The name of the item to retrieve.
--- @return table|nil - item data if found, nil otherwise.
function GetItemByName(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local items = Player.PlayerData.items
    local slot = GetFirstSlotByItem(items, tostring(item):lower())
    return items[slot]
end

exports('GetItemByName', GetItemByName)

-- Retrieves a list of items with a specific name from a player's inventory.
--- @param source number The player's server ID.
--- @param item string The name of the item to search for.
--- @return table|nil - containing the items with the specified name.
function GetItemsByName(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local PlayerItems = Player.PlayerData.items
    item = tostring(item):lower()
    local items = {}
    for _, slot in pairs(GetSlotsByItem(PlayerItems, item)) do
        if slot then
            items[#items + 1] = PlayerItems[slot]
        end
    end
    return items
end

exports('GetItemsByName', GetItemsByName)

--- Retrieves the total count of used and free slots for a player or an inventory.
--- @param identifier number|string The player's identifier or the identifier of an inventory or drop.
--- @return number, number - The total count of used slots and the total count of free slots. If no inventory is found, returns 0 and the maximum slots.
function GetSlots(identifier)
    local inventory, maxSlots
    local player = QBCore.Functions.GetPlayer(identifier)
    if player then
        inventory = player.PlayerData.items
        maxSlots = Config.MaxSlots
    elseif Inventories[identifier] then
        inventory = Inventories[identifier].items
        maxSlots = Inventories[identifier].slots
    elseif Drops[identifier] then
        inventory = Drops[identifier].items
        maxSlots = Drops[identifier].slots
    end
    if not inventory then return 0, maxSlots end
    local slotsUsed = 0
    for _, v in pairs(inventory) do
        if v then
            slotsUsed = slotsUsed + 1
        end
    end
    local slotsFree = maxSlots - slotsUsed
    return slotsUsed, slotsFree
end

exports('GetSlots', GetSlots)

--- Retrieves the total count of specified items for a player.
--- @param source number The player's source ID.
--- @param items table|string The items to count. Can be either a table of item names or a single item name.
--- @return number|nil - The total count of the specified items.
function GetItemCount(source, items)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local isTable = type(items) == 'table'
    local itemsSet = isTable and {} or nil
    if isTable then
        for _, item in pairs(items) do
            itemsSet[item] = true
        end
    end
    local count = 0
    for _, item in pairs(Player.PlayerData.items) do
        if (isTable and itemsSet[item.name]) or (not isTable and items == item.name) then
            count = count + item.amount
        end
    end
    return count
end

exports('GetItemCount', GetItemCount)

--- Checks if an item can be added to a inventory based on the weight and slots available.
--- @param identifier string The identifier of the player or inventory.
--- @param item string The item name.
--- @param amount number The amount of the item.
--- @return boolean - Returns true if the item can be added, false otherwise.
--- @param info table|nil Optional metadata used to calculate per-item carry weight.
--- @return string|nil - Returns a string indicating the reason why the item cannot be added (e.g., 'weight' or 'slots'), or nil if it can be added.
function CanAddItem(identifier, item, amount, info)
    local Player = QBCore.Functions.GetPlayer(identifier)

    local itemData = QBCore.Shared.Items[item:lower()]
    if not itemData then return false end
    amount = tonumber(amount) or 1

    local inventory, items
    if Player then
        inventory = {
            maxweight = GetPlayerMaxWeight(Player),
            slots = Config.MaxSlots
        }
        items = Player.PlayerData.items
    elseif Inventories[identifier] then
        inventory = Inventories[identifier]
        items = Inventories[identifier].items
    end

    if not inventory then
        print('CanAddItem: Inventory not found')
        return false
    end

    local weight = getEffectiveItemWeight(item, itemData, info, amount) * amount
    local totalWeight = GetTotalWeight(items) + weight
    if totalWeight > inventory.maxweight then
        return false, 'weight'
    end

    local slotsUsed, _ = GetSlots(identifier)

    if slotsUsed >= inventory.slots then
        for _, v in pairs(items) do
            if v.name == itemData.name then
                if itemData.unique then break end
                print(('CanAddItem: Player %s has no free slots for item %s, but has %d of it already'):format(identifier, itemData.name, v.amount))
                goto continue
            end
        end
        return false, 'slots'
    end

    ::continue::
    
    return true
end

exports('CanAddItem', CanAddItem)

--- Gets the total free weight of the player's inventory.
--- @param source number The player's server ID.
--- @return number - Returns the free weight of the players inventory. Error will return 0
function GetFreeWeight(source)
    if not source then
        warn('Source was not passed into GetFreeWeight')
        return 0
    end
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return 0 end

    local totalWeight = GetTotalWeight(Player.PlayerData.items)
    local freeWeight = GetPlayerMaxWeight(Player) - totalWeight
    return freeWeight
end

exports('GetFreeWeight', GetFreeWeight)

function ClearInventory(source, filterItems)
    local player = QBCore.Functions.GetPlayer(source)
    local savedItemData = {}
    if filterItems then
        if type(filterItems) == 'string' then
            local item = GetItemByName(source, filterItems)
            if item then savedItemData[item.slot] = item end
        elseif type(filterItems) == 'table' then
            for _, itemName in ipairs(filterItems) do
                local item = GetItemByName(source, itemName)
                if item then savedItemData[item.slot] = item end
            end
        end
    end
    player.Functions.SetPlayerData('items', savedItemData)
    if not player.Offline then
        local logMessage = string.format('**%s (citizenid: %s | id: %s)** inventory cleared', GetPlayerName(source), player.PlayerData.citizenid, source)
        TriggerEvent('qb-log:server:CreateLog', 'playerinventory', 'ClearInventory', 'red', logMessage)
        local ped = GetPlayerPed(source)
        local weapon = GetSelectedPedWeapon(ped)
        if weapon ~= `WEAPON_UNARMED` then
            RemoveWeaponFromPed(ped, weapon)
        end
        if Player(source).state.inv_busy then TriggerClientEvent('qb-inventory:client:updateInventory', source) end
    end
end

exports('ClearInventory', ClearInventory)

--- Checks if a player has a certain item or items in their inventory.
--- @param source number The player's server ID.
--- @param items string|table The name of the item or a table of item names.
--- @param amount number (optional) The minimum amount required for each item.
--- @return boolean - Returns true if the player has the item(s) with the specified amount, false otherwise.
function HasItem(source, items, amount)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return false end
    local isTable = type(items) == 'table'
    local isArray = isTable and table.type(items) == 'array' or false
    local totalItems = isArray and #items or 0
    local count = 0

    if isTable and not isArray then
        for _ in pairs(items) do totalItems = totalItems + 1 end
    end

    for _, itemData in pairs(Player.PlayerData.items) do
        if isTable then
            for k, v in pairs(items) do
                if itemData and itemData.name == (isArray and v or k) and ((amount and itemData.amount >= amount) or (not isArray and itemData.amount >= v) or (not amount and isArray)) then
                    count = count + 1
                    if count == totalItems then
                        return true
                    end
                end
            end
        else -- Single item as string
            if itemData and itemData.name == items and (not amount or (itemData and amount and itemData.amount >= amount)) then
                return true
            end
        end
    end

    return false
end

exports('HasItem', HasItem)

-- CloseInventory function closes the inventory for a given source and identifier.
-- It sets the isOpen flag of the inventory identified by the given identifier to false.
-- It also sets the inv_busy flag of the player identified by the given source to false.
-- Finally, it triggers the 'qb-inventory:client:closeInv' event for the given source.
function CloseInventory(source, identifier)
    if identifier and Inventories[identifier] then
        local inventory = Inventories[identifier]
        if type(identifier) == 'string' and (identifier:find('^trunk%-') or identifier:find('^glovebox%-')) then
            inventory.openers = type(inventory.openers) == 'table' and inventory.openers or {}
            inventory.openers[source] = nil
            inventory.isOpen = next(inventory.openers) ~= nil
        else
            inventory.isOpen = false
        end
    end
    Player(source).state.inv_busy = false
    TriggerClientEvent('qb-inventory:client:closeInv', source)
end

exports('CloseInventory', CloseInventory)

-- Opens the inventory of a player by their ID.
--- @param source number - The player's server ID.
--- @param targetId number - The ID of the player whose inventory will be opened.
function OpenInventoryById(source, targetId)
    targetId = tonumber(targetId)
    local QBPlayer = QBCore.Functions.GetPlayer(source)
    local TargetPlayer = QBCore.Functions.GetPlayer(targetId)
    if not QBPlayer or not TargetPlayer then return end
    if IsBackpackAccessBlocked(TargetPlayer) then
        TriggerClientEvent('QBCore:Notify', source, 'This player\'s backpack is locked.', 'error')
        return
    end
    if Player(targetId).state.inv_busy then CloseInventory(targetId) end
    local playerItems = QBPlayer.PlayerData.items
    local targetItems = TargetPlayer.PlayerData.items
    local formattedInventory = {
        name = 'otherplayer-' .. targetId,
        label = GetPlayerName(targetId),
        maxweight = GetPlayerMaxWeight(TargetPlayer),
        slots = Config.MaxSlots,
        inventory = targetItems
    }
    Wait(1500)
    Player(targetId).state.inv_busy = true
    TriggerClientEvent('qb-inventory:client:openInventory', source, playerItems, formattedInventory, GetPlayerMaxWeight(QBPlayer), Config.MaxSlots)
end

exports('OpenInventoryById', OpenInventoryById)

-- Clears a given stash of all items inside
--- @param identifier string
function ClearStash(identifier)
    if not identifier then return end
    local inventory = Inventories[identifier]
    if not inventory then return end
    inventory.items = {}
    MySQL.prepare('UPDATE inventories SET items = ? WHERE identifier = ?', { json.encode(inventory.items), identifier })
end

exports('ClearStash', ClearStash)

--- @param shopData table The data of the shop to create.
function CreateShop(shopData)
    if shopData.name then
        RegisteredShops[shopData.name] = {
            name = shopData.name,
            label = shopData.label,
            coords = shopData.coords,
            slots = #shopData.items,
            items = SetupShopItems(shopData.items)
        }
    else
        for key, data in pairs(shopData) do
            if type(data) == 'table' then
                if data.name then
                    local shopName = type(key) == 'number' and data.name or key
                    RegisteredShops[shopName] = {
                        name = shopName,
                        label = data.label,
                        coords = data.coords,
                        slots = #data.items,
                        items = SetupShopItems(data.items)
                    }
                else
                    CreateShop(data)
                end
            end
        end
    end
end

exports('CreateShop', CreateShop)

--- @param source number The player's server ID.
--- @param name string The identifier of the inventory to open.
function OpenShop(source, name)
    if not name then return end
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    if not RegisteredShops[name] then return end
    local playerPed = GetPlayerPed(source)
    local playerCoords = GetEntityCoords(playerPed)
    if RegisteredShops[name].coords then
        local shopDistance = vector3(RegisteredShops[name].coords.x, RegisteredShops[name].coords.y, RegisteredShops[name].coords.z)
        if shopDistance then
            local distance = #(playerCoords - shopDistance)
            if distance > 5.0 then return end
        end
    end
    local formattedInventory = {
        name = 'shop-' .. RegisteredShops[name].name,
        label = RegisteredShops[name].label,
        maxweight = 5000000,
        slots = #RegisteredShops[name].items,
        inventory = RegisteredShops[name].items
    }
    TriggerClientEvent('qb-inventory:client:openInventory', source, Player.PlayerData.items, formattedInventory, GetPlayerMaxWeight(Player), Config.MaxSlots)
end

exports('OpenShop', OpenShop)

local function ResolveVehicleInventoryIdentifier(identifier)
    if type(identifier) ~= 'string' then
        return identifier
    end

    local prefix, plate = identifier:match('^(trunk%-)(.+)$')
    if not prefix then
        prefix, plate = identifier:match('^(glovebox%-)(.+)$')
    end
    if not prefix or not plate then
        return identifier
    end

    local compactPlate = (tostring(plate):gsub('%s+', '')):upper()
    local normalized = prefix .. compactPlate

    if identifier == normalized then
        return normalized
    end

    if not Inventories[normalized] then
        local from = Inventories[identifier]
        if from then
            Inventories[normalized] = from
            Inventories[identifier] = nil
            MySQL.prepare('DELETE FROM inventories WHERE identifier = ?', { identifier })
            MySQL.prepare(
                'INSERT INTO inventories (identifier, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = ?',
                { normalized, json.encode(from.items or {}), json.encode(from.items or {}) }
            )
        else
            local legacyRow = MySQL.single.await('SELECT items FROM inventories WHERE identifier = ? LIMIT 1', { identifier })
            if legacyRow and legacyRow.items then
                local decodedItems = NormalizeInventoryItems(json.decode(legacyRow.items) or {})
                Inventories[normalized] = {
                    items = decodedItems,
                    isOpen = false
                }
                MySQL.prepare('DELETE FROM inventories WHERE identifier = ?', { identifier })
                MySQL.prepare(
                    'INSERT INTO inventories (identifier, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = ?',
                    { normalized, json.encode(decodedItems), json.encode(decodedItems) }
                )
            end
        end
    end

    return normalized
end

local function IsVehicleInventoryIdentifier(identifier)
    return type(identifier) == 'string' and (identifier:find('^trunk%-') or identifier:find('^glovebox%-'))
end

local function GetVehiclePlateFromInventoryIdentifier(identifier)
    if not IsVehicleInventoryIdentifier(identifier) then
        return nil
    end

    local plate = identifier:gsub('^trunk%-', ''):gsub('^glovebox%-', '')
    if plate == '' then
        return nil
    end
    return plate
end

local function HasVehicleInventoryKeys(source, identifier)
    local plate = GetVehiclePlateFromInventoryIdentifier(identifier)
    if not plate then
        return false
    end

    if GetResourceState('qb-vehiclekeys') ~= 'started' then
        return true
    end

    local candidates = {
        plate,
        tostring(plate):lower(),
        tostring(plate):upper()
    }
    for i = 1, #candidates do
        if exports['qb-vehiclekeys']:HasKeys(source, candidates[i]) == true then
            return true
        end
    end

    return false
end

local function PruneInventoryOpeners(inventory)
    if not inventory then return end
    inventory.openers = type(inventory.openers) == 'table' and inventory.openers or {}
    for openerSrc in pairs(inventory.openers) do
        if not GetPlayerName(tonumber(openerSrc) or -1) then
            inventory.openers[openerSrc] = nil
        end
    end
end

--- @param source number The player's server ID.
--- @param identifier string|nil The identifier of the inventory to open.
--- @param data table|nil Additional data for initializing the inventory.
function OpenInventory(source, identifier, data)
    local QBPlayer = QBCore.Functions.GetPlayer(source)
    if not QBPlayer then return end

    if not identifier then
        if Player(source).state.inv_busy then return end
        Player(source).state.inv_busy = true
        TriggerClientEvent('qb-inventory:client:openInventory', source, QBPlayer.PlayerData.items, nil, GetPlayerMaxWeight(QBPlayer), Config.MaxSlots)
        return
    end

    if type(identifier) ~= 'string' then
        print('Inventory tried to open an invalid identifier')
        return
    end

    identifier = ResolveVehicleInventoryIdentifier(identifier)
    local isVehicleInventory = IsVehicleInventoryIdentifier(identifier)

    -- Recover from stale busy states for vehicle storage.
    if Player(source).state.inv_busy and isVehicleInventory then
        Player(source).state.inv_busy = false
    elseif Player(source).state.inv_busy then
        return
    end

    if isVehicleInventory and not HasVehicleInventoryKeys(source, identifier) then
        TriggerClientEvent('QBCore:Notify', source, 'You need keys for this vehicle.', 'error')
        return
    end

    local inventory = Inventories[identifier]

    if inventory and inventory.isOpen then
        if not isVehicleInventory then
            -- clear stale single-owner lock if owner disconnected
            if not GetPlayerName(tonumber(inventory.isOpen) or -1) then
                inventory.isOpen = false
            else
                TriggerClientEvent('QBCore:Notify', source, 'This inventory is currently in use', 'error')
                return
            end
        end
    end

    if not inventory then inventory = InitializeInventory(identifier, data) end
    inventory.maxweight = (data and data.maxweight) or (inventory and inventory.maxweight) or Config.StashSize.maxweight
    inventory.slots = (data and data.slots) or (inventory and inventory.slots) or Config.StashSize.slots
    inventory.label = (data and data.label) or (inventory and inventory.label) or identifier
    if isVehicleInventory then
        PruneInventoryOpeners(inventory)
        inventory.openers[source] = true
        inventory.isOpen = true
    else
        inventory.isOpen = source
    end
    Player(source).state.inv_busy = true

    local formattedInventory = {
        name = identifier,
        label = inventory.label,
        maxweight = inventory.maxweight,
        slots = inventory.slots,
        inventory = inventory.items
    }
    TriggerClientEvent('qb-inventory:client:openInventory', source, QBPlayer.PlayerData.items, formattedInventory, GetPlayerMaxWeight(QBPlayer), Config.MaxSlots)
end

exports('OpenInventory', OpenInventory)

--- Creates a new inventory and returns the inventory object.
--- @param identifier string The identifier of the inventory to create.
--- @param data table Additional data for initializing the inventory.
function CreateInventory(identifier, data)
    if Inventories[identifier] then return end
    if not identifier then return end
    Inventories[identifier] = InitializeInventory(identifier, data)
end

exports('CreateInventory', CreateInventory)

--- Retrieves an inventory by its identifier.
--- @param identifier string The identifier of the inventory to retrieve.
--- @return table|nil - The inventory object if found, nil otherwise.
function GetInventory(identifier)
    return Inventories[identifier]
end

exports('GetInventory', GetInventory)

--- Persists a shared inventory (stash/trunk/glovebox/etc.) to DB immediately.
--- @param identifier string
--- @return boolean
function PersistInventory(identifier)
    if type(identifier) ~= 'string' or identifier == '' then
        return false
    end

    local inventory = Inventories[identifier]
    if not inventory then
        return false
    end

    local items = NormalizeInventoryItems(inventory.items or {})
    inventory.items = items
    MySQL.prepare(
        'INSERT INTO inventories (identifier, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = ?',
        { identifier, json.encode(items), json.encode(items) }
    )
    return true
end

exports('PersistInventory', PersistInventory)

--- Removes an inventory by its identifier.
--- @param identifier string The identifier of the inventory to remove.
function RemoveInventory(identifier)
    if Inventories[identifier] then
        Inventories[identifier] = nil
    end
end

exports('RemoveInventory', RemoveInventory)

--- Adds an item to the player's inventory or a specific inventory.
--- @param identifier string The identifier of the player or inventory.
--- @param item string The name of the item to add.
--- @param amount number The amount of the item to add.
--- @param slot number (optional) The slot to add the item to. If not provided, it will find the first available slot.
--- @param info table (optional) Additional information about the item.
--- @param reason string (optional) The reason for adding the item.
--- @return boolean Returns true if the item was successfully added, false otherwise.
function AddItem(identifier, item, amount, slot, info, reason)
    local itemInfo = QBCore.Shared.Items[item:lower()]
    if not itemInfo then
        print('AddItem: Invalid item')
        return false
    end
    amount = tonumber(amount) or 1
    info = type(info) == 'table' and info or {}
    local inventory, inventoryWeight, inventorySlots
    local player = QBCore.Functions.GetPlayer(identifier)

    if player then
        inventory = player.PlayerData.items
        inventoryWeight = GetPlayerMaxWeight(player)
        inventorySlots = Config.MaxSlots
    elseif Inventories[identifier] then
        inventory = Inventories[identifier].items
        inventoryWeight = Inventories[identifier].maxweight
        inventorySlots = Inventories[identifier].slots
    elseif Drops[identifier] then
        inventory = Drops[identifier].items
        inventoryWeight = Drops[identifier].maxweight
        inventorySlots = Drops[identifier].slots
    end

    if not inventory then
        print('AddItem: Inventory not found')
        return false
    end

    local totalWeight = GetTotalWeight(inventory)
    if totalWeight + (getEffectiveItemWeight(item, itemInfo, info, amount) * amount) > inventoryWeight then
        print('AddItem: Not enough weight available')
        return false
    end

    local updated = false

    if not itemInfo.unique then
        local normalizedItem = tostring(item or ''):lower()
        local incomingSignature = metadataStackSignature(normalizedItem, info)
        local existingInSlot = slot and inventory[tonumber(slot)] or nil

        if existingInSlot then
            if tostring(existingInSlot.name or ''):lower() ~= normalizedItem then
                if usesMetadataStack(normalizedItem) then
                    stackDebugLog(('item=%s explicit slot=%s ignored (different item)'):format(normalizedItem, tostring(slot)))
                end
                slot = nil
            elseif usesMetadataStack(normalizedItem) and (not canStackByMetadata(normalizedItem, existingInSlot.info, info)) then
                stackDebugLog((
                    'item=%s explicit slot=%s mismatch existingSig=%s incomingSig=%s -> new slot'
                ):format(
                    normalizedItem,
                    tostring(slot),
                    tostring(metadataStackSignature(normalizedItem, existingInSlot.info)),
                    tostring(incomingSignature)
                ))
                slot = nil
            end
        end

        if not slot then
            if usesMetadataStack(normalizedItem) then
                slot = GetFirstSlotByItemWithMetadata(inventory, normalizedItem, info)
                if slot then
                    stackDebugLog(('item=%s matched slot=%s signature=%s'):format(normalizedItem, tostring(slot), tostring(incomingSignature)))
                else
                    stackDebugLog(('item=%s no stack match signature=%s -> free slot'):format(normalizedItem, tostring(incomingSignature)))
                end
            else
                slot = GetFirstSlotByItem(inventory, item)
            end
        end

        if slot then
            local invItem = inventory[tonumber(slot)]
            if invItem and tostring(invItem.name or ''):lower() == normalizedItem then
                local previousAmount = tonumber(invItem.amount) or 0
                invItem.amount = previousAmount + amount
                if usesMetadataStack(normalizedItem) then
                    invItem.info = mergeStackMetadata(normalizedItem, invItem.info, info, previousAmount, amount)
                    stackDebugLog(('item=%s merged slot=%s amount=%d->%d signature=%s'):format(
                        normalizedItem,
                        tonumber(slot) or 0,
                        previousAmount,
                        invItem.amount,
                        tostring(metadataStackSignature(normalizedItem, invItem.info))
                    ))
                end
                -- Store per-unit weight so GetTotalWeight (which does weight * amount) stays correct
                invItem.weight = getEffectiveItemWeight(normalizedItem, itemInfo, invItem.info, 1)
                updated = true
            end
        end
    end

    if not updated then
        slot = slot or GetFirstFreeSlot(inventory, inventorySlots)
        if not slot then
            print('AddItem: No free slot available')
            return false
        end

        if usesMetadataStack(item) then
            info = mergeStackMetadata(item, nil, info, 0, amount)
            stackDebugLog(('item=%s created new stack slot=%s amount=%d signature=%s'):format(
                tostring(item),
                tostring(slot),
                amount,
                tostring(metadataStackSignature(item, info))
            ))
        end

        inventory[slot] = {
            name = item,
            amount = amount,
            info = info,
            label = itemInfo.label,
            description = itemInfo.description or '',
            weight = getEffectiveItemWeight(item, itemInfo, info, amount),
            type = itemInfo.type,
            unique = itemInfo.unique,
            useable = itemInfo.useable,
            image = itemInfo.image,
            shouldClose = itemInfo.shouldClose,
            slot = slot,
            combinable = itemInfo.combinable
        }

        if itemInfo.type == 'weapon' then
            if not inventory[slot].info.serie then
                inventory[slot].info.serie = tostring(QBCore.Shared.RandomInt(2) .. QBCore.Shared.RandomStr(3) .. QBCore.Shared.RandomInt(1) .. QBCore.Shared.RandomStr(2) .. QBCore.Shared.RandomInt(3) .. QBCore.Shared.RandomStr(4))
            end
            if not inventory[slot].info.quality then
                inventory[slot].info.quality = 100
            end
        end
    end

    if player then player.Functions.SetPlayerData('items', inventory) end
    local invName = player and GetPlayerName(identifier) .. ' (' .. identifier .. ')' or identifier
    local addReason = reason or 'No reason specified'
    local resourceName = GetInvokingResource() or 'qb-inventory'
    TriggerEvent(
        'qb-log:server:CreateLog',
        'playerinventory',
        'Item Added',
        'green',
        '**Inventory:** ' .. invName .. ' (Slot: ' .. slot .. ')\n' ..
        '**Item:** ' .. item .. '\n' ..
        '**Amount:** ' .. amount .. '\n' ..
        '**Reason:** ' .. addReason .. '\n' ..
        '**Resource:** ' .. resourceName
    )
    SyncSharedStash(identifier)
    return true
end

exports('AddItem', AddItem)

-- Removes an item from a player's inventory.
--- @param identifier string - The identifier of the player.
--- @param item string - The name of the item to remove.
--- @param amount number - The amount of the item to remove.
--- @param slot number - The slot number of the item in the inventory. If not provided, it will find the first slot with the item.
--- @param reason string - The reason for removing the item. Defaults to 'No reason specified' if not provided.
--- @return boolean - Returns true if the item was successfully removed, false otherwise.
function RemoveItem(identifier, item, amount, slot, reason)
    if not QBCore.Shared.Items[item:lower()] then
        print('RemoveItem: Invalid item')
        return false
    end

    local inventory
    local player = QBCore.Functions.GetPlayer(identifier)

    if player then
        inventory = player.PlayerData.items
    elseif Inventories[identifier] then
        inventory = Inventories[identifier].items
    elseif Drops[identifier] then
        inventory = Drops[identifier].items
    end

    if not inventory then
        print('RemoveItem: Inventory not found')
        return false
    end

    slot = tonumber(slot) or GetFirstSlotByItem(inventory, item)

    if not slot then
        print('RemoveItem: Slot not found')
        return false
    end

    local inventoryItem = nil
    local itemKey = nil

    for key, invItem in pairs(inventory) do
        if invItem.slot == slot then
            inventoryItem = invItem
            itemKey = key
            break
        end
    end

    if not inventoryItem or inventoryItem.name:lower() ~= item:lower() then
        print('RemoveItem: Item not found in slot')
        return false
    end

    amount = tonumber(amount)
    if inventoryItem.amount < amount then
        print('RemoveItem: Not enough items in slot')
        return false
    end

    inventoryItem.amount = inventoryItem.amount - amount
    if inventoryItem.amount <= 0 then
        inventory[itemKey] = nil
    else
        -- Recalculate per-unit weight so GetTotalWeight stays accurate after partial removal
        local itemInfo = QBCore.Shared.Items[item:lower()]
        if itemInfo then
            inventoryItem.weight = getEffectiveItemWeight(item:lower(), itemInfo, inventoryItem.info, 1)
        end
        inventory[itemKey] = inventoryItem
    end

    if player then player.Functions.SetPlayerData('items', inventory) end

    local invName = player and GetPlayerName(identifier) .. ' (' .. identifier .. ')' or identifier
    local removeReason = reason or 'No reason specified'
    local resourceName = GetInvokingResource() or 'qb-inventory'

    TriggerEvent(
        'qb-log:server:CreateLog',
        'playerinventory',
        'Item Removed',
        'red',
        '**Inventory:** ' .. invName .. ' (Slot: ' .. slot .. ')\n' ..
        '**Item:** ' .. item .. '\n' ..
        '**Amount:** ' .. amount .. '\n' ..
        '**Reason:** ' .. removeReason .. '\n' ..
        '**Resource:** ' .. resourceName
    )
    SyncSharedStash(identifier)
    return true
end

exports('RemoveItem', RemoveItem)

function GetInventory(identifier)
    return Inventories[identifier]
end

exports('GetInventory', GetInventory)
