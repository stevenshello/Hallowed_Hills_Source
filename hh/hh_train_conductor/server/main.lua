local QBCore = exports['qb-core']:GetCoreObject()
local ActiveJobs = {}

local function getActiveTrainPayload()
    local payload = {}
    for owner, job in pairs(ActiveJobs) do
        if job.trainNetId then
            payload[#payload + 1] = {
                owner = owner,
                token = job.token,
                routeId = job.routeId,
                netId = job.trainNetId,
                seats = job.passengerSeats or {}
            }
        end
    end
    return payload
end

local function broadcastActiveTrains(target)
    TriggerClientEvent('hh_train:client:updateActiveTrains', target or -1, getActiveTrainPayload())
end

local function releasePassengerFromJobs(passengerSrc, reason, skipClientNotify)
    local changed = false

    for owner, job in pairs(ActiveJobs) do
        for seatIndex, record in pairs(job.passengerSeats or {}) do
            if record and record.src == passengerSrc then
                job.passengerSeats[seatIndex] = nil
                changed = true
            end
        end
    end

    if changed then
        if not skipClientNotify then
            TriggerClientEvent('hh_train:client:forceLeavePassengerSeat', passengerSrc, reason or 'Passenger seat released.')
        end
        broadcastActiveTrains()
    end
end

local function clearPassengersForJob(owner, reason)
    local job = ActiveJobs[owner]
    if not job or not job.passengerSeats then return end

    for seatIndex, record in pairs(job.passengerSeats) do
        if record and record.src then
            TriggerClientEvent('hh_train:client:forceLeavePassengerSeat', record.src, reason or 'Train route ended. Passenger seat released.')
        end
        job.passengerSeats[seatIndex] = nil
    end

    broadcastActiveTrains()
end

local function notify(src, msg, msgType, length)
    TriggerClientEvent('QBCore:Notify', src, msg, msgType or 'primary', length or 5000)
end

local function roundToNearest(value, nearest)
    nearest = tonumber(nearest or 1) or 1
    if nearest <= 1 then return math.floor((tonumber(value) or 0) + 0.5) end
    return math.floor(((tonumber(value) or 0) / nearest) + 0.5) * nearest
end

local function applyPayBalance(amount, level, isRouteBonus)
    local eco = Config.Economy or {}
    local multiplier = tonumber(isRouteBonus and eco.routeBonusPayMultiplier or eco.payMultiplier) or 1.0
    local levelBonus = math.min(((tonumber(level or 1) or 1) - 1) * (tonumber(eco.levelPayBonusPerLevel) or 0.0), tonumber(eco.levelPayBonusCap) or 0.0)
    local balanced = (tonumber(amount) or 0) * multiplier * (1.0 + levelBonus)
    return math.max(0, roundToNearest(balanced, eco.roundPayToNearest or 1))
end

local function applyXPBalance(amount)
    local multiplier = tonumber((Config.Economy or {}).xpMultiplier) or 1.0
    return math.max(0, math.floor(((tonumber(amount) or 0) * multiplier) + 0.5))
end

local function getXP(Player)
    return tonumber(Player.PlayerData.metadata[Config.MetadataXP] or 0) or 0
end

local function getLevelFromXP(xp)
    local level = 1
    for lvl, needed in pairs(Config.Levels) do
        if xp >= needed and lvl > level then
            level = lvl
        end
    end
    return math.min(level, Config.MaxConductorLevel or 30)
end


local function getDriverConfig()
    return Config.HiredDrivers or {}
end

local function getDriverStorage(Player)
    local cfg = getDriverConfig()
    local key = cfg.metadata or 'hh_train_hired_drivers'
    local raw = Player.PlayerData.metadata and Player.PlayerData.metadata[key] or nil
    if type(raw) ~= 'table' then raw = {} end
    if type(raw.counts) ~= 'table' then raw.counts = {} end
    return raw
end

local function saveDriverStorage(Player, storage)
    local cfg = getDriverConfig()
    local key = cfg.metadata or 'hh_train_hired_drivers'
    storage = storage or { counts = {} }
    if type(storage.counts) ~= 'table' then storage.counts = {} end
    storage.updatedAt = os.time()
    Player.Functions.SetMetaData(key, storage)
end

local function getDriverCount(storage, gradeId)
    storage = storage or {}
    storage.counts = storage.counts or {}
    return tonumber(storage.counts[gradeId] or 0) or 0
end

local function getTotalDrivers(storage)
    local total = 0
    storage = storage or {}
    for _, amount in pairs(storage.counts or {}) do
        total = total + (tonumber(amount) or 0)
    end
    return total
end

local function getDriverCapForLevel(level)
    local cfg = getDriverConfig()
    local caps = cfg.maxDriversByLevel or {}
    local bestLevel = -1
    local cap = 0
    level = tonumber(level or 1) or 1
    for lvl, amount in pairs(caps) do
        local numLvl = tonumber(lvl) or 0
        if numLvl <= level and numLvl >= bestLevel then
            bestLevel = numLvl
            cap = tonumber(amount) or 0
        end
    end
    return cap
end

local function getProjectedDriverPay(storage, level)
    local cfg = getDriverConfig()
    local eco = Config.Economy or {}
    local minTotal, maxTotal, xpTotal = 0, 0, 0
    local levelBonus = math.min(((tonumber(level or 1) or 1) - 1) * (tonumber(eco.levelPayBonusPerLevel) or 0.0), tonumber(eco.levelPayBonusCap) or 0.0)
    local mult = tonumber(eco.driverPayMultiplier or 1.0) or 1.0

    for gradeId, grade in pairs(cfg.grades or {}) do
        local count = getDriverCount(storage, gradeId)
        if count > 0 then
            minTotal = minTotal + ((tonumber(grade.payMin or 0) or 0) * count)
            maxTotal = maxTotal + ((tonumber(grade.payMax or 0) or 0) * count)
            xpTotal = xpTotal + ((tonumber(grade.xp or 0) or 0) * count)
        end
    end

    minTotal = roundToNearest(minTotal * mult * (1.0 + levelBonus), (Config.Economy or {}).roundPayToNearest or 1)
    maxTotal = roundToNearest(maxTotal * mult * (1.0 + levelBonus), (Config.Economy or {}).roundPayToNearest or 1)
    return minTotal, maxTotal, xpTotal
end

local function buildDriverInfo(Player)
    local cfg = getDriverConfig()
    local xp = getXP(Player)
    local level = getLevelFromXP(xp)
    local storage = getDriverStorage(Player)
    local cap = getDriverCapForLevel(level)
    local total = getTotalDrivers(storage)
    local minPay, maxPay, xpGain = getProjectedDriverPay(storage, level)
    return {
        enabled = cfg.enabled == true,
        level = level,
        xp = xp,
        cap = cap,
        total = total,
        counts = storage.counts or {},
        intervalMinutes = tonumber(cfg.payoutIntervalMinutes or 20) or 20,
        projectedPayMin = minPay,
        projectedPayMax = maxPay,
        projectedXP = xpGain,
        grades = cfg.grades or {},
        order = cfg.order or {}
    }
end

local function randomToken()
    return tostring(math.random(100000, 999999)) .. tostring(os.time()) .. tostring(math.random(100000, 999999))
end

local function canWork(Player)
    if not Config.RequireJob then return true, nil end

    local job = Player.PlayerData.job or {}
    if job.name ~= Config.JobName then
        return false, 'You are not hired as a Train Conductor.'
    end

    if Config.RequireOnDuty and not job.onduty then
        return false, 'Clock in before taking a train route.'
    end

    return true, nil
end


local function buildProfile(src, Player)
    local xp = getXP(Player)
    return {
        xp = xp,
        level = getLevelFromXP(xp),
        active = ActiveJobs[src] ~= nil,
        requireJob = Config.RequireJob,
        requireOnDuty = Config.RequireOnDuty,
        jobName = Config.JobName,
        currentJob = Player.PlayerData.job and Player.PlayerData.job.name or 'unknown',
        onDuty = Player.PlayerData.job and Player.PlayerData.job.onduty or false,
        drivers = buildDriverInfo(Player)
    }
end

QBCore.Functions.CreateCallback('hh_train:server:getProfile', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({ xp = 0, level = 1, active = false })
        return
    end

    cb(buildProfile(source, Player))
end)


QBCore.Functions.CreateCallback('hh_train:server:getDriverInfo', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({ enabled = false, level = 1, total = 0, cap = 0, counts = {}, grades = {}, order = {} })
        return
    end
    cb(buildDriverInfo(Player))
end)

RegisterNetEvent('hh_train:server:hireDriver', function(gradeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local cfg = getDriverConfig()
    if cfg.enabled ~= true then
        notify(src, 'Hireable drivers are disabled.', 'error')
        return
    end

    gradeId = tostring(gradeId or '')
    local grade = cfg.grades and cfg.grades[gradeId] or nil
    if not grade then
        notify(src, 'That driver type does not exist.', 'error')
        return
    end

    local ok, reason = canWork(Player)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local level = getLevelFromXP(getXP(Player))
    if level < (tonumber(grade.unlockLevel or 1) or 1) then
        notify(src, ('You need conductor level %s to hire %s.'):format(grade.unlockLevel or 1, grade.label or gradeId), 'error')
        return
    end

    local storage = getDriverStorage(Player)
    local total = getTotalDrivers(storage)
    local cap = getDriverCapForLevel(level)
    if total >= cap then
        notify(src, ('Driver roster full: %s/%s. Level up to hire more drivers.'):format(total, cap), 'error', 6500)
        return
    end

    local cost = tonumber(grade.cost or 0) or 0
    local payType = cfg.hirePayType or Config.PayType or 'bank'
    local money = Player.PlayerData.money and tonumber(Player.PlayerData.money[payType] or 0) or 0
    if money < cost then
        notify(src, ('Not enough %s. %s costs $%s.'):format(payType, grade.label or 'Driver', cost), 'error')
        return
    end

    if cost > 0 then
        local removed = Player.Functions.RemoveMoney(payType, cost, 'hh-train-hire-driver')
        if not removed then
            notify(src, ('Could not remove $%s %s for the driver hire.'):format(cost, payType), 'error')
            return
        end
    end

    storage.counts[gradeId] = getDriverCount(storage, gradeId) + 1
    saveDriverStorage(Player, storage)

    notify(src, ('Hired %s for $%s. Driver roster: %s/%s.'):format(grade.label or gradeId, cost, getTotalDrivers(storage), cap), 'success', 8000)
    TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
    TriggerClientEvent('hh_train:client:refreshDriverMenu', src, buildDriverInfo(Player))
end)

RegisterNetEvent('hh_train:server:fireDriver', function(gradeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local cfg = getDriverConfig()
    if cfg.enabled ~= true then return end

    gradeId = tostring(gradeId or '')
    local grade = cfg.grades and cfg.grades[gradeId] or nil
    if not grade then return end

    local storage = getDriverStorage(Player)
    local count = getDriverCount(storage, gradeId)
    if count <= 0 then
        notify(src, 'You do not have that driver type hired.', 'error')
        return
    end

    storage.counts[gradeId] = count - 1
    if storage.counts[gradeId] <= 0 then storage.counts[gradeId] = nil end
    saveDriverStorage(Player, storage)

    notify(src, ('Released one %s. No refund, boss — HR paperwork is brutal.'):format(grade.label or gradeId), 'primary', 6500)
    TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
    TriggerClientEvent('hh_train:client:refreshDriverMenu', src, buildDriverInfo(Player))
end)

RegisterNetEvent('hh_train:server:requestProfile', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
end)

RegisterNetEvent('hh_train:server:requestDriverInfo', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        TriggerClientEvent('hh_train:client:refreshDriverMenu', src, {
            enabled = false,
            level = 1,
            total = 0,
            cap = 0,
            counts = {},
            grades = {},
            order = {}
        })
        return
    end

    TriggerClientEvent('hh_train:client:refreshDriverMenu', src, buildDriverInfo(Player))
end)

RegisterNetEvent('hh_train:server:startRoute', function(routeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local route = Config.Routes[routeId]
    if not route then
        notify(src, 'That rail route does not exist.', 'error')
        return
    end

    if ActiveJobs[src] then
        notify(src, 'You already have an active rail route. Return the train first.', 'error')
        return
    end

    local ok, reason = canWork(Player)
    if not ok then
        notify(src, reason, 'error')
        return
    end

    local xp = getXP(Player)
    local level = getLevelFromXP(xp)
    if level < (route.minLevel or 1) then
        notify(src, ('You need conductor level %s for this route. Current level: %s.'):format(route.minLevel, level), 'error')
        return
    end

    local token = randomToken()
    ActiveJobs[src] = {
        routeId = routeId,
        token = token,
        stopIndex = 1,
        startedAt = os.time(),
        completedStops = 0,
        trainNetId = nil,
        passengerSeats = {}
    }

    TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
    TriggerClientEvent('hh_train:client:startRoute', src, routeId, token)
    notify(src, ('Route assigned: %s. Keep it smooth, conductor.'):format(route.label), 'success')
end)

RegisterNetEvent('hh_train:server:registerTrain', function(token, netId, routeId)
    local src = source
    local job = ActiveJobs[src]
    if not job or job.token ~= token then return end

    job.trainNetId = tonumber(netId)
    job.routeId = routeId or job.routeId
    job.passengerSeats = job.passengerSeats or {}

    broadcastActiveTrains()
end)

RegisterNetEvent('hh_train:server:requestActiveTrains', function()
    broadcastActiveTrains(source)
end)

RegisterNetEvent('hh_train:server:requestPassengerSeat', function(owner, requestedSeat, strictSeat)
    local src = source
    if not Config.PassengerSeatsEnabled then
        notify(src, 'Passenger seating is disabled.', 'error')
        return
    end

    owner = tonumber(owner)
    local job = owner and ActiveJobs[owner] or nil
    if not job or not job.trainNetId then
        notify(src, 'That HH train is no longer active.', 'error')
        return
    end

    if src == owner then
        notify(src, 'You are the conductor. Use the engine cab instead.', 'primary')
        return
    end

    local seatCount = tonumber(Config.PassengerSeatCount or 8) or 8
    local chosenSeat = nil
    requestedSeat = tonumber(requestedSeat)

    local strict = strictSeat == true

    if requestedSeat and (requestedSeat < 1 or requestedSeat > seatCount) then
        notify(src, ('Use a passenger seat from 1-%s.'):format(seatCount), 'error')
        return
    end

    if requestedSeat and requestedSeat >= 1 and requestedSeat <= seatCount then
        if not job.passengerSeats[requestedSeat] then
            chosenSeat = requestedSeat
        elseif strict then
            notify(src, ('Seat %s is already taken. Pick another open seat.'):format(requestedSeat), 'error', 5500)
            return
        else
            notify(src, ('Seat %s is already taken. Picking the next open seat.'):format(requestedSeat), 'primary', 4500)
        end
    end

    if not chosenSeat then
        for seat = 1, seatCount do
            if not job.passengerSeats[seat] then
                chosenSeat = seat
                break
            end
        end
    end

    if not chosenSeat then
        notify(src, 'No open passenger seats on this train.', 'error')
        return
    end

    -- Release any previous HH train seat only after the new chosen seat is confirmed.
    -- This prevents a passenger from losing their old server-tracked seat if a selected seat was taken in a race.
    releasePassengerFromJobs(src, nil, true)

    local Player = QBCore.Functions.GetPlayer(src)
    local name = ('Passenger %s'):format(src)
    if Player and Player.PlayerData and Player.PlayerData.charinfo then
        local ci = Player.PlayerData.charinfo
        name = ((ci.firstname or 'Passenger') .. ' ' .. (ci.lastname or tostring(src))):gsub('^%s*(.-)%s*$', '%1')
    end

    job.passengerSeats[chosenSeat] = {
        src = src,
        name = name
    }

    TriggerClientEvent('hh_train:client:passengerSeatApproved', src, owner, job.token, job.trainNetId, chosenSeat)
    broadcastActiveTrains()
end)

RegisterNetEvent('hh_train:server:releasePassengerSeat', function(owner, token, seatIndex)
    local src = source
    owner = tonumber(owner)
    seatIndex = tonumber(seatIndex)

    local job = owner and ActiveJobs[owner] or nil
    if not job or job.token ~= token or not seatIndex then
        releasePassengerFromJobs(src, nil, true)
        return
    end

    local record = job.passengerSeats and job.passengerSeats[seatIndex]
    if record and record.src == src then
        job.passengerSeats[seatIndex] = nil
        broadcastActiveTrains()
    else
        releasePassengerFromJobs(src, nil, true)
    end
end)

RegisterNetEvent('hh_train:server:completeStop', function(token, stopIndex)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local job = ActiveJobs[src]
    if not job or job.token ~= token then
        notify(src, 'Rail job validation failed. Start a fresh route.', 'error')
        return
    end

    local route = Config.Routes[job.routeId]
    if not route or not route.stops or not route.stops[stopIndex] then
        notify(src, 'Rail stop validation failed.', 'error')
        return
    end

    if stopIndex ~= job.stopIndex then
        notify(src, 'Wrong stop order. Follow the route list.', 'error')
        return
    end

    local stop = route.stops[stopIndex]
    local oldXP = getXP(Player)
    local oldLevel = getLevelFromXP(oldXP)
    local basePay = math.random(stop.payMin or 250, stop.payMax or 500)
    local pay = applyPayBalance(basePay, oldLevel, false)
    local xpGain = applyXPBalance(route.xpPerStop or 25)

    local payType = Config.PayType or 'bank'
    Player.Functions.AddMoney(payType, pay, 'hh-train-stop')

    local newXP = oldXP + xpGain
    Player.Functions.SetMetaData(Config.MetadataXP, newXP)
    local newLevel = getLevelFromXP(newXP)

    job.completedStops = job.completedStops + 1
    job.stopIndex = job.stopIndex + 1

    notify(src, ('Stop complete: %s | +$%s deposited to bank | +%s XP'):format(stop.label, pay, xpGain), 'success', 6500)

    if newLevel > oldLevel then
        notify(src, ('Conductor level up! You are now level %s. New speed unlocks are active.'):format(newLevel), 'success', 7000)
    end

    TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))

    if job.stopIndex > #route.stops then
        local bonusPay = applyPayBalance(route.bonusPay or 0, newLevel, true)
        local bonusXP = applyXPBalance(route.bonusXP or 0)

        if bonusPay > 0 then
            Player.Functions.AddMoney(Config.PayType or 'bank', bonusPay, 'hh-train-route-bonus')
        end

        if bonusXP > 0 then
            local afterBonusXP = newXP + bonusXP
            Player.Functions.SetMetaData(Config.MetadataXP, afterBonusXP)
            local afterBonusLevel = getLevelFromXP(afterBonusXP)
            notify(src, ('Route finished bonus: +$%s deposited to bank | +%s XP'):format(bonusPay, bonusXP), 'primary', 7000)
            if afterBonusLevel > newLevel then
                notify(src, ('Conductor level up! You are now level %s. New speed unlocks are active.'):format(afterBonusLevel), 'success', 7000)
            end
            TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
        else
            notify(src, 'Route finished. Train cleanup will run automatically.', 'primary', 6500)
        end

        ActiveJobs[src].finished = true
        TriggerClientEvent('hh_train:client:routeFinished', src)
    else
        TriggerClientEvent('hh_train:client:advanceStop', src, job.stopIndex)
    end
end)

RegisterNetEvent('hh_train:server:endRoute', function(token, reason)
    local src = source
    local job = ActiveJobs[src]
    if job and (not token or token == job.token) then
        local trainNetId = job.trainNetId
        clearPassengersForJob(src, 'Train route ended. Passenger seat released.')

        -- Broadcast a delete request before dropping the job registry. Mission train
        -- ownership can migrate, so every nearby client gets a chance to remove it.
        if trainNetId then
            TriggerClientEvent('hh_train:client:deleteTrainNetId', -1, trainNetId, src)
        end

        ActiveJobs[src] = nil
        notify(src, reason or 'Rail route cleared.', 'primary')
        broadcastActiveTrains()
    end
end)


CreateThread(function()
    Wait(15000)
    while true do
        local cfg = getDriverConfig()
        local interval = math.max(1, tonumber(cfg.payoutIntervalMinutes or 20) or 20)
        Wait(interval * 60000)

        if cfg.enabled == true then
            local players = QBCore.Functions.GetQBPlayers and QBCore.Functions.GetQBPlayers() or {}
            for src, Player in pairs(players) do
                if Player then
                    local storage = getDriverStorage(Player)
                    local totalDrivers = getTotalDrivers(storage)
                    if totalDrivers > 0 then
                        local oldXP = getXP(Player)
                        local oldLevel = getLevelFromXP(oldXP)
                        local payTotal = 0
                        local xpTotal = 0
                        local eco = Config.Economy or {}
                        local levelBonus = math.min((oldLevel - 1) * (tonumber(eco.levelPayBonusPerLevel) or 0.0), tonumber(eco.levelPayBonusCap) or 0.0)
                        local mult = tonumber(eco.driverPayMultiplier or 1.0) or 1.0

                        for gradeId, grade in pairs(cfg.grades or {}) do
                            local count = getDriverCount(storage, gradeId)
                            for _ = 1, count do
                                local rawPay = math.random(tonumber(grade.payMin or 0) or 0, tonumber(grade.payMax or 0) or 0)
                                payTotal = payTotal + roundToNearest(rawPay * mult * (1.0 + levelBonus), eco.roundPayToNearest or 1)
                                xpTotal = xpTotal + (tonumber(grade.xp or 0) or 0)
                            end
                        end

                        if payTotal > 0 then
                            Player.Functions.AddMoney(cfg.payType or 'bank', payTotal, 'hh-train-hired-driver-payout')
                        end

                        if cfg.xpPerDriverPayout ~= false and xpTotal > 0 then
                            local newXP = oldXP + applyXPBalance(xpTotal)
                            Player.Functions.SetMetaData(Config.MetadataXP, newXP)
                            local newLevel = getLevelFromXP(newXP)
                            if newLevel > oldLevel then
                                notify(src, ('Your hired drivers leveled you up to conductor level %s.'):format(newLevel), 'success', 7000)
                            end
                        end

                        if payTotal > 0 or xpTotal > 0 then
                            notify(src, ('Hired rail drivers completed interval work: +$%s %s | +%s XP | Drivers: %s'):format(payTotal, cfg.payType or 'bank', cfg.xpPerDriverPayout ~= false and applyXPBalance(xpTotal) or 0, totalDrivers), 'success', 9000)
                            TriggerClientEvent('hh_train:client:receiveProfile', src, buildProfile(src, Player))
                        end
                    end
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local job = ActiveJobs[src]
    if job then
        clearPassengersForJob(src, 'The conductor disconnected. Passenger seat released.')
        if job.trainNetId then
            TriggerClientEvent('hh_train:client:deleteTrainNetId', -1, job.trainNetId, src)
        end
        ActiveJobs[src] = nil
        broadcastActiveTrains()
    end

    releasePassengerFromJobs(src, 'Passenger disconnected.', true)
end)
