local QBCore = exports['qb-core']:GetCoreObject()
local robberyActive = false
local robberyPed = nil
local currentRobberyLocation = nil
local robberyProgress = 0

-- ==============================
-- Utility Functions
-- ==============================
function DrawText3D(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry("STRING")
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    local factor = (string.len(text)) / 370
    DrawRect(0.0, 0.0 + 0.0125, 0.017 + factor, 0.03, 0, 0, 0, 75)
    ClearDrawOrigin()
end

function HasRequiredItems()
    local hasWeapon = false
    local currentWeapon = GetSelectedPedWeapon(PlayerPedId())
    if currentWeapon ~= `WEAPON_UNARMED` and currentWeapon ~= 0 then
        hasWeapon = true
    end
    return hasWeapon
end

local function GetOrderPricePerUnit()
    if Config.OrderSettings and Config.OrderSettings.orderOptions and Config.OrderSettings.orderOptions[1] then
        local first = Config.OrderSettings.orderOptions[1]
        local qty = tonumber(first.quantity) or 0
        local price = tonumber(first.price) or 0
        if qty > 0 and price >= 0 then
            return math.floor(price / qty)
        end
    end
    return 30
end

local function GetShopPurchasePricePerUnit()
    return tonumber(Config.OrderSettings and Config.OrderSettings.shopPurchasePricePerUnit) or 10
end

local function GetProductsForLocationType(locationType)
    local catalog = Config.ProductCatalog and Config.ProductCatalog[locationType]
    local items = {}
    if type(catalog) == "table" then
        for _, item in ipairs(catalog) do
            if item and item.name and item.label then
                items[#items + 1] = { name = item.name, label = item.label }
            end
        end
    end
    return items
end

local function GetConfiguredItemLabel(itemName)
    local key = tostring(itemName or "")
    if Config.ProductCatalog then
        for _, catalog in pairs(Config.ProductCatalog) do
            if type(catalog) == "table" then
                for _, item in ipairs(catalog) do
                    if item and item.name == key then
                        return item.label or key
                    end
                end
            end
        end
    end
    return key ~= "" and key or "Supplies"
end

local function PromptForQuantity(itemLabel, maxQuantity)
    AddTextEntry('FMMC_KEY_TIP1', ('Enter quantity for %s (1-%d)'):format(itemLabel, maxQuantity))
    DisplayOnscreenKeyboard(1, 'FMMC_KEY_TIP1', '', '', '', '', '', 8)

    while UpdateOnscreenKeyboard() == 0 do
        Wait(0)
    end

    if UpdateOnscreenKeyboard() ~= 1 then
        return nil
    end

    local result = GetOnscreenKeyboardResult()
    if not result then return nil end

    local quantity = tonumber(result)
    if not quantity then return nil end

    quantity = math.floor(quantity)
    if quantity < 1 or quantity > maxQuantity then return nil end

    return quantity
end

-- ==============================
-- Robbery Interaction
-- ==============================
function StartRobberyProgress()
    local ped = PlayerPedId()
    print("[DEBUG] CLIENT: Starting progress bar with duration:", Config.ProgressBars.robbery.duration)
    QBCore.Functions.Progressbar("rob_store", Lang:t("progress_robbery"), Config.ProgressBars.robbery.duration, false, true, {
        disableMovement = Config.ProgressBars.robbery.disable.move,
        disableCarMovement = Config.ProgressBars.robbery.disable.car,
        disableCombat = Config.ProgressBars.robbery.disable.combat,
    }, {
        animDict = Config.ProgressBars.robbery.anim.dict,
        anim = Config.ProgressBars.robbery.anim.clip,
        flags = 16,
    }, {}, {}, function() -- Done
        print("[DEBUG] CLIENT: Progress bar completed successfully")
        robberyActive = false
        ClearPedTasks(ped)
        TriggerServerEvent('hd_chemical_robbery:server:completeRobbery', currentRobberyLocation)
    end, function() -- Cancel
        print("[DEBUG] CLIENT: Progress bar cancelled")
        robberyActive = false
        ClearPedTasks(ped)
        QBCore.Functions.Notify(Lang:t("robbery_cancelled"), "error")
    end)
end

function HandleRobberyInteraction(location)
    if robberyActive then
        QBCore.Functions.Notify(Lang:t("error_store_occupied"), "error")
        return
    end
    if not HasRequiredItems() then
        QBCore.Functions.Notify(Lang:t("not_enough_items"), "error")
        return
    end
    print("[DEBUG] Triggering startRobbery for location:", location.id)
    TriggerServerEvent('hd_chemical_robbery:server:startRobbery', location.id)
end

RegisterNetEvent('hd_chemical_robbery:client:startRobbery', function(location)
    print("[DEBUG] CLIENT: Received startRobbery event for location:", location.id)
    robberyActive = true
    currentRobberyLocation = location

    local pedCoords = vector3(location.coords.x, location.coords.y, location.coords.z)
    RequestModel(GetHashKey(location.pedModel))
    while not HasModelLoaded(GetHashKey(location.pedModel)) do
        Wait(10)
    end

    robberyPed = CreatePed(5, GetHashKey(location.pedModel), pedCoords, location.pedHeading, false, true)
    SetEntityInvincible(robberyPed, true)
    FreezeEntityPosition(robberyPed, true)
    SetBlockingOfNonTemporaryEvents(robberyPed, true)
    StartRobberyProgress()
end)

RegisterNetEvent('hd_chemical_robbery:client:robberyDenied', function(reason)
    robberyActive = false
    if robberyPed then
        DeleteEntity(robberyPed)
        robberyPed = nil
    end
    if reason == "cooldown" then
        QBCore.Functions.Notify(Lang:t("robbery_cooldown"):format(300), "error")
    elseif reason == "nostock" then
        QBCore.Functions.Notify(Lang:t("store_out_of_stock"), "error")
    end
end)

RegisterNetEvent('hd_chemical_robbery:client:completeRobbery', function(locationId, cashAmount, itemAmount, itemName)
    robberyActive = false
    if robberyPed then
        DeleteEntity(robberyPed)
        robberyPed = nil
    end
    local itemNameLabel = GetConfiguredItemLabel(itemName)
    QBCore.Functions.Notify(Lang:t("robbery_completed"):format(cashAmount, itemAmount, itemNameLabel), "success")
end)

RegisterNetEvent('hd_chemical_robbery:client:alertPolice', function(locationId)
    QBCore.Functions.Notify(Lang:t("police_alerted"), "error")
end)

-- ==============================
-- Order Options (original)
-- ==============================
RegisterNetEvent('hd_chemical_robbery:client:showOrderOptions', function(data)
    local menuItems = {
        { header = data.actionType == "order" and "Customer Order" or "Shop Purchase", isMenuHeader = true },
        { header = "Select Quantity", isMenuHeader = true }
    }

    local items = GetProductsForLocationType(data.locationType)

    if #items == 0 then
        QBCore.Functions.Notify("No products configured for this location.", "error")
        return
    end

    if #items == 1 then
        ShowQuantityOptions(data.locationId, data.locationType, data.actionType, items[1].name, items[1].label)
    else
        for _, item in ipairs(items) do
            table.insert(menuItems, {
                header = item.label,
                txt = "Select " .. item.label .. " for " .. (data.actionType == "order" and "customer order" or "shop purchase"),
                params = {
                    event = "hd_chemical_robbery:client:showQuantityOptions",
                    args = {
                        locationId   = data.locationId,
                        locationType = data.locationType,
                        actionType   = data.actionType,
                        itemType     = item.name,
                        itemLabel    = item.label
                    }
                }
            })
        end
        table.insert(menuItems, { header = "Back",   params = { event = "hd_chemical_robbery:client:showUnifiedMenu", args = data } })
        table.insert(menuItems, { header = "Cancel", params = { event = "qb-menu:closeMenu" } })
        exports['qb-menu']:openMenu(menuItems)
    end
end)

RegisterNetEvent('hd_chemical_robbery:client:showQuantityOptions', function(data)
    ShowQuantityOptions(data.locationId, data.locationType, data.actionType, data.itemType, data.itemLabel)
end)

function ShowQuantityOptions(locationId, locationType, actionType, itemType, itemLabel)
    local maxQuantity  = tonumber(Config.OrderSettings and Config.OrderSettings.maxCustomQuantity) or 5000
    local quantity     = PromptForQuantity(itemLabel, maxQuantity)
    if not quantity then
        QBCore.Functions.Notify(("Invalid quantity. Enter a number between 1 and %d."):format(maxQuantity), "error")
        return
    end

    local pricePerUnit = actionType == "order" and GetOrderPricePerUnit() or GetShopPurchasePricePerUnit()
    local totalPrice   = quantity * pricePerUnit

    local menuItems = {
        { header = "Quantity Selection",                                  isMenuHeader = true },
        { header = "Review " .. itemLabel .. " Quantity",                 isMenuHeader = true },
        { header = "Quantity: "    .. quantity,                           isMenuHeader = true },
        { header = "Unit Price: $" .. pricePerUnit,                       isMenuHeader = true },
        { header = "Total Price: $" .. totalPrice,                        isMenuHeader = true },
        {
            header = "Confirm Quantity",
            txt    = "Continue with this order",
            params = {
                event = "hd_chemical_robbery:client:confirmInteraction",
                args  = {
                    locationId   = locationId,
                    actionType   = actionType,
                    itemType     = itemType,
                    itemLabel    = itemLabel,
                    quantity     = quantity,
                    price        = totalPrice
                }
            }
        },
        { header = "Back",   params = { event = "hd_chemical_robbery:client:showOrderOptions", args = { locationId = locationId, locationType = locationType, actionType = actionType } } },
        { header = "Cancel", params = { event = "qb-menu:closeMenu" } }
    }
    exports['qb-menu']:openMenu(menuItems)
end

RegisterNetEvent('hd_chemical_robbery:client:showUnifiedMenu', function(data)
    for _, loc in ipairs(Config.InteractionLocations) do
        if loc.id == data.locationId then
            HandleUnifiedInteraction(loc)
            return
        end
    end
end)

RegisterNetEvent('hd_chemical_robbery:client:confirmInteraction', function(data)
    local location = nil
    for _, loc in ipairs(Config.InteractionLocations) do
        if loc.id == data.locationId then
            location = loc
            break
        end
    end
    if not location then return end

    local actionText = data.actionType == "order" and "Customer Order" or "Shop Purchase"
    local menuItems = {
        { header = "Confirm " .. actionText,                  isMenuHeader = true },
        { header = actionText .. " Details",                  isMenuHeader = true },
        { header = "Item: "           .. data.itemLabel,      isMenuHeader = true },
        { header = "Quantity: "       .. data.quantity,        isMenuHeader = true },
        { header = "Total Price: $"   .. data.price,           isMenuHeader = true },
        { header = "Confirm " .. actionText, params = { event = "hd_chemical_robbery:client:sendUnifiedInteractionToServer", args = data } },
        { header = "Cancel",                 params = { event = "qb-menu:closeMenu" } }
    }
    exports['qb-menu']:openMenu(menuItems)
end)

RegisterNetEvent('hd_chemical_robbery:client:sendUnifiedInteractionToServer', function(data)
    print("[DEBUG] Sending unified interaction to server:", json.encode(data))
    TriggerServerEvent('hd_chemical_robbery:server:unifiedInteraction', data)
end)


-- ==============================
-- Optional Trash Search: LSD supplies
-- ==============================
local trashSearchBusy = false
local trashTargetRegistered = false

local function GetTrashConfig()
    return Config.TrashSearch or {}
end

local function SearchTrashForSupplies(entity)
    local cfg = GetTrashConfig()
    if cfg.enabled ~= true then return end
    if trashSearchBusy then
        QBCore.Functions.Notify("You are already searching.", "error")
        return
    end

    trashSearchBusy = true
    local duration = tonumber(cfg.searchTimeMs) or 6500
    QBCore.Functions.Progressbar("hh_search_trash_lsd", "Searching trash...", duration, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableCombat = true,
    }, {
        animDict = "amb@prop_human_bum_bin@base",
        anim = "base",
        flags = 49,
    }, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        trashSearchBusy = false
        local coords = GetEntityCoords(entity or PlayerPedId())
        TriggerServerEvent('hd_chemical_robbery:server:searchTrashForLsdSupplies', { x = coords.x, y = coords.y, z = coords.z })
    end, function()
        ClearPedTasks(PlayerPedId())
        trashSearchBusy = false
        QBCore.Functions.Notify("Search cancelled.", "error")
    end)
end

CreateThread(function()
    Wait(1500)
    local cfg = GetTrashConfig()
    if cfg.enabled ~= true then return end

    if GetResourceState('qb-target') == 'started' and type(cfg.models) == "table" then
        exports['qb-target']:AddTargetModel(cfg.models, {
            options = {
                {
                    icon = "fas fa-trash",
                    label = "Search Trash",
                    action = function(entity)
                        SearchTrashForSupplies(entity)
                    end
                }
            },
            distance = 1.8
        })
        trashTargetRegistered = true
        print("^2[HH Chemical Robbery]^7 Trash search target registered for LSD supplies.")
    end
end)

-- Fallback E-search for servers without qb-target or for awkward target misses.
CreateThread(function()
    Wait(2000)
    local cfg = GetTrashConfig()
    if cfg.enabled ~= true then return end
    if cfg.requireQbTarget == true and trashTargetRegistered then return end

    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local closestEntity, closestDist = nil, 2.0

        if type(cfg.models) == "table" then
            for _, model in ipairs(cfg.models) do
                local entity = GetClosestObjectOfType(coords.x, coords.y, coords.z, 1.8, model, false, false, false)
                if entity and entity ~= 0 then
                    local dist = #(coords - GetEntityCoords(entity))
                    if dist < closestDist then
                        closestEntity, closestDist = entity, dist
                    end
                end
            end
        end

        if closestEntity then
            sleep = 0
            local eCoords = GetEntityCoords(closestEntity)
            DrawText3D(eCoords.x, eCoords.y, eCoords.z + 1.0, "Press ~g~E~w~ to search trash")
            if IsControlJustPressed(0, 38) then
                SearchTrashForSupplies(closestEntity)
            end
        end

        Wait(sleep)
    end
end)

-- ==============================
-- Main Thread: Proximity Interaction
-- ==============================
Citizen.CreateThread(function()
    while true do
        local sleep  = 1000
        local ped    = PlayerPedId()
        local coords = GetEntityCoords(ped)

        -- Robbery locations
        for _, location in ipairs(Config.RobberyLocations) do
            local dist = #(coords - vector3(location.coords.x, location.coords.y, location.coords.z))
            if dist < 2.0 then
                sleep = 0
                DrawText3D(location.coords.x, location.coords.y, location.coords.z + 0.3, Lang:t("press_to_rob"))
                if IsControlJustPressed(0, 38) then
                    HandleRobberyInteraction(location)
                end
            end
        end

        -- Unified (business) interaction locations
        for _, location in ipairs(Config.InteractionLocations) do
            local dist = #(coords - vector3(location.coords.x, location.coords.y, location.coords.z))
            if dist < 2.0 then
                sleep = 0
                DrawText3D(location.coords.x, location.coords.y, location.coords.z + 0.3, "Press ~g~E~w~ for " .. location.locationName .. " Menu")
                if IsControlJustPressed(0, 38) then
                    HandleUnifiedInteraction(location)
                end
            end
        end

        Wait(sleep)
    end
end)

-- ============================================================================
-- Player-Owned Business System
-- ============================================================================

function HandleUnifiedInteraction(location)
    QBCore.Functions.TriggerCallback('hd_chemical_robbery:server:getBusinessDetails', function(details)
        if not details then
            QBCore.Functions.Notify("Could not load business info.", "error")
            return
        end

        local menuItems = {
            { header = location.locationName .. " Menu", isMenuHeader = true }
        }

        -- ── NOT OWNED ─────────────────────────────────────────────────────────
        if not details.isOwned then
            table.insert(menuItems, {
                header = "Buy Business ($700,000)",
                txt    = "Purchase this store and run it as your own business",
                params = {
                    event = "hd_chemical_robbery:client:purchaseBusiness",
                    args  = { locationId = location.id }
                }
            })
            table.insert(menuItems, { header = "Cancel", params = { event = "qb-menu:closeMenu" } })
            exports['qb-menu']:openMenu(menuItems)
            return
        end

        -- ── Not an employee or owner ───────────────────────────────────────────
        if not details.isPlayerOwner and not details.isPlayerStaff then
            QBCore.Functions.Notify("This store is privately owned. You are not an employee here.", "error")
            return
        end

        -- ── Employee / Owner menu ─────────────────────────────────────────────
        table.insert(menuItems, {
            header = "Place Customer Order",
            txt    = "Sell stock directly to a customer",
            params = {
                event = "hd_chemical_robbery:client:showOrderOptions",
                args  = { locationId = location.id, locationType = location.locationType, actionType = "order" }
            }
        })

        table.insert(menuItems, {
            header = "Order Store Stock",
            txt    = "Restock the store's supply",
            params = {
                event = "hd_chemical_robbery:client:showOrderOptions",
                args  = { locationId = location.id, locationType = location.locationType, actionType = "shop_purchase" }
            }
        })

        local dutyLabel = details.playerJobDuty and "Sign Off Duty" or "Sign On Duty"
        local dutyDesc  = details.playerJobDuty and "Clock out for the day" or "Clock in and go on duty"
        table.insert(menuItems, {
            header = dutyLabel,
            txt    = dutyDesc,
            params = { event = "hd_chemical_robbery:client:toggleDuty", args = { locationId = location.id } }
        })

        -- Owner-only: employee management
        if details.isPlayerOwner then
            table.insert(menuItems, {
                header = "Manage Employees",
                txt    = "Hire, fire, or set ranks for your staff",
                params = { event = "hd_chemical_robbery:client:openManageEmployees", args = { locationId = location.id } }
            })
        end

        table.insert(menuItems, { header = "Cancel", params = { event = "qb-menu:closeMenu" } })
        exports['qb-menu']:openMenu(menuItems)
    end, location.id)
end

-- ─── Purchase ──────────────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:purchaseBusiness', function(data)
    local locationId = data and data.locationId
    if not locationId then return end
    TriggerServerEvent('hd_chemical_robbery:server:purchaseBusiness', locationId)
end)

-- ─── Toggle duty ───────────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:toggleDuty', function(data)
    local locationId = data and data.locationId
    if not locationId then return end
    TriggerServerEvent('hd_chemical_robbery:server:toggleDuty', locationId)
end)

-- ─── Back helper ───────────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:showUnifiedMenuBack', function(data)
    for _, loc in ipairs(Config.InteractionLocations) do
        if loc.id == data.locationId then
            HandleUnifiedInteraction(loc)
            return
        end
    end
end)

-- ─── Manage Employees sub-menu ─────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:openManageEmployees', function(data)
    local locationId = data and data.locationId
    if not locationId then return end
    exports['qb-menu']:openMenu({
        { header = "Employee Management", isMenuHeader = true },
        {
            header = "Hire Employee",
            txt    = "Choose an online player to hire",
            params = { event = "hd_chemical_robbery:client:openHirePicker", args = { locationId = locationId } }
        },
        {
            header = "Fire Employee",
            txt    = "Choose an online player to fire",
            params = { event = "hd_chemical_robbery:client:openFirePicker", args = { locationId = locationId } }
        },
        {
            header = "Set Employee Rank",
            txt    = "Change a player's job grade",
            params = { event = "hd_chemical_robbery:client:openRankPicker", args = { locationId = locationId } }
        },
        {
            header = "< Back",
            params = { event = "hd_chemical_robbery:client:showUnifiedMenuBack", args = { locationId = locationId } }
        }
    })
end)

-- ─── HIRE: player list ─────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:openHirePicker', function(data)
    local locationId = data and data.locationId
    if not locationId then return end

    QBCore.Functions.TriggerCallback('hd_chemical_robbery:server:getOnlinePlayers', function(players)
        if not players or #players == 0 then
            QBCore.Functions.Notify("No players are currently online.", "error")
            return
        end
        local menuItems = { { header = "Hire – Select Player", isMenuHeader = true } }
        for _, p in ipairs(players) do
            table.insert(menuItems, {
                header = p.name,
                txt    = "Server ID: " .. tostring(p.serverId),
                params = {
                    event = "hd_chemical_robbery:client:hireGradePicker",
                    args  = { locationId = locationId, targetServerId = p.serverId, targetName = p.name }
                }
            })
        end
        table.insert(menuItems, {
            header = "< Back",
            params = { event = "hd_chemical_robbery:client:openManageEmployees", args = { locationId = locationId } }
        })
        exports['qb-menu']:openMenu(menuItems)
    end)
end)

-- ─── HIRE: grade picker ────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:hireGradePicker', function(data)
    local locationId     = data and data.locationId
    local targetServerId = data and data.targetServerId
    local targetName     = data and data.targetName or "Unknown"
    if not locationId or not targetServerId then return end
    exports['qb-menu']:openMenu({
        { header = "Hire " .. targetName .. " – Choose Grade", isMenuHeader = true },
        { header = "Grade 1 – Staff",        txt = "Standard employee",
          params = { event = "hd_chemical_robbery:client:confirmHire", args = { locationId = locationId, targetServerId = targetServerId, grade = 1 } } },
        { header = "Grade 2 – Senior Staff", txt = "Senior employee",
          params = { event = "hd_chemical_robbery:client:confirmHire", args = { locationId = locationId, targetServerId = targetServerId, grade = 2 } } },
        { header = "Grade 3 – Manager",      txt = "Store manager",
          params = { event = "hd_chemical_robbery:client:confirmHire", args = { locationId = locationId, targetServerId = targetServerId, grade = 3 } } },
        { header = "< Back",
          params = { event = "hd_chemical_robbery:client:openHirePicker", args = { locationId = locationId } } }
    })
end)

RegisterNetEvent('hd_chemical_robbery:client:confirmHire', function(data)
    if not data or not data.locationId or not data.targetServerId or not data.grade then return end
    TriggerServerEvent('hd_chemical_robbery:server:hireEmployee', data.locationId, data.targetServerId, data.grade)
    Wait(300)
    TriggerEvent('hd_chemical_robbery:client:openManageEmployees', { locationId = data.locationId })
end)

-- ─── FIRE: player list ─────────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:openFirePicker', function(data)
    local locationId = data and data.locationId
    if not locationId then return end

    QBCore.Functions.TriggerCallback('hd_chemical_robbery:server:getOnlinePlayers', function(players)
        if not players or #players == 0 then
            QBCore.Functions.Notify("No players are currently online.", "error")
            return
        end
        local menuItems = { { header = "Fire – Select Player", isMenuHeader = true } }
        for _, p in ipairs(players) do
            table.insert(menuItems, {
                header = p.name,
                txt    = "Server ID: " .. tostring(p.serverId),
                params = {
                    event = "hd_chemical_robbery:client:confirmFire",
                    args  = { locationId = locationId, identifier = p.citizenid, targetName = p.name }
                }
            })
        end
        table.insert(menuItems, {
            header = "< Back",
            params = { event = "hd_chemical_robbery:client:openManageEmployees", args = { locationId = locationId } }
        })
        exports['qb-menu']:openMenu(menuItems)
    end)
end)

RegisterNetEvent('hd_chemical_robbery:client:confirmFire', function(data)
    if not data or not data.locationId or not data.identifier then return end
    TriggerServerEvent('hd_chemical_robbery:server:fireEmployee', data.locationId, data.identifier)
    Wait(300)
    TriggerEvent('hd_chemical_robbery:client:openManageEmployees', { locationId = data.locationId })
end)

-- ─── SET RANK: player list ─────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:openRankPicker', function(data)
    local locationId = data and data.locationId
    if not locationId then return end

    QBCore.Functions.TriggerCallback('hd_chemical_robbery:server:getOnlinePlayers', function(players)
        if not players or #players == 0 then
            QBCore.Functions.Notify("No players are currently online.", "error")
            return
        end
        local menuItems = { { header = "Set Rank – Select Player", isMenuHeader = true } }
        for _, p in ipairs(players) do
            table.insert(menuItems, {
                header = p.name,
                txt    = "Server ID: " .. tostring(p.serverId),
                params = {
                    event = "hd_chemical_robbery:client:rankGradePicker",
                    args  = { locationId = locationId, identifier = p.citizenid, targetName = p.name }
                }
            })
        end
        table.insert(menuItems, {
            header = "< Back",
            params = { event = "hd_chemical_robbery:client:openManageEmployees", args = { locationId = locationId } }
        })
        exports['qb-menu']:openMenu(menuItems)
    end)
end)

-- ─── SET RANK: grade picker ────────────────────────────────────────────────
RegisterNetEvent('hd_chemical_robbery:client:rankGradePicker', function(data)
    local locationId = data and data.locationId
    local identifier = data and data.identifier
    local targetName = data and data.targetName or "Unknown"
    if not locationId or not identifier then return end
    exports['qb-menu']:openMenu({
        { header = "Set Rank for " .. targetName, isMenuHeader = true },
        { header = "Grade 1 – Staff",
          params = { event = "hd_chemical_robbery:client:confirmRank", args = { locationId = locationId, identifier = identifier, grade = 1 } } },
        { header = "Grade 2 – Senior Staff",
          params = { event = "hd_chemical_robbery:client:confirmRank", args = { locationId = locationId, identifier = identifier, grade = 2 } } },
        { header = "Grade 3 – Manager",
          params = { event = "hd_chemical_robbery:client:confirmRank", args = { locationId = locationId, identifier = identifier, grade = 3 } } },
        { header = "< Back",
          params = { event = "hd_chemical_robbery:client:openRankPicker", args = { locationId = locationId } } }
    })
end)

RegisterNetEvent('hd_chemical_robbery:client:confirmRank', function(data)
    if not data or not data.locationId or not data.identifier or not data.grade then return end
    TriggerServerEvent('hd_chemical_robbery:server:setEmployeeGrade', data.locationId, data.identifier, data.grade)
    Wait(300)
    TriggerEvent('hd_chemical_robbery:client:openManageEmployees', { locationId = data.locationId })
end)


-- ============================================================================
-- Supply Run System
-- ============================================================================
local activeSupplyRun = false
local supplyRunState = "none" -- none, going_to_pickup, going_to_dropoff
local supplyVehicle = nil
local supplyBlip = nil
local currentRunLocationId = nil
local supplyConfig = nil

local function CreateSupplyBlip(coords, label, color)
    if supplyBlip then RemoveBlip(supplyBlip) end
    supplyBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(supplyBlip, 478)
    SetBlipColour(supplyBlip, color)
    SetBlipScale(supplyBlip, 0.8)
    SetBlipRoute(supplyBlip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(label)
    EndTextCommandSetBlipName(supplyBlip)
end

RegisterNetEvent('hd_chemical_robbery:client:startSupplyRun', function(locationId)
    if activeSupplyRun then
        QBCore.Functions.Notify("You are already on a supply run!", "error")
        return
    end
    
    supplyConfig = Config.SupplyRuns and Config.SupplyRuns[locationId]
    if not supplyConfig then
        QBCore.Functions.Notify("No supply run configuration for this location.", "error")
        return
    end

    local vehicleModel = Config.SupplyRuns.vehicleModel or "burrito"
    QBCore.Functions.SpawnVehicle(vehicleModel, function(veh)
        supplyVehicle = veh
        SetEntityHeading(veh, supplyConfig.spawnCoords.w)
        exports['LegacyFuel']:SetFuel(veh, 100.0)
        SetVehicleNumberPlateText(veh, "SUPPLY")
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
        TriggerEvent("vehiclekeys:client:SetOwner", QBCore.Functions.GetPlate(veh))
        SetVehicleEngineOn(veh, true, true, false)
        
        activeSupplyRun = true
        supplyRunState = "going_to_pickup"
        currentRunLocationId = locationId
        
        CreateSupplyBlip(supplyConfig.pickupCoords, "Supply Pickup", 5)
        QBCore.Functions.Notify("Drive to the pickup location to collect the supplies.", "primary", 7500)
        
        -- Main Loop for Supply Run
        CreateThread(function()
            while activeSupplyRun do
                local sleep = 1000
                local ped = PlayerPedId()
                local coords = GetEntityCoords(ped)
                local inVeh = GetVehiclePedIsIn(ped, false) == supplyVehicle
                
                if supplyRunState == "going_to_pickup" then
                    local dist = #(coords - supplyConfig.pickupCoords)
                    if dist < 10.0 then
                        sleep = 0
                        DrawMarker(2, supplyConfig.pickupCoords.x, supplyConfig.pickupCoords.y, supplyConfig.pickupCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.3, 0.2, 255, 255, 255, 255, false, false, false, true, false, false, false)
                        if dist < 3.0 then
                            if inVeh then
                                DrawText3D(supplyConfig.pickupCoords.x, supplyConfig.pickupCoords.y, supplyConfig.pickupCoords.z + 0.5, "Press ~g~E~w~ to Load Supplies")
                                if IsControlJustPressed(0, 38) then
                                    supplyRunState = "loading"
                                    QBCore.Functions.Progressbar("load_supplies", "Loading Supplies...", 5000, false, true, {
                                        disableMovement = true, disableCarMovement = true, disableCombat = true,
                                    }, {}, {}, {}, function() -- Done
                                        supplyRunState = "going_to_dropoff"
                                        CreateSupplyBlip(supplyConfig.dropoffCoords, "Supply Dropoff", 2)
                                        QBCore.Functions.Notify("Supplies loaded. Drive back to the store to unload.", "success", 7500)
                                    end, function() -- Cancel
                                        supplyRunState = "going_to_pickup"
                                        QBCore.Functions.Notify("Loading cancelled.", "error")
                                    end)
                                end
                            else
                                DrawText3D(supplyConfig.pickupCoords.x, supplyConfig.pickupCoords.y, supplyConfig.pickupCoords.z + 0.5, "Get in the supply van to load")
                            end
                        end
                    end
                elseif supplyRunState == "going_to_dropoff" then
                    local dist = #(coords - supplyConfig.dropoffCoords)
                    if dist < 10.0 then
                        sleep = 0
                        DrawMarker(2, supplyConfig.dropoffCoords.x, supplyConfig.dropoffCoords.y, supplyConfig.dropoffCoords.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.3, 0.3, 0.2, 255, 255, 255, 255, false, false, false, true, false, false, false)
                        if dist < 3.0 then
                            if inVeh then
                                DrawText3D(supplyConfig.dropoffCoords.x, supplyConfig.dropoffCoords.y, supplyConfig.dropoffCoords.z + 0.5, "Press ~g~E~w~ to Unload Supplies")
                                if IsControlJustPressed(0, 38) then
                                    supplyRunState = "unloading"
                                    QBCore.Functions.Progressbar("unload_supplies", "Unloading Supplies...", 5000, false, true, {
                                        disableMovement = true, disableCarMovement = true, disableCombat = true,
                                    }, {}, {}, {}, function() -- Done
                                        -- Finish run
                                        TriggerServerEvent('hd_chemical_robbery:server:finishSupplyRun')
                                        if supplyBlip then RemoveBlip(supplyBlip) end
                                        QBCore.Functions.DeleteVehicle(supplyVehicle)
                                        activeSupplyRun = false
                                        supplyRunState = "none"
                                    end, function() -- Cancel
                                        supplyRunState = "going_to_dropoff"
                                        QBCore.Functions.Notify("Unloading cancelled.", "error")
                                    end)
                                end
                            else
                                DrawText3D(supplyConfig.dropoffCoords.x, supplyConfig.dropoffCoords.y, supplyConfig.dropoffCoords.z + 0.5, "Get in the supply van to unload")
                            end
                        end
                    end
                end
                
                Wait(sleep)
            end
        end)
    end, supplyConfig.spawnCoords, true)
end)
