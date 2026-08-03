local QBCore = exports[Config.CoreExport]:GetCoreObject()

local function dbg(fmt, ...)
    if GetConvarInt('hh_airline_debug', 0) ~= 1 then return end
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then msg = tostring(fmt) end
    print(('[HH_airline debug] %s'):format(msg))
end

local function reseedId(tableName, orderBy)
    -- Make existing ids unique/sequential so we can add a UNIQUE index.
    -- orderBy must be a trusted constant (we only pass hard-coded values below).
    local ok, err = pcall(function()
        MySQL.query.await('SET @hh_airline_i := 0')
        MySQL.query.await(('UPDATE `%s` SET `id` = (@hh_airline_i := @hh_airline_i + 1) ORDER BY %s'):format(tableName, orderBy))
    end)
    if not ok then
        print(('[HH_airline] Warning: failed to reseed %s.id: %s'):format(tableName, tostring(err)))
        return false
    end
    return true
end

local function ensureIdAutoIncrement(tableName, orderBy)
    -- If the table already existed with an incorrect schema, CREATE TABLE IF NOT EXISTS won't fix it.
    -- Migration strategy:
    -- 1) Ensure `id` has a UNIQUE index (auto_increment column must be a key).
    -- 2) Modify `id` to AUTO_INCREMENT.
    local col = MySQL.single.await([[
        SELECT COLUMN_KEY, EXTRA
        FROM information_schema.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = 'id'
    ]], { tableName })

    if not col then return end

    local extra = tostring(col.EXTRA or ''):lower()
    if extra:find('auto_increment', 1, true) then return end

    -- Is there already a UNIQUE index that includes only `id`?
    local idx = MySQL.single.await([[
        SELECT INDEX_NAME, NON_UNIQUE
        FROM information_schema.STATISTICS
        WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = ? AND COLUMN_NAME = 'id'
        ORDER BY NON_UNIQUE ASC
        LIMIT 1
    ]], { tableName })

    local hasUniqueIdIndex = idx and tonumber(idx.NON_UNIQUE) == 0

    if not hasUniqueIdIndex then
        dbg('Adding UNIQUE index on %s.id (required for AUTO_INCREMENT)', tableName)
        local okAdd, errAdd = pcall(function()
            MySQL.query.await(('ALTER TABLE `%s` ADD UNIQUE KEY `uniq_%s_id` (`id`)'):format(tableName, tableName))
        end)

        if not okAdd then
            -- Most common reason: duplicate ids. Reseed then retry.
            dbg('UNIQUE index add failed for %s.id; attempting reseed then retry. err=%s', tableName, tostring(errAdd))
            if reseedId(tableName, orderBy) then
                local okAdd2, errAdd2 = pcall(function()
                    MySQL.query.await(('ALTER TABLE `%s` ADD UNIQUE KEY `uniq_%s_id` (`id`)'):format(tableName, tableName))
                end)
                if not okAdd2 then
                    print(('[HH_airline] Warning: failed to add UNIQUE index on %s.id: %s'):format(tableName, tostring(errAdd2)))
                    return
                end
            else
                return
            end
        end
    end

    dbg('Migrating %s.id to AUTO_INCREMENT', tableName)
    local okMod, errMod = pcall(function()
        MySQL.query.await(('ALTER TABLE `%s` MODIFY COLUMN `id` INT NOT NULL AUTO_INCREMENT'):format(tableName))
    end)
    if not okMod then
        print(('[HH_airline] Warning: failed to migrate %s.id to AUTO_INCREMENT: %s'):format(tableName, tostring(errMod)))
    end
end

local function safeInsertPilot(cid)
    -- Some servers have a pre-existing broken schema where `id` is NOT auto_increment and has no default.
    -- Try normal insert first; if it fails, insert with a computed id.
    local ok, err = pcall(function()
        MySQL.insert.await('INSERT INTO hd_airline_pilots (citizenid) VALUES (?)', { cid })
    end)
    if ok then return true end

    local errStr = tostring(err)
    if errStr:find("Field 'id' doesn't have a default value", 1, true) then
        dbg('Pilot insert fallback (no default id) citizenid=%s', tostring(cid))
        local ok2, err2 = pcall(function()
            MySQL.insert.await([[
                INSERT INTO hd_airline_pilots (id, citizenid)
                SELECT COALESCE(MAX(id), 0) + 1, ? FROM hd_airline_pilots
            ]], { cid })
        end)
        if ok2 then return true end
        print(('[HH_airline] Pilot insert fallback failed: %s'):format(tostring(err2)))
        return false
    end

    print(('[HH_airline] Pilot insert failed: %s'):format(errStr))
    return false
end

local function safeInsertRental(cid, netid, model, deposit)
    local ok, err = pcall(function()
        MySQL.insert.await('INSERT INTO hd_airline_rentals (citizenid, netid, model, deposit) VALUES (?, ?, ?, ?)', {
            cid, netid, model, deposit
        })
    end)
    if ok then return true end

    local errStr = tostring(err)
    if errStr:find("Field 'id' doesn't have a default value", 1, true) then
        dbg('Rental insert fallback (no default id) citizenid=%s netid=%s', tostring(cid), tostring(netid))
        local ok2, err2 = pcall(function()
            MySQL.insert.await([[
                INSERT INTO hd_airline_rentals (id, citizenid, netid, model, deposit)
                SELECT COALESCE(MAX(id), 0) + 1, ?, ?, ?, ? FROM hd_airline_rentals
            ]], { cid, netid, model, deposit })
        end)
        if ok2 then return true end
        print(('[HH_airline] Rental insert fallback failed: %s'):format(tostring(err2)))
        return false
    end

    print(('[HH_airline] Rental insert failed: %s'):format(errStr))
    return false
end

-- Ensure tables (prevents errors if SQL not run yet)
CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hd_airline_pilots (
            id INT AUTO_INCREMENT PRIMARY KEY,
            citizenid VARCHAR(64) NOT NULL UNIQUE,
            xp INT NOT NULL DEFAULT 0,
            flights INT NOT NULL DEFAULT 0,
            last_rank VARCHAR(32) DEFAULT 'Student'
        )
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS hd_airline_rentals (
            id INT AUTO_INCREMENT PRIMARY KEY,
            citizenid VARCHAR(64) NOT NULL,
            netid INT NOT NULL,
            model VARCHAR(64) NOT NULL,
            deposit INT NOT NULL,
            returned TINYINT(1) NOT NULL DEFAULT 0
        )
    ]])

    -- Migration for existing installs with a non-auto-increment `id` column.
    ensureIdAutoIncrement('hd_airline_pilots', '`citizenid`')
    ensureIdAutoIncrement('hd_airline_rentals', '`citizenid`, `netid`')
end)

local function getRank(xp)
    local rank = Config.Ranks[1]
    for _, r in ipairs(Config.Ranks) do
        if xp >= r.xp then rank = r else break end
    end
    return rank
end

local function randomBetween(a, b) -- inclusive ints
    if a > b then a, b = b, a end
    return math.random(a, b)
end

local function pickOtherAirport(originKey)
    local keys = {}
    for k,_ in pairs(Config.Airports) do if k ~= originKey then keys[#keys+1]=k end end
    if #keys == 0 then return originKey end
    return keys[math.random(1, #keys)]
end

local function airportDistance(originKey, destKey)
    local origin = Config.Airports[originKey].spawn[1]
    local dest = Config.Airports[destKey].landZone
    return #(vector3(origin.x, origin.y, origin.z) - dest)
end

-- Generate a contract for player based on rank/tier
RegisterNetEvent('hd_airline:server:RequestContract', function(originKey, typeWanted)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if Config.RequireLicense and not Player.Functions.GetItemByName(Config.LicenseItem) then
        TriggerClientEvent('QBCore:Notify', src, 'You need a pilot license.', 'error') return
    end

    local cid = Player.PlayerData.citizenid
    local pilot = MySQL.single.await('SELECT * FROM hd_airline_pilots WHERE citizenid = ?', { cid })
    local xp = pilot and pilot.xp or 0
    local rank = getRank(xp)
    local tier = rank.tier

    originKey = originKey or 'LSIA'
    if not Config.Airports[originKey] then originKey = 'LSIA' end

    local destKey = pickOtherAirport(originKey)
    -- Re-roll if too close, up to 5 tries
    local distance = airportDistance(originKey, destKey)
    local tries = 0
    while distance < (Config.Contract.minDistance or 1200.0) and tries < 5 do
        destKey = pickOtherAirport(originKey)
        distance = airportDistance(originKey, destKey)
        tries = tries + 1
    end

    local payload = Config.Payload[tier] or Config.Payload[1]
    local ctype = (typeWanted == 'cargo' or typeWanted == 'passenger') and typeWanted or ((math.random() < 0.5) and 'cargo' or 'passenger')

    local pax = 0
    local kg  = 0
    if ctype == 'passenger' then
        pax = randomBetween(payload.pax[1], payload.pax[2])
    else
        kg = randomBetween(payload.cargoKg[1], payload.cargoKg[2])
    end

    local km = (distance / 1000.0)
    local base = math.floor(km * (Config.Contract.basePerKm[ctype] or 0))
    local extra = (ctype == 'passenger')
        and (pax * (Config.Contract.seatPay or 200))
        or (kg * (Config.Contract.kgPay or 2))

    local offer = {
        type = ctype,
        origin = originKey,
        destination = destKey,
        pax = pax,
        kg = kg,
        distance = math.floor(distance),
        pay = base + extra,
        timeLimit = (Config.Contract.durationMin or 10) * 60, -- seconds
        tier = tier
    }

    TriggerClientEvent('hd_airline:client:ReceiveContract', src, offer, rank)
end)

-- Start/accept a contract (locks it server-side)
RegisterNetEvent('hd_airline:server:StartFlight', function(offer)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not offer then return end

    local cid = Player.PlayerData.citizenid
    local pilot = MySQL.single.await('SELECT * FROM hd_airline_pilots WHERE citizenid = ?', { cid })
    if not pilot then
        if not safeInsertPilot(cid) then
            TriggerClientEvent('QBCore:Notify', src, 'Airline DB error: pilots table schema is broken. Ask staff to run the HH_airline SQL reset.', 'error')
            return
        end
    end

    -- send back stamped offer (server trust)
    offer.startTime = os.time()
    TriggerClientEvent('hd_airline:client:BeginFlight', src, offer)
end)

-- Rental deposit flow (spawn handled client-side)
QBCore.Functions.CreateCallback('hd_airline:server:TakeDeposit', function(source, cb, model, deposit)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb(false, 'Player not found') return end
    if Player.Functions.RemoveMoney(Config.PayAccount, deposit, 'airline-deposit') then
        cb(true)
    else
        cb(false, 'Not enough funds')
    end
end)

RegisterNetEvent('hd_airline:server:RegisterRental', function(netid, model, deposit)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    safeInsertRental(Player.PlayerData.citizenid, netid, model, deposit)
end)

-- Flight completion & payout
RegisterNetEvent('hd_airline:server:FinishFlight', function(result)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not result then return end

    local cid = Player.PlayerData.citizenid
    local pilot = MySQL.single.await('SELECT * FROM hd_airline_pilots WHERE citizenid = ?', { cid })
    local xp = pilot and pilot.xp or 0

    local onTimeBonus = 0
    if result.elapsed and result.limit and result.elapsed <= result.limit then
        onTimeBonus = math.floor(result.pay * (Config.Contract.bonusOnTime or 0.15))
    end

    local dmgPenalty = 0
    if result.damage and result.damage > 0 then
        local ticks = math.floor(result.damage / 10) -- per 10% damage
        dmgPenalty = math.floor(result.pay * (ticks * (Config.Contract.damagePenaltyPer10 or 0.08)))
    end

    local finalPay = math.max(0, result.pay + onTimeBonus - dmgPenalty)
    local gainedXp = math.max(15, math.floor((result.pay / 25))) -- scalable XP

    Player.Functions.AddMoney(Config.PayAccount, finalPay, 'airline-flight-pay')
    MySQL.update.await('UPDATE hd_airline_pilots SET xp = xp + ?, flights = flights + 1 WHERE citizenid = ?', { gainedXp, cid })

    local newPilot = MySQL.single.await('SELECT * FROM hd_airline_pilots WHERE citizenid = ?', { cid })
    local rank = getRank(newPilot.xp)

    TriggerClientEvent('hd_airline:client:FlightResult', src, {
        pay = finalPay,
        xp = gainedXp,
        totalXp = newPilot.xp,
        rank = rank.name
    })
end)

-- Rental return → refund deposit (if landed & returned)
QBCore.Functions.CreateCallback('hd_airline:server:ReturnDeposit', function(source, cb, netid)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then cb(false, 'Player not found') return end

    local r = MySQL.single.await('SELECT * FROM hd_airline_rentals WHERE citizenid = ? AND netid = ? AND returned = 0', {
        Player.PlayerData.citizenid, netid
    })
    if not r then cb(false, 'No active rental') return end

    MySQL.update.await('UPDATE hd_airline_rentals SET returned = 1 WHERE id = ?', { r.id })
    Player.Functions.AddMoney(Config.PayAccount, r.deposit, 'airline-deposit-refund')
    cb(true)
end)
