local QBCore = exports['qb-core']:GetCoreObject()
local DoorsConfig = (Config and Config.BikerDoors) or _G.HH_BikerDoorsConfig

if not DoorsConfig then
    DoorsConfig = {
        Enabled = true,
        RequiredJob = 'bikers',
        Doors = {
            { key = 'pawn_main', model = 'k4mb1_door_pawn_main', minGrade = 0, requiredJob = 'bikers' },
            { key = 'offdoor_247', model = 'v_ilev_247_offdorr', minGrade = 0, requiredJob = 'bikers' },
            { key = 'fib_door3', model = 'v_ilev_fib_door3', minGrade = 2, requiredJob = 'bikers' },
            { key = 'bk_safegate', model = 'v_ilev_bk_safegate', minGrade = 2, requiredJob = 'bikers' },
            { key = 'cf_officedoor', model = 'v_ilev_cf_officedoor', minGrade = 2, requiredJob = 'bikers' },
        }
    }
end

if not DoorsConfig.Enabled then
    return
end

local DoorStates = {}
local DoorDefs = {}

for _, door in ipairs(DoorsConfig.Doors or {}) do
    DoorDefs[door.key] = door
    DoorStates[door.key] = true -- default locked
end

local function notify(src, msg, msgType)
    TriggerClientEvent('QBCore:Notify', src, msg, msgType or 'error')
end

local function isAuthorized(player, doorDef)
    if not player or not doorDef then
        return false
    end

    local requiredJob = tostring(doorDef.requiredJob or DoorsConfig.RequiredJob or 'bikers')
    local job = player.PlayerData.job or {}
    if job.name ~= requiredJob then
        local jobLabel = requiredJob
        local sharedJob = QBCore and QBCore.Shared and QBCore.Shared.Jobs and QBCore.Shared.Jobs[requiredJob]
        if sharedJob and tostring(sharedJob.label or "") ~= "" then
            jobLabel = tostring(sharedJob.label)
        end
        return false, ('Only %s can control this door.'):format(jobLabel)
    end

    local grade = (((job.grade or {}).level) or 0)
    if grade < (doorDef.minGrade or 0) then
        return false, ('Job grade %d or higher is required for this door.'):format(doorDef.minGrade or 0)
    end

    return true
end

RegisterNetEvent('hallowed_hills:bikerdoors:server:requestStates', function()
    TriggerClientEvent('hallowed_hills:bikerdoors:client:syncStates', source, DoorStates)
end)

RegisterNetEvent('hallowed_hills:bikerdoors:server:toggle', function(doorKey)
    local src = source
    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local doorDef = DoorDefs[doorKey]
    if not doorDef then return end

    local allowed, denyMessage = isAuthorized(player, doorDef)
    if not allowed then
        notify(src, denyMessage or 'You cannot control this door.', 'error')
        return
    end

    local wasLocked = DoorStates[doorKey]
    if wasLocked == nil then
        wasLocked = true
    end

    local isNowLocked = not wasLocked
    DoorStates[doorKey] = isNowLocked

    TriggerClientEvent('hallowed_hills:bikerdoors:client:setState', -1, doorKey, isNowLocked)
    notify(src, isNowLocked and 'Door locked.' or 'Door unlocked.', 'success')
end)
