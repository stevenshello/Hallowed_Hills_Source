local QBCore = exports['qb-core']:GetCoreObject()
local OutsideVehicles = {}
local TransferCooldowns = {}
local TransferCooldownSeconds = 60
local DefaultAutoReturnGarage = 'pillboxgarage'
local PersonalVehiclesByPlate = {}
local PersonalVehiclesByOwner = {}
local PendingPersonalVehicleProps = {}
local PlayerVehiclesHasLastUsedAt = false
local PlayerVehiclesHasClaimFeeDue = false
local PlayerVehiclesHasUninsuredHold = false
local PersonalVehicleCleanupMs = math.max(1, tonumber(Config.PersonalVehicleCleanupMinutes) or 30) * 60 * 1000

local function PersonalVehicleDebug(message)
    if Config.PersonalVehicleDebug then
        print(('[qb-garages][personal][server] %s'):format(tostring(message)))
    end
end

local function TrimValue(value)
    return (tostring(value):gsub('^%s*(.-)%s*$', '%1'))
end

local function NormalizePlateForMatch(plate)
    local normalized = TrimValue(plate or ''):upper()
    normalized = normalized:gsub('%s+', '')
    return normalized
end

local function ResolveTrackedPersonalVehiclePlate(plate)
    local cleanPlate = NormalizePlateForMatch(plate)
    if cleanPlate == '' then
        return nil
    end

    if PersonalVehiclesByPlate[plate] then
        return plate
    end

    local trimmedPlate = TrimValue(plate)
    if PersonalVehiclesByPlate[trimmedPlate] then
        return trimmedPlate
    end

    for trackedPlate in pairs(PersonalVehiclesByPlate) do
        if NormalizePlateForMatch(trackedPlate) == cleanPlate then
            return trackedPlate
        end
    end

    return nil
end

local function FindWorldVehicleByPlate(plate)
    local target = NormalizePlateForMatch(plate)
    if target == '' then
        return 0
    end

    local vehicles = GetAllVehicles()
    for i = 1, #vehicles do
        local entity = vehicles[i]
        if entity and entity ~= 0 and DoesEntityExist(entity) then
            local entityPlate = NormalizePlateForMatch(GetVehicleNumberPlateText(entity))
            if entityPlate == target then
                return entity
            end
        end
    end

    return 0
end

local function BuildVehicleInventoryIdentifiers(plate)
    local raw = tostring(plate or '')
    local trimmed = TrimValue(raw)
    local compact = trimmed:gsub('%s+', '')
    local upperTrimmed = trimmed:upper()
    local upperCompact = compact:upper()
    local seen = {}
    local identifiers = {}

    local function push(prefix, suffix)
        if suffix == nil or suffix == '' then
            return
        end
        local key = prefix .. suffix
        if seen[key] then
            return
        end
        seen[key] = true
        identifiers[#identifiers + 1] = key
    end

    push('trunk-', raw)
    push('trunk-', trimmed)
    push('trunk-', compact)
    push('trunk-', upperTrimmed)
    push('trunk-', upperCompact)
    push('glovebox-', raw)
    push('glovebox-', trimmed)
    push('glovebox-', compact)
    push('glovebox-', upperTrimmed)
    push('glovebox-', upperCompact)

    return identifiers
end

local function PersistVehicleStorage(plate)
    if GetResourceState('qb-inventory') ~= 'started' then
        return
    end

    local identifiers = BuildVehicleInventoryIdentifiers(plate)
    for i = 1, #identifiers do
        exports['qb-inventory']:PersistInventory(identifiers[i])
    end
end

local function ResetVehiclesToGarageByOwner(ownerField, ownerValue, excludedPlate)
    if not Config.AutoRespawn or not ownerField or not ownerValue or ownerValue == '' then
        return
    end

    local query = ('UPDATE player_vehicles SET state = 1, depotprice = 0, garage = CASE WHEN garage IS NULL OR garage = \'\' THEN ? ELSE garage END WHERE %s = ? AND state = 0'):format(ownerField)
    local params = { DefaultAutoReturnGarage, ownerValue }

    if excludedPlate and excludedPlate ~= '' then
        query = query .. ' AND plate <> ?'
        params[#params + 1] = excludedPlate
    end

    MySQL.update.await(query, params)
end

local function TableHasColumn(tableName, columnName)
    local result = MySQL.query.await(('SHOW COLUMNS FROM `%s` LIKE ?'):format(tableName), { columnName })
    return result and result[1] ~= nil
end

local function RefreshPlayerVehicleColumnCache()
    PlayerVehiclesHasLastUsedAt = TableHasColumn('player_vehicles', 'last_used_at')
    PlayerVehiclesHasClaimFeeDue = TableHasColumn('player_vehicles', 'claim_fee_due')
    PlayerVehiclesHasUninsuredHold = TableHasColumn('player_vehicles', 'uninsured_hold')
end

local function EnsurePlayerVehicleSchema()
    if not TableHasColumn('player_vehicles', 'last_used_at') then
        MySQL.query.await('ALTER TABLE `player_vehicles` ADD COLUMN `last_used_at` DATETIME NULL DEFAULT NULL')
    end

    RefreshPlayerVehicleColumnCache()
end

local function UpdateVehicleLastUsed(citizenId, plate)
    if not PlayerVehiclesHasLastUsedAt or not citizenId or not plate then
        return
    end

    MySQL.update('UPDATE player_vehicles SET last_used_at = NOW() WHERE plate = ? AND citizenid = ?', {
        plate,
        citizenId
    })
end

local function GetCleanupGarageName(garageName)
    if garageName and garageName ~= '' then
        return garageName
    end

    return DefaultAutoReturnGarage
end

local function NormalizeSpawnCoords(coords)
    if not coords then
        return nil
    end

    local x = coords.x
    local y = coords.y
    local z = coords.z
    local w = coords.w
    if x == nil or y == nil or z == nil or w == nil then
        return nil
    end

    return {
        x = tonumber(x),
        y = tonumber(y),
        z = tonumber(z),
        w = tonumber(w)
    }
end

local function ClearPersonalVehicleTracking(plate)
    local tracked = PersonalVehiclesByPlate[plate]
    if not tracked then
        return nil
    end

    PersonalVehiclesByPlate[plate] = nil
    if tracked.citizenId and PersonalVehiclesByOwner[tracked.citizenId] == plate then
        PersonalVehiclesByOwner[tracked.citizenId] = nil
    end

    return tracked
end

local function GetVehicleRuntimeStats(entity, fallbackFuel, fallbackEngine, fallbackBody)
    local fuel = tonumber(fallbackFuel) or 100
    local engine = tonumber(fallbackEngine) or 1000
    local body = tonumber(fallbackBody) or 1000

    if entity and entity ~= 0 and DoesEntityExist(entity) then
        local okFuel, liveFuel = pcall(GetVehicleFuelLevel, entity)
        if okFuel and liveFuel ~= nil then
            fuel = math.floor(math.max(0, math.min(100, tonumber(liveFuel) or fuel)))
        end

        local okEngine, liveEngine = pcall(GetVehicleEngineHealth, entity)
        if okEngine and liveEngine ~= nil then
            engine = tonumber(liveEngine) or engine
        end

        local okBody, liveBody = pcall(GetVehicleBodyHealth, entity)
        if okBody and liveBody ~= nil then
            body = tonumber(liveBody) or body
        end
    end

    return fuel, engine, body
end

local function RequestPersonalVehicleProps(tracked, timeoutMs)
    if not tracked or not tracked.plate or not tracked.citizenId then
        return nil
    end

    local owner = QBCore.Functions.GetPlayerByCitizenId(tracked.citizenId)
    if not owner then
        return nil
    end

    local requestId = ('%s:%s'):format(tracked.plate, GetGameTimer())
    PendingPersonalVehicleProps[requestId] = false

    TriggerClientEvent('qb-garages:client:SnapshotPersonalVehicleProps', owner.PlayerData.source, tracked.netID, tracked.plate, requestId)

    local expiresAt = GetGameTimer() + (tonumber(timeoutMs) or 1500)
    while GetGameTimer() < expiresAt do
        local props = PendingPersonalVehicleProps[requestId]
        if type(props) == 'table' then
            PendingPersonalVehicleProps[requestId] = nil
            return props
        end

        Wait(50)
    end

    PendingPersonalVehicleProps[requestId] = nil
    return nil
end

local function ReturnPersonalVehicleToGarage(plate, reason)
    local tracked = PersonalVehiclesByPlate[plate]
    if not tracked then
        return false
    end

    local fuel, engine, body = GetVehicleRuntimeStats(
        tracked.entity,
        tracked.lastKnownFuel,
        tracked.lastKnownEngine,
        tracked.lastKnownBody
    )
    local liveProps = RequestPersonalVehicleProps(tracked, 2000)

    if liveProps then
        MySQL.update.await(
            'UPDATE player_vehicles SET state = 1, depotprice = 0, garage = CASE WHEN garage IS NULL OR garage = \'\' THEN ? ELSE garage END, fuel = ?, engine = ?, body = ?, mods = ? WHERE plate = ? AND citizenid = ?',
            { GetCleanupGarageName(tracked.garage), fuel, engine, body, json.encode(liveProps), tracked.plate, tracked.citizenId }
        )
    else
        MySQL.update.await(
            'UPDATE player_vehicles SET state = 1, depotprice = 0, garage = CASE WHEN garage IS NULL OR garage = \'\' THEN ? ELSE garage END, fuel = ?, engine = ?, body = ? WHERE plate = ? AND citizenid = ?',
            { GetCleanupGarageName(tracked.garage), fuel, engine, body, tracked.plate, tracked.citizenId }
        )
    end

    if tracked.entity and tracked.entity ~= 0 and DoesEntityExist(tracked.entity) then
        DeleteEntity(tracked.entity)
    end

    OutsideVehicles[tracked.plate] = nil
    ClearPersonalVehicleTracking(tracked.plate)

    print(('[qb-garages] Returned personal vehicle %s to garage (%s)'):format(tracked.plate, reason or 'cleanup'))
    return true
end

local function SetTrackedPersonalVehicle(data)
    if not data or not data.plate or not data.citizenId then
        return
    end

    local existingPlate = PersonalVehiclesByOwner[data.citizenId]
    if existingPlate and existingPlate ~= data.plate then
        ClearPersonalVehicleTracking(existingPlate)
    end

    PersonalVehiclesByPlate[data.plate] = data
    PersonalVehiclesByOwner[data.citizenId] = data.plate
end

local function TouchTrackedPersonalVehicle(plate, reason, actorSource, netId)
    local trackedPlate = ResolveTrackedPersonalVehiclePlate(plate)
    local tracked = trackedPlate and PersonalVehiclesByPlate[trackedPlate] or nil
    if not tracked then
        print(('[qb-garages][vehicle-touch] no tracked personal vehicle found for plate=%s reason=%s actor=%s netId=%s'):format(
            tostring(plate),
            tostring(reason or 'unknown'),
            tostring(actorSource or 'unknown'),
            tostring(netId or 'unknown')
        ))
        return
    end

    tracked.lastInteractionAt = GetGameTimer()
    if netId and tonumber(netId) and tonumber(netId) > 0 then
        local entity = NetworkGetEntityFromNetworkId(tonumber(netId))
        if entity and entity ~= 0 and DoesEntityExist(entity) then
            tracked.netID = tonumber(netId)
            tracked.entity = entity
        end
    end

    tracked.lastKnownFuel, tracked.lastKnownEngine, tracked.lastKnownBody = GetVehicleRuntimeStats(
        tracked.entity,
        tracked.lastKnownFuel,
        tracked.lastKnownEngine,
        tracked.lastKnownBody
    )
    UpdateVehicleLastUsed(tracked.citizenId, tracked.plate)

    local actorName = actorSource and GetPlayerName(tonumber(actorSource)) or nil
    print(('[qb-garages][vehicle-touch] reset cleanup timer for plate=%s reason=%s by=%s (%s) netId=%s next cleanup in %.1f minutes'):format(
        tracked.plate,
        tostring(reason or 'interaction'),
        tostring(actorName or 'server/proximity'),
        tostring(actorSource or 'n/a'),
        tostring(tracked.netID or netId or 'unknown'),
        PersonalVehicleCleanupMs / 60000
    ))
end

AddEventHandler('vehiclecleanup:server:touchVehicle', function(netId, plate, actorSource, touchType)
    TouchTrackedPersonalVehicle(plate, touchType or 'vehicle_inventory', actorSource, netId)
end)

local function StartPersonalVehicleCleanup(plate)
    local tracked = PersonalVehiclesByPlate[plate]
    if not tracked or tracked.cleanupActive then
        return
    end

    tracked.cleanupActive = true
    tracked.lastInteractionAt = tracked.lastInteractionAt or GetGameTimer()

    CreateThread(function()
        while true do
            Wait(5000)

            local current = PersonalVehiclesByPlate[plate]
            if not current then
                return
            end

            if not current.entity or current.entity == 0 or not DoesEntityExist(current.entity) then
                ReturnPersonalVehicleToGarage(plate, 'entity missing')
                return
            end

            local wasTouched = false
            for _, playerId in ipairs(GetPlayers()) do
                local ped = GetPlayerPed(tonumber(playerId))
                if ped and ped ~= 0 and GetVehiclePedIsIn(ped, false) == current.entity then
                    wasTouched = true
                    break
                end
            end

            if wasTouched then
                TouchTrackedPersonalVehicle(plate)
            end

            if (GetGameTimer() - (current.lastInteractionAt or 0)) >= PersonalVehicleCleanupMs then
                ReturnPersonalVehicleToGarage(plate, 'inactivity timeout')
                return
            end
        end
    end)
end

local function RecallTrackedPersonalVehicle(citizenId, reason)
    local existingPlate = citizenId and PersonalVehiclesByOwner[citizenId]
    if not existingPlate then
        return
    end

    ReturnPersonalVehicleToGarage(existingPlate, reason or 'recall')
end

local function GetPersonalVehicleRow(citizenId)
    if not citizenId or citizenId == '' then
        return nil
    end

    local conditions = {
        'citizenid = ?',
        'state = 1',
        'COALESCE(depotprice, 0) = 0'
    }

    if PlayerVehiclesHasClaimFeeDue then
        conditions[#conditions + 1] = 'COALESCE(claim_fee_due, 0) = 0'
    end

    if PlayerVehiclesHasUninsuredHold then
        conditions[#conditions + 1] = 'COALESCE(uninsured_hold, 0) = 0'
    end

    local orderBy = 'id DESC'
    if Config.PersonalVehicleSelectOrder == 'last_used' and PlayerVehiclesHasLastUsedAt then
        orderBy = 'COALESCE(last_used_at, \'1970-01-01 00:00:00\') DESC, id DESC'
    end

    local query = ('SELECT plate, citizenid, vehicle, garage, fuel, engine, body, mods FROM player_vehicles WHERE %s ORDER BY %s LIMIT 1'):format(
        table.concat(conditions, ' AND '),
        orderBy
    )

    return MySQL.single.await(query, { citizenId })
end

-- Handler

AddEventHandler('onResourceStart', function(resource)
    if resource == GetCurrentResourceName() then
        Wait(100)
        EnsurePlayerVehicleSchema()
        MySQL.update('UPDATE player_vehicles SET uninsured_hold = 0 WHERE uninsured_hold = 1', {})
        if Config['AutoRespawn'] then
            MySQL.update('UPDATE player_vehicles SET state = 1, depotprice = 0, garage = CASE WHEN garage IS NULL OR garage = \'\' THEN ? ELSE garage END WHERE state = 0', { DefaultAutoReturnGarage })
        else
            MySQL.update('UPDATE player_vehicles SET depotprice = 500 WHERE state = 0', {})
        end
    end
end)

-- Functions

local vehicleClasses = {
    compacts = 0,
    sedans = 1,
    suvs = 2,
    coupes = 3,
    muscle = 4,
    sportsclassics = 5,
    sports = 6,
    super = 7,
    motorcycles = 8,
    offroad = 9,
    industrial = 10,
    utility = 11,
    vans = 12,
    cycles = 13,
    boats = 14,
    helicopters = 15,
    planes = 16,
    service = 17,
    emergency = 18,
    military = 19,
    commercial = 20,
    trains = 21,
    openwheel = 22,
}

local function arrayToSet(array)
    local set = {}
    for _, item in ipairs(array) do
        set[item] = true
    end
    return set
end

local function filterVehiclesByCategory(vehicles, category)
    local filtered = {}
    local categorySet = arrayToSet(category)

    for _, vehicle in pairs(vehicles) do
        local vehicleData = QBCore.Shared.Vehicles[vehicle.vehicle]
        local vehicleCategoryString = vehicleData and vehicleData.category or 'compacts'
        local vehicleCategoryNumber = vehicleClasses[vehicleCategoryString]

        if vehicleCategoryNumber and categorySet[vehicleCategoryNumber] then
            filtered[#filtered + 1] = vehicle
        end
    end

    return filtered
end

local function isVehicleAllowedInGarageByModel(vehicleModel, garage)
    if not Config.ClassSystem then return true end
    if not garage or type(garage.category) ~= 'table' then return true end

    local vehicleData = QBCore.Shared.Vehicles[vehicleModel]
    local categoryKey = vehicleData and vehicleData.category or 'compacts'
    local classId = vehicleClasses[categoryKey]
    if classId == nil then return false end

    for _, allowedClass in ipairs(garage.category) do
        if allowedClass == classId then
            return true
        end
    end

    return false
end

local function canAccessGarage(Player, garageName)
    local garage = Config.Garages[garageName]
    if not garage then
        return false, 'Target garage does not exist'
    end

    if garage.type == 'depot' then
        return false, 'You cannot transfer vehicles to impound'
    end

    if garage.type == 'job' and not (Player.PlayerData.job.name == garage.job or Player.PlayerData.job.type == garage.jobType) then
        return false, 'You do not have access to that job garage'
    end

    if garage.type == 'gang' and Player.PlayerData.gang.name ~= garage.job then
        return false, 'You do not have access to that gang garage'
    end

    if garage.type == 'house' then
        if GetResourceState('qb-houses') ~= 'started' then
            return false, 'House garage access is unavailable right now'
        end

        local hasKey = exports['qb-houses']:hasKey(Player.PlayerData.license, Player.PlayerData.citizenid, garage.houseName)
        if not hasKey then
            return false, 'You do not have keys for that house garage'
        end
    end

    return true, nil
end

-- Callbacks

QBCore.Functions.CreateCallback('qb-garages:server:getHouseGarage', function(_, cb, house)
    local houseInfo = MySQL.single.await('SELECT * FROM houselocations WHERE name = ?', { house })
    cb(houseInfo)
end)

QBCore.Functions.CreateCallback('qb-garages:server:GetGarageVehicles', function(source, cb, garage, type, category)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    local citizenId = Player.PlayerData.citizenid

    local vehicles

    if type == 'depot' then
        -- Only show vehicles that are actually in depot (not vehicles with claim fees in regular garages)
        vehicles = MySQL.rawExecute.await('SELECT * FROM player_vehicles WHERE citizenid = ? AND depotprice > 0 AND garage = ?', { citizenId, garage })
    else
        -- Show all owned vehicles at any regular garage so players can transfer between garages.
        vehicles = MySQL.rawExecute.await('SELECT * FROM player_vehicles WHERE citizenid = ?', { citizenId })
    end
    if #vehicles == 0 then
        cb(nil)
        return
    end

    for _, vehicle in ipairs(vehicles) do
        local hold = tonumber(vehicle.uninsured_hold) or 0
        local fee = tonumber(vehicle.claim_fee_due) or 0

        if fee > 0 then
            vehicle.depotprice = math.max(tonumber(vehicle.depotprice) or 0, fee)
        end

        -- While hold is active (before restart), keep vehicle unretrievable
        if hold == 1 then
            vehicle.state = 0
        end

        vehicle.isStoredHere = Config.SharedGarages or tostring(vehicle.garage or '') == tostring(garage or '')
        if vehicle.garage ~= nil then
            if Config.Garages[vehicle.garage] ~= nil then
                vehicle.storedGarageLabel = Config.Garages[vehicle.garage].label
            else
                vehicle.storedGarageLabel = tostring(vehicle.garage)
            end
        else
            vehicle.storedGarageLabel = Lang:t('error.no_garage')
        end
    end

    if Config.ClassSystem then
        local filteredVehicles = filterVehiclesByCategory(vehicles, category)
        cb(filteredVehicles)
    else
        cb(vehicles)
    end
end)

-- Backwards Compat
local vehicleTypes = { -- https://docs.fivem.net/natives/?_0xA273060E
    motorcycles = 'bike',
    boats = 'boat',
    helicopters = 'heli',
    planes = 'plane',
    submarines = 'submarine',
    trailer = 'trailer',
    train = 'train'
}

local function GetVehicleTypeByModel(model)
    local vehicleData = QBCore.Shared.Vehicles[model]
    if not vehicleData then return 'automobile' end
    local category = vehicleData.category
    local vehicleType = vehicleTypes[category]
    return vehicleType or 'automobile'
end
-- Backwards Compat

-- Spawns a vehicle and returns its network ID and properties.
QBCore.Functions.CreateCallback('qb-garages:server:spawnvehicle', function(source, cb, plate, vehicle, coords)
    local vehType = QBCore.Shared.Vehicles[vehicle] and QBCore.Shared.Vehicles[vehicle].type or GetVehicleTypeByModel(vehicle)
    local veh = CreateVehicleServerSetter(GetHashKey(vehicle), vehType, coords.x, coords.y, coords.z, coords.w)
    local netId = NetworkGetNetworkIdFromEntity(veh)
    SetVehicleNumberPlateText(veh, plate)
    local vehProps = {}
    local result = MySQL.rawExecute.await('SELECT mods FROM player_vehicles WHERE plate = ?', { plate })
    if result and result[1] then vehProps = json.decode(result[1].mods) end
    OutsideVehicles[plate] = { netID = netId, entity = veh }
    cb(netId, vehProps, plate)
end)

QBCore.Functions.CreateCallback('qb-garages:server:SpawnPersonalVehicle', function(source, cb, coords)
    if not Config.PersonalVehicleAutoSpawn then
        PersonalVehicleDebug(('src=%s denied: auto spawn disabled'):format(source))
        cb({ ok = false, reason = 'disabled' })
        return
    end

    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        PersonalVehicleDebug(('src=%s denied: player missing'):format(source))
        cb({ ok = false, reason = 'player_missing' })
        return
    end

    local normalizedCoords = NormalizeSpawnCoords(coords)
    PersonalVehicleDebug(('src=%s request: coordType=%s coords=%s,%s,%s,%s'):format(
        source,
        type(coords),
        tostring(coords and coords.x),
        tostring(coords and coords.y),
        tostring(coords and coords.z),
        tostring(coords and coords.w)
    ))

    if not normalizedCoords then
        PersonalVehicleDebug(('src=%s denied: invalid coords payload'):format(source))
        cb({ ok = false, reason = 'invalid_coords' })
        return
    end

    local vehicleRow = GetPersonalVehicleRow(Player.PlayerData.citizenid)
    if not vehicleRow then
        PersonalVehicleDebug(('src=%s denied: no eligible stored vehicle for citizenid=%s'):format(source, tostring(Player.PlayerData.citizenid)))
        cb({ ok = false, reason = 'no_vehicle' })
        return
    end

    local vehicleModel = vehicleRow.vehicle
    if not vehicleModel or vehicleModel == '' then
        PersonalVehicleDebug(('src=%s denied: invalid vehicle row for plate=%s'):format(source, tostring(vehicleRow.plate)))
        cb({ ok = false, reason = 'invalid_vehicle' })
        return
    end

    local plate = TrimValue(vehicleRow.plate)
    local existingWorldEntity = FindWorldVehicleByPlate(plate)
    if existingWorldEntity and existingWorldEntity ~= 0 and DoesEntityExist(existingWorldEntity) then
        local existingNetId = NetworkGetNetworkIdFromEntity(existingWorldEntity)
        local vehicleProps = {}
        if vehicleRow.mods and vehicleRow.mods ~= '' then
            vehicleProps = json.decode(vehicleRow.mods) or {}
        end

        OutsideVehicles[plate] = {
            netID = existingNetId,
            entity = existingWorldEntity
        }

        SetTrackedPersonalVehicle({
            plate = plate,
            citizenId = Player.PlayerData.citizenid,
            license = Player.PlayerData.license,
            garage = GetCleanupGarageName(vehicleRow.garage),
            entity = existingWorldEntity,
            netID = existingNetId,
            ownerOnline = true,
            cleanupActive = false,
            lastInteractionAt = GetGameTimer(),
            lastKnownFuel = tonumber(vehicleRow.fuel) or 100,
            lastKnownEngine = tonumber(vehicleRow.engine) or 1000,
            lastKnownBody = tonumber(vehicleRow.body) or 1000
        })
        StartPersonalVehicleCleanup(plate)

        UpdateVehicleLastUsed(Player.PlayerData.citizenid, plate)
        MySQL.update('UPDATE player_vehicles SET state = ?, depotprice = ? WHERE plate = ? AND citizenid = ?', {
            0,
            0,
            plate,
            Player.PlayerData.citizenid
        })

        PersonalVehicleDebug(('src=%s reused existing world vehicle plate=%s netId=%s entity=%s (skipped duplicate spawn)'):format(
            source,
            tostring(plate),
            tostring(existingNetId),
            tostring(existingWorldEntity)
        ))

        cb({
            ok = true,
            reused = true,
            plate = plate,
            vehicle = vehicleModel,
            netId = existingNetId,
            props = vehicleProps,
            stats = {
                fuel = tonumber(vehicleRow.fuel) or 100,
                engine = tonumber(vehicleRow.engine) or 1000,
                body = tonumber(vehicleRow.body) or 1000
            }
        })
        return
    end

    local trackedPlate = PersonalVehiclesByOwner[Player.PlayerData.citizenid]
    if trackedPlate and trackedPlate ~= '' then
        RecallTrackedPersonalVehicle(Player.PlayerData.citizenid, 'player recall')
    end

    local vehType = (QBCore.Shared.Vehicles[vehicleModel] and QBCore.Shared.Vehicles[vehicleModel].type) or GetVehicleTypeByModel(vehicleModel)
    PersonalVehicleDebug(('src=%s spawning plate=%s model=%s garage=%s at %.2f %.2f %.2f %.2f'):format(
        source,
        tostring(vehicleRow.plate),
        tostring(vehicleModel),
        tostring(vehicleRow.garage),
        normalizedCoords.x or 0.0,
        normalizedCoords.y or 0.0,
        normalizedCoords.z or 0.0,
        normalizedCoords.w or 0.0
    ))

    local vehicleEntity = CreateVehicleServerSetter(GetHashKey(vehicleModel), vehType, normalizedCoords.x, normalizedCoords.y, normalizedCoords.z, normalizedCoords.w)
    if not vehicleEntity or vehicleEntity == 0 or not DoesEntityExist(vehicleEntity) then
        PersonalVehicleDebug(('src=%s denied: CreateVehicleServerSetter failed for model=%s'):format(source, tostring(vehicleModel)))
        cb({ ok = false, reason = 'spawn_failed' })
        return
    end

    local netId = NetworkGetNetworkIdFromEntity(vehicleEntity)
    local vehicleProps = {}

    SetVehicleNumberPlateText(vehicleEntity, plate)
    SetVehicleDoorsLocked(vehicleEntity, 1)

    if vehicleRow.mods and vehicleRow.mods ~= '' then
        vehicleProps = json.decode(vehicleRow.mods) or {}
    end

    OutsideVehicles[plate] = {
        netID = netId,
        entity = vehicleEntity
    }

    SetTrackedPersonalVehicle({
        plate = plate,
        citizenId = Player.PlayerData.citizenid,
        license = Player.PlayerData.license,
        garage = GetCleanupGarageName(vehicleRow.garage),
        entity = vehicleEntity,
        netID = netId,
        ownerOnline = true,
        cleanupActive = false,
        lastInteractionAt = GetGameTimer(),
        lastKnownFuel = tonumber(vehicleRow.fuel) or 100,
        lastKnownEngine = tonumber(vehicleRow.engine) or 1000,
        lastKnownBody = tonumber(vehicleRow.body) or 1000
    })
    StartPersonalVehicleCleanup(plate)

    UpdateVehicleLastUsed(Player.PlayerData.citizenid, plate)
    MySQL.update('UPDATE player_vehicles SET state = ?, depotprice = ? WHERE plate = ? AND citizenid = ?', {
        0,
        0,
        plate,
        Player.PlayerData.citizenid
    })

    PersonalVehicleDebug(('src=%s success: spawned plate=%s netId=%s entity=%s'):format(
        source,
        tostring(plate),
        tostring(netId),
        tostring(vehicleEntity)
    ))

    cb({
        ok = true,
        plate = plate,
        vehicle = vehicleModel,
        netId = netId,
        props = vehicleProps,
        stats = {
            fuel = tonumber(vehicleRow.fuel) or 100,
            engine = tonumber(vehicleRow.engine) or 1000,
            body = tonumber(vehicleRow.body) or 1000
        }
    })
end)

-- Checks if a vehicle can be spawned based on its type and location.
QBCore.Functions.CreateCallback('qb-garages:server:IsSpawnOk', function(_, cb, plate, type)
    if OutsideVehicles[plate] and DoesEntityExist(OutsideVehicles[plate].entity) then
        cb(false)
        return
    end
    cb(true)
end)

QBCore.Functions.CreateCallback('qb-garages:server:canDeposit', function(source, cb, plate, type, garage, state)
    local Player = QBCore.Functions.GetPlayer(source)
    local isOwned = MySQL.scalar.await('SELECT citizenid FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    if isOwned ~= Player.PlayerData.citizenid then
        cb(false)
        return
    end
    if type == 'house' and not exports['qb-houses']:hasKey(Player.PlayerData.license, Player.PlayerData.citizenid, Config.Garages[garage].houseName) then
        cb(false)
        return
    end
    if state == 1 then
        PersistVehicleStorage(plate)
        MySQL.update('UPDATE player_vehicles SET state = ?, garage = ? WHERE plate = ?', { state, garage, plate })
        OutsideVehicles[plate] = nil
        ClearPersonalVehicleTracking(plate)
        cb(true)
    else
        cb(false)
    end
end)

QBCore.Functions.CreateCallback('qb-garages:server:TransferVehicleGarage', function(source, cb, plate, fromGarage, targetGarage)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({ ok = false, message = 'Player not found' })
        return
    end

    local now = os.time()
    local nextAllowed = TransferCooldowns[source] or 0
    if now < nextAllowed then
        cb({ ok = false, message = ('Please wait %s seconds before transferring another vehicle'):format(nextAllowed - now) })
        return
    end

    if not plate or plate == '' then
        cb({ ok = false, message = 'Invalid vehicle plate' })
        return
    end

    if not targetGarage or targetGarage == '' then
        cb({ ok = false, message = 'Invalid target garage' })
        return
    end

    local canAccess, accessError = canAccessGarage(Player, targetGarage)
    if not canAccess then
        cb({ ok = false, message = accessError })
        return
    end

    local vehicleRow = MySQL.single.await('SELECT plate, citizenid, garage, state, vehicle, depotprice, claim_fee_due, uninsured_hold FROM player_vehicles WHERE plate = ? LIMIT 1', { plate })
    if not vehicleRow or vehicleRow.citizenid ~= Player.PlayerData.citizenid then
        cb({ ok = false, message = 'You do not own this vehicle' })
        return
    end

    if tonumber(vehicleRow.state) ~= 1 then
        cb({ ok = false, message = 'Vehicle must be stored before it can be transferred' })
        return
    end

    if tostring(vehicleRow.garage) == tostring(targetGarage) then
        cb({ ok = false, message = 'Vehicle is already in that garage' })
        return
    end

    local hasFees = (tonumber(vehicleRow.depotprice) or 0) > 0 or (tonumber(vehicleRow.claim_fee_due) or 0) > 0 or (tonumber(vehicleRow.uninsured_hold) or 0) == 1
    if hasFees then
        cb({ ok = false, message = 'You must clear vehicle fees before transferring garages' })
        return
    end

    local targetGarageConfig = Config.Garages[targetGarage]
    if not isVehicleAllowedInGarageByModel(vehicleRow.vehicle, targetGarageConfig) then
        cb({ ok = false, message = 'That vehicle class is not allowed in the target garage' })
        return
    end

    local updated = MySQL.update.await('UPDATE player_vehicles SET garage = ? WHERE plate = ? AND citizenid = ? AND state = 1', {
        targetGarage,
        plate,
        Player.PlayerData.citizenid
    })

    if not updated or updated < 1 then
        cb({ ok = false, message = 'Failed to transfer vehicle garage' })
        return
    end

    TransferCooldowns[source] = now + TransferCooldownSeconds
    local toLabel = (targetGarageConfig and targetGarageConfig.label) or targetGarage
    cb({ ok = true, message = ('Vehicle transferred to %s'):format(toLabel) })
end)

-- Events

RegisterNetEvent('qb-garages:server:updateVehicleStats', function(plate, fuel, engine, body)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    MySQL.update('UPDATE player_vehicles SET fuel = ?, engine = ?, body = ? WHERE plate = ? AND citizenid = ?', { fuel, engine, body, plate, Player.PlayerData.citizenid })

    local tracked = PersonalVehiclesByPlate[plate]
    if tracked then
        tracked.lastKnownFuel = tonumber(fuel) or tracked.lastKnownFuel
        tracked.lastKnownEngine = tonumber(engine) or tracked.lastKnownEngine
        tracked.lastKnownBody = tonumber(body) or tracked.lastKnownBody
        tracked.ownerOnline = true
    end
end)

RegisterNetEvent('qb-garages:server:SaveVehicleProps', function(plate, props)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not plate or type(props) ~= 'table' then return end

    local propsPlate = props.plate and TrimValue(props.plate) or nil
    local normalizedPlate = TrimValue(plate)
    if propsPlate and propsPlate ~= '' then
        normalizedPlate = propsPlate
    end

    MySQL.update(
        'UPDATE player_vehicles SET mods = ? WHERE plate = ? AND citizenid = ?',
        { json.encode(props), normalizedPlate, Player.PlayerData.citizenid }
    )
end)

RegisterNetEvent('qb-garages:server:SnapshotPersonalVehicleProps', function(requestId, plate, props)
    local src = source
    if type(requestId) ~= 'string' or type(props) ~= 'table' then
        return
    end

    local Player = QBCore.Functions.GetPlayer(src)
    local tracked = plate and PersonalVehiclesByPlate[TrimValue(plate)] or nil
    if not Player or not tracked or Player.PlayerData.citizenid ~= tracked.citizenId then
        return
    end

    PendingPersonalVehicleProps[requestId] = props
end)

RegisterNetEvent('qb-garages:server:updateVehicleState', function(state, plate)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    MySQL.update('UPDATE player_vehicles SET state = ?, depotprice = ? WHERE plate = ? AND citizenid = ?', { state, 0, plate, Player.PlayerData.citizenid })

    if tonumber(state) == 0 then
        UpdateVehicleLastUsed(Player.PlayerData.citizenid, plate)
        TouchTrackedPersonalVehicle(plate)
    else
        OutsideVehicles[plate] = nil
        ClearPersonalVehicleTracking(plate)
    end
end)

RegisterNetEvent('qb-garages:server:UpdateOutsideVehicle', function(plate, vehicleNetID)
    if not vehicleNetID then
        OutsideVehicles[plate] = nil
        local tracked = PersonalVehiclesByPlate[plate]
        if tracked then
            tracked.netID = nil
            tracked.entity = nil
        end
        return
    end

    local entity = NetworkGetEntityFromNetworkId(vehicleNetID)
    OutsideVehicles[plate] = {
        netID = vehicleNetID,
        entity = entity
    }

    local tracked = PersonalVehiclesByPlate[plate]
    if tracked then
        tracked.netID = vehicleNetID
        tracked.entity = entity
    end
end)

RegisterNetEvent('qb-garages:server:trackVehicle', function(plate)
    local src = source
    local vehicleData = OutsideVehicles[plate]
    if vehicleData and DoesEntityExist(vehicleData.entity) then
        TriggerClientEvent('qb-garages:client:trackVehicle', src, GetEntityCoords(vehicleData.entity))
        TriggerClientEvent('QBCore:Notify', src, Lang:t('success.vehicle_tracked'), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.vehicle_not_tracked'), 'error')
    end
end)

RegisterNetEvent('qb-garages:server:PayDepotPrice', function(data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local cashBalance = Player.PlayerData.money['cash']
    local bankBalance = Player.PlayerData.money['bank']
    MySQL.single('SELECT depotprice, claim_fee_due, uninsured_hold FROM player_vehicles WHERE plate = ? AND citizenid = ?', { data.plate, Player.PlayerData.citizenid }, function(result)
        if result then
            local depotPrice = tonumber(result.depotprice) or 0
            local claimFee = tonumber(result.claim_fee_due) or 0
            local uninsuredHold = tonumber(result.uninsured_hold) or 0
            local amountDue = depotPrice
            if uninsuredHold == 1 then
                amountDue = math.max(amountDue, claimFee)
            end

            if cashBalance >= amountDue then
                Player.Functions.RemoveMoney('cash', amountDue, 'paid-depot')
                if uninsuredHold == 1 or claimFee > 0 then
                    MySQL.update('UPDATE player_vehicles SET uninsured_hold = 0, claim_fee_due = 0, depotprice = 0 WHERE plate = ? AND citizenid = ?', { data.plate, Player.PlayerData.citizenid })
                end
                TriggerClientEvent('qb-garages:client:takeOutGarage', src, data)
            elseif bankBalance >= amountDue then
                Player.Functions.RemoveMoney('bank', amountDue, 'paid-depot')
                if uninsuredHold == 1 or claimFee > 0 then
                    MySQL.update('UPDATE player_vehicles SET uninsured_hold = 0, claim_fee_due = 0, depotprice = 0 WHERE plate = ? AND citizenid = ?', { data.plate, Player.PlayerData.citizenid })
                end
                TriggerClientEvent('qb-garages:client:takeOutGarage', src, data)
            else
                TriggerClientEvent('QBCore:Notify', src, Lang:t('error.not_enough'), 'error')
            end
        end
    end)
end)

-- House Garages

RegisterNetEvent('qb-garages:server:syncGarage', function(updatedGarages)
    Config.Garages = updatedGarages
end)

--Call from qb-phone

QBCore.Functions.CreateCallback('qb-garages:server:GetPlayerVehicles', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    local Vehicles = {}

    MySQL.rawExecute('SELECT * FROM player_vehicles WHERE citizenid = ?', { Player.PlayerData.citizenid }, function(result)
        if result[1] then
            for _, v in pairs(result) do
                local VehicleData = QBCore.Shared.Vehicles[v.vehicle]

                local VehicleGarage = Lang:t('error.no_garage')
                if v.garage ~= nil then
                    if Config.Garages[v.garage] ~= nil then
                        VehicleGarage = Config.Garages[v.garage].label
                    else
                        VehicleGarage = Lang:t('info.house')
                    end
                end

                local stateTranslation
                if v.state == 0 then
                    stateTranslation = Lang:t('status.out')
                elseif v.state == 1 then
                    stateTranslation = Lang:t('status.garaged')
                elseif v.state == 2 then
                    stateTranslation = Lang:t('status.impound')
                end

                local fullname
                if VehicleData and VehicleData['brand'] then
                    fullname = VehicleData['brand'] .. ' ' .. VehicleData['name']
                else
                    fullname = VehicleData and VehicleData['name'] or 'Unknown Vehicle'
                end

                Vehicles[#Vehicles + 1] = {
                    fullname = fullname,
                    brand = VehicleData and VehicleData['brand'] or '',
                    model = VehicleData and VehicleData['name'] or '',
                    plate = v.plate,
                    garage = VehicleGarage,
                    state = stateTranslation,
                    fuel = v.fuel,
                    engine = v.engine,
                    body = v.body
                }
            end
            cb(Vehicles)
        else
            cb(nil)
        end
    end)
end)

QBCore.Functions.CreateCallback('qb-garages:server:GetTrackedVehicleLocations', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then
        cb({})
        return
    end

    local trackedVehicles = {}
    local results = MySQL.rawExecute.await(
        'SELECT plate, vehicle FROM player_vehicles WHERE citizenid = ? AND state = 0',
        { Player.PlayerData.citizenid }
    ) or {}

    for _, row in ipairs(results) do
        local plate = TrimValue(row.plate or '')
        local outside = OutsideVehicles[plate]

        if outside and outside.entity and outside.entity ~= 0 and DoesEntityExist(outside.entity) then
            local coords = GetEntityCoords(outside.entity)
            trackedVehicles[#trackedVehicles + 1] = {
                plate = plate,
                vehicle = row.vehicle,
                coords = {
                    x = coords.x,
                    y = coords.y,
                    z = coords.z
                }
            }
        end
    end

    cb(trackedVehicles)
end)

local function getAllGarages()
    local garages = {}
    for k, v in pairs(Config.Garages) do
        garages[#garages + 1] = {
            name = k,
            label = v.label,
            type = v.type,
            takeVehicle = v.takeVehicle,
            putVehicle = v.putVehicle,
            spawnPoint = v.spawnPoint,
            showBlip = v.showBlip,
            blipName = v.blipName,
            blipNumber = v.blipNumber,
            blipColor = v.blipColor,
            vehicle = v.vehicle
        }
    end
    return garages
end

exports('getAllGarages', getAllGarages)

-- Check for undrivable vehicles when retrieving from garage
RegisterNetEvent('qb-garages:server:checkUndrivableOnSpawn', function(plate, vehicle)
    local src = source
    TriggerEvent('reg:server:CheckUndrivableVehicle', plate, vehicle)
end)

AddEventHandler('QBCore:Server:OnPlayerLoaded', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or not Player.PlayerData or not Player.PlayerData.citizenid then
        return
    end

    local trackedPlate = PersonalVehiclesByOwner[Player.PlayerData.citizenid]
    local tracked = trackedPlate and PersonalVehiclesByPlate[trackedPlate] or nil
    if tracked then
        tracked.ownerOnline = true
        tracked.lastInteractionAt = GetGameTimer()
        StartPersonalVehicleCleanup(trackedPlate)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    TransferCooldowns[src] = nil

    local player = QBCore.Functions.GetPlayer(src)
    if player and player.PlayerData and player.PlayerData.citizenid then
        local trackedPlate = PersonalVehiclesByOwner[player.PlayerData.citizenid]
        local tracked = trackedPlate and PersonalVehiclesByPlate[trackedPlate] or nil

        if tracked then
            tracked.ownerOnline = false
            StartPersonalVehicleCleanup(trackedPlate)
        end

        if Config.AutoRespawn then
            ResetVehiclesToGarageByOwner('citizenid', player.PlayerData.citizenid, trackedPlate)
        end
        return
    end

    if not Config.AutoRespawn then
        return
    end

    local license
    for _, identifier in pairs(GetPlayerIdentifiers(src)) do
        if string.sub(identifier, 1, string.len('license:')) == 'license:' then
            license = identifier
            break
        end
    end

    if license then
        ResetVehiclesToGarageByOwner('license', license)
    end
end)
