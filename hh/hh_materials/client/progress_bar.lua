-- Hallowed Hills 
-- Client-side implementation for gathering and processing progress bars

local QBCore = exports['qb-core']:GetCoreObject()
local isProcessing = false
local currentProgress = 0
local maxProgress = 100
local progressType = nil -- "gathering" or "processing"
local progressLabel = ""
local progressColor = {r = 0, g = 255, b = 0} -- Default green

-- Function to start progress bar
function StartProgressBar(type, label, duration, color)
    if isProcessing then return end
    
    isProcessing = true
    progressType = type
    progressLabel = label
    progressColor = color or {r = 0, g = 255, b = 0}
    currentProgress = 0
    maxProgress = duration
    
    -- Show progress bar
    SendNUIMessage({
        action = 'showProgressBar',
        type = type,
        label = label,
        color = progressColor
    })
    
    -- Start progress update loop
    Citizen.CreateThread(function()
        local startTime = GetGameTimer()
        while isProcessing do
            local currentTime = GetGameTimer()
            local elapsed = currentTime - startTime
            currentProgress = math.min(elapsed, maxProgress)
            
            -- Update NUI progress
            SendNUIMessage({
                action = 'updateProgress',
                progress = currentProgress,
                max = maxProgress
            })
            
            Citizen.Wait(16) -- ~60 FPS
            
            if currentProgress >= maxProgress then
                StopProgressBar()
            end
        end
    end)
end

-- Function to stop progress bar
function StopProgressBar()
    if not isProcessing then return end
    
    isProcessing = false
    progressType = nil
    progressLabel = ""
    
    -- Hide progress bar
    SendNUIMessage({
        action = 'hideProgressBar'
    })
end

-- Function to update progress bar during processing
function UpdateProgressBar(current, max)
    if not isProcessing then return end
    
    currentProgress = current
    maxProgress = max
    
    -- Update NUI progress
    SendNUIMessage({
        action = 'updateProgress',
        progress = currentProgress,
        max = maxProgress
    })
end

-- Event handlers for gathering and processing
RegisterNetEvent('HH_talenttree:client:startGatheringProgress')
AddEventHandler('HH_talenttree:client:startGatheringProgress', function(label, duration)
    local color = {r = 0, g = 255, b = 0} -- Green for gathering
    StartProgressBar('gathering', label or 'Gathering Resources', duration, color)
end)

RegisterNetEvent('HH_talenttree:client:startProcessingProgress')
AddEventHandler('HH_talenttree:client:startProcessingProgress', function(label, duration)
    local color = {r = 0, g = 128, b = 255} -- Blue for processing
    StartProgressBar('processing', label or 'Processing Items', duration, color)
end)

RegisterNetEvent('HH_talenttree:client:stopProgress')
AddEventHandler('HH_talenttree:client:stopProgress', function()
    StopProgressBar()
end)

RegisterNetEvent('HH_talenttree:client:updateProcessingProgress')
AddEventHandler('HH_talenttree:client:updateProcessingProgress', function(current, max)
    UpdateProgressBar(current, max)
end)

-- Handle ESC key to cancel progress
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        
        if isProcessing then
            if IsControlJustPressed(0, 177) then -- ESC key
                StopProgressBar()
                QBCore.Functions.Notify('Process cancelled', 'error')
            end
        end
    end
end)

-- Handle game state changes to cancel progress
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(1000)
        
        if isProcessing then
            -- Cancel if player dies
            if IsEntityDead(PlayerPedId()) then
                StopProgressBar()
                QBCore.Functions.Notify('Process cancelled due to death', 'error')
            end
            
            -- Cancel if player gets too far from processing area
            -- This would need to be implemented based on your specific gathering/processing locations
        end
    end
end)

-- Export functions for other scripts to use
exports('StartProgressBar', StartProgressBar)
exports('StopProgressBar', StopProgressBar)
exports('UpdateProgressBar', UpdateProgressBar)