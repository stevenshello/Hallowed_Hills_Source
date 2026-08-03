local QBCore = exports[Config.CoreName]:GetCoreObject()
local ActiveJobs = {}
local StartCooldown = {}
local StepCooldown = {}
local DestroyLocks = {}

local function Notify(src, msg, msgType, length)
    TriggerClientEvent('hh_civilianjobs:client:notify', src, msg, msgType or 'primary', length or 4500)
end

local function Debug(msg)
    if Config.Debug then print(('[hh_civilian_jobs][server] %s'):format(msg)) end
end

local function CalculateLevel(xp)
    xp = tonumber(xp) or 0
    local level = 1
    for lvl = 1, Config.Progression.MaxLevel do
        local needed = Config.Progression.XPThresholds[lvl]
        if needed and xp >= needed then level = lvl end
    end
    return level
end

local function NextLevelXP(level)
    if level >= Config.Progression.MaxLevel then return 'MAX' end
    return Config.Progression.XPThresholds[level + 1] or 'MAX'
end

local function DefaultProfile()
    return {
        xp = 0,
        level = 1,
        drivers = {},
        completedSteps = 0,
        earned = 0
    }
end

local function GetProfile(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return DefaultProfile() end
    local meta = Player.PlayerData.metadata and Player.PlayerData.metadata.hh_civilian_jobs or nil
    if type(meta) ~= 'table' then meta = DefaultProfile() end
    meta.xp = tonumber(meta.xp) or 0
    meta.level = CalculateLevel(meta.xp)
    meta.drivers = type(meta.drivers) == 'table' and meta.drivers or {}
    meta.completedSteps = tonumber(meta.completedSteps) or 0
    meta.earned = tonumber(meta.earned) or 0
    meta.nextLevelXP = NextLevelXP(meta.level)
    return meta
end

local function SaveProfile(src, profile)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    profile.level = CalculateLevel(profile.xp or 0)
    profile.nextLevelXP = NextLevelXP(profile.level)
    Player.Functions.SetMetaData('hh_civilian_jobs', profile)
end

local function AddXP(src, amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount <= 0 then return GetProfile(src) end
    local profile = GetProfile(src)
    local oldLevel = profile.level or 1
    profile.xp = (profile.xp or 0) + amount
    profile.level = CalculateLevel(profile.xp)
    SaveProfile(src, profile)
    if profile.level > oldLevel then
        Notify(src, ('HH Civilian Jobs level up! You are now level %s.'):format(profile.level), 'success', 8000)
    end
    return profile
end

local function AddEarned(src, amount)
    local profile = GetProfile(src)
    profile.earned = (profile.earned or 0) + (tonumber(amount) or 0)
    SaveProfile(src, profile)
end

local function IncrementCompleted(src)
    local profile = GetProfile(src)
    profile.completedSteps = (profile.completedSteps or 0) + 1
    SaveProfile(src, profile)
end

local function HasRequiredJob(Player, job)
    if not Config.RequirePlayerJob then return true end
    local current = Player.PlayerData.job and Player.PlayerData.job.name or 'unemployed'
    return current == job.jobName
end

local function FindVehicle(job, model)
    for _, vehicle in ipairs(job.vehicles or {}) do
        if vehicle.model == model then return vehicle end
    end
    return nil
end

local function GetPaidStepCount(route)
    local count = 0
    for _, step in ipairs(route.steps or {}) do
        if step.action ~= 'pickup_ped' and step.action ~= 'pickup_object' then
            count = count + 1
        end
    end
    return math.max(count, 1)
end

local function MakePlate()
    local letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    local function ch()
        local i = math.random(1, #letters)
        return letters:sub(i, i)
    end
    return ('HH%s%s%03d'):format(ch(), ch(), math.random(0, 999))
end

local function PayForStep(src, jobName, routeId, stepIndex)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return 0, 0, 'Player missing.' end
    local job = Config.Jobs[jobName]
    local route = job and job.routes[routeId]
    local step = route and route.steps[stepIndex]
    if not step then return 0, 0, 'Invalid route step.' end

    if step.action == 'pickup_ped' or step.action == 'pickup_object' then
        return 0, 0, Config.Language.stepComplete
    end

    local profile = GetProfile(src)
    local level = profile.level or 1
    local bonus = math.min(Config.Progression.MaxPayBonus, (level - 1) * Config.Progression.LevelPayBonus)
    local rawPay = math.random(route.payMin or 100, route.payMax or 200)
    local pay = math.floor(rawPay * (1.0 + bonus))
    local xp = math.max(1, math.floor((route.xp or 20) / GetPaidStepCount(route)))

    Player.Functions.AddMoney(Config.PayAccount, pay, ('hh-civilian-%s'):format(jobName))
    AddXP(src, xp)
    AddEarned(src, pay)
    IncrementCompleted(src)

    return pay, xp, Config.Language.payout:format(pay, Config.PayAccount, xp)
end

QBCore.Functions.CreateCallback('hh_civilianjobs:server:getProfile', function(source, cb)
    cb(GetProfile(source))
end)


QBCore.Functions.CreateCallback('hh_civilianjobs:server:clearFinishedJob', function(source, cb)
    local src = source
    local active = ActiveJobs[src]
    if not active then cb(true, 'No active finished route to clear.') return end
    if not active.finished then cb(false, Config.Language.alreadyActive) return end

    ActiveJobs[src] = nil
    StepCooldown[src] = nil
    cb(true, 'Finished route cleared.')
end)

QBCore.Functions.CreateCallback('hh_civilianjobs:server:startJob', function(source, cb, jobName, routeId, vehicleModel)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then cb(false, 'Player not found.') return end

    if ActiveJobs[src] then cb(false, Config.Language.alreadyActive) return end
    if DestroyLocks[src] and os.time() < DestroyLocks[src] then
        cb(false, ('You are locked out from company vehicles for %s more seconds.'):format(DestroyLocks[src] - os.time()))
        return
    end
    if StartCooldown[src] and os.time() - StartCooldown[src] < Config.StartCooldownSeconds then
        cb(false, 'Slow down before starting another job.')
        return
    end

    local job = Config.Jobs[jobName]
    if not job or not job.enabled then cb(false, 'That job is disabled.') return end
    if not HasRequiredJob(Player, job) then cb(false, Config.Language.wrongJob) return end

    local route = job.routes and job.routes[routeId]
    if not route then cb(false, 'Invalid route selected.') return end

    local vehicle = FindVehicle(job, vehicleModel)
    if not vehicle then cb(false, 'Invalid vehicle selected.') return end

    local profile = GetProfile(src)
    if profile.level < (route.minLevel or 1) or profile.level < (vehicle.minLevel or 1) then
        cb(false, Config.Language.tooLow)
        return
    end

    StartCooldown[src] = os.time()
    local plate = MakePlate()
    ActiveJobs[src] = {
        job = jobName,
        route = routeId,
        vehicleModel = vehicleModel,
        plate = plate,
        step = 1,
        started = os.time(),
        finished = false
    }

    Debug(('Started %s/%s for %s'):format(jobName, routeId, src))
    cb(true, { vehicleModel = vehicleModel, plate = plate })
end)

QBCore.Functions.CreateCallback('hh_civilianjobs:server:completeStep', function(source, cb, jobName, routeId, stepIndex)
    local src = source
    local active = ActiveJobs[src]
    if not active then cb(false, Config.Language.noActive) return end
    if active.finished then cb(false, 'This route is already complete. Return the vehicle.') return end
    if active.job ~= jobName or active.route ~= routeId or active.step ~= stepIndex then
        cb(false, 'Job step validation failed.')
        return
    end
    if StepCooldown[src] and os.time() - StepCooldown[src] < Config.StepCooldownSeconds then
        cb(false, 'Slow down before completing another objective.')
        return
    end

    local job = Config.Jobs[jobName]
    local route = job and job.routes[routeId]
    local step = route and route.steps[stepIndex]
    if not step then cb(false, 'Invalid step.') return end

    StepCooldown[src] = os.time()
    local pay, xp, msg = PayForStep(src, jobName, routeId, stepIndex)
    active.step = active.step + 1

    local completed = active.step > #(route.steps or {})
    if completed then
        active.finished = true
        if not Config.ReturnVehicleRequired then ActiveJobs[src] = nil end
    end

    cb(true, {
        completed = completed,
        pay = pay,
        xp = xp,
        message = msg
    })
end)

RegisterNetEvent('hh_civilianjobs:server:returnVehicle', function(destroyed)
    local src = source
    if not ActiveJobs[src] then
        Notify(src, Config.Language.noActive, 'error')
        return
    end

    if destroyed and Config.VehicleDestroyPenalty then
        DestroyLocks[src] = os.time() + Config.VehicleDestroyLockSeconds
        Notify(src, Config.Language.vehicleDestroyed, 'error', 6500)
    else
        Notify(src, Config.Language.vehicleReturned or Config.Language.jobCancelled, 'success')
    end
    ActiveJobs[src] = nil
end)

RegisterNetEvent('hh_civilianjobs:server:cancelJob', function(reason)
    local src = source
    ActiveJobs[src] = nil
    Debug(('Cancelled job for %s: %s'):format(src, tostring(reason)))
end)

RegisterNetEvent('hh_civilianjobs:server:hireDriver', function(grade)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local driver = Config.DriverGrades[grade]
    if not driver then return end

    local profile = GetProfile(src)
    local level = profile.level or 1
    if level < (driver.minLevel or 1) then
        Notify(src, Config.Language.tooLow, 'error')
        return
    end

    profile.drivers[grade] = tonumber(profile.drivers[grade]) or 0
    if profile.drivers[grade] >= (driver.maxOwned or 1) then
        Notify(src, Config.Language.maxDrivers, 'error')
        return
    end

    local cost = tonumber(driver.hireCost) or 0
    local bank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
    local cash = Player.PlayerData.money and Player.PlayerData.money.cash or 0
    local account = bank >= cost and 'bank' or 'cash'
    if (account == 'bank' and bank < cost) or (account == 'cash' and cash < cost) then
        Notify(src, Config.Language.notEnoughMoney, 'error')
        return
    end

    Player.Functions.RemoveMoney(account, cost, ('hh-hire-driver-%s'):format(grade))
    profile.drivers[grade] = profile.drivers[grade] + 1
    SaveProfile(src, profile)
    Notify(src, Config.Language.driverHired, 'success')
end)

local function ProcessDriverPayouts()
    local players = QBCore.Functions.GetQBPlayers()
    for src, Player in pairs(players) do
        local profile = GetProfile(src)
        local totalPay = 0
        local totalXP = 0
        for grade, owned in pairs(profile.drivers or {}) do
            local driver = Config.DriverGrades[grade]
            owned = tonumber(owned) or 0
            if driver and owned > 0 then
                totalPay = totalPay + ((tonumber(driver.payout) or 0) * owned)
                totalXP = totalXP + ((tonumber(driver.xp) or 0) * owned)
            end
        end

        if totalPay > 0 then
            Player.Functions.AddMoney(Config.PayAccount, totalPay, 'hh-civilian-driver-payout')
            AddXP(src, totalXP)
            AddEarned(src, totalPay)
            Notify(src, Config.Language.driverPayout:format(totalPay, totalXP), 'success', 7500)
        end
    end
end

CreateThread(function()
    while true do
        Wait(math.max(1, Config.DriverPayoutIntervalMinutes) * 60000)
        ProcessDriverPayouts()
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    ActiveJobs[src] = nil
    StartCooldown[src] = nil
    StepCooldown[src] = nil
    DestroyLocks[src] = nil
end)

CreateThread(function()
    Wait(2000)
    if QBCore.Functions.CreateUseableItem then
        QBCore.Functions.CreateUseableItem('diving_gear', function(source)
            TriggerClientEvent('hh_civilianjobs:client:toggleScuba', source)
        end)
    end
end)
