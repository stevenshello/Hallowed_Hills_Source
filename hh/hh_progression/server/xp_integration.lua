-- Hallowed Hills + ANZUS XP Integration
-- Server-side implementation for gathering and processing XP

local QBCore = exports['qb-core']:GetCoreObject()

-- Event: Award gathering XP (2 XP per gather)
RegisterServerEvent('HH_talenttree:server:addGatherXP')
AddEventHandler('HH_talenttree:server:addGatherXP', function(tree, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    
    -- Get current player data
    local playerData = MySQL.query.await('SELECT * FROM player_talent_trees WHERE citizenid = ?', {citizenid})
    if not playerData or #playerData == 0 then
        -- Create new record
        MySQL.insert('INSERT INTO player_talent_trees (citizenid, civilian_xp, police_xp, global_xp, firedept_xp, medical_xp, illegal_xp, quests_xp) VALUES (?, 0, 0, 0, 0, 0, 0, 0)', {citizenid})
        playerData = {civilian_xp = 0, police_xp = 0, global_xp = 0, firedept_xp = 0, medical_xp = 0, illegal_xp = 0, quests_xp = 0}
    else
        playerData = playerData[1]
    end
    
    -- Calculate gathering XP (2 XP per gather)
    local gatherXP = amount * Config.GetGatheringXP()
    
    -- Apply XP multiplier
    local multiplier = GetCurrentXPMultiplier()
    gatherXP = math.floor(gatherXP * multiplier)
    
    -- Update XP for the specific tree
    local currentXP = playerData[tree .. '_xp'] or 0
    local newXP = currentXP + gatherXP
    
    -- Update database
    MySQL.update('UPDATE player_talent_trees SET ?? = ? WHERE citizenid = ?', {tree .. '_xp', newXP, citizenid})
    
    -- Calculate new level and perk points using 99-level system
    local newLevel = Config.GetLevelFromXP(newXP)
    local totalPerkPoints = Config.GetTotalPerkPointsFromXP(newXP)
    
    -- Get previous level to check for level up
    local prevLevel = Config.GetLevelFromXP(currentXP)
    
    -- Get next level information for UI display
    local nextLevelInfo = Config.GetNextLevelInfo(newXP, newLevel)
    
    -- Trigger client event with level up information
    TriggerClientEvent('HH_talenttree:client:updateTalentData', src, {
        tree = tree,
        currentXP = newXP,
        level = newLevel,
        totalPerkPoints = totalPerkPoints,
        levelUp = (newLevel > prevLevel),
        levelUpPoints = (newLevel > prevLevel) and Config.GetPerkPointsForLevel(newLevel) or 0,
        nextLevelInfo = nextLevelInfo
    })
    
    -- Send notification for level up
    if newLevel > prevLevel then
        TriggerClientEvent('QBCore:Notify', src, 'Level Up! You reached ' .. Config.Levels[newLevel].displayName .. ' and earned ' .. Config.GetPerkPointsForLevel(newLevel) .. ' talent points!', 'success')
    else
        -- Send gathering XP notification
        TriggerClientEvent('QBCore:Notify', src, 'Gathering XP: +' .. gatherXP .. ' ' .. tree .. ' XP', 'success')
    end
end)

-- Event: Award processing XP (quantity-based)
RegisterServerEvent('HH_talenttree:server:addProcessingXP')
AddEventHandler('HH_talenttree:server:addProcessingXP', function(itemType, quantity)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    
    -- Get processing XP configuration
    local expType = Config.GetProcessingExpType(itemType)
    local totalXP = Config.GetProcessingXP(itemType, quantity)
    
    -- Apply XP multiplier
    local multiplier = GetCurrentXPMultiplier()
    totalXP = math.floor(totalXP * multiplier)
    
    -- Get current player data
    local playerData = MySQL.query.await('SELECT * FROM player_talent_trees WHERE citizenid = ?', {citizenid})
    if not playerData or #playerData == 0 then
        -- Create new record
        MySQL.insert('INSERT INTO player_talent_trees (citizenid, civilian_xp, police_xp, global_xp, firedept_xp, medical_xp, illegal_xp, quests_xp) VALUES (?, 0, 0, 0, 0, 0, 0, 0)', {citizenid})
        playerData = {civilian_xp = 0, police_xp = 0, global_xp = 0, firedept_xp = 0, medical_xp = 0, illegal_xp = 0, quests_xp = 0}
    else
        playerData = playerData[1]
    end
    
    -- Update XP for the specific tree
    local currentXP = playerData[expType.tree .. '_xp'] or 0
    local newXP = currentXP + totalXP
    
    -- Update database
    MySQL.update('UPDATE player_talent_trees SET ?? = ? WHERE citizenid = ?', {expType.tree .. '_xp', newXP, citizenid})
    
    -- Calculate new level and perk points using 99-level system
    local newLevel = Config.GetLevelFromXP(newXP)
    local totalPerkPoints = Config.GetTotalPerkPointsFromXP(newXP)
    
    -- Get previous level to check for level up
    local prevLevel = Config.GetLevelFromXP(currentXP)
    
    -- Get next level information for UI display
    local nextLevelInfo = Config.GetNextLevelInfo(newXP, newLevel)
    
    -- Trigger client event with level up information
    TriggerClientEvent('HH_talenttree:client:updateTalentData', src, {
        tree = expType.tree,
        currentXP = newXP,
        level = newLevel,
        totalPerkPoints = totalPerkPoints,
        levelUp = (newLevel > prevLevel),
        levelUpPoints = (newLevel > prevLevel) and Config.GetPerkPointsForLevel(newLevel) or 0,
        nextLevelInfo = nextLevelInfo
    })
    
    -- Send notification for level up
    if newLevel > prevLevel then
        TriggerClientEvent('QBCore:Notify', src, 'Level Up! You reached ' .. Config.Levels[newLevel].displayName .. ' and earned ' .. Config.GetPerkPointsForLevel(newLevel) .. ' talent points!', 'success')
    else
        -- Send processing XP notification
        TriggerClientEvent('QBCore:Notify', src, 'Processing XP: +' .. totalXP .. ' ' .. expType.tree .. ' XP for ' .. quantity .. ' ' .. itemType, 'success')
    end
end)

-- Event: Award general XP (for other activities)
RegisterServerEvent('HH_talenttree:server:addPlayerTalentXp')
AddEventHandler('HH_talenttree:server:addPlayerTalentXp', function(tree, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    
    -- Get current player data
    local playerData = MySQL.query.await('SELECT * FROM player_talent_trees WHERE citizenid = ?', {citizenid})
    if not playerData or #playerData == 0 then
        -- Create new record
        MySQL.insert('INSERT INTO player_talent_trees (citizenid, civilian_xp, police_xp, global_xp, firedept_xp, medical_xp, illegal_xp, quests_xp) VALUES (?, 0, 0, 0, 0, 0, 0, 0)', {citizenid})
        playerData = {civilian_xp = 0, police_xp = 0, global_xp = 0, firedept_xp = 0, medical_xp = 0, illegal_xp = 0, quests_xp = 0}
    else
        playerData = playerData[1]
    end
    
    -- Apply XP multiplier
    local multiplier = GetCurrentXPMultiplier()
    local finalAmount = math.floor(amount * multiplier)
    
    -- Update XP for the specific tree
    local currentXP = playerData[tree .. '_xp'] or 0
    local newXP = currentXP + finalAmount
    
    -- Update database
    MySQL.update('UPDATE player_talent_trees SET ?? = ? WHERE citizenid = ?', {tree .. '_xp', newXP, citizenid})
    
    -- Calculate new level and perk points using 99-level system
    local newLevel = Config.GetLevelFromXP(newXP)
    local totalPerkPoints = Config.GetTotalPerkPointsFromXP(newXP)
    
    -- Get previous level to check for level up
    local prevLevel = Config.GetLevelFromXP(currentXP)
    
    -- Get next level information for UI display
    local nextLevelInfo = Config.GetNextLevelInfo(newXP, newLevel)
    
    -- Trigger client event with level up information
    TriggerClientEvent('HH_talenttree:client:updateTalentData', src, {
        tree = tree,
        currentXP = newXP,
        level = newLevel,
        totalPerkPoints = totalPerkPoints,
        levelUp = (newLevel > prevLevel),
        levelUpPoints = (newLevel > prevLevel) and Config.GetPerkPointsForLevel(newLevel) or 0,
        nextLevelInfo = nextLevelInfo
    })
    
    -- Send notification for level up
    if newLevel > prevLevel then
        TriggerClientEvent('QBCore:Notify', src, 'Level Up! You reached ' .. Config.Levels[newLevel].displayName .. ' and earned ' .. Config.GetPerkPointsForLevel(newLevel) .. ' talent points!', 'success')
    else
        -- Send XP notification
        TriggerClientEvent('QBCore:Notify', src, 'Talent XP: +' .. finalAmount .. ' ' .. tree .. ' XP', 'success')
    end
end)

-- Function to get player talent data
function GetPlayerTalentData(citizenid)
    local playerData = MySQL.query.await('SELECT * FROM player_talent_trees WHERE citizenid = ?', {citizenid})
    if not playerData or #playerData == 0 then
        -- Create new record
        MySQL.insert('INSERT INTO player_talent_trees (citizenid, civilian_xp, police_xp, global_xp, firedept_xp, medical_xp, illegal_xp, quests_xp) VALUES (?, 0, 0, 0, 0, 0, 0, 0)', {citizenid})
        return {civilian_xp = 0, police_xp = 0, global_xp = 0, firedept_xp = 0, medical_xp = 0, illegal_xp = 0, quests_xp = 0}
    else
        return playerData[1]
    end
end

-- Function to get player level for a specific tree
function GetPlayerLevel(citizenid, tree)
    local playerData = GetPlayerTalentData(citizenid)
    local currentXP = playerData[tree .. '_xp'] or 0
    return Config.GetLevelFromXP(currentXP)
end

-- Function to get player total perk points for a specific tree
function GetPlayerPerkPoints(citizenid, tree)
    local playerData = GetPlayerTalentData(citizenid)
    local currentXP = playerData[tree .. '_xp'] or 0
    return Config.GetTotalPerkPointsFromXP(currentXP)
end

-- Function to check if player has a specific talent
function HasPlayerTalent(citizenid, tree, talentId)
    local playerData = GetPlayerTalentData(citizenid)
    local talents = playerData[tree .. '_talents'] or '{}'
    local talentTable = json.decode(talents)
    return talentTable[talentId] or 0
end

-- Event: Get player data for progress bar
RegisterServerEvent('HH_talenttree:server:getPlayerData')
AddEventHandler('HH_talenttree:server:getPlayerData', function(tree)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    local playerData = GetPlayerTalentData(citizenid)
    
    -- Get current XP for the specific tree
    local currentXP = playerData[tree .. '_xp'] or 0
    
    -- Calculate level and next level info
    local level = Config.GetLevelFromXP(currentXP)
    local nextLevelInfo = Config.GetNextLevelInfo(currentXP, level)
    
    -- Send data to client
    TriggerClientEvent('HH_talenttree:client:updateTalentData', src, {
        tree = tree,
        currentXP = currentXP,
        level = level,
        totalPerkPoints = Config.GetTotalPerkPointsFromXP(currentXP),
        levelUp = false,
        levelUpPoints = 0,
        nextLevelInfo = nextLevelInfo
    })
end)

-- XP rate ownership was moved to server/main.lua to avoid command/state duplication.

-- Exports for other scripts to use
exports('GetPlayerTalentData', GetPlayerTalentData)
exports('GetPlayerLevel', GetPlayerLevel)
exports('GetPlayerPerkPoints', GetPlayerPerkPoints)
exports('HasPlayerTalent', HasPlayerTalent)
