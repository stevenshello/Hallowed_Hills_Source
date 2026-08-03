local seats = {}

local function isValidKey(key)
    return type(key) == 'string' and key ~= ''
end

RegisterNetEvent('hh_sitanywhere:server:requestSeat', function(candidateKeys)
    local src = source

    if type(candidateKeys) == 'string' then
        candidateKeys = { candidateKeys }
    end

    if type(candidateKeys) ~= 'table' then
        return
    end

    for _, key in ipairs(candidateKeys) do
        if isValidKey(key) then
            local holder = seats[key]

            if not holder or holder == src then
                seats[key] = src
                TriggerClientEvent('hh_sitanywhere:client:seatApproved', src, key)
                return
            end
        end
    end

    TriggerClientEvent('hh_sitanywhere:client:seatDenied', src)
end)

RegisterNetEvent('hh_sitanywhere:server:leaveSeat', function(key)
    local src = source

    if not isValidKey(key) then
        return
    end

    if seats[key] == src then
        seats[key] = nil
    end
end)

AddEventHandler('playerDropped', function()
    local src = source

    for key, holder in pairs(seats) do
        if holder == src then
            seats[key] = nil
        end
    end
end)
