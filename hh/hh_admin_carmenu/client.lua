local QBCore = exports['qb-core']:GetCoreObject()

local VehiclesByCategory = {}
local Categories = {}

local function formatMoney(amount)
    local formatted = tostring(math.floor(tonumber(amount) or 0))
    while true do
        local replaced, count = formatted:gsub('^(%-?%d+)(%d%d%d)', '%1,%2')
        formatted = replaced
        if count == 0 then break end
    end
    return '$' .. formatted
end

local function notify(kind, text)
    if lib and lib.notify then
        lib.notify({
            title = Config.MenuTitle or 'Admin Car Menu',
            description = text,
            type = kind or 'inform'
        })
        return
    end

    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(text, kind or 'primary')
    end
end

RegisterNetEvent('hh_admin_carmenu:client:notify', function(kind, text)
    notify(kind, text)
end)

local function openVehicleCategoryMenu(categoryName)
    local vehicles = VehiclesByCategory[categoryName] or {}
    local options = {}

    for _, vehicle in ipairs(vehicles) do
        options[#options + 1] = {
            title = ('%s [%s] - %s'):format(vehicle.name, vehicle.model, formatMoney(vehicle.price)),
            description = ('Brand: %s | Type: %s | Shop: %s'):format(vehicle.brand, vehicle.type, vehicle.shop),
            onSelect = function()
                local alert = lib.alertDialog({
                    header = 'Confirm Purchase',
                    content = ('Buy %s (%s) for %s?'):format(vehicle.name, vehicle.model, formatMoney(vehicle.price)),
                    centered = true,
                    cancel = true
                })

                if alert == 'confirm' then
                    TriggerServerEvent('hh_admin_carmenu:server:purchaseVehicle', vehicle.model)
                end
            end
        }
    end

    lib.registerContext({
        id = ('hh_admin_carmenu_%s'):format(categoryName),
        title = ('%s (%d)'):format(categoryName, #vehicles),
        menu = 'hh_admin_carmenu_main',
        options = options
    })

    lib.showContext(('hh_admin_carmenu_%s'):format(categoryName))
end

local function openMainMenu()
    local data = lib.callback.await('hh_admin_carmenu:server:getMenuData', false)
    if not data or data.ok ~= true then
        notify('error', (data and data.message) or 'Could not open admin car menu.')
        return
    end

    VehiclesByCategory = {}
    Categories = data.categories or {}

    for _, row in ipairs(data.vehicles or {}) do
        VehiclesByCategory[row.category] = VehiclesByCategory[row.category] or {}
        VehiclesByCategory[row.category][#VehiclesByCategory[row.category] + 1] = row
    end

    local options = {}
    for _, category in ipairs(Categories) do
        options[#options + 1] = {
            title = ('%s (%d)'):format(category.name, category.count or 0),
            description = 'Open vehicle list and prices',
            arrow = true,
            onSelect = function()
                openVehicleCategoryMenu(category.name)
            end
        }
    end

    lib.registerContext({
        id = 'hh_admin_carmenu_main',
        title = Config.MenuTitle or 'Admin Car Menu',
        options = options
    })

    lib.showContext('hh_admin_carmenu_main')
end

RegisterNetEvent('hh_admin_carmenu:client:spawnPurchasedVehicle', function(modelName, plate)
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local spawnCoords = vector4(coords.x + 2.0, coords.y + 2.0, coords.z, heading)

    QBCore.Functions.SpawnVehicle(modelName, function(veh)
        if not DoesEntityExist(veh) then
            notify('error', 'Vehicle failed to spawn.')
            TriggerServerEvent('hh_admin_carmenu:server:purchaseFailed', modelName, plate, 'spawn-failed')
            return
        end

        SetVehicleNumberPlateText(veh, plate)
        SetEntityHeading(veh, heading)
        SetVehicleOnGroundProperly(veh)
        SetVehicleEngineOn(veh, true, true, false)
        SetVehicleDirtLevel(veh, 0.0)
        TaskWarpPedIntoVehicle(ped, veh, -1)

        local props = QBCore.Functions.GetVehicleProperties(veh)
        if not props or type(props) ~= 'table' then
            notify('error', 'Vehicle properties failed. Purchase refunded.')
            DeleteVehicle(veh)
            TriggerServerEvent('hh_admin_carmenu:server:purchaseFailed', modelName, plate, 'props-failed')
            return
        end
        TriggerServerEvent('hh_admin_carmenu:server:finalizePurchase', modelName, plate, props)
    end, spawnCoords, true, true)
end)

RegisterCommand(Config.Command or 'admincarmenu', function()
    openMainMenu()
end, false)
