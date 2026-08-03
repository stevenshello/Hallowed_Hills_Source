Utils = {}

function Utils.GetCoreObject()
    local core = nil
    for _,res in ipairs(Config.CoreResources or {}) do
        if GetResourceState(res) == 'started' then
            core = exports[res]:GetCoreObject()
            if core then return core end
        end
    end
    print('^1[hd_drug_lacing]^7 No core found (hd-core/qb-core).')
    return nil
end

function Utils.Notify(src, msg, typ, time)
    typ = typ or 'primary'
    time = time or 5000
    TriggerClientEvent('QBCore:Notify', src, msg, typ, time)
end

function Utils.LevelFromXP(xp)
    xp = xp or 0
    local per = Config.XPToLevel or 100
    return math.floor(xp / per) + 1
end

function Utils.ComputeYield(level)
    local levelRanges = {
        {minLevel = 1, maxLevel = 9, minYield = 10, maxYield = 11},
        {minLevel = 10, maxLevel = 19, minYield = 11, maxYield = 12},
        {minLevel = 20, maxLevel = 29, minYield = 12, maxYield = 12},
        {minLevel = 30, maxLevel = 39, minYield = 12, maxYield = 13},
        {minLevel = 40, maxLevel = 49, minYield = 13, maxYield = 13},
        {minLevel = 50, maxLevel = 59, minYield = 13, maxYield = 13},
        {minLevel = 60, maxLevel = 69, minYield = 13, maxYield = 13},
    }
    for _, range in ipairs(levelRanges) do
        if level >= range.minLevel and level <= range.maxLevel then
            return math.random(range.minYield, range.maxYield)
        end
    end
    -- For levels 70+, cap at 13-13 (keeps full-brick split around 20-26 total)
    return math.random(13, 13)
end

function Utils.RollCigarGrade(level)
    local roll = math.random(1,100)
    local bonusMax = Config.GradeLevelBonusMax or 30
    local bonus = math.min(math.floor((level or 1) * 0.8), bonusMax)
    local total = math.min(roll + bonus, 100)

    local poorMax = Config.GradeThresholds.PoorMax or 40
    local goodMax = Config.GradeThresholds.GoodMax or 80

    local label, val
    if total <= poorMax then
        label, val = 'Poor', math.random(20, 45)
    elseif total <= goodMax then
        label, val = 'Good', math.random(55, 80)
    else
        label, val = 'Premium', math.random(85, 100)
    end
    return label, val
end
