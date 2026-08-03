local QBCore = exports['qb-core']:GetCoreObject()

local activeCast = {}

local function debugPrint(msg)
    if Config.Debug then
        print(('[HH_fishing][server] %s'):format(tostring(msg)))
    end
end

local function notify(src, msg, typ, dur)
    TriggerClientEvent('QBCore:Notify', src, msg, typ or 'primary', dur or 3500)
end

local function useOxInventory()
    local mode = tostring(Config.Inventory or 'auto'):lower()
    if mode == 'ox' then return true end
    if mode == 'qb' then return false end
    return GetResourceState('ox_inventory') == 'started'
end

local function itemExists(name)
    if useOxInventory() then
        return true -- ox_inventory validates internally; keeping this true avoids false negatives on item boxes.
    end
    return QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[name] ~= nil
end

local function getItemCount(player, item)
    local src = player.PlayerData.source

    if useOxInventory() then
        local ok, count = pcall(function()
            return exports.ox_inventory:GetItemCount(src, item)
        end)
        if ok then
            return math.max(0, math.floor(tonumber(count) or 0))
        end
        debugPrint(('ox GetItemCount failed for %s: %s'):format(tostring(item), tostring(count)))
        return 0
    end

    local entry = player.Functions.GetItemByName(item)
    if not entry then return 0 end
    return math.max(0, math.floor(tonumber(entry.amount) or 0))
end

local function addItem(player, item, amount)
    local src = player.PlayerData.source
    amount = math.max(1, math.floor(tonumber(amount) or 1))

    if useOxInventory() then
        local ok, result = pcall(function()
            return exports.ox_inventory:AddItem(src, item, amount)
        end)
        debugPrint(('AddItem ox item=%s amount=%s ok=%s result=%s'):format(item, amount, tostring(ok), tostring(result)))
        return ok and result == true
    end

    local ok = player.Functions.AddItem(item, amount)
    debugPrint(('AddItem qb item=%s amount=%s result=%s'):format(item, amount, tostring(ok)))
    if ok and itemExists(item) then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'add', amount)
    end
    return ok == true
end

local function removeItem(player, item, amount)
    local src = player.PlayerData.source
    amount = math.max(1, math.floor(tonumber(amount) or 1))

    if useOxInventory() then
        local ok, result = pcall(function()
            return exports.ox_inventory:RemoveItem(src, item, amount)
        end)
        debugPrint(('RemoveItem ox item=%s amount=%s ok=%s result=%s'):format(item, amount, tostring(ok), tostring(result)))
        return ok and result == true
    end

    local ok = player.Functions.RemoveItem(item, amount)
    debugPrint(('RemoveItem qb item=%s amount=%s result=%s'):format(item, amount, tostring(ok)))
    if ok and itemExists(item) then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'remove', amount)
    end
    return ok == true
end

local function getBuyRow(itemName)
    local list = Config.BuyMenu or {}
    local needle = tostring(itemName or ''):lower()
    for i = 1, #list do
        local row = list[i]
        if tostring(row.name or ''):lower() == needle then
            return row
        end
    end
    return nil
end

local function getSellRow(itemName)
    local list = Config.SellMenu or {}
    local needle = tostring(itemName or ''):lower()
    for i = 1, #list do
        local row = list[i]
        if tostring(row.name or ''):lower() == needle then
            return row
        end
    end
    return nil
end

local function getFishDefinitions()
    local src = Config.SellMenu or {}
    local out = {}
    for i = 1, #src do
        local row = src[i]
        local name = tostring(row.name or '')
        if name ~= '' then
            out[#out + 1] = {
                item = name,
                label = tostring(row.label or name),
                price = math.max(1, math.floor(tonumber(row.price) or 1)),
                sellMax = math.max(1, math.floor(tonumber(row.sellMax) or 1)),
                catchChance = math.max(1, math.floor(tonumber(row.catchChance) or 1))
            }
        end
    end
    return out
end

local function randomFishRow()
    local fish = getFishDefinitions()
    if #fish <= 0 then return nil end

    local totalWeight = 0
    for i = 1, #fish do
        totalWeight = totalWeight + fish[i].catchChance
    end

    local roll = math.random(1, math.max(1, totalWeight))
    local cursor = 0
    for i = 1, #fish do
        cursor = cursor + fish[i].catchChance
        if roll <= cursor then
            return fish[i]
        end
    end

    return fish[#fish]
end

QBCore.Functions.CreateCallback('hh_fishing:server:GetSellableFish', function(src, cb)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then
        cb({})
        return
    end

    local rows = getFishDefinitions()
    local out = {}
    for i = 1, #rows do
        local row = rows[i]
        local invCount = getItemCount(player, row.item)
        out[#out + 1] = {
            name = row.item,
            label = row.label,
            price = row.price,
            sellMax = row.sellMax,
            count = invCount
        }
    end
    cb(out)
end)

QBCore.Functions.CreateCallback('hh_fishing:server:BeginCast', function(src, cb)
    local player = QBCore.Functions.GetPlayer(src)
    if not player then
        cb(false, 'Player not found.')
        return
    end

    if activeCast[src] then
        cb(false, 'You are already casting. Try again in a second.')
        return
    end

    local required = {
        { item = 'fishing_rod', label = 'fishing rod' },
        { item = 'fishing_bait', label = 'bait' },
        { item = 'fishing_rope', label = 'fishing rope' },
        { item = 'fishing_hook', label = 'fishing hook' }
    }

    for i = 1, #required do
        local row = required[i]
        local count = getItemCount(player, row.item)
        debugPrint(('BeginCast check %s count=%s'):format(row.item, tostring(count)))
        if count < 1 then
            cb(false, ('You need %s.'):format(row.label))
            return
        end
    end

    -- Bait is always one-time use per cast.
    if not removeItem(player, 'fishing_bait', 1) then
        cb(false, 'Could not consume bait.')
        return
    end

    activeCast[src] = { started = os.time() }
    debugPrint(('BeginCast active src=%s'):format(src))
    cb(true, nil)
end)

RegisterNetEvent('hh_fishing:server:CancelCast', function()
    local src = source
    activeCast[src] = nil
    debugPrint(('CancelCast src=%s'):format(src))
end)

RegisterNetEvent('hh_fishing:server:ResolveCatch', function(skillPassed)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local cast = activeCast[src]
    if not cast then
        debugPrint(('ResolveCatch ignored; no active cast src=%s'):format(src))
        return
    end

    activeCast[src] = nil

    local elapsed = os.time() - (tonumber(cast.started) or os.time())
    local minSeconds = math.max(0, math.floor(tonumber((Config.Fishing or {}).minCastSeconds) or 3))
    if elapsed < minSeconds then
        debugPrint(('ResolveCatch blocked fast cast src=%s elapsed=%s min=%s'):format(src, elapsed, minSeconds))
        notify(src, 'You reeled in too fast.', 'error')
        return
    end

    local mg = (Config.Fishing and Config.Fishing.minigame) or {}
    if mg.enabled == true and skillPassed ~= true then
        debugPrint(('ResolveCatch failed skill src=%s skillPassed=%s'):format(src, tostring(skillPassed)))
        notify(src, 'The fish got away.', 'error')
        return
    end

    local breakChance = math.max(0, math.min(100, tonumber((Config.Fishing or {}).lineBreakChance) or 0))
    if breakChance > 0 and math.random(1, 100) <= breakChance then
        removeItem(player, 'fishing_rope', 1)
        debugPrint(('ResolveCatch line break src=%s chance=%s'):format(src, breakChance))
        notify(src, 'Your fishing line snapped. Buy another rope.', 'error')
        return
    end

    local catchChance = math.max(1, math.min(100, tonumber((Config.Fishing or {}).catchSuccessChance) or 90))
    if math.random(1, 100) > catchChance then
        debugPrint(('ResolveCatch no bite src=%s chance=%s'):format(src, catchChance))
        notify(src, 'No bite this time. Try another cast.', 'error')
        return
    end

    local row = randomFishRow()
    if not row then
        notify(src, 'No fish configured in SellMenu.', 'error')
        return
    end

    local minCatch = math.max(1, math.floor(tonumber((Config.CatchSettings or {}).minCatch) or 1))
    local maxCatch = math.max(minCatch, math.floor(tonumber((Config.CatchSettings or {}).maxCatch) or minCatch))
    local amount = math.random(minCatch, maxCatch)

    if not addItem(player, row.item, amount) then
        debugPrint(('ResolveCatch addItem failed src=%s item=%s amount=%s'):format(src, row.item, amount))
        notify(src, ('Could not add %s. Check inventory item name or carry weight.'):format(row.item), 'error')
        return
    end

    debugPrint(('ResolveCatch success src=%s item=%s amount=%s'):format(src, row.item, amount))
    notify(src, ('You caught %dx %s'):format(amount, row.label), 'success')
end)

RegisterNetEvent('hh_fishing:server:BuyItem', function(itemName, amount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local row = getBuyRow(itemName)
    if not row then
        notify(src, 'Invalid shop item.', 'error')
        return
    end

    local qty = math.max(1, math.floor(tonumber(amount) or 1))
    local buyMax = math.max(1, math.floor(tonumber(row.buyMax) or 1))
    if qty > buyMax then qty = buyMax end

    if tostring(row.name or '') == 'fishing_rod' then
        local owned = getItemCount(player, 'fishing_rod')
        if owned >= 1 then
            notify(src, 'You already own a fishing rod.', 'error')
            return
        end
        qty = 1
    end

    local unitPrice = math.max(1, math.floor(tonumber(row.price) or 1))
    local total = qty * unitPrice
    local paid = false

    if player.Functions.RemoveMoney('cash', total, 'hh-fishing-buy') then
        paid = true
    elseif player.Functions.RemoveMoney('bank', total, 'hh-fishing-buy') then
        paid = true
    end

    if not paid then
        notify(src, ('Not enough money ($%d).'):format(total), 'error')
        return
    end

    if not addItem(player, tostring(row.name), qty) then
        player.Functions.AddMoney('cash', total, 'hh-fishing-buy-refund')
        notify(src, 'Inventory full or item missing. Refunded.', 'error')
        return
    end

    notify(src, ('Purchased %dx %s for $%d'):format(qty, tostring(row.label or row.name), total), 'success')
end)

RegisterNetEvent('hh_fishing:server:SellItem', function(itemName, amount)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local row = getSellRow(itemName)
    if not row then
        notify(src, 'Invalid fish item.', 'error')
        return
    end

    local qty = math.max(1, math.floor(tonumber(amount) or 1))
    local sellMax = math.max(1, math.floor(tonumber(row.sellMax) or 1))
    if qty > sellMax then qty = sellMax end

    local owned = getItemCount(player, tostring(row.name))
    if owned < qty then
        notify(src, 'Not enough fish to sell that amount.', 'error')
        return
    end

    local unitPrice = math.max(1, math.floor(tonumber(row.price) or 1))
    local payout = qty * unitPrice

    if not removeItem(player, tostring(row.name), qty) then
        notify(src, 'Could not remove fish item.', 'error')
        return
    end

    player.Functions.AddMoney('cash', payout, 'hh-fishing-sell')
    notify(src, ('Sold %dx %s for $%d'):format(qty, tostring(row.label or row.name), payout), 'success')
end)

QBCore.Functions.CreateUseableItem('fishing_rod', function(source, _)
    TriggerClientEvent('hh_fishing:client:UseRod', source)
end)

AddEventHandler('playerDropped', function()
    activeCast[source] = nil
end)
