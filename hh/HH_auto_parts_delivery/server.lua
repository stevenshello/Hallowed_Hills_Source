local QBCore = exports[Config.CoreName]:GetCoreObject()
local ActiveRoutes = {}

local function Debug(msg)
    if Config.Debug then
        print(('[HH_auto_parts_delivery][server] %s'):format(msg))
    end
end

local function RequiredForNext(level)
    return math.floor(Config.Leveling.BaseXPForNextLevel + ((level - 1) * Config.Leveling.ExtraXPPerLevel))
end

local function LevelFromXP(totalXP)
    local level = 1
    local consumed = 0
    while level < Config.Leveling.MaxLevel do
        local needed = RequiredForNext(level)
        if totalXP < consumed + needed then break end
        consumed = consumed + needed
        level = level + 1
    end

    local nextXP = nil
    if level < Config.Leveling.MaxLevel then
        nextXP = consumed + RequiredForNext(level)
    end

    return level, nextXP
end

local function GetVehicleConfig(vehicleId)
    for _, vehicle in ipairs(Config.Vehicles) do
        if vehicle.id == vehicleId then return vehicle end
    end
    return nil
end

local function GetDepotConfig(depotId)
    for _, depot in ipairs(Config.Depots) do
        if depot.id == depotId then return depot end
    end
    return nil
end

local function GetDepotNpcConfig(depot)
    local cfg = {}
    local defaults = Config.DepotDefaults.NPC or {}
    for k, v in pairs(defaults) do cfg[k] = v end
    if depot and depot.npc then
        for k, v in pairs(depot.npc) do cfg[k] = v end
    end
    return cfg
end

local function GetRouteConfig(depotId, routeId)
    local depot = GetDepotConfig(depotId)
    if not depot or not depot.routes then return nil, nil end
    for _, route in ipairs(depot.routes) do
        if route.id == routeId then return route, depot end
    end
    return nil, depot
end

local function SerializeDrop(drop)
    return {
        label = drop.label,
        coords = { x = drop.coords.x, y = drop.coords.y, z = drop.coords.z }
    }
end

local function SerializeDepot(depot)
    local npc = GetDepotNpcConfig(depot)
    return {
        id = depot.id,
        label = depot.label,
        coords = { x = npc.coords.x, y = npc.coords.y, z = npc.coords.z }
    }
end

local function GetMaxDrivers(level)
    local maxDrivers = 0
    for _, row in ipairs(Config.Drivers.maxDriversByLevel) do
        if level >= row.level and row.max > maxDrivers then
            maxDrivers = row.max
        end
    end
    return maxDrivers
end

local function DriverTickPay(level, drivers)
    if not Config.Drivers.enabled or drivers <= 0 then return 0 end
    local multiplier = 1.0 + ((level - 1) * Config.Drivers.levelPayMultiplier)
    return math.floor(Config.Drivers.basePayPerDriver * drivers * multiplier)
end

local function NextDriverCost(drivers)
    return math.floor(Config.Drivers.baseHireCost + (drivers * Config.Drivers.extraCostPerDriver))
end

local function EnsureProfile(citizenid)
    local profile = MySQL.single.await('SELECT * FROM hh_auto_parts_profiles WHERE citizenid = ?', { citizenid })
    if not profile then
        MySQL.insert.await('INSERT INTO hh_auto_parts_profiles (citizenid, xp, level, selected_vehicle, drivers, total_runs) VALUES (?, ?, ?, ?, ?, ?)', {
            citizenid,
            0,
            1,
            Config.Vehicles[1].id,
            0,
            0
        })
        profile = MySQL.single.await('SELECT * FROM hh_auto_parts_profiles WHERE citizenid = ?', { citizenid })
    end

    local calculatedLevel = LevelFromXP(tonumber(profile.xp) or 0)
    if tonumber(profile.level) ~= calculatedLevel then
        profile.level = calculatedLevel
        MySQL.update.await('UPDATE hh_auto_parts_profiles SET level = ? WHERE citizenid = ?', { calculatedLevel, citizenid })
    end

    return profile
end

local function SaveXP(citizenid, newXP)
    local newLevel = LevelFromXP(newXP)
    MySQL.update.await('UPDATE hh_auto_parts_profiles SET xp = ?, level = ? WHERE citizenid = ?', { newXP, newLevel, citizenid })
    return newLevel
end

local function AddXP(citizenid, amount)
    local profile = EnsureProfile(citizenid)
    local oldLevel = tonumber(profile.level) or 1
    local newXP = (tonumber(profile.xp) or 0) + amount
    local newLevel = SaveXP(citizenid, newXP)
    return newXP, newLevel, newLevel > oldLevel
end

local function FormatProfile(profile)
    local level, nextXP = LevelFromXP(tonumber(profile.xp) or 0)
    local drivers = tonumber(profile.drivers) or 0
    local maxDrivers = Config.Drivers.enabled and GetMaxDrivers(level) or 0

    return {
        citizenid = profile.citizenid,
        xp = tonumber(profile.xp) or 0,
        level = level,
        next_level_xp = nextXP,
        selected_vehicle = profile.selected_vehicle or Config.Vehicles[1].id,
        drivers = drivers,
        max_drivers = maxDrivers,
        next_driver_cost = NextDriverCost(drivers),
        driver_tick_pay = DriverTickPay(level, drivers),
        total_runs = tonumber(profile.total_runs) or 0,
    }
end

local function HasJobAccess(Player)
    if not Config.Access.RequireJob then return true end
    local jobName = Player.PlayerData.job and Player.PlayerData.job.name
    return jobName and Config.Access.AllowedJobs[jobName] == true
end

local function AddMoney(Player, amount, reason)
    if amount <= 0 then return end
    Player.Functions.AddMoney(Config.Pay.Account, amount, reason or 'hh-auto-parts')
end

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hh_auto_parts_profiles` (
            `citizenid` varchar(64) NOT NULL,
            `xp` int(11) NOT NULL DEFAULT 0,
            `level` int(11) NOT NULL DEFAULT 1,
            `selected_vehicle` varchar(32) NOT NULL DEFAULT 'burrito3',
            `drivers` int(11) NOT NULL DEFAULT 0,
            `total_runs` int(11) NOT NULL DEFAULT 0,
            `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
            `updated_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
            PRIMARY KEY (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    Debug('Database ready')
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:getProfile', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end
    if not HasJobAccess(Player) then return cb({ ok = false, message = 'You are not authorized for parts delivery work.' }) end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    cb({ ok = true, profile = FormatProfile(profile) })
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:setSelectedVehicle', function(source, cb, vehicleId)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    local level = LevelFromXP(tonumber(profile.xp) or 0)
    local vehicle = GetVehicleConfig(vehicleId)
    if not vehicle then return cb({ ok = false, message = 'Invalid vehicle.' }) end
    if level < vehicle.unlockLevel then return cb({ ok = false, message = ('Vehicle unlocks at level %s.'):format(vehicle.unlockLevel) }) end

    MySQL.update.await('UPDATE hh_auto_parts_profiles SET selected_vehicle = ? WHERE citizenid = ?', { vehicleId, Player.PlayerData.citizenid })
    cb({ ok = true })
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:startRoute', function(source, cb, depotId, routeId, vehicleId)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end
    if not HasJobAccess(Player) then return cb({ ok = false, message = 'You are not authorized for this job.' }) end
    if ActiveRoutes[source] then return cb({ ok = false, message = 'You already have an active delivery run.' }) end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    local level = LevelFromXP(tonumber(profile.xp) or 0)
    local route, depot = GetRouteConfig(depotId, routeId)
    local vehicle = GetVehicleConfig(vehicleId)

    if not depot then return cb({ ok = false, message = 'Invalid depot.' }) end
    if not route then return cb({ ok = false, message = 'Invalid route for this depot.' }) end
    if not vehicle then return cb({ ok = false, message = 'Invalid delivery vehicle.' }) end
    if level < route.unlockLevel then return cb({ ok = false, message = ('Route unlocks at level %s.'):format(route.unlockLevel) }) end
    if level < vehicle.unlockLevel then return cb({ ok = false, message = ('Vehicle unlocks at level %s.'):format(vehicle.unlockLevel) }) end

    ActiveRoutes[source] = {
        citizenid = Player.PlayerData.citizenid,
        depotId = depot.id,
        routeId = route.id,
        vehicleId = vehicle.id,
        currentIndex = 1,
        lastDropTime = 0,
        started = os.time(),
    }

    cb({
        ok = true,
        job = {
            depotId = depot.id,
            depotLabel = depot.label,
            depot = SerializeDepot(depot),
            routeId = route.id,
            routeLabel = route.label,
            vehicleId = vehicle.id,
            currentIndex = 1,
            totalDrops = #route.drops,
            currentDrop = SerializeDrop(route.drops[1]),
        }
    })
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:completeDrop', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end

    local session = ActiveRoutes[source]
    if not session then return cb({ ok = false, message = 'No active route.' }) end

    local now = os.time()
    if session.lastDropTime > 0 and (now - session.lastDropTime) < Config.ServerValidation.MinSecondsBetweenDrops then
        return cb({ ok = false, message = 'Slow down. The manifest scanner is still syncing.' })
    end

    local route = GetRouteConfig(session.depotId, session.routeId)
    if not route then return cb({ ok = false, message = 'Route config missing.' }) end

    local drop = route.drops[session.currentIndex]
    if not drop then return cb({ ok = false, message = 'All drops are already complete. Return to the depot.' }) end

    local ped = GetPlayerPed(source)
    local playerCoords = GetEntityCoords(ped)
    local expected = drop.coords
    local dist = #(playerCoords - expected)
    if dist > Config.ServerValidation.DropRadius then
        return cb({ ok = false, message = 'You are too far from the delivery point.' })
    end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    local level = LevelFromXP(tonumber(profile.xp) or 0)
    local payMultiplier = 1.0 + ((level - 1) * Config.Pay.LevelMultiplierPerLevel)
    local pay = math.floor(math.random(route.minPay, route.maxPay) * payMultiplier)
    local xp = route.xpPerDrop

    AddMoney(Player, pay, 'hh-auto-parts-drop')
    local _, newLevel, leveled = AddXP(Player.PlayerData.citizenid, xp)

    session.currentIndex = session.currentIndex + 1
    session.lastDropTime = now

    local finishedDrops = session.currentIndex > #route.drops
    cb({
        ok = true,
        pay = pay,
        xp = xp,
        level = newLevel,
        level_up = leveled,
        finishedDrops = finishedDrops,
        currentIndex = session.currentIndex,
        currentDrop = not finishedDrops and SerializeDrop(route.drops[session.currentIndex]) or nil,
    })
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:finishRoute', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end

    local session = ActiveRoutes[source]
    if not session then return cb({ ok = false, message = 'No active route.' }) end

    local route, depot = GetRouteConfig(session.depotId, session.routeId)
    if not route or not depot then return cb({ ok = false, message = 'Route config missing.' }) end
    if session.currentIndex <= #route.drops then return cb({ ok = false, message = 'Finish all deliveries first.' }) end

    local ped = GetPlayerPed(source)
    local playerCoords = GetEntityCoords(ped)
    local npc = GetDepotNpcConfig(depot)
    local depotCoords = vector3(npc.coords.x, npc.coords.y, npc.coords.z)
    if #(playerCoords - depotCoords) > Config.ServerValidation.ReturnRadius then
        return cb({ ok = false, message = ('Return to %s first.'):format(depot.label or 'the Auto Parts depot') })
    end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    local level = LevelFromXP(tonumber(profile.xp) or 0)
    local bonusMultiplier = 1.0 + ((level - 1) * Config.Pay.CompletionLevelMultiplierPerLevel)
    local pay = math.floor(route.completionBonus * bonusMultiplier)
    local xp = route.completionXP

    AddMoney(Player, pay, 'hh-auto-parts-route-bonus')
    local _, newLevel, leveled = AddXP(Player.PlayerData.citizenid, xp)
    MySQL.update.await('UPDATE hh_auto_parts_profiles SET total_runs = total_runs + 1 WHERE citizenid = ?', { Player.PlayerData.citizenid })

    ActiveRoutes[source] = nil
    cb({ ok = true, pay = pay, xp = xp, level = newLevel, level_up = leveled })
end)

RegisterNetEvent('HH_auto_parts_delivery:server:cancelRoute', function()
    ActiveRoutes[source] = nil
end)

QBCore.Functions.CreateCallback('HH_auto_parts_delivery:server:hireDriver', function(source, cb)
    if not Config.Drivers.enabled then return cb({ ok = false, message = 'Drivers are disabled.' }) end

    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({ ok = false, message = 'Player not loaded.' }) end

    local profile = EnsureProfile(Player.PlayerData.citizenid)
    local level = LevelFromXP(tonumber(profile.xp) or 0)
    local drivers = tonumber(profile.drivers) or 0
    local maxDrivers = GetMaxDrivers(level)
    if drivers >= maxDrivers then
        return cb({ ok = false, message = 'You have no driver slots unlocked yet.' })
    end

    local cost = NextDriverCost(drivers)
    local paid = false
    if Player.PlayerData.money.bank >= cost then
        paid = Player.Functions.RemoveMoney('bank', cost, 'hh-auto-parts-hire-driver')
    elseif Player.PlayerData.money.cash >= cost then
        paid = Player.Functions.RemoveMoney('cash', cost, 'hh-auto-parts-hire-driver')
    end

    if not paid then return cb({ ok = false, message = ('You need $%s to hire a driver.'):format(cost) }) end

    drivers = drivers + 1
    MySQL.update.await('UPDATE hh_auto_parts_profiles SET drivers = ? WHERE citizenid = ?', { drivers, Player.PlayerData.citizenid })
    cb({ ok = true, drivers = drivers })
end)

CreateThread(function()
    if not Config.Drivers.enabled then return end
    while true do
        Wait(Config.Drivers.tickMinutes * 60000)
        local players = QBCore.Functions.GetQBPlayers()
        for _, Player in pairs(players) do
            local profile = EnsureProfile(Player.PlayerData.citizenid)
            local drivers = tonumber(profile.drivers) or 0
            if drivers > 0 then
                local level = LevelFromXP(tonumber(profile.xp) or 0)
                local pay = DriverTickPay(level, drivers)
                local xp = drivers * Config.Drivers.xpPerDriverTick
                if pay > 0 then
                    AddMoney(Player, pay, 'hh-auto-parts-driver-payout')
                    AddXP(Player.PlayerData.citizenid, xp)
                    TriggerClientEvent('HH_auto_parts_delivery:client:driverPayout', Player.PlayerData.source, pay, xp)
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    ActiveRoutes[source] = nil
end)
