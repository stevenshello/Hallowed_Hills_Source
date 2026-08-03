local QBCore = exports['qb-core']:GetCoreObject()
local ActiveJobs = {}
local Cooldowns = {}

local function dbg(msg)
    if Config.Debug then
        print(('[hh_weed_delivery][server] %s'):format(msg))
    end
end

local function notify(src, msg, nType, time)
    TriggerClientEvent('QBCore:Notify', src, msg, nType or 'primary', time or 4500)
end

local function tableCount(t)
    local n = 0
    for _, v in pairs(t or {}) do
        n = n + (tonumber(v) or 0)
    end
    return n
end

local function xpForLevel(level)
    level = tonumber(level) or 1
    if level <= 1 then return 0 end
    return math.floor(((level - 1) * Config.Leveling.Base) + (((level - 1) ^ 2) * Config.Leveling.Curve))
end

local function levelFromXp(xp)
    xp = tonumber(xp) or 0
    local level = 1
    for i = 1, Config.Leveling.MaxLevel do
        if xp >= xpForLevel(i) then
            level = i
        else
            break
        end
    end
    return math.min(level, Config.Leveling.MaxLevel)
end

local function getPlayerStats(Player)
    local md = Player.PlayerData.metadata or {}
    local xp = tonumber(md.hh_weed_delivery_xp) or 0
    local level = levelFromXp(xp)
    local nextLevelXp = nil
    if level < Config.Leveling.MaxLevel then
        nextLevelXp = xpForLevel(level + 1)
    end
    return xp, level, nextLevelXp
end

local function setPlayerXp(Player, newXp)
    newXp = math.max(0, math.floor(tonumber(newXp) or 0))
    local oldXp, oldLevel = getPlayerStats(Player)
    local newLevel = levelFromXp(newXp)
    Player.Functions.SetMetaData('hh_weed_delivery_xp', newXp)
    Player.Functions.SetMetaData('hh_weed_delivery_level', newLevel)
    return oldXp, oldLevel, newLevel
end

local function addXp(src, amount)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return 1, 1 end
    local xp = tonumber((Player.PlayerData.metadata or {}).hh_weed_delivery_xp) or 0
    local _, oldLevel, newLevel = setPlayerXp(Player, xp + (tonumber(amount) or 0))
    if newLevel > oldLevel then
        notify(src, ('HH Weed Delivery level up: %s → %s'):format(oldLevel, newLevel), 'success', 6500)
    end
    return oldLevel, newLevel
end

local function vecToTable(v)
    return { x = v.x + 0.0, y = v.y + 0.0, z = v.z + 0.0, w = v.w and (v.w + 0.0) or 0.0 }
end

local function distanceFromPlayer(src, point)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return 999999.0 end
    local p = GetEntityCoords(ped)
    return #(p - vector3(point.x + 0.0, point.y + 0.0, point.z + 0.0))
end

local function getUnlockedTier(level)
    local unlocked = Config.RouteTiers[1]
    for _, tier in ipairs(Config.RouteTiers) do
        if level >= tier.minLevel then
            unlocked = tier
        end
    end
    return unlocked
end

local function shuffledDropIndexes()
    local indexes = {}
    for i = 1, #Config.DeliveryDrops do indexes[i] = i end
    for i = #indexes, 2, -1 do
        local j = math.random(i)
        indexes[i], indexes[j] = indexes[j], indexes[i]
    end
    return indexes
end

local function buildRouteForLevel(level)
    local tier = getUnlockedTier(level)
    local dropCount = math.random(tier.dropsMin, tier.dropsMax)
    dropCount = math.min(dropCount, #Config.DeliveryDrops)

    local drops = {}
    local indexes = shuffledDropIndexes()
    for i = 1, dropCount do
        local template = Config.DeliveryDrops[indexes[i]]
        drops[#drops + 1] = {
            label = template.label,
            coords = vecToTable(template.coords),
            pay = math.random(tier.payMin, tier.payMax),
            xp = tier.xpPerDrop
        }
    end

    return {
        tierLabel = tier.label,
        completeBonusPay = tier.completeBonusPay,
        farm = {
            label = Config.FarmPickup.label,
            coords = vecToTable(Config.FarmPickup.coords)
        },
        returnPoint = {
            label = 'Return Burrito',
            coords = vecToTable(Config.VanSpawn)
        },
        drops = drops
    }
end

local function getMaxDriversForLevel(level)
    local max = 0
    for _, row in ipairs(Config.DriverSystem.maxDriversByLevel) do
        if level >= row.level then max = row.max end
    end
    return max
end

local function getDrivers(Player)
    local md = Player.PlayerData.metadata or {}
    local drivers = md.hh_weed_drivers
    if type(drivers) ~= 'table' then drivers = {} end
    for _, d in ipairs(Config.HiredDrivers) do
        drivers[d.id] = tonumber(drivers[d.id]) or 0
    end
    return drivers
end

local function setDrivers(Player, drivers)
    Player.Functions.SetMetaData('hh_weed_drivers', drivers)
end

local function getDriverLastClaim(Player)
    local md = Player.PlayerData.metadata or {}
    local last = tonumber(md.hh_weed_driver_last) or os.time()
    return last
end

local function setDriverLastClaim(Player, timestamp)
    Player.Functions.SetMetaData('hh_weed_driver_last', tonumber(timestamp) or os.time())
end

local function computeDriverRevenue(Player)
    local xp, level = getPlayerStats(Player)
    local drivers = getDrivers(Player)
    local intervalSeconds = math.max(60, Config.DriverSystem.intervalMinutes * 60)
    local now = os.time()
    local last = getDriverLastClaim(Player)
    local intervals = math.floor((now - last) / intervalSeconds)
    intervals = math.max(0, math.min(intervals, Config.DriverSystem.maxBankedIntervals))

    local basePay = 0
    local baseXp = 0
    local driverDetails = {}

    for _, d in ipairs(Config.HiredDrivers) do
        local owned = tonumber(drivers[d.id]) or 0
        basePay = basePay + (owned * d.payPerInterval)
        baseXp = baseXp + (owned * d.xpPerInterval)
        driverDetails[#driverDetails + 1] = {
            id = d.id,
            label = d.label,
            unlockLevel = d.unlockLevel,
            hireCost = d.hireCost,
            payPerInterval = d.payPerInterval,
            xpPerInterval = d.xpPerInterval,
            owned = owned
        }
    end

    local boost = 1.0 + ((level - 1) * Config.DriverSystem.levelPayBoostPerLevel)
    local claimablePay = math.floor(basePay * intervals * boost)
    local claimableXp = math.floor(baseXp * intervals)

    return {
        level = level,
        xp = xp,
        drivers = drivers,
        driverDetails = driverDetails,
        totalDrivers = tableCount(drivers),
        maxDrivers = getMaxDriversForLevel(level),
        bankedIntervals = intervals,
        claimablePay = claimablePay,
        claimableXp = claimableXp,
        lastClaim = last,
        intervalSeconds = intervalSeconds
    }
end

local function buildInfo(Player)
    local xp, level, nextLevelXp = getPlayerStats(Player)
    local revenue = computeDriverRevenue(Player)
    return {
        xp = xp,
        level = level,
        nextLevelXp = nextLevelXp,
        driverInfo = {
            drivers = revenue.driverDetails,
            totalDrivers = revenue.totalDrivers,
            maxDrivers = revenue.maxDrivers,
            bankedIntervals = revenue.bankedIntervals,
            claimablePay = revenue.claimablePay,
            claimableXp = revenue.claimableXp
        }
    }
end

QBCore.Functions.CreateCallback('hh_weed_delivery:server:getInfo', function(src, cb)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then cb(nil) return end
    cb(buildInfo(Player))
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:startJob', function(src, cb)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end

    if ActiveJobs[src] then
        cb({ ok = false, message = 'You already have an active weed delivery run.' })
        return
    end

    local now = os.time()
    if Cooldowns[src] and now < Cooldowns[src] then
        cb({ ok = false, message = Config.Notifications.cooldown })
        return
    end

    local xp, level = getPlayerStats(Player)
    local route = buildRouteForLevel(level)

    ActiveJobs[src] = {
        startedAt = now,
        stage = 'farm',
        dropIndex = 1,
        route = route,
        plate = nil,
        vanNetId = nil,
        levelAtStart = level
    }

    cb({ ok = true, route = route, level = level, xp = xp })
end)

RegisterNetEvent('hh_weed_delivery:server:registerVan', function(netId, plate)
    local src = source
    local job = ActiveJobs[src]
    if not job then return end
    job.vanNetId = tonumber(netId)
    job.plate = tostring(plate or '')
    dbg(('registered van src=%s net=%s plate=%s'):format(src, job.vanNetId, job.plate))
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:pickupSupply', function(src, cb)
    local job = ActiveJobs[src]
    if not job then cb({ ok = false, message = Config.Notifications.noJob }) return end
    if job.stage ~= 'farm' then cb({ ok = false, message = 'Supply has already been loaded.' }) return end

    local dist = distanceFromPlayer(src, job.route.farm.coords)
    if dist > Config.ServerDistanceChecks.pickup then
        cb({ ok = false, message = Config.Notifications.tooFar })
        return
    end

    job.stage = 'delivery'
    job.dropIndex = 1
    cb({ ok = true })
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:completeDrop', function(src, cb)
    local Player = QBCore.Functions.GetPlayer(src)
    local job = ActiveJobs[src]
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not job then cb({ ok = false, message = Config.Notifications.noJob }) return end
    if job.stage ~= 'delivery' then cb({ ok = false, message = 'You are not on the delivery stage.' }) return end

    local drop = job.route.drops[job.dropIndex]
    if not drop then cb({ ok = false, message = 'Invalid delivery point.' }) return end

    local dist = distanceFromPlayer(src, drop.coords)
    if dist > Config.ServerDistanceChecks.delivery then
        cb({ ok = false, message = Config.Notifications.tooFar })
        return
    end

    Player.Functions.AddMoney(Config.PayAccount, drop.pay, 'hh-weed-delivery-drop')
    addXp(src, drop.xp)

    local done = job.dropIndex >= #job.route.drops
    local msg = ('Drop complete: +$%s and +%s XP'):format(drop.pay, drop.xp)

    if done then
        if Config.ReturnVanToStart then
            job.stage = 'return'
            cb({ ok = true, done = true, message = msg })
        else
            local bonusPay = tonumber(job.route.completeBonusPay) or 0
            if bonusPay > 0 then
                Player.Functions.AddMoney(Config.PayAccount, bonusPay, 'hh-weed-delivery-bonus')
            end
            addXp(src, Config.Leveling.RouteCompleteBonusXP)
            ActiveJobs[src] = nil
            Cooldowns[src] = os.time() + Config.JobCooldownSeconds
            cb({ ok = true, done = true, message = ('Run complete: +$%s bonus, +%s XP bonus'):format(bonusPay, Config.Leveling.RouteCompleteBonusXP) })
        end
        return
    end

    job.dropIndex = job.dropIndex + 1
    cb({ ok = true, done = false, nextDropIndex = job.dropIndex, message = msg })
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:returnVan', function(src, cb)
    local Player = QBCore.Functions.GetPlayer(src)
    local job = ActiveJobs[src]
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not job then cb({ ok = false, message = Config.Notifications.noJob }) return end
    if job.stage ~= 'return' then cb({ ok = false, message = 'Finish the route before returning the van.' }) return end

    local dist = distanceFromPlayer(src, job.route.returnPoint.coords)
    if dist > Config.ServerDistanceChecks.returnVan then
        cb({ ok = false, message = Config.Notifications.tooFar })
        return
    end

    local bonusPay = tonumber(job.route.completeBonusPay) or 0
    if bonusPay > 0 then
        Player.Functions.AddMoney(Config.PayAccount, bonusPay, 'hh-weed-delivery-return-bonus')
    end
    addXp(src, Config.Leveling.RouteCompleteBonusXP)

    ActiveJobs[src] = nil
    Cooldowns[src] = os.time() + Config.JobCooldownSeconds

    cb({ ok = true, message = ('Run complete: +$%s return bonus and +%s XP'):format(bonusPay, Config.Leveling.RouteCompleteBonusXP) })
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:hireDriver', function(src, cb, driverId)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end

    local xp, level = getPlayerStats(Player)
    local selected = nil
    for _, d in ipairs(Config.HiredDrivers) do
        if d.id == driverId then selected = d break end
    end

    if not selected then cb({ ok = false, message = 'Invalid driver.' }) return end
    if level < selected.unlockLevel then
        cb({ ok = false, message = ('This driver unlocks at level %s.'):format(selected.unlockLevel) })
        return
    end

    local drivers = getDrivers(Player)
    local total = tableCount(drivers)
    local maxDrivers = getMaxDriversForLevel(level)
    if total >= maxDrivers then
        cb({ ok = false, message = ('Driver slots full: %s/%s.'):format(total, maxDrivers) })
        return
    end

    if Player.PlayerData.money[Config.DriverHireAccount] < selected.hireCost then
        cb({ ok = false, message = ('You need $%s in %s to hire this driver.'):format(selected.hireCost, Config.DriverHireAccount) })
        return
    end

    Player.Functions.RemoveMoney(Config.DriverHireAccount, selected.hireCost, 'hh-weed-driver-hire')
    drivers[selected.id] = (tonumber(drivers[selected.id]) or 0) + 1
    setDrivers(Player, drivers)

    -- Start the accrual clock when the first driver is hired.
    local md = Player.PlayerData.metadata or {}
    if not md.hh_weed_driver_last then
        setDriverLastClaim(Player, os.time())
    end

    cb({ ok = true, message = ('Hired %s for $%s.'):format(selected.label, selected.hireCost) })
end)

QBCore.Functions.CreateCallback('hh_weed_delivery:server:claimDriverRevenue', function(src, cb)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end

    local revenue = computeDriverRevenue(Player)
    if revenue.totalDrivers <= 0 then
        cb({ ok = false, message = 'You have no hired drivers yet.' })
        return
    end

    if revenue.bankedIntervals <= 0 or revenue.claimablePay <= 0 then
        cb({ ok = false, message = ('No driver revenue ready yet. Drivers pay every %s minutes.'):format(Config.DriverSystem.intervalMinutes) })
        return
    end

    Player.Functions.AddMoney(Config.DriverPayAccount, revenue.claimablePay, 'hh-weed-driver-revenue')
    addXp(src, revenue.claimableXp)
    setDriverLastClaim(Player, os.time())

    cb({ ok = true, message = ('Collected $%s and %s XP from hired drivers.'):format(revenue.claimablePay, revenue.claimableXp) })
end)

RegisterNetEvent('hh_weed_delivery:server:cancelJob', function()
    local src = source
    ActiveJobs[src] = nil
    Cooldowns[src] = os.time() + Config.JobCooldownSeconds
end)

AddEventHandler('playerDropped', function()
    local src = source
    ActiveJobs[src] = nil
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    ActiveJobs = {}
end)
