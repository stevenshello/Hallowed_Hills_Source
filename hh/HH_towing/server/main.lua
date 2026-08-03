local QBCore = exports['qb-core']:GetCoreObject()

local Bail = {}
local PlayerTowState = {}

local function Notify(src, message, msgType, length)
    TriggerClientEvent('QBCore:Notify', src, (Config.Branding.NotifyPrefix or '') .. message, msgType or 'primary', length)
end

local function countTable(t)
    local count = 0
    for _ in pairs(t or {}) do count = count + 1 end
    return count
end

local function getPlayerState(src)
    if not PlayerTowState[src] then
        PlayerTowState[src] = {
            completed = 0,          -- vehicle count awaiting pay, kept for old style compatibility
            completedVehicles = 0,
            completedMissions = 0,
            pendingPay = 0,
            activeRoute = nil,
            activeTowNetId = nil,   -- first loaded vehicle, kept for old style compatibility
            activeTowNetIds = {},
            deliveredTowNetIds = {},
            activeModel = nil,
            activeModels = {},
            activeCoords = nil,
            activeManual = false,
            activeDropoffCoords = nil,
            activeDropoffManual = false,
            activeDifficulty = Config.DefaultDifficulty or 'roadside',
            activeDifficultyLabel = 'Roadside Breakdown',
            activePayMultiplier = 1.0,
            activeXpPerVehicle = (Config.Leveling and Config.Leveling.XPPerVehicleDefault) or 100,
            activeExpectedCount = 1,
            activeTowVehicle = Config.DefaultTowVehicle or 'towtruck',
        }
    end
    return PlayerTowState[src]
end

local function canUseTowJob(Player)
    if not Config.RequiredJob or Config.RequiredJob == false or Config.RequiredJob == '' then
        return true
    end
    return Player and Player.PlayerData and Player.PlayerData.job and Player.PlayerData.job.name == Config.RequiredJob
end

local function getTowVehicleConfig(key)
    if not key then return nil end
    if Config.TowVehicles and Config.TowVehicles[key] then
        return Config.TowVehicles[key]
    end
    if Config.Vehicles and Config.Vehicles[key] then
        return { label = Config.Vehicles[key], minLevel = 1, capacity = 1, attachMode = 'hook' }
    end
    return nil
end

local function getTowVehicleCapacity(key)
    local cfg = getTowVehicleConfig(key)
    local capacity = tonumber(cfg and cfg.capacity) or 1
    if capacity < 1 then capacity = 1 end
    if capacity > 2 then capacity = 2 end
    -- HH rule: no vehicle except flatbed can tow two cars.
    if key ~= 'flatbed' and capacity > 1 then capacity = 1 end
    return capacity
end

local function getPlayerTowLevel(Player)
    if not Player then return 1 end
    local profile = nil
    local metaKey = (Config.Leveling and Config.Leveling.MetaKey) or 'hh_towing'
    local meta = Player.PlayerData.metadata or {}
    if type(meta[metaKey]) == 'table' then profile = meta[metaKey] end
    return math.max(1, tonumber(profile and profile.level) or 1)
end

local function towVehicleUnlocked(Player, key)
    local cfg = getTowVehicleConfig(key)
    if not cfg then return false, 'Invalid tow vehicle.' end
    local level = getPlayerTowLevel(Player)
    local minLevel = tonumber(cfg.minLevel) or 1
    if level < minLevel then
        return false, (cfg.label or key) .. ' unlocks at tow level ' .. tostring(minLevel) .. '.'
    end
    return true
end

local function towVehicleCanHandleDifficulty(Player, key, diff)
    local ok, reason = towVehicleUnlocked(Player, key)
    if not ok then return false, reason end
    local required = tonumber(diff and diff.requiredVehicles) or 1
    local capacity = getTowVehicleCapacity(key)
    if diff and diff.requiresFlatbed == true and key ~= 'flatbed' then
        return false, 'This call requires the flatbed.'
    end
    if required > capacity then
        return false, 'Only the flatbed can tow two cars.'
    end
    return true
end

local function isNear(src, coords, distance)
    local ped = GetPlayerPed(src)
    if ped == 0 then return false end
    local playerCoords = GetEntityCoords(ped)
    return #(playerCoords - coords) <= distance
end

local function denyVehicleSpawn(src, message, msgType)
    if message then
        Notify(src, message, msgType or 'error')
    end
    TriggerClientEvent('qb-tow:client:SpawnVehicleDenied', src)
end

local function isNearTowStart(src)
    local distance = Config.TowTruckRequestDistance or 45.0
    local vehicleCoords = vector3(Config.Locations['vehicle'].coords.x, Config.Locations['vehicle'].coords.y, Config.Locations['vehicle'].coords.z)
    local mainCoords = vector3(Config.Locations['main'].coords.x, Config.Locations['main'].coords.y, Config.Locations['main'].coords.z)

    if isNear(src, vehicleCoords, distance) or isNear(src, mainCoords, distance) then
        return true
    end

    if Config.DepotPed and Config.DepotPed.enabled and Config.DepotPed.coords then
        local depotCoords = vector3(Config.DepotPed.coords.x, Config.DepotPed.coords.y, Config.DepotPed.coords.z)
        if isNear(src, depotCoords, distance) then
            return true
        end
    end

    return false
end

local function normalizeRouteId(routeId)
    local numeric = tonumber(routeId)
    if numeric then return numeric end
    return tostring(routeId or '')
end

local function xpForNextLevel(level)
    local maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30
    level = tonumber(level) or 1
    if level >= maxLevel then return 0 end

    if Config.Leveling and type(Config.Leveling.XPForNextLevel) == 'function' then
        return Config.Leveling.XPForNextLevel(level)
    end

    return math.floor(450 + (level * 175) + ((level - 1) * (level - 1) * 18))
end

local function buildPublicProfile(profile)
    local level = tonumber(profile.level) or 1
    local maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30
    return {
        level = level,
        xp = tonumber(profile.xp) or 0,
        xpForNext = xpForNextLevel(level),
        maxLevel = maxLevel,
        lifetimeVehicles = tonumber(profile.lifetimeVehicles) or 0,
        lifetimeMissions = tonumber(profile.lifetimeMissions) or 0,
    }
end

local function getTowProfile(Player)
    local maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30
    local metaKey = (Config.Leveling and Config.Leveling.MetaKey) or 'hh_towing'
    local meta = Player.PlayerData.metadata or {}
    local profile = meta[metaKey]

    if type(profile) ~= 'table' then
        profile = {}
    end

    profile.level = math.max(1, math.min(maxLevel, tonumber(profile.level) or 1))
    profile.xp = math.max(0, tonumber(profile.xp) or 0)
    profile.lifetimeVehicles = math.max(0, tonumber(profile.lifetimeVehicles) or 0)
    profile.lifetimeMissions = math.max(0, tonumber(profile.lifetimeMissions) or 0)

    return profile
end

local function saveTowProfile(Player, profile)
    local metaKey = (Config.Leveling and Config.Leveling.MetaKey) or 'hh_towing'
    Player.Functions.SetMetaData(metaKey, profile)
end

local function sendTowProfile(src, Player, profile)
    TriggerClientEvent('qb-tow:client:TowProfileUpdated', src, buildPublicProfile(profile or getTowProfile(Player)))
end

local function driverSystemEnabled()
    return Config.HireableDrivers and Config.HireableDrivers.Enabled ~= false
end

local function getDriverOrder()
    if Config.HireableDrivers and type(Config.HireableDrivers.DriverOrder) == 'table' then
        return Config.HireableDrivers.DriverOrder
    end

    local order = {}
    if Config.HireableDrivers and type(Config.HireableDrivers.Drivers) == 'table' then
        for key in pairs(Config.HireableDrivers.Drivers) do
            order[#order + 1] = key
        end
        table.sort(order)
    end
    return order
end

local function getDriverConfig(key)
    if not Config.HireableDrivers or type(Config.HireableDrivers.Drivers) ~= 'table' then return nil end
    return Config.HireableDrivers.Drivers[key]
end

local function normalizeHiredDrivers(profile)
    if type(profile.hiredDrivers) ~= 'table' then
        profile.hiredDrivers = {}
    end

    for key in pairs(profile.hiredDrivers) do
        if not getDriverConfig(key) then
            profile.hiredDrivers[key] = nil
        else
            profile.hiredDrivers[key] = profile.hiredDrivers[key] == true
        end
    end

    return profile.hiredDrivers
end

local function countHiredDrivers(profile)
    local hired = normalizeHiredDrivers(profile)
    local count = 0
    for _, isHired in pairs(hired) do
        if isHired == true then count = count + 1 end
    end
    return count
end

local function getMaxHiredDrivers(level)
    level = tonumber(level) or 1
    local maxSlots = 0
    local slots = Config.HireableDrivers and Config.HireableDrivers.SlotsByLevel or nil

    if type(slots) == 'table' then
        for _, row in ipairs(slots) do
            local unlockLevel = tonumber(row.level) or 1
            local slotCount = tonumber(row.slots) or 0
            if level >= unlockLevel and slotCount > maxSlots then
                maxSlots = slotCount
            end
        end
    end

    if maxSlots <= 0 then maxSlots = 1 end
    return maxSlots
end

local function getDriverIntervalSeconds()
    local minutes = tonumber(Config.HireableDrivers and Config.HireableDrivers.IntervalMinutes) or 20
    if minutes < 1 then minutes = 20 end
    return minutes * 60
end

local function getDriverEstimate(profile)
    local minPay, maxPay = 0, 0
    local hired = normalizeHiredDrivers(profile)
    for key, isHired in pairs(hired) do
        if isHired == true then
            local driver = getDriverConfig(key)
            if driver then
                minPay = minPay + (tonumber(driver.payMin) or 0)
                maxPay = maxPay + (tonumber(driver.payMax) or 0)
            end
        end
    end
    return minPay, maxPay
end

local function buildDriverPublicProfile(Player)
    if not driverSystemEnabled() then
        return { enabled = false, drivers = {}, activeDrivers = 0, maxDrivers = 0, intervalMinutes = 0, nextPayoutIn = 0, estimate = { min = 0, max = 0 } }
    end

    local profile = getTowProfile(Player)
    local hired = normalizeHiredDrivers(profile)
    local level = tonumber(profile.level) or 1
    local maxSlots = getMaxHiredDrivers(level)
    local activeCount = countHiredDrivers(profile)
    local intervalSeconds = getDriverIntervalSeconds()
    local now = os.time()
    local last = tonumber(profile.driverLastPayout) or now
    if last > now then last = now end
    local nextPayoutIn = activeCount > 0 and math.max(0, intervalSeconds - (now - last)) or 0
    local minPay, maxPay = getDriverEstimate(profile)

    local publicDrivers = {}
    for _, key in ipairs(getDriverOrder()) do
        local driver = getDriverConfig(key)
        if driver then
            publicDrivers[#publicDrivers + 1] = {
                key = key,
                label = driver.label or key,
                description = driver.description or '',
                minLevel = tonumber(driver.minLevel) or 1,
                hireCost = tonumber(driver.hireCost) or 0,
                payMin = tonumber(driver.payMin) or 0,
                payMax = tonumber(driver.payMax) or 0,
                vehicle = driver.vehicle or '',
                hired = hired[key] == true,
                locked = level < (tonumber(driver.minLevel) or 1),
            }
        end
    end

    return {
        enabled = true,
        level = level,
        activeDrivers = activeCount,
        maxDrivers = maxSlots,
        intervalMinutes = tonumber(Config.HireableDrivers.IntervalMinutes) or 20,
        nextPayoutIn = nextPayoutIn,
        estimate = { min = minPay, max = maxPay },
        lifetimeDriverEarnings = tonumber(profile.lifetimeDriverEarnings) or 0,
        drivers = publicDrivers,
    }
end

local function addDriverXpToProfile(src, profile, xpAmount)
    if not Config.HireableDrivers or Config.HireableDrivers.GiveTowXP == false then return false end
    xpAmount = tonumber(xpAmount) or 0
    if xpAmount <= 0 then return false end

    local maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30
    local oldLevel = tonumber(profile.level) or 1
    profile.level = math.max(1, math.min(maxLevel, oldLevel))
    profile.xp = math.max(0, tonumber(profile.xp) or 0) + math.floor(xpAmount)

    while profile.level < maxLevel do
        local needed = xpForNextLevel(profile.level)
        if needed <= 0 or profile.xp < needed then break end
        profile.xp = profile.xp - needed
        profile.level = profile.level + 1
    end

    if profile.level >= maxLevel then
        profile.level = maxLevel
        profile.xp = 0
    end

    if profile.level > oldLevel then
        Notify(src, ('Tow company leveled up! Level %s reached.'):format(profile.level), 'success', 8000)
        return true
    end

    return false
end

local function payHiredDrivers(src, Player, forceNotify)
    if not driverSystemEnabled() or not Player then return end

    local profile = getTowProfile(Player)
    local hired = normalizeHiredDrivers(profile)
    local activeCount = countHiredDrivers(profile)
    if activeCount <= 0 then return end

    local intervalSeconds = getDriverIntervalSeconds()
    local now = os.time()
    local last = tonumber(profile.driverLastPayout)

    if not last or last <= 0 or last > now then
        profile.driverLastPayout = now
        saveTowProfile(Player, profile)
        return
    end

    local elapsed = now - last
    if Config.HireableDrivers.OnlineOnly ~= false and elapsed > (intervalSeconds * 2) then
        profile.driverLastPayout = now
        saveTowProfile(Player, profile)
        return
    end

    if elapsed < intervalSeconds then return end

    local intervals = math.floor(elapsed / intervalSeconds)
    local maxIntervals = tonumber(Config.HireableDrivers.MaxIntervalsAtOnce) or 1
    if maxIntervals > 0 and intervals > maxIntervals then
        intervals = maxIntervals
    end
    if intervals < 1 then return end

    local totalPay = 0
    local xpGained = 0
    for _ = 1, intervals do
        for key, isHired in pairs(hired) do
            if isHired == true then
                local driver = getDriverConfig(key)
                if driver then
                    local minPay = tonumber(driver.payMin) or 0
                    local maxPay = tonumber(driver.payMax) or minPay
                    if maxPay < minPay then maxPay = minPay end
                    totalPay = totalPay + math.random(minPay, maxPay)
                    xpGained = xpGained + (tonumber(Config.HireableDrivers.DriverXPPerInterval) or 0)
                end
            end
        end
    end

    if totalPay <= 0 then return end

    profile.driverLastPayout = last + (intervals * intervalSeconds)
    if profile.driverLastPayout > now then profile.driverLastPayout = now end
    profile.lifetimeDriverEarnings = (tonumber(profile.lifetimeDriverEarnings) or 0) + totalPay
    addDriverXpToProfile(src, profile, xpGained)
    saveTowProfile(Player, profile)
    sendTowProfile(src, Player, profile)

    Player.Functions.AddMoney('bank', totalPay, 'hh-tow-hired-driver-income')

    if forceNotify or Config.HireableDrivers.NotifyPayout ~= false then
        Notify(src, ('Hired drivers completed runs: +$%s bank%s'):format(totalPay, xpGained > 0 and (' | +' .. tostring(xpGained) .. ' XP') or ''), 'success', 8000)
    end
end

local function addTowXp(src, Player, vehicleCount, missionCount, difficultyLabel, xpPerVehicle)
    if not Config.Leveling or Config.Leveling.Enabled == false then return end

    vehicleCount = tonumber(vehicleCount) or 1
    missionCount = tonumber(missionCount) or 1
    xpPerVehicle = tonumber(xpPerVehicle) or ((Config.Leveling and Config.Leveling.XPPerVehicleDefault) or 100)

    local profile = getTowProfile(Player)
    local maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30
    local oldLevel = profile.level

    profile.xp = profile.xp + math.floor(xpPerVehicle * vehicleCount)
    profile.lifetimeVehicles = (profile.lifetimeVehicles or 0) + vehicleCount
    profile.lifetimeMissions = (profile.lifetimeMissions or 0) + missionCount

    while profile.level < maxLevel do
        local needed = xpForNextLevel(profile.level)
        if needed <= 0 or profile.xp < needed then break end
        profile.xp = profile.xp - needed
        profile.level = profile.level + 1
    end

    if profile.level >= maxLevel then
        profile.level = maxLevel
        profile.xp = 0
    end

    saveTowProfile(Player, profile)
    sendTowProfile(src, Player, profile)

    if profile.level > oldLevel then
        Notify(src, ('Tow level up! Level %s reached.'):format(profile.level), 'success', 8000)
    else
        Notify(src, ('+%s tow XP%s'):format(math.floor(xpPerVehicle * vehicleCount), difficultyLabel and (' - ' .. difficultyLabel) or ''), 'primary', 5000)
    end
end

local function getDifficultyConfig(key)
    key = tostring(key or Config.DefaultDifficulty or 'roadside')
    if Config.Difficulties and Config.Difficulties[key] then
        return key, Config.Difficulties[key]
    end
    local defaultKey = Config.DefaultDifficulty or 'roadside'
    return defaultKey, (Config.Difficulties and Config.Difficulties[defaultKey]) or { label = 'Roadside Breakdown', minLevel = 1, requiredVehicles = 1, payMultiplier = 1.0 }
end

local function normalizeDifficultyForPlayer(Player, requestedKey)
    local profile = getTowProfile(Player)
    local key, diff = getDifficultyConfig(requestedKey)
    if (profile.level or 1) < (diff.minLevel or 1) then
        return getDifficultyConfig(Config.DefaultDifficulty or 'roadside')
    end
    return key, diff
end

local function modelInList(model, list)
    if type(model) ~= 'string' or model == '' then return false end
    for _, allowed in pairs(list or {}) do
        if model == allowed then return true end
    end
    return false
end

local function isAllowedManualTowModel(model)
    if type(model) ~= 'string' or model == '' then return false end

    if Config.PlayerWaypointTow and Config.PlayerWaypointTow.Models then
        for _, allowedModel in pairs(Config.PlayerWaypointTow.Models) do
            if model == allowedModel then return true end
        end
    end

    for _, spot in pairs(Config.Locations['towspots'] or {}) do
        if spot.model == model then return true end
    end

    return false
end

local function getConfiguredRoute(routeId)
    routeId = tonumber(routeId)
    if not routeId then return nil end
    return Config.Locations['towspots'][routeId]
end

local function resetActiveRouteState(state)
    state.activeRoute = nil
    state.activeTowNetId = nil
    state.activeTowNetIds = {}
    state.deliveredTowNetIds = {}
    state.activeModel = nil
    state.activeModels = {}
    state.activeCoords = nil
    state.activeManual = false
    state.activeDropoffCoords = nil
    state.activeDropoffManual = false
    state.activeDifficulty = Config.DefaultDifficulty or 'roadside'
    state.activeDifficultyLabel = 'Roadside Breakdown'
    state.activePayMultiplier = 1.0
    state.activeXpPerVehicle = (Config.Leveling and Config.Leveling.XPPerVehicleDefault) or 100
    state.activeExpectedCount = 1
    state.activeTowVehicle = Config.DefaultTowVehicle or 'towtruck'
end

local function applyDropoffFromRouteData(state, routeData)
    if type(routeData) ~= 'table' or type(routeData.dropoff) ~= 'table' then
        return
    end

    local dropoff = routeData.dropoff
    local x = tonumber(dropoff.x)
    local y = tonumber(dropoff.y)
    local z = tonumber(dropoff.z)

    if not x or not y or not z then
        return
    end

    state.activeDropoffCoords = vector3(x, y, z)
    state.activeDropoffManual = dropoff.manual == true
end

local function buildServerModels(diff, routeData, fallbackModel)
    local required = tonumber(diff.requiredVehicles) or 1
    if Config.MultiTow and Config.MultiTow.AllowTwoVehicleCrashTows == false and required > 1 then
        required = 1
    end
    if required < 1 then required = 1 end
    if required > 2 then required = 2 end

    local models = {}
    local payloadModels = type(routeData) == 'table' and type(routeData.models) == 'table' and routeData.models or {}

    for i = 1, required do
        local model = payloadModels[i]
        if not modelInList(model, diff.models) and model ~= fallbackModel then
            model = nil
        end
        if not model then
            if diff.models and #diff.models > 0 then
                model = diff.models[math.random(1, #diff.models)]
            else
                model = fallbackModel
            end
        end
        models[i] = model
    end

    return models, required
end

local function activeModelAllowsEntity(state, entity)
    local entityModel = GetEntityModel(entity)
    for _, modelName in pairs(state.activeModels or {}) do
        if entityModel == joaat(modelName) then
            return true
        end
    end
    return false
end

local function getBonusForDrops(drops)
    local bestBonus = 0
    for threshold, bonus in pairs(Config.Payment.Bonus or {}) do
        if drops >= threshold and bonus > bestBonus then
            bestBonus = bonus
        end
    end
    return bestBonus
end

local function getMissionPay(state)
    local expected = tonumber(state.activeExpectedCount) or 1
    local multiplier = tonumber(state.activePayMultiplier) or 1.0
    local basePay = 0
    for _ = 1, expected do
        basePay = basePay + math.random(Config.Payment.MinPerTow, Config.Payment.MaxPerTow)
    end
    return math.floor(basePay * multiplier)
end

QBCore.Functions.CreateCallback('qb-tow:server:GetTowProfile', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ level = 1, xp = 0, xpForNext = xpForNextLevel(1), maxLevel = (Config.Leveling and Config.Leveling.MaxLevel) or 30 }) return end
    cb(buildPublicProfile(getTowProfile(Player)))
end)

QBCore.Functions.CreateCallback('qb-tow:server:GetDriverProfile', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb({ enabled = false, drivers = {}, activeDrivers = 0, maxDrivers = 0 }) return end
    cb(buildDriverPublicProfile(Player))
end)

RegisterNetEvent('qb-tow:server:RequestProfile', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then sendTowProfile(src, Player) end
end)

RegisterNetEvent('qb-tow:server:HireDriver', function(driverKey)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    if not driverSystemEnabled() then
        Notify(src, 'Hired drivers are disabled.', 'error')
        return
    end

    driverKey = tostring(driverKey or '')
    local driver = getDriverConfig(driverKey)
    if not driver then
        Notify(src, 'That driver is not available.', 'error')
        return
    end

    local profile = getTowProfile(Player)
    local hired = normalizeHiredDrivers(profile)
    local level = tonumber(profile.level) or 1
    local minLevel = tonumber(driver.minLevel) or 1

    if level < minLevel then
        Notify(src, ('%s unlocks at tow level %s.'):format(driver.label or 'This driver', minLevel), 'error')
        return
    end

    if hired[driverKey] == true then
        Notify(src, 'You already hired this driver.', 'error')
        return
    end

    local activeCount = countHiredDrivers(profile)
    local maxSlots = getMaxHiredDrivers(level)
    if activeCount >= maxSlots then
        Notify(src, ('Driver slots full (%s/%s). Level up to hire more.'):format(activeCount, maxSlots), 'error', 6500)
        return
    end

    local cost = tonumber(driver.hireCost) or 0
    local paid = false
    if cost <= 0 then
        paid = true
    elseif Player.PlayerData.money and (tonumber(Player.PlayerData.money.bank) or 0) >= cost then
        Player.Functions.RemoveMoney('bank', cost, 'hh-tow-hire-driver')
        paid = true
    elseif Player.PlayerData.money and (tonumber(Player.PlayerData.money.cash) or 0) >= cost then
        Player.Functions.RemoveMoney('cash', cost, 'hh-tow-hire-driver')
        paid = true
    end

    if not paid then
        Notify(src, ('You need $%s to hire %s.'):format(cost, driver.label or 'this driver'), 'error')
        return
    end

    hired[driverKey] = true
    profile.hiredDrivers = hired
    profile.driverLastPayout = tonumber(profile.driverLastPayout) or os.time()
    profile.lifetimeDriverEarnings = tonumber(profile.lifetimeDriverEarnings) or 0
    saveTowProfile(Player, profile)

    Notify(src, ('Hired %s. They will run tow jobs every %s minutes while you are online.'):format(driver.label or driverKey, tonumber(Config.HireableDrivers.IntervalMinutes) or 20), 'success', 8000)
    TriggerClientEvent('qb-tow:client:RefreshDriverMenu', src)
end)

RegisterNetEvent('qb-tow:server:DoBail', function(bool, vehInfo)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not canUseTowJob(Player) then
        denyVehicleSpawn(src, Lang:t('error.not_allowed'), 'error')
        return
    end

    if bool then
        if not Config.Vehicles[vehInfo] then
            denyVehicleSpawn(src, Lang:t('error.invalid_vehicle'), 'error')
            return
        end

        local unlocked, unlockReason = towVehicleUnlocked(Player, vehInfo)
        if not unlocked then
            denyVehicleSpawn(src, unlockReason or 'Tow vehicle locked.', 'error')
            return
        end

        if not isNearTowStart(src) then
            denyVehicleSpawn(src, Lang:t('error.too_far_away'), 'error')
            return
        end

        if Player.PlayerData.money.cash >= Config.BailPrice then
            Bail[Player.PlayerData.citizenid] = Config.BailPrice
            Player.Functions.RemoveMoney('cash', Config.BailPrice, 'hh-tow-paid-bail')
            Notify(src, Lang:t('success.paid_with_cash', { value = Config.BailPrice }), 'success')
            TriggerClientEvent('qb-tow:client:SpawnVehicle', src, vehInfo)
        elseif Player.PlayerData.money.bank >= Config.BailPrice then
            Bail[Player.PlayerData.citizenid] = Config.BailPrice
            Player.Functions.RemoveMoney('bank', Config.BailPrice, 'hh-tow-paid-bail')
            Notify(src, Lang:t('success.paid_with_bank', { value = Config.BailPrice }), 'success')
            TriggerClientEvent('qb-tow:client:SpawnVehicle', src, vehInfo)
        else
            denyVehicleSpawn(src, Lang:t('error.no_deposit', { value = Config.BailPrice }), 'error')
        end
    else
        if Bail[Player.PlayerData.citizenid] ~= nil then
            Player.Functions.AddMoney('bank', Bail[Player.PlayerData.citizenid], 'hh-tow-bail-refund')
            Bail[Player.PlayerData.citizenid] = nil
            Notify(src, Lang:t('success.refund_to_cash', { value = Config.BailPrice }), 'success')
        end
    end
end)

RegisterNetEvent('qb-tow:server:StartNpcTow', function(routeId, routeData)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    local state = getPlayerState(src)
    local normalizedRoute = normalizeRouteId(routeId)
    local configuredRoute = getConfiguredRoute(normalizedRoute)
    local diffKey, diff = normalizeDifficultyForPlayer(Player, type(routeData) == 'table' and routeData.difficulty or Config.DefaultDifficulty)
    local towVehicleKey = type(routeData) == 'table' and tostring(routeData.towVehicle or Config.DefaultTowVehicle or 'towtruck') or (Config.DefaultTowVehicle or 'towtruck')
    local canTow, towReason = towVehicleCanHandleDifficulty(Player, towVehicleKey, diff)
    if not canTow then
        Notify(src, towReason or 'Selected tow truck cannot handle this call.', 'error', 6500)
        return
    end

    resetActiveRouteState(state)
    state.activeTowVehicle = towVehicleKey

    if configuredRoute then
        local models, expected = buildServerModels(diff, routeData, configuredRoute.model)
        state.activeRoute = normalizedRoute
        state.activeModel = models[1]
        state.activeModels = models
        state.activeExpectedCount = expected
        state.activeDifficulty = diffKey
        state.activeDifficultyLabel = diff.label or diffKey
        state.activePayMultiplier = tonumber(diff.payMultiplier) or 1.0
        state.activeXpPerVehicle = tonumber(diff.xpPerVehicle) or ((Config.Leveling and Config.Leveling.XPPerVehicleDefault) or 100)

        local configuredCoords = vector3(configuredRoute.coords.x, configuredRoute.coords.y, configuredRoute.coords.z)
        state.activeCoords = configuredCoords

        -- Client snaps tow-call pickups to the nearest road node so cars/blips do not appear inside buildings.
        -- The server accepts that safer road-snapped coordinate only when it stays near the configured call.
        if type(routeData) == 'table' and routeData.roadSnapped == true then
            local rx = tonumber(routeData.x)
            local ry = tonumber(routeData.y)
            local rz = tonumber(routeData.z)
            if rx and ry and rz then
                local roadCoords = vector3(rx, ry, rz)
                local maxOverride = (Config.TowCallRoadSpawn and Config.TowCallRoadSpawn.ServerCoordOverrideDistance) or 160.0
                if #(roadCoords - configuredCoords) <= maxOverride then
                    state.activeCoords = roadCoords
                end
            end
        end

        applyDropoffFromRouteData(state, routeData)
        return
    end

    local manualRouteId = (Config.PlayerWaypointTow and Config.PlayerWaypointTow.RouteId) or 'player_waypoint'
    if tostring(normalizedRoute) ~= tostring(manualRouteId) or type(routeData) ~= 'table' or routeData.manual ~= true then
        return
    end

    local x = tonumber(routeData.x)
    local y = tonumber(routeData.y)
    local z = tonumber(routeData.z)
    local model = routeData.model

    if not x or not y or not z or not isAllowedManualTowModel(model) then
        return
    end

    local models, expected = buildServerModels(diff, routeData, model)
    state.activeRoute = normalizedRoute
    state.activeModel = models[1]
    state.activeModels = models
    state.activeExpectedCount = expected
    state.activeDifficulty = diffKey
    state.activeDifficultyLabel = diff.label or diffKey
    state.activePayMultiplier = tonumber(diff.payMultiplier) or 1.0
    state.activeXpPerVehicle = tonumber(diff.xpPerVehicle) or ((Config.Leveling and Config.Leveling.XPPerVehicleDefault) or 100)
    state.activeCoords = vector3(x, y, z)
    state.activeManual = true
    applyDropoffFromRouteData(state, routeData)
end)

RegisterNetEvent('qb-tow:server:CancelNpcTow', function()
    local src = source
    local state = getPlayerState(src)
    resetActiveRouteState(state)
end)

RegisterNetEvent('qb-tow:server:UpdateDropoff', function(routeId, dropoff)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    local state = getPlayerState(src)
    routeId = normalizeRouteId(routeId)
    if state.activeRoute ~= routeId or type(dropoff) ~= 'table' then
        return
    end

    local x = tonumber(dropoff.x)
    local y = tonumber(dropoff.y)
    local z = tonumber(dropoff.z)
    if not x or not y or not z then
        return
    end

    state.activeDropoffCoords = vector3(x, y, z)
    state.activeDropoffManual = dropoff.manual == true
end)

RegisterNetEvent('qb-tow:server:RegisterTowVehicle', function(vehNetID, routeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    routeId = normalizeRouteId(routeId)
    vehNetID = tonumber(vehNetID)
    local state = getPlayerState(src)

    if state.activeRoute ~= routeId or not vehNetID or not state.activeModel then
        return
    end

    if state.activeTowNetIds[vehNetID] then
        return
    end

    if countTable(state.activeTowNetIds) >= (tonumber(state.activeExpectedCount) or 1) then
        return
    end

    local targetVehicle = NetworkGetEntityFromNetworkId(vehNetID)
    if targetVehicle == 0 or not DoesEntityExist(targetVehicle) then
        return
    end

    if not activeModelAllowsEntity(state, targetVehicle) then
        return
    end

    local playerPed = GetPlayerPed(src)
    if playerPed == 0 then return end

    local playerVehicle = GetVehiclePedIsIn(playerPed, true)
    local anchorCoords = GetEntityCoords(playerPed)
    if playerVehicle ~= 0 and DoesEntityExist(playerVehicle) then
        anchorCoords = GetEntityCoords(playerVehicle)
    end

    local targetVehicleCoords = GetEntityCoords(targetVehicle)
    local maxRegisterDistance = (Config.TowAttachDistance or 11.0) + ((Config.ExternalStrapBridge and Config.ExternalStrapBridge.ServerRegisterExtraDistance) or 12.0)
    if #(anchorCoords - targetVehicleCoords) > maxRegisterDistance then
        return
    end

    if state.activeCoords and #(targetVehicleCoords - state.activeCoords) > ((Config.PlayerWaypointTow and Config.PlayerWaypointTow.ServerSpawnDistance) or 100.0) then
        return
    end

    state.activeTowNetIds[vehNetID] = true
    state.activeTowNetId = state.activeTowNetId or vehNetID

    local chance = math.random(1, 100)
    if chance <= (Config.Rewards.CryptostickChance or 0) then
        if GetResourceState('qb-inventory') == 'started' and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items['cryptostick'] then
            exports['qb-inventory']:AddItem(src, 'cryptostick', 1, false, false, 'hh-tow-cryptostick')
            TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items['cryptostick'], 'add')
        end
    end
end)

RegisterNetEvent('qb-tow:server:CompleteTow', function(vehNetID, routeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    routeId = normalizeRouteId(routeId)
    vehNetID = tonumber(vehNetID)
    local state = getPlayerState(src)

    if not routeId or not vehNetID or state.activeRoute ~= routeId or not state.activeTowNetIds[vehNetID] then
        return
    end

    if state.deliveredTowNetIds[vehNetID] then
        return
    end

    local dropCoords = state.activeDropoffCoords or vector3(Config.Locations['dropoff'].coords.x, Config.Locations['dropoff'].coords.y, Config.Locations['dropoff'].coords.z)
    local allowedDistance = (Config.DropoffDistance or 25.0) + 10.0
    if state.activeDropoffManual then
        allowedDistance = (Config.PlayerWaypointTow and Config.PlayerWaypointTow.DropoffServerDistance) or 80.0
    end

    if not isNear(src, dropCoords, allowedDistance) then
        return
    end

    state.deliveredTowNetIds[vehNetID] = true

    local expected = tonumber(state.activeExpectedCount) or 1
    local delivered = countTable(state.deliveredTowNetIds)
    if delivered < expected then
        return
    end

    state.completedVehicles = (state.completedVehicles or 0) + expected
    state.completedMissions = (state.completedMissions or 0) + 1
    state.completed = (state.completed or 0) + expected
    state.pendingPay = (state.pendingPay or 0) + getMissionPay(state)

    addTowXp(src, Player, expected, 1, state.activeDifficultyLabel, state.activeXpPerVehicle)
    resetActiveRouteState(state)
end)

RegisterNetEvent('qb-tow:server:CollectPay', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not canUseTowJob(Player) then return end

    local mainCoords = vector3(Config.Locations['main'].coords.x, Config.Locations['main'].coords.y, Config.Locations['main'].coords.z)
    if not isNear(src, mainCoords, 10.0) then
        Notify(src, Lang:t('error.too_far_away'), 'error')
        return
    end

    local state = getPlayerState(src)
    local drops = tonumber(state.completedVehicles or state.completed) or 0
    local pendingPay = tonumber(state.pendingPay) or 0
    if drops <= 0 and pendingPay <= 0 then
        Notify(src, Lang:t('error.no_work_done'), 'error')
        return
    end

    if pendingPay <= 0 then
        for _ = 1, drops do
            pendingPay = pendingPay + math.random(Config.Payment.MinPerTow, Config.Payment.MaxPerTow)
        end
    end

    local bonus = getBonusForDrops(drops)
    local gross = pendingPay + bonus
    local taxAmount = math.ceil((gross / 100) * (Config.Payment.TaxPercent or 0))
    local payment = gross - taxAmount

    state.completed = 0
    state.completedVehicles = 0
    state.completedMissions = 0
    state.pendingPay = 0
    resetActiveRouteState(state)

    Player.Functions.AddMoney('bank', payment, 'hh-tow-salary')
    Notify(src, Lang:t('success.you_earned', { value = payment }), 'success')
end)

local function getOnlineQbPlayers()
    if QBCore.Functions.GetQBPlayers then
        return QBCore.Functions.GetQBPlayers()
    end

    local players = {}
    for _, src in ipairs(GetPlayers()) do
        local id = tonumber(src)
        local Player = QBCore.Functions.GetPlayer(id)
        if Player then players[id] = Player end
    end
    return players
end

CreateThread(function()
    Wait(30000)
    while true do
        local waitSeconds = tonumber(Config.HireableDrivers and Config.HireableDrivers.CheckIntervalSeconds) or 60
        if waitSeconds < 15 then waitSeconds = 15 end
        Wait(waitSeconds * 1000)

        if driverSystemEnabled() then
            for src, Player in pairs(getOnlineQbPlayers()) do
                payHiredDrivers(tonumber(src), Player, false)
            end
        end
    end
end)

QBCore.Commands.Add('npc', Lang:t('info.toggle_npc'), {}, false, function(source)
    TriggerClientEvent('jobs:client:ToggleNpc', source)
end)

QBCore.Commands.Add('tow', Lang:t('info.tow'), {}, false, function(source)
    TriggerClientEvent('qb-tow:client:TowVehicle', source)
end)

AddEventHandler('playerDropped', function()
    local src = source
    PlayerTowState[src] = nil
end)
