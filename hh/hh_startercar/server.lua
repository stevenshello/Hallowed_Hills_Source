local QBCore = exports['qb-core']:GetCoreObject()

local VehicleColumns = {}
local ColumnsLoaded = false
local Processing = {}

local function debugPrint(msg)
    if Config.Debug then
        print(('^5[hh_startercar]^7 %s'):format(msg))
    end
end

local function notify(src, msg, notifyType)
    if not Config.NotifyPlayer then return end
    TriggerClientEvent('QBCore:Notify', src, msg, notifyType or Config.NotifyType, Config.NotifyTime)
end

local function loadVehicleColumns()
    local ok, rows = pcall(function()
        return MySQL.query.await('SHOW COLUMNS FROM player_vehicles')
    end)

    if not ok or not rows then
        print('^1[hh_startercar]^7 Could not read player_vehicles columns. Check that oxmysql is started and the player_vehicles table exists.')
        ColumnsLoaded = false
        return false
    end

    VehicleColumns = {}
    for _, row in ipairs(rows) do
        VehicleColumns[row.Field] = true
    end

    ColumnsLoaded = true
    debugPrint('Loaded player_vehicles columns.')
    return true
end

local function ensureColumnsLoaded()
    if ColumnsLoaded then return true end
    return loadVehicleColumns()
end

local function randomPlateChars(length)
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'
    local output = ''

    for _ = 1, length do
        local rand = math.random(1, #chars)
        output = output .. chars:sub(rand, rand)
    end

    return output
end

local function plateExists(plate)
    local result = MySQL.scalar.await('SELECT plate FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    return result ~= nil
end

local function generateUniquePlate()
    local prefix = Config.PlatePrefix or 'HH'
    prefix = prefix:upper():sub(1, 8)

    local randomLength = math.max(1, 8 - #prefix)

    for _ = 1, 50 do
        local plate = (prefix .. randomPlateChars(randomLength)):sub(1, 8)
        if not plateExists(plate) then
            return plate
        end
    end

    -- Almost impossible fallback, but better than crashing.
    return (prefix .. tostring(math.random(100000, 999999))):sub(1, 8)
end

local function getOwnedVehicleCount(citizenid)
    local count = MySQL.scalar.await('SELECT COUNT(*) FROM player_vehicles WHERE citizenid = ?', { citizenid })
    return tonumber(count) or 0
end

local function hasStarterVehicle(citizenid)
    local plate = MySQL.scalar.await(
        'SELECT plate FROM player_vehicles WHERE citizenid = ? AND vehicle = ? LIMIT 1',
        { citizenid, Config.VehicleModel }
    )

    return plate ~= nil, plate
end

local function setStarterMetadata(Player, value)
    if not Config.UseMetadataFlag then return end
    Player.Functions.SetMetaData(Config.MetadataKey, value == true)
end

local function addColumn(columns, placeholders, values, columnName, value)
    if not VehicleColumns[columnName] then return end
    columns[#columns + 1] = ('`%s`'):format(columnName)
    placeholders[#placeholders + 1] = '?'
    values[#values + 1] = value
end

local function insertStarterVehicle(Player, plate)
    if not ensureColumnsLoaded() then return false end

    local PlayerData = Player.PlayerData
    local vehicleModel = Config.VehicleModel
    local vehicleHash = joaat(vehicleModel)

    local mods = {
        model = vehicleHash,
        plate = plate,
        fuelLevel = Config.FuelAmount or 100.0,
        engineHealth = 1000.0,
        bodyHealth = 1000.0
    }

    local columns = {}
    local placeholders = {}
    local values = {}

    addColumn(columns, placeholders, values, 'license', PlayerData.license or '')
    addColumn(columns, placeholders, values, 'citizenid', PlayerData.citizenid)
    addColumn(columns, placeholders, values, 'vehicle', vehicleModel)
    addColumn(columns, placeholders, values, 'hash', vehicleHash)
    addColumn(columns, placeholders, values, 'mods', json.encode(mods))
    addColumn(columns, placeholders, values, 'plate', plate)
    addColumn(columns, placeholders, values, 'garage', Config.Garage)
    addColumn(columns, placeholders, values, 'state', Config.StoredState)

    -- Optional/common finance/status columns. These only insert if your table has them.
    addColumn(columns, placeholders, values, 'depotprice', 0)
    addColumn(columns, placeholders, values, 'balance', 0)
    addColumn(columns, placeholders, values, 'paymentamount', 0)
    addColumn(columns, placeholders, values, 'paymentsleft', 0)
    addColumn(columns, placeholders, values, 'financetime', 0)
    addColumn(columns, placeholders, values, 'drivingdistance', 0)
    addColumn(columns, placeholders, values, 'status', json.encode({}))

    if not VehicleColumns.citizenid or not VehicleColumns.vehicle or not VehicleColumns.plate then
        print('^1[hh_startercar]^7 Your player_vehicles table is missing citizenid, vehicle, or plate columns.')
        return false
    end

    local sql = ('INSERT INTO player_vehicles (%s) VALUES (%s)'):format(
        table.concat(columns, ', '),
        table.concat(placeholders, ', ')
    )

    local ok, err = pcall(function()
        MySQL.insert.await(sql, values)
    end)

    if not ok then
        print(('^1[hh_startercar]^7 Failed to insert starter vehicle for %s: %s'):format(PlayerData.citizenid, tostring(err)))
        return false
    end

    return true
end

local function giveStarterVehicle(Player, forced)
    if not Player or not Player.PlayerData then return end

    local src = Player.PlayerData.source
    local citizenid = Player.PlayerData.citizenid
    if not src or not citizenid then return end

    if Processing[citizenid] then return end
    Processing[citizenid] = true

    local ok, err = pcall(function()
        if not ensureColumnsLoaded() then return end

        local metadata = Player.PlayerData.metadata or {}
        if Config.UseMetadataFlag and metadata[Config.MetadataKey] == true and not forced then
            debugPrint(('Skipping %s; metadata says already checked/given.'):format(citizenid))
            return
        end

        local alreadyHasStarter, existingPlate = hasStarterVehicle(citizenid)
        if alreadyHasStarter then
            setStarterMetadata(Player, true)
            debugPrint(('%s already owns starter vehicle plate %s.'):format(citizenid, existingPlate))
            return
        end

        if Config.RequireZeroOwnedVehicles and not forced then
            local ownedCount = getOwnedVehicleCount(citizenid)
            if ownedCount > 0 then
                if Config.MarkSkippedExistingPlayers then
                    setStarterMetadata(Player, true)
                end
                debugPrint(('Skipping %s; player already has %s vehicle(s).'):format(citizenid, ownedCount))
                return
            end
        end

        local plate = generateUniquePlate()
        local inserted = insertStarterVehicle(Player, plate)
        if not inserted then return end

        setStarterMetadata(Player, true)

        notify(src, ('You received a starter vehicle: %s. Plate: %s. Check your garage.'):format(Config.VehicleLabel, plate), 'success')

        print(('^2[hh_startercar]^7 Gave %s (%s) a %s with plate %s.'):format(
            GetPlayerName(src) or 'Unknown',
            citizenid,
            Config.VehicleModel,
            plate
        ))

        if Config.SpawnVehicleOnFirstJoin then
            TriggerClientEvent('hh_startercar:client:spawnStarterVehicle', src, Config.VehicleModel, plate)
        end
    end)

    if not ok then
        print(('^1[hh_startercar]^7 Error while giving starter vehicle to %s: %s'):format(citizenid, tostring(err)))
    end

    Processing[citizenid] = nil
end

local function handlePlayerLoaded(srcOrPlayer)
    local Player = nil

    if type(srcOrPlayer) == 'table' and srcOrPlayer.PlayerData then
        Player = srcOrPlayer
    else
        local src = tonumber(srcOrPlayer) or source
        Player = QBCore.Functions.GetPlayer(src)
    end

    if not Player then return end

    CreateThread(function()
        -- Small delay gives qb-core/qb-multicharacter time to finish saving metadata.
        Wait(3500)
        giveStarterVehicle(Player, false)
    end)
end

CreateThread(function()
    math.randomseed(os.time())
    Wait(1500)
    loadVehicleColumns()
end)

-- Some QBCore builds use this signature.
AddEventHandler('QBCore:Server:PlayerLoaded', function(Player)
    handlePlayerLoaded(Player)
end)

-- Other QBCore builds use this event with source.
RegisterNetEvent('QBCore:Server:OnPlayerLoaded', function()
    handlePlayerLoaded(source)
end)

if Config.EnableAdminCommand then
    QBCore.Commands.Add(Config.AdminCommand, 'Give starter vehicle to a player', {
        { name = 'id', help = 'Player ID' }
    }, false, function(source, args)
        local target = tonumber(args[1]) or source
        local Player = QBCore.Functions.GetPlayer(target)

        if not Player then
            if source > 0 then
                notify(source, 'Player not found.', 'error')
            else
                print('[hh_startercar] Player not found.')
            end
            return
        end

        giveStarterVehicle(Player, true)
    end, Config.AdminPermission)
end
