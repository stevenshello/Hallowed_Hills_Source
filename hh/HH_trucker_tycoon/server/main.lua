local QBCore = exports[Config.CoreResource]:GetCoreObject()

local ActiveJobs = {}
local LastCompleted = {}

local function Notify(src, message, msgType, length)
    TriggerClientEvent('QBCore:Notify', src, message, msgType or 'primary', length or 4500)
end

local function GetCitizenId(Player)
    if not Player or not Player.PlayerData then return nil end
    return Player.PlayerData.citizenid
end

local function GetJob(jobId)
    for _, job in ipairs(Config.Jobs or {}) do
        if job.id == jobId then return job end
    end
    return nil
end

local function GetTruck(truckId)
    for _, truck in ipairs(Config.Trucks or {}) do
        if truck.id == truckId then return truck end
    end
    return nil
end

local function GetTrailer(trailerId)
    for _, trailer in ipairs(Config.Trailers or {}) do
        if trailer.id == trailerId then return trailer end
    end
    return nil
end

local function GetDriver(driverId)
    for _, driver in ipairs((Config.CompanyDrivers and Config.CompanyDrivers.drivers) or {}) do
        if driver.id == driverId then return driver end
    end
    return nil
end

local function IsInList(list, id)
    for _, value in ipairs(list or {}) do
        if value == id then return true end
    end
    return false
end

local function LevelFromXp(xp)
    xp = tonumber(xp or 0) or 0
    local level = Config.Progression.startingLevel or 1
    local maxLevel = Config.Progression.maxLevel or 10

    for i = 1, maxLevel do
        local entry = Config.Progression.levels and Config.Progression.levels[i]
        if entry and xp >= (entry.xp or 0) then
            level = i
        end
    end

    return level
end

local function XpForLevel(level)
    local entry = Config.Progression.levels and Config.Progression.levels[level]
    return entry and entry.xp or 0
end

local function LevelLabel(level)
    local entry = Config.Progression.levels and Config.Progression.levels[level]
    return entry and entry.label or ('Level %s'):format(level)
end

local function HiredCount(progress)
    local count = 0
    for _, owned in pairs(progress.hiredDrivers or {}) do
        if owned then count = count + 1 end
    end
    return count
end

local function GetDefaultProgress()
    local now = os.time()
    local xp = 0
    return {
        xp = xp,
        level = LevelFromXp(xp),
        levelLabel = LevelLabel(LevelFromXp(xp)),
        jobsCompleted = 0,
        hiredDrivers = {},
        driverBank = 0,
        driverLastTick = now
    }
end

local function NormalizeProgress(raw)
    local progress = type(raw) == 'table' and raw or GetDefaultProgress()

    progress.xp = tonumber(progress.xp or 0) or 0
    progress.level = LevelFromXp(progress.xp)
    progress.levelLabel = LevelLabel(progress.level)
    progress.jobsCompleted = tonumber(progress.jobsCompleted or 0) or 0
    progress.hiredDrivers = type(progress.hiredDrivers) == 'table' and progress.hiredDrivers or {}
    progress.driverBank = tonumber(progress.driverBank or 0) or 0
    progress.driverLastTick = tonumber(progress.driverLastTick or os.time()) or os.time()
    progress.hiredCount = HiredCount(progress)

    local maxLevel = Config.Progression.maxLevel or 10
    progress.currentLevelXp = XpForLevel(progress.level)
    progress.nextLevelXp = progress.level < maxLevel and XpForLevel(progress.level + 1) or progress.currentLevelXp
    progress.xpIntoLevel = math.max(0, progress.xp - progress.currentLevelXp)
    progress.xpToNext = progress.level < maxLevel and math.max(0, progress.nextLevelXp - progress.xp) or 0

    return progress
end

local function SaveProgress(Player, progress)
    progress = NormalizeProgress(progress)
    Player.Functions.SetMetaData(Config.Progression.metadataKey or 'hhtrucker', progress)
    return progress
end

local function GetDriverIntervalSeconds()
    local minutes = tonumber(Config.CompanyDrivers and Config.CompanyDrivers.intervalMinutes or 20) or 20
    if minutes < 1 then minutes = 20 end
    return math.floor(minutes * 60)
end

local function GetDriverIntervalPay(driver)
    -- New preferred field is passivePerInterval. Keep passivePerHour fallback so older configs do not break.
    local intervalPay = tonumber(driver.passivePerInterval or driver.passivePerTick)
    if intervalPay then return intervalPay end

    local hourly = tonumber(driver.passivePerHour or 0) or 0
    return math.floor((hourly / 60) * ((tonumber(Config.CompanyDrivers and Config.CompanyDrivers.intervalMinutes or 20) or 20)))
end

local function ApplyDriverEarnings(progress)
    progress = NormalizeProgress(progress)

    if not Config.CompanyDrivers or not Config.CompanyDrivers.enabled then
        progress.driverLastTick = os.time()
        return progress, 0
    end

    local now = os.time()
    local lastTick = tonumber(progress.driverLastTick or now) or now
    local elapsed = math.max(0, now - lastTick)
    local maxSeconds = math.max(0, tonumber(Config.Progression.driverPassiveMaxHours or 24) or 24) * 3600
    local intervalSeconds = GetDriverIntervalSeconds()

    if maxSeconds > 0 then
        elapsed = math.min(elapsed, maxSeconds)
    end

    local completedIntervals = math.floor(elapsed / intervalSeconds)
    if completedIntervals <= 0 then
        return progress, 0
    end

    local perInterval = 0
    for _, driver in ipairs((Config.CompanyDrivers and Config.CompanyDrivers.drivers) or {}) do
        if progress.hiredDrivers and progress.hiredDrivers[driver.id] then
            perInterval = perInterval + GetDriverIntervalPay(driver)
        end
    end

    local earned = math.floor(perInterval * completedIntervals)
    if earned > 0 then
        progress.driverBank = math.floor((tonumber(progress.driverBank or 0) or 0) + earned)
    end

    -- Keep leftover time instead of resetting the timer to now.
    -- Example: 25 minutes elapsed = pay 1 interval, keep 5 minutes toward the next one.
    progress.driverLastTick = lastTick + (completedIntervals * intervalSeconds)
    if progress.driverLastTick > now then
        progress.driverLastTick = now
    end

    progress = NormalizeProgress(progress)
    return progress, earned
end

local function GetProgress(Player, applyPassive)
    local key = Config.Progression.metadataKey or 'hhtrucker'
    local raw = Player.PlayerData.metadata and Player.PlayerData.metadata[key] or nil
    local progress = NormalizeProgress(raw)

    if applyPassive then
        progress = ApplyDriverEarnings(progress)
    end

    return SaveProgress(Player, progress)
end

local function GetDriverBonus(progress)
    local bonus = 0.0

    for _, driver in ipairs((Config.CompanyDrivers and Config.CompanyDrivers.drivers) or {}) do
        if progress.hiredDrivers and progress.hiredDrivers[driver.id] then
            bonus = bonus + (tonumber(driver.payoutBonus or 0.0) or 0.0)
        end
    end

    return bonus
end

local function ValidateSelection(progress, jobId, truckId, trailerId)
    local job = GetJob(jobId)
    local truck = GetTruck(truckId)
    local trailer = trailerId and GetTrailer(trailerId) or nil

    if not job then return false, 'Invalid trucking job.' end
    if not truck then return false, 'Invalid truck selection.' end

    if progress.level < (job.minLevel or 1) then
        return false, ('This job requires trucking level %s.'):format(job.minLevel or 1)
    end

    if progress.level < (truck.minLevel or 1) then
        return false, ('%s unlocks at trucking level %s.'):format(truck.label or 'That truck', truck.minLevel or 1)
    end

    if not IsInList(job.allowedTrucks, truck.id) then
        return false, 'That truck is not allowed for this route.'
    end

    if job.type ~= 'box' then
        if not trailer then return false, 'This job requires a trailer.' end
        if progress.level < (trailer.minLevel or 1) then
            return false, ('%s unlocks at trucking level %s.'):format(trailer.label or 'That trailer', trailer.minLevel or 1)
        end
        if not IsInList(job.allowedTrailers, trailer.id) then
            return false, 'That trailer is not allowed for this route.'
        end
    else
        if trailerId then return false, 'This job does not use a trailer.' end
    end

    return true, nil, job, truck, trailer
end

QBCore.Functions.CreateCallback('hh_trucker_tycoon:server:getProgress', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb(GetDefaultProgress())
        return
    end

    cb(GetProgress(Player, true))
end)

-- Kept for older client code compatibility.
QBCore.Functions.CreateCallback('hh_trucker_tycoon:server:getDrivers', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({})
        return
    end

    local progress = GetProgress(Player, true)
    cb(progress.hiredDrivers or {})
end)

QBCore.Functions.CreateCallback('hh_trucker_tycoon:server:canStartJob', function(source, cb, jobId, truckId, trailerId)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb(false, 'Could not read player data.')
        return
    end

    if ActiveJobs[source] then
        cb(false, 'You already have an active trucking job.')
        return
    end

    local progress = GetProgress(Player, true)
    local ok, reason, job, truck, trailer = ValidateSelection(progress, jobId, truckId, trailerId)
    if not ok then
        cb(false, reason or 'Invalid trucking selection.', progress)
        return
    end

    ActiveJobs[source] = {
        jobId = job.id,
        truckId = truck.id,
        trailerId = trailer and trailer.id or nil,
        startedAt = os.time()
    }

    cb(true, 'Job approved.', progress)
end)

RegisterNetEvent('hh_trucker_tycoon:server:startJob', function(jobId, truckId, trailerId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if ActiveJobs[src] then return end

    local progress = GetProgress(Player, true)
    local ok, reason, job, truck, trailer = ValidateSelection(progress, jobId, truckId, trailerId)
    if not ok then
        Notify(src, reason or 'Invalid trucking job.', 'error')
        return
    end

    ActiveJobs[src] = {
        jobId = job.id,
        truckId = truck.id,
        trailerId = trailer and trailer.id or nil,
        startedAt = os.time()
    }
end)

RegisterNetEvent('hh_trucker_tycoon:server:cancelJob', function()
    ActiveJobs[source] = nil
end)

RegisterNetEvent('hh_trucker_tycoon:server:completeJob', function(jobId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local active = ActiveJobs[src]
    if not active or active.jobId ~= jobId then
        Notify(src, 'No matching active trucking job was found.', 'error')
        return
    end

    local now = os.time()
    if LastCompleted[src] and (now - LastCompleted[src]) < 10 then
        Notify(src, 'Slow down. Delivery payout is on cooldown.', 'error')
        return
    end

    local job = GetJob(jobId)
    if not job then
        Notify(src, 'Invalid trucking job payout.', 'error')
        ActiveJobs[src] = nil
        return
    end

    local progress = GetProgress(Player, true)
    local oldLevel = progress.level

    local basePay = math.random(job.pay.min or 0, job.pay.max or 0)
    local bonusPercent = GetDriverBonus(progress)
    local bonusPay = math.floor(basePay * bonusPercent)
    local totalPay = basePay + bonusPay
    local xpEarned = tonumber(job.xp or 100) or 100

    progress.xp = (tonumber(progress.xp or 0) or 0) + xpEarned
    progress.jobsCompleted = (tonumber(progress.jobsCompleted or 0) or 0) + 1
    progress = SaveProgress(Player, progress)

    ActiveJobs[src] = nil
    LastCompleted[src] = now

    Player.Functions.AddMoney('bank', totalPay, 'hh-trucker-delivery')

    local message = ('Route complete: $%s deposited. XP +%s.'):format(totalPay, xpEarned)
    if bonusPay > 0 then
        message = ('Route complete: $%s deposited. Driver bonus: +$%s. XP +%s.'):format(totalPay, bonusPay, xpEarned)
    end

    Notify(src, message, 'success', 7000)

    if progress.level > oldLevel then
        Notify(src, ('Trucking level up! Level %s - %s'):format(progress.level, progress.levelLabel), 'success', 9000)
    end
end)

RegisterNetEvent('hh_trucker_tycoon:server:hireDriver', function(driverId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Config.CompanyDrivers or not Config.CompanyDrivers.enabled then
        Notify(src, 'Company drivers are disabled.', 'error')
        return
    end

    local driver = GetDriver(driverId)
    if not driver then
        Notify(src, 'Invalid driver selection.', 'error')
        return
    end

    local progress = GetProgress(Player, true)

    if progress.level < (driver.minLevel or 1) then
        Notify(src, ('%s unlocks at trucking level %s.'):format(driver.label, driver.minLevel or 1), 'error')
        return
    end

    progress.hiredDrivers = progress.hiredDrivers or {}
    if progress.hiredDrivers[driver.id] then
        Notify(src, 'You already hired this driver.', 'error')
        return
    end

    local cost = tonumber(driver.cost or 0) or 0
    local removed = false

    if Player.PlayerData.money.bank >= cost then
        removed = Player.Functions.RemoveMoney('bank', cost, 'hh-trucker-hire-driver')
    elseif Player.PlayerData.money.cash >= cost then
        removed = Player.Functions.RemoveMoney('cash', cost, 'hh-trucker-hire-driver')
    end

    if not removed then
        Notify(src, ('You need $%s to hire %s.'):format(cost, driver.label), 'error')
        return
    end

    progress.hiredDrivers[driver.id] = true
    progress.driverLastTick = os.time()
    progress = SaveProgress(Player, progress)

    Notify(src, ('You hired %s. Delivery bonus: +%s%%. Passive: $%s every %s minutes.'):format(driver.label, math.floor((driver.payoutBonus or 0) * 100), GetDriverIntervalPay(driver), Config.CompanyDrivers.intervalMinutes or 20), 'success', 7500)
    TriggerClientEvent('hh_trucker_tycoon:client:openDrivers', src)
end)

RegisterNetEvent('hh_trucker_tycoon:server:collectDriverEarnings', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local progress = GetProgress(Player, true)
    local amount = math.floor(tonumber(progress.driverBank or 0) or 0)

    if amount <= 0 then
        Notify(src, 'Your company drivers have no earnings to collect yet.', 'error')
        return
    end

    progress.driverBank = 0
    progress = SaveProgress(Player, progress)

    local account = (Config.CompanyDrivers and Config.CompanyDrivers.collectToAccount) or 'bank'
    Player.Functions.AddMoney(account, amount, 'hh-trucker-driver-earnings')
    Notify(src, ('Collected $%s from company drivers.'):format(amount), 'success', 6500)
    TriggerClientEvent('hh_trucker_tycoon:client:openMenu', src)
end)

AddEventHandler('playerDropped', function()
    local src = source
    ActiveJobs[src] = nil
    LastCompleted[src] = nil
end)
