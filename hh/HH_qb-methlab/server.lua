QBCore = exports['qb-core']:GetCoreObject()
local HH_RESOURCE = 'hallowed_hills'
local DRUG_SKILL = 'drug_manufacturing'

-- Talent checks (server-side, using HH_talenttree export if present)
local function HasTalent(src, fullPath, requiredLevel)
    if GetResourceState("HH_talenttree") ~= "started" then
        return true
    end
    if exports["HH_talenttree"] and exports["HH_talenttree"].HasTalent then
        return exports["HH_talenttree"]:HasTalent(src, fullPath, requiredLevel or 1) == true
    end
    return true
end

local function CanUseBlackMarket(src)
    return HasTalent(src, "illegal.rebel_1", 1)
end

local blackoutCapsuleUseAt = {}

local function GetTotalItemAmount(Player, itemName)
    if not (Player and Player.Functions and Player.Functions.GetItemsByName) then
        local item = Player and Player.Functions and Player.Functions.GetItemByName and Player.Functions.GetItemByName(itemName)
        return item and (item.amount or item.count or 0) or 0
    end

    local total = 0
    for _, item in ipairs(Player.Functions.GetItemsByName(itemName) or {}) do
        local stackAmount = tonumber(item.amount or item.count or 0) or 0
        total = total + stackAmount
    end
    return total
end

local function RemoveItemAcrossSlots(Player, itemName, amountNeeded)
    local remaining = tonumber(amountNeeded or 0) or 0
    if remaining <= 0 then
        return true
    end

    for _, item in ipairs((Player.Functions.GetItemsByName and Player.Functions.GetItemsByName(itemName)) or {}) do
        if remaining <= 0 then
            break
        end

        local stackAmount = tonumber(item.amount or item.count or 0) or 0
        if stackAmount > 0 then
            local takeAmount = math.min(remaining, stackAmount)
            local removed = Player.Functions.RemoveItem(itemName, takeAmount, item.slot)
            if not removed then
                return false
            end
            remaining = remaining - takeAmount
        end
    end

    return remaining <= 0
end

QBCore.Functions.CreateCallback("blackmarket:server:CanAccess", function(source, cb)
    cb(CanUseBlackMarket(source))
end)

-- MySQL is provided globally (same as hd_drug_lacing)

-- Black Market Trader profile + missions

math.randomseed(os.time())

QBCore.Functions.CreateUseableItem('blackout_capsule', function(source, item)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local totalCapsules = GetTotalItemAmount(Player, 'blackout_capsule')
    if totalCapsules <= 0 then
        TriggerClientEvent('QBCore:Notify', src, 'You do not have a blackout capsule.', 'error')
        return
    end

    if not RemoveItemAcrossSlots(Player, 'blackout_capsule', 1) then
        TriggerClientEvent('QBCore:Notify', src, 'You fumble the capsule and nothing happens.', 'error')
        return
    end

    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items['blackout_capsule'], 'remove', 1)

    local now = os.time()
    local recentUseAt = blackoutCapsuleUseAt[src] or 0
    local doubledUp = recentUseAt > 0 and (now - recentUseAt) <= 15
    local lethal = doubledUp or math.random(1, 100) <= 50

    if lethal then
        blackoutCapsuleUseAt[src] = nil
    else
        blackoutCapsuleUseAt[src] = now
    end

    TriggerClientEvent('blackmarket:client:UseBlackoutCapsule', src, lethal, doubledUp and 2 or 1)
end)

AddEventHandler('playerDropped', function()
    blackoutCapsuleUseAt[source] = nil
end)

local function GetBMConfig()
    return (Config and Config.BlackMarket) or {}
end

local function GetBlackMarketSellUnitPrice(itemName)
    local bm = GetBMConfig()
    local key = tostring(itemName or ""):lower()
    if key == "" then
        return 0
    end

    local configured = bm.BlackMarketSellRates
    if type(configured) == "table" then
        local direct = tonumber(configured[key])
        if direct and direct > 0 then
            return math.floor(direct + 0.5)
        end
    end

    local dropRates = bm.DrugDropPayoutRates
    if type(dropRates) == "table" then
        local drop = tonumber(dropRates[key])
        if drop and drop > 0 then
            local discount = tonumber(bm.BlackMarketSellDiscount)
            if discount == nil then discount = 0.20 end
            discount = math.max(0.0, math.min(1.0, discount))
            local reduced = drop * (1.0 - discount)
            return math.max(1, math.floor(reduced + 0.5))
        end
    end

    return 0
end

local function IsCornerOnlyDrugItem(itemName)
    local key = tostring(itemName or ""):lower()
    if key == "" then
        return false
    end

    if key:find("laced_cigar_", 1, true) then
        return true
    end

    if key:find("baggy", 1, true) then
        return true
    end

    if key == "fentanyl_dose" then
        return true
    end

    return false
end

local function DefaultMissions()
    return { active = {}, completed = {} }
end

local function DailyKey()
    local bm = GetBMConfig()
    local resetHour = tonumber(bm.DailyResetHour or 12) or 12
    local now = os.time()
    local t = os.date('*t', now)
    if t.hour < resetHour then
        t = os.date('*t', now - 86400)
    end
    return string.format('%04d-%02d-%02d', t.year, t.month, t.day)
end

-- Convert timestamp to date string for comparison
local function TimestampToDate(timestamp)
    if not timestamp then return nil end
    local t = os.date('*t', math.floor(timestamp / 1000))
    return string.format('%04d-%02d-%02d', t.year, t.month, t.day)
end

local function DecodeMissions(raw)
    if not raw or raw == '' then return DefaultMissions() end
    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then return DefaultMissions() end
    data.active = data.active or {}
    data.completed = data.completed or {}
    return data
end

local function DecodeDailyList(raw)
    if not raw or raw == '' then return nil end
    local ok, data = pcall(json.decode, raw)
    if not ok or type(data) ~= 'table' then return nil end
    return data
end

local function BuildDailyPool()
    local bm = GetBMConfig()
    local pool = {}
    if bm.DailyPool and #bm.DailyPool > 0 then
        for _, id in ipairs(bm.DailyPool) do
            if bm.Missions and bm.Missions[id] then
                table.insert(pool, id)
            end
        end
    else
        if bm.Missions then
            for id in pairs(bm.Missions) do
                table.insert(pool, id)
            end
        end
    end
    return pool
end

local function SelectDailyMissions()
    local bm = GetBMConfig()
    local pool = BuildDailyPool()
    local count = math.min(bm.DailyCount or 3, #pool)
    local selected = {}
    for _ = 1, count do
        local idx = math.random(1, #pool)
        table.insert(selected, pool[idx])
        table.remove(pool, idx)
    end
    return selected
end

-- Function to check if player can accept more missions
local function CanAcceptMoreMissions(profile)
    local activeCount = 0
    for _ in pairs(profile.missions.active) do
        activeCount = activeCount + 1
    end
    local completedCount = 0
    for _ in pairs(profile.missions.completed) do
        completedCount = completedCount + 1
    end
    local totalDailyMissions = #profile.dailyList
    return activeCount + completedCount < totalDailyMissions
end

local function IsMissionAvailable(profile, missionId)
    if not profile or not profile.dailyList then return false end
    for _, id in ipairs(profile.dailyList) do
        if id == missionId then return true end
    end
    return false
end

local function SaveTraderProfile(profile)
    -- Ensure dailyDate is stored as a proper date string, not timestamp
    local dailyDateToStore = profile.dailyDate
    if dailyDateToStore and type(dailyDateToStore) == "number" then
        -- If it's a timestamp, convert to date string
        dailyDateToStore = TimestampToDate(dailyDateToStore)
    end
    if not dailyDateToStore then
        dailyDateToStore = DailyKey()
    end
    
    MySQL.update.await(
        'UPDATE hh_blackmarket_trader SET level = ?, xp = ?, rep = ?, missions = ?, daily_date = ?, daily_missions = ? WHERE citizenid = ?',
        { profile.level, profile.xp, profile.rep, json.encode(profile.missions), dailyDateToStore, json.encode(profile.dailyList or {}), profile.citizenid }
    )
end

local function EnsureTraderProfile(cid)
    local row = MySQL.single.await('SELECT citizenid, level, xp, rep, missions, daily_date, daily_missions FROM hh_blackmarket_trader WHERE citizenid = ?', { cid })
    if not row then
        local missions = DefaultMissions()
        local today = DailyKey()
        local dailyList = SelectDailyMissions()
        print("[blackmarket] DEBUG: Creating new profile for", cid, "with daily list:", json.encode(dailyList))
        MySQL.insert.await('INSERT INTO hh_blackmarket_trader (citizenid, level, xp, rep, missions, daily_date, daily_missions) VALUES (?,?,?,?,?,?,?)',
            { cid, 1, 0, 0, json.encode(missions), today, json.encode(dailyList) })
        return { citizenid = cid, level = 1, xp = 0, rep = 0, missions = missions, dailyDate = today, dailyList = dailyList }
    end
    
    local today = DailyKey()
    print("[blackmarket] DEBUG: Loading existing profile for", cid)
    print("[blackmarket] DEBUG: Database daily_date:", row.daily_date, "Today:", today)
    print("[blackmarket] DEBUG: Database daily_missions:", row.daily_missions)
    
    local profile = {
        citizenid = row.citizenid,
        level = row.level or 1,
        xp = row.xp or 0,
        rep = row.rep or 0,
        missions = DecodeMissions(row.missions),
        dailyDate = row.daily_date,
        dailyList = DecodeDailyList(row.daily_missions) or {}
    }
    
    print("[blackmarket] DEBUG: Decoded daily list:", json.encode(profile.dailyList))

    -- Convert stored timestamp to date string for comparison
    local storedDate = TimestampToDate(profile.dailyDate)
    if not storedDate or storedDate ~= today then
        -- New day: reset missions and generate new daily list
        print("[blackmarket] DEBUG: New day detected, generating new daily list")
        profile.missions.active = {}
        profile.missions.completed = {}
        profile.dailyDate = today
        profile.dailyList = SelectDailyMissions()
        print("[blackmarket] DEBUG: New daily list:", json.encode(profile.dailyList))
        SaveTraderProfile(profile)
    elseif not profile.dailyList or #profile.dailyList == 0 then
        -- Edge case: daily list is empty, regenerate it
        print("[blackmarket] DEBUG: Daily list empty, regenerating")
        profile.dailyList = SelectDailyMissions()
        print("[blackmarket] DEBUG: Regenerated daily list:", json.encode(profile.dailyList))
        SaveTraderProfile(profile)
    else
        print("[blackmarket] DEBUG: Using existing daily list for same day")
    end
    -- IMPORTANT: If it's the same day and dailyList exists, DO NOT regenerate it

    return profile
end

local function ResolveCitizenId(input)
    local sourceId = tonumber(input)
    if sourceId and sourceId > 0 then
        local player = QBCore.Functions.GetPlayer(sourceId)
        if player and player.PlayerData and player.PlayerData.citizenid then
            return tostring(player.PlayerData.citizenid)
        end
        return nil
    end

    local cid = tostring(input or '')
    if cid == '' then
        return nil
    end
    return cid
end

local function GetTierFromProfileInput(input)
    local cid = ResolveCitizenId(input)
    if not cid then
        return 1
    end

    local profile = EnsureTraderProfile(cid)
    local tier = math.max(1, math.floor(tonumber(profile and profile.level) or 1))
    return tier
end

-- Exported for other resources (ex: HH_koth) to enforce the same blackmarket tier gating.
exports('GetPlayerBlackmarketTier', function(input)
    return GetTierFromProfileInput(input)
end)

exports('GetBlackmarketTier', function(input)
    return GetTierFromProfileInput(input)
end)

exports('GetPlayerTier', function(input)
    return GetTierFromProfileInput(input)
end)

local function GetLevelForXP(xp)
    local bm = GetBMConfig()
    local level = 1
    if bm.Levels then
        for i = #bm.Levels, 1, -1 do
            local def = bm.Levels[i]
            if xp >= (def.xp or 0) then
                level = def.level or i
                break
            end
        end
    end
    return level
end

local function GetNextLevelXP(level)
    local bm = GetBMConfig()
    if not bm.Levels then return nil end
    for _, def in ipairs(bm.Levels) do
        if def.level == level + 1 then return def.xp end
    end
    return nil
end

local function AddTraderXP(profile, amount)
    if not amount or amount <= 0 then return false end
    profile.xp = (profile.xp or 0) + amount
    local newLevel = GetLevelForXP(profile.xp)
    local leveledUp = newLevel > (profile.level or 1)
    profile.level = newLevel
    return leveledUp
end

local function AddTraderMoney(player, amount, moneyType)
    if not amount or amount <= 0 then return end
    local t = moneyType or 'cash'
    player.Functions.AddMoney(t, amount, 'blackmarket-reward')
end

local function GetItemCount(player, item)
    local it = player.Functions.GetItemByName(item)
    if not it then return 0 end
    return it.count or it.amount or 0
end

local function CompleteMission(profile, missionId, def, player, src)
    profile.missions.active[missionId] = nil
    profile.missions.completed[missionId] = (profile.missions.completed[missionId] or 0) + 1

    local leveledUp = AddTraderXP(profile, def.rewardXp or 0)
    AddTraderMoney(player, def.rewardCash or 0, GetBMConfig().MoneyType)
    SaveTraderProfile(profile)

    TriggerClientEvent('QBCore:Notify', src, ('Mission complete: %s'):format(def.label), 'success')
    if def.rewardXp or def.rewardCash then
        TriggerClientEvent('QBCore:Notify', src, ('Rewards: +%d XP, +$%d'):format(def.rewardXp or 0, def.rewardCash or 0), 'success')
    end
    if leveledUp then
        TriggerClientEvent('QBCore:Notify', src, ('Trader level up! Now Level %d'):format(profile.level), 'success')
    end
end

local function AddMissionProgress(profile, missionId, amount)
    local bm = GetBMConfig()
    local def = bm.Missions and bm.Missions[missionId]
    if not def then return false end
    if not profile.missions.active[missionId] then return false end
    local current = profile.missions.active[missionId] or 0
    local needed = def.required or 1
    local newProgress = math.min(current + (amount or 1), needed)
    profile.missions.active[missionId] = newProgress
    return newProgress >= needed
end

local function RewardActivity(src, activityId, context)
    local bm = GetBMConfig()
    local reward = bm.ActivityRewards and bm.ActivityRewards[activityId]
    if not reward then return end

    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local cid = Player.PlayerData.citizenid

    local profile = EnsureTraderProfile(cid)
    local leveledUp = AddTraderXP(profile, reward.xp or 0)
    AddTraderMoney(Player, reward.cash or 0, bm.MoneyType)

    if reward.missionId then
        local completed = AddMissionProgress(profile, reward.missionId, 1)
        if completed and bm.Missions and bm.Missions[reward.missionId] then
            TriggerClientEvent('QBCore:Notify', src, ('Mission ready to claim: %s'):format(bm.Missions[reward.missionId].label), 'success')
        end
    end

    SaveTraderProfile(profile)

    local xpText = reward.xp or 0
    local cashText = reward.cash or 0
    if xpText > 0 or cashText > 0 then
        TriggerClientEvent('QBCore:Notify', src, ('Black Market reward: +%d XP, +$%d'):format(xpText, cashText), 'success')
    end
    if leveledUp then
        TriggerClientEvent('QBCore:Notify', src, ('Trader level up! Now Level %d'):format(profile.level), 'success')
    end
end

-- Server-only event (do NOT register as net event)
AddEventHandler('blackmarket:server:RewardActivity', function(src, activityId, context)
    local playerSrc = src
    if type(playerSrc) ~= 'number' or playerSrc <= 0 then
        playerSrc = source
    end
    if not playerSrc or playerSrc <= 0 then return end
    RewardActivity(playerSrc, activityId, context)
end)

QBCore.Functions.CreateCallback('blackmarket:server:GetProfile', function(src, cb)
    if not CanUseBlackMarket(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return cb(nil)
    end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return cb(nil) end
    local profile = EnsureTraderProfile(Player.PlayerData.citizenid)

    local newLevel = GetLevelForXP(profile.xp or 0)
    if newLevel ~= profile.level then
        profile.level = newLevel
        SaveTraderProfile(profile)
    end

    cb({
        level = profile.level,
        xp = profile.xp,
        xpNext = GetNextLevelXP(profile.level),
        rep = profile.rep,
        missions = profile.missions,
        dailyDate = profile.dailyDate,
        dailyList = profile.dailyList
    })
end)

-- Callback to get detailed mission information for display
QBCore.Functions.CreateCallback('blackmarket:server:GetMissionDetails', function(src, cb)
    if not CanUseBlackMarket(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return cb(nil)
    end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return cb(nil) end
    local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
    local bm = GetBMConfig()

    local missionDetails = {
        dailyList = profile.dailyList,
        activeMissions = {},
        completedMissions = {},
        availableMissions = {}
    }

    -- Get details for active missions
    for missionId, progress in pairs(profile.missions.active) do
        local def = bm.Missions and bm.Missions[missionId]
        if def then
            table.insert(missionDetails.activeMissions, {
                id = missionId,
                label = def.label,
                description = def.description,
                type = def.type,
                progress = progress,
                required = def.required or 1,
                rewardXp = def.rewardXp or 0,
                rewardCash = def.rewardCash or 0,
                requiredItems = def.requiredItems or {}
            })
        end
    end

    -- Get details for completed missions
    for missionId, count in pairs(profile.missions.completed) do
        local def = bm.Missions and bm.Missions[missionId]
        if def then
            table.insert(missionDetails.completedMissions, {
                id = missionId,
                label = def.label,
                description = def.description,
                type = def.type,
                completedCount = count,
                rewardXp = def.rewardXp or 0,
                rewardCash = def.rewardCash or 0
            })
        end
    end

    -- Get details for available missions (daily list minus active/completed)
    local activeOrCompleted = {}
    for missionId in pairs(profile.missions.active) do activeOrCompleted[missionId] = true end
    for missionId in pairs(profile.missions.completed) do activeOrCompleted[missionId] = true end

    for _, missionId in ipairs(profile.dailyList) do
        if not activeOrCompleted[missionId] then
            local def = bm.Missions and bm.Missions[missionId]
            if def then
                table.insert(missionDetails.availableMissions, {
                    id = missionId,
                    label = def.label,
                    description = def.description,
                    type = def.type,
                    required = def.required or 1,
                    rewardXp = def.rewardXp or 0,
                    rewardCash = def.rewardCash or 0,
                    requiredItems = def.requiredItems or {}
                })
            end
        end
    end

    cb(missionDetails)
end)

RegisterNetEvent('blackmarket:server:AcceptMission', function(missionId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local bm = GetBMConfig()
    if not (bm.Missions and bm.Missions[missionId]) then
        return TriggerClientEvent('QBCore:Notify', src, 'Invalid mission.', 'error')
    end

    local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
    if not IsMissionAvailable(profile, missionId) then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission not available today.', 'error')
    end
    if profile.missions.completed[missionId] then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission already completed today.', 'error')
    end
    if profile.missions.active[missionId] then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission already active.', 'error')
    end
    if not CanAcceptMoreMissions(profile) then
        return TriggerClientEvent('QBCore:Notify', src, 'You have reached the daily mission limit.', 'error')
    end

    profile.missions.active[missionId] = 0
    SaveTraderProfile(profile)
    TriggerClientEvent('QBCore:Notify', src, ('Mission accepted: %s'):format(bm.Missions[missionId].label), 'success')
end)

RegisterNetEvent('blackmarket:server:ClaimMission', function(missionId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local bm = GetBMConfig()
    local def = bm.Missions and bm.Missions[missionId]
    if not def then
        return TriggerClientEvent('QBCore:Notify', src, 'Invalid mission.', 'error')
    end

    local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
    if not IsMissionAvailable(profile, missionId) then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission not available today.', 'error')
    end
    local progress = profile.missions.active[missionId]
    if not progress then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission not active.', 'error')
    end

    local needed = def.required or 1
    if progress < needed then
        return TriggerClientEvent('QBCore:Notify', src, ('Mission incomplete: %d/%d'):format(progress, needed), 'error')
    end

    CompleteMission(profile, missionId, def, Player, src)
end)

RegisterNetEvent('blackmarket:server:TurnInMission', function(missionId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local bm = GetBMConfig()
    local def = bm.Missions and bm.Missions[missionId]
    if not def or def.type ~= 'turnin' then
        return TriggerClientEvent('QBCore:Notify', src, 'Invalid turn-in mission.', 'error')
    end

    local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
    if not IsMissionAvailable(profile, missionId) then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission not available today.', 'error')
    end
    if profile.missions.completed[missionId] then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission already completed today.', 'error')
    end
    if not profile.missions.active[missionId] then
        return TriggerClientEvent('QBCore:Notify', src, 'Mission not active.', 'error')
    end

    local requiredItems = def.requiredItems or {}
    local missing = {}
    for _, req in ipairs(requiredItems) do
        local have = GetItemCount(Player, req.item)
        if have < req.amount then
            table.insert(missing, { item = req.item, need = req.amount - have })
        end
    end

    if #missing > 0 then
        local parts = {}
        for _, m in ipairs(missing) do
            table.insert(parts, ('%dx %s'):format(m.need, m.item))
        end
        return TriggerClientEvent('QBCore:Notify', src, ('Missing items: %s'):format(table.concat(parts, ', ')), 'error')
    end

    for _, req in ipairs(requiredItems) do
        Player.Functions.RemoveItem(req.item, req.amount)
        if QBCore.Shared.Items[req.item] then
            TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[req.item], 'remove', req.amount)
        end
    end

    CompleteMission(profile, missionId, def, Player, src)
end)

MySQL.ready(function()
    MySQL.query([[
        CREATE TABLE IF NOT EXISTS hh_blackmarket_trader (
            citizenid VARCHAR(50) PRIMARY KEY,
            level INT NOT NULL DEFAULT 1,
            xp INT NOT NULL DEFAULT 0,
            rep INT NOT NULL DEFAULT 0,
            missions LONGTEXT NULL,
            daily_date DATE NULL,
            daily_missions LONGTEXT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
        )
    ]])

    local colExists = MySQL.scalar.await([[
        SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'hh_blackmarket_trader'
          AND COLUMN_NAME = 'daily_date'
    ]])
    if tonumber(colExists or 0) == 0 then
        MySQL.query([[ALTER TABLE hh_blackmarket_trader ADD COLUMN daily_date DATE NULL]])
    end

    local colMissions = MySQL.scalar.await([[
        SELECT COUNT(*) FROM INFORMATION_SCHEMA.COLUMNS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = 'hh_blackmarket_trader'
          AND COLUMN_NAME = 'daily_missions'
    ]])
    if tonumber(colMissions or 0) == 0 then
        MySQL.query([[ALTER TABLE hh_blackmarket_trader ADD COLUMN daily_missions LONGTEXT NULL]])
    end
end)

local function GetHallowedDrugSkillLevel(src)
    if GetResourceState(HH_RESOURCE) ~= 'started' then return nil end
    local ok, level = pcall(function()
        return exports[HH_RESOURCE]:getPlayerSkillLevel(src, DRUG_SKILL)
    end)
    if ok and tonumber(level) then
        return tonumber(level)
    end
    return nil
end

local function AddHallowedDrugSkillXP(src, amount)
    if GetResourceState(HH_RESOURCE) ~= 'started' then return false end
    local xp = math.max(1, math.floor(tonumber(amount) or 0))
    local ok, result = pcall(function()
        return exports[HH_RESOURCE]:addSkillXP(src, DRUG_SKILL, xp)
    end)
    return ok and result == true
end

-- Function to get player's drug manufacturing level from hallowed_hills skill system
local function GetPlayerDrugManufacturingLevel(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return 1 end

    local level = GetHallowedDrugSkillLevel(src)
    if level then
        return level
    end

    -- Fallback if hallowed_hills is unavailable.
    local defaultLevel = 1
    print(("[methlab] Player %s using default level %d (hallowed_hills not available)"):format(src, defaultLevel))
    return defaultLevel
end

-- Store current cooking requirements per player
local cookingRequirements = {}

-- Flag to prevent duplicate prop spawns
local propsSpawned = false

-- Cleanup on player drop (avoid memory leak / stale session)
AddEventHandler('playerDropped', function()
    local src = source
    cookingRequirements[src] = nil
end)

-- Check if player can cook meth
QBCore.Functions.CreateCallback("methlab:canCook", function(source, cb)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return cb(false, "Player not found") end

    -- Get existing requirements or generate new ones for this cook session
    local requirements = cookingRequirements[src]

    if not requirements then
        -- Generate random requirements for this cook session (only if none exist)
        requirements = {
            acetone = math.random(2, 5),
            phosphoric_acid = math.random(2, 5),
            sudafed = math.random(2, 5)
        }
        cookingRequirements[src] = requirements
        print(("[methlab] New requirements for %s: %s acetone, %s phosphoric_acid, %s sudafed"):format(src, requirements.acetone, requirements.phosphoric_acid, requirements.sudafed))
    else
        print(("[methlab] Using existing requirements for %s: %s acetone, %s phosphoric_acid, %s sudafed"):format(src, requirements.acetone, requirements.phosphoric_acid, requirements.sudafed))
    end

    -- Try different item name variations
    local acetoneCount, phosphoricAcidCount, sudafedCount = 0, 0, 0

    -- Check for acetone variations
    local acetoneItem = Player.Functions.GetItemByName("acetone")
    if acetoneItem then
        acetoneCount = acetoneItem.count or acetoneItem.amount or 0
    end

    -- Check for phosphoric_acid variations
    local phosphoricAcidItem = Player.Functions.GetItemByName("phosphoric_acid")
    if phosphoricAcidItem then
        phosphoricAcidCount = phosphoricAcidItem.count or phosphoricAcidItem.amount or 0
    end

    -- Check for sudafed variations
    local sudafedItem = Player.Functions.GetItemByName("sudafed")
    if sudafedItem then
        sudafedCount = sudafedItem.count or sudafedItem.amount or 0
    end

    print(("[methlab] %s has %s acetone (needs %s)"):format(src, acetoneCount, requirements.acetone))
    print(("[methlab] %s has %s phosphoric_acid (needs %s)"):format(src, phosphoricAcidCount, requirements.phosphoric_acid))
    print(("[methlab] %s has %s sudafed (needs %s)"):format(src, sudafedCount, requirements.sudafed))
    print("[methlab] Debug - Full acetone item object:", json.encode(acetoneItem))
    print("[methlab] Debug - Full phosphoric_acid item object:", json.encode(phosphoricAcidItem))
    print("[methlab] Debug - Full sudafed item object:", json.encode(sudafedItem))

    if acetoneCount >= requirements.acetone and phosphoricAcidCount >= requirements.phosphoric_acid and sudafedCount >= requirements.sudafed then
        print(("[methlab] Requirements met for %s - starting cooking"):format(src))
        cb(true, nil, requirements)
    else
        local message = ("Need %s acetone, %s phosphoric_acid, and %s sudafed to cook meth!"):format(requirements.acetone, requirements.phosphoric_acid, requirements.sudafed)
        print(("[methlab] Requirements not met for %s - %s"):format(src, message))
        cb(false, message)
    end
end)

-- Finish Cooking and Add to Stash
RegisterNetEvent("methlab:finishCooking", function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then 
        print("[methlab] ERROR: Player not found for source", src)
        return 
    end

    -- Get the stored requirements for this player
    local requirements = cookingRequirements[src]

    if not requirements then
        print("[methlab] ERROR: No cooking requirements found for player", src)
        TriggerClientEvent('QBCore:Notify', src, "Cooking session expired!", "error")
        return
    end

    print("[methlab] DEBUG: Starting cooking process for player", src)
    print("[methlab] DEBUG: Requirements:", json.encode(requirements))

    -- Remove required amounts of items
    print("[methlab] DEBUG: Removing items...")
    Player.Functions.RemoveItem("acetone", requirements.acetone)
    Player.Functions.RemoveItem("phosphoric_acid", requirements.phosphoric_acid)
    Player.Functions.RemoveItem("sudafed", requirements.sudafed)

    -- Show item removals with correct amounts
    print("[methlab] DEBUG: Triggering item box animations for removal...")
    TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items["acetone"], "remove", requirements.acetone)
    TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items["phosphoric_acid"], "remove", requirements.phosphoric_acid)
    TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items["sudafed"], "remove", requirements.sudafed)

    -- Generate amount based on drug manufacturing level (different from bagging levels)
    local level = GetPlayerDrugManufacturingLevel(src)
    local methAmount
    if level >= 1 and level < 10 then
        methAmount = math.random(10, 15)
    elseif level >= 10 and level < 20 then
        methAmount = math.random(12, 16)
    elseif level >= 20 and level < 30 then
        methAmount = math.random(13, 17)
    elseif level >= 30 and level < 40 then
        methAmount = math.random(14, 18)
    elseif level >= 40 and level < 50 then
        methAmount = math.random(16, 19)
    elseif level >= 50 and level < 60 then
        methAmount = math.random(17, 20)
    elseif level >= 60 and level <= 70 then
        methAmount = math.random(19, 22)
    else
        methAmount = math.random(19, 22) -- Cap at level 70 max
    end

    print("[methlab] DEBUG: Generated meth amount:", methAmount, "bricks")
    print("[methlab] DEBUG: Adding meth_brick_70p to inventory...")

    -- Add meth to player inventory
    local addItemResult = Player.Functions.AddItem("meth_brick_70p", methAmount)
    print("[methlab] DEBUG: AddItem result:", addItemResult)

    if addItemResult then
        print("[methlab] DEBUG: Item added successfully to inventory")
        
        if QBCore.Shared.Items["meth_brick_70p"] then
            print("[methlab] DEBUG: Item definition found, triggering animation")
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items["meth_brick_70p"], "add", methAmount)
        else
            print("[methlab] ERROR: meth_brick_70p item definition not found in QBCore.Shared.Items")
        end

        -- Award drug manufacturing skill XP in hallowed_hills.
        local skillXP = math.max(1, math.floor((requirements.acetone + requirements.phosphoric_acid + requirements.sudafed) / 3))
        AddHallowedDrugSkillXP(src, skillXP)
    else
        print("[methlab] ERROR: Failed to add item to inventory")
    end

    -- Clear stored requirements after cooking
    cookingRequirements[src] = nil

    -- Notify player with requirements used (UPDATED TO SAY BRICKS)
    TriggerClientEvent('QBCore:Notify', src, ("Meth cooked! Used %s acetone, %s phosphoric_acid, and %s sudafed. Received %s bricks of 70\\%% pure meth!"):format(requirements.acetone, requirements.phosphoric_acid, requirements.sudafed, methAmount), "success")

    -- Debug logging
    print(("[methlab] Cooked %s bricks of 70%% meth for player %s"):format(methAmount, src))
end)

-- Open stash for player (qb-inventory 2.x+)
RegisterNetEvent("methlab:openStash", function(stashId)
    local src = source

    -- Default to the original stash if no stashId is provided
    stashId = stashId or "methlab_storage_1"

    -- Open the appropriate storage container based on location
    exports['qb-inventory']:OpenInventory(src, stashId, {
        label = "Meth Lab Storage",
        maxweight = 1000000,
        slots = 10,
    })
end)

-- Handle black market item purchases
RegisterNetEvent("blackmarket:buyItem", function(item, price, quantity)
    local src = source
    if not CanUseBlackMarket(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return
    end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    quantity = math.floor(tonumber(quantity or 1) or 1)
    if quantity < 1 then
        return TriggerClientEvent('QBCore:Notify', src, "Invalid quantity.", "error")
    end
    if quantity > 1000 then
        return TriggerClientEvent('QBCore:Notify', src, "Maximum purchase quantity is 1000.", "error")
    end

    local unitPrice = tonumber(price or 0) or 0
    local totalPrice = unitPrice * quantity

    if totalPrice <= 0 then
        return TriggerClientEvent('QBCore:Notify', src, "Invalid price.", "error")
    end

    -- Check if item is a weapon and player has required tier
    if string.match(item, "^weapon_") then
        local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
        local currentTier = profile and profile.level or 1
        
        -- Determine required tier for weapon
        local requiredTier = 1
        if string.match(item, "^weapon_pistol") or string.match(item, "^weapon_combatpistol") or string.match(item, "^weapon_vintagepistol") then
            requiredTier = 1
        elseif string.match(item, "^weapon_smg") or string.match(item, "^weapon_microsmg") or string.match(item, "^weapon_assaultsmg") or string.match(item, "^weapon_machinepistol") or string.match(item, "^weapon_minismg") then
            requiredTier = 2
        elseif string.match(item, "^weapon_pumpshotgun") or string.match(item, "^weapon_sawnoffshotgun") or string.match(item, "^weapon_assaultshotgun") or string.match(item, "^weapon_bullpupshotgun") or string.match(item, "^weapon_musket") then
            requiredTier = 3
        elseif string.match(item, "^weapon_assaultrifle") or string.match(item, "^weapon_carbinerifle") or string.match(item, "^weapon_advancedrifle") or string.match(item, "^weapon_specialcarbine") or string.match(item, "^weapon_bullpuprifle") or string.match(item, "^weapon_compactrifle") then
            requiredTier = 4
        elseif string.match(item, "^weapon_heavysniper") or string.match(item, "^weapon_marksmanrifle") or string.match(item, "^weapon_sniperrifle") or string.match(item, "^weapon_gusenberg") or string.match(item, "^weapon_mg") or string.match(item, "^weapon_combatmg") or string.match(item, "^weapon_rpg") or string.match(item, "^weapon_grenadelauncher") or string.match(item, "^weapon_minigun") then
            requiredTier = 5
        end
        
        if currentTier < requiredTier then
            return TriggerClientEvent('QBCore:Notify', src, ('You need to reach Tier %d to purchase this weapon!'):format(requiredTier), "error")
        end
    end
    
    -- Check if item is a gated luxury item
    if item == 'nitrous' then
        local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
        local currentTier = profile and profile.level or 1
        if currentTier < 2 then
            return TriggerClientEvent('QBCore:Notify', src, 'You need to reach Tier 2 to purchase nitrous!', "error")
        end
    elseif item == 'blackout_capsule' or item == 'cyanidepill' then
        local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
        local currentTier = profile and profile.level or 1
        if currentTier < 3 then
            return TriggerClientEvent('QBCore:Notify', src, 'You need to reach Tier 3 to purchase blackout capsules!', "error")
        end
    elseif item == 'parachute' then
        local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
        local currentTier = profile and profile.level or 1
        if currentTier < 4 then
            return TriggerClientEvent('QBCore:Notify', src, 'You need to reach Tier 4 to purchase a Parachute!', "error")
        end
    elseif item == 'selectfire_kit' or item == 'gun_switch' then
        local profile = EnsureTraderProfile(Player.PlayerData.citizenid)
        local currentTier = profile and profile.level or 1
        if currentTier < 5 then
            return TriggerClientEvent('QBCore:Notify', src, 'You need to reach Tier 5 to purchase this item!', "error")
        end
    end

    if Player.PlayerData.money.bank >= totalPrice then
        -- Remove money from bank
        Player.Functions.RemoveMoney('bank', totalPrice)

        -- Add items to inventory
        Player.Functions.AddItem(item, quantity)
        if QBCore.Shared.Items[item] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "add", quantity)
        end

        -- Notify player
        local itemLabel = (QBCore.Shared.Items[item] and QBCore.Shared.Items[item].label) or item
        local quantityText = quantity > 1 and (" x" .. quantity) or ""
        TriggerClientEvent('QBCore:Notify', src, ("Purchased %s%s for $%s"):format(itemLabel, quantityText, totalPrice), "success")
    else
        TriggerClientEvent('QBCore:Notify', src, ("Not enough money in bank! Need $%s"):format(totalPrice), "error")
    end
end)

-- Handle black market item sales
RegisterNetEvent("blackmarket:sellItem", function(item, price, quantity)
    print("[blackmarket] DEBUG: Sell event triggered!")
    print("[blackmarket] DEBUG: Parameters received:", item, price, quantity)
    
    local src = source
    if not CanUseBlackMarket(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You lack the required skill', 'error')
        return
    end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then 
        print("[blackmarket] ERROR: Player not found for source", src)
        return 
    end

    local requestedItem = tostring(item or "")

    local function sellSingleItemByAmount(itemName, sellAmount)
        if IsCornerOnlyDrugItem(itemName) then
            return false, 0, 0, "corner_only"
        end

        local unitPrice = GetBlackMarketSellUnitPrice(itemName)
        if unitPrice <= 0 then
            return false, 0, 0, "not_sellable"
        end

        local owned = GetTotalItemAmount(Player, itemName)
        if owned <= 0 then
            return false, 0, 0, "none_owned"
        end

        local amount = tonumber(sellAmount)
        if not amount or amount <= 0 then
            amount = owned
        else
            amount = math.floor(amount)
            if amount > owned then
                amount = owned
            end
        end

        if amount <= 0 then
            return false, 0, 0, "invalid_amount"
        end

        local removed = RemoveItemAcrossSlots(Player, itemName, amount)
        if not removed then
            return false, 0, 0, "remove_failed"
        end

        if QBCore.Shared.Items[itemName] then
            TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[itemName], "remove", amount)
        end

        local payout = unitPrice * amount
        return true, amount, payout, nil
    end

    -- Sell all sellable drugs in inventory
    if requestedItem == "__all__" then
        local aggregated = {}
        local items = (Player.PlayerData and Player.PlayerData.items) or {}
        for _, slotItem in pairs(items) do
            if slotItem and slotItem.name then
                local key = tostring(slotItem.name):lower()
                aggregated[key] = (aggregated[key] or 0) + (tonumber(slotItem.amount) or 0)
            end
        end

        local totalSold = 0
        local totalPayout = 0
        local soldKinds = 0

        for itemName, amount in pairs(aggregated) do
            if amount > 0 and GetBlackMarketSellUnitPrice(itemName) > 0 then
                local ok, soldAmount, payout = sellSingleItemByAmount(itemName, amount)
                if ok then
                    totalSold = totalSold + soldAmount
                    totalPayout = totalPayout + payout
                    soldKinds = soldKinds + 1
                end
            end
        end

        if totalPayout <= 0 then
            return TriggerClientEvent('QBCore:Notify', src, "You don't have any sellable drugs in your inventory.", "error")
        end

        local oldBank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
        local oldCash = Player.PlayerData.money and Player.PlayerData.money.cash or 0
        print(("[blackmarket][debug-sellall] BEFORE payout for player source %s | Bank: %s, Cash: %s | Adding Bank Payout: %s"):format(tostring(src), tostring(oldBank), tostring(oldCash), tostring(totalPayout)))
        
        local success = Player.Functions.AddMoney('bank', totalPayout, "blackmarket-sale-all")
        
        local newBank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
        local newCash = Player.PlayerData.money and Player.PlayerData.money.cash or 0
        local qbCorePlayer = QBCore.Functions.GetPlayer(src)
        local qbCoreBank = qbCorePlayer and qbCorePlayer.PlayerData and qbCorePlayer.PlayerData.money and qbCorePlayer.PlayerData.money.bank or "NIL"
        print(("[blackmarket][debug-sellall] AFTER payout | Success: %s | Local Player Object Bank: %s, Cash: %s | QBCore Players Table Bank: %s"):format(tostring(success), tostring(newBank), tostring(newCash), tostring(qbCoreBank)))

        TriggerClientEvent('QBCore:Notify', src, ("Sold %s items across %s drug types for $%s"):format(totalSold, soldKinds, totalPayout), "success")
        print(("[blackmarket] DEBUG: Sold all drugs | types=%s items=%s payout=%s"):format(soldKinds, totalSold, totalPayout))
        return
    end

    -- Sell one selected drug item (defaults to all owned if quantity missing/"all")
    local sellQuantity = tonumber(quantity)
    if type(quantity) == "string" and quantity:lower() == "all" then
        sellQuantity = nil
    end

    local ok, soldAmount, payout, reason = sellSingleItemByAmount(requestedItem, sellQuantity)
    if not ok then
        if reason == "corner_only" then
            return TriggerClientEvent('QBCore:Notify', src, ("Sell %s via corner selling, not black market."):format(tostring(requestedItem)), "error")
        elseif reason == "not_sellable" then
            print("[blackmarket] ERROR: Item not sellable in black market:", tostring(requestedItem))
            return TriggerClientEvent('QBCore:Notify', src, ("This item can't be sold here: %s"):format(tostring(requestedItem)), "error")
        elseif reason == "none_owned" then
            return TriggerClientEvent('QBCore:Notify', src, ("You don't have any %s to sell!"):format(requestedItem), "error")
        end

        print("[blackmarket] ERROR: Failed selling item:", tostring(requestedItem), "reason:", tostring(reason))
        return TriggerClientEvent('QBCore:Notify', src, ("Failed to sell %s."):format(requestedItem), "error")
    end

    local oldBank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
    local oldCash = Player.PlayerData.money and Player.PlayerData.money.cash or 0
    print(("[blackmarket][debug-sellone] BEFORE payout for player source %s | Bank: %s, Cash: %s | Adding Bank Payout: %s"):format(tostring(src), tostring(oldBank), tostring(oldCash), tostring(payout)))
    
    local success = Player.Functions.AddMoney('bank', payout, "blackmarket-sale-single")
    
    local newBank = Player.PlayerData.money and Player.PlayerData.money.bank or 0
    local newCash = Player.PlayerData.money and Player.PlayerData.money.cash or 0
    local qbCorePlayer = QBCore.Functions.GetPlayer(src)
    local qbCoreBank = qbCorePlayer and qbCorePlayer.PlayerData and qbCorePlayer.PlayerData.money and qbCorePlayer.PlayerData.money.bank or "NIL"
    print(("[blackmarket][debug-sellone] AFTER payout | Success: %s | Local Player Object Bank: %s, Cash: %s | QBCore Players Table Bank: %s"):format(tostring(success), tostring(newBank), tostring(newCash), tostring(qbCoreBank)))

    local itemLabel = (QBCore.Shared.Items[requestedItem] and QBCore.Shared.Items[requestedItem].label) or requestedItem
    local quantityText = soldAmount > 1 and (" x" .. soldAmount) or ""
    TriggerClientEvent('QBCore:Notify', src, ("Sold %s%s for $%s"):format(itemLabel, quantityText, payout), "success")
    print(("[blackmarket] DEBUG: Sale completed | item=%s qty=%s payout=%s"):format(tostring(requestedItem), tostring(soldAmount), tostring(payout)))
end)



-- Handle client request for prop spawning
RegisterNetEvent("methlab:requestSpawnProps")
AddEventHandler("methlab:requestSpawnProps", function()
    -- Spawn props for all clients when a player requests them
    TriggerClientEvent("methlab:spawnProps", -1)
end)

-- On resource start, ensure stashes exist and spawn props for all clients
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    print("Meth Lab: Server-side resource start")

    -- Create stashes with proper configuration (qb-inventory 2.x+)
    CreateThread(function()
        -- short delay to ensure qb-inventory is fully up
        Wait(500)

        -- Create stashes for multiple locations
        local stashIds = {
            "methlab_storage_1", -- Original Grapeseed location
            "methlab_storage_2", -- New location 2
            "methlab_storage_3"  -- New location 3
        }

        -- Stash creation will be handled by qb-inventory on-demand (lazy initialization)
        -- This is normal behavior for qb-inventory 2.x+
        print("Meth Lab: Stashes will be created automatically when first accessed")
        print(("Meth Lab: Ready to serve %d storage locations"):format(#stashIds))
    end)

    -- IMMEDIATELY spawn props for all clients when resource starts
    -- This ensures props are available even if no players are connected
    print("Meth Lab: Triggering immediate prop spawn for all clients")
    TriggerClientEvent("methlab:spawnProps", -1)
    
    -- Also set a timer to ensure props are spawned for any late-joining clients
    SetTimeout(5000, function()
        print("Meth Lab: Triggering secondary prop spawn for any late clients")
        TriggerClientEvent("methlab:spawnProps", -1)
    end)
end)
