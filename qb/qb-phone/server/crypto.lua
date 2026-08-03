--[[
Premium QB-Phone by FiveM QBCore
For premium server buy visit here:
🌍 Website: https://fivem-qbcore.com
💬 Discord: https://discord.gg/qbcoreframework
]]

local QBCore = exports['qb-core']:GetCoreObject()

local function EnsureCryptoWallet(Player)
    if not Player then return nil end
    local metadata = Player.PlayerData.metadata or {}
    local crypto = metadata.crypto
    local changed = false

    if type(crypto) ~= "table" then
        crypto = {}
        changed = true
    end

    for _, coin in ipairs(Config.CryptoCoins or {}) do
        if type(coin) == "table" and type(coin.metadata) == "string" and coin.metadata ~= "" then
            local current = tonumber(crypto[coin.metadata]) or 0
            if crypto[coin.metadata] ~= current then
                crypto[coin.metadata] = current
                changed = true
            end
        end
    end

    if metadata.crypto ~= crypto then
        metadata.crypto = crypto
        changed = true
    end

    if changed then
        Player.Functions.SetMetaData("crypto", crypto)
    end

    return crypto
end


-- exports['qb-phone']:RemoveCrypto(Player, type, amount)
local function RemoveCrypto(src, type, amount)
    if not src then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not type or not amount then return end

    local Crypto = EnsureCryptoWallet(Player)
    if not Crypto then return end
    amount = tonumber(amount)
    if amount < 1 then return false end

    local balance = tonumber(Crypto[type]) or 0
    if (balance - amount) >= 0 then
        Crypto[type] = balance - amount
        Player.Functions.SetMetaData("crypto", Crypto)
        TriggerClientEvent('qb-phone:client:UpdateCrypto', src)
        return true
    else
        return false
    end
end exports("RemoveCrypto", RemoveCrypto)


-- exports['qb-phone']:hasEnough(Player, type, amount)
local function hasEnough(src, type, amount)
    if not src then return end
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player or not type or not amount then return end

    local Crypto = EnsureCryptoWallet(Player)

    if not Crypto then return end
    if (tonumber(Crypto[type]) or 0) - tonumber(amount) >= 0 then
        return true
    else
        return false
    end
end exports("hasEnough", hasEnough)


-- exports['qb-phone']:AddCrypto(Player, type, amount)
local function AddCrypto(src, type, amount)
    if not src then return end
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player or not type or not amount then return false end

    local Crypto = EnsureCryptoWallet(Player)

    if not Crypto then return false end
    Crypto[type] = (tonumber(Crypto[type]) or 0) + tonumber(amount)
    Player.Functions.SetMetaData("crypto", Crypto)
    TriggerClientEvent('qb-phone:client:UpdateCrypto', src)

    return true
end exports("AddCrypto", AddCrypto)

local function GetConfig(metadata)
    for k, v in ipairs(Config.CryptoCoins or {}) do
        if v.metadata == metadata then
            return k
        end
    end
end

RegisterNetEvent('qb-phone:server:PurchaseCrypto', function(type, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local Crypto = EnsureCryptoWallet(Player)
    if not type or Crypto[type] == nil then return end -- if the crypto dosnt exist

    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then return end

    local coinIndex = GetConfig(type)
    if not coinIndex then return end
    local v = Config.CryptoCoins[coinIndex]
    if not v or not v.value then return end

    local cashAmount = amount * tonumber(v.value)

    if not v.purchase then return end -- Only modders should be only to do this so no need to send a message to client

    local txt = "Purchased " .. amount .. "x " .. v.abbrev

    if Player.PlayerData.money.bank >= cashAmount then
        Player.Functions.RemoveMoney('bank', cashAmount, txt)
        TriggerClientEvent('qb-phone:client:CustomNotification', src,
            "WALLET",
            "You Purchased "..amount.." "..type.."!",
            "fas fa-chart-line",
            "#D3B300",
            7500
        )

        if Config.RenewedBanking then
            local cid = Player.PlayerData.citizenid
            local name = ("%s %s"):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname)
            exports['Renewed-Banking']:handleTransaction(cid, "Crypto Purchase", cashAmount, txt, "Los Santos Crypto", name, "withdraw")
        end

        AddCrypto(src, type, amount)
    else
        TriggerClientEvent('qb-phone:client:CustomNotification', src,
            "WALLET",
            "Not Enough Money",
            "fas fa-chart-line",
            "#D3B300",
            7500
        )
    end
end)

RegisterNetEvent('qb-phone:server:SellCrypto', function(type, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local Crypto = EnsureCryptoWallet(Player)
    if not type or Crypto[type] == nil then return end -- if the crypto dosnt exist

    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then return end

    local coinIndex = GetConfig(type)
    if not coinIndex then return end
    local v = Config.CryptoCoins[coinIndex]
    if not v or not v.value then return end

    local cryptoAmount = amount * tonumber(v.value)

    if not v.sell then return end -- Only modders should be only to do this so no need to send a message to client
    
    local txt = "Sold " .. amount .. "x " .. v.abbrev
    
    if not RemoveCrypto(src, type, amount) then return end

        Player.Functions.AddMoney('bank', cryptoAmount, txt)
        TriggerClientEvent('qb-phone:client:CustomNotification', src,
            "WALLET",
            "You Sold "..amount.." "..type.."!",
            "fas fa-chart-line",
            "#D3B300",
            7500
        )

        if Config.RenewedBanking then
            local cid = Player.PlayerData.citizenid
            local name = ("%s %s"):format(Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname)
            exports['Renewed-Banking']:handleTransaction(cid, "Sold Crypto", cryptoAmount, txt, "Los Santos Crypto", name, "deposit")
        end
end)

RegisterNetEvent('qb-phone:server:ExchangeCrypto', function(type, amount, stateid)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local Crypto = EnsureCryptoWallet(Player)
    if not type or Crypto[type] == nil then return end -- if the crypto dosnt exist

    amount = math.floor(tonumber(amount) or 0)
    if amount < 1 then return end

    local Receiver = QBCore.Functions.GetPlayer(tonumber(stateid))
    if not Receiver then return TriggerClientEvent("QBCore:Notify", src, 'This state id does not exists!', "error") end

    if Player.PlayerData.citizenid ~= Receiver.PlayerData.citizenid then
        if RemoveCrypto(src, type, amount) then
            TriggerClientEvent('qb-phone:client:CustomNotification', src,
                "WALLET",
                "You sent "..amount.." "..type.."!",
                "fas fa-chart-line",
                "#D3B300",
                7500
            )

            AddCrypto(Receiver.PlayerData.source, type, amount)
            TriggerClientEvent('qb-phone:client:CustomNotification', Receiver.PlayerData.source,
                "WALLET",
                "You received "..amount.." "..type.."!",
                "fas fa-chart-line",
                "#D3B300",
                7500
            )
        else
            TriggerClientEvent('qb-phone:client:CustomNotification', src,
                "WALLET",
                "Cannot transfer crypto!",
                "fas fa-chart-line",
                "#D3B300",
                7500
            )

        end
    else
        TriggerClientEvent('qb-phone:client:CustomNotification', src,
            "WALLET",
            "Cannot send crypto to yourself!",
            "fas fa-chart-line",
            "#D3B300",
            7500
        )
    end
end)
