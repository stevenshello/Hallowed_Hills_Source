-- Hallowed Hills: usable cannabis wax / dab effect
-- Supports weed_wax, hh_wax, and legacy wax so existing lab/shop stock stays usable.

local QBCore = exports['qb-core']:GetCoreObject()
local PendingUses = {}
local Cooldowns = {}

local function cfg()
    return HHWeedWax or {}
end

local function debugPrint(message)
    if cfg().Debug then
        print(('[HH Weed Wax] %s'):format(tostring(message)))
    end
end

local function notify(src, message, messageType, length)
    TriggerClientEvent('QBCore:Notify', src, message, messageType or 'primary', length or 4000)
end

local function normalizedItemName(itemName)
    return tostring(itemName or ''):lower()
end

local function configuredItems()
    local items = cfg().Items or { 'weed_wax', 'hh_wax' }
    local out = {}
    for _, itemName in ipairs(items) do
        local key = normalizedItemName(itemName)
        if key ~= '' then
            out[key] = true
        end
    end
    return out
end

local function isWaxItem(itemName)
    return configuredItems()[normalizedItemName(itemName)] == true
end

local function playerHasItemDefinition(itemName)
    return QBCore and QBCore.Shared and QBCore.Shared.Items
        and QBCore.Shared.Items[itemName] ~= nil
end

local function getPlayer(src)
    return QBCore and QBCore.Functions and QBCore.Functions.GetPlayer(src) or nil
end

local function getItemBySlot(Player, slot)
    if not Player or not slot then return nil end

    if Player.Functions and Player.Functions.GetItemBySlot then
        local item = Player.Functions.GetItemBySlot(slot)
        if item then return item end
    end

    local items = Player.PlayerData and Player.PlayerData.items or {}
    return items[slot] or items[tostring(slot)]
end

local function findItem(Player, itemName, preferredSlot)
    local key = normalizedItemName(itemName)
    local preferred = getItemBySlot(Player, preferredSlot)
    if preferred and normalizedItemName(preferred.name) == key and tonumber(preferred.amount or 0) > 0 then
        return preferred
    end

    local items = Player and Player.PlayerData and Player.PlayerData.items or {}
    for slot, item in pairs(items) do
        if type(item) == 'table' and normalizedItemName(item.name) == key and tonumber(item.amount or 0) > 0 then
            item.slot = item.slot or slot
            return item
        end
    end

    return nil
end

local function readQuality(item)
    local info = item and item.info or {}
    if type(info) ~= 'table' then return 50 end

    local value = tonumber(info.hh_quality or info.quality or info.purity or info.plant_quality or info.strain_quality)
    if not value then return 50 end
    return math.max(0, math.min(100, value))
end

local function clearPending(src)
    PendingUses[src] = nil
end

local function beginWaxUse(src, item)
    if cfg().Enabled == false then
        notify(src, 'Cannabis wax use is currently disabled.', 'error')
        return false
    end

    local itemName = normalizedItemName(item and item.name or '')
    if not isWaxItem(itemName) then return false end

    local now = os.time()
    if (Cooldowns[src] or 0) > now then
        notify(src, 'Give it a moment before taking another dab.', 'error')
        return false
    end

    local Player = getPlayer(src)
    if not Player then return false end

    local current = findItem(Player, itemName, item and item.slot)
    if not current then
        notify(src, 'You do not have cannabis wax to use.', 'error')
        return false
    end

    PendingUses[src] = {
        itemName = itemName,
        slot = current.slot,
        expiresAt = now + math.max(10, tonumber(cfg().PendingUseSeconds) or 25)
    }

    TriggerClientEvent('hh_weedwax:client:beginUse', src, itemName)
    return true
end

-- Direct inventory bridge: qb-inventory calls this for wax so use never depends on
-- dynamic QBCore usable-item registration or resource startup order.
exports('UseWax', function(src, item)
    src = tonumber(src)
    if not src or src <= 0 or type(item) ~= 'table' then return false end
    return beginWaxUse(src, item) == true
end)

local function registerWaxUsables()
    if cfg().Enabled == false then return end
    if not (QBCore and QBCore.Functions and QBCore.Functions.CreateUseableItem) then return end

    for itemName, _ in pairs(configuredItems()) do
        if playerHasItemDefinition(itemName) then
            local registeredName = itemName

            -- qb-weed generates weed_wax dynamically as a product. Update qb-core's
            -- central shared definition too, so qb-inventory shows/permits the Use action.
            local itemDefinition = QBCore.Shared.Items[registeredName]
            itemDefinition.useable = true
            itemDefinition.shouldClose = true
            local ok, updated, reason = pcall(function()
                return exports['qb-core']:UpdateItem(registeredName, itemDefinition)
            end)
            if not ok then
                debugPrint(('qb-core UpdateItem unavailable for %s; direct inventory bridge still works'):format(registeredName))
            elseif updated ~= true and reason ~= nil then
                debugPrint(('could not update shared usable flag for %s: %s'):format(registeredName, tostring(reason)))
            end

            QBCore.Functions.CreateUseableItem(registeredName, function(source, item)
                beginWaxUse(source, item or { name = registeredName })
            end)

            debugPrint(('registered usable item: %s'):format(registeredName))
        else
            debugPrint(('wax alias not present in shared items, skipped: %s'):format(itemName))
        end
    end
end

RegisterNetEvent('hh_weedwax:server:cancelUse', function()
    clearPending(source)
end)

RegisterNetEvent('hh_weedwax:server:consume', function(requestedItem)
    local src = source
    local pending = PendingUses[src]
    clearPending(src)

    if not pending or pending.expiresAt < os.time() then
        return notify(src, 'Wax use expired. Try using the item again.', 'error')
    end

    local itemName = normalizedItemName(requestedItem)
    if itemName ~= pending.itemName or not isWaxItem(itemName) then
        return notify(src, 'Could not verify that wax item.', 'error')
    end

    local now = os.time()
    if (Cooldowns[src] or 0) > now then
        return notify(src, 'Give it a moment before taking another dab.', 'error')
    end

    local Player = getPlayer(src)
    if not Player then return end

    local item = findItem(Player, itemName, pending.slot)
    if not item then
        return notify(src, 'You no longer have that cannabis wax.', 'error')
    end

    if not Player.Functions.RemoveItem(itemName, 1, item.slot) then
        return notify(src, 'Could not consume cannabis wax.', 'error')
    end

    local sharedItem = QBCore.Shared.Items[itemName]
    if sharedItem then
        TriggerClientEvent('inventory:client:ItemBox', src, sharedItem, 'remove', 1)
    end

    local quality = readQuality(item)
    Cooldowns[src] = now + math.max(2, tonumber(cfg().CooldownSeconds) or 10)

    TriggerClientEvent('hh_weedwax:client:applyEffects', src, {
        itemName = itemName,
        quality = quality
    })

    notify(src, 'That wax hits hard.', 'success')
    debugPrint(('consumed %s for player %s at quality %.2f'):format(itemName, tostring(src), quality))
end)

AddEventHandler('playerDropped', function()
    local src = source
    PendingUses[src] = nil
    Cooldowns[src] = nil
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        SetTimeout(2500, registerWaxUsables)
    elseif resourceName == 'qb-weed' then
        -- qb-weed creates the generated wax item when it starts; rebind after a qb-weed restart.
        SetTimeout(1500, registerWaxUsables)
    end
end)

RegisterCommand('hhwaxreload', function(src)
    if src ~= 0 then return end
    registerWaxUsables()
    print('^2[HH Weed Wax]^7 usable item registrations refreshed.')
end, true)
