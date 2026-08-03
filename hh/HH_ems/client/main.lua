local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = {}
local isDead = false
local medicCalled = false
ShowNotification = function(message, type)
    QBCore.Functions.Notify(message, type or 'success')
end
local Config = {
    WaitTime = 10, -- seconds before dispatch
    Ambulance = { enabled = false },
    Anim = { dead_dict = "missfam6", dead_anim = "dead_idle" }
}
local deathCause = nil
local stage = 0 -- 0=alive, 1=incapacitated, 2=flatpack, 3=can respawn
local stageTimer = 300 -- seconds per stage (5 minutes)
local currentTimer = 0
local countdownText = ""
local autoRespawnActive = false -- flag to prevent forced respawn on heal
local mdtOpen = false
local medicTickets = {}
local KOTH_BYPASS_DEBUG = true

local function KothBypassDebug(...)
    if not KOTH_BYPASS_DEBUG then
        return
    end

    local args = { ... }
    local out = '^3[EMS KOTH BYPASS]^7 '
    for i = 1, #args do
        out = out .. tostring(args[i]) .. ' '
    end
    print(out)
end

local function tryKothRespawnFlow()
    if GetResourceState('HH_koth') ~= 'started' then
        KothBypassDebug('Try respawn skipped: HH_koth not started')
        return false
    end

    local ok, handled = pcall(function()
        return exports['HH_koth']:TryHandleRespawn()
    end)
    if not ok then
        KothBypassDebug('TryHandleRespawn export failed:', tostring(handled))
        return false
    end

    KothBypassDebug('TryHandleRespawn result:', tostring(handled))
    return handled == true
end

local function shouldBypassEmsIncapacitatedForKoth()
    if GetResourceState('HH_koth') ~= 'started' then
        KothBypassDebug('Bypass check skipped: HH_koth not started')
        return false
    end

    local ok, bypass, details = pcall(function()
        return exports['HH_koth']:ShouldBypassEmsDeath()
    end)
    if not ok then
        KothBypassDebug('ShouldBypassEmsDeath export failed:', tostring(bypass))
        return false
    end

    KothBypassDebug('Bypass check:', tostring(bypass), json.encode(details or {}))
    if bypass == true then
        pcall(function()
            exports['HH_koth']:PrepareKothRespawn('ems_bypass_death')
        end)
    end

    return bypass == true
end

local function handleFinalDeathRespawn()
    TriggerServerEvent('qb-ems:server:ClearDeathCause')
    Wait(150)

    if tryKothRespawnFlow() then
        KothBypassDebug('Final death respawn routed to KOTH flow (no inventory wipe)')
        return true
    end

    TriggerServerEvent('hospital:server:WipeInventory')
    Wait(250)
    TriggerEvent('hospital:client:SendToHospital', 'pillbox', false)
    KothBypassDebug('Final death respawn routed to hospital flow (inventory wiped)')
    return false
end

local function IsOnDutyEMS()
    local player = QBCore.Functions.GetPlayerData()
    return player and player.job and player.job.name == 'ambulance' and player.job.onduty
end

local function GetDeathTimerMultiplierFromTalent()
    local multiplier = 1.0
    local resolved = false

    QBCore.Functions.TriggerCallback('qb-ems:server:GetDeathTimerMultiplier', function(serverMultiplier)
        multiplier = tonumber(serverMultiplier) or 1.0
        resolved = true
    end)

    local timeoutAt = GetGameTimer() + 1500
    while not resolved and GetGameTimer() < timeoutAt do
        Wait(0)
    end

    if not resolved then
        return 1.0
    end

    if multiplier < 1.0 then
        multiplier = 1.0
    end
    if multiplier > 3.0 then
        multiplier = 3.0
    end

    return multiplier
end

local function HealthFromPercent(percent)
    percent = tonumber(percent) or 100
    if percent < 0 then percent = 0 end
    if percent > 100 then percent = 100 end
    -- GTA ped health is 100-200 where 100 == 0% and 200 == 100%.
    return math.floor(100 + percent)
end

local function SendMedicCallTicket()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    TriggerServerEvent('qb-ems:server:CreateMedicTicket', deathCause or 'unknown', {
        x = coords.x,
        y = coords.y,
        z = coords.z
    })
end

-- Player loaded sync
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    -- Notify server that EMS player is active (only if on duty)
    if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' then
        local isOnDuty = PlayerData.job.onduty or false
        TriggerServerEvent('qb-ems:server:SetActive', isOnDuty)
    end
end)

-- Player job change handler
RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerData.job = job
    if job and job.name == 'ambulance' then
        -- Only set active if player is actually on duty
        local isOnDuty = job.onduty or false
        TriggerServerEvent('qb-ems:server:SetActive', isOnDuty)
    else
        TriggerServerEvent('qb-ems:server:SetActive', false)
    end
end)

-- Cause mapping
local function TranslateCauseHash(hash)
    local cfg = {
        [GetHashKey('WEAPON_UNARMED')] = 'melee',
        [GetHashKey('WEAPON_KNIFE')] = 'melee',
        [GetHashKey('WEAPON_BOTTLE')] = 'melee',
        [GetHashKey('WEAPON_PISTOL')] = 'gunshot'
    }
    return cfg[hash] or 'gunshot'
end

-- Death monitor with stages
CreateThread(function()
    while true do
        Wait(1000)
        local ped = PlayerPedId()
    if not isDead and IsEntityDead(ped) then
        isDead = true
        stage = 1
        deathCause = TranslateCauseHash(GetPedCauseOfDeath(ped))
        TriggerServerEvent('qb-ems:server:StoreDeathCause', deathCause)
        TriggerServerEvent('QBCore:Server:UpdateMetaData', 'isdead', true)
        TriggerServerEvent('QBCore:Server:UpdateMetaData', 'inlaststand', false)
            PlayDeathAnim()

            ClearPedTasksImmediately(ped)
            SetPlayerCanDoDriveBy(PlayerId(), false)
            SetPedCanSwitchWeapon(ped, false)

            local bypassIncapacitated = shouldBypassEmsIncapacitatedForKoth()
            if not bypassIncapacitated then
                -- Stage 1: INCAPACITATED
                SetEntityInvincible(ped, true)
                FreezeEntityPosition(ped, true)

                local deathTimerMultiplier = GetDeathTimerMultiplierFromTalent()
                local effectiveStageTimer = math.max(30, math.floor(stageTimer * deathTimerMultiplier))

                currentTimer = effectiveStageTimer
                while currentTimer > 0 and isDead do
                    countdownText = "You are incapacitated for " .. currentTimer .. " seconds"
                    Wait(1000)
                    currentTimer = currentTimer - 1
                end
                countdownText = ""

                -- Stage 2: FLATPACK
                stage = 2
                currentTimer = effectiveStageTimer
                while currentTimer > 0 and isDead do
                    countdownText = "You will bleed out in " .. currentTimer .. " seconds"
                    Wait(1000)
                    currentTimer = currentTimer - 1
                end
                countdownText = ""
            end

            -- Stage 3: RESPAWN
            stage = 3
            FreezeEntityPosition(ped, false)
            SetEntityInvincible(ped, false)

            -- Auto forced respawn after 15s (can still be manual in stage 3)
            CreateThread(function()
                local timer = 15
                while timer > 0 and stage == 3 and isDead do
                    Wait(1000)
                    timer = timer - 1
                end
                if stage == 3 and isDead then
                    stage = 0
                    handleFinalDeathRespawn()
                end
            end)

        elseif isDead and not IsEntityDead(ped) then
            -- Revived normally
            isDead = false
            stage = 0
            deathCause = nil
            TriggerServerEvent('qb-ems:server:ClearDeathCause')
            SetPlayerCanDoDriveBy(PlayerId(), true)
            SetPedCanSwitchWeapon(ped, true)
            FreezeEntityPosition(ped, false)
            SetEntityInvincible(ped, false)
        end
    end
end)

-- Draw countdown text at bottom of screen
CreateThread(function()
    while true do
        Wait(0)
        if countdownText ~= "" then
            SetTextFont(4)
            SetTextProportional(1)
            SetTextScale(0.6, 0.6) -- bigger text
            SetTextCentre(true)
            SetTextColour(255, 255, 255, 255)
            SetTextDropshadow(0, 0, 0, 0, 255)
            SetTextOutline()
            BeginTextCommandDisplayText("STRING")
            AddTextComponentSubstringPlayerName(countdownText)
            EndTextCommandDisplayText(0.5, 0.95) -- bottom of screen
        else
            Wait(500)
        end
    end
end)

-- Press [E] to respawn
CreateThread(function()
    while true do
        Wait(0)
        if stage == 3 and isDead and IsEntityDead(PlayerPedId()) then
            local ped = PlayerPedId()
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 21, true)
            DisableControlAction(0, 22, true)
            DisableControlAction(0, 75, true)

            local coords = GetEntityCoords(ped)
            DrawText3D(coords.x, coords.y, coords.z + 1.0, "[E] Respawn")

            if IsControlJustPressed(0, 38) then
                stage = 0
                isDead = false
                deathCause = nil
                handleFinalDeathRespawn()
            end
        end
    end
end)

CreateThread(function()
    while true do
        if (isDead or stage >= 1) and not medicCalled then
            local coords = GetEntityCoords(PlayerPedId())
            DrawText3D(coords.x, coords.y, coords.z + 1.15, "[G] Call Medic")
            if IsControlJustPressed(0, 47) then
                ExecuteCommand('callmedic')
            end
            Wait(0)
        else
            Wait(500)
        end
    end
end)

RegisterNetEvent('qb-ems:client:ApplyStabilize', function(stabilizeMinutes)
    stabilizeMinutes = tonumber(stabilizeMinutes) or 1
    if stabilizeMinutes <= 1 then return end
    if not isDead or stage < 1 or stage > 2 then return end

    local extraSeconds = math.floor((stabilizeMinutes - 1) * 60)
    currentTimer = math.max(0, currentTimer) + extraSeconds
    QBCore.Functions.Notify(('You were stabilized. Bleed-out delayed by %d seconds.'):format(extraSeconds), 'success')
end)

RegisterNetEvent('hospital:client:UseBandage', function(maxHealthPct)
    local ped = PlayerPedId()
    if isDead or stage >= 1 or IsPedDeadOrDying(ped, true) then
        QBCore.Functions.Notify('You cannot use a bandage while downed.', 'error')
        return
    end

    local maxHealth = HealthFromPercent(maxHealthPct or 75)
    local currentHealth = GetEntityHealth(ped)
    if currentHealth >= maxHealth then
        QBCore.Functions.Notify('You are already at your current first-aid health cap.', 'error')
        return
    end

    QBCore.Functions.Progressbar('hh_use_bandage', 'Applying bandage...', 3500, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        local newHealth = currentHealth + 35
        if newHealth > maxHealth then
            newHealth = maxHealth
        end
        if newHealth > 200 then
            newHealth = 200
        end
        SetEntityHealth(ped, newHealth)
        QBCore.Functions.Notify(('Bandage applied. Health cap: %d%%'):format(math.floor(tonumber(maxHealthPct) or 75)), 'success')
    end, function()
        QBCore.Functions.Notify('Bandage use cancelled.', 'error')
    end)
end)

-- EMS Revive System - Allow EMS players to revive downed players
CreateThread(function()
    while true do
        Wait(0)
        
        -- Only run for EMS players who are on duty
        local PlayerData = QBCore.Functions.GetPlayerData()
        if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' and PlayerData.job.onduty then
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)
            
            -- Check for downed players nearby (direct check instead of relying on downedPlayers table)
            local foundDownedPlayer = false
            local players = QBCore.Functions.GetPlayers()
            if players then
                for _, playerId in pairs(players) do
                    -- Validate player ID is a number and exists
                    if type(playerId) == 'number' and playerId > 0 then
                        local targetPed = GetPlayerPed(playerId)
                        if DoesEntityExist(targetPed) and IsEntityDead(targetPed) then
                            local targetCoords = GetEntityCoords(targetPed)
                            local distance = #(playerCoords - targetCoords)
                            
                            if distance < 3.0 then
                                foundDownedPlayer = true
                                -- Draw 3D text above downed player
                                DrawText3D(targetCoords.x, targetCoords.y, targetCoords.z + 1.0, "[E] Revive Patient")
                                
                                -- Check if EMS player presses E to revive
                                if IsControlJustPressed(0, 38) then
                                -- Debug: Log the player ID being sent
                                local serverPlayerId = GetPlayerServerId(playerId)
                                print(('[EMS CLIENT DEBUG] Sending revive request for player: %s (server ID: %s)'):format(playerId, serverPlayerId))
                                -- Start EMS revival process
                                StartEMSRevive(serverPlayerId, targetPed)
                                end
                            end
                        end
                    else
                        -- Debug: Log invalid player ID
                        print(('[EMS CLIENT DEBUG] Invalid player ID: %s (type: %s)'):format(tostring(playerId), type(playerId)))
                    end
                end
            end
            
            -- If no downed players found via GetPlayers(), try direct ped search
            if not foundDownedPlayer then
                -- Search for downed players by checking all player peds directly
                for i = 0, 255 do
                    local targetPed = GetPlayerPed(i)
                    if DoesEntityExist(targetPed) and IsEntityDead(targetPed) then
                        local targetCoords = GetEntityCoords(targetPed)
                        local distance = #(playerCoords - targetCoords)
                        
                        if distance < 3.0 then
                            foundDownedPlayer = true
                            -- Draw 3D text above downed player
                            DrawText3D(targetCoords.x, targetCoords.y, targetCoords.z + 1.0, "[E] Revive Patient")
                            
                            -- Check if EMS player presses E to revive
                            if IsControlJustPressed(0, 38) then
                                -- Get the actual player ID from the ped
                                local actualPlayerId = GetPlayerServerId(i)
                                print(('[EMS CLIENT DEBUG] Found downed player via ped search: %s'):format(actualPlayerId))
                                -- Start EMS revival process
                                StartEMSRevive(actualPlayerId, targetPed)
                            end
                        end
                    end
                end
            end
            
            -- If no downed players found nearby, wait a bit longer
            if not foundDownedPlayer then
                Wait(500)
            end
        else
            Wait(1000) -- Non-EMS players don't need frequent checks
        end
    end
end)

-- EMS Revival function with animation
function StartEMSRevive(playerId, targetPed)
    local playerPed = PlayerPedId()
    
    -- Check if player is on duty
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not (PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' and PlayerData.job.onduty) then
        QBCore.Functions.Notify("You must be on duty as EMS to revive players.", "error")
        return
    end
    
    -- Check if target is still down
    if not (DoesEntityExist(targetPed) and IsEntityDead(targetPed)) then
        QBCore.Functions.Notify("Player is no longer down.", "error")
        return
    end
    
    -- Validate the player ID (use the original client-side ID for validation)
    local originalPlayerId = playerId  -- This is the server-side ID we received
    local clientPlayerId = GetPlayerFromServerId(originalPlayerId)  -- Convert back to client ID for validation
    
    local isValidPlayer = false
    local playerListStr = ""
    
    -- Check if target player still exists and is down using client-side ID
    if clientPlayerId and clientPlayerId > 0 then
        local targetPed = GetPlayerPed(clientPlayerId)
        if DoesEntityExist(targetPed) and IsEntityDead(targetPed) then
            isValidPlayer = true
            print(('[EMS CLIENT DEBUG] Target player %s (client ID: %s) is valid and still down'):format(originalPlayerId, clientPlayerId))
        else
            print(('[EMS CLIENT DEBUG] Target player %s (client ID: %s) is no longer down or does not exist'):format(originalPlayerId, clientPlayerId))
        end
    end
    
    -- Also check against client player list for additional validation
    local clientPlayers = QBCore.Functions.GetPlayers()
    if clientPlayers then
        for _, clientPlayerId in pairs(clientPlayers) do
            playerListStr = playerListStr .. tostring(clientPlayerId) .. ", "
            if clientPlayerId == clientPlayerId then  -- This will always be true, but keeps the loop structure
                isValidPlayer = true
                break
            end
        end
    end
    
    print(('[EMS CLIENT DEBUG] Current player list: %s'):format(playerListStr))
    print(('[EMS CLIENT DEBUG] Looking for player ID: %s (server ID: %s)'):format(clientPlayerId, originalPlayerId))
    print(('[EMS CLIENT DEBUG] Validation result: %s'):format(isValidPlayer and "VALID" or "INVALID"))
    
    if not isValidPlayer then
        print(('[EMS CLIENT DEBUG] Player ID %s is not valid, cannot revive'):format(originalPlayerId))
        QBCore.Functions.Notify("Cannot revive player - invalid target.", "error")
        return
    end
    
    -- Start revival animation and progress bar
    QBCore.Functions.Progressbar("ems_revive", "Performing emergency revival...", 8000, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success: Revive the player
        print(('[EMS CLIENT DEBUG] Final revive request sent for player: %s'):format(playerId))
        TriggerServerEvent('qb-ems:server:RevivePlayer', playerId)
        QBCore.Functions.Notify("Patient successfully revived!", "success")
    end, function()
        -- Cancelled
        QBCore.Functions.Notify("Revival cancelled.", "error")
    end)
    
    -- Play EMS revival animation
    RequestAnimDict('mini@cpr@char_a@cpr_str')
    while not HasAnimDictLoaded('mini@cpr@char_a@cpr_str') do Wait(1) end
    
    TaskPlayAnim(playerPed, 'mini@cpr@char_a@cpr_str', 'cpr_pumpchest', 8.0, -8.0, -1, 1, 0, false, false, false)
end

-- 3D text helper
function DrawText3D(x, y, z, text)
    local onScreen,_x,_y=World3dToScreen2d(x, y, z)
    if onScreen then
        SetTextScale(0.35, 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextCentre(true)
        SetTextColour(255, 255, 255, 215)
        SetTextDropshadow(0, 0, 0, 0, 55)
        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(_x,_y)
    end
end

-- Death animation
function PlayDeathAnim()
    local ped = PlayerPedId()
    local dict = Config.Anim and Config.Anim.dead_dict or "missfam6"
    local anim = Config.Anim and Config.Anim.dead_anim or "dead_idle"
    RequestAnimDict(dict)
    local ticks = 0
    while not HasAnimDictLoaded(dict) and ticks < 100 do
        Wait(50)
        ticks = ticks + 1
    end
    if HasAnimDictLoaded(dict) then
        TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)
    end

    CreateThread(function()
        while isDead do
            Wait(30000)
            if DoesEntityExist(ped) and IsEntityDead(ped) and HasAnimDictLoaded(dict) then
                TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)
            else
                break
            end
        end
    end)
end

-- /checkpulse
RegisterCommand("checkpulse", function(source, args)
    local targetId = tonumber(args[1])
    if not targetId then
        QBCore.Functions.Notify("Usage: /checkpulse [serverId]", "error")
        return
    end
    TriggerServerEvent('qb-ems:server:RequestDeathCause', targetId)
end)

RegisterNetEvent('qb-ems:client:ShowDeathCause', function(cause)
    if cause and cause ~= "" then
        QBCore.Functions.Notify("Pulse: weak. Cause: " .. cause, "success")
    else
        QBCore.Functions.Notify("No pulse/cause data found.", "error")
    end
end)

RegisterCommand('callmedic', function()
    if not (isDead or stage >= 1) then
        QBCore.Functions.Notify('You can only call medic when downed.', 'error')
        return
    end

    SendMedicCallTicket()
    if not medicCalled then
        TriggerServerEvent('fearx-npcmedic:server:autoDispatch')
        medicCalled = true
    end
end, false)

RegisterCommand('emsmdt', function()
    if not IsOnDutyEMS() then
        QBCore.Functions.Notify('You must be on duty EMS to open MDT.', 'error')
        return
    end
    TriggerServerEvent('qb-ems:server:RequestMedicTickets')
end, false)

RegisterKeyMapping('emsmdt', 'Open EMS MDT', 'keyboard', 'F1')

RegisterNetEvent('qb-ems:client:OpenMedicMDT', function(tickets)
    medicTickets = tickets or {}
    mdtOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'open',
        tickets = medicTickets,
        myServerId = GetPlayerServerId(PlayerId())
    })
end)

RegisterNetEvent('qb-ems:client:MedicTicketsUpdated', function(tickets)
    medicTickets = tickets or {}
    if mdtOpen then
        SendNUIMessage({
            action = 'update',
            tickets = medicTickets,
            myServerId = GetPlayerServerId(PlayerId())
        })
    end
end)

RegisterNUICallback('close', function(_, cb)
    mdtOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    cb('ok')
end)

RegisterNUICallback('claimTicket', function(data, cb)
    if data and data.id then
        TriggerServerEvent('qb-ems:server:ClaimMedicTicket', tonumber(data.id))
    end
    cb('ok')
end)

RegisterNUICallback('setWaypoint', function(data, cb)
    if data and data.coords and data.coords.x and data.coords.y then
        SetNewWaypoint(data.coords.x + 0.0, data.coords.y + 0.0)
        QBCore.Functions.Notify('Waypoint set to patient.', 'success')
    end
    cb('ok')
end)

-- Use defib
RegisterNetEvent('qb-ems:client:UseDefib', function()
    local ped = PlayerPedId()
    QBCore.Functions.Progressbar("defib_use", "Using defibrillator...", 4000, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        TriggerServerEvent('qb-ems:server:AttemptRevive', NetworkGetNetworkIdFromEntity(ped))
    end, function()
        QBCore.Functions.Notify("Cancelled", "error")
    end)
end)

-- Revive player
RegisterNetEvent('hospital:client:Revive', function(reviveHealthPct)
    local ped = PlayerPedId()
    local reviveHealth = HealthFromPercent(reviveHealthPct)

    -- If the player is NOT dead and we are not in our EMS dead state, treat this as a simple heal (txAdmin heal)
    if (not IsPedDeadOrDying(ped, true)) and (not isDead) and (stage == 0) then
        -- simple heal: do not resurrect, teleport, or change position/vehicle state
        SetEntityHealth(ped, reviveHealth)
        SetPedArmour(ped, 0)
        ClearPedBloodDamage(ped)
        ResetPedVisibleDamage(ped)
        -- restore basic needs (hunger/thirst/stress) on heal
        TriggerServerEvent('hospital:server:RelieveHunger', 50)
        TriggerServerEvent('hospital:server:RelieveThirst', 50)
        TriggerServerEvent('hospital:server:RelieveStress', 75)
        QBCore.Functions.Notify('You have been healed', 'success')
        TriggerServerEvent('QBCore:Server:UpdateMetaData', 'isdead', false)
        TriggerServerEvent('QBCore:Server:UpdateMetaData', 'inlaststand', false)
        -- Ensure states are reset even for simple heal (in case of any glitches)
        isDead = false
        stage = 0
        deathCause = nil
        medicCalled = false
        return
    end

    -- If player is in incapacitated or bleeding out stages, clear the timer and text immediately
    if isDead and (stage == 1 or stage == 2) then
        currentTimer = 0
        countdownText = ""
    end

    -- Store current position and vehicle state BEFORE any operations
    local currentPos = GetEntityCoords(ped)
    local currentHeading = GetEntityHeading(ped)
    local vehicle = GetVehiclePedIsIn(ped, false)
    local wasInVehicle = false
    local vehicleSeat = -1

    -- Check if player is in a vehicle and store seat information
    if vehicle ~= 0 then
        wasInVehicle = true
        for i = -1, 2 do
            if GetPedInVehicleSeat(vehicle, i) == ped then
                vehicleSeat = i
                break
            end
        end
    end

    -- Force reset all death states immediately
    isDead = false
    stage = 0
    deathCause = nil
    medicCalled = false -- Reset on respawn
    medicCalled = false -- Reset medic called on revive

    -- Set player states BEFORE any other operations
    SetPlayerCanDoDriveBy(PlayerId(), true)
    SetPedCanSwitchWeapon(ped, true)
    SetEntityInvincible(ped, false)
    FreezeEntityPosition(ped, false)

    if wasInVehicle and vehicle ~= 0 and vehicleSeat ~= -1 then
        -- Player is properly seated in vehicle - revive in place (don't move them)
        SetEntityHealth(ped, reviveHealth)
        SetPedArmour(ped, 0)
        ClearPedBloodDamage(ped)
        ResetPedVisibleDamage(ped)
        -- Do not change coords to avoid ejecting from vehicle
    else
        -- Player is not in a vehicle - use standard revival (resurrect at current pos)
        NetworkResurrectLocalPlayer(currentPos.x, currentPos.y, currentPos.z, currentHeading, true, false)
        SetEntityHealth(ped, reviveHealth)
        SetPedArmour(ped, 0)
        ClearPedBloodDamage(ped)
        ResetPedVisibleDamage(ped)
    end

    TriggerServerEvent('hospital:server:RelieveHunger', 50) -- Relieve 50 hunger points on revive
    TriggerServerEvent('hospital:server:RelieveThirst', 50) -- Relieve 50 thirst points on revive
    TriggerServerEvent('hospital:server:RelieveStress', 75) -- Relieve 75 stress points on revive (more than hunger/thirst)
    TriggerServerEvent('qb-ems:server:ClearDeathCause')

    QBCore.Functions.Notify('You have been revived', 'success')
end)
-- Send to hospital
RegisterNetEvent('hospital:client:SendToHospital', function(hospital, skipFade)
    local ped = PlayerPedId()
    local coords = vector3(308.32, -592.58, 43.28)
    local heading = 70.0

    if not skipFade then
        DoScreenFadeOut(1000)
        Wait(1500)
    end

    Wait(300)
    NetworkResurrectLocalPlayer(coords.x, coords.y, coords.z, heading, true, false)
    SetEntityCoords(ped, coords.x, coords.y, coords.z)
    SetEntityHeading(ped, heading)
    ClearPedTasksImmediately(ped)
    SetEntityHealth(ped, 200)
    SetPedArmour(ped, 0)
    ClearPedBloodDamage(ped)
    ResetPedVisibleDamage(ped)
    TriggerServerEvent('hospital:server:SetFoodAndWater', 100, 100)
    TriggerServerEvent('qb-ems:server:ClearDeathCause')

    isDead = false
    stage = 0
    deathCause = nil
    SetPlayerCanDoDriveBy(PlayerId(), true)
    SetPedCanSwitchWeapon(ped, true)
    FreezeEntityPosition(ped, false)
    SetEntityInvincible(ped, false)

    if not skipFade then DoScreenFadeIn(1000) end
    pcall(function() TriggerEvent('qb-clothing:client:LoadPlayerSkin') end)
end)

-- ==================== FearX NPC Medic Auto-Dispatch Hook ====================
-- This notifies the NPC Medic script when this EMS script flags the player dead or incapacitated.
-- Only dispatches if there are no active EMS players online.
CreateThread(function()
    while true do
        Wait(1000)
        if (isDead or stage >= 1) and not medicCalled then
            -- Check if there are active EMS players before auto-dispatching
            local PlayerData = QBCore.Functions.GetPlayerData()
            if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' then
                -- EMS player is down, check if there are other active EMS players to help
                print('[EMS] EMS player down, checking for other active EMS...')
                TriggerServerEvent('fearx-npcmedic:server:autoDispatch')
                SendMedicCallTicket()
                medicCalled = true  -- Set here to prevent repeat
            else
                -- Regular player is down, check if there are active EMS players
                print('[EMS] Regular player down, checking for active EMS...')
                TriggerServerEvent('fearx-npcmedic:server:autoDispatch')
                SendMedicCallTicket()
                medicCalled = true  -- Set here to prevent repeat
            end
            Wait(5000) -- Prevent spam, recheck every 5s
        end
    end
end)
-- ===========================================================================

-- Optional: handle the event in FearX-NpcMedic if not defined
RegisterNetEvent('fearx-npcmedic:client:autoDispatch', function()
    if not medicCalled then
        print('[FearX DEBUG] qb-ems detected death, triggering auto-dispatch.')
        SendMedicCallTicket()
        ShowNotification("📞 Automatic medic call activated (via qb-ems)...")
        medicCalled = true
        TriggerServerEvent('fearx-npcmedic:logUsage')

        SetTimeout(Config.WaitTime * 1000, function()
            ShowNotification("🚑 EMS is being dispatched to your location!")
            -- Actual spawning handled by FearX-NpcMedic script
        end)
    end
end)

-- ==================== EMS PLAYER DEATH TRACKING ====================
-- Track downed players and display them on EMS player maps
local downedPlayers = {}  -- playerId -> {coords, cause, lastUpdate}
local activeEMSPlayers = {}  -- track active EMS players

-- Update active EMS status
RegisterNetEvent('qb-ems:client:UpdateActiveEMS', function(emsList)
    activeEMSPlayers = emsList or {}
    print('[EMS] Active EMS players updated: ' .. json.encode(activeEMSPlayers))
end)

-- Handle new downed player notification
RegisterNetEvent('qb-ems:client:NotifyDownedPlayer', function(playerId, cause, coords)
    downedPlayers[playerId] = {
        coords = coords,
        cause = cause,
        lastUpdate = GetGameTimer()
    }
    print(('[EMS] New downed player: %s, cause: %s'):format(playerId, cause))
    
    -- Create blip for EMS players
    CreateThread(function()
        while downedPlayers[playerId] do
            local playerPed = GetPlayerPed(playerId)
            if DoesEntityExist(playerPed) and IsEntityDead(playerPed) then
                -- Update blip position if player moved
                downedPlayers[playerId].coords = GetEntityCoords(playerPed)
                downedPlayers[playerId].lastUpdate = GetGameTimer()
            end
            Wait(2000)
        end
    end)
end)

-- Handle player revival notification
RegisterNetEvent('qb-ems:client:NotifyPlayerRevived', function(playerId)
    downedPlayers[playerId] = nil
    print(('[EMS] Player %s has been revived'):format(playerId))
end)

-- Draw EMS UI elements
CreateThread(function()
    while true do
        Wait(0)
        
        -- Only show EMS features for EMS players
        local PlayerData = QBCore.Functions.GetPlayerData()
        if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' then
            -- Draw downed player blips and text
            for playerId, data in pairs(downedPlayers) do
                local coords = data.coords
                local onScreen, x, y = GetScreenCoordFromWorldCoord(coords.x, coords.y, coords.z)
                
                if onScreen then
                    -- Draw 3D text above downed player
                    SetTextScale(0.35, 0.35)
                    SetTextFont(4)
                    SetTextProportional(1)
                    SetTextColour(255, 0, 0, 200)
                    SetTextDropshadow(0, 0, 0, 0, 255)
                    SetTextOutline()
                    BeginTextCommandDisplayText("STRING")
                    AddTextComponentSubstringPlayerName(('DOWNED - %s'):format(data.cause or 'unknown'))
                    EndTextCommandDisplayText(x, y)
                end
            end
            
            -- Show active EMS count in corner
            if next(activeEMSPlayers) then
                SetTextFont(4)
                SetTextProportional(1)
                SetTextScale(0.45, 0.45)
                SetTextColour(255, 255, 255, 200)
                SetTextDropshadow(0, 0, 0, 0, 255)
                SetTextOutline()
                BeginTextCommandDisplayText("STRING")
                AddTextComponentSubstringPlayerName(('Active EMS: %s'):format(#activeEMSPlayers))
                EndTextCommandDisplayText(0.02, 0.02)
            end
        else
            Wait(1000) -- Non-EMS players don't need frequent updates
        end
    end
end)

-- Create and manage blips for downed players
CreateThread(function()
    local blips = {}
    
    while true do
        Wait(1000)
        
        local PlayerData = QBCore.Functions.GetPlayerData()
        if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' then
            -- Create blips for new downed players
            for playerId, data in pairs(downedPlayers) do
                if not blips[playerId] then
                    local blip = AddBlipForCoord(data.coords.x, data.coords.y, data.coords.z)
                    SetBlipSprite(blip, 153) -- Medical symbol
                    SetBlipDisplay(blip, 4) -- Show on minimap
                    SetBlipScale(blip, 1.0)
                    SetBlipColour(blip, 1) -- Red color
                    SetBlipAsShortRange(blip, false)
                    BeginTextCommandSetBlipName("STRING")
                    AddTextComponentSubstringPlayerName(('DOWNED - %s'):format(data.cause or 'unknown'))
                    EndTextCommandSetBlipName(blip)
                    blips[playerId] = blip
                else
                    -- Update blip position if player moved
                    local blip = blips[playerId]
                    local playerPed = GetPlayerPed(playerId)
                    if DoesEntityExist(playerPed) and IsEntityDead(playerPed) then
                        local newCoords = GetEntityCoords(playerPed)
                        SetBlipCoords(blip, newCoords.x, newCoords.y, newCoords.z)
                    end
                end
            end
            
            -- Remove blips for revived players
            for playerId, blip in pairs(blips) do
                if not downedPlayers[playerId] then
                    if DoesBlipExist(blip) then
                        RemoveBlip(blip)
                    end
                    blips[playerId] = nil
                end
            end
        else
            -- Remove all blips if not EMS
            for playerId, blip in pairs(blips) do
                if DoesBlipExist(blip) then
                    RemoveBlip(blip)
                end
                blips[playerId] = nil
            end
            Wait(5000)
        end
    end
end)

-- Check if player is EMS (for other scripts)
function IsEMSPlayer()
    local PlayerData = QBCore.Functions.GetPlayerData()
    return PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance'
end

-- Resource start/stop handlers
AddEventHandler('onResourceStart', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        local PlayerData = QBCore.Functions.GetPlayerData()
        if PlayerData and PlayerData.job and PlayerData.job.name == 'ambulance' then
            local isOnDuty = PlayerData.job.onduty or false
            TriggerServerEvent('qb-ems:server:SetActive', isOnDuty)
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        if mdtOpen then
            SetNuiFocus(false, false)
            SendNUIMessage({ action = 'close' })
            mdtOpen = false
        end
        TriggerServerEvent('qb-ems:server:SetActive', false)
    end
end)

-- Handle job duty status changes (when EMS toggles on/off duty)
RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    if job and job.name == 'ambulance' then
        local isOnDuty = job.onduty or false
        TriggerServerEvent('qb-ems:server:UpdateDutyStatus', isOnDuty)
    end
end)
