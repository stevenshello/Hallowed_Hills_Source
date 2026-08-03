local QBCore = nil
local markFileName = 'marked_stations.txt'
local activeJobs = {}
local sessionProfiles = {}

local function debugPrint(msg)
    if Config.Debug then
        print(('[hh_freight_train_conductor][server] %s'):format(msg))
    end
end

local function getCore()
    if QBCore then return QBCore end
    if GetResourceState('qb-core') == 'started' then
        local ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and core then
            QBCore = core
        end
    end
    return QBCore
end

local function notify(src, message, msgType)
    TriggerClientEvent('hh_freight_train_conductor:client:notify', src, message, msgType or 'primary')
end

local function sanitizeLabel(label)
    label = tostring(label or 'Freight Station')
    label = label:gsub('[\r\n]', ' ')
    label = label:gsub('"', '\\"')
    if #label > 48 then
        label = label:sub(1, 48)
    end
    return label
end

local function playerAllowedToMark(source)
    if not Config.MarkingRequiresAce then return true end
    return IsPlayerAceAllowed(source, Config.MarkingAce or 'hhfreight.mark')
end

local function round(num)
    return tonumber(('%0.4f'):format(tonumber(num) or 0.0))
end

local function getPlayer(src)
    local core = getCore()
    if not core or not core.Functions or not core.Functions.GetPlayer then return nil end
    return core.Functions.GetPlayer(src)
end

local function getCitizenId(src)
    local player = getPlayer(src)
    if player and player.PlayerData and player.PlayerData.citizenid then
        return player.PlayerData.citizenid
    end
    return ('session:%s'):format(src)
end

local function xpThresholdForLevel(level)
    local job = Config.Job or {}
    level = math.max(1, math.min(tonumber(level) or 1, job.maxLevel or 30))
    if level <= 1 then return 0 end

    local total = 0
    for step = 2, level do
        local n = step - 2
        total = total + math.floor((job.xpBase or 120) + (n * (job.xpStep or 35)) + ((n * n) * (job.xpCurve or 4)))
    end
    return total
end

local function levelFromXp(xp)
    local job = Config.Job or {}
    local maxLevel = job.maxLevel or 30
    xp = math.max(0, tonumber(xp) or 0)

    local level = 1
    for testLevel = 2, maxLevel do
        if xp >= xpThresholdForLevel(testLevel) then
            level = testLevel
        else
            break
        end
    end

    local currentLevelXp = xpThresholdForLevel(level)
    local nextLevelXp = nil
    local xpIntoLevel = math.max(0, xp - currentLevelXp)
    local xpForNext = 0

    if level < maxLevel then
        nextLevelXp = xpThresholdForLevel(level + 1)
        xpForNext = math.max(1, nextLevelXp - currentLevelXp)
    end

    return level, xpIntoLevel, xpForNext
end

local function normalizeProfile(profile)
    profile = type(profile) == 'table' and profile or {}
    profile.xp = tonumber(profile.xp) or 0
    profile.routesCompleted = tonumber(profile.routesCompleted) or 0
    profile.totalEarned = tonumber(profile.totalEarned) or 0
    profile.drivers = type(profile.drivers) == 'table' and profile.drivers or {}
    profile.version = 2

    local level, xpIntoLevel, xpForNext = levelFromXp(profile.xp)
    profile.level = level
    profile.xpIntoLevel = xpIntoLevel
    profile.xpForNext = xpForNext

    return profile
end

local function loadProfile(src)
    local player = getPlayer(src)
    local citizenid = getCitizenId(src)
    local profile = nil

    if player and player.PlayerData and player.PlayerData.metadata then
        profile = player.PlayerData.metadata.hhfreight
    end

    if type(profile) ~= 'table' then
        profile = sessionProfiles[citizenid] or {}
    end

    profile = normalizeProfile(profile)
    sessionProfiles[citizenid] = profile
    return profile
end

local function saveProfile(src, profile)
    profile = normalizeProfile(profile)
    sessionProfiles[getCitizenId(src)] = profile

    local player = getPlayer(src)
    if player and player.Functions and player.Functions.SetMetaData then
        player.Functions.SetMetaData('hhfreight', profile)
    end
end

local function addBankMoney(src, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    local player = getPlayer(src)
    if player and player.Functions and player.Functions.AddMoney then
        player.Functions.AddMoney('bank', amount, reason or 'hh-freight')
        return true
    end

    notify(src, ('%s: qb-core not found, so bank pay could not be added. Would have paid $%s.'):format(Config.BrandName, amount), 'error')
    return false
end

local function removeBankMoney(src, amount, reason)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false end

    local player = getPlayer(src)
    if not player or not player.Functions then
        notify(src, ('%s: qb-core is required to hire drivers.'):format(Config.BrandName), 'error')
        return false
    end

    local bank = 0
    if player.PlayerData and player.PlayerData.money then
        bank = tonumber(player.PlayerData.money.bank) or 0
    end

    if bank < amount then
        notify(src, ('%s: not enough bank money. Need $%s.'):format(Config.BrandName, amount), 'error')
        return false
    end

    if player.Functions.RemoveMoney then
        player.Functions.RemoveMoney('bank', amount, reason or 'hh-freight-hire')
        return true
    end

    return false
end

local function addXp(src, profile, amount)
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return profile, false end

    local oldLevel = profile.level or 1
    profile.xp = (tonumber(profile.xp) or 0) + amount
    profile = normalizeProfile(profile)
    local leveled = profile.level > oldLevel
    saveProfile(src, profile)

    if leveled then
        notify(src, ('%s: level up! You are now %s level %d.'):format(Config.BrandName, (Config.Job and Config.Job.title) or 'Freight Train Conductor', profile.level), 'success')
    end

    return profile, leveled
end

local function getRoute(routeId)
    for _, route in ipairs((Config.Job and Config.Job.routes) or {}) do
        if route.id == routeId then return route end
    end
    return nil
end

local function getDriver(driverId)
    for _, driver in ipairs((Config.Job and Config.Job.drivers) or {}) do
        if driver.id == driverId then return driver end
    end
    return nil
end

local function distance2d(ax, ay, bx, by)
    local dx = (tonumber(ax) or 0.0) - (tonumber(bx) or 0.0)
    local dy = (tonumber(ay) or 0.0) - (tonumber(by) or 0.0)
    return math.sqrt((dx * dx) + (dy * dy))
end

local function routePayload(route)
    local payload = {}
    for k, v in pairs(route) do
        payload[k] = v
    end
    return payload
end

RegisterNetEvent('hh_freight_train_conductor:server:saveStationMark', function(data)
    local src = source

    if not playerAllowedToMark(src) then
        notify(src, ('%s: you do not have permission to mark stations.'):format(Config.BrandName), 'error')
        return
    end

    if type(data) ~= 'table' then return end

    local label = sanitizeLabel(data.label)
    local x = round(data.x)
    local y = round(data.y)
    local z = round(data.z)
    local w = round(data.w)

    -- Basic sanity check so the event cannot be abused with junk values.
    if math.abs(x) > 10000.0 or math.abs(y) > 10000.0 or z < -200.0 or z > 2000.0 then
        notify(src, ('%s: station mark rejected. Bad coords.'):format(Config.BrandName), 'error')
        return
    end

    local resource = GetCurrentResourceName()
    local existing = LoadResourceFile(resource, markFileName) or '-- Hallowed Hills Freight saved station marks\n-- Paste useful lines into Config.Stations in config.lua.\n\n'
    local line = ('{ label = "%s", coords = vector4(%0.4f, %0.4f, %0.4f, %0.4f) },\n'):format(label, x, y, z, w)

    SaveResourceFile(resource, markFileName, existing .. line, -1)

    print(('[hh_freight_train_conductor] %s marked station: %s'):format(GetPlayerName(src) or ('id ' .. src), line:gsub('\n', '')))
    notify(src, ('%s: saved station mark "%s".'):format(Config.BrandName, label), 'success')
end)

RegisterNetEvent('hh_freight_train_conductor:server:requestJobMenu', function()
    local src = source
    if not Config.Job or Config.Job.enabled == false then
        notify(src, ('%s: Freight Train Conductor job mode is disabled.'):format(Config.BrandName), 'error')
        return
    end

    local profile = loadProfile(src)
    TriggerClientEvent('hh_freight_train_conductor:client:openJobHub', src, {
        profile = profile,
        routes = Config.Job.routes or {},
        drivers = Config.Job.drivers or {},
        activeJob = activeJobs[src]
    })
end)

RegisterNetEvent('hh_freight_train_conductor:server:startRoute', function(routeId)
    local src = source
    local route = getRoute(routeId)
    if not route then
        notify(src, ('%s: unknown conductor contract.'):format(Config.BrandName), 'error')
        return
    end

    local profile = loadProfile(src)
    if profile.level < (route.requiredLevel or 1) then
        notify(src, ('%s: %s unlocks at level %d.'):format(Config.BrandName, route.label or route.id, route.requiredLevel or 1), 'error')
        return
    end

    if type(route.stops) ~= 'table' or #route.stops < 2 then
        notify(src, ('%s: route is missing stops in config.'):format(Config.BrandName), 'error')
        return
    end

    activeJobs[src] = {
        routeId = route.id,
        nextStopIndex = 2,
        startedAt = os.time(),
        lastStopAt = 0
    }

    TriggerClientEvent('hh_freight_train_conductor:client:startFreightRoute', src, routePayload(route), activeJobs[src], profile)
    notify(src, ('%s: contract started: %s. Return to Darnel at the end for the bonus.'):format(Config.BrandName, route.label or route.id), 'success')
end)


RegisterNetEvent('hh_freight_train_conductor:server:cancelRoute', function()
    local src = source
    if activeJobs[src] then
        activeJobs[src] = nil
        notify(src, ('%s: active Freight Train Conductor contract canceled.'):format(Config.BrandName), 'primary')
    end
end)

RegisterNetEvent('hh_freight_train_conductor:server:completeRouteStop', function(routeId, stopIndex, trainCoords)
    local src = source
    local job = activeJobs[src]
    local route = getRoute(routeId)

    if not job or not route or job.routeId ~= routeId then
        notify(src, ('%s: no active contract found.'):format(Config.BrandName), 'error')
        TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, { ok = false })
        return
    end

    stopIndex = tonumber(stopIndex) or 0
    if stopIndex ~= job.nextStopIndex then
        notify(src, ('%s: stop rejected. Wrong stop order.'):format(Config.BrandName), 'error')
        TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, { ok = false, nextStopIndex = job.nextStopIndex })
        return
    end

    local now = os.time()
    if job.lastStopAt > 0 and now - job.lastStopAt < (Config.Job.stopCooldownSeconds or 8) then
        local cooldownSeconds = Config.Job.stopCooldownSeconds or 8
        local remaining = math.max(1, cooldownSeconds - (now - job.lastStopAt))

        -- Do not flood the player if the client is sitting inside a close station marker.
        if not job.lastCooldownNotifyAt or now - job.lastCooldownNotifyAt >= 3 then
            notify(src, ('%s: give the crew a second before confirming another stop.'):format(Config.BrandName), 'error')
            job.lastCooldownNotifyAt = now
            activeJobs[src] = job
        end

        TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, {
            ok = false,
            nextStopIndex = job.nextStopIndex,
            cooldownMs = (remaining * 1000) + 500
        })
        return
    end

    local stationIndex = route.stops[stopIndex]
    local station = Config.Stations and Config.Stations[stationIndex]
    if not station or not station.coords then
        notify(src, ('%s: stop config is missing station %s.'):format(Config.BrandName, tostring(stationIndex)), 'error')
        TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, { ok = false, nextStopIndex = job.nextStopIndex })
        return
    end

    if type(trainCoords) ~= 'table' then trainCoords = {} end
    local dist = distance2d(trainCoords.x, trainCoords.y, station.coords.x, station.coords.y)
    if dist > (Config.Job.serverCompletionDistance or 70.0) then
        notify(src, ('%s: too far from %s to complete this stop.'):format(Config.BrandName, station.label or 'station'), 'error')
        TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, { ok = false, nextStopIndex = job.nextStopIndex })
        return
    end

    local profile = loadProfile(src)
    local levelMult = 1.0 + (((profile.level or 1) - 1) * (Config.Job.payLevelBonus or 0.025))
    local pay = math.floor((route.payPerStop or 0) * levelMult)
    local xp = math.floor(route.xpPerStop or 0)
    local finished = stopIndex >= #route.stops

    if finished then
        pay = pay + math.floor((route.completionBonus or 0) * levelMult)
        xp = xp + math.floor(route.completionXp or 0)
        profile.routesCompleted = (profile.routesCompleted or 0) + 1
        activeJobs[src] = nil
    else
        job.nextStopIndex = stopIndex + 1
        job.lastStopAt = now
        job.lastCooldownNotifyAt = 0
        activeJobs[src] = job
    end

    if pay > 0 then
        addBankMoney(src, pay, 'hh-freight-route')
        profile.totalEarned = (profile.totalEarned or 0) + pay
    end

    profile, _ = addXp(src, profile, xp)
    saveProfile(src, profile)

    local message = finished and
        ('Route complete: +$%s bank, +%s XP.'):format(pay, xp) or
        ('Stop complete: +$%s bank, +%s XP.'):format(pay, xp)

    notify(src, ('%s: %s'):format(Config.BrandName, message), finished and 'success' or 'primary')
    TriggerClientEvent('hh_freight_train_conductor:client:routeStopResult', src, {
        ok = true,
        finished = finished,
        routeId = routeId,
        nextStopIndex = finished and nil or job.nextStopIndex,
        profile = profile,
        pay = pay,
        xp = xp
    })
end)

RegisterNetEvent('hh_freight_train_conductor:server:hireDriver', function(driverId)
    local src = source
    local driver = getDriver(driverId)
    if not driver then
        notify(src, ('%s: unknown hired driver.'):format(Config.BrandName), 'error')
        return
    end

    local profile = loadProfile(src)
    if profile.level < (driver.requiredLevel or 1) then
        notify(src, ('%s: %s unlocks at level %d.'):format(Config.BrandName, driver.label or driver.id, driver.requiredLevel or 1), 'error')
        return
    end

    local current = profile.drivers[driver.id]
    if type(current) ~= 'table' then
        current = { count = 0, lastPaid = os.time() }
    end

    if (current.count or 0) >= (driver.maxHires or 1) then
        notify(src, ('%s: you already hired the max number of %s drivers.'):format(Config.BrandName, driver.label or driver.id), 'error')
        return
    end

    if not removeBankMoney(src, driver.hireCost or 0, 'hh-freight-driver-hire') then
        return
    end

    current.count = (current.count or 0) + 1
    current.lastPaid = os.time()
    profile.drivers[driver.id] = current
    saveProfile(src, profile)

    notify(src, ('%s: hired %s. Auto-pay starts every %d minutes while you are online.'):format(
        Config.BrandName,
        driver.label or driver.id,
        Config.Job.driverPayoutIntervalMinutes or 20
    ), 'success')

    TriggerClientEvent('hh_freight_train_conductor:client:openJobHub', src, {
        profile = profile,
        routes = Config.Job.routes or {},
        drivers = Config.Job.drivers or {},
        activeJob = activeJobs[src]
    })
end)

CreateThread(function()
    Wait(2500)
    getCore()

    while true do
        Wait(60000)
        if Config.Job and Config.Job.enabled ~= false then
            local interval = math.max(60, math.floor((Config.Job.driverPayoutIntervalMinutes or 20) * 60))
            local now = os.time()

            for _, src in ipairs(GetPlayers()) do
                src = tonumber(src)
                local profile = loadProfile(src)
                local totalPay = 0
                local totalXp = 0
                local changed = false

                for _, driver in ipairs(Config.Job.drivers or {}) do
                    local owned = profile.drivers and profile.drivers[driver.id]
                    if type(owned) == 'table' and (owned.count or 0) > 0 then
                        owned.lastPaid = tonumber(owned.lastPaid) or now
                        local elapsed = now - owned.lastPaid
                        if elapsed >= interval then
                            local intervalsDue = math.min(3, math.floor(elapsed / interval))
                            local pay = intervalsDue * (owned.count or 0) * math.floor(driver.payout or 0)
                            local xp = intervalsDue * (owned.count or 0) * math.floor(Config.Job.driverXpPerPayout or 0)
                            totalPay = totalPay + pay
                            totalXp = totalXp + xp
                            owned.lastPaid = owned.lastPaid + (intervalsDue * interval)
                            profile.drivers[driver.id] = owned
                            changed = true
                        end
                    end
                end

                if totalPay > 0 then
                    addBankMoney(src, totalPay, 'hh-freight-driver-auto-pay')
                    profile.totalEarned = (profile.totalEarned or 0) + totalPay
                    notify(src, ('%s: hired drivers auto-paid $%s to your bank.'):format(Config.BrandName, totalPay), 'success')
                end

                if totalXp > 0 then
                    profile, _ = addXp(src, profile, totalXp)
                elseif changed then
                    saveProfile(src, profile)
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    activeJobs[src] = nil
end)
