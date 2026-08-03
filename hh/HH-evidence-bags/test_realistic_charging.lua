-- REALISTIC CHARGING SYSTEM TEST SCRIPT
-- This script demonstrates the two-stage charging system in action

local QBCore = exports['qb-core']:GetCoreObject()

-- Test scenarios for realistic charging
local TestScenarios = {
    -- Scenario 1: Store Robbery With Gun
    {
        name = "Store Robbery With Gun",
        description = "Arrest Charge: Robbery + Weapon Enhancement",
        crimeType = "Robbery",
        weaponUsed = "Pistol",
        evidenceData = {
            conspiracy = true,
            officerInvolved = false,
            excessiveViolence = false,
            multipleVictims = false
        },
        expectedCharges = {
            "Robbery",
            "Use of a Firearm in Commission of a Felony",
            "Criminal Conspiracy"
        }
    },
    
    -- Scenario 2: Officer Murder
    {
        name = "Officer Murder",
        description = "Arrest Charge: Capital Murder + Officer Enhancement",
        crimeType = "Murder",
        weaponUsed = "Assault Rifle",
        evidenceData = {
            officerInvolved = true,
            excessiveViolence = true,
            conspiracy = true
        },
        expectedCharges = {
            "Capital Murder",
            "Murder of Peace Officer",
            "Use of a Firearm in Commission of a Felony",
            "Extreme Cruelty Enhancement",
            "Criminal Conspiracy"
        }
    },
    
    -- Scenario 3: Random Shooting (No Victims)
    {
        name = "Random Shooting",
        description = "Arrest Charge: Unlawful Discharge + Reckless Enhancement",
        crimeType = "Shots Fired",
        weaponUsed = "SMG",
        evidenceData = {
            officerInvolved = false,
            excessiveViolence = false,
            recklessEndangerment = true
        },
        expectedCharges = {
            "Unlawful Discharge of a Firearm",
            "Use of a Firearm in Commission of a Felony",
            "Reckless Endangerment"
        }
    },
    
    -- Scenario 4: Wampa-Level Terrorism
    {
        name = "Terrorism Attack",
        description = "Federal Terrorism + Multiple Enhancements",
        crimeType = "Terrorism",
        weaponUsed = "RPG",
        evidenceData = {
            terrorismIndicators = {"explosives", "government target", "mass casualty"},
            governmentTarget = true,
            massCasualty = true,
            explosivesUsed = true,
            officerInvolved = true
        },
        expectedCharges = {
            "Domestic Terrorism",
            "Use of Weapon of Mass Destruction",
            "Conspiracy to Commit Terrorism",
            "Use of Explosive Device",
            "Crimes Against Peace Officer",
            "Federal Crime Enhancement"
        }
    },
    
    -- Scenario 5: Clean Robbery
    {
        name = "Clean Robbery",
        description = "Simple Robbery - No Enhancements",
        crimeType = "Robbery",
        weaponUsed = "None",
        evidenceData = {
            officerInvolved = false,
            excessiveViolence = false,
            conspiracy = false
        },
        expectedCharges = {
            "Robbery"
        }
    },
    
    -- Scenario 6: Gang-Related Assault
    {
        name = "Gang Assault",
        description = "Assault + Gang Enhancement + Multiple Victims",
        crimeType = "Assault",
        weaponUsed = "Knife",
        evidenceData = {
            gangIndicators = true,
            multipleVictims = true,
            officerInvolved = false
        },
        expectedCharges = {
            "Aggravated Assault",
            "Use of Bladed/Blunt Weapon",
            "Criminal Gang Activity Enhancement",
            "Multiple Victim Enhancement"
        }
    }
}

-- Test function to validate realistic charging
local function TestRealisticCharging()
    print("=== REALISTIC CHARGING SYSTEM TEST ===")
    print("Testing two-stage charging system...")
    print("")
    
    for i, scenario in ipairs(TestScenarios) do
        print("TEST " .. i .. ": " .. scenario.name)
        print("Description: " .. scenario.description)
        print("Crime Type: " .. scenario.crimeType)
        print("Weapon: " .. (scenario.weaponUsed or "None"))
        print("Evidence: " .. json.encode(scenario.evidenceData))
        
        -- Import the GenerateRealisticCharges function
        local mainModule = package.loaded["../Downloads/hh-crime-evidence-full-v2/server/main.lua"]
        if mainModule and mainModule.GenerateRealisticCharges then
            local charges, isFederalCase, deathPenaltyEligible = mainModule.GenerateRealisticCharges(
                scenario.crimeType, 
                scenario.weaponUsed, 
                scenario.evidenceData, 
                1 -- shooterId
            )
            
            print("Generated Charges:")
            for j, charge in ipairs(charges) do
                print("  " .. j .. ". " .. charge)
            end
            
            print("Federal Case: " .. (isFederalCase and "YES" or "NO"))
            print("Death Penalty Eligible: " .. (deathPenaltyEligible and "YES" or "NO"))
            
            -- Validate charges
            local isValid = true
            for _, expected in ipairs(scenario.expectedCharges) do
                local found = false
                for _, actual in ipairs(charges) do
                    if actual == expected then
                        found = true
                        break
                    end
                end
                if not found then
                    isValid = false
                    print("  ❌ Missing expected charge: " .. expected)
                end
            end
            
            if isValid then
                print("  ✅ All expected charges present")
            else
                print("  ❌ Test failed - missing charges")
            end
        else
            print("  ❌ Could not load GenerateRealisticCharges function")
        end
        
        print("")
    end
    
    print("=== TEST COMPLETE ===")
end

-- Command to run tests
RegisterCommand("test_charges", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    -- Only allow admins to run tests
    if Player.PlayerData.permission_level < 4 then
        TriggerClientEvent('QBCore:Notify', source, "Admin access required", "error")
        return
    end
    
    TestRealisticCharging()
    TriggerClientEvent('QBCore:Notify', source, "Charging system test complete - check server console", "success")
end, false)

-- Example usage demonstration
local function DemonstrateRealisticCharging()
    print("=== REALISTIC CHARGING SYSTEM DEMONSTRATION ===")
    print("")
    print("This system implements a two-stage charging process:")
    print("")
    print("STAGE 1: Primary Arrest Charge (Field Charge)")
    print("- Based on immediate observable facts at the scene")
    print("- Examples:")
    print("  • Robbery → 'Robbery'")
    print("  • Murder → 'Homicide'")
    print("  • Shots Fired → 'Unlawful Discharge of a Firearm'")
    print("")
    print("STAGE 2: Evidence-Based Secondary Charges (Enhancement Layer)")
    print("- Automatically added based on evidence flags")
    print("- Examples:")
    print("  • Firearm used → 'Use of a Firearm in Commission of a Felony'")
    print("  • Officer victim → 'Crimes Against Peace Officer'")
    print("  • Multiple victims → 'Multiple Victim Enhancement'")
    print("  • Conspiracy → 'Criminal Conspiracy'")
    print("")
    print("REAL-WORLD EXAMPLES:")
    print("")
    print("Example 1: Store Robbery With Gun")
    print("Arrest Charge: Robbery")
    print("Enhancements: Use of Firearm, Criminal Conspiracy")
    print("Final MDT: Robbery, Use of Firearm in Commission of a Felony, Criminal Conspiracy")
    print("")
    print("Example 2: Killing a High Ranking Officer")
    print("Arrest Charge: Capital Murder")
    print("Enhancements: Murder of Peace Officer, Use of Firearm, Terrorism Enhancement")
    print("Final MDT: Capital Murder, Murder of Peace Officer, Use of Firearm in Commission of Felony, Terrorism Enhancement")
    print("")
    print("Example 3: Random Shooting (No Victims)")
    print("Arrest Charge: Unlawful Discharge of Firearm")
    print("Enhancements: Reckless Endangerment, Use of Firearm")
    print("Final MDT: Unlawful Discharge of Firearm, Reckless Endangerment, Use of Firearm in Commission of Felony")
    print("")
    print("This system provides:")
    print("✅ Realistic charge progression")
    print("✅ Evidence-based enhancements")
    print("✅ Federal case detection")
    print("✅ Death penalty eligibility")
    print("✅ Special officer murder handling")
    print("✅ Terrorism detection")
    print("")
end

-- Command to show demonstration
RegisterCommand("demo_charges", function(source, args, rawCommand)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    
    DemonstrateRealisticCharging()
    TriggerClientEvent('QBCore:Notify', source, "Charging system demonstration complete - check server console", "success")
end, false)

print("[TEST] Realistic charging system test script loaded")
print("Use /test_charges to run tests (admin only)")
print("Use /demo_charges to see system demonstration")