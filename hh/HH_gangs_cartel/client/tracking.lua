local trackers = {}

local function ensureTrackerBlip(tracker)
    if type(tracker) ~= 'table' then
        return
    end

    local playerIndex = GetPlayerFromServerId(tonumber(tracker.targetServerId) or -1)
    if not playerIndex or playerIndex < 0 then
        return
    end

    local ped = GetPlayerPed(playerIndex)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return
    end

    if tracker.blip and DoesBlipExist(tracker.blip) then
        if GetBlipFromEntity(ped) ~= tracker.blip then
            RemoveBlip(tracker.blip)
            tracker.blip = nil
        end
    end

    if tracker.blip and DoesBlipExist(tracker.blip) then
        return
    end

    local blip = AddBlipForEntity(ped)
    SetBlipSprite(blip, 161)
    SetBlipColour(blip, 1)
    SetBlipScale(blip, 0.95)
    SetBlipAsShortRange(blip, false)
    ShowHeadingIndicatorOnBlip(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(('Territory Evader: %s'):format(tostring(tracker.targetName or 'Unknown')))
    EndTextCommandSetBlipName(blip)
    tracker.blip = blip
end

CreateThread(function()
    while true do
        local now = GetGameTimer()
        local sleep = 1000

        for trackerId, tracker in pairs(trackers) do
            if now >= (tonumber(tracker.expiresAt) or 0) then
                if tracker.blip and DoesBlipExist(tracker.blip) then
                    RemoveBlip(tracker.blip)
                end
                trackers[trackerId] = nil
            else
                ensureTrackerBlip(tracker)
            end
        end

        if next(trackers) == nil then
            sleep = 2000
        end

        Wait(sleep)
    end
end)

RegisterNetEvent('hh_gangs_cartel:client:startTerritoryTracker', function(trackerId, targetServerId, targetName, ownerName, durationSeconds)
    local id = tostring(trackerId or '')
    if id == '' then
        id = ('tracker:%s'):format(tostring(targetServerId or 'unknown'))
    end

    local durationMs = math.max(1000, math.floor((tonumber(durationSeconds) or 900) * 1000))
    trackers[id] = {
        targetServerId = tonumber(targetServerId) or -1,
        targetName = tostring(targetName or 'Unknown'),
        ownerName = tostring(ownerName or 'Unknown Gang'),
        expiresAt = GetGameTimer() + durationMs,
        blip = trackers[id] and trackers[id].blip or nil
    }

    TriggerEvent('QBCore:Notify', ('%s refused territory fees. Tracker active for 15 minutes.'):format(tostring(targetName or 'Unknown')), 'error')
end)

RegisterNetEvent('hh_gangs_cartel:client:stopTerritoryTracker', function(trackerId)
    local id = tostring(trackerId or '')
    local tracker = trackers[id]
    if not tracker then
        return
    end

    if tracker.blip and DoesBlipExist(tracker.blip) then
        RemoveBlip(tracker.blip)
    end
    trackers[id] = nil
end)
