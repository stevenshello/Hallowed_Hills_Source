local core = exports[Config.CoreExport]:GetCoreObject()

-- Don't cache qb-target state at load time; resource load order can start qb-target
-- after this resource. We'll dynamically enable target zones when it becomes available.
local function isUsingTarget()
    return Config.UseQBTarget and GetResourceState('qb-target') == 'started'
end

local usingTarget = false

local currentOffer, currentFlight = nil, nil
local staticBlips = {}  -- terminal blips, never cleared during a flight
local dynamicBlips = {} -- contract/route blips, cleared when flights change/end
local offerDestBlip = nil
local rental = { netid = nil, deposit = 0, model = nil, spawnBlip = nil, inPlane = false }
local flightStartMs = nil
local targetPromptVisible = false

local function notify(msg, t)
    TriggerEvent('QBCore:Notify', msg, t or 'primary')
end

local function showTargetPrompt(text)
    if targetPromptVisible then return end
    exports['qb-core']:DrawText(text, 'left')
    targetPromptVisible = true
end

local function hideTargetPrompt()
    if not targetPromptVisible then return end
    exports['qb-core']:HideText()
    targetPromptVisible = false
end

local function dbg(fmt, ...)
    -- Enable via server.cfg: `setr hh_airline_debug 1`
    if GetConvarInt('hh_airline_debug', 0) ~= 1 then return end
    local ok, msg = pcall(string.format, fmt, ...)
    if not ok then
        msg = tostring(fmt)
    end
    print(('[HH_airline debug] %s'):format(msg))
end

-- qb-target (some forks won't display options unless `event` is present)
RegisterNetEvent('hd_airline:client:RequestContract', function(data)
    local originKey = type(data) == 'table' and (data.originKey or data.key or data.airport) or nil
    originKey = tostring(originKey or '')
    if originKey == '' then
        originKey = 'LSIA'
    end

    local typeWanted = type(data) == 'table' and (data.typeWanted or data.contractType) or nil
    typeWanted = tostring(typeWanted or '')
    dbg('RequestContract origin=%s typeWanted=%s raw=%s', originKey, (typeWanted == '' and '<any>' or typeWanted), json.encode(data or {}))
    if typeWanted == '' then
        TriggerServerEvent('hd_airline:server:RequestContract', originKey)
    else
        TriggerServerEvent('hd_airline:server:RequestContract', originKey, typeWanted)
    end
end)

local function mkBlipTo(list, vec, data, label)
    local b = AddBlipForCoord(vec.x, vec.y, vec.z)
    SetBlipSprite(b, data.sprite); SetBlipScale(b, data.scale or 0.8); SetBlipColour(b, data.color)
    SetBlipAsShortRange(b, true); BeginTextCommandSetBlipName('STRING'); AddTextComponentString(label); EndTextCommandSetBlipName(b)
    list[#list+1] = b
    return b
end

local function setRoute(blip, enabled)
    if not blip then return end
    if enabled then
        SetBlipRoute(blip, true)
        -- 27 is usually the "purple" GPS route color, but the route line color is client-dependent.
        -- If this native isn't available on a given build, it just won't do anything.
        pcall(function() SetBlipRouteColour(blip, 27) end)
    else
        SetBlipRoute(blip, false)
    end
end

local function setWaypoint(vec)
    if not vec then return end
    SetNewWaypoint(vec.x, vec.y)
end

local function clearDynamicBlips()
    for _,b in ipairs(dynamicBlips) do RemoveBlip(b) end
    dynamicBlips = {}
    offerDestBlip = nil
end

local function clearStaticBlips()
    for _,b in ipairs(staticBlips) do RemoveBlip(b) end
    staticBlips = {}
end

local function cleanupRentalPlane(netid)
    if not netid then return end
    if not NetworkDoesNetworkIdExist(netid) then return end
    local ent = NetworkGetEntityFromNetworkId(netid)
    if ent == 0 or not DoesEntityExist(ent) then return end

    CreateThread(function()
        local timeout = GetGameTimer() + 2500
        NetworkRequestControlOfEntity(ent)
        while not NetworkHasControlOfEntity(ent) and GetGameTimer() < timeout do
            Wait(0)
            NetworkRequestControlOfEntity(ent)
        end
        SetEntityAsMissionEntity(ent, true, true)
        -- Try both in case one is ignored depending on entity type.
        DeleteVehicle(ent)
        DeleteEntity(ent)
        dbg('RentalDespawn netid=%s success=%s', tostring(netid), tostring(not DoesEntityExist(ent)))
    end)
end

RegisterNetEvent('hd_airline:client:ResetAirline', function()
    -- Manual "unstuck" option
    currentOffer, currentFlight = nil, nil
    flightStartMs = nil
    clearDynamicBlips()
    if rental.spawnBlip then
        RemoveBlip(rental.spawnBlip)
        rental.spawnBlip = nil
    end
    cleanupRentalPlane(rental.netid)
    rental = { netid=nil, deposit=0, model=nil, spawnBlip=nil, inPlane=false }
    notify('Airline job state reset.', 'primary')
end)

local function getRankFromXp(xp)
    local r = Config.Ranks[1]
    for _, rr in ipairs(Config.Ranks) do
        if xp >= rr.xp then r = rr else break end
    end
    return r
end

-- Draw simple 3D text
local function DrawText3D(x,y,z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextFont(4); SetTextProportional(0); SetTextScale(0.35, 0.35)
    SetTextColour(255,255,255,215); SetTextCentre(true)
    BeginTextCommandDisplayText('STRING'); AddTextComponentSubstringPlayerName(text); EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

-- Terminal interactors
local terminals = {}
local terminalsInitialized = false
local blipsInitialized = false
local terminalTargetZonesInitialized = false
local acceptTargetZonesInitialized = false
local function setupTerminals()
    usingTarget = isUsingTarget()
    for key, ap in pairs(Config.Airports) do
        if not terminalsInitialized then
            terminals[#terminals+1] = { key = key, pos = ap.terminal }
        end

        if usingTarget and (not terminalTargetZonesInitialized) and GetResourceState('qb-target') == 'started' and exports['qb-target'] then
            dbg('Adding terminal target zone key=%s label=%s', key, ap.label or '<nil>')
            exports['qb-target']:AddCircleZone('hd_airline_term_'..key, ap.terminal, 1.5, {name='hd_airline_term_'..key, useZ=true}, {
                options = {
                    {
                        icon='fa-solid fa-file-circle-check',
                        label='Accept Active Contract',
                        type = 'client',
                        event = 'hd_airline:client:AcceptActiveContract',
                        originKey = key,
                        canInteract=function()
                            return currentOffer and currentOffer.origin == key
                        end
                    },
                    {
                        icon='fa-solid fa-plane-circle-check',
                        label='Rent Plane (Your Tier)',
                        type = 'client',
                        event = 'hd_airline:client:RentTierPlane',
                        originKey = key,
                        canInteract=function()
                            return currentOffer and currentOffer.origin == key
                        end
                    },
                    {
                        icon='fa-solid fa-rotate-left',
                        label='Reset Airline (Unstuck)',
                        type='client',
                        event='hd_airline:client:ResetAirline',
                        canInteract=function()
                            return currentOffer ~= nil or currentFlight ~= nil
                        end
                    },
                    {
                        icon = 'fa-solid fa-plane',
                        label = ('Airline Desk - %s'):format(ap.label),
                        type = 'client',
                        event = 'hd_airline:client:RequestContract',
                        originKey = key
                    },
                    {
                        icon = 'fa-solid fa-suitcase-rolling',
                        label = 'Request Cargo Contract',
                        type = 'client',
                        event = 'hd_airline:client:RequestContract',
                        originKey = key,
                        typeWanted = 'cargo'
                    },
                    {
                        icon = 'fa-solid fa-users',
                        label = 'Request Passenger Contract',
                        type = 'client',
                        event = 'hd_airline:client:RequestContract',
                        originKey = key,
                        typeWanted = 'passenger'
                    },
                },
                distance = 3.0
            })
        end
        -- Blip
        if not blipsInitialized then
            mkBlipTo(staticBlips, ap.terminal, Config.Blips.terminal, ap.label..' Terminal')
        end
    end

    if not terminalsInitialized and #terminals > 0 then
        terminalsInitialized = true
    end
    if not blipsInitialized then
        blipsInitialized = true
    end
    if usingTarget and GetResourceState('qb-target') == 'started' and exports['qb-target'] then
        terminalTargetZonesInitialized = true
    end
end

-- Offer arrived
RegisterNetEvent('hd_airline:client:ReceiveContract', function(offer, rank)
    currentOffer = offer
    dbg('ReceiveContract origin=%s dest=%s tier=%s type=%s pay=%s', tostring(offer and offer.origin), tostring(offer and offer.destination), tostring(offer and offer.tier), tostring(offer and offer.type), tostring(offer and offer.pay))
    notify(('New %s contract: %s -> %s | %s pax / %s kg | $%s | Time %sm | Tier %d (%s)'):format(
        offer.type, offer.origin, offer.destination, offer.pax, offer.kg, offer.pay, math.floor(offer.timeLimit/60), offer.tier, rank.name), 'success')
    -- Create destination blip (land zone) for preview
    local destPos = Config.Airports[offer.destination].landZone
    offerDestBlip = mkBlipTo(dynamicBlips, destPos, Config.Blips.contract, ('Contract: Land at %s'):format(Config.Airports[offer.destination].label))
    notify('Go to a spawn bay and rent a suitable plane (or bring your own). Return to the terminal to accept.', 'primary')
end)

-- Accept and begin flight
local function beginFlight()
    if not currentOffer then notify('No active contract.', 'error') return end
    TriggerServerEvent('hd_airline:server:StartFlight', currentOffer)
end

RegisterNetEvent('hd_airline:client:BeginFlight', function(offer)
    currentFlight = offer
    flightStartMs = GetGameTimer()
    dbg('BeginFlight origin=%s dest=%s tier=%s', tostring(offer and offer.origin), tostring(offer and offer.destination), tostring(offer and offer.tier))
    clearDynamicBlips()
    -- Mark takeoff and landing zones
    local dep = Config.Airports[offer.origin].spawn[1]
    local arr = Config.Airports[offer.destination].landZone
    mkBlipTo(dynamicBlips, vector3(dep.x, dep.y, dep.z), Config.Blips.contract, 'Departure')
    local landBlip = mkBlipTo(dynamicBlips, arr, Config.Blips.land, 'Landing Zone')
    setRoute(landBlip, true)
    setWaypoint(arr)
    notify(('Flight started: %s -> %s | Limit: %sm'):format(offer.origin, offer.destination, math.floor(offer.timeLimit/60)), 'primary')
end)

RegisterNetEvent('hd_airline:client:AcceptActiveContract', function(_data)
    beginFlight()
end)

-- Rental flow
local function tryRentPlane(tier)
    local t = Config.Tiers[tier]
    if not t then notify('No tier data.', 'error') return end
    local model = t.planes[math.random(1, #t.planes)]
    local deposit = t.rent.deposit
    core.Functions.TriggerCallback('hd_airline:server:TakeDeposit', function(ok, err)
        if not ok then notify(err or 'Deposit failed', 'error') return end
        local spawnOpt = Config.Airports[currentOffer and currentOffer.origin or 'LSIA'].spawn
        local bay = spawnOpt[math.random(1,#spawnOpt)]
        RequestModel(joaat(model)); while not HasModelLoaded(joaat(model)) do Wait(0) end
        local plane = CreateVehicle(joaat(model), bay.x, bay.y, bay.z, bay.w, true, true)
        if not plane or plane == 0 then
            notify('Failed to spawn aircraft.', 'error')
            dbg('RentalSpawnFailed model=%s bay=%.2f,%.2f,%.2f', tostring(model), bay.x, bay.y, bay.z)
            return
        end

        -- Ensure the renter can immediately drive/fly without key restrictions.
        -- Supports qb-vehiclekeys; other key scripts will at least get an unlocked vehicle.
        local function giveKeysAndUnlock(veh)
            if not veh or veh == 0 or not DoesEntityExist(veh) then return end

            -- unlock for everyone (engine/key systems may still block, but this avoids door locks)
            SetVehicleDoorsLocked(veh, 1) -- unlocked
            SetVehicleDoorsLockedForAllPlayers(veh, false)
            SetVehicleDoorsLockedForPlayer(veh, PlayerId(), false)

            -- Make it "owned" client-side.
            SetVehicleHasBeenOwnedByPlayer(veh, true)
            SetEntityAsMissionEntity(veh, true, true)

            -- Use a unique-ish plate and give keys for it.
            local plate = GetVehicleNumberPlateText(veh)
            if not plate or plate == '' then
                plate = ('HHA%05d'):format(math.random(0, 99999))
                SetVehicleNumberPlateText(veh, plate)
            else
                -- Trim spaces (some scripts store plates trimmed)
                plate = plate:gsub('%s+$', '')
            end

            if GetResourceState('qb-vehiclekeys') == 'started' then
                TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
            end

            -- Fallback for older key scripts
            TriggerEvent('vehiclekeys:client:SetOwner', plate)

            dbg('KeysGiven model=%s plate=%s qb-vehiclekeys=%s', tostring(model), tostring(plate), GetResourceState('qb-vehiclekeys'))
        end
        giveKeysAndUnlock(plane)
        local netid = NetworkGetNetworkIdFromEntity(plane)
        -- clear previous rental blip (if any)
        if rental.spawnBlip then
            RemoveBlip(rental.spawnBlip)
            rental.spawnBlip = nil
        end
        rental.netid = netid
        rental.deposit = deposit
        rental.model = model
        rental.inPlane = false
        SetVehicleEngineOn(plane, true, true, false)
        SetVehicleLivery(plane, 0)
        TriggerServerEvent('hd_airline:server:RegisterRental', netid, model, deposit)
        -- Spawn guidance: blip + GPS route to the aircraft
        rental.spawnBlip = AddBlipForEntity(plane)
        if rental.spawnBlip then
            SetBlipSprite(rental.spawnBlip, 90) -- airplane icon
            SetBlipScale(rental.spawnBlip, 0.9)
            SetBlipColour(rental.spawnBlip, 3)
            BeginTextCommandSetBlipName('STRING'); AddTextComponentString('Rental Aircraft'); EndTextCommandSetBlipName(rental.spawnBlip)
            setRoute(rental.spawnBlip, true)
        end
        setWaypoint(vector3(bay.x, bay.y, bay.z))
        notify(('Rented %s | Deposit $%d | Aircraft spawned on the tarmac (GPS set).'):format(model, deposit), 'success')
        dbg('RentalSpawned model=%s netid=%s bay=%.2f,%.2f,%.2f', tostring(model), tostring(netid), bay.x, bay.y, bay.z)
    end, model, deposit)
end

-- When you get into the rented plane, set GPS to the drop-off (landing zone for the current offer).
CreateThread(function()
    while true do
        Wait(750)
        if not currentOffer then
            -- If there's no offer, don't touch GPS.
            goto continue
        end

        if not rental.netid or not NetworkDoesNetworkIdExist(rental.netid) then
            goto continue
        end

        local ent = NetworkGetEntityFromNetworkId(rental.netid)
        if ent == 0 or not DoesEntityExist(ent) then
            goto continue
        end

        local ped = PlayerPedId()
        local veh = GetVehiclePedIsIn(ped, false)
        if veh ~= ent then
            goto continue
        end

        if rental.inPlane then
            goto continue
        end
        rental.inPlane = true

        -- Remove spawn guidance once inside the plane.
        if rental.spawnBlip then
            setRoute(rental.spawnBlip, false)
            RemoveBlip(rental.spawnBlip)
            rental.spawnBlip = nil
        end

        -- Set route to the destination landing zone preview (before accepting) or to the current flight landing zone.
        local destKey = currentOffer.destination
        local dest = destKey and Config.Airports[destKey] and Config.Airports[destKey].landZone or nil
        if dest then
            if offerDestBlip then
                setRoute(offerDestBlip, true)
            end
            setWaypoint(dest)
            notify(('GPS set to drop-off: %s'):format(Config.Airports[destKey].label), 'primary')
            dbg('InPlaneGPS dest=%s', tostring(destKey))
        end

        ::continue::
    end
end)

-- Some servers have seatbelt/keys scripts that disable the exit control, which can trap you in aircraft.
-- Provide a safe fallback: if the player tries to exit the rented plane while stopped, force a leave task.
CreateThread(function()
    while true do
        Wait(0)

        if not rental.netid or not NetworkDoesNetworkIdExist(rental.netid) then
            goto continue
        end

        local veh = NetworkGetEntityFromNetworkId(rental.netid)
        if veh == 0 or not DoesEntityExist(veh) then
            goto continue
        end

        local ped = PlayerPedId()
        if GetVehiclePedIsIn(ped, false) ~= veh then
            goto continue
        end

        -- 75 = INPUT_VEH_EXIT. Use DisabledControl so it still triggers when another script disables it.
        if IsDisabledControlJustReleased(0, 75) then
            local speed = GetEntitySpeed(veh)
            if speed > 5.0 or IsEntityInAir(veh) then
                notify('Stop the aircraft before exiting.', 'error')
                goto continue
            end

            dbg('ExitOverride attempting TaskLeaveVehicle (speed=%.2f)', speed)
            TaskLeaveVehicle(ped, veh, 16)
            Wait(250)
            if GetVehiclePedIsIn(ped, false) == veh then
                ClearPedTasks(ped)
                TaskLeaveVehicle(ped, veh, 16)
            end
        end

        ::continue::
    end
end)

RegisterNetEvent('hd_airline:client:RentTierPlane', function(_data)
    if not currentOffer then
        notify('Request a contract first.', 'error')
        return
    end
    tryRentPlane(currentOffer.tier)
end)

-- Completion check loop
CreateThread(function()
    while true do
        Wait(250)
        if currentFlight then
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            local arr = Config.Airports[currentFlight.destination].landZone
            local entity = (veh ~= 0) and veh or ped
            local pos = GetEntityCoords(entity)

            -- Show basic HUD hint only when nearly stopped
            if veh ~= 0 and IsThisModelAPlane(GetEntityModel(veh)) and GetEntitySpeed(veh) < 5.0 then
                BeginTextCommandPrint('STRING'); AddTextComponentSubstringPlayerName('Land in the zone and come to a stop to offload.') EndTextCommandPrint(0, true)
            end

            -- Land zone detection
            if veh ~= 0 and #(pos - arr) < 35.0 and GetEntitySpeed(veh) < 15.0 then
                -- assess damage using body health (0..1000)
                local body = GetVehicleBodyHealth(veh)
                if body < 0 then body = 0 end
                if body > 1000 then body = 1000 end
                local dmgPct = math.floor((1000 - body) / 10) -- 0..100

                local elapsed = 0
                if flightStartMs then
                    elapsed = math.floor((GetGameTimer() - flightStartMs) / 1000)
                end
                local pay = currentFlight.pay
                TriggerServerEvent('hd_airline:server:FinishFlight', {
                    pay = pay,
                    elapsed = elapsed,
                    limit = currentFlight.timeLimit,
                    damage = dmgPct
                })
                currentOffer, currentFlight = nil, nil
                flightStartMs = nil
                clearDynamicBlips()

                -- auto return rental if near a spawn and plane is ours
                local returnNetid = rental.netid
                if returnNetid and NetworkDoesNetworkIdExist(returnNetid) then
                    core.Functions.TriggerCallback('hd_airline:server:ReturnDeposit', function(ok, err)
                        if ok then notify('Rental returned. Deposit refunded.', 'success')
                        else if err then notify(err, 'error') end end
                    end, returnNetid)
                    cleanupRentalPlane(returnNetid)
                    rental = { netid=nil, deposit=0, model=nil, spawnBlip=nil, inPlane=false }
                end
            end

            -- timeout
            if flightStartMs and (GetGameTimer() - flightStartMs) > ((currentFlight.timeLimit + 5) * 1000) then
                notify('Flight expired. Contract cancelled.', 'error')
                currentOffer, currentFlight = nil, nil
                flightStartMs = nil
                clearDynamicBlips()
            end
        end
    end
end)

-- Flight result toast
RegisterNetEvent('hd_airline:client:FlightResult', function(data)
    notify(('Pay: $%d | XP +%d (Total %d) | Rank: %s'):format(data.pay, data.xp, data.totalXp, data.rank), 'success')
end)

-- Non-target fallback draws
CreateThread(function()
    setupTerminals() -- also sets usingTarget
    while true do
        usingTarget = isUsingTarget()
        if usingTarget then
            Wait(250)
        else
            Wait(0)
        end
        local playerPos = GetEntityCoords(PlayerPedId())

        if usingTarget then
            local showPrompt = false
            for _, t in ipairs(terminals) do
                if #(playerPos - t.pos) < 2.5 then
                    showPrompt = true
                    break
                end
            end

            if showPrompt then
                showTargetPrompt('[Hold Alt] - Airline Missions')
            else
                hideTargetPrompt()
            end
        else
            hideTargetPrompt()
        end

        -- draw terminals & E prompt
        for _, t in ipairs(terminals) do
            local p = t.pos
            if not usingTarget and #(playerPos - p) < 2.0 then
                DrawText3D(p.x, p.y, p.z + 0.2, '[E] Airline Desk')
                if IsControlJustReleased(0, Config.InteractKey) then
                    -- small menu by chat suggest
                    notify('Contract requested...', 'primary')
                    TriggerServerEvent('hd_airline:server:RequestContract', t.key)
                end
            elseif not usingTarget and Config.DrawMarkers then
                DrawMarker(1, p.x, p.y, p.z-0.95, 0,0,0, 0,0,0, 1.0,1.0,0.5, Config.MarkerColor.r,Config.MarkerColor.g,Config.MarkerColor.b,Config.MarkerColor.a, false,false,2, nil,nil,false)
            end
        end

        -- simple accept flow if offer waiting
        if currentOffer then
            local term = Config.Airports[currentOffer.origin].terminal
            if not usingTarget and #(playerPos - term) < 2.0 then
                DrawText3D(term.x, term.y, term.z + 0.4, '[E] Accept Contract | [G] Rent Plane (tier '..currentOffer.tier..')')
                if IsControlJustReleased(0, 47) then -- G
                    tryRentPlane(currentOffer.tier)
                end
                if IsControlJustReleased(0, Config.InteractKey) then
                    beginFlight()
                end
            end
        end
    end
end)

-- Accept/Rent options are included on the terminal qb-target zone.
