local QBCore = exports['qb-core']:GetCoreObject()
local usingTarget = GetResourceState('qb-target') ~= 'missing'
local usingQBMenu = GetResourceState('qb-menu') ~= 'missing'
local usingQBInput = GetResourceState('qb-input') ~= 'missing'
local usingOxLib = GetResourceState('ox_lib') ~= 'missing' -- for fallback progress/menus
local usingVehicleKeys = GetResourceState('qb-vehiclekeys') ~= 'missing'

local isLoggedIn = LocalPlayer and LocalPlayer.state and LocalPlayer.state.isLoggedIn or false
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() isLoggedIn = true end)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', function() isLoggedIn = false end)

CreateThread(function()
    Wait(500)
    local pd = QBCore.Functions.GetPlayerData()
    if pd and pd.citizenid then isLoggedIn = true end
end)

local OwnerGang = nil
local RobberyState = {
    active = false,
    completed = false,
    route = {},
    current = 1,
    vanNetId = nil,
    vanPlate = '',
    startedAt = 0,
    durationMs = 0,
    expiresAt = nil,
    keysGranted = false,
    keyFallbackUsed = false,
    lastKeyGrantAt = 0,
    cooldownMs = 5000
}
local LastRobberyStart = 0
local RobbingHouse = false
local RobbedRoute = {}
local TimerExpireSent = false
local LastTimerDebugLog = 0
local LastTimerStateLog = 0

local function isDebugEnabled()
    return Config and Config.Debug == true
end

local function debugLog(msg)
    if not isDebugEnabled() then return end
    print(('[HH_pawnrobbery:client] %s'):format(msg))
end

local function getRobberyTalentBonuses()
    local result = {
        burglarySpeedPct = 0,
        robberySpeedPct = 0,
        alarmReductionPct = 0
    }

    if GetResourceState('HH_talenttree') ~= 'started' then
        return result
    end

    local source = GetPlayerServerId(PlayerId())
    if source <= 0 then
        return result
    end

    local talentExports = exports['HH_talenttree']
    if not talentExports then
        return result
    end

    if talentExports.GetBurglarySpeedBonusPct then
        local ok, value = pcall(function()
            return talentExports:GetBurglarySpeedBonusPct(source)
        end)
        if ok then
            result.burglarySpeedPct = math.max(0, math.floor(tonumber(value) or 0))
        end
    end

    if talentExports.GetRobberySpeedBonusPct then
        local ok, value = pcall(function()
            return talentExports:GetRobberySpeedBonusPct(source)
        end)
        if ok then
            result.robberySpeedPct = math.max(0, math.floor(tonumber(value) or 0))
        end
    end

    if talentExports.GetBurglaryAlarmReductionPct then
        local ok, value = pcall(function()
            return talentExports:GetBurglaryAlarmReductionPct(source)
        end)
        if ok then
            result.alarmReductionPct = math.max(0, math.floor(tonumber(value) or 0))
        end
    end

    return result
end

local function vec3OrNil(v)
    if not v then return nil end
    if type(v) == 'vector3' then return v end
    if type(v) == 'table' and v.x and v.y and v.z then
        return vector3(tonumber(v.x) or 0.0, tonumber(v.y) or 0.0, tonumber(v.z) or 0.0)
    end
    return nil
end

local function getPedCoords()
    local ped = PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    return GetEntityCoords(ped)
end

local function safeDist(a,b) a=vec3OrNil(a) b=vec3OrNil(b) if not a or not b then return nil end return #(a-b) end

local function formatRemainingTime(ms)
    local totalSec = math.max(0, math.floor(ms / 1000))
    local h = math.floor(totalSec / 3600)
    local m = math.floor((totalSec % 3600) / 60)
    local s = totalSec % 60
    if h > 0 then
        return string.format('%02d:%02d:%02d', h, m, s)
    end
    return string.format('%02d:%02d', m, s)
end

local function trimPlate(plate)
    if not plate then return '' end
    return tostring(plate):gsub('^%s*(.-)%s*$', '%1')
end

local function drawTopRightTimer(text)
    local safe = GetSafeZoneSize()
    local rightX = 1.0 - ((1.0 - safe) * 0.5)
    local width = 0.22
    local centerX = rightX - (width * 0.5) - 0.005
    local y = 0.040

    DrawRect(centerX, y, width, 0.040, 0, 0, 0, 150)
    SetTextFont(4)
    SetTextScale(0.36, 0.36)
    SetTextColour(255, 255, 255, 230)
    SetTextOutline()
    SetTextDropshadow(1, 0, 0, 0, 255)
    SetTextJustification(2)
    SetTextWrap(0.0, rightX - 0.010)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(rightX - 0.012, 0.024)
end

local function hasKeysForPlate(plate)
    if not usingVehicleKeys then return false end
    local cleanPlate = trimPlate(plate)
    if cleanPlate == '' then return false end
    local ok, result = pcall(function()
        return exports['qb-vehiclekeys']:HasKeys(cleanPlate)
    end)
    return ok and result == true
end

local function grantMissionVanKeys(reason, acquireFromServer)
    local cleanPlate = trimPlate(RobberyState.vanPlate)
    if cleanPlate == '' then
        debugLog(('grantMissionVanKeys skipped reason=%s (empty plate)'):format(tostring(reason or 'n/a')))
        return false
    end

    TriggerEvent('vehiclekeys:client:SetOwner', cleanPlate)
    if usingVehicleKeys and acquireFromServer then
        TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', cleanPlate)
    end
    if RobberyState.vanNetId and RobberyState.vanNetId ~= 0 then
        TriggerServerEvent('qb-vehiclekeys:server:setVehLockState', RobberyState.vanNetId, 1)
    end
    RobberyState.lastKeyGrantAt = GetGameTimer()
    debugLog(('Mission van keys granted reason=%s plate=%s netId=%s acquireServer=%s'):format(
        tostring(reason or 'n/a'),
        tostring(cleanPlate),
        tostring(RobberyState.vanNetId or 0),
        tostring(acquireFromServer == true)
    ))
    return true
end

-- Blip
CreateThread(function()
    local blip = AddBlipForCoord(412.12, 314.75, 103.02)
    SetBlipSprite(blip, 207)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, 0.8)
    SetBlipColour(blip, 15)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Haunted Dreams Pawn')
    EndTextCommandSetBlipName(blip)
end)

-- Owner sync
RegisterNetEvent('hd_pawnrobbery:client:SetOwner', function(gangName) OwnerGang = gangName end)

RegisterNetEvent('hd_pawnrobbery:client:UnlockVehicle', function(netId, plate)
    debugLog(('UnlockVehicle event netId=%s plate=%s'):format(tostring(netId or 0), tostring(plate or '')))
    local deadline = GetGameTimer() + 12000
    local cleanPlate = plate and tostring(plate):gsub('^%s*(.-)%s*$', '%1') or nil

    while GetGameTimer() < deadline do
        local veh = 0
        if netId and netId ~= 0 and NetworkDoesNetworkIdExist(netId) then
            veh = NetworkGetEntityFromNetworkId(netId)
        end

        if veh ~= 0 and DoesEntityExist(veh) then
            SetVehicleDoorsLocked(veh, 1)
            SetVehicleDoorsLockedForAllPlayers(veh, false)
            SetVehicleNeedsToBeHotwired(veh, false)
            pcall(function()
                Entity(veh).state:set('ignoreLocks', true, true)
            end)

            if usingVehicleKeys and cleanPlate and cleanPlate ~= '' then
                TriggerEvent('vehiclekeys:client:SetOwner', cleanPlate)
                TriggerServerEvent('qb-vehiclekeys:server:setVehLockState', netId, 1)
            end
            debugLog(('UnlockVehicle applied for netId=%s plate=%s'):format(tostring(netId or 0), tostring(cleanPlate or '')))
            return
        end

        Wait(250)
    end

    if usingVehicleKeys and cleanPlate and cleanPlate ~= '' then
        TriggerEvent('vehiclekeys:client:SetOwner', cleanPlate)
    end
    debugLog(('UnlockVehicle timed out waiting for netId=%s'):format(tostring(netId or 0)))
end)

RegisterNetEvent('hd_pawnrobbery:client:GuaranteeVanKeys', function(netId, plate)
    debugLog(('GuaranteeVanKeys event netId=%s plate=%s'):format(tostring(netId or 0), tostring(plate or '')))
    local cleanPlate = plate and tostring(plate):gsub('^%s*(.-)%s*$', '%1') or nil
    local deadline = GetGameTimer() + 15000

    while GetGameTimer() < deadline do
        local veh = 0
        if netId and netId ~= 0 and NetworkDoesNetworkIdExist(netId) then
            veh = NetworkGetEntityFromNetworkId(netId)
        end

        if veh ~= 0 and DoesEntityExist(veh) then
            SetVehicleNeedsToBeHotwired(veh, false)
            SetVehicleDoorsLocked(veh, 1)
            SetVehicleDoorsLockedForAllPlayers(veh, false)
            pcall(function()
                Entity(veh).state:set('ignoreLocks', true, true)
            end)

            if cleanPlate and cleanPlate ~= '' then
                TriggerEvent('vehiclekeys:client:SetOwner', cleanPlate)
                if usingVehicleKeys then
                    TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', cleanPlate)
                    TriggerServerEvent('qb-vehiclekeys:server:setVehLockState', netId, 1)
                end
            end
            debugLog(('GuaranteeVanKeys applied for netId=%s plate=%s'):format(tostring(netId or 0), tostring(cleanPlate or '')))
            return
        end

        Wait(250)
    end
    debugLog(('GuaranteeVanKeys timed out waiting for netId=%s'):format(tostring(netId or 0)))
end)

RegisterNetEvent('hd_pawnrobbery:client:ForceDeleteVehicle', function(netId, plate)
    local cleanPlate = plate and tostring(plate):gsub('^%s*(.-)%s*$', '%1') or ''
    local deleted = 0

    if netId and netId ~= 0 and NetworkDoesNetworkIdExist(netId) then
        local veh = NetworkGetEntityFromNetworkId(netId)
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            SetEntityAsMissionEntity(veh, true, true)
            DeleteEntity(veh)
            deleted = deleted + 1
        end
    end

    if cleanPlate ~= '' then
        local vehicles = GetGamePool('CVehicle')
        for _, veh in ipairs(vehicles) do
            if veh and veh ~= 0 and DoesEntityExist(veh) then
                local vehPlate = tostring(GetVehicleNumberPlateText(veh) or ''):gsub('^%s*(.-)%s*$', '%1')
                if vehPlate == cleanPlate then
                    SetEntityAsMissionEntity(veh, true, true)
                    DeleteEntity(veh)
                    deleted = deleted + 1
                end
            end
        end
    end

    debugLog(('ForceDeleteVehicle netId=%s plate=%s deleted=%s'):format(
        tostring(netId or 0), tostring(cleanPlate), tostring(deleted)
    ))
end)

RegisterNetEvent('hd_pawnrobbery:client:SetMissionVehicleFuel', function(netId, fuelLevel)
    if type(SetVehicleFuelLevel) ~= 'function' then
        debugLog('SetMissionVehicleFuel skipped: SetVehicleFuelLevel native unavailable on client.')
        return
    end
    if not netId or netId == 0 or not NetworkDoesNetworkIdExist(netId) then
        debugLog(('SetMissionVehicleFuel skipped: invalid netId=%s'):format(tostring(netId or 0)))
        return
    end

    local veh = NetworkGetEntityFromNetworkId(netId)
    if veh and veh ~= 0 and DoesEntityExist(veh) then
        local ok, err = pcall(SetVehicleFuelLevel, veh, tonumber(fuelLevel) or 100.0)
        debugLog(('SetMissionVehicleFuel netId=%s ok=%s err=%s'):format(
            tostring(netId), tostring(ok), tostring(err or '')
        ))
    else
        debugLog(('SetMissionVehicleFuel skipped: entity missing for netId=%s'):format(tostring(netId)))
    end
end)

CreateThread(function()
    if usingTarget then return end
    local sellPoint = getSellPoint()
    while true do
        local waitMs = 1000
        local coords = getPedCoords()
        if coords then
            local dist = #(coords - sellPoint)
            if dist <= 8.0 then
                waitMs = 0
                DrawMarker(2, sellPoint.x, sellPoint.y, sellPoint.z + 0.1, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.25, 0.25, 0.25, 250, 200, 60, 170, false, true, 2, false, nil, nil, false)
                if dist <= 2.0 then
                    drawText3D(sellPoint + vec3(0.0, 0.0, 1.0), '[E] Sell Pawn Items')
                    if IsControlJustReleased(0, 38) then
                        openSellItemsMenu()
                    end
                end
            end
        end
        Wait(waitMs)
    end
end)

-- Robbery start/finish/cancel
RegisterNetEvent('hd_pawnrobbery:client:SetRoute', function(route, netId, durationMs, missionPlate)
    local timerDuration = math.floor(tonumber(durationMs) or (Config.RobberyDurationMs or 1200000))
    if timerDuration <= 0 then
        timerDuration = Config.RobberyDurationMs or 1200000
        debugLog(('SetRoute received invalid duration; using fallback=%s'):format(tostring(timerDuration)))
    end
    RobberyState.active = true
    RobberyState.completed = false
    RobberyState.route = route or {}
    RobberyState.current = 1
    RobberyState.vanNetId = netId
    RobberyState.vanPlate = missionPlate and tostring(missionPlate):gsub('^%s*(.-)%s*$', '%1') or ''
    RobberyState.startedAt = GetGameTimer()
    RobberyState.durationMs = timerDuration
    RobberyState.expiresAt = GetGameTimer() + timerDuration
    RobberyState.keysGranted = false
    RobberyState.keyFallbackUsed = false
    RobberyState.lastKeyGrantAt = 0
    RobbingHouse = false
    RobbedRoute = {}
    TimerExpireSent = false
    if route and #route > 0 and Config.Houses[route[1]] then
        SetNewWaypoint(Config.Houses[route[1]].coords.x, Config.Houses[route[1]].coords.y)
    end
    debugLog(('SetRoute received routeLen=%s netId=%s plate=%s durationMs=%s expiresAt=%s'):format(
        tostring(route and #route or 0),
        tostring(netId or 0),
        tostring(RobberyState.vanPlate or ''),
        tostring(timerDuration),
        tostring(RobberyState.expiresAt or 0)
    ))
    if RobberyState.vanPlate ~= '' then
        RobberyState.keysGranted = grantMissionVanKeys('route_start', true)
    else
        debugLog('SetRoute: mission plate empty, cannot grant keys yet.')
    end
    QBCore.Functions.Notify(('Route timer started: %s'):format(formatRemainingTime(timerDuration)), 'primary')
    QBCore.Functions.Notify(Locale.start_ok, 'success')
end)
RegisterNetEvent('hd_pawnrobbery:client:FinishHouse', function(nextIndex)
    RobberyState.current = nextIndex or (RobberyState.current + 1)
    RobbingHouse = false

    local nextHouseIndex = RobberyState.route[RobberyState.current]
    local nextHouse = nextHouseIndex and Config.Houses[nextHouseIndex]
    if nextHouse and nextHouse.coords then
        SetNewWaypoint(nextHouse.coords.x, nextHouse.coords.y)
        QBCore.Functions.Notify(('House %d/%d marked on GPS.'):format(RobberyState.current, #RobberyState.route), 'primary')
    else
        RobberyState.completed = true
        RobberyState.route = {}
        RobberyState.current = 1
        QBCore.Functions.Notify('All houses complete. Sell your loot before the timer ends.', 'success')
        debugLog('Route houses completed; waiting for sell or manual end before timer expires.')
    end
end)
RegisterNetEvent('hd_pawnrobbery:client:CancelRobbery', function()
    RobberyState.active = false
    RobberyState.completed = false
    RobberyState.route = {}
    RobberyState.current = 1
    RobberyState.vanNetId = nil
    RobberyState.vanPlate = ''
    RobberyState.startedAt = 0
    RobberyState.durationMs = 0
    RobberyState.expiresAt = nil
    RobberyState.keysGranted = false
    RobberyState.keyFallbackUsed = false
    RobberyState.lastKeyGrantAt = 0
    RobbingHouse = false
    RobbedRoute = {}
    TimerExpireSent = false
    debugLog('Robbery cancelled/reset on client.')
end)

-- Core actions
local function openPremiumSell()
    debugLog('Premium sell requested from tablet.')
    TriggerServerEvent('hd_pawnrobbery:server:PremiumSell')
end
local function openPublicSell()
    debugLog('Public sell requested from tablet.')
    TriggerServerEvent('hd_pawnrobbery:server:SellToShop')
end

local function getSellPoint()
    if Config and Config.PawnShop and Config.PawnShop.sellPoint then
        local p = Config.PawnShop.sellPoint
        return vector3(p.x, p.y, p.z)
    end
    return vector3(161.6339, -1299.8860, 29.2814)
end

local function promptSellQuantity(itemData)
    local maxAmount = math.max(1, math.floor(tonumber(itemData.amount) or 1))
    if usingQBInput then
        local input = exports['qb-input']:ShowInput({
            header = ('Sell %s'):format(itemData.label or itemData.item),
            submitText = 'Sell',
            inputs = {
                {
                    type = 'number',
                    isRequired = true,
                    name = 'qty',
                    text = ('Quantity (1 - %d)'):format(maxAmount),
                    default = tostring(maxAmount)
                }
            }
        })
        if not input or not input.qty then return end
        local qty = math.floor(tonumber(input.qty) or 0)
        if qty < 1 then return end
        if qty > maxAmount then qty = maxAmount end
        TriggerServerEvent('hd_pawnrobbery:server:SellSpecificItem', itemData.item, qty)
        return
    end

    TriggerServerEvent('hd_pawnrobbery:server:SellSpecificItem', itemData.item, maxAmount)
end

local function openSellItemsMenu()
    QBCore.Functions.TriggerCallback('hd_pawnrobbery:server:GetSellableItems', function(data)
        local items = (data and data.items) or {}
        local premium = (data and data.premium) == true

        if #items == 0 then
            QBCore.Functions.Notify(Locale.nothing_to_sell or 'You have nothing to sell.', 'error')
            return
        end

        local menu = {}
        table.insert(menu, {
            header = premium and 'Pawn Market - Premium Sell' or 'Pawn Market - Public Sell',
            txt = 'Item | Qty | Est. Unit | Est. Total',
            isMenuHeader = true
        })

        for _, itemData in ipairs(items) do
            local estUnit = math.max(0, math.floor(tonumber(itemData.estUnit) or 0))
            local qty = math.max(0, math.floor(tonumber(itemData.amount) or 0))
            local estTotal = estUnit * qty

            table.insert(menu, {
                header = ('%s'):format(itemData.label or itemData.item),
                txt = ('Qty: %d | Unit: $%d | Total: $%d'):format(qty, estUnit, estTotal),
                params = {
                    isAction = true,
                    event = function()
                        promptSellQuantity(itemData)
                    end
                }
            })
        end

        table.insert(menu, {
            header = 'Close',
            params = { event = 'qb-menu:client:closeMenu' }
        })

        if usingQBMenu then
            exports['qb-menu']:openMenu(menu)
        else
            QBCore.Functions.Notify('qb-menu is required for the sell menu UI.', 'error')
        end
    end)
end
local function startRobbery()
    if RobberyState.active then
        debugLog(('Start blocked: existing route active completed=%s timeLeftMs=%s'):format(
            tostring(RobberyState.completed == true),
            tostring((RobberyState.expiresAt or 0) - GetGameTimer())
        ))
        QBCore.Functions.Notify(Locale.already_active,'error')
        return
    end
    local now = GetGameTimer()
    if (now - LastRobberyStart) < 3000 then QBCore.Functions.Notify("Wait a moment.", "error") return end
    LastRobberyStart = now
    TriggerServerEvent('hd_pawnrobbery:server:StartRobbery')
end
local function returnVan()
    debugLog(('Return van requested netId=%s'):format(tostring(RobberyState.vanNetId or 0)))
    if RobberyState.vanNetId then
        TriggerServerEvent('hd_pawnrobbery:server:ReturnVan', RobberyState.vanNetId)
    end
end
local function purchasePawn()
    debugLog('Pawn purchase requested from tablet.')
    TriggerServerEvent('hd_pawnrobbery:server:PurchasePawn')
end
local function purchaseCrowbar()
    debugLog('Crowbar purchase requested from tablet.')
    TriggerServerEvent('hd_pawnrobbery:server:BuyCrowbar')
end
local function purchaseStealthGloves()
    debugLog('Stealth gloves purchase requested from tablet.')
    TriggerServerEvent('hd_pawnrobbery:server:BuyStealthGloves')
end
local function endPawnRoute()
    if not RobberyState.active then
        QBCore.Functions.Notify('No active pawn route to end.', 'error')
        debugLog('End route requested but no active route found on client.')
        return
    end
    debugLog(('End route requested netId=%s completed=%s'):format(
        tostring(RobberyState.vanNetId or 0),
        tostring(RobberyState.completed == true)
    ))
    TriggerServerEvent('hd_pawnrobbery:server:CancelRobbery', RobberyState.vanNetId)
end

-- Tablet menu
local function openTabletMenu()
    local Player = QBCore.Functions.GetPlayerData()
    local gang = Player and Player.gang and Player.gang.name or nil
    local isOwner = OwnerGang and gang and (OwnerGang == gang)
    local entries = {}
    if not OwnerGang then
        table.insert(entries,{header=Config.PawnShop.label,isMenuHeader=true})
        table.insert(entries,{header="Start House Robbery",params={event='hd_pawnrobbery:client:_start'}})
        table.insert(entries,{header="Sell Items",params={event='hd_pawnrobbery:client:OpenSellItemsMenu'}})
        table.insert(entries,{header=("Buy Crowbar ($%s)"):format(Config.CrowbarShopPrice or 500),params={event='hd_pawnrobbery:client:_buyCrowbar'}})
        table.insert(entries,{header=("Buy Burglary Gloves ($%s)"):format(Config.StealthGlovesPrice or 1500),params={event='hd_pawnrobbery:client:_buyStealthGloves'}})
        table.insert(entries,{header=("Purchase ($%s)"):format(Config.PurchasePrice),params={event='hd_pawnrobbery:client:_buy'}})
    else
        table.insert(entries,{header=Config.PawnShop.label.." — Owner: "..OwnerGang,isMenuHeader=true})
        table.insert(entries,{header="Start House Robbery",params={event='hd_pawnrobbery:client:_start'}})
        table.insert(entries,{header="Sell Items (Premium)",params={event='hd_pawnrobbery:client:OpenSellItemsMenu'}})
        table.insert(entries,{header=("Buy Crowbar ($%s)"):format(Config.CrowbarShopPrice or 500),params={event='hd_pawnrobbery:client:_buyCrowbar'}})
        table.insert(entries,{header=("Buy Burglary Gloves ($%s)"):format(Config.StealthGlovesPrice or 1500),params={event='hd_pawnrobbery:client:_buyStealthGloves'}})
        if isOwner and RobberyState.vanNetId then
            table.insert(entries,{header="Return Van",params={event='hd_pawnrobbery:client:_return'}})
        end
    end
    if RobberyState.active then
        table.insert(entries,{header="End Pawn Route",params={event='hd_pawnrobbery:client:_endRoute'}})
    end
    table.insert(entries,{header="Close",params={event='qb-menu:client:closeMenu'}})
    if usingQBMenu then
        exports['qb-menu']:openMenu(entries)
    else
        QBCore.Functions.Notify("Use /pawntablet for actions.", "primary")
    end
end

RegisterNetEvent('hd_pawnrobbery:client:_buy', purchasePawn)
RegisterNetEvent('hd_pawnrobbery:client:_buyCrowbar', purchaseCrowbar)
RegisterNetEvent('hd_pawnrobbery:client:_buyStealthGloves', purchaseStealthGloves)
RegisterNetEvent('hd_pawnrobbery:client:_endRoute', endPawnRoute)
RegisterNetEvent('hd_pawnrobbery:client:_start', startRobbery)
RegisterNetEvent('hd_pawnrobbery:client:_sell', openPremiumSell)
RegisterNetEvent('hd_pawnrobbery:client:_sellPublic', openPublicSell)
RegisterNetEvent('hd_pawnrobbery:client:_return', returnVan)
RegisterNetEvent('hd_pawnrobbery:client:OpenSellItemsMenu', openSellItemsMenu)
RegisterNetEvent('hd_pawnrobbery:client:RefreshSellMenu', function()
    Wait(120)
    openSellItemsMenu()
end)

-- Fallback command
RegisterCommand('pawntablet', function() openTabletMenu() end)

-- ✅ NEW qb-target storefront zone
CreateThread(function()
    if usingTarget then
        exports['qb-target']:AddBoxZone(
            "HH_PawnStorefront",
            vector3(411.7407, 314.8200, 103.1326),
            2.0, 2.0,
            {
                name = "HH_PawnStorefront",
                heading = 336.2328,
                debugPoly = false,
                minZ = 102.0,
                maxZ = 105.0
            },
            {
                options = {
                    {
                        icon = "fas fa-gem",
                        label = "Open Pawnshop",
                        action = function()
                            openTabletMenu()
                        end
                    }
                },
                distance = 2.0
            }
        )

        local sellPoint = getSellPoint()
        exports['qb-target']:AddBoxZone(
            "HH_PawnSellItemsOnly",
            sellPoint,
            1.6, 1.6,
            {
                name = "HH_PawnSellItemsOnly",
                heading = (Config and Config.PawnShop and Config.PawnShop.sellPoint and Config.PawnShop.sellPoint.w) or 58.3158,
                debugPoly = false,
                minZ = sellPoint.z - 1.0,
                maxZ = sellPoint.z + 1.5
            },
            {
                options = {
                    {
                        icon = "fas fa-coins",
                        label = "Sell Pawn Items",
                        action = function()
                            openSellItemsMenu()
                        end
                    }
                },
                distance = 2.0
            }
        )
    end
end)

local function drawText3D(coords, text)
    SetTextScale(0.32, 0.32)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry('STRING')
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    DrawText(0.0, 0.0)
    local factor = (#text) / 370.0
    DrawRect(0.0, 0.0125, 0.017 + factor, 0.03, 0, 0, 0, 85)
    ClearDrawOrigin()
end

local function hasRequiredBreakInItem(cb)
    if not Config.RequireCrowbar then
        cb(true)
        return
    end

    QBCore.Functions.TriggerCallback('hd_pawnrobbery:server:HasItem', function(hasItem)
        cb(hasItem == true)
    end, Config.CrowbarItem)
end

local function hasStealthGloves(cb)
    local gloveItem = tostring((Config and Config.StealthGlovesItem) or '')
    if gloveItem == '' then
        cb(false)
        return
    end

    QBCore.Functions.TriggerCallback('hd_pawnrobbery:server:HasItem', function(hasItem)
        cb(hasItem == true)
    end, gloveItem)
end

local function runHouseProgress(onDone)
    local duration = Config.RobTimeMs or 60000
    local talent = getRobberyTalentBonuses()
    local totalSpeedBonus = math.min(95, math.max(0, (talent.burglarySpeedPct or 0) + (talent.robberySpeedPct or 0)))
    if totalSpeedBonus > 0 then
        duration = math.floor(duration * (1 - (totalSpeedBonus / 100)))
        if duration < 1000 then
            duration = 1000
        end
    end
    local label = 'Robbing house...'

    if QBCore and QBCore.Functions and QBCore.Functions.Progressbar then
        debugLog('runHouseProgress using QBCore.Functions.Progressbar')
        QBCore.Functions.Progressbar(
            'hd_pawn_house_rob',
            label,
            duration,
            false,
            true,
            {
                disableMovement = true,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true,
            },
            {},
            {},
            {},
            function()
                onDone(true)
            end,
            function()
                onDone(false)
            end
        )
        return
    end

    if usingOxLib and lib and lib.progressBar then
        debugLog('runHouseProgress using ox_lib progressBar fallback')
        local ok = lib.progressBar({
            duration = duration,
            label = label,
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true, combat = true },
        })
        onDone(ok == true)
        return
    end

    local finishAt = GetGameTimer() + duration
    debugLog('runHouseProgress using native fallback loop (no external progressbar found)')
    while GetGameTimer() < finishAt do
        Wait(0)
        DisableControlAction(0, 24, true)
        DisableControlAction(0, 25, true)
        DisableControlAction(0, 30, true)
        DisableControlAction(0, 31, true)
        DisableControlAction(0, 32, true)
        DisableControlAction(0, 33, true)
        DisableControlAction(0, 34, true)
        DisableControlAction(0, 35, true)
        if IsControlJustReleased(0, 177) then
            onDone(false)
            return
        end
    end
    onDone(true)
end

local function tryRobCurrentHouse(houseIndex, routeIndex)
    if RobbingHouse then return end
    if RobbedRoute[routeIndex] then return end
    debugLog(('Attempting house robbery routeIndex=%s houseIndex=%s'):format(tostring(routeIndex), tostring(houseIndex)))

    hasRequiredBreakInItem(function(hasItem)
        if not hasItem then
            QBCore.Functions.Notify(('You need %s to rob this house.'):format(Config.CrowbarItem or 'crowbar'), 'error')
            debugLog('House robbery blocked: missing required crowbar item')
            return
        end

        RobbingHouse = true
        runHouseProgress(function(success)
            RobbingHouse = false
            if not success then
                QBCore.Functions.Notify('House robbery cancelled.', 'error')
                debugLog('House robbery cancelled by player')
                return
            end
            if not RobberyState.active then
                debugLog('House robbery completed but robbery no longer active')
                return
            end

            hasStealthGloves(function(wearingGloves)
                local alarmChance = tonumber((Config and Config.HouseAlarmChance) or 35) or 35
                local alarmReduction = getRobberyTalentBonuses().alarmReductionPct or 0
                alarmChance = math.max(0, math.min(100, alarmChance - alarmReduction))

                local suppressAlarm = false
                if wearingGloves then
                    local blockChance = math.max(0, math.min(100, tonumber((Config and Config.StealthGlovesAlarmBlockChance) or 35) or 35))
                    suppressAlarm = blockChance > 0 and math.random(1, 100) <= blockChance
                    if suppressAlarm then
                        QBCore.Functions.Notify('Your burglary gloves kept this job quiet.', 'success')
                    end
                end

                if not suppressAlarm and alarmChance > 0 and math.random(1, 100) <= alarmChance then
                    local coords = getPedCoords()
                    TriggerServerEvent('hd_pawnrobbery:server:HouseAlarm', coords)
                    QBCore.Functions.Notify('Alarm triggered! Police may be responding.', 'error')
                end

                RobbedRoute[routeIndex] = true
                debugLog(('House robbery completed routeIndex=%s houseIndex=%s gloves=%s suppressAlarm=%s'):format(
                    tostring(routeIndex),
                    tostring(houseIndex),
                    tostring(wearingGloves == true),
                    tostring(suppressAlarm == true)
                ))
                TriggerServerEvent('hd_pawnrobbery:server:FinishHouse', houseIndex, routeIndex)
            end)
        end)
    end)
end

CreateThread(function()
    while true do
        if not isLoggedIn or not RobberyState.active then
            Wait(500)
        else
            local now = GetGameTimer()
            local expiresAt = RobberyState.expiresAt or 0
            local msLeft = expiresAt - now

            if Config.ShowRouteTimer == false then
                if isDebugEnabled() and (now - LastTimerStateLog) > 15000 then
                    LastTimerStateLog = now
                    debugLog('Timer draw disabled via Config.ShowRouteTimer=false')
                end
                Wait(250)
            elseif msLeft <= 0 then
                if not TimerExpireSent then
                    TimerExpireSent = true
                    debugLog('Route timer expired on client; requesting server expiration cleanup')
                    TriggerServerEvent('hd_pawnrobbery:server:ExpireRobbery')
                end
                Wait(250)
            else
                local timerText = ('House Robbery: %s left'):format(formatRemainingTime(msLeft))
                drawTopRightTimer(timerText)
                if isDebugEnabled() and (now - LastTimerDebugLog) > 10000 then
                    LastTimerDebugLog = now
                    debugLog(('Timer draw tick msLeft=%s text=%s active=%s completed=%s'):format(
                        tostring(msLeft), tostring(timerText), tostring(RobberyState.active == true), tostring(RobberyState.completed == true)
                    ))
                end
                Wait(0)
            end
        end
    end
end)

CreateThread(function()
    local lastKeyStatusAt = 0
    while true do
        local waitTime = 500

        if isLoggedIn and RobberyState.active then
            local now = GetGameTimer()

            if usingVehicleKeys and RobberyState.vanPlate and RobberyState.vanPlate ~= '' and (now - lastKeyStatusAt) >= 10000 then
                lastKeyStatusAt = now
                local hasKeys = hasKeysForPlate(RobberyState.vanPlate)
                debugLog(('Key status check plate=%s hasKeys=%s'):format(
                    tostring(RobberyState.vanPlate), tostring(hasKeys)
                ))
            end

            if usingVehicleKeys and RobberyState.vanPlate and RobberyState.vanPlate ~= '' then
                local ped = PlayerPedId()
                local veh = GetVehiclePedIsIn(ped, false)
                if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
                    local inVehPlate = trimPlate(GetVehicleNumberPlateText(veh))
                    if inVehPlate == trimPlate(RobberyState.vanPlate) then
                        local hasKeys = hasKeysForPlate(RobberyState.vanPlate)
                        if not hasKeys and not RobberyState.keyFallbackUsed then
                            RobberyState.keyFallbackUsed = grantMissionVanKeys('driver_fallback_once', true)
                            debugLog(('Driver fallback key grant triggered plate=%s success=%s'):format(
                                tostring(RobberyState.vanPlate),
                                tostring(RobberyState.keyFallbackUsed == true)
                            ))
                        end
                    end
                end
            end

            local routeIndex = RobberyState.current
            local houseIndex = RobberyState.route and RobberyState.route[routeIndex]
            local house = houseIndex and Config.Houses and Config.Houses[houseIndex]
            local pedCoords = getPedCoords()

            if house and house.coords and pedCoords then
                local dist = #(pedCoords - house.coords)
                if dist <= 30.0 then
                    waitTime = 0

                    DrawMarker(
                        2,
                        house.coords.x, house.coords.y, house.coords.z + 0.15,
                        0.0, 0.0, 0.0,
                        0.0, 180.0, 0.0,
                        0.35, 0.35, 0.35,
                        240, 80, 80, 180,
                        false, true, 2, false, nil, nil, false
                    )

                    if dist <= (Config.InteractDist or 2.0) then
                        if RobbedRoute[routeIndex] then
                            drawText3D(house.coords + vec3(0.0, 0.0, 1.0), 'House already robbed')
                        else
                            drawText3D(house.coords + vec3(0.0, 0.0, 1.0), '[E] Rob house')
                            if IsControlJustReleased(0, 38) then
                                tryRobCurrentHouse(houseIndex, routeIndex)
                            end
                        end
                    end
                else
                    waitTime = 250
                end
            end
        end

        Wait(waitTime)
    end
end)
