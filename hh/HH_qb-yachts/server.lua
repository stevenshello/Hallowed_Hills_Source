QBCore = exports['qb-core']:GetCoreObject()

local activeYacht = nil
local lastLocationIndex = nil
local spawnScheduled = false

local function Shuffle(list)
    for i = #list, 2, -1 do
        local j = math.random(i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

local function CopyCrateSpawns(location)
    local spawns = {}
    for i, spawn in ipairs(location.crateSpawns or {}) do
        spawns[i] = vector4(spawn.x, spawn.y, spawn.z, spawn.w or 0.0)
    end
    return spawns
end

local function GetNextLocationIndex()
    if #Config.YachtLocations == 0 then
        return nil
    end

    if #Config.YachtLocations == 1 then
        return 1
    end

    local candidates = {}
    for i = 1, #Config.YachtLocations do
        if i ~= lastLocationIndex then
            candidates[#candidates + 1] = i
        end
    end

    if #candidates == 0 then
        return math.random(#Config.YachtLocations)
    end

    return candidates[math.random(#candidates)]
end

local function GenerateCrateLoot()
    local rewards = {}
    local entries = {}
    for i = 1, #Config.IllegalLoot do
        entries[#entries + 1] = Config.IllegalLoot[i]
    end

    Shuffle(entries)

    local maxRolls = math.max(Config.LootRollsMin or 1, Config.LootRollsMax or 1)
    local rollTarget = math.random(Config.LootRollsMin or 1, maxRolls)

    for _, entry in ipairs(entries) do
        if #rewards >= rollTarget then
            break
        end

        if math.random(100) <= (entry.chance or 100) then
            rewards[#rewards + 1] = {
                item = entry.item,
                amount = math.random(entry.min or 1, entry.max or 1)
            }
        end
    end

    if #rewards == 0 then
        rewards[1] = {
            item = 'processed_cocaine',
            amount = 1
        }
    end

    return rewards
end

local function BuildCrates(location)
    local crateSpawns = Shuffle(CopyCrateSpawns(location))
    local crateCount = math.min(#crateSpawns, math.random(Config.MinCrates or 5, Config.MaxCrates or 7))
    local crates = {}

    for i = 1, crateCount do
        local coords = crateSpawns[i]
        crates[#crates + 1] = {
            id = i,
            model = Config.CrateModel,
            coords = {
                x = coords.x,
                y = coords.y,
                z = coords.z,
                w = coords.w or 0.0
            },
            looted = false,
            loot = GenerateCrateLoot()
        }
    end

    return crates
end

local function NotifyAll(message, notifyType)
    TriggerClientEvent('QBCore:Notify', -1, message, notifyType or 'primary')
end

local function ScheduleNextSpawn(delayMs)
    if spawnScheduled then
        return
    end

    spawnScheduled = true
    SetTimeout(delayMs, function()
        spawnScheduled = false
        if activeYacht then
            return
        end

        local locationIndex = GetNextLocationIndex()
        if not locationIndex then
            return
        end

        local location = Config.YachtLocations[locationIndex]
        local yachtData = {
            id = math.random(100000, 999999),
            locationIndex = locationIndex,
            location = {
                name = location.name,
                kind = location.kind,
                anchor = location.anchor,
                ipls = location.ipls
            },
            crates = BuildCrates(location),
            spawnedAt = os.time() * 1000
        }

        activeYacht = yachtData
        lastLocationIndex = locationIndex

        TriggerClientEvent('qb-yachts:client:SpawnYacht', -1, yachtData)
        print(('^2[YACHTS]^7 Salvage yacht spawned at %s'):format(location.name or tostring(location.anchor)))
        NotifyAll(Config.YachtSpotted, 'primary')

        local warningDelay = (Config.YachtLifetime or 0) - (Config.LeavingSoonWarningTime or 0)
        if warningDelay > 0 then
            SetTimeout(warningDelay, function()
                if not activeYacht or activeYacht.id ~= yachtData.id then
                    return
                end

                NotifyAll(Config.YachtLeavingSoon or 'The yacht is leaving soon.', 'primary')
                print(('^2[YACHTS]^7 Salvage yacht %s leaving soon warning sent'):format(yachtData.id))
            end)
        end

        SetTimeout(Config.YachtLifetime, function()
            if not activeYacht or activeYacht.id ~= yachtData.id then
                return
            end

            local oldId = yachtData.id
            activeYacht = nil
            TriggerClientEvent('qb-yachts:client:RemoveYacht', -1, oldId)
            NotifyAll(Config.YachtMoved, 'primary')
            print(('^2[YACHTS]^7 Salvage yacht %s expired and moved'):format(oldId))
            ScheduleNextSpawn(Config.RespawnTime)
        end)
    end)
end

local function GiveLootToPlayer(source, rewards)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        return false
    end

    for _, reward in ipairs(rewards) do
        local itemName = reward.item
        local itemAmount = reward.amount or 1
        if itemName and itemAmount > 0 then
            local added = Player.Functions.AddItem(itemName, itemAmount, false, reward.info or false)
            if not added then
                return false
            end

            if QBCore.Shared.Items[itemName] then
                TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[itemName], 'add', itemAmount)
            end
        end
    end

    return true
end

local function FindCrate(yachtId, crateId)
    if not activeYacht or activeYacht.id ~= yachtId then
        return nil
    end

    for _, crate in ipairs(activeYacht.crates) do
        if crate.id == crateId then
            return crate
        end
    end

    return nil
end

QBCore.Functions.CreateCallback('qb-yachts:server:GetActiveYacht', function(_, cb)
    cb(activeYacht)
end)

QBCore.Functions.CreateCallback('qb-yachts:server:LootCrate', function(source, cb, yachtId, crateId)
    local src = source
    local crate = FindCrate(yachtId, crateId)
    if not crate then
        TriggerClientEvent('QBCore:Notify', src, Config.YachtMissing, 'error')
        cb(false)
        return
    end

    if crate.looted then
        TriggerClientEvent('QBCore:Notify', src, Config.CrateBusy, 'error')
        cb(false)
        return
    end

    if not GiveLootToPlayer(src, crate.loot) then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have enough inventory space.', 'error')
        cb(false)
        return
    end

    crate.looted = true
    TriggerClientEvent('qb-yachts:client:CrateLooted', -1, yachtId, crateId)
    TriggerClientEvent('QBCore:Notify', src, Config.LootFound, 'success')

    local allLooted = true
    for _, existingCrate in ipairs(activeYacht.crates) do
        if not existingCrate.looted then
            allLooted = false
            break
        end
    end

    if allLooted then
        NotifyAll('The salvage yacht has been picked clean.', 'primary')
        print(('^2[YACHTS]^7 Salvage yacht %s fully looted'):format(activeYacht.id))
    end

    cb(true)
end)

QBCore.Commands.Add('spawnyacht', 'Force spawn the rotating salvage yacht', {}, false, function(source)
    if activeYacht then
        TriggerClientEvent('qb-yachts:client:RemoveYacht', -1, activeYacht.id)
        activeYacht = nil
    end

    spawnScheduled = false
    ScheduleNextSpawn(1000)
    TriggerClientEvent('QBCore:Notify', source, 'Salvage yacht spawn queued.', 'success')
end, 'admin')

CreateThread(function()
    Wait(Config.InitialSpawnDelay)
    ScheduleNextSpawn(1000)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    if activeYacht then
        TriggerClientEvent('qb-yachts:client:RemoveYacht', -1, activeYacht.id)
        activeYacht = nil
    end
end)

print('^2[YACHTS]^7 HH_qb-yachts server loaded successfully!')
