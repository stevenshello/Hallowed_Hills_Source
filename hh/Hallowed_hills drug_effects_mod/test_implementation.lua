-- Test script for drug effects and drug test functionality
-- This script can be used to test the complete implementation

-- Test function to simulate drug use and testing
function TestCompleteImplementation()
    local src = source
    local playerId = PlayerId()
    
    print("=== Testing Drug Effects Mod Implementation ===")
    
    -- Test 1: Check if drug test kit works
    print("Test 1: Testing drug test kit (should show NEGATIVE)")
    TriggerEvent('drug_effects:client:useDrugTestKit')
    
    Citizen.Wait(2000)
    
    -- Test 2: Simulate taking a drug
    print("Test 2: Simulating drug use")
    local drugName = "cokebaggy"
    local drugConfig = Config.Drugs[drugName]
    
    if drugConfig then
        print("Starting drug effects for: " .. drugConfig.name)
        TriggerServerEvent('drug_effects:server:useDrug', drugName)
        
        Citizen.Wait(3000) -- Wait for effects to start
        
        -- Test 3: Check drug level
        print("Test 3: Checking drug level (should be HIGH)")
        TriggerEvent('drug_effects:client:useDrugTestKit')
        
        Citizen.Wait(5000) -- Wait a bit more
        
