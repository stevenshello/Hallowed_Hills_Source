local QBCore = exports['qb-core']:GetCoreObject()

local fishingBusy = false
local traderPed = nil
local traderBlip = nil

local function debugPrint(msg)
    if Config.Debug then
        print(('[HH_fishing][client] %s'):format(tostring(msg)))
    end
end

local function notify(msg, typ, dur)
    QBCore.Functions.Notify(msg, typ or 'primary', dur or 3500)
end

local function isNearWater()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)

    if IsEntityInWater(ped) then
        return true
    end

    -- Check around the player, not only directly under their feet. Shore fishing often fails direct water height checks.
    local offsets = {
        vector3(0.0, 0.0, 0.0),
        vector3(2.0, 0.0, 0.0),
        vector3(-2.0, 0.0, 0.0),
        vector3(0.0, 2.0, 0.0),
        vector3(0.0, -2.0, 0.0),
        vector3(4.0, 0.0, 0.0),
        vector3(-4.0, 0.0, 0.0),
        vector3(0.0, 4.0, 0.0),
        vector3(0.0, -4.0, 0.0)
    }

    for i = 1, #offsets do
        local p = coords + offsets[i]
        local found = GetWaterHeight(p.x, p.y, p.z)
        if found then
            return true
        end
    end

    return false
end

local function doSkillCheck()
    local mg = (Config.Fishing and Config.Fishing.minigame) or {}
    if mg.enabled ~= true then
        return true
    end

    if mg.useOxSkillCheck and GetResourceState('ox_lib') == 'started' and lib and lib.skillCheck then
        local ok = lib.skillCheck(mg.difficulty or { 'easy' }, mg.keys or { 'e' })
        debugPrint(('skillCheck result=%s'):format(tostring(ok)))
        return ok == true
    end

    local chance = tonumber(mg.fallbackSuccessChance) or 90
    chance = math.max(5, math.min(100, chance))
    local ok = math.random(1, 100) <= chance
    debugPrint(('fallback skill result=%s chance=%s'):format(tostring(ok), tostring(chance)))
    return ok
end

local function doCastProgress()
    local minMs = tonumber((Config.Fishing and Config.Fishing.castDurationMin) or 4500) or 4500
    local maxMs = tonumber((Config.Fishing and Config.Fishing.castDurationMax) or 8500) or 8500
    if maxMs < minMs then minMs, maxMs = maxMs, minMs end
    local duration = math.random(minMs, maxMs)

    if GetResourceState('ox_lib') == 'started' and lib and lib.progressCircle then
        return lib.progressCircle({
            duration = duration,
            label = 'Casting line...',
            position = 'bottom',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, combat = true, car = true },
            anim = { scenario = 'WORLD_HUMAN_STAND_FISHING' }
        }) == true
    end

    TaskStartScenarioInPlace(PlayerPedId(), 'WORLD_HUMAN_STAND_FISHING', 0, true)
    Wait(duration)
    ClearPedTasks(PlayerPedId())
    return true
end

local function askAmount(title, maxAllowed)
    local maxValue = math.max(1, math.floor(tonumber(maxAllowed) or 1))

    if GetResourceState('qb-input') == 'started' then
        local dialog = exports['qb-input']:ShowInput({
            header = title,
            submitText = 'Confirm',
            inputs = {
                {
                    type = 'number',
                    isRequired = true,
                    name = 'amount',
                    text = ('Amount (1-%d)'):format(maxValue)
                }
            }
        })
        if not dialog or not dialog.amount then
            return nil
        end
        local amount = math.floor(tonumber(dialog.amount) or 0)
        if amount < 1 then return nil end
        if amount > maxValue then amount = maxValue end
        return amount
    end

    return 1
end

local function openTraderMenu()
    local menu = {
        { header = 'Hallowed Hills Fishing Trader', txt = 'Buy gear and sell fish', isMenuHeader = true },
        { header = 'Buy Fishing Gear', txt = 'Rod, bait, rope, hook', params = { event = 'hh_fishing:client:OpenBuyMenu' } },
        { header = 'Sell Fish', txt = 'Open sell menu', params = { event = 'hh_fishing:client:OpenSellMenu' } },
        { header = 'Close', txt = '', params = { event = 'qb-menu:client:closeMenu' } }
    }
    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('hh_fishing:client:OpenTraderMenu', function()
    openTraderMenu()
end)

RegisterNetEvent('hh_fishing:client:OpenBuyMenu', function()
    local buyRows = Config.BuyMenu or {}
    local menu = {
        { header = 'Fishing Supplies', txt = 'Hallowed Hills fishing gear', isMenuHeader = true }
    }

    for i = 1, #buyRows do
        local row = buyRows[i]
        local label = tostring(row.label or row.name or ('Item ' .. i))
        local price = math.max(1, math.floor(tonumber(row.price) or 1))
        local buyMax = math.max(1, math.floor(tonumber(row.buyMax) or 1))
        menu[#menu + 1] = {
            header = ('%s ($%d)'):format(label, price),
            txt = ('Buy up to %d'):format(buyMax),
            params = { event = 'hh_fishing:client:BuyItemPrompt', args = { item = row.name, buyMax = buyMax, label = label } }
        }
    end

    menu[#menu + 1] = { header = 'Back', txt = '', params = { event = 'hh_fishing:client:OpenTraderMenu' } }
    menu[#menu + 1] = { header = 'Close', txt = '', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('hh_fishing:client:BuyItemPrompt', function(data)
    local item = data and data.item
    if not item then return end
    local buyMax = math.max(1, math.floor(tonumber(data.buyMax) or 1))
    local label = tostring(data.label or item)
    local amount = askAmount(('Buy %s'):format(label), buyMax)
    if not amount then return end
    TriggerServerEvent('hh_fishing:server:BuyItem', item, amount)
end)

RegisterNetEvent('hh_fishing:client:OpenSellMenu', function()
    QBCore.Functions.TriggerCallback('hh_fishing:server:GetSellableFish', function(rows)
        local menu = {
            { header = 'Sell Fish', txt = 'Choose fish to sell', isMenuHeader = true }
        }

        if type(rows) == 'table' then
            for i = 1, #rows do
                local row = rows[i]
                local label = tostring(row.label or row.name or ('Fish ' .. i))
                local count = math.max(0, math.floor(tonumber(row.count) or 0))
                local price = math.max(1, math.floor(tonumber(row.price) or 1))
                local sellMax = math.max(1, math.floor(tonumber(row.sellMax) or 1))
                local allowed = math.min(count, sellMax)

                menu[#menu + 1] = {
                    header = ('%s ($%d each)'):format(label, price),
                    txt = ('You have %d | Sell max %d'):format(count, sellMax),
                    disabled = allowed <= 0,
                    params = { event = 'hh_fishing:client:SellItemPrompt', args = { item = row.name, label = label, max = allowed } }
                }
            end
        end

        menu[#menu + 1] = { header = 'Back', txt = '', params = { event = 'hh_fishing:client:OpenTraderMenu' } }
        menu[#menu + 1] = { header = 'Close', txt = '', params = { event = 'qb-menu:client:closeMenu' } }
        exports['qb-menu']:openMenu(menu)
    end)
end)

RegisterNetEvent('hh_fishing:client:SellItemPrompt', function(data)
    local item = data and data.item
    local maxAmount = math.max(1, math.floor(tonumber(data and data.max) or 1))
    local label = tostring((data and data.label) or item or 'Fish')
    if not item then return end
    local amount = askAmount(('Sell %s'):format(label), maxAmount)
    if not amount then return end
    TriggerServerEvent('hh_fishing:server:SellItem', item, amount)
end)

RegisterNetEvent('hh_fishing:client:UseRod', function()
    if fishingBusy then
        notify('You are already fishing.', 'error')
        return
    end
    if IsPedInAnyVehicle(PlayerPedId(), false) then
        notify('Exit your vehicle to fish.', 'error')
        return
    end
    if not isNearWater() then
        notify('You need to be closer to water to fish.', 'error')
        return
    end

    fishingBusy = true
    QBCore.Functions.TriggerCallback('hh_fishing:server:BeginCast', function(ok, reason)
        if not ok then
            fishingBusy = false
            if reason and reason ~= '' then
                notify(reason, 'error')
            end
            return
        end

        local castOk = doCastProgress()
        if not castOk then
            fishingBusy = false
            TriggerServerEvent('hh_fishing:server:CancelCast')
            notify('You stopped fishing.', 'error')
            return
        end

        local skillOk = doSkillCheck()
        TriggerServerEvent('hh_fishing:server:ResolveCatch', skillOk)
        fishingBusy = false
    end)
end)

RegisterCommand('fish', function()
    TriggerEvent('hh_fishing:client:UseRod')
end, false)

local function spawnTrader()
    local c = (Config.Trader or {}).coords
    if not c then return end

    local model = joaat((Config.Trader and Config.Trader.pedModel) or 'a_m_m_salton_01')
    RequestModel(model)
    while not HasModelLoaded(model) do Wait(0) end

    local groundZ = c.z
    local foundGround, z = GetGroundZFor_3dCoord(c.x, c.y, c.z + 10.0, false)
    if foundGround then
        groundZ = z
    end

    traderPed = CreatePed(0, model, c.x, c.y, groundZ, c.w or 0.0, false, false)
    FreezeEntityPosition(traderPed, true)
    SetEntityInvincible(traderPed, true)
    SetBlockingOfNonTemporaryEvents(traderPed, true)
    SetEntityHeading(traderPed, c.w or 0.0)

    exports['qb-target']:AddTargetEntity(traderPed, {
        options = {
            {
                icon = 'fa-solid fa-fish',
                label = 'Open Fish Trader',
                type = 'client',
                event = 'hh_fishing:client:OpenTraderMenu'
            }
        },
        distance = tonumber((Config.Trader and Config.Trader.targetDistance) or 2.5) or 2.5
    })

    local blipCfg = Config.Trader and Config.Trader.blip
    if blipCfg and blipCfg.enabled then
        traderBlip = AddBlipForCoord(c.x, c.y, c.z)
        SetBlipSprite(traderBlip, tonumber(blipCfg.sprite) or 68)
        SetBlipDisplay(traderBlip, 4)
        SetBlipScale(traderBlip, tonumber(blipCfg.scale) or 0.75)
        SetBlipColour(traderBlip, tonumber(blipCfg.color) or 3)
        SetBlipAsShortRange(traderBlip, blipCfg.shortRange ~= false)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(blipCfg.name or 'Fish Trader')
        EndTextCommandSetBlipName(traderBlip)
    end
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if traderPed and DoesEntityExist(traderPed) then
        exports['qb-target']:RemoveTargetEntity(traderPed)
        DeleteEntity(traderPed)
    end
    if traderBlip then
        RemoveBlip(traderBlip)
    end
end)

CreateThread(function()
    Wait(1000)
    spawnTrader()
end)
