local QBCore = exports['qb-core']:GetCoreObject()

-- UTIL: Level calculation functions based on Config.Levels
local function GetRankFromXP(xp)
    local lastRank = 0
    for rank, data in pairs(Config.Levels) do
        if xp >= data.expRequired then
            lastRank = rank
        end
    end
    return lastRank
end

-- Point model requested:
-- 1-10:  +1 per level, +10 at 10   => 20 total in bracket
-- 11-20: +2 per level, +20 at 20   => 40 total in bracket
-- 21-30: +3 per level, +30 at 30   => 60 total in bracket
-- ...
-- 91-100:+10 per level, +100 at 100 => 200 total in bracket
local function GetTotalPerkPointsForRank(rank)
    local lvl = math.max(0, math.floor(tonumber(rank) or 0))
    local fullTiers = math.floor(lvl / 10)
    local remainder = lvl % 10

    -- Completed tiers contribution: sum(20 * tierIndex)
    local total = 10 * fullTiers * (fullTiers + 1)
    -- Partial current tier contribution: tierValue points per level
    total = total + (remainder * (fullTiers + 1))

    return math.floor(total)
end

local function GetTotalPerkPointsForXP(xp)
    local rank = GetRankFromXP(xp)
    return GetTotalPerkPointsForRank(rank)
end

-- Helper function to get next rank XP requirement
local function GetNextRankXP(xp)
    local current = GetRankFromXP(xp)
    local next = Config.Levels[current + 1]
    if next then return next.expRequired end
    return Config.Levels[current].expRequired -- max level
end

-- GLOBAL: XP/points are accumulated across all trees
local function GetGlobalXP(xpTable)
    local total = 0
    for tree,_ in pairs(Config.Trees) do
        total = total + (tonumber(xpTable[tree]) or 0)
    end
    return total
end

local function GetTotalSpentPoints(unlocks)
  local total = 0
  for treeKey, tree in pairs(Config.Trees) do
    local u = unlocks[treeKey] or {}
        for _, node in ipairs(tree.nodes or {}) do
            local lvl = u[node.id] or 0
            if lvl > 0 then
                local cost = node.cost or 1
                total = total + (lvl * cost)
            end
        end
    end
  return total
end

local function GetPointsOverride(unlocks, xpTable)
  if type(unlocks) ~= 'table' then return 0 end
  local meta = unlocks.__meta
  if type(meta) ~= 'table' then return 0 end

  -- Temporary overrides should only apply until the player's XP changes.
  local mode = tostring(meta.points_override_mode or '')
  if mode == 'until_xp_change' then
    local anchor = tonumber(meta.points_override_anchor_xp)
    if anchor ~= nil then
      local currentGlobalXP = GetGlobalXP(xpTable or {})
      if currentGlobalXP ~= anchor then
        -- Expire and clear temporary override once XP has changed in any way.
        meta.points_override = 0
        meta.points_override_mode = nil
        meta.points_override_anchor_xp = nil
        return 0
      end
    end
  end

  local bonus = tonumber(meta.points_override) or 0
  return math.floor(bonus)
end

local function SetPointsOverride(unlocks, overrideValue)
  if type(unlocks) ~= 'table' then return end
  local value = math.floor(tonumber(overrideValue) or 0)
  unlocks.__meta = unlocks.__meta or {}
  unlocks.__meta.points_override = value
end

local function SetTemporaryPointsOverride(unlocks, overrideValue, xpTable)
  if type(unlocks) ~= 'table' then return end
  local value = math.floor(tonumber(overrideValue) or 0)
  unlocks.__meta = unlocks.__meta or {}
  unlocks.__meta.points_override = value
  unlocks.__meta.points_override_mode = 'until_xp_change'
  unlocks.__meta.points_override_anchor_xp = GetGlobalXP(xpTable or {})
end

local function ClearPointsOverride(unlocks)
  if type(unlocks) ~= 'table' then return end
  unlocks.__meta = unlocks.__meta or {}
  unlocks.__meta.points_override = 0
  unlocks.__meta.points_override_mode = nil
  unlocks.__meta.points_override_anchor_xp = nil
end

local function ComputeBaseAvailablePoints(xpTable, unlocks)
  local globalXP = GetGlobalXP(xpTable)
  local totalEarned = GetTotalPerkPointsForXP(globalXP)
  local spent = GetTotalSpentPoints(unlocks)
  return math.max((totalEarned + (Config.StartingPoints or 0)) - spent, 0)
end

local function ComputeGlobalProgress(xpTable, unlocks)
  local globalXP = GetGlobalXP(xpTable)
  local globalRank = GetRankFromXP(globalXP)
  local globalNextXP = GetNextRankXP(globalXP)
  local baseAvailable = ComputeBaseAvailablePoints(xpTable, unlocks)
  local available = math.max(baseAvailable + GetPointsOverride(unlocks, xpTable), 0)
  return globalXP, globalRank, globalNextXP, available
end

local function BuildPointsTable(points)
    local pts = {}
    for tree,_ in pairs(Config.Trees) do
        pts[tree] = points
    end
    return pts
end

-- UTIL: ensure DB row for a citizenid
local function ensureRow(citizenid)
  local row = MySQL.single.await('SELECT points, xp, unlocks, last_respec FROM hd_talents WHERE citizenid = ?', { citizenid })
  if not row then
    local pts, xp, un = {}, {}, {}
    for tree,_ in pairs(Config.Trees) do
      pts[tree] = Config.StartingPoints or 0
      xp[tree]  = 0
      un[tree]  = {}
    end
    MySQL.insert.await('INSERT INTO hd_talents (citizenid, points, xp, unlocks) VALUES (?, ?, ?, ?)',
      { citizenid, json.encode(pts), json.encode(xp), json.encode(un) })
    return pts, xp, un, nil
  else
    local last = row.last_respec
    local pts = json.decode(row.points) or {}
    local xp = json.decode(row.xp) or {}
    local un = json.decode(row.unlocks) or {}
    for tree,_ in pairs(Config.Trees) do
      if pts[tree] == nil then pts[tree] = Config.StartingPoints or 0 end
      if xp[tree] == nil then xp[tree] = 0 end
      if un[tree] == nil then un[tree] = {} end
    end
    return pts, xp, un, last
  end
end

local function saveAll(citizenid, points, xp, unlocks)
  MySQL.update.await('UPDATE hd_talents SET points=?, xp=?, unlocks=? WHERE citizenid=?',
    { json.encode(points), json.encode(xp), json.encode(unlocks), citizenid })
end

local function parseTimestamp(ts)
  if not ts then return nil end
  -- Ensure ts is a string, convert if it's a number
  if type(ts) == 'number' then
    ts = tostring(ts)
  end
  if type(ts) ~= 'string' then return nil end
  
  local y,mo,d,h,mi,s = ts:match('(%d+)%-(%d+)%-(%d+) (%d+):(%d+):(%d+)')
  if not y then return nil end
  return os.time({year=tonumber(y), month=tonumber(mo), day=tonumber(d), hour=tonumber(h), min=tonumber(mi), sec=tonumber(s)})
end

local function validatePrereqs(unlocksTable, treeKey, node)
  for _, req in ipairs(node.prereq or {}) do
    local cur = (unlocksTable[treeKey] or {})[req.id] or 0
    if cur < (req.lvl or 1) then return false end
  end
  return true
end

-- PUBLIC API
local function GetTalentLevel(source, fullPath)
  local Player = QBCore.Functions.GetPlayer(source); if not Player then return 0 end
  local citizenid = Player.PlayerData.citizenid
  local _, _, unlocks = ensureRow(citizenid)
  local tree, node = fullPath:match('([^%.]+)%.(.+)')
  if not tree or not node then return 0 end
  if not unlocks[tree] then return 0 end
  return unlocks[tree][node] or 0
end

local function HasTalent(source, fullPath, minLevel)
  return GetTalentLevel(source, fullPath) >= (minLevel or 1)
end

local function AddTalentXP(source, treeKey, amount)
  if (amount or 0) <= 0 then return false end
  local Player = QBCore.Functions.GetPlayer(source); if not Player then return false end
  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)

  if not Config.Trees[treeKey] then return false end
  local _, _, _, prevAvailable = ComputeGlobalProgress(xp, unlocks)

  xp[treeKey] = (xp[treeKey] or 0) + amount

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  local gained = available - prevAvailable

  points = BuildPointsTable(available)

  saveAll(citizenid, points, xp, unlocks)

  TriggerClientEvent('hd_talenttree:updateXP', source, {
    tree = treeKey,
    xp = globalXP,
    nextXP = globalNextXP,
    rank = globalRank,
    delta = amount,
    global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = available }
  })

  if gained > 0 then
    TriggerClientEvent('QBCore:Notify', source, ('You gained %d talent point(s)!'):format(gained), 'success')
  end
  return true
end

-- ANZUS XP System Integration
-- Event: Award gathering XP (2 XP per gather)
RegisterServerEvent('HH_talenttree:server:addGatherXP')
AddEventHandler('HH_talenttree:server:addGatherXP', function(tree, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    local points, xp, unlocks = ensureRow(citizenid)
    
    -- Calculate gathering XP (2 XP per gather)
    local gatherXP = amount * 2
    
    local _, _, _, prevAvailable = ComputeGlobalProgress(xp, unlocks)

    -- Update XP for the specific tree (global level is derived from total XP)
    xp[tree] = (xp[tree] or 0) + gatherXP
    
    local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
    local gained = available - prevAvailable

    points = BuildPointsTable(available)
    
    saveAll(citizenid, points, xp, unlocks)
    
    -- Send live update event for progress bar
    TriggerClientEvent("hd_talenttree:updateXP", src, {
        tree = tree,
        xp = globalXP,
        nextXP = globalNextXP,
        rank = globalRank,
        delta = gatherXP,
        global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = available }
    })
    
    -- Send notification
    if gained > 0 then
        TriggerClientEvent('QBCore:Notify', src, ('Level Up! You gained %d talent point(s)!'):format(gained), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, ('Gathering XP: +%d XP (%s)'):format(gatherXP, tree), 'success')
    end
end)

-- Event: Award processing XP (quantity-based)
RegisterServerEvent('HH_talenttree:server:addProcessingXP')
AddEventHandler('HH_talenttree:server:addProcessingXP', function(itemType, quantity)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    local points, xp, unlocks = ensureRow(citizenid)
    
    -- Get processing XP configuration
    local expType = Config.ProcessingExp[itemType] or { tree = 'civilian', xpPerItem = 15 }
    local totalXP = quantity * expType.xpPerItem
    
    local _, _, _, prevAvailable = ComputeGlobalProgress(xp, unlocks)

    -- Update XP for the specific tree (global level is derived from total XP)
    xp[expType.tree] = (xp[expType.tree] or 0) + totalXP
    
    local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
    local gained = available - prevAvailable

    points = BuildPointsTable(available)
    
    saveAll(citizenid, points, xp, unlocks)
    
    -- Send notification
    if gained > 0 then
        TriggerClientEvent('QBCore:Notify', src, ('Level Up! You gained %d talent point(s)!'):format(gained), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, ('Processing XP: +%d XP (%s) for %d %s'):format(totalXP, expType.tree, quantity, itemType), 'success')
    end
end)

-- Event: Award general XP (for other activities)
RegisterServerEvent('HH_talenttree:server:addPlayerTalentXp')
AddEventHandler('HH_talenttree:server:addPlayerTalentXp', function(tree, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    local citizenid = Player.PlayerData.citizenid
    local points, xp, unlocks = ensureRow(citizenid)
    
    local _, _, _, prevAvailable = ComputeGlobalProgress(xp, unlocks)

    -- Update XP for the specific tree (global level is derived from total XP)
    xp[tree] = (xp[tree] or 0) + amount
    
    local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
    local gained = available - prevAvailable

    points = BuildPointsTable(available)
    
    saveAll(citizenid, points, xp, unlocks)
    
    -- Send notification
    if gained > 0 then
        TriggerClientEvent('QBCore:Notify', src, ('Level Up! You gained %d talent point(s)!'):format(gained), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, ('Talent XP: +%d XP (%s)'):format(amount, tree), 'success')
    end
end)

exports('HasTalent', HasTalent)
exports('GetTalentLevel', GetTalentLevel)
exports('AddTalentXP', AddTalentXP)

local function getTierValue(source, treeKey, tiers, defaultValue)
  local value = defaultValue
  for _, tier in ipairs(tiers or {}) do
    local nodeId = tostring(tier.id or "")
    if nodeId ~= "" then
      local fullPath = ("%s.%s"):format(treeKey, nodeId)
      if GetTalentLevel(source, fullPath) >= 1 then
        value = tier.value
      end
    end
  end
  return value
end

local function GetGatherExtraChancePct(source, gatherType)
  local isMining = tostring(gatherType or ""):lower() == "mining"
  local ids = isMining and {
    { id = "mine_1", value = 10 },
    { id = "mine_2", value = 20 },
    { id = "mine_3", value = 30 },
    { id = "mine_4", value = 40 }
  } or {
    { id = "gather_1", value = 10 },
    { id = "gather_2", value = 20 },
    { id = "gather_3", value = 30 },
    { id = "gather_4", value = 40 }
  }
  return getTierValue(source, "civilian", ids, 0)
end

local function GetProcessingSpeedBonusPct(source)
  return getTierValue(source, "civilian", {
    { id = "processing_1", value = 10 },
    { id = "processing_2", value = 15 },
    { id = "processing_3", value = 25 },
    { id = "processing_4", value = 40 },
    { id = "processing_5", value = 55 },
    { id = "processing_6", value = 75 }
  }, 0)
end

local function GetProcessingCostMultiplier(source)
  if GetTalentLevel(source, "civilian.processing_7") >= 1 then
    return 0.5
  end
  return 1.0
end

local function GetGarbageSearchSpeedBonusPct(source)
  -- Garbage search speed perks were removed; keep export for compatibility.
  return 0
end

local function HasGarbageSearchQualityBonus(source)
  return GetTalentLevel(source, "civilian.garbage_searchChance_1") >= 1
end

local function GetBurglarySpeedBonusPct(source)
  return getTierValue(source, "civilian", {
    { id = "burglary_1", value = 15 },
    { id = "burglary_2", value = 20 },
    { id = "burglary_3", value = 25 },
    { id = "burglary_4", value = 35 }
  }, 0)
end

local function GetBurglaryAlarmReductionPct(source)
  if GetTalentLevel(source, "civilian.burglary_stealth_1") >= 1 then
    return 20
  end
  return 0
end

local function HasHomeOwnership(source)
  return GetTalentLevel(source, "civilian.home_1") >= 1
end

local function CanGatherMoonshine(source)
  return GetTalentLevel(source, "illegal.moonshine_1") >= 1
end

local function GetLockpickSpeedBonusPct(source)
  return getTierValue(source, "illegal", {
    { id = "locksmith_1", value = 10 },
    { id = "locksmith_2", value = 15 },
    { id = "locksmith_3", value = 25 },
    { id = "locksmith_4", value = 45 },
    { id = "locksmith_5", value = 75 }
  }, 0)
end

local function GetRobberySpeedBonusPct(source)
  if GetTalentLevel(source, "illegal.gasrobbery_1") >= 1 then
    return 50
  end
  return 0
end

local function GetImpoundSpeedMultiplier(source)
  if GetTalentLevel(source, "police.impoundSpeed_2") >= 1 then
    return 3.0 -- 200% faster
  end
  if GetTalentLevel(source, "police.impoundSpeed_1") >= 1 then
    return 2.0 -- 100% faster
  end
  return 1.0
end

local function GetEvidenceSpeedBonusPct(source)
  if GetTalentLevel(source, "global.evidence_2") >= 1 then
    return 50
  end
  if GetTalentLevel(source, "global.evidence_1") >= 1 then
    return 25
  end
  return 0
end

local function GetDeathTimerMultiplier(source)
  if GetTalentLevel(source, "global.death_timer_4") >= 1 then return 2.0 end
  if GetTalentLevel(source, "global.death_timer_3") >= 1 then return 1.75 end
  if GetTalentLevel(source, "global.death_timer_2") >= 1 then return 1.50 end
  if GetTalentLevel(source, "global.death_timer_1") >= 1 then return 1.25 end
  return 1.0
end

local function HasKillFeed(source)
  return GetTalentLevel(source, "global.kill_feed") >= 1
end

local function GetCarryWeightBonus(source)
  local bonus = 0
  -- qb-inventory weight uses 1000 units per 1.0kg.
  if GetTalentLevel(source, "global.extracarry1") >= 1 then bonus = bonus + (15 * 1000) end
  if GetTalentLevel(source, "global.extracarry2") >= 1 then bonus = bonus + (10 * 1000) end
  if GetTalentLevel(source, "global.extracarry3") >= 1 then bonus = bonus + (5 * 1000) end
  if GetTalentLevel(source, "global.extracarry4") >= 1 then bonus = bonus + (5 * 1000) end
  if GetTalentLevel(source, "global.extracarry5") >= 1 then bonus = bonus + (5 * 1000) end
  return bonus
end

local function GetPaycheckMultiplier(source)
  if GetTalentLevel(source, "global.paycheck_4") >= 1 then return 1.75 end
  if GetTalentLevel(source, "global.paycheck_3") >= 1 then return 1.45 end
  if GetTalentLevel(source, "global.paycheck_2") >= 1 then return 1.35 end
  if GetTalentLevel(source, "global.paycheck_1") >= 1 then return 1.20 end
  return 1.0
end

local function GetRepairSpeedBonusPct(source)
  return getTierValue(source, "global", {
    { id = "repairSpeed_1", value = 30 },
    { id = "repairSpeed_2", value = 40 },
    { id = "repairSpeed_3", value = 50 },
    { id = "repairSpeed_4", value = 60 },
    { id = "repairSpeed_5", value = 70 }
  }, 0)
end

local function HasUnlimitedStamina(source)
  -- Unlimited stamina perk removed.
  return false
end

local function GetCPRProfile(source)
  local chance = 0.15
  if GetTalentLevel(source, "medical.cpr_1") >= 1 then chance = 0.25 end
  if GetTalentLevel(source, "medical.cpr_2") >= 1 then chance = 0.50 end

  local reviveHealthPct = 35
  if GetTalentLevel(source, "medical.cpr_full") >= 1 then
    reviveHealthPct = 60
  end

  local stabilizeMinutes = 1
  if GetTalentLevel(source, "medical.stabalizeLength_1") >= 1 then stabilizeMinutes = 2 end
  if GetTalentLevel(source, "medical.stabalizeLength_2") >= 1 then stabilizeMinutes = 3 end

  return {
    chance = chance,
    reviveHealthPct = reviveHealthPct,
    stabilizeMinutes = stabilizeMinutes
  }
end

local function GetBandageMaxHealthPct(source)
  return getTierValue(source, "medical", {
    { id = "bandage_1", value = 80 },
    { id = "bandage_2", value = 85 },
    { id = "bandage_3", value = 90 },
    { id = "bandage_4", value = 95 },
    { id = "bandage_5", value = 100 }
  }, 75)
end

local function GetPerkProfile(source)
  return {
    gathering = {
      gatherExtraChancePct = GetGatherExtraChancePct(source, "gathering"),
      mineExtraChancePct = GetGatherExtraChancePct(source, "mining"),
      canGatherMoonshine = CanGatherMoonshine(source),
      hasHomeOwnership = HasHomeOwnership(source)
    },
    processing = {
      speedBonusPct = GetProcessingSpeedBonusPct(source),
      costMultiplier = GetProcessingCostMultiplier(source)
    },
    garbage = {
      speedBonusPct = GetGarbageSearchSpeedBonusPct(source),
      betterLoot = HasGarbageSearchQualityBonus(source)
    },
    burglary = {
      speedBonusPct = GetBurglarySpeedBonusPct(source),
      alarmReductionPct = GetBurglaryAlarmReductionPct(source)
    },
    illegal = {
      lockpickSpeedBonusPct = GetLockpickSpeedBonusPct(source),
      robberySpeedBonusPct = GetRobberySpeedBonusPct(source)
    },
    police = {
      impoundSpeedMultiplier = GetImpoundSpeedMultiplier(source),
      evidenceSpeedBonusPct = GetEvidenceSpeedBonusPct(source)
    },
    medical = {
      cpr = GetCPRProfile(source),
      bandageMaxHealthPct = GetBandageMaxHealthPct(source)
    },
    global = {
      deathTimerMultiplier = GetDeathTimerMultiplier(source),
      hasKillFeed = HasKillFeed(source),
      carryWeightBonus = GetCarryWeightBonus(source),
      paycheckMultiplier = GetPaycheckMultiplier(source),
      repairSpeedBonusPct = GetRepairSpeedBonusPct(source),
      unlimitedStamina = HasUnlimitedStamina(source)
    }
  }
end

exports('GetGatherExtraChancePct', GetGatherExtraChancePct)
exports('GetProcessingSpeedBonusPct', GetProcessingSpeedBonusPct)
exports('GetProcessingCostMultiplier', GetProcessingCostMultiplier)
exports('GetGarbageSearchSpeedBonusPct', GetGarbageSearchSpeedBonusPct)
exports('HasGarbageSearchQualityBonus', HasGarbageSearchQualityBonus)
exports('GetBurglarySpeedBonusPct', GetBurglarySpeedBonusPct)
exports('GetBurglaryAlarmReductionPct', GetBurglaryAlarmReductionPct)
exports('HasHomeOwnership', HasHomeOwnership)
exports('CanGatherMoonshine', CanGatherMoonshine)
exports('GetLockpickSpeedBonusPct', GetLockpickSpeedBonusPct)
exports('GetRobberySpeedBonusPct', GetRobberySpeedBonusPct)
exports('GetImpoundSpeedMultiplier', GetImpoundSpeedMultiplier)
exports('GetEvidenceSpeedBonusPct', GetEvidenceSpeedBonusPct)
exports('GetDeathTimerMultiplier', GetDeathTimerMultiplier)
exports('HasKillFeed', HasKillFeed)
exports('GetCarryWeightBonus', GetCarryWeightBonus)
exports('GetPaycheckMultiplier', GetPaycheckMultiplier)
exports('GetRepairSpeedBonusPct', GetRepairSpeedBonusPct)
exports('HasUnlimitedStamina', HasUnlimitedStamina)
exports('GetCPRProfile', GetCPRProfile)
exports('GetBandageMaxHealthPct', GetBandageMaxHealthPct)
exports('GetPerkProfile', GetPerkProfile)

-- INTERNAL: compute refundable points in a tree based on unlocks
local function computeRefundForTree(treeKey, unlocks)
  local tree = Config.Trees[treeKey]; if not tree then return 0 end
  local spent = 0
  local u = unlocks[treeKey] or {}
  for _, node in ipairs(tree.nodes) do
    local lvl = u[node.id] or 0
    if lvl > 0 then
      spent = spent + (lvl * (node.cost or 1))
    end
  end
  return spent
end

-- RESPEC (per tree or all)
local function doRespec(Player, scopeTreeKey)
  if not Config.Respec or not Config.Respec.Enabled then return false, 'Respec disabled' end

  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks, last = ensureRow(citizenid)

  -- cooldown
  if Config.Respec.CooldownHours and Config.Respec.CooldownHours > 0 then
    local lastTs = parseTimestamp(last)
    if lastTs then
      local secs = os.time() - lastTs
      local remaining = (Config.Respec.CooldownHours * 3600) - secs
      if remaining > 0 then
        local hrs = math.ceil(remaining / 3600)
        return false, ('Respec on cooldown (%dh remaining)'):format(hrs)
      end
    end
  end

  -- cost
  local costType = Config.Respec.CostMoneyType or 'bank'
  local costAmt  = Config.Respec.CostAmount or 0
  if costAmt > 0 then
    if not Player.Functions.RemoveMoney(costType, costAmt, 'talent-respec') then
      return false, ('Need $%s in %s to respec'):format(costAmt, costType)
    end
  end

  if scopeTreeKey == 'all' then
    if not Config.Respec.AllowAll then return false, 'Global respec disabled' end
    for treeKey,_ in pairs(Config.Trees) do
      unlocks[treeKey] = {}
    end
  else
    local tree = Config.Trees[scopeTreeKey]; if not tree then return false, 'Unknown tree' end
    unlocks[scopeTreeKey] = {}
  end

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)

  saveAll(citizenid, points, xp, unlocks)
  MySQL.update.await('UPDATE hd_talents SET last_respec = CURRENT_TIMESTAMP WHERE citizenid=?', { citizenid })

  return true, 'Respec complete'
end

-- Handle client request for data and open UI
RegisterNetEvent('hd_talenttree:requestData', function()
  local src = source
  local Player = QBCore.Functions.GetPlayer(src)
  if not Player then return end
  
  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)

  -- Global rank/next XP are shared across all trees
  local ranks = {}
  local nextXP = {}
  for tree,_ in pairs(Config.Trees) do
    ranks[tree] = globalRank
    nextXP[tree] = globalNextXP
  end
  
  -- Send data to client and open UI
  TriggerClientEvent('hd_talenttree:openUI', src, { 
    points = points, 
    xp = xp, 
    ranks = ranks,
    nextXP = nextXP,
    global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = available },
    unlocks = unlocks, 
    trees = Config.Trees, 
    respec = Config.Respec
  })
end)

-- NUI data open
QBCore.Functions.CreateCallback('hd_talenttree:getData', function(source, cb)
  local Player = QBCore.Functions.GetPlayer(source); if not Player then cb(nil) return end
  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)

  -- Global rank/next XP are shared across all trees
  local ranks = {}
  local nextXP = {}
  for tree,_ in pairs(Config.Trees) do
    ranks[tree] = globalRank
    nextXP[tree] = globalNextXP
  end

  cb({
    points = points,
    xp = xp,
    ranks = ranks,
    nextXP = nextXP,
    global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = available },
    unlocks = unlocks,
    trees = Config.Trees,
    respec = Config.Respec
  })
end)

-- Unlock request
RegisterNetEvent('hd_talenttree:unlock', function(treeKey, nodeId)
  local src = source
  local Player = QBCore.Functions.GetPlayer(src); if not Player then return end
  local citizenid = Player.PlayerData.citizenid

  local tree = Config.Trees[treeKey]; if not tree then return end
  local nodeDef
  for _, n in ipairs(tree.nodes) do if n.id == nodeId then nodeDef = n break end end
  if not nodeDef then return end

  local points, xp, unlocks = ensureRow(citizenid)
  unlocks[treeKey] = unlocks[treeKey] or {}
  local cur = unlocks[treeKey][nodeId] or 0
  if cur >= (nodeDef.max or 1) then TriggerClientEvent('hd_talenttree:toast', src, 'Already maxed'); return end
  local _, _, _, available = ComputeGlobalProgress(xp, unlocks)
  if available < (nodeDef.cost or 1) then TriggerClientEvent('hd_talenttree:toast', src, 'Not enough points'); return end
  if not validatePrereqs(unlocks, treeKey, nodeDef) then TriggerClientEvent('hd_talenttree:toast', src, 'Prerequisites not met'); return end

  unlocks[treeKey][nodeId] = cur + 1
  local globalXP, globalRank, globalNextXP, newAvailable = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(newAvailable)
  saveAll(citizenid, points, xp, unlocks)

  TriggerClientEvent('hd_talenttree:updated', src, { points = points, xp = xp, unlocks = unlocks, global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = newAvailable } })
  TriggerClientEvent('hd_talenttree:toast', src, ('Unlocked %s (%d/%d)'):format(nodeDef.label, unlocks[treeKey][nodeId], nodeDef.max or 1))

  -- Hook: notify other scripts immediately
  TriggerEvent('hd_talenttree:server:talentChanged', src, treeKey, nodeId, unlocks[treeKey][nodeId])
end)

-- Respec request from UI
RegisterNetEvent('hd_talenttree:respec', function(scope)
  local src = source
  local Player = QBCore.Functions.GetPlayer(src); if not Player then return end
  local ok, msg = doRespec(Player, scope)
  TriggerClientEvent('hd_talenttree:toast', src, msg or (ok and 'Respec complete' or 'Respec failed'))
  -- refresh UI data
  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)
  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)
  TriggerClientEvent('hd_talenttree:updated', src, { points = points, xp = xp, unlocks = unlocks, global = { xp = globalXP, rank = globalRank, nextXP = globalNextXP, points = available } })
end)

-- Admin helpers
QBCore.Commands.Add('talentxp', 'Add talent XP: /talentxp [id] [tree] [amount]', {
  {name='id', help='Server ID'}, {name='tree', help='Tree key'}, {name='amount', help='XP'}
}, true, function(src, args)
  local target = tonumber(args[1]); local t = tostring(args[2]); local amt = tonumber(args[3]) or 0
  AddTalentXP(target, t, amt)
end, 'admin')

QBCore.Commands.Add('talentrespec', 'Force respec: /talentrespec [id] [tree|all]', {
  {name='id', help='Server ID'}, {name='scope', help='Tree key or "all"'}
}, true, function(src, args)
  local target = tonumber(args[1]); local scope = tostring(args[2] or 'all')
  local Player = QBCore.Functions.GetPlayer(target); if not Player then return end
  local ok, msg = doRespec(Player, scope)
  TriggerClientEvent('QBCore:Notify', src, ('[%s] %s'):format(target, msg or (ok and 'Respec complete' or 'Respec failed')), ok and 'success' or 'error')
end, 'admin')

local function GetExpectedPointsForRank(rank)
  return GetTotalPerkPointsForRank(rank)
end

QBCore.Commands.Add('talentgivepoints', 'Give talent points (add, not set): /talentgivepoints [amount] or /talentgivepoints [id] [amount] or /talentgivepoints [id] autofix', {
  {name='id_or_amount', help='Server ID (or amount when targeting self)'},
  {name='amount_or_autofix', help='Amount to add, or "autofix"'}
}, true, function(src, args)
  local arg1 = args[1]
  local arg2 = args[2]
  local target = src
  local addAmount = nil
  local autoFix = false

  if arg2 == nil then
    if tostring(arg1 or ''):lower() == 'autofix' then
      autoFix = true
    else
      addAmount = math.floor(tonumber(arg1) or -1)
    end
  else
    target = tonumber(arg1)
    if tostring(arg2 or ''):lower() == 'autofix' then
      autoFix = true
    else
      addAmount = math.floor(tonumber(arg2) or -1)
    end
  end

  if not target then
    TriggerClientEvent('QBCore:Notify', src, 'Usage: /talentgivepoints [amount] or /talentgivepoints [id] [amount] or /talentgivepoints [id] autofix', 'error')
    return
  end

  local Player = QBCore.Functions.GetPlayer(target)
  if not Player then
    TriggerClientEvent('QBCore:Notify', src, 'Target player is not online.', 'error')
    return
  end

  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)
  local globalXP, globalRank, globalNextXP, currentAvailable = ComputeGlobalProgress(xp, unlocks)

  if autoFix then
    local expected = GetExpectedPointsForRank(globalRank)
    addAmount = math.max(expected - currentAvailable, 0)
  end

  if not addAmount or addAmount < 0 then
    TriggerClientEvent('QBCore:Notify', src, 'Usage: /talentgivepoints [amount] or /talentgivepoints [id] [amount] or /talentgivepoints [id] autofix', 'error')
    return
  end

  if addAmount == 0 then
    TriggerClientEvent('QBCore:Notify', src, ('[%s] already meets target points.'):format(target), 'primary')
    return
  end

  local currentOverride = GetPointsOverride(unlocks)
  SetPointsOverride(unlocks, currentOverride + addAmount)

  globalXP, globalRank, globalNextXP, currentAvailable = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(currentAvailable)
  saveAll(citizenid, points, xp, unlocks)

  local payload = {
    points = points,
    xp = xp,
    unlocks = unlocks,
    global = {
      xp = globalXP,
      rank = globalRank,
      nextXP = globalNextXP,
      points = currentAvailable
    }
  }
  TriggerClientEvent('hd_talenttree:updated', target, payload)

  TriggerClientEvent('QBCore:Notify', target, ('Talent points +%d (new total: %d)'):format(addAmount, currentAvailable), 'success')
  TriggerClientEvent('QBCore:Notify', src, ('Gave [%s] +%d talent points (new total: %d).'):format(target, addAmount, currentAvailable), 'success')
end, 'admin')

QBCore.Commands.Add('talentsetpoints', 'Temporarily set available talent points (auto-clears on XP gain): /talentsetpoints [id] [amount] or /talentsetpoints [amount]', {
  {name='id_or_amount', help='Server ID (or amount when targeting self)'},
  {name='amount', help='Exact available points'}
}, true, function(src, args)
  local arg1 = tonumber(args[1])
  local arg2 = tonumber(args[2])
  local target
  local desired

  if arg2 == nil then
    target = src
    desired = math.floor(arg1 or -1)
  else
    target = arg1
    desired = math.floor(arg2 or -1)
  end

  if not target or desired < 0 then
    TriggerClientEvent('QBCore:Notify', src, 'Usage: /talentsetpoints [id] [amount>=0] or /talentsetpoints [amount>=0]', 'error')
    return
  end

  local Player = QBCore.Functions.GetPlayer(target)
  if not Player then
    TriggerClientEvent('QBCore:Notify', src, 'Target player is not online.', 'error')
    return
  end

  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)
  local baseAvailable = ComputeBaseAvailablePoints(xp, unlocks)
  SetTemporaryPointsOverride(unlocks, desired - baseAvailable, xp)

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)
  saveAll(citizenid, points, xp, unlocks)

  local payload = {
    points = points,
    xp = xp,
    unlocks = unlocks,
    global = {
      xp = globalXP,
      rank = globalRank,
      nextXP = globalNextXP,
      points = available
    }
  }
  TriggerClientEvent('hd_talenttree:updated', target, payload)
  TriggerClientEvent('QBCore:Notify', target, ('Talent points temporarily set to %d by staff (resets on XP gain).'):format(available), 'success')
  TriggerClientEvent('QBCore:Notify', src, ('Temporarily set [%s] available talent points to %d (auto-reset on XP gain).'):format(target, available), 'success')
end, 'admin')

QBCore.Commands.Add('talentclearsetpoints', 'Clear temporary talent setpoints override: /talentclearsetpoints [id] (id optional for self)', {
  {name='id', help='Server ID (optional)'}
}, false, function(src, args)
  local target = tonumber(args[1]) or src
  if not target then
    TriggerClientEvent('QBCore:Notify', src, 'Usage: /talentclearsetpoints [id]', 'error')
    return
  end

  local Player = QBCore.Functions.GetPlayer(target)
  if not Player then
    TriggerClientEvent('QBCore:Notify', src, 'Target player is not online.', 'error')
    return
  end

  local citizenid = Player.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)

  ClearPointsOverride(unlocks)

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  points = BuildPointsTable(available)
  saveAll(citizenid, points, xp, unlocks)

  local payload = {
    points = points,
    xp = xp,
    unlocks = unlocks,
    global = {
      xp = globalXP,
      rank = globalRank,
      nextXP = globalNextXP,
      points = available
    }
  }
  TriggerClientEvent('hd_talenttree:updated', target, payload)
  TriggerClientEvent('QBCore:Notify', target, ('Talent setpoints override cleared. Available points: %d'):format(available), 'success')
  if src ~= target then
    TriggerClientEvent('QBCore:Notify', src, ('Cleared temp setpoints override for [%s]. Available points now: %d'):format(target, available), 'success')
  end
end, 'admin')

QBCore.Commands.Add('talentpointdebug', 'Show detailed talent point math: /talentpointdebug [id]', {
  {name='id', help='Server ID (optional)'}
}, false, function(src, args)
  local target = tonumber(args[1]) or src
  if not target then
    TriggerClientEvent('QBCore:Notify', src, 'Usage: /talentpointdebug [id]', 'error')
    return
  end

  local TargetPlayer = QBCore.Functions.GetPlayer(target)
  if not TargetPlayer then
    TriggerClientEvent('QBCore:Notify', src, 'Target player is not online.', 'error')
    return
  end

  local citizenid = TargetPlayer.PlayerData.citizenid
  local points, xp, unlocks = ensureRow(citizenid)

  local globalXP, globalRank, globalNextXP, available = ComputeGlobalProgress(xp, unlocks)
  local totalEarned = GetTotalPerkPointsForXP(globalXP) + (Config.StartingPoints or 0)
  local totalSpent = GetTotalSpentPoints(unlocks)
  local baseAvailable = ComputeBaseAvailablePoints(xp, unlocks)
  local activeOverride = GetPointsOverride(unlocks, xp)
  local meta = (type(unlocks.__meta) == 'table' and unlocks.__meta) or {}

  local treeLines = {}
  for treeKey, treeDef in pairs(Config.Trees) do
    local treeXP = tonumber(xp[treeKey]) or 0
    local treeSpent = 0
    local treeUnlocks = unlocks[treeKey] or {}
    for _, node in ipairs(treeDef.nodes or {}) do
      local lvl = tonumber(treeUnlocks[node.id]) or 0
      if lvl > 0 then
        treeSpent = treeSpent + (lvl * (tonumber(node.cost) or 1))
      end
    end
    treeLines[#treeLines + 1] = ('  %s | xp=%d spent=%d'):format(treeKey, treeXP, treeSpent)
  end

  local header = ('TalentPointDebug [%s] cid=%s'):format(target, citizenid)
  local line1 = ('globalXP=%d rank=%d nextXP=%d'):format(globalXP, globalRank, globalNextXP)
  local line2 = ('earned=%d spent=%d baseAvailable=%d override=%d finalAvailable=%d'):format(
    totalEarned, totalSpent, baseAvailable, activeOverride, available
  )
  local line3 = ('meta.override=%s meta.mode=%s meta.anchorXP=%s'):format(
    tostring(meta.points_override),
    tostring(meta.points_override_mode),
    tostring(meta.points_override_anchor_xp)
  )
  local line4 = ('db.points=%s'):format(json.encode(points or {}))

  print('^3[HH_talenttree]^7 ' .. header)
  print('^3[HH_talenttree]^7 ' .. line1)
  print('^3[HH_talenttree]^7 ' .. line2)
  print('^3[HH_talenttree]^7 ' .. line3)
  print('^3[HH_talenttree]^7 ' .. line4)
  for _, l in ipairs(treeLines) do
    print('^3[HH_talenttree]^7 ' .. l)
  end

  TriggerClientEvent('chat:addMessage', src, {
    color = {255, 210, 80},
    multiline = true,
    args = {'HH_talenttree', ('%s | %s | %s'):format(header, line1, line2)}
  })
  TriggerClientEvent('QBCore:Notify', src, ('Talent point debug printed to server console for ID %s'):format(target), 'primary')
end, 'admin')

-- Bootstrap: make sure rows exist
AddEventHandler('onResourceStart', function(res)
  if GetCurrentResourceName() ~= res then return end
  for _, Player in pairs(QBCore.Functions.GetQBPlayers()) do
    ensureRow(Player.PlayerData.citizenid)
  end
end)

RegisterNetEvent('QBCore:Server:PlayerLoaded', function(Player)
  ensureRow(Player.PlayerData.citizenid)
end)
