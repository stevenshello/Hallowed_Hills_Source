if Config.Framework == "QB" then
    QBCore = exports['qb-core']:GetCoreObject()
elseif Config.Framework == "QBX" then
    -- 
elseif Config.Framework == "ESX" then
    -- 
end

-- Server-side drug effects management
local activeEffects = {}
local cooldowns = {}
local drugLevels = {} -- Track drug levels for each player
local effectInstanceCounter = 0

local function DebugLog(fmt, ...)
    if Config and Config.Debug then
        print(("[drug_effects_mod] DEBUG: " .. tostring(fmt)):format(...))
    end
end

-- Utility functions
local function GetPlayerFromId(source)
    if Config.Framework == "QB" then
        return QBCore.Functions.GetPlayer(source)
    elseif Config.Framework == "QBX" then
        return exports.qbx_core:GetPlayer(source)
    elseif Config.Framework == "ESX" then
        return ESX.GetPlayerFromId(source)
    end
    return nil
end

local function HasItem(playerId, itemName)
    if Config.Framework == "QB" then
        local Player = QBCore.Functions.GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(itemName)
            return item and item.amount > 0
        end
    elseif Config.Framework == "QBX" then
        local Player = exports.qbx_core:GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(itemName)
            return item and item.amount > 0
        end
    elseif Config.Framework == "ESX" then
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            local item = xPlayer.getInventoryItem(itemName)
            return item and item.count > 0
        end
    end
    return false
end

local function RemoveItem(playerId, itemName, amount)
    if Config.Framework == "QB" then
        local Player = QBCore.Functions.GetPlayer(playerId)
        if Player then
            Player.Functions.RemoveItem(itemName, amount or 1)
        end
    elseif Config.Framework == "QBX" then
        local Player = exports.qbx_core:GetPlayer(playerId)
        if Player then
            Player.Functions.RemoveItem(itemName, amount or 1)
        end
    elseif Config.Framework == "ESX" then
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            xPlayer.removeInventoryItem(itemName, amount or 1)
        end
    end
end

local function GetLastUseTime(playerId, drugName)
    if Config.Framework == "QB" then
        local Player = QBCore.Functions.GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(drugName)
            if item and item.metadata and item.metadata.lastUseTime then
                return item.metadata.lastUseTime
            end
        end
    elseif Config.Framework == "QBX" then
        local Player = exports.qbx_core:GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(drugName)
            if item and item.metadata and item.metadata.lastUseTime then
                return item.metadata.lastUseTime
            end
        end
    elseif Config.Framework == "ESX" then
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            local item = xPlayer.getInventoryItem(drugName)
            if item and item.metadata and item.metadata.lastUseTime then
                return item.metadata.lastUseTime
            end
        end
    end
    return nil
end

local function SetLastUseTime(playerId, drugName, time)
    if Config.Framework == "QB" then
        local Player = QBCore.Functions.GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(drugName)
            if item then
                item.metadata.lastUseTime = time
                Player.Functions.SetItemMetadata(drugName, item.metadata)
            end
        end
    elseif Config.Framework == "QBX" then
        local Player = exports.qbx_core:GetPlayer(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(drugName)
            if item then
                item.metadata.lastUseTime = time
                exports.ox_inventory:SetItemMetadata(playerId, drugName, item.metadata)
            end
        end
    elseif Config.Framework == "ESX" then
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            local item = xPlayer.getInventoryItem(drugName)
            if item and item.metadata then
                item.metadata.lastUseTime = time
                xPlayer.setInventoryItem(drugName, item.count, false, item.metadata)
            end
        end
    end
end

-- Check if player is already under drug effects
local function IsPlayerUnderEffects(playerId)
    return activeEffects[playerId] and activeEffects[playerId].active
end

-- Check cooldown status
local function IsPlayerInCooldown(playerId, drugName)
    local drugData = Config.Drugs[drugName]
    if not drugData then return false end
    
    local lastUseTime = GetLastUseTime(playerId, drugName)
    if lastUseTime then
        local timeSinceLastUse = GetGameTimer() - lastUseTime
        return timeSinceLastUse < drugData.cooldown
    end
    return false
end

-- Drug level management functions
local function GetDrugLevelName(level)
    local thresholds = Config.DrugLevels.levelThresholds
    
    if level >= thresholds.extreme then
        return "Extreme"
    elseif level >= thresholds.high then
        return "High"
    elseif level >= thresholds.medium then
        return "Medium"
    elseif level >= thresholds.low then
        return "Low"
    else
        return "None"
    end
end

local function GetPlayerDrugLevel(playerId)
    -- Initialize drug level if not exists
    if not drugLevels[playerId] then
        drugLevels[playerId] = 0
    end
    return drugLevels[playerId]
end

local function SetPlayerDrugLevel(playerId, level)
    drugLevels[playerId] = math.max(0, math.min(level, Config.DrugLevels.maxLevel))
end

local function AddToPlayerDrugLevel(playerId, amount)
    local currentLevel = GetPlayerDrugLevel(playerId)
    SetPlayerDrugLevel(playerId, currentLevel + amount)
end

local function DecayPlayerDrugLevel(playerId)
    if not Config.DrugLevels.enabled then return end
    
    local currentLevel = GetPlayerDrugLevel(playerId)
    if currentLevel > 0 then
        local newLevel = math.max(0, currentLevel - Config.DrugLevels.decayRate)
        SetPlayerDrugLevel(playerId, newLevel)
        
        -- Send level update to client for hint-based notifications
        TriggerClientEvent('drug_effects:client:updateDrugLevel', playerId, newLevel)
        
        -- Notify player of level changes using hint-based notifications
        if newLevel > 0 and newLevel % 25 < Config.DrugLevels.decayRate then
            local levelName = GetDrugLevelName(newLevel)
            -- Use hint-based notification instead of regular notification
            TriggerClientEvent('QBCore:Notify', playerId, string.format("Drug level: %d%% (%s influence)", newLevel, levelName), "inform")
        end
    end
end

-- Start drug effects
local function StartDrugEffects(playerId, drugName, options)
    options = type(options) == "table" and options or {}
    local bridgeMode = options.bridge == true
    local allowRefresh = options.allowRefresh == true or bridgeMode
    local skipInventory = options.skipInventory == true or bridgeMode
    local skipCooldown = options.skipCooldown == true or bridgeMode
    local silent = options.silent == true

    local drugData = Config.Drugs[drugName]
    if not drugData then
        DebugLog("StartDrugEffects fail: unknown drug=%s src=%s", tostring(drugName), tostring(playerId))
        return false
    end

    DebugLog(
        "StartDrugEffects request src=%s drug=%s bridge=%s refresh=%s skipInv=%s skipCd=%s silent=%s",
        tostring(playerId),
        tostring(drugName),
        tostring(bridgeMode),
        tostring(allowRefresh),
        tostring(skipInventory),
        tostring(skipCooldown),
        tostring(silent)
    )
    
    -- Check if player has the drug
    if not skipInventory and not HasItem(playerId, drugName) then
        if not silent then
            TriggerClientEvent('QBCore:Notify', playerId, Locales["no_drugs_found"], "error")
        end
        DebugLog("StartDrugEffects fail: no item src=%s drug=%s", tostring(playerId), tostring(drugName))
        return false
    end
    
    -- Check if already under effects
    if IsPlayerUnderEffects(playerId) then
        if not allowRefresh then
            if not silent then
                TriggerClientEvent('QBCore:Notify', playerId, Locales["effects_already_active"], "error")
            end
            DebugLog("StartDrugEffects blocked (already active) src=%s drug=%s", tostring(playerId), tostring(drugName))
            return false
        end
        DebugLog(
            "StartDrugEffects refresh accepted src=%s oldDrug=%s newDrug=%s",
            tostring(playerId),
            tostring(activeEffects[playerId] and activeEffects[playerId].drugName or "none"),
            tostring(drugName)
        )
    end
    
    -- Check cooldown
    if not skipCooldown and IsPlayerInCooldown(playerId, drugName) then
        local lastUseTime = GetLastUseTime(playerId, drugName)
        local remainingCooldown = math.ceil((drugData.cooldown - (GetGameTimer() - lastUseTime)) / 1000)
        if not silent then
            TriggerClientEvent('QBCore:Notify', playerId, string.format(Locales["cooldown_remaining"], remainingCooldown), "error")
        end
        DebugLog("StartDrugEffects blocked (cooldown) src=%s drug=%s remain=%s", tostring(playerId), tostring(drugName), tostring(remainingCooldown))
        return false
    end
    
    -- Remove the drug from inventory
    if not skipInventory then
        RemoveItem(playerId, drugName, 1)
    end
    
    -- Set last use time (only if metadata exists)
    if not skipCooldown then
        local Player = GetPlayerFromId(playerId)
        if Player then
            local item = Player.Functions.GetItemByName(drugName)
            if item and item.metadata then
                SetLastUseTime(playerId, drugName, GetGameTimer())
            end
        end
    end
    
    effectInstanceCounter = effectInstanceCounter + 1
    local effectId = effectInstanceCounter

    -- Mark player as under effects
    activeEffects[playerId] = {
        active = true,
        drugName = drugName,
        startTime = GetGameTimer(),
        effects = drugData.effects,
        effectId = effectId
    }
    DebugLog("StartDrugEffects active src=%s effectId=%s drug=%s", tostring(playerId), tostring(effectId), tostring(drugName))
    
    -- Set initial drug level
    if Config.DrugLevels.enabled then
        SetPlayerDrugLevel(playerId, Config.DrugLevels.maxLevel)
        -- Show drug level notification to the player
        if not silent then
            TriggerClientEvent('QBCore:Notify', playerId, string.format("Drug level: %d%% (Extreme influence)", Config.DrugLevels.maxLevel), "success")
        end
    end
    
    -- Notify client to start effects
    local clientConfig = {}
    for key, value in pairs(drugData) do
        clientConfig[key] = value
    end
    clientConfig._bridgeRefresh = allowRefresh
    clientConfig._silent = silent
    clientConfig._effectId = effectId
    TriggerClientEvent('drug_effects:client:startEffects', playerId, drugName, clientConfig)
    
    -- Schedule effect end using the configured duration for this drug.
    Citizen.SetTimeout(drugData.duration, function()
        if activeEffects[playerId] and activeEffects[playerId].active and activeEffects[playerId].effectId == effectId then
            activeEffects[playerId].active = false
            activeEffects[playerId] = nil
            TriggerClientEvent('drug_effects:client:endEffects', playerId)
        else
            DebugLog("StartDrugEffects end-timeout stale src=%s effectId=%s", tostring(playerId), tostring(effectId))
        end
    end)
    
    -- Schedule side effects to start when the configured effect duration ends.
    if Config.EnableSideEffects then
        Citizen.SetTimeout(drugData.duration, function()
            local drugData = Config.Drugs[drugName]
            if drugData and activeEffects[playerId] and activeEffects[playerId].effectId == effectId then
                if not silent then
                    TriggerClientEvent('QBCore:Notify', playerId, Locales["crash_starting"], "error")
                end
                Citizen.SetTimeout(drugData.side_effects.crash_duration, function()
                    if not silent then
                        TriggerClientEvent('QBCore:Notify', playerId, Locales["crash_ending"], "inform")
                    end
                end)
            else
                DebugLog("StartDrugEffects crash-timeout stale src=%s effectId=%s", tostring(playerId), tostring(effectId))
            end
        end)
    end
    
    -- Start drug level decay timer
    if Config.DrugLevels.enabled then
        Citizen.CreateThread(function()
            while activeEffects[playerId] and activeEffects[playerId].active and activeEffects[playerId].effectId == effectId do
                DecayPlayerDrugLevel(playerId)
                Citizen.Wait(1000) -- Decay every second
            end
        end)
    end
    
    return true
end

-- End drug effects
local function EndDrugEffects(playerId)
    if not activeEffects[playerId] or not activeEffects[playerId].active then return end
    
    activeEffects[playerId].active = false
    activeEffects[playerId] = nil
    
    TriggerClientEvent('drug_effects:client:endEffects', playerId)
end

-- Start crash effects (side effects)
local function StartCrashEffects(playerId, drugName)
    if not Config.EnableSideEffects then return end
    
    local drugData = Config.Drugs[drugName]
    if not drugData then return end
    
    TriggerClientEvent('QBCore:Notify', playerId, Locales["crash_starting"], "error")
    
    -- Schedule crash end
    Citizen.SetTimeout(drugData.side_effects.crash_duration, function()
        EndCrashEffects(playerId)
    end)
end

-- End crash effects
local function EndCrashEffects(playerId)
    TriggerClientEvent('QBCore:Notify', playerId, Locales["crash_ending"], "inform")
end

-- Start overdose
local function StartOverdose(playerId, drugName)
    if activeEffects[playerId] and activeEffects[playerId].overdosing then return end
    
    TriggerClientEvent('QBCore:Notify', playerId, Locales["overdose_warning"], "error")
    TriggerClientEvent('QBCore:Notify', playerId, Locales["overdose_active"], "error")
    
    -- Mark as overdosing
    if not activeEffects[playerId] then
        activeEffects[playerId] = {}
    end
    activeEffects[playerId].overdosing = true
    
    TriggerClientEvent('drug_effects:client:startOverdose', playerId, drugName, Config.OverdoseEffects)
    
    -- Schedule overdose end
    Citizen.SetTimeout(Config.OverdoseDuration, function()
        EndOverdose(playerId)
    end)
end

-- End overdose
local function EndOverdose(playerId)
    if not activeEffects[playerId] or not activeEffects[playerId].overdosing then return end
    
    activeEffects[playerId].overdosing = false
    
    TriggerClientEvent('QBCore:Notify', playerId, Locales["overdose_recovering"], "success")
    TriggerClientEvent('drug_effects:client:endOverdose', playerId)
end

-- Check for overdose chance
local function CheckOverdoseChance(playerId, drugName)
    if not Config.EnableOverdose then return false end
    
    -- Check if player has recently used multiple drugs
    local recentUses = 0
    local currentTime = GetGameTimer()
    
    for _, drug in pairs(Config.Drugs) do
        local lastUse = GetLastUseTime(playerId, drug.name:lower())
        if lastUse and (currentTime - lastUse) < 600000 then -- Within 10 minutes
            recentUses = recentUses + 1
        end
    end
    
    -- Increase overdose chance based on recent drug use
    local overdoseChance = Config.OverdoseChance
    if recentUses >= 2 then
        overdoseChance = overdoseChance * 2
    elseif recentUses >= 3 then
        overdoseChance = overdoseChance * 3
    end
    
    return math.random() < overdoseChance
end

-- Check job function for BS-Breathalyzer integration
local function checkJob(src)
    if Config.Framework == "QB" then
        local PlayerJob = QBCore.Functions.GetPlayer(src).PlayerData.job.name
        return Config.WhitelistedJobs and Config.WhitelistedJobs[PlayerJob]
    elseif Config.Framework == "QBX" then
        local PlayerJob = exports.qbx_core:GetPlayer(src).PlayerData.job.name
        return Config.WhitelistedJobs and Config.WhitelistedJobs[PlayerJob]
    elseif Config.Framework == "ESX" then
        local PlayerJob = ESX.GetPlayerFromId(src).job.name
        return Config.WhitelistedJobs and Config.WhitelistedJobs[PlayerJob]
    end
    return false
end

-- Debug function to check job status
local function debugJobCheck(src)
    if Config.Framework == "QB" then
        local Player = QBCore.Functions.GetPlayer(src)
        if Player then
            local jobName = Player.PlayerData.job.name
            local jobGrade = Player.PlayerData.job.grade.level
            print(string.format("DEBUG: Player %s has job: %s (grade: %s)", src, jobName, jobGrade))
            print(string.format("DEBUG: Whitelisted jobs: %s", json.encode(Config.WhitelistedJobs)))
            print(string.format("DEBUG: Job check result: %s", Config.WhitelistedJobs and Config.WhitelistedJobs[jobName] and "true" or "false"))
        end
    end
end

-- Comprehensive debugging function
local function DebugAllSystems()
    print("=== COMPREHENSIVE DRUG EFFECTS DEBUG ===")
    print(string.format("DEBUG: Total active effects: %d", #activeEffects))
    print(string.format("DEBUG: Total drug levels tracked: %d", #drugLevels))
    
    -- Debug active effects
    for playerId, effectData in pairs(activeEffects) do
        print(string.format("DEBUG: Player %s - Active: %s, Drug: %s, StartTime: %s", 
            playerId, 
            effectData.active and "true" or "false",
            effectData.drugName or "none",
            effectData.startTime or "none"))
    end
    
    -- Debug drug levels
    for playerId, level in pairs(drugLevels) do
        print(string.format("DEBUG: Player %s - Drug Level: %d%%", playerId, level))
    end
    
    -- Debug connected players

    print(string.format("DEBUG: Total connected players: %d", #allPlayers))
    for _, playerId in ipairs(allPlayers) do
        print(string.format("DEBUG: Player ID: %d", playerId))
    end
end

-- Debug specific player
local function DebugPlayer(playerId)
    print(string.format("=== DEBUG PLAYER %s ===", playerId))
    
    -- Check active effects
    local activeEffect = activeEffects[playerId]
    if activeEffect then
        print(string.format("DEBUG: Active Effect - Active: %s, Drug: %s, StartTime: %s", 
            activeEffect.active and "true" or "false",
            activeEffect.drugName or "none",
            activeEffect.startTime or "none"))
    else
        print("DEBUG: No active effect found")
    end
    
    -- Check drug level
    local drugLevel = GetPlayerDrugLevel(playerId)
    print(string.format("DEBUG: Drug Level: %d%%", drugLevel))
    
    -- Check if player exists
    local Player = GetPlayerFromId(playerId)
    if Player then
        print(string.format("DEBUG: Player exists - Name: %s", Player.PlayerData.name))
    else
        print("DEBUG: Player not found")
    end
end

local function IsPuffPassManagedItem(itemName)
    local key = tostring(itemName or ""):lower()
    if key == "" then return false end
    if key == "joint" or key:sub(1, 6) == "joint_" then return true end
    if key:sub(1, 12) == "laced_joint_" then return true end
    if key:sub(1, 12) == "laced_cigar_" then return true end
    if key:sub(-6) == "_joint" then return true end
    return false
end

local function ShouldSkipUseableRegistration(itemName)
    local pickleStarted = (GetResourceState("pickle_consumables-1.0.3") == "started") or (GetResourceState("pickle_consumables") == "started")
    if not pickleStarted then
        return false
    end
    return IsPuffPassManagedItem(itemName)
end

-- Register useable items for QBCore consumable system
Citizen.CreateThread(function()
    Citizen.Wait(2000) -- Wait for QBCore to load
    
    if Config.Framework == "QB" then
        if QBCore then
            for drugName, drugData in pairs(Config.Drugs) do
                if ShouldSkipUseableRegistration(drugName) then
                    goto continue_qb_useable
                end
                QBCore.Functions.CreateUseableItem(drugName, function(source, item)
                    -- Call the drug use handler directly (server-side function)
                    local playerId = source
                    local drugData = Config.Drugs[drugName]
                    if not drugData then
                        TriggerClientEvent('QBCore:Notify', source, Locales["drug_not_found"], "error")
                        return
                    end
                    
                    -- Check for overdose
                    if CheckOverdoseChance(playerId, drugName) then
                        StartOverdose(playerId, drugName)
                        return
                    end
                    
                    -- Start normal drug effects
                    local success = StartDrugEffects(playerId, drugName)
                    if success then
                        TriggerClientEvent('QBCore:Notify', source, string.format(Locales["item_used"], drugData.name), "success")
                    end
                end)
                ::continue_qb_useable::
            end
            
            -- Register drug test kit item
            QBCore.Functions.CreateUseableItem('drugtestkit', function(source, item)
                local playerId = source
                if checkJob(playerId) then
                    TriggerClientEvent('drug_effects:client:openDrugTestKit', playerId)
                else
                    QBCore.Functions.Notify(playerId, Locale("donthavejob"))
                end
            end)
        end
    elseif Config.Framework == "QBX" then
        if exports.qbx_core then
            for drugName, drugData in pairs(Config.Drugs) do
                if ShouldSkipUseableRegistration(drugName) then
                    goto continue_qbx_useable
                end
                exports.qbx_core:CreateUseableItem(drugName, function(source, item)
                    -- Call the drug use handler directly (server-side function)
                    local playerId = source
                    local drugData = Config.Drugs[drugName]
                    if not drugData then
                        TriggerClientEvent('QBCore:Notify', source, Locales["drug_not_found"], "error")
                        return
                    end
                    
                    -- Check for overdose
                    if CheckOverdoseChance(playerId, drugName) then
                        StartOverdose(playerId, drugName)
                        return
                    end
                    
                    -- Start normal drug effects
                    local success = StartDrugEffects(playerId, drugName)
                    if success then
                        TriggerClientEvent('QBCore:Notify', source, string.format(Locales["item_used"], drugData.name), "success")
                    end
                end)
                ::continue_qbx_useable::
            end
            
            -- Register drug test kit item
            exports.qbx_core:CreateUseableItem('drugtestkit', function(source, item)
                local playerId = source
                if checkJob(playerId) then
                    TriggerClientEvent('drug_effects:client:openDrugTestKit', playerId)
                else
                    exports.qbx_core:Notify(playerId, Locale("donthavejob"), 'error')
                end
            end)
        end
    elseif Config.Framework == "ESX" then
        if ESX then
            for drugName, drugData in pairs(Config.Drugs) do
                if ShouldSkipUseableRegistration(drugName) then
                    goto continue_esx_useable
                end
                ESX.RegisterUsableItem(drugName, function(source, item)
                    -- Call the drug use handler directly (server-side function)
                    local playerId = source
                    local drugData = Config.Drugs[drugName]
                    if not drugData then
                        TriggerClientEvent('QBCore:Notify', source, Locales["drug_not_found"], "error")
                        return
                    end
                    
                    -- Check for overdose
                    if CheckOverdoseChance(playerId, drugName) then
                        StartOverdose(playerId, drugName)
                        return
                    end
                    
                    -- Start normal drug effects
                    local success = StartDrugEffects(playerId, drugName)
                    if success then
                        TriggerClientEvent('QBCore:Notify', source, string.format(Locales["item_used"], drugData.name), "success")
                    end
                end)
                ::continue_esx_useable::
            end
            
            -- Register drug test kit item
            ESX.RegisterUsableItem('drugtestkit', function(source, item)
                local playerId = source
                if checkJob(playerId) then
                    TriggerClientEvent('drug_effects:client:openDrugTestKit', playerId)
                else
                    local xPlayer = ESX.GetPlayerFromId(playerId)
                    xPlayer.showNotification(Locale("donthavejob"))
                end
            end)
        end
    end
end)

-- Main drug use handler
RegisterNetEvent('drug_effects:server:useDrug', function(drugName, options)
    local src = source
    local playerId = src
    local opts = type(options) == "table" and options or {}
    
    -- Validate drug name
    local drugData = Config.Drugs[drugName]
    if not drugData then
        TriggerClientEvent('QBCore:Notify', src, Locales["drug_not_found"], "error")
        DebugLog("useDrug event fail src=%s unknown=%s", tostring(src), tostring(drugName))
        return
    end
    
    -- Check for overdose
    if CheckOverdoseChance(playerId, drugName) then
        StartOverdose(playerId, drugName)
        DebugLog("useDrug event overdose src=%s drug=%s", tostring(src), tostring(drugName))
        return
    end
    
    -- Start normal drug effects
    local success = StartDrugEffects(playerId, drugName, opts)
    if success then
        if not opts.silent then
            TriggerClientEvent('QBCore:Notify', src, string.format(Locales["item_used"], drugData.name), "success")
        end
        DebugLog("useDrug event success src=%s drug=%s bridge=%s", tostring(src), tostring(drugName), tostring(opts.bridge == true))
    else
        DebugLog("useDrug event fail src=%s drug=%s bridge=%s", tostring(src), tostring(drugName), tostring(opts.bridge == true))
    end
end)

-- Drug test kit handler - STANDALONE VERSION (no BS-Breathalyzer integration)
RegisterNetEvent('drug_effects:server:useDrugTestKit', function(targetId)
    local police = source
    local suspect = tonumber(targetId)
    
    -- Debug logging for the command execution
    print(string.format("DEBUG: /testdrug command executed"))
    print(string.format("DEBUG: Police officer (source): %s", police))
    print(string.format("DEBUG: Target suspect ID: %s", suspect))
    
    -- Validate target ID
    if not suspect or suspect <= 0 then
        TriggerClientEvent('QBCore:Notify', police, "Invalid player ID", "error")
        print("DEBUG: Invalid player ID validation failed")
        return
    end
    
    -- Debug job check
    debugJobCheck(police)
    
    -- Check if target is also a cop (cannot drug test another cop)
    if Config.Framework == "QB" then
        local SuspectPlayer = QBCore.Functions.GetPlayer(suspect)
        if SuspectPlayer then
            local suspectJob = SuspectPlayer.PlayerData.job.name
            if Config.WhitelistedJobs and Config.WhitelistedJobs[suspectJob] then
                TriggerClientEvent('QBCore:Notify', police, "You cannot drug test a cop", "error")
                print(string.format("DEBUG: Cannot drug test cop - Suspect job: %s", suspectJob))
                return
            end
        end
    elseif Config.Framework == "QBX" then
        local SuspectPlayer = exports.qbx_core:GetPlayer(suspect)
        if SuspectPlayer then
            local suspectJob = SuspectPlayer.PlayerData.job.name
            if Config.WhitelistedJobs and Config.WhitelistedJobs[suspectJob] then
                exports.qbx_core:Notify(police, "You cannot drug test a cop", "error")
                print(string.format("DEBUG: Cannot drug test cop - Suspect job: %s", suspectJob))
                return
            end
        end
    elseif Config.Framework == "ESX" then
        local SuspectPlayer = ESX.GetPlayerFromId(suspect)
        if SuspectPlayer then
            local suspectJob = SuspectPlayer.job.name
            if Config.WhitelistedJobs and Config.WhitelistedJobs[suspectJob] then
                local xPlayer = ESX.GetPlayerFromId(police)
                xPlayer.showNotification("You cannot drug test a cop")
                print(string.format("DEBUG: Cannot drug test cop - Suspect job: %s", suspectJob))
                return
            end
        end
    end
    
    -- Check if player has drugs in their system
    local currentLevel = GetPlayerDrugLevel(suspect)
    local activeEffect = activeEffects[suspect]
    local drugName = 'None'
    local status = 'NEGATIVE'
    
    -- Debug logging
    print(string.format("DEBUG: Testing player %s, currentLevel: %d", suspect, currentLevel))
    print(string.format("DEBUG: Active effect: %s", activeEffect and "true" or "false"))
    print(string.format("DEBUG: Active effects table: %s", json.encode(activeEffects)))
    print(string.format("DEBUG: Drug levels table: %s", json.encode(drugLevels)))
    
    if currentLevel > 0 then
        if activeEffect and activeEffect.active then
            drugName = activeEffect.drugName
            print(string.format("DEBUG: Active drug effect found: %s", drugName))
        end
        
        -- Determine status based on level
        if currentLevel >= 90 then
            status = 'EXTREME'
        elseif currentLevel >= 75 then
            status = 'HIGH'
        elseif currentLevel >= 50 then
            status = 'MODERATE'
        elseif currentLevel >= 25 then
            status = 'LOW'
        else
            status = 'TRACE'
        end
        
        print(string.format("DEBUG: Drug test result - Level: %d%%, Drug: %s, Status: %s", currentLevel, drugName, status))
    else
        print("DEBUG: No drugs detected in system")
    end
    
    -- Show drug test results as notification for the cop only
    TriggerClientEvent('drug_effects:client:showDrugTestNotification', police, currentLevel, drugName, status)
    
    -- DO NOT show anything to suspect - they should not see their own drug level during testing
    -- This matches the breathalyzer behavior where only the cop sees the promil level
end)

-- Command to check drug status (for debugging/admin purposes)
if Config.Framework == "QB" then
    QBCore.Commands.Add("drugstatus", "Check your current drug status", {}, false, function(source, args)
        local playerId = source
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            local elapsed = GetGameTimer() - activeEffects[playerId].startTime
            local remaining = math.ceil((drugData.duration - elapsed) / 1000)
            
            TriggerClientEvent('QBCore:Notify', playerId, string.format("Currently under effects of %s. Remaining time: %s seconds", drugData.name, remaining), "inform")
        else
            TriggerClientEvent('QBCore:Notify', playerId, "No active drug effects", "inform")
        end
    end, "user")
    
    -- New debug command to force drug effects for testing
    QBCore.Commands.Add("debugdrug", "Debug drug effects (admin only)", {}, false, function(source, args)
        local playerId = source
        local drugName = args[1] or "meth_baggy"
        
        print(string.format("DEBUG: /debugdrug command called by player %s for drug %s", playerId, drugName))
        
        -- Force start drug effects for testing
        local success = StartDrugEffects(playerId, drugName)
        if success then
            TriggerClientEvent('QBCore:Notify', playerId, string.format("DEBUG: Forced drug effects for %s", drugName), "success")
            print(string.format("DEBUG: Successfully started drug effects for player %s", playerId))
        else
            TriggerClientEvent('QBCore:Notify', playerId, "DEBUG: Failed to start drug effects", "error")
            print(string.format("DEBUG: Failed to start drug effects for player %s", playerId))
        end
    end, "admin")
    
    -- New command to test drug detection by player ID directly
    QBCore.Commands.Add("testdrugid", "Test drug detection by player ID (admin only)", {}, false, function(source, args)
        local police = source
        local suspectId = tonumber(args[1])
        
        if not suspectId then
            TriggerClientEvent('QBCore:Notify', police, "Usage: /testdrugid [player_id]", "error")
            return
        end
        
        print(string.format("DEBUG: /testdrugid command executed"))
        print(string.format("DEBUG: Police officer (source): %s", police))
        print(string.format("DEBUG: Target suspect ID: %s", suspectId))
        
        -- Debug job check
        debugJobCheck(police)
        
        -- Check if player has drugs in their system
        local currentLevel = GetPlayerDrugLevel(suspectId)
        local activeEffect = activeEffects[suspectId]
        local drugName = 'None'
        local status = 'NEGATIVE'
        
        -- Debug logging
        print(string.format("DEBUG: Testing player %s, currentLevel: %d", suspectId, currentLevel))
        print(string.format("DEBUG: Active effect: %s", activeEffect and "true" or "false"))
        print(string.format("DEBUG: Active effects table: %s", json.encode(activeEffects)))
        print(string.format("DEBUG: Drug levels table: %s", json.encode(drugLevels)))
        
        if currentLevel > 0 then
            if activeEffect and activeEffect.active then
                drugName = activeEffect.drugName
                print(string.format("DEBUG: Active drug effect found: %s", drugName))
            end
            
            -- Determine status based on level
            if currentLevel >= 90 then
                status = 'EXTREME'
            elseif currentLevel >= 75 then
                status = 'HIGH'
            elseif currentLevel >= 50 then
                status = 'MODERATE'
            elseif currentLevel >= 25 then
                status = 'LOW'
            else
                status = 'TRACE'
            end
            
            print(string.format("DEBUG: Drug test result - Level: %d%%, Drug: %s, Status: %s", currentLevel, drugName, status))
        else
            print("DEBUG: No drugs detected in system")
        end
        
        -- Show drug test results as notification for the cop only
        TriggerClientEvent('drug_effects:client:showDrugTestNotification', police, currentLevel, drugName, status)
    end, "admin")
    
    -- New command to debug job status
    QBCore.Commands.Add("debugjob", "Debug your job status for drug testing", {}, false, function(source, args)
        local Player = QBCore.Functions.GetPlayer(source)
        if Player then
            local jobName = Player.PlayerData.job.name
            local jobGrade = Player.PlayerData.job.grade.level
            local jobLabel = Player.PlayerData.job.label
            local whitelisted = Config.WhitelistedJobs and Config.WhitelistedJobs[jobName] and "YES" or "NO"
            
            TriggerClientEvent('QBCore:Notify', source, string.format("Job: %s (Grade: %s, Label: %s)", jobName, jobGrade, jobLabel), "success")
            TriggerClientEvent('QBCore:Notify', source, string.format("Whitelisted for drug testing: %s", whitelisted), "success")
            
            -- Also print to console for server admin
            print(string.format("DEBUG JOB CHECK - Player %s: job=%s, grade=%s, whitelisted=%s", source, jobName, jobGrade, whitelisted))
        else
            TriggerClientEvent('QBCore:Notify', source, "Could not get player data", "error")
        end
    end, "user")
    
    -- Command to debug all systems
    QBCore.Commands.Add("debugdrugsystems", "Debug all drug effects systems", {}, false, function(source, args)
        DebugAllSystems()
    end, "admin")
    
    -- Command to debug specific player
    QBCore.Commands.Add("debugplayer", "Debug specific player drug status", {}, false, function(source, args)
        local targetId = tonumber(args[1]) or source
        DebugPlayer(targetId)
    end, "admin")
elseif Config.Framework == "QBX" then
    lib.addCommand('drugstatus', {
        help = 'Check your current drug status',
        restricted = 'group.user'
    }, function(source, args)
        local playerId = source
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            local elapsed = GetGameTimer() - activeEffects[playerId].startTime
            local remaining = math.ceil((drugData.duration - elapsed) / 1000)
            
            lib.notify({
                title = 'Drug Status',
                description = string.format("Currently under effects of %s. Remaining time: %s seconds", drugData.name, remaining),
                type = 'inform'
            })
        else
            lib.notify({
                title = 'Drug Status',
                description = 'No active drug effects',
                type = 'inform'
            })
        end
    end)
    
    lib.addCommand('debugjob', {
        help = 'Debug your job status for drug testing',
        restricted = 'group.user'
    }, function(source, args)
        local Player = exports.qbx_core:GetPlayer(source)
        if Player then
            local jobName = Player.PlayerData.job.name
            local jobGrade = Player.PlayerData.job.grade.level
            local jobLabel = Player.PlayerData.job.label
            local whitelisted = Config.WhitelistedJobs and Config.WhitelistedJobs[jobName] and "YES" or "NO"
            
            lib.notify({
                title = 'Job Debug',
                description = string.format("Job: %s (Grade: %s, Label: %s)", jobName, jobGrade, jobLabel),
                type = 'success'
            })
            lib.notify({
                title = 'Job Debug',
                description = string.format("Whitelisted for drug testing: %s", whitelisted),
                type = 'success'
            })
            
            -- Also print to console for server admin
            print(string.format("DEBUG JOB CHECK - Player %s: job=%s, grade=%s, whitelisted=%s", source, jobName, jobGrade, whitelisted))
        else
            lib.notify({
                title = 'Job Debug',
                description = 'Could not get player data',
                type = 'error'
            })
        end
    end)
elseif Config.Framework == "ESX" then
    ESX.RegisterCommand('drugstatus', 'user', function(xPlayer, args, showError)
        local playerId = xPlayer.source
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            local elapsed = GetGameTimer() - activeEffects[playerId].startTime
            local remaining = math.ceil((drugData.duration - elapsed) / 1000)
            
            xPlayer.showNotification(string.format("Currently under effects of %s. Remaining time: %s seconds", drugData.name, remaining))
        else
            xPlayer.showNotification("No active drug effects")
        end
    end, false, {help = 'Check your current drug status'})
    
    ESX.RegisterCommand('debugjob', 'user', function(xPlayer, args, showError)
        local playerId = xPlayer.source
        local jobName = xPlayer.job.name
        local jobGrade = xPlayer.job.grade
        local jobLabel = xPlayer.job.label
        local whitelisted = Config.WhitelistedJobs and Config.WhitelistedJobs[jobName] and "YES" or "NO"
        
        xPlayer.showNotification(string.format("Job: %s (Grade: %s, Label: %s)", jobName, jobGrade, jobLabel))
        xPlayer.showNotification(string.format("Whitelisted for drug testing: %s", whitelisted))
        
        -- Also print to console for server admin
        print(string.format("DEBUG JOB CHECK - Player %s: job=%s, grade=%s, whitelisted=%s", playerId, jobName, jobGrade, whitelisted))
    end, false, {help = 'Debug your job status for drug testing'})
end

-- Note: Items should be defined as consumable in items.lua
-- This mod only provides the functionality when those items are used
-- No server-side item registration needed here

-- Note: Items should be defined as consumable in items.lua
-- This mod only provides the functionality when those items are used
-- No server-side item registration needed here

-- Cleanup on resource restart
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        -- Clear all active effects
        for playerId, _ in pairs(activeEffects) do
            EndDrugEffects(playerId)
        end
        activeEffects = {}
        cooldowns = {}
    end
end)

-- Periodic cleanup of old effects
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(60000) -- Check every minute
        
        local currentTime = GetGameTimer()
        for playerId, effectData in pairs(activeEffects) do
            if effectData.active and (currentTime - effectData.startTime) > 3600000 then -- 1 hour timeout
                EndDrugEffects(playerId)
            end
        end
    end
end)
