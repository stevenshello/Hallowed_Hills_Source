local QBCore = exports['qb-core']:GetCoreObject()
local Stations = {}
local FuelSessions = {}
local ActiveDeliveries = {}

local function dbg(message, ...)
    if not Config.Debug then return end
    print(('[HH_fuel] ' .. message):format(...))
end

local function roundMoney(value)
    return math.floor((tonumber(value) or 0) * 100 + 0.5) / 100
end

local function trim(value)
    return (tostring(value or ''):gsub('^%s*(.-)%s*$', '%1'))
end

local function notify(source, text, ntype)
    TriggerClientEvent('QBCore:Notify', source, text, ntype or 'primary')
end

local function playerNear(source, coords, distance)
    local ped = GetPlayerPed(source)
    if ped <= 0 then return false end
    return #(GetEntityCoords(ped) - coords) <= distance
end

local function stationDef(stationId)
    return Stations[stationId]
end

local function stationRow(stationId)
    return MySQL.single.await('SELECT * FROM hh_fuel_stations WHERE station_id = ?', { stationId })
end

local stockColumns = {
    regular = 'stock_regular', plus = 'stock_plus', premium = 'stock_premium', diesel = 'stock_diesel', electric = 'stock_electric'
}
local priceColumns = {
    regular = 'price_regular', plus = 'price_plus', premium = 'price_premium', diesel = 'price_diesel', electric = 'price_electric'
}

local function validFuelType(fuelType)
    return Config.FuelTypes[fuelType] ~= nil
end

local function isOwner(Player, row)
    return Player and row and row.owner_citizenid and row.owner_citizenid == Player.PlayerData.citizenid
end

local function getDiscount(Player)
    if not Player or not Player.PlayerData.job then return 0 end
    local job = Player.PlayerData.job
    if job.onduty == false then return 0 end
    return tonumber(Config.JobDiscounts[job.name]) or 0
end

local function stationClientData(row, definition, Player)
    local owned = row.owner_citizenid ~= nil and row.owner_citizenid ~= ''
    local owner = isOwner(Player, row)
    local stock = {}
    local capacity = {}
    local prices = {}
    for fuelType, fuel in pairs(Config.FuelTypes) do
        stock[fuelType] = tonumber(row[stockColumns[fuelType]]) or 0
        capacity[fuelType] = tonumber(Config.Ownership.capacity[fuelType]) or 0
        prices[fuelType] = tonumber(row[priceColumns[fuelType]]) or fuel.defaultPrice
        if not owned and Config.Ownership.unownedSupplyUnlimited then
            stock[fuelType] = -1
        end
    end
    return {
        id = definition.id,
        label = definition.label,
        owned = owned,
        owner = owner,
        ownerName = row.owner_name or 'City Supply',
        purchasePrice = tonumber(row.purchase_price) or Config.Ownership.purchasePrice,
        balance = tonumber(row.business_balance) or 0,
        totalRevenue = tonumber(row.total_revenue) or 0,
        stock = stock,
        capacity = capacity,
        prices = prices,
        fuelTypes = Config.FuelTypes,
        deliverySizes = Config.Delivery.deliverySizes,
        activeDelivery = ActiveDeliveries[Player.PlayerData.citizenid],
    }
end

local function logTransaction(stationId, citizenid, kind, fuelType, litres, amount, description)
    MySQL.insert.await([[
        INSERT INTO hh_fuel_transactions (station_id, citizenid, transaction_type, fuel_type, litres, amount, description)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    ]], { stationId, citizenid, kind, fuelType, litres or 0, amount or 0, description or '' })
end

local function hasOwnedVehiclePlate(plate)
    if Config.SaveAllVehicleFuelTypes then return true end
    local result = MySQL.scalar.await('SELECT plate FROM player_vehicles WHERE TRIM(plate) = ? LIMIT 1', { trim(plate) })
    return result ~= nil
end

local function saveFuelType(plate, fuelType)
    plate = trim(plate)
    if plate == '' or not validFuelType(fuelType) then return end
    if not hasOwnedVehiclePlate(plate) then return end
    MySQL.insert.await([[
        INSERT INTO hh_vehicle_fuel_types (plate, fuel_type) VALUES (?, ?)
        ON DUPLICATE KEY UPDATE fuel_type = VALUES(fuel_type), updated_at = CURRENT_TIMESTAMP
    ]], { plate, fuelType })
end

local function setupDatabase()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_fuel_stations (
            station_id VARCHAR(50) NOT NULL PRIMARY KEY,
            label VARCHAR(100) NOT NULL,
            owner_citizenid VARCHAR(64) NULL,
            owner_name VARCHAR(100) NULL,
            purchase_price DECIMAL(12,2) NOT NULL DEFAULT 250000.00,
            business_balance DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            total_revenue DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            stock_regular DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            stock_plus DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            stock_premium DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            stock_diesel DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            stock_electric DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            price_regular DECIMAL(8,2) NOT NULL DEFAULT 1.55,
            price_plus DECIMAL(8,2) NOT NULL DEFAULT 1.69,
            price_premium DECIMAL(8,2) NOT NULL DEFAULT 1.98,
            price_diesel DECIMAL(8,2) NOT NULL DEFAULT 1.49,
            price_electric DECIMAL(8,2) NOT NULL DEFAULT 0.85,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_fuel_transactions (
            id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
            station_id VARCHAR(50) NOT NULL,
            citizenid VARCHAR(64) NULL,
            transaction_type VARCHAR(32) NOT NULL,
            fuel_type VARCHAR(24) NULL,
            litres DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
            description VARCHAR(255) NULL,
            created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_hh_fuel_transaction_station (station_id)
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_fuel_deliveries (
            id INT NOT NULL AUTO_INCREMENT PRIMARY KEY,
            station_id VARCHAR(50) NOT NULL,
            citizenid VARCHAR(64) NOT NULL,
            fuel_type VARCHAR(24) NOT NULL,
            litres DECIMAL(12,2) NOT NULL,
            wholesale_total DECIMAL(12,2) NOT NULL,
            payment_source VARCHAR(20) NOT NULL,
            status VARCHAR(20) NOT NULL DEFAULT 'ordered',
            ordered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            loaded_at TIMESTAMP NULL,
            completed_at TIMESTAMP NULL,
            INDEX idx_hh_fuel_delivery_station (station_id),
            INDEX idx_hh_fuel_delivery_citizen (citizenid)
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hh_vehicle_fuel_types (
            plate VARCHAR(16) NOT NULL PRIMARY KEY,
            fuel_type VARCHAR(24) NOT NULL,
            updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])
    for _, definition in ipairs(Config.Stations) do
        MySQL.insert.await([[
            INSERT IGNORE INTO hh_fuel_stations
            (station_id, label, purchase_price, stock_regular, stock_plus, stock_premium, stock_diesel, stock_electric,
             price_regular, price_plus, price_premium, price_diesel, price_electric)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ]], {
            definition.id, definition.label, Config.Ownership.purchasePrice,
            Config.Ownership.startingStock.regular, Config.Ownership.startingStock.plus, Config.Ownership.startingStock.premium,
            Config.Ownership.startingStock.diesel, Config.Ownership.startingStock.electric,
            Config.FuelTypes.regular.defaultPrice, Config.FuelTypes.plus.defaultPrice, Config.FuelTypes.premium.defaultPrice,
            Config.FuelTypes.diesel.defaultPrice, Config.FuelTypes.electric.defaultPrice
        })
    end
    print(('^5[HH_fuel]^7 Ready: seeded %s fuel stations with owned-inventory support.'):format(#Config.Stations))
end

CreateThread(function()
    for _, definition in ipairs(Config.Stations) do Stations[definition.id] = definition end
    MySQL.ready(setupDatabase)
end)

QBCore.Functions.CreateCallback('HH_fuel:server:getFuelMenu', function(source, cb, request)
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = request and stationDef(request.stationId)
    if not Player or not definition or not playerNear(source, definition.coords, definition.radius + 8.0) then return cb(nil) end
    local row = stationRow(definition.id)
    if not row then return cb(nil) end

    local currentFuel = tonumber(request.currentFuel) or 0
    local tankSize = math.min(math.max(tonumber(request.tankSize) or 60, 1), 500)
    local maximum = math.max(0, math.floor((tankSize - currentFuel) * 10) / 10)
    local isElectric = request.isElectric == true
    local plate = trim(request.plate)
    FuelSessions[source] = {
        stationId = definition.id, expires = os.time() + 120, maximum = maximum, isElectric = isElectric,
        plate = plate, vehicleNetId = tonumber(request.vehicleNetId) or 0
    }
    local data = stationClientData(row, definition, Player)
    data.maximum = maximum
    data.currentFuel = currentFuel
    data.tankSize = tankSize
    data.isElectric = isElectric
    data.discount = getDiscount(Player)
    cb(data)
end)

QBCore.Functions.CreateCallback('HH_fuel:server:getStationMenu', function(source, cb, stationId)
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = stationDef(stationId)
    if not Player or not definition or not playerNear(source, definition.coords, definition.radius + 5.0) then return cb(nil) end
    local row = stationRow(stationId)
    if not row then return cb(nil) end
    cb(stationClientData(row, definition, Player))
end)

RegisterNetEvent('HH_fuel:server:purchaseFuel', function(data)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local session = FuelSessions[source]
    if not Player or not session or session.expires < os.time() then return notify(source, 'Fuel session expired. Open the pump again.', 'error') end
    local definition = stationDef(session.stationId)
    if not definition or not playerNear(source, definition.coords, definition.radius + 8.0) then return notify(source, 'You are too far away from the pump.', 'error') end

    local fuelType = tostring(data.fuelType or '')
    local account = tostring(data.account or '')
    local litres = math.floor((tonumber(data.litres) or 0) * 10) / 10
    if not validFuelType(fuelType) or not Config.Accounts[account] or litres <= 0 or litres > session.maximum + 0.05 then
        return notify(source, 'Invalid fuel purchase.', 'error')
    end
    if session.isElectric and fuelType ~= 'electric' then return notify(source, 'This charger only supplies electricity.', 'error') end
    if not session.isElectric and fuelType == 'electric' then return notify(source, 'Use an electric charger for that vehicle.', 'error') end

    local vehicle = session.vehicleNetId > 0 and NetworkGetEntityFromNetworkId(session.vehicleNetId) or 0
    if vehicle == 0 or not DoesEntityExist(vehicle) or #(GetEntityCoords(GetPlayerPed(source)) - GetEntityCoords(vehicle)) > 12.0 then
        return notify(source, 'Keep the vehicle beside the pump while refueling.', 'error')
    end
    local row = stationRow(session.stationId)
    if not row then return end
    local owned = row.owner_citizenid ~= nil and row.owner_citizenid ~= ''
    local price = tonumber(row[priceColumns[fuelType]]) or Config.FuelTypes[fuelType].defaultPrice
    local discount = getDiscount(Player)
    local total = roundMoney(litres * price * (1.0 - discount / 100.0))
    if (Player.PlayerData.money[account] or 0) < total then return notify(source, 'Not enough money for this fuel purchase.', 'error') end

    if owned then
        local stockColumn = stockColumns[fuelType]
        local changed = MySQL.update.await(('UPDATE hh_fuel_stations SET %s = %s - ?, business_balance = business_balance + ?, total_revenue = total_revenue + ? WHERE station_id = ? AND %s >= ?'):format(stockColumn, stockColumn, stockColumn),
            { litres, total, total, session.stationId, litres })
        if changed == 0 then return notify(source, 'That fuel type is out of stock.', 'error') end
    end
    if not Player.Functions.RemoveMoney(account, total, 'HH fuel purchase') then
        if owned then
            local col = stockColumns[fuelType]
            MySQL.update.await(('UPDATE hh_fuel_stations SET %s = %s + ?, business_balance = business_balance - ?, total_revenue = total_revenue - ? WHERE station_id = ?'):format(col, col), { litres, total, total, session.stationId })
        end
        return notify(source, 'Payment failed.', 'error')
    end

    logTransaction(session.stationId, Player.PlayerData.citizenid, 'sale', fuelType, litres, total, 'Pump sale')
    if fuelType ~= 'electric' then saveFuelType(session.plate, fuelType) end
    TriggerClientEvent('HH_fuel:client:startRefuel', source, {
        litres = litres, fuelType = fuelType, duration = math.max(1000, math.floor(litres * Config.RefuelDurationPerLiter)),
        vehicleNetId = session.vehicleNetId, stationLabel = definition.label
    })
    FuelSessions[source] = nil
end)

RegisterNetEvent('HH_fuel:server:buyJerryCan', function(data)
    if not Config.JerryCan.enabled then return end
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = data and stationDef(data.stationId)
    local account = tostring(data and data.account or '')
    if not Player or not definition or not Config.Accounts[account] or not playerNear(source, definition.coords, definition.radius + 8.0) then return end
    if (Player.PlayerData.money[account] or 0) < Config.JerryCan.price then return notify(source, 'Not enough money.', 'error') end
    local row = stationRow(definition.id)
    if not row then return end
    local owned = row.owner_citizenid ~= nil and row.owner_citizenid ~= ''
    if owned then
        local changed = MySQL.update.await('UPDATE hh_fuel_stations SET stock_regular = stock_regular - ?, business_balance = business_balance + ?, total_revenue = total_revenue + ? WHERE station_id = ? AND stock_regular >= ?',
            { Config.JerryCan.litres, Config.JerryCan.price, Config.JerryCan.price, definition.id, Config.JerryCan.litres })
        if changed == 0 then return notify(source, 'Regular fuel is out of stock.', 'error') end
    end
    if not Player.Functions.RemoveMoney(account, Config.JerryCan.price, 'HH jerry can') then return notify(source, 'Payment failed.', 'error') end
    local added = false
    if Config.Inventory == 'ox_inventory' and GetResourceState('ox_inventory') == 'started' then
        added = exports.ox_inventory:AddItem(source, Config.JerryCan.item, 1, Config.JerryCan.metadata) ~= false
    else
        added = Player.Functions.AddItem(Config.JerryCan.item, 1, false, Config.JerryCan.metadata)
    end
    if not added then
        Player.Functions.AddMoney(account, Config.JerryCan.price, 'HH jerry can refund')
        if owned then
            MySQL.update.await('UPDATE hh_fuel_stations SET stock_regular = stock_regular + ?, business_balance = business_balance - ?, total_revenue = total_revenue - ? WHERE station_id = ?',
                { Config.JerryCan.litres, Config.JerryCan.price, Config.JerryCan.price, definition.id })
        end
        return notify(source, 'You cannot carry a jerry can right now. Payment refunded.', 'error')
    end
    logTransaction(definition.id, Player.PlayerData.citizenid, 'sale', 'regular', Config.JerryCan.litres, Config.JerryCan.price, 'Jerry can sale')
    notify(source, 'Jerry can purchased.', 'success')
end)

RegisterNetEvent('HH_fuel:server:purchaseStation', function(stationId)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = stationDef(stationId)
    if not Config.Ownership.enabled or not Player or not definition or not playerNear(source, definition.coords, definition.radius + 5.0) then return end
    local price = Config.Ownership.purchasePrice
    if (Player.PlayerData.money.bank or 0) < price then return notify(source, 'You need $' .. price .. ' in your bank to purchase this station.', 'error') end
    local ownerName = (Player.PlayerData.charinfo.firstname or '') .. ' ' .. (Player.PlayerData.charinfo.lastname or '')
    local changed = MySQL.update.await([[UPDATE hh_fuel_stations SET owner_citizenid = ?, owner_name = ?, purchase_price = ?, business_balance = ?,
        stock_regular = ?, stock_plus = ?, stock_premium = ?, stock_diesel = ?, stock_electric = ?
        WHERE station_id = ? AND (owner_citizenid IS NULL OR owner_citizenid = '')]], {
        Player.PlayerData.citizenid, ownerName, price, Config.Ownership.startingBusinessBalance,
        Config.Ownership.startingStock.regular, Config.Ownership.startingStock.plus, Config.Ownership.startingStock.premium,
        Config.Ownership.startingStock.diesel, Config.Ownership.startingStock.electric, stationId
    })
    if changed == 0 then return notify(source, 'This station has already been purchased.', 'error') end
    if not Player.Functions.RemoveMoney('bank', price, 'HH station purchase') then
        MySQL.update.await('UPDATE hh_fuel_stations SET owner_citizenid = NULL, owner_name = NULL WHERE station_id = ? AND owner_citizenid = ?', { stationId, Player.PlayerData.citizenid })
        return notify(source, 'Purchase failed.', 'error')
    end
    logTransaction(stationId, Player.PlayerData.citizenid, 'purchase', nil, 0, -price, 'Station purchased')
    notify(source, 'You now own ' .. definition.label .. '.', 'success')
    TriggerClientEvent('HH_fuel:client:refreshStationMenu', source, stationId)
end)

RegisterNetEvent('HH_fuel:server:setPrices', function(data)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = data and stationDef(data.stationId)
    local row = definition and stationRow(definition.id)
    if not Player or not definition or not isOwner(Player, row) or not playerNear(source, definition.coords, definition.radius + 5.0) then return end
    local values = {}
    for _, fuelType in ipairs({ 'regular', 'plus', 'premium', 'diesel', 'electric' }) do
        local price = tonumber(data.prices and data.prices[fuelType])
        local limits = Config.FuelTypes[fuelType]
        if not price or price < limits.minPrice or price > limits.maxPrice then
            return notify(source, limits.label .. ' price must be between $' .. limits.minPrice .. ' and $' .. limits.maxPrice .. '.', 'error')
        end
        values[#values + 1] = roundMoney(price)
    end
    values[#values + 1] = definition.id
    MySQL.update.await('UPDATE hh_fuel_stations SET price_regular = ?, price_plus = ?, price_premium = ?, price_diesel = ?, price_electric = ? WHERE station_id = ?', values)
    notify(source, 'Pump prices updated.', 'success')
    TriggerClientEvent('HH_fuel:client:refreshStationMenu', source, definition.id)
end)

RegisterNetEvent('HH_fuel:server:withdrawBalance', function(data)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = data and stationDef(data.stationId)
    local row = definition and stationRow(definition.id)
    if not Player or not definition or not isOwner(Player, row) or not playerNear(source, definition.coords, definition.radius + 5.0) then return end
    local amount = roundMoney(tonumber(data.amount) or 0)
    if amount <= 0 or amount > (tonumber(row.business_balance) or 0) then return notify(source, 'Invalid withdrawal amount.', 'error') end
    local changed = MySQL.update.await('UPDATE hh_fuel_stations SET business_balance = business_balance - ? WHERE station_id = ? AND owner_citizenid = ? AND business_balance >= ?',
        { amount, definition.id, Player.PlayerData.citizenid, amount })
    if changed == 0 then return notify(source, 'Withdrawal failed.', 'error') end
    Player.Functions.AddMoney('bank', amount, 'HH station owner withdrawal')
    logTransaction(definition.id, Player.PlayerData.citizenid, 'withdrawal', nil, 0, -amount, 'Owner withdrawal')
    notify(source, ('$%0.2f deposited into your bank.'):format(amount), 'success')
    TriggerClientEvent('HH_fuel:client:refreshStationMenu', source, definition.id)
end)

local function deliverySizeValid(litres)
    for _, value in ipairs(Config.Delivery.deliverySizes) do if tonumber(litres) == value then return true end end
    return false
end

RegisterNetEvent('HH_fuel:server:startDelivery', function(data)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = data and stationDef(data.stationId)
    local row = definition and stationRow(definition.id)
    local fuelType = tostring(data and data.fuelType or '')
    local litres = tonumber(data and data.litres) or 0
    local payment = tostring(data and data.payment or 'business')
    if not Config.Delivery.enabled or not Player or not definition or not isOwner(Player, row) or not playerNear(source, definition.coords, definition.radius + 5.0) then return end
    if ActiveDeliveries[Player.PlayerData.citizenid] then return notify(source, 'You already have an active fuel delivery.', 'error') end
    if fuelType == 'electric' or not validFuelType(fuelType) or not deliverySizeValid(litres) then return notify(source, 'Invalid tanker order.', 'error') end
    local currentStock = tonumber(row[stockColumns[fuelType]]) or 0
    local capacity = tonumber(Config.Ownership.capacity[fuelType]) or 0
    if currentStock + litres > capacity then return notify(source, 'This delivery would overflow the storage tank.', 'error') end
    local total = roundMoney(Config.FuelTypes[fuelType].wholesale * litres)
    if payment == 'business' then
        local changed = MySQL.update.await('UPDATE hh_fuel_stations SET business_balance = business_balance - ? WHERE station_id = ? AND owner_citizenid = ? AND business_balance >= ?',
            { total, definition.id, Player.PlayerData.citizenid, total })
        if changed == 0 then return notify(source, 'The business does not have enough funds.', 'error') end
    elseif payment == 'bank' then
        if not Player.Functions.RemoveMoney('bank', total, 'HH wholesale fuel order') then return notify(source, 'Not enough bank funds.', 'error') end
    else
        return notify(source, 'Invalid payment source.', 'error')
    end
    local deliveryId = MySQL.insert.await([[INSERT INTO hh_fuel_deliveries (station_id, citizenid, fuel_type, litres, wholesale_total, payment_source, status)
        VALUES (?, ?, ?, ?, ?, ?, 'ordered')]], { definition.id, Player.PlayerData.citizenid, fuelType, litres, total, payment })
    ActiveDeliveries[Player.PlayerData.citizenid] = {
        id = deliveryId, stationId = definition.id, stationLabel = definition.label, fuelType = fuelType, litres = litres,
        total = total, payment = payment, loaded = false, loadedAt = 0
    }
    logTransaction(definition.id, Player.PlayerData.citizenid, 'wholesale_order', fuelType, litres, -total, 'Tanker order')
    TriggerClientEvent('HH_fuel:client:startDelivery', source, ActiveDeliveries[Player.PlayerData.citizenid])
    notify(source, 'Fuel order placed. Collect your tanker at ' .. Config.Delivery.depotLabel .. '.', 'success')
end)

RegisterNetEvent('HH_fuel:server:loadDelivery', function(deliveryId, truckNetId, trailerNetId)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local delivery = Player and ActiveDeliveries[Player.PlayerData.citizenid]
    if not delivery or delivery.id ~= tonumber(deliveryId) then return end
    if not playerNear(source, Config.Delivery.pickup, 18.0) then return notify(source, 'Bring the tanker to the loading point.', 'error') end
    local truck = NetworkGetEntityFromNetworkId(tonumber(truckNetId) or 0)
    local trailer = NetworkGetEntityFromNetworkId(tonumber(trailerNetId) or 0)
    if truck == 0 or trailer == 0 or not DoesEntityExist(truck) or not DoesEntityExist(trailer) then return notify(source, 'The delivery truck and tanker must be present.', 'error') end
    local pedCoords = GetEntityCoords(GetPlayerPed(source))
    if #(pedCoords - GetEntityCoords(truck)) > 20.0 or #(pedCoords - GetEntityCoords(trailer)) > 30.0 then return notify(source, 'Keep the tanker at the loading point.', 'error') end
    if GetEntityModel(truck) ~= joaat(Config.Delivery.vehicleModel) or GetEntityModel(trailer) ~= joaat(Config.Delivery.trailerModel) then return notify(source, 'Incorrect delivery vehicle.', 'error') end
    local alreadyLoaded = delivery.loaded
    delivery.loaded = true
    delivery.loadedAt = alreadyLoaded and delivery.loadedAt or os.time()
    delivery.truckNetId = tonumber(truckNetId) or 0
    delivery.trailerNetId = tonumber(trailerNetId) or 0
    if not alreadyLoaded then
        MySQL.update.await("UPDATE hh_fuel_deliveries SET status = 'loaded', loaded_at = CURRENT_TIMESTAMP WHERE id = ? AND citizenid = ?", { delivery.id, Player.PlayerData.citizenid })
    end
    TriggerClientEvent('HH_fuel:client:deliveryLoaded', source, delivery)
    notify(source, (alreadyLoaded and 'Tanker reconnected. Deliver %s L of %s to %s.' or 'Loaded %s L of %s. Deliver it to %s.'):format(delivery.litres, Config.FuelTypes[delivery.fuelType].label, delivery.stationLabel), 'success')
end)

RegisterNetEvent('HH_fuel:server:completeDelivery', function(deliveryId)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local delivery = Player and ActiveDeliveries[Player.PlayerData.citizenid]
    if not delivery or delivery.id ~= tonumber(deliveryId) or not delivery.loaded then return end
    local definition = stationDef(delivery.stationId)
    if not definition or not playerNear(source, definition.coords, definition.radius + 10.0) then return notify(source, 'Bring the tanker to your station before unloading.', 'error') end
    if os.time() - delivery.loadedAt < Config.Delivery.minimumTravelSeconds then return notify(source, 'The delivery route has not been completed yet.', 'error') end
    local trailer = NetworkGetEntityFromNetworkId(delivery.trailerNetId or 0)
    if trailer == 0 or not DoesEntityExist(trailer) or #(GetEntityCoords(GetPlayerPed(source)) - GetEntityCoords(trailer)) > 35.0 then
        return notify(source, 'Your fuel tanker must be present to unload.', 'error')
    end
    local col = stockColumns[delivery.fuelType]
    local capacity = Config.Ownership.capacity[delivery.fuelType]
    local changed = MySQL.update.await(('UPDATE hh_fuel_stations SET %s = LEAST(%s + ?, ?) WHERE station_id = ? AND owner_citizenid = ?'):format(col, col),
        { delivery.litres, capacity, definition.id, Player.PlayerData.citizenid })
    if changed == 0 then return notify(source, 'Unable to unload that delivery.', 'error') end
    MySQL.update.await("UPDATE hh_fuel_deliveries SET status = 'completed', completed_at = CURRENT_TIMESTAMP WHERE id = ?", { delivery.id })
    logTransaction(definition.id, Player.PlayerData.citizenid, 'delivery_completed', delivery.fuelType, delivery.litres, 0, 'Fuel delivered')
    ActiveDeliveries[Player.PlayerData.citizenid] = nil
    TriggerClientEvent('HH_fuel:client:deliveryComplete', source, delivery)
    notify(source, ('Delivered %s L of %s to %s.'):format(delivery.litres, Config.FuelTypes[delivery.fuelType].label, definition.label), 'success')
end)

RegisterNetEvent('HH_fuel:server:purchaseElectricUtility', function(data)
    local source = source
    local Player = QBCore.Functions.GetPlayer(source)
    local definition = data and stationDef(data.stationId)
    local row = definition and stationRow(definition.id)
    local litres = tonumber(data and data.litres) or 0
    local payment = tostring(data and data.payment or 'business')
    if not Player or not definition or not isOwner(Player, row) or litres <= 0 or not playerNear(source, definition.coords, definition.radius + 5.0) then return end
    if not deliverySizeValid(litres) then return notify(source, 'Invalid utility supply amount.', 'error') end
    if (tonumber(row.stock_electric) or 0) + litres > Config.Ownership.capacity.electric then return notify(source, 'Electric reserve would overflow.', 'error') end
    local total = roundMoney(Config.FuelTypes.electric.wholesale * litres)
    if payment == 'business' then
        local changed = MySQL.update.await('UPDATE hh_fuel_stations SET business_balance = business_balance - ? WHERE station_id = ? AND owner_citizenid = ? AND business_balance >= ?', { total, definition.id, Player.PlayerData.citizenid, total })
        if changed == 0 then return notify(source, 'The business does not have enough funds.', 'error') end
    elseif payment == 'bank' then
        if not Player.Functions.RemoveMoney('bank', total, 'HH station utility purchase') then return notify(source, 'Not enough bank funds.', 'error') end
    else return end
    MySQL.update.await('UPDATE hh_fuel_stations SET stock_electric = LEAST(stock_electric + ?, ?) WHERE station_id = ?', { litres, Config.Ownership.capacity.electric, definition.id })
    logTransaction(definition.id, Player.PlayerData.citizenid, 'utility_supply', 'electric', litres, -total, 'Electric utility restock')
    notify(source, 'Electric charger reserve funded.', 'success')
    TriggerClientEvent('HH_fuel:client:refreshStationMenu', source, definition.id)
end)

QBCore.Functions.CreateCallback('HH_fuel:server:getActiveDelivery', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb(nil) end
    local citizenid = Player.PlayerData.citizenid
    if ActiveDeliveries[citizenid] then return cb(ActiveDeliveries[citizenid]) end
    local row = MySQL.single.await([[SELECT d.*, UNIX_TIMESTAMP(d.loaded_at) AS loaded_unix, s.label AS station_label
        FROM hh_fuel_deliveries d JOIN hh_fuel_stations s ON s.station_id = d.station_id
        WHERE d.citizenid = ? AND d.status IN ('ordered', 'loaded') ORDER BY d.id DESC LIMIT 1]], { citizenid })
    if not row then return cb(nil) end
    ActiveDeliveries[citizenid] = {
        id = row.id, stationId = row.station_id, stationLabel = row.station_label, fuelType = row.fuel_type,
        litres = tonumber(row.litres), total = tonumber(row.wholesale_total), payment = row.payment_source,
        loaded = row.status == 'loaded', loadedAt = tonumber(row.loaded_unix) or 0
    }
    cb(ActiveDeliveries[citizenid])
end)

QBCore.Functions.CreateCallback('HH_fuel:server:getVehicleFuelType', function(_, cb, plate)
    plate = trim(plate)
    local fuelType = MySQL.scalar.await('SELECT fuel_type FROM hh_vehicle_fuel_types WHERE plate = ?', { plate })
    cb(fuelType)
end)

AddEventHandler('playerDropped', function()
    FuelSessions[source] = nil
end)

QBCore.Commands.Add('hhresetstation', 'Reset a fuel station owner and inventory (Admin)', { { name = 'station', help = 'gas_station_1' } }, true, function(source, args)
    local stationId = tostring(args[1] or '')
    if not Stations[stationId] then return notify(source, 'Invalid station ID.', 'error') end
    MySQL.update.await([[UPDATE hh_fuel_stations SET owner_citizenid=NULL, owner_name=NULL, business_balance=0,
        stock_regular=?, stock_plus=?, stock_premium=?, stock_diesel=?, stock_electric=? WHERE station_id=?]], {
        Config.Ownership.startingStock.regular, Config.Ownership.startingStock.plus, Config.Ownership.startingStock.premium,
        Config.Ownership.startingStock.diesel, Config.Ownership.startingStock.electric, stationId
    })
    notify(source, stationId .. ' reset.', 'success')
end, 'admin')
