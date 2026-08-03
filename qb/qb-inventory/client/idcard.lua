local displayToken = 0
local currentMugshot = nil

local function genderLabel(value)
    if tonumber(value) == 0 then return 'Male' end
    if tonumber(value) == 1 then return 'Female' end
    return tostring(value or 'Not specified')
end

local function licenseList(licenses)
    if type(licenses) ~= 'table' then return 'None recorded' end
    local labels = {
        driver = 'Driver', weapon = 'Firearm', business = 'Business',
        pilot = 'Pilot', hunting = 'Hunting'
    }
    local active = {}
    for key, granted in pairs(licenses) do
        if granted == true then active[#active + 1] = labels[key] or tostring(key) end
    end
    table.sort(active)
    return #active > 0 and table.concat(active, ' • ') or 'None recorded'
end

local function captureMugshot(ped)
    -- Clean up previous mugshot if exists
    if currentMugshot then
        UnregisterPedheadshot(currentMugshot)
        currentMugshot = nil
    end
    
    local mugshot = RegisterPedheadshot(ped)
    if not mugshot or mugshot == 0 then
        return nil
    end
    
    local timeout = 3000
    local startTime = GetGameTimer()
    
    while not IsPedheadshotReady(mugshot) do
        if (GetGameTimer() - startTime) > timeout then
            UnregisterPedheadshot(mugshot)
            return nil
        end
        Wait(10)
    end
    
    if IsPedheadshotReady(mugshot) and IsPedheadshotValid(mugshot) then
        local txd = GetPedheadshotTxdString(mugshot)
        currentMugshot = mugshot
        -- Return the texture dictionary string that can be used as img src
        return txd
    else
        UnregisterPedheadshot(mugshot)
        return nil
    end
end

RegisterNetEvent('qb-inventory:client:showIdentityCard', function(data)
    data = type(data) == 'table' and data or {}
    data.gender = genderLabel(data.gender)
    data.licenses = licenseList(data.licenses)
    data.name = (('%s %s'):format(data.firstname or '', data.lastname or '')):gsub('^%s*(.-)%s*$', '%1')
    data.name = data.name ~= '' and data.name or 'Unknown Resident'
    data.documentType = data.documentType or 'IDENTIFICATION CARD'
    data.job = data.job or 'Resident'
    data.rank = data.rank or 'Civilian'

    -- Capture character mugshot
    local ped = PlayerPedId()
    local mugshotTxd = captureMugshot(ped)
    if mugshotTxd then
        data.mugshot = mugshotTxd
    end

    displayToken = displayToken + 1
    local thisToken = displayToken
    SendNUIMessage({ action = 'showIdentityCard', card = data })

    SetTimeout(8500, function()
        if thisToken == displayToken then
            SendNUIMessage({ action = 'hideIdentityCard' })
            -- Clean up mugshot
            if currentMugshot then
                UnregisterPedheadshot(currentMugshot)
                currentMugshot = nil
            end
        end
    end)
end)
