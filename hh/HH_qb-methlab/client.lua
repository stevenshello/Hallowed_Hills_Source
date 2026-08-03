QBCore = exports['qb-core']:GetCoreObject()

local methProps = {}
local RESOURCE = GetCurrentResourceName()

-- Talent checks (via hallowedhills server bridge -> HH_talenttree)
local _talentReqId = 0
local _talentCache = {}

RegisterNetEvent("hh:talentResult", function(key, value)
    _talentCache[key] = value
end)

local function _requestTalentCheck(payload)
    _talentReqId = _talentReqId + 1
    local key = ("talentcheck:%s:%d"):format(RESOURCE, _talentReqId)
    _talentCache[key] = nil
    TriggerServerEvent("hh:checkTalent", key, payload)

    local timeout = GetGameTimer() + 3000
    while _talentCache[key] == nil and GetGameTimer() < timeout do
        Wait(0)
    end

    -- Fail-closed if the bridge/resource isn't available.
    if _talentCache[key] == nil then
        return false
    end

    return _talentCache[key] == true
end

local function _hasTalent(tree, id, requiredLevel)
    return _requestTalentCheck({
        type = "talent",
        tree = tree,
        id = id,
        level = requiredLevel or 1
    })
end

-- Function to spawn a single prop with NoOffset for proper streaming
local function spawnProp(modelHash, x, y, z, heading, propType)
    RequestModel(modelHash)
    
    local timeout = 5000
    local startTime = GetGameTimer()
    
    while not HasModelLoaded(modelHash) and (GetGameTimer() - startTime) < timeout do
        Wait(10)
    end
    
    if not HasModelLoaded(modelHash) then
        print("Meth Lab: Failed to load model: " .. modelHash)
        return nil
    end

    -- Use CreateObjectNoOffset to prevent GTA adjusting Z based on unloaded ground
    -- Adjust Z coordinate for cooking, barrel, and trader props to prevent being buried in the ground
    -- Storage props should remain at original height
    local adjustedZ = z
    if propType == "cooking" or propType == "barrel" or propType == "trader" then
        adjustedZ = z + 1.06  -- Raise cooking, barrel, and trader props by 1.0 units (reduced from 1.5)
    end
    
    local prop = CreateObjectNoOffset(modelHash, x, y, adjustedZ, true, true, true)
    SetEntityHeading(prop, heading)
    FreezeEntityPosition(prop, true)
    SetEntityAsMissionEntity(prop, true)

    -- Additional debug logging
    local finalPos = GetEntityCoords(prop)
    print("Meth Lab: Prop spawned at [" .. finalPos.x .. ", " .. finalPos.y .. ", " .. finalPos.z .. "] with heading " .. heading)

    -- Ensure prop is visible and loaded
    SetEntityVisible(prop, true)
    SetEntityCanBeDamaged(prop, false)
    SetEntityProofs(prop, false, false, false, false, false, false, false)
    
    return prop
end

-- Meth Lab Locations Configuration - EACH LOCATION WITH UNIQUE COORDINATES
local methLabLocations = {
    [1] = { -- Meth Lab Location 1 (Grapeseed)
        labCoords = vector4(357.0741, 3565.8770, 21.7843, 165.0),
        storageCoords = vector4(360.4390, 3560.1228, 21.7844, 163.6551),
        traderCoords = vector4(363.5, 3574.6, 22.7843, 165.0),
        stashId = "methlab_storage_1",
        barrelCoords = vector4(361.0741, 3572.8770, 22.7843, 165.0 + 90.0),
        spawned = false
    },
    [2] = { -- Meth Lab Location 2 (Los Santos)
        labCoords = vector4(1057.131, -2318.4290, 18.7208, 178.4),
        storageCoords = vector4(1062.2131, -2323.489, 18.7208, 178.4),
        traderCoords = vector4(1067.9131, -2304.639, 18.7208, 178.4),
        stashId = "methlab_storage_2",
        barrelCoords = vector4(1062.9131, -2312.239, 18.7208, 358.3586),
        spawned = false
    },
    [3] = { -- Meth Lab Location 3 (Senora Desert)
        labCoords = vector4(2289.7988, 4839.4553, 30.3080, 225.7711),
        storageCoords = vector4(2296.4138, 4839.4326, 30.3080, 222.7711),
        traderCoords = vector4(2299.8398, 4852.6553, 31.3080, 222.7711),
        stashId = "methlab_storage_3",
        barrelCoords = vector4(2294.8398, 4833.6553, 31.3080, 312.7711),
        spawned = false
    }
}

-- Spawn props for a specific location
local function spawnMethLabLocation(locationId, location)
    -- Cooking
    local cookingProp = spawnProp(
        `bkr_ware01_methkit_basic`,
        location.labCoords.x,
        location.labCoords.y,
        location.labCoords.z,
        location.labCoords.w,
        "cooking"
    )

    if cookingProp then
        table.insert(methProps, { entity = cookingProp, locationId = locationId, type = "cooking" })
    end

    -- Barrel
    local barrelProp = spawnProp(
        `prop_barrel_01a`,
        location.barrelCoords.x,
        location.barrelCoords.y,
        location.barrelCoords.z,
        location.barrelCoords.w,
        "barrel"
    )

    if barrelProp then
        table.insert(methProps, { entity = barrelProp, locationId = locationId, type = "barrel" })
    end

    -- Storage
    local storageProp = spawnProp(
        `prop_box_wood01a`,
        location.storageCoords.x,
        location.storageCoords.y,
        location.storageCoords.z,
        location.storageCoords.w,
        "storage"
    )

    if storageProp then
        table.insert(methProps, { entity = storageProp, locationId = locationId, type = "storage", stashId = location.stashId })
    end

    -- Trader
    local traderProp = spawnProp(
        `prop_box_wood01a`,
        location.traderCoords.x,
        location.traderCoords.y,
        location.traderCoords.z,
        location.traderCoords.w,
        "trader"
    )

    if traderProp then
        table.insert(methProps, { entity = traderProp, locationId = locationId, type = "trader" })
    end

    print("Meth Lab: Location " .. locationId .. " props spawned")
    setupTargetInteractions()
end

-- Spawn props on player loaded
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    print("Meth Lab: QBCore:Client:OnPlayerLoaded event fired")
    Wait(2000)
    TriggerServerEvent("methlab:requestSpawnProps")
    Wait(1000)
    setupTargetInteractions()
end)

-- Spawn props on player spawn
AddEventHandler('playerSpawned', function()
    print("Meth Lab: playerSpawned event fired")
    Wait(3000)
    TriggerServerEvent("methlab:requestSpawnProps")
    Wait(1000)
    setupTargetInteractions()
end)

-- Server-triggered prop spawning (for sync across all players)
RegisterNetEvent("methlab:spawnProps", function()
    print("Meth Lab: Server-triggered spawn props event received")
    -- Reset all locations to not spawned when server requests spawn
    for _, location in pairs(methLabLocations) do
        location.spawned = false
    end
    -- Clean up any existing props first
    for _, propData in pairs(methProps) do
        if DoesEntityExist(propData.entity) then
            DeleteEntity(propData.entity)
        end
    end
    methProps = {}
end)

-- Continuous proximity watcher thread
CreateThread(function()
    while true do
        Wait(1000)

        local ped = PlayerPedId()
        local pCoords = GetEntityCoords(ped)

        for locationId, location in pairs(methLabLocations) do
            if not location.spawned then
                local dist = #(pCoords - vector3(
                    location.labCoords.x,
                    location.labCoords.y,
                    location.labCoords.z
                ))

                if dist < 120.0 then
                    spawnMethLabLocation(locationId, location)
                    location.spawned = true
                end
            end
        end
    end
end)

-- Set up target interactions
function setupTargetInteractions()
    -- Wait for qb-target to be available
    while not exports['qb-target'] do
        Wait(1000)
    end

    -- Set up interactions for each prop based on entity and location
    for _, propData in pairs(methProps) do
        local entity = propData.entity
        if DoesEntityExist(entity) then
            if propData.type == "cooking" then
                -- Cooking Setup Interaction
                exports['qb-target']:AddTargetEntity(entity, {
                    options = {
                        {
                            icon = "fas fa-flask",
                            label = "Cook Meth",
                            action = function()
                                QBCore.Functions.TriggerCallback("methlab:canCook", function(canCook, message, requirements)
                                    if canCook then
                                        TriggerEvent("methlab:startCooking")
                                    else
                                        QBCore.Functions.Notify(message or "You need acetone and sudafed to cook meth!", "error")
                                    end
                                end)
                            end,
                        },
                    },
                    distance = 2.0
                })

            elseif propData.type == "storage" then
                -- Storage Container Interaction (Dual options)
                exports['qb-target']:AddTargetEntity(entity, {
                    options = {
                        {
                            icon = "fas fa-box",
                            label = "Open Meth Storage",
                            action = function()
                                if propData.stashId then
                                    TriggerServerEvent("methlab:openStash", propData.stashId)
                                else
                                    TriggerServerEvent("methlab:openStash")
                                end
                            end,
                        },
                        {
                            icon = "fas fa-shopping-cart",
                            label = "Open Black Market",
                            action = function()
                                OpenBlackMarketMenu()
                            end,
                        },
                    },
                    distance = 2.0
                })

            elseif propData.type == "trader" then
                -- Black Market Trader Interaction
                exports['qb-target']:AddTargetEntity(entity, {
                    options = {
                        {
                            icon = "fas fa-shopping-cart",
                            label = "Open Black Market",
                            action = function()
                                OpenBlackMarketMenu()
                            end,
                        },
                    },
                    distance = 2.0
                })
            end
        end
    end

    print("Meth Lab: Target interactions added for " .. #methProps .. " props - note: ground Z warnings may still appear but props spawn correctly at exact coordinates")
end

-- Cooking Animation and Progress
RegisterNetEvent("methlab:startCooking", function()
    QBCore.Functions.Progressbar("cook_meth", "Cooking Meth...", 1000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = "amb@prop_human_bbq@male@base",
        anim = "base",
        flags = 49,
    }, {}, {}, function() -- On Complete
        TriggerServerEvent("methlab:finishCooking")
    end, function() -- On Cancel
        QBCore.Functions.Notify("Cooking canceled!", "error")
    end)
end)

-- Clean up props when resource stops
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        for _, propData in pairs(methProps) do
            if DoesEntityExist(propData.entity) then
                DeleteEntity(propData.entity)
            end
        end
        print("Meth Lab: Props cleaned up")
    end
end)

-- Black Market Menu (Cayo Perico Style)
local function BuildBlackMarketMenu(profile)
    local levelText = "Trader profile loading..."
    if profile then
        local nextXP = profile.xpNext and tostring(profile.xpNext) or "MAX"
        levelText = ("Level %d | XP %d/%s"):format(profile.level or 1, profile.xp or 0, nextXP)
    end

    return {
        {
            header = "Black Market Trader",
            txt = levelText,
            isMenuHeader = true,
        },
        {
            header = "Trader Missions",
            txt = "Complete jobs to level up the trader",
            params = { event = "blackmarket:openMissions" }
        },
        {
            header = "Blueprints",
            txt = "Unlock weapon blueprints by tier",
            params = { event = "blackmarket:openCategory", args = "blueprints" }
        },
        {
            header = "Weapons",
            txt = "Firearms and weaponry (Tier gated)",
            params = { event = "blackmarket:openCategory", args = "weapons" }
        },
        {
            header = "Ammunition",
            txt = "Ammo for all weapons",
            params = { event = "blackmarket:openCategory", args = "ammo" }
        },
        {
            header = "Valuables",
            txt = "Precious gems and gold",
            params = { event = "blackmarket:openCategory", args = "valuables" }
        },
        {
            header = "Heist Tools",
            txt = "Bank robbery and hacking equipment",
            params = { event = "blackmarket:openCategory", args = "heisttools" }
        },
        {
            header = "Illegal Goods",
            txt = "Lockpicks, race gas, scanners, and dirty street gear",
            params = { event = "blackmarket:openCategory", args = "illegalgoods" }
        },
        {
            header = "Drugs",
            txt = "Illegal narcotics and substances",
            params = { event = "blackmarket:openCategory", args = "drugs" }
        },
        {
            header = "Sell Bricks",
            txt = "Sell brick products only (baggies/cigars are corner-sell)",
            params = { event = "blackmarket:openCategory", args = "selldrugs" }
        },
        {
            header = "Luxury Items",
            txt = "High-end watches and jewelry (Some gated)",
            params = { event = "blackmarket:openCategory", args = "luxury" }
        },
        {
            header = "Exit",
            txt = "Close black market menu",
            params = { event = "qb-menu:client:closeMenu" }
        }
    }
end

function OpenBlackMarketMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:CanAccess', function(canAccess)
        if canAccess ~= true then
            QBCore.Functions.Notify('You lack the required skill', 'error')
            return
        end

        QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
            exports['qb-menu']:openMenu(BuildBlackMarketMenu(profile))
        end)
    end)
end
-- Handle category selection
RegisterNetEvent("blackmarket:openCategory", function(category)
    if category == "blueprints" then
        OpenBlueprintsMenu()
    elseif category == "weapons" then
        OpenWeaponsMenu()
    elseif category == "ammo" then
        OpenAmmoMenu()
    elseif category == "valuables" then
        OpenValuablesMenu()
    elseif category == "luxury" then
        OpenLuxuryMenu()
    elseif category == "drugs" then
        OpenDrugsMenu()
    elseif category == "heisttools" then
        OpenHeistToolsMenu()
    elseif category == "illegalgoods" then
        OpenIllegalGoodsMenu()
    elseif category == "selldrugs" then
        OpenSellDrugsMenu()
    end
end)

-- Enhanced mission system with proper tabs and server integration
local function OpenMissionsMenu()
    print("[DEBUG] OpenMissionsMenu: Starting mission menu setup")
    
    QBCore.Functions.TriggerCallback('blackmarket:server:GetMissionDetails', function(missionDetails)
        print("[DEBUG] OpenMissionsMenu: Received mission details from server")
        print("[DEBUG] Mission details:", json.encode(missionDetails))
        
        if not missionDetails then
            print("[DEBUG] OpenMissionsMenu: No mission details received")
            exports['qb-menu']:openMenu({
                { header = "Black Market Missions", isMenuHeader = true },
                { header = "Error loading missions", txt = "Try again in a moment.", params = { event = "blackmarket:backToMain" } }
            })
            return
        end

        -- Debug mission data structure
        print("[DEBUG] Mission data structure:")
        print("[DEBUG] Daily List:", json.encode(missionDetails.dailyList))
        print("[DEBUG] Active Missions:", json.encode(missionDetails.activeMissions))
        print("[DEBUG] Available Missions:", json.encode(missionDetails.availableMissions))
        print("[DEBUG] Completed Missions:", json.encode(missionDetails.completedMissions))

        local menu = {
            { header = "Black Market Missions", isMenuHeader = true }
        }

        -- Add Active Missions tab
        print("[DEBUG] Active missions count:", #missionDetails.activeMissions)
        if #missionDetails.activeMissions > 0 then
            table.insert(menu, {
                header = "Active Missions (" .. #missionDetails.activeMissions .. ")",
                txt = "Currently active missions",
                params = { event = "blackmarket:openActiveMissions", args = missionDetails.activeMissions }
            })
        else
            table.insert(menu, {
                header = "Active Missions",
                txt = "No active missions",
                params = { event = "blackmarket:noop" }
            })
        end

        -- Add Turn-in Missions tab
        local turninMissions = {}
        print("[DEBUG] Checking for turn-in missions...")
        for _, mission in ipairs(missionDetails.activeMissions) do
            print("[DEBUG] Checking mission:", mission.id, "type:", mission.type, "progress:", mission.progress, "required:", mission.required)
            if mission.type == 'turnin' and mission.progress >= mission.required then
                table.insert(turninMissions, mission)
                print("[DEBUG] Added turn-in mission:", mission.id)
            end
        end

        print("[DEBUG] Turn-in missions found:", #turninMissions)
        if #turninMissions > 0 then
            table.insert(menu, {
                header = "Turn-in Missions (" .. #turninMissions .. ")",
                txt = "Deliver items to complete missions",
                params = { event = "blackmarket:openTurnInMissions", args = turninMissions }
            })
        else
            table.insert(menu, {
                header = "Turn-in Missions",
                txt = "No items to turn in",
                params = { event = "blackmarket:noop" }
            })
        end

        -- Add Available Missions tab - Show exactly 3 missions daily (the daily list)
        local dailyMissions = {}
        print("[DEBUG] Processing daily list:", json.encode(missionDetails.dailyList))
        
        -- Create a set of active and completed mission IDs for faster lookup
        local activeOrCompleted = {}
        for _, active in ipairs(missionDetails.activeMissions) do
            activeOrCompleted[active.id] = true
        end
        for _, completed in ipairs(missionDetails.completedMissions) do
            activeOrCompleted[completed.id] = true
        end
        
        for _, missionId in ipairs(missionDetails.dailyList) do
            print("[DEBUG] Processing daily mission ID:", missionId)
            
            -- Only show missions that haven't been accepted or completed yet
            if not activeOrCompleted[missionId] then
                print("[DEBUG] Mission", missionId, "is available, searching in availableMissions...")
                -- Find the mission details from available missions
                for _, avail in ipairs(missionDetails.availableMissions) do
                    print("[DEBUG] Checking available mission:", avail.id, "against:", missionId)
                    if avail.id == missionId then
                        table.insert(dailyMissions, avail)
                        print("[DEBUG] Added daily mission:", missionId, "label:", avail.label)
                        break
                    end
                end
            else
                print("[DEBUG] Mission", missionId, "skipped (already accepted or completed)")
            end
        end

        print("[DEBUG] Final daily missions count:", #dailyMissions)
        if #dailyMissions > 0 then
            table.insert(menu, {
                header = "Available Missions (" .. #dailyMissions .. "/3)",
                txt = "Daily missions - choose wisely",
                params = { event = "blackmarket:openAvailableMissions", args = dailyMissions }
            })
        else
            table.insert(menu, {
                header = "Available Missions",
                txt = "No missions available today",
                params = { event = "blackmarket:noop" }
            })
        end

        -- Add Completed Missions tab
        print("[DEBUG] Completed missions count:", #missionDetails.completedMissions)
        if #missionDetails.completedMissions > 0 then
            table.insert(menu, {
                header = "Completed Missions (" .. #missionDetails.completedMissions .. ")",
                txt = "Recently completed missions",
                params = { event = "blackmarket:openCompletedMissions", args = missionDetails.completedMissions }
            })
        else
            table.insert(menu, {
                header = "Completed Missions",
                txt = "No completed missions today",
                params = { event = "blackmarket:noop" }
            })
        end

        table.insert(menu, { header = "Back", params = { event = "blackmarket:backToMain" } })
        print("[DEBUG] Final menu structure:", json.encode(menu))
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Active Missions tab
RegisterNetEvent("blackmarket:openActiveMissions", function(activeMissions)
    local menu = {
        { header = "Active Missions", isMenuHeader = true }
    }

    for _, mission in ipairs(activeMissions) do
        local progressText = ""
        if mission.type == 'turnin' then
            progressText = "Ready to turn in"
        else
            progressText = ("Progress: %d/%d"):format(mission.progress, mission.required)
        end

        local rewardText = ("Reward: +%d XP, +$%d"):format(mission.rewardXp, mission.rewardCash)

        table.insert(menu, {
            header = mission.label,
            txt = progressText .. " | " .. rewardText,
            params = { event = "blackmarket:noop" }
        })
    end

    table.insert(menu, { header = "Back", params = { event = "blackmarket:openMissions" } })
    exports['qb-menu']:openMenu(menu)
end)

-- Turn-in Missions tab
RegisterNetEvent("blackmarket:openTurnInMissions", function(turninMissions)
    local menu = {
        { header = "Turn-in Missions", isMenuHeader = true }
    }

    for _, mission in ipairs(turninMissions) do
        local requiredItemsText = ""
        if mission.requiredItems and #mission.requiredItems > 0 then
            local items = {}
            for _, req in ipairs(mission.requiredItems) do
                table.insert(items, ("%dx %s"):format(req.amount, req.item))
            end
            requiredItemsText = " | Turn in: " .. table.concat(items, ", ")
        end

        local rewardText = ("Reward: +%d XP, +$%d"):format(mission.rewardXp, mission.rewardCash)

        table.insert(menu, {
            header = mission.label .. " (Ready)",
            txt = requiredItemsText .. " | " .. rewardText,
            params = { event = "blackmarket:turnInMission", args = mission.id }
        })
    end

    table.insert(menu, { header = "Back", params = { event = "blackmarket:openMissions" } })
    exports['qb-menu']:openMenu(menu)
end)

-- Available Missions tab
RegisterNetEvent("blackmarket:openAvailableMissions", function(availableMissions)
    local menu = {
        { header = "Available Missions", isMenuHeader = true }
    }

    for _, mission in ipairs(availableMissions) do
        local desc = mission.description or "Mission"
        if mission.type == 'turnin' then
            local items = {}
            for _, req in ipairs(mission.requiredItems or {}) do
                table.insert(items, ("%dx %s"):format(req.amount, req.item))
            end
            desc = desc .. " | Turn in: " .. table.concat(items, ", ")
        else
            desc = desc .. " | Need " .. mission.required
        end

        local rewardText = ("Reward: +%d XP, +$%d"):format(mission.rewardXp, mission.rewardCash)

        table.insert(menu, {
            header = mission.label,
            txt = desc .. " | " .. rewardText,
            params = { event = "blackmarket:acceptMission", args = mission.id }
        })
    end

    table.insert(menu, { header = "Back", params = { event = "blackmarket:openMissions" } })
    exports['qb-menu']:openMenu(menu)
end)

-- Completed Missions tab
RegisterNetEvent("blackmarket:openCompletedMissions", function(completedMissions)
    local menu = {
        { header = "Completed Missions", isMenuHeader = true }
    }

    for _, mission in ipairs(completedMissions) do
        local rewardText = ("Reward: +%d XP, +$%d"):format(mission.rewardXp, mission.rewardCash)
        local completedText = ("Completed: %d time(s)"):format(mission.completedCount)

        table.insert(menu, {
            header = mission.label .. " (Completed)",
            txt = completedText .. " | " .. rewardText,
            params = { event = "blackmarket:noop" }
        })
    end

    table.insert(menu, { header = "Back", params = { event = "blackmarket:openMissions" } })
    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent("blackmarket:openMissions", function()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        OpenMissionsMenu(profile)
    end)
end)

RegisterNetEvent("blackmarket:acceptMission", function(missionId)
    print("[DEBUG] Accepting mission:", missionId)
    TriggerServerEvent('blackmarket:server:AcceptMission', missionId)
    Wait(500) -- Wait a bit longer for server to process
    -- Force a refresh of the mission details
    QBCore.Functions.TriggerCallback('blackmarket:server:GetMissionDetails', function(missionDetails)
        print("[DEBUG] Mission accepted, refreshing view with updated data")
        OpenMissionsMenu()
    end)
end)

RegisterNetEvent("blackmarket:claimMission", function(missionId)
    TriggerServerEvent('blackmarket:server:ClaimMission', missionId)
    Wait(200)
    TriggerEvent('blackmarket:openMissions')
end)

RegisterNetEvent("blackmarket:turnInMission", function(missionId)
    TriggerServerEvent('blackmarket:server:TurnInMission', missionId)
    Wait(200)
    TriggerEvent('blackmarket:openMissions')
end)

RegisterNetEvent("blackmarket:noop", function()
    -- no-op placeholder for menu entries
end)

-- Individual category menus
function OpenWeaponsMenu()
    local menu = {
        {header = "🔫 Weapon Shop", isMenuHeader = true},
        {header = "SMG - $80,000", txt = "Compact submachine gun", params = {event = "blackmarket:buyItem", args = {item = "weapon_smg", price = 80000, quantity = 1}}},
        {header = "Assault Rifle - $120,000", txt = "Military-grade firearm", params = {event = "blackmarket:buyItem", args = {item = "weapon_assaultrifle", price = 120000, quantity = 1}}},
        {header = "Compact Rifle - $95,000", txt = "Lightweight assault rifle", params = {event = "blackmarket:buyItem", args = {item = "weapon_compactrifle", price = 95000, quantity = 1}}},
        {header = "Shotgun - $75,000", txt = "Pump-action weapon", params = {event = "blackmarket:buyItem", args = {item = "weapon_pumpshotgun", price = 75000, quantity = 1}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenAmmoMenu()
    local menu = {
        {header = "🔧 Ammunition Shop", isMenuHeader = true},
        {header = "Rifle Rounds (10) - $800", txt = "Loose rifle rounds", params = {event = "blackmarket:openQuantity", args = {item = "rifle_ammo", price = 800, label = "Rifle Rounds (10)"}}},
        {header = "Shotgun Shells (10) - $600", txt = "Loose shotgun shells", params = {event = "blackmarket:openQuantity", args = {item = "shotgun_ammo", price = 600, label = "Shotgun Shells (10)"}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenValuablesMenu()
    local menu = {
        {header = "💎 Valuable Items", isMenuHeader = true},
        {header = "Gemstone - $10,000", txt = "Rare precious gem", params = {event = "blackmarket:buyItem", args = {item = "gemstone", price = 10000, quantity = 1}}},
        {header = "Diamond - $5,000", txt = "Flawless diamond", params = {event = "blackmarket:buyItem", args = {item = "diamond", price = 5000, quantity = 1}}},
        {header = "Gold Bar - $8,000", txt = "Refined gold ingot", params = {event = "blackmarket:buyItem", args = {item = "goldbar", price = 8000, quantity = 1}}},
        {header = "🎧 Gang Radio - $15,000", txt = "Encrypted gang communication device", params = {event = "blackmarket:buyItem", args = {item = "gang_radio", price = 15000, quantity = 1}}},

        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenDrugsMenu()
    local menu = {
        {header = "💊 Illegal Drugs", isMenuHeader = true},
        {header = "Joint - $25", txt = "Premium cannabis joint", params = {event = "blackmarket:buyItem", args = {item = "joint", price = 25, quantity = 1}}},
        {header = "Coke Baggy - $60", txt = "Packaged cocaine", params = {event = "blackmarket:buyItem", args = {item = "cokebaggy", price = 60, quantity = 1}}},
        {header = "Crack Baggy - $35", txt = "Packaged crack cocaine", params = {event = "blackmarket:buyItem", args = {item = "crack_baggy", price = 35, quantity = 1}}},
        {header = "XTC Baggy - $75", txt = "Packaged ecstasy", params = {event = "blackmarket:buyItem", args = {item = "xtcbaggy", price = 75, quantity = 1}}},
        {header = "Coke Brick - $1800", txt = "Ounce of cocaine (28g)", params = {event = "blackmarket:buyItem", args = {item = "coke_brick", price = 1800, quantity = 1}}},
        {header = "Coke Half Brick - $900", txt = "Half ounce of cocaine (14g)", params = {event = "blackmarket:buyItem", args = {item = "coke_brick_half", price = 900, quantity = 1}}},
        {header = "Weed Brick - $350", txt = "Ounce of cannabis (28g)", params = {event = "blackmarket:buyItem", args = {item = "weed_brick", price = 350, quantity = 1}}},
        {header = "Meth Brick (35%) - $900", txt = "Half ounce of crystal meth", params = {event = "blackmarket:buyItem", args = {item = "meth_brick_35p", price = 900, quantity = 1}}},
        {header = "Meth Brick (Full) - $1800", txt = "Full ounce of crystal meth", params = {event = "blackmarket:buyItem", args = {item = "meth_brick_full", price = 1800, quantity = 1}}},
        {header = "Heroine Half Brick - $1000", txt = "Half ounce of heroin", params = {event = "blackmarket:buyItem", args = {item = "heroine_brick_half", price = 1000, quantity = 1}}},
        {header = "Heroine Brick (Full) - $2000", txt = "Full ounce of heroin", params = {event = "blackmarket:buyItem", args = {item = "heroine_brick_full", price = 2000, quantity = 1}}},
        {header = "Fentanyl Half Brick - $1200", txt = "Half ounce of fentanyl", params = {event = "blackmarket:buyItem", args = {item = "fentanyl_brick_half", price = 1200, quantity = 1}}},
        {header = "Fentanyl Brick (Full) - $2500", txt = "Full ounce of fentanyl", params = {event = "blackmarket:buyItem", args = {item = "fentanyl_brick_full", price = 2500, quantity = 1}}},
        {header = "Oxy - $1000", txt = "Prescription painkillers", params = {event = "blackmarket:buyItem", args = {item = "oxy", price = 1000, quantity = 1}}},
        {header = "Meth - $225", txt = "Crystal methamphetamine", params = {event = "blackmarket:buyItem", args = {item = "meth", price = 225, quantity = 1}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenHeistToolsMenu()
    local menu = {
        {header = "🔧 Heist Tools", isMenuHeader = true},
        {header = "Security Card 01 - $5,000", txt = "Bank vault access card", params = {event = "blackmarket:buyItem", args = {item = "security_card_01", price = 5000, quantity = 1}}},
        {header = "Security Card 02 - $5,000", txt = "High-security access card", params = {event = "blackmarket:buyItem", args = {item = "security_card_02", price = 5000, quantity = 1}}},
        {header = "Advanced Lockpick - $5,000", txt = "Professional lockpicking tools", params = {event = "blackmarket:buyItem", args = {item = "advancedlockpick", price = 5000, quantity = 1}}},
        {header = "Electronic Kit - $5,000", txt = "Circuitry and hacking tools", params = {event = "blackmarket:buyItem", args = {item = "electronickit", price = 5000, quantity = 1}}},
        {header = "Gate Cracker - $5,000", txt = "Electronic gate bypass device", params = {event = "blackmarket:buyItem", args = {item = "gatecrack", price = 5000, quantity = 1}}},
        {header = "Thermite - $5,000", txt = "High-temperature cutting compound", params = {event = "blackmarket:buyItem", args = {item = "thermite", price = 5000, quantity = 1}}},
        {header = "Trojan USB - $5,000", txt = "Malware delivery device", params = {event = "blackmarket:buyItem", args = {item = "trojan_usb", price = 5000, quantity = 1}}},
        {header = "Drill - $5,000", txt = "Heavy-duty drilling equipment", params = {event = "blackmarket:buyItem", args = {item = "drill", price = 5000, quantity = 1}}},
        {header = "Radio Scanner - $5,000", txt = "Police frequency scanner", params = {event = "blackmarket:buyItem", args = {item = "radioscanner", price = 5000, quantity = 1}}},
        {header = "Crypto Stick - $5,000", txt = "Encrypted data storage", params = {event = "blackmarket:buyItem", args = {item = "cryptostick", price = 5000, quantity = 1}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenSellDrugsMenu()
    local bm = (Config and Config.BlackMarket) or {}
    local discount = tonumber(bm.BlackMarketSellDiscount)
    if discount == nil then discount = 0.20 end
    discount = math.max(0.0, math.min(1.0, discount))

    local function getSellPrice(itemName)
        local key = tostring(itemName or ""):lower()
        if key == "" then return 0 end

        local direct = type(bm.BlackMarketSellRates) == "table" and tonumber(bm.BlackMarketSellRates[key]) or nil
        if direct and direct > 0 then
            return math.floor(direct + 0.5)
        end

        local drop = type(bm.DrugDropPayoutRates) == "table" and tonumber(bm.DrugDropPayoutRates[key]) or nil
        if drop and drop > 0 then
            return math.max(1, math.floor((drop * (1.0 - discount)) + 0.5))
        end

        return 0
    end

    local sellRows = {
        { item = "coke_brick", label = "Coke Brick", txt = "Sell ounce of cocaine (28g)" },
        { item = "coke_brick_half", label = "Coke Half Brick", txt = "Sell half ounce of cocaine (14g)" },
        { item = "weed_brick", label = "Weed Brick", txt = "Sell ounce of cannabis (28g)" },
        { item = "meth_brick_35p", label = "Meth Brick (35%)", txt = "Sell half ounce of crystal meth" },
        { item = "meth_brick_70p", label = "Meth Brick (70%)", txt = "Sell ounce of crystal meth" },
        { item = "meth_brick_99", label = "Meth Brick (99%)", txt = "Sell full ounce of crystal meth" },
        { item = "heroine_brick_half", label = "Heroine Half Brick", txt = "Sell half ounce of heroin" },
        { item = "heroine_brick", label = "Heroine Brick", txt = "Sell full ounce of heroin" },
        { item = "crack_brick_half", label = "Crack Half Brick", txt = "Sell half ounce of crack" },
        { item = "crack_brick", label = "Crack Brick", txt = "Sell full ounce of crack" },
        { item = "fentanyl_brick_half", label = "Fentanyl Half Brick", txt = "Sell half ounce of fentanyl" },
        { item = "fentanyl_brick", label = "Fentanyl Brick", txt = "Sell full ounce of fentanyl" }
    }

    local menu = {
        { header = "Sell Brick Drugs", isMenuHeader = true },
        {
            header = "Sell ALL Brick Drugs",
            txt = "Sell all sellable brick items in your inventory",
            params = { event = "blackmarket:sellItem", args = { item = "__all__", quantity = "all" } }
        }
    }

    for _, row in ipairs(sellRows) do
        local unitPrice = getSellPrice(row.item)
        if unitPrice > 0 then
            menu[#menu + 1] = {
                header = ("%s - $%d"):format(row.label, unitPrice),
                txt = row.txt .. " (sells all in inventory)",
                params = { event = "blackmarket:sellItem", args = { item = row.item, price = unitPrice, quantity = "all", label = row.label } }
            }
        end
    end

    menu[#menu + 1] = { header = "<- Back", params = { event = "blackmarket:backToMain" } }
    exports['qb-menu']:openMenu(menu)
end

local function ToggleCornerSellingFromCommand()
    if GetResourceState('qb-drugs') ~= 'started' then
        QBCore.Functions.Notify("qb-drugs is not started. Corner selling is unavailable.", "error")
        return
    end

    QBCore.Functions.TriggerCallback('blackmarket:server:CanAccess', function(canAccess)
        if canAccess ~= true then
            QBCore.Functions.Notify('You lack the required skill', 'error')
            return
        end

        TriggerEvent('qb-drugs:client:cornerselling')
    end)
end

RegisterCommand("cornersell", function()
    ToggleCornerSellingFromCommand()
end, false)

RegisterCommand("hhcornersell", function()
    ToggleCornerSellingFromCommand()
end, false)
-- Handle sell quantity selection
RegisterNetEvent("blackmarket:openSellQuantity", function(data)
    OpenSellQuantityMenu(data.item, data.price, data.label)
end)

function OpenSellQuantityMenu(item, price, label)
    local menu = {
        {header = "Select Quantity to Sell - " .. label, isMenuHeader = true},
        {header = "Sell 1 - $" .. price, txt = "Sell single item", params = {event = "blackmarket:sellItem", args = {item = item, price = price, quantity = 1}}},
        {header = "Sell 5 - $" .. (price * 5), txt = "Sell 5 items", params = {event = "blackmarket:sellItem", args = {item = item, price = price, quantity = 5}}},
        {header = "Sell 10 - $" .. (price * 10), txt = "Sell 10 items", params = {event = "blackmarket:sellItem", args = {item = item, price = price, quantity = 10}}},
        {header = "Sell 25 - $" .. (price * 25), txt = "Sell 25 items", params = {event = "blackmarket:sellItem", args = {item = item, price = price, quantity = 25}}},
        {header = "Sell 50 - $" .. (price * 50), txt = "Sell 50 items", params = {event = "blackmarket:sellItem", args = {item = item, price = price, quantity = 50}}},
        {header = "⬅️ Back", params = {event = "blackmarket:openCategory", args = "selldrugs"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenLuxuryMenu()
    local menu = {
        {header = "🛡️ Luxury Items", isMenuHeader = true},
        {header = "Rolex Watch - $35,000", txt = "Prestige timepiece", params = {event = "blackmarket:buyItem", args = {item = "rolex", price = 35000, quantity = 1}}},
        {header = "Diamond Ring - $20,000", txt = "Exquisite jewelry", params = {event = "blackmarket:buyItem", args = {item = "diamond_ring", price = 20000, quantity = 1}}},
        {header = "Weed White Widow - $5,000", txt = "Premium cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_whitewidow", price = 5000, quantity = 1}}},
        {header = "Weed Skunk - $5,000", txt = "High-quality cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_skunk", price = 5000, quantity = 1}}},
        {header = "Weed Purple Haze - $5,000", txt = "Exotic cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_purplehaze", price = 5000, quantity = 1}}},
        {header = "Weed OG Kush - $5,000", txt = "Legendary cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_ogkush", price = 5000, quantity = 1}}},
        {header = "Weed Amnesia - $5,000", txt = "Potent cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_amnesia", price = 5000, quantity = 1}}},
        {header = "Weed AK47 - $5,000", txt = "Classic cannabis strain", params = {event = "blackmarket:buyItem", args = {item = "weed_ak47", price = 5000, quantity = 1}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end

function OpenSuppliesMenu()
    local menu = {
        {header = "🧪 Cooking Supplies", isMenuHeader = true},
        {header = "Acetone - $1,000", txt = "Essential chemical", params = {event = "blackmarket:openQuantity", args = {item = "acetone", price = 1000, label = "Acetone"}}},
        {header = "Sudafed - $500", txt = "Cold medicine", params = {event = "blackmarket:openQuantity", args = {item = "sudafed", price = 500, label = "Sudafed"}}},
        {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}},
    }
    exports['qb-menu']:openMenu(menu)
end


function OpenQuantityMenu(item, price, label)
    local menu = {
        {header = "Select Quantity - " .. label, isMenuHeader = true},
        {header = "Buy 1 - $" .. price, txt = "Purchase single item", params = {event = "blackmarket:buyItem", args = {item = item, price = price, quantity = 1}}},
        {header = "Buy 5 - $" .. (price * 5), txt = "Purchase 5 items", params = {event = "blackmarket:buyItem", args = {item = item, price = price, quantity = 5}}},
        {header = "Buy 10 - $" .. (price * 10), txt = "Purchase 10 items", params = {event = "blackmarket:buyItem", args = {item = item, price = price, quantity = 10}}},
        {header = "Buy 25 - $" .. (price * 25), txt = "Purchase 25 items", params = {event = "blackmarket:buyItem", args = {item = item, price = price, quantity = 25}}},
        {header = "Buy 50 - $" .. (price * 50), txt = "Purchase 50 items", params = {event = "blackmarket:buyItem", args = {item = item, price = price, quantity = 50}}},
        {header = "⬅️ Back", params = {event = "blackmarket:openCategory", args = "supplies"}},
    }
    exports['qb-menu']:openMenu(menu)
end

-- Return to main menu
RegisterNetEvent("blackmarket:backToMain", function()
    OpenBlackMarketMenu()
end)

-- Blueprint Menu
function OpenBlueprintsMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        local currentTier = profile and profile.level or 1
        local menu = {
            {header = "🔧 Weapon Blueprints", isMenuHeader = true},
            {header = "Current Tier: " .. currentTier .. "/5", txt = "Unlock more tiers by completing missions", params = {event = "blackmarket:noop"}}
        }

        -- Show available blueprints for current tier and below
        local availableBlueprints = {}
        for tier = 1, currentTier do
            if Config.BlackMarket.Blueprints[tier] then
                for _, blueprint in ipairs(Config.BlackMarket.Blueprints[tier]) do
                    table.insert(availableBlueprints, blueprint)
                end
            end
        end

        if #availableBlueprints > 0 then
            for _, blueprint in ipairs(availableBlueprints) do
                local tierText = ""
                if currentTier < 5 then
                    tierText = " (Tier " .. (currentTier + 1) .. " unlocks more)"
                end
                table.insert(menu, {
                    header = blueprint.label,
                    txt = blueprint.description .. " | $" .. blueprint.price .. tierText,
                    params = {event = "blackmarket:buyItem", args = {item = blueprint.item, price = blueprint.price, quantity = 1}}
                })
            end
        else
            table.insert(menu, {
                header = "No Blueprints Available",
                txt = "Complete missions to unlock weapon blueprints",
                params = {event = "blackmarket:noop"}
            })
        end

        table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Weapons Menu (Tier Gated)
function OpenWeaponsMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        local currentTier = profile and profile.level or 1
        local menu = {
            {header = "🔫 Weapon Shop", isMenuHeader = true},
            {header = "Current Tier: " .. currentTier .. "/5", txt = "Unlock more weapons by leveling up", params = {event = "blackmarket:noop"}}
        }

        -- Show available weapons for current tier and below
        local availableWeapons = {}
        for tier = 1, currentTier do
            if Config.BlackMarket.Weapons[tier] then
                for _, weapon in ipairs(Config.BlackMarket.Weapons[tier]) do
                    table.insert(availableWeapons, weapon)
                end
            end
        end

        if #availableWeapons > 0 then
            for _, weapon in ipairs(availableWeapons) do
                local tierText = ""
                if currentTier < 5 then
                    tierText = " (Tier " .. (currentTier + 1) .. " unlocks more)"
                end
                table.insert(menu, {
                    header = weapon.label,
                    txt = weapon.description .. " | $" .. weapon.price .. tierText,
                    params = {event = "blackmarket:buyItem", args = {item = weapon.item, price = weapon.price, quantity = 1}}
                })
            end
        else
            table.insert(menu, {
                header = "No Weapons Available",
                txt = "Complete missions to unlock weapon tiers",
                params = {event = "blackmarket:noop"}
            })
        end

        table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Ammunition Menu
function OpenAmmoMenu()
    local menu = {
        {header = "🔧 Ammunition Shop", isMenuHeader = true}
    }

    for _, ammo in ipairs(Config.BlackMarket.Ammunition) do
        table.insert(menu, {
            header = ammo.label,
            txt = ammo.description .. " | $" .. ammo.price,
            params = {event = "blackmarket:openQuantity", args = {item = ammo.item, price = ammo.price, label = ammo.label}}
        })
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
    exports['qb-menu']:openMenu(menu)
end

-- Valuables Menu
function OpenValuablesMenu()
    local menu = {
        {header = "💎 Valuable Items", isMenuHeader = true}
    }

    for _, item in ipairs(Config.BlackMarket.Valuables) do
        table.insert(menu, {
            header = item.label,
            txt = item.description .. " | $" .. item.price,
            params = {event = "blackmarket:buyItem", args = {item = item.item, price = item.price, quantity = 1}}
        })
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
    exports['qb-menu']:openMenu(menu)
end

-- Heist Tools Menu (Gated by robbery completion)
function OpenHeistToolsMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        local menu = {
            {header = "🔧 Heist Tools", isMenuHeader = true}
        }

        local function getMissionCompletionCount(missionId)
            if type(profile) ~= "table" then
                return 0
            end

            local directValue = tonumber(profile[missionId])
            if directValue and directValue > 0 then
                return directValue
            end

            local missions = type(profile.missions) == "table" and profile.missions or {}
            local completed = type(missions.completed) == "table" and missions.completed or {}
            local completedValue = tonumber(completed[missionId])
            if completedValue and completedValue > 0 then
                return completedValue
            end

            return 0
        end

        local hasBankAccess = getMissionCompletionCount("bank_robbery") > 0
        local hasTruckAccess = getMissionCompletionCount("bank_truck") > 0

        table.insert(menu, {
            header = "Bank Heist Tools",
            txt = hasBankAccess and "Access to bank robbery equipment" or "Complete a bank robbery to unlock purchases",
            params = {event = "blackmarket:openBankTools", args = { unlocked = hasBankAccess }}
        })

        table.insert(menu, {
            header = "Armored Truck Tools",
            txt = hasTruckAccess and "Access to truck robbery equipment" or "Complete an armored truck robbery to unlock purchases",
            params = {event = "blackmarket:openTruckTools", args = { unlocked = hasTruckAccess }}
        })


        table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Bank Tools Menu
RegisterNetEvent("blackmarket:openBankTools", function(data)
    local isUnlocked = not data or data.unlocked ~= false
    local menu = {
        {header = "🏦 Bank Heist Tools", isMenuHeader = true}
    }

    for _, tool in ipairs(Config.BlackMarket.HeistTools.bank) do
        table.insert(menu, {
            header = tool.label,
            txt = isUnlocked and (tool.description .. " | $" .. tool.price) or (tool.description .. " | Locked until you complete a bank robbery"),
            params = isUnlocked and {event = "blackmarket:buyItem", args = {item = tool.item, price = tool.price, quantity = 1}} or {event = "blackmarket:noop"}
        })
    end

    if #menu == 1 then
        table.insert(menu, {header = "No bank heist tools configured", txt = "", params = {event = "blackmarket:noop"}})
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:openCategory", args = "heisttools"}})
    exports['qb-menu']:openMenu(menu)
end)

-- Truck Tools Menu
RegisterNetEvent("blackmarket:openTruckTools", function(data)
    local isUnlocked = not data or data.unlocked ~= false
    local menu = {
        {header = "🚚 Armored Truck Tools", isMenuHeader = true}
    }

    for _, tool in ipairs(Config.BlackMarket.HeistTools.truck) do
        table.insert(menu, {
            header = tool.label,
            txt = isUnlocked and (tool.description .. " | $" .. tool.price) or (tool.description .. " | Locked until you complete an armored truck robbery"),
            params = isUnlocked and {event = "blackmarket:buyItem", args = {item = tool.item, price = tool.price, quantity = 1}} or {event = "blackmarket:noop"}
        })
    end

    if #menu == 1 then
        table.insert(menu, {header = "No truck tools configured", txt = "", params = {event = "blackmarket:noop"}})
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:openCategory", args = "heisttools"}})
    exports['qb-menu']:openMenu(menu)
end)

-- House Tools Menu (legacy no-op)
RegisterNetEvent("blackmarket:openHouseTools", function()
    local menu = {
        {header = "🏠 House Robbery Tools", isMenuHeader = true}
    }

    for _, tool in ipairs(Config.BlackMarket.HeistTools.house) do
        table.insert(menu, {
            header = tool.label,
            txt = tool.description .. " | $" .. tool.price,
            params = {event = "blackmarket:buyItem", args = {item = tool.item, price = tool.price, quantity = 1}}
        })
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:openCategory", args = "heisttools"}})
    exports['qb-menu']:openMenu(menu)
end)

function OpenIllegalGoodsMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        local currentTier = profile and profile.level or 1
        local menu = {
            {header = "☠️ Illegal Goods", isMenuHeader = true},
            {header = "Current Tier: " .. currentTier .. "/5", txt = "Street gear and off-menu contraband", params = {event = "blackmarket:noop"}}
        }

        for _, item in ipairs(Config.BlackMarket.IllegalGoods or {}) do
            local requiredTier = item.tier or 1
            if currentTier >= requiredTier then
                table.insert(menu, {
                    header = item.label,
                    txt = item.description .. " | $" .. item.price,
                    params = {event = "blackmarket:buyItem", args = {item = item.item, price = item.price, quantity = 1}}
                })
            else
                table.insert(menu, {
                    header = item.label,
                    txt = item.description .. " | $" .. item.price .. " (Requires Tier " .. requiredTier .. ")",
                    params = {event = "blackmarket:noop"}
                })
            end
        end

        table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Drugs Menu
function OpenDrugsMenu()
    local menu = {
        {header = "💊 Illegal Drugs", isMenuHeader = true}
    }

    for _, drug in ipairs(Config.BlackMarket.Drugs) do
        table.insert(menu, {
            header = drug.label,
            txt = drug.description .. " | $" .. drug.price,
            params = {event = "blackmarket:buyItem", args = {item = drug.item, price = drug.price, quantity = 1}}
        })
    end

    table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
    exports['qb-menu']:openMenu(menu)
end

-- Luxury Items Menu (Some Gated)
function OpenLuxuryMenu()
    QBCore.Functions.TriggerCallback('blackmarket:server:GetProfile', function(profile)
        local currentTier = profile and profile.level or 1
        local menu = {
            {header = "🛡️ Luxury Items", isMenuHeader = true},
            {header = "Current Tier: " .. currentTier .. "/5", txt = "Some items require specific tiers", params = {event = "blackmarket:noop"}}
        }

        -- Add ungate luxury items
        for _, item in ipairs(Config.BlackMarket.Luxury.ungate) do
            table.insert(menu, {
                header = item.label,
                txt = item.description .. " | $" .. item.price,
                params = {event = "blackmarket:buyItem", args = {item = item.item, price = item.price, quantity = 1}}
            })
        end

        -- Add gated luxury items
        for _, item in ipairs(Config.BlackMarket.Luxury.gated) do
            if currentTier >= (item.tier or 1) then
                table.insert(menu, {
                    header = item.label,
                    txt = item.description .. " | $" .. item.price .. " (Unlocked)",
                    params = {event = "blackmarket:buyItem", args = {item = item.item, price = item.price, quantity = 1}}
                })
            else
                table.insert(menu, {
                    header = item.label,
                    txt = item.description .. " | $" .. item.price .. " (Requires Tier " .. item.tier .. ")",
                    params = {event = "blackmarket:noop"}
                })
            end
        end

        table.insert(menu, {header = "⬅️ Back", params = {event = "blackmarket:backToMain"}})
        exports['qb-menu']:openMenu(menu)
    end)
end

-- Handle item purchases
-- Handle quantity selection
RegisterNetEvent("blackmarket:openQuantity", function(data)
    OpenQuantityMenu(data.item, data.price, data.label)
end)

local function PromptBuyQuantity(itemName, itemLabel)
    local promptTitle = ("Buy %s"):format(itemLabel or itemName or "item")

    if GetResourceState('qb-input') == 'started' then
        local input = exports['qb-input']:ShowInput({
            header = promptTitle,
            submitText = "Purchase",
            inputs = {
                {
                    type = 'number',
                    isRequired = true,
                    name = 'quantity',
                    text = 'How many would you like to buy?'
                }
            }
        })

        if not input or input.quantity == nil then
            return nil
        end

        local q = math.floor(tonumber(input.quantity) or 0)
        if q < 1 then
            return nil
        end
        return q
    end

    AddTextEntry('HH_BM_QTY_TITLE', promptTitle)
    DisplayOnscreenKeyboard(1, 'HH_BM_QTY_TITLE', '', '', '', '', '', 4)
    while UpdateOnscreenKeyboard() == 0 do
        Wait(0)
    end

    if UpdateOnscreenKeyboard() ~= 1 then
        return nil
    end

    local result = GetOnscreenKeyboardResult()
    local q = math.floor(tonumber(result) or 0)
    if q < 1 then
        return nil
    end
    return q
end

-- Handle item purchases
RegisterNetEvent("blackmarket:buyItem", function(data)
    print("[blackmarket] CLIENT: Buy item event triggered with data:", json.encode(data))
    if not data or not data.item or not data.price then
        QBCore.Functions.Notify("Invalid item data.", "error")
        return
    end

    local itemLabel = data.label
    if not itemLabel and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[data.item] then
        itemLabel = QBCore.Shared.Items[data.item].label
    end
    itemLabel = itemLabel or tostring(data.item)

    local quantity = PromptBuyQuantity(data.item, itemLabel)
    if not quantity then
        QBCore.Functions.Notify("Purchase cancelled or invalid quantity.", "error")
        return
    end

    if quantity > 1000 then
        QBCore.Functions.Notify("Maximum purchase quantity is 1000.", "error")
        return
    end

    TriggerServerEvent("blackmarket:buyItem", data.item, data.price, quantity)
end)

local blackoutHighActive = false

RegisterNetEvent('blackmarket:client:UseBlackoutCapsule', function(lethal, consumedAmount)
    local ped = PlayerPedId()
    local amountUsed = tonumber(consumedAmount or 1) or 1

    if lethal then
        if amountUsed >= 2 then
            QBCore.Functions.Notify('You doubled up on the blackout capsules. Everything goes dark.', 'error', 5000)
        else
            QBCore.Functions.Notify('The capsule hits wrong. You start to flatline.', 'error', 5000)
        end

        DoScreenFadeOut(1200)
        Wait(1200)
        if not IsEntityDead(ped) then
            TriggerServerEvent('qb-ems:server:StoreDeathCause', 'poison')
            SetEntityHealth(ped, 0)
            ApplyDamageToPed(ped, 500, false)
        end
        Wait(1500)
        DoScreenFadeIn(1200)
        return
    end

    if blackoutHighActive then
        QBCore.Functions.Notify('You feel poisoned, but it turns into a filthy head rush instead.', 'primary', 5000)
        return
    end

    blackoutHighActive = true
    QBCore.Functions.Notify('The capsule was a dud. You are absolutely blasted.', 'success', 5000)
    StartScreenEffect('DrugsMichaelAliensFightIn', 10000, true)
    SetTimecycleModifier('spectator5')
    SetTimecycleModifierStrength(0.65)
    ShakeGameplayCam('DRUNK_SHAKE', 1.1)

    CreateThread(function()
        Wait(90000)
        StopGameplayCamShaking(true)
        StopScreenEffect('DrugsMichaelAliensFightIn')
        ClearTimecycleModifier()
        blackoutHighActive = false
    end)
end)

-- Handle item sales
RegisterNetEvent("blackmarket:sellItem", function(data)
    print("[blackmarket] CLIENT: Sell item event triggered with data:", json.encode(data))
    TriggerServerEvent("blackmarket:sellItem", data.item, data.price, data.quantity)
end)



-- Drug dealers removed - black market handles all selling

-- Spawn Black Market Trader
CreateThread(function()
    local cayoTrader = vector4(1545.0094, -2145.4790, 77.8153, 51.0471)
    RequestModel(`ig_ortega`)
    while not HasModelLoaded(`ig_ortega`) do
        Wait(50)
    end

    cayoTraderPed = CreatePed(4, `ig_ortega`, cayoTrader.x, cayoTrader.y, cayoTrader.z - 1.0, cayoTrader.w, false, true)
    SetEntityAsMissionEntity(cayoTraderPed, true, true)
    SetEntityCanBeDamaged(cayoTraderPed, false)
    SetBlockingOfNonTemporaryEvents(cayoTraderPed, true)
    SetEntityInvincible(cayoTraderPed, true)

    -- Target interaction
    exports['qb-target']:AddTargetEntity(cayoTraderPed, {
        options = {
            {
                type = "client",
                icon = "fas fa-shopping-basket",
                label = "Talk to Black Market Trader",
                action = function()
                    OpenBlackMarketMenu()
                end
            }
        },
        distance = 2.0
    })

    -- Add map blip
    local blip = AddBlipForCoord(cayoTrader.x, cayoTrader.y, cayoTrader.z)
    SetBlipSprite(blip, 501) -- Dollar sign
    SetBlipScale(blip, 0.8)
    SetBlipColour(blip, 1) -- Red
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Black Market Trader")
    EndTextCommandSetBlipName(blip)

    print("Meth Lab: Black Market Trader spawned")
end)

-- Clean up trader on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        if DoesEntityExist(cayoTraderPed) then
            DeleteEntity(cayoTraderPed)
        end
        print("Meth Lab: Peds cleaned up")
    end
end)

-- Debug command to check if props are spawned
RegisterCommand("checkmethprops", function()
    local spawnedCount = 0
    for _, location in pairs(methLabLocations) do
        if location.spawned then
            spawnedCount = spawnedCount + 1
        end
    end
    
    print("Meth Lab: Locations spawned: " .. spawnedCount .. "/" .. #methLabLocations)
    print("Meth Lab: Number of props: " .. #methProps)

    for i, propData in ipairs(methProps) do
        print("Prop " .. i .. " (Location " .. propData.locationId .. ", Type: " .. propData.type .. "): " .. tostring(DoesEntityExist(propData.entity)))
    end
end, false)

