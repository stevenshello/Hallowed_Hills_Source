-- Hallowed Hills Blueprint Level Gating System
-- Level-gated blueprints for pure-crafting mod
-- Integrates with crafting skills system

local QBCore = exports['qb-core']:GetCoreObject()

-- Blueprint level requirements
-- Maps blueprint names to required crafting skill levels only
Config.BlueprintRequirements = {
    -- MAGAZINE BLUEPRINTS (Keep as-is - DO NOT MODIFY)
    -- Level 5: SMGs
    ["blueprint_smg_mag_10"] = { craftingSkill = 5 },        -- SMG Mags 10 rounds level 5
    
    -- Level 10: Rifles
    ["blueprint_rifle_mag_10"] = { craftingSkill = 10 },     -- Rifle Mags 10 rounds level 10
    
    -- Level 15: Pistol Mags 10 rounds
    ["blueprint_pistol_mag_10"] = { craftingSkill = 15 },    -- Pistol Mags 10 rounds level 15
    
    -- Level 20: Rifle Mags 10 rounds
    ["blueprint_rifle_mag_10"] = { craftingSkill = 20 },     -- Rifle Mags 10 rounds level 20
    
    -- Level 25: SMG Mags 30 rounds
    ["blueprint_smg_mag_30"] = { craftingSkill = 25 },       -- SMG Mags 30 rounds level 25
    
    -- Level 30: Rifle Mags 30 rounds
    ["blueprint_rifle_mag_30"] = { craftingSkill = 30 },     -- Rifle Mags 30 rounds level 30
    
    -- Level 40: Pistol Mags 30 rounds
    ["blueprint_pistol_mag_30"] = { craftingSkill = 40 },    -- Pistol Mags 30 rounds level 40
    
    -- Level 45: SMG Mags 30 rounds
    ["blueprint_smg_mag_30"] = { craftingSkill = 45 },       -- SMG Mags 30 rounds level 45
    
    -- Level 50: Rifle Mags 30 rounds
    ["blueprint_rifle_mag_30"] = { craftingSkill = 50 },     -- Rifle Mags 30 rounds level 50
    
    -- Level 60: Pistol Mags 50 rounds
    ["blueprint_pistol_mag_50"] = { craftingSkill = 60 },    -- Pistol Mags 50 rounds level 60
    
    -- Level 65: SMG Mags 50 rounds
    ["blueprint_smg_mag_50"] = { craftingSkill = 65 },       -- SMG Mags 50 rounds level 65
    
    -- Level 70: Rifle Mags 50 rounds
    ["blueprint_rifle_mag_50"] = { craftingSkill = 70 },     -- Rifle Mags 50 rounds level 70
    
    -- Level 80: Pistol Mags 100 rounds
    ["blueprint_pistol_mag_100"] = { craftingSkill = 80 },   -- Pistol Mags 100 rounds level 80
    
    -- Level 85: SMG Mags 100 rounds
    ["blueprint_smg_mag_100"] = { craftingSkill = 85 },      -- SMG Mags 100 rounds level 85
    
    -- Level 90: Rifle Mags 100 rounds
    ["blueprint_rifle_mag_100"] = { craftingSkill = 90 },    -- Rifle Mags 100 rounds level 90
    
    -- Level 95: MG Mags 100 rounds
    ["blueprint_mg_mag_100"] = { craftingSkill = 95 },       -- MG Mags 100 rounds level 95
    
    -- Level 100: MG Mags 200 rounds
    ["blueprint_mg_mag_200"] = { craftingSkill = 100 },      -- MG Mags 200 rounds level 100
    
    -- Sniper Magazines (High Level)
    ["blueprint_snp_mag_10"] = { craftingSkill = 75 },
    ["blueprint_snp_mag_30"] = { craftingSkill = 80 },
    ["blueprint_snp_mag_50"] = { craftingSkill = 85 },
    ["blueprint_snp_mag_60"] = { craftingSkill = 90 },
    
    -- PURE-CRAFTING GUN BLUEPRINTS (NEW - Level Gated)
    -- Level 1: Basic Pistols
    ["weapon_pistol"] = { craftingSkill = 1 },               -- Walther P99
    ["weapon_pistol_mk2"] = { craftingSkill = 10 },           -- Pistol Mk II
    ["weapon_combatpistol"] = { craftingSkill = 10 },         -- Combat Pistol
    ["weapon_appistol"] = { craftingSkill = 30 },             -- AP Pistol
    ["weapon_pistol50"] = { craftingSkill = 30 },             -- Pistol .50
    ["weapon_snspistol"] = { craftingSkill = 20 },            -- SNS Pistol
    ["weapon_heavypistol"] = { craftingSkill = 30 },          -- Heavy Pistol
    ["weapon_vintagepistol"] = { craftingSkill = 20 },        -- Vintage Pistol
    ["weapon_flaregun"] = { craftingSkill = 5 },             -- Flare Gun
    ["weapon_marksmanpistol"] = { craftingSkill = 20 },       -- Marksman Pistol
    
    -- Level 5: Revolvers
    ["weapon_revolver"] = { craftingSkill = 5 },             -- Revolver
    ["weapon_revolver_mk2"] = { craftingSkill = 10 },         -- Violence
    ["weapon_doubleaction"] = { craftingSkill = 20 },         -- Double Action Revolver
    ["weapon_snspistol_mk2"] = { craftingSkill = 30 },        -- SNS Pistol Mk II
    ["weapon_raypistol"] = { craftingSkill = 50 },            -- Up-n-Atomizer
    ["weapon_ceramicpistol"] = { craftingSkill = 30 },        -- Ceramic Pistol
    ["weapon_navyrevolver"] = { craftingSkill = 10 },         -- Navy Revolver
    ["weapon_gadgetpistol"] = { craftingSkill = 20 },         -- Perico Pistol
    ["weapon_pistolxm3"] = { craftingSkill = 5 },            -- Pistol XM3
    
    -- Level 10: Basic SMGs
    ["blueprint_smg"] = { craftingSkill = 10 },              -- SMG Blueprint
    ["weapon_microsmg"] = { craftingSkill = 10 },            -- Micro SMG
    ["weapon_smg"] = { craftingSkill = 10 },                 -- SMG
    ["weapon_smg_mk2"] = { craftingSkill = 15 },             -- SMG Mk II
    ["weapon_assaultsmg"] = { craftingSkill = 20 },          -- Assault SMG
    ["weapon_combatpdw"] = { craftingSkill = 20 },           -- Combat PDW
    ["weapon_machinepistol"] = { craftingSkill = 30 },       -- Tec-9
    ["weapon_minismg"] = { craftingSkill = 30 },             -- Mini SMG
    ["weapon_raycarbine"] = { craftingSkill = 60 },          -- Unholy Hellbringer
    
    -- Level 15: Basic Shotguns
    ["weapon_pumpshotgun"] = { craftingSkill = 15 },         -- Pump Shotgun
    ["weapon_sawnoffshotgun"] = { craftingSkill = 15 },      -- Sawn-off Shotgun
    ["weapon_assaultshotgun"] = { craftingSkill = 25 },      -- Assault Shotgun
    ["weapon_bullpupshotgun"] = { craftingSkill = 35 },      -- Bullpup Shotgun
    ["weapon_musket"] = { craftingSkill = 15 },              -- Musket
    ["weapon_heavyshotgun"] = { craftingSkill = 25 },        -- Heavy Shotgun
    ["weapon_dbshotgun"] = { craftingSkill = 35 },           -- Double-barrel Shotgun
    ["weapon_autoshotgun"] = { craftingSkill = 40 },         -- Auto Shotgun
    ["weapon_pumpshotgun_mk2"] = { craftingSkill = 25 },     -- Pumpshotgun Mk II
    ["weapon_combatshotgun"] = { craftingSkill = 35 },       -- Combat Shotgun
    
    -- Level 20: Basic Rifles
    ["weapon_assaultrifle"] = { craftingSkill = 20 },        -- Assault Rifle
    ["weapon_assaultrifle_mk2"] = { craftingSkill = 40 },    -- Assault Rifle Mk II
    ["weapon_carbinerifle"] = { craftingSkill = 30 },        -- Carbine Rifle
    ["weapon_carbinerifle_mk2"] = { craftingSkill = 40 },    -- Carbine Rifle Mk II
    ["weapon_advancedrifle"] = { craftingSkill = 50 },       -- Advanced Rifle
    ["weapon_specialcarbine"] = { craftingSkill = 50 },      -- Special Carbine
    ["weapon_bullpuprifle"] = { craftingSkill = 45 },        -- Bullpup Rifle
    ["weapon_compactrifle"] = { craftingSkill = 40 },        -- Compact Rifle
    ["weapon_specialcarbine_mk2"] = { craftingSkill = 50 },  -- Special Carbine Mk II
    ["weapon_bullpuprifle_mk2"] = { craftingSkill = 60 },    -- Bullpup Rifle Mk II
    ["weapon_militaryrifle"] = { craftingSkill = 60 },       -- Military Rifle
    
    -- Level 25: Machine Guns
    ["weapon_mg"] = { craftingSkill = 65 },                  -- Machinegun
    ["weapon_combatmg"] = { craftingSkill = 75 },            -- Combat MG
    ["weapon_gusenberg"] = { craftingSkill = 55 },           -- Thompson SMG
    ["weapon_combatmg_mk2"] = { craftingSkill = 80 },        -- Combat MG Mk II
    
    -- Level 30: Sniper Rifles
    ["weapon_sniperrifle"] = { craftingSkill = 30 },         -- Sniper Rifle
    ["weapon_heavysniper"] = { craftingSkill = 50 },         -- Heavy Sniper
    ["weapon_marksmanrifle"] = { craftingSkill = 55 },       -- Marksman Rifle
    ["weapon_remotesniper"] = { craftingSkill = 60},        -- Remote Sniper
    ["weapon_heavysniper_mk2"] = { craftingSkill = 60 },     -- Heavy Sniper Mk II
    ["weapon_marksmanrifle_mk2"] = { craftingSkill = 60 },   -- Marksman Rifle Mk II
    
    -- Level 35: Heavy Weapons
    ["weapon_rpg"] = { craftingSkill = 35 },                 -- RPG
    ["weapon_grenadelauncher"] = { craftingSkill = 65 },     -- Grenade Launcher
    ["weapon_grenadelauncher_smoke"] = { craftingSkill = 35 }, -- Smoke Grenade Launcher
    ["weapon_minigun"] = { craftingSkill = 90 },             -- Minigun
    ["weapon_hominglauncher"] = { craftingSkill = 65 },      -- Homing Launcher
    ["weapon_rayminigun"] = { craftingSkill = 100},          -- Widowmaker
}

-- Check if player can craft a blueprint
function canCraftBlueprint(playerId, blueprintName)
    local Player = QBCore.Functions.GetPlayer(playerId)
    if not Player then return false, "Player not found" end
    
    -- Get crafting skill level
    local craftingSkillLevel = getPlayerSkillLevel(playerId, "crafting")
    
    -- Check if blueprint has requirements
    local requirements = Config.BlueprintRequirements[blueprintName]
    if not requirements then
        -- If no specific requirements, allow crafting
        return true
    end
    
    -- Check crafting skill requirement
    if craftingSkillLevel < requirements.craftingSkill then
        return false, ("Requires Crafting Skill Level %d (Current: %d)"):format(requirements.craftingSkill, craftingSkillLevel)
    end
    
    return true
end

-- Get blueprint requirements for display
function getBlueprintRequirements(blueprintName)
    return Config.BlueprintRequirements[blueprintName]
end

-- Get all blueprints a player can craft
function getPlayerAvailableBlueprints(playerId)
    local availableBlueprints = {}
    local craftingSkillLevel = getPlayerSkillLevel(playerId, "crafting")
    
    for blueprintName, requirements in pairs(Config.BlueprintRequirements) do
        if craftingSkillLevel >= requirements.craftingSkill then
            table.insert(availableBlueprints, blueprintName)
        end
    end
    
    return availableBlueprints
end

-- Event handler for blueprint checks
RegisterNetEvent('hallowed_hills:checkBlueprint', function(blueprintName)
    local src = source
    local canCraft, reason = canCraftBlueprint(src, blueprintName)
    
    if not canCraft then
        TriggerClientEvent('QBCore:Notify', src, reason, 'error')
        TriggerClientEvent('hallowed_hills:blueprintDenied', src, blueprintName, reason)
    else
        TriggerClientEvent('hallowed_hills:blueprintAllowed', src, blueprintName)
    end
end)

-- Command to check available blueprints
RegisterCommand('myblueprints', function(source, args, rawCommand)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local availableBlueprints = getPlayerAvailableBlueprints(src)
    local craftingSkillLevel = getPlayerSkillLevel(src, "crafting")
    
    TriggerClientEvent('QBCore:Notify', src, ("Crafting Skill: %d | Available Blueprints: %d"):format(craftingSkillLevel, #availableBlueprints), 'primary')
    
    -- Send available blueprints to client for display
    TriggerClientEvent('hallowed_hills:showAvailableBlueprints', src, availableBlueprints)
end, false)

-- Command to check specific blueprint requirements
RegisterCommand('checkblueprint', function(source, args, rawCommand)
    local src = source
    if #args < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'Usage: /checkblueprint [blueprint_name]', 'error')
        return
    end
    
    local blueprintName = args[1]
    local requirements = getBlueprintRequirements(blueprintName)
    
    if not requirements then
        TriggerClientEvent('QBCore:Notify', src, ('Blueprint "%s" not found or no restrictions'):format(blueprintName), 'error')
        return
    end
    
    local craftingSkillLevel = getPlayerSkillLevel(src, "crafting")
    
    local craftingSkillStatus = craftingSkillLevel >= requirements.craftingSkill and "✓" or "✗"
    
    TriggerClientEvent('QBCore:Notify', src, ('Blueprint: %s'):format(blueprintName), 'primary')
    TriggerClientEvent('QBCore:Notify', src, ('Crafting Skill: %s %d/%d'):format(craftingSkillStatus, craftingSkillLevel, requirements.craftingSkill), 'primary')
end, false)

-- Exports for other scripts
exports('canCraftBlueprint', canCraftBlueprint)
exports('getBlueprintRequirements', getBlueprintRequirements)
exports('getPlayerAvailableBlueprints', getPlayerAvailableBlueprints)


-- Pure-crafting integration: Filter blueprints based on player skill level
RegisterNetEvent('hallowed_hills:filterBlueprints', function(playerId, allBlueprints)
    local src = source
    if playerId and playerId ~= src then return end -- Only allow self-query
    
    local availableBlueprints = getPlayerAvailableBlueprints(src)
    local filteredBlueprints = {}
    
    -- Filter the provided blueprints list
    for _, blueprint in ipairs(allBlueprints or {}) do
        if table.contains(availableBlueprints, blueprint.name or blueprint) then
            table.insert(filteredBlueprints, blueprint)
        end
    end
    
    -- Send filtered list back to client
    TriggerClientEvent('hallowed_hills:blueprintsFiltered', src, filteredBlueprints)
end)

-- Helper function to check if table contains value
function table.contains(table, value)
    for _, v in ipairs(table) do
        if v == value then return true end
    end
    return false
end
