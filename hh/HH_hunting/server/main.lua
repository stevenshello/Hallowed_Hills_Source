local QBCore = exports['qb-core']:GetCoreObject()

local Profiles = {}
local RegisteredAnimals = {}
local Campfires = {}
local LastAction = {}

local function debugPrint(...)
    if Config.Debug then
        print('[HH_hunting][DEBUG]', ...)
    end
end

local function inventoryMode()
    if Config.Inventory == 'ox' then return 'ox' end
    if Config.Inventory == 'qb' then return 'qb' end
    if GetResourceState('ox_inventory') == 'started' then return 'ox' end
    return 'qb'
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function getCitizenId(src)
    local Player = getPlayer(src)
    if not Player then return nil end
    return Player.PlayerData.citizenid
end

local function kvpKey(src)
    local citizenid = getCitizenId(src)
    if not citizenid then return nil end
    return ('HH_hunting_profile_%s'):format(citizenid)
end

local function xpForLevel(level)
    local total = 0
    for i = 1, level - 1 do
        total = total + math.floor(Config.Progression.BaseXP * (i ^ Config.Progression.Growth))
    end
    return total
end

local function levelFromXP(xp)
    xp = tonumber(xp) or 0
    for level = Config.Progression.MaxLevel, 1, -1 do
        if xp >= xpForLevel(level) then
            return level
        end
    end
    return 1
end

local function getNextLevelXP(level)
    if level >= Config.Progression.MaxLevel then return nil end
    return xpForLevel(level + 1)
end

local function loadProfile(src)
    local citizenid = getCitizenId(src)
    if not citizenid then return { xp = 0, level = 1, cooldowns = {} } end

    if Profiles[citizenid] then
        Profiles[citizenid].level = levelFromXP(Profiles[citizenid].xp or 0)
        return Profiles[citizenid]
    end

    local key = kvpKey(src)
    local raw = key and GetResourceKvpString(key) or nil
    local profile = { xp = 0, cooldowns = {} }

    if raw then
        local ok, decoded = pcall(json.decode, raw)
        if ok and type(decoded) == 'table' then
            profile.xp = tonumber(decoded.xp) or 0
            profile.cooldowns = type(decoded.cooldowns) == 'table' and decoded.cooldowns or {}
        end
    end

    profile.level = levelFromXP(profile.xp)
    Profiles[citizenid] = profile
    return profile
end

local function saveProfile(src)
    local citizenid = getCitizenId(src)
    local key = kvpKey(src)
    if not citizenid or not key or not Profiles[citizenid] then return end

    local profile = Profiles[citizenid]
    SetResourceKvp(key, json.encode({
        xp = profile.xp or 0,
        cooldowns = profile.cooldowns or {},
    }))
end

local function notify(src, message, msgType, duration)
    TriggerClientEvent('HH_hunting:client:Notify', src, message, msgType or 'primary', duration or 4500)
end

local function throttle(src, key, seconds)
    seconds = seconds or Config.ServerActionCooldown or 1.5
    LastAction[src] = LastAction[src] or {}
    local now = os.clock()
    if LastAction[src][key] and (now - LastAction[src][key]) < seconds then
        return false
    end
    LastAction[src][key] = now
    return true
end

local function hasItem(src, item, amount)
    amount = tonumber(amount) or 1
    if amount <= 0 then return true end

    if inventoryMode() == 'ox' then
        local count = exports.ox_inventory:Search(src, 'count', item) or 0
        return count >= amount, count
    end

    local Player = getPlayer(src)
    if not Player then return false, 0 end
    local invItem = Player.Functions.GetItemByName(item)
    local count = invItem and invItem.amount or 0
    return count >= amount, count
end

local function getItemCount(src, item)
    local _, count = hasItem(src, item, 1)
    return tonumber(count) or 0
end

local function addItem(src, item, amount, metadata)
    amount = tonumber(amount) or 1
    if amount <= 0 then return false end

    if inventoryMode() == 'ox' then
        return exports.ox_inventory:AddItem(src, item, amount, metadata) ~= false
    end

    local Player = getPlayer(src)
    if not Player then return false end
    local success = Player.Functions.AddItem(item, amount, false, metadata)
    if success and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item] then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'add', amount)
    end
    return success
end

local function removeItem(src, item, amount)
    amount = tonumber(amount) or 1
    if amount <= 0 then return false end

    if inventoryMode() == 'ox' then
        return exports.ox_inventory:RemoveItem(src, item, amount) ~= false
    end

    local Player = getPlayer(src)
    if not Player then return false end
    local success = Player.Functions.RemoveItem(item, amount)
    if success and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[item] then
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'remove', amount)
    end
    return success
end

local function addMoney(src, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    local Player = getPlayer(src)
    if not Player then return false end
    Player.Functions.AddMoney(Config.PayoutAccount, amount, reason or 'hh-hunting')
    return true
end

local function removeMoney(src, account, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    local Player = getPlayer(src)
    if not Player then return false end
    return Player.Functions.RemoveMoney(account or Config.ShopPaymentAccount, amount, reason or 'hh-hunting-shop')
end

local function canAccess(src, ignoreLicense)
    local Player = getPlayer(src)
    if not Player then return false, 'Player not found.' end

    if Config.Access.RequireJob then
        local jobName = Player.PlayerData.job and Player.PlayerData.job.name or nil
        if not jobName or not Config.Access.AllowedJobs[jobName] then
            return false, 'You are not signed on as a hunter.'
        end
    end

    if Config.Access.RequireHuntingLicense and not ignoreLicense then
        local ok = hasItem(src, Config.Access.LicenseItem, 1)
        if not ok then
            return false, 'You need a hunting license first.'
        end
    end

    return true
end

local function nearCoords(src, coords, distance)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local playerCoords = GetEntityCoords(ped)
    local checkCoords = vector3(coords.x, coords.y, coords.z)
    return #(playerCoords - checkCoords) <= (distance or Config.InteractionDistance)
end

local function nearHuntMaster(src)
    return nearCoords(src, Config.HuntMaster.coords, Config.InteractionDistance + 2.0)
end

local function nearShop(src)
    return nearCoords(src, Config.Shop.coords, Config.InteractionDistance + 2.0)
end

local function addXP(src, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return end

    local citizenid = getCitizenId(src)
    if not citizenid then return end

    local profile = loadProfile(src)
    local oldLevel = levelFromXP(profile.xp or 0)
    profile.xp = (profile.xp or 0) + amount
    profile.level = levelFromXP(profile.xp)
    saveProfile(src)

    notify(src, ('+%s hunting XP%s'):format(amount, reason and (' - ' .. reason) or ''), 'primary', 3500)

    if profile.level > oldLevel then
        notify(src, ('Level up! You are now Hunting Level %s.'):format(profile.level), 'success', 6500)
    end
end

local function weightedPick(entries)
    local total = 0
    for _, entry in ipairs(entries) do
        total = total + (tonumber(entry.weight) or 0)
    end
    if total <= 0 then return entries[1] end

    local roll = math.random(1, total)
    local running = 0
    for _, entry in ipairs(entries) do
        running = running + (tonumber(entry.weight) or 0)
        if roll <= running then return entry end
    end
    return entries[#entries]
end

local function rollDrops(animal)
    local rewards = {}

    if animal.peltTable then
        local pelt = weightedPick(animal.peltTable)
        if pelt and pelt.item then
            rewards[#rewards + 1] = { item = pelt.item, amount = 1 }
        end
    end

    for _, drop in ipairs(animal.drops or {}) do
        local chance = tonumber(drop.chance) or 100
        if math.random(1, 100) <= chance then
            local minAmount = tonumber(drop.min) or 1
            local maxAmount = tonumber(drop.max) or minAmount
            rewards[#rewards + 1] = {
                item = drop.item,
                amount = math.random(minAmount, maxAmount)
            }
        end
    end

    return rewards
end

local function makeRewardText(rewards)
    local lines = {}
    for _, reward in ipairs(rewards) do
        lines[#lines + 1] = ('%sx %s'):format(reward.amount, reward.item)
    end
    return table.concat(lines, ', ')
end

QBCore.Functions.CreateCallback('HH_hunting:server:GetProfile', function(source, cb)
    local profile = loadProfile(source)
    cb({
        xp = profile.xp or 0,
        level = profile.level or 1,
        nextLevelXP = getNextLevelXP(profile.level or 1),
        maxLevel = Config.Progression.MaxLevel,
        payoutAccount = Config.PayoutAccount,
    })
end)

QBCore.Functions.CreateCallback('HH_hunting:server:CanAccess', function(source, cb, ignoreLicense)
    local ok, reason = canAccess(source, ignoreLicense)
    cb(ok, reason)
end)

RegisterNetEvent('HH_hunting:server:RegisterAnimal', function(netId, animalId, zoneId, coords)
    local src = source
    if not throttle(src, 'register_animal', 0.2) then return end

    netId = tonumber(netId)
    if not netId or not Config.Animals[animalId] or not Config.Zones[zoneId] or type(coords) ~= 'table' then return end

    local zone = Config.Zones[zoneId]
    local animal = Config.Animals[animalId]
    local spawnCoords = vector3(tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0)
    if #(spawnCoords - zone.coords) > (zone.radius + 25.0) then
        print(('[HH_hunting] Rejected out-of-zone animal register from %s (%s/%s).'):format(src, tostring(animalId), tostring(zoneId)))
        return
    end

    RegisteredAnimals[netId] = {
        owner = src,
        animalId = animalId,
        zoneId = zoneId,
        coords = { x = spawnCoords.x, y = spawnCoords.y, z = spawnCoords.z },
        model = animal.model,
        created = os.time(),
        harvested = false,
    }

    debugPrint('Registered animal', netId, animalId, zoneId)
end)

RegisterNetEvent('HH_hunting:server:HarvestAnimal', function(netId)
    local src = source
    if not throttle(src, 'harvest', 2.0) then return end

    netId = tonumber(netId)
    local record = netId and RegisteredAnimals[netId] or nil
    if not record or record.harvested then
        notify(src, 'That animal has already been handled.', 'error')
        return
    end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local animal = Config.Animals[record.animalId]
    local zone = Config.Zones[record.zoneId]
    if not animal or not zone then return end

    local profile = loadProfile(src)
    if (profile.level or 1) < (animal.minLevel or 1) then
        notify(src, ('You need Hunting Level %s to harvest %s.'):format(animal.minLevel, animal.label), 'error')
        return
    end

    local ped = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(ped)
    local animalCoords = vector3(record.coords.x, record.coords.y, record.coords.z)

    local entity = NetworkGetEntityFromNetworkId(netId)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        animalCoords = GetEntityCoords(entity)
        if Config.Harvest.RequireAnimalDead and GetEntityHealth(entity) > 0 then
            notify(src, 'That animal is not down yet.', 'error')
            return
        end
    end

    if #(playerCoords - animalCoords) > (Config.Harvest.Distance + 2.0) then
        print(('[HH_hunting] Possible harvest distance exploit from %s.'):format(src))
        notify(src, 'You are too far away to harvest that.', 'error')
        return
    end

    if #(animalCoords - zone.coords) > (zone.radius + 35.0) then
        print(('[HH_hunting] Possible out-of-zone harvest exploit from %s.'):format(src))
        notify(src, 'That animal is outside the allowed hunting zone.', 'error')
        return
    end

    local weapon = GetSelectedPedWeapon(ped)
    if Config.Harvest.AllowedTools and not Config.Harvest.AllowedTools[weapon] then
        notify(src, 'Use a knife, dagger, hatchet, machete, switchblade, or battle axe to harvest.', 'error')
        return
    end

    record.harvested = true

    local rewards = rollDrops(animal)
    for _, reward in ipairs(rewards) do
        addItem(src, reward.item, reward.amount)
    end

    addXP(src, animal.xp or 0, animal.label)
    notify(src, ('Harvested %s: %s'):format(animal.label, makeRewardText(rewards)), 'success', 6000)
    TriggerClientEvent('HH_hunting:client:DeleteAnimal', -1, netId)
end)

RegisterNetEvent('HH_hunting:server:BuyItem', function(itemId, amount)
    local src = source
    if not throttle(src, 'buy', 0.8) then return end
    if not nearShop(src) then
        print(('[HH_hunting] Possible shop distance exploit from %s.'):format(src))
        return
    end

    local item = Config.ShopItems[itemId]
    amount = math.floor(tonumber(amount) or 1)
    if not item or amount < 1 or amount > Config.MaxBuyQuantity then return end

    local ok, reason = canAccess(src, item.item == Config.Access.LicenseItem)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local total = math.floor(item.price * amount)
    if not removeMoney(src, Config.ShopPaymentAccount, total, 'hh-hunting-shop-buy') then
        notify(src, 'Not enough cash for that purchase.', 'error')
        return
    end

    if addItem(src, item.item, (item.amount or 1) * amount) then
        notify(src, ('Purchased %sx %s for $%s.'):format(amount, item.label, total), 'success')
    else
        addMoney(src, total, 'hh-hunting-shop-refund')
        notify(src, 'Inventory full. Your money was refunded to bank.', 'error')
    end
end)

RegisterNetEvent('HH_hunting:server:SellItem', function(sellId, amount)
    local src = source
    if not throttle(src, 'sell', 0.8) then return end
    if not nearHuntMaster(src) then
        print(('[HH_hunting] Possible sell distance exploit from %s.'):format(src))
        return
    end

    local sell = Config.SellItems[sellId]
    if not sell then return end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    if amount == 'all' or tonumber(amount) == -1 then
        amount = getItemCount(src, sell.item)
    else
        amount = math.floor(tonumber(amount) or 1)
    end

    if amount < 1 then
        notify(src, 'You do not have any of that item.', 'error')
        return
    end

    if amount > Config.MaxSellQuantity then amount = Config.MaxSellQuantity end

    local hasEnough = hasItem(src, sell.item, amount)
    if not hasEnough then
        notify(src, 'You do not have enough to sell that amount.', 'error')
        return
    end

    if not removeItem(src, sell.item, amount) then
        notify(src, 'Could not remove item from inventory.', 'error')
        return
    end

    local profile = loadProfile(src)
    local bonus = 1.0 + (((profile.level or 1) - 1) * (Config.Progression.HarvestBonusEveryLevel or 0.0))
    local payout = math.floor((sell.price * amount) * bonus)

    addMoney(src, payout, 'hh-hunting-sell')
    addXP(src, math.max(1, math.floor(amount * 2)), 'Selling goods')
    notify(src, ('Sold %sx %s for $%s to %s.'):format(amount, sell.label, payout, Config.PayoutAccount), 'success', 5500)
end)

RegisterNetEvent('HH_hunting:server:FinishMission', function(missionId)
    local src = source
    if not throttle(src, 'mission', 1.5) then return end
    if not nearHuntMaster(src) then
        print(('[HH_hunting] Possible mission distance exploit from %s.'):format(src))
        return
    end

    local mission = Config.Missions[missionId]
    if not mission then return end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local profile = loadProfile(src)
    if (profile.level or 1) < (mission.minLevel or 1) then
        notify(src, ('You need Hunting Level %s for this mission.'):format(mission.minLevel), 'error')
        return
    end

    profile.cooldowns = profile.cooldowns or {}
    local now = os.time()
    local readyAt = tonumber(profile.cooldowns[missionId]) or 0
    if now < readyAt then
        local mins = math.ceil((readyAt - now) / 60)
        notify(src, ('That mission is on cooldown for %s more minute(s).'):format(mins), 'error')
        return
    end

    for _, req in ipairs(mission.requirements or {}) do
        local hasEnough = hasItem(src, req.item, req.amount)
        if not hasEnough then
            notify(src, ('Missing %sx %s.'):format(req.amount, req.label or req.item), 'error')
            return
        end
    end

    for _, req in ipairs(mission.requirements or {}) do
        removeItem(src, req.item, req.amount)
    end

    local rewardMoney = math.floor(tonumber(mission.reward.money) or 0)
    local rewardXP = math.floor(tonumber(mission.reward.xp) or 0)
    addMoney(src, rewardMoney, 'hh-hunting-mission')
    addXP(src, rewardXP, mission.label)

    profile.cooldowns[missionId] = now + ((mission.cooldownMinutes or 30) * 60)
    saveProfile(src)

    notify(src, ('Mission complete: %s. Paid $%s to %s.'):format(mission.label, rewardMoney, Config.PayoutAccount), 'success', 7000)
end)


local function useBait(src)
    if not throttle(src, 'bait', Config.Bait.Cooldown) then
        notify(src, 'Slow down. The animals are suspicious already.', 'error')
        return
    end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    if not removeItem(src, Config.Bait.Item, 1) then
        notify(src, 'You need hunting bait.', 'error')
        return
    end

    TriggerClientEvent('HH_hunting:client:UseBait', src)
end

local function useTracker(src)
    if not throttle(src, 'tracker', Config.Tracker.Cooldown) then
        notify(src, 'Tracker is cooling down.', 'error')
        return
    end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local hasTracker = hasItem(src, Config.Tracker.Item, 1)
    if not hasTracker then
        notify(src, 'You need an animal tracker.', 'error')
        return
    end

    TriggerClientEvent('HH_hunting:client:UseTracker', src)
end

local function useCampfire(src)
    if not throttle(src, 'campfire_place', 2.0) then return end

    local ok, reason = canAccess(src, false)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    if not removeItem(src, Config.Campfire.Item, 1) then
        notify(src, 'You need a campfire kit.', 'error')
        return
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local id = ('%s_%s_%s'):format(src, os.time(), math.random(1000, 9999))
    Campfires[id] = {
        owner = src,
        coords = { x = coords.x, y = coords.y, z = coords.z },
        created = os.time(),
    }

    TriggerClientEvent('HH_hunting:client:PlaceCampfire', src, id)
end

RegisterNetEvent('HH_hunting:server:UseBaitItem', function()
    useBait(source)
end)

RegisterNetEvent('HH_hunting:server:UseTrackerItem', function()
    useTracker(source)
end)

RegisterNetEvent('HH_hunting:server:UseCampfireItem', function()
    useCampfire(source)
end)

RegisterNetEvent('HH_hunting:server:PickupCampfire', function(id)
    local src = source
    if not throttle(src, 'campfire_pickup', 1.0) then return end

    local camp = id and Campfires[id] or nil
    if not camp then return end
    if camp.owner ~= src then
        notify(src, 'That is not your campfire.', 'error')
        return
    end
    if not nearCoords(src, camp.coords, Config.Campfire.CookDistance + 2.0) then
        print(('[HH_hunting] Possible campfire pickup distance exploit from %s.'):format(src))
        return
    end

    Campfires[id] = nil
    addItem(src, Config.Campfire.Item, 1)
    TriggerClientEvent('HH_hunting:client:DeleteCampfire', src, id)
    notify(src, 'Campfire packed up.', 'success')
end)

RegisterNetEvent('HH_hunting:server:CookRecipe', function(campfireId, recipeId)
    local src = source
    if not throttle(src, 'cook', 1.0) then return end

    local camp = campfireId and Campfires[campfireId] or nil
    local recipe = recipeId and Config.Campfire.Recipes[recipeId] or nil
    if not camp or not recipe then return end

    if not nearCoords(src, camp.coords, Config.Campfire.CookDistance + 2.0) then
        print(('[HH_hunting] Possible cooking distance exploit from %s.'):format(src))
        return
    end

    for _, req in ipairs(recipe.require or {}) do
        local hasEnough = hasItem(src, req.item, req.amount)
        if not hasEnough then
            notify(src, ('Missing %sx %s.'):format(req.amount, req.label or req.item), 'error')
            return
        end
    end

    for _, req in ipairs(recipe.require or {}) do
        removeItem(src, req.item, req.amount)
    end

    addItem(src, recipe.reward.item, recipe.reward.amount)
    addXP(src, recipe.xp or 0, 'Cooking')
    notify(src, ('Cooked %sx %s.'):format(recipe.reward.amount, recipe.reward.label or recipe.reward.item), 'success')
end)

QBCore.Functions.CreateUseableItem(Config.Bait.Item, function(source)
    useBait(source)
end)

QBCore.Functions.CreateUseableItem(Config.Tracker.Item, function(source)
    useTracker(source)
end)

QBCore.Functions.CreateUseableItem(Config.Campfire.Item, function(source)
    useCampfire(source)
end)

AddEventHandler('playerDropped', function()
    LastAction[source] = nil
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    RegisteredAnimals = {}
    Campfires = {}
end)

RegisterCommand('hhhuntreset', function(source, args)
    if source ~= 0 and not IsPlayerAceAllowed(source, 'hh_hunting.admin') then
        notify(source, 'No permission.', 'error')
        return
    end

    local target = tonumber(args[1] or source)
    if not target or target <= 0 then
        print('Usage: hhhuntreset [playerId]')
        return
    end

    local citizenid = getCitizenId(target)
    if not citizenid then return end
    Profiles[citizenid] = { xp = 0, level = 1, cooldowns = {} }
    saveProfile(target)
    notify(target, 'Your hunting profile was reset by an admin.', 'primary')
end, false)
