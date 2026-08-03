local QBCore = exports['qb-core']:GetCoreObject()
print('[hh-ems-police] server/main.lua loaded')

-- Defensive fallback so server logic can still respond even if config load order is disrupted.
Config = Config or {}
Config.Jobs = Config.Jobs or {}
Config.Items = Config.Items or {}
Config.Dispatch = Config.Dispatch or { enabled = true, minIntervalSec = 240, maxIntervalSec = 480, assignmentTimeoutSec = 600, requireOnDuty = true }
Config.Patrol = Config.Patrol or { enabled = true, intervalSec = 1800, assignmentTimeoutSec = 2700 }
Config.DispatchCalls = Config.DispatchCalls or {}
Config.PatrolMissions = Config.PatrolMissions or {}

if not next(Config.Jobs) then
    Config.Jobs.police = true
    Config.Jobs.ems = true
    Config.Jobs.ambulance = true
end

local ActiveDispatchBySource = {}
local ActiveDispatchById = {}
local DispatchIdCounter = 0
local ActivePatrolBySource = {}
local ActivePatrolById = {}
local PatrolIdCounter = 0

local DEFAULT_DISPATCH_CALLS = {
    police = {
        { title = 'Assault in Progress', description = 'Reports of a violent altercation. Respond and secure scene.', location = vec3(312.91, -592.28, 43.28), reward = 420 },
        { title = 'Disturbance Call', description = 'Multiple 911 complaints. De-escalate and clear area.', location = vec3(-148.44, -1687.37, 33.07), reward = 360 },
        { title = 'Shots Fired Report', description = 'Possible shots fired. Respond with caution.', location = vec3(-1099.66, -840.72, 19.00), reward = 500 },
    },
    ems = {
        { title = 'Medical Distress Call', description = 'Citizen reports severe chest pain. Provide treatment.', location = vec3(1145.12, -1526.75, 34.84), reward = 390 },
        { title = 'Injury at Residence', description = 'Possible wounded person at a residence. Evaluate and stabilize.', location = vec3(-727.12, -879.58, 22.71), reward = 410 },
        { title = 'Unresponsive Civilian', description = 'Caller reports unresponsive person on sidewalk.', location = vec3(238.58, -1381.92, 33.74), reward = 450 },
    },
}

local DEFAULT_PATROL_MISSIONS = {
    police = {
        { name = 'Downtown Sweep', reward = 250, points = { vec3(427.29, -979.49, 30.71), vec3(380.79, -773.83, 29.29), vec3(259.81, -620.64, 42.28) } },
        { name = 'Vespucci Beach Patrol', reward = 300, points = { vec3(-1163.75, -1567.47, 4.39), vec3(-1268.13, -1164.90, 6.90), vec3(-1351.46, -1038.92, 8.43) } },
    },
    ems = {
        { name = 'Hospital Outreach Route', reward = 230, points = { vec3(299.81, -584.82, 43.26), vec3(340.16, -579.34, 28.80), vec3(352.16, -596.75, 28.77) } },
        { name = 'North City Medical Sweep', reward = 280, points = { vec3(-253.55, 6334.13, 32.42), vec3(-449.03, 6012.55, 31.72), vec3(-325.89, 6232.55, 31.49) } },
    },
}

local function GetEffectiveDispatchCalls()
    local calls = {}
    for jobName, list in pairs(DEFAULT_DISPATCH_CALLS) do calls[jobName] = list end
    for jobName, list in pairs(Config.DispatchCalls or {}) do
        if list and #list > 0 then calls[jobName] = list end
    end
    calls.ambulance = calls.ambulance or calls.ems
    return calls
end

local function GetEffectivePatrolMissions()
    local missions = {}
    for jobName, list in pairs(DEFAULT_PATROL_MISSIONS) do missions[jobName] = list end
    for jobName, list in pairs(Config.PatrolMissions or {}) do
        if list and #list > 0 then missions[jobName] = list end
    end
    missions.ambulance = missions.ambulance or missions.ems
    return missions
end

local function GetPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function Notify(src, msg, msgType)
    TriggerClientEvent('QBCore:Notify', src, msg, msgType or 'primary')
end

local function NormalizeJob(name)
    return tostring(name or ''):lower():gsub('[%s%-%_]', '')
end

local function ResolveConfiguredJob(name, allowedJobs)
    if allowedJobs[name] then return name end

    local normalized = NormalizeJob(name)
    if normalized == '' then return nil end

    for configuredJob, enabled in pairs(allowedJobs or {}) do
        if enabled and NormalizeJob(configuredJob) == normalized then
            return configuredJob
        end
    end

    for configuredJob, aliases in pairs(Config.JobAliases or {}) do
        if allowedJobs[configuredJob] then
            for _, alias in ipairs(aliases or {}) do
                if NormalizeJob(alias) == normalized then
                    return configuredJob
                end
            end
        end
    end

    return nil
end

local function IsAuthorizedJob(jobName)
    if not jobName then return false end

    local effectiveJobs = {
        police = true,
        ems = true,
        ambulance = true,
    }

    for configuredJob, enabled in pairs(Config.Jobs or {}) do
        if enabled == true then
            effectiveJobs[configuredJob] = true
        end
    end

    return ResolveConfiguredJob(jobName, effectiveJobs) ~= nil
end

local function IsEligibleForDispatch(player)
    if not player then return false end
    local data = player.PlayerData
    if not data or not data.job then return false end
    if not IsAuthorizedJob(data.job.name) then return false end
    if Config.Dispatch.requireOnDuty and not data.job.onduty then return false end
    return true
end

local function GetEligiblePlayersForJob(jobName)
    local result = {}
    for _, src in ipairs(QBCore.Functions.GetPlayers()) do
        local player = GetPlayer(src)
        if player and IsEligibleForDispatch(player) and player.PlayerData.job.name == jobName and not ActiveDispatchBySource[src] then
            result[#result + 1] = src
        end
    end
    return result
end

local function RandomFromList(list)
    if not list or #list == 0 then return nil end
    return list[math.random(1, #list)]
end

local function CancelPatrol(patrolId, reason)
    local assignment = ActivePatrolById[patrolId]
    if not assignment then return end

    ActivePatrolById[patrolId] = nil
    ActivePatrolBySource[assignment.source] = nil
    TriggerClientEvent('hh:client:patrolCancelled', assignment.source, patrolId, reason or 'Patrol assignment expired.')
end

local function GetEligiblePlayersForPatrolJob(jobName)
    local result = {}
    for _, src in ipairs(QBCore.Functions.GetPlayers()) do
        local player = GetPlayer(src)
        if player
            and IsEligibleForDispatch(player)
            and player.PlayerData.job.name == jobName
            and not ActiveDispatchBySource[src]
            and not ActivePatrolBySource[src]
        then
            result[#result + 1] = src
        end
    end
    return result
end

local function AssignPatrolForJob(jobName)
    local routes = GetEffectivePatrolMissions()[jobName]
    if not routes or #routes == 0 then return end

    local eligible = GetEligiblePlayersForPatrolJob(jobName)
    if #eligible == 0 then return end

    local selectedSource = RandomFromList(eligible)
    local route = RandomFromList(routes)
    if not selectedSource or not route then return end

    PatrolIdCounter = PatrolIdCounter + 1
    local patrolId = ('hhpat_%s_%s'):format(os.time(), PatrolIdCounter)
    local assignment = {
        id = patrolId,
        source = selectedSource,
        job = jobName,
        name = route.name or 'Patrol Route',
        reward = tonumber(route.reward) or 0,
        points = route.points or {},
        createdAt = os.time(),
        timeoutSec = (Config.Patrol and Config.Patrol.assignmentTimeoutSec) or 2700,
    }

    ActivePatrolBySource[selectedSource] = assignment
    ActivePatrolById[patrolId] = assignment

    TriggerClientEvent('hh:client:assignedPatrol', selectedSource, {
        id = assignment.id,
        job = assignment.job,
        name = assignment.name,
        reward = assignment.reward,
        points = assignment.points,
    })

    SetTimeout((assignment.timeoutSec or 2700) * 1000, function()
        CancelPatrol(patrolId, 'Patrol assignment timed out.')
    end)
end

local function CancelDispatch(callId, reason)
    local assignment = ActiveDispatchById[callId]
    if not assignment then return end

    ActiveDispatchById[callId] = nil
    ActiveDispatchBySource[assignment.source] = nil
    TriggerClientEvent('hh:client:dispatchCancelled', assignment.source, callId, reason or 'Dispatch expired.')
end

local function AssignDispatch()
    if not Config.Dispatch.enabled then return end

    local dispatchCalls = GetEffectiveDispatchCalls()
    local jobs = {}
    for jobName, calls in pairs(dispatchCalls or {}) do
        if calls and #calls > 0 then
            local eligible = GetEligiblePlayersForJob(jobName)
            if #eligible > 0 then
                jobs[#jobs + 1] = {
                    name = jobName,
                    eligible = eligible,
                }
            end
        end
    end
    if #jobs == 0 then return end

    local selectedJobData = RandomFromList(jobs)
    if not selectedJobData then return end
    local selectedJob = selectedJobData.name
    local eligible = selectedJobData.eligible or {}

    local selectedSource = RandomFromList(eligible)
    local callTemplate = RandomFromList(dispatchCalls[selectedJob])
    if not selectedSource or not callTemplate then return end

    DispatchIdCounter = DispatchIdCounter + 1
    local callId = ('hhdisp_%s_%s'):format(os.time(), DispatchIdCounter)
    local location = vec3(callTemplate.location.x, callTemplate.location.y, callTemplate.location.z)

    local assignment = {
        id = callId,
        source = selectedSource,
        job = selectedJob,
        title = callTemplate.title or 'Incident',
        description = callTemplate.description or 'Respond to the marked location.',
        location = location,
        reward = tonumber(callTemplate.reward) or 0,
        createdAt = os.time(),
        timeoutSec = Config.Dispatch.assignmentTimeoutSec,
    }

    ActiveDispatchBySource[selectedSource] = assignment
    ActiveDispatchById[callId] = assignment

    TriggerClientEvent('hh:client:assignedDispatch', selectedSource, {
        id = assignment.id,
        job = assignment.job,
        title = assignment.title,
        description = assignment.description,
        location = assignment.location,
        reward = assignment.reward,
    })

    SetTimeout((Config.Dispatch.assignmentTimeoutSec or 600) * 1000, function()
        CancelDispatch(callId, 'Dispatch timed out.')
    end)
end

local function AssignDispatchToSource(src)
    if not src then return false, 'Invalid source.' end

    local player = GetPlayer(src)
    if not player then
        return false, 'Player not found.'
    end

    local data = player.PlayerData or {}
    local jobData = data.job or {}
    local effectiveJobs = {
        police = true,
        ems = true,
        ambulance = true,
    }
    for configuredJob, enabled in pairs(Config.Jobs or {}) do
        if enabled == true then
            effectiveJobs[configuredJob] = true
        end
    end

    local resolvedJob = ResolveConfiguredJob(jobData.name, effectiveJobs)
    if not resolvedJob then
        return false, ('Not authorized for dispatch (job: %s).'):format(tostring(jobData.name or 'unknown'))
    end
    if Config.Dispatch.requireOnDuty and not jobData.onduty then
        return false, 'You must be on duty to request dispatch.'
    end

    if ActiveDispatchBySource[src] then
        return false, 'You already have an active dispatch.'
    end

    local dispatchCalls = GetEffectiveDispatchCalls()
    local calls = dispatchCalls[resolvedJob]
    if not calls or #calls == 0 then
        return false, ('No dispatch calls configured for job: %s.'):format(tostring(resolvedJob))
    end

    local callTemplate = RandomFromList(calls)
    if not callTemplate then
        return false, 'No dispatch call available right now.'
    end

    DispatchIdCounter = DispatchIdCounter + 1
    local callId = ('hhdisp_%s_%s'):format(os.time(), DispatchIdCounter)
    local location = vec3(callTemplate.location.x, callTemplate.location.y, callTemplate.location.z)

    local assignment = {
        id = callId,
        source = src,
        job = resolvedJob,
        title = callTemplate.title or 'Incident',
        description = callTemplate.description or 'Respond to the marked location.',
        location = location,
        reward = tonumber(callTemplate.reward) or 0,
        createdAt = os.time(),
        timeoutSec = Config.Dispatch.assignmentTimeoutSec,
    }

    ActiveDispatchBySource[src] = assignment
    ActiveDispatchById[callId] = assignment

    TriggerClientEvent('hh:client:assignedDispatch', src, {
        id = assignment.id,
        job = assignment.job,
        title = assignment.title,
        description = assignment.description,
        location = assignment.location,
        reward = assignment.reward,
    })

    SetTimeout((Config.Dispatch.assignmentTimeoutSec or 600) * 1000, function()
        CancelDispatch(callId, 'Dispatch timed out.')
    end)

    return true
end

CreateThread(function()
    Wait(3000)
    while true do
        if Config.Dispatch.enabled then
            local minInterval = math.max(30, tonumber(Config.Dispatch.minIntervalSec) or 240)
            local maxInterval = math.max(minInterval, tonumber(Config.Dispatch.maxIntervalSec) or minInterval)
            local waitSec = math.random(minInterval, maxInterval)
            Wait(waitSec * 1000)
            AssignDispatch()
        else
            Wait(15000)
        end
    end
end)

CreateThread(function()
    Wait(5000)

    while true do
        local enabled = (Config.Patrol and Config.Patrol.enabled) == true
        if not enabled then
            Wait(15000)
        else
            local intervalSec = math.max(60, tonumber((Config.Patrol and Config.Patrol.intervalSec) or 1800) or 1800)
            Wait(intervalSec * 1000)

            -- Separate assignment rolls per configured patrol job (police/ems/ambulance/etc).
            for jobName, routes in pairs(GetEffectivePatrolMissions()) do
                if routes and #routes > 0 then
                    AssignPatrolForJob(jobName)
                end
            end
        end
    end
end)

RegisterNetEvent('hh:server:dispatchRejected', function(callId)
    local src = source
    local assignment = ActiveDispatchBySource[src]
    if not assignment then return end
    if callId and assignment.id ~= callId then return end

    CancelDispatch(assignment.id, 'Dispatch reassigned.')
end)

RegisterNetEvent('hh:server:requestDispatch', function()
    local src = source
    print(('[hh-ems-police][dispatch] request received from src=%s'):format(tostring(src)))
    Notify(src, 'Dispatch request received. Processing...', 'primary')

    local ok, reason
    local success, err = pcall(function()
        ok, reason = AssignDispatchToSource(src)
    end)

    if not success then
        local failMsg = ('Dispatch system error: %s'):format(tostring(err))
        print(('[hh-ems-police][dispatch][error] %s'):format(failMsg))
        Notify(src, failMsg, 'error')
        TriggerClientEvent('hh:client:dispatchRequestResult', src, false, failMsg)
        return
    end

    if not ok then
        Notify(src, reason or 'Dispatch request failed.', 'error')
        TriggerClientEvent('hh:client:dispatchRequestResult', src, false, reason or 'Dispatch request failed.')
        return
    end

    TriggerClientEvent('hh:client:dispatchRequestResult', src, true, 'Dispatch assigned.')
end)

RegisterNetEvent('hh:server:completeDispatch', function(callId)
    local src = source
    local assignment = ActiveDispatchBySource[src]
    if not assignment then
        Notify(src, 'No active dispatch assignment found.', 'error')
        return
    end

    if assignment.id ~= callId then
        Notify(src, 'Dispatch mismatch. Completion denied.', 'error')
        return
    end

    local player = GetPlayer(src)
    if not player then
        CancelDispatch(assignment.id, 'Unit unavailable.')
        return
    end

    if assignment.reward > 0 then
        player.Functions.AddMoney('bank', assignment.reward, ('hh-dispatch-%s'):format(assignment.job))
    end

    ActiveDispatchById[assignment.id] = nil
    ActiveDispatchBySource[src] = nil
    Notify(src, ('Dispatch complete. +$%s'):format(assignment.reward), 'success')
end)

RegisterNetEvent('hh:server:completePatrol', function(patrolId, reward, patrolName)
    local src = source
    local player = GetPlayer(src)
    if not player then return end

    local assignment = patrolId and ActivePatrolById[patrolId] or nil
    if assignment and assignment.source ~= src then
        Notify(src, 'Patrol assignment mismatch. Completion denied.', 'error')
        return
    end

    local amount
    local name

    if assignment then
        amount = math.floor(tonumber(assignment.reward) or 0)
        name = assignment.name or patrolName or 'Route'
        ActivePatrolById[assignment.id] = nil
        ActivePatrolBySource[src] = nil
    else
        -- Legacy fallback for older client payloads.
        amount = math.floor(tonumber(reward) or 0)
        name = patrolName or 'Route'
        amount = math.max(0, math.min(amount, 1500))
    end

    if amount > 0 then
        player.Functions.AddMoney('bank', amount, 'hh-manual-patrol')
    end
    Notify(src, ('Patrol complete: %s (+$%s)'):format(name, amount), 'success')
end)

RegisterNetEvent('hh:server:cancelPatrol', function(patrolId)
    local src = source
    local assignment = patrolId and ActivePatrolById[patrolId] or ActivePatrolBySource[src]
    if not assignment then return end
    if assignment.source ~= src then return end

    CancelPatrol(assignment.id, 'Patrol cancelled.')
end)

AddEventHandler('playerDropped', function()
    local src = source
    local assignment = ActiveDispatchBySource[src]
    if assignment then
        CancelDispatch(assignment.id, 'Assigned unit disconnected.')
    end

    local patrolAssignment = ActivePatrolBySource[src]
    if patrolAssignment then
        ActivePatrolById[patrolAssignment.id] = nil
        ActivePatrolBySource[src] = nil
    end
end)

RegisterNetEvent('hh:server:applyTourniquet', function()
    local src = source
    local player = GetPlayer(src)
    if not player then return end

    -- Hook your injury script here if desired.
    -- Example: TriggerClientEvent('hospital:client:ReduceBleed', src, Config.Tourniquet.bleedStopTimeSec)
    Notify(src, 'Tourniquet effect applied.', 'success')
end)

RegisterNetEvent('hh:server:entryToolUsed', function()
    local src = source
    -- Hook your lock/door script here.
    Notify(src, 'Entry tool used. Connect this to your lock system.', 'primary')
end)

local function RegisterUseable(itemName, clientEvent)
    if type(itemName) ~= 'string' or itemName == '' then
        print(('[hh-ems-police][warn] skipped useable registration (invalid item) for event %s'):format(tostring(clientEvent)))
        return
    end

    QBCore.Functions.CreateUseableItem(itemName, function(source, item)
        local player = GetPlayer(source)
        if not player or not item then return end
        TriggerClientEvent(clientEvent, source)
    end)
end

RegisterUseable((Config.Items and Config.Items.tourniquet) or 'tourniquet', 'hh:client:useTourniquet')
RegisterUseable((Config.Items and Config.Items.breaching_kit) or 'breaching_kit', 'hh:client:useBreachingKit')

local function RegisterShieldUseable(itemName)
    if type(itemName) ~= 'string' or itemName == '' then return end

    QBCore.Functions.CreateUseableItem(itemName, function(source, item)
        local player = GetPlayer(source)
        if not player or not item then return end
        TriggerClientEvent('hh:client:toggleShield', source)
    end)
end

local configuredShieldItem = tostring((Config.Items and Config.Items.riot_shield) or 'riot_shield')
RegisterShieldUseable(configuredShieldItem)

if configuredShieldItem ~= 'riot_shield' then
    RegisterShieldUseable('riot_shield')
end

RegisterUseable((Config.Items and Config.Items.cone) or 'traffic_cone', 'hh:client:placeCone')
RegisterUseable((Config.Items and Config.Items.barricade) or 'road_barrier', 'hh:client:placeBarrier')
RegisterUseable((Config.Items and Config.Items.caution_tape) or 'caution_tape', 'hh:client:placeCaution')












