local QBCore = exports['qb-core']:GetCoreObject()
local uiOpen = false
local pumpHashes = {}
local createdChargers = {}
local currentStationId = nil
local currentVehicle = 0
local vehicleFuelTypes = {}
local lastVehicle = 0
local lowFuelWarned = {}
local activeDelivery = nil
local deliveryTruck = 0
local deliveryTrailer = 0
local targetAdded = false
local loadModel

local function notify(text, ntype)
    QBCore.Functions.Notify(text, ntype or 'primary')
end

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

local function round(value, decimals)
    local mult = 10 ^ (decimals or 0)
    return math.floor(value * mult + 0.5) / mult
end

local function vehicleName(vehicle)
    return string.lower(GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)))
end

local function isIgnoredVehicle(vehicle)
    return Config.IgnoreVehicleModels[vehicleName(vehicle)] == true
end

local function isElectricVehicle(vehicle)
    return Config.Electric.enabled and Config.Electric.vehicleModels[vehicleName(vehicle)] == true
end

local function isDieselVehicle(vehicle)
    return Config.DieselVehicles[vehicleName(vehicle)] == true
end

local function tankSize(vehicle)
    return Config.TankSize.perVehicle[vehicleName(vehicle)] or Config.TankSize.perClass[GetVehicleClass(vehicle)] or 60
end

local function setFuel(vehicle, fuel)
    if vehicle == 0 or not DoesEntityExist(vehicle) then return end
    fuel = clamp(tonumber(fuel) or 0.0, 0.0, 100.0)
    SetVehicleFuelLevel(vehicle, fuel + 0.0)
    Entity(vehicle).state:set('fuel', fuel, true)
end

local function getFuel(vehicle)
    if vehicle == 0 or not DoesEntityExist(vehicle) then return 0.0 end
    local stateFuel = Entity(vehicle).state.fuel
    if stateFuel == nil then
        stateFuel = math.random(math.floor(Config.DefaultVehicleFuel.min), math.floor(Config.DefaultVehicleFuel.max)) + 0.0
        setFuel(vehicle, stateFuel)
    end
    return tonumber(stateFuel) or GetVehicleFuelLevel(vehicle) or 0.0
end

exports('GetFuel', getFuel)
exports('SetFuel', setFuel)
RegisterNetEvent('HH_fuel:client:setFuel', function(vehicle, amount) setFuel(vehicle, amount) end)

local function closestStation(coords)
    local closest, closestDistance
    for _, station in ipairs(Config.Stations) do
        local distance = #(coords - station.coords)
        if not closestDistance or distance < closestDistance then
            closest, closestDistance = station, distance
        end
    end
    if closest and closestDistance <= closest.radius + 8.0 then return closest, closestDistance end
    return nil, closestDistance
end

local function closestUsableVehicle(coords, maximumDistance)
    local result, resultDistance = 0, maximumDistance or 6.5
    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if DoesEntityExist(vehicle) and not isIgnoredVehicle(vehicle) and not Config.NoFuelVehicles[vehicleName(vehicle)] then
            local distance = #(GetEntityCoords(vehicle) - coords)
            if distance <= resultDistance then result, resultDistance = vehicle, distance end
        end
    end
    return result, resultDistance
end

local function closeUi()
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

local function openFuelMenu(entity, electric)
    if uiOpen or activeDelivery and activeDelivery.completing then return end
    local pumpCoords = entity and DoesEntityExist(entity) and GetEntityCoords(entity) or GetEntityCoords(PlayerPedId())
    local station = closestStation(pumpCoords)
    if not station then return notify('This pump is not linked to a fuel station.', 'error') end
    local vehicle = closestUsableVehicle(pumpCoords, 7.0)
    if vehicle == 0 then return notify('No vehicle close enough to the pump.', 'error') end
    if IsPedInAnyVehicle(PlayerPedId(), false) then return notify('Exit your vehicle to use the pump.', 'error') end
    if GetIsVehicleEngineRunning(vehicle) then return notify('Turn the engine off before refueling.', 'error') end
    local electricVehicle = isElectricVehicle(vehicle)
    if electric and not electricVehicle then return notify('Only electric vehicles can use this charger.', 'error') end
    if not electric and electricVehicle then return notify('This electric vehicle must use a charger.', 'error') end
    local fuel = getFuel(vehicle)
    local capacity = tankSize(vehicle)
    local displayLitres = round((fuel / 100) * capacity, 1)
    local netId = VehToNet(vehicle)
    currentVehicle = vehicle
    currentStationId = station.id
    QBCore.Functions.TriggerCallback('HH_fuel:server:getFuelMenu', function(data)
        if not data then return notify('Unable to open this fuel pump.', 'error') end
        data.recommendedFuel = electricVehicle and 'electric' or (isDieselVehicle(vehicle) and 'diesel' or 'regular')
        data.vehicleLitres = displayLitres
        data.vehicleName = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)))
        if data.vehicleName == 'NULL' then data.vehicleName = GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)) end
        uiOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'openFuel', data = data })
    end, {
        stationId = station.id, currentFuel = displayLitres, tankSize = capacity, isElectric = electricVehicle,
        plate = GetVehicleNumberPlateText(vehicle), vehicleNetId = netId
    })
end

local function openStationMenu(stationId)
    if uiOpen then return end
    QBCore.Functions.TriggerCallback('HH_fuel:server:getStationMenu', function(data)
        if not data then return notify('Unable to access station management here.', 'error') end
        currentStationId = stationId
        uiOpen = true
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'openStation', data = data })
    end, stationId)
end

RegisterNetEvent('HH_fuel:client:refreshStationMenu', function(stationId)
    if uiOpen and currentStationId == stationId then
        QBCore.Functions.TriggerCallback('HH_fuel:server:getStationMenu', function(data)
            if data then SendNUIMessage({ action = 'refreshStation', data = data }) end
        end, stationId)
    end
end)

RegisterNUICallback('close', function(_, cb)
    closeUi()
    cb('ok')
end)

RegisterNUICallback('purchaseFuel', function(data, cb)
    closeUi()
    TriggerServerEvent('HH_fuel:server:purchaseFuel', data)
    cb('ok')
end)

RegisterNUICallback('buyJerryCan', function(data, cb)
    TriggerServerEvent('HH_fuel:server:buyJerryCan', { stationId = currentStationId, account = data.account })
    cb('ok')
end)

RegisterNUICallback('purchaseStation', function(_, cb)
    TriggerServerEvent('HH_fuel:server:purchaseStation', currentStationId)
    cb('ok')
end)

RegisterNUICallback('setPrices', function(data, cb)
    TriggerServerEvent('HH_fuel:server:setPrices', { stationId = currentStationId, prices = data.prices })
    cb('ok')
end)

RegisterNUICallback('withdraw', function(data, cb)
    TriggerServerEvent('HH_fuel:server:withdrawBalance', { stationId = currentStationId, amount = data.amount })
    cb('ok')
end)

RegisterNUICallback('startDelivery', function(data, cb)
    TriggerServerEvent('HH_fuel:server:startDelivery', { stationId = currentStationId, fuelType = data.fuelType, litres = data.litres, payment = data.payment })
    closeUi()
    cb('ok')
end)

RegisterNUICallback('purchaseUtility', function(data, cb)
    TriggerServerEvent('HH_fuel:server:purchaseElectricUtility', { stationId = currentStationId, litres = data.litres, payment = data.payment })
    cb('ok')
end)

local function startNozzleVisual(fuelType)
    local ped = PlayerPedId()
    local modelName = fuelType == 'electric' and 'prop_eletricpistol' or 'prop_cs_fuel_nozle'
    local model = loadModel(modelName)
    if not model then return 0 end
    local nozzle = CreateObject(model, 0.0, 0.0, 0.0, true, true, false)
    AttachEntityToEntity(nozzle, ped, GetPedBoneIndex(ped, 57005), 0.13, 0.02, -0.02, -95.0, 25.0, 15.0, true, true, false, true, 1, true)
    RequestAnimDict('timetable@gardener@filling_can')
    while not HasAnimDictLoaded('timetable@gardener@filling_can') do Wait(10) end
    TaskPlayAnim(ped, 'timetable@gardener@filling_can', 'gar_ig_5_filling_can', 2.0, 2.0, -1, 49, 0.0, false, false, false)
    SetModelAsNoLongerNeeded(model)
    return nozzle
end

local function stopNozzleVisual(nozzle)
    ClearPedSecondaryTask(PlayerPedId())
    if nozzle ~= 0 and DoesEntityExist(nozzle) then DeleteEntity(nozzle) end
end

RegisterNetEvent('HH_fuel:client:startRefuel', function(data)
    local vehicle = data.vehicleNetId and NetToVeh(data.vehicleNetId) or currentVehicle
    if vehicle == 0 or not DoesEntityExist(vehicle) then return notify('Vehicle no longer found. Fuel purchase could not be applied.', 'error') end
    local startLitres = (getFuel(vehicle) / 100) * tankSize(vehicle)
    local nozzle = startNozzleVisual(data.fuelType)
    QBCore.Functions.Progressbar('hh_fuel_pump', data.fuelType == 'electric' and 'Charging vehicle...' or 'Refueling vehicle...', data.duration, false, false, {
        disableMovement = true, disableCarMovement = true, disableMouse = false, disableCombat = true
    }, {}, {}, {}, function()
        stopNozzleVisual(nozzle)
        local newLitres = math.min(tankSize(vehicle), startLitres + data.litres)
        local newPercent = (newLitres / tankSize(vehicle)) * 100
        setFuel(vehicle, newPercent)
        local plate = GetVehicleNumberPlateText(vehicle)
        vehicleFuelTypes[plate] = data.fuelType
        if Config.LowFuel and newPercent >= (Config.LowFuel.resetAt or 20.0) then
            lowFuelWarned[plate:gsub('%s+', '')] = nil
        end
        notify(('%s received %0.1f L of %s.'):format(data.stationLabel, data.litres, Config.FuelTypes[data.fuelType].label), 'success')
    end, function()
        stopNozzleVisual(nozzle)
        notify('Fueling cancelled. The paid fuel was not applied.', 'error')
    end)
end)

loadModel = function(model)
    local hash = type(model) == 'number' and model or joaat(model)
    RequestModel(hash)
    local attempts = 0
    while not HasModelLoaded(hash) and attempts < 200 do Wait(10); attempts = attempts + 1 end
    return HasModelLoaded(hash) and hash or nil
end

local function clearDeliveryVehicles()
    if deliveryTrailer ~= 0 and DoesEntityExist(deliveryTrailer) then DeleteEntity(deliveryTrailer) end
    if deliveryTruck ~= 0 and DoesEntityExist(deliveryTruck) then DeleteEntity(deliveryTruck) end
    deliveryTrailer, deliveryTruck = 0, 0
end

local function routeTo(coords)
    SetNewWaypoint(coords.x + 0.0, coords.y + 0.0)
end

RegisterNetEvent('HH_fuel:client:startDelivery', function(data)
    activeDelivery = data
    activeDelivery.status = 'ordered'
    clearDeliveryVehicles()
    local truckHash = loadModel(Config.Delivery.vehicleModel)
    local trailerHash = loadModel(Config.Delivery.trailerModel)
    if not truckHash or not trailerHash then return notify('Delivery vehicle model failed to load.', 'error') end
    deliveryTruck = CreateVehicle(truckHash, Config.Delivery.spawn.x, Config.Delivery.spawn.y, Config.Delivery.spawn.z, Config.Delivery.spawn.w, true, false)
    deliveryTrailer = CreateVehicle(trailerHash, Config.Delivery.trailerSpawn.x, Config.Delivery.trailerSpawn.y, Config.Delivery.trailerSpawn.z, Config.Delivery.trailerSpawn.w, true, false)
    SetEntityAsMissionEntity(deliveryTruck, true, true)
    SetEntityAsMissionEntity(deliveryTrailer, true, true)
    setFuel(deliveryTruck, 100.0)
    SetVehicleOnGroundProperly(deliveryTruck)
    SetVehicleOnGroundProperly(deliveryTrailer)
    routeTo(Config.Delivery.pickup)
    notify('Your tanker is staged at the fuel terminal. Pick it up and load your order.', 'primary')
    SetModelAsNoLongerNeeded(truckHash)
    SetModelAsNoLongerNeeded(trailerHash)
end)

RegisterNetEvent('HH_fuel:client:deliveryLoaded', function(data)
    activeDelivery = data
    activeDelivery.status = 'loaded'
    local destination
    for _, station in ipairs(Config.Stations) do if station.id == data.stationId then destination = station.coords break end end
    if destination then routeTo(destination) end
end)

RegisterNetEvent('HH_fuel:client:deliveryComplete', function()
    activeDelivery = nil
    clearDeliveryVehicles()
    SetWaypointOff()
end)

CreateThread(function()
    while true do
        local sleep = 1200
        if activeDelivery then
            local pedCoords = GetEntityCoords(PlayerPedId())
            if activeDelivery.status == 'ordered' and #(pedCoords - Config.Delivery.pickup) <= 12.0 then
                sleep = 0
                DrawText3D(Config.Delivery.pickup.x, Config.Delivery.pickup.y, Config.Delivery.pickup.z + 1.0, '[E] Load tanker with fuel order')
                if IsControlJustReleased(0, 38) then
                    TriggerServerEvent('HH_fuel:server:loadDelivery', activeDelivery.id, VehToNet(deliveryTruck), VehToNet(deliveryTrailer))
                end
            elseif activeDelivery.status == 'loaded' then
                for _, station in ipairs(Config.Stations) do
                    if station.id == activeDelivery.stationId and #(pedCoords - station.coords) <= station.radius + 3.0 then
                        sleep = 0
                        DrawText3D(station.coords.x, station.coords.y, station.coords.z + 1.0, '[E] Unload station fuel tanks')
                        if IsControlJustReleased(0, 38) then
                            activeDelivery.completing = true
                            TriggerServerEvent('HH_fuel:server:completeDelivery', activeDelivery.id)
                        end
                        break
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

function DrawText3D(x, y, z, text)
    local visible, sx, sy = World3dToScreen2d(x, y, z)
    if not visible then return end
    SetTextScale(0.34, 0.34)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(230, 217, 255, 220)
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(sx, sy)
    local width = (#text / 370) + 0.015
    DrawRect(sx, sy + 0.0125, width, 0.032, 12, 8, 18, 180)
end

local function getClosestPump(coords)
    local closest, distance, electric = 0, 9999.0, false
    for _, model in ipairs(Config.PumpModels) do
        local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 3.3, joaat(model), false, false, false)
        if object ~= 0 then
            local dist = #(coords - GetEntityCoords(object))
            if dist < distance then closest, distance, electric = object, dist, false end
        end
    end
    if Config.Electric.enabled then
        local object = GetClosestObjectOfType(coords.x, coords.y, coords.z, 3.3, joaat(Config.Electric.chargerProp), false, false, false)
        if object ~= 0 then
            local dist = #(coords - GetEntityCoords(object))
            if dist < distance then closest, distance, electric = object, dist, true end
        end
    end
    return closest, distance, electric
end

CreateThread(function()
    while true do
        local sleep = 900
        if not uiOpen then
            local coords = GetEntityCoords(PlayerPedId())
            local pump, distance, electric = getClosestPump(coords)
            local station = pump ~= 0 and closestStation(GetEntityCoords(pump)) or nil
            if pump ~= 0 and distance <= Config.InteractDistance and station then
                sleep = 0
                DrawText3D(coords.x, coords.y, coords.z + 0.95, electric and '[E] Charge vehicle   [G] Station management' or '[E] Refuel vehicle   [G] Station management')
                if IsControlJustReleased(0, 38) then openFuelMenu(pump, electric) end
                if IsControlJustReleased(0, 47) then openStationMenu(station.id) end
            end
        end
        Wait(sleep)
    end
end)

local function createTargets()
    if not Config.UseTarget or GetResourceState('qb-target') ~= 'started' or targetAdded then return end
    targetAdded = true
    exports['qb-target']:AddTargetModel(Config.PumpModels, {
        options = {
            { icon = 'fas fa-gas-pump', label = 'Refuel vehicle', action = function(entity) openFuelMenu(entity, false) end },
            { icon = 'fas fa-briefcase', label = 'Manage gas station', action = function(entity)
                local station = closestStation(GetEntityCoords(entity)); if station then openStationMenu(station.id) end
            end },
        }, distance = 2.2
    })
    if Config.Electric.enabled then
        exports['qb-target']:AddTargetModel({ Config.Electric.chargerProp }, {
            options = {
                { icon = 'fas fa-bolt', label = 'Charge vehicle', action = function(entity) openFuelMenu(entity, true) end },
                { icon = 'fas fa-briefcase', label = 'Manage gas station', action = function(entity)
                    local station = closestStation(GetEntityCoords(entity)); if station then openStationMenu(station.id) end
                end },
            }, distance = 2.2
        })
    end
end

local function createBlips()
    if not Config.Blips.enabled then return end
    for _, station in ipairs(Config.Stations) do
        local blip = AddBlipForCoord(station.coords.x, station.coords.y, station.coords.z)
        SetBlipSprite(blip, Config.Blips.sprite)
        SetBlipScale(blip, Config.Blips.scale)
        SetBlipColour(blip, Config.Blips.colour)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString('Fuel Station')
        EndTextCommandSetBlipName(blip)
    end
    if Config.Delivery.enabled and Config.Blips.showDeliveryDepot then
        local blip = AddBlipForCoord(Config.Delivery.pickup.x, Config.Delivery.pickup.y, Config.Delivery.pickup.z)
        SetBlipSprite(blip, Config.Blips.deliverySprite)
        SetBlipScale(blip, 0.65)
        SetBlipColour(blip, Config.Blips.deliveryColour)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString('Fuel Delivery Terminal')
        EndTextCommandSetBlipName(blip)
    end
end

local function spawnChargers()
    if not Config.Electric.enabled then return end
    local model = loadModel(Config.Electric.chargerProp)
    if not model then return end
    for _, pos in ipairs(Config.Electric.chargers) do
        local object = CreateObject(model, pos.x, pos.y, pos.z, false, false, false)
        SetEntityHeading(object, pos.w)
        FreezeEntityPosition(object, true)
        SetEntityAsMissionEntity(object, true, true)
        createdChargers[#createdChargers + 1] = object
    end
    SetModelAsNoLongerNeeded(model)
end

local function resumeDeliveryIfNeeded()
    QBCore.Functions.TriggerCallback('HH_fuel:server:getActiveDelivery', function(delivery)
        if delivery and not activeDelivery then
            TriggerEvent('HH_fuel:client:startDelivery', delivery)
            notify('Your active fuel delivery has been restored. Collect the tanker at the terminal.', 'primary')
        end
    end)
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1500)
    resumeDeliveryIfNeeded()
end)

CreateThread(function()
    Wait(1000)
    if Config.DisableNativeFuelConsumption then
        SetFuelConsumptionState(false)
        SetFuelConsumptionRateMultiplier(0.0)
    end
    createBlips()
    spawnChargers()
    createTargets()
    resumeDeliveryIfNeeded()
end)

CreateThread(function()
    while true do
        Wait(Config.FuelConsumptionTickMs or 1000)
        if Config.DisableNativeFuelConsumption then
            -- Some fuel resources enable native GTA fuel burn. HH manages burn itself, so keep it off.
            SetFuelConsumptionState(false)
            SetFuelConsumptionRateMultiplier(0.0)
        end
        local ped = PlayerPedId()
        local vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == ped and not Config.NoFuelVehicles[vehicleName(vehicle)] and not isIgnoredVehicle(vehicle) then
            local plate = GetVehicleNumberPlateText(vehicle)
            if vehicle ~= lastVehicle then
                lastVehicle = vehicle
                getFuel(vehicle)
                QBCore.Functions.TriggerCallback('HH_fuel:server:getVehicleFuelType', function(fuelType)
                    vehicleFuelTypes[plate] = fuelType or (isElectricVehicle(vehicle) and 'electric' or (isDieselVehicle(vehicle) and 'diesel' or 'regular'))
                end, plate)
            end
            if GetIsVehicleEngineRunning(vehicle) then
                local rpm = round(GetVehicleCurrentRpm(vehicle), 1)
                local use = (Config.FuelUsage[rpm] or 0.03) * (Config.ConsumptionClassMultiplier[GetVehicleClass(vehicle)] or 1.0)
                local fuelType = vehicleFuelTypes[plate] or 'regular'
                use = use * (Config.FuelEfficiency[fuelType] or 1.0)
                use = use * (Config.VehicleFuelBurnMultiplier or 1.0)
                local percentageUse = (use / math.max(tankSize(vehicle), 1)) * 100
                local remaining = getFuel(vehicle) - percentageUse
                setFuel(vehicle, remaining)
                if Config.LowFuel and Config.LowFuel.enabled then
                    local warningKey = plate:gsub('%s+', '')
                    local threshold = Config.LowFuel.threshold or 15.0
                    local resetAt = Config.LowFuel.resetAt or (threshold + 5.0)
                    if remaining <= threshold and not lowFuelWarned[warningKey] then
                        lowFuelWarned[warningKey] = true
                        notify(Config.LowFuel.message or 'Fuel is low. Stop for fuel soon.', 'error')
                    elseif remaining >= resetAt then
                        lowFuelWarned[warningKey] = nil
                    end
                end
                if remaining <= 0.0 then SetVehicleEngineOn(vehicle, false, true, true) end
                if Config.EnableWrongFuelDamage then
                    local incompatible = (isElectricVehicle(vehicle) and fuelType ~= 'electric') or (isDieselVehicle(vehicle) and fuelType ~= 'diesel') or (not isDieselVehicle(vehicle) and not isElectricVehicle(vehicle) and fuelType == 'diesel')
                    if incompatible then
                        SetVehicleEngineHealth(vehicle, math.min(GetVehicleEngineHealth(vehicle), Config.WrongFuelEngineHealth))
                        SetVehicleEngineOn(vehicle, false, true, true)
                    end
                end
            end
        else
            lastVehicle = 0
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    closeUi()
    clearDeliveryVehicles()
    for _, object in ipairs(createdChargers) do if DoesEntityExist(object) then DeleteEntity(object) end end
end)
