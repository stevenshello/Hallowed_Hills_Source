local QBCore = exports['qb-core']:GetCoreObject()

local isUVActive = false
local isPolice = false

local function refreshPoliceState()
    local playerData = QBCore.Functions.GetPlayerData()
    local jobName = playerData and playerData.job and playerData.job.name or nil
    isPolice = jobName and Config.PoliceJobs[jobName] == true or false

    if not isPolice and isUVActive then
        isUVActive = false
        TriggerServerEvent('HH-evidence-bags:server:clearUVState')
    end
end

CreateThread(function()
    Wait(1000)
    refreshPoliceState()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    refreshPoliceState()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    isPolice = job and job.name and Config.PoliceJobs[job.name] == true or false
    if not isPolice and isUVActive then
        isUVActive = false
        TriggerServerEvent('HH-evidence-bags:server:clearUVState')
    end
end)

RegisterNetEvent('HH-evidence-bags:client:setUVState', function(state)
    refreshPoliceState()

    if not isPolice then
        isUVActive = false
        TriggerEvent('QBCore:Notify', 'Only law enforcement can use UV scan', 'error')
        return
    end

    isUVActive = state == true
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    if isUVActive then
        TriggerServerEvent('HH-evidence-bags:server:clearUVState')
    end
end)

local function StartUVScanning()
    if isPolice then
        isUVActive = true
    end
end

local function StopUVScanning()
    isUVActive = false
end

exports('IsUVActive', function()
    return isUVActive
end)

exports('IsPoliceEvidenceViewer', function()
    return isPolice
end)

exports('CanSeeEvidenceBags', function()
    return isPolice and isUVActive
end)

exports('StartUVScanning', StartUVScanning)
exports('StopUVScanning', StopUVScanning)
