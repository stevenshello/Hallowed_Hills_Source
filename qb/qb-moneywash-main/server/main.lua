local QBCore = exports['qb-core']:GetCoreObject()

local function getCurrentLocation(playerCoords)
    for _, loc in ipairs(Config.Locations) do
        local dist = #(playerCoords - vector3(loc.x, loc.y, loc.z))
        if dist < 5.0 then
            return loc
        end
    end
    return nil
end

local function getMarkedBills(Player)
    local items = Player.PlayerData.items or {}
    local bills = {}

    for _, item in pairs(items) do
        if item and item.name == 'markedbills' then
            local worth = tonumber(item.info and item.info.worth) or 0
            if worth > 0 and (item.amount or 0) > 0 then
                bills[#bills + 1] = item
            end
        end
    end

    table.sort(bills, function(a, b)
        return (tonumber(a.info.worth) or 0) < (tonumber(b.info.worth) or 0)
    end)

    return bills
end

local function removeMarkedBillsByTargetWorth(src, targetWorth)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return 0 end

    local removedWorth = 0
    local bills = getMarkedBills(Player)

    for _, bill in ipairs(bills) do
        if removedWorth >= targetWorth then break end

        local worth = tonumber(bill.info and bill.info.worth) or 0
        local count = tonumber(bill.amount) or 1
        local slot = bill.slot

        if worth > 0 and slot then
            for _ = 1, count do
                if removedWorth >= targetWorth then break end
                local removed = exports['qb-inventory']:RemoveItem(src, 'markedbills', 1, slot, 'kezi:moneywash')
                if not removed then break end
                removedWorth = removedWorth + worth
                TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items['markedbills'], 'remove')
            end
        end
    end

    return removedWorth
end

RegisterNetEvent('kezi:moneywash', function(amount, _, washType)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local washAmount = math.floor(tonumber(amount) or 0)
    if washAmount <= 0 then return end

    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local currentLocation = getCurrentLocation(playerCoords)
    if not currentLocation then
        print("Location not found")
        return
    end

    local tax = tonumber(currentLocation.tax) or 0
    local cleanedFromBlack = 0
    local cleanedFromMarked = 0
    local requestedType = washType or 'auto'

    if requestedType == 'black_money' or requestedType == 'auto' then
        if Player.Functions.RemoveItem('black_money', washAmount) then
            cleanedFromBlack = washAmount
            TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items['black_money'], 'remove')
        elseif requestedType == 'black_money' then
            TriggerClientEvent('QBCore:Notify', src, 'Not enough black money.', 'error')
            return
        end
    end

    if cleanedFromBlack == 0 and (requestedType == 'markedbills' or requestedType == 'auto') then
        cleanedFromMarked = removeMarkedBillsByTargetWorth(src, washAmount)
        if cleanedFromMarked == 0 then
            TriggerClientEvent('QBCore:Notify', src, 'Not enough marked money.', 'error')
            return
        end
    end

    local grossAmount = cleanedFromBlack + cleanedFromMarked
    local taxAmount = math.floor((grossAmount * tax) / 100)
    local netAmount = math.max(grossAmount - taxAmount, 0)
    Player.Functions.AddMoney('cash', netAmount)

    local sourceLabel = cleanedFromMarked > 0 and 'marked money' or 'black money'
    TriggerClientEvent('QBCore:Notify', src, ('Washed $%d from %s. You received $%d cash.'):format(grossAmount, sourceLabel, netAmount), 'success')
end)

function startup()
    print("[ScrachStack] QB-Moneywash has started. | Version 6.3")
end
function zapsupdatee()
local githubRawUrl = "https://raw.githubusercontent.com/ScrachStack/base/main/api.json"
local resourceName = "moneywash" 

PerformHttpRequest(githubRawUrl, function(statusCode, responseText, headers)
    if statusCode == 200 then
        local responseData = json.decode(responseText)

        if responseData[resourceName] then
            local remoteVersion = responseData[resourceName].version
            local description = responseData[resourceName].description
            local changelog = responseData[resourceName].changelog

            local manifestVersion = GetResourceMetadata(GetCurrentResourceName(), "version", 0)

            print("Resource: " .. resourceName)
            print("Manifest Version: " .. manifestVersion)
            print("Remote Version: " .. remoteVersion)
            print("Description: " .. description)

            if manifestVersion ~= remoteVersion then
                print("Status: Out of Date (New Version: " .. remoteVersion .. ")")
                print("Changelog:")
                for _, change in ipairs(changelog) do
                    print("- " .. change)
                end
                print("Link to Updates: https://discord.gg/Qpr8EzFJhf")
            else
                print("Status: Up to Date")
            end
        else
            print("Resource name not found in the response.")
        end
    else
        print("HTTP request failed with status code: " .. statusCode)
    end
end, "GET", nil, json.encode({}), {})
end

AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then
        startup()
        zapsupdatee()
    end
end)

