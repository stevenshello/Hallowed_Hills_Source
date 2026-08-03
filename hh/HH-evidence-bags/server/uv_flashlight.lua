-- UV Flashlight Evidence Scanner Server Integration
-- Handles UV flashlight functionality and comprehensive evidence analysis

local QBCore = exports['qb-core']:GetCoreObject()
HHUVActivePlayers = HHUVActivePlayers or {}

local function isPolicePlayer(player)
    if not player or not player.PlayerData or not player.PlayerData.job then
        return false
    end

    local jobName = player.PlayerData.job.name
    return jobName and Config.PoliceJobs[jobName] == true or false
end

QBCore.Functions.CreateUseableItem("uv_flashlight", function(source, item)
    local player = QBCore.Functions.GetPlayer(source)
    if not player then return end

    if not isPolicePlayer(player) then
        TriggerClientEvent('QBCore:Notify', source, "Only law enforcement can use this UV flashlight", "error")
        return
    end

    local enabled = not HHUVActivePlayers[source]
    HHUVActivePlayers[source] = enabled

    TriggerClientEvent('HH-evidence-bags:client:setUVState', source, enabled)
    if enabled then
        TriggerClientEvent('QBCore:Notify', source, "UV flashlight enabled", "success")
    else
        TriggerClientEvent('QBCore:Notify', source, "UV flashlight disabled", "primary")
    end
end)

RegisterNetEvent('HH-evidence-bags:server:clearUVState', function()
    HHUVActivePlayers[source] = nil
end)

AddEventHandler('playerDropped', function()
    HHUVActivePlayers[source] = nil
end)

exports('IsUVActive', function(source)
    return HHUVActivePlayers[source] == true
end)

-- Comprehensive Evidence Item Analysis
QBCore.Functions.CreateUseableItem("comprehensive_evidence", function(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    local evidenceData = item.info and item.info.comprehensive or {}
    
    -- Create detailed comprehensive analysis display
    local analysisText = "=== COMPREHENSIVE EVIDENCE ANALYSIS ===\n\n"
    analysisText = analysisText .. "Case ID: " .. (evidenceData.id or "Unknown") .. "\n"
    analysisText = analysisText .. "Time: " .. (evidenceData.time or "Unknown") .. "\n"
    analysisText = analysisText .. "Suspect: " .. (evidenceData.suspectName or "Unknown") .. "\n"
    analysisText = analysisText .. "Citizen ID: " .. (evidenceData.suspectCitizenId or "Unknown") .. "\n"
    analysisText = analysisText .. "Crime Type: " .. (evidenceData.crimeType or "Unknown") .. "\n"
    analysisText = analysisText .. "Weapon Used: " .. (evidenceData.weaponUsed or "Unknown") .. "\n\n"
    
    -- Add Intent Analysis
    analysisText = analysisText .. "=== INTENT ANALYSIS ===\n"
    local intent = evidenceData.intentAnalysis or {}
    analysisText = analysisText .. "Excessive Violence: " .. (intent.excessiveViolence and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Flight Indicators: " .. (intent.flightIndicators and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Vehicle Theft: " .. (intent.vehicleTheft and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Shots Fired: " .. (intent.shotsFired or 0) .. "\n\n"
    
    -- Add Bodycam Correlation
    analysisText = analysisText .. "=== BODYCAM CORRELATION ===\n"
    local bodycam = evidenceData.bodycamCorrelation or {}
    analysisText = analysisText .. "Has Bodycam: " .. (bodycam.hasBodycam and "YES" or "NO") .. "\n"
    if bodycam.bodycamOfficer then
        analysisText = analysisText .. "Officer: " .. bodycam.bodycamOfficer .. "\n"
    end
    if bodycam.keyMoments and #bodycam.keyMoments > 0 then
        analysisText = analysisText .. "Key Moments:\n"
        for i, moment in ipairs(bodycam.keyMoments) do
            analysisText = analysisText .. "  " .. i .. ". " .. moment .. "\n"
        end
    end
    analysisText = analysisText .. "\n"
    
    -- Add Final Charges
    analysisText = analysisText .. "=== FINAL CHARGES ===\n"
    local charges = evidenceData.finalCharges or {}
    for i, charge in ipairs(charges) do
        analysisText = analysisText .. i .. ". " .. charge .. "\n"
    end
    
    -- Add Charge Severity
    analysisText = analysisText .. "\nCharge Severity: " .. (evidenceData.chargeSeverity or "Unknown") .. "\n"
    
    -- Add Legal Recommendations
    if evidenceData.chargeSeverity == "High" then
        analysisText = analysisText .. "\n⚠️ RECOMMENDATION: Maximum sentencing recommended\n"
    elseif evidenceData.chargeSeverity == "Medium" then
        analysisText = analysisText .. "\n⚖️ RECOMMENDATION: Standard sentencing guidelines\n"
    else
        analysisText = analysisText .. "\n📝 RECOMMENDATION: Consider plea bargain options\n"
    end
    
    -- Display the analysis to the player
    TriggerClientEvent('QBCore:Notify', source, analysisText, "error", 20000)
    
    -- Log to server console for debugging
    print("[COMPREHENSIVE EVIDENCE] Player " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. " analyzed comprehensive evidence:")
    print("  Suspect: " .. (evidenceData.suspectName or "Unknown"))
    print("  Crime: " .. (evidenceData.crimeType or "Unknown"))
    print("  Charges: " .. table.concat(charges, ", "))
    print("  Severity: " .. (evidenceData.chargeSeverity or "Unknown"))
end)

-- Handle evidence detection from client
RegisterNetEvent('hh-crime:client:evidenceDetected')
AddEventHandler('hh-crime:client:evidenceDetected', function(bagId, evidenceData)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    print("[UV SCANNER] Evidence detected by " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. ": " .. bagId)
    
    -- Optional: Add visual effects or notifications for the scanner
    TriggerClientEvent('QBCore:Notify', src, "Evidence detected in UV beam!", "success")
end)

-- Handle evidence removal from client
RegisterNetEvent('hh-crime:server:removeEvidence')
AddEventHandler('hh-crime:server:removeEvidence', function(bagId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    -- Remove evidence from server storage
    if EvidenceStorage and EvidenceStorage[bagId] then
        EvidenceStorage[bagId] = nil
        print("[UV SCANNER] Evidence removed by " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. ": " .. bagId)
        
        -- Notify all clients to remove the evidence bag
        TriggerClientEvent('hh-crime:client:removeEvidence', -1, bagId)
    end
end)

-- Command to spawn UV Flashlight (for testing/admin use)
RegisterCommand("give_uv_flashlight", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Only allow admins to spawn UV flashlights
    if Player.PlayerData.permission_level < 4 then
        TriggerClientEvent('QBCore:Notify', source, "Admin access required", "error")
        return
    end
    
    local targetId = tonumber(args[1]) or source
    local targetPlayer = QBCore.Functions.GetPlayer(targetId)
    
    if targetPlayer then
        targetPlayer.Functions.AddItem('uv_flashlight', 1)
        TriggerClientEvent('inventory:client:ItemBox', targetId, QBCore.Shared.Items["uv_flashlight"], "add")
        TriggerClientEvent('QBCore:Notify', targetId, "UV Flashlight spawned", "success")
        
        if targetId ~= source then
            TriggerClientEvent('QBCore:Notify', source, "UV Flashlight given to player " .. targetId, "success")
        end
    else
        TriggerClientEvent('QBCore:Notify', source, "Player not found", "error")
    end
end, false)

-- Command to spawn comprehensive evidence (for testing)
RegisterCommand("give_comprehensive_evidence", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Only allow admins to spawn comprehensive evidence
    if Player.PlayerData.permission_level < 4 then
        TriggerClientEvent('QBCore:Notify', source, "Admin access required", "error")
        return
    end
    
    local targetId = tonumber(args[1]) or source
    local targetPlayer = QBCore.Functions.GetPlayer(targetId)
    
    if targetPlayer then
        -- Create sample comprehensive evidence
        local sampleEvidence = {
            id = "sample_comprehensive_" .. tostring(os.time()),
            time = os.date("%Y-%m-%d %H:%M:%S"),
            crimeType = "Robbery",
            suspectName = "John Doe",
            suspectCitizenId = "SAMPLE123",
            weaponUsed = "Pistol",
            location = {x=100.0, y=100.0, z=100.0},
            intentAnalysis = {
                excessiveViolence = false,
                flightIndicators = true,
                vehicleTheft = true,
                shotsFired = 3
            },
            bodycamCorrelation = {
                hasBodycam = true,
                bodycamOfficer = "Officer Smith",
                keyMoments = {
                    "Suspect fled scene",
                    "Suspect fired multiple shots",
                    "Suspect attempted to evade police"
                }
            },
            finalCharges = {
                "Robbery",
                "Theft",
                "Criminal Trespass",
                "Flight to Avoid Prosecution",
                "Grand Theft Auto",
                "Discharge of Firearm in Commission of Crime"
            },
            chargeSeverity = "High"
        }
        
        targetPlayer.Functions.AddItem('comprehensive_evidence', 1, false, { 
            comprehensive = sampleEvidence
        })
        TriggerClientEvent('inventory:client:ItemBox', targetId, QBCore.Shared.Items["comprehensive_evidence"], "add")
        TriggerClientEvent('QBCore:Notify', targetId, "Sample comprehensive evidence spawned", "success")
        
        if targetId ~= source then
            TriggerClientEvent('QBCore:Notify', source, "Comprehensive evidence given to player " .. targetId, "success")
        end
    else
        TriggerClientEvent('QBCore:Notify', source, "Player not found", "error")
    end
end, false)

-- Function to create comprehensive evidence from server-side
function CreateComprehensiveEvidenceFromServer(evidenceData, suspectId)
    local comprehensiveEvidence = {
        id = "comprehensive_" .. tostring(os.time()) .. math.random(1000, 9999),
        time = os.date("%Y-%m-%d %H:%M:%S"),
        crimeType = evidenceData.crime,
        suspectName = evidenceData.name,
        suspectCitizenId = evidenceData.citizenid,
        weaponUsed = evidenceData.weapon,
        location = evidenceData.coords,
        
        -- Intent Analysis
        intentAnalysis = {
            excessiveViolence = false,
            premeditationEvidence = false,
            flightIndicators = false,
            resistanceEvidence = false,
            victimCount = 0,
            shotsFired = 0,
            vehicleTheft = false
        },
        
        -- Bodycam Integration
        bodycamCorrelation = {
            hasBodycam = false,
            bodycamOfficer = nil,
            bodycamDuration = 0,
            keyMoments = {}
        },
        
        -- Final Charge Determination
        finalCharges = {},
        chargeSeverity = "Unknown"
    }
    
    -- Analyze evidence for intent indicators
    AnalyzeEvidenceForIntent(comprehensiveEvidence, suspectId)
    
    -- Correlate with bodycam data
    CorrelateWithBodycam(comprehensiveEvidence, suspectId)
    
    -- Determine final charges
    DetermineFinalCharges(comprehensiveEvidence)
    
    return comprehensiveEvidence
end

-- Server-side intent analysis
function AnalyzeEvidenceForIntent(comprehensiveEvidence, suspectId)
    local crimeType = comprehensiveEvidence.crimeType
    
    -- Check for excessive violence
    if EvidenceTracking and EvidenceTracking[suspectId] then
        for _, evidence in ipairs(EvidenceTracking[suspectId]) do
            if evidence.type == "Excessive Violence" then
                comprehensiveEvidence.intentAnalysis.excessiveViolence = true
                break
            end
        end
    end
    
    -- Check shot tracking for flight indicators
    if ShotTracking then
        for shotId, shotData in pairs(ShotTracking) do
            if shotData.shooterId == suspectId then
                comprehensiveEvidence.intentAnalysis.shotsFired = comprehensiveEvidence.intentAnalysis.shotsFired + 1
                
                -- Check for fleeing behavior (simplified)
                if shotData.targetId and shotData.targetId ~= suspectId then
                    comprehensiveEvidence.intentAnalysis.flightIndicators = true
                end
            end
        end
    end
    
    -- Check for vehicle theft correlation
    if crimeType:find("robbery") or crimeType:find("theft") then
        comprehensiveEvidence.intentAnalysis.vehicleTheft = true
    end
end

-- Server-side bodycam correlation
function CorrelateWithBodycam(comprehensiveEvidence, suspectId)
    -- This would correlate the evidence with bodycam recordings
    -- Check for bodycam footage that covers the same time/location
    
    -- Placeholder implementation - would need actual bodycam data integration
    comprehensiveEvidence.bodycamCorrelation.hasBodycam = false
    comprehensiveEvidence.bodycamCorrelation.keyMoments = {
        "Suspect fled scene",
        "Suspect fired multiple shots",
        "Suspect attempted to evade police",
        "Suspect showed no signs of surrender"
    }
end

-- Server-side final charge determination
function DetermineFinalCharges(comprehensiveEvidence)
    local baseCharges = GetBaseCharges(comprehensiveEvidence.crimeType)
    local finalCharges = {}
    
    -- Start with base charges
    for _, charge in ipairs(baseCharges) do
        table.insert(finalCharges, charge)
    end
    
    -- Apply intent-based enhancements
    local intent = comprehensiveEvidence.intentAnalysis
    
    if intent.excessiveViolence then
        table.insert(finalCharges, "Aggravated Assault with Extreme Cruelty")
        table.insert(finalCharges, "Cruel and Unusual Violence")
    end
    
    if intent.flightIndicators then
        table.insert(finalCharges, "Flight to Avoid Prosecution")
        table.insert(finalCharges, "Evading Law Enforcement")
    end
    
    if intent.vehicleTheft then
        table.insert(finalCharges, "Grand Theft Auto")
        table.insert(finalCharges, "Unauthorized Use of Vehicle")
    end
    
    if intent.shotsFired > 0 then
        table.insert(finalCharges, "Discharge of Firearm in Commission of Crime")
        table.insert(finalCharges, "Use of Deadly Weapon")
    end
    
    -- Determine charge severity
    if intent.excessiveViolence or intent.flightIndicators then
        comprehensiveEvidence.chargeSeverity = "High"
    elseif intent.shotsFired > 0 then
        comprehensiveEvidence.chargeSeverity = "Medium"
    else
        comprehensiveEvidence.chargeSeverity = "Low"
    end
    
    comprehensiveEvidence.finalCharges = finalCharges
end

-- Server-side base charges
function GetBaseCharges(crimeType)
    local BaseCrimeCharges = {
        ['Robbery'] = {"Robbery", "Theft", "Criminal Trespass"},
        ['Murder'] = {"Murder", "Unlawful Killing"},
        ['Shots Fired'] = {"Discharge of Firearm", "Reckless Endangerment"},
        ['Assault'] = {"Assault", "Bodily Harm"}
    }
    
    return BaseCrimeCharges[crimeType] or {"Unknown Crime"}
end

-- Export functions for client access
exports('CreateComprehensiveEvidenceFromServer', CreateComprehensiveEvidenceFromServer)
