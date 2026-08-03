local QBCore = exports['qb-core']:GetCoreObject()

local Race = {
    active = nil, -- { raceId, start, finish, finishBlip, startBlip, startedAt, endsAt, finished }
}

local function notify(message, notifyType)
    TriggerEvent('QBCore:Notify', tostring(message or ''), notifyType or 'primary')
end

local function removeBlipSafe(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
end

local function vec3FromNet(payload)
    if type(payload) ~= 'table' then return nil end
    local x, y, z = tonumber(payload.x), tonumber(payload.y), tonumber(payload.z)
    if not x or not y or not z then return nil end
    return vector3(x, y, z)
end

local function inputText(title, defaultText, maxLength)
    AddTextEntry('HH_CARBOOST_RACE_INPUT', tostring(title or 'Input'))
    DisplayOnscreenKeyboard(1, 'HH_CARBOOST_RACE_INPUT', '', tostring(defaultText or ''), '', '', '', maxLength or 8)
    while UpdateOnscreenKeyboard() == 0 do
        DisableAllControlActions(0)
        Wait(0)
    end
    if GetOnscreenKeyboardResult() then
        return GetOnscreenKeyboardResult()
    end
    return nil
end

local function clearRace(reason)
    if Race.active then
        removeBlipSafe(Race.active.startBlip)
        removeBlipSafe(Race.active.finishBlip)
    end
    Race.active = nil
    if reason then
        notify(reason, 'primary')
    end
end

local function openRaceMenu(menuData)
    local cfg = Config.Racing or {}
    if cfg.enabled ~= true then
        notify('Racing is disabled.', 'error')
        return
    end

    local profile = menuData and menuData.profile or {}
    local level = tonumber(profile.level) or 1
    local unlock = tonumber(cfg.unlockLevel) or 8
    local locked = level < unlock

    local rows = {
        { header = 'Pinkslip Racing', isMenuHeader = true },
        { header = ('Level %s / %s required'):format(level, unlock), isMenuHeader = true },
        {
            header = 'Challenge Player ID',
            txt = 'Both drivers must race in owned vehicles. Loser loses ownership (pink slip).',
            disabled = locked,
            params = { event = 'hh_carboosting:client:_raceChallenge' }
        },
        { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    }

    exports['qb-menu']:openMenu(rows)
end

RegisterNetEvent('hh_carboosting:client:openRacingMenu', function(menuData)
    openRaceMenu(menuData)
end)

RegisterNetEvent('hh_carboosting:client:_raceChallenge', function()
    local target = inputText('Challenge Player ID', '', 6)
    local targetId = tonumber(target)
    if not targetId then
        notify('Invalid player id.', 'error')
        return
    end
    TriggerServerEvent('hh_carboosting:server:raceChallenge', targetId)
end)

RegisterNetEvent('hh_carboosting:client:raceInvite', function(payload)
    if type(payload) ~= 'table' then return end
    local raceId = tonumber(payload.raceId or 0) or 0
    if raceId <= 0 then return end

    local menu = {
        { header = 'Pinkslip Challenge', isMenuHeader = true },
        { header = tostring(payload.trackLabel or 'Race'), txt = ('From: %s'):format(tostring(payload.fromName or 'Unknown')), isMenuHeader = true },
        { header = 'Accept', params = { event = 'hh_carboosting:client:_raceRespond', args = { raceId = raceId, accepted = true } } },
        { header = 'Decline', params = { event = 'hh_carboosting:client:_raceRespond', args = { raceId = raceId, accepted = false } } }
    }
    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('hh_carboosting:client:_raceRespond', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:raceRespond', args.raceId, args.accepted == true)
end)

RegisterNetEvent('hh_carboosting:client:raceStarting', function(payload)
    if type(payload) ~= 'table' then return end
    local raceId = tonumber(payload.raceId or 0) or 0
    if raceId <= 0 then return end

    clearRace()

    local start = payload.start
    local finish = payload.finish
    if type(start) ~= 'table' or type(finish) ~= 'table' then return end

    local startBlip = AddBlipForCoord(tonumber(start.x) or 0.0, tonumber(start.y) or 0.0, tonumber(start.z) or 0.0)
    SetBlipSprite(startBlip, 38)
    SetBlipScale(startBlip, 0.9)
    SetBlipColour(startBlip, 3)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Race Start')
    EndTextCommandSetBlipName(startBlip)

    local finishBlip = AddBlipForCoord(tonumber(finish.x) or 0.0, tonumber(finish.y) or 0.0, tonumber(finish.z) or 0.0)
    SetBlipSprite(finishBlip, 1)
    SetBlipScale(finishBlip, 0.95)
    SetBlipColour(finishBlip, 1)
    SetBlipRoute(finishBlip, true)
    SetBlipRouteColour(finishBlip, 1)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Race Finish')
    EndTextCommandSetBlipName(finishBlip)

    local countdown = math.max(3, math.floor(tonumber(payload.countdownSeconds) or (Config.Racing and Config.Racing.countdownSeconds) or 8))
    Race.active = {
        raceId = raceId,
        start = start,
        finish = finish,
        startBlip = startBlip,
        finishBlip = finishBlip,
        endsAt = GetGameTimer() + (math.max(30, math.floor(tonumber(payload.maxRaceSeconds) or 300)) * 1000),
        finished = false
    }

    notify(('Race starting: %s'):format(tostring(payload.trackLabel or 'pinkslip')), 'error')

    CreateThread(function()
        local remaining = countdown
        while remaining > 0 and Race.active and Race.active.raceId == raceId do
            notify(('Pinkslip race begins in %d...'):format(remaining), 'primary')
            Wait(1000)
            remaining = remaining - 1
        end
        if Race.active and Race.active.raceId == raceId then
            notify('GO!', 'success')
        end
    end)
end)

RegisterNetEvent('hh_carboosting:client:raceCancelled', function(payload)
    local msg = type(payload) == 'table' and payload.message or 'Race cancelled'
    clearRace(msg)
end)

RegisterNetEvent('hh_carboosting:client:raceResult', function(payload)
    local msg = type(payload) == 'table' and payload.message or 'Race completed'
    clearRace(msg)
end)

CreateThread(function()
    while true do
        local sleep = 1250
        if Race.active and Race.active.finished ~= true then
            sleep = 250
            if GetGameTimer() > (Race.active.endsAt or 0) then
                TriggerServerEvent('hh_carboosting:server:raceForfeit', Race.active.raceId)
                Race.active.finished = true
                Wait(500)
            else
                local ped = PlayerPedId()
                local pos = GetEntityCoords(ped)
                local finish = vec3FromNet(Race.active.finish) or vector3(tonumber(Race.active.finish.x) or 0.0, tonumber(Race.active.finish.y) or 0.0, tonumber(Race.active.finish.z) or 0.0)
                local radius = tonumber(Config.Racing and Config.Racing.finishRadius) or 20.0
                if #(pos - finish) <= radius then
                    if IsPedInAnyVehicle(ped, false) then
                        local veh = GetVehiclePedIsIn(ped, false)
                        if GetPedInVehicleSeat(veh, -1) == ped then
                            TriggerServerEvent('hh_carboosting:server:raceFinish', Race.active.raceId, { x = pos.x, y = pos.y, z = pos.z })
                            Race.active.finished = true
                            Wait(1000)
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

