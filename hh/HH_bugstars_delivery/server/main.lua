local QBCore = exports[Config.CoreName]:GetCoreObject()

local Profiles = {}
local ActiveJobs = {}
local LastRouteStart = {}
local DBReady = false

math.randomseed(os.time())

local function Debug(msg)
    if Config.Debug then
        print(('[HH Bugstars][SERVER] %s'):format(msg))
    end
end

local function HasOxMySQL()
    return GetResourceState('oxmysql') == 'started' and MySQL ~= nil
end

local function GetPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function GetCitizenId(src)
    local Player = GetPlayer(src)
    return Player and Player.PlayerData and Player.PlayerData.citizenid or nil
end

local function DefaultProfile(citizenid)
    return {
        citizenid = citizenid,
        level = 1,
        xp = 0,
        completed = 0,
        drivers = {}
    }
end

local function EncodeDrivers(drivers)
    return json.encode(drivers or {})
end

local function DecodeDrivers(value)
    if not value or value == '' then return {} end
    local ok, decoded = pcall(json.decode, value)
    if ok and type(decoded) == 'table' then return decoded end
    return {}
end

local function InitDB()
    if not HasOxMySQL() then
        print('[HH Bugstars] oxmysql not started. Profiles will be memory-only until restart.')
        DBReady = false
        return
    end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `hh_bugstars_profiles` (
            `citizenid` VARCHAR(64) NOT NULL,
            `level` INT NOT NULL DEFAULT 1,
            `xp` INT NOT NULL DEFAULT 0,
            `completed` INT NOT NULL DEFAULT 0,
            `drivers` LONGTEXT NOT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`citizenid`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    DBReady = true
    print('[HH Bugstars] Database ready.')
end

local function SaveProfile(citizenid)
    local profile = Profiles[citizenid]
    if not profile then return end
    if not DBReady or not HasOxMySQL() then return end

    MySQL.insert.await([[
        INSERT INTO hh_bugstars_profiles (citizenid, level, xp, completed, drivers)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            level = VALUES(level),
            xp = VALUES(xp),
            completed = VALUES(completed),
            drivers = VALUES(drivers)
    ]], {
        citizenid,
        profile.level or 1,
        profile.xp or 0,
        profile.completed or 0,
        EncodeDrivers(profile.drivers)
    })
end

local function LoadProfile(citizenid)
    if Profiles[citizenid] then return Profiles[citizenid] end

    local profile = nil
    if DBReady and HasOxMySQL() then
        local row = MySQL.single.await('SELECT * FROM hh_bugstars_profiles WHERE citizenid = ?', { citizenid })
        if row then
            profile = {
                citizenid = citizenid,
                level = tonumber(row.level) or 1,
                xp = tonumber(row.xp) or 0,
                completed = tonumber(row.completed) or 0,
                drivers = DecodeDrivers(row.drivers)
            }
        end
    end

    if not profile then
        profile = DefaultProfile(citizenid)
        Profiles[citizenid] = profile
        SaveProfile(citizenid)
        return profile
    end

    Profiles[citizenid] = profile
    return profile
end

local function RequiredJobOK(Player)
    if not Config.RequiredJob then return true end
    return Player.PlayerData.job and Player.PlayerData.job.name == Config.RequiredJob
end

local function GetXPForNext(level)
    if level >= 30 then return Config.XPForNextLevel(30) end
    return Config.XPForNextLevel(level)
end

local function AddXP(profile, amount)
    amount = tonumber(amount) or 0
    if amount <= 0 then return false end

    profile.xp = (profile.xp or 0) + amount
    local leveled = false

    while profile.level < 30 do
        local needed = Config.XPForNextLevel(profile.level)
        if profile.xp < needed then break end
        profile.xp = profile.xp - needed
        profile.level = profile.level + 1
        leveled = true
    end

    return leveled
end

local function GetTier(level)
    for _, tier in ipairs(Config.LevelTiers) do
        if level >= tier.minLevel and level <= tier.maxLevel then
            return tier
        end
    end
    return Config.LevelTiers[#Config.LevelTiers]
end

local function MakePlate()
    return (Config.Vehicle.platePrefix or 'BUG') .. tostring(math.random(1000, 9999))
end

local function ShuffleIndexes(max)
    local t = {}
    for i = 1, max do t[i] = i end
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

local function PickStops(count)
    local selected = {}
    local indexes = ShuffleIndexes(#Config.DeliveryPoints)
    for i = 1, math.min(count, #indexes) do
        local point = Config.DeliveryPoints[indexes[i]]
        selected[#selected + 1] = {
            label = point.label,
            coords = point.coords
        }
    end
    return selected
end

local function SerializeStops(stops)
    local out = {}
    for i, stop in ipairs(stops) do
        out[i] = {
            label = stop.label,
            coords = { x = stop.coords.x, y = stop.coords.y, z = stop.coords.z }
        }
    end
    return out
end

local function FindDriver(driverId)
    for _, driver in ipairs(Config.HireableDrivers) do
        if driver.id == driverId then return driver end
    end
    return nil
end

local function CountHired(profile)
    local count = 0
    for _, driver in ipairs(Config.HireableDrivers) do
        if profile.drivers and profile.drivers[driver.id] then count = count + 1 end
    end
    return count
end

local function EstimateDriverPay(profile)
    local now = os.time()
    local total = 0
    for _, driver in ipairs(Config.HireableDrivers) do
        local rec = profile.drivers and profile.drivers[driver.id]
        if rec then
            local lastPaid = tonumber(rec.lastPaid) or now
            local intervals = math.floor((now - lastPaid) / Config.DriverIntervalSeconds)
            intervals = math.min(intervals, Config.DriverMaxStoredIntervals or intervals)
            if intervals > 0 then
                local avg = math.floor((driver.minPay + driver.maxPay) / 2)
                total = total + (avg * intervals)
            end
        end
    end
    return total
end

local function BuildProfilePayload(src, profile)
    local Player = GetPlayer(src)
    local driverRows = {}

    for _, driver in ipairs(Config.HireableDrivers) do
        driverRows[#driverRows + 1] = {
            id = driver.id,
            name = driver.name,
            level = driver.level,
            cost = driver.cost,
            minPay = driver.minPay,
            maxPay = driver.maxPay,
            description = driver.description,
            hired = profile.drivers and profile.drivers[driver.id] ~= nil
        }
    end

    return {
        ok = true,
        level = profile.level,
        xp = profile.xp,
        nextLevelXP = GetXPForNext(profile.level),
        completed = profile.completed or 0,
        cash = Player and Player.Functions.GetMoney('cash') or 0,
        bank = Player and Player.Functions.GetMoney('bank') or 0,
        hiredCount = CountHired(profile),
        totalDrivers = #Config.HireableDrivers,
        driverAvailablePay = EstimateDriverPay(profile),
        drivers = driverRows
    }
end

CreateThread(function()
    Wait(1000)
    InitDB()
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:getProfile', function(source, cb)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not RequiredJobOK(Player) then cb({ ok = false, message = Config.Notifications.noJob }) return end

    local cid = GetCitizenId(src)
    local profile = LoadProfile(cid)
    cb(BuildProfilePayload(src, profile))
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:startRoute', function(source, cb)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not RequiredJobOK(Player) then cb({ ok = false, message = Config.Notifications.noJob }) return end
    if ActiveJobs[src] then cb({ ok = false, message = Config.Notifications.activeJob }) return end

    local cid = GetCitizenId(src)
    local now = os.time()
    local last = LastRouteStart[cid] or 0
    if now - last < Config.Route.cooldownSeconds then
        cb({ ok = false, message = Config.Notifications.cooldown })
        return
    end

    local profile = LoadProfile(cid)
    local tier = GetTier(profile.level)
    local stops = PickStops(tier.stops)
    local plate = MakePlate()

    ActiveJobs[src] = {
        citizenid = cid,
        plate = plate,
        tier = tier,
        stops = stops,
        current = 1,
        paid = 0,
        started = now,
        netId = nil
    }
    LastRouteStart[cid] = now

    cb({
        ok = true,
        jobId = ('%s-%s'):format(src, now),
        plate = plate,
        tierLabel = tier.label,
        stops = SerializeStops(stops)
    })
end)

RegisterNetEvent('hh_bugstars:server:setVehicleNet', function(netId)
    local src = source
    if ActiveJobs[src] then
        ActiveJobs[src].netId = tonumber(netId)
    end
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:completeStop', function(source, cb, stopIndex)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end

    local job = ActiveJobs[src]
    if not job then cb({ ok = false, message = Config.Notifications.noActiveJob }) return end

    stopIndex = tonumber(stopIndex)
    if stopIndex ~= job.current then
        cb({ ok = false, message = 'That is not your active delivery stop.' })
        return
    end

    local stop = job.stops[job.current]
    if not stop then
        cb({ ok = false, message = 'Delivery stop missing.' })
        return
    end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    if #(coords - stop.coords) > Config.Route.maxStopDistanceServer then
        cb({ ok = false, message = Config.Notifications.tooFar })
        return
    end

    if job.netId then
        local vehicle = NetworkGetEntityFromNetworkId(job.netId)
        if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
            local vehCoords = GetEntityCoords(vehicle)
            if #(vehCoords - stop.coords) > Config.Route.vehicleRequiredDistance then
                cb({ ok = false, message = Config.Notifications.needVanNearby })
                return
            end
        end
    end

    local profile = LoadProfile(job.citizenid)
    local pay = math.random(job.tier.minPay, job.tier.maxPay)
    local xp = Config.Route.xpPerStop

    Player.Functions.AddMoney(Config.Route.payAccount, pay, 'bugstars-delivery-stop')
    job.paid = job.paid + pay
    AddXP(profile, xp)
    SaveProfile(job.citizenid)

    job.current = job.current + 1
    local done = job.current > #job.stops

    cb({
        ok = true,
        pay = pay,
        xp = xp,
        nextIndex = job.current,
        routeDone = done,
        level = profile.level,
        currentXP = profile.xp,
        nextLevelXP = GetXPForNext(profile.level)
    })
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:finishRoute', function(source, cb)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end

    local job = ActiveJobs[src]
    if not job then cb({ ok = false, message = Config.Notifications.noActiveJob }) return end
    if job.current <= #job.stops then cb({ ok = false, message = 'Finish all deliveries first.' }) return end

    local ped = GetPlayerPed(src)
    local coords = GetEntityCoords(ped)
    local depot = vector3(Config.Depot.vehicleSpawn.x, Config.Depot.vehicleSpawn.y, Config.Depot.vehicleSpawn.z)
    if #(coords - depot) > (Config.Depot.returnRadius + 7.5) then
        cb({ ok = false, message = 'You are too far from the Bugstars return point.' })
        return
    end

    local profile = LoadProfile(job.citizenid)
    local bonus = math.floor(job.paid * Config.Route.finalBonusMultiplier)
    local xp = Config.Route.xpPerRoute
    local leveled = AddXP(profile, xp)
    profile.completed = (profile.completed or 0) + 1

    if bonus > 0 then
        Player.Functions.AddMoney(Config.Route.payAccount, bonus, 'bugstars-route-bonus')
    end
    SaveProfile(job.citizenid)
    ActiveJobs[src] = nil

    cb({
        ok = true,
        bonus = bonus,
        xp = xp,
        level = profile.level,
        leveled = leveled,
        currentXP = profile.xp,
        nextLevelXP = GetXPForNext(profile.level)
    })
end)

RegisterNetEvent('hh_bugstars:server:cancelRoute', function()
    local src = source
    ActiveJobs[src] = nil
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:hireDriver', function(source, cb, driverId)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not RequiredJobOK(Player) then cb({ ok = false, message = Config.Notifications.noJob }) return end

    local driver = FindDriver(driverId)
    if not driver then cb({ ok = false, message = 'Driver not found.' }) return end

    local cid = GetCitizenId(src)
    local profile = LoadProfile(cid)
    profile.drivers = profile.drivers or {}

    if profile.drivers[driver.id] then
        cb({ ok = false, message = 'You already hired ' .. driver.name .. '.' })
        return
    end

    if profile.level < driver.level then
        cb({ ok = false, message = ('%s unlocks at Bugstars level %s.'):format(driver.name, driver.level) })
        return
    end

    local bank = Player.Functions.GetMoney('bank')
    local cash = Player.Functions.GetMoney('cash')
    local account = bank >= driver.cost and 'bank' or (cash >= driver.cost and 'cash' or nil)
    if not account then
        cb({ ok = false, message = ('You need $%s to hire %s.'):format(driver.cost, driver.name) })
        return
    end

    Player.Functions.RemoveMoney(account, driver.cost, 'bugstars-driver-hire')
    profile.drivers[driver.id] = {
        lastPaid = os.time(),
        hiredAt = os.time()
    }
    SaveProfile(cid)

    cb({ ok = true, message = ('Hired %s. They will earn every 20 minutes.'):format(driver.name) })
end)

QBCore.Functions.CreateCallback('hh_bugstars:server:collectDriverPay', function(source, cb)
    local src = source
    local Player = GetPlayer(src)
    if not Player then cb({ ok = false, message = 'Player not found.' }) return end
    if not RequiredJobOK(Player) then cb({ ok = false, message = Config.Notifications.noJob }) return end

    local cid = GetCitizenId(src)
    local profile = LoadProfile(cid)
    profile.drivers = profile.drivers or {}

    local now = os.time()
    local total = 0
    local paidDrivers = 0

    for _, driver in ipairs(Config.HireableDrivers) do
        local rec = profile.drivers[driver.id]
        if rec then
            local lastPaid = tonumber(rec.lastPaid) or now
            local intervals = math.floor((now - lastPaid) / Config.DriverIntervalSeconds)
            intervals = math.min(intervals, Config.DriverMaxStoredIntervals or intervals)
            if intervals > 0 then
                local driverTotal = 0
                for i = 1, intervals do
                    driverTotal = driverTotal + math.random(driver.minPay, driver.maxPay)
                end
                total = total + driverTotal
                paidDrivers = paidDrivers + 1
                rec.lastPaid = lastPaid + (intervals * Config.DriverIntervalSeconds)
            end
        end
    end

    if total <= 0 then
        cb({ ok = false, message = 'No driver earnings ready yet. Drivers pay every 20 minutes.' })
        return
    end

    Player.Functions.AddMoney(Config.DriverPayAccount, total, 'bugstars-driver-earnings')
    SaveProfile(cid)

    cb({ ok = true, amount = total, paidDrivers = paidDrivers })
end)

AddEventHandler('playerDropped', function()
    local src = source
    local cid = ActiveJobs[src] and ActiveJobs[src].citizenid
    ActiveJobs[src] = nil
    if cid then SaveProfile(cid) end
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(src)
    local cid = GetCitizenId(src)
    ActiveJobs[src] = nil
    if cid then SaveProfile(cid) end
end)

RegisterCommand('bugstarsreset', function(source, args)
    if source == 0 then return end
    local Player = GetPlayer(source)
    if not Player or not QBCore.Functions.HasPermission(source, 'admin') then return end
    local cid = GetCitizenId(source)
    Profiles[cid] = DefaultProfile(cid)
    SaveProfile(cid)
    TriggerClientEvent('QBCore:Notify', source, 'Your Bugstars profile was reset.', 'primary')
end, true)
