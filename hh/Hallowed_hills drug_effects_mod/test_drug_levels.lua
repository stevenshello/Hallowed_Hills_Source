-- Test script for drug level system
-- This script can be used to test the drug level functionality

if Config.Framework == "QB" then
    QBCore = exports['qb-core']:GetCoreObject()
elseif Config.Framework == "QBX" then
    -- 
elseif Config.Framework == "ESX" then
    -- 
end

-- Test command to check drug levels
if Config.Framework == "QB" then
    QBCore.Commands.Add("testdruglevel", "Test drug level system", {}, false, function(source, args)
        local playerId = source
        
        -- Check if player is under effects
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugLevel = drugLevels[playerId] or 0
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            
            QBCore.Functions.Notify(playerId, string.format("Testing drug level system:\nDrug: %s\nLevel: %d%%\nEffects active: Yes", drugData.name, drugLevel), "success")
        else
            QBCore.Functions.Notify(playerId, "No active drug effects to test", "error")
        end
    end, "user")
elseif Config.Framework == "QBX" then
    lib.addCommand('testdruglevel', {
        help = 'Test drug level system',
        restricted = 'group.user'
    }, function(source, args)
        local playerId = source
        
        -- Check if player is under effects
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugLevel = drugLevels[playerId] or 0
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            
            lib.notify({
                title = 'Drug Level Test',
                description = string.format("Drug: %s\nLevel: %d%%\nEffects active: Yes", drugData.name, drugLevel),
                type = 'success'
            })
        else
            lib.notify({
                title = 'Drug Level Test',
                description = 'No active drug effects to test',
                type = 'error'
            })
        end
    end)
elseif Config.Framework == "ESX" then
    ESX.RegisterCommand('testdruglevel', 'user', function(xPlayer, args, showError)
        local playerId = xPlayer.source
        
        -- Check if player is under effects
        if activeEffects[playerId] and activeEffects[playerId].active then
            local drugLevel = drugLevels[playerId] or 0
            local drugName = activeEffects[playerId].drugName
            local drugData = Config.Drugs[drugName]
            
            xPlayer.showNotification(string.format("Testing drug level system:\nDrug: %s\nLevel: %d%%\nEffects active: Yes", drugData.name, drugLevel))
        else
            xPlayer.showNotification("No active drug effects to test")
        end
    end, false, {help = 'Test drug level system'})
end

-- Test command to manually set drug level (for debugging)
if Config.Framework == "QB" then
    QBCore.Commands.Add("setdruglevel", "Set drug level for testing", {{name = "level", help = "Drug level (0-100)"}}, true, function(source, args)
        local playerId = source
        local level = tonumber(args[1])
        
        if level and level >= 0 and level <= 100 then
            drugLevels[playerId] = level
            TriggerClientEvent('drug_effects:client:updateDrugLevel', playerId, level)
            QBCore.Functions.Notify(playerId, string.format("Drug level set to %d%%", level), "success")
        else
            QBCore.Functions.Notify(playerId, "Invalid level. Use a number between 0 and 100", "error")
        end
    end, "admin")
end

-- Test command to simulate drug use
if Config.Framework == "QB" then
    QBCore.Commands.Add("testdrug", "Test drug effects", {{name = "drug", help = "Drug name"}}, true, function(source, args)
        local playerId = source
        local drugName = args[1]
        
        if drugName and Config.Drugs[drugName] then
            -- Simulate drug use without actually consuming the item
            local drugData = Config.Drugs[drugName]
            
            -- Set player as under effects
            activeEffects[playerId] = {
                active = true,
                drugName = drugName,
                startTime = GetGameTimer(),
                effects = drugData.effects
            }
            
            -- Set initial drug level
            if Config.DrugLevels.enabled then
                drugLevels[playerId] = Config.DrugLevels.maxLevel
                TriggerClientEvent('QBCore:Notify', playerId, string.format("Drug level: %d%% (Extreme influence)", Config.DrugLevels.maxLevel), "success")
                TriggerClientEvent('drug_effects:client:updateDrugLevel', playerId, Config.DrugLevels.maxLevel)
            end
            
            -- Notify client to start effects
            TriggerClientEvent('drug_effects:client:startEffects', playerId, drugName, drugData)
            
            -- Schedule effect end
            Citizen.SetTimeout(drugData.duration, function()
                activeEffects[playerId] = nil
                drugLevels[playerId] = nil
                TriggerClientEvent('drug_effects:client:endEffects', playerId)
                TriggerClientEvent('QBCore:Notify', playerId, "Test effects expired", "inform")
            end)
            
            QBCore.Functions.Notify(playerId, string.format("Testing %s effects", drugData.name), "success")
        else
            QBCore.Functions.Notify(playerId, "Invalid drug name", "error")
        end
    end, "admin")
end