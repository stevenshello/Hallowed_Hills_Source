-- Hallowed Hills Crafting Skills System
-- Level-gated crafting skills that integrate with HH_talenttree
-- Separate from talents but uses the same level system

local QBCore = exports['qb-core']:GetCoreObject()
Config = Config or {}

-- Crafting Skill Configuration
-- Each skill has levels 1-10 with specific requirements and bonuses
Config.CraftingSkills = {
    -- Mining Skill
    mining = {
        name = "Mining",
        description = "Increases mining efficiency and yield",
        levels = {
            [1] = { reqLevel = 5, bonus = { yield = 0, speed = 0 } },
            [2] = { reqLevel = 10, bonus = { yield = 5, speed = 0 } },
            [3] = { reqLevel = 15, bonus = { yield = 10, speed = 5 } },
            [4] = { reqLevel = 20, bonus = { yield = 15, speed = 10 } },
            [5] = { reqLevel = 25, bonus = { yield = 20, speed = 15 } },
            [6] = { reqLevel = 30, bonus = { yield = 25, speed = 20 } },
            [7] = { reqLevel = 35, bonus = { yield = 30, speed = 25 } },
            [8] = { reqLevel = 40, bonus = { yield = 35, speed = 30 } },
            [9] = { reqLevel = 45, bonus = { yield = 40, speed = 35 } },
            [10] = { reqLevel = 50, bonus = { yield = 50, speed = 40 } }
        }
    },
    
    -- Drug Manufacturing Skill
    drug_manufacturing = {
        name = "Drug Manufacturing",
        description = "Used by drug manufacturing systems (lacing/methlab)",
        levels = {
            [1] = { reqLevel = 3, bonus = { yield = 0, speed = 0 } },
            [2] = { reqLevel = 8, bonus = { yield = 5, speed = 0 } },
            [3] = { reqLevel = 13, bonus = { yield = 10, speed = 5 } },
            [4] = { reqLevel = 18, bonus = { yield = 15, speed = 10 } },
            [5] = { reqLevel = 23, bonus = { yield = 20, speed = 15 } },
            [6] = { reqLevel = 28, bonus = { yield = 25, speed = 20 } },
            [7] = { reqLevel = 33, bonus = { yield = 30, speed = 25 } },
            [8] = { reqLevel = 38, bonus = { yield = 35, speed = 30 } },
            [9] = { reqLevel = 43, bonus = { yield = 40, speed = 35 } },
            [10] = { reqLevel = 48, bonus = { yield = 50, speed = 40 } }
        }
    },
    
    -- Metalworking Skill
    metalworking = {
        name = "Metalworking",
        description = "Increases metal processing and crafting efficiency", 
        levels = {
            [1] = { reqLevel = 8, bonus = { yield = 0, speed = 0 } },
            [2] = { reqLevel = 15, bonus = { yield = 5, speed = 0 } },
            [3] = { reqLevel = 22, bonus = { yield = 10, speed = 5 } },
            [4] = { reqLevel = 29, bonus = { yield = 15, speed = 10 } },
            [5] = { reqLevel = 36, bonus = { yield = 20, speed = 15 } },
            [6] = { reqLevel = 43, bonus = { yield = 25, speed = 20 } },
            [7] = { reqLevel = 50, bonus = { yield = 30, speed = 25 } }
        }
    },
    
    -- Agriculture Skill
    agriculture = {
        name = "Agriculture",
        description = "Increases farming yield and growth speed",
        levels = {
            [1] = { reqLevel = 2, bonus = { yield = 0, speed = 0, quality = 0 } },
            [2] = { reqLevel = 6, bonus = { yield = 5, speed = 0, quality = 2 } },
            [3] = { reqLevel = 10, bonus = { yield = 10, speed = 5, quality = 4 } },
            [4] = { reqLevel = 14, bonus = { yield = 15, speed = 10, quality = 6 } },
            [5] = { reqLevel = 18, bonus = { yield = 20, speed = 15, quality = 8 } },
            [6] = { reqLevel = 22, bonus = { yield = 25, speed = 20, quality = 10 } },
            [7] = { reqLevel = 26, bonus = { yield = 30, speed = 25, quality = 12 } },
            [8] = { reqLevel = 30, bonus = { yield = 35, speed = 30, quality = 14 } },
            [9] = { reqLevel = 34, bonus = { yield = 40, speed = 35, quality = 16 } },
            [10] = { reqLevel = 38, bonus = { yield = 50, speed = 40, quality = 20 } }
        }
    },

    -- General Gathering Skill (non-mining resource gathering)
    gathering = {
        name = "Gathering",
        description = "Increases non-mining gathering yield and speed",
        levels = {
            [1] = { reqLevel = 2, bonus = { yield = 0, speed = 0 } },
            [2] = { reqLevel = 6, bonus = { yield = 5, speed = 0 } },
            [3] = { reqLevel = 10, bonus = { yield = 10, speed = 5 } },
            [4] = { reqLevel = 14, bonus = { yield = 15, speed = 10 } },
            [5] = { reqLevel = 18, bonus = { yield = 20, speed = 15 } },
            [6] = { reqLevel = 22, bonus = { yield = 25, speed = 20 } },
            [7] = { reqLevel = 26, bonus = { yield = 30, speed = 25 } },
            [8] = { reqLevel = 30, bonus = { yield = 35, speed = 30 } },
            [9] = { reqLevel = 34, bonus = { yield = 40, speed = 35 } },
            [10] = { reqLevel = 38, bonus = { yield = 50, speed = 40 } }
        }
    },
    
    -- Processing Skill
    processing = {
        name = "Processing",
        description = "Increases processing speed",
        levels = {
            [1] = { reqLevel = 4, bonus = { speed = 0 } },
            [2] = { reqLevel = 9, bonus = { speed = 5 } },
            [3] = { reqLevel = 14, bonus = { speed = 10 } },
            [4] = { reqLevel = 19, bonus = { speed = 15 } },
            [5] = { reqLevel = 24, bonus = { speed = 20 } },
            [6] = { reqLevel = 29, bonus = { speed = 25 } },
            [7] = { reqLevel = 34, bonus = { speed = 30 } },
            [8] = { reqLevel = 39, bonus = { speed = 35 } },
            [9] = { reqLevel = 44, bonus = { speed = 40 } },
            [10] = { reqLevel = 49, bonus = { speed = 50 } }
        }
    },
    
    -- Crafting Skill
    crafting = {
        name = "Crafting",
        description = "Increases crafting efficiency and unlocks advanced recipes",
        levels = {
            [1] = { reqLevel = 6, bonus = { speed = 0, yield = 0 } },
            [2] = { reqLevel = 12, bonus = { speed = 5, yield = 5 } },
            [3] = { reqLevel = 18, bonus = { speed = 10, yield = 10 } },
            [4] = { reqLevel = 24, bonus = { speed = 15, yield = 15 } },
            [5] = { reqLevel = 30, bonus = { speed = 20, yield = 20 } },
            [6] = { reqLevel = 36, bonus = { speed = 25, yield = 25 } },
            [7] = { reqLevel = 42, bonus = { speed = 30, yield = 30 } },
            [8] = { reqLevel = 48, bonus = { speed = 40, yield = 40 } }
        }
    }
}

-- Player skill data storage
local PlayerSkills = {}
local MAX_SKILL_LEVEL = 100
local SKILLS_TABLE_NAME = "hallowed_hills_player_skills"
local SkillsTableReady = false
local SourceCitizenMap = {}

local function getCitizenId(playerId)
    local Player = QBCore.Functions.GetPlayer(playerId)
    if Player and Player.PlayerData and Player.PlayerData.citizenid then
        local citizenid = tostring(Player.PlayerData.citizenid)
        SourceCitizenMap[playerId] = citizenid
        return citizenid
    end
    return SourceCitizenMap[playerId]
end

local function buildDefaultSkillState()
    local state = {}
    for skillType, _ in pairs(Config.CraftingSkills or {}) do
        state[skillType] = 1
        state[skillType .. "_xp"] = 0
    end
    return state
end

local function normalizeSkillState(rawState)
    local state = buildDefaultSkillState()
    if type(rawState) ~= "table" then
        return state
    end

    for skillType, _ in pairs(Config.CraftingSkills or {}) do
        local levelValue = tonumber(rawState[skillType])
        if levelValue then
            state[skillType] = math.max(1, math.min(MAX_SKILL_LEVEL, math.floor(levelValue)))
        end

        local xpKey = skillType .. "_xp"
        local xpValue = tonumber(rawState[xpKey])
        if xpValue then
            state[xpKey] = math.max(0, math.floor(xpValue))
        end
    end

    -- Backward compatibility migration: old `woodworking` -> `drug_manufacturing`
    if rawState.drug_manufacturing == nil and rawState.woodworking ~= nil then
        local migratedLevel = tonumber(rawState.woodworking)
        if migratedLevel then
            state.drug_manufacturing = math.max(1, math.min(MAX_SKILL_LEVEL, math.floor(migratedLevel)))
        end
    end
    if rawState.drug_manufacturing_xp == nil and rawState.woodworking_xp ~= nil then
        local migratedXP = tonumber(rawState.woodworking_xp)
        if migratedXP then
            state.drug_manufacturing_xp = math.max(0, math.floor(migratedXP))
        end
    end

    return state
end

local function ensureSkillsTable()
    if SkillsTableReady then return true end
    if not (MySQL and MySQL.query and MySQL.query.await) then
        print("^1[Hallowed Hills Skills]^7 MySQL is not available; persistence disabled.")
        return false
    end

    local ok, err = pcall(function()
        MySQL.query.await(([[
            CREATE TABLE IF NOT EXISTS `%s` (
                `citizenid` VARCHAR(64) NOT NULL,
                `skills` LONGTEXT NOT NULL,
                `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                PRIMARY KEY (`citizenid`)
            )
        ]]):format(SKILLS_TABLE_NAME))
    end)

    if not ok then
        print(("^1[Hallowed Hills Skills]^7 Failed to ensure skills table: %s"):format(tostring(err)))
        return false
    end

    SkillsTableReady = true
    return true
end

local function savePlayerSkills(citizenid)
    local state = citizenid and PlayerSkills[citizenid] or nil
    if not state then return false end
    if not ensureSkillsTable() then return false end

    local payload = json.encode(state)
    local ok, err = pcall(function()
        MySQL.query.await(([[
            INSERT INTO `%s` (citizenid, skills)
            VALUES (?, ?)
            ON DUPLICATE KEY UPDATE
                skills = VALUES(skills),
                updated_at = CURRENT_TIMESTAMP
        ]]):format(SKILLS_TABLE_NAME), { citizenid, payload })
    end)

    if not ok then
        print(("^1[Hallowed Hills Skills]^7 Failed to save skills for %s: %s"):format(tostring(citizenid), tostring(err)))
        return false
    end

    return true
end

local function loadPlayerSkills(playerId)
    local citizenid = getCitizenId(playerId)
    if not citizenid then
        return nil, nil
    end

    local cached = PlayerSkills[citizenid]
    if cached then
        return cached, citizenid
    end

    local state = buildDefaultSkillState()
    if ensureSkillsTable() then
        local rows = MySQL.query.await(("SELECT skills FROM `%s` WHERE citizenid = ? LIMIT 1"):format(SKILLS_TABLE_NAME), { citizenid })
        local row = rows and rows[1] or nil

        if row and row.skills then
            local decoded = nil
            if type(row.skills) == "table" then
                decoded = row.skills
            elseif type(row.skills) == "string" and row.skills ~= "" then
                local ok, parsed = pcall(json.decode, row.skills)
                if ok and type(parsed) == "table" then
                    decoded = parsed
                end
            end
            state = normalizeSkillState(decoded)
        else
            PlayerSkills[citizenid] = state
            savePlayerSkills(citizenid)
            return state, citizenid
        end
    end

    PlayerSkills[citizenid] = state
    return state, citizenid
end

local function getEffectiveSkillLevelData(skillConfig, level)
    local levels = skillConfig and skillConfig.levels
    if type(levels) ~= "table" then return nil end

    local targetLevel = tonumber(level) or 1
    local selectedLevel = nil

    for rawLevel, _ in pairs(levels) do
        local configLevel = tonumber(rawLevel)
        if configLevel and configLevel <= targetLevel and (not selectedLevel or configLevel > selectedLevel) then
            selectedLevel = configLevel
        end
    end

    if not selectedLevel then
        for rawLevel, _ in pairs(levels) do
            local configLevel = tonumber(rawLevel)
            if configLevel and (not selectedLevel or configLevel < selectedLevel) then
                selectedLevel = configLevel
            end
        end
    end

    return selectedLevel and levels[selectedLevel] or nil
end

-- Get player's global level from HH_talenttree
local function getPlayerLevel(playerId)
    local Player = QBCore.Functions.GetPlayer(playerId)
    if not Player then return 100 end

    if type(ensureRow) ~= "function" or type(Config.Levels) ~= "table" then
        return 100
    end
    
    -- Get global XP from talent tree
    local citizenid = Player.PlayerData.citizenid
    local ok, xp = pcall(function()
        local _, xpData = ensureRow(citizenid) -- This function is from HH_talenttree
        return xpData
    end)
    if not ok or type(xp) ~= "table" then
        return 100
    end
    
    -- Calculate level from global XP
    local globalXP = 0
    for tree, treeXP in pairs(xp or {}) do
        globalXP = globalXP + (tonumber(treeXP) or 0)
    end
    
    -- Use the same level calculation as HH_talenttree
    local lastRank = 0
    for rank, data in pairs(Config.Levels) do
        local rankNum = tonumber(rank)
        local expRequired = tonumber(data and data.expRequired)
        if rankNum and expRequired and globalXP >= expRequired and rankNum > lastRank then
            lastRank = rankNum
        end
    end
    return lastRank > 0 and lastRank or 100
end

-- Get player's skill level
function getPlayerSkillLevel(playerId, skillType)
    if not Config.CraftingSkills[skillType] then
        return 1
    end

    local state = loadPlayerSkills(playerId)
    if not state then
        return 1
    end

    if state[skillType] == nil then
        state[skillType] = 1
    end

    return tonumber(state[skillType]) or 1
end

-- Get player's skill data (level and XP)
function getPlayerSkillData(playerId, skillType)
    if not Config.CraftingSkills[skillType] then
        return { level = 1, xp = 0 }
    end

    local state = loadPlayerSkills(playerId)
    if not state then
        return { level = 1, xp = 0 }
    end

    if state[skillType] == nil then
        state[skillType] = 1
    end

    local xpKey = skillType .. "_xp"
    if state[xpKey] == nil then
        state[xpKey] = 0
    end

    return {
        level = tonumber(state[skillType]) or 1,
        xp = tonumber(state[xpKey]) or 0
    }
end

-- Get skill bonuses for player
function getPlayerSkillBonuses(playerId)
    local bonuses = {
        mining = { yield = 0, speed = 0 },
        gathering = { yield = 0, speed = 0 },
        drug_manufacturing = { yield = 0, speed = 0 },
        metalworking = { yield = 0, speed = 0 },
        agriculture = { yield = 0, speed = 0, quality = 0 },
        processing = { speed = 0 },
        crafting = { speed = 0, yield = 0 }
    }
    
    for skillType, skillConfig in pairs(Config.CraftingSkills) do
        local level = getPlayerSkillLevel(playerId, skillType)
        local skillLevelData = getEffectiveSkillLevelData(skillConfig, level)
        
        if skillLevelData then
            for bonusType, bonusValue in pairs(skillLevelData.bonus) do
                bonuses[skillType][bonusType] = bonusValue
            end
        end
    end
    
    return bonuses
end

-- Check if player can use a skill level
function canUseSkill(playerId, skillType, requiredLevel)
    requiredLevel = tonumber(requiredLevel) or 1
    local playerLevel = getPlayerLevel(playerId)
    local skillLevel = getPlayerSkillLevel(playerId, skillType)
    
    -- Check if player has the required skill level
    if skillLevel < requiredLevel then
        return false, "Insufficient skill level"
    end
    
    -- Check if player meets level requirements for this skill level
    local skillConfig = Config.CraftingSkills[skillType]
    if not skillConfig then
        return false, "Unknown skill"
    end
    
    local skillLevelData = getEffectiveSkillLevelData(skillConfig, requiredLevel)
    if not skillLevelData then
        return true
    end

    local reqPlayerLevel = tonumber(skillLevelData.reqLevel) or 0
    if playerLevel < reqPlayerLevel then
        return false, "Player level too low"
    end
    
    return true
end

-- Award skill XP and level up
function addSkillXP(playerId, skillType, amount)
    if not Config.CraftingSkills[skillType] then return false end
    local baseAmount = tonumber(amount) or 0
    if baseAmount <= 0 then return false end

    local state, citizenid = loadPlayerSkills(playerId)
    if not state or not citizenid then
        return false
    end

    if state[skillType] == nil then
        state[skillType] = 1
    end
    local xpKey = skillType .. "_xp"
    if state[xpKey] == nil then
        state[xpKey] = 0
    end

    local currentLevel = tonumber(state[skillType]) or 1
    local skillConfig = Config.CraftingSkills[skillType]

    local multiplier = 1.0
    if type(GetCurrentXPMultiplier) == "function" then
        local ok, mult = pcall(GetCurrentXPMultiplier)
        if ok then
            multiplier = tonumber(mult) or 1.0
        end
    end
    local finalAmount = math.max(1, math.floor(baseAmount * multiplier))

    -- Award XP
    local player = QBCore.Functions.GetPlayer(playerId)
    if player then
        TriggerClientEvent('QBCore:Notify', playerId, ("Gained %d %s XP"):format(finalAmount, skillConfig.name), 'success')
    end
    
    -- Check for level up
    local totalXP = (tonumber(state[xpKey]) or 0) + finalAmount
    state[xpKey] = totalXP
    
    local newLevel = currentLevel
    while totalXP >= newLevel * 100 and newLevel < MAX_SKILL_LEVEL do
        newLevel = newLevel + 1
        totalXP = totalXP - (newLevel - 1) * 100
    end
    
    if newLevel > currentLevel then
        state[skillType] = newLevel
        state[xpKey] = totalXP
        
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            TriggerClientEvent('QBCore:Notify', playerId, ("%s Level Up! Now level %d"):format(skillConfig.name, newLevel), 'success')
            TriggerClientEvent('hallowed_hills:skillLevelUp', playerId, skillType, newLevel)
        end
    else
        state[xpKey] = totalXP
    end

    savePlayerSkills(citizenid)
    
    return true
end

-- Event handlers for skill progression
RegisterNetEvent('hallowed_hills:skillGather', function(skillType, amount)
    local src = source
    addSkillXP(src, skillType, amount)
end)

RegisterNetEvent('hallowed_hills:skillProcess', function(skillType, amount)
    local src = source
    addSkillXP(src, skillType, amount)
end)

RegisterNetEvent('hallowed_hills:skillCraft', function(skillType, amount)
    local src = source
    addSkillXP(src, skillType, amount)
end)

-- Set player's skill level directly (for admin commands)
function setPlayerSkillLevel(playerId, skillType, level)
    if not Config.CraftingSkills[skillType] then return false end

    local state, citizenid = loadPlayerSkills(playerId)
    if not state or not citizenid then
        return false
    end
    
    level = math.floor(tonumber(level) or 1)
    if level < 1 then level = 1 end
    if level > MAX_SKILL_LEVEL then level = MAX_SKILL_LEVEL end
    
    state[skillType] = level
    state[skillType .. "_xp"] = 0
    savePlayerSkills(citizenid)
    
    local player = QBCore.Functions.GetPlayer(playerId)
    if player then
        local skillName = Config.CraftingSkills[skillType].name
        TriggerClientEvent('QBCore:Notify', playerId, skillName .. " skill set to level " .. level, 'success')
    end
    
    return true
end

AddEventHandler('QBCore:Server:OnPlayerLoaded', function(player)
    local src = nil
    if type(player) == "number" then
        src = player
    elseif type(player) == "table" and player.PlayerData and player.PlayerData.source then
        src = tonumber(player.PlayerData.source)
    elseif type(source) == "number" and source > 0 then
        src = source
    end

    if src then
        loadPlayerSkills(src)
    end
end)

AddEventHandler('QBCore:Server:OnPlayerUnload', function(player)
    local src = nil
    if type(player) == "number" then
        src = player
    elseif type(source) == "number" and source > 0 then
        src = source
    end

    if not src then return end
    local citizenid = SourceCitizenMap[src]
    if citizenid then
        savePlayerSkills(citizenid)
        PlayerSkills[citizenid] = nil
        SourceCitizenMap[src] = nil
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    local citizenid = SourceCitizenMap[src]
    if citizenid then
        savePlayerSkills(citizenid)
        PlayerSkills[citizenid] = nil
        SourceCitizenMap[src] = nil
    end
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    ensureSkillsTable()
end)

-- Exports for other scripts to use
exports('getPlayerSkillLevel', getPlayerSkillLevel)
exports('getPlayerSkillData', getPlayerSkillData)
exports('getPlayerSkillBonuses', getPlayerSkillBonuses)
exports('canUseSkill', canUseSkill)
exports('addSkillXP', addSkillXP)
exports('setPlayerSkillLevel', setPlayerSkillLevel)
