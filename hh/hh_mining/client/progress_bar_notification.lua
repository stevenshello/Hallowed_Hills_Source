-- Hallowed Hills Progress Bar Notification System
-- Shows live progress bar at bottom of screen during gathering/processing
-- Integrates with talent tree system for real-time updates

local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = {}
local IsGathering = false
local IsProcessing = false
local ActiveProcessingSession = nil
local CurrentProgress = {
    active = false,
    tree = nil,
    currentXP = 0,
    nextXP = 0,
    rank = 0,
    label = "",
    percentage = 0,
    hideAt = 0
}
local LastXPByTree = {}

-- Prefer these handlers over duplicates in client/main.lua
_G.HH_ProgressBarHandlersActive = true

-- Load translations
local Translations = {}
if LoadResourceFile then
    local file = LoadResourceFile('hh_core', 'locales/en.lua')
    if file then
        print("^2[Hallowed Hills Progress Bar]^7 Successfully loaded locales file")
        -- Create a new environment for the loaded chunk
        local env = {}
        setmetatable(env, {__index = _ENV})
        -- Load and execute the file in the new environment
        local chunk, err = load(file, nil, 't', env)
        if chunk then
            chunk()
            -- Copy the Translations table from the loaded environment
            if env.Translations then
                Translations = env.Translations
                print("^2[Hallowed Hills Progress Bar]^7 Translations loaded: " .. json.encode(Translations))
            else
                print("^1[Hallowed Hills Progress Bar]^7 No Translations table found in loaded file")
            end
        else
            print("^1[Hallowed Hills Progress Bar]^7 Error loading locales: " .. err)
        end
    else
        print("^1[Hallowed Hills Progress Bar]^7 Could not load locales file")
    end
end

-- Fallback Lang implementation if qb-locale is not available
if not Lang then
    Lang = {
        t = function(key, vars)
            if not Translations then return key end
            local str = Translations[key] or key
            if vars then
                for k,v in pairs(vars) do
                    str = str:gsub("{"..k.."}", tostring(v))
                end
            end
            return str
        end
    }
end

-- Fix Lang function call issue
local function safeLang(key, vars)
    if Lang and Lang.t then
        return Lang.t(key, vars)
    elseif Translations and Translations[key] then
        local str = Translations[key]
        if vars then
            for k,v in pairs(vars) do
                str = str:gsub("{"..k.."}", tostring(v))
            end
        end
        return str
    else
        return key
    end
end

local function updateXPDisplay(tree, currentXP, nextXP, rank, delta)
    if not tree then return end
    if delta == nil then
        local prev = LastXPByTree[tree]
        if prev == nil then
            prev = currentXP or 0
        end
        delta = (currentXP or 0) - prev
    end
    LastXPByTree[tree] = currentXP or 0

    CurrentProgress.active = true
    CurrentProgress.tree = tree
    CurrentProgress.currentXP = currentXP or 0
    CurrentProgress.nextXP = nextXP or 100
    CurrentProgress.rank = rank or 1
    CurrentProgress.percentage = math.min((CurrentProgress.currentXP / CurrentProgress.nextXP) * 100, 100)

    local treeLabel = getTreeLabel(tree)
    if delta and delta > 0 then
        CurrentProgress.label = string.format("%s XP +%d", treeLabel, delta)
    else
        CurrentProgress.label = treeLabel
    end
    CurrentProgress.hideAt = GetGameTimer() + 2500
end

local function requestTalentSnapshot(tree)
    if not tree then return end
    if not (QBCore and QBCore.Functions and QBCore.Functions.TriggerCallback) then return end

    QBCore.Functions.TriggerCallback('hd_talenttree:getData', function(data)
        if not data then return end
        local g = data.global or {}
        local currentXP = g.xp or (data.xp and data.xp[tree]) or 0
        local nextXP = g.nextXP or (data.nextXP and data.nextXP[tree]) or 100
        local rank = g.rank or (data.ranks and data.ranks[tree]) or 1
        updateXPDisplay(tree, currentXP, nextXP, rank)
    end)
end

local function getGatherScenario(resourceData)
    local tool = tostring(resourceData.requiredTool or ""):lower()
    local res = tostring(resourceData.resource or ""):lower()

    if tool:find("pickaxe", 1, true)
        or res:find("ore", 1, true)
        or res:find("metal", 1, true)
        or res:find("iron", 1, true)
        or res:find("coal", 1, true)
        or res:find("uranium", 1, true)
        or res:find("meteorite", 1, true)
        or res:find("ruby", 1, true)
        or res:find("diamond", 1, true) then
        return "WORLD_HUMAN_HAMMERING"
    end

    if tool:find("axe", 1, true)
        or res:find("timber", 1, true)
        or res:find("wood", 1, true)
        or res:find("lumber", 1, true)
        or res:find("rubber", 1, true) then
        return "WORLD_HUMAN_HAMMERING"
    end

    return "WORLD_HUMAN_GARDENER_PLANT"
end

-- Event Handlers
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerData = {}
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerData.job = JobInfo
end)

-- Talent Tree Integration Events
RegisterNetEvent('HH_talenttree:client:updateTalentData')
AddEventHandler('HH_talenttree:client:updateTalentData', function(data)
    if not data or not data.tree then return end
    
    local currentXP = data.currentXP or 0
    local nextXP = data.nextLevelInfo and data.nextLevelInfo.nextXP or 100
    local rank = data.level or 1
    updateXPDisplay(data.tree, currentXP, nextXP, rank, data.delta)
    
    -- Check for level up
    if data.levelUp then
        -- Level up animation
        TriggerEvent('hallowed_hills:levelUp', data.tree, data.level)
    end
end)

RegisterNetEvent('hallowed_hills:xpPulse')
AddEventHandler('hallowed_hills:xpPulse', function(tree)
    requestTalentSnapshot(tree)
end)

-- Also listen for the old event name for compatibility
RegisterNetEvent('hd_talenttree:updateXP')
AddEventHandler('hd_talenttree:updateXP', function(data)
    if not data or not data.tree then return end
    
    local g = data.global or {}
    local currentXP = g.xp or data.xp or 0
    local nextXP = g.nextXP or data.nextXP or 100
    local rank = g.rank or data.rank or 1
    updateXPDisplay(data.tree, currentXP, nextXP, rank, data.delta)
    
    -- Check for level up
    if data.levelUp then
        TriggerEvent('hallowed_hills:levelUp', data.tree, rank)
    end
end)

-- Level Up Event
RegisterNetEvent('hallowed_hills:levelUp')
AddEventHandler('hallowed_hills:levelUp', function(tree, rank)
    -- Show level up notification
    local treeLabel = getTreeLabel(tree)
    QBCore.Functions.Notify(safeLang('level_up', {rank = rank, tree = treeLabel}), 'success')
    
    -- Play level up sound
    PlaySoundFrontend(-1, "Level_Up", "DLC_Lowrider_Relay_Race_Sounds", 1)
end)

-- Start Progress Bar
function startProgressBar(tree, label)
    if CurrentProgress.active then return end
    
    CurrentProgress.active = true
    CurrentProgress.tree = tree
    CurrentProgress.label = label or getTreeLabel(tree)
    CurrentProgress.hideAt = 0
    
    -- Get current talent data from the server
    local currentData = GetPlayerTalentData(tree)
    
    if currentData then
        CurrentProgress.currentXP = currentData.currentXP or 0
        CurrentProgress.rank = currentData.rank or 1
        CurrentProgress.nextXP = currentData.nextXP or GetNextRankXP(tree, currentData.rank or 1)
        CurrentProgress.percentage = math.min((CurrentProgress.currentXP / CurrentProgress.nextXP) * 100, 100)
    else
        -- Fallback to defaults if no data available
        CurrentProgress.currentXP = 0
        CurrentProgress.rank = 1
        CurrentProgress.nextXP = GetNextRankXP(tree, 1)
        CurrentProgress.percentage = 0
    end
end

-- Stop Progress Bar
function stopProgressBar()
    CurrentProgress.active = false
    CurrentProgress.tree = nil
    CurrentProgress.label = ""
    CurrentProgress.currentXP = 0
    CurrentProgress.nextXP = 0
    CurrentProgress.rank = 0
    CurrentProgress.percentage = 0
    CurrentProgress.hideAt = 0
end

-- Get Tree Label
function getTreeLabel(treeKey)
    local trees = Config.Trees or {}
    if trees[treeKey] and trees[treeKey].label then
        return trees[treeKey].label
    end
    return treeKey
end

-- Get Player Talent Data from Server
function GetPlayerTalentData(tree)
    local cachedXP = LastXPByTree[tree]
    if cachedXP ~= nil then
        return {
            currentXP = cachedXP,
            rank = 1,
            nextXP = GetNextRankXP(tree, 1)
        }
    end

    return nil
end

-- Get Next Rank XP (client-side calculation)
function GetNextRankXP(tree, currentRank)
    -- Use the same calculation as the server
    local baseXP = 100
    local multiplier = 1.2
    
    -- Calculate XP needed for next rank
    local nextRank = (currentRank or 0) + 1
    local nextRankXP = math.floor(baseXP * (multiplier ^ (nextRank - 1)))
    
    return nextRankXP
end

-- Draw Progress Bar
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        
        if CurrentProgress.active then
            -- Draw background
            local x, y = 0.5, 0.95
            local width, height = 0.3, 0.04
            
            -- Background
            DrawRect(x, y, width, height, 0, 0, 0, 180)
            
            -- Border
            DrawRect(x, y, width + 0.01, height + 0.01, 50, 50, 50, 200)
            
            -- Progress bar
            local progressWidth = width * (CurrentProgress.percentage / 100)
            DrawRect(x - (width/2) + (progressWidth/2), y, progressWidth, height - 0.005, 77, 184, 255, 255)
            
            -- Text
            local textX = x
            local textY = y - 0.015
            
            -- Title
            SetTextFont(0)
            SetTextScale(0.45, 0.45)
            SetTextColour(255, 255, 255, 255)
            SetTextCentre(true)
            SetTextDropShadow(1, 1, 1, 1, 255)
            SetTextOutline()
            BeginTextCommandDisplayText("STRING")
            AddTextComponentSubstringPlayerName(CurrentProgress.label .. " - Rank " .. CurrentProgress.rank)
            EndTextCommandDisplayText(textX, textY)
            
            -- XP Info
            textY = y + 0.01
            SetTextScale(0.35, 0.35)
            BeginTextCommandDisplayText("STRING")
            AddTextComponentSubstringPlayerName(string.format("XP: %d / %d (%.1f%%)", 
                CurrentProgress.currentXP, CurrentProgress.nextXP, CurrentProgress.percentage))
            EndTextCommandDisplayText(textX, textY)
            
            -- Check if progress bar should auto-hide
            if CurrentProgress.percentage >= 100 then
                Citizen.Wait(2000) -- Show for 2 seconds after completion
                stopProgressBar()
            end

            if CurrentProgress.hideAt and CurrentProgress.hideAt > 0 and GetGameTimer() > CurrentProgress.hideAt then
                stopProgressBar()
            end
        end
    end
end)

-- Integration with Hallowed Hills Systems

-- Resource Gathering Integration
RegisterNetEvent('gc_gangs:doGatherAnimation')
AddEventHandler('gc_gangs:doGatherAnimation', function(resourceData, duration)
    if IsGathering then return end
    
    IsGathering = true
    
    -- Show notification
    QBCore.Functions.Notify(safeLang('gathering_resource', {resource = resourceData.resource}), 'primary')
    
    -- Play animation based on resource/tool type
    local scenario = getGatherScenario(resourceData or {})
    TaskStartScenarioInPlace(PlayerPedId(), scenario, 0, true)
    
    -- Keep animation short, even if total gather duration is long (e.g. 10-minute weed grow).
    local gatherTime = tonumber(duration) or math.random(5000, 10000)
    if gatherTime < 1000 then gatherTime = 1000 end
    local animTime = math.min(gatherTime, 10000)
    local remainingTime = gatherTime - animTime

    Wait(animTime)
    ClearPedTasks(PlayerPedId())

    if remainingTime > 0 then
        Wait(remainingTime)
    end
    
    TriggerServerEvent('gc_gangs:gatherCompleted', resourceData.name)
    IsGathering = false
end)

local function toProcessingVec3(point)
    if type(point) ~= "table" then
        return nil
    end
    if point.x and point.y and point.z then
        return vector3(point.x, point.y, point.z)
    end
    return nil
end

local function releaseInventoryBusyFlags()
    if LocalPlayer and LocalPlayer.state then
        if LocalPlayer.state.inv_busy then
            LocalPlayer.state:set('inv_busy', false, true)
        end
        if LocalPlayer.state.invBusy then
            LocalPlayer.state:set('invBusy', false, true)
        end
    end
    TriggerEvent('inventory:client:busy:status', false)
end

-- Processing System Integration
RegisterNetEvent('gc_gangs:startProcessing')
AddEventHandler('gc_gangs:startProcessing', function(processType, processingTime, zoneName, anchorCoords, cancelDistance)
    if IsProcessing then return end
    
    IsProcessing = true
    local session = {
        zoneName = tostring(zoneName or ""),
        canceled = false,
        cancelSent = false
    }
    ActiveProcessingSession = session

    releaseInventoryBusyFlags()
    CreateThread(function()
        while IsProcessing and ActiveProcessingSession == session do
            releaseInventoryBusyFlags()
            Wait(200)
        end
        releaseInventoryBusyFlags()
    end)
    
    -- Show notification
    QBCore.Functions.Notify(safeLang('processing_started', {item = processType}), 'primary')

    local anchor = toProcessingVec3(anchorCoords)
    local maxDistance = math.max(1.0, tonumber(cancelDistance) or tonumber(Config and Config.ProcessingCancelDistance) or 35.0)
    if anchor then
        CreateThread(function()
            while IsProcessing and ActiveProcessingSession == session do
                local ped = PlayerPedId()
                if ped and DoesEntityExist(ped) then
                    local dist = #(GetEntityCoords(ped) - anchor)
                    if dist > maxDistance then
                        session.canceled = true
                        if not session.cancelSent then
                            session.cancelSent = true
                            TriggerEvent('progressbar:client:cancel')
                            TriggerServerEvent('gc_gangs:processCancelled', zoneName, 'distance_limit')
                            QBCore.Functions.Notify('You moved too far from the processor. Inputs were returned.', 'error')
                        end
                        break
                    end
                end
                Wait(250)
            end
        end)
    end
    
    -- Start progress bar
    QBCore.Functions.Progressbar("processing", safeLang('processing_started', {item = processType}), processingTime, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success
        if not session.canceled then
            TriggerServerEvent('gc_gangs:processCompleted', zoneName)
        end
        releaseInventoryBusyFlags()
        if ActiveProcessingSession == session then
            ActiveProcessingSession = nil
        end
        IsProcessing = false
    end, function()
        -- Cancelled
        if not session.cancelSent then
            session.cancelSent = true
            TriggerServerEvent('gc_gangs:processCancelled', zoneName, 'client_cancel')
            QBCore.Functions.Notify(safeLang('processing_failed'), 'error')
        end
        releaseInventoryBusyFlags()
        if ActiveProcessingSession == session then
            ActiveProcessingSession = nil
        end
        IsProcessing = false
    end)
end)

-- Resource to Tree Mapping
function getTreeForResource(resource)
    -- Map resources to talent trees
    local resourceMap = {
        ["wood"] = "civilian",
        ["stone"] = "civilian", 
        ["iron"] = "civilian",
        ["gold"] = "civilian",
        ["weed"] = "illegal",
        ["cocaine"] = "illegal",
        ["meth"] = "illegal",
        ["heroin"] = "illegal"
    }
    
    return resourceMap[resource] or "civilian"
end

function getTreeForProcessing(processType)
    -- Map processing types to talent trees
    local processMap = {
        ["wood_processing"] = "civilian",
        ["stone_processing"] = "civilian",
        ["iron_processing"] = "civilian",
        ["gold_processing"] = "civilian",
        ["weed_processing"] = "illegal",
        ["cocaine_processing"] = "illegal",
        ["meth_processing"] = "illegal",
        ["heroin_processing"] = "illegal"
    }
    
    return processMap[processType] or "civilian"
end

-- Export functions for other scripts
exports('startProgressBar', startProgressBar)
exports('stopProgressBar', stopProgressBar)
exports('getCurrentProgress', function() return CurrentProgress end)
