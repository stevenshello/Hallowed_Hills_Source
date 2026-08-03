local QBCore = exports['qb-core']:GetCoreObject()

local isOpen = false
local PlayerData = {}

local function isPolice()
    local job = PlayerData.job and PlayerData.job.name
    return job and Config.OpenForJobs[job] == true
end

local function openMDT()
    if isOpen then return end
    if not isPolice() then
        QBCore.Functions.Notify('You are not authorized to use MDT.', 'error')
        return
    end

    isOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open' })
end

local function closeMDT()
    if not isOpen then return end
    isOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerData.job = job
end)

RegisterNetEvent('hallowed_mdt:client:martialLawHint', function(message, color)
    local text = tostring(message or 'MARTIAL LAW is now in effect. Follow emergency directives immediately.')
    local hintColor = tostring(color or '#8e44ad')
    TriggerEvent('chat:addMessage', {
        template = '<div style="padding:.6rem .8rem;background:rgba(10,10,10,.85);border-left:4px solid ' .. hintColor .. ';color:#fff;"><strong style="color:' .. hintColor .. ';">MARTIAL LAW ALERT</strong><br>{0}</div>',
        args = { text }
    })
end)

CreateThread(function()
    PlayerData = QBCore.Functions.GetPlayerData()
end)

RegisterCommand(Config.Command, function()
    openMDT()
end, false)

RegisterNUICallback('close', function(_, cb)
    closeMDT()
    cb({ ok = true })
end)

RegisterNUICallback('init', function(_, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:getDashboard', function(data)
        cb(data or { ok = false, message = 'No data returned.' })
    end)
end)

RegisterNUICallback('searchCitizen', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:searchCitizen', function(result)
        cb(result)
    end, data.query or '')
end)

RegisterNUICallback('searchPlate', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:searchPlate', function(result)
        cb(result)
    end, data.plate or '')
end)

RegisterNUICallback('searchRecords', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:searchRecords', function(result)
        cb(result)
    end, data.query or '')
end)

RegisterNUICallback('createWarrant', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:createWarrant', function(result)
        cb(result)
    end, data)
end)

RegisterNUICallback('resolveWarrant', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:resolveWarrant', function(result)
        cb(result)
    end, data.id)
end)

RegisterNUICallback('createBolo', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:createBolo', function(result)
        cb(result)
    end, data)
end)

RegisterNUICallback('createIncident', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:createIncident', function(result)
        cb(result)
    end, data)
end)

RegisterNUICallback('setAnnouncement', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:setAnnouncement', function(result)
        cb(result)
    end, data.text)
end)

RegisterNUICallback('setThreatLevel', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:setThreatLevel', function(result)
        cb(result)
    end, data.key)
end)

RegisterNUICallback('getOfficerTickets', function(_, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:getOfficerTickets', function(result)
        cb(result)
    end)
end)

RegisterNUICallback('createTicket', function(data, cb)
    QBCore.Functions.TriggerCallback('hallowed_mdt:server:createTicket', function(result)
        cb(result)
    end, data or {})
end)

local function runDojCallback(callbackName, cb, payload)
    if GetResourceState('hh_dojdoc_suite') ~= 'started' then
        cb({ ok = false, message = 'hh_dojdoc_suite is not started.' })
        return
    end

    QBCore.Functions.TriggerCallback(callbackName, function(result)
        cb(result or { ok = false, message = 'No response from DOJ/DOC callback.' })
    end, payload)
end

RegisterNUICallback('dojGetDashboard', function(_, cb)
    runDojCallback('hh-dojdoc:server:getDashboard', cb, {})
end)

RegisterNUICallback('dojListCases', function(data, cb)
    runDojCallback('hh-dojdoc:server:listCases', cb, data or {})
end)

RegisterNUICallback('dojGetCaseDetail', function(data, cb)
    runDojCallback('hh-dojdoc:server:getCaseDetail', cb, data and data.ref or '')
end)

RegisterNUICallback('dojCreateCase', function(data, cb)
    runDojCallback('hh-dojdoc:server:createCase', cb, data or {})
end)

RegisterNUICallback('dojUpdateCaseStatus', function(data, cb)
    runDojCallback('hh-dojdoc:server:updateCaseStatus', cb, data or {})
end)

RegisterNUICallback('dojAddCaseEvent', function(data, cb)
    runDojCallback('hh-dojdoc:server:addCaseEvent', cb, data or {})
end)

RegisterNUICallback('dojRequestWarrant', function(data, cb)
    runDojCallback('hh-dojdoc:server:requestWarrant', cb, data or {})
end)

RegisterNUICallback('dojReviewWarrantRequest', function(data, cb)
    runDojCallback('hh-dojdoc:server:reviewWarrantRequest', cb, data or {})
end)

RegisterNUICallback('dojServeWarrant', function(data, cb)
    runDojCallback('hh-dojdoc:server:serveWarrant', cb, data or {})
end)

RegisterNUICallback('dojSubmitEvidence', function(data, cb)
    runDojCallback('hh-dojdoc:server:submitEvidence', cb, data or {})
end)

RegisterNUICallback('dojTransferEvidence', function(data, cb)
    runDojCallback('hh-dojdoc:server:transferEvidence', cb, data or {})
end)

RegisterNUICallback('dojScheduleHearing', function(data, cb)
    runDojCallback('hh-dojdoc:server:scheduleHearing', cb, data or {})
end)

RegisterNUICallback('dojIntakeInmate', function(data, cb)
    runDojCallback('hh-dojdoc:server:intakeInmate', cb, data or {})
end)

RegisterNUICallback('dojReleaseInmate', function(data, cb)
    runDojCallback('hh-dojdoc:server:releaseInmate', cb, data or {})
end)

RegisterNUICallback('dojCreateProbation', function(data, cb)
    runDojCallback('hh-dojdoc:server:createProbation', cb, data or {})
end)

RegisterNUICallback('dojAddProbationViolation', function(data, cb)
    runDojCallback('hh-dojdoc:server:addProbationViolation', cb, data or {})
end)

RegisterNUICallback('dojCreateCivil', function(data, cb)
    runDojCallback('hh-dojdoc:server:createCivil', cb, data or {})
end)

RegisterNUICallback('dojCreatePleaDeal', function(data, cb)
    runDojCallback('hh-dojdoc:server:createPleaDeal', cb, data or {})
end)

RegisterNUICallback('dojUpdatePleaDealStatus', function(data, cb)
    runDojCallback('hh-dojdoc:server:updatePleaDealStatus', cb, data or {})
end)

RegisterNUICallback('dojSeizeAsset', function(data, cb)
    runDojCallback('hh-dojdoc:server:seizeAsset', cb, data or {})
end)

RegisterNUICallback('dojReleaseAsset', function(data, cb)
    runDojCallback('hh-dojdoc:server:releaseAsset', cb, data or {})
end)
