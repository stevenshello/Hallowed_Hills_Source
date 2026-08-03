local QBCore = exports['qb-core']:GetCoreObject()

local function notify(message, notifyType)
    TriggerEvent('QBCore:Notify', tostring(message or ''), notifyType or 'primary')
end

local function vec3FromNet(payload)
    if type(payload) ~= 'table' then return nil end
    local x, y, z = tonumber(payload.x), tonumber(payload.y), tonumber(payload.z)
    if not x or not y or not z then return nil end
    return vector3(x, y, z)
end

local function drawHelp(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, 1)
end

local function inputText(title, defaultText, maxLength)
    AddTextEntry('HH_CARBOOST_INPUT', tostring(title or 'Input'))
    DisplayOnscreenKeyboard(1, 'HH_CARBOOST_INPUT', '', tostring(defaultText or ''), '', '', '', maxLength or 32)
    while UpdateOnscreenKeyboard() == 0 do
        DisableAllControlActions(0)
        Wait(0)
    end
    if GetOnscreenKeyboardResult() then
        return GetOnscreenKeyboardResult()
    end
    return nil
end

local function playerHasAnyItem(itemNames)
    local data = QBCore.Functions.GetPlayerData() or {}
    local items = data.items or data.inventory or {}
    if type(items) ~= 'table' or type(itemNames) ~= 'table' then return false end

    local wanted = {}
    for i = 1, #itemNames do
        wanted[tostring(itemNames[i] or '')] = true
    end

    for _, item in pairs(items) do
        if type(item) == 'table' then
            local name = tostring(item.name or item.item or '')
            local amount = tonumber(item.amount or item.count or 0) or 0
            if wanted[name] and amount > 0 then
                return true
            end
        end
    end

    return false
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local deadline = GetGameTimer() + 10000
    while not HasModelLoaded(hash) and GetGameTimer() < deadline do
        Wait(10)
    end
    if not HasModelLoaded(hash) then return nil end
    return hash
end

local function removeBlipSafe(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
end

local Boost = {
    contract = nil,
    searchBlip = nil,
    searchRadiusBlip = nil,
    deliveryBlip = nil,
    vehicleBlip = nil,
    spawnedVehicle = nil,
    spawnedVehicleNet = nil,
    policeTrackers = {},
    lastPingAt = 0,
    hackInProgress = false
}

local function clearContractVisuals()
    removeBlipSafe(Boost.searchBlip)
    removeBlipSafe(Boost.searchRadiusBlip)
    removeBlipSafe(Boost.deliveryBlip)
    removeBlipSafe(Boost.vehicleBlip)
    Boost.searchBlip = nil
    Boost.searchRadiusBlip = nil
    Boost.deliveryBlip = nil
    Boost.vehicleBlip = nil
end

local function tryDeleteVehicle(entity)
    if not entity or entity == 0 then return end
    if not DoesEntityExist(entity) then return end
    NetworkRequestControlOfEntity(entity)
    local deadline = GetGameTimer() + 1500
    while not NetworkHasControlOfEntity(entity) and GetGameTimer() < deadline do
        Wait(0)
        NetworkRequestControlOfEntity(entity)
    end
    SetEntityAsMissionEntity(entity, true, true)
    DeleteVehicle(entity)
end

local function clearLocalContract(reason)
    Boost.contract = nil
    Boost.lastPingAt = 0
    Boost.hackInProgress = false
    clearContractVisuals()
    if Boost.spawnedVehicle and DoesEntityExist(Boost.spawnedVehicle) then
        tryDeleteVehicle(Boost.spawnedVehicle)
    end
    Boost.spawnedVehicle = nil
    Boost.spawnedVehicleNet = nil
    if reason then
        notify(('Boost ended: %s'):format(tostring(reason)), 'primary')
    end
end

local function ensureContractBlips()
    local c = Boost.contract
    if type(c) ~= 'table' then return end

    if c.searchArea and c.searchArea.center and not Boost.searchBlip then
        local center = vec3FromNet(c.searchArea.center) or c.searchArea.center
        if center then
            Boost.searchBlip = AddBlipForCoord(center.x, center.y, center.z)
            SetBlipSprite(Boost.searchBlip, 161)
            SetBlipScale(Boost.searchBlip, 0.9)
            SetBlipColour(Boost.searchBlip, 5)
            SetBlipAsShortRange(Boost.searchBlip, false)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString('Boost Search Zone')
            EndTextCommandSetBlipName(Boost.searchBlip)

            local radius = tonumber(c.searchArea.radius or 0.0) or 0.0
            if radius > 1.0 then
                Boost.searchRadiusBlip = AddBlipForRadius(center.x, center.y, center.z, radius + 0.0)
                SetBlipColour(Boost.searchRadiusBlip, 1)
                SetBlipAlpha(Boost.searchRadiusBlip, 85)
            end
        end
    end

    if c.delivery and not Boost.deliveryBlip then
        local d = vec3FromNet(c.delivery) or c.delivery
        if d then
            Boost.deliveryBlip = AddBlipForCoord(d.x, d.y, d.z)
            SetBlipSprite(Boost.deliveryBlip, 617)
            SetBlipScale(Boost.deliveryBlip, 0.9)
            SetBlipColour(Boost.deliveryBlip, 46)
            SetBlipAsShortRange(Boost.deliveryBlip, false)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString('Dead Drop')
            EndTextCommandSetBlipName(Boost.deliveryBlip)
        end
    end

    if c.vehicleNetId and tonumber(c.vehicleNetId) and tonumber(c.vehicleNetId) > 0 then
        local veh = NetToVeh(tonumber(c.vehicleNetId))
        if veh and veh ~= 0 and DoesEntityExist(veh) and not Boost.vehicleBlip then
            Boost.vehicleBlip = AddBlipForEntity(veh)
            SetBlipSprite(Boost.vehicleBlip, 225)
            SetBlipScale(Boost.vehicleBlip, 0.9)
            SetBlipColour(Boost.vehicleBlip, 3)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentString('Boost Vehicle')
            EndTextCommandSetBlipName(Boost.vehicleBlip)
        end
    end
end

local function spawnBoostVehicleIfOwner()
    local c = Boost.contract
    if type(c) ~= 'table' then return end
    if c.status ~= 'active' then return end
    if c.isOwner ~= true then return end
    if Boost.spawnedVehicle and DoesEntityExist(Boost.spawnedVehicle) then return end

    local spawn = c.spawn
    if type(spawn) ~= 'table' then return end

    local model = tostring(c.vehicleModel or '')
    if model == '' then return end

    local hash = loadModel(model)
    if not hash then
        notify(('Could not load vehicle model: %s'):format(model), 'error')
        return
    end

    local x, y, z, w = tonumber(spawn.x), tonumber(spawn.y), tonumber(spawn.z), tonumber(spawn.w)
    if not x or not y or not z then return end
    local vehicle = CreateVehicle(hash, x, y, z, w or 0.0, true, true)
    if not vehicle or vehicle == 0 then
        notify('Failed to spawn boost vehicle.', 'error')
        return
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleDoorsLocked(vehicle, 2)
    SetVehicleDoorsLockedForAllPlayers(vehicle, true)
    SetVehicleEngineOn(vehicle, false, true, true)
    SetVehicleAlarm(vehicle, true)
    StartVehicleAlarm(vehicle)

    local plate = ('HH%04d'):format(tonumber(c.contractId) or math.random(1, 9999))
    SetVehicleNumberPlateText(vehicle, plate)

    local netId = VehToNet(vehicle)
    SetNetworkIdCanMigrate(netId, true)

    Boost.spawnedVehicle = vehicle
    Boost.spawnedVehicleNet = netId
    SetModelAsNoLongerNeeded(hash)
end

local function runHackMinigame(durationSeconds, steps)
    local durationMs = math.max(1000, math.floor((tonumber(durationSeconds) or 30) * 1000))
    local stepsCount = math.max(1, math.floor(tonumber(steps) or 5))
    local slice = math.max(800, math.floor(durationMs / stepsCount))

    local keyPool = {
        { code = 38, label = 'E' },
        { code = 47, label = 'G' },
        { code = 23, label = 'F' },
        { code = 74, label = 'H' }
    }

    local started = GetGameTimer()
    for i = 1, stepsCount do
        local pick = keyPool[math.random(1, #keyPool)]
        local deadline = GetGameTimer() + slice
        local pressed = false

        while GetGameTimer() < deadline do
            Wait(0)
            DisableControlAction(0, 75, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            drawHelp(('Laptop intrusion (%d/%d)\nPress ~b~%s~s~ before timer ends'):format(i, stepsCount, pick.label))
            if IsControlJustPressed(0, pick.code) then
                pressed = true
                break
            end
        end

        if not pressed then
            return false, 'Failed input sequence'
        end
    end

    local elapsed = GetGameTimer() - started
    if elapsed < durationMs then
        Wait(durationMs - elapsed)
    end

    return true, 'Hack complete'
end

local function canHackNow()
    if Boost.hackInProgress then
        return false, 'Hack already in progress'
    end
    local c = Boost.contract
    if type(c) ~= 'table' or c.status ~= 'active' then
        return false, 'No active boost'
    end
    if c.trackerActive ~= true then
        return false, 'Tracker already disabled'
    end
    if not playerHasAnyItem(Config.RequiredLaptopItems or {}) then
        return false, 'You need a carboosting laptop'
    end

    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then
        return false, 'Get in the boost vehicle first'
    end

    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 then
        return false, 'No vehicle'
    end

    local model = tostring(c.vehicleModel or '')
    if model == '' or GetEntityModel(veh) ~= joaat(model) then
        return false, 'You are not in the boost vehicle'
    end

    if c.requiresDualRole == true then
        local driver = GetPedInVehicleSeat(veh, -1)
        if driver == ped then
            return false, 'Passenger must perform hacks on this contract'
        end
    end

    return true, ''
end

local function doHack()
    local ok, reason = canHackNow()
    if not ok then
        notify(reason, 'error')
        return
    end

    local c = Boost.contract
    Boost.hackInProgress = true
    notify(('Starting laptop hack (%d remaining)...'):format(math.max(0, (tonumber(c.hacksRequired) or 1) - (tonumber(c.hacksDone) or 0))), 'primary')

    local mg = Config.Minigame or {}
    local success, message = runHackMinigame(mg.durationSeconds or 30, mg.codeBlocks or 5)

    Boost.hackInProgress = false
    TriggerServerEvent('hh_carboosting:server:recordHackResult', c.contractId, success == true)
    notify(success and 'Hack successful.' or ('Hack failed: %s'):format(tostring(message)), success and 'success' or 'error')
end

local function tryCompleteDelivery()
    local c = Boost.contract
    if type(c) ~= 'table' then return end
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then
        notify('Deliver the boost vehicle, not on foot.', 'error')
        return
    end

    local veh = GetVehiclePedIsIn(ped, false)
    if not veh or veh == 0 then return end
    local model = tostring(c.vehicleModel or '')
    if model == '' or GetEntityModel(veh) ~= joaat(model) then
        notify('This is not the boost vehicle.', 'error')
        return
    end

    local coords = GetEntityCoords(ped)
    TriggerServerEvent('hh_carboosting:server:completeDelivery', c.contractId, { coords = { x = coords.x, y = coords.y, z = coords.z } })
end

RegisterNetEvent('hh_carboosting:client:contractCreated', function(payload)
    if type(payload) ~= 'table' or type(payload.data) ~= 'table' then return end
    Boost.contract = payload.data
    Boost.spawnedVehicle = nil
    Boost.spawnedVehicleNet = nil
    clearContractVisuals()
    ensureContractBlips()
end)

RegisterNetEvent('hh_carboosting:client:contractUpdated', function(payload)
    if type(payload) ~= 'table' or type(payload.data) ~= 'table' then return end
    Boost.contract = Boost.contract or {}
    for k, v in pairs(payload.data) do
        Boost.contract[k] = v
    end
    ensureContractBlips()
    spawnBoostVehicleIfOwner()
end)

RegisterNetEvent('hh_carboosting:client:contractRemoved', function(payload)
    local reason = type(payload) == 'table' and payload.reason or nil
    clearLocalContract(reason)
end)

RegisterNetEvent('hh_carboosting:client:policeTrackerStart', function(payload)
    if type(payload) ~= 'table' then return end
    local contractId = tonumber(payload.contractId or 0) or 0
    if contractId <= 0 then return end

    if Boost.policeTrackers[contractId] and Boost.policeTrackers[contractId].blip then
        return
    end

    local blip = AddBlipForCoord(0.0, 0.0, 0.0)
    SetBlipSprite(blip, 161)
    SetBlipScale(blip, 1.0)
    SetBlipColour(blip, 1)
    SetBlipAsShortRange(blip, false)
    SetBlipFlashes(blip, true)
    SetBlipFlashInterval(blip, 650)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('Boost Tracker (%s%s)'):format(tostring(payload.class or '?'), tostring(payload.tier or '')))
    EndTextCommandSetBlipName(blip)

    Boost.policeTrackers[contractId] = {
        blip = blip,
        lastSpeed = 0,
        lastAt = 0
    }

    notify(('Boost tracker activated: %s'):format(tostring(payload.model or 'vehicle')), 'error')
end)

RegisterNetEvent('hh_carboosting:client:policeTrackerPing', function(payload)
    if type(payload) ~= 'table' then return end
    local contractId = tonumber(payload.contractId or 0) or 0
    if contractId <= 0 then return end

    local tracker = Boost.policeTrackers[contractId]
    if not tracker or not tracker.blip or not DoesBlipExist(tracker.blip) then
        TriggerEvent('hh_carboosting:client:policeTrackerStart', { contractId = contractId, class = payload.class, tier = payload.tier, model = payload.model })
        tracker = Boost.policeTrackers[contractId]
    end
    if not tracker then return end

    local pos = vec3FromNet(payload.coords)
    if not pos then return end

    SetBlipCoords(tracker.blip, pos.x, pos.y, pos.z)
    SetBlipRoute(tracker.blip, true)
    SetBlipRouteColour(tracker.blip, 1)
    tracker.lastSpeed = tonumber(payload.speed) or 0
    tracker.lastAt = GetGameTimer()
end)

RegisterNetEvent('hh_carboosting:client:policeTrackerStop', function(payload)
    local contractId = type(payload) == 'table' and tonumber(payload.contractId or 0) or 0
    if contractId <= 0 then return end
    local tracker = Boost.policeTrackers[contractId]
    if tracker and tracker.blip then
        removeBlipSafe(tracker.blip)
    end
    Boost.policeTrackers[contractId] = nil
    notify('Boost tracker ended.', 'primary')
end)

RegisterNetEvent('hh_carboosting:client:crewInvite', function(payload)
    if type(payload) ~= 'table' then return end
    local crewId = tostring(payload.crewId or '')
    if crewId == '' then return end

    local menu = {
        { header = 'Crew Invite', isMenuHeader = true },
        { header = ('From: %s'):format(tostring(payload.fromName or 'Unknown')), txt = ('Crew: %s'):format(crewId), isMenuHeader = true },
        {
            header = 'Accept',
            params = { event = 'hh_carboosting:client:_respondInvite', args = { crewId = crewId, accepted = true } }
        },
        {
            header = 'Decline',
            params = { event = 'hh_carboosting:client:_respondInvite', args = { crewId = crewId, accepted = false } }
        }
    }
    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('hh_carboosting:client:_respondInvite', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:respondCrewInvite', args.crewId, args.accepted == true)
end)

local function openContractsMenu(menuData)
    local contracts = (menuData and menuData.contracts) or {}
    local rows = {
        { header = 'Boost Contracts', isMenuHeader = true },
    }

    for i = 1, #contracts do
        local c = contracts[i]
        local locked = c.unlocked ~= true
        local title = ('%s | $%s | %s chips | %s XP'):format(tostring(c.label), tostring(c.payout), tostring(c.chips), tostring(c.xp))
        local desc = locked and ('Locked: %s'):format(tostring(c.lockReason or 'progression')) or ('Hacks required: %s'):format(tostring(c.requiredHacks or '?'))
        rows[#rows + 1] = {
            header = locked and ('[LOCKED] %s'):format(title) or title,
            txt = desc,
            disabled = locked,
            params = { event = 'hh_carboosting:client:_requestContract', args = { key = c.key } }
        }
    end

    rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    exports['qb-menu']:openMenu(rows)
end

RegisterNetEvent('hh_carboosting:client:_requestContract', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:requestContract', args.key)
end)

local function openActiveContractMenu(menuData)
    local active = menuData and menuData.activeContract or Boost.contract
    if type(active) ~= 'table' then
        notify('No active contract.', 'error')
        return
    end

    local hacksDone = tonumber(active.hacksDone) or 0
    local hacksReq = tonumber(active.hacksRequired) or 1

    local rows = {
        { header = 'Active Boost', isMenuHeader = true },
        { header = tostring(active.contractLabel or 'Contract'), txt = ('Status: %s | Hacks: %d/%d'):format(tostring(active.status or '?'), hacksDone, hacksReq), isMenuHeader = true }
    }

    if active.status == 'offered' and active.isOwner == true then
        rows[#rows + 1] = { header = 'Start Contract', params = { event = 'hh_carboosting:client:_startContract', args = { id = active.contractId } } }
        rows[#rows + 1] = { header = 'Transfer Contract', params = { event = 'hh_carboosting:client:_transferContract', args = { id = active.contractId } } }
        rows[#rows + 1] = { header = 'Cancel Contract', params = { event = 'hh_carboosting:client:_cancelContract', args = { id = active.contractId } } }
    end

    if active.status == 'active' then
        rows[#rows + 1] = { header = 'Start Hack (30s)', params = { event = 'hh_carboosting:client:_doHack' } }
        rows[#rows + 1] = { header = 'Deliver Vehicle', params = { event = 'hh_carboosting:client:_deliver' } }
    end

    rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    exports['qb-menu']:openMenu(rows)
end

RegisterNetEvent('hh_carboosting:client:_startContract', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:startContract', args.id)
end)

RegisterNetEvent('hh_carboosting:client:_cancelContract', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:cancelContract', args.id)
end)

RegisterNetEvent('hh_carboosting:client:_transferContract', function(_)
    local target = inputText('Transfer to player ID', '', 6)
    local targetId = tonumber(target)
    if not targetId then
        notify('Invalid player id.', 'error')
        return
    end
    TriggerServerEvent('hh_carboosting:server:transferContract', targetId)
end)

RegisterNetEvent('hh_carboosting:client:_doHack', function()
    doHack()
end)

RegisterNetEvent('hh_carboosting:client:_deliver', function()
    tryCompleteDelivery()
end)

local function openCrewMenu(menuData)
    local crew = menuData and menuData.crew or {}
    local rows = {
        { header = 'Crew', isMenuHeader = true }
    }

    if crew.inCrew ~= true then
        rows[#rows + 1] = { header = 'Create Crew', params = { event = 'hh_carboosting:client:_createCrew' } }
    else
        rows[#rows + 1] = { header = ('Crew ID: %s'):format(tostring(crew.crewId or '?')), txt = crew.isLeader and 'Leader' or 'Member', isMenuHeader = true }
        if crew.isLeader == true then
            rows[#rows + 1] = { header = 'Invite Player ID', params = { event = 'hh_carboosting:client:_inviteCrew' } }
        end
        rows[#rows + 1] = { header = 'Leave Crew', params = { event = 'hh_carboosting:client:_leaveCrew' } }
    end

    rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    exports['qb-menu']:openMenu(rows)
end

RegisterNetEvent('hh_carboosting:client:_createCrew', function()
    TriggerServerEvent('hh_carboosting:server:createCrew')
end)

RegisterNetEvent('hh_carboosting:client:_inviteCrew', function()
    local target = inputText('Invite player ID', '', 6)
    local targetId = tonumber(target)
    if not targetId then
        notify('Invalid player id.', 'error')
        return
    end
    TriggerServerEvent('hh_carboosting:server:inviteCrew', targetId)
end)

RegisterNetEvent('hh_carboosting:client:_leaveCrew', function()
    TriggerServerEvent('hh_carboosting:server:leaveCrew')
end)

local function openStoreMenu()
    QBCore.Functions.TriggerCallback('hh_carboosting:server:getStoreData', function(res)
        if not res or res.success ~= true then
            notify(res and res.message or 'Store unavailable', 'error')
            return
        end
        local data = res.data or {}
        local rows = {
            { header = 'Boost Store', isMenuHeader = true },
            { header = ('Boost Chips: %s'):format(tostring(data.chips or 0)), isMenuHeader = true }
        }
        for i = 1, #(data.items or {}) do
            local item = data.items[i]
            rows[#rows + 1] = {
                header = ('%s (%s in stock)'):format(tostring(item.label), tostring(item.stock)),
                txt = ('Cost: %s chips | Gives: %sx %s'):format(tostring(item.cost), tostring(item.amount), tostring(item.item)),
                disabled = tonumber(item.stock or 0) <= 0,
                params = { event = 'hh_carboosting:client:_purchaseStore', args = { key = item.key } }
            }
        end
        rows[#rows + 1] = { header = 'Collect Pending Orders (at pickup)', params = { event = 'hh_carboosting:client:_collectStore' } }
        rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
        exports['qb-menu']:openMenu(rows)
    end)
end

RegisterNetEvent('hh_carboosting:client:_purchaseStore', function(args)
    if type(args) ~= 'table' then return end
    TriggerServerEvent('hh_carboosting:server:purchaseStoreItem', args.key)
end)

RegisterNetEvent('hh_carboosting:client:_collectStore', function()
    TriggerServerEvent('hh_carboosting:server:collectStoreOrders')
end)

local function openHistoryMenu()
    QBCore.Functions.TriggerCallback('hh_carboosting:server:getHistory', function(res)
        if not res or res.success ~= true then
            notify(res and res.message or 'History unavailable', 'error')
            return
        end
        local rows = {
            { header = 'Boost History (last 40)', isMenuHeader = true }
        }
        for i = 1, #(res.data or {}) do
            local h = res.data[i]
            local status = (tonumber(h.failed) or 0) == 1 and 'FAILED' or 'OK'
            rows[#rows + 1] = {
                header = ('%s %s | %s'):format(tostring(h.contract_key or ''), tostring(h.vehicle_model or ''), status),
                txt = ('$%s | %s chips | %s XP | %ss'):format(tostring(h.payout or 0), tostring(h.chips or 0), tostring(h.xp_gain or 0), tostring(h.completion_seconds or 0)),
                isMenuHeader = true
            }
        end
        rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
        exports['qb-menu']:openMenu(rows)
    end)
end

local function openLeaderboardMenu()
    QBCore.Functions.TriggerCallback('hh_carboosting:server:getLeaderboard', function(res)
        if not res or res.success ~= true then
            notify(res and res.message or 'Leaderboard unavailable', 'error')
            return
        end
        local rows = {
            { header = 'Boost Leaderboard (Top 25)', isMenuHeader = true }
        }
        for i = 1, #(res.data or {}) do
            local r = res.data[i]
            rows[#rows + 1] = {
                header = ('%d) %s (Lv %s)'):format(i, tostring(r.display_name or r.citizenid), tostring(r.level or 1)),
                txt = ('Boosts: %s | XP: %s | Chips: %s'):format(tostring(r.boosts_completed or 0), tostring(r.xp or 0), tostring(r.chips or 0)),
                isMenuHeader = true
            }
        end
        rows[#rows + 1] = { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
        exports['qb-menu']:openMenu(rows)
    end)
end

local function openProfileMenu(menuData)
    local profile = menuData and menuData.profile or {}
    local rows = {
        { header = 'Boost Profile', isMenuHeader = true },
        { header = ('Name: %s'):format(tostring(profile.displayName or '')), isMenuHeader = true },
        { header = ('Avatar URL: %s'):format(tostring(profile.avatarUrl or '')), isMenuHeader = true },
        { header = 'Edit Display Name', params = { event = 'hh_carboosting:client:_editName' } },
        { header = 'Edit Avatar URL', params = { event = 'hh_carboosting:client:_editAvatar' } },
        { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    }
    exports['qb-menu']:openMenu(rows)
end

RegisterNetEvent('hh_carboosting:client:_editName', function()
    local name = inputText('Boost Display Name', '', 32)
    if not name then return end
    TriggerServerEvent('hh_carboosting:server:updateProfile', name, nil)
end)

RegisterNetEvent('hh_carboosting:client:_editAvatar', function()
    local url = inputText('Avatar URL (optional)', '', 255)
    if not url then return end
    TriggerServerEvent('hh_carboosting:server:updateProfile', nil, url)
end)

RegisterNetEvent('hh_carboosting:client:openAdminHelp', function()
    local rows = {
        { header = 'Boost Admin', isMenuHeader = true },
        { header = 'Use server events:', txt = 'adminAdjustPlayer / adminGiveContract / adminGenerateForAll', isMenuHeader = true },
        { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
    }
    exports['qb-menu']:openMenu(rows)
end)

RegisterNetEvent('hh_carboosting:client:openMenu', function()
    QBCore.Functions.TriggerCallback('hh_carboosting:server:getMenuData', function(res)
        if not res or res.success ~= true then
            notify(res and res.message or 'Menu unavailable', 'error')
            return
        end

        local data = res.data or {}
        Boost.contract = data.activeContract
        ensureContractBlips()
        spawnBoostVehicleIfOwner()

        local profile = data.profile or {}
        local rows = {
            { header = 'Signal Exchange', isMenuHeader = true },
            { header = ('Level %s | XP %s | Chips %s'):format(tostring(profile.level or 1), tostring(profile.xp or 0), tostring(profile.chips or 0)), isMenuHeader = true },
            { header = data.hasLaptop and 'Laptop: OK' or 'Laptop: Missing', isMenuHeader = true },
            { header = 'Contracts', params = { event = 'hh_carboosting:client:_openContracts', args = data } },
            { header = 'Active Contract', params = { event = 'hh_carboosting:client:_openActive', args = data } },
            { header = 'Crew', params = { event = 'hh_carboosting:client:_openCrew', args = data } },
            { header = 'Store', params = { event = 'hh_carboosting:client:_openStore' } },
            { header = 'History', params = { event = 'hh_carboosting:client:_openHistory' } },
            { header = 'Leaderboard', params = { event = 'hh_carboosting:client:_openLeaderboard' } },
            { header = 'Profile', params = { event = 'hh_carboosting:client:_openProfile', args = data } },
            { header = 'Pinkslip Races', params = { event = 'hh_carboosting:client:_openRacing', args = data } },
            { header = 'Close', params = { event = 'qb-menu:closeMenu' } }
        }
        exports['qb-menu']:openMenu(rows)
    end)
end)

RegisterNetEvent('hh_carboosting:client:_openContracts', function(data) openContractsMenu(data) end)
RegisterNetEvent('hh_carboosting:client:_openActive', function(data) openActiveContractMenu(data) end)
RegisterNetEvent('hh_carboosting:client:_openCrew', function(data) openCrewMenu(data) end)
RegisterNetEvent('hh_carboosting:client:_openStore', function() openStoreMenu() end)
RegisterNetEvent('hh_carboosting:client:_openHistory', function() openHistoryMenu() end)
RegisterNetEvent('hh_carboosting:client:_openLeaderboard', function() openLeaderboardMenu() end)
RegisterNetEvent('hh_carboosting:client:_openProfile', function(data) openProfileMenu(data) end)
RegisterNetEvent('hh_carboosting:client:_openRacing', function(data) TriggerEvent('hh_carboosting:client:openRacingMenu', data) end)

CreateThread(function()
    while true do
        Wait(500)
        if type(Boost.contract) ~= 'table' then
            Wait(1500)
        else
            ensureContractBlips()
            spawnBoostVehicleIfOwner()
        end
    end
end)

CreateThread(function()
    while true do
        local sleep = 1250
        local c = Boost.contract
        if type(c) == 'table' and c.status == 'active' and c.trackerActive == true then
            local ped = PlayerPedId()
            if IsPedInAnyVehicle(ped, false) then
                local veh = GetVehiclePedIsIn(ped, false)
                local driver = GetPedInVehicleSeat(veh, -1)
                if driver == ped then
                    local model = tostring(c.vehicleModel or '')
                    if model ~= '' and GetEntityModel(veh) == joaat(model) then
                        local now = GetGameTimer()
                        local interval = math.max(1000, tonumber(Config.TrackingIntervalMs) or 3000)
                        if now - (Boost.lastPingAt or 0) >= interval then
                            Boost.lastPingAt = now
                            local coords = GetEntityCoords(veh)
                            local speed = math.floor(GetEntitySpeed(veh) * 2.236936)
                            TriggerServerEvent('hh_carboosting:server:trackerPing', c.contractId, { x = coords.x, y = coords.y, z = coords.z }, speed)
                        end
                        sleep = 250
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1250
        local c = Boost.contract
        if type(c) == 'table' and c.status == 'active' and c.vehicleNetId == nil then
            local ped = PlayerPedId()
            if IsPedInAnyVehicle(ped, false) then
                local veh = GetVehiclePedIsIn(ped, false)
                local model = tostring(c.vehicleModel or '')
                if model ~= '' and GetEntityModel(veh) == joaat(model) then
                    local pos = GetEntityCoords(ped)
                    local center = c.searchArea and (vec3FromNet(c.searchArea.center) or c.searchArea.center) or nil
                    local radius = c.searchArea and tonumber(c.searchArea.radius or 0.0) or 0.0
                    if center and radius and #(pos - center) <= (radius + 15.0) then
                        TriggerServerEvent('hh_carboosting:server:vehicleLocated', c.contractId, VehToNet(veh))
                        sleep = 2500
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1250
        local c = Boost.contract
        if type(c) == 'table' and c.status == 'active' and c.delivery then
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            local delivery = vec3FromNet(c.delivery) or c.delivery
            if delivery and #(pos - vector3(delivery.x, delivery.y, delivery.z)) <= 15.0 then
                sleep = 0
                DrawMarker(1, delivery.x, delivery.y, delivery.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.2, 2.2, 1.2, 0, 255, 140, 140, false, true, 2, nil, nil, false)
                if #(pos - vector3(delivery.x, delivery.y, delivery.z)) <= 3.0 then
                    drawHelp('Press ~INPUT_CONTEXT~ to deliver boost vehicle')
                    if IsControlJustPressed(0, 38) then
                        tryCompleteDelivery()
                        Wait(800)
                    end
                end
            end
        end
        Wait(sleep)
    end
end)
