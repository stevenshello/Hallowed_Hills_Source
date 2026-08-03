local QBCore = exports['qb-core']:GetCoreObject()

local PendingPurchases = {}

local function hasAllowedLicense(src)
    local allowed = Config.AllowedLicenses or {}
    if type(allowed) ~= 'table' then return false end

    local Player = QBCore.Functions.GetPlayer(src)
    local playerLicense = Player and Player.PlayerData and Player.PlayerData.license or nil
    if type(playerLicense) == 'string' and allowed[playerLicense] then
        return true
    end

    local identifiers = GetPlayerIdentifiers(src)
    for i = 1, #identifiers do
        if allowed[identifiers[i]] then
            return true
        end
    end

    return false
end

local function hasAdminAccess(src)
    for _, perm in ipairs(Config.PermissionLevels or {}) do
        if QBCore.Functions.HasPermission(src, perm) then
            return true
        end
    end

    if Config.AcePermission and IsPlayerAceAllowed(src, Config.AcePermission) then
        return true
    end

    if hasAllowedLicense(src) then
        return true
    end

    return false
end

local function isAllowedVehicle(data)
    if type(data) ~= 'table' then return false end
    if type(data.model) ~= 'string' then return false end
    if type(data.category) ~= 'string' then return false end
    if not Config.AllowedCategories[data.category] then return false end
    if not Config.IncludeHidden and data.hideFromShop then return false end
    if not Config.IncludeShopNone and data.shop == 'none' then return false end
    local price = tonumber(data.price)
    if not price or price < 0 then return false end
    return true
end

local function buildVehicleMenuData()
    local vehicles = {}
    local categoryCounts = {}

    for _, data in pairs(QBCore.Shared.Vehicles or {}) do
        if isAllowedVehicle(data) then
            local row = {
                model = data.model,
                name = data.name or data.model,
                brand = data.brand or 'unknown',
                price = math.floor(tonumber(data.price) or 0),
                category = data.category,
                type = data.type or 'automobile',
                shop = data.shop or 'unknown',
                realMoneyOnly = data.realMoneyOnly == true
            }
            vehicles[#vehicles + 1] = row
            categoryCounts[row.category] = (categoryCounts[row.category] or 0) + 1
        end
    end

    table.sort(vehicles, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        if a.brand ~= b.brand then return a.brand < b.brand end
        return a.name < b.name
    end)

    local categories = {}
    for category, count in pairs(categoryCounts) do
        categories[#categories + 1] = {
            name = category,
            count = count
        }
    end
    table.sort(categories, function(a, b)
        return a.name < b.name
    end)

    return vehicles, categories
end

local function generatePlate()
    local plate = (QBCore.Shared.RandomInt(1) .. QBCore.Shared.RandomStr(2) .. QBCore.Shared.RandomInt(3) .. QBCore.Shared.RandomStr(2)):upper()
    local exists = MySQL.scalar.await('SELECT plate FROM player_vehicles WHERE plate = ?', { plate })
    if exists then
        return generatePlate()
    end
    return plate
end

local function findVehicleByModel(modelName)
    if type(modelName) ~= 'string' then return nil end
    local modelLower = string.lower(modelName)

    local direct = QBCore.Shared.Vehicles[modelLower]
    if direct and isAllowedVehicle(direct) then
        return direct
    end

    for _, data in pairs(QBCore.Shared.Vehicles or {}) do
        if type(data) == 'table' and type(data.model) == 'string' then
            if string.lower(data.model) == modelLower and isAllowedVehicle(data) then
                return data
            end
        end
    end

    return nil
end

lib.callback.register('hh_admin_carmenu:server:getMenuData', function(source)
    if not hasAdminAccess(source) then
        return {
            ok = false,
            message = 'You do not have permission to use this menu.'
        }
    end

    local vehicles, categories = buildVehicleMenuData()
    return {
        ok = true,
        vehicles = vehicles,
        categories = categories
    }
end)

RegisterNetEvent('hh_admin_carmenu:server:purchaseVehicle', function(modelName)
    local src = source
    if not hasAdminAccess(src) then return end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local vehicle = findVehicleByModel(modelName)
    if not vehicle then
        TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error', 'Vehicle is not available in this menu.')
        return
    end

    local price = math.floor(tonumber(vehicle.price) or 0)
    if price < 0 then price = 0 end

    local cash = tonumber(Player.PlayerData.money.cash) or 0
    local bank = tonumber(Player.PlayerData.money.bank) or 0

    local accountUsed
    if cash >= price then
        if not Player.Functions.RemoveMoney('cash', price, Config.PaymentReason or 'admin-custom-car-purchase') then
            TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error', 'Could not charge cash for this purchase.')
            return
        end
        accountUsed = 'cash'
    elseif bank >= price then
        if not Player.Functions.RemoveMoney('bank', price, Config.PaymentReason or 'admin-custom-car-purchase') then
            TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error', 'Could not charge bank for this purchase.')
            return
        end
        accountUsed = 'bank'
    else
        TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error', ('Not enough money. Need $%d (cash or bank).'):format(price))
        return
    end

    local model = vehicle.model
    local plate = generatePlate()

    PendingPurchases[src] = {
        model = model,
        plate = plate,
        price = price,
        accountUsed = accountUsed
    }

    TriggerClientEvent('hh_admin_carmenu:client:spawnPurchasedVehicle', src, model, plate, price, accountUsed)
end)

RegisterNetEvent('hh_admin_carmenu:server:finalizePurchase', function(modelName, plate, props)
    local src = source
    if not hasAdminAccess(src) then return end

    local pending = PendingPurchases[src]
    if not pending then return end

    local model = type(modelName) == 'string' and string.lower(modelName) or ''
    local pendingModel = string.lower(pending.model or '')
    local pendingPlate = pending.plate or ''
    if model ~= pendingModel or plate ~= pendingPlate then
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        PendingPurchases[src] = nil
        return
    end

    local hash = GetHashKey(pending.model)
    local inserted = MySQL.insert.await(
        'INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state, fuel, engine, body) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        {
            Player.PlayerData.license,
            Player.PlayerData.citizenid,
            pending.model,
            hash,
            json.encode(props or {}),
            pending.plate,
            Config.DefaultGarage or 'pillboxgarage',
            0,
            100,
            1000,
            1000
        }
    )

    if not inserted then
        Player.Functions.AddMoney(pending.accountUsed, pending.price, 'admin-custom-car-refund')
        TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error', 'Vehicle purchase failed to save. Refunded automatically.')
        PendingPurchases[src] = nil
        return
    end

    TriggerClientEvent('vehiclekeys:client:SetOwner', src, pending.plate)
    TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'success',
        ('Purchased %s for $%d from %s'):format(pending.model, pending.price, pending.accountUsed))

    PendingPurchases[src] = nil
end)

RegisterNetEvent('hh_admin_carmenu:server:purchaseFailed', function(modelName, plate, reason)
    local src = source
    if not hasAdminAccess(src) then return end

    local pending = PendingPurchases[src]
    if not pending then return end

    local model = type(modelName) == 'string' and string.lower(modelName) or ''
    local pendingModel = string.lower(pending.model or '')
    local pendingPlate = pending.plate or ''
    if model ~= pendingModel or plate ~= pendingPlate then
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if Player then
        Player.Functions.AddMoney(pending.accountUsed, pending.price, 'admin-custom-car-refund')
    end

    TriggerClientEvent('hh_admin_carmenu:client:notify', src, 'error',
        ('Purchase failed (%s). Refunded %s %d.'):format(reason or 'spawn-error', pending.accountUsed, pending.price))
    PendingPurchases[src] = nil
end)

AddEventHandler('playerDropped', function()
    PendingPurchases[source] = nil
end)
