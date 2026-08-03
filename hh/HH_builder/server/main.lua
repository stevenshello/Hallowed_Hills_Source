local QBCore = exports['qb-core']:GetCoreObject()
local TaskCooldowns = {}

local function DebugLog(src, message)
    if not (Config and Config.Debug) then return end
    local who = src and ('src=' .. tostring(src)) or 'src=?'
    print(('[HH_builder][server][%s] %s'):format(who, tostring(message)))
end

local function MoneyFmt(value)
    return ('%.2f'):format(tonumber(value) or 0)
end

local function GetTaskPayout(item)
    if item == 'pipes' then return Config.Payout.pipes end
    if item == 'concrete' then return Config.Payout.concrete end
    if item == 'wall_parts' then return Config.Payout.walls end
    if item == 'welding_kit' then return Config.Payout.welds end
    return nil
end

local function IsSupplyItem(item)
    return item == 'pipes' or item == 'concrete' or item == 'wall_parts' or item == 'welding_kit'
end

local function NowMs()
    if type(GetGameTimer) == 'function' then
        return GetGameTimer()
    end
    return math.floor(os.time() * 1000)
end

QBCore.Functions.CreateCallback('qb-builder:checkItem', function(source, cb, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        DebugLog(source, ('checkItem item=%s -> Player nil'):format(tostring(item)))
        cb(false)
        return
    end
    DebugLog(source, ('checkItem item=%s'):format(tostring(item)))
    if Player.Functions.GetItemByName(item) then
        cb(true)
    else
        cb(false)
    end
end)

QBCore.Functions.CreateCallback('qb-builder:getAvailableItems', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        DebugLog(source, 'getAvailableItems -> Player nil')
        cb({})
        return
    end
    local available = {}
    local items = {'pipes', 'concrete', 'wall_parts', 'welding_kit'}
    for _, item in pairs(items) do
        local has = Player.Functions.GetItemByName(item)
        if has and has.amount > 0 then
            table.insert(available, {item = item})
        end
    end
    DebugLog(source, ('getAvailableItems -> count=%d'):format(#available))
    cb(available)
end)

QBCore.Functions.CreateCallback('qb-builder:canAfford', function(source, cb, item, amount)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        DebugLog(source, ('canAfford item=%s amount=%s -> Player nil'):format(tostring(item), tostring(amount)))
        cb(false)
        return
    end
    if not IsSupplyItem(item) then
        DebugLog(source, ('canAfford item=%s amount=%s -> invalid item'):format(tostring(item), tostring(amount)))
        cb(false)
        return
    end

    local qty = math.max(1, math.min(100, math.floor(tonumber(amount) or 1)))
    local price = tonumber(Config.ItemPrices[item]) or 0
    DebugLog(source, ('canAfford item=%s qty=%d total=%s cash=%s'):format(
        tostring(item),
        qty,
        MoneyFmt(price * qty),
        MoneyFmt(Player.PlayerData.money.cash or 0)
    ))
    cb(Player.PlayerData.money.cash >= (price * qty))
end)

RegisterNetEvent('qb-builder:completeTask')
AddEventHandler('qb-builder:completeTask', function(item, attemptId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        DebugLog(src, ('completeTask attempt=%s item=%s -> Player nil'):format(tostring(attemptId), tostring(item)))
        return
    end

    local payout = GetTaskPayout(item)
    if not payout then
        DebugLog(src, ('completeTask attempt=%s item=%s -> invalid payout mapping'):format(tostring(attemptId), tostring(item)))
        TriggerClientEvent('qb-builder:debugTaskResult', src, { attemptId = attemptId, item = item, status = 'invalid_item', detail = 'no payout mapping' })
        TriggerClientEvent('QBCore:Notify', src, 'Invalid task item.', 'error')
        return
    end

    local now = NowMs()
    local last = TaskCooldowns[src] or 0
    DebugLog(src, ('completeTask attempt=%s item=%s now=%d last=%d delta=%d'):format(tostring(attemptId), tostring(item), now, last, now - last))
    if now - last < 4500 then
        DebugLog(src, ('completeTask attempt=%s blocked by cooldown'):format(tostring(attemptId)))
        TriggerClientEvent('qb-builder:debugTaskResult', src, { attemptId = attemptId, item = item, status = 'cooldown_block', detail = ('delta=' .. tostring(now - last)) })
        TriggerClientEvent('QBCore:Notify', src, 'Finish your current task before starting another.', 'error')
        return
    end
    TaskCooldowns[src] = now

    local invBefore = Player.Functions.GetItemByName(item)
    local amountBefore = (invBefore and invBefore.amount) or 0
    DebugLog(src, ('completeTask attempt=%s invBefore item=%s amount=%d'):format(tostring(attemptId), tostring(item), amountBefore))

    local removed = Player.Functions.RemoveItem(item, 1)
    if not removed then
        DebugLog(src, ('completeTask attempt=%s remove failed'):format(tostring(attemptId)))
        TriggerClientEvent('qb-builder:debugTaskResult', src, { attemptId = attemptId, item = item, status = 'remove_failed', detail = ('invBefore=' .. tostring(amountBefore)) })
        TriggerClientEvent('QBCore:Notify', src, 'You do not have the required materials.', 'error')
        return
    end

    Player.Functions.AddMoney('cash', payout)
    local invAfter = Player.Functions.GetItemByName(item)
    local amountAfter = (invAfter and invAfter.amount) or 0
    DebugLog(src, ('completeTask attempt=%s payout=%d success invAfter=%d'):format(tostring(attemptId), payout, amountAfter))
    TriggerClientEvent('qb-builder:debugTaskResult', src, { attemptId = attemptId, item = item, status = 'success', detail = ('payout=' .. tostring(payout) .. ', invAfter=' .. tostring(amountAfter)) })
    TriggerClientEvent('QBCore:Notify', src, ('Task complete! Earned $%d'):format(payout), 'success')
end)

RegisterNetEvent('qb-builder:buyItem')
AddEventHandler('qb-builder:buyItem', function(item, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        DebugLog(src, ('buyItem item=%s amount=%s -> Player nil'):format(tostring(item), tostring(amount)))
        return
    end

    if not IsSupplyItem(item) then
        DebugLog(src, ('buyItem item=%s amount=%s -> invalid item'):format(tostring(item), tostring(amount)))
        TriggerClientEvent('QBCore:Notify', src, 'Invalid supply item.', 'error')
        return
    end

    local qty = math.max(1, math.min(100, math.floor(tonumber(amount) or 1)))
    local unitPrice = tonumber(Config.ItemPrices[item]) or 0
    local totalPrice = unitPrice * qty
    DebugLog(src, ('buyItem item=%s qty=%d unit=%s total=%s cash=%s'):format(
        tostring(item),
        qty,
        MoneyFmt(unitPrice),
        MoneyFmt(totalPrice),
        MoneyFmt(Player.PlayerData.money.cash or 0)
    ))

    if Player.PlayerData.money.cash >= totalPrice then
        local canAdd, failReason = true, nil
        local okCanAdd, r1, r2 = pcall(function()
            return exports['qb-inventory']:CanAddItem(src, item, qty)
        end)
        if okCanAdd then
            canAdd = (r1 == true)
            failReason = r2
        end

        if not canAdd then
            DebugLog(src, ('buyItem blocked inventory item=%s qty=%d reason=%s'):format(tostring(item), qty, tostring(failReason)))
            TriggerClientEvent('QBCore:Notify', src, 'Not enough space, clear your inventory.', 'error')
            return
        end

        Player.Functions.RemoveMoney('cash', totalPrice)
        local added = Player.Functions.AddItem(item, qty)
        if not added then
            -- Safety refund in case inventory changed between checks.
            Player.Functions.AddMoney('cash', totalPrice)
            DebugLog(src, ('buyItem add failed after payment item=%s qty=%d -> refunded'):format(tostring(item), qty))
            TriggerClientEvent('QBCore:Notify', src, 'Not enough space, clear your inventory.', 'error')
            return
        end

        DebugLog(src, ('buyItem success item=%s qty=%d'):format(tostring(item), qty))
        TriggerClientEvent('QBCore:Notify', src, ('You bought %dx %s for $%s'):format(qty, item, MoneyFmt(totalPrice)), 'success')
    else
        DebugLog(src, ('buyItem fail not enough cash for item=%s qty=%d total=%s'):format(tostring(item), qty, MoneyFmt(totalPrice)))
        TriggerClientEvent('QBCore:Notify', src, 'Not enough money!', 'error')
    end
end)

RegisterNetEvent('qb-builder:applyJob')
AddEventHandler('qb-builder:applyJob', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        DebugLog(src, 'applyJob -> Player nil')
        return
    end
    DebugLog(src, 'applyJob -> assigning builder job and spawning supply truck')
    Player.Functions.SetJob(Config.JobName, 0)
    -- Spawn supply vehicle with items
    TriggerClientEvent('qb-builder:spawnSupplyVehicle', src, Config.JobCenter.vehicleSpawn.x, Config.JobCenter.vehicleSpawn.y, Config.JobCenter.vehicleSpawn.z, Config.JobCenter.vehicleHeading)
    TriggerClientEvent('QBCore:Notify', src, 'Hired as Builder! Your supply truck is ready. Drive to the construction sites.', 'success')
    -- Set GPS to first location
    TriggerClientEvent('qb-builder:setGPS', src, Config.Locations[1].coords.x, Config.Locations[1].coords.y, Config.Locations[1].coords.z)
end)

AddEventHandler('playerDropped', function()
    DebugLog(source, 'playerDropped -> clearing cooldown cache entry')
    TaskCooldowns[source] = nil
end)

-- Optional: Add job to QB-Core if not exists
QBCore.Functions.CreateCallback('qb-builder:getData', function(source, cb)
    cb({})
end)
