local QBCore = exports['qb-core']:GetCoreObject()
local searchedCans = {}

local function debugEnabled()
    return Config.TrashSearch and Config.TrashSearch.debug == true
end

local function debugLog(...)
    if not debugEnabled() then return end
    print(('[qb-smallresources][trashsearch] %s'):format(table.concat({ ... }, ' ')))
end

local function toCanKey(coords)
    return string.format('%.1f_%.1f_%.1f', coords.x, coords.y, coords.z)
end

local function normalizeCoords(rawCoords)
    if type(rawCoords) == 'vector3' then return rawCoords end
    if type(rawCoords) ~= 'table' then return nil end

    local x = tonumber(rawCoords.x)
    local y = tonumber(rawCoords.y)
    local z = tonumber(rawCoords.z)
    if not x or not y or not z then return nil end

    return vector3(x, y, z)
end

local function getRandomLoot()
    local lootTable = Config.TrashSearch.loot or {}
    local totalWeight = 0

    for i = 1, #lootTable do
        totalWeight = totalWeight + (tonumber(lootTable[i].weight) or 0)
    end

    if totalWeight <= 0 then return nil end

    local roll = math.random(1, totalWeight)
    local currentWeight = 0

    for i = 1, #lootTable do
        currentWeight = currentWeight + (tonumber(lootTable[i].weight) or 0)
        if roll <= currentWeight then
            return lootTable[i]
        end
    end

    return nil
end

CreateThread(function()
    while true do
        Wait(600000)
        local now = os.time()
        for key, expiresAt in pairs(searchedCans) do
            if expiresAt <= now then
                searchedCans[key] = nil
            end
        end
    end
end)

RegisterNetEvent('qb-smallresources:server:searchTrashCan', function(rawCoords)
    if not Config.TrashSearch or not Config.TrashSearch.enabled then return end

    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local canCoords = normalizeCoords(rawCoords)
    if not canCoords then
        debugLog('invalid coords from', tostring(src))
        return
    end

    local ped = GetPlayerPed(src)
    if not ped or ped <= 0 then
        debugLog('invalid ped for', tostring(src))
        return
    end

    local pedCoords = GetEntityCoords(ped)
    local maxDistance = (tonumber(Config.TrashSearch.interactDistance) or 1.5) + 1.5
    local dist = #(pedCoords - canCoords)
    if dist > maxDistance then
        debugLog('distance reject', tostring(src), ('%.2f'):format(dist), '>', tostring(maxDistance))
        return
    end

    local canKey = toCanKey(canCoords)
    local now = os.time()
    local cooldownSeconds = tonumber(Config.TrashSearch.cooldownSeconds) or 420
    if searchedCans[canKey] and searchedCans[canKey] > now then
        debugLog('cooldown reject', tostring(src), canKey)
        TriggerClientEvent('QBCore:Notify', src, Config.TrashSearch.busyText or 'This trash can was picked recently.', 'error')
        return
    end

    searchedCans[canKey] = now + cooldownSeconds
    debugLog('search accepted', tostring(src), canKey)

    local findChance = tonumber(Config.TrashSearch.findChance) or 85
    if math.random(1, 100) > findChance then
        debugLog('rolled empty', tostring(src), canKey)
        TriggerClientEvent('QBCore:Notify', src, Config.TrashSearch.emptyText or 'You found nothing useful.', 'error')
        return
    end

    local maxLootRolls = math.max(1, tonumber(Config.TrashSearch.maxLootRolls) or 2)
    local lootRolls = math.random(1, maxLootRolls)
    local rewards = {}

    for _ = 1, lootRolls do
        local loot = getRandomLoot()
        if loot and loot.item and QBCore.Shared.Items[loot.item] then
            local minAmount = tonumber(loot.min) or 1
            local maxAmount = tonumber(loot.max) or minAmount
            if maxAmount < minAmount then maxAmount = minAmount end

            local amount = math.random(minAmount, maxAmount)
            rewards[loot.item] = (rewards[loot.item] or 0) + amount
        end
    end

    local addedAny = false
    for itemName, amount in pairs(rewards) do
        if amount > 0 then
            local added = player.Functions.AddItem(itemName, amount)
            if added ~= false then
                addedAny = true
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[itemName], 'add', amount)
                debugLog('gave', tostring(src), itemName, tostring(amount))
            end
        end
    end

    if addedAny then
        TriggerClientEvent('QBCore:Notify', src, 'You found some useful stuff in the trash.', 'success')
    else
        debugLog('no inventory room for', tostring(src))
        TriggerClientEvent('QBCore:Notify', src, 'No room in your pockets.', 'error')
    end
end)
