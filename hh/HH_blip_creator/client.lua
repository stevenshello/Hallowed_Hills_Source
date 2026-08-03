local currentBlips = {}
local spawnedBlips = {}
local previewBlip = nil
local isAdmin = false
local uiOpen = false

local function debugPrint(...)
    if Config.Debug then
        print('[HH_blip_creator]', ...)
    end
end

local function notify(message, notifyType)
    local title = Config.BrandName or 'Hallowed Hills'
    if GetResourceState('qb-core') == 'started' then
        local ok, QBCore = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and QBCore and QBCore.Functions and QBCore.Functions.Notify then
            QBCore.Functions.Notify(message, notifyType or 'primary')
            return
        end
    end

    TriggerEvent('chat:addMessage', {
        color = notifyType == 'error' and {255, 80, 80} or {180, 80, 255},
        args = { title, message }
    })
end

local function displayIdFor(blip)
    if blip.display == 'pause' then return 3 end
    if blip.display == 'mini' then return 5 end
    return 2
end

local function removeSpawnedBlip(id)
    local handle = spawnedBlips[id]
    if handle and DoesBlipExist(handle) then
        RemoveBlip(handle)
    end
    spawnedBlips[id] = nil
end

local function clearPreviewBlip()
    if previewBlip and DoesBlipExist(previewBlip) then
        RemoveBlip(previewBlip)
    end
    previewBlip = nil
end

local function shouldRenderBlip(blip)
    if not blip or not blip.coords then return false end
    if blip.visible == 'admins' and not isAdmin then return false end

    if blip.alwaysShowOnMinimap then return true end

    local minimapDistance = tonumber(blip.minimapDistance or 0) or 0
    local pauseDistance = tonumber(blip.pauseDistance or 0) or 0
    local limit = math.max(minimapDistance, pauseDistance)
    if limit <= 0 then return true end

    local ped = PlayerPedId()
    local playerCoords = GetEntityCoords(ped)
    local targetCoords = vector3(blip.coords.x + 0.0, blip.coords.y + 0.0, blip.coords.z + 0.0)
    return #(playerCoords - targetCoords) <= limit
end

local function applyBlipSettings(handle, blip)
    SetBlipSprite(handle, tonumber(blip.sprite) or Config.DefaultSprite or 1)
    SetBlipDisplay(handle, displayIdFor(blip))
    SetBlipScale(handle, tonumber(blip.size) or Config.DefaultSize or 0.85)
    SetBlipColour(handle, tonumber(blip.color) or Config.DefaultColor or 5)

    if blip.alwaysShowOnMinimap then
        SetBlipAsShortRange(handle, false)
    else
        SetBlipAsShortRange(handle, blip.shortRange ~= false)
    end

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(tostring(blip.name or 'HH Blip'))
    EndTextCommandSetBlipName(handle)
end

local function createSpawnedBlip(id, blip)
    if spawnedBlips[id] and DoesBlipExist(spawnedBlips[id]) then return end
    if not shouldRenderBlip(blip) then return end

    local handle = AddBlipForCoord(blip.coords.x + 0.0, blip.coords.y + 0.0, blip.coords.z + 0.0)
    applyBlipSettings(handle, blip)
    spawnedBlips[id] = handle
end

local function refreshMapBlips()
    for id, handle in pairs(spawnedBlips) do
        if not currentBlips[id] or not shouldRenderBlip(currentBlips[id]) then
            removeSpawnedBlip(id)
        elseif handle and DoesBlipExist(handle) then
            applyBlipSettings(handle, currentBlips[id])
        end
    end

    for id, blip in pairs(currentBlips) do
        createSpawnedBlip(id, blip)
    end
end

local function closeUI()
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    clearPreviewBlip()
end

local function registerOpenCommand(command)
    RegisterCommand(command, function()
        TriggerServerEvent('HHBlips:server:requestOpen')
    end, false)
end

for _, command in ipairs(Config.Commands or { 'blips' }) do
    registerOpenCommand(command)
end

RegisterNetEvent('HHBlips:client:syncBlips', function(blips, adminFlag)
    currentBlips = blips or {}
    isAdmin = adminFlag == true
    refreshMapBlips()
    if uiOpen then
        SendNUIMessage({ action = 'updateBlips', blips = currentBlips })
    end
end)

RegisterNetEvent('HHBlips:client:openUI', function(blips, locales, publicConfig)
    currentBlips = blips or {}
    isAdmin = true
    uiOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        blips = currentBlips,
        locales = locales or {},
        config = publicConfig or {},
        categories = (publicConfig and publicConfig.Categories) or Config.Categories or {},
        presets = (publicConfig and publicConfig.Presets) or Config.Presets or {}
    })
end)

RegisterNetEvent('HHBlips:client:uiNotice', function(message, notifyType)
    SendNUIMessage({ action = 'notice', message = message, type = notifyType or 'info' })
    notify(message, notifyType)
end)

RegisterNUICallback('close', function(_, cb)
    closeUI()
    cb({ ok = true })
end)

RegisterNUICallback('getCurrentCoords', function(_, cb)
    local coords = GetEntityCoords(PlayerPedId())
    cb({ ok = true, x = coords.x, y = coords.y, z = coords.z })
end)

RegisterNUICallback('getWaypointCoords', function(_, cb)
    local waypointBlip = GetFirstBlipInfoId(8)
    if not DoesBlipExist(waypointBlip) then
        cb({ ok = false, error = 'Set a waypoint on the map first.' })
        return
    end

    local coords = GetBlipInfoIdCoord(waypointBlip)
    cb({ ok = true, x = coords.x, y = coords.y, z = coords.z })
end)

RegisterNUICallback('previewBlip', function(data, cb)
    clearPreviewBlip()
    if not data or not data.coords then
        cb({ ok = false, error = 'Missing coordinates.' })
        return
    end

    local coords = data.coords
    previewBlip = AddBlipForCoord((coords.x or 0.0) + 0.0, (coords.y or 0.0) + 0.0, (coords.z or 0.0) + 0.0)
    applyBlipSettings(previewBlip, {
        name = data.name or 'Preview Blip',
        sprite = data.sprite or Config.DefaultSprite or 1,
        color = data.color or Config.DefaultColor or 5,
        size = data.size or Config.DefaultSize or 0.85,
        display = data.display or 'both',
        alwaysShowOnMinimap = true,
        shortRange = false
    })
    cb({ ok = true })
end)

RegisterNUICallback('clearPreview', function(_, cb)
    clearPreviewBlip()
    cb({ ok = true })
end)

RegisterNUICallback('saveBlip', function(data, cb)
    clearPreviewBlip()
    TriggerServerEvent('HHBlips:server:saveBlip', data)
    cb({ ok = true })
end)

RegisterNUICallback('deleteBlip', function(id, cb)
    TriggerServerEvent('HHBlips:server:deleteBlip', id)
    cb({ ok = true })
end)

RegisterNUICallback('teleportToBlip', function(data, cb)
    if not Config.AllowTeleport then
        cb({ ok = false, error = 'Teleport disabled.' })
        return
    end

    local blip = currentBlips[tostring(data and data.id or '')]
    if not blip or not blip.coords then
        cb({ ok = false, error = 'Blip not found.' })
        return
    end

    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    local entity = vehicle ~= 0 and vehicle or ped
    SetEntityCoords(entity, blip.coords.x + 0.0, blip.coords.y + 0.0, blip.coords.z + 0.5, false, false, false, false)
    cb({ ok = true })
end)

CreateThread(function()
    Wait(1000)
    TriggerServerEvent('HHBlips:server:requestSync')
    while true do
        Wait(Config.DistanceRefreshMs or 1500)
        refreshMapBlips()
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for id, _ in pairs(spawnedBlips) do
        removeSpawnedBlip(id)
    end
    clearPreviewBlip()
    if uiOpen then
        SetNuiFocus(false, false)
    end
end)
