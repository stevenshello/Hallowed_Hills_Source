
local QBCore = exports['qb-core']:GetCoreObject()

local state = {
    windowOpen = false,
    sessionActive = false,
    currentFlagIndex = nil,
    currentFlag = nil,
    ownerGang = nil,
    holdScores = {},
    holdScoreLabels = {},
    roundEndsAt = 0,
    serverNow = 0,
    syncedAtMs = 0,
    yourGang = nil,
    yourWarpoints = 0
}

local flagObjects = {}
local flagTargetZones = {}
local traderPeds = {}
local staticFlagBlips = {}
local traderBlips = {}
local activeFlagBlip = nil
local activeRadiusBlip = nil

local initialized = false
local respawnSelectionPending = false
local respawnSelectionPendingAt = 0
local wasDeadLastTick = false
local kothSpawnParticipant = false
local reviveLocallyForKothRespawn

local function dprint(...)
    if not Config.Debug then return end
    local args = { ... }
    local out = '^3[HH_KOTH][CLIENT]^7 '
    for i = 1, #args do
        out = out .. tostring(args[i]) .. ' '
    end
    print(out)
end

local function notify(msg, ntype)
    TriggerEvent('QBCore:Notify', tostring(msg or ''), ntype or 'primary')
end

local function drawTopHudText(x, y, scale, text, r, g, b, a, center)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextScale(scale, scale)
    SetTextCentre(center == true)
    SetTextColour(r or 255, g or 255, b or 255, a or 255)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(tostring(text or ''))
    EndTextCommandDisplayText(x, y)
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then
        return false, hash
    end

    RequestModel(hash)
    local timeout = GetGameTimer() + 10000
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do
        Wait(0)
    end

    return HasModelLoaded(hash), hash
end

local function clearBlip(ref)
    if ref and DoesBlipExist(ref) then
        RemoveBlip(ref)
    end
end

local function clearActiveBlips()
    clearBlip(activeFlagBlip)
    clearBlip(activeRadiusBlip)
    activeFlagBlip = nil
    activeRadiusBlip = nil
end

local function updateActiveFlagBlips()
    clearActiveBlips()

    if not state.sessionActive or not state.currentFlag then
        return
    end

    local flag = state.currentFlag

    activeFlagBlip = AddBlipForCoord(flag.x, flag.y, flag.z)
    SetBlipSprite(activeFlagBlip, 304)
    SetBlipScale(activeFlagBlip, 1.0)
    SetBlipColour(activeFlagBlip, 1)
    SetBlipAsShortRange(activeFlagBlip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('KOTH Active Flag')
    EndTextCommandSetBlipName(activeFlagBlip)

    activeRadiusBlip = AddBlipForRadius(flag.x, flag.y, flag.z, tonumber((Config.Flag or {}).Radius) or 120.0)
    SetBlipColour(activeRadiusBlip, 1)
    SetBlipAlpha(activeRadiusBlip, 96)
end

local function applyState(payload)
    if type(payload) ~= 'table' then
        return
    end

    state.windowOpen = payload.windowOpen == true
    state.sessionActive = payload.sessionActive == true
    state.currentFlagIndex = payload.currentFlagIndex
    state.currentFlag = payload.currentFlag
    state.ownerGang = payload.ownerGang
    state.holdScores = payload.holdScores or {}
    state.holdScoreLabels = payload.holdScoreLabels or {}
    state.roundEndsAt = tonumber(payload.roundEndsAt) or 0
    state.serverNow = tonumber(payload.serverNow) or 0
    state.syncedAtMs = GetGameTimer()
    state.yourGang = payload.yourGang
    state.yourWarpoints = tonumber(payload.yourWarpoints) or state.yourWarpoints or 0

    if not state.sessionActive then
        kothSpawnParticipant = false
    end

    updateActiveFlagBlips()
end

local function refreshState()
    local ok, payload = pcall(function()
        return lib.callback.await('hh_koth:server:getState', false)
    end)
    if ok and type(payload) == 'table' then
        applyState(payload)
    end
end

local function getEstimatedServerNow()
    local baseNow = tonumber(state.serverNow) or 0
    local syncedAt = tonumber(state.syncedAtMs) or 0
    if baseNow <= 0 or syncedAt <= 0 then
        return 0
    end
    local elapsed = math.floor(math.max(0, GetGameTimer() - syncedAt) / 1000)
    return baseNow + elapsed
end

local function buildScoreboardRows()
    local rows = {}
    for gangId, score in pairs(state.holdScores or {}) do
        local gid = tostring(gangId)
        local label = tostring((state.holdScoreLabels or {})[gid] or gid)
        rows[#rows + 1] = {
            id = gid,
            label = label,
            score = math.max(0, math.floor(tonumber(score) or 0))
        }
    end

    table.sort(rows, function(a, b)
        if a.score == b.score then
            return a.label < b.label
        end
        return a.score > b.score
    end)
    return rows
end

local function requestTeleport(target)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:teleportPlayer', false, target)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Teleport request failed.', 'error')
        return false
    end

    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
    if res.ok == true then
        local t = tostring(target or '')
        if t == 'rebel' then
            kothSpawnParticipant = false
        elseif t == 'koth' or string.sub(t, 1, 11) == 'koth_trader' then
            kothSpawnParticipant = true
        end
        dprint('Teleport success', t, 'kothSpawnParticipant=', tostring(kothSpawnParticipant), 'sessionActive=', tostring(state.sessionActive))
    else
        dprint('Teleport failed', tostring(target), tostring(res.msg or 'no_msg'))
    end
    return res.ok == true
end

local function requestRespawnKitRestore()
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:restoreRespawnKit', false)
    end)
    if not ok or type(res) ~= 'table' then
        notify('KOTH kit restore failed.', 'error')
        return false
    end

    if res.msg and tostring(res.msg) ~= '' then
        notify(res.msg, res.ok and 'success' or 'error')
    end
    return res.ok == true
end

local function getKothSpawnTraders()
    local out = {}
    for _, trader in ipairs(Config.Traders or {}) do
        local id = tostring(trader.id or '')
        if string.sub(id, 1, 11) == 'koth_trader' and trader.coords then
            out[#out + 1] = {
                id = id,
                label = tostring(trader.label or id),
                coords = trader.coords
            }
        end
    end

    table.sort(out, function(a, b)
        return tostring(a.id) < tostring(b.id)
    end)

    return out
end

local function openKothSpawnSelector(backMenuId, menuTitle)
    local traders = getKothSpawnTraders()
    if #traders < 1 then
        notify('No KOTH spawn points configured.', 'error')
        return
    end

    local options = {}
    for i, trader in ipairs(traders) do
        options[#options + 1] = {
            title = trader.label,
            description = ('KOTH Spawn %d'):format(i),
            onSelect = function()
                requestTeleport(trader.id)
            end
        }
    end

    local ctx = {
        id = 'hh_koth_spawn_selector',
        title = menuTitle or 'Select KOTH Spawn',
        options = options
    }
    if backMenuId and backMenuId ~= '' then
        ctx.menu = backMenuId
    end

    lib.registerContext(ctx)
    lib.showContext('hh_koth_spawn_selector')
end

local function isPlayerInActiveKothZone()
    if not initialized or not state.windowOpen or not state.sessionActive or not state.currentFlag then
        return false
    end

    local ped = PlayerPedId()
    if not ped or ped == 0 then
        return false
    end

    local p = GetEntityCoords(ped)
    local f = state.currentFlag
    local radius = tonumber((Config.Flag or {}).Radius) or 120.0
    local dist = #(vector3(p.x, p.y, p.z) - vector3(f.x, f.y, f.z))
    return dist <= radius
end

local function shouldBypassEmsDeathNow()
    local inActiveZone = isPlayerInActiveKothZone()
    local bypass = (kothSpawnParticipant == true) and (state.sessionActive == true)
    return bypass, {
        participant = kothSpawnParticipant == true,
        sessionActive = state.sessionActive == true,
        windowOpen = state.windowOpen == true,
        inActiveFlagZone = inActiveZone == true,
        currentFlagIndex = state.currentFlagIndex
    }
end

local function prepareKothRespawnPending(reason)
    if respawnSelectionPending then
        return true
    end

    respawnSelectionPending = true
    respawnSelectionPendingAt = GetGameTimer()
    TriggerServerEvent('hh_koth:server:queueRespawnKitRestore')
    dprint('Prepared KOTH respawn pending', tostring(reason or 'unknown'))
    return true
end

local function tryHandleKothRespawnNow()
    if not respawnSelectionPending then
        dprint('TryHandleKothRespawn skipped: no pending respawn')
        return false
    end

    respawnSelectionPending = false
    respawnSelectionPendingAt = 0

    reviveLocallyForKothRespawn()
    CreateThread(function()
        Wait(600)
        requestRespawnKitRestore()
        openKothSpawnSelector(nil, 'Choose KOTH Respawn')
    end)

    dprint('TryHandleKothRespawn handled successfully')
    return true
end

local function requestKuruma(traderId)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:spawnKuruma', false, traderId)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Kuruma spawn failed.', 'error')
        return
    end

    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
end

local function purchaseCashItem(itemId)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:buyCashItem', false, itemId)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Purchase failed.', 'error')
        return false
    end
    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
    if res.ok then
        refreshState()
    end
    return res.ok == true
end

local function purchaseWarpointItem(itemId)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:buyWarpointItem', false, itemId)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Purchase failed.', 'error')
        return false
    end
    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
    if res.ok then
        refreshState()
    end
    return res.ok == true
end

local function purchasePresetKit(kitId)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:buyPresetKit', false, kitId)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Purchase failed.', 'error')
        return false
    end
    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
    if res.ok then
        refreshState()
    end
    return res.ok == true
end

local function purchaseSavedKit(kitId)
    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:buySavedKit', false, kitId)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Purchase failed.', 'error')
        return false
    end
    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
    if res.ok then
        refreshState()
    end
    return res.ok == true
end

local function saveLastPurchaseKitPrompt()
    local input = lib.inputDialog('Save Last Purchase As Kit', {
        { type = 'input', label = 'Kit Name', placeholder = 'My Push Kit', required = false, max = 32 }
    })

    local label = nil
    if input and input[1] then
        label = tostring(input[1])
    end

    local ok, res = pcall(function()
        return lib.callback.await('hh_koth:server:saveLastPurchaseKit', false, label)
    end)
    if not ok or type(res) ~= 'table' then
        notify('Failed to save kit.', 'error')
        return
    end

    notify(res.msg or 'Done.', res.ok and 'success' or 'error')
end

local function openCashShopMenu(data)
    local options = {}
    for _, row in ipairs(data.cashItems or {}) do
        local item = row
        local desc = ('x%d'):format(item.amount)
        if item.usesTier == true then
            desc = ('Tier %d | x%d'):format(tonumber(item.tier or item.level) or 1, item.amount)
        end
        options[#options + 1] = {
            title = ('%s ($%s)'):format(item.label, item.priceCash),
            description = desc,
            disabled = item.locked == true,
            onSelect = function()
                purchaseCashItem(item.id)
            end
        }
    end

    if #options < 1 then
        options[1] = {
            title = 'No cash items configured',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'hh_koth_cash_shop',
        title = 'KOTH Blackmarket (Cash)',
        menu = 'hh_koth_trader_main',
        options = options
    })
    lib.showContext('hh_koth_cash_shop')
end

local function openWarpointShopMenu(data)
    local options = {}
    for _, row in ipairs(data.warpointItems or {}) do
        local item = row
        options[#options + 1] = {
            title = ('%s (%d WP)'):format(item.label, item.priceWarpoints),
            description = ('x%d | Gang Warpoints: %d'):format(item.amount, tonumber(data.warpoints) or 0),
            onSelect = function()
                purchaseWarpointItem(item.id)
            end
        }
    end

    if #options < 1 then
        options[1] = {
            title = 'No warpoint items configured',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'hh_koth_wp_shop',
        title = 'Warpoint Trader',
        menu = 'hh_koth_trader_main',
        options = options
    })
    lib.showContext('hh_koth_wp_shop')
end

local function openPresetKitMenu(data)
    local options = {}
    for _, row in ipairs(data.kitPresets or {}) do
        local kit = row
        options[#options + 1] = {
            title = ('%s ($%s)'):format(kit.label, kit.priceCash),
            description = ('Lvl %d preset'):format(kit.level),
            disabled = kit.locked == true,
            onSelect = function()
                purchasePresetKit(kit.id)
            end
        }
    end

    if #options < 1 then
        options[1] = {
            title = 'No preset kits configured',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'hh_koth_preset_kits',
        title = 'Preset Kits',
        menu = 'hh_koth_trader_main',
        options = options
    })
    lib.showContext('hh_koth_preset_kits')
end

local function openSavedKitMenu(data)
    local options = {}
    for _, row in ipairs(data.savedKits or {}) do
        local kit = row
        options[#options + 1] = {
            title = ('%s ($%s)'):format(kit.label, kit.priceCash),
            description = 'Saved personal kit',
            onSelect = function()
                purchaseSavedKit(kit.id)
            end
        }
    end

    if #options < 1 then
        options[1] = {
            title = 'No saved kits yet',
            description = 'Buy with cash first, then save a kit.',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'hh_koth_saved_kits',
        title = 'Saved Kits',
        menu = 'hh_koth_trader_main',
        options = options
    })
    lib.showContext('hh_koth_saved_kits')
end

local function openTraderMainMenu(traderId)
    local ok, data = pcall(function()
        return lib.callback.await('hh_koth:server:getTraderData', false)
    end)
    if not ok or type(data) ~= 'table' or data.ok ~= true then
        notify('Unable to open trader right now.', 'error')
        return
    end

    local blackmarketTier = tonumber(data.blackmarketTier) or tonumber(data.traderLevel) or 1
    local header = ('Gang WP: %d | Blackmarket Tier %d'):format(
        tonumber(data.warpoints) or 0,
        blackmarketTier
    )
    if Config.Debug and data.blackmarketTierSource then
        header = ('%s [%s]'):format(header, tostring(data.blackmarketTierSource))
    end

    local traderKey = tostring(traderId or '')
    local isRebelTrader = traderKey == 'rebel_trader'
    local isKothTrader = not isRebelTrader

    local options = {
        {
            title = 'Blackmarket (Cash)',
            description = header,
            onSelect = function()
                openCashShopMenu(data)
            end
        },
        {
            title = 'Warpoint Trader',
            description = header,
            onSelect = function()
                openWarpointShopMenu(data)
            end
        },
        {
            title = 'Preset Kits',
            description = 'Buy a configured loadout kit with cash',
            onSelect = function()
                openPresetKitMenu(data)
            end
        },
        {
            title = 'Saved Kits',
            description = 'Buy one of your saved personal kits',
            onSelect = function()
                openSavedKitMenu(data)
            end
        },
        {
            title = 'Save Last Purchase As Kit',
            description = 'Stores your most recent cash purchases as a reusable kit',
            onSelect = function()
                saveLastPurchaseKitPrompt()
            end
        },
        {
            title = 'Spawn Armored Kuruma',
            description = 'Spawns a gang Kuruma at this trader\'s configured location',
            onSelect = function()
                requestKuruma(traderKey)
            end
        }
    }

    if isRebelTrader then
        options[#options + 1] = {
            title = 'Spawn at KOTH',
            description = 'Choose one of the KOTH NPC spawn points',
            onSelect = function()
                openKothSpawnSelector('hh_koth_trader_main', 'Select KOTH Spawn')
            end
        }
    end

    if isKothTrader then
        options[#options + 1] = {
            title = 'Spawn at Rebel',
            description = 'Teleport back to Rebel trader area',
            onSelect = function()
                requestTeleport('rebel')
            end
        }
    end

    if data.windowOpen ~= true then
        options[#options + 1] = {
            title = 'KOTH Window Closed',
            description = Config.Locale and Config.Locale.EventInactive or 'KOTH is offline right now.',
            disabled = true
        }
    elseif data.sessionActive and data.currentFlag then
        local roundLeft = tonumber(data.roundTimeLeft) or 0
        local mins = math.floor(roundLeft / 60)
        local secs = roundLeft % 60
        options[#options + 1] = {
            title = 'Current Flag',
            description = ('%s | Round ends in %02d:%02d'):format(data.currentFlag.label or 'Unknown', mins, secs),
            disabled = true
        }
    end

    lib.registerContext({
        id = 'hh_koth_trader_main',
        title = ('KOTH Trader (%s)'):format(tostring(traderId or 'market')),
        options = options
    })

    lib.showContext('hh_koth_trader_main')
end
local function attemptCapture(flagIndex)
    if not state.windowOpen or not state.sessionActive then
        notify(Config.Locale and Config.Locale.EventInactive or 'KOTH is inactive right now.', 'error')
        return
    end

    if tonumber(state.currentFlagIndex) ~= tonumber(flagIndex) then
        notify(Config.Locale and Config.Locale.NoActiveFlag or 'No active flag right now.', 'error')
        return
    end

    local duration = math.max(1000, math.floor((tonumber((Config.Flag or {}).CaptureSeconds) or 8) * 1000))

    local ok = lib.progressCircle({
        duration = duration,
        label = 'Capturing zone...',
        canCancel = true,
        disable = {
            move = true,
            car = true,
            combat = true
        }
    })

    if not ok then
        notify(Config.Locale and Config.Locale.CaptureFailed or 'Capture cancelled.', 'error')
        return
    end

    local success, res = pcall(function()
        return lib.callback.await('hh_koth:server:completeCapture', false, flagIndex)
    end)
    if not success or type(res) ~= 'table' then
        notify(Config.Locale and Config.Locale.CaptureFailed or 'Capture failed.', 'error')
        return
    end

    notify(res.msg or (Config.Locale and Config.Locale.CaptureFailed or 'Capture failed.'), res.ok and 'success' or 'error')
    refreshState()
end

local function createStaticFlagBlips()
    for i = 1, #staticFlagBlips do
        clearBlip(staticFlagBlips[i])
    end
    staticFlagBlips = {}

    local showedKothFlagLegend = false

    for i, flag in ipairs(Config.Flags or {}) do
        local blip = AddBlipForCoord(flag.coords.x, flag.coords.y, flag.coords.z)
        SetBlipSprite(blip, 161)
        SetBlipScale(blip, 0.65)
        SetBlipColour(blip, 0)
        SetBlipAsShortRange(blip, true)
        if showedKothFlagLegend then
            SetBlipHiddenOnLegend(blip, true)
        else
            showedKothFlagLegend = true
        end
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString('KOTH Flag')
        EndTextCommandSetBlipName(blip)
        staticFlagBlips[#staticFlagBlips + 1] = blip
    end
end

local function createTraderBlips()
    for i = 1, #traderBlips do
        clearBlip(traderBlips[i])
    end
    traderBlips = {}

    local showedKothDealerLegend = false

    for _, trader in ipairs(Config.Traders or {}) do
        local b = AddBlipForCoord(trader.coords.x, trader.coords.y, trader.coords.z)
        SetBlipSprite(b, 110)
        SetBlipScale(b, 0.8)
        SetBlipColour(b, 5)
        SetBlipAsShortRange(b, true)
        if showedKothDealerLegend then
            SetBlipHiddenOnLegend(b, true)
        else
            showedKothDealerLegend = true
        end
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString('KOTH Dealer')
        EndTextCommandSetBlipName(b)
        traderBlips[#traderBlips + 1] = b
    end
end

local function spawnFlagObjects()
    local modelName = tostring((Config.Flag or {}).Model or 'prop_flagpole_2b')
    local ok, modelHash = loadModel(modelName)
    if not ok then
        dprint('failed to load flag model', modelName)
        return
    end

    local topFlagName = tostring((Config.Flag or {}).TopFlagModel or '')
    local hasTopFlag = topFlagName ~= ''
    local topFlagOk, topFlagHash = false, nil
    if hasTopFlag then
        topFlagOk, topFlagHash = loadModel(topFlagName)
        if not topFlagOk then
            dprint('failed to load top flag model', topFlagName)
        end
    end

    for i = 1, #flagTargetZones do
        local zoneName = flagTargetZones[i]
        if zoneName and zoneName ~= '' then
            pcall(function()
                exports['qb-target']:RemoveZone(zoneName)
            end)
        end
    end
    flagTargetZones = {}

    for i, row in ipairs(Config.Flags or {}) do
        local zoneName = ('hh_koth_flag_capture_%d'):format(i)
        flagTargetZones[#flagTargetZones + 1] = zoneName

        local zoneAdded = pcall(function()
            exports['qb-target']:AddCircleZone(
                zoneName,
                vector3(row.coords.x, row.coords.y, row.coords.z),
                tonumber((Config.Flag or {}).TargetRadius) or 2.0,
                {
                    name = zoneName,
                    useZ = true,
                    debugPoly = false
                },
                {
                    options = {
                        {
                            icon = 'fas fa-flag',
                            label = 'Capture Flag',
                            action = function()
                                attemptCapture(i)
                            end,
                            canInteract = function()
                                return state.windowOpen and state.sessionActive and tonumber(state.currentFlagIndex) == tonumber(i)
                            end
                        }
                    },
                    distance = tonumber((Config.Flag or {}).InteractionDistance) or 3.0
                }
            )
        end)
        if not zoneAdded then
            dprint('AddCircleZone unavailable or failed for', zoneName)
        end

        local poleZOffset = tonumber((Config.Flag or {}).PoleZOffset) or 0.0
        local poleObj = CreateObject(modelHash, row.coords.x, row.coords.y, row.coords.z + poleZOffset, false, false, false)
        if poleObj and poleObj ~= 0 then
            PlaceObjectOnGroundProperly(poleObj)
            SetEntityHeading(poleObj, row.coords.w or 0.0)
            FreezeEntityPosition(poleObj, true)
            SetEntityInvincible(poleObj, true)
            SetEntityAsMissionEntity(poleObj, true, true)

            local topFlagObj = nil
            if topFlagOk and topFlagHash then
                local topZOffset = tonumber((Config.Flag or {}).TopFlagZOffset) or 9.2
                topFlagObj = CreateObject(topFlagHash, row.coords.x, row.coords.y, row.coords.z + topZOffset, false, false, false)
                if topFlagObj and topFlagObj ~= 0 then
                    SetEntityHeading(topFlagObj, row.coords.w or 0.0)
                    FreezeEntityPosition(topFlagObj, true)
                    SetEntityInvincible(topFlagObj, true)
                    SetEntityAsMissionEntity(topFlagObj, true, true)
                end
            end

            flagObjects[i] = {
                pole = poleObj,
                topFlag = topFlagObj
            }

            exports['qb-target']:AddTargetEntity(poleObj, {
                options = {
                    {
                        icon = 'fas fa-flag',
                        label = 'Capture Flag',
                        action = function()
                            attemptCapture(i)
                        end,
                        canInteract = function()
                            return state.windowOpen and state.sessionActive and tonumber(state.currentFlagIndex) == tonumber(i)
                        end
                    }
                },
                distance = tonumber((Config.Flag or {}).InteractionDistance) or 3.0
            })
        end
    end

    SetModelAsNoLongerNeeded(modelHash)
    if topFlagOk and topFlagHash then
        SetModelAsNoLongerNeeded(topFlagHash)
    end
end

local function spawnTraders()
    for _, row in ipairs(Config.Traders or {}) do
        local ok, modelHash = loadModel(row.pedModel)
        if ok then
            local ped = CreatePed(4, modelHash, row.coords.x, row.coords.y, row.coords.z - 1.0, row.coords.w or 0.0, false, true)
            if ped and ped ~= 0 then
                SetEntityAsMissionEntity(ped, true, true)
                SetBlockingOfNonTemporaryEvents(ped, true)
                SetPedCanRagdoll(ped, false)
                FreezeEntityPosition(ped, true)
                SetEntityInvincible(ped, true)

                traderPeds[#traderPeds + 1] = ped

                local traderId = tostring(row.id or 'trader')
                exports['qb-target']:AddTargetEntity(ped, {
                    options = {
                        {
                            icon = 'fas fa-gun',
                            label = 'Open Trader',
                            action = function()
                                openTraderMainMenu(traderId)
                            end
                        }
                    },
                    distance = 2.5
                })
            end
            SetModelAsNoLongerNeeded(modelHash)
        else
            dprint('failed to load trader model', tostring(row.pedModel))
        end
    end
end
local function cleanupEntities()
    for _, data in pairs(flagObjects) do
        if type(data) == 'table' then
            if data.pole and DoesEntityExist(data.pole) then
                DeleteEntity(data.pole)
            end
            if data.topFlag and DoesEntityExist(data.topFlag) then
                DeleteEntity(data.topFlag)
            end
        elseif data and DoesEntityExist(data) then
            -- Backward compatibility if an older entry shape is present.
            DeleteEntity(data)
        end
    end
    flagObjects = {}

    for i = 1, #flagTargetZones do
        local zoneName = flagTargetZones[i]
        if zoneName and zoneName ~= '' then
            pcall(function()
                exports['qb-target']:RemoveZone(zoneName)
            end)
        end
    end
    flagTargetZones = {}

    for _, ped in ipairs(traderPeds) do
        if ped and DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
    traderPeds = {}
end

local function setupWorld()
    if initialized then return end
    initialized = true

    createStaticFlagBlips()
    createTraderBlips()
    spawnFlagObjects()
    spawnTraders()
    refreshState()
end

RegisterNetEvent('hh_koth:client:syncState', function(payload)
    applyState(payload)
end)

RegisterNetEvent('hh_koth:client:teleportTo', function(coords)
    if type(coords) ~= 'table' then return end

    local ped = PlayerPedId()
    DoScreenFadeOut(350)
    while not IsScreenFadedOut() do
        Wait(0)
    end

    SetEntityCoordsNoOffset(ped, tonumber(coords.x) or 0.0, tonumber(coords.y) or 0.0, tonumber(coords.z) or 0.0, false, false, false)
    SetEntityHeading(ped, tonumber(coords.w) or 0.0)

    Wait(200)
    DoScreenFadeIn(350)
end)

reviveLocallyForKothRespawn = function()
    local ped = PlayerPedId()
    if not ped or ped == 0 then
        return
    end

    local pos = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    NetworkResurrectLocalPlayer(pos.x, pos.y, pos.z, heading, true, false)
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 0)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    ClearPedTasksImmediately(ped)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)
end

RegisterNetEvent('hh_koth:client:tryHandleRespawn', function(cb)
    local done = type(cb) == 'function' and cb or function() end
    done(tryHandleKothRespawnNow() == true)
end)

RegisterNetEvent('hh_koth:client:shouldBypassEmsDeath', function(cb)
    local done = type(cb) == 'function' and cb or function() end
    local shouldBypass, details = shouldBypassEmsDeathNow()
    dprint('shouldBypassEmsDeath event', 'bypass=', tostring(shouldBypass), json.encode(details or {}))
    done(shouldBypass == true)
end)

RegisterNetEvent('hh_koth:client:prepareRespawnPending', function(reason)
    prepareKothRespawnPending(reason or 'event')
end)

exports('ShouldBypassEmsDeath', function()
    local shouldBypass, details = shouldBypassEmsDeathNow()
    dprint('ShouldBypassEmsDeath export', 'bypass=', tostring(shouldBypass), json.encode(details or {}))
    return shouldBypass == true, details
end)

exports('PrepareKothRespawn', function(reason)
    return prepareKothRespawnPending(reason or 'export')
end)

exports('TryHandleRespawn', function()
    return tryHandleKothRespawnNow() == true
end)

RegisterNetEvent('hospital:client:SendToHospital', function()
    if not respawnSelectionPending then
        return
    end

    respawnSelectionPending = false
    respawnSelectionPendingAt = 0

    CreateThread(function()
        Wait(1800)
        requestRespawnKitRestore()
        openKothSpawnSelector(nil, 'Choose KOTH Respawn')
    end)
end)

RegisterNetEvent('hh_koth:client:warpIntoVehicle', function(netId)
    local id = tonumber(netId) or 0
    if id <= 0 then return end

    local timeout = GetGameTimer() + 6000
    while GetGameTimer() < timeout do
        local veh = NetToVeh(id)
        if veh and veh ~= 0 and DoesEntityExist(veh) then
            TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
            return
        end
        Wait(50)
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1500)
    setupWorld()
end)

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    Wait(500)
    setupWorld()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    cleanupEntities()
    clearActiveBlips()

    for i = 1, #staticFlagBlips do
        clearBlip(staticFlagBlips[i])
    end
    staticFlagBlips = {}

    for i = 1, #traderBlips do
        clearBlip(traderBlips[i])
    end
    traderBlips = {}
end)

CreateThread(function()
    while true do
        Wait(15000)
        if initialized then
            refreshState()
        end
    end
end)

CreateThread(function()
    while true do
        if initialized and state.sessionActive and isPlayerInActiveKothZone() then
            local rows = buildScoreboardRows()
            local visibleRows = math.min(#rows, 6)
            local lineHeight = 0.022
            local lineCount = 2 + math.max(1, visibleRows)
            local panelHeight = (lineCount * lineHeight) + 0.006
            local panelTop = 0.016
            local panelCenterY = panelTop + (panelHeight * 0.5)
            local ownerGangId = state.ownerGang and tostring(state.ownerGang.id or '') or ''

            local serverNow = getEstimatedServerNow()
            local roundLeft = 0
            if serverNow > 0 and (tonumber(state.roundEndsAt) or 0) > 0 then
                roundLeft = math.max(0, math.floor((tonumber(state.roundEndsAt) or 0) - serverNow))
            end
            local mins = math.floor(roundLeft / 60)
            local secs = roundLeft % 60

            DrawRect(0.5, panelCenterY, 0.38, panelHeight, 0, 0, 0, 125)
            drawTopHudText(0.5, panelTop + 0.004, 0.34, ('KOTH Scoreboard  |  %02d:%02d'):format(mins, secs), 255, 255, 255, 255, true)

            local rowStartY = panelTop + 0.028
            if visibleRows < 1 then
                drawTopHudText(0.5, rowStartY, 0.31, 'No gang has captured yet.', 210, 210, 210, 245, true)
            else
                for i = 1, visibleRows do
                    local row = rows[i]
                    local isOwner = ownerGangId ~= '' and row.id == ownerGangId
                    local rr, gg, bb = 235, 235, 235
                    if isOwner then
                        rr, gg, bb = 255, 220, 90
                    end

                    drawTopHudText(
                        0.5,
                        rowStartY + ((i - 1) * lineHeight),
                        0.31,
                        ('%d) %s  -  %d'):format(i, tostring(row.label or row.id), tonumber(row.score) or 0),
                        rr, gg, bb, 250, true
                    )
                end
            end

            Wait(0)
        else
            Wait(500)
        end
    end
end)

CreateThread(function()
    while true do
        Wait(1000)

        if initialized and state.sessionActive and state.currentFlag and state.windowOpen then
            local ped = PlayerPedId()
            local p = GetEntityCoords(ped)
            local f = state.currentFlag
            local dist = #(vector3(p.x, p.y, p.z) - vector3(f.x, f.y, f.z))

            if dist < 60.0 then
                DrawMarker(
                    1,
                    f.x, f.y, f.z - 1.0,
                    0.0, 0.0, 0.0,
                    0.0, 0.0, 0.0,
                    3.2, 3.2, 1.2,
                    255, 70, 70, 110,
                    false, false, 2, false, nil, nil, false
                )
            end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(300)

        if initialized then
            local ped = PlayerPedId()
            if ped and ped ~= 0 then
                local dead = IsEntityDead(ped) or IsPedFatallyInjured(ped)

                if dead and not wasDeadLastTick then
                    if isPlayerInActiveKothZone() then
                        prepareKothRespawnPending('active_zone_death')
                        dprint('Player died inside active KOTH zone, waiting for respawn selection')
                    end
                end

                if respawnSelectionPending and respawnSelectionPendingAt > 0 then
                    if (GetGameTimer() - respawnSelectionPendingAt) > 60000 then
                        -- Expire stale pending state (e.g. revived instead of respawning).
                        respawnSelectionPending = false
                        respawnSelectionPendingAt = 0
                    end
                end

                wasDeadLastTick = dead
            end
        end
    end
end)
