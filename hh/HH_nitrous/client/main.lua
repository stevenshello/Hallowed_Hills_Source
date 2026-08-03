local QBCore = exports['qb-core']:GetCoreObject()

local nitrousCache = {}
local activePlate = nil
local activeBoosting = false
local lastSyncAt = 0
local lastEmptyNotifyAt = 0
local uiVisible = false
local uiLevel = 0.0
local uiMaxLevel = tonumber(Config.MaxLevel) or 100.0
local lastVehicle = 0
local lastBoostHeld = false

local function drawNitrousUi(level, maxLevel)
    local ratio = 0.0
    if tonumber(maxLevel) and tonumber(maxLevel) > 0 then
        ratio = math.max(0.0, math.min(1.0, (tonumber(level) or 0.0) / tonumber(maxLevel)))
    end

    local x = 0.905
    local y = 0.865
    local width = 0.11
    local height = 0.018

    DrawRect(x, y, width, height, 12, 12, 18, 170)
    DrawRect(x - ((width * (1.0 - ratio)) / 2.0), y, width * ratio, height * 0.82, 57, 181, 255, 220)

    SetTextFont(4)
    SetTextScale(0.32, 0.32)
    SetTextColour(255, 255, 255, 215)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(('NITROUS %d%%'):format(math.floor((ratio * 100.0) + 0.5)))
    EndTextCommandDisplayText(x, y - 0.022)
end

local function notify(message, level)
    QBCore.Functions.Notify(message, level or 'primary')
end

local function getVehiclePlate(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return nil
    end

    return QBCore.Functions.GetPlate(vehicle)
end

local function isDriver(vehicle)
    return vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == PlayerPedId()
end

local function getCurrentVehicle()
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        return 0
    end
    return vehicle
end

local function setEntityNitrousState(vehicle, plate, data)
    if not plate or type(data) ~= 'table' then
        return
    end

    nitrousCache[plate] = data
end

local function clearBoost(vehicle)
    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        SetVehicleEnginePowerMultiplier(vehicle, 0.0)
        SetVehicleEngineTorqueMultiplier(vehicle, 0.0)
        SetVehicleCheatPowerIncrease(vehicle, 1.0)
    end

    if activeBoosting then
        StopScreenEffect('RaceTurbo')
    end

    activeBoosting = false
    lastBoostHeld = false
end

local function syncNitrousLevel(plate, level)
    local now = GetGameTimer()
    if now - lastSyncAt < 750 then
        return
    end

    lastSyncAt = now
    TriggerServerEvent('HH_nitrous:server:UpdateNitrousLevel', plate, level)
end

local function requestNitrousData(plate, vehicle)
    if not plate or plate == '' then
        return
    end

    QBCore.Functions.TriggerCallback('HH_nitrous:server:GetNitrousData', function(data)
        if type(data) == 'table' and data.installed then
            setEntityNitrousState(vehicle, plate, data)
        else
            nitrousCache[plate] = nil
        end
    end, plate)
end

local function getNitrousState(vehicle, plate)
    if plate and nitrousCache[plate] then
        return nitrousCache[plate]
    end
    return nil
end

local function updateUi(state)
    if type(state) == 'table' and state.installed then
        uiVisible = true
        uiLevel = tonumber(state.level) or 0.0
        uiMaxLevel = tonumber(state.maxLevel) or tonumber(Config.MaxLevel) or 100.0
    else
        uiVisible = false
    end
end

RegisterNetEvent('HH_nitrous:client:ApplyNitrousState', function(plate, data)
    local vehicle = getCurrentVehicle()
    if vehicle ~= 0 and isDriver(vehicle) and getVehiclePlate(vehicle) == plate then
        setEntityNitrousState(vehicle, plate, data)
    else
        nitrousCache[plate] = data
    end
end)

CreateThread(function()
    while true do
        local waitMs = 1000
        local vehicle = getCurrentVehicle()
        if vehicle ~= lastVehicle then
            if lastVehicle ~= 0 then
                updateUi(nil)
                clearBoost(lastVehicle)
            end
            lastVehicle = vehicle
        end

        if vehicle ~= 0 and isDriver(vehicle) then
            waitMs = tonumber(Config.TickMs) or 100
            local plate = getVehiclePlate(vehicle)
            local state = getNitrousState(vehicle, plate)

            if plate and plate ~= activePlate then
                activePlate = plate
                requestNitrousData(plate, vehicle)
                state = getNitrousState(vehicle, plate)
            end

            if state and state.installed then
                setEntityNitrousState(vehicle, plate, state)
                local level = tonumber(state.level) or 0.0
                updateUi(state)
                local boostHeld = IsControlPressed(0, tonumber(Config.BoostControl) or 21)
                if boostHeld then
                    if level > 0.0 then
                        if not activeBoosting then
                            StartScreenEffect('RaceTurbo', 0, false)
                            activeBoosting = true
                        end

                        SetVehicleEnginePowerMultiplier(vehicle, tonumber(Config.PowerMultiplier) or 40.0)
                        SetVehicleEngineTorqueMultiplier(vehicle, tonumber(Config.TorqueMultiplier) or 25.0)
                        SetVehicleCheatPowerIncrease(vehicle, 1.3)

                        level = math.max(0.0, level - (tonumber(Config.DrainPerTick) or 0.6))
                        state.level = level
                        setEntityNitrousState(vehicle, plate, state)
                        updateUi(state)
                        syncNitrousLevel(plate, level)
                    else
                        clearBoost(vehicle)
                        local now = GetGameTimer()
                        if now - lastEmptyNotifyAt > (tonumber(Config.NotifyCooldownMs) or 3000) then
                            lastEmptyNotifyAt = now
                            notify('Nitrous bottle is empty.', 'error')
                        end
                    end
                else
                    clearBoost(vehicle)
                end
                lastBoostHeld = boostHeld
            else
                updateUi(nil)
                clearBoost(vehicle)
            end
        else
            waitMs = 100
            if activePlate then
                local plate = activePlate
                local cached = nitrousCache[plate]
                if cached and cached.level ~= nil then
                    syncNitrousLevel(plate, cached.level)
                end
            end

            clearBoost(vehicle)
            updateUi(nil)
            activePlate = nil
        end

        Wait(waitMs)
    end
end)

CreateThread(function()
    while true do
        local vehicle = getCurrentVehicle()
        if uiVisible and vehicle ~= 0 and isDriver(vehicle) and activePlate ~= nil then
            drawNitrousUi(uiLevel, uiMaxLevel)
            Wait(0)
        else
            uiVisible = false
            Wait(250)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    if activePlate and nitrousCache[activePlate] and nitrousCache[activePlate].level ~= nil then
        TriggerServerEvent('HH_nitrous:server:UpdateNitrousLevel', activePlate, nitrousCache[activePlate].level)
    end

    clearBoost(getCurrentVehicle())
end)
