-- server/main.lua (QBCore-only) — FearX-NpcMedic
-- Handles payments, logging and debug messages

local QBCore = exports['qb-core']:GetCoreObject()

-- Always compute live EMS count from current player job state.
-- This avoids stale cache issues when multijob scripts switch jobs.
local function GetLiveActiveEMSCount()
    local count = 0
    local players = QBCore.Functions.GetPlayers() or {}

    for i = 1, #players do
        local src = players[i]
        local Player = QBCore.Functions.GetPlayer(src)
        if Player and Player.PlayerData and Player.PlayerData.job then
            local job = Player.PlayerData.job
            if job.name == 'ambulance' and job.onduty == true then
                count = count + 1
            end
        end
    end

    return count
end

-- ================= Money Check =================
local function CheckPlayerMoney(source)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return false end

    local cash = Player.PlayerData.money['cash'] or 0
    local bank = Player.PlayerData.money['bank'] or 0

    if Config.PaymentMethods.cash and cash >= Config.Cost then return true end
    if Config.PaymentMethods.bank and bank >= Config.Cost then return true end

    return false
end

-- ================= Payment Processing =================
local function ProcessPayment(source)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end

    if Config.PaymentMethods.cash and Player.PlayerData.money['cash'] >= Config.Cost then
        Player.Functions.RemoveMoney('cash', Config.Cost, 'NPC Medic Call')
        TriggerClientEvent('QBCore:Notify', source, string.format(Config.Messages.paidCash, Config.Cost), 'success')
    elseif Config.PaymentMethods.bank and Player.PlayerData.money['bank'] >= Config.Cost then
        Player.Functions.RemoveMoney('bank', Config.Cost, 'NPC Medic Call')
        TriggerClientEvent('QBCore:Notify', source, string.format(Config.Messages.paidBank, Config.Cost), 'success')
    end
end

-- ================= Callbacks =================
QBCore.Functions.CreateCallback('fearx-npcmedic:checkMoney', function(source, cb)
    cb(CheckPlayerMoney(source))
end)

-- Check if there are active EMS players
QBCore.Functions.CreateCallback('fearx-npcmedic:checkActiveEMS', function(source, cb)
    local activeCount = GetLiveActiveEMSCount()
    local hasActiveEMS = activeCount > 0

    cb(hasActiveEMS, activeCount)
end)

-- ================= Events =================
RegisterServerEvent('fearx-npcmedic:processPayment')
AddEventHandler('fearx-npcmedic:processPayment', function()
    ProcessPayment(source)
end)

RegisterServerEvent('fearx-npcmedic:logUsage')
AddEventHandler('fearx-npcmedic:logUsage', function()
    local playerName = GetPlayerName(source)
    local Player = QBCore.Functions.GetPlayer(source)
    local identifier = Player and Player.PlayerData.citizenid or source
    print(('[FearX-NpcMedic] Player %s (%s) triggered NPC medic service'):format(playerName, identifier))
end)

-- Auto-dispatch handler that checks for active EMS
RegisterServerEvent('fearx-npcmedic:server:autoDispatch')
AddEventHandler('fearx-npcmedic:server:autoDispatch', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then 
        print('[FearX-NpcMedic DEBUG] Player not found, returning')
        return 
    end
    
    print(('[FearX-NpcMedic DEBUG] Auto-dispatch triggered for player %s'):format(src))
    
    -- Live on-duty EMS check (robust with multijob switching)
    local activeCount = GetLiveActiveEMSCount()
    local hasActiveEMS = activeCount > 0
    print(('[FearX-NpcMedic DEBUG] Live EMS check -> hasActiveEMS=%s count=%s'):format(tostring(hasActiveEMS), tostring(activeCount)))
    
    if hasActiveEMS then
        print(('[FearX-NpcMedic] Auto-dispatch BLOCKED: %s active EMS players online'):format(activeCount))
        TriggerClientEvent('QBCore:Notify', src, 'EMS is already responding to your location.', 'info')
        -- DO NOT trigger autoDispatch client event - block it completely
        return
    else
        print('[FearX-NpcMedic] Auto-dispatch PROCEEDING: no active EMS players detected')
        TriggerClientEvent('fearx-npcmedic:client:autoDispatch', src)
    end
end)

-- ================= Debug Logging =================
RegisterServerEvent('fearx-npcmedic:debugLog')
AddEventHandler('fearx-npcmedic:debugLog', function(msg)
    if Config.Debug then
        print(('[FearX-NpcMedic DEBUG - SERVER] %s'):format(msg))
    end
end)

-- 🩹 Forward txAdmin heal event to client for cleanup
RegisterNetEvent('txAdmin:events:healedPlayer', function(eventData)
    if eventData and eventData.id then
        local target = tonumber(eventData.id)
        print(('[FearX-NpcMedic DEBUG - SERVER] Forwarding heal event to player %s'):format(target))
        TriggerClientEvent('fearx-npcmedic:clientHandleHeal', target)
    end
end)

