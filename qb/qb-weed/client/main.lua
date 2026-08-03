local QBCore = exports['qb-core']:GetCoreObject()

local housePlants = {}
local worldPlants = {}
local spawnedHousePlants = {}
local spawnedWorldPlants = {}
-- HH v30: spawn locks stop overlapping refresh callbacks from creating duplicate props
-- for the same saved plant while its model is still loading.
local pendingPlantSpawns = {
    [spawnedHousePlants] = {},
    [spawnedWorldPlants] = {},
}
local spawnedListGeneration = {
    [spawnedHousePlants] = 0,
    [spawnedWorldPlants] = 0,
}
local currentHouse = nil
local closestPlant = nil
local plantingBusy = false
local dealerPed = nil
local dealerBlip = nil

local OUTSIDE_BUILDING = QBWeed.OutsideBuilding or '__outside__'
local WORLD_REFRESH_MS = ((QBWeed.WorldRefreshRate or 20) * 1000)
local WORLD_LOAD_DISTANCE = QBWeed.WorldPlantLoadDistance or 120.0
local INTERACT_DISTANCE = QBWeed.WorldPlantInteractDistance or 2.5
local MIN_PLANT_SPACING = QBWeed.MinPlantSpacing or 1.5
local PLANT_Z_OFFSET = QBWeed.PlantZOffset or 0.0

local function notify(message, msgType, length)
    QBCore.Functions.Notify(message, msgType or 'primary', length or 3500)
end

local function debugPrint(message)
    if QBWeed.Debug then
        print(('[qb-weed][client] %s'):format(message))
    end
end

local function drawText3Ds(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    BeginTextCommandDisplayText('STRING')
    SetTextCentre(true)
    AddTextComponentSubstringPlayerName(text)
    SetDrawOrigin(x, y, z, 0)
    EndTextCommandDisplayText(0.0, 0.0)
    local factor = (string.len(text)) / 370
    DrawRect(0.0, 0.0 + 0.0125, 0.017 + factor, 0.03, 62, 0, 95, 100)
    ClearDrawOrigin()
end

local function getDealerConfig()
    return QBWeed.SeedDealer or {}
end

local function getDealerCoords()
    local dealer = getDealerConfig()
    return dealer.Coords
end

local function isNearDealer()
    local dealer = getDealerConfig()
    local coords = getDealerCoords()
    if not dealer.Enabled or not coords then return false end
    local ped = PlayerPedId()
    local plyCoords = GetEntityCoords(ped)
    return #(plyCoords - vector3(coords.x, coords.y, coords.z)) <= (dealer.InteractionDistance or 2.0)
end

local function openSeedDealerMenu()
    local dealer = getDealerConfig()
    if not dealer.Enabled then return end

    if GetResourceState('qb-menu') == 'started' then
        local menu = {
            { header = 'HH Grow Supply', txt = 'Seeds, fertilizer, and empty bags | Pay with cash or bank', isMenuHeader = true }
        }

        for _, item in ipairs(dealer.Items or {}) do
            menu[#menu + 1] = {
                header = ('%s - $%s each'):format(item.label or item.name, item.price or 0),
                txt = 'Choose quantity',
                params = {
                    event = 'qb-weed:client:dealerQuantity',
                    args = { item = item.name, label = item.label or item.name, price = item.price or 0 }
                }
            }
        end

        menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
        exports['qb-menu']:openMenu(menu)
        return
    end

    notify('qb-menu is not started. Use /weedbuy item amount payment near the dealer. Example: /weedbuy weed_ogkush_seed 1 bank', 'primary', 7500)
end

local function openDealerPaymentMenu(data, amount)
    if not data or not data.item then return end

    local dealer = getDealerConfig()
    local itemAmount = math.floor(tonumber(amount) or 1)
    if itemAmount < 1 then itemAmount = 1 end

    local unitPrice = tonumber(data.price) or 0
    local totalPrice = unitPrice * itemAmount
    local label = data.label or data.item
    local methods = dealer.PaymentMethods or {
        { account = 'cash', label = 'Cash' },
        { account = 'bank', label = 'Bank Account' },
    }

    if GetResourceState('qb-menu') ~= 'started' then
        TriggerServerEvent('qb-weed:server:buyDealerItem', data.item, itemAmount, dealer.DefaultPaymentMethod or 'cash')
        return
    end

    local payMenu = {
        {
            header = ('Buy %sx %s'):format(itemAmount, label),
            txt = ('$%s total | Choose payment method'):format(totalPrice),
            isMenuHeader = true
        }
    }

    for _, payment in ipairs(methods) do
        local account = tostring(payment.account or ''):lower()
        if account == 'cash' or account == 'bank' then
            payMenu[#payMenu + 1] = {
                header = ('Pay $%s with %s'):format(totalPrice, payment.label or account),
                txt = account == 'bank' and 'Charge your bank account' or 'Pay from cash on hand',
                params = {
                    event = 'qb-weed:client:buyDealerItem',
                    args = {
                        item = data.item,
                        amount = itemAmount,
                        paymentMethod = account
                    }
                }
            }
        end
    end

    payMenu[#payMenu + 1] = {
        header = 'Back',
        params = {
            event = 'qb-weed:client:dealerQuantity',
            args = data
        }
    }
    payMenu[#payMenu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(payMenu)
end

RegisterNetEvent('qb-weed:client:openDealer', function()
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end
    openSeedDealerMenu()
end)

RegisterNetEvent('qb-weed:client:dealerQuantity', function(data)
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end
    if not data or not data.item then return end

    local dealer = getDealerConfig()
    local maxAmount = tonumber(dealer.MaxBuyAmount) or 100
    local price = tonumber(data.price) or 0
    local label = data.label or data.item

    if GetResourceState('qb-input') == 'started' then
        local dialog = exports['qb-input']:ShowInput({
            header = ('Buy %s'):format(label),
            submitText = 'Buy',
            inputs = {
                {
                    text = ('Amount (1-%s) | $%s each'):format(maxAmount, price),
                    name = 'amount',
                    type = 'number',
                    isRequired = true,
                    default = 1,
                }
            }
        })

        if not dialog or not dialog.amount then return end
        local amount = math.floor(tonumber(dialog.amount) or 0)
        if amount < 1 then
            notify('Amount must be at least 1.', 'error')
            return
        end
        if amount > maxAmount then amount = maxAmount end
        openDealerPaymentMenu(data, amount)
        return
    end

    -- Fallback if qb-input is not installed: quick quantity buttons.
    local qtyMenu = {
        { header = ('Buy %s'):format(label), txt = ('$%s each'):format(price), isMenuHeader = true }
    }
    for _, amount in ipairs({1, 5, 10, 25, 50, 100}) do
        if amount <= maxAmount then
            qtyMenu[#qtyMenu + 1] = {
                header = ('Buy %sx - $%s'):format(amount, price * amount),
                params = {
                    event = 'qb-weed:client:dealerChoosePayment',
                    args = { item = data.item, label = label, price = price, amount = amount }
                }
            }
        end
    end
    qtyMenu[#qtyMenu + 1] = { header = 'Back', params = { event = 'qb-weed:client:openDealer' } }
    qtyMenu[#qtyMenu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(qtyMenu)
end)

RegisterNetEvent('qb-weed:client:dealerChoosePayment', function(data)
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end
    if not data or not data.item then return end
    openDealerPaymentMenu(data, tonumber(data.amount) or 1)
end)

RegisterNetEvent('qb-weed:client:buyDealerItem', function(data)
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end
    if not data or not data.item then return end
    TriggerServerEvent('qb-weed:server:buyDealerItem', data.item, tonumber(data.amount) or 1, data.paymentMethod)
end)

RegisterCommand('weedshop', function()
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end
    openSeedDealerMenu()
end, false)

RegisterCommand('weedbuy', function(_, args)
    if not isNearDealer() then
        notify('You are not near the grow supply dealer.', 'error')
        return
    end

    local item = args[1]
    local amount = tonumber(args[2]) or 1
    local paymentMethod = tostring(args[3] or 'cash'):lower()
    if not item then
        notify('Usage: /weedbuy weed_ogkush_seed 1 cash|bank', 'primary', 7500)
        return
    end

    if paymentMethod ~= 'cash' and paymentMethod ~= 'bank' then
        notify('Payment must be cash or bank.', 'error')
        return
    end

    TriggerServerEvent('qb-weed:server:buyDealerItem', item, amount, paymentMethod)
end, false)



local function getStationCoords(station)
    return station and (station.Coords or station.InsideCoords) or nil
end

local function getStationDistanceClient(station)
    local coords = getStationCoords(station)
    if not station or station.Enabled == false or not coords then return 999999.0 end
    local ped = PlayerPedId()
    local plyCoords = GetEntityCoords(ped)
    return #(plyCoords - vector3(coords.x, coords.y, coords.z))
end

local function isNearStationClient(station)
    if not station or station.Enabled == false then return false end
    return getStationDistanceClient(station) <= (station.InteractionDistance or 2.0)
end

local function stationControlPressed(station)
    local control = station.FallbackControl or 38
    if station.GuardLegacyEPrompt == true then
        -- E is used by older lab entry/teleport markers in this interior.
        -- Disable the normal control locally and listen to the disabled-control state ourselves.
        DisableControlAction(0, control, true)
        return IsDisabledControlJustPressed(0, control) or IsDisabledControlJustReleased(0, control)
    end
    return IsControlJustPressed(0, control)
end

local function askAmount(header, label, maxAmount, cb)
    maxAmount = math.max(1, math.floor(tonumber(maxAmount) or 1))
    if GetResourceState('qb-input') == 'started' then
        local dialog = exports['qb-input']:ShowInput({
            header = header,
            submitText = 'Start',
            inputs = {
                {
                    text = ('Amount (1-%s)'):format(maxAmount),
                    name = 'amount',
                    type = 'number',
                    isRequired = true,
                    default = 1,
                }
            }
        })
        if not dialog or not dialog.amount then return end
        local amount = math.floor(tonumber(dialog.amount) or 0)
        if amount < 1 then
            notify('Amount must be at least 1.', 'error')
            return
        end
        if amount > maxAmount then amount = maxAmount end
        cb(amount)
        return
    end

    local quick = {1, 5, 10, 25, 50, 100}
    local menu = {
        { header = header, txt = label or 'Choose quantity', isMenuHeader = true }
    }
    for _, amount in ipairs(quick) do
        if amount <= maxAmount then
            menu[#menu + 1] = {
                header = ('%sx'):format(amount),
                params = {
                    isAction = true,
                    event = function()
                        cb(amount)
                    end
                }
            }
        end
    end
    menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

local function openProcessingMenu()
    local cfg = QBWeed.Processing or {}
    if cfg.Enabled == false then return end
    if not isNearStationClient(cfg) then
        notify('You are not near the weed processing table.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('qb-weed:server:getProcessingInventory', function(rows)
        rows = rows or {}
        if #rows <= 0 then
            notify('You do not have any 1oz weed bags to break down.', 'error', 5000)
            return
        end
        if GetResourceState('qb-menu') ~= 'started' then
            notify('qb-menu is not started. Use /weedprocess near the table.', 'error')
            return
        end

        local menu = {
            { header = 'HH Weed Processing', txt = 'Break 1oz bags into 28x 1g bags', isMenuHeader = true }
        }
        for _, row in ipairs(rows) do
            if (tonumber(row.ounces) or 0) > 0 then
                menu[#menu + 1] = {
                    header = ('%s 1oz bags: %s'):format(row.label or row.sort, row.ounces or 0),
                    txt = ('Makes %sx 1g bags per ounce'):format(QBWeed.Processing.OutputGramAmount or 28),
                    params = {
                        event = 'qb-weed:client:processQuantity',
                        args = row
                    }
                }
            end
        end
        menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
        exports['qb-menu']:openMenu(menu)
    end)
end

RegisterNetEvent('qb-weed:client:processQuantity', function(row)
    if not row or not row.sort then return end
    local maxAmount = tonumber(row.ounces) or 1
    askAmount(('Break Down %s'):format(row.label or row.sort), '1oz bag -> 28x 1g bags', maxAmount, function(amount)
        LocalPlayer.state:set('inv_busy', true, true)
        QBCore.Functions.Progressbar('hh_weed_process_ounce', 'Breaking down weed bags...', tonumber(QBWeed.Processing and QBWeed.Processing.ProgressTime) or 6500, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, {
            animDict = 'anim@amb@business@weed@weed_sorting_seated@',
            anim = 'sorter_left_sort_v3_sorter02',
            flags = 16,
        }, {}, {}, function()
            ClearPedTasks(PlayerPedId())
            LocalPlayer.state:set('inv_busy', false, true)
            TriggerServerEvent('qb-weed:server:processOunceBags', row.sort, amount)
        end, function()
            ClearPedTasks(PlayerPedId())
            LocalPlayer.state:set('inv_busy', false, true)
            notify(Lang:t('error.process_canceled'), 'error')
        end)
    end)
end)

local function openExtractionPressMenu()
    local cfg = QBWeed.ExtractionPress or {}
    if cfg.Enabled == false then return end
    if not isNearStationClient(cfg) then
        notify('You are not near the extraction press.', 'error')
        return
    end

    QBCore.Functions.TriggerCallback('qb-weed:server:getProcessingInventory', function(rows)
        rows = rows or {}
        local totalGrams = 0
        for _, row in ipairs(rows) do
            totalGrams = totalGrams + (tonumber(row.totalGrams) or 0)
        end
        local inputGrams = tonumber(cfg.InputGrams) or 28
        local possible = math.floor(totalGrams / inputGrams)
        if possible < 1 then
            notify(('Need at least %sg of 1oz/1g bags for the press. You have %sg.'):format(inputGrams, totalGrams), 'error', 6500)
            return
        end
        askAmount('Use Extraction Press', ('%sg per batch | Available: %sg | Output: %sx wax each'):format(inputGrams, totalGrams, cfg.OutputAmount or 1), possible, function(amount)
            LocalPlayer.state:set('inv_busy', true, true)
            QBCore.Functions.Progressbar('hh_weed_extract_press', 'Pressing cannabis wax...', tonumber(cfg.ProgressTime) or 9000, false, true, {
                disableMovement = true,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true,
            }, {
                animDict = 'anim@amb@business@weed@weed_inspecting_lo_med_hi@',
                anim = 'weed_spraybottle_crouch_spraying_02_inspector',
                flags = 16,
            }, {}, {}, function()
                ClearPedTasks(PlayerPedId())
                LocalPlayer.state:set('inv_busy', false, true)
                TriggerServerEvent('qb-weed:server:pressWax', amount)
            end, function()
                ClearPedTasks(PlayerPedId())
                LocalPlayer.state:set('inv_busy', false, true)
                notify(Lang:t('error.process_canceled'), 'error')
            end)
        end)
    end)
end


local function openRollingStation()
    local cfg = QBWeed.RollingStation or {}
    if cfg.Enabled == false then return end
    if not isNearStationClient(cfg) then
        notify('You are not near the rolling station.', 'error')
        return
    end

    if GetResourceState('solos-jointroll') == 'started' then
        TriggerEvent('solos-joints:client:UseJointRoller')
        return
    end

    if QBWeed.Rolling and QBWeed.Rolling.Enabled ~= false then
        TriggerEvent('qb-weed:client:rollJoint', (QBWeed.Rolling and QBWeed.Rolling.PaperItem) or 'rolling_paper')
        return
    end

    notify('Rolling station needs solos-jointroll started, or enable QBWeed.Rolling.', 'error', 6500)
end

local function exitWeedLab()
    local cfg = QBWeed.LabExit or {}
    if cfg.Enabled == false then return end
    if not isNearStationClient(cfg) then
        notify('You are not near the lab exit.', 'error')
        return
    end
    local dest = cfg.OutsideCoords
    if not dest then
        notify('Lab exit has no outside destination configured.', 'error', 6500)
        return
    end

    local ped = PlayerPedId()
    DoScreenFadeOut(350)
    Wait(450)
    SetEntityCoords(ped, dest.x, dest.y, dest.z, false, false, false, false)
    SetEntityHeading(ped, dest.w or 0.0)
    Wait(250)
    DoScreenFadeIn(450)
end

RegisterCommand('weedrollstation', function()
    openRollingStation()
end, false)

RegisterCommand('weedexitlab', function()
    exitWeedLab()
end, false)

RegisterCommand('weedprocess', function()
    openProcessingMenu()
end, false)

RegisterCommand('weedpress', function()
    openExtractionPressMenu()
end, false)

RegisterCommand('weedstations', function()
    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local proc = QBWeed.Processing or {}
    local press = QBWeed.ExtractionPress or {}
    local roll = QBWeed.RollingStation or {}
    local exit = QBWeed.LabExit or {}
    local function distText(station)
        local coords = getStationCoords(station)
        if not station or not coords then return 'not configured' end
        return ('%.2fm'):format(#(pos - vector3(coords.x, coords.y, coords.z)))
    end
    notify(('Processing: %s | Press: %s | Rolling: %s | Exit: %s | key: E'):format(distText(proc), distText(press), distText(roll), distText(exit)), 'primary', 10000)
    print(('^5[qb-weed][stations]^7 Processing distance=%s coords=%s | Press distance=%s coords=%s | Rolling distance=%s coords=%s | Exit distance=%s coords=%s'):format(distText(proc), json.encode(proc.Coords or {}), distText(press), json.encode(press.Coords or {}), distText(roll), json.encode(roll.Coords or {}), distText(exit), json.encode(exit.InsideCoords or {})))
end, false)

local stationTargetsReady = false
local function setupWeedProcessingTargets()
    if stationTargetsReady or GetResourceState('qb-target') ~= 'started' then return end
    stationTargetsReady = true

    local proc = QBWeed.Processing or {}
    if proc.Enabled ~= false and proc.UseTarget ~= false and proc.Coords then
        exports['qb-target']:AddBoxZone('hh_weed_processing_table', vector3(proc.Coords.x, proc.Coords.y, proc.Coords.z), proc.ZoneLength or 1.8, proc.ZoneWidth or 1.8, {
            name = 'hh_weed_processing_table',
            heading = proc.Coords.w or 0.0,
            debugPoly = proc.DebugPoly or false,
            minZ = proc.Coords.z + (proc.MinZOffset or -1.0),
            maxZ = proc.Coords.z + (proc.MaxZOffset or 1.2),
        }, {
            options = {
                {
                    icon = 'fas fa-box-open',
                    label = proc.Label or 'Break Down Weed Bags',
                    action = function()
                        openProcessingMenu()
                    end,
                }
            },
            distance = proc.InteractionDistance or 2.0,
        })
    end

    local press = QBWeed.ExtractionPress or {}
    if press.Enabled ~= false and press.UseTarget ~= false and press.Coords then
        exports['qb-target']:AddBoxZone('hh_weed_extraction_press', vector3(press.Coords.x, press.Coords.y, press.Coords.z), press.ZoneLength or 1.8, press.ZoneWidth or 1.8, {
            name = 'hh_weed_extraction_press',
            heading = press.Coords.w or 0.0,
            debugPoly = press.DebugPoly or false,
            minZ = press.Coords.z + (press.MinZOffset or -1.0),
            maxZ = press.Coords.z + (press.MaxZOffset or 1.2),
        }, {
            options = {
                {
                    icon = 'fas fa-compress-arrows-alt',
                    label = press.Label or 'Use Extraction Press',
                    action = function()
                        openExtractionPressMenu()
                    end,
                }
            },
            distance = press.InteractionDistance or 2.0,
        })
    end

    local roll = QBWeed.RollingStation or {}
    if roll.Enabled ~= false and roll.UseTarget ~= false and roll.Coords then
        exports['qb-target']:AddBoxZone('hh_weed_rolling_station', vector3(roll.Coords.x, roll.Coords.y, roll.Coords.z), roll.ZoneLength or 1.6, roll.ZoneWidth or 1.6, {
            name = 'hh_weed_rolling_station',
            heading = roll.Coords.w or 0.0,
            debugPoly = roll.DebugPoly or false,
            minZ = roll.Coords.z + (roll.MinZOffset or -1.0),
            maxZ = roll.Coords.z + (roll.MaxZOffset or 1.2),
        }, {
            options = {
                {
                    icon = 'fas fa-joint',
                    label = roll.Label or 'Use Rolling Station',
                    action = function()
                        openRollingStation()
                    end,
                }
            },
            distance = roll.InteractionDistance or 2.0,
        })
    end

    local exit = QBWeed.LabExit or {}
    if exit.Enabled ~= false and exit.UseTarget ~= false and exit.InsideCoords then
        exports['qb-target']:AddBoxZone('hh_weed_lab_exit', vector3(exit.InsideCoords.x, exit.InsideCoords.y, exit.InsideCoords.z), exit.ZoneLength or 1.8, exit.ZoneWidth or 1.8, {
            name = 'hh_weed_lab_exit',
            heading = exit.InsideCoords.w or 0.0,
            debugPoly = exit.DebugPoly or false,
            minZ = exit.InsideCoords.z + (exit.MinZOffset or -1.0),
            maxZ = exit.InsideCoords.z + (exit.MaxZOffset or 1.3),
        }, {
            options = {
                {
                    icon = 'fas fa-door-open',
                    label = exit.Label or 'Exit Weed Processing Lab',
                    action = function()
                        exitWeedLab()
                    end,
                }
            },
            distance = exit.InteractionDistance or 2.0,
        })
    end

end

local function spawnSeedDealer()
    local dealer = getDealerConfig()
    if not dealer.Enabled or not dealer.UsePed or dealerPed then return end

    local coords = getDealerCoords()
    if not coords then return end

    local model = GetHashKey(dealer.PedModel or 'a_m_m_farmer_01')
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) do
        Wait(10)
        if GetGameTimer() > timeout then
            print('[qb-weed] Failed loading seed dealer ped model')
            return
        end
    end

    dealerPed = CreatePed(0, model, coords.x, coords.y, coords.z - 1.0, coords.w or 0.0, false, false)
    if not dealerPed or dealerPed == 0 then return end

    SetEntityInvincible(dealerPed, true)
    SetBlockingOfNonTemporaryEvents(dealerPed, true)
    FreezeEntityPosition(dealerPed, true)
    if dealer.Scenario then
        TaskStartScenarioInPlace(dealerPed, dealer.Scenario, 0, true)
    end
    SetModelAsNoLongerNeeded(model)

    if dealer.UseTarget and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddTargetEntity(dealerPed, {
            options = {
                {
                    icon = 'fas fa-seedling',
                    label = 'Buy Grow Supplies',
                    action = function()
                        openSeedDealerMenu()
                    end,
                }
            },
            distance = dealer.InteractionDistance or 2.0
        })
    end

    if dealer.Blip and dealer.Blip.Enabled then
        dealerBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
        SetBlipSprite(dealerBlip, dealer.Blip.Sprite or 140)
        SetBlipDisplay(dealerBlip, 4)
        SetBlipScale(dealerBlip, dealer.Blip.Scale or 0.65)
        SetBlipColour(dealerBlip, dealer.Blip.Color or 2)
        SetBlipAsShortRange(dealerBlip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(dealer.Blip.Label or 'Grow Supply')
        EndTextCommandSetBlipName(dealerBlip)
    end
end

local function cleanupSeedDealer()
    if dealerPed and DoesEntityExist(dealerPed) then
        DeletePed(dealerPed)
    end
    dealerPed = nil
    if dealerBlip then
        RemoveBlip(dealerBlip)
        dealerBlip = nil
    end
end

local function decodeCoords(coords)
    if type(coords) == 'table' then return coords end
    local ok, decoded = pcall(json.decode, coords or '{}')
    if not ok or not decoded or not decoded.x then return nil end
    return decoded
end


local function isTotalGrowthMode()
    return tostring(QBWeed.GrowthMode or 'total'):lower() == 'total'
end

local function getHighestStageForSort(sort)
    if sort and QBWeed.Plants[sort] and QBWeed.Plants[sort].highestStage then
        return tonumber(QBWeed.Plants[sort].highestStage) or 7
    end
    return 7
end

local function getStageFromProgress(progress, fallbackStage, highestStage)
    if not isTotalGrowthMode() then
        return tonumber(fallbackStage) or 1
    end

    local p = math.floor(tonumber(progress) or 0)
    if p < 0 then p = 0 end
    if p > 100 then p = 100 end

    local maxStage = tonumber(highestStage) or 7
    if p >= 100 then return maxStage end

    local selected = 1
    for stage = 1, maxStage do
        local def = QBWeed.StageThresholds and QBWeed.StageThresholds[stage]
        if def then
            local min = tonumber(def.min) or 0
            local max = tonumber(def.max) or 99
            if p >= min and p <= max then
                return stage
            end
            if p >= min then selected = stage end
        end
    end

    return math.max(1, math.min(maxStage, selected))
end

local function getStageLabel(stage)
    local def = QBWeed.StageThresholds and QBWeed.StageThresholds[stage]
    if def and def.label then return def.label end
    return QBWeed.StageLabels[stage] or ('Stage ' .. tostring(stage))
end

local function getPlantModel(plant)
    if not plant or not plant.sort or not QBWeed.Plants[plant.sort] then return nil end
    local highestStage = getHighestStageForSort(plant.sort)
    local stage = getStageFromProgress(plant.progress, plant.stage, highestStage)
    local threshold = QBWeed.StageThresholds and QBWeed.StageThresholds[stage]
    return (threshold and threshold.prop) or QBWeed.Plants[plant.sort].stages[stage]
end

local function getSpawnedEntity(spawnedEntry)
    if type(spawnedEntry) == 'table' then
        return spawnedEntry.entity
    end
    return spawnedEntry
end

local function deleteObjectIfExists(spawnedEntry)
    local entity = getSpawnedEntity(spawnedEntry)
    if entity and DoesEntityExist(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteObject(entity)
    end
end

local function clearSpawnedPlantList(spawnedList)
    -- Invalidate model-load coroutines already in progress before removing objects.
    spawnedListGeneration[spawnedList] = (spawnedListGeneration[spawnedList] or 0) + 1
    pendingPlantSpawns[spawnedList] = {}

    for plantId, entry in pairs(spawnedList) do
        deleteObjectIfExists(entry)
        spawnedList[plantId] = nil
    end
end

local function getPlantPropHashes()
    local hashes = {}
    for _, stageDef in pairs(QBWeed.StageThresholds or {}) do
        if stageDef and stageDef.prop then
            hashes[GetHashKey(stageDef.prop)] = true
        end
    end
    for _, plantDef in pairs(QBWeed.Plants or {}) do
        for _, modelName in pairs((plantDef and plantDef.stages) or {}) do
            hashes[GetHashKey(modelName)] = true
        end
    end
    return hashes
end

local function cleanupStackedPlantPropsNearKnownPlants()
    -- Old builds could leave duplicate, untracked local props behind after overlapping refreshes.
    -- Only remove configured weed plant models close to saved plant positions, then respawn cleanly.
    local knownCoords = {}
    if currentHouse and housePlants[currentHouse] then
        for _, plant in pairs(housePlants[currentHouse]) do
            local coords = decodeCoords(plant.coords)
            if coords then knownCoords[#knownCoords + 1] = vector3(coords.x, coords.y, coords.z) end
        end
    end
    if QBWeed.GrowAnywhere then
        for _, plant in pairs(worldPlants) do
            local coords = decodeCoords(plant.coords)
            if coords then knownCoords[#knownCoords + 1] = vector3(coords.x, coords.y, coords.z) end
        end
    end
    if #knownCoords == 0 then return 0 end

    local propHashes = getPlantPropHashes()
    local cleanupRadius = tonumber(QBWeed.StackedPropCleanupRadius) or 1.0
    local removed = 0
    for _, entity in ipairs(GetGamePool('CObject')) do
        if DoesEntityExist(entity) and propHashes[GetEntityModel(entity)] then
            local entityCoords = GetEntityCoords(entity)
            for _, plantCoords in ipairs(knownCoords) do
                if #(entityCoords - plantCoords) <= cleanupRadius then
                    SetEntityAsMissionEntity(entity, true, true)
                    DeleteObject(entity)
                    removed = removed + 1
                    break
                end
            end
        end
    end
    return removed
end

local function shouldRespawnPlant(plant, spawnedEntry, modelName)
    if not spawnedEntry then return false end

    local entity = getSpawnedEntity(spawnedEntry)
    if not entity or not DoesEntityExist(entity) then return true end

    -- v9: older builds kept the original germination prop forever.
    -- When SQL stage/model changes, delete and rebuild the object so the plant visibly grows.
    if type(spawnedEntry) == 'table' then
        local highestStage = getHighestStageForSort(plant.sort)
        local stage = getStageFromProgress(plant.progress, plant.stage, highestStage)
        if spawnedEntry.modelName ~= modelName or tonumber(spawnedEntry.stage or 1) ~= stage then
            return true
        end
    end

    return false
end

local function clearHousePlants()
    clearSpawnedPlantList(spawnedHousePlants)
end

local function clearWorldPlants()
    clearSpawnedPlantList(spawnedWorldPlants)
end

local function spawnPlantObject(plant, spawnedList)
    local plantId = tostring(plant.plantid or '')
    if plantId == '' then return false end

    local coords = decodeCoords(plant.coords)
    local modelName = getPlantModel(plant)
    if not coords or not modelName then
        debugPrint(('Skipping plant spawn. plantId=%s coords=%s model=%s'):format(plantId, coords and 'yes' or 'no', tostring(modelName)))
        return false
    end

    local pending = pendingPlantSpawns[spawnedList]
    if not pending then
        pending = {}
        pendingPlantSpawns[spawnedList] = pending
    end
    if pending[plantId] then
        debugPrint(('Skipped duplicate in-flight spawn request for plant %s'):format(plantId))
        return false
    end
    pending[plantId] = true
    local startGeneration = spawnedListGeneration[spawnedList] or 0
    local function releaseSpawnLock()
        pending[plantId] = nil
    end

    if spawnedList[plantId] then
        if shouldRespawnPlant(plant, spawnedList[plantId], modelName) then
            debugPrint(('Respawning plant %s because stage/model changed. oldStage=%s newStage=%s model=%s'):format(
                plantId,
                type(spawnedList[plantId]) == 'table' and tostring(spawnedList[plantId].stage) or 'legacy',
                tostring(getStageFromProgress(plant.progress, plant.stage, getHighestStageForSort(plant.sort))),
                tostring(modelName)
            ))
            deleteObjectIfExists(spawnedList[plantId])
            spawnedList[plantId] = nil
        else
            releaseSpawnLock()
            return false
        end
    end

    local model = GetHashKey(modelName)
    RequestModel(model)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(model) do
        Wait(10)
        if GetGameTimer() > timeout then
            print(('[qb-weed] Failed loading plant model %s'):format(modelName))
            releaseSpawnLock()
            return false
        end
    end

    -- A refresh/cleanup may have invalidated this spawn while RequestModel was yielding.
    if startGeneration ~= (spawnedListGeneration[spawnedList] or 0) then
        SetModelAsNoLongerNeeded(model)
        releaseSpawnLock()
        return false
    end

    -- Create slightly above the saved spot, ground it, then raise it a hair so stage-1 plants do not vanish into dirt/grass.
    local entity = CreateObjectNoOffset(model, coords.x, coords.y, coords.z + 0.05, false, false, false)
    if not entity or entity == 0 then
        print(('[qb-weed] Failed creating plant object %s for plantId %s'):format(modelName, plantId))
        SetModelAsNoLongerNeeded(model)
        releaseSpawnLock()
        return false
    end

    SetEntityCollision(entity, true, true)
    PlaceObjectOnGroundProperly(entity)
    Wait(25)

    if startGeneration ~= (spawnedListGeneration[spawnedList] or 0) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteObject(entity)
        SetModelAsNoLongerNeeded(model)
        releaseSpawnLock()
        return false
    end

    if PLANT_Z_OFFSET and PLANT_Z_OFFSET ~= 0.0 then
        local placed = GetEntityCoords(entity)
        SetEntityCoordsNoOffset(entity, placed.x, placed.y, placed.z + PLANT_Z_OFFSET, false, false, false)
    end

    FreezeEntityPosition(entity, true)
    SetEntityAsMissionEntity(entity, true, true)
    spawnedList[plantId] = {
        entity = entity,
        modelName = modelName,
        stage = getStageFromProgress(plant.progress, plant.stage, getHighestStageForSort(plant.sort)),
        progress = tonumber(plant.progress) or 0,
    }
    SetModelAsNoLongerNeeded(model)
    releaseSpawnLock()
    debugPrint(('Spawned plant %s model=%s stage=%s progress=%s at %.2f %.2f %.2f'):format(plantId, modelName, tostring(plant.stage), tostring(plant.progress), coords.x, coords.y, coords.z))
    return true
end

local function spawnHousePlants()
    if not currentHouse or not housePlants[currentHouse] then return end
    for _, plant in pairs(housePlants[currentHouse]) do
        spawnPlantObject(plant, spawnedHousePlants)
    end
end

local function rebuildHousePlants()
    if not currentHouse then return end
    clearHousePlants()
    QBCore.Functions.TriggerCallback('qb-weed:server:getBuildingPlants', function(plants)
        if not currentHouse then return end
        housePlants[currentHouse] = plants or {}
        spawnHousePlants()
    end, currentHouse)
end

local function rebuildWorldPlants()
    if not QBWeed.GrowAnywhere then return end

    local ped = PlayerPedId()
    local plyCoords = GetEntityCoords(ped)

    QBCore.Functions.TriggerCallback('qb-weed:server:getWorldPlants', function(plants)
        worldPlants = plants or {}

        local validPlantIds = {}
        for _, plant in pairs(worldPlants) do
            local plantId = tostring(plant.plantid or '')
            local coords = decodeCoords(plant.coords)
            if plantId ~= '' and coords then
                local dist = #(plyCoords - vector3(coords.x, coords.y, coords.z))
                if dist <= WORLD_LOAD_DISTANCE then
                    validPlantIds[plantId] = true
                    spawnPlantObject(plant, spawnedWorldPlants)
                end
            end
        end

        for plantId, entity in pairs(spawnedWorldPlants) do
            if not validPlantIds[plantId] then
                deleteObjectIfExists(entity)
                spawnedWorldPlants[plantId] = nil
            end
        end
    end, { x = plyCoords.x, y = plyCoords.y, z = plyCoords.z })
end

local function isTruthyPollinated(value)
    if value == true then return true end
    if value == false or value == nil then return false end
    value = tostring(value):lower()
    return value == '1' or value == 'true' or value == 'yes'
end

local function getPlantData(plant, building)
    if not plant then return nil end

    local coords = decodeCoords(plant.coords)
    if not coords or not QBWeed.Plants[plant.sort] then return nil end

    local highestStage = QBWeed.Plants[plant.sort].highestStage or 7
    local stage = getStageFromProgress(plant.progress, plant.stage, highestStage)

    return {
        building = building,
        plantCoords = coords,
        plantStage = stage,
        plantSort = {
            name = plant.sort,
            label = QBWeed.Plants[plant.sort].label,
        },
        plantStats = {
            food = tonumber(plant.food) or 0,
            health = tonumber(plant.health) or 0,
            progress = tonumber(plant.progress) or 0,
            stage = stage,
            highestStage = highestStage,
            gender = (tostring(plant.gender or ''):lower() == 'woman' or tostring(plant.gender or ''):lower() == 'female' or tostring(plant.gender or ''):lower() == 'f') and 'F' or 'M',
            pollinated = isTruthyPollinated(plant.pollinated),
            pollinatedBy = plant.pollinated_by,
            pollinatedSort = plant.pollinated_sort,
            plantId = plant.plantid,
        }
    }
end

local function findClosestPlant()
    local ped = PlayerPedId()
    local plyCoords = GetEntityCoords(ped)
    local closest = nil
    local closestDistance = INTERACT_DISTANCE

    if currentHouse and housePlants[currentHouse] then
        for _, plant in pairs(housePlants[currentHouse]) do
            local coords = decodeCoords(plant.coords)
            if coords then
                local dist = #(plyCoords - vector3(coords.x, coords.y, coords.z))
                if dist <= closestDistance then
                    closestDistance = dist
                    closest = getPlantData(plant, currentHouse)
                end
            end
        end
    end

    if QBWeed.GrowAnywhere then
        for _, plant in pairs(worldPlants) do
            local coords = decodeCoords(plant.coords)
            if coords then
                local dist = #(plyCoords - vector3(coords.x, coords.y, coords.z))
                if dist <= closestDistance then
                    closestDistance = dist
                    closest = getPlantData(plant, OUTSIDE_BUILDING)
                end
            end
        end
    end

    return closest
end

local function isTooCloseToExistingPlant(coords)
    local check = vector3(coords.x, coords.y, coords.z)

    if currentHouse and housePlants[currentHouse] then
        for _, plant in pairs(housePlants[currentHouse]) do
            local plantCoords = decodeCoords(plant.coords)
            if plantCoords and #(check - vector3(plantCoords.x, plantCoords.y, plantCoords.z)) < MIN_PLANT_SPACING then
                return true
            end
        end
    end

    if QBWeed.GrowAnywhere then
        for _, plant in pairs(worldPlants) do
            local plantCoords = decodeCoords(plant.coords)
            if plantCoords and #(check - vector3(plantCoords.x, plantCoords.y, plantCoords.z)) < MIN_PLANT_SPACING then
                return true
            end
        end
    end

    return false
end

local function drawPlantInfo(plantData)
    if not plantData then return 0 end

    local status = 0
    local stage = tonumber(plantData.plantStats.stage) or 1
    local progress = tonumber(plantData.plantStats.progress) or 0
    local highestStage = tonumber(plantData.plantStats.highestStage) or 7
    local health = tonumber(plantData.plantStats.health) or 0
    local requireFullProgress = QBWeed.RequireFullProgressForHarvest ~= false
    local harvestReady = health > 0 and stage >= highestStage and ((not requireFullProgress) or progress >= 100)

    local stageName = getStageLabel(stage)
    if harvestReady then
        stageName = QBWeed.ReadyHarvestLabel or 'Ready for harvest'
    end

    local pollinationText = ''
    if plantData.plantStats.gender == 'M' then
        pollinationText = ' | ~y~Pollen source~w~'
    elseif plantData.plantStats.pollinated then
        pollinationText = (' | ~y~Pollinated%s~w~'):format(plantData.plantStats.pollinatedSort and (' by ' .. tostring(plantData.plantStats.pollinatedSort)) or '')
    else
        pollinationText = ' | ~g~Unpollinated~w~'
    end

    local plantInfoLabel = Lang:t('text.sort') .. ' ~g~' .. plantData.plantSort.label .. '~w~ [' .. plantData.plantStats.gender .. ']' .. pollinationText .. ' | ' .. Lang:t('text.nutrition') .. ' ~b~' .. plantData.plantStats.food .. '% ~w~ | ' .. Lang:t('text.health') .. ' ~b~' .. plantData.plantStats.health .. '%'
    local plantStageLabel = ('Stage ~b~%s~w~ | Growth ~b~%s%%~w~ | Harvest at ~b~100%%~w~'):format(stageName, progress)
    local plantActionLabel

    if harvestReady then
        status = 1
        plantStageLabel = nil
        plantActionLabel = Lang:t('text.harvest_plant')
    elseif health <= 0 then
        status = 2
        plantStageLabel = nil
        plantActionLabel = Lang:t('error.plant_has_died')
    elseif stage >= highestStage and requireFullProgress then
        plantActionLabel = ('~y~Ripening: %s%% / 100%%'):format(progress)
    end

    local c = plantData.plantCoords
    if plantInfoLabel then drawText3Ds(c.x, c.y, c.z + 0.05, plantInfoLabel) end
    if plantStageLabel and QBWeed.ShowStages then drawText3Ds(c.x, c.y, c.z - 0.10, plantStageLabel) end
    if plantActionLabel then drawText3Ds(c.x, c.y, c.z + 0.25, plantActionLabel) end

    return status
end

local function doHarvestOrRemove(plantData, status)
    if not plantData or status <= 0 then return end

    local ped = PlayerPedId()
    LocalPlayer.state:set('inv_busy', true, true)

    QBCore.Functions.Progressbar('remove_weed_plant', Lang:t((status == 1) and 'text.harvesting_plant' or 'text.removing_the_plant'), 8000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'amb@world_human_gardener_plant@male@base',
        anim = 'base',
        flags = 16,
    }, {}, {}, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        if status == 1 then
            TriggerServerEvent('qb-weed:server:harvestPlant', plantData.building, plantData.plantSort.name, plantData.plantStats.plantId)
        else
            TriggerServerEvent('qb-weed:server:removeDeathPlant', plantData.building, plantData.plantStats.plantId)
        end
    end, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        notify(Lang:t('error.process_canceled'), 'error')
    end)
end

RegisterNetEvent('qb-weed:client:getHousePlants', function(house)
    currentHouse = house
    QBCore.Functions.TriggerCallback('qb-weed:server:getBuildingPlants', function(plants)
        housePlants[currentHouse] = plants or {}
        spawnHousePlants()
    end, house)
end)

RegisterNetEvent('qb-weed:client:leaveHouse', function()
    clearHousePlants()
    if currentHouse then
        housePlants[currentHouse] = nil
    end
    currentHouse = nil
end)

RegisterNetEvent('qb-weed:client:refreshHousePlants', function(building)
    if building == OUTSIDE_BUILDING then
        rebuildWorldPlants()
        return
    end

    if currentHouse and (not building or currentHouse == building) then
        rebuildHousePlants()
    end

    if not building and QBWeed.GrowAnywhere then
        rebuildWorldPlants()
    end
end)

RegisterNetEvent('qb-weed:client:forcePlantRefresh', function(building)
    Wait(250)
    if building == OUTSIDE_BUILDING then
        rebuildWorldPlants()
    elseif currentHouse and currentHouse == building then
        rebuildHousePlants()
    else
        rebuildWorldPlants()
    end
end)


RegisterNetEvent('qb-weed:client:updateSinglePlant', function(plant)
    if not plant or not plant.plantid then return end

    local building = tostring(plant.building or OUTSIDE_BUILDING)
    local plantId = tostring(plant.plantid)

    if building == OUTSIDE_BUILDING or building == '' or building == 'nil' or building == 'false' then
        local replaced = false
        for i, existing in pairs(worldPlants) do
            if tostring(existing.plantid or '') == plantId then
                worldPlants[i] = plant
                replaced = true
                break
            end
        end
        if not replaced then
            worldPlants[#worldPlants + 1] = plant
        end
        spawnPlantObject(plant, spawnedWorldPlants)
        return
    end

    if currentHouse and currentHouse == building then
        housePlants[currentHouse] = housePlants[currentHouse] or {}
        local replaced = false
        for i, existing in pairs(housePlants[currentHouse]) do
            if tostring(existing.plantid or '') == plantId then
                housePlants[currentHouse][i] = plant
                replaced = true
                break
            end
        end
        if not replaced then
            housePlants[currentHouse][#housePlants[currentHouse] + 1] = plant
        end
        spawnPlantObject(plant, spawnedHousePlants)
    end
end)

RegisterNetEvent('qb-weed:client:spawnSinglePlant', function(plant)
    if not plant or not plant.plantid then return end

    local building = tostring(plant.building or OUTSIDE_BUILDING)
    local plantId = tostring(plant.plantid)

    if building == OUTSIDE_BUILDING or building == '' or building == 'nil' or building == 'false' then
        local replaced = false
        for i, existing in pairs(worldPlants) do
            if tostring(existing.plantid or '') == plantId then
                worldPlants[i] = plant
                replaced = true
                break
            end
        end
        if not replaced then
            worldPlants[#worldPlants + 1] = plant
        end

        if spawnedWorldPlants[plantId] then
            deleteObjectIfExists(spawnedWorldPlants[plantId])
            spawnedWorldPlants[plantId] = nil
        end

        local spawned = spawnPlantObject(plant, spawnedWorldPlants)
        if spawned then
            notify('Weed plant spawned in front of you.', 'success', 3500)
        else
            notify('Plant saved, but prop did not spawn. Run /weeddb and check F8.', 'error', 7500)
        end
        return
    end

    if currentHouse and currentHouse == building then
        housePlants[currentHouse] = housePlants[currentHouse] or {}
        local replaced = false
        for i, existing in pairs(housePlants[currentHouse]) do
            if tostring(existing.plantid or '') == plantId then
                housePlants[currentHouse][i] = plant
                replaced = true
                break
            end
        end
        if not replaced then
            housePlants[currentHouse][#housePlants[currentHouse] + 1] = plant
        end

        if spawnedHousePlants[plantId] then
            deleteObjectIfExists(spawnedHousePlants[plantId])
            spawnedHousePlants[plantId] = nil
        end
        spawnPlantObject(plant, spawnedHousePlants)
    end
end)


RegisterNetEvent('qb-weed:client:pollinationDebugLines', function(lines)
    if type(lines) ~= 'table' then return end
    for _, line in ipairs(lines) do
        print('^5[qb-weed][pollination]^7 ' .. tostring(line))
    end
end)

RegisterCommand('weedplant', function(_, args)
    local plantType = tostring(args[1] or QBWeed.GenericSeedStrain or 'ogkush'):lower()
    if not QBWeed.Plants[plantType] then
        notify('Usage: /weedplant ogkush | amnesia | skunk | ak47 | purplehaze | whitewidow', 'primary', 7500)
        return
    end

    -- Uses the same planting flow as using the inventory item, but lets the server resolve either a strain seed or generic weed_seeds.
    TriggerEvent('qb-weed:client:placePlant', plantType, nil)
end, false)

RegisterCommand('weedreload', function()
    if currentHouse then
        rebuildHousePlants()
    end
    rebuildWorldPlants()
    notify('Weed plants reloaded around you.', 'primary')
end, false)

RegisterCommand('weedrespawn', function()
    local removed = cleanupStackedPlantPropsNearKnownPlants()
    clearHousePlants()
    clearWorldPlants()
    if currentHouse then
        rebuildHousePlants()
    end
    rebuildWorldPlants()
    notify(('Weed props reset. Cleaned %s nearby plant prop(s).'):format(removed), 'primary')
end, false)

RegisterCommand('weedcleanprops', function()
    local removed = cleanupStackedPlantPropsNearKnownPlants()
    clearHousePlants()
    clearWorldPlants()
    if currentHouse then
        rebuildHousePlants()
    end
    rebuildWorldPlants()
    notify(('Removed %s stacked weed prop(s) and rebuilt visible plants.'):format(removed), 'success', 5000)
end, false)

-- HH admin plant-edit commands are registered and permission-checked server-side.
-- The server only asks this client for the selected nearby plant after access is approved.
RegisterNetEvent('qb-weed:client:adminNearestPlantAction', function(action)
    if not closestPlant then
        notify('No weed plant close enough. Stand next to the pot.', 'error', 5000)
        return
    end

    if action == 'ready' then
        TriggerServerEvent('qb-weed:server:adminSetReady', closestPlant.building, closestPlant.plantSort.name, closestPlant.plantStats.plantId)
        return
    end

    if action == 'maxfemale' then
        TriggerServerEvent('qb-weed:server:adminSetMaxFemale', closestPlant.building, closestPlant.plantSort.name, closestPlant.plantStats.plantId)
        return
    end

    if action == 'male' or action == 'female' then
        TriggerServerEvent('qb-weed:server:adminSetGender', closestPlant.building, closestPlant.plantSort.name, closestPlant.plantStats.plantId, action)
    end
end)

RegisterCommand('weedpollinationdebug', function()
    TriggerServerEvent('qb-weed:server:requestPollinationDebug')
end, false)

RegisterCommand('weedpolldebug', function()
    TriggerServerEvent('qb-weed:server:requestPollinationDebug')
end, false)

RegisterCommand('weedpollstatus', function()
    TriggerServerEvent('qb-weed:server:requestPollinationDebug')
end, false)

RegisterCommand('weedpollinate', function()
    TriggerServerEvent('qb-weed:server:manualPollinate')
end, false)

RegisterCommand('weeddebug', function()
    local houseCount = 0
    if currentHouse and housePlants[currentHouse] then
        for _ in pairs(housePlants[currentHouse]) do houseCount = houseCount + 1 end
    end

    local worldCount = 0
    for _ in pairs(worldPlants) do worldCount = worldCount + 1 end

    local spawnedWorldCount = 0
    for _ in pairs(spawnedWorldPlants) do spawnedWorldCount = spawnedWorldCount + 1 end

    local closestText = 'none'
    if closestPlant then
        closestText = ('%s stage=%s/%s progress=%s%% gender=%s pollinated=%s'):format(closestPlant.plantSort.name, tostring(closestPlant.plantStats.stage), tostring(closestPlant.plantStats.highestStage), tostring(closestPlant.plantStats.progress), tostring(closestPlant.plantStats.gender), tostring(closestPlant.plantStats.pollinated))
    end

    notify(('currentHouse=%s | world plants loaded=%s | spawned world props=%s | house plants=%s | closest=%s | run /weeddb for SQL count'):format(tostring(currentHouse), worldCount, spawnedWorldCount, houseCount, closestText), 'primary', 10000)
end, false)

RegisterCommand('weeddb', function()
    local ped = PlayerPedId()
    local plyCoords = GetEntityCoords(ped)
    QBCore.Functions.TriggerCallback('qb-weed:server:getDebugStats', function(stats)
        if not stats then
            notify('No weed DB stats returned. Check server console.', 'error', 7500)
            return
        end

        notify(('SQL plants total=%s | outside=%s | pollinated=%s | null/legacy=%s | near you=%s'):format(stats.total or 0, stats.outside or 0, stats.pollinated or 0, stats.legacy or 0, stats.nearby or 0), 'primary', 10000)

        print('^5[qb-weed][weeddb]^7 Total plants: ' .. tostring(stats.total or 0))
        print('^5[qb-weed][weeddb]^7 Outside plants: ' .. tostring(stats.outside or 0))
        print('^5[qb-weed][weeddb]^7 Null/legacy bucket plants: ' .. tostring(stats.legacy or 0))
        print('^5[qb-weed][weeddb]^7 Nearby plants: ' .. tostring(stats.nearby or 0))
        print('^5[qb-weed][weeddb]^7 Pollinated plants: ' .. tostring(stats.pollinated or 0))
        if stats.last then
            for _, row in ipairs(stats.last) do
                print(('^5[qb-weed][weeddb]^7 id=%s plantid=%s building=%s sort=%s gender=%s stage=%s progress=%s food=%s health=%s pollinated=%s by=%s bySort=%s coords=%s'):format(tostring(row.id), tostring(row.plantid), tostring(row.building), tostring(row.sort), tostring(row.gender), tostring(row.stage), tostring(row.progress), tostring(row.food), tostring(row.health), tostring(row.pollinated), tostring(row.pollinated_by), tostring(row.pollinated_sort), tostring(row.coords)))
            end
        end
    end, { x = plyCoords.x, y = plyCoords.y, z = plyCoords.z })
end, false)

RegisterNetEvent('qb-weed:client:placePlant', function(plantType, item)
    if plantingBusy then return end
    debugPrint(('placePlant client event fired plantType=%s item=%s'):format(tostring(plantType), item and tostring(item.name) or 'nil'))

    if not QBWeed.Plants[plantType] then
        notify(Lang:t('error.cant_place_here'), 'error')
        return
    end

    if not currentHouse and not QBWeed.GrowAnywhere then
        notify(Lang:t('error.not_safe_here'), 'error', 3500)
        return
    end

    local ped = PlayerPedId()
    if QBWeed.DisablePlantingInVehicle and IsPedInAnyVehicle(ped, false) then
        notify(Lang:t('error.must_be_on_foot'), 'error', 3500)
        return
    end

    local plantCoords = GetOffsetFromEntityInWorldCoords(ped, 0.0, 0.75, 0.0)

    if not currentHouse and QBWeed.RequireGroundCheck then
        local foundGround, groundZ = GetGroundZFor_3dCoord(plantCoords.x, plantCoords.y, plantCoords.z + 2.0, false)
        if foundGround then
            plantCoords = vector3(plantCoords.x, plantCoords.y, groundZ)
        end
    end

    local plantCoordTable = { x = plantCoords.x, y = plantCoords.y, z = plantCoords.z }
    if isTooCloseToExistingPlant(plantCoordTable) then
        notify(Lang:t('error.too_close_to_another_plant'), 'error', 3500)
        return
    end

    plantingBusy = true
    LocalPlayer.state:set('inv_busy', true, true)

    QBCore.Functions.Progressbar('plant_weed_plant', Lang:t('text.planting'), 8000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'amb@world_human_gardener_plant@male@base',
        anim = 'base',
        flags = 16,
    }, {}, {}, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        plantingBusy = false

        local building = currentHouse or OUTSIDE_BUILDING
        TriggerServerEvent('qb-weed:server:placePlant', json.encode(plantCoordTable), plantType, building, item and item.slot or false, item and item.name or false)
        -- Server also pushes a refresh after the SQL insert. This local retry catches slow callbacks/resource timing.
        SetTimeout(1500, function()
            TriggerEvent('qb-weed:client:forcePlantRefresh', building)
        end)
    end, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        plantingBusy = false
        notify(Lang:t('error.process_canceled'), 'error')
    end)
end)


RegisterNetEvent('qb-weed:client:rollJoint', function(paperItem)
    local rolling = QBWeed.Rolling or {}
    if rolling.Enabled == false then
        notify('Joint rolling is disabled.', 'error')
        return
    end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        notify('Step out of the vehicle before rolling a joint.', 'error', 3500)
        return
    end

    LocalPlayer.state:set('inv_busy', true, true)
    QBCore.Functions.Progressbar('hh_roll_joint', 'Rolling joint...', tonumber(rolling.RollTime) or 5000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'mp_arresting',
        anim = 'a_uncuff',
        flags = 16,
    }, {}, {}, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        TriggerServerEvent('qb-weed:server:rollJoint', paperItem or rolling.PaperItem or 'rolling_paper')
    end, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        notify(Lang:t('error.process_canceled'), 'error')
    end)
end)

RegisterCommand('rolljoint', function()
    TriggerEvent('qb-weed:client:rollJoint', (QBWeed.Rolling and QBWeed.Rolling.PaperItem) or 'rolling_paper')
end, false)

local function startFeedingClosestPlant(fertilizerItem)
    local plantData = findClosestPlant()
    if not plantData then
        return false
    end

    if plantData.plantStats.food >= 100 then
        notify(Lang:t('error.not_need_nutrition'), 'error', 3500)
        return true
    end

    local ped = PlayerPedId()
    LocalPlayer.state:set('inv_busy', true, true)
    QBCore.Functions.Progressbar('feed_weed_plant', Lang:t('text.feeding_plant'), math.random(4000, 8000), false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'timetable@gardener@filling_can',
        anim = 'gar_ig_5_filling_can',
        flags = 16,
    }, {}, {}, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        local newFood = math.random(40, 60)
        TriggerServerEvent('qb-weed:server:foodPlant', plantData.building, newFood, plantData.plantSort.name, plantData.plantStats.plantId, fertilizerItem or 'weed_nutrition')
    end, function()
        ClearPedTasks(ped)
        LocalPlayer.state:set('inv_busy', false, true)
        notify(Lang:t('error.process_canceled'), 'error')
    end)

    return true
end

RegisterNetEvent('qb-weed:client:foodPlant', function(fertilizerItem)
    -- HH v8: outside plants can be inside a pot, so 1.0 distance was too strict.
    -- Try once, refresh nearby world plants, then try again before showing the error.
    if startFeedingClosestPlant(fertilizerItem) then return end

    if QBWeed.GrowAnywhere then
        rebuildWorldPlants()
        SetTimeout(750, function()
            if not startFeedingClosestPlant(fertilizerItem) then
                notify('Move closer to the weed plant/pot and try again.', 'error', 3500)
            end
        end)
    else
        notify(Lang:t('error.cant_place_here'), 'error')
    end
end)

CreateThread(function()
    Wait(2500)
    if QBWeed.GrowAnywhere then
        rebuildWorldPlants()
    end

    while true do
        Wait(WORLD_REFRESH_MS)
        if QBWeed.GrowAnywhere then
            rebuildWorldPlants()
        end
    end
end)


CreateThread(function()
    Wait(2000)
    spawnSeedDealer()

    while true do
        local dealer = getDealerConfig()
        if dealer.Enabled and (not dealer.UseTarget or GetResourceState('qb-target') ~= 'started') and isNearDealer() then
            Wait(0)
            local coords = getDealerCoords()
            if coords then
                drawText3Ds(coords.x, coords.y, coords.z + 0.15, '[E] Buy Grow Supplies')
                if IsControlJustPressed(0, 38) then
                    openSeedDealerMenu()
                    Wait(500)
                end
            end
        else
            Wait(500)
        end
    end
end)

CreateThread(function()
    while true do
        closestPlant = findClosestPlant()
        Wait(150)
    end
end)

CreateThread(function()
    while true do
        if closestPlant then
            Wait(0)
            local status = drawPlantInfo(closestPlant)
            if status > 0 and IsControlJustPressed(0, 38) then
                doHarvestOrRemove(closestPlant, status)
            end
        else
            Wait(300)
        end
    end
end)



CreateThread(function()
    Wait(2500)
    setupWeedProcessingTargets()

    while true do
        local wait = 600
        local proc = QBWeed.Processing or {}
        local press = QBWeed.ExtractionPress or {}
        local roll = QBWeed.RollingStation or {}
        local exit = QBWeed.LabExit or {}
        local targetStarted = GetResourceState('qb-target') == 'started'

        local procFallback = proc.FallbackEnabled ~= false and (proc.FallbackEvenWithTarget == true or proc.UseTarget == false or not targetStarted)
        local pressFallback = press.FallbackEnabled ~= false and (press.FallbackEvenWithTarget == true or press.UseTarget == false or not targetStarted)
        local rollFallback = roll.FallbackEnabled ~= false and (roll.FallbackEvenWithTarget == true or roll.UseTarget == false or not targetStarted)
        local exitFallback = exit.FallbackEnabled ~= false and (exit.FallbackEvenWithTarget == true or exit.UseTarget == false or not targetStarted)

        local candidates = {}
        if proc.Enabled ~= false and procFallback and isNearStationClient(proc) then candidates[#candidates + 1] = { station = proc, action = openProcessingMenu, text = proc.DrawText or '[E] Break Down 1oz Weed Bags' } end
        if press.Enabled ~= false and pressFallback and isNearStationClient(press) then candidates[#candidates + 1] = { station = press, action = openExtractionPressMenu, text = press.DrawText or '[E] Use Extraction Press' } end
        if roll.Enabled ~= false and rollFallback and isNearStationClient(roll) then candidates[#candidates + 1] = { station = roll, action = openRollingStation, text = roll.DrawText or '[E] Use Rolling Station' } end
        if exit.Enabled ~= false and exitFallback and isNearStationClient(exit) then candidates[#candidates + 1] = { station = exit, action = exitWeedLab, text = exit.DrawText or '[E] Exit Weed Processing Lab' } end

        if #candidates > 0 then
            wait = 0
            table.sort(candidates, function(a, b) return getStationDistanceClient(a.station) < getStationDistanceClient(b.station) end)
            local selected = candidates[1]
            local c = getStationCoords(selected.station)
            drawText3Ds(c.x, c.y, c.z + 0.15, selected.text)
            if stationControlPressed(selected.station) then
                selected.action()
                Wait(650)
            end
        end

        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearHousePlants()
    clearWorldPlants()
    cleanupSeedDealer()
end)
