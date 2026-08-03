Config = {}

-- Global settings
Config.StartingPoints = 0
-- Points per XP gain configuration - how much XP is needed for 1 perk point per tree
Config.PointsPerXPGain = {
    civilian = 83,    -- ANZUS Level 1 requirement (83 XP = 1 perk point)
    police = 83,
    global = 83,
    medical = 83,
    illegal = 83
}

-- 99-Level System Configuration based on ANZUS levels.hpp
Config.Levels = {
    -- Rank 0: Starting level (free)
    [0] = { expRequired = 0, perkPoints = 0, displayName = "Rank 0" },
    
    -- Ranks 1-9: Regular progression (1 perk point each)
    [1] = { expRequired = 83, perkPoints = 1, displayName = "Rank 1" },
    [2] = { expRequired = 174, perkPoints = 1, displayName = "Rank 2" },
    [3] = { expRequired = 276, perkPoints = 1, displayName = "Rank 3" },
    [4] = { expRequired = 388, perkPoints = 1, displayName = "Rank 4" },
    [5] = { expRequired = 512, perkPoints = 1, displayName = "Rank 5" },
    [6] = { expRequired = 650, perkPoints = 1, displayName = "Rank 6" },
    [7] = { expRequired = 801, perkPoints = 1, displayName = "Rank 7" },
    [8] = { expRequired = 969, perkPoints = 1, displayName = "Rank 8" },
    [9] = { expRequired = 1154, perkPoints = 1, displayName = "Rank 9" },
    
    -- Rank 10: Bonus level (10 perk points)
    [10] = { expRequired = 1358, perkPoints = 10, displayName = "Rank 10" },
    
    -- Ranks 11-19: Regular progression (2 perk points each)
    [11] = { expRequired = 1584, perkPoints = 2, displayName = "Rank 11" },
    [12] = { expRequired = 1833, perkPoints = 2, displayName = "Rank 12" },
    [13] = { expRequired = 2107, perkPoints = 2, displayName = "Rank 13" },
    [14] = { expRequired = 2411, perkPoints = 2, displayName = "Rank 14" },
    [15] = { expRequired = 2746, perkPoints = 2, displayName = "Rank 15" },
    [16] = { expRequired = 3115, perkPoints = 2, displayName = "Rank 16" },
    [17] = { expRequired = 3523, perkPoints = 2, displayName = "Rank 17" },
    [18] = { expRequired = 3973, perkPoints = 2, displayName = "Rank 18" },
    [19] = { expRequired = 4470, perkPoints = 2, displayName = "Rank 19" },
    
    -- Rank 20: Bonus level (15 perk points)
    [20] = { expRequired = 4470, perkPoints = 15, displayName = "Rank 20" },
    
    -- Ranks 21-29: Regular progression (3 perk points each)
    [21] = { expRequired = 5018, perkPoints = 3, displayName = "Rank 21" },
    [22] = { expRequired = 5624, perkPoints = 3, displayName = "Rank 22" },
    [23] = { expRequired = 6291, perkPoints = 3, displayName = "Rank 23" },
    [24] = { expRequired = 7028, perkPoints = 3, displayName = "Rank 24" },
    [25] = { expRequired = 7842, perkPoints = 3, displayName = "Rank 25" },
    [26] = { expRequired = 8740, perkPoints = 3, displayName = "Rank 26" },
    [27] = { expRequired = 9730, perkPoints = 3, displayName = "Rank 27" },
    [28] = { expRequired = 10824, perkPoints = 3, displayName = "Rank 28" },
    [29] = { expRequired = 12031, perkPoints = 3, displayName = "Rank 29" },
    
    -- Rank 30: Bonus level (20 perk points)
    [30] = { expRequired = 13363, perkPoints = 20, displayName = "Rank 30" },
    
    -- Ranks 31-39: Regular progression (4 perk points each)
    [31] = { expRequired = 14833, perkPoints = 4, displayName = "Rank 31" },
    [32] = { expRequired = 16456, perkPoints = 4, displayName = "Rank 32" },
    [33] = { expRequired = 18247, perkPoints = 4, displayName = "Rank 33" },
    [34] = { expRequired = 20224, perkPoints = 4, displayName = "Rank 34" },
    [35] = { expRequired = 22406, perkPoints = 4, displayName = "Rank 35" },
    [36] = { expRequired = 24815, perkPoints = 4, displayName = "Rank 36" },
    [37] = { expRequired = 27473, perkPoints = 4, displayName = "Rank 37" },
    [38] = { expRequired = 30408, perkPoints = 4, displayName = "Rank 38" },
    [39] = { expRequired = 33648, perkPoints = 4, displayName = "Rank 39" },
    
    -- Rank 40: Bonus level (25 perk points)
    [40] = { expRequired = 37224, perkPoints = 25, displayName = "Rank 40" },
    
    -- Ranks 41-49: Regular progression (5 perk points each)
    [41] = { expRequired = 41171, perkPoints = 5, displayName = "Rank 41" },
    [42] = { expRequired = 45529, perkPoints = 5, displayName = "Rank 42" },
    [43] = { expRequired = 50339, perkPoints = 5, displayName = "Rank 43" },
    [44] = { expRequired = 55649, perkPoints = 5, displayName = "Rank 44" },
    [45] = { expRequired = 61512, perkPoints = 5, displayName = "Rank 45" },
    [46] = { expRequired = 67983, perkPoints = 5, displayName = "Rank 46" },
    [47] = { expRequired = 75127, perkPoints = 5, displayName = "Rank 47" },
    [48] = { expRequired = 83014, perkPoints = 5, displayName = "Rank 48" },
    [49] = { expRequired = 91721, perkPoints = 5, displayName = "Rank 49" },
    
    -- Rank 50: Bonus level (30 perk points)
    [50] = { expRequired = 101333, perkPoints = 30, displayName = "Rank 50" },
    
    -- Ranks 51-59: Regular progression (6 perk points each)
    [51] = { expRequired = 111945, perkPoints = 6, displayName = "Rank 51" },
    [52] = { expRequired = 123660, perkPoints = 6, displayName = "Rank 52" },
    [53] = { expRequired = 136594, perkPoints = 6, displayName = "Rank 53" },
    [54] = { expRequired = 150872, perkPoints = 6, displayName = "Rank 54" },
    [55] = { expRequired = 166636, perkPoints = 6, displayName = "Rank 55" },
    [56] = { expRequired = 184040, perkPoints = 6, displayName = "Rank 56" },
    [57] = { expRequired = 203254, perkPoints = 6, displayName = "Rank 57" },
    [58] = { expRequired = 224466, perkPoints = 6, displayName = "Rank 58" },
    [59] = { expRequired = 247886, perkPoints = 6, displayName = "Rank 59" },
    
    -- Rank 60: Bonus level (35 perk points)
    [60] = { expRequired = 273742, perkPoints = 35, displayName = "Rank 60" },
    
    -- Ranks 61-69: Regular progression (7 perk points each)
    [61] = { expRequired = 302288, perkPoints = 7, displayName = "Rank 61" },
    [62] = { expRequired = 333804, perkPoints = 7, displayName = "Rank 62" },
    [63] = { expRequired = 368599, perkPoints = 7, displayName = "Rank 63" },
    [64] = { expRequired = 407015, perkPoints = 7, displayName = "Rank 64" },
    [65] = { expRequired = 449428, perkPoints = 7, displayName = "Rank 65" },
    [66] = { expRequired = 496254, perkPoints = 7, displayName = "Rank 66" },
    [67] = { expRequired = 547953, perkPoints = 7, displayName = "Rank 67" },
    [68] = { expRequired = 605032, perkPoints = 7, displayName = "Rank 68" },
    [69] = { expRequired = 668051, perkPoints = 7, displayName = "Rank 69" },
    
    -- Rank 70: Bonus level (40 perk points)
    [70] = { expRequired = 737627, perkPoints = 40, displayName = "Rank 70" },
    
    -- Ranks 71-79: Regular progression (8 perk points each)
    [71] = { expRequired = 814445, perkPoints = 8, displayName = "Rank 71" },
    [72] = { expRequired = 899257, perkPoints = 8, displayName = "Rank 72" },
    [73] = { expRequired = 992895, perkPoints = 8, displayName = "Rank 73" },
    [74] = { expRequired = 1096278, perkPoints = 8, displayName = "Rank 74" },
    [75] = { expRequired = 1210421, perkPoints = 8, displayName = "Rank 75" },
    [76] = { expRequired = 1336443, perkPoints = 8, displayName = "Rank 76" },
    [77] = { expRequired = 1475581, perkPoints = 8, displayName = "Rank 77" },
    [78] = { expRequired = 1629200, perkPoints = 8, displayName = "Rank 78" },
    [79] = { expRequired = 1798808, perkPoints = 8, displayName = "Rank 79" },
    
    -- Rank 80: Bonus level (45 perk points)
    [80] = { expRequired = 1986068, perkPoints = 45, displayName = "Rank 80" },
    
    -- Ranks 81-89: Regular progression (9 perk points each)
    [81] = { expRequired = 2192818, perkPoints = 9, displayName = "Rank 81" },
    [82] = { expRequired = 2421087, perkPoints = 9, displayName = "Rank 82" },
    [83] = { expRequired = 2673114, perkPoints = 9, displayName = "Rank 83" },
    [84] = { expRequired = 2951373, perkPoints = 9, displayName = "Rank 84" },
    [85] = { expRequired = 3258594, perkPoints = 9, displayName = "Rank 85" },
    [86] = { expRequired = 3597792, perkPoints = 9, displayName = "Rank 86" },
    [87] = { expRequired = 3972294, perkPoints = 9, displayName = "Rank 87" },
    [88] = { expRequired = 4385776, perkPoints = 9, displayName = "Rank 88" },
    [89] = { expRequired = 4842295, perkPoints = 9, displayName = "Rank 89" },
    
    -- Rank 90: Bonus level (50 perk points)
    [90] = { expRequired = 5346332, perkPoints = 50, displayName = "Rank 90" },
    
    -- Ranks 91-99: Regular progression (10 perk points each)
    [91] = { expRequired = 5902831, perkPoints = 10, displayName = "Rank 91" },
    [92] = { expRequired = 6517253, perkPoints = 10, displayName = "Rank 92" },
    [93] = { expRequired = 7195629, perkPoints = 10, displayName = "Rank 93" },
    [94] = { expRequired = 7944614, perkPoints = 10, displayName = "Rank 94" },
    [95] = { expRequired = 8771558, perkPoints = 10, displayName = "Rank 95" },
    [96] = { expRequired = 9684577, perkPoints = 10, displayName = "Rank 96" },
    [97] = { expRequired = 10692629, perkPoints = 10, displayName = "Rank 97" },
    [98] = { expRequired = 11805606, perkPoints = 10, displayName = "Rank 98" },
    [99] = { expRequired = 13034431, perkPoints = 100, displayName = "Rank 99" } -- Final level bonus
}

-- Level calculation functions
function Config.GetLevelFromXP(xp)
    for level = 99, 1, -1 do
        if xp >= Config.Levels[level].expRequired then
            return level
        end
    end
    return 0
end

function Config.GetPerkPointsForLevel(level)
    local levelConfig = Config.Levels[level] or Config.Levels[0]
    return levelConfig.perkPoints
end

function Config.GetTotalPerkPointsFromXP(xp)
    local level = Config.GetLevelFromXP(xp)
    local totalPoints = 0
    for i = 1, level do
        totalPoints = totalPoints + Config.GetPerkPointsForLevel(i)
    end
    return totalPoints
end

function Config.GetNextLevelInfo(currentXP, currentLevel)
    local nextLevel = currentLevel + 1
    local nextLevelConfig = Config.Levels[nextLevel]
    
    if nextLevelConfig then
        return {
            level = nextLevel,
            expRequired = nextLevelConfig.expRequired,
            perkPoints = nextLevelConfig.perkPoints,
            displayName = nextLevelConfig.displayName,
            xpNeeded = nextLevelConfig.expRequired - currentXP,
            progress = currentXP / nextLevelConfig.expRequired
        }
    else
        return {
            level = currentLevel,
            expRequired = currentXP,
            perkPoints = 0,
            displayName = Config.Levels[currentLevel].displayName,
            xpNeeded = 0,
            progress = 1.0
        }
    end
end

-- ANZUS XP System Integration
-- Gathering: 2 XP per gather (instead of 1)
-- Processing: Quantity-based XP rewards

-- Processing XP configuration based on ANZUS system
Config.ProcessingExp = {
    ['weed'] = { tree = 'civilian', xpPerItem = 15 },
    ['cocaine'] = { tree = 'illegal', xpPerItem = 30 },
    ['heroin'] = { tree = 'illegal', xpPerItem = 25 },
    ['moonshine'] = { tree = 'illegal', xpPerItem = 40 },
    ['uranium'] = { tree = 'illegal', xpPerItem = 40 },
    ['marijuana'] = { tree = 'civilian', xpPerItem = 15 },
    ['steel'] = { tree = 'civilian', xpPerItem = 20 },
    ['earth'] = { tree = 'civilian', xpPerItem = 17 },
    ['rubber'] = { tree = 'civilian', xpPerItem = 15 },
    ['timber'] = { tree = 'civilian', xpPerItem = 15 },
    ['iron'] = { tree = 'civilian', xpPerItem = 18 },
    ['oil'] = { tree = 'civilian', xpPerItem = 20 },
    ['diamond'] = { tree = 'civilian', xpPerItem = 35 },
    ['ruby'] = { tree = 'civilian', xpPerItem = 25 }
}

-- Function to get processing XP type
function Config.GetProcessingExpType(itemType)
    return Config.ProcessingExp[itemType] or { tree = 'civilian', xpPerItem = 15 }
end

-- Function to calculate gathering XP (2 XP per gather)
function Config.GetGatheringXP()
    return 2  -- 2 XP per successful gather
end

-- Function to calculate processing XP based on quantity
function Config.GetProcessingXP(itemType, quantity)
    local expType = Config.GetProcessingExpType(itemType)
    return quantity * expType.xpPerItem
end

-- Optional respec settings
Config.Respec = {
  Enabled = true,
  CooldownHours = 24,        -- cooldown between respecs
  CostMoneyType = 'bank',    -- 'cash' or 'bank'
  CostAmount = 5000,         -- charged on respec (once per respec action)
  AllowAll = true            -- allow "Respec All Trees"
}

-- Trees - Based on ANZUS Talent Tree System (89+ Talents)
Config.Trees = {
  civilian = {
    label = "Civilian Perks",
    nodes = {
      -- Gathering Talents
      { id = "gather_1", label = "Gather Amount 1", desc = "10% Chance To Gather An Extra Item (Cost: 5 points)", cost = 5, max = 1, prereq = {} },
      { id = "gather_2", label = "Gather Amount 2", desc = "20% Chance To Gather An Extra Item (Cost: 6 points)", cost = 6, max = 1, prereq = {{id="gather_1",lvl=1}} },
      { id = "gather_3", label = "Gather Amount 3", desc = "30% Chance To Gather An Extra Item (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="gather_2",lvl=1}} },
      { id = "gather_4", label = "Gather Amount 4", desc = "40% Chance To Gather An Extra Item (Cost: 9 points)", cost = 9, max = 1, prereq = {{id="gather_3",lvl=1}} },
      
      -- Mining Talents
      { id = "mine_1", label = "Mine Amount 1", desc = "10% Chance To Mine An Extra Item (Cost: 5 points)", cost = 5, max = 1, prereq = {} },
      { id = "mine_2", label = "Mine Amount 2", desc = "20% Chance To Mine An Extra Item (Cost: 6 points)", cost = 6, max = 1, prereq = {{id="mine_1",lvl=1}} },
      { id = "mine_3", label = "Mine Amount 3", desc = "30% Chance To Mine An Extra Item (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="mine_2",lvl=1}} },
      { id = "mine_4", label = "Mine Amount 4", desc = "40% Chance To Mine An Extra Item (Cost: 9 points)", cost = 9, max = 1, prereq = {{id="mine_3",lvl=1}} },
      
      -- Processing Talents
      { id = "processing_1", label = "Processing Speed", desc = "+10% faster processing (Cost: 15 points)", cost = 15, max = 1, prereq = {} },
      { id = "processing_2", label = "Processing Speed 2", desc = "+15% faster processing (Cost: 20 points)", cost = 20, max = 1, prereq = {{id="processing_1",lvl=1}} },
      { id = "processing_3", label = "Processing Speed 3", desc = "+25% faster processing (Cost: 25 points)", cost = 25, max = 1, prereq = {{id="processing_2",lvl=1}} },
      { id = "processing_4", label = "Processing Speed 4", desc = "+40% faster processing (Cost: 35 points)", cost = 35, max = 1, prereq = {{id="processing_3",lvl=1}} },
      { id = "processing_5", label = "Processing Speed 5", desc = "+55% faster processing (Cost: 40 points)", cost = 40, max = 1, prereq = {{id="processing_4",lvl=1}} },
      { id = "processing_6", label = "Processing Speed 6", desc = "+75% faster processing (Cost: 45 points)", cost = 45, max = 1, prereq = {{id="processing_5",lvl=1}} },
      { id = "processing_7", label = "Lower Processing Price", desc = "Get a 50% discount on processing costs (Cost: 25 points)", cost = 25, max = 1, prereq = {{id="processing_6",lvl=1}} },
      
      -- Garbage Searching Talents (speed tiers removed; quality perk retained)
      { id = "garbage_search_1", label = "Garbage Searching", desc = "Unlock improved garbage loot opportunities (Cost: 6 points)", cost = 6, max = 1, prereq = {} },
      { id = "garbage_searchChance_1", label = "Searching Chance", desc = "Find better stuff in garbage! (Cost: 12 points)", cost = 12, max = 1, prereq = {{id="garbage_search_1",lvl=1}} },
      
      -- Burglary Talents
      { id = "burglary_1", label = "Burglary Perks", desc = "Rob up-to 15% faster! (Cost: 10 points)", cost = 10, max = 1, prereq = {} },
      { id = "burglary_2", label = "Burglary 2", desc = "Rob up-to 20% faster! (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="burglary_1",lvl=1}} },
      { id = "burglary_3", label = "Burglary 3", desc = "Rob up-to 25% faster! (Cost: 20 points)", cost = 20, max = 1, prereq = {{id="burglary_2",lvl=1}} },
      { id = "burglary_4", label = "Burglary 4", desc = "Rob up-to 35% faster! (Cost: 25 points)", cost = 25, max = 1, prereq = {{id="burglary_3",lvl=1}} },
      { id = "burglary_stealth_1", label = "Burglary Stealth", desc = "Alarm chance -20% (Cost: 11 points)", cost = 11, max = 1, prereq = {{id="burglary_1",lvl=1}} },
      
      -- General Talents
      { id = "air_1", label = "Aviation Training", desc = "Gain access to air shops to buy aircraft (Cost: 2 points)", cost = 2, max = 1, prereq = {} },
      { id = "home_1", label = "Home Ownership", desc = "Gain the ability to own your own house (Cost: 2 points)", cost = 2, max = 1, prereq = {} }
    }
  },

  police = {
    label = "Police Perks",
    nodes = {
      { id = "impoundSpeed_1", label = "Impounding", desc = "100% faster impounding (Cost: 3 points)", cost = 3, max = 1, prereq = {} },
      { id = "impoundSpeed_2", label = "Impounding 2", desc = "200% faster impounding (Cost: 5 points)", cost = 5, max = 1, prereq = {{id="impoundSpeed_1",lvl=1}} }
    }
  },

  global = {
    label = "Global Perks",
    nodes = {
      -- Death Timer Talents
      { id = "death_timer_1", label = "Death Timer Increased 25%", desc = "You bleed out 25% slower (Cost: 9 points)", cost = 9, max = 1, prereq = {} },
      { id = "death_timer_2", label = "Death Timer Increased 50%", desc = "You bleed out 50% slower (Cost: 14 points)", cost = 14, max = 1, prereq = {{id="death_timer_1",lvl=1}} },
      { id = "death_timer_3", label = "Death Timer Increased 75%", desc = "You bleed out 75% slower (Cost: 18 points)", cost = 18, max = 1, prereq = {{id="death_timer_2",lvl=1}} },
      { id = "death_timer_4", label = "Death Timer Doubled", desc = "You take twice as long to bleed out (Cost: 24 points)", cost = 24, max = 1, prereq = {{id="death_timer_3",lvl=1}} },
      
      -- Utility Talents
      { id = "kill_feed", label = "Kill Feed", desc = "You will get a kill feed when you kill someone (Cost: 15 points)", cost = 15, max = 1, prereq = {} },
      { id = "evidence_1", label = "Evidence 25% Faster", desc = "Pickup/destroy evidence 25% faster (Cost: 5 points)", cost = 5, max = 1, prereq = {} },
      { id = "evidence_2", label = "Evidence 50% Faster", desc = "Pickup/destroy evidence 50% faster (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="evidence_1",lvl=1}} },
      
      -- Carry Weight Talents
      { id = "extracarry1", label = "Carry Weight 1", desc = "+15 more carry weight (Cost: 10 points)", cost = 10, max = 1, prereq = {} },
      { id = "extracarry2", label = "Carry Weight 2", desc = "+10 more carry weight (Cost: 10 points)", cost = 10, max = 1, prereq = {{id="extracarry1",lvl=1}} },
      { id = "extracarry3", label = "Carry Weight 3", desc = "+5 more carry weight (Cost: 10 points)", cost = 10, max = 1, prereq = {{id="extracarry2",lvl=1}} },
      { id = "extracarry4", label = "Carry Weight 4", desc = "+5 more carry weight (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="extracarry3",lvl=1}} },
      { id = "extracarry5", label = "Carry Weight 5", desc = "+5 more carry weight (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="extracarry4",lvl=1}} },
      
      -- Paycheck Talents
      { id = "paycheck_1", label = "Paycheck", desc = "+20% more money per paycheck (Cost: 2 points)", cost = 2, max = 1, prereq = {} },
      { id = "paycheck_2", label = "Paycheck 2", desc = "+35% more money per paycheck (Cost: 3 points)", cost = 3, max = 1, prereq = {{id="paycheck_1",lvl=1}} },
      { id = "paycheck_3", label = "Paycheck 3", desc = "+45% more money per paycheck (Cost: 6 points)", cost = 6, max = 1, prereq = {{id="paycheck_2",lvl=1}} },
      { id = "paycheck_4", label = "Paycheck 4", desc = "+75% more money per paycheck (Cost: 12 points)", cost = 12, max = 1, prereq = {{id="paycheck_3",lvl=1}} },
      
      -- Repair Speed Talents
      { id = "repairSpeed_1", label = "Repairing Speed", desc = "30% faster repairing (Cost: 3 points)", cost = 3, max = 1, prereq = {} },
      { id = "repairSpeed_2", label = "Repairing Speed 2", desc = "40% faster repairing (Cost: 4 points)", cost = 4, max = 1, prereq = {{id="repairSpeed_1",lvl=1}} },
      { id = "repairSpeed_3", label = "Repairing Speed 3", desc = "50% faster repairing (Cost: 10 points)", cost = 10, max = 1, prereq = {{id="repairSpeed_2",lvl=1}} },
      { id = "repairSpeed_4", label = "Repairing Speed 4", desc = "60% faster repairing (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="repairSpeed_3",lvl=1}} },
      { id = "repairSpeed_5", label = "Repairing Speed 5", desc = "70% faster repairing (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="repairSpeed_4",lvl=1}} },
      
      -- Unlimited stamina talent removed by design.
    }
  },

  medical = {
    label = "Medical Perks",
    nodes = {
      -- CPR Talents
      { id = "cpr_1", label = "25% Cpr Chance", desc = "Increase your CPR chance from 15% to 25% (Cost: 7 points)", cost = 7, max = 1, prereq = {} },
      { id = "cpr_2", label = "50% Cpr Chance", desc = "Increase your CPR chance from 25% to 50% (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="cpr_1",lvl=1}} },
      { id = "cpr_full", label = "Higher CPR HP", desc = "When you CPR someone they will be more healthy (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="cpr_2",lvl=1}} },
      
      -- Stabilize Talents
      { id = "stabalizeLength_1", label = "Stabalize Length 1", desc = "Increase your stabalize length from 1 minute to 2 minutes (Cost: 3 points)", cost = 3, max = 1, prereq = {} },
      { id = "stabalizeLength_2", label = "Stabalize Length 2", desc = "Increase your stabalize length from 2 minute to 3 minutes (Cost: 5 points)", cost = 5, max = 1, prereq = {{id="stabalizeLength_1",lvl=1}} },
      
      -- First Aid Talents
      { id = "bandage_1", label = "First Aid 1", desc = "Heal yourself to 80% when applying bandages (Cost: 5 points)", cost = 5, max = 1, prereq = {} },
      { id = "bandage_2", label = "First Aid 2", desc = "Heal yourself to 85% when applying bandages (Cost: 5 points)", cost = 5, max = 1, prereq = {{id="bandage_1",lvl=1}} },
      { id = "bandage_3", label = "First Aid 3", desc = "Heal yourself to 90% when applying bandages (Cost: 10 points)", cost = 10, max = 1, prereq = {{id="bandage_2",lvl=1}} },
      { id = "bandage_4", label = "First Aid 4", desc = "Heal yourself to 95% when applying bandages (Cost: 15 points)", cost = 15, max = 1, prereq = {{id="bandage_3",lvl=1}} },
      { id = "bandage_5", label = "First Aid 5", desc = "Heal yourself to 100% when applying bandages (Cost: 20 points)", cost = 20, max = 1, prereq = {{id="bandage_4",lvl=1}} }
    }
  },

  illegal = {
    label = "Illegal Perks",
    nodes = {
      -- Moonshine
      { id = "moonshine_1", label = "Moonshine Mash Gathering", desc = "Learn to gather mash to distil into moonshine and sell for major profit (Cost: 25 points)", cost = 25, max = 1, prereq = {} },
      
      -- Locksmith Talents
      { id = "locksmith_1", label = "Locksmith", desc = "+10% faster lockpicking (Cost: 3 points)", cost = 3, max = 1, prereq = {} },
      { id = "locksmith_2", label = "Locksmith 2", desc = "+15% faster lockpicking (Cost: 5 points)", cost = 5, max = 1, prereq = {{id="locksmith_1",lvl=1}} },
      { id = "locksmith_3", label = "Locksmith 3", desc = "+25% faster lockpicking (Cost: 7 points)", cost = 7, max = 1, prereq = {{id="locksmith_2",lvl=1}} },
      { id = "locksmith_4", label = "Locksmith 4", desc = "+45% faster lockpicking (Cost: 9 points)", cost = 9, max = 1, prereq = {{id="locksmith_3",lvl=1}} },
      { id = "locksmith_5", label = "Locksmith 5", desc = "+75% faster lockpicking (Cost: 12 points)", cost = 12, max = 1, prereq = {{id="locksmith_4",lvl=1}} },
      
      -- Black Market Talents
      { id = "rebel_1", label = "Black Market Access", desc = "Get access to a weapon shop and illegal items (Cost: 15 points)", cost = 15, max = 1, prereq = {} },
      { id = "north", label = "Black Market Spawn", desc = "Gain the ability to spawn at Rebel (Cost: 10 points)", cost = 10, max = 1, prereq = {{id="rebel_1",lvl=1}} },
      
      -- Robbery Talents
      { id = "gasrobbery_1", label = "Armed Robbery", desc = "+50% faster robbing (Cost: 15 points)", cost = 15, max = 1, prereq = {} }
    }
  }
}
