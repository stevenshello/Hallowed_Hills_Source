QBCore = exports['qb-core']:GetCoreObject()
Inventories = {}
Drops = {}
RegisteredShops = {}

CreateThread(function()
    MySQL.query('SELECT * FROM inventories', {}, function(result)
        if result and #result > 0 then
            for i = 1, #result do
                local inventory = result[i]
                local cacheKey = inventory.identifier
                Inventories[cacheKey] = {
                    items = NormalizeInventoryItems(json.decode(inventory.items) or {}),
                    isOpen = false
                }
            end
            print(#result .. ' inventories successfully loaded')
        end
    end)
end)

CreateThread(function()
    while true do
        for k, v in pairs(Drops) do
            if v and (v.createdTime + (Config.CleanupDropTime * 60) < os.time()) and not Drops[k].isOpen then
                local entity = NetworkGetEntityFromNetworkId(v.entityId)
                if DoesEntityExist(entity) then DeleteEntity(entity) end
                Drops[k] = nil
            end
        end
        Wait(Config.CleanupDropInterval * 60000)
    end
end)

-- Handlers

AddEventHandler('playerDropped', function()
    local src = source
    for _, inv in pairs(Inventories) do
        if type(inv.openers) == 'table' then
            inv.openers[src] = nil
            inv.isOpen = next(inv.openers) ~= nil
        elseif inv.isOpen == src then
            inv.isOpen = false
        end
    end
end)

RegisterNetEvent('qb-inventory:server:vehicleInventoryTouched', function(netId, plate, inventoryType)
    local src = source
    local vehicleNetId = tonumber(netId) or 0
    if vehicleNetId <= 0 then
        return
    end

    local vehicle = NetworkGetEntityFromNetworkId(vehicleNetId)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return
    end

    local cleanPlate = (tostring(plate or ''):gsub('%s+', '')):upper()
    local touchType = tostring(inventoryType or 'vehicle_inventory')
    local now = os.time()

    Entity(vehicle).state:set('hh_lastVehicleInteraction', now, true)
    Entity(vehicle).state:set('hh_lastVehicleInventoryAccess', {
        source = src,
        plate = cleanPlate,
        inventoryType = touchType,
        at = now
    }, true)

    TriggerEvent('hh_vehiclecleanup:server:touchVehicle', vehicleNetId, cleanPlate, src, touchType)
    TriggerEvent('vehiclecleanup:server:touchVehicle', vehicleNetId, cleanPlate, src, touchType)
end)

AddEventHandler('txAdmin:events:serverShuttingDown', function()
    for inventory, data in pairs(Inventories) do
        if data.isOpen then
            MySQL.prepare('INSERT INTO inventories (identifier, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = ?', { inventory, json.encode(data.items), json.encode(data.items) })
        end
    end
end)

RegisterNetEvent('QBCore:Server:UpdateObject', function()
    if source ~= '' then return end
    QBCore = exports['qb-core']:GetCoreObject()
end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(Player)
    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'AddItem', function(item, amount, slot, info, reason)
        return AddItem(Player.PlayerData.source, item, amount, slot, info, reason)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'RemoveItem', function(item, amount, slot, reason)
        return RemoveItem(Player.PlayerData.source, item, amount, slot, reason)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'GetItemBySlot', function(slot)
        return GetItemBySlot(Player.PlayerData.source, slot)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'GetItemByName', function(item)
        return GetItemByName(Player.PlayerData.source, item)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'GetItemsByName', function(item)
        return GetItemsByName(Player.PlayerData.source, item)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'ClearInventory', function(filterItems)
        ClearInventory(Player.PlayerData.source, filterItems)
    end)

    QBCore.Functions.AddPlayerMethod(Player.PlayerData.source, 'SetInventory', function(items)
        SetInventory(Player.PlayerData.source, items)
    end)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    local Players = QBCore.Functions.GetQBPlayers()
    for k in pairs(Players) do
        QBCore.Functions.AddPlayerMethod(k, 'AddItem', function(item, amount, slot, info)
            return AddItem(k, item, amount, slot, info)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'RemoveItem', function(item, amount, slot)
            return RemoveItem(k, item, amount, slot)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'GetItemBySlot', function(slot)
            return GetItemBySlot(k, slot)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'GetItemByName', function(item)
            return GetItemByName(k, item)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'GetItemsByName', function(item)
            return GetItemsByName(k, item)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'ClearInventory', function(filterItems)
            ClearInventory(k, filterItems)
        end)

        QBCore.Functions.AddPlayerMethod(k, 'SetInventory', function(items)
            SetInventory(k, items)
        end)

        Player(k).state.inv_busy = false

        local player = QBCore.Functions.GetPlayer(k)
        if player and player.PlayerData and player.PlayerData.items then
            player.Functions.SetPlayerData('items', NormalizeInventoryItems(player.PlayerData.items))
        end
    end
end)

-- Functions

local function checkWeapon(source, item)
    local currentWeapon = tostring(type(item) == 'table' and item.name or item or ''):lower()
    local ped = GetPlayerPed(source)
    local weapon = GetSelectedPedWeapon(ped)
    local weaponInfo = QBCore.Shared.Weapons[weapon]

    local shouldUnequip = weaponInfo and weaponInfo.name == currentWeapon
    if not shouldUnequip then
        local currentSharedWeapon = currentWeapon ~= '' and QBCore.Shared.Weapons[GetHashKey(currentWeapon)] or nil
        local baseWeaponName = currentSharedWeapon
            and type(currentSharedWeapon.baseweapon) == 'string'
            and tostring(currentSharedWeapon.baseweapon):lower()
            or nil
        shouldUnequip = weaponInfo and baseWeaponName and weaponInfo.name == baseWeaponName
    end

    if shouldUnequip then
        RemoveWeaponFromPed(ped, weapon)
        TriggerClientEvent('qb-weapons:client:UseWeapon', source, { name = currentWeapon }, false)
    end
end

local function getBackpackConfig()
    return Config.BackpackSystem or {}
end

local function toKgString(weightUnits)
    local kg = (tonumber(weightUnits) or 0) / 1000
    return ('%.1f'):format(kg)
end

local function registerBackpackItems()
    local backpackConfig = getBackpackConfig()
    if backpackConfig.Enabled == false then
        return
    end

    local lockItem = backpackConfig.LockToggleItem or 'backpack_lock_fob'
    local baseMaxWeight = tonumber(Config.MaxWeight) or 0
    local tiers = type(backpackConfig.Tiers) == 'table' and backpackConfig.Tiers or {}
    for _, tier in ipairs(tiers) do
        local itemName = tostring(tier.item or ''):lower()
        local tierBonusWeight = math.floor(tonumber(tier.maxweight) or 0)
        if itemName ~= '' and tierBonusWeight > 0 then
            QBCore.Functions.CreateUseableItem(itemName, function(source, item)
                local player = QBCore.Functions.GetPlayer(source)
                if not player then return end

                if not RemoveItem(source, itemName, 1, item.slot, 'equip-backpack-' .. itemName) then
                    TriggerClientEvent('QBCore:Notify', source, 'Backpack equip failed. Try again.', 'error')
                    return
                end

                local metadata = player.PlayerData.metadata or {}
                local bonus = tierBonusWeight
                local totalCapacity = baseMaxWeight + bonus

                player.Functions.SetMetaData('backpack_weight_bonus', bonus)
                player.Functions.SetMetaData('backpack_tier_item', itemName)
                if metadata.backpack_locked == nil then
                    player.Functions.SetMetaData('backpack_locked', false)
                end

                local itemInfo = QBCore.Shared.Items[itemName]
                if itemInfo then
                    TriggerClientEvent('qb-inventory:client:ItemBox', source, itemInfo, 'remove', 1)
                end
                TriggerClientEvent('QBCore:Notify', source, ('Backpack equipped. Carry capacity is now %skg.'):format(toKgString(totalCapacity)), 'success')
            end)
        end
    end

    QBCore.Functions.CreateUseableItem(lockItem, function(source, _)
        local player = QBCore.Functions.GetPlayer(source)
        if not player then return end

        local metadata = player.PlayerData.metadata or {}
        local currentBonus = tonumber(metadata.backpack_weight_bonus) or 0
        if currentBonus <= 0 then
            TriggerClientEvent('QBCore:Notify', source, 'You do not have a backpack equipped.', 'error')
            return
        end

        local isLocked = metadata.backpack_locked == true
        player.Functions.SetMetaData('backpack_locked', not isLocked)
        if isLocked then
            TriggerClientEvent('QBCore:Notify', source, 'Backpack unlocked.', 'success')
        else
            TriggerClientEvent('QBCore:Notify', source, 'Backpack locked. Others cannot open it while you are downed/dead.', 'success')
        end
    end)
end

CreateThread(function()
    Wait(1000)
    registerBackpackItems()
end)

-- Events

RegisterNetEvent('qb-inventory:server:openVending', function(data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    CreateShop({
        name = 'vending',
        label = 'Vending Machine',
        coords = data.coords,
        slots = #Config.VendingItems,
        items = Config.VendingItems
    })
    OpenShop(src, 'vending')
end)

RegisterNetEvent('qb-inventory:server:closeInventory', function(inventory)
    local src = source
    local QBPlayer = QBCore.Functions.GetPlayer(src)
    if not QBPlayer then return end
    if type(inventory) ~= 'string' then
        Player(source).state.inv_busy = false
        return
    end

    Player(source).state.inv_busy = false
    if inventory:find('shop%-') then return end
    if inventory:find('otherplayer%-') then
        local targetId = tonumber(inventory:match('otherplayer%-(.+)'))
        Player(targetId).state.inv_busy = false
        return
    end
    if Drops[inventory] then
        Drops[inventory].isOpen = false
        if #Drops[inventory].items == 0 and not Drops[inventory].isOpen then -- if no listeed items in the drop on close
            TriggerClientEvent('qb-inventory:client:removeDropTarget', -1, Drops[inventory].entityId)
            Wait(500)
            local entity = NetworkGetEntityFromNetworkId(Drops[inventory].entityId)
            if DoesEntityExist(entity) then DeleteEntity(entity) end
            Drops[inventory] = nil
        end
        return
    end
    if not Inventories[inventory] then return end
    local sharedVehicleInventory = inventory:find('^trunk%-') or inventory:find('^glovebox%-')
    if sharedVehicleInventory then
        Inventories[inventory].openers = type(Inventories[inventory].openers) == 'table' and Inventories[inventory].openers or {}
        Inventories[inventory].openers[src] = nil
        Inventories[inventory].isOpen = next(Inventories[inventory].openers) ~= nil
    else
        Inventories[inventory].isOpen = false
    end
    MySQL.prepare('INSERT INTO inventories (identifier, items) VALUES (?, ?) ON DUPLICATE KEY UPDATE items = ?', { inventory, json.encode(Inventories[inventory].items), json.encode(Inventories[inventory].items) })
end)

local HHWaxDirectUseItems = {
    weed_wax = true,
    hh_wax = true,
    wax = true, -- legacy shop stock alias
}

local function IsHHWaxDirectUseItem(itemName)
    return HHWaxDirectUseItems[tostring(itemName or ''):lower()] == true
end

RegisterNetEvent('qb-inventory:server:useItem', function(item)
    local src = source
    local itemData = GetItemBySlot(src, item.slot)
    if not itemData then return end
    local itemInfo = QBCore.Shared.Items[itemData.name]
    if itemData.type == 'weapon' then
        local weaponInfo = type(itemData.info) == 'table' and itemData.info or {}
        if type(itemData.info) ~= 'table' then
            itemData.info = weaponInfo
        end
        local quality = tonumber(weaponInfo.quality)
        if quality == nil then
            quality = 100
            weaponInfo.quality = quality
        end
        local canShoot = quality > 0
        print(('[qb-inventory][weapon-debug] useItem src=%s weapon=%s slot=%s quality=%s canShoot=%s'):format(
            tostring(src),
            tostring(itemData.name),
            tostring(itemData.slot),
            tostring(quality),
            tostring(canShoot)
        ))
        TriggerClientEvent('qb-weapons:client:UseWeapon', src, itemData, canShoot)
        TriggerClientEvent('qb-inventory:client:ItemBox', src, itemInfo, 'use')
    elseif itemData.name == 'id_card' then
        UseItem(itemData.name, src, itemData)
        TriggerClientEvent('qb-inventory:client:ItemBox', source, itemInfo, 'use')
        local playerPed = GetPlayerPed(src)
        local playerCoords = GetEntityCoords(playerPed)
        local players = QBCore.Functions.GetPlayers()
        local gender = item.info.gender == 0 and 'Male' or 'Female'
        local idSummary = ('ID shown: %s %s | CID: %s | DOB: %s | %s'):format(
            tostring(item.info.firstname or 'Unknown'),
            tostring(item.info.lastname or 'Unknown'),
            tostring(item.info.citizenid or 'Unknown'),
            tostring(item.info.birthdate or 'Unknown'),
            tostring(gender)
        )
        local identityPlayer = QBCore.Functions.GetPlayer(src)
        local identityData = identityPlayer and identityPlayer.PlayerData or {}
        local identityCharinfo = identityData.charinfo or {}
        local identityMetadata = identityData.metadata or {}
        local identityJob = identityData.job or {}
        local identityGrade = type(identityJob.grade) == 'table' and (identityJob.grade.name or identityJob.grade.level) or identityJob.grade
        local identityCard = { documentType = 'IDENTIFICATION CARD', firstname = itemData.info.firstname or identityCharinfo.firstname, lastname = itemData.info.lastname or identityCharinfo.lastname, citizenid = itemData.info.citizenid or identityData.citizenid, birthdate = itemData.info.birthdate or identityCharinfo.birthdate, gender = itemData.info.gender ~= nil and itemData.info.gender or identityCharinfo.gender, nationality = itemData.info.nationality or identityCharinfo.nationality, job = identityJob.label or identityJob.name or 'Resident', rank = identityGrade or 'Civilian', licenses = identityMetadata.licences or {} }
        for _, v in pairs(players) do
            local targetPed = GetPlayerPed(v)
            local dist = #(playerCoords - GetEntityCoords(targetPed))
            if dist < 5.0 then
                TriggerClientEvent('qb-inventory:client:showIdentityCard', v, identityCard)
            end
        end
    elseif itemData.name == 'driver_license' then
        UseItem(itemData.name, src, itemData)
        TriggerClientEvent('qb-inventory:client:ItemBox', src, itemInfo, 'use')
        local playerPed = GetPlayerPed(src)
        local playerCoords = GetEntityCoords(playerPed)
        local players = QBCore.Functions.GetPlayers()
        local licenseSummary = ('Drivers License shown: %s %s | DOB: %s | %s'):format(
            tostring(item.info.firstname or 'Unknown'),
            tostring(item.info.lastname or 'Unknown'),
            tostring(item.info.birthdate or 'Unknown'),
            tostring(item.info.type or 'Unknown')
        )
        local licensePlayer = QBCore.Functions.GetPlayer(src)
        local licenseData = licensePlayer and licensePlayer.PlayerData or {}
        local licenseCharinfo = licenseData.charinfo or {}
        local licenseMetadata = licenseData.metadata or {}
        local licenseJob = licenseData.job or {}
        local licenseGrade = type(licenseJob.grade) == 'table' and (licenseJob.grade.name or licenseJob.grade.level) or licenseJob.grade
        local driverCard = { documentType = itemData.info.type or 'DRIVER LICENSE', firstname = itemData.info.firstname or licenseCharinfo.firstname, lastname = itemData.info.lastname or licenseCharinfo.lastname, citizenid = licenseData.citizenid, birthdate = itemData.info.birthdate or licenseCharinfo.birthdate, gender = licenseCharinfo.gender, nationality = licenseCharinfo.nationality, job = licenseJob.label or licenseJob.name or 'Resident', rank = licenseGrade or 'Civilian', licenses = licenseMetadata.licences or {} }
        for _, v in pairs(players) do
            local targetPed = GetPlayerPed(v)
            local dist = #(playerCoords - GetEntityCoords(targetPed))
            if dist < 5.0 then
                TriggerClientEvent('qb-inventory:client:showIdentityCard', v, driverCard)
            end
        end
    elseif IsHHWaxDirectUseItem(itemData.name) then
        if GetResourceState('hh_drugs') ~= 'started' then
            print(('[qb-inventory][HH wax] use blocked for %s: hh_drugs is not started'):format(tostring(itemData.name)))
            TriggerClientEvent('QBCore:Notify', src, 'Cannabis wax cannot be used: hh_drugs is not running.', 'error')
            return
        end

        local ok, accepted = pcall(function()
            return exports['hh_drugs']:UseWax(src, itemData)
        end)
        if not ok then
            print(('[qb-inventory][HH wax] direct use export failed for %s. Install hh_drugs usable wax v4.'):format(tostring(itemData.name)))
            TriggerClientEvent('QBCore:Notify', src, 'Wax use bridge is missing. Restart hh_drugs and qb-inventory.', 'error')
            return
        end
        if accepted ~= true then
            return
        end
        TriggerClientEvent('qb-inventory:client:ItemBox', src, itemInfo, 'use')
    else
        UseItem(itemData.name, src, itemData)
        TriggerClientEvent('qb-inventory:client:ItemBox', src, itemInfo, 'use')
    end
end)

RegisterNetEvent('qb-inventory:server:openDrop', function(dropId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    local drop = Drops[dropId]
    if not drop then return end
    if drop.isOpen then return end
    local distance = #(playerCoords - drop.coords)
    if distance > 2.5 then return end
    local formattedInventory = {
        name = dropId,
        label = dropId,
        maxweight = drop.maxweight,
        slots = drop.slots,
        inventory = drop.items
    }
    drop.isOpen = true
    TriggerClientEvent('qb-inventory:client:openInventory', source, Player.PlayerData.items, formattedInventory, GetPlayerMaxWeight(Player), Config.MaxSlots)
end)

RegisterNetEvent('qb-inventory:server:updateDrop', function(dropId, coords)
    Drops[dropId].coords = coords
end)

RegisterNetEvent('qb-inventory:server:snowball', function(action)
    if action == 'add' then
        AddItem(source, 'weapon_snowball', 1, false, false, 'qb-inventory:server:snowball')
    elseif action == 'remove' then
        RemoveItem(source, 'weapon_snowball', 1, false, 'qb-inventory:server:snowball')
    end
end)

-- Callbacks

QBCore.Functions.CreateCallback('qb-inventory:server:GetCurrentDrops', function(_, cb)
    cb(Drops)
end)

QBCore.Functions.CreateCallback('qb-inventory:server:createDrop', function(source, cb, item)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        cb(false)
        return
    end
    local playerPed = GetPlayerPed(src)
    local playerCoords = GetEntityCoords(playerPed)
    if RemoveItem(src, item.name, item.amount, item.fromSlot, 'dropped item') then
        if item.type == 'weapon' then checkWeapon(src, item) end
        TaskPlayAnim(playerPed, 'pickup_object', 'pickup_low', 8.0, -8.0, 2000, 0, 0, false, false, false)
        local bag = CreateObjectNoOffset(Config.ItemDropObject, playerCoords.x + 0.5, playerCoords.y + 0.5, playerCoords.z, true, true, false)
        local dropId = NetworkGetNetworkIdFromEntity(bag)
        local newDropId = 'drop-' .. dropId
        local itemsTable = setmetatable({ item }, {
            __len = function(t)
                local length = 0
                for _ in pairs(t) do length += 1 end
                return length
            end
        })
        if not Drops[newDropId] then
            Drops[newDropId] = {
                name = newDropId,
                label = 'Drop',
                items = itemsTable,
                entityId = dropId,
                createdTime = os.time(),
                coords = playerCoords,
                maxweight = Config.DropSize.maxweight,
                slots = Config.DropSize.slots,
                isOpen = true
            }
            TriggerClientEvent('qb-inventory:client:setupDropTarget', -1, dropId)
        else
            table.insert(Drops[newDropId].items, item)
        end
        cb(dropId)
    else
        cb(false)
    end
end)

QBCore.Functions.CreateCallback('qb-inventory:server:attemptPurchase', function(source, cb, data)
    local itemInfo = data.item
    local amount = data.amount
    local shop = string.gsub(data.shop, 'shop%-', '')
    local Player = QBCore.Functions.GetPlayer(source)

    if not Player then
        cb(false)
        return
    end

    local shopInfo = RegisteredShops[shop]
    if not shopInfo then
        cb(false)
        return
    end

    local playerPed = GetPlayerPed(source)
    local playerCoords = GetEntityCoords(playerPed)
    if shopInfo.coords then
        local shopCoords = vector3(shopInfo.coords.x, shopInfo.coords.y, shopInfo.coords.z)
        if #(playerCoords - shopCoords) > 10 then
            cb(false)
            return
        end
    end

    if shopInfo.items[itemInfo.slot].name ~= itemInfo.name then -- Check if item name passed is the same as the item in that slot
        cb(false)
        return
    end

    if amount > shopInfo.items[itemInfo.slot].amount then
        TriggerClientEvent('QBCore:Notify', source, 'Cannot purchase larger quantity than currently in stock', 'error')
        cb(false)
        return
    end

    if not CanAddItem(source, itemInfo.name, amount) then
        TriggerClientEvent('QBCore:Notify', source, 'Cannot hold item', 'error')
        cb(false)
        return
    end

    local price = shopInfo.items[itemInfo.slot].price * amount
    if Player.PlayerData.money.cash >= price then
        Player.Functions.RemoveMoney('cash', price, 'shop-purchase')
        AddItem(source, itemInfo.name, amount, nil, itemInfo.info, 'shop-purchase')
        TriggerEvent('qb-shops:server:UpdateShopItems', shop, itemInfo, amount)
        cb(true)
    else
        TriggerClientEvent('QBCore:Notify', source, 'You do not have enough money', 'error')
        cb(false)
    end
end)

QBCore.Functions.CreateCallback('qb-inventory:server:giveItem', function(source, cb, target, item, amount, slot, info)
    local player = QBCore.Functions.GetPlayer(source)
    if not player or player.PlayerData.metadata['isdead'] or player.PlayerData.metadata['inlaststand'] or player.PlayerData.metadata['ishandcuffed'] then
        cb(false)
        return
    end
    local playerPed = GetPlayerPed(source)

    local Target = QBCore.Functions.GetPlayer(target)
    if not Target or Target.PlayerData.metadata['isdead'] or Target.PlayerData.metadata['inlaststand'] or Target.PlayerData.metadata['ishandcuffed'] then
        cb(false)
        return
    end
    local targetPed = GetPlayerPed(target)

    local pCoords = GetEntityCoords(playerPed)
    local tCoords = GetEntityCoords(targetPed)
    if #(pCoords - tCoords) > 5 then
        cb(false)
        return
    end

    local itemInfo = QBCore.Shared.Items[item:lower()]
    if not itemInfo then
        cb(false)
        return
    end

    local hasItem = HasItem(source, item)
    if not hasItem then
        cb(false)
        return
    end

    local itemAmount = GetItemByName(source, item).amount
    if itemAmount <= 0 then
        cb(false)
        return
    end

    local giveAmount = tonumber(amount)
    if giveAmount > itemAmount then
        cb(false)
        return
    end

    local removeItem = RemoveItem(source, item, giveAmount, slot, 'Item given to ID #' .. target)
    if not removeItem then
        cb(false)
        return
    end

    local giveItem = AddItem(target, item, giveAmount, false, info, 'Item given from ID #' .. source)
    if not giveItem then
        cb(false)
        return
    end

    if itemInfo.type == 'weapon' then checkWeapon(source, item) end
    TriggerClientEvent('qb-inventory:client:giveAnim', source)
    TriggerClientEvent('qb-inventory:client:ItemBox', source, itemInfo, 'remove', giveAmount)
    TriggerClientEvent('qb-inventory:client:giveAnim', target)
    TriggerClientEvent('qb-inventory:client:ItemBox', target, itemInfo, 'add', giveAmount)
    if Player(target).state.inv_busy then TriggerClientEvent('qb-inventory:client:updateInventory', target) end
    cb(true)
end)

-- Item move logic

local function getItem(inventoryId, src, slot)
    local items = {}
    if inventoryId == 'player' then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player and Player.PlayerData.items then
            items = Player.PlayerData.items
        end
    elseif inventoryId:find('otherplayer-') then
        local targetId = tonumber(inventoryId:match('otherplayer%-(.+)'))
        local targetPlayer = QBCore.Functions.GetPlayer(targetId)
        if targetPlayer and targetPlayer.PlayerData.items then
            items = targetPlayer.PlayerData.items
        end
    elseif inventoryId:find('drop-') == 1 then
        if Drops[inventoryId] and Drops[inventoryId]['items'] then
            items = Drops[inventoryId]['items']
        end
    else
        if Inventories[inventoryId] and Inventories[inventoryId]['items'] then
            items = Inventories[inventoryId]['items']
        end
    end

    for _, item in pairs(items) do
        if item.slot == slot then
            return item
        end
    end
    return nil
end

local function getIdentifier(inventoryId, src)
    if inventoryId == 'player' then
        return src
    elseif inventoryId:find('otherplayer-') then
        return tonumber(inventoryId:match('otherplayer%-(.+)'))
    else
        return inventoryId
    end
end

RegisterNetEvent('qb-inventory:server:SetInventoryData', function(fromInventory, toInventory, fromSlot, toSlot, fromAmount, toAmount)
    if toInventory:find('shop%-') then return end
    if not fromInventory or not toInventory or not fromSlot or not toSlot or not fromAmount or not toAmount then return end
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    fromSlot, toSlot, fromAmount, toAmount = tonumber(fromSlot), tonumber(toSlot), tonumber(fromAmount), tonumber(toAmount)

    local fromItem = getItem(fromInventory, src, fromSlot)
    local toItem = getItem(toInventory, src, toSlot)

    if fromItem then
        if not toItem and toAmount > fromItem.amount then return end
        if fromInventory == 'player' and toInventory ~= 'player' then checkWeapon(src, fromItem) end

        local fromId = getIdentifier(fromInventory, src)
        local toId = getIdentifier(toInventory, src)

        if toItem and fromItem.name == toItem.name then
            if RemoveItem(fromId, fromItem.name, toAmount, fromSlot, 'stacked item') then
                AddItem(toId, toItem.name, toAmount, toSlot, toItem.info, 'stacked item')
            end
        elseif not toItem and toAmount < fromAmount then
            if RemoveItem(fromId, fromItem.name, toAmount, fromSlot, 'split item') then
                AddItem(toId, fromItem.name, toAmount, toSlot, fromItem.info, 'split item')
            end
        else
            if toItem then
                local fromItemAmount = fromItem.amount
                local toItemAmount = toItem.amount

                if RemoveItem(fromId, fromItem.name, fromItemAmount, fromSlot, 'swapped item') and RemoveItem(toId, toItem.name, toItemAmount, toSlot, 'swapped item') then
                    AddItem(toId, fromItem.name, fromItemAmount, toSlot, fromItem.info, 'swapped item')
                    AddItem(fromId, toItem.name, toItemAmount, fromSlot, toItem.info, 'swapped item')
                end
            else
                if RemoveItem(fromId, fromItem.name, toAmount, fromSlot, 'moved item') then
                    AddItem(toId, fromItem.name, toAmount, toSlot, fromItem.info, 'moved item')
                end
            end
        end
    end
end)
