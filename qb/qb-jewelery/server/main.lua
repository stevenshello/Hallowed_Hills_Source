local QBCore = exports['qb-core']:GetCoreObject()
local timeOut = false
local safeLooted = false
local activeSafeDrillers = {}

local cachedPoliceAmount = {}
local flags = {}

local function resolveCartelItemValue(itemName)
    local normalized = tostring(itemName or '')
    if normalized == '' then
        return 0
    end

    local configValue = Config.CartelPayoutItemValues and Config.CartelPayoutItemValues[normalized]
    local mapped = tonumber(configValue)
    if mapped and mapped > 0 then
        return math.floor(mapped + 0.5)
    end

    local itemDef = QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[normalized] or nil
    local fallback = tonumber(itemDef and (itemDef.worth or itemDef.price or itemDef.sellPrice))
    if fallback and fallback > 0 then
        return math.floor(fallback + 0.5)
    end

    return 0
end

local function reportJewelleryLootToCartel(lootEntries, robberyLabel, options)
    if GetResourceState('HH_gangs_cartel') ~= 'started' then
        return
    end

    local hookOk, payoutOk, payoutInfo = pcall(function()
        return exports['HH_gangs_cartel']:RegisterMajorRobberyLootPayout(
            lootEntries,
            tostring(robberyLabel or 'Vangelico Jewelry'),
            options or {}
        )
    end)

    if not hookOk then
        print(('[qb-jewelery] Cartel payout hook failed (runtime error): %s'):format(tostring(payoutOk)))
    elseif payoutOk ~= true then
        local reason = type(payoutInfo) == 'table' and json.encode(payoutInfo) or tostring(payoutInfo)
        print(('[qb-jewelery] Cartel payout skipped: %s'):format(reason))
    end
end

-- Callback

QBCore.Functions.CreateCallback('qb-jewellery:server:getCops', function(source, cb)
    local amount = 0
    for _, v in pairs(QBCore.Functions.GetQBPlayers()) do
        if (v.PlayerData.job.name == 'police' or v.PlayerData.job.type == 'leo') and v.PlayerData.job.onduty then
            amount = amount + 1
        end
    end
    cachedPoliceAmount[source] = amount
    cb(amount)
end)

QBCore.Functions.CreateCallback('qb-jewellery:server:getVitrineState', function(_, cb)
    cb(Config.Locations)
end)

-- Functions

local function exploitBan(id, reason)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        {
            GetPlayerName(id),
            QBCore.Functions.GetIdentifier(id, 'license'),
            QBCore.Functions.GetIdentifier(id, 'discord'),
            QBCore.Functions.GetIdentifier(id, 'ip'),
            reason,
            2147483647,
            'qb-jewelery'
        })
    TriggerEvent('qb-log:server:CreateLog', 'jewelery', 'Player Banned', 'red',
        string.format('%s was banned by %s for %s', GetPlayerName(id), 'qb-jewelery', reason), true)
    DropPlayer(id, 'You were permanently banned by the server for: Exploiting')
end

local function getRewardBasedOnProbability(table)
    local random, probability = math.random(), 0

    for k, v in pairs(table) do
        probability = probability + v.probability
        if random <= probability then
            return k
        end
    end

    return math.random(#table)
end

local function allVitrinesOpened()
    for _, vitrine in pairs(Config.Locations) do
        if not vitrine.isOpened then
            return false
        end
    end
    return true
end

local function getActiveCops()
    local amount = 0
    for _, v in pairs(QBCore.Functions.GetQBPlayers()) do
        if (v.PlayerData.job.name == 'police' or v.PlayerData.job.type == 'leo') and v.PlayerData.job.onduty then
            amount = amount + 1
        end
    end
    return amount
end

-- Events

RegisterNetEvent('qb-jewellery:server:setVitrineState', function(stateType, state, k)
    if stateType == 'isBusy' and type(state) == 'boolean' and Config.Locations[k] then
        Config.Locations[k][stateType] = state
        TriggerClientEvent('qb-jewellery:client:setVitrineState', -1, stateType, state, k)
    end
end)

RegisterNetEvent('qb-jewellery:server:vitrineReward', function(vitrineIndex)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local cheating = false
    if Config.Locations[vitrineIndex] == nil or Config.Locations[vitrineIndex].isOpened ~= false then
        exploitBan(src, 'Trying to trigger an exploitable event \"qb-jewellery:server:vitrineReward\"')
        return
    end
    if cachedPoliceAmount[source] == nil then
        DropPlayer(src, 'Exploiting')
        return
    end
    local plrPed = GetPlayerPed(src)
    local plrCoords = GetEntityCoords(plrPed)
    local vitrineCoords = Config.Locations[vitrineIndex].coords
    if cachedPoliceAmount[source] >= Config.RequiredCops then
        if plrPed then
            local dist = #(plrCoords - vitrineCoords)
            if dist <= 25.0 then
                Config.Locations[vitrineIndex]['isOpened'] = true
                Config.Locations[vitrineIndex]['isBusy'] = false
                TriggerClientEvent('qb-jewellery:client:setVitrineState', -1, 'isOpened', true, vitrineIndex)
                TriggerClientEvent('qb-jewellery:client:setVitrineState', -1, 'isBusy', false, vitrineIndex)
                local item = getRewardBasedOnProbability(Config.VitrineRewards)
                local itemName = Config.VitrineRewards[item]['item']
                local amount = math.random(Config.VitrineRewards[item]['amount']['min'], Config.VitrineRewards[item]['amount']['max'])
                if exports['qb-inventory']:AddItem(src, itemName, amount, false, false, 'qb-jewellery:server:vitrineReward') then
                    local unitValue = resolveCartelItemValue(itemName)
                    if unitValue > 0 then
                        reportJewelleryLootToCartel({
                            {
                                item = itemName,
                                amount = amount,
                                unitValue = unitValue,
                                totalValue = unitValue * amount
                            }
                        }, 'Vangelico Jewelry', {
                            grossAmount = unitValue * amount
                        })
                    else
                        print(('[qb-jewelery] No cartel value configured for item: %s'):format(tostring(itemName)))
                    end

                    TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[itemName], 'add')
                else
                    TriggerClientEvent('QBCore:Notify', src, Lang:t('error.to_much'), 'error')
                end
            else
                cheating = true
            end
        end
    else
        cheating = true
    end
    if cheating then
        local license = Player.PlayerData.license
        if flags[license] then
            flags[license] = flags[license] + 1
        else
            flags[license] = 1
        end
        if flags[license] >= 3 then
            exploitBan('Getting flagged many times from exploiting the \"qb-jewellery:server:vitrineReward\" event')
        else
            DropPlayer(src, 'Exploiting')
        end
    end
end)

QBCore.Functions.CreateCallback('qb-jewellery:server:startSafeDrill', function(source, cb)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        cb(false, 'Player not found.')
        return
    end

    if safeLooted then
        cb(false, 'The safe has already been emptied.')
        return
    end

    local cops = getActiveCops()
    cachedPoliceAmount[src] = cops
    if cops < Config.RequiredCops then
        cb(false, ('Not enough police. Required: %s'):format(Config.RequiredCops))
        return
    end

    if not allVitrinesOpened() then
        cb(false, 'You must clear all display cases before drilling the safe.')
        return
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local safeCoords = Config.Safe and Config.Safe.coords or vector3(0.0, 0.0, 0.0)
    if #(coords - safeCoords) > 3.0 then
        cb(false, 'You must be at the safe to place the drill.')
        return
    end

    local drillItem = (Config.Safe and Config.Safe.drillItem) or 'drill'
    local drill = Player.Functions.GetItemByName(drillItem)
    if not drill or (drill.amount or 0) < 1 then
        cb(false, ('You need a %s to drill this safe.'):format(drillItem))
        return
    end

    activeSafeDrillers[src] = GetGameTimer()
    cb(true)
end)

RegisterNetEvent('qb-jewellery:server:cancelSafeDrill', function()
    activeSafeDrillers[source] = nil
end)

RegisterNetEvent('qb-jewellery:server:claimSafeReward', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if safeLooted then
        TriggerClientEvent('QBCore:Notify', src, 'The safe has already been emptied.', 'error')
        return
    end

    if cachedPoliceAmount[source] == nil or cachedPoliceAmount[source] < Config.RequiredCops then
        DropPlayer(src, 'Exploiting')
        return
    end

    local startedAt = activeSafeDrillers[src]
    local requiredTime = (Config.Safe and Config.Safe.drillTimeMs) or 300000
    if not startedAt then
        DropPlayer(src, 'Exploiting')
        return
    end

    local elapsed = GetGameTimer() - startedAt
    if elapsed + 2000 < requiredTime then
        DropPlayer(src, 'Exploiting')
        return
    end

    if not allVitrinesOpened() then
        TriggerClientEvent('QBCore:Notify', src, 'You must clear all display cases before opening the safe.', 'error')
        return
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local safeCoords = Config.Safe and Config.Safe.coords or vector3(0.0, 0.0, 0.0)
    local distance = #(coords - safeCoords)
    if distance > 3.0 then
        DropPlayer(src, 'Exploiting')
        return
    end

    local minReward = Config.Safe.reward.min or 100000
    local maxReward = Config.Safe.reward.max or 250000
    local payout = math.random(minReward, maxReward)

    local payoutInfo = { worth = payout, cash = payout }
    if not exports['qb-inventory']:AddItem(src, 'markedbills', 1, false, payoutInfo, 'qb-jewellery:server:claimSafeReward') then
        TriggerClientEvent('QBCore:Notify', src, 'Not enough inventory space for marked bills.', 'error')
        return
    end

    local payoutValue = tonumber(payoutInfo.cash) or tonumber(payoutInfo.worth) or payout
    reportJewelleryLootToCartel({
        {
            item = 'markedbills',
            amount = 1,
            unitValue = payoutValue,
            totalValue = payoutValue
        }
    }, 'Vangelico Jewelry', {
        grossAmount = payoutValue
    })

    activeSafeDrillers[src] = nil
    safeLooted = true
    TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items['markedbills'], 'add')
    TriggerClientEvent('QBCore:Notify', src, ('Safe cracked! You secured marked bills worth $%s.'):format(payout), 'success')
    TriggerClientEvent('qb-jewellery:client:setSafeLootedState', -1, true)
end)

RegisterNetEvent('qb-jewellery:server:setTimeout', function()
    if not timeOut then
        timeOut = true
        safeLooted = false
        activeSafeDrillers = {}
        TriggerClientEvent('qb-jewellery:client:setSafeLootedState', -1, false)
        TriggerEvent('qb-scoreboard:server:SetActivityBusy', 'jewellery', true)
        Citizen.CreateThread(function()
            Citizen.Wait(Config.Timeout)

            for k, _ in pairs(Config.Locations) do
                Config.Locations[k]['isOpened'] = false
                TriggerClientEvent('qb-jewellery:client:setVitrineState', -1, 'isOpened', false, k)
                TriggerClientEvent('qb-jewellery:client:setAlertState', -1, false)
                TriggerEvent('qb-scoreboard:server:SetActivityBusy', 'jewellery', false)
            end
            safeLooted = false
            activeSafeDrillers = {}
            TriggerClientEvent('qb-jewellery:client:setSafeLootedState', -1, false)
            timeOut = false
        end)
    end
end)

AddEventHandler('playerDropped', function()
    activeSafeDrillers[source] = nil
end)
