local QBCore = exports['qb-core']:GetCoreObject()

RegisterNetEvent('tackle:server:TacklePlayer', function(playerId)
    TriggerClientEvent('tackle:client:GetTackled', playerId)
end)

QBCore.Commands.Add('id', 'Check Your ID #', {}, false, function(source)
    TriggerClientEvent('QBCore:Notify', source, 'ID: ' .. source)
end)

RegisterNetEvent('seatbelt:DoHarnessDamage', function(hp, data)
    return
end)

RegisterNetEvent('qb-carwash:server:washCar', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player then return end

    if Player.Functions.RemoveMoney('cash', Config.CarWash.defaultPrice, 'car-washed') then
        TriggerClientEvent('qb-carwash:client:washCar', src)
    elseif Player.Functions.RemoveMoney('bank', Config.CarWash.defaultPrice, 'car-washed') then
        TriggerClientEvent('qb-carwash:client:washCar', src)
    else
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.dont_have_enough_money'), 'error')
    end
end)

QBCore.Functions.CreateCallback('smallresources:server:GetCurrentPlayers', function(_, cb)
    cb(#GetPlayers())
end)

QBCore.Functions.CreateCallback('smallresources:server:VehicleHasHarness', function(_, cb, plate)
    local cleanedPlate = tostring(plate or ''):gsub('^%s*(.-)%s*$', '%1')
    if cleanedPlate == '' then
        cb(false, { requestedPlate = plate, cleanedPlate = cleanedPlate, matchedPlate = nil, rawHarness = nil, mode = 'empty_plate' })
        return
    end

    local hasHarness = false
    local matchedPlate = nil
    local rawHarness = nil
    local lookupMode = 'none'

    local ok, result = pcall(function()
        return MySQL.single.await([[
            SELECT plate, harness
            FROM player_vehicles
            WHERE TRIM(plate) = TRIM(?)
            LIMIT 1
        ]], { cleanedPlate })
    end)

    local row = (ok and result) and result or nil
    if not row then
        local ok2, result2 = pcall(function()
            return MySQL.single.await([[
                SELECT plate, harness
                FROM player_vehicles
                WHERE REPLACE(UPPER(TRIM(plate)), ' ', '') = REPLACE(UPPER(TRIM(?)), ' ', '')
                LIMIT 1
            ]], { cleanedPlate })
        end)
        if ok2 and result2 then
            row = result2
            lookupMode = 'normalized'
        end
    else
        lookupMode = 'exact'
    end

    if row then
        matchedPlate = row.plate
        rawHarness = row.harness
        local h = tostring(row.harness or ''):lower():gsub('^%s*(.-)%s*$', '%1')
        if h ~= '' and h ~= '0' and h ~= 'false' and h ~= 'no' and h ~= 'off' and h ~= 'null' then
            hasHarness = true
        end
    end

    print(('[seatbelt/harness debug] request="%s" clean="%s" matched="%s" harness="%s" has=%s mode=%s')
        :format(
            tostring(plate),
            tostring(cleanedPlate),
            tostring(matchedPlate),
            tostring(rawHarness),
            tostring(hasHarness),
            tostring(lookupMode)
        ))

    cb(hasHarness, {
        requestedPlate = plate,
        cleanedPlate = cleanedPlate,
        matchedPlate = matchedPlate,
        rawHarness = rawHarness,
        hasHarness = hasHarness,
        mode = lookupMode
    })
end)
