-- FearX-NpcMedic Client Script (QBCore Compatible)

local QBCore = exports['qb-core']:GetCoreObject()

Config = Config or {}
Config.Debug = Config.Debug == nil and true or Config.Debug
Config.Command = Config.Command or 'callmedic'
Config.HealTime = tonumber(Config.HealTime) or 10
Config.HealAmount = tonumber(Config.HealAmount) or 100
Config.WaitTime = tonumber(Config.WaitTime) or 5
Config.Cost = tonumber(Config.Cost) or 500
Config.AllowedJobs = Config.AllowedJobs or {}
Config.MedicModel = Config.MedicModel or 's_m_m_paramedic_01'
Config.AmbulanceModel = Config.AmbulanceModel or 'ambulance'
Config.ProgressBarText = Config.ProgressBarText or 'You are being revived by the medic...'
Config.Ambulance = Config.Ambulance or {}
Config.Ambulance.enabled = Config.Ambulance.enabled ~= false
Config.Ambulance.speed = tonumber(Config.Ambulance.speed) or 40.0
Config.Ambulance.timeout = tonumber(Config.Ambulance.timeout) or 35
Config.Messages = Config.Messages or {}
Config.Messages.notAllowed = Config.Messages.notAllowed or 'You are not allowed to call EMS.'
Config.Messages.alreadyCalled = Config.Messages.alreadyCalled or 'EMS is already on the way.'
Config.Messages.notDead = Config.Messages.notDead or 'You must be down to call EMS.'
Config.Messages.calling = Config.Messages.calling or 'Dispatching EMS...'
Config.Messages.medicDriving = Config.Messages.medicDriving or 'Ambulance is en route to your location.'
Config.Messages.medicArrived = Config.Messages.medicArrived or 'Medic has arrived and is approaching you.'
Config.Messages.arriving = Config.Messages.arriving or 'Medic is arriving...'
Config.Messages.healing = Config.Messages.healing or 'Medic is treating you...'
Config.Messages.healed = Config.Messages.healed or 'You have been treated by EMS.'
Config.Messages.cancelled = Config.Messages.cancelled or 'Treatment cancelled.'
Config.Messages.noMoney = Config.Messages.noMoney or 'You do not have enough money.'

local medicCalled = false
local medicPed = nil
local ambulanceVehicle = nil
local drivingToPlayer = false
local medicBlip = nil
local healingInProgress = false
local reviveCompleted = false
local suppressReviveCleanup = false
local autoDispatchPending = false

local function DebugPrint(message)
    if Config.Debug then
        print(('[FearX-NpcMedic DEBUG - CLIENT] %s'):format(message))
        TriggerServerEvent('fearx-npcmedic:debugLog', message)
    end
end

local function ShowNotification(message, notificationType)
    QBCore.Functions.Notify(message, notificationType or 'primary')
end

local function IsPlayerAllowed()
    if #Config.AllowedJobs == 0 then
        return true
    end

    local playerData = QBCore.Functions.GetPlayerData()
    local job = playerData and playerData.job and playerData.job.name or nil
    if not job then
        return true
    end

    for _, allowedJob in pairs(Config.AllowedJobs) do
        if allowedJob == job then
            return true
        end
    end

    return false
end

local function IsPlayerDead()
    local playerData = QBCore.Functions.GetPlayerData()
    if playerData and playerData.metadata then
        if playerData.metadata.isdead or playerData.metadata.inlaststand then
            return true
        end
    end

    local playerPed = PlayerPedId()
    return IsEntityDead(playerPed) or GetEntityHealth(playerPed) <= 0
end

local function LoadModel(modelName)
    local modelHash = type(modelName) == 'number' and modelName or GetHashKey(modelName)
    if HasModelLoaded(modelHash) then
        return modelHash
    end

    RequestModel(modelHash)
    local timeoutAt = GetGameTimer() + 10000
    while not HasModelLoaded(modelHash) and GetGameTimer() < timeoutAt do
        Wait(50)
    end

    if not HasModelLoaded(modelHash) then
        return nil
    end

    return modelHash
end

local function ClearMedicBlip()
    if DoesBlipExist(medicBlip) then
        RemoveBlip(medicBlip)
        medicBlip = nil
    end
end

local function CreateMedicBlipForEntity(entity, isVehicle)
    ClearMedicBlip()
    medicBlip = AddBlipForEntity(entity)
    SetBlipSprite(medicBlip, isVehicle and 23 or 61)
    SetBlipColour(medicBlip, 1)
    SetBlipScale(medicBlip, 0.8)
    SetBlipAsShortRange(medicBlip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Emergency Medic')
    EndTextCommandSetBlipName(medicBlip)
end

local function GetSpawnPoint()
    local playerCoords = GetEntityCoords(PlayerPedId())
    local spawnDistance = 200.0

    for _ = 1, 50 do
        local angle = math.random() * 2.0 * math.pi
        local x = playerCoords.x + math.cos(angle) * spawnDistance
        local y = playerCoords.y + math.sin(angle) * spawnDistance
        local z = playerCoords.z

        local foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z + 50.0, false)
        if foundGround and groundZ and groundZ > 0 then
            local testCoords = vector3(x, y, groundZ)
            local roadExists, roadCoords, heading = GetClosestRoad(testCoords.x, testCoords.y, testCoords.z, 1, 1, false, true, false)
            if roadExists and #(roadCoords - testCoords) < 30.0 then
                return roadCoords, heading
            end
        end
    end

    local roadExists, roadCoords, heading = GetClosestRoad(playerCoords.x, playerCoords.y, playerCoords.z, 0, 1, false, true, false)
    if roadExists then
        return roadCoords, heading
    end

    return vector3(playerCoords.x + 50.0, playerCoords.y + 50.0, playerCoords.z), 0.0
end

local function GetNearbyVehicles(coords, radius)
    local vehicles = {}
    local handle, vehicle = FindFirstVehicle()
    local finished = false

    repeat
        if DoesEntityExist(vehicle) then
            local vehicleCoords = GetEntityCoords(vehicle)
            if #(coords - vehicleCoords) <= radius then
                vehicles[#vehicles + 1] = vehicle
            end
        end

        finished, vehicle = FindNextVehicle(handle)
    until not finished

    EndFindVehicle(handle)
    return vehicles
end

local function GetMedicFallbackCoords(playerCoords)
    local offsets = {
        vector3(1.5, 0.0, 0.0),
        vector3(-1.5, 0.0, 0.0),
        vector3(0.0, 1.5, 0.0),
        vector3(0.0, -1.5, 0.0),
        vector3(2.0, 2.0, 0.0),
    }

    for _, offset in ipairs(offsets) do
        local x = playerCoords.x + offset.x
        local y = playerCoords.y + offset.y
        local z = playerCoords.z
        local foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z + 2.0, false)
        if foundGround and groundZ then
            return vector3(x, y, groundZ)
        end
    end

    return vector3(playerCoords.x + 1.0, playerCoords.y + 1.0, playerCoords.z)
end

local function SafeDeleteEntity(entity, isVehicle)
    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return
    end

    SetEntityAsMissionEntity(entity, true, true)
    local attempts = 0
    while not NetworkHasControlOfEntity(entity) and attempts < 20 do
        NetworkRequestControlOfEntity(entity)
        attempts = attempts + 1
        Wait(25)
    end

    if isVehicle then
        SetVehicleEngineOn(entity, false, true, true)
        SetVehicleUndriveable(entity, true)
        DeleteVehicle(entity)
    else
        if IsPedInAnyVehicle(entity, false) then
            TaskLeaveAnyVehicle(entity, 0, 0)
            Wait(100)
        end
        DeletePed(entity)
    end

    if DoesEntityExist(entity) then
        DeleteEntity(entity)
    end

    if DoesEntityExist(entity) then
        SetEntityAsNoLongerNeeded(entity)
    end
end

function CleanupMedic()
    DebugPrint('CleanupMedic() start')

    ClearMedicBlip()

    if DoesEntityExist(medicPed) then
        SafeDeleteEntity(medicPed, false)
    end

    if DoesEntityExist(ambulanceVehicle) then
        SafeDeleteEntity(ambulanceVehicle, true)
    end

    medicCalled = false
    medicPed = nil
    ambulanceVehicle = nil
    drivingToPlayer = false
    healingInProgress = false
    reviveCompleted = false
    suppressReviveCleanup = false
    DebugPrint('CleanupMedic() complete')
end

function ResetMedicScript()
    DebugPrint('Manual reset requested.')
    CleanupMedic()
    ShowNotification('Medic script reset successfully!', 'success')
end

local function BeginMedicApproach()
    if not DoesEntityExist(medicPed) or not medicCalled then
        return
    end

    CreateMedicBlipForEntity(medicPed, false)

    CreateThread(function()
        local stuckTimeoutAt = GetGameTimer() + 20000
        local lastRetaskAt = 0

        while medicCalled and DoesEntityExist(medicPed) and not healingInProgress do
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)
            local medicCoords = GetEntityCoords(medicPed)
            local distance = #(medicCoords - playerCoords)
            local now = GetGameTimer()

            if distance <= 3.0 then
                TaskTurnPedToFaceEntity(medicPed, playerPed, 1500)
                Wait(1000)
                StartHealing()
                return
            end

            if now - lastRetaskAt >= 1500 then
                ClearPedTasks(medicPed)
                TaskFollowNavMeshToCoord(medicPed, playerCoords.x, playerCoords.y, playerCoords.z, 2.0, -1, 1.0, true, 0.0)
                TaskGoToEntity(medicPed, playerPed, -1, 2.0, 1.25, 1073741824, 0)
                lastRetaskAt = now
            end

            if now >= stuckTimeoutAt then
                local fallbackCoords = GetMedicFallbackCoords(playerCoords)
                DebugPrint(('Medic pathing fallback engaged on foot at distance %.2f'):format(distance))
                SetEntityCoordsNoOffset(medicPed, fallbackCoords.x, fallbackCoords.y, fallbackCoords.z, false, false, false)
                TaskTurnPedToFaceEntity(medicPed, playerPed, 1500)
                Wait(1000)
                StartHealing()
                return
            end

            Wait(500)
        end
    end)
end

local function DispatchAmbulanceToPlayer()
    if not DoesEntityExist(medicPed) or not DoesEntityExist(ambulanceVehicle) then
        return
    end

    local playerCoords = GetEntityCoords(PlayerPedId())
    TaskVehicleDriveToCoordLongrange(
        medicPed,
        ambulanceVehicle,
        playerCoords.x,
        playerCoords.y,
        playerCoords.z,
        Config.Ambulance.speed,
        2883621,
        12.0
    )
end

function TeleportAmbulanceToPlayer()
    if not DoesEntityExist(ambulanceVehicle) or not DoesEntityExist(medicPed) then
        return
    end

    ClearPedTasks(medicPed)
    TaskVehicleTempAction(medicPed, ambulanceVehicle, 27, 2000)
    BringVehicleToHalt(ambulanceVehicle, 3.0, 2000, false)
    Wait(1000)
    AmbulanceArrived()
end

function AmbulanceArrived()
    if not DoesEntityExist(medicPed) or not DoesEntityExist(ambulanceVehicle) then
        CleanupMedic()
        return
    end

    ShowNotification(Config.Messages.medicArrived)
    SetVehicleSiren(ambulanceVehicle, false)
    SetVehicleLights(ambulanceVehicle, 0)
    BringVehicleToHalt(ambulanceVehicle, 3.0, 2000, false)
    ClearMedicBlip()

    TaskLeaveVehicle(medicPed, ambulanceVehicle, 0)

    local leaveTimeoutAt = GetGameTimer() + 5000
    while IsPedInAnyVehicle(medicPed, false) and GetGameTimer() < leaveTimeoutAt do
        Wait(250)
    end

    if IsPedInAnyVehicle(medicPed, false) then
        local exitCoords = GetMedicFallbackCoords(GetEntityCoords(PlayerPedId()))
        DebugPrint('Medic did not exit vehicle cleanly, moving medic out on foot.')
        SetEntityCoordsNoOffset(medicPed, exitCoords.x, exitCoords.y, exitCoords.z, false, false, false)
    end

    BeginMedicApproach()
end

function SpawnAmbulanceAndDrive()
    if not medicCalled then
        DebugPrint('SpawnAmbulanceAndDrive() aborted: no active call.')
        return
    end

    if drivingToPlayer or DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        DebugPrint('SpawnAmbulanceAndDrive() aborted: medic already active.')
        return
    end

    local vehicleHash = LoadModel(Config.AmbulanceModel)
    local pedHash = LoadModel(Config.MedicModel)
    if not vehicleHash or not pedHash then
        DebugPrint('Failed to load ambulance or medic model.')
        ShowNotification('EMS could not reach you right now.', 'error')
        CleanupMedic()
        return
    end

    local spawnCoords, spawnHeading = GetSpawnPoint()

    ambulanceVehicle = CreateVehicle(vehicleHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, spawnHeading, true, false)
    medicPed = CreatePedInsideVehicle(ambulanceVehicle, 26, pedHash, -1, true, false)

    SetEntityAsMissionEntity(ambulanceVehicle, true, true)
    SetVehicleOnGroundProperly(ambulanceVehicle)
    SetVehicleEngineOn(ambulanceVehicle, true, true, false)
    SetVehicleLights(ambulanceVehicle, 2)
    SetVehicleSiren(ambulanceVehicle, true)
    SetEntityInvincible(ambulanceVehicle, true)
    SetVehicleCanBeVisiblyDamaged(ambulanceVehicle, false)
    SetVehicleIsConsideredByPlayer(ambulanceVehicle, false)

    SetEntityAsMissionEntity(medicPed, true, true)
    SetBlockingOfNonTemporaryEvents(medicPed, true)
    SetPedCanRagdoll(medicPed, false)
    SetDriverAbility(medicPed, 1.0)
    SetDriverAggressiveness(medicPed, 0.0)

    CreateMedicBlipForEntity(ambulanceVehicle, true)
    ShowNotification(Config.Messages.medicDriving)

    drivingToPlayer = true
    DispatchAmbulanceToPlayer()

    CreateThread(function()
        local timeoutAt = GetGameTimer() + (Config.Ambulance.timeout * 1000)
        local lastDispatchAt = GetGameTimer()

        while drivingToPlayer and DoesEntityExist(ambulanceVehicle) and DoesEntityExist(medicPed) do
            local currentCoords = GetEntityCoords(ambulanceVehicle)
            local playerCoords = GetEntityCoords(PlayerPedId())
            local distance = #(currentCoords - playerCoords)
            local now = GetGameTimer()

            SetVehicleUndriveable(ambulanceVehicle, false)
            ClearAreaOfVehicles(currentCoords.x, currentCoords.y, currentCoords.z, 15.0, false, false, false, false, false)

            local nearbyVehicles = GetNearbyVehicles(currentCoords, 20.0)
            for _, vehicle in pairs(nearbyVehicles) do
                if vehicle ~= ambulanceVehicle and DoesEntityExist(vehicle) then
                    local vehicleDriver = GetPedInVehicleSeat(vehicle, -1)
                    if DoesEntityExist(vehicleDriver) and not IsPedAPlayer(vehicleDriver) then
                        TaskVehicleTempAction(vehicleDriver, vehicle, 27, 3000)
                    end
                end
            end

            if distance <= 12.0 then
                drivingToPlayer = false
                AmbulanceArrived()
                return
            end

            if now >= timeoutAt then
                drivingToPlayer = false
                ShowNotification('Ambulance could not reach you cleanly. Medic is continuing on foot.')
                TeleportAmbulanceToPlayer()
                return
            end

            if (now - lastDispatchAt) >= 4000 or GetEntitySpeed(ambulanceVehicle) < 1.0 then
                DispatchAmbulanceToPlayer()
                lastDispatchAt = now
            end

            Wait(1000)
        end
    end)
end

function HealPlayer()
    if reviveCompleted then
        return
    end

    reviveCompleted = true
    healingInProgress = false

    local playerPed = PlayerPedId()
    if not DoesEntityExist(playerPed) then
        CleanupMedic()
        return
    end

    DebugPrint(('HealPlayer() start. Health before: %s'):format(GetEntityHealth(playerPed)))

    suppressReviveCleanup = true
    local playerServerId = GetPlayerServerId(PlayerId())
    TriggerServerEvent('hospital:server:RevivePlayer', playerServerId)
    Wait(300)

    if IsPlayerDead() then
        TriggerEvent('hospital:client:Revive', 100)
        Wait(300)
    end

    if IsPlayerDead() then
        TriggerEvent('qb-ambulancejob:client:revive')
        Wait(300)
    end

    if IsPlayerDead() then
        local coords = GetEntityCoords(playerPed)
        local heading = GetEntityHeading(playerPed)
        ResurrectPed(playerPed)
        SetEntityCoordsNoOffset(playerPed, coords.x, coords.y, coords.z, false, false, false)
        SetEntityHeading(playerPed, heading)
        TriggerEvent('hospital:client:Revive', 100)
        Wait(300)
    end

    suppressReviveCleanup = false

    SetEntityHealth(playerPed, GetEntityMaxHealth(playerPed))
    SetPedArmour(playerPed, Config.HealAmount)
    ClearPedTasks(playerPed)
    ShowNotification(Config.Messages.healed, 'success')
    TriggerServerEvent('fearx-npcmedic:processPayment')
    CleanupMedic()
end

function StartHealing()
    if healingInProgress or reviveCompleted then
        return
    end

    if not DoesEntityExist(medicPed) then
        DebugPrint('StartHealing() aborted: medic ped no longer exists.')
        return
    end

    healingInProgress = true
    ShowNotification(Config.Messages.healing)

    RequestAnimDict('mini@cpr@char_a@cpr_str')
    while not HasAnimDictLoaded('mini@cpr@char_a@cpr_str') do
        Wait(50)
    end

    TaskTurnPedToFaceEntity(medicPed, PlayerPedId(), 1500)
    TaskPlayAnim(medicPed, 'mini@cpr@char_a@cpr_str', 'cpr_pumpchest', 8.0, -8.0, -1, 1, 0, false, false, false)

    local duration = Config.HealTime * 1000
    local progressResolved = false

    local function finishHealing()
        if progressResolved or reviveCompleted or not healingInProgress then
            return
        end
        progressResolved = true
        HealPlayer()
    end

    local function cancelHealing()
        if progressResolved then
            return
        end
        progressResolved = true
        healingInProgress = false
        ShowNotification(Config.Messages.cancelled, 'error')
        CleanupMedic()
    end

    CreateThread(function()
        Wait(duration + 1500)
        if healingInProgress and medicCalled and not reviveCompleted and not progressResolved then
            DebugPrint('Healing watchdog fired after progress bar timeout; forcing revive.')
            finishHealing()
        end
    end)

    if QBCore and QBCore.Functions and QBCore.Functions.Progressbar then
        QBCore.Functions.Progressbar(
            'fearx_npcmedic_heal',
            Config.ProgressBarText,
            duration,
            true,
            false,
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
                finishHealing()
            end,
            function()
                cancelHealing()
            end
        )
        return
    end

    if GetResourceState('ox_lib') == 'started' then
        CreateThread(function()
            local success = exports.ox_lib:progressBar({
                duration = duration,
                label = Config.ProgressBarText,
                useWhileDead = true,
                canCancel = true,
                disable = {
                    car = true,
                    move = true,
                    combat = true,
                }
            })

            if success then
                finishHealing()
            else
                cancelHealing()
            end
        end)
        return
    end

    CreateThread(function()
        Wait(duration)
        if healingInProgress and medicCalled and not reviveCompleted and not progressResolved then
            finishHealing()
        end
    end)
end

function SpawnMedic()
    if not medicCalled then
        DebugPrint('SpawnMedic() aborted: no active call.')
        return
    end

    if DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        DebugPrint('SpawnMedic() aborted: medic already active.')
        return
    end

    local pedHash = LoadModel(Config.MedicModel)
    if not pedHash then
        DebugPrint('Failed to load medic model.')
        ShowNotification('EMS could not reach you right now.', 'error')
        CleanupMedic()
        return
    end

    local spawnCoords = GetMedicFallbackCoords(GetEntityCoords(PlayerPedId()))
    medicPed = CreatePed(4, pedHash, spawnCoords.x, spawnCoords.y, spawnCoords.z, 0.0, true, false)
    SetEntityAsMissionEntity(medicPed, true, true)
    SetBlockingOfNonTemporaryEvents(medicPed, true)
    SetPedCanRagdoll(medicPed, false)

    ShowNotification(Config.Messages.arriving)
    BeginMedicApproach()
end

local function ShowMedicMenu()
    exports['qb-menu']:openMenu({
        { header = 'Emergency Services', txt = '', isMenuHeader = true },
        { header = 'Call Medic', txt = ('Pay $%s to call medic'):format(Config.Cost), params = { event = 'FearX:CallMedic' } },
        { header = 'Reset Medic Script', txt = 'Clear the active medic if it gets stuck', params = { event = 'FearX:ResetScript' } },
    })
end

function CallMedic()
    DebugPrint('CallMedic() triggered.')

    if not IsPlayerAllowed() then
        ShowNotification(Config.Messages.notAllowed, 'error')
        return
    end

    if medicCalled then
        ShowNotification(Config.Messages.alreadyCalled, 'error')
        return
    end

    if not IsPlayerDead() then
        ShowNotification(Config.Messages.notDead, 'error')
        return
    end

    TriggerServerEvent('fearx-npcmedic:logUsage')
    medicCalled = true
    reviveCompleted = false
    healingInProgress = false

    ShowNotification(Config.Messages.calling)

    SetTimeout(Config.WaitTime * 1000, function()
        if not medicCalled or not IsPlayerDead() then
            DebugPrint('Manual dispatch cancelled before spawn.')
            return
        end

        if Config.Ambulance.enabled then
            SpawnAmbulanceAndDrive()
        else
            SpawnMedic()
        end
    end)
end

RegisterNetEvent('fearx-npcmedic:client:forceCleanup')
AddEventHandler('fearx-npcmedic:client:forceCleanup', function(reason)
    if medicCalled or DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        DebugPrint(('Force cleanup received (%s)'):format(tostring(reason or 'unknown')))
        CleanupMedic()
    end
end)

AddEventHandler('hospital:client:Revive', function()
    if suppressReviveCleanup then
        return
    end

    if medicCalled or DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        DebugPrint('External revive detected, cleaning up medic.')
        CleanupMedic()
    end
end)

RegisterNetEvent('qb-ems:client:NotifyPlayerRevived')
AddEventHandler('qb-ems:client:NotifyPlayerRevived', function(playerId)
    if tonumber(playerId) ~= tonumber(GetPlayerServerId(PlayerId())) then
        return
    end

    if suppressReviveCleanup then
        return
    end

    if medicCalled or DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        DebugPrint('qb-ems revive notification matched local player, cleaning up medic.')
        CleanupMedic()
    end
end)

RegisterNetEvent('txAdmin:events:healedPlayer')
AddEventHandler('txAdmin:events:healedPlayer', function(eventData)
    local id = GetPlayerServerId(PlayerId())
    if eventData and eventData.id == id then
        if DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
            DebugPrint('txAdmin heal detected, canceling NPC medic.')
            CleanupMedic()
            ShowNotification('Admin healed you. NPC medic canceled.', 'primary')
        end
    end
end)

RegisterNetEvent('fearx-npcmedic:clientHandleHeal')
AddEventHandler('fearx-npcmedic:clientHandleHeal', function()
    DebugPrint('Forwarded heal event received from server.')
    if DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
        CleanupMedic()
        ShowNotification('Admin healed you. NPC medic dismissed.', 'primary')
    end
end)

RegisterNetEvent('fearx-npcmedic:client:autoDispatch')
AddEventHandler('fearx-npcmedic:client:autoDispatch', function()
    if medicCalled then
        return
    end

    DebugPrint('Server-side auto-dispatch approved.')
    ShowNotification('Automatic medic call activated...')
    medicCalled = true
    reviveCompleted = false
    healingInProgress = false
    TriggerServerEvent('fearx-npcmedic:logUsage')

    SetTimeout(Config.WaitTime * 1000, function()
        if not medicCalled or not IsPlayerDead() then
            DebugPrint('Server auto-dispatch canceled before spawn.')
            return
        end

        if Config.Ambulance.enabled then
            SpawnAmbulanceAndDrive()
        else
            SpawnMedic()
        end
    end)
end)

Citizen.CreateThread(function()
    while true do
        Wait(1000)

        local dead = IsPlayerDead()
        if dead and not autoDispatchPending and not medicCalled then
            autoDispatchPending = true

            CreateThread(function()
                Wait(10000)
                if autoDispatchPending and IsPlayerDead() and not medicCalled then
                    DebugPrint('Auto-dispatch delay elapsed, asking server to validate EMS availability.')
                    TriggerServerEvent('fearx-npcmedic:server:autoDispatch')
                end
            end)
        end

        if not dead then
            autoDispatchPending = false

            if medicCalled or DoesEntityExist(medicPed) or DoesEntityExist(ambulanceVehicle) then
                DebugPrint('Player is no longer down, cleaning up medic entities.')
                CleanupMedic()
            end
        end
    end
end)

RegisterCommand(Config.Command, function()
    ShowMedicMenu()
end)

AddEventHandler('FearX:CallMedic', CallMedic)
AddEventHandler('FearX:ResetScript', ResetMedicScript)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        ClearMedicBlip()
        if DoesEntityExist(medicPed) then
            DeleteEntity(medicPed)
        end
        if DoesEntityExist(ambulanceVehicle) then
            DeleteEntity(ambulanceVehicle)
        end
    end
end)
