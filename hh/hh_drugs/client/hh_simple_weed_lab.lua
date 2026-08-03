-- Hallowed Hills weed lab station flow
-- Grow/harvest is owned by qb-weed. This resource owns the bucketed lab stations.

local QBCore = exports['qb-core']:GetCoreObject()
local USE_KEY = 38 -- E / INPUT_CONTEXT
local useCooldownUntil = 0

local Stations = {
    {
        id = 'ounce_process',
        label = 'Weed 1oz Processing',
        help = 'Press ~INPUT_CONTEXT~ to process unprocessed weed into a 1oz bag',
        coords = vector3(1039.1407, -3206.5381, -38.1663),
        radius = 2.5,
        color = {155, 80, 255}
    },
    {
        id = 'brick_press',
        label = 'Weed Brick Press',
        help = 'Press ~INPUT_CONTEXT~ to press 16 matching 1oz bags into a weed brick',
        coords = vector3(1034.6504, -3206.7688, -38.1763),
        radius = 2.5,
        color = {155, 80, 255}
    },
    {
        id = 'wax_extract',
        label = 'Wax Extraction Bucket',
        help = 'Press ~INPUT_CONTEXT~ to extract wax from 1oz or 28x 1g weed bags',
        coords = vector3(1034.3154, -3203.8149, -38.1779),
        radius = 2.5,
        color = {155, 80, 255}
    },
    {
        id = 'bagging',
        label = 'Weed Bagging Station',
        help = 'Press ~INPUT_CONTEXT~ to bag a 1oz bag or brick into 1g bags',
        coords = vector3(1037.1274, -3203.8149, -38.1716),
        radius = 2.5,
        color = {155, 80, 255}
    },
    {
        id = 'weed_roll',
        label = 'Weed Rolling Table',
        help = 'Press ~INPUT_CONTEXT~ to open the joint roller',
        coords = vector3(1031.9500, -3205.2600, -38.1779),
        radius = 2.5,
        color = {155, 80, 255}
    }
}

local function notify(msg, msgType)
    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(msg, msgType or 'primary')
    else
        TriggerEvent('QBCore:Notify', msg, msgType or 'primary')
    end
end

local function showHelp(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, -1)
end

local function isEPressed()
    return IsControlJustPressed(0, USE_KEY)
        or IsControlJustReleased(0, USE_KEY)
        or IsDisabledControlJustPressed(0, USE_KEY)
        or IsDisabledControlJustReleased(0, USE_KEY)
end

local function useStation(station)
    if not station or not station.id then return end

    if station.id == 'weed_roll' and GetResourceState('solos-jointroll') == 'started' then
        TriggerEvent('solos-joints:client:UseJointRoller')
        return
    end

    TriggerServerEvent('hh_weedlab_simple:convert', station.id)
end

CreateThread(function()
    while true do
        local waitMs = 750
        local ped = PlayerPedId()
        if ped and ped ~= 0 then
            local pcoords = GetEntityCoords(ped)
            local closest = nil

            for _, station in ipairs(Stations) do
                local dist = #(pcoords - station.coords)
                if dist <= 18.0 and (not closest or dist < closest.dist) then
                    closest = station
                    closest.dist = dist
                end
            end

            if closest then
                waitMs = 0
                local color = closest.color or {155, 80, 255}
                local r, g, b = color[1] or 155, color[2] or 80, color[3] or 255
                DrawMarker(1, closest.coords.x, closest.coords.y, closest.coords.z - 1.0,
                    0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    1.0, 1.0, 0.8, r, g, b, 175,
                    false, false, 2, false, nil, nil, false)

                if closest.dist <= closest.radius then
                    showHelp(closest.help or ('Press ~INPUT_CONTEXT~ to use ' .. closest.label))
                    if isEPressed() and GetGameTimer() >= useCooldownUntil then
                        useCooldownUntil = GetGameTimer() + 1000
                        useStation(closest)
                    end
                end
            end
        end
        Wait(waitMs)
    end
end)

RegisterCommand('hhweedstation', function(_, args)
    local wanted = tostring(args and args[1] or ''):lower()
    local ped = PlayerPedId()
    if not ped or ped == 0 then return end
    local pcoords = GetEntityCoords(ped)
    local closest = nil

    for _, station in ipairs(Stations) do
        local dist = #(pcoords - station.coords)
        if dist <= (station.radius + 2.0) and (wanted == '' or wanted == station.id) and (not closest or dist < closest.dist) then
            closest = station
            closest.dist = dist
        end
    end

    if closest then
        useStation(closest)
    else
        notify('No weed lab station nearby.', 'error')
    end
end, false)
