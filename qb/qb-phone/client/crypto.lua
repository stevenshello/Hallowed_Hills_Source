--[[
Premium QB-Phone by FiveM QBCore
For premium server buy visit here:
🌍 Website: https://fivem-qbcore.com
💬 Discord: https://discord.gg/qbcoreframework
]]

-- NUI Callback

local function BuildSafeCryptoList()
    local safe = {}
    for _, coin in ipairs(Config.CryptoCoins or {}) do
        if type(coin) == "table" and type(coin.metadata) == "string" and coin.metadata ~= "" then
            safe[#safe + 1] = {
                label = tostring(coin.label or coin.metadata),
                abbrev = tostring(coin.abbrev or coin.metadata),
                icon = tostring(coin.icon or "fas fa-coins"),
                metadata = tostring(coin.metadata),
                value = tonumber(coin.value) or 0,
                purchase = coin.purchase == true,
                sell = coin.sell == true,
            }
        end
    end
    return safe
end

RegisterNUICallback('GetCryptosFromDegens', function(_, cb)
    cb({
        coins_json = json.encode(BuildSafeCryptoList())
    })
end)


RegisterNUICallback('BuyCrypto', function(data, cb)
    TriggerServerEvent('qb-phone:server:PurchaseCrypto', data.metadata, data.amount)

    cb("ok")
end)

RegisterNUICallback('SellCrypto', function(data, cb)
    TriggerServerEvent('qb-phone:server:SellCrypto', data.metadata, data.amount)
    cb("ok")
end)

RegisterNUICallback('ExchangeCrypto', function(data, cb)
    TriggerServerEvent('qb-phone:server:ExchangeCrypto', data.metadata, data.amount, data.stateid)

    cb("ok")
end)

RegisterNetEvent('qb-phone:client:UpdateCrypto', function()
    SendNUIMessage({
        action = "UpdateCrypto",
        PlayerData = PlayerData,
    })
end)
