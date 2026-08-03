local QBCore = exports['qb-core']:GetCoreObject()

-- Defensive fallback so client won't hard-crash if config failed to load for any reason.
Config = Config or {}
Config.Jobs = Config.Jobs or {}
Config.Items = Config.Items or {}
Config.Tourniquet = Config.Tourniquet or { useTimeMs = 6500 }
Config.Checkpoint = Config.Checkpoint or { maxPlaced = 15, props = {} }
Config.Dispatch = Config.Dispatch or { allowManualPatrolCommand = false, resolveTimeMs = 8500 }
Config.PatrolMissions = Config.PatrolMissions or {}
Config.Patrol = Config.Patrol or { enabled = true, intervalSec = 1800, assignmentTimeoutSec = 2700 }

if not next(Config.Jobs) then
    Config.Jobs.police = true
    Config.Jobs.ems = true
    Config.Jobs.ambulance = true
end

local placedObjects = {}
local activePatrol = nil
local currentCheckpointIndex = 1
local shieldActive = false
local shieldEntity = nil
local activeDispatch = nil
local dispatchBlip = nil
local shieldStanceActive = false
local previousAimAnim = nil
local MarkCurrentPatrolWaypoint
local pendingDispatchRequest = false
local pendingDispatchRequestAt = 0

local AIM_ANIMS = {
    default = `Default`,
    gang = `Gang1H`,
}

local DEFAULT_PATROL_MISSIONS = {
    police = {
        {
            name = 'Downtown Sweep',
            reward = 250,
            points = {
                vec3(427.29, -979.49, 30.71),
                vec3(380.79, -773.83, 29.29),
                vec3(259.81, -620.64, 42.28),
            }
        },
        {
            name = 'Vespucci Beach Patrol',
            reward = 300,
            points = {
                vec3(-1163.75, -1567.47, 4.39),
                vec3(-1268.13, -1164.90, 6.90),
                vec3(-1351.46, -1038.92, 8.43),
            }
        }
    },
    ems = {
        {
            name = 'Hospital Outreach Route',
            reward = 230,
            points = {
                vec3(299.81, -584.82, 43.26),
                vec3(340.16, -579.34, 28.80),
                vec3(352.16, -596.75, 28.77),
            }
        },
        {
            name = 'North City Medical Sweep',
            reward = 280,
            points = {
                vec3(-253.55, 6334.13, 32.42),
                vec3(-449.03, 6012.55, 31.72),
                vec3(-325.89, 6232.55, 31.49),
            }
        }
    },
}

local function GetEffectivePatrolMissions()
    local missions = {}
    for jobName, list in pairs(DEFAULT_PATROL_MISSIONS) do
        missions[jobName] = list
    end
    for jobName, list in pairs(Config.PatrolMissions or {}) do
        if list and #list > 0 then
            missions[jobName] = list
        end
    end
    missions.ambulance = missions.ambulance or missions.ems
    return missions
end

-- Pulled-out shield prop placement (hand-held), separate from aim mechanics.
local SHIELD_MODEL = `prop_ballistic_shield`
local SHIELD_ATTACH = {
    bone = 57005, -- SKEL_R_Hand
    x = 0.08,
    y = -0.12,
    z = -0.08,
    pitch = -25.0,
    roll = 180.0,
    yaw = 40.0,
}

AddStateBagChangeHandler('weaponAnimOverride', nil, function(bagName, key, value, _, replicated)
    if replicated or not value then return end

    local ply = GetPlayerFromStateBagName(bagName)
    if ply == 0 then return end

    SetWeaponAnimationOverride(GetPlayerPed(ply), value)
end)

CreateThread(function()
    Wait(500)
    local currentAnim = LocalPlayer.state.weaponAnimOverride
    if currentAnim then
        SetWeaponAnimationOverride(PlayerPedId(), currentAnim)
    end
end)

local function IsAuthorized(jobName, policeOnlyFeature)
    local function normalizeJob(name)
        return tostring(name or ''):lower():gsub('[%s%-%_]', '')
    end

    local function ResolveConfiguredJob(name, allowedJobs)
        if allowedJobs[name] then return name end

        local normalized = normalizeJob(name)
        if normalized == '' then return nil end

        for configuredJob, enabled in pairs(allowedJobs or {}) do
            if enabled and normalizeJob(configuredJob) == normalized then
                return configuredJob
            end
        end

        for configuredJob, aliases in pairs(Config.JobAliases or {}) do
            if allowedJobs[configuredJob] then
                for _, alias in ipairs(aliases or {}) do
                    if normalizeJob(alias) == normalized then
                        return configuredJob
                    end
                end
            end
        end

        return nil
    end

    local effectiveJobs = {
        police = true,
        ems = true,
        ambulance = true,
    }
    for k, v in pairs(Config.Jobs or {}) do
        if v == true then
            effectiveJobs[k] = true
        end
    end

    local configuredJob = ResolveConfiguredJob(jobName, effectiveJobs)
    if not configuredJob then return false, nil, jobName end
    if policeOnlyFeature and configuredJob ~= 'police' then return false, configuredJob, jobName end
    return true, configuredJob, jobName
end

local function Notify(msg, t)
    QBCore.Functions.Notify(msg, t or 'primary')
end

local function DispatchFeedback(msg, t)
    local text = tostring(msg or 'Dispatch update.')
    Notify(text, t or 'primary')

    TriggerEvent('chat:addMessage', {
        color = { 50, 170, 255 },
        args = { 'Dispatch', text }
    })

    print(('[hh-ems-police][dispatch] %s'):format(text))
end

local function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do Wait(10) end
end

local function LoadClipset(clip)
    RequestAnimSet(clip)
    while not HasAnimSetLoaded(clip) do Wait(10) end
end

local function SetShieldAimOverride(enabled)
    local ped = PlayerPedId()

    if enabled then
        previousAimAnim = LocalPlayer.state.weaponAnimOverride or AIM_ANIMS.default
        LocalPlayer.state:set('weaponAnimOverride', AIM_ANIMS.gang, true)
        SetWeaponAnimationOverride(ped, AIM_ANIMS.gang)
        return
    end

    local restoreAnim = previousAimAnim or AIM_ANIMS.default
    LocalPlayer.state:set('weaponAnimOverride', restoreAnim, true)
    SetWeaponAnimationOverride(ped, restoreAnim)
    previousAimAnim = nil
end

local function StartShieldStance()
    local ped = PlayerPedId()
    shieldStanceActive = true

    LoadClipset('move_ped_crouched')
    SetPedMovementClipset(ped, 'move_ped_crouched', 0.35)
    SetPedStrafeClipset(ped, 'move_ped_crouched_strafing')

    CreateThread(function()
        while shieldStanceActive do
            DisableControlAction(0, 140, true)
            DisableControlAction(0, 141, true)
            DisableControlAction(0, 142, true)

            Wait(0)
        end
    end)
end

local function StopShieldStance()
    local ped = PlayerPedId()
    shieldStanceActive = false
    ResetPedMovementClipset(ped, 0.35)
    ResetPedStrafeClipset(ped)
    ResetPedWeaponMovementClipset(ped)
    ClearPedSecondaryTask(ped)
end

local function ClearDispatchBlip()
    if dispatchBlip and DoesBlipExist(dispatchBlip) then
        RemoveBlip(dispatchBlip)
    end
    dispatchBlip = nil
end

local function SetupDispatchBlip(call)
    ClearDispatchBlip()
    dispatchBlip = AddBlipForCoord(call.location.x, call.location.y, call.location.z)
    SetBlipSprite(dispatchBlip, call.job == 'ems' and 153 or 161)
    SetBlipScale(dispatchBlip, 1.0)
    SetBlipColour(dispatchBlip, call.job == 'ems' and 1 or 3)
    SetBlipAsShortRange(dispatchBlip, false)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('Dispatch: %s'):format(call.title or 'Call'))
    EndTextCommandSetBlipName(dispatchBlip)
    SetNewWaypoint(call.location.x, call.location.y)
end

RegisterNetEvent('hh:client:assignedDispatch', function(call)
    pendingDispatchRequest = false
    pendingDispatchRequestAt = 0

    if activeDispatch then
        TriggerServerEvent('hh:server:dispatchRejected', call and call.id or nil, 'busy')
        return
    end

    activeDispatch = call
    SetupDispatchBlip(call)
    local jobLabel = call.job and string.upper(call.job) or 'UNIT'
    Notify(('New %s dispatch: %s'):format(jobLabel, call.title or 'Incident'), 'primary')
    Notify(call.description or 'Respond to the marked location.', 'primary')
end)

RegisterNetEvent('hh:client:dispatchCancelled', function(callId, reason)
    if activeDispatch and activeDispatch.id == callId then
        activeDispatch = nil
        ClearDispatchBlip()
        Notify(reason or 'Dispatch call cancelled.', 'error')
    end
end)

RegisterNetEvent('hh:client:dispatchRequestResult', function(success, message)
    pendingDispatchRequest = false
    pendingDispatchRequestAt = 0
    DispatchFeedback(message or (success and 'Dispatch assigned.' or 'Dispatch request failed.'), success and 'success' or 'error')
end)

RegisterNetEvent('hh:client:assignedPatrol', function(patrol)
    if not patrol or not patrol.points or #patrol.points == 0 then return end
    if activePatrol then return end

    activePatrol = patrol
    currentCheckpointIndex = 1
    MarkCurrentPatrolWaypoint()
    Notify(('New patrol assignment: %s'):format(patrol.name or 'Route'), 'primary')
end)

RegisterNetEvent('hh:client:patrolCancelled', function(patrolId, reason)
    if not activePatrol then return end
    if patrolId and activePatrol.id and patrolId ~= activePatrol.id then return end

    activePatrol = nil
    currentCheckpointIndex = 1
    Notify(reason or 'Patrol assignment cancelled.', 'error')
end)

RegisterNetEvent('hh:client:useTourniquet', function()
    local job = QBCore.Functions.GetPlayerData().job.name
    local ok, _, raw = IsAuthorized(job, false)
    if not ok then return Notify(('Not authorized. Job detected: %s'):format(tostring(raw or 'unknown')), 'error') end

    QBCore.Functions.Progressbar('use_tourniquet', 'Applying tourniquet...', Config.Tourniquet.useTimeMs, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        TriggerServerEvent('hh:server:applyTourniquet')
        Notify('Tourniquet applied. Bleeding control active.', 'success')
    end, function()
        Notify('Cancelled', 'error')
    end)
end)

RegisterNetEvent('hh:client:useBreachingKit', function()
    local job = QBCore.Functions.GetPlayerData().job.name
    local ok, _, raw = IsAuthorized(job, true)
    if not ok then return Notify(('Police only. Job detected: %s'):format(tostring(raw or 'unknown')), 'error') end

    QBCore.Functions.Progressbar('breach_action', 'Using entry tools...', 8000, false, true, {
        disableMovement = true,
        disableCombat = true,
    }, {}, {}, {}, function()
        Notify('Entry tool action complete. Hook door system event here.', 'success')
        TriggerServerEvent('hh:server:entryToolUsed')
    end, function()
        Notify('Cancelled', 'error')
    end)
end)

RegisterNetEvent('hh:client:toggleShield', function()
    local ped = PlayerPedId()
    local job = QBCore.Functions.GetPlayerData().job.name
    local ok, _, raw = IsAuthorized(job, true)
    if not ok then return Notify(('Police only. Job detected: %s'):format(tostring(raw or 'unknown')), 'error') end

    if shieldActive then
        shieldActive = false
        if shieldEntity and DoesEntityExist(shieldEntity) then
            DeleteEntity(shieldEntity)
            shieldEntity = nil
        end
        SetShieldAimOverride(false)
        StopShieldStance()
        Notify('Shield stowed.', 'primary')
        return
    end

    RequestModel(SHIELD_MODEL)
    while not HasModelLoaded(SHIELD_MODEL) do Wait(10) end

    shieldEntity = CreateObject(SHIELD_MODEL, GetEntityCoords(ped), true, true, false)
    AttachEntityToEntity(
        shieldEntity,
        ped,
        GetPedBoneIndex(ped, SHIELD_ATTACH.bone),
        SHIELD_ATTACH.x,
        SHIELD_ATTACH.y,
        SHIELD_ATTACH.z,
        SHIELD_ATTACH.pitch,
        SHIELD_ATTACH.roll,
        SHIELD_ATTACH.yaw,
        true,
        true,
        false,
        true,
        1,
        true
    )

    shieldActive = true
    SetShieldAimOverride(true)
    StartShieldStance()
    Notify('Shield equipped.', 'success')
end)

RegisterCommand('toggleshield', function()
    TriggerEvent('hh:client:toggleShield')
end, false)

RegisterKeyMapping('toggleshield', 'Toggle Riot Shield', 'keyboard', 'J')

local function PlaceCheckpointProp(propKey)
    local ped = PlayerPedId()
    local pos = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.2, 0.0)
    local model = Config.Checkpoint.props[propKey]

    if not model then return Notify('Invalid prop type.', 'error') end
    if #placedObjects >= Config.Checkpoint.maxPlaced then return Notify('Checkpoint prop limit reached.', 'error') end

    RequestModel(model)
    while not HasModelLoaded(model) do Wait(10) end

    local obj = CreateObject(model, pos.x, pos.y, pos.z, true, true, false)
    SetEntityHeading(obj, GetEntityHeading(ped))
    PlaceObjectOnGroundProperly(obj)
    SetEntityAsMissionEntity(obj, true, true)
    table.insert(placedObjects, obj)
    Notify(('Placed %s'):format(propKey), 'success')
end

local function RemoveClosestCheckpointProp()
    local ped = PlayerPedId()
    local pCoords = GetEntityCoords(ped)
    local closest, closestDist, idx = nil, 9999.0, nil

    for i, obj in ipairs(placedObjects) do
        if DoesEntityExist(obj) then
            local d = #(GetEntityCoords(obj) - pCoords)
            if d < closestDist then
                closest = obj
                closestDist = d
                idx = i
            end
        end
    end

    if closest and closestDist < 3.0 then
        DeleteEntity(closest)
        table.remove(placedObjects, idx)
        Notify('Removed closest checkpoint asset.', 'primary')
    else
        Notify('No nearby placed asset.', 'error')
    end
end

RegisterNetEvent('hh:client:placeCone', function() PlaceCheckpointProp('cone') end)
RegisterNetEvent('hh:client:placeBarrier', function() PlaceCheckpointProp('barrier') end)
RegisterNetEvent('hh:client:placeCaution', function() PlaceCheckpointProp('caution') end)
RegisterCommand('removecheckpointprop', RemoveClosestCheckpointProp, false)

MarkCurrentPatrolWaypoint = function()
    if not activePatrol then return false end
    local point = activePatrol.points and activePatrol.points[currentCheckpointIndex]
    if not point then return false end
    SetNewWaypoint(point.x, point.y)
    return true
end

local function GetPatrolForJob(job)
    local patrolMissions = GetEffectivePatrolMissions()

    local function normalizeJob(name)
        return tostring(name or ''):lower():gsub('[%s%-%_]', '')
    end

    local function ResolveConfiguredJob(name)
        if patrolMissions[name] then return name end

        local normalized = normalizeJob(name)
        if normalized == '' then return nil end

        for configuredJob, _ in pairs(patrolMissions or {}) do
            if normalizeJob(configuredJob) == normalized then
                return configuredJob
            end
        end

        for configuredJob, aliases in pairs(Config.JobAliases or {}) do
            if patrolMissions[configuredJob] then
                for _, alias in ipairs(aliases or {}) do
                    if normalizeJob(alias) == normalized then
                        return configuredJob
                    end
                end
            end
        end

        return nil
    end

    local resolvedJob = ResolveConfiguredJob(job)
    local list = resolvedJob and patrolMissions[resolvedJob] or {}
    if #list == 0 then return nil end
    return list[math.random(1, #list)]
end

local function StartManualPatrol()
    local data = QBCore.Functions.GetPlayerData() or {}
    local jobData = data.job or {}
    local job = jobData.name or jobData.type or jobData.label or 'unknown'
    local ok, _, raw = IsAuthorized(job, false)
    if not ok then return Notify(('Not authorized. Job detected: %s'):format(tostring(raw or job)), 'error') end

    if activeDispatch then
        return Notify('Finish your active dispatch first with /resolvedispatch.', 'error')
    end

    if activePatrol then
        MarkCurrentPatrolWaypoint()
        return Notify('Patrol already active. Waypoint re-marked.', 'primary')
    end

    local patrol = GetPatrolForJob(job)
    if not patrol then return Notify('No patrol routes configured for your job.', 'error') end

    activePatrol = {
        id = ('manual_%s'):format(GetGameTimer()),
        name = patrol.name,
        reward = patrol.reward,
        points = patrol.points,
        job = job,
    }
    currentCheckpointIndex = 1
    MarkCurrentPatrolWaypoint()
    Notify(('Manual patrol started: %s'):format(activePatrol.name or 'Route'), 'success')
end

if Config.Dispatch and Config.Dispatch.allowManualPatrolCommand then
    RegisterCommand('patrol', StartManualPatrol, false)
    RegisterCommand('startpatrol', StartManualPatrol, false)
else
    print('[hh-ems-police][patrol] Manual patrol commands disabled; using config-driven event assignments.')
end

RegisterCommand('dispatch', function()
    pendingDispatchRequest = true
    pendingDispatchRequestAt = GetGameTimer()
    DispatchFeedback('Requesting dispatch...', 'primary')
    TriggerServerEvent('hh:server:requestDispatch')
end, false)

RegisterCommand('startdispatch', function()
    pendingDispatchRequest = true
    pendingDispatchRequestAt = GetGameTimer()
    DispatchFeedback('Requesting dispatch...', 'primary')
    TriggerServerEvent('hh:server:requestDispatch')
end, false)

RegisterCommand('cancelpatrol', function()
    if not activePatrol then
        return Notify('No active patrol to cancel.', 'error')
    end

    TriggerServerEvent('hh:server:cancelPatrol', activePatrol.id)
    activePatrol = nil
    currentCheckpointIndex = 1
    Notify('Patrol cancelled.', 'primary')
end, false)

RegisterCommand('resolvedispatch', function()
    if not activeDispatch then
        Notify('No active dispatch assignment.', 'error')
        return
    end

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local dist = #(pos - activeDispatch.location)
    if dist > 6.0 then
        Notify('Move closer to the call location to resolve.', 'error')
        return
    end

    QBCore.Functions.Progressbar('resolve_dispatch', 'Handling dispatch...', Config.Dispatch.resolveTimeMs, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableCombat = true,
    }, {}, {}, {}, function()
        TriggerServerEvent('hh:server:completeDispatch', activeDispatch.id)
        activeDispatch = nil
        ClearDispatchBlip()
        Notify('Dispatch call resolved.', 'success')
    end, function()
        Notify('Cancelled.', 'error')
    end)
end, false)

CreateThread(function()
    while true do
        Wait(750)

        if pendingDispatchRequest and (GetGameTimer() - pendingDispatchRequestAt) > 7000 then
            pendingDispatchRequest = false
            DispatchFeedback('Dispatch request timed out (no server response). Check resource/server console for hh-ems-police errors.', 'error')
        end

        if activePatrol then
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            local point = activePatrol.points[currentCheckpointIndex]
            local dist = #(vector2(pos.x, pos.y) - vector2(point.x, point.y))

            if dist < 35.0 then
                DrawMarker(1, point.x, point.y, point.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.2, 2.2, 1.2, 0, 170, 255, 140, false, false, 2, false, nil, nil, false)
                if dist < 6.0 then
                    currentCheckpointIndex = currentCheckpointIndex + 1
                    if currentCheckpointIndex > #activePatrol.points then
                        TriggerServerEvent('hh:server:completePatrol', activePatrol.id, activePatrol.reward, activePatrol.name)
                        Notify(('Patrol complete: %s'):format(activePatrol.name), 'success')
                        activePatrol = nil
                    else
                        MarkCurrentPatrolWaypoint()
                        Notify('Checkpoint reached. Next stop marked.', 'primary')
                    end
                end
            end
        end

        if activeDispatch then
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            local dist = #(pos - activeDispatch.location)
            if dist < 35.0 then
                DrawMarker(1, activeDispatch.location.x, activeDispatch.location.y, activeDispatch.location.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.4, 2.4, 1.2, 255, 70, 70, 140, false, false, 2, false, nil, nil, false)
                if dist < 6.0 then
                    Notify('Use /resolvedispatch to complete this call.', 'primary')
                    Wait(2500)
                end
            end
        end
    end
end)
