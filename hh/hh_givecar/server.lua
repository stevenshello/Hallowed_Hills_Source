local QBCore = exports['qb-core']:GetCoreObject()

local DEFAULT_GARAGE = 'pillboxgarage'

local function dbSingle(query, params)
    if MySQL and MySQL.single and MySQL.single.await then
        return MySQL.single.await(query, params or {})
    end

    if GetResourceState('oxmysql') == 'started' and exports.oxmysql and exports.oxmysql.executeSync then
        local rows = exports.oxmysql:executeSync(query, params or {})
        return rows and rows[1] or nil
    end

    return nil
end

local function dbUpdate(query, params)
    if MySQL and MySQL.update and MySQL.update.await then
        return MySQL.update.await(query, params or {})
    end

    if GetResourceState('oxmysql') == 'started' and exports.oxmysql and exports.oxmysql.executeSync then
        return exports.oxmysql:executeSync(query, params or {})
    end

    return nil
end

local function dbInsert(query, params)
    if MySQL and MySQL.insert and MySQL.insert.await then
        return MySQL.insert.await(query, params or {})
    end

    if GetResourceState('oxmysql') == 'started' and exports.oxmysql and exports.oxmysql.executeSync then
        return exports.oxmysql:executeSync(query, params or {})
    end

    return nil
end

local function notify(src, msg, nType)
    TriggerClientEvent('QBCore:Notify', src, msg, nType or 'primary')
end

local function normalizePlate(value)
    return (tostring(value or ''):gsub('^%s*(.-)%s*$', '%1'))
end

local function upsertOwnedVehicle(targetPlayer, vehicleData, garageName)
    local plate = normalizePlate(vehicleData.plate)
    local row = dbSingle('SELECT plate FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })

    if not row and not (GetResourceState('oxmysql') == 'started') then
        return nil, nil, 'Database is unavailable (oxmysql not started).'
    end

    local modsJson = json.encode(vehicleData.mods or {})
    local fuel = tonumber(vehicleData.fuel) or 100
    local engine = tonumber(vehicleData.engine) or 1000
    local body = tonumber(vehicleData.body) or 1000
    local garage = tostring(garageName or DEFAULT_GARAGE)

    if row then
        dbUpdate([[
            UPDATE player_vehicles
            SET license = ?, citizenid = ?, vehicle = ?, hash = ?, mods = ?, fuel = ?, engine = ?, body = ?, garage = ?, state = 1, depotprice = 0
            WHERE plate = ?
        ]], {
            targetPlayer.PlayerData.license,
            targetPlayer.PlayerData.citizenid,
            vehicleData.model,
            tonumber(vehicleData.hash) or joaat(vehicleData.model),
            modsJson,
            fuel,
            engine,
            body,
            garage,
            plate
        })
    else
        dbInsert([[
            INSERT INTO player_vehicles (license, citizenid, vehicle, hash, mods, plate, fuel, engine, body, garage, state, depotprice)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 0)
        ]], {
            targetPlayer.PlayerData.license,
            targetPlayer.PlayerData.citizenid,
            vehicleData.model,
            tonumber(vehicleData.hash) or joaat(vehicleData.model),
            modsJson,
            plate,
            fuel,
            engine,
            body,
            garage
        })
    end

    if GetResourceState('qb-vehiclekeys') == 'started' then
        exports['qb-vehiclekeys']:GiveKeys(targetPlayer.PlayerData.source, plate)
    else
        TriggerClientEvent('vehiclekeys:client:SetOwner', targetPlayer.PlayerData.source, plate)
    end

    return plate, garage, nil
end

QBCore.Commands.Add('givecar', 'Transfer your current vehicle ownership to a player id', {
    { name = 'id', help = 'Target player id' },
    { name = 'garage', help = 'Garage name (optional) or use /givecar id model garage' }
}, true, function(source, args)
    local src = source
    local targetId = tonumber(args[1] or '')
    local garageName = DEFAULT_GARAGE

    -- Supports:
    -- /givecar [id] [garage]
    -- /givecar [id] [model] [garage]
    if args[3] and tostring(args[3]) ~= '' then
        garageName = tostring(args[3])
    elseif args[2] and tostring(args[2]) ~= '' then
        garageName = tostring(args[2])
    end

    if not targetId then
        notify(src, 'Usage: /givecar [id] [garage(optional)] OR /givecar [id] [model] [garage]', 'error')
        return
    end

    local targetPlayer = QBCore.Functions.GetPlayer(targetId)
    if not targetPlayer then
        notify(src, 'Target player is not online.', 'error')
        return
    end

    QBCore.Functions.TriggerClientCallback('hh-givecar:client:getCurrentVehicleData', src, function(vehicleData)
        if not vehicleData or not vehicleData.ok then
            notify(src, vehicleData and vehicleData.error or 'Could not read vehicle data.', 'error')
            return
        end

        local plate, garage, err = upsertOwnedVehicle(targetPlayer, vehicleData, garageName)
        if err then
            notify(src, err, 'error')
            return
        end

        notify(src, ('Vehicle %s transferred to %s (%s).'):format(
            plate,
            targetPlayer.PlayerData.charinfo.firstname or 'player',
            targetPlayer.PlayerData.source
        ), 'success')

        notify(targetPlayer.PlayerData.source, ('You now own vehicle %s. Stored at garage: %s'):format(plate, garage), 'success')
    end)
end, 'admin')
