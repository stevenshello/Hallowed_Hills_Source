local QBCore = exports['qb-core']:GetCoreObject()

-- Weapon classification for enhanced charges
local WeaponClassifications = {
    ['Pistol'] = "Firearm",
    ['Combat Pistol'] = "Firearm", 
    ['AP Pistol'] = "Firearm",
    ['SMG'] = "Firearm",
    ['Assault SMG'] = "Firearm",
    ['Assault Rifle'] = "Firearm",
    ['Carbine Rifle'] = "Firearm",
    ['Advanced Rifle'] = "Firearm",
    ['Pump Shotgun'] = "Firearm",
    ['Assault Shotgun'] = "Firearm",
    ['Sniper Rifle'] = "Firearm",
    ['Heavy Sniper'] = "Firearm",
    ['RPG'] = "Destructive Device",
    ['Grenade Launcher'] = "Destructive Device",
    ['Minigun'] = "Firearm",
    ['Stun Gun'] = "Less Lethal Weapon",
    ['Knife'] = "Bladed Weapon",
    ['Melee'] = "Blunt Force Weapon"
}

-- REALISTIC TWO-STAGE CHARGING SYSTEM
-- Stage 1: Primary Arrest Charges (Field Charges)
-- Stage 2: Evidence-Based Secondary Charges (Enhancement Layer)

-- Primary Arrest Charges (Base Charge Layer)
-- These are the main charges used at arrest based on probable cause
local PrimaryCharges = {
    ['Robbery'] = "Robbery",
    ['Armed Robbery'] = "Armed Robbery",
    ['Burglary'] = "Burglary", 
    ['Bank Robbery'] = "Bank Robbery",
    ['Grand Theft Auto'] = "Grand Theft Auto",
    ['Assault'] = "Aggravated Assault",
    ['Attempted Murder'] = "Attempted Murder",
    ['Murder'] = "Homicide",
    ['Capital Murder'] = "Capital Murder",
    ['Shots Fired'] = "Unlawful Discharge of a Firearm",
    ['Unlawful Discharge of a Firearm'] = "Unlawful Discharge of a Firearm",
    ['Breaking and Entering'] = "Breaking and Entering",
    ['Terrorism'] = "Domestic Terrorism"
}

-- Weapon Enhancements
local WeaponEnhancements = {
    ['Firearm'] = "Use of a Firearm in Commission of a Felony",
    ['Automatic Weapon'] = "Use of Prohibited Automatic Weapon",
    ['Explosive'] = "Use of Explosive Device",
    ['Deadly Weapon'] = "Use of a Deadly Weapon",
    ['Melee'] = "Use of Bladed/Blunt Weapon",
    ['Vehicle'] = "Reckless Driving"
}

-- Violence Enhancements
local ViolenceEnhancements = {
    ['Officer Victim'] = "Crimes Against Peace Officer",
    ['Excessive Force'] = "Extreme Cruelty Enhancement",
    ['Multiple Victims'] = "Multiple Victim Enhancement",
    ['Gang Related'] = "Criminal Gang Activity Enhancement",
    ['Child Victim'] = "Crimes Against Minor",
    ['Elderly Victim'] = "Crimes Against Elderly"
}

-- Intent/Planning Enhancements
local IntentEnhancements = {
    ['Conspiracy'] = "Criminal Conspiracy",
    ['Organized'] = "Organized Criminal Activity",
    ['Premeditated'] = "Premeditated Offense",
    ['Terrorism'] = "Terrorism Enhancement",
    ['Flight'] = "Flight to Avoid Prosecution",
    ['Evidence Destruction'] = "Evidence Tampering"
}

-- Federal Enhancements
local FederalEnhancements = {
    ['Government Target'] = "Federal Crime Enhancement",
    ['Interstate Crime'] = "Interstate Criminal Activity",
    ['Federal Property'] = "Crimes Against Federal Property",
    ['Official Victim'] = "Crimes Against Federal Official"
}

-- Base Crime Charges for Evidence Analysis
local BaseCrimeCharges = {
    ['Murder'] = {
        base = "Homicide",
        severity = "High",
        base_sentence = "15 years to life"
    },
    ['Robbery'] = {
        base = "Robbery",
        severity = "Medium",
        base_sentence = "5-15 years"
    },
    ['Assault'] = {
        base = "Aggravated Assault",
        severity = "Medium",
        base_sentence = "3-10 years"
    },
    ['Burglary'] = {
        base = "Burglary",
        severity = "Low",
        base_sentence = "1-5 years"
    },
    ['Shots Fired'] = {
        base = "Unlawful Discharge of a Firearm",
        severity = "Low",
        base_sentence = "1-3 years"
    },
    ['Use of Explosive Device'] = {
        base = "Use of Explosive Device",
        severity = "High",
        base_sentence = "10-25 years"
    },
    ['Drug Manufacturing'] = {
        base = "Drug Manufacturing",
        severity = "Medium",
        base_sentence = "5-15 years"
    },
    ['Drug Manufacturing with Explosion'] = {
        base = "Drug Manufacturing with Explosion",
        severity = "High",
        base_sentence = "15-30 years"
    },
    ['Grand Theft Auto'] = {
        base = "Grand Theft Auto",
        severity = "Medium",
        base_sentence = "5-15 years"
    }
}

-- Federal Terrorism Charges (For Wampa-Level Criminals)
local FederalTerrorismCharges = {
    ['Domestic Terrorism'] = {
        base = "Domestic Terrorism",
        base_charges = {
            "Domestic Terrorism",
            "Use of Weapon of Mass Destruction",
            "Conspiracy to Commit Terrorism"
        },
        death_penalty_eligible = false,
        federal_charge = true
    },
    
    ['Kidnapping Government Official'] = {
        base = "Kidnapping Government Official",
        base_charges = {
            "Kidnapping of Government Official",
            "Hostage Taking",
            "Terrorism Against Government Official"
        },
        death_penalty_eligible = true,
        federal_charge = true
    },
    
    ['Bombing Government Property'] = {
        base = "Bombing Government Property",
        base_charges = {
            "Bombing of Government Property",
            "Arson of Government Property",
            "Destruction of Government Property"
        },
        death_penalty_eligible = true,
        federal_charge = true
    },
    
    ['Computer Terrorism'] = {
        base = "Computer Terrorism",
        base_charges = {
            "Computer Fraud and Abuse",
            "Unauthorized Access to Critical Infrastructure",
            "Cyber Terrorism"
        },
        death_penalty_eligible = false,
        federal_charge = true
    },
    
    ['Mass Murder'] = {
        base = "Mass Murder",
        base_charges = {
            "Mass Murder",
            "Murder of Multiple Victims",
            "Terrorism Resulting in Death"
        },
        death_penalty_eligible = true,
        federal_charge = true
    }
}

-- Evidence-Based Intent Determination System
local EvidenceTracking = {}
local ShotTracking = {}

-- Track shots fired at specific targets
local function TrackShot(targetId, shooterId, weapon, coords, targetHealth)
    local shotId = tostring(os.time()) .. math.random(1000, 9999)
    
    ShotTracking[shotId] = {
        targetId = targetId,
        shooterId = shooterId,
        weapon = weapon,
        coords = coords,
        targetHealth = targetHealth,
        time = os.time(),
        isDead = targetHealth <= 0
    }
    
    print("[EVIDENCE] Shot tracked: Target=" .. tostring(targetId) .. " Shooter=" .. tostring(shooterId) .. " Dead=" .. tostring(targetHealth <= 0))
    
    -- Check for excessive shooting (shooting a dead target)
    CheckForExcessiveShooting(targetId, shooterId)
end

-- Check if someone is shooting a dead target (shows pure intent)
local function CheckForExcessiveShooting(targetId, shooterId)
    local deadTargetShots = 0
    local recentShots = {}
    
    -- Look for shots at this target in the last 10 seconds
    for shotId, shotData in pairs(ShotTracking) do
        if shotData.targetId == targetId and shotData.time > os.time() - 10 then
            table.insert(recentShots, shotData)
            if shotData.isDead then
                deadTargetShots = deadTargetShots + 1
            end
        end
    end
    
    -- If shooting a dead target 3+ times, mark as excessive violence
    if deadTargetShots >= 3 then
        print("[EVIDENCE] EXCESSIVE VIOLENCE DETECTED: Shooting dead target " .. deadTargetShots .. " times")
        
        -- Store evidence of excessive violence
        if not EvidenceTracking[shooterId] then
            EvidenceTracking[shooterId] = {}
        end
        
        table.insert(EvidenceTracking[shooterId], {
            type = "Excessive Violence",
            description = "Shooting victim after death (" .. deadTargetShots .. " shots)",
            time = os.time(),
            severity = "High"
        })
    end
end

-- REALISTIC EVIDENCE-BASED CHARGE GENERATOR
-- Automatically applies enhancements based on evidence flags
local function GenerateRealisticCharges(crimeType, weaponUsed, evidenceData, shooterId)
    local charges = {}
    local isFederalCase = false
    local deathPenaltyEligible = false
    
    -- Special case: Reckless Driving should not be processed as homicide
    if crimeType == "Reckless Driving" then
        table.insert(charges, "Homicide")
        table.insert(charges, "Reckless Driving")
        return charges, isFederalCase, deathPenaltyEligible
    end
    
    -- Stage 1: Primary Arrest Charge (Field Charge)
    local primaryCharge = PrimaryCharges[crimeType] or "Homicide"
    table.insert(charges, primaryCharge)
    
    -- Stage 2: Evidence-Based Secondary Charges (Enhancement Layer)
    
    -- Weapon Enhancements
    if weaponUsed and weaponUsed ~= "Unknown Weapon" then
        local weaponClass = WeaponClassifications[weaponUsed] or "Deadly Weapon"
        if weaponClass == "Firearm" then
            table.insert(charges, WeaponEnhancements['Firearm'])
        elseif weaponClass == "Destructive Device" then
            table.insert(charges, WeaponEnhancements['Explosive'])
        elseif weaponClass == "Bladed Weapon" or weaponClass == "Blunt Force Weapon" then
            table.insert(charges, WeaponEnhancements['Melee'])
        else
            table.insert(charges, WeaponEnhancements['Deadly Weapon'])
        end
    end
    
    -- Violence Enhancements
    if evidenceData.officerInvolved then
        table.insert(charges, ViolenceEnhancements['Officer Victim'])
    end
    
    if evidenceData.excessiveViolence then
        table.insert(charges, ViolenceEnhancements['Excessive Force'])
    end
    
    if evidenceData.multipleVictims then
        table.insert(charges, ViolenceEnhancements['Multiple Victims'])
    end
    
    if evidenceData.gangIndicators then
        table.insert(charges, ViolenceEnhancements['Gang Related'])
    end
    
    if evidenceData.childVictim then
        table.insert(charges, ViolenceEnhancements['Child Victim'])
    end
    
    if evidenceData.elderlyVictim then
        table.insert(charges, ViolenceEnhancements['Elderly Victim'])
    end
    
    -- Intent/Planning Enhancements
    if evidenceData.conspiracy then
        table.insert(charges, IntentEnhancements['Conspiracy'])
    end
    
    if evidenceData.organized then
        table.insert(charges, IntentEnhancements['Organized'])
    end
    
    if evidenceData.premeditated then
        table.insert(charges, IntentEnhancements['Premeditated'])
    end
    
    if evidenceData.terrorism then
        table.insert(charges, IntentEnhancements['Terrorism'])
    end
    
    if evidenceData.flight then
        table.insert(charges, IntentEnhancements['Flight'])
    end
    
    if evidenceData.evidenceDestruction then
        table.insert(charges, IntentEnhancements['Evidence Destruction'])
    end
    
    -- Federal Enhancements
    if evidenceData.governmentTarget then
        table.insert(charges, FederalEnhancements['Government Target'])
        isFederalCase = true
    end
    
    if evidenceData.interstate then
        table.insert(charges, FederalEnhancements['Interstate Crime'])
        isFederalCase = true
    end
    
    if evidenceData.federalProperty then
        table.insert(charges, FederalEnhancements['Federal Property'])
        isFederalCase = true
    end
    
    if evidenceData.federalOfficial then
        table.insert(charges, FederalEnhancements['Official Victim'])
        isFederalCase = true
    end
    
    -- Check for federal terrorism charges
    if evidenceData.terrorismIndicators and #evidenceData.terrorismIndicators >= 3 then
        local federalCharge = FederalTerrorismCharges['Domestic Terrorism']
        isFederalCase = true
        deathPenaltyEligible = federalCharge.death_penalty_eligible
        
        -- Replace primary charge with federal terrorism
        charges[1] = federalCharge.base
        for _, charge in ipairs(federalCharge.base_charges) do
            if charge ~= federalCharge.base then
                table.insert(charges, charge)
            end
        end
    end
    
    -- Check for death penalty eligibility
    if isFederalCase then
        if evidenceData.governmentTarget or evidenceData.massCasualty or evidenceData.hostageSituation then
            deathPenaltyEligible = true
        end
    end
    
    -- Special case: Officer murder automatically becomes capital murder
    if evidenceData.officerInvolved and (crimeType == "Murder" or crimeType == "Homicide") then
        charges[1] = "Capital Murder"
        table.insert(charges, "Murder of Peace Officer")
    end
    
    -- Special case: Multiple victims enhancement
    if evidenceData.multipleVictims then
        if charges[1] == "Murder" or charges[1] == "Homicide" then
            charges[1] = "Mass Murder"
        end
    end
    
    return charges, isFederalCase, deathPenaltyEligible
end

-- Legacy function for backward compatibility
local function DetermineFinalCharges(crimeType, weaponUsed, evidenceData, shooterId)
    return GenerateRealisticCharges(crimeType, weaponUsed, evidenceData, shooterId)
end

-- Death Penalty Determination System
local function DetermineDeathPenaltyEligibility(finalCharges, evidenceData, shooterId)
    local shooterEvidence = EvidenceTracking[shooterId] or {}
    local deathPenaltyFactors = {}
    local deathPenaltyEligible = false
    
    -- Check for death penalty eligible charges
    for _, charge in ipairs(finalCharges) do
        if charge:find("Capital Murder") or 
           charge:find("Mass Murder") or 
           charge:find("Kidnapping of Government Official") or
           charge:find("Terrorism Against Government Official") or
           charge:find("Terrorism Resulting in Death") then
            deathPenaltyEligible = true
            table.insert(deathPenaltyFactors, "Death Penalty Eligible Charge: " .. charge)
        end
    end
    
    -- Check for aggravating factors
    local aggravatingFactors = {
        ["Multiple Officer Deaths"] = evidenceData.officerDeaths and evidenceData.officerDeaths >= 2,
        ["Excessive Violence"] = false,
        ["Terrorism Enhancement"] = evidenceData.terrorismIndicators and #evidenceData.terrorismIndicators >= 3,
        ["Government Target"] = evidenceData.governmentTarget,
        ["Mass Casualty Event"] = evidenceData.massCasualty,
        ["Hostage Taking"] = evidenceData.hostageSituation,
        ["Prior Violent Crimes"] = evidenceData.priorViolentCrimes or false
    }
    
    -- Check for excessive violence evidence
    for _, evidence in ipairs(shooterEvidence) do
        if evidence.type == "Excessive Violence" then
            aggravatingFactors["Excessive Violence"] = true
            table.insert(deathPenaltyFactors, "Aggravating Factor: Excessive Violence")
        end
    end
    
    -- Add other aggravating factors
    for factor, present in pairs(aggravatingFactors) do
        if present then
            table.insert(deathPenaltyFactors, "Aggravating Factor: " .. factor)
        end
    end
    
    -- Final determination
    if deathPenaltyEligible and #deathPenaltyFactors >= 3 then
        deathPenaltyEligible = true
    else
        deathPenaltyEligible = false
    end
    
    return deathPenaltyEligible, deathPenaltyFactors
end

-- Bodycam Evidence Collection (Enhanced with Live Game Footage)
local BodycamRecordings = {}

local function StartBodycamRecording(officerId, duration)
    local recordingId = "bodycam_" .. tostring(os.time()) .. math.random(1000, 9999)
    
    -- Initialize live recording data
    local recordingData = {
        id = recordingId,
        officerId = officerId,
        startTime = os.time(),
        duration = duration,
        endTime = os.time() + duration,
        coords = {},
        actions = {},
        shotsFired = 0,
        targetsHit = {},
        excessiveForce = false,
        complianceIssues = false,
        liveFootage = {
            playerView = {},
            weaponAim = {},
            interactions = {},
            audioCues = {}
        }
    }
    
    BodycamRecordings[recordingId] = recordingData
    
    -- Start live recording process
    Citizen.CreateThread(function()
        local playerPed = GetPlayerPed(GetPlayerFromServerId(officerId))
        local startTime = GetGameTimer()
        
        while GetGameTimer() - startTime < (duration * 1000) do
            Citizen.Wait(100) -- Record every 100ms for smooth footage
            
            local currentPed = GetPlayerPed(GetPlayerFromServerId(officerId))
            local currentCoords = GetEntityCoords(currentPed)
            local currentHeading = GetEntityHeading(currentPed)
            local currentWeapon = GetSelectedPedWeapon(currentPed)
            local currentHealth = GetEntityHealth(currentPed)
            
            -- Record player view and actions
            table.insert(recordingData.liveFootage.playerView, {
                time = GetGameTimer() - startTime,
                coords = currentCoords,
                heading = currentHeading,
                weapon = currentWeapon,
                health = currentHealth
            })
            
            -- Track weapon usage and interactions
            if currentWeapon ~= -1569615261 then -- Not fists
                table.insert(recordingData.liveFootage.weaponAim, {
                    time = GetGameTimer() - startTime,
                    weapon = currentWeapon,
                    aimCoords = GetOffsetFromEntityInWorldCoords(currentPed, 0.0, 5.0, 0.0)
                })
            end
            
            -- Check for nearby entities and interactions
            local nearbyPeds = GetNearbyPeds(currentPed, 10.0)
            for _, ped in ipairs(nearbyPeds) do
                if DoesEntityExist(ped) then
                    table.insert(recordingData.liveFootage.interactions, {
                        time = GetGameTimer() - startTime,
                        type = "ped_nearby",
                        ped = ped,
                        distance = #(currentCoords - GetEntityCoords(ped))
                    })
                end
            end
            
            -- Track vehicle interactions
            local vehicle = GetVehiclePedIsIn(currentPed, false)
            if DoesEntityExist(vehicle) then
                table.insert(recordingData.liveFootage.interactions, {
                    time = GetGameTimer() - startTime,
                    type = "vehicle_enter",
                    vehicle = vehicle,
                    model = GetEntityModel(vehicle)
                })
            end
        end
        
        -- Recording complete
        recordingData.endTime = GetGameTimer()
        recordingData.duration = (recordingData.endTime - recordingData.startTime) / 1000
        
        print("[BODYCAM] Live recording complete: " .. recordingId .. " Duration: " .. recordingData.duration .. "s")
    end)
    
    return recordingId
end

local function StopBodycamRecording(recordingId)
    local recording = BodycamRecordings[recordingId]
    if recording then
        recording.endTime = os.time()
        recording.duration = recording.endTime - recording.startTime
        
        -- Analyze the recorded footage
        local analysis = AnalyzeBodycamFootage(recording)
        
        -- Create final evidence package
        local bodycamEvidence = {
            id = recordingId,
            type = "Live Bodycam Recording",
            officerId = recording.officerId,
            coords = recording.coords,
            duration = recording.duration,
            time = os.date("%Y-%m-%d %H:%M:%S", recording.startTime),
            analysis = analysis,
            liveFootage = recording.liveFootage,
            rawData = recording
        }
        
        print("[BODYCAM] Evidence package created: " .. recordingId .. " Duration: " .. recording.duration .. "s")
        return bodycamEvidence
    end
    return nil
end

local function AnalyzeBodycamFootage(recording)
    local analysis = {
        shotsFired = 0,
        targetsHit = {},
        excessiveForce = false,
        complianceIssues = false,
        highSpeedChase = false,
        vehiclePursuit = false,
        multipleSuspects = false,
        officerDown = false,
        backupRequested = false,
        taserUsed = false,
        pepperSprayUsed = false
    }
    
    -- Analyze live footage for key events
    for _, action in ipairs(recording.liveFootage.playerView) do
        -- Check for weapon usage
        if action.weapon ~= -1569615261 then -- Not fists
            analysis.shotsFired = analysis.shotsFired + 1
        end
        
        -- Check for health drops (officer injured)
        if action.health < 150 then
            analysis.officerDown = true
        end
    end
    
    -- Analyze interactions
    for _, interaction in ipairs(recording.liveFootage.interactions) do
        if interaction.type == "vehicle_enter" then
            analysis.vehiclePursuit = true
        end
        
        if interaction.type == "ped_nearby" and interaction.distance < 2.0 then
            analysis.complianceIssues = true
        end
    end
    
    -- Check for excessive force indicators
    if analysis.shotsFired > 10 then
        analysis.excessiveForce = true
    end
    
    -- Check for multiple suspects
    local suspectCount = 0
    for _, interaction in ipairs(recording.liveFootage.interactions) do
        if interaction.type == "ped_nearby" then
            suspectCount = suspectCount + 1
        end
    end
    
    if suspectCount > 3 then
        analysis.multipleSuspects = true
    end
    
    return analysis
end

-- Bodycam Evidence Collection
local function CollectBodycamEvidence(officerId, coords, duration)
    -- Start live recording
    local recordingId = StartBodycamRecording(officerId, duration)
    
    -- Wait for recording to complete
    Citizen.Wait(duration * 1000)
    
    -- Stop recording and get evidence
    local bodycamEvidence = StopBodycamRecording(recordingId)
    
    if bodycamEvidence then
        print("[BODYCAM] Live evidence collected: " .. bodycamEvidence.id .. " Duration: " .. bodycamEvidence.duration .. "s")
        return bodycamEvidence
    else
        print("[BODYCAM] Failed to collect live evidence")
        return nil
    end
end

-- Investigator Evidence Analysis
local function AnalyzeEvidenceCollection(investigatorId, crimeSceneCoords)
    local analysisId = "analysis_" .. tostring(os.time()) .. math.random(1000, 9999)
    
    -- Simulate comprehensive evidence analysis
    local evidenceAnalysis = {
        id = analysisId,
        investigatorId = investigatorId,
        coords = crimeSceneCoords,
        time = os.date("%Y-%m-%d %H:%M:%S"),
        findings = {
            shooterIdentity = nil,
            victimStatus = "Unknown",
            weaponType = "Unknown",
            intentIndicators = {},
            excessiveViolence = false,
            premeditationEvidence = false
        }
    }
    
    print("[INVESTIGATION] Analysis started: " .. analysisId)
    return evidenceAnalysis
end

-- Weapon classification for enhanced charges
local WeaponClassifications = {
    ['Pistol'] = "Firearm",
    ['Combat Pistol'] = "Firearm", 
    ['AP Pistol'] = "Firearm",
    ['SMG'] = "Firearm",
    ['Assault SMG'] = "Firearm",
    ['Assault Rifle'] = "Firearm",
    ['Carbine Rifle'] = "Firearm",
    ['Advanced Rifle'] = "Firearm",
    ['Pump Shotgun'] = "Firearm",
    ['Assault Shotgun'] = "Firearm",
    ['Sniper Rifle'] = "Firearm",
    ['Heavy Sniper'] = "Firearm",
    ['RPG'] = "Destructive Device",
    ['Grenade Launcher'] = "Destructive Device",
    ['Minigun'] = "Firearm",
    ['Stun Gun'] = "Less Lethal Weapon",
    ['Knife'] = "Bladed Weapon",
    ['Melee'] = "Blunt Force Weapon"
}

-- Get appropriate charges based on crime type
local function GetCrimeCharges(crimeType)
    local chargeInfo = CrimeCharges[crimeType] or CrimeCharges['murder']
    return chargeInfo
end

-- Enhance charges based on weapon used
local function EnhanceCharges(charges, weaponName)
    local enhancedCharges = {}
    
    -- Add weapon enhancement to relevant charges
    for _, charge in ipairs(charges) do
        table.insert(enhancedCharges, charge)
        
        -- Add weapon enhancement if applicable
        if weaponName and weaponName ~= "Unknown Weapon" then
            local weaponClass = WeaponClassifications[weaponName] or "Deadly Weapon"
            if charge:find("Murder") or charge:find("Robbery") or charge:find("Assault") then
                table.insert(enhancedCharges, charge .. " with a " .. weaponClass)
            end
        end
    end
    
    return enhancedCharges
end

-- Bodycam Evidence Item (Enhanced with Live Game Footage Analysis)
QBCore.Functions.CreateUseableItem("bodycam_evidence", function(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    local evidenceData = item.info and item.info.bodycam or {}
    
    -- Get bodycam information
    local officerName = evidenceData.officerName or "Unknown Officer"
    local duration = evidenceData.duration or 0
    local coords = evidenceData.coords or {x=0, y=0, z=0}
    local analysis = evidenceData.analysis or {}
    local liveFootage = evidenceData.liveFootage or {}
    
    -- Create detailed bodycam analysis display
    local analysisText = "=== LIVE BODYCAM EVIDENCE ANALYSIS ===\n\n"
    analysisText = analysisText .. "Officer: " .. officerName .. "\n"
    analysisText = analysisText .. "Recording Duration: " .. duration .. " seconds\n"
    analysisText = analysisText .. "Location: X: " .. string.format("%.2f", coords.x) .. ", Y: " .. string.format("%.2f", coords.y) .. ", Z: " .. string.format("%.2f", coords.z) .. "\n"
    analysisText = analysisText .. "Time: " .. (evidenceData.time or "Unknown") .. "\n\n"
    
    -- Add live footage analysis
    analysisText = analysisText .. "=== LIVE GAME FOOTAGE ANALYSIS ===\n"
    analysisText = analysisText .. "Player View Recordings: " .. #liveFootage.playerView .. "\n"
    analysisText = analysisText .. "Weapon Aim Tracking: " .. #liveFootage.weaponAim .. "\n"
    analysisText = analysisText .. "Interactions Recorded: " .. #liveFootage.interactions .. "\n\n"
    
    -- Add analysis findings
    analysisText = analysisText .. "=== RECORDING ANALYSIS ===\n"
    analysisText = analysisText .. "Shots Fired: " .. (analysis.shotsFired or 0) .. "\n"
    analysisText = analysisText .. "Targets Hit: " .. #(analysis.targetsHit or {}) .. "\n"
    analysisText = analysisText .. "Excessive Force: " .. (analysis.excessiveForce and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Compliance Issues: " .. (analysis.complianceIssues and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "High Speed Chase: " .. (analysis.highSpeedChase and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Vehicle Pursuit: " .. (analysis.vehiclePursuit and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Multiple Suspects: " .. (analysis.multipleSuspects and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Officer Down: " .. (analysis.officerDown and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Backup Requested: " .. (analysis.backupRequested and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Taser Used: " .. (analysis.taserUsed and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Pepper Spray Used: " .. (analysis.pepperSprayUsed and "YES" or "NO") .. "\n\n"
    
    -- Add critical incident indicators
    if analysis.excessiveForce then
        analysisText = analysisText .. "⚠️ CRITICAL: EXCESSIVE FORCE DETECTED ⚠️\n"
    end
    if analysis.officerDown then
        analysisText = analysisText .. "⚠️ CRITICAL: OFFICER INJURED ⚠️\n"
    end
    if analysis.highSpeedChase then
        analysisText = analysisText .. "⚠️ CRITICAL: HIGH SPEED CHASE ⚠️\n"
    end
    if analysis.multipleSuspects then
        analysisText = analysisText .. "⚠️ CRITICAL: MULTIPLE SUSPECTS ⚠️\n"
    end
    
    -- Display the analysis to the player
    TriggerClientEvent('QBCore:Notify', source, analysisText, "primary", 20000)
    
    -- Log to server console for debugging
    print("[BODYCAM] Player " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. " analyzed live bodycam evidence:")
    print("  Officer: " .. officerName)
    print("  Duration: " .. duration .. "s")
    print("  Live Recordings: " .. #liveFootage.playerView .. " player views, " .. #liveFootage.weaponAim .. " weapon aims, " .. #liveFootage.interactions .. " interactions")
    print("  Shots Fired: " .. (analysis.shotsFired or 0))
    print("  Excessive Force: " .. (analysis.excessiveForce and "YES" or "NO"))
    print("  Critical Incidents: " .. (analysis.officerDown and "Officer Down, " or "") .. (analysis.highSpeedChase and "High Speed Chase, " or "") .. (analysis.multipleSuspects and "Multiple Suspects" or ""))
end)

-- Investigator Evidence Analysis Item
QBCore.Functions.CreateUseableItem("investigator_evidence", function(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    local evidenceData = item.info and item.info.investigation or {}
    
    -- Get investigation information
    local investigatorName = evidenceData.investigatorName or "Unknown Investigator"
    local coords = evidenceData.coords or {x=0, y=0, z=0}
    local findings = evidenceData.findings or {}
    
    -- Create detailed investigation analysis display
    local analysisText = "=== INVESTIGATOR EVIDENCE ANALYSIS ===\n\n"
    analysisText = analysisText .. "Investigator: " .. investigatorName .. "\n"
    analysisText = analysisText .. "Analysis ID: " .. (evidenceData.id or "Unknown") .. "\n"
    analysisText = analysisText .. "Location: X: " .. string.format("%.2f", coords.x) .. ", Y: " .. string.format("%.2f", coords.y) .. ", Z: " .. string.format("%.2f", coords.z) .. "\n"
    analysisText = analysisText .. "Time: " .. (evidenceData.time or "Unknown") .. "\n\n"
    
    -- Add investigation findings
    analysisText = analysisText .. "=== INVESTIGATION FINDINGS ===\n"
    analysisText = analysisText .. "Shooter Identity: " .. (findings.shooterIdentity or "Unknown") .. "\n"
    analysisText = analysisText .. "Victim Status: " .. (findings.victimStatus or "Unknown") .. "\n"
    analysisText = analysisText .. "Weapon Type: " .. (findings.weaponType or "Unknown") .. "\n"
    analysisText = analysisText .. "Excessive Violence: " .. (findings.excessiveViolence and "YES" or "NO") .. "\n"
    analysisText = analysisText .. "Premeditation Evidence: " .. (findings.premeditationEvidence and "YES" or "NO") .. "\n\n"
    
    -- Add intent indicators
    if findings.intentIndicators and #findings.intentIndicators > 0 then
        analysisText = analysisText .. "=== INTENT INDICATORS ===\n"
        for i, indicator in ipairs(findings.intentIndicators) do
            analysisText = analysisText .. i .. ". " .. indicator .. "\n"
        end
        analysisText = analysisText .. "\n"
    end
    
    -- Display the analysis to the player
    TriggerClientEvent('QBCore:Notify', source, analysisText, "info", 15000)
    
    -- Log to server console for debugging
    print("[INVESTIGATION] Player " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. " analyzed investigation evidence:")
    print("  Investigator: " .. investigatorName)
    print("  Shooter: " .. (findings.shooterIdentity or "Unknown"))
    print("  Excessive Violence: " .. (findings.excessiveViolence and "YES" or "NO"))
    print("  Premeditation: " .. (findings.premeditationEvidence and "YES" or "NO"))
end)

-- Standard Evidence Bag Analysis (Updated for Intent System)
QBCore.Functions.CreateUseableItem("evidence_bag", function(source, item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    local evidenceData = item.info and item.info.evidence or {}
    
    -- Get crime information
    local crimeType = evidenceData.crime or "Unknown"
    local weaponUsed = evidenceData.weapon or "Unknown Weapon"
    local suspectName = evidenceData.name or "Unknown"
    local timeOfCrime = evidenceData.time or "Unknown"
    local location = evidenceData.coords and string.format("X: %.2f, Y: %.2f, Z: %.2f", evidenceData.coords.x, evidenceData.coords.y, evidenceData.coords.z) or "Unknown"
    local citizenId = evidenceData.citizenid or "Unknown"
    local evidenceId = evidenceData.id or "Unknown"
    local victimName = evidenceData.victimName or "Unknown"
    local victimCitizenId = evidenceData.victimCitizenId or "Unknown"
    
    -- Debug weapon information
    print("[EVIDENCE BAG] Weapon data:", weaponUsed, "Raw weapon:", evidenceData.weapon)
    print("[EVIDENCE BAG] Suspect data:", suspectName, "Citizen ID:", citizenId)
    
    -- Get final charges based on evidence and intent
    local finalCharges, isFederalCase, deathPenaltyEligible = DetermineFinalCharges(crimeType, weaponUsed, evidenceData, source)
    local hasExcessiveViolence = evidenceData.excessiveViolence or false
    local baseInfo = BaseCrimeCharges[crimeType] or BaseCrimeCharges['Murder']
    
    -- CRITICAL FIX: Check isHomicide flag instead of weapon-based homicide detection
    -- This prevents robbery evidence from being misclassified as homicide
    local isHomicide = evidenceData.isHomicide or false
    
    -- Determine death penalty eligibility
    local deathPenaltyEligible, deathPenaltyFactors = DetermineDeathPenaltyEligibility(finalCharges, evidenceData, source)
    
    -- Create detailed evidence analysis display
    local analysisText = "=== EVIDENCE BAG ANALYSIS ===\n\n"
    analysisText = analysisText .. "Evidence ID: " .. evidenceId .. "\n"
    analysisText = analysisText .. "Suspect: " .. suspectName .. "\n"
    analysisText = analysisText .. "Suspect Citizen ID: " .. citizenId .. "\n"
    analysisText = analysisText .. "Victim: " .. victimName .. "\n"
    analysisText = analysisText .. "Victim Citizen ID: " .. victimCitizenId .. "\n"
    analysisText = analysisText .. "Crime Type: " .. crimeType .. "\n"
    analysisText = analysisText .. "Weapon Used: " .. weaponUsed .. "\n"
    analysisText = analysisText .. "Time of Crime: " .. timeOfCrime .. "\n"
    analysisText = analysisText .. "Location: " .. location .. "\n"
    
    -- Add federal case indicator
    if isFederalCase then
        analysisText = analysisText .. "⚠️ FEDERAL CASE: TERRORISM CHARGES APPLY ⚠️\n"
        analysisText = analysisText .. "Jurisdiction: Federal Bureau of Investigation\n\n"
    end
    
    -- Add intent analysis
    if hasExcessiveViolence then
        analysisText = analysisText .. "⚠️ INTENT ANALYSIS: EXCESSIVE VIOLENCE DETECTED ⚠️\n"
        analysisText = analysisText .. "Evidence suggests post-mortem violence indicating extreme cruelty\n\n"
    end
    
    -- Add death penalty warning
    if deathPenaltyEligible then
        analysisText = analysisText .. "⚠️ DEATH PENALTY ELIGIBLE ⚠️\n"
        analysisText = analysisText .. "Maximum sentencing: Death by lethal injection\n\n"
    end
    
    -- Add charges
    analysisText = analysisText .. "=== FINAL CHARGES ===\n"
    for i, charge in ipairs(finalCharges) do
        analysisText = analysisText .. i .. ". " .. charge .. "\n"
    end
    
    -- Add death penalty factors if applicable
    if deathPenaltyEligible and #deathPenaltyFactors > 0 then
        analysisText = analysisText .. "\n=== DEATH PENALTY FACTORS ===\n"
        for i, factor in ipairs(deathPenaltyFactors) do
            analysisText = analysisText .. i .. ". " .. factor .. "\n"
        end
    end
    
    -- Add sentencing recommendation
    local sentencingText = "\n=== SENTENCING RECOMMENDATION ===\n"
    if deathPenaltyEligible then
        sentencingText = sentencingText .. "Maximum Sentence: Death Penalty\n"
        sentencingText = sentencingText .. "Recommendation: Seek federal prosecution\n"
    elseif isFederalCase then
        sentencingText = sentencingText .. "Federal Sentence: 25 years to life\n"
        sentencingText = sentencingText .. "Recommendation: Federal court jurisdiction\n"
    else
        sentencingText = sentencingText .. "State Sentence: 15 years to life\n"
        sentencingText = sentencingText .. "Recommendation: Maximum state sentencing\n"
    end
    
    analysisText = analysisText .. sentencingText
    
    -- Display the analysis to the player
    TriggerClientEvent('QBCore:Notify', source, analysisText, "error", 25000)
    
    -- Log to server console for debugging
    print("[EVIDENCE BAG] Player " .. Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname .. " analyzed evidence:")
    print("  Evidence ID: " .. evidenceId)
    print("  Suspect: " .. suspectName)
    print("  Suspect Citizen ID: " .. citizenId)
    print("  Victim: " .. victimName)
    print("  Victim Citizen ID: " .. victimCitizenId)
    print("  Crime: " .. baseInfo.base .. " (" .. crimeType .. ")")
    print("  Weapon: " .. weaponUsed)
    print("  Federal Case: " .. (isFederalCase and "YES" or "NO"))
    print("  Death Penalty Eligible: " .. (deathPenaltyEligible and "YES" or "NO"))
    print("  Charges: " .. table.concat(finalCharges, ", "))
    print("  Time: " .. timeOfCrime)
    print("  Location: " .. location)
    
    if hasExcessiveViolence then
        print("  ⚠️ EXCESSIVE VIOLENCE DETECTED")
    end
end)

-- Bodycam Command for Officers
RegisterCommand("collect_bodycam", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Check if player is an officer
    if not Config.PoliceJobs[Player.PlayerData.job.name] then
        TriggerClientEvent('QBCore:Notify', source, "You must be a police officer to use this command", "error")
        return
    end
    
    local duration = tonumber(args[1]) or 30
    local coords = GetEntityCoords(GetPlayerPed(source))
    
    -- Create bodycam evidence
    local bodycamData = CollectBodycamEvidence(source, coords, duration)
    
    -- Give bodycam evidence item to player
    Player.Functions.AddItem('bodycam_evidence', 1, false, { 
        bodycam = {
            officerName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname,
            duration = duration,
            coords = coords,
            time = bodycamData.time,
            analysis = bodycamData.analysis
        }
    })
    
    TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items["bodycam_evidence"], "add")
    TriggerClientEvent('QBCore:Notify', source, "Bodycam evidence collected (" .. duration .. "s recording)", "success")
end, false)

-- Investigator Command for Evidence Analysis
RegisterCommand("analyze_crime_scene", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Check if player has investigator job (detective, CSI, etc.)
    local investigatorJobs = { "police", "detective", "ems" } -- Add more as needed
    local isInvestigator = false
    for _, job in ipairs(investigatorJobs) do
        if Player.PlayerData.job.name == job then
            isInvestigator = true
            break
        end
    end
    
    if not isInvestigator then
        TriggerClientEvent('QBCore:Notify', source, "You must be law enforcement to analyze crime scenes", "error")
        return
    end
    
    local coords = GetEntityCoords(GetPlayerPed(source))
    
    -- Create investigation evidence
    local investigationData = AnalyzeEvidenceCollection(source, coords)
    
    -- Give investigation evidence item to player
    Player.Functions.AddItem('investigator_evidence', 1, false, { 
        investigation = {
            investigatorName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname,
            id = investigationData.id,
            coords = coords,
            time = investigationData.time,
            findings = investigationData.findings
        }
    })
    
    TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items["investigator_evidence"], "add")
    TriggerClientEvent('QBCore:Notify', source, "Crime scene analysis complete", "success")
end, false)

-- Command to clear evidence tracking (for testing)
RegisterCommand("clear_evidence", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Only allow admins or developers to clear evidence
    if Player.PlayerData.permission_level < 4 then
        TriggerClientEvent('QBCore:Notify', source, "Admin access required", "error")
        return
    end
    
    EvidenceTracking = {}
    ShotTracking = {}
    TriggerClientEvent('QBCore:Notify', source, "Evidence tracking cleared", "success")
end, false)

-- Integrate UV Flashlight System
-- UV flashlight functionality is handled by the HH-evidence-bags resource

print("[HH-CRIME] server/main.lua loaded")
