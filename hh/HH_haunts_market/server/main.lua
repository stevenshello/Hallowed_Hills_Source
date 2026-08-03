QBCore = exports['qb-core']:GetCoreObject()

-- Handle cigar selling
RegisterNetEvent('hd_hauntsmarket:server:SellCigar', function(itemName, amount, price, label)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    amount = math.floor(tonumber(amount) or 0)
    local unitPrice = math.floor(tonumber(price) or 0)
    local totalPrice = unitPrice * amount

    if not Player then return end
    if amount <= 0 or unitPrice <= 0 then
        TriggerClientEvent('QBCore:Notify', src, "Invalid sale amount.", 'error')
        return
    end

    -- Check if player has the item
    local item = Player.Functions.GetItemByName(itemName)
    if not item or item.amount < amount then
        TriggerClientEvent('QBCore:Notify', src, "You don't have enough " .. label .. " to sell!", 'error')
        return
    end

    -- Remove items from inventory
    local success = Player.Functions.RemoveItem(itemName, amount)
    if success then
        -- Give player money
        Player.Functions.AddMoney('cash', totalPrice, 'hh-haunts-market-sell')

        -- Notify player
        TriggerClientEvent('QBCore:Notify', src, "Sold " .. amount .. "x " .. label .. " for $" .. totalPrice, 'success')

        -- Optional: Log the transaction for anti-cheat or admin purposes
        print("^2[Haunted's Market]^0 " .. GetPlayerName(src) .. " sold " .. amount .. "x " .. label .. " for $" .. totalPrice)

        -- Force immediate data sync for custom HUDs/client UIs
        Player.Functions.UpdatePlayerData()
    else
        TriggerClientEvent('QBCore:Notify', src, "Failed to sell " .. label .. "! Please try again.", 'error')
    end
end)

-- Callback to check if player has cigars available
QBCore.Functions.CreateCallback('hd_hauntsmarket:server:HasCigars', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    local hasCigars = false

    if Player then
        for itemName, _ in pairs(Config.CigarProducts) do
            local item = Player.Functions.GetItemByName(itemName)
            if item and item.amount > 0 then
                hasCigars = true
                break
            end
        end
    end

    cb(hasCigars)
end)
