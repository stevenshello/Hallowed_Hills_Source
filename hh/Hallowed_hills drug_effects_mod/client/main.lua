if Config.Framework == "QB" then
    QBCore = exports['qb-core']:GetCoreObject()
elseif Config.Framework == "QBX" then
    -- 
elseif Config.Framework == "ESX" then
    -- 
end

-- Local variables
local currentEffects = {}
local currentDrugLevel = 0
local isUnderEffects = false
local isCrashing = false
local isOverdosing = false
local effectTimers = {}
local visualEffectTimer = nil
local audioEffectTimer = nil
local drugLevelTimer = nil
local activeScreenEffect = nil

-- Utility functions
local function GetPlayerPed()
    return PlayerPedId()
end

local function GetPlayerCoords()
    return GetEntityCoords(GetPlayerPed())
end

local function Notify(message, type)
    if Config.Framework == "QB" then
        QBCore.Functions.Notify(message, type)
    elseif Config.Framework == "QBX" then
        lib.notify({
            title = Locales["drug_effects"],
            description = message,
            type = type or 'inform'
        })
    elseif Config.Framework == "ESX" then
        ESX.ShowNotification(message)
    end
end

-- Get closest players function
local function GetClosestPlayers()
    local players = {}
    local playerPed = GetPlayerPed()
    local playerCoords = GetEntityCoords(playerPed)
    local maxDistance = 100.0 -- 100 meter radius (increased for testing)
    
    -- Get all connected players
    local allPlayers = GetActivePlayers()
    
    print(string.format("DEBUG: GetClosestPlayers - Total players in server: %d", #allPlayers))
    print(string.format("DEBUG: GetClosestPlayers - My player ID: %d", GetPlayerServerId(PlayerId())))
    print(string.format("DEBUG: GetClosestPlayers - My coords: %s", json.encode(playerCoords)))
    
    for _, playerIndex in ipairs(allPlayers) do
        local playerId = GetPlayerServerId(playerIndex)
        local playerName = GetPlayerName(playerIndex)
        
        print(string.format("DEBUG: Checking player %d (index %d) - Name: %s, ID: %d", 
            playerIndex, _, playerName, playerId))
        
        -- Include self in the list for testing purposes
        local targetPed = GetPlayerPed(playerIndex)
        local targetCoords = GetEntityCoords(targetPed)
        local distance = #(playerCoords - targetCoords)
        
        print(string.format("DEBUG: Player %d distance: %.2f meters", playerId, distance))
        
        if distance <= maxDistance then
            table.insert(players, {
                value = tostring(playerId),
                text = playerName
            })
            print(string.format("DEBUG: Player %d ADDED to list (within %d meters)", playerId, maxDistance))
        else
            print(string.format("DEBUG: Player %d SKIPPED (too far: %.2f > %d)", playerId, distance, maxDistance))
        end
    end
    
    print(string.format("DEBUG: GetClosestPlayers - Final result: %d players found", #players))
    return players
end

-- Visual effects management
local function ApplyVisualEffects(drugEffects)
    if not Config.EnableVisualEffects then return end
    
    local effects = drugEffects.visual_effects or {}
    local tc = effects.timecycle or "drug_drive_blend01"
    local strength = effects.timecycle_strength or 0.15

    -- Fallback profile selection when a specific timecycle is not provided.
    if not effects.timecycle then
        if effects.hallucinations or effects.warp or effects.color_cycle then
            tc = "drug_flying_01"
            strength = 0.6
        elseif effects.vignette or effects.motion_blur or effects.chromatic_aberration then
            tc = "spectator5"
            strength = 0.35
        end
    end

    -- Force a stronger multi-color psychedelic profile when requested.
    if effects.trippy then
        tc = "drug_flying_01"
        strength = math.max(strength, 0.62)
    end

    if effects.blur then
        strength = math.max(strength, math.min((effects.blur / 10), 1.0))
        TriggerScreenblurFadeIn(250)
    else
        TriggerScreenblurFadeOut(250)
    end

    if effects.saturation then
        strength = math.max(strength, math.min(math.abs(effects.saturation - 1.0), 0.5) + 0.15)
    end

    if effects.contrast then
        strength = math.max(strength, math.min(math.abs(effects.contrast - 1.0), 0.5) + 0.15)
    end

    SetTimecycleModifier(tc)
    SetTimecycleModifierStrength(strength)

    if effects.screen_effect then
        local looped = effects.screen_effect_looped ~= false
        if activeScreenEffect ~= effects.screen_effect then
            if activeScreenEffect then
                StopScreenEffect(activeScreenEffect)
            end
            StartScreenEffect(effects.screen_effect, 0, looped)
            activeScreenEffect = effects.screen_effect
        end
    elseif effects.trippy then
        if activeScreenEffect ~= "DrugsMichaelAliensFightIn" then
            if activeScreenEffect then
                StopScreenEffect(activeScreenEffect)
            end
            StartScreenEffect("DrugsMichaelAliensFightIn", 0, true)
            activeScreenEffect = "DrugsMichaelAliensFightIn"
        end
    elseif activeScreenEffect then
        StopScreenEffect(activeScreenEffect)
        activeScreenEffect = nil
    end

    if effects.night_vision then
        SetNightvision(true)
    end

    if effects.slow_motion then
        SetTimeScale(0.8)
    end

    if effects.shake then
        ShakeGameplayCam("DRUNK_SHAKE", 0.6)
    end
end

local function RemoveVisualEffects()
    if not Config.EnableVisualEffects then return end
    
    TriggerScreenblurFadeOut(250)
    if activeScreenEffect then
        StopScreenEffect(activeScreenEffect)
        activeScreenEffect = nil
    end
    StopAllScreenEffects()
    ClearTimecycleModifier()
    SetNightvision(false)
    SetTimeScale(1.0)
    StopGameplayCamShaking()
end

-- Safety cleanup for rare desync cases where blur/timecycle can remain stuck.
local function ForceVisualCleanup()
    TriggerScreenblurFadeOut(0)
    if activeScreenEffect then
        StopScreenEffect(activeScreenEffect)
        activeScreenEffect = nil
    end
    StopAllScreenEffects()
    ClearTimecycleModifier()
    ClearExtraTimecycleModifier()
    SetNightvision(false)
    SetSeethrough(false)
    SetTimeScale(1.0)
    StopGameplayCamShaking()
end

-- Audio effects management
local function ApplyAudioEffects(drugEffects)
    if not Config.EnableAudioEffects then return end
    
    local effects = drugEffects.audio_effects
    
    if effects.heartbeat then
        -- Simulate increased heart rate
        SetAudioFlag("AllowAmbientSpeechInSlowMo", true)
    end
    
    if effects.breathing then
        -- Simulate heavy breathing
        SetAudioFlag("AllowPoliceScanner", false)
    end
    
    if effects.tinnitus then
        -- High-pitched ringing
        SetAudioFlag("AllowScriptedSpeechInSlowMo", true)
    end
    
    if effects.audio_distortion then
        -- Audio distortion effect
        SetAudioFlag("AllowAmbientSpeech", false)
    end
    
    if effects.audio_pulse then
        -- Pulsing audio effect
        SetAudioFlag("AllowScriptedSpeech", false)
    end
    
    if effects.audio_filter == "low_pass" then
        -- Muffled sound
        SetAudioFlag("AllowAmbientSpeech", false)
    elseif effects.audio_filter == "high_pass" then
        -- High-frequency emphasis
        SetAudioFlag("AllowScriptedSpeech", false)
    elseif effects.audio_filter == "muffled" then
        -- Very muffled
        SetAudioFlag("AllowAmbientSpeech", false)
    end
end

local function RemoveAudioEffects()
    if not Config.EnableAudioEffects then return end
    
    SetAudioFlag("AllowAmbientSpeechInSlowMo", false)
    SetAudioFlag("AllowPoliceScanner", true)
    SetAudioFlag("AllowScriptedSpeechInSlowMo", false)
    SetAudioFlag("AllowAmbientSpeech", true)
    SetAudioFlag("AllowScriptedSpeech", true)
end

-- Player stat effects
local function ApplyPlayerEffects(drugEffects)
    local ped = GetPlayerPed()
    local stats = drugEffects
    
    -- Speed effects
    if stats.speed then
        SetRunSprintMultiplierForPlayer(PlayerId(), stats.speed)
        SetSwimMultiplierForPlayer(PlayerId(), stats.speed)
    end
    
    -- Stamina effects
    if stats.stamina then
        SetPlayerHealthRechargeMultiplier(PlayerId(), stats.stamina)
    end
    
    -- Health regeneration
    if stats.health then
        -- Health regeneration handled in main loop
    end
    
    -- Damage reduction
    if stats.damage_reduction then
        SetPlayerHealthRechargeLimit(PlayerId(), stats.damage_reduction * 100)
    end
end

local function RemovePlayerEffects()
    local ped = GetPlayerPed()
    
    -- Reset speed
    SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
    SetSwimMultiplierForPlayer(PlayerId(), 1.0)
    
    -- Reset health regeneration
    SetPlayerHealthRechargeMultiplier(PlayerId(), 0.0)
    
    -- Reset damage reduction
    SetPlayerHealthRechargeLimit(PlayerId(), 100.0)
end

-- Main effects loop
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(100)
        
        if isUnderEffects and next(currentEffects) then
            local ped = GetPlayerPed()
            local currentHealth = GetEntityHealth(ped)
            local maxHealth = GetEntityMaxHealth(ped)
            
            -- Health regeneration
            if currentEffects.health and currentHealth < maxHealth then
                local regenAmount = (currentEffects.health - 1.0) * 0.1
                SetEntityHealth(ped, currentHealth + regenAmount)
            end
            
            -- Visual effects update
            if Config.EnableVisualEffects then
                ApplyVisualEffects(currentEffects)
            end
            
            -- Audio effects update
            if Config.EnableAudioEffects then
                ApplyAudioEffects(currentEffects)
            end
            
            -- Player stat effects
            ApplyPlayerEffects(currentEffects)
            
        elseif isCrashing then
            -- Crash effects
            local ped = GetPlayerPed()
            local currentHealth = GetEntityHealth(ped)
            
            -- Slow health drain during crash
            if currentHealth > 100 then
                SetEntityHealth(ped, currentHealth - 0.1)
            end
            
        elseif isOverdosing then
            -- Overdose effects
            local ped = GetPlayerPed()
            local currentHealth = GetEntityHealth(ped)
            
            -- Rapid health drain during overdose
            if currentHealth > 50 then
                SetEntityHealth(ped, currentHealth - 0.5)
            end
            
            -- Severe visual effects
            if Config.EnableVisualEffects then
                SetTimecycleModifier("REDMIST")
                SetTimecycleModifierStrength(1.0)
            end
        else
            -- Clean up effects when not active
            RemoveVisualEffects()
            RemoveAudioEffects()
            RemovePlayerEffects()
        end
    end
end)

-- Drug level management functions
local function GetDrugLevelEffects()
    if not Config.DrugLevels.enabled then return {} end
    
    local level = currentDrugLevel
    local thresholds = Config.DrugLevels.levelThresholds
    
    if level >= thresholds.extreme then
        return Config.DrugLevels.levelEffects.extreme
    elseif level >= thresholds.high then
        return Config.DrugLevels.levelEffects.high
    elseif level >= thresholds.medium then
        return Config.DrugLevels.levelEffects.medium
    elseif level >= thresholds.low then
        return Config.DrugLevels.levelEffects.low
    else
        return {}
    end
end

local function UpdateDrugLevel()
    if not Config.DrugLevels.enabled then return end
    
    if isUnderEffects then
        -- Decay drug level over time
        currentDrugLevel = math.max(0, currentDrugLevel - Config.DrugLevels.decayRate)
        
        -- Show level notification periodically
        if currentDrugLevel > 0 and currentDrugLevel % 25 < Config.DrugLevels.decayRate then
            local levelEffects = GetDrugLevelEffects()
            local levelName = "Unknown"
            
            if levelEffects == Config.DrugLevels.levelEffects.low then levelName = "Low"
            elseif levelEffects == Config.DrugLevels.levelEffects.medium then levelName = "Medium"
            elseif levelEffects == Config.DrugLevels.levelEffects.high then levelName = "High"
            elseif levelEffects == Config.DrugLevels.levelEffects.extreme then levelName = "Extreme"
            end
            
        Notify(string.format("Drug level: %d%% (%s influence)", currentDrugLevel, levelName), "primary")
        end
    else
        -- Reset drug level when not under effects
        currentDrugLevel = 0
    end
end

-- Effect management functions
function StartDrugEffects(drugName, drugConfig)
    local fromPayload = (type(drugConfig) == "table" and type(drugConfig.effects) == "table")
    local drugData = fromPayload and drugConfig or Config.Drugs[drugName]
    if not drugData then 
        print(string.format("DEBUG: StartDrugEffects - Drug %s not found in config", drugName))
        return false 
    end
    local forceRefresh = type(drugConfig) == "table" and drugConfig._bridgeRefresh == true
    local silent = type(drugConfig) == "table" and drugConfig._silent == true
    
    print(string.format("DEBUG: StartDrugEffects - Starting effects for %s (forceRefresh=%s)", drugName, tostring(forceRefresh)))
    
    -- Check if already under effects
    if isUnderEffects then
        if forceRefresh then
            print("DEBUG: StartDrugEffects - Refreshing active effect")
            EndDrugEffects(drugName, { silent = true })
        else
            print("DEBUG: StartDrugEffects - Already under effects")
            if not silent then
                Notify(Locales["effects_already_active"], "error")
            end
            return false
        end
    end
    
    -- Check for overdose
    if Config.EnableOverdose and math.random() < Config.OverdoseChance then
        print("DEBUG: StartDrugEffects - Overdose chance triggered")
        StartOverdose(drugName, drugConfig)
        return true
    end
    
    -- Apply effects
    isUnderEffects = true
    currentEffects = drugData.effects
    
    print(string.format("DEBUG: StartDrugEffects - Applied effects: %s", json.encode(drugData.effects)))
    
    -- Set initial drug level
    if Config.DrugLevels.enabled then
        currentDrugLevel = Config.DrugLevels.maxLevel
        print(string.format("DEBUG: StartDrugEffects - Set drug level to %d%%", currentDrugLevel))
        if not silent then
            Notify(string.format("Drug level: %d%% (Extreme influence)", currentDrugLevel), "success")
        end
    end
    
    if not silent then
        Notify(string.format(Locales["item_used"], drugData.name), "success")
        Notify(string.format(Locales["effects_duration"], math.floor(drugData.duration / 60000)), "primary")
    end
    
    -- Start main effect timer
    effectTimers.main = Citizen.SetTimeout(drugData.duration, function()
        EndDrugEffects(drugName)
    end)
    
    -- Start side effects timer if enabled
    if Config.EnableSideEffects then
        effectTimers.crash = Citizen.SetTimeout(drugData.duration, function()
            StartCrashEffects(drugName)
        end)
    end
    
    -- Start drug level timer
    if Config.DrugLevels.enabled then
        Citizen.CreateThread(function()
            print("DEBUG: StartDrugEffects - Starting drug level decay thread")
            while isUnderEffects do
                UpdateDrugLevel()
                Citizen.Wait(1000) -- Update every second
            end
            print("DEBUG: StartDrugEffects - Drug level decay thread ended")
        end)
    end
    
    print("DEBUG: StartDrugEffects - Successfully started drug effects")
    return true
end

function EndDrugEffects(drugName, opts)
    if not isUnderEffects then return end

    local localOpts = type(opts) == "table" and opts or {}
    local silent = localOpts.silent == true
    
    isUnderEffects = false
    currentEffects = {}
    
    RemoveVisualEffects()
    RemoveAudioEffects()
    RemovePlayerEffects()
    
    if not silent then
        Notify(Locales["effects_expired"], "primary")
    end
    
    -- Clean up timers
    if effectTimers.main then
        Citizen.ClearTimeout(effectTimers.main)
        effectTimers.main = nil
    end
    
    -- Clean up drug level timer
    if drugLevelTimer then
        Citizen.ClearInterval(drugLevelTimer)
        drugLevelTimer = nil
    end
    
    -- Reset drug level
    currentDrugLevel = 0
end

function StartCrashEffects(drugName)
    if not Config.EnableSideEffects then return end
    
    isCrashing = true
    local drugData = Config.Drugs[drugName]
    
    Notify(Locales["crash_starting"], "error")
    
    -- Apply crash effects
    Citizen.SetTimeout(drugData.side_effects.crash_duration, function()
        EndCrashEffects()
    end)
end

function EndCrashEffects()
    if not isCrashing then return end
    
    isCrashing = false
    Notify(Locales["crash_ending"], "primary")
end

function StartOverdose(drugName, drugConfig)
    if isOverdosing then return end
    
    isOverdosing = true
    Notify(Locales["overdose_warning"], "error")
    Notify(Locales["overdose_active"], "error")
    
    -- Apply overdose effects
    currentEffects = Config.OverdoseEffects
    
    Citizen.SetTimeout(Config.OverdoseDuration, function()
        EndOverdose()
    end)
end

function EndOverdose()
    if not isOverdosing then return end
    
    isOverdosing = false
    currentEffects = {}
    
    Notify(Locales["overdose_recovering"], "success")
    
    -- Clean up visual effects
    RemoveVisualEffects()
    RemoveAudioEffects()
    RemovePlayerEffects()
end

-- Note: Utility functions moved to server-side for proper QBCore integration
-- Client-side functions removed to prevent errors

-- Event handlers
RegisterNetEvent('drug_effects:client:startEffects', function(drugName, drugConfig)
    StartDrugEffects(drugName, drugConfig)
end)

RegisterNetEvent('drug_effects:client:endEffects', function()
    EndDrugEffects()
end)

RegisterNetEvent('drug_effects:client:startOverdose', function(drugName, drugConfig)
    StartOverdose(drugName, drugConfig)
end)

RegisterNetEvent('drug_effects:client:endOverdose', function()
    EndOverdose()
end)

-- Hard reset visuals after player lifecycle transitions.
AddEventHandler('playerSpawned', function()
    Wait(300)
    if not isUnderEffects and not isCrashing and not isOverdosing then
        ForceVisualCleanup()
    end
end)

AddEventHandler('baseevents:onPlayerDied', function()
    Wait(150)
    if not isUnderEffects and not isCrashing and not isOverdosing then
        ForceVisualCleanup()
    end
end)

AddEventHandler('baseevents:onPlayerKilled', function()
    Wait(150)
    if not isUnderEffects and not isCrashing and not isOverdosing then
        ForceVisualCleanup()
    end
end)

CreateThread(function()
    while true do
        Wait(10000)
        if not isUnderEffects and not isCrashing and not isOverdosing then
            ForceVisualCleanup()
        end
    end
end)

-- Drug test kit event handler (NUI-based system)
RegisterNetEvent('drug_effects:client:openDrugTestKit', function()
    -- This event is triggered when a police officer uses the drug test kit
    local closePlayers = GetClosestPlayers()
    
    if #closePlayers > 0 then
        -- Send player list to NUI
        SendNUIMessage({
            action = "showDrugTestUI",
            players = closePlayers
        })
        
        -- Show NUI
        SetNuiFocus(true, true)
    else
        Notify(Locales["nonearby"], "error")
    end
end)

-- Handle drug test results (text-based)
RegisterNetEvent('drug_effects:client:showDrugTestNotification', function(drugLevel, drugName, status)
    local message = ""
    local type = "inform"
    
    if drugLevel > 0 then
        if drugName and drugName ~= 'None' then
            message = string.format("Drug Test: %s (%d%%) - %s", drugName, drugLevel, status)
        else
            message = string.format("Drug Test: %d%% - %s", drugLevel, status)
        end
        type = "error" -- Red notification for positive results
    else
        message = "Drug Test: NEGATIVE"
        type = "success" -- Green notification for negative results
    end
    
    Notify(message, type)
end)

-- Debug command to test player detection
RegisterCommand('debugplayers', function(source, args)
    local closePlayers = GetClosestPlayers()
    print(string.format("DEBUG: /debugplayers - Found %d close players", #closePlayers))
    
    if #closePlayers > 0 then
        for i, player in ipairs(closePlayers) do
            print(string.format("DEBUG: Player %d: ID=%s, Name=%s", i, player.value, player.text))
        end
        Notify(string.format("Found %d players nearby", #closePlayers), "success")
    else
        Notify("No players found nearby", "error")
    end
end, false)

-- Text-based drug test command
RegisterCommand('testdrug', function(source, args)
    local targetId = tonumber(args[1])
    if not targetId then
        Notify("Usage: /testdrug [player_id]", "error")
        return
    end
    
    local closePlayers = GetClosestPlayers()
    print(string.format("DEBUG: /testdrug called with player ID %d", targetId))
    print(string.format("DEBUG: Found %d close players", #closePlayers))
    
    for i, player in ipairs(closePlayers) do
        print(string.format("DEBUG: Player %d: ID=%s, Name=%s", i, player.value, player.text))
    end
    
    -- Check if the target player ID exists in the close players list
    local targetFound = false
    for _, player in ipairs(closePlayers) do
        if tonumber(player.value) == targetId then
            targetFound = true
            break
        end
    end
    
    if not targetFound then
        Notify("Player not found in range", "error")
        print(string.format("DEBUG: Player ID %d not found in close players list", targetId))
        return
    end
    
    print(string.format("DEBUG: Testing player %s", targetId))
    TriggerServerEvent('drug_effects:server:useDrugTestKit', targetId)
end, false)

-- Note: Items should be defined as consumable in items.lua
-- This mod only provides the functionality when those items are used
-- No client-side item registration needed here

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        RemoveVisualEffects()
        RemoveAudioEffects()
        RemovePlayerEffects()
        
        -- Clear all timers
        for _, timer in pairs(effectTimers) do
            if timer then
                Citizen.ClearTimeout(timer)
            end
        end
        
        -- Reset state
        isUnderEffects = false
        isCrashing = false
        isOverdosing = false
        currentEffects = {}
        effectTimers = {}
    end
end)
