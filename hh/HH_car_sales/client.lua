local QBCore = exports[Config.CoreName]:GetCoreObject()
local dealerPed = nil
local targetAdded = false

local function Debug(msg)
    if Config.Debug then
        print(('[HH_car_sales] %s'):format(msg))
    end
end

local function Notify(msg, msgType, length)
    QBCore.Functions.Notify(msg, msgType or 'primary', length or 5000)
end

local function FormatMoney(amount)
    amount = tonumber(amount) or 0
    local formatted = tostring(math.floor(amount))
    local k
    while true do
        formatted, k = formatted:gsub('^(%-?%d+)(%d%d%d)', '%1,%2')
        if k == 0 then break end
    end
    return formatted
end

local function LoadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) or not IsModelValid(hash) then
        return false
    end

    RequestModel(hash)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() > timeout then
            return false
        end
    end

    return hash
end

local function SetFuel(vehicle, fuelAmount)
    if not vehicle or vehicle == 0 then return end

    local amount = tonumber(fuelAmount) or Config.StartingFuel or 100
    SetVehicleFuelLevel(vehicle, amount + 0.0)

    if not Config.FuelResource then return end

    local fuel = Config.FuelResource
    if GetResourceState(fuel) ~= 'started' then return end

    if fuel == 'LegacyFuel' then
        exports['LegacyFuel']:SetFuel(vehicle, amount + 0.0)
    elseif fuel == 'cdn-fuel' then
        exports['cdn-fuel']:SetFuel(vehicle, amount + 0.0)
    elseif fuel == 'ps-fuel' then
        exports['ps-fuel']:SetFuel(vehicle, amount + 0.0)
    elseif fuel == 'ox_fuel' then
        Entity(vehicle).state.fuel = amount + 0.0
    end
end

local function IsSpawnClear(spawn)
    local radius = Config.OwnedSpawnRadius or 4.0
    local closest = GetClosestVehicle(spawn.x, spawn.y, spawn.z, radius, 0, 70)
    if closest ~= 0 and DoesEntityExist(closest) then
        return false
    end
    return true
end

local function GiveVehicleKeys(plate)
    if Config.GiveKeysEvent and Config.GiveKeysEvent ~= '' then
        TriggerEvent(Config.GiveKeysEvent, plate)
    end
end

local function DecodeProps(rawProps)
    if type(rawProps) == 'table' then return rawProps end
    if type(rawProps) ~= 'string' or rawProps == '' then return {} end

    local ok, decoded = pcall(json.decode, rawProps)
    if ok and type(decoded) == 'table' then
        return decoded
    end

    return {}
end

local function ApplyOwnedVehicleData(vehicle, data)
    if not vehicle or vehicle == 0 or type(data) ~= 'table' then return end

    local props = DecodeProps(data.mods)
    props.plate = data.plate

    if next(props) ~= nil then
        QBCore.Functions.SetVehicleProperties(vehicle, props)
    end

    SetVehicleNumberPlateText(vehicle, data.plate)
    SetVehicleDirtLevel(vehicle, 0.0)

    local engine = tonumber(data.engine) or tonumber(props.engineHealth) or Config.EngineHealth or 1000
    local body = tonumber(data.body) or tonumber(props.bodyHealth) or Config.BodyHealth or 1000
    SetVehicleEngineHealth(vehicle, engine + 0.0)
    SetVehicleBodyHealth(vehicle, body + 0.0)
    SetFuel(vehicle, data.fuel or props.fuelLevel or Config.StartingFuel)
end

local function SpawnVehicleAt(model, plate, spawn, onSpawned)
    local coords = vector3(spawn.x, spawn.y, spawn.z)

    QBCore.Functions.SpawnVehicle(model, function(vehicle)
        if not vehicle or vehicle == 0 then
            Notify('Vehicle could not spawn. Make sure the model exists and check console.', 'error')
            return
        end

        SetEntityHeading(vehicle, spawn.w)
        SetVehicleOnGroundProperly(vehicle)
        SetVehicleNumberPlateText(vehicle, plate)
        SetVehicleDirtLevel(vehicle, 0.0)
        SetVehicleEngineHealth(vehicle, Config.EngineHealth + 0.0)
        SetVehicleBodyHealth(vehicle, Config.BodyHealth + 0.0)
        SetFuel(vehicle, Config.StartingFuel)

        if onSpawned then
            onSpawned(vehicle)
        end
    end, coords, true)
end

local function SpawnPurchasedVehicle(model, plate)
    local spawn = Config.PurchaseSpawn

    if not IsSpawnClear(spawn) then
        Notify('The dealership spawn spot is blocked. Move the vehicle first.', 'error')
        return
    end

    SpawnVehicleAt(model, plate, spawn, function(vehicle)
        GiveVehicleKeys(plate)

        if Config.SpawnIntoVehicle then
            TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
        end
    end)
end

local function SpawnOwnedVehicle(data)
    if type(data) ~= 'table' or not data.model or not data.plate then
        Notify('Owned vehicle data was invalid. Tell an admin.', 'error')
        return
    end

    local spawn = Config.OwnedSpawn or Config.PurchaseSpawn

    if not IsSpawnClear(spawn) then
        Notify('The vehicle spawn spot is blocked. Move the vehicle first.', 'error')
        return
    end

    SpawnVehicleAt(data.model, data.plate, spawn, function(vehicle)
        ApplyOwnedVehicleData(vehicle, data)
        GiveVehicleKeys(data.plate)

        if Config.SpawnOwnedIntoVehicle then
            TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)
        end

        Notify(('Spawned %s. Plate: %s'):format(data.label or data.model, data.plate), 'success', 5000)
    end)
end

RegisterNetEvent('hh-car-sales:client:purchaseSuccess', function(model, plate, label)
    Notify(('Purchased %s. Plate: %s'):format(label or model, plate), 'success', 6500)
    SpawnPurchasedVehicle(model, plate)
end)

RegisterNetEvent('hh-car-sales:client:notify', function(msg, msgType, length)
    Notify(msg, msgType, length)
end)

local function OpenVehicleConfirm(vehicle)
    local menu = {
        {
            header = Config.DealerName,
            txt = ('Buy %s for $%s'):format(vehicle.label, FormatMoney(vehicle.price)),
            isMenuHeader = true
        },
        {
            header = 'Confirm Purchase',
            txt = ('Pay from %s. Custom/import vehicles are blocked.'):format(Config.PaymentAccount),
            icon = 'fas fa-check',
            params = {
                event = 'hh-car-sales:client:confirmPurchase',
                args = vehicle.model
            }
        },
        {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = {
                event = 'hh-car-sales:client:openCategory',
                args = vehicle.categoryKey
            }
        }
    }

    exports[Config.MenuResource]:openMenu(menu)
end

RegisterNetEvent('hh-car-sales:client:confirmPurchase', function(model)
    TriggerServerEvent('hh-car-sales:server:buyVehicle', model)
end)

RegisterNetEvent('hh-car-sales:client:openVehicleConfirm', function(vehicle)
    OpenVehicleConfirm(vehicle)
end)

local function OpenCategory(categoryKey)
    if GetResourceState(Config.MenuResource) ~= 'started' then
        Notify('qb-menu is not started, so the vehicle menu cannot open.', 'error')
        return
    end

    local selectedCategory = nil
    for _, category in ipairs(Config.Categories) do
        if category.key == categoryKey then
            selectedCategory = category
            break
        end
    end

    if not selectedCategory then return end

    local menu = {
        {
            header = selectedCategory.label,
            txt = 'Vanilla GTA/FiveM vehicles only',
            isMenuHeader = true
        }
    }

    for _, vehicle in ipairs(selectedCategory.vehicles) do
        local row = {
            header = vehicle.label,
            txt = ('$%s | Spawn: %s'):format(FormatMoney(vehicle.price), vehicle.model),
            icon = 'fas fa-car-side',
            params = {
                event = 'hh-car-sales:client:openVehicleConfirm',
                args = {
                    model = vehicle.model,
                    label = vehicle.label,
                    price = vehicle.price,
                    categoryKey = categoryKey
                }
            }
        }
        menu[#menu + 1] = row
    end

    menu[#menu + 1] = {
        header = 'Back',
        icon = 'fas fa-arrow-left',
        params = { event = 'hh-car-sales:client:openSalesMenu' }
    }

    exports[Config.MenuResource]:openMenu(menu)
end

RegisterNetEvent('hh-car-sales:client:openCategory', function(categoryKey)
    OpenCategory(categoryKey)
end)

local function OpenSalesMenu()
    if GetResourceState(Config.MenuResource) ~= 'started' then
        Notify('qb-menu is not started, so the vehicle menu cannot open.', 'error')
        return
    end

    local menu = {
        {
            header = Config.DealerName,
            txt = 'Buy street-legal vanilla vehicles',
            isMenuHeader = true
        }
    }

    for _, category in ipairs(Config.Categories) do
        menu[#menu + 1] = {
            header = category.label,
            txt = ('%s vehicles available'):format(#category.vehicles),
            icon = 'fas fa-car',
            params = {
                event = 'hh-car-sales:client:openCategory',
                args = category.key
            }
        }
    end

    menu[#menu + 1] = {
        header = 'Back',
        icon = 'fas fa-arrow-left',
        params = { event = 'hh-car-sales:client:openMenu' }
    }

    exports[Config.MenuResource]:openMenu(menu)
end

RegisterNetEvent('hh-car-sales:client:openSalesMenu', function()
    OpenSalesMenu()
end)

local function OpenOwnedVehicleConfirm(data)
    local stateText = data.stateText or 'Owned'
    local garage = data.garage or 'Unknown garage'

    local menu = {
        {
            header = data.label or data.model,
            txt = ('Plate: %s | %s | %s'):format(data.plate, garage, stateText),
            isMenuHeader = true
        },
        {
            header = 'Spawn Vehicle',
            txt = 'Spawns from the dealership vehicle spot and gives you keys.',
            icon = 'fas fa-key',
            params = {
                event = 'hh-car-sales:client:requestOwnedSpawn',
                args = data.plate
            }
        },
        {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh-car-sales:client:openOwnedVehicles' }
        }
    }

    exports[Config.MenuResource]:openMenu(menu)
end

RegisterNetEvent('hh-car-sales:client:openOwnedVehicleConfirm', function(data)
    OpenOwnedVehicleConfirm(data)
end)

RegisterNetEvent('hh-car-sales:client:requestOwnedSpawn', function(plate)
    QBCore.Functions.TriggerCallback('hh-car-sales:server:requestOwnedSpawn', function(result)
        if not result or not result.ok then
            Notify((result and result.message) or 'Could not spawn that vehicle.', 'error')
            return
        end

        SpawnOwnedVehicle(result.vehicle)
    end, plate)
end)

local function OpenOwnedVehicles()
    if GetResourceState(Config.MenuResource) ~= 'started' then
        Notify('qb-menu is not started, so the owned vehicle menu cannot open.', 'error')
        return
    end

    if not Config.OwnedVehicleMenu then
        Notify('Owned vehicle spawning is disabled.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh-car-sales:server:getOwnedVehicles', function(vehicles)
        local menu = {
            {
                header = 'Owned Vehicles',
                txt = Config.OwnedSpawnOnlyStored and 'Stored vanilla vehicles you own' or 'Vanilla vehicles you own',
                isMenuHeader = true
            }
        }

        if type(vehicles) ~= 'table' or #vehicles == 0 then
            menu[#menu + 1] = {
                header = 'No Vehicles Available',
                txt = Config.OwnedSpawnOnlyStored and 'No stored vanilla vehicles were found.' or 'No vanilla owned vehicles were found.',
                icon = 'fas fa-circle-exclamation',
                disabled = true
            }
        else
            for _, vehicle in ipairs(vehicles) do
                menu[#menu + 1] = {
                    header = vehicle.label or vehicle.model,
                    txt = ('Plate: %s | %s | %s'):format(vehicle.plate or 'UNKNOWN', vehicle.garage or 'Unknown garage', vehicle.stateText or 'Owned'),
                    icon = 'fas fa-warehouse',
                    params = {
                        event = 'hh-car-sales:client:openOwnedVehicleConfirm',
                        args = vehicle
                    }
                }
            end
        end

        menu[#menu + 1] = {
            header = 'Back',
            icon = 'fas fa-arrow-left',
            params = { event = 'hh-car-sales:client:openMenu' }
        }

        exports[Config.MenuResource]:openMenu(menu)
    end)
end

RegisterNetEvent('hh-car-sales:client:openOwnedVehicles', function()
    OpenOwnedVehicles()
end)

local function OpenMainMenu()
    if GetResourceState(Config.MenuResource) ~= 'started' then
        Notify('qb-menu is not started, so the vehicle menu cannot open.', 'error')
        return
    end

    local menu = {
        {
            header = Config.DealerName,
            txt = 'Buy vehicles or spawn your owned vehicle',
            isMenuHeader = true
        },
        {
            header = 'Buy Vehicles',
            txt = 'Browse vanilla GTA/FiveM vehicles for sale',
            icon = 'fas fa-tags',
            params = { event = 'hh-car-sales:client:openSalesMenu' }
        }
    }

    if Config.OwnedVehicleMenu then
        menu[#menu + 1] = {
            header = 'Spawn Owned Vehicle',
            txt = Config.OwnedSpawnOnlyStored and 'Spawn one of your stored owned vehicles' or 'Spawn one of your owned vehicles',
            icon = 'fas fa-warehouse',
            params = { event = 'hh-car-sales:client:openOwnedVehicles' }
        }
    end

    menu[#menu + 1] = {
        header = 'Close',
        icon = 'fas fa-xmark',
        params = { event = 'qb-menu:client:closeMenu' }
    }

    exports[Config.MenuResource]:openMenu(menu)
end

RegisterNetEvent('hh-car-sales:client:openMenu', function()
    OpenMainMenu()
end)

local function CreateDealerPed()
    if dealerPed and DoesEntityExist(dealerPed) then return end

    local pedHash = LoadModel(Config.NPC.model)
    if not pedHash then
        print('[HH_car_sales] Failed to load dealer ped model: ' .. tostring(Config.NPC.model))
        return
    end

    local c = Config.NPC.coords
    dealerPed = CreatePed(0, pedHash, c.x, c.y, c.z - 1.0, c.w, false, false)
    SetEntityAsMissionEntity(dealerPed, true, true)
    SetBlockingOfNonTemporaryEvents(dealerPed, true)
    FreezeEntityPosition(dealerPed, true)
    SetEntityInvincible(dealerPed, true)

    if Config.NPC.scenario and Config.NPC.scenario ~= '' then
        TaskStartScenarioInPlace(dealerPed, Config.NPC.scenario, 0, true)
    end

    SetModelAsNoLongerNeeded(pedHash)
    Debug('Dealer ped created')
end

local function AddTarget()
    if targetAdded then return end
    if not dealerPed or not DoesEntityExist(dealerPed) then return end
    if GetResourceState(Config.TargetResource) ~= 'started' then return end

    local options = {
        {
            icon = 'fas fa-car',
            label = 'Open Auto Sales',
            action = function()
                OpenMainMenu()
            end
        },
        {
            icon = 'fas fa-tags',
            label = 'Buy Vehicles',
            action = function()
                OpenSalesMenu()
            end
        }
    }

    if Config.OwnedVehicleMenu then
        options[#options + 1] = {
            icon = 'fas fa-warehouse',
            label = 'Spawn Owned Vehicle',
            action = function()
                OpenOwnedVehicles()
            end
        }
    end

    exports[Config.TargetResource]:AddTargetEntity(dealerPed, {
        options = options,
        distance = 2.5
    })

    targetAdded = true
    Debug('Target added')
end

local function DrawText3D(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    local factor = string.len(text) / 370
    DrawRect(0.0, 0.0125, 0.017 + factor, 0.03, 0, 0, 0, 75)
    ClearDrawOrigin()
end

CreateThread(function()
    CreateDealerPed()
    Wait(500)
    AddTarget()
end)

CreateThread(function()
    while true do
        local sleep = 1000

        if dealerPed and DoesEntityExist(dealerPed) and not targetAdded then
            local ped = PlayerPedId()
            local pcoords = GetEntityCoords(ped)
            local c = Config.NPC.coords
            local dist = #(pcoords - vector3(c.x, c.y, c.z))

            if dist <= 8.0 then
                sleep = 0
                DrawText3D(c.x, c.y, c.z + 1.0, '[E] Auto Sales / Garage')
                if dist <= 2.5 and IsControlJustPressed(0, 38) then
                    OpenMainMenu()
                end
            end
        end

        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if dealerPed and DoesEntityExist(dealerPed) then
        DeleteEntity(dealerPed)
    end
end)
