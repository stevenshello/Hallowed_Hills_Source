local QBCore = exports[Config.CoreName]:GetCoreObject()
local AllowedVehicles = {}
local AllowedVehicleCount = 0
local VehicleColumns = nil

local function Debug(msg)
    if Config.Debug then
        print(('[HH_car_sales] %s'):format(msg))
    end
end

local function FormatMoney(amount)
    amount = tonumber(amount) or 0
    local formatted = tostring(math.floor(amount))
    local k
    while true do
        formatted, k = formatted:gsub('^(%-?%d+)(%d%d%d)', '%1,%2')
        if k == 0 then break end
    end
    return formatted
end

local function NormalizeModel(model)
    if type(model) ~= 'string' then return nil end
    model = model:lower():gsub('%s+', '')
    if model == '' then return nil end
    return model
end

local function NormalizePlate(plate)
    if type(plate) ~= 'string' then return nil end
    plate = plate:upper():gsub('^%s+', ''):gsub('%s+$', '')
    if plate == '' then return nil end
    return plate
end

local function BuildAllowedVehicles()
    AllowedVehicles = {}
    AllowedVehicleCount = 0

    for _, category in ipairs(Config.Categories) do
        for _, vehicle in ipairs(category.vehicles) do
            local model = NormalizeModel(vehicle.model)
            if model then
                AllowedVehicles[model] = {
                    model = model,
                    label = vehicle.label or model,
                    price = tonumber(vehicle.price) or 0,
                    category = category.key
                }
                AllowedVehicleCount = AllowedVehicleCount + 1
            end
        end
    end

    Debug(('Loaded %s allowed vanilla vehicles'):format(tostring(AllowedVehicleCount)))
end

local function GetAllowedVehicle(model)
    model = NormalizeModel(model)
    if not model then return nil end
    return AllowedVehicles[model]
end

local function GetVehicleLabel(model)
    local allowed = GetAllowedVehicle(model)
    if allowed and allowed.label then return allowed.label end
    return model or 'Unknown Vehicle'
end

local function IsVehicleAllowedForOwnedMenu(model)
    if not Config.OwnedMenuVanillaOnly then return true end
    return GetAllowedVehicle(model) ~= nil
end

local function GetHash(model)
    if joaat then
        return joaat(model)
    end

    if GetHashKey then
        return GetHashKey(model)
    end

    return model
end

local function GetIdentifier(src, identifierType)
    for _, identifier in pairs(GetPlayerIdentifiers(src)) do
        if identifier:sub(1, #identifierType + 1) == identifierType .. ':' then
            return identifier
        end
    end

    return nil
end

local charset = {}
for i = 48, 57 do charset[#charset + 1] = string.char(i) end
for i = 65, 90 do charset[#charset + 1] = string.char(i) end

local function RandomPlate()
    local plate = ''
    for i = 1, 8 do
        plate = plate .. charset[math.random(1, #charset)]
    end
    return plate
end

local function PlateExists(plate)
    local exists = MySQL.scalar.await('SELECT plate FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    return exists ~= nil
end

local function GenerateUniquePlate()
    local plate = RandomPlate()
    local tries = 0

    while PlateExists(plate) and tries < 50 do
        plate = RandomPlate()
        tries = tries + 1
    end

    return plate
end

local function LoadVehicleColumns()
    if VehicleColumns then return VehicleColumns end

    VehicleColumns = {}
    local result = MySQL.query.await('SHOW COLUMNS FROM player_vehicles', {})

    for _, row in ipairs(result or {}) do
        if row.Field then
            VehicleColumns[row.Field] = true
        end
    end

    return VehicleColumns
end

local function AddField(columns, placeholders, values, field, value)
    local existing = LoadVehicleColumns()
    if existing[field] then
        columns[#columns + 1] = field
        placeholders[#placeholders + 1] = '?'
        values[#values + 1] = value
    end
end

local function InsertOwnedVehicle(player, src, vehicle, plate)
    local playerData = player.PlayerData
    local license = playerData.license or GetIdentifier(src, 'license') or ''
    local citizenid = playerData.citizenid
    local hash = GetHash(vehicle.model)

    local mods = json.encode({
        model = hash,
        plate = plate,
        fuelLevel = Config.StartingFuel,
        engineHealth = Config.EngineHealth,
        bodyHealth = Config.BodyHealth
    })

    local columns, placeholders, values = {}, {}, {}

    AddField(columns, placeholders, values, 'license', license)
    AddField(columns, placeholders, values, 'citizenid', citizenid)
    AddField(columns, placeholders, values, 'vehicle', vehicle.model)
    AddField(columns, placeholders, values, 'hash', hash)
    AddField(columns, placeholders, values, 'mods', mods)
    AddField(columns, placeholders, values, 'plate', plate)
    AddField(columns, placeholders, values, 'garage', Config.DefaultGarage)
    AddField(columns, placeholders, values, 'state', Config.DefaultState)
    AddField(columns, placeholders, values, 'fuel', Config.StartingFuel)
    AddField(columns, placeholders, values, 'engine', Config.EngineHealth)
    AddField(columns, placeholders, values, 'body', Config.BodyHealth)
    AddField(columns, placeholders, values, 'drivingdistance', 0)
    AddField(columns, placeholders, values, 'status', json.encode({}))
    AddField(columns, placeholders, values, 'balance', 0)
    AddField(columns, placeholders, values, 'paymentamount', 0)
    AddField(columns, placeholders, values, 'paymentsleft', 0)
    AddField(columns, placeholders, values, 'financetime', 0)

    if #columns == 0 then
        return false, 'player_vehicles table columns could not be detected.'
    end

    local sql = ('INSERT INTO player_vehicles (%s) VALUES (%s)'):format(table.concat(columns, ', '), table.concat(placeholders, ', '))
    MySQL.insert.await(sql, values)
    return true
end

local function GetRowModel(row)
    local model = NormalizeModel(row.vehicle)
    if model then return model end

    if row.mods and row.mods ~= '' then
        local ok, mods = pcall(json.decode, row.mods)
        if ok and type(mods) == 'table' then
            if type(mods.model) == 'string' then
                return NormalizeModel(mods.model)
            end
        end
    end

    return nil
end

local function GetStateText(row)
    local state = tonumber(row.state)
    if state == Config.VehicleStateInGarage then
        return 'Stored'
    elseif state == Config.VehicleStateOut then
        return 'Out'
    elseif state ~= nil then
        return ('State %s'):format(state)
    end
    return 'Owned'
end

local function FormatOwnedVehicleRow(row)
    local model = GetRowModel(row)
    if not model then return nil end
    if not IsVehicleAllowedForOwnedMenu(model) then return nil end

    local plate = NormalizePlate(row.plate)
    if not plate then return nil end

    return {
        model = model,
        label = GetVehicleLabel(model),
        plate = plate,
        garage = row.garage or Config.DefaultGarage or 'unknown',
        state = tonumber(row.state),
        stateText = GetStateText(row),
        mods = row.mods or '{}',
        fuel = row.fuel or Config.StartingFuel,
        engine = row.engine or Config.EngineHealth,
        body = row.body or Config.BodyHealth
    }
end

local function GetOwnedVehicleRow(citizenid, plate)
    plate = NormalizePlate(plate)
    if not citizenid or not plate then return nil end

    local rows = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ? AND plate = ? LIMIT 1', { citizenid, plate })
    if rows and rows[1] then return rows[1] end

    -- Some garage scripts store padded plates. Fall back to scanning this player only.
    local fallback = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ?', { citizenid })
    for _, row in ipairs(fallback or {}) do
        if NormalizePlate(row.plate) == plate then
            return row
        end
    end

    return nil
end

local function SetVehicleState(citizenid, plate, state)
    local columns = LoadVehicleColumns()
    if not columns.state then return end

    MySQL.update.await('UPDATE player_vehicles SET state = ? WHERE citizenid = ? AND plate = ?', {
        state,
        citizenid,
        plate
    })
end

RegisterNetEvent('hh-car-sales:server:buyVehicle', function(rawModel)
    local src = source
    local model = NormalizeModel(rawModel)
    local vehicle = model and AllowedVehicles[model] or nil

    if not vehicle then
        print(('[HH_car_sales] BLOCKED purchase attempt from %s for non-config/custom vehicle: %s'):format(src, tostring(rawModel)))
        TriggerClientEvent('hh-car-sales:client:notify', src, 'That vehicle is not sold here. Custom/import vehicles are blocked.', 'error')
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local price = tonumber(vehicle.price) or 0
    if price <= 0 then
        TriggerClientEvent('hh-car-sales:client:notify', src, 'This vehicle is not priced correctly. Tell an admin.', 'error')
        return
    end

    local account = Config.PaymentAccount or 'bank'
    local money = Player.Functions.GetMoney(account)

    if money < price then
        TriggerClientEvent('hh-car-sales:client:notify', src, ('You need $%s in %s.'):format(FormatMoney(price), account), 'error')
        return
    end

    local plate = GenerateUniquePlate()

    local inserted, err = InsertOwnedVehicle(Player, src, vehicle, plate)
    if not inserted then
        print(('[HH_car_sales] Ownership insert failed for %s: %s'):format(src, tostring(err)))
        TriggerClientEvent('hh-car-sales:client:notify', src, 'Vehicle purchase failed. Tell an admin to check server console.', 'error')
        return
    end

    Player.Functions.RemoveMoney(account, price, ('hh-car-sales-%s'):format(vehicle.model))
    TriggerClientEvent('hh-car-sales:client:purchaseSuccess', src, vehicle.model, plate, vehicle.label)
end)

QBCore.Functions.CreateCallback('hh-car-sales:server:getOwnedVehicles', function(source, cb)
    if not Config.OwnedVehicleMenu then
        cb({})
        return
    end

    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({})
        return
    end

    local citizenid = Player.PlayerData.citizenid
    local columns = LoadVehicleColumns()
    local rows = MySQL.query.await('SELECT * FROM player_vehicles WHERE citizenid = ? ORDER BY vehicle ASC', { citizenid })
    local vehicles = {}

    for _, row in ipairs(rows or {}) do
        local state = tonumber(row.state)

        if not Config.OwnedSpawnOnlyStored or not columns.state or state == Config.VehicleStateInGarage then
            local formatted = FormatOwnedVehicleRow(row)
            if formatted then
                vehicles[#vehicles + 1] = formatted
            end
        end
    end

    cb(vehicles)
end)

QBCore.Functions.CreateCallback('hh-car-sales:server:requestOwnedSpawn', function(source, cb, rawPlate)
    if not Config.OwnedVehicleMenu then
        cb({ ok = false, message = 'Owned vehicle spawning is disabled.' })
        return
    end

    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({ ok = false, message = 'Player data was not found.' })
        return
    end

    local citizenid = Player.PlayerData.citizenid
    local plate = NormalizePlate(rawPlate)
    local row = GetOwnedVehicleRow(citizenid, plate)

    if not row then
        print(('[HH_car_sales] BLOCKED owned spawn attempt from %s for non-owned plate: %s'):format(source, tostring(rawPlate)))
        cb({ ok = false, message = 'That vehicle does not belong to you.' })
        return
    end

    local formatted = FormatOwnedVehicleRow(row)
    if not formatted then
        cb({ ok = false, message = 'That vehicle is not allowed at this NPC.' })
        return
    end

    local columns = LoadVehicleColumns()
    local state = tonumber(row.state)
    if Config.OwnedSpawnOnlyStored and columns.state and state ~= Config.VehicleStateInGarage then
        cb({ ok = false, message = 'That vehicle is already out.' })
        return
    end

    -- Lock it out before the client spawns it to prevent menu spam dupes.
    SetVehicleState(citizenid, row.plate, Config.VehicleStateOut)
    formatted.state = Config.VehicleStateOut
    formatted.stateText = 'Out'

    cb({ ok = true, vehicle = formatted })
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    math.randomseed(os.time())
    BuildAllowedVehicles()
    CreateThread(function()
        Wait(1000)
        LoadVehicleColumns()
    end)
end)
