-- Variables
local QBCore = exports['qb-core']:GetCoreObject()
local financetimer = {}

-- Talent checks (server-side, using HH_talenttree export if present)
local function HasTalent(src, fullPath, requiredLevel)
    if GetResourceState("HH_talenttree") ~= "started" then
        return true
    end
    if exports["HH_talenttree"] and exports["HH_talenttree"].HasTalent then
        return exports["HH_talenttree"]:HasTalent(src, fullPath, requiredLevel or 1) == true
    end
    return true
end

local function IsNearAirShop(src)
    local shop = Config and Config.Shops and Config.Shops["air"]
    if not shop or not shop.Location then
        return false
    end
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return false
    end
    local coords = GetEntityCoords(ped)
    return #(coords - shop.Location) < 200.0
end

local function CanUseAirShop(src)
    if not IsNearAirShop(src) then
        return true
    end
    return HasTalent(src, "civilian.air_1", 1)
end

local vehicleTypes = { -- https://docs.fivem.net/natives/?_0xA273060E
    motorcycles = 'bike',
    boats = 'boat',
    helicopters = 'heli',
    planes = 'plane',
    submarines = 'submarine',
    trailer = 'trailer',
    train = 'train'
}

local vehShopDebugEnabled = GetConvarInt('qb_vehicleshop_debug', 1) == 1

local function IsVehicleInShop(shopField, shopName)
    if type(shopField) == 'string' then
        return shopField == shopName
    end
    if type(shopField) == 'table' then
        for _, v in pairs(shopField) do
            if v == shopName then
                return true
            end
        end
    end
    return false
end

local function BuildKnownShopSummary(knownShops)
    local list = {}
    for shopName, count in pairs(knownShops) do
        list[#list + 1] = { shop = shopName, count = count }
    end
    table.sort(list, function(a, b)
        if a.count == b.count then
            return a.shop < b.shop
        end
        return a.count > b.count
    end)

    local top = {}
    local max = math.min(#list, 8)
    for i = 1, max do
        top[#top + 1] = ('%s=%d'):format(list[i].shop, list[i].count)
    end
    return table.concat(top, ', ')
end

local function ScanVehiclesForShop(shopName, make, category)
    local stats = {
        total = 0,
        invalidEntry = 0,
        missingShop = 0,
        invalidShopType = 0,
        shopMatched = 0,
        makeFiltered = 0,
        categoryFiltered = 0,
        finalMatches = 0,
        sampleMatches = {},
        knownShops = {}
    }

    for model, v in pairs(QBCore.Shared.Vehicles or {}) do
        stats.total = stats.total + 1
        if type(v) ~= 'table' then
            stats.invalidEntry = stats.invalidEntry + 1
        else
            local shopField = v.shop
            if shopField == nil then
                stats.missingShop = stats.missingShop + 1
            elseif type(shopField) == 'string' then
                stats.knownShops[shopField] = (stats.knownShops[shopField] or 0) + 1
            elseif type(shopField) == 'table' then
                for _, entry in pairs(shopField) do
                    if type(entry) == 'string' and entry ~= '' then
                        stats.knownShops[entry] = (stats.knownShops[entry] or 0) + 1
                    end
                end
            else
                stats.invalidShopType = stats.invalidShopType + 1
            end

            if IsVehicleInShop(shopField, shopName) then
                stats.shopMatched = stats.shopMatched + 1
                if make and make ~= '' and v.brand ~= make then
                    stats.makeFiltered = stats.makeFiltered + 1
                elseif category and category ~= '' and v.category ~= category then
                    stats.categoryFiltered = stats.categoryFiltered + 1
                else
                    stats.finalMatches = stats.finalMatches + 1
                    if #stats.sampleMatches < 6 then
                        local brand = tostring(v.brand or 'n/a')
                        local cat = tostring(v.category or 'n/a')
                        stats.sampleMatches[#stats.sampleMatches + 1] = ('%s(%s/%s)'):format(model, brand, cat)
                    end
                end
            end
        end
    end

    stats.knownShopsSummary = BuildKnownShopSummary(stats.knownShops)
    return stats
end

local function LogVehicleShopDebug(src, payload)
    if not vehShopDebugEnabled then return end

    local stage = tostring(payload and payload.stage or 'unknown')
    local shopName = tostring(payload and payload.shop or '')
    local make = tostring(payload and payload.make or '')
    local category = tostring(payload and payload.category or '')
    local stats = ScanVehiclesForShop(shopName, make, category)

    print(('[qb-vehicleshop debug] src=%s stage=%s shop=%s make=%s category=%s total=%d matchedShop=%d final=%d missingShop=%d invalidShopType=%d makeFiltered=%d categoryFiltered=%d'):format(
        src,
        stage,
        shopName ~= '' and shopName or '<empty>',
        make ~= '' and make or '<none>',
        category ~= '' and category or '<none>',
        stats.total,
        stats.shopMatched,
        stats.finalMatches,
        stats.missingShop,
        stats.invalidShopType,
        stats.makeFiltered,
        stats.categoryFiltered
    ))

    if stats.finalMatches == 0 then
        if shopName == '' then
            print('[qb-vehicleshop debug] reason=insideShop_empty client did not provide a valid shop key')
        elseif stats.shopMatched == 0 then
            print(('[qb-vehicleshop debug] reason=no_shop_matches requestedShop=%s knownShops=%s'):format(
                shopName,
                stats.knownShopsSummary ~= '' and stats.knownShopsSummary or '<none>'
            ))
        elseif make ~= '' and stats.makeFiltered > 0 then
            print(('[qb-vehicleshop debug] reason=make_filter_removed_all make=%s shopMatches=%d'):format(make, stats.shopMatched))
        elseif category ~= '' and stats.categoryFiltered > 0 then
            print(('[qb-vehicleshop debug] reason=category_filter_removed_all category=%s shopMatches=%d'):format(category, stats.shopMatched))
        else
            print('[qb-vehicleshop debug] reason=no_final_matches after filters')
        end
    else
        print(('[qb-vehicleshop debug] sample=%s'):format(table.concat(stats.sampleMatches, ', ')))
    end
end

local function GetVehicleTypeByModel(model)
    local vehicleData = QBCore.Shared.Vehicles[model]
    if not vehicleData then return 'automobile' end
    local category = vehicleData.category
    local vehicleType = vehicleTypes[category]
    return vehicleType or 'automobile'
end

QBCore.Functions.CreateCallback('qb-vehicleshop:server:getSharedVehicles', function(_, cb)
    local vehicles = QBCore.Shared and QBCore.Shared.Vehicles
    if type(vehicles) ~= 'table' then
        print('^1[qb-vehicleshop] Server shared vehicle table is missing (QBCore.Shared.Vehicles).^7')
        cb({})
        return
    end
    cb(vehicles)
end)

QBCore.Functions.CreateCallback('qb-vehicleshop:server:spawnvehicle', function(source, cb, plate, vehicle, coords)
    local src = source
    local sharedVehicle = QBCore.Shared and QBCore.Shared.Vehicles and QBCore.Shared.Vehicles[vehicle]
    local requestedType = sharedVehicle and sharedVehicle.type or GetVehicleTypeByModel(vehicle)
    local modelHash = GetHashKey(vehicle)
    -- These client natives are not available server-side on this runtime.
    -- Validate against the shared vehicle table instead.
    local inCdImage = sharedVehicle ~= nil
    local isVehicleModel = sharedVehicle ~= nil and modelHash ~= 0
    local veh = 0
    local usedType = requestedType or 'automobile'
    local triedTypes = {}

    local function trySpawn(spawnType)
        if not spawnType or spawnType == '' then return false end
        triedTypes[#triedTypes + 1] = spawnType
        local candidate = CreateVehicleServerSetter(modelHash, spawnType, coords.x, coords.y, coords.z, coords.w)
        if candidate and candidate ~= 0 then
            veh = candidate
            usedType = spawnType
            return true
        end
        return false
    end

    if inCdImage and isVehicleModel then
        if not trySpawn(usedType) and usedType ~= 'automobile' then
            trySpawn('automobile')
        end
        if veh == 0 then
            local fallbackTypes = { 'bike', 'boat', 'heli', 'plane', 'submarine', 'trailer', 'train' }
            for _, fallbackType in ipairs(fallbackTypes) do
                if fallbackType ~= usedType and trySpawn(fallbackType) then
                    break
                end
            end
        end
    end

    if not inCdImage or not isVehicleModel then
        if vehShopDebugEnabled then
            print(('[qb-vehicleshop debug] src=%s stage=testDriveSpawn_invalid model=%s hash=%s requestedType=%s sharedVehicle=%s'):format(
                src,
                tostring(vehicle),
                tostring(modelHash),
                tostring(requestedType),
                sharedVehicle and 'true' or 'false'
            ))
        end
    end

    if veh == 0 then
        if vehShopDebugEnabled then
            print(('[qb-vehicleshop debug] src=%s stage=testDriveSpawn_failed model=%s hash=%s requestedType=%s inCdImage=%s isVehicleModel=%s tried=%s'):format(
                src,
                tostring(vehicle),
                tostring(modelHash),
                tostring(requestedType),
                tostring(inCdImage),
                tostring(isVehicleModel),
                #triedTypes > 0 and table.concat(triedTypes, ',') or '<none>'
            ))
        end
        cb(0, {}, plate, {
            ok = false,
            reason = 'spawn_failed',
            model = vehicle,
            requestedType = requestedType,
            inCdImage = inCdImage,
            isVehicleModel = isVehicleModel,
            triedTypes = triedTypes
        })
        return
    end

    local netId = NetworkGetNetworkIdFromEntity(veh)
    if vehShopDebugEnabled then
        print(('[qb-vehicleshop debug] src=%s stage=testDriveSpawn_ok model=%s hash=%s requestedType=%s usedType=%s netId=%s'):format(
            src,
            tostring(vehicle),
            tostring(modelHash),
            tostring(requestedType),
            tostring(usedType),
            tostring(netId)
        ))
    end
    SetVehicleNumberPlateText(veh, plate)
    local vehProps = {}
    local result = MySQL.rawExecute.await('SELECT mods FROM player_vehicles WHERE plate = ?', { plate })
    if result and result[1] then vehProps = json.decode(result[1].mods) end
    cb(netId, vehProps, plate, {
        ok = true,
        model = vehicle,
        requestedType = requestedType,
        usedType = usedType,
        netId = netId
    })
end)

-- Handlers
-- Store game time for player when they load
RegisterNetEvent('qb-vehicleshop:server:addPlayer', function(citizenid)
    financetimer[citizenid] = os.time()
end)

-- Deduct stored game time from player on logout
RegisterNetEvent('qb-vehicleshop:server:removePlayer', function(citizenid)
    if financetimer[citizenid] then
        local playTime = financetimer[citizenid]
        local financetime = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ?', { citizenid })
        for _, v in pairs(financetime) do
            if v.balance >= 1 then
                local newTime = (v.financetime - ((os.time() - playTime) / 60))
                if newTime < 0 then newTime = 0 end
                MySQL.update('UPDATE player_vehicles SET financetime = ? WHERE plate = ?', { math.ceil(newTime), v.plate })
            end
        end
    end
    financetimer[citizenid] = nil
end)

-- Deduct stored game time from player on quit because we can't get citizenid
AddEventHandler('playerDropped', function()
    local src = source
    local license
    for _, v in pairs(GetPlayerIdentifiers(src)) do
        if string.sub(v, 1, string.len('license:')) == 'license:' then
            license = v
        end
    end
    if license then
        local vehicles = MySQL.query.await('SELECT * FROM player_vehicles WHERE license = ?', { license })
        if vehicles then
            for _, v in pairs(vehicles) do
                local playTime = financetimer[v.citizenid]
                if v.balance >= 1 and playTime then
                    local newTime = (v.financetime - ((os.time() - playTime) / 60))
                    if newTime < 0 then newTime = 0 end
                    MySQL.update('UPDATE player_vehicles SET financetime = ? WHERE plate = ?', { math.ceil(newTime), v.plate })
                end
            end
            if vehicles[1] and financetimer[vehicles[1].citizenid] then financetimer[vehicles[1].citizenid] = nil end
        end
    end
end)

-- Functions
local function round(x)
    return x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
end

local function calculateFinance(vehiclePrice, downPayment, paymentamount)
    local balance = vehiclePrice - downPayment
    local vehPaymentAmount = balance / paymentamount
    return round(balance), round(vehPaymentAmount)
end

local function calculateNewFinance(paymentAmount, vehData)
    local newBalance = tonumber(vehData.balance - paymentAmount)
    local minusPayment = vehData.paymentsLeft - 1
    local newPaymentsLeft = newBalance / minusPayment
    local newPayment = newBalance / newPaymentsLeft
    return round(newBalance), round(newPayment), newPaymentsLeft
end

local function GeneratePlate()
    local plate = QBCore.Shared.RandomInt(1) .. QBCore.Shared.RandomStr(2) .. QBCore.Shared.RandomInt(3) .. QBCore.Shared.RandomStr(2)
    local result = MySQL.scalar.await('SELECT plate FROM player_vehicles WHERE plate = ?', { plate })
    if result then
        return GeneratePlate()
    else
        return plate:upper()
    end
end

local function comma_value(amount)
    local formatted = amount
    local k
    while true do
        formatted, k = string.gsub(formatted, '^(-?%d+)(%d%d%d)', '%1,%2')
        if (k == 0) then
            break
        end
    end
    return formatted
end

local function isCreditAvailable()
    return GetResourceState('HH_credit_live') == 'started'
end

local function tryCreditCharge(player, amount, description, metadata)
    if not isCreditAvailable() then
        return false, 'credit_unavailable'
    end

    local citizenid = player.PlayerData and player.PlayerData.citizenid
    if not citizenid then
        return false, 'missing_citizenid'
    end

    local ok, result = exports['HH_credit_live']:ChargeToCredit(citizenid, math.floor(tonumber(amount) or 0), description or 'Vehicle purchase', metadata or {})
    if ok then
        return true, result
    end

    if type(result) == 'string' then
        return false, result
    end

    return false, 'credit_failed'
end

local function removeFundsOrCredit(player, amount, reason, creditDescription, metadata)
    local cost = math.floor(tonumber(amount) or 0)
    if cost <= 0 then
        return true, 'none'
    end

    local cash = player.PlayerData.money['cash'] or 0
    local bank = player.PlayerData.money['bank'] or 0

    if cash >= cost then
        player.Functions.RemoveMoney('cash', cost, reason or 'vehicle-purchase')
        return true, 'cash'
    end

    if bank >= cost then
        player.Functions.RemoveMoney('bank', cost, reason or 'vehicle-purchase')
        return true, 'bank'
    end

    local ok = false
    ok = select(1, tryCreditCharge(player, cost, creditDescription, metadata))
    if ok then
        return true, 'credit'
    end

    return false, 'notenoughmoney'
end

-- Callbacks
QBCore.Functions.CreateCallback('qb-vehicleshop:server:getVehicles', function(source, cb)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if player then
        local vehicles = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ?', { player.PlayerData.citizenid })
        if vehicles[1] then
            cb(vehicles)
        end
    end
end)

-- Events
RegisterNetEvent('qb-vehicleshop:server:debugShopScan', function(payload)
    local src = source
    if type(payload) ~= 'table' then payload = {} end
    LogVehicleShopDebug(src, payload)
end)

RegisterNetEvent('qb-vehicleshop:server:debugClientMenu', function(payload)
    if not vehShopDebugEnabled then return end
    local src = source
    if type(payload) ~= 'table' then payload = {} end

    local stage = tostring(payload.stage or 'unknown')
    local shop = tostring(payload.shop or '')
    local make = tostring(payload.make or '')
    local category = tostring(payload.category or '')
    local built = tonumber(payload.built or 0) or 0
    local total = tonumber(payload.total or 0) or 0
    local sample = tostring(payload.sample or '')

    print(('[qb-vehicleshop debug] src=%s clientMenu stage=%s shop=%s make=%s category=%s built=%d total=%d sample=%s'):format(
        src,
        stage,
        shop ~= '' and shop or '<empty>',
        make ~= '' and make or '<none>',
        category ~= '' and category or '<none>',
        built,
        total,
        sample ~= '' and sample or '<none>'
    ))
end)

RegisterCommand('vehshopdebug', function(source, args)
    local action = string.lower(tostring(args and args[1] or 'status'))
    if action == 'on' then
        vehShopDebugEnabled = true
    elseif action == 'off' then
        vehShopDebugEnabled = false
    end

    local stateText = vehShopDebugEnabled and 'ON' or 'OFF'
    local msg = ('qb-vehicleshop debug is %s. Use /vehshopdebug on|off|status'):format(stateText)
    print(('[qb-vehicleshop debug] %s (requestedBy=%s)'):format(msg, source))
    if source ~= 0 then
        TriggerClientEvent('QBCore:Notify', source, msg, 'primary')
    end
end, false)

-- Brute force vehicle deletion
RegisterNetEvent('qb-vehicleshop:server:deleteVehicle', function(netId)
    local vehicle = NetworkGetEntityFromNetworkId(netId)
    DeleteEntity(vehicle)
end)

-- Sync vehicle for other players
RegisterNetEvent('qb-vehicleshop:server:swapVehicle', function(data)
    local src = source
    TriggerClientEvent('qb-vehicleshop:client:swapVehicle', -1, data)
    Wait(1500)                                                -- let new car spawn
    TriggerClientEvent('qb-vehicleshop:client:homeMenu', src) -- reopen main menu
end)

-- Send customer for test drive
RegisterNetEvent('qb-vehicleshop:server:customTestDrive', function(vehicle, playerid)
    local src = source
    local target = tonumber(playerid)
    if not QBCore.Functions.GetPlayer(target) then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.Invalid_ID'), 'error')
        return
    end
    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target))) < 3 then
        TriggerClientEvent('qb-vehicleshop:client:customTestDrive', target, vehicle)
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.playertoofar'), 'error')
    end
end)

-- Make a finance payment
RegisterNetEvent('qb-vehicleshop:server:financePayment', function(paymentAmount, vehData)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    local cash = player.PlayerData.money['cash']
    local bank = player.PlayerData.money['bank']
    local plate = vehData.vehiclePlate
    paymentAmount = tonumber(paymentAmount)
    local minPayment = tonumber(vehData.paymentAmount)
    local timer = (Config.PaymentInterval * 60)
    local newBalance, newPaymentsLeft, newPayment = calculateNewFinance(paymentAmount, vehData)
    if newBalance > 0 then
        if player and paymentAmount >= minPayment then
            local paid, method = removeFundsOrCredit(
                player,
                paymentAmount,
                'financed vehicle',
                'Vehicle finance payment',
                { resource = 'qb-vehicleshop', plate = plate }
            )
            if paid then
                MySQL.update('UPDATE player_vehicles SET balance = ?, paymentamount = ?, paymentsleft = ?, financetime = ? WHERE plate = ?', { newBalance, newPayment, newPaymentsLeft, timer, plate })
                if method == 'credit' then
                    TriggerClientEvent('QBCore:Notify', src, ('Finance payment charged to credit: $%s'):format(comma_value(paymentAmount)), 'success')
                end
            else
                TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
            end
        else
            TriggerClientEvent('QBCore:Notify', src, Lang:t('error.minimumallowed') .. comma_value(minPayment), 'error')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.overpaid'), 'error')
    end
end)


-- Pay off vehice in full
RegisterNetEvent('qb-vehicleshop:server:financePaymentFull', function(data)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    local cash = player.PlayerData.money['cash']
    local bank = player.PlayerData.money['bank']
    local vehBalance = data.vehBalance
    local vehPlate = data.vehPlate
    if player and vehBalance ~= 0 then
        local paid, method = removeFundsOrCredit(
            player,
            vehBalance,
            'paid off vehicle',
            'Vehicle finance payoff',
            { resource = 'qb-vehicleshop', plate = vehPlate }
        )
        if paid then
            MySQL.update('UPDATE player_vehicles SET balance = ?, paymentamount = ?, paymentsleft = ?, financetime = ? WHERE plate = ?', { 0, 0, 0, 0, vehPlate })
            if method == 'credit' then
                TriggerClientEvent('QBCore:Notify', src, ('Vehicle payoff charged to credit: $%s'):format(comma_value(vehBalance)), 'success')
            end
        else
            TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.alreadypaid'), 'error')
    end
end)

-- Buy public vehicle outright
RegisterNetEvent('qb-vehicleshop:server:buyShowroomVehicle', function(vehicle)
    local src = source
    if not CanUseAirShop(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return
    end
    vehicle = vehicle.buyVehicle
    local pData = QBCore.Functions.GetPlayer(src)
    if not pData then return end
    local cid = pData.PlayerData.citizenid
    local vehiclePrice = QBCore.Shared.Vehicles[vehicle]['price']
    local plate = GeneratePlate()

    local paid, method = removeFundsOrCredit(
        pData,
        vehiclePrice,
        'vehicle-bought-in-showroom',
        'Vehicle purchase at shop',
        { resource = 'qb-vehicleshop', vehicle = vehicle, plate = plate }
    )

    if paid then
        MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state) VALUES (?, ?, ?, ?, ?, ?, ?, ?)', {
            pData.PlayerData.license,
            cid,
            vehicle,
            GetHashKey(vehicle),
            '{}',
            plate,
            'pillboxgarage',
            0
        })
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.purchased'), 'success')
        TriggerClientEvent('qb-vehicleshop:client:buyShowroomVehicle', src, vehicle, plate)
        if method == 'credit' then
            TriggerClientEvent('QBCore:Notify', src, ('Charged to credit: $%s'):format(comma_value(vehiclePrice)), 'success')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
    end
end)

-- Finance public vehicle
RegisterNetEvent('qb-vehicleshop:server:financeVehicle', function(downPayment, paymentAmount, vehicle)
    local src = source
    if not CanUseAirShop(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return
    end
    downPayment = tonumber(downPayment)
    paymentAmount = tonumber(paymentAmount)
    local pData = QBCore.Functions.GetPlayer(src)
    local cid = pData.PlayerData.citizenid
    local vehiclePrice = QBCore.Shared.Vehicles[vehicle]['price']
    local timer = (Config.PaymentInterval * 60)
    local minDown = tonumber(round((Config.MinimumDown / 100) * vehiclePrice))
    if downPayment > vehiclePrice then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notworth'), 'error') end
    if downPayment < minDown then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.downtoosmall'), 'error') end
    if paymentAmount > Config.MaximumPayments then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.exceededmax'), 'error') end
    local plate = GeneratePlate()
    local balance, vehPaymentAmount = calculateFinance(vehiclePrice, downPayment, paymentAmount)

    local paid, method = removeFundsOrCredit(
        pData,
        downPayment,
        'vehicle-bought-in-showroom',
        'Vehicle down payment',
        { resource = 'qb-vehicleshop', vehicle = vehicle, plate = plate }
    )

    if paid then
        MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state, balance, paymentamount, paymentsleft, financetime) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
            pData.PlayerData.license,
            cid,
            vehicle,
            GetHashKey(vehicle),
            '{}',
            plate,
            'pillboxgarage',
            0,
            balance,
            vehPaymentAmount,
            paymentAmount,
            timer
        })
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.purchased'), 'success')
        TriggerClientEvent('qb-vehicleshop:client:buyShowroomVehicle', src, vehicle, plate)
        if method == 'credit' then
            TriggerClientEvent('QBCore:Notify', src, ('Down payment charged to credit: $%s'):format(comma_value(downPayment)), 'success')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
    end
end)

-- Sell vehicle to customer
RegisterNetEvent('qb-vehicleshop:server:sellShowroomVehicle', function(data, playerid)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    local target = QBCore.Functions.GetPlayer(tonumber(playerid))

    if not target then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.Invalid_ID'), 'error')
        return
    end

    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target.PlayerData.source))) < 3 then
        local cid = target.PlayerData.citizenid
        local vehicle = data
        local vehiclePrice = QBCore.Shared.Vehicles[vehicle]['price']
        local commission = round(vehiclePrice * Config.Commission)
        local plate = GeneratePlate()

        local paid, method = removeFundsOrCredit(
            target,
            vehiclePrice,
            'vehicle-bought-in-showroom',
            'Managed vehicle purchase',
            { resource = 'qb-vehicleshop', vehicle = vehicle, plate = plate, salesperson = player.PlayerData.citizenid }
        )

        if paid then
            MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state) VALUES (?, ?, ?, ?, ?, ?, ?, ?)', {
                target.PlayerData.license,
                cid,
                vehicle,
                GetHashKey(vehicle),
                '{}',
                plate,
                'pillboxgarage',
                0
            })
            TriggerClientEvent('qb-vehicleshop:client:buyShowroomVehicle', target.PlayerData.source, vehicle, plate)
            player.Functions.AddMoney('bank', commission, 'vehicle sale commission')
            TriggerClientEvent('QBCore:Notify', src, Lang:t('success.earned_commission', { amount = comma_value(commission) }), 'success')
            exports['qb-banking']:AddMoney(player.PlayerData.job.name, vehiclePrice, 'Vehicle sale')
            TriggerClientEvent('QBCore:Notify', target.PlayerData.source, Lang:t('success.purchased'), 'success')
            if method == 'credit' then
                TriggerClientEvent('QBCore:Notify', target.PlayerData.source, ('Charged to credit: $%s'):format(comma_value(vehiclePrice)), 'success')
            end
        else
            TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.playertoofar'), 'error')
    end
end)

-- Finance vehicle to customer
RegisterNetEvent('qb-vehicleshop:server:sellfinanceVehicle', function(downPayment, paymentAmount, vehicle, playerid)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    local target = QBCore.Functions.GetPlayer(tonumber(playerid))

    if not target then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.Invalid_ID'), 'error')
        return
    end

    if #(GetEntityCoords(GetPlayerPed(src)) - GetEntityCoords(GetPlayerPed(target.PlayerData.source))) < 3 then
        downPayment = tonumber(downPayment)
        paymentAmount = tonumber(paymentAmount)
        local cid = target.PlayerData.citizenid
        local vehiclePrice = QBCore.Shared.Vehicles[vehicle]['price']
        local timer = (Config.PaymentInterval * 60)
        local minDown = tonumber(round((Config.MinimumDown / 100) * vehiclePrice))
        if downPayment > vehiclePrice then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notworth'), 'error') end
        if downPayment < minDown then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.downtoosmall'), 'error') end
        if paymentAmount > Config.MaximumPayments then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.exceededmax'), 'error') end
        local commission = round(vehiclePrice * Config.Commission)
        local plate = GeneratePlate()
        local balance, vehPaymentAmount = calculateFinance(vehiclePrice, downPayment, paymentAmount)

        local paid, method = removeFundsOrCredit(
            target,
            downPayment,
            'vehicle-bought-in-showroom',
            'Managed vehicle down payment',
            { resource = 'qb-vehicleshop', vehicle = vehicle, plate = plate, salesperson = player.PlayerData.citizenid }
        )

        if paid then
            MySQL.insert('INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, garage, state, balance, paymentamount, paymentsleft, financetime) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)', {
                target.PlayerData.license,
                cid,
                vehicle,
                GetHashKey(vehicle),
                '{}',
                plate,
                'pillboxgarage',
                0,
                balance,
                vehPaymentAmount,
                paymentAmount,
                timer
            })
            TriggerClientEvent('qb-vehicleshop:client:buyShowroomVehicle', target.PlayerData.source, vehicle, plate)
            player.Functions.AddMoney('bank', commission, 'vehicle sale commission')
            TriggerClientEvent('QBCore:Notify', src, Lang:t('success.earned_commission', { amount = comma_value(commission) }), 'success')
            exports['qb-banking']:AddMoney(player.PlayerData.job.name, vehiclePrice, 'Vehicle sale')
            TriggerClientEvent('QBCore:Notify', target.PlayerData.source, Lang:t('success.purchased'), 'success')
            if method == 'credit' then
                TriggerClientEvent('QBCore:Notify', target.PlayerData.source, ('Down payment charged to credit: $%s'):format(comma_value(downPayment)), 'success')
            end
        else
            TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notenoughmoney'), 'error')
        end
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.playertoofar'), 'error')
    end
end)

-- Check if payment is due
RegisterNetEvent('qb-vehicleshop:server:checkFinance', function()
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    local query = 'SELECT * FROM player_vehicles WHERE citizenid = ? AND balance > 0 AND financetime < 1'
    local result = MySQL.query.await(query, { player.PlayerData.citizenid })
    if result[1] then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('general.paymentduein', { time = Config.PaymentWarning }))
        Wait(Config.PaymentWarning * 60000)
        local vehicles = MySQL.query.await(query, { player.PlayerData.citizenid })
        for _, v in pairs(vehicles) do
            local plate = v.plate
            MySQL.query('DELETE FROM player_vehicles WHERE plate = @plate', { ['@plate'] = plate })
            --MySQL.update('UPDATE player_vehicles SET citizenid = ? WHERE plate = ?', {'REPO-'..v.citizenid, plate}) -- Use this if you don't want them to be deleted
            TriggerClientEvent('QBCore:Notify', src, Lang:t('error.repossessed', { plate = plate }), 'error')
        end
    end
end)

-- Transfer vehicle to player in passenger seat
QBCore.Commands.Add('transfervehicle', Lang:t('general.command_transfervehicle'), { { name = 'ID', help = Lang:t('general.command_transfervehicle_help') }, { name = 'amount', help = Lang:t('general.command_transfervehicle_amount') } }, false, function(source, args)
    local src = source
    local buyerId = tonumber(args[1])
    local sellAmount = tonumber(args[2])
    if buyerId == 0 then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.Invalid_ID'), 'error') end
    local ped = GetPlayerPed(src)
    local targetPed = GetPlayerPed(buyerId)
    if targetPed == 0 then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.buyerinfo'), 'error') end
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notinveh'), 'error') end
    local plate = QBCore.Shared.Trim(GetVehicleNumberPlateText(vehicle))
    if not plate then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.vehinfo'), 'error') end
    local player = QBCore.Functions.GetPlayer(src)
    local target = QBCore.Functions.GetPlayer(buyerId)
    local row = MySQL.single.await('SELECT * FROM player_vehicles WHERE plate = ?', { plate })
    if Config.PreventFinanceSelling then
        if row.balance > 0 then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.financed'), 'error') end
    end
    if row.citizenid ~= player.PlayerData.citizenid then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.notown'), 'error') end
    if #(GetEntityCoords(ped) - GetEntityCoords(targetPed)) > 5.0 then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.playertoofar'), 'error') end
    local targetcid = target.PlayerData.citizenid
    local targetlicense = QBCore.Functions.GetIdentifier(target.PlayerData.source, 'license')
    if not target then return TriggerClientEvent('QBCore:Notify', src, Lang:t('error.buyerinfo'), 'error') end
    if not sellAmount then
        MySQL.update('UPDATE player_vehicles SET citizenid = ?, license = ? WHERE plate = ?', { targetcid, targetlicense, plate })
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.gifted'), 'success')
        TriggerClientEvent('vehiclekeys:client:SetOwner', buyerId, plate)
        TriggerClientEvent('QBCore:Notify', buyerId, Lang:t('success.received_gift'), 'success')
        return
    end
    if target.Functions.GetMoney('cash') > sellAmount then
        MySQL.update('UPDATE player_vehicles SET citizenid = ?, license = ? WHERE plate = ?', { targetcid, targetlicense, plate })
        player.Functions.AddMoney('cash', sellAmount, 'transferred vehicle')
        target.Functions.RemoveMoney('cash', sellAmount, 'transferred vehicle')
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.soldfor') .. comma_value(sellAmount), 'success')
        TriggerClientEvent('vehiclekeys:client:SetOwner', buyerId, plate)
        TriggerClientEvent('QBCore:Notify', buyerId, Lang:t('success.boughtfor') .. comma_value(sellAmount), 'success')
    elseif target.Functions.GetMoney('bank') > sellAmount then
        MySQL.update('UPDATE player_vehicles SET citizenid = ?, license = ? WHERE plate = ?', { targetcid, targetlicense, plate })
        player.Functions.AddMoney('bank', sellAmount, 'transferred vehicle')
        target.Functions.RemoveMoney('bank', sellAmount, 'transferred vehicle')
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.soldfor') .. comma_value(sellAmount), 'success')
        TriggerClientEvent('vehiclekeys:client:SetOwner', buyerId, plate)
        TriggerClientEvent('QBCore:Notify', buyerId, Lang:t('success.boughtfor') .. comma_value(sellAmount), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.buyertoopoor'), 'error')
    end
end)
