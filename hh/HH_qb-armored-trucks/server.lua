QBCore = exports['qb-core']:GetCoreObject()

local activeTrucks = {}
local globalCooldown = 0

QBCore.Functions.CreateCallback('qb-armored-trucks:server:HasLockpick', function(source, cb, itemName)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb(false)
        return
    end

    local lookupItem = tostring(itemName or Config.LockpickItem or 'lockpick')
    cb(Player.Functions.GetItemByName(lookupItem) ~= nil)
end)

-- Function to check police count
function GetOnlinePoliceCount()
    local count = 0
    local players = QBCore.Functions.GetPlayers()
    for i = 1, #players do
        local player = QBCore.Functions.GetPlayer(players[i])
        if player and player.PlayerData.job.name == 'police' and player.PlayerData.job.onduty then
            count = count + 1
        end
    end
    return count
end

-- Function to get random truck spawn
function GetRandomTruckSpawn()
    return Config.TruckSpawns[math.random(#Config.TruckSpawns)]
end

function GetRandomBreachLocation()
    if not Config.BreachLocations or #Config.BreachLocations == 0 then
        return nil
    end
    return Config.BreachLocations[math.random(#Config.BreachLocations)]
end

local function ResolveSpawnBreachLocation(spawnData)
    if not spawnData then return nil end
    if spawnData.breach and spawnData.breach.x and spawnData.breach.y and spawnData.breach.z then
        return vector3(spawnData.breach.x, spawnData.breach.y, spawnData.breach.z)
    end
    if spawnData.breachLocation and spawnData.breachLocation.x and spawnData.breachLocation.y and spawnData.breachLocation.z then
        return vector3(spawnData.breachLocation.x, spawnData.breachLocation.y, spawnData.breachLocation.z)
    end
    return nil
end

-- Function to spawn armored truck
function SpawnArmoredTruck(bankType)
    -- Check global cooldown
    if (os.time() * 1000 - globalCooldown) < Config.GlobalCooldown then
        return false
    end

    -- Check if there's already an active truck
    if #activeTrucks >= Config.MaxActiveTrucks then
        print('^2[ARMOREDRUCKS]^7 Maximum trucks already active')
        return false
    end

    -- Check police count
    if Config.PoliceAlert and GetOnlinePoliceCount() < Config.MinPoliceRequired then
        print('^2[ARMOREDRUCKS]^7 Not enough police online')
        return false
    end

    -- Random parked truck spawn anywhere from configured map points
    local spawnData = GetRandomTruckSpawn()
    if not spawnData then
        print('^2[ARMOREDRUCKS]^7 No truck spawn points configured')
        return false
    end

    local breachLocation = ResolveSpawnBreachLocation(spawnData) or GetRandomBreachLocation()
    if not breachLocation then
        print('^2[ARMOREDRUCKS]^7 No breach locations configured')
        return false
    end

    local truckData = {
        id = math.random(999999),
        bank = bankType,
        position = spawnData.pos,
        breachLocation = breachLocation,
        spawned = os.time(),
        exploded = false,
        c4Planted = false,
        looted = false,
        guards = {},
        moneyBags = {}
    }

    -- Generate money bags
    local numBags = math.random(Config.MoneyBags.min, Config.MoneyBags.max)
    local bagAmount = math.max(1, math.floor(tonumber(Config.MoneyBags.amountEach) or 10000))
    for i = 1, numBags do
        local bagData = {
            id = math.random(999999),
            amount = bagAmount,
            position = Config.LootOffsets[i] or Config.LootOffsets[#Config.LootOffsets],
            collected = false
        }
        table.insert(truckData.moneyBags, bagData)
    end

    -- Spawn guards
    if Config.GuardsEnabled then
        for i = 1, Config.GuardCount do
            local guard = {
                id = math.random(999999),
                model = Config.GuardModels[math.random(#Config.GuardModels)],
                weapon = Config.GuardWeapons[math.random(#Config.GuardWeapons)]
            }
            table.insert(truckData.guards, guard)
        end
    end

    -- Add to active trucks
    table.insert(activeTrucks, truckData)
    globalCooldown = os.time() * 1000

    -- Notify all players
    TriggerClientEvent('qb-armored-trucks:client:SpawnTruck', -1, truckData)

    -- Alert police
    if Config.PoliceAlert then
        for _, playerId in ipairs(QBCore.Functions.GetPlayers()) do
            local player = QBCore.Functions.GetPlayer(playerId)
            if player and player.PlayerData.job.name == 'police' and player.PlayerData.job.onduty then
                TriggerClientEvent('QBCore:Notify', playerId, Config.PoliceAlertMessage .. ' ' .. Config.Banks[bankType].name, 'error')
            end
        end
    end

    -- Notify civilians
    local truckMessage = Config.TruckSpotted
    TriggerClientEvent('QBCore:Notify', -1, truckMessage, 'warning')

    print('^2[ARMOREDRUCKS]^7 Armored truck spawned for bank: ' .. bankType)

    -- Auto-despawn
    SetTimeout(Config.TruckLifetime, function()
        for i, truck in ipairs(activeTrucks) do
            if truck.id == truckData.id then
                table.remove(activeTrucks, i)
                TriggerClientEvent('qb-armored-trucks:client:RemoveTruck', -1, truckData.id)
                print('^2[ARMOREDRUCKS]^7 Truck ' .. truckData.id .. ' auto-despawned')
                break
            end
        end
    end)

    return truckData
end

local function ResolveBankType(bankNameOrType)
    if not bankNameOrType then return nil end

    local key = string.lower(tostring(bankNameOrType))
    local bankMap = {
        ['pacific'] = 'pacific',
        ['pacific standard bank'] = 'pacific',
        ['paleto'] = 'paleto',
        ['paleto bank'] = 'paleto',
        ['blaine'] = 'blaine',
        ['blaine county savings'] = 'blaine',
        ['fleeca'] = 'fleeca',
        ['fleeca bank'] = 'fleeca',
    }

    return bankMap[key]
end

local function TriggerTruckFromBankStart(bankNameOrType, src)
    local bankType = ResolveBankType(bankNameOrType)
    if not bankType or not Config.Banks[bankType] then return false end

    local nowMs = os.time() * 1000
    if (nowMs - (Config.Banks[bankType].lastRobbery or 0)) < Config.GlobalCooldown then
        return false
    end

    local Player = src and QBCore.Functions.GetPlayer(src) or nil
    if Player then
        local playerName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname
        local playerCoords = GetEntityCoords(GetPlayerPed(src))
        TriggerEvent("crime:server:registerCrime", "robbery", playerCoords, "Explosives", playerName)
    end

    local truckData = SpawnArmoredTruck(bankType)
    if not truckData then return false end

    Config.Banks[bankType].lastRobbery = nowMs
    return true
end

-- Function to handle C4 detonation
QBCore.Functions.CreateCallback('qb-armored-trucks:server:DetonateC4', function(source, cb, truckId, truckCoords)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player then
        cb(false)
        return
    end

    -- Check if player has C4
    if not Player.Functions.GetItemByName(Config.C4Item) then
        TriggerClientEvent('QBCore:Notify', src, Config.RequireC4, 'error')
        cb(false)
        return
    end

    -- Find truck
    local truckData = nil
    for _, truck in ipairs(activeTrucks) do
        if truck.id == truckId then
            truckData = truck
            break
        end
    end

    if not truckData then
        TriggerClientEvent('QBCore:Notify', src, 'Truck not found!', 'error')
        cb(false)
        return
    end

    if truckData.exploded then
        TriggerClientEvent('QBCore:Notify', src, 'This truck has already been breached!', 'error')
        cb(false)
        return
    end

    if truckData.c4Planted then
        TriggerClientEvent('QBCore:Notify', src, 'C4 is already planted on this truck!', 'error')
        cb(false)
        return
    end

    local breach = truckData.breachLocation
    local maxDist = tonumber(Config.BreachDistance) or 20.0
    if breach and truckCoords and truckCoords.x and truckCoords.y and truckCoords.z then
        local currentTruckPos = vector3(tonumber(truckCoords.x) or 0.0, tonumber(truckCoords.y) or 0.0, tonumber(truckCoords.z) or 0.0)
        local breachPos = vector3(breach.x, breach.y, breach.z)
        if #(currentTruckPos - breachPos) > maxDist then
            TriggerClientEvent('QBCore:Notify', src, 'Drive the truck to the detonation point first.', 'error')
            cb(false)
            return
        end
    end

    -- Remove C4 from inventory
    Player.Functions.RemoveItem(Config.C4Item, 1)
    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[Config.C4Item], 'remove')

    truckData.c4Planted = true
    local detonateMs = math.max(1000, tonumber(Config.C4DetonateTime) or 120000)
    TriggerClientEvent('qb-armored-trucks:client:C4Planted', -1, truckId, detonateMs, src)

    -- Detonate after configured countdown, then spawn loot.
    SetTimeout(detonateMs, function()
        local liveTruck = nil
        for _, truck in ipairs(activeTrucks) do
            if truck.id == truckId then
                liveTruck = truck
                break
            end
        end

        if not liveTruck or liveTruck.exploded ~= false then
            return
        end

        liveTruck.exploded = true
        TriggerClientEvent('qb-armored-trucks:client:ExplodeTruck', -1, liveTruck)

        SetTimeout(3000, function()
            TriggerClientEvent('qb-armored-trucks:client:SpawnLootBags', -1, liveTruck)
        end)
    end)

    cb(true, detonateMs)
end)

-- Function to handle money bag collection
QBCore.Functions.CreateCallback('qb-armored-trucks:server:CollectMoneyBag', function(source, cb, truckId, bagId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player then
        cb(false)
        return
    end

    -- Find truck and bag
    local truckData = nil
    local bagData = nil
    for _, truck in ipairs(activeTrucks) do
        if truck.id == truckId then
            truckData = truck
            for _, bag in ipairs(truck.moneyBags) do
                if bag.id == bagId then
                    bagData = bag
                    break
                end
            end
            break
        end
    end

    if not truckData or not bagData or bagData.collected then
        cb(false)
        return
    end

    -- Give inventory money bag item (marked bills with worth metadata)
    local amount = math.floor((tonumber(bagData.amount) or 0) * (tonumber(Config.EconomyMultiplier) or 1.0))
    local moneyBagInfo = { worth = amount }
    local added = exports['qb-inventory']:AddItem(src, 'markedbills', 1, false, moneyBagInfo, 'qb-armored-trucks:server:CollectMoneyBag')
    if not added then
        TriggerClientEvent('QBCore:Notify', src, 'Inventory full. Make room before collecting the money bag.', 'error')
        cb(false)
        return
    end
    TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items['markedbills'], 'add')

    -- Mark bag as collected only after item is safely added
    bagData.collected = true

    -- Check for special loot
    if math.random(100) <= 10 then -- 10% chance for special item
        for _, special in ipairs(Config.SpecialLoot) do
            if math.random(100) <= special.chance then
                Player.Functions.AddItem(special.item, special.amount)
                TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[special.item], 'add')
                break
            end
        end
    end

    -- Notify player
    TriggerClientEvent('QBCore:Notify', src, ('You collected a money bag worth $%d. Sell it at the pawn shop.'):format(amount), 'success')

    TriggerEvent('blackmarket:server:RewardActivity', src, 'bank_truck', { key = tostring(truckId) })

    -- Check if all bags collected
    local allCollected = true
    for _, bag in ipairs(truckData.moneyBags) do
        if not bag.collected then
            allCollected = false
            break
        end
    end

    if allCollected then
        -- Remove truck after all loot collected
        SetTimeout(10000, function() -- 10 second delay
            for i, truck in ipairs(activeTrucks) do
                if truck.id == truckId then
                    table.remove(activeTrucks, i)
                    TriggerClientEvent('qb-armored-trucks:client:RemoveTruck', -1, truckId)
                    print('^2[ARMOREDRUCKS]^7 Truck ' .. truckId .. ' removed after loot collection')
                    break
                end
            end
        end)
    end

    cb(true)
end)

-- Event triggered when bank robbery succeeds
RegisterServerEvent('qb-bankrobbery:server:BankRobberySuccess')
AddEventHandler('qb-bankrobbery:server:BankRobberySuccess', function(bankName)
    TriggerTruckFromBankStart(bankName, source)
end)

AddEventHandler('hh-armored-trucks:server:SpawnForBank', function(bankNameOrType, srcOverride)
    local src = srcOverride or source
    TriggerTruckFromBankStart(bankNameOrType, src)
end)

-- Debug command
QBCore.Commands.Add('spawntruck', 'Spawn an armored truck for testing (Admin Only)', {}, false, function(source, args)
    local Player = QBCore.Functions.GetPlayer(source)
    if Player.PlayerData.job.name == 'admin' or Player.PlayerData.job.name == 'god' then
        SpawnArmoredTruck('pacific')
        TriggerClientEvent('QBCore:Notify', source, 'Armored truck spawned!', 'success')
    else
        TriggerClientEvent('QBCore:Notify', source, 'You do not have permission to use this command!', 'error')
    end
end, 'admin')

print('^2[ARMOREDRUCKS]^7 QB-Armored-Trucks server loaded successfully!')
