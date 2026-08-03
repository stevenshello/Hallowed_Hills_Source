local QBCore = exports[Config.Core]:GetCoreObject()

local function dbg(msg)
    if not Config.Debug then return end
    print(('[HH_harness][client] %s'):format(tostring(msg)))
end

RegisterNetEvent('hh_harness:client:debug', function(msg)
    dbg(msg)
end)

local function getCurrentVehicle()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then return nil end
    local vehicle = GetVehiclePedIsIn(ped, false)
    if not vehicle or vehicle == 0 then return nil end
    return vehicle
end

local function canHarnessVehicle(vehicle)
    if not vehicle or vehicle == 0 then return false, nil end
    local class = GetVehicleClass(vehicle)
    if Config.BlockedVehicleClasses[class] then return false, class end
    return true, class
end

local function getCurrentPlate()
    local vehicle = getCurrentVehicle()
    if not vehicle then return nil end
    local ok = canHarnessVehicle(vehicle)
    if not ok then return false end
    return QBCore.Functions.GetPlate(vehicle)
end

RegisterNetEvent('hh_harness:client:attachHarness', function(ItemData)
    local vehicle = getCurrentVehicle()
    if not vehicle then
        return QBCore.Functions.Notify(Lang:t('error.not_in_vehicle'), 'error', 5000)
    end

    local ok = canHarnessVehicle(vehicle)
    if not ok then
        return QBCore.Functions.Notify(Lang:t('error.wrong_class'), 'error', 5000)
    end

    local plate = QBCore.Functions.GetPlate(vehicle)
    TriggerServerEvent('hh_harness:server:attachHarness', plate, ItemData)
end)

RegisterNetEvent('hh_harness:client:installHarness', function(plate, action, context)
    local vehiclePlate = getCurrentPlate()
    if vehiclePlate == nil then
        return QBCore.Functions.Notify(Lang:t('error.not_in_vehicle'), 'error', 5000)
    elseif vehiclePlate == false then
        return QBCore.Functions.Notify(Lang:t('error.wrong_class'), 'error', 5000)
    end

    plate = plate or vehiclePlate
    action = action or 'install'
    context = context or {}

    local progressName = action == 'uninstall' and 'hh_harness_uninstall' or 'hh_harness_install'
    local label = action == 'uninstall' and Lang:t('progress.uninstalling') or Lang:t('progress.installing')
    local duration = action == 'uninstall' and Config.UninstallTime or Config.InstallTime

    QBCore.Functions.Progressbar(progressName, label, duration, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        TriggerServerEvent('hh_harness:server:installHarness', plate, action, context)
    end, function()
        QBCore.Functions.Notify(Lang:t('error.canceled_installation'), 'error', 5000)
    end)
end)

RegisterNetEvent('hh_harness:client:mechanicHarness', function(action)
    local vehicle = getCurrentVehicle()
    if not vehicle then
        return QBCore.Functions.Notify(Lang:t('error.not_in_vehicle'), 'error', 5000)
    end

    local ok = canHarnessVehicle(vehicle)
    if not ok then
        return QBCore.Functions.Notify(Lang:t('error.wrong_class'), 'error', 5000)
    end

    local plate = QBCore.Functions.GetPlate(vehicle)
    TriggerEvent('hh_harness:client:installHarness', plate, action or 'install', { installSource = 'mechanic' })
end)

CreateThread(function()
    if not Config.MechanicInstall or not Config.MechanicInstall.Enabled then return end

    RegisterCommand(Config.MechanicInstall.InstallCommand or 'installharness', function()
        TriggerEvent('hh_harness:client:mechanicHarness', 'install')
    end, false)

    RegisterCommand(Config.MechanicInstall.UninstallCommand or 'uninstallharness', function()
        TriggerEvent('hh_harness:client:mechanicHarness', 'uninstall')
    end, false)
end)
