local QBCore = nil
local callbacksRegistered = false
local pendingTimedActions = {}
local beginTimedActionForPlayer
local takePendingTimedAction
local takeAnyPendingTimedAction
local clearAllPendingTimedActions
local refundPendingInputs
local AddItem

local function DebugLog(message, ...)
    if not (Config and Config.Debug) then
        return
    end
    print(('[HH_drug_lacing][server][%d] %s'):format(GetGameTimer(), message:format(...)))
end

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    QBCore = Utils.GetCoreObject()
    if not QBCore then
        print('^1[hd_drug_lacing]^7 Core missing; script will not function.')
        return
    end
    DebugLog('Resource start: qb-core resolved, initializing db checks')
    MySQL.ready(function()
        -- First, check if table exists and has the correct structure
        local table_exists = MySQL.scalar.await([[
            SELECT COUNT(*) FROM information_schema.tables 
            WHERE table_schema = DATABASE() AND table_name = 'hd_skills'
        ]])
        
        if table_exists and table_exists > 0 then
            -- Table exists, check if it has the id column with AUTO_INCREMENT
            local id_column = MySQL.scalar.await([[
                SELECT COUNT(*) FROM information_schema.columns 
                WHERE table_schema = DATABASE() AND table_name = 'hd_skills' 
                AND column_name = 'id' AND extra LIKE '%auto_increment%'
            ]])
            
            if id_column and id_column == 0 then
                -- Table exists but id column doesn't have AUTO_INCREMENT, fix it
                MySQL.query.await([[
                    ALTER TABLE hd_skills 
                    MODIFY COLUMN id INT AUTO_INCREMENT PRIMARY KEY
                ]])
            end
        else
            -- Table doesn't exist, create it
            MySQL.query.await([[
                CREATE TABLE hd_skills (
                    id INT AUTO_INCREMENT PRIMARY KEY,
                    citizenid VARCHAR(50) NOT NULL,
                    skill VARCHAR(50) NOT NULL,
                    xp INT NOT NULL DEFAULT 0,
                    UNIQUE KEY citizen_skill (citizenid, skill)
                )
            ]])
        end
    end)
end)

local function Player(src) return QBCore.Functions.GetPlayer(src) end
local HH_RESOURCE = 'hallowed_hills'
local TALENT_RESOURCE = 'HH_talenttree'
local DRUG_SKILL = 'drug_manufacturing'
local TALENT_PLAYER_TREE = 'global'
local TALENT_GATHER_TREE = 'civilian'
local TALENT_PROCESS_TREE = 'civilian'

local function GetHallowedSkillLevel(src)
    if GetResourceState(HH_RESOURCE) ~= 'started' then return nil end
    local ok, level = pcall(function()
        return exports[HH_RESOURCE]:getPlayerSkillLevel(src, DRUG_SKILL)
    end)
    if ok and tonumber(level) then
        return tonumber(level)
    end
    return nil
end

local function GetHallowedSkillData(src)
    if GetResourceState(HH_RESOURCE) ~= 'started' then return nil end
    local ok, data = pcall(function()
        return exports[HH_RESOURCE]:getPlayerSkillData(src, DRUG_SKILL)
    end)
    if ok and type(data) == 'table' then
        return data
    end
    return nil
end

local function AddHallowedSkillXP(src, amount)
    if GetResourceState(HH_RESOURCE) ~= 'started' then return false end
    local ok, result = pcall(function()
        return exports[HH_RESOURCE]:addSkillXP(src, DRUG_SKILL, amount)
    end)
    return ok and result == true
end

local function AddHallowedActionSkillXP(src, skillType, amount)
    local kind = tostring(skillType or '')
    local value = math.floor(tonumber(amount) or 0)
    if kind == '' or value <= 0 then return false end
    if GetResourceState(HH_RESOURCE) ~= 'started' then return false end
    local ok, result = pcall(function()
        return exports[HH_RESOURCE]:addSkillXP(src, kind, value)
    end)
    return ok and result == true
end

local function GetTalentXPMultiplier()
    if GetResourceState(HH_RESOURCE) ~= 'started' then
        return 1.0
    end

    local ok, mult = pcall(function()
        return exports[HH_RESOURCE]:GetCurrentXPMultiplier()
    end)
    if ok then
        return tonumber(mult) or 1.0
    end
    return 1.0
end

local function AddTalentXPToTree(src, tree, amount)
    local baseAmount = math.floor(tonumber(amount) or 0)
    local treeKey = tostring(tree or '')
    if baseAmount <= 0 or treeKey == '' then return false, 0 end
    if GetResourceState(TALENT_RESOURCE) ~= 'started' then return false, 0 end

    local finalAmount = math.max(1, math.floor(baseAmount * GetTalentXPMultiplier()))
    local ok, result = pcall(function()
        return exports[TALENT_RESOURCE]:AddTalentXP(src, treeKey, finalAmount)
    end)
    if ok and result == true then
        return true, finalAmount
    end
    return false, 0
end

local function AwardTalentActionXP(src, actionType, amount)
    local rewardAmount = math.floor(tonumber(amount) or 0)
    if rewardAmount <= 0 then
        return false
    end

    local ok, finalAmount = AddTalentXPToTree(src, TALENT_PLAYER_TREE, rewardAmount)
    if ok then
        local actionLabel = tostring(actionType or 'action')
        Utils.Notify(src, ('Player XP: %s +%d (%s)'):format(TALENT_PLAYER_TREE, finalAmount, actionLabel), 'success', 3000)
        return true
    end

    return false
end

local function GetCartelConfig()
    return (Config and Config.CartelControl) or {}
end

local function GetCartelPlayerGangId(src)
    if GetResourceState(TALENT_RESOURCE) ~= 'started' and GetResourceState('HH_gangs_cartel') ~= 'started' then
        return nil
    end
    if GetResourceState('HH_gangs_cartel') ~= 'started' then
        return nil
    end

    local ok, gangData = pcall(function()
        return exports['HH_gangs_cartel']:GetPlayerGangData(src)
    end)
    if ok and type(gangData) == 'table' and tostring(gangData.id or '') ~= '' then
        return tostring(gangData.id)
    end
    return nil
end

local function GetCartelZoneOwner()
    local cfg = GetCartelConfig()
    local zoneId = tostring(cfg.ZoneId or '')
    if zoneId == '' or GetResourceState('HH_gangs_cartel') ~= 'started' then
        return nil
    end

    local ok, ownerData = pcall(function()
        return exports['HH_gangs_cartel']:GetZoneOwnerData(zoneId)
    end)
    if ok and type(ownerData) == 'table' then
        return ownerData
    end
    return nil
end

local function BuildCartelContext(src)
    local cfg = GetCartelConfig()
    local context = {
        allowed = true,
        promptRequired = false,
        defaultChoice = 'none',
        baseBankFee = math.max(0, math.floor(tonumber(cfg.BaseBankFee) or 0)),
        productTaxPercent = math.max(0, tonumber(cfg.ProductTaxPercent) or 0),
        trackingDurationSeconds = math.max(60, math.floor(tonumber(cfg.TrackingDurationSeconds) or 900)),
        zoneId = tostring(cfg.ZoneId or ''),
        ownerId = nil,
        ownerName = nil,
        ownerType = 'neutral'
    }

    if cfg.Enabled ~= true then
        return context
    end

    local ownerData = GetCartelZoneOwner()
    if type(ownerData) ~= 'table' then
        return context
    end

    local ownerId = tostring(ownerData.ownerId or 'neutral')
    local ownerType = string.lower(tostring(ownerData.ownerType or 'neutral'))
    local ownerIdLower = string.lower(ownerId)
    if ownerId == '' or ownerIdLower == 'neutral' or ownerType == 'leo' or ownerIdLower == 'police' or ownerIdLower:sub(1, 4) == 'leo:' then
        return context
    end

    context.ownerId = ownerId
    context.ownerName = tostring(ownerData.ownerName or ownerId)
    context.ownerType = ownerType

    local playerGangId = GetCartelPlayerGangId(src)
    if playerGangId ~= nil and playerGangId == ownerId then
        context.defaultChoice = 'owner'
        return context
    end

    context.promptRequired = true
    context.defaultChoice = 'pay'
    return context
end

local function TryChargeCartelBaseFee(src, ply, context)
    context = type(context) == 'table' and context or BuildCartelContext(src)
    local fee = math.max(0, math.floor(tonumber(context.baseBankFee) or 0))
    if fee <= 0 then
        return true, context
    end

    local bankBalance = tonumber(ply and ply.PlayerData and ply.PlayerData.money and ply.PlayerData.money.bank) or 0
    if bankBalance < fee then
        Utils.Notify(src, ('You need $%d in your bank to process items.'):format(fee), 'error')
        return false, context
    end

    local ok = ply and ply.Functions and ply.Functions.RemoveMoney and ply.Functions.RemoveMoney('bank', fee, 'hh_drug_lacing_processing')
    if not ok then
        Utils.Notify(src, ('You need $%d in your bank to process items.'):format(fee), 'error')
        return false, context
    end

    return true, context
end

local function GetCartelTaxCashValue(itemName)
    local cfg = GetCartelConfig()
    local key = tostring(itemName or ''):lower()
    local taxMap = type(cfg.TaxCashPerUnit) == 'table' and cfg.TaxCashPerUnit or {}
    return math.max(0, math.floor(tonumber(taxMap[key]) or 0))
end

local function ApplyCartelProductTax(src, itemName, amount, decision, ownerId, ownerName, stage, ownerType)
    local totalAmount = math.max(0, math.floor(tonumber(amount) or 0))
    local choice = tostring(decision or 'none')
    local actionStage = string.lower(tostring(stage or ''))
    local ownerIdStr = string.lower(tostring(ownerId or ''))
    local ownerTypeStr = string.lower(tostring(ownerType or ''))

    -- Product tax only applies at the grading step.
    if actionStage ~= 'grade' then
        return totalAmount, 0, 0
    end

    -- Police-owned (or neutral) territory never takes a product cut.
    if ownerTypeStr == 'leo' or ownerIdStr == '' or ownerIdStr == 'neutral' or ownerIdStr == 'police' or ownerIdStr:sub(1, 4) == 'leo:' then
        return totalAmount, 0, 0
    end

    if totalAmount <= 0 or choice ~= 'pay' then
        return totalAmount, 0, 0
    end

    local taxUnits = math.floor(totalAmount * math.max(0, tonumber(GetCartelConfig().ProductTaxPercent) or 0))
    if totalAmount <= 1 or taxUnits <= 0 then
        return totalAmount, 0, 0
    end

    taxUnits = math.min(taxUnits, totalAmount - 1)
    local finalAmount = math.max(0, totalAmount - taxUnits)
    local cashValue = GetCartelTaxCashValue(itemName) * taxUnits

    if cashValue > 0 and tostring(ownerId or '') ~= '' and GetResourceState('HH_gangs_cartel') == 'started' then
        pcall(function()
            exports['HH_gangs_cartel']:AddGangBankMoney(ownerId, cashValue, ('drug_lacing:%s'):format(tostring(itemName or 'output')), GetCartelConfig().ZoneId)
        end)
    end

    if taxUnits > 0 then
        Utils.Notify(src, ('%s took %d item(s) as territory tax.'):format(tostring(ownerName or 'The controlling gang'), taxUnits), 'primary', 3000)
    end

    return finalAmount, taxUnits, cashValue
end

local function StartCartelTracker(src, ownerId, ownerName)
    local target = tonumber(src) or 0
    local gangId = tostring(ownerId or '')
    if target < 1 or gangId == '' or GetResourceState('HH_gangs_cartel') ~= 'started' then
        return false
    end

    local ok, members = pcall(function()
        return exports['HH_gangs_cartel']:GetGangOnlineMemberSources(gangId)
    end)
    if not ok or type(members) ~= 'table' or #members < 1 then
        return false
    end

    local trackerId = ('drugtax:%s:%d:%d'):format(gangId, target, os.time())
    local duration = math.max(60, math.floor(tonumber(GetCartelConfig().TrackingDurationSeconds) or 900))
    local targetName = tostring(GetPlayerName(target) or ('ID %d'):format(target))
    for _, memberSrc in ipairs(members) do
        TriggerClientEvent('hh_gangs_cartel:client:startTerritoryTracker', tonumber(memberSrc), trackerId, target, targetName, tostring(ownerName or gangId), duration)
    end

    return true
end

local function EnsureCallbacksRegistered()
    if callbacksRegistered then
        return
    end
    if not (QBCore and QBCore.Functions and QBCore.Functions.CreateCallback) then
        return
    end

    QBCore.Functions.CreateCallback('hh_drug_lacing:server:getCartelActionContext', function(source, cb)
        local context = BuildCartelContext(source)
        DebugLog(
            'Callback context requested by src=%s allowed=%s promptRequired=%s defaultChoice=%s owner=%s',
            tostring(source),
            tostring(context.allowed),
            tostring(context.promptRequired),
            tostring(context.defaultChoice),
            tostring(context.ownerName)
        )
        cb(context)
    end)
    QBCore.Functions.CreateCallback('hh_drug_lacing:server:beginTimedAction', function(source, cb, payload)
        local src = source
        local ply = Player(src)
        if not ply then
            cb({ ok = false, message = 'Player not found.' })
            return
        end

        local kind = tostring(type(payload) == 'table' and payload.kind or ''):lower()
        local choice = tostring(type(payload) == 'table' and payload.choice or 'none')
        local ok, resultOrMessage = beginTimedActionForPlayer(src, ply, kind, choice)
        if not ok then
            DebugLog('Timed action begin rejected src=%s kind=%s reason=%s', tostring(src), tostring(kind), tostring(resultOrMessage))
            cb({ ok = false, message = tostring(resultOrMessage or 'Action failed.') })
            return
        end

        cb({ ok = true, actionId = tostring(resultOrMessage), kind = kind })
    end)
    callbacksRegistered = true
    DebugLog('Registered callbacks hh_drug_lacing:server:getCartelActionContext + beginTimedAction')
end

CreateThread(function()
    while not QBCore do
        QBCore = Utils.GetCoreObject()
        Wait(200)
    end
    EnsureCallbacksRegistered()
end)

RegisterNetEvent('hh_drug_lacing:server:completeTimedAction', function(actionId)
    local src = source
    local ply = Player(src)
    if not ply then
        return
    end

    local id = tostring(actionId or '')
    if id == '' then
        return
    end

    local pending = takePendingTimedAction(src, id)
    if type(pending) ~= 'table' then
        DebugLog('Timed action complete ignored src=%s id=%s reason=not_found', tostring(src), id)
        return
    end

    local kind = tostring(pending.kind or '')
    if kind == 'process' then
        local outputCount = math.max(0, math.floor(tonumber(pending.outputCount) or 0))
        if outputCount > 0 then
            AddItem(ply, pending.outputItem, outputCount)
        end
        AwardTalentActionXP(src, 'processing', pending.xp)
        AddHallowedActionSkillXP(src, 'processing', pending.xp)
        Utils.Notify(src, ('Processed %d tobacco.'):format(outputCount), 'success')
        DebugLog('Timed action complete kind=process src=%s id=%s output=%d', tostring(src), id, outputCount)
        return
    end

    if kind == 'wrap' then
        local outputCount = math.max(0, math.floor(tonumber(pending.outputCount) or 0))
        if outputCount > 0 then
            AddItem(ply, pending.outputItem, outputCount)
        end
        AwardTalentActionXP(src, 'processing', pending.xp)
        AddHallowedActionSkillXP(src, 'processing', pending.xp)
        Utils.Notify(src, ('Wrapped %d cigar wraps.'):format(outputCount), 'success')
        DebugLog('Timed action complete kind=wrap src=%s id=%s output=%d', tostring(src), id, outputCount)
        return
    end

    if kind == 'grade' then
        local outputCount = math.max(0, math.floor(tonumber(pending.outputCount) or 0))
        local lvl = tonumber(pending.gradeLevel) or 1
        for i = 1, outputCount do
            local label, score = Utils.RollCigarGrade(lvl)
            AddItem(ply, Config.Items.CigarFinal, 1, { grade = score, label = label })
        end
        AwardTalentActionXP(src, 'processing', pending.xp)
        AddHallowedActionSkillXP(src, 'processing', pending.xp)
        Utils.Notify(src, ('Graded %d cigars.'):format(outputCount), 'success')
        DebugLog('Timed action complete kind=grade src=%s id=%s output=%d', tostring(src), id, outputCount)
        return
    end
end)

RegisterNetEvent('hh_drug_lacing:server:cancelTimedAction', function(actionId, reason)
    local src = source
    local ply = Player(src)
    if not ply then
        return
    end
    local id = tostring(actionId or '')
    if id == '' then
        return
    end
    local pending = takePendingTimedAction(src, id)
    local resolvedId = id
    if type(pending) ~= 'table' then
        local fallbackPending, fallbackId = takeAnyPendingTimedAction(src)
        pending = fallbackPending
        resolvedId = fallbackId or resolvedId
        if type(pending) ~= 'table' then
            DebugLog('Timed action cancel ignored src=%s id=%s reason=not_found', tostring(src), id)
            return
        end
        DebugLog('Timed action cancel fallback src=%s requestId=%s resolvedId=%s', tostring(src), id, tostring(resolvedId))
    end
    local refundedCount, failedCount = refundPendingInputs(ply, pending)
    local why = tostring(reason or 'canceled')
    DebugLog(
        'Timed action canceled src=%s id=%s kind=%s reason=%s refunded=%d failed=%d',
        tostring(src),
        tostring(resolvedId),
        tostring(pending.kind),
        why,
        tonumber(refundedCount) or 0,
        tonumber(failedCount) or 0
    )
    if (tonumber(failedCount) or 0) > 0 then
        Utils.Notify(src, 'Action canceled, but some inputs could not be returned (inventory full).', 'error')
        return
    end
    Utils.Notify(src, 'Action canceled. Inputs were returned.', 'error')
end)

AddEventHandler('playerDropped', function()
    clearAllPendingTimedActions(source)
end)

local function GetXP(citizenid)
    local res = MySQL.single.await('SELECT xp FROM hd_skills WHERE citizenid = ? AND skill = ?', { citizenid, Config.SkillName })
    return res and res.xp or 0
end

local function SetXP(citizenid, newxp)
    MySQL.insert.await('INSERT INTO hd_skills (citizenid, skill, xp) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE xp = VALUES(xp)',
        { citizenid, Config.SkillName, newxp })
end

local function AddXP(src, amount)
    local ply = Player(src); if not ply then return end
    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return end

    -- Primary progression source: hallowed_hills drug_manufacturing skill.
    if AddHallowedSkillXP(src, amount) then
        local data = GetHallowedSkillData(src) or {}
        local lvl = tonumber(data.level) or GetHallowedSkillLevel(src) or 1
        local xp = tonumber(data.xp) or 0
        if lvl >= 100 then
            Utils.Notify(src, ('Drug Manufacturing XP: +%d (Level %d, MAX)'):format(amount, lvl), 'success', 3000)
        else
            Utils.Notify(src, ('Drug Manufacturing XP: +%d (Level %d, %d/%d XP)'):format(amount, lvl, xp, lvl * 100), 'success', 3000)
        end
        return xp, lvl
    end

    -- Fallback legacy storage if hallowed_hills is unavailable.
    local cid = ply.PlayerData.citizenid
    local cur = GetXP(cid)
    local nxp = cur + amount
    SetXP(cid, nxp)
    local lvl = Utils.LevelFromXP(nxp)
    Utils.Notify(src, ('Drug Manufacturing XP: %d (Level %d)'):format(nxp, lvl), 'success', 3000)
    return nxp, lvl
end

local function HasItem(ply, name, count)
    count = count or 1
    local total = 0
    local pdata = ply and ply.PlayerData
    local items = pdata and pdata.items
    if type(items) == "table" then
        for _, item in pairs(items) do
            if item and item.name == name then
                total = total + tonumber(item.amount or item.count or 0)
            end
        end
    end
    if total <= 0 then
        local it = ply.Functions.GetItemByName(name)
        if it then
            total = tonumber(it.amount or it.count or 0)
        end
    end
    return total >= count, total
end

local function RemoveItem(ply, name, count)
    return ply.Functions.RemoveItem(name, count)
end

AddItem = function(ply, name, count, info)
    return ply.Functions.AddItem(name, count, false, info or {})
end

local function CanCarryItem(ply, name, count)
    local itemName = tostring(name or '')
    local amount = math.max(1, math.floor(tonumber(count) or 1))
    if itemName == '' then
        return false
    end

    if ply and ply.Functions and ply.Functions.CanCarryItem then
        local ok, canCarry = pcall(function()
            return ply.Functions.CanCarryItem(itemName, amount)
        end)
        if ok and canCarry ~= nil then
            return canCarry == true
        end
    end

    local src = ply and ply.PlayerData and ply.PlayerData.source
    if src and GetResourceState('qb-inventory') == 'started' then
        local ok, canAdd = pcall(function()
            return exports['qb-inventory']:CanAddItem(src, itemName, amount)
        end)
        if ok and canAdd ~= nil then
            return canAdd == true
        end
    end

    -- Fallback when carry checks are unavailable: let AddItem decide.
    return true
end

local function BuildConsumableInfo(itemName)
    local key = tostring(itemName or "")
    local uses = 1
    if key:sub(1, 12) == "laced_joint_" or key:sub(-6) == "_joint" then
        uses = 4
    elseif key:sub(1, 12) == "laced_cigar_" then
        uses = 5
    end
    return {
        itemKey = key,
        uses = uses
    }
end

local function FirstOwnedItem(ply, candidates, minCount)
    minCount = minCount or 1
    for _, itemName in ipairs(candidates or {}) do
        if itemName and itemName ~= '' then
            local ok, amount = HasItem(ply, itemName, minCount)
            if ok then
                return itemName, amount
            end
        end
    end
    return nil, 0
end

local function BuildJointCandidates(ply)
    local seen = {}
    local out = {}

    local function add(name)
        local key = tostring(name or "")
        if key == "" or seen[key] then return end
        seen[key] = true
        out[#out + 1] = key
    end

    add(Config.Items.Joint)
    add("joints")

    local pdata = ply and ply.PlayerData
    local items = pdata and pdata.items
    if type(items) == "table" then
        for _, item in pairs(items) do
            local name = tostring((item and item.name) or ""):lower()
            if name ~= "" then
                local isJoint = (name == "joint") or (name:sub(1, 6) == "joint_")
                local excluded = (name == "joint_roller") or (name:sub(1, 12) == "joint_roller") or (name:sub(1, 12) == "laced_joint_")
                if isJoint and not excluded then
                    add(name)
                end
            end
        end
    end

    return out
end

local function PrepareCartelProtectedAction(src, ply, decision)
    local context = BuildCartelContext(src)
    local choice = tostring(decision or context.defaultChoice or 'none')
    if context.promptRequired and choice ~= 'pay' and choice ~= 'refuse' then
        Utils.Notify(src, ('%s controls this territory. Choose pay fees or refuse before processing.'):format(tostring(context.ownerName or 'The controlling gang')), 'error')
        return false, context, choice
    end

    return true, context, choice
end

local function makeActionId(src)
    return ('%s:%s:%s'):format(tostring(src), tostring(GetGameTimer()), tostring(math.random(1000, 9999)))
end

local function getPlayerPendingMap(src)
    local key = tostring(src)
    pendingTimedActions[key] = pendingTimedActions[key] or {}
    return pendingTimedActions[key]
end

local function savePendingTimedAction(src, actionData)
    local map = getPlayerPendingMap(src)
    map[actionData.id] = actionData
end

takePendingTimedAction = function(src, actionId)
    local key = tostring(src)
    local map = pendingTimedActions[key]
    if type(map) ~= 'table' then
        return nil
    end
    local action = map[actionId]
    map[actionId] = nil
    if next(map) == nil then
        pendingTimedActions[key] = nil
    end
    return action
end

takeAnyPendingTimedAction = function(src)
    local key = tostring(src)
    local map = pendingTimedActions[key]
    if type(map) ~= 'table' then
        return nil, nil
    end

    local firstId = nil
    for id, _ in pairs(map) do
        firstId = id
        break
    end

    if not firstId then
        pendingTimedActions[key] = nil
        return nil, nil
    end

    local action = map[firstId]
    map[firstId] = nil
    if next(map) == nil then
        pendingTimedActions[key] = nil
    end
    return action, tostring(firstId)
end

clearAllPendingTimedActions = function(src)
    pendingTimedActions[tostring(src)] = nil
end

beginTimedActionForPlayer = function(src, ply, kind, decision)
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then
        return false, 'You cannot do that here right now.'
    end

    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then
        return false, 'You need enough bank money for this action.'
    end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end

    if kind == 'process' then
        local ok, amt = HasItem(ply, Config.Items.TobaccoLeaf, 1)
        if not ok then
            return false, 'You need tobacco leaves.'
        end
        local take = amt
        local removed = RemoveItem(ply, Config.Items.TobaccoLeaf, take)
        if not removed then
            return false, 'Could not consume tobacco leaves.'
        end
        local finalTake = ApplyCartelProductTax(src, Config.Items.ProcTobacco, take, finalChoice, context.ownerId, context.ownerName, 'process', context.ownerType)
        local id = makeActionId(src)
        savePendingTimedAction(src, {
            id = id,
            kind = kind,
            outputCount = finalTake,
            outputItem = Config.Items.ProcTobacco,
            xp = Config.XPPer.ProcessTobacco * take,
            refundItems = {
                { name = Config.Items.TobaccoLeaf, count = take }
            }
        })
        DebugLog('Timed action begin kind=process src=%s removed=%d output=%d id=%s', tostring(src), take, finalTake, id)
        return true, id
    end

    if kind == 'wrap' then
        local ok1, a = HasItem(ply, Config.Items.ProcTobacco, 1)
        if not ok1 then
            return false, 'Need processed tobacco.'
        end
        local make = a
        local removedA = RemoveItem(ply, Config.Items.ProcTobacco, make)
        if not removedA then
            return false, 'Could not consume processed tobacco.'
        end
        local finalMake = ApplyCartelProductTax(src, Config.Items.CigarWrap, make, finalChoice, context.ownerId, context.ownerName, 'wrap', context.ownerType)
        local id = makeActionId(src)
        savePendingTimedAction(src, {
            id = id,
            kind = kind,
            outputCount = finalMake,
            outputItem = Config.Items.CigarWrap,
            xp = Config.XPPer.WrapCigar * make,
            refundItems = {
                { name = Config.Items.ProcTobacco, count = make }
            }
        })
        DebugLog('Timed action begin kind=wrap src=%s removed=%d output=%d id=%s', tostring(src), make, finalMake, id)
        return true, id
    end

    if kind == 'grade' then
        local ok, wrapAmt = HasItem(ply, Config.Items.CigarWrap, 1)
        if not ok then
            return false, 'You need cigar wraps to grade.'
        end
        local grade = wrapAmt
        local removed = RemoveItem(ply, Config.Items.CigarWrap, grade)
        if not removed then
            return false, 'Could not consume cigar wraps.'
        end
        local cid = ply.PlayerData.citizenid
        local lvl = GetHallowedSkillLevel(src) or Utils.LevelFromXP(GetXP(cid))
        local finalGrade = ApplyCartelProductTax(src, Config.Items.CigarFinal, grade, finalChoice, context.ownerId, context.ownerName, 'grade', context.ownerType)
        local id = makeActionId(src)
        savePendingTimedAction(src, {
            id = id,
            kind = kind,
            outputCount = finalGrade,
            gradeLevel = lvl,
            xp = Config.XPPer.WrapCigar * grade,
            refundItems = {
                { name = Config.Items.CigarWrap, count = grade }
            }
        })
        DebugLog('Timed action begin kind=grade src=%s removed=%d output=%d id=%s', tostring(src), grade, finalGrade, id)
        return true, id
    end

    return false, 'Unsupported timed action.'
end

refundPendingInputs = function(ply, pending)
    if not ply or type(pending) ~= 'table' then
        return 0, 0
    end

    local refunded = 0
    local failed = 0
    local refunds = type(pending.refundItems) == 'table' and pending.refundItems or {}
    for _, item in ipairs(refunds) do
        local itemName = tostring(item and item.name or '')
        local itemCount = math.max(0, math.floor(tonumber(item and item.count) or 0))
        if itemName ~= '' and itemCount > 0 then
            local ok = AddItem(ply, itemName, itemCount)
            if ok then
                refunded = refunded + itemCount
            else
                failed = failed + itemCount
            end
        end
    end
    return refunded, failed
end

RegisterNetEvent('hd_drug:sv_harvest', function()
    local src = source
    local ply = Player(src); if not ply then return end
    DebugLog('Event sv_harvest src=%s', tostring(src))

    if not CanCarryItem(ply, Config.Items.TobaccoLeaf, 1) then
        DebugLog('Harvest blocked src=%s reason=inventory_full', tostring(src))
        Utils.Notify(src, 'Inventory full. Make space before harvesting tobacco.', 'error')
        return
    end

    local added = AddItem(ply, Config.Items.TobaccoLeaf, 1)
    if not added then
        DebugLog('Harvest add failed src=%s reason=additem_failed', tostring(src))
        Utils.Notify(src, 'Inventory full. Make space before harvesting tobacco.', 'error')
        return
    end

    AwardTalentActionXP(src, 'gathering', Config.XPPer.HarvestTobacco)
    AddHallowedActionSkillXP(src, 'gathering', Config.XPPer.HarvestTobacco)
    Utils.Notify(src, 'You picked fresh tobacco leaf.', 'success')
end)

RegisterNetEvent('hd_drug:sv_process', function(decision)
    local src = source
    local ply = Player(src); if not ply then return end
    DebugLog('Event sv_process src=%s decision=%s', tostring(src), tostring(decision))
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then
        DebugLog('sv_process blocked src=%s reason=cartel_protection_failed', tostring(src))
        return
    end
    local ok, amt = HasItem(ply, Config.Items.TobaccoLeaf, 1)
    if not ok then
        DebugLog('sv_process blocked src=%s reason=no_tobacco', tostring(src))
        Utils.Notify(src, 'You need tobacco leaves.', 'error')
        return
    end
    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end
    local take = amt
    RemoveItem(ply, Config.Items.TobaccoLeaf, take)
    local finalTake = ApplyCartelProductTax(src, Config.Items.ProcTobacco, take, finalChoice, context.ownerId, context.ownerName, 'process', context.ownerType)
    if finalTake > 0 then
        AddItem(ply, Config.Items.ProcTobacco, finalTake)
    end
    AwardTalentActionXP(src, 'processing', Config.XPPer.ProcessTobacco * take)
    AddHallowedActionSkillXP(src, 'processing', Config.XPPer.ProcessTobacco * take)
    DebugLog('sv_process success src=%s removed=%d output=%d choice=%s', tostring(src), take, finalTake, tostring(finalChoice))
    Utils.Notify(src, ('Processed %d tobacco.'):format(finalTake), 'success')
end)

RegisterNetEvent('hd_drug:sv_wrap', function(decision)
    local src = source
    local ply = Player(src); if not ply then return end
    DebugLog('Event sv_wrap src=%s decision=%s', tostring(src), tostring(decision))
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then
        DebugLog('sv_wrap blocked src=%s reason=cartel_protection_failed', tostring(src))
        return
    end
    local ok1, a = HasItem(ply, Config.Items.ProcTobacco, 1)
    if not ok1 then
        DebugLog('sv_wrap blocked src=%s reason=missing_processed_tobacco', tostring(src))
        Utils.Notify(src, 'Need processed tobacco.', 'error')
        return
    end
    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end
    local make = a
    RemoveItem(ply, Config.Items.ProcTobacco, make)
    local finalMake = ApplyCartelProductTax(src, Config.Items.CigarWrap, make, finalChoice, context.ownerId, context.ownerName, 'wrap', context.ownerType)
    if finalMake > 0 then
        AddItem(ply, Config.Items.CigarWrap, finalMake)
    end
    AwardTalentActionXP(src, 'processing', Config.XPPer.WrapCigar * make)
    AddHallowedActionSkillXP(src, 'processing', Config.XPPer.WrapCigar * make)
    DebugLog('sv_wrap success src=%s removed=%d output=%d choice=%s', tostring(src), make, finalMake, tostring(finalChoice))
    Utils.Notify(src, ('Wrapped %d cigar wraps.'):format(finalMake), 'success')
end)

RegisterNetEvent('hd_drug:sv_grade', function(decision)
    local src = source
    local ply = Player(src); if not ply then return end
    DebugLog('Event sv_grade src=%s decision=%s', tostring(src), tostring(decision))
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then
        DebugLog('sv_grade blocked src=%s reason=cartel_protection_failed', tostring(src))
        return
    end

    -- Check if player has ungraded cigar wraps
    local ok, wrapAmt = HasItem(ply, Config.Items.CigarWrap, 1)
    if not ok then
        DebugLog('sv_grade blocked src=%s reason=no_cigar_wrap', tostring(src))
        Utils.Notify(src, 'You need cigar wraps to grade.', 'error')
        return
    end

    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end

    local cid = ply.PlayerData.citizenid
    local lvl = GetHallowedSkillLevel(src) or Utils.LevelFromXP(GetXP(cid))
    local grade = wrapAmt

    RemoveItem(ply, Config.Items.CigarWrap, grade)
    local finalGrade = ApplyCartelProductTax(src, Config.Items.CigarFinal, grade, finalChoice, context.ownerId, context.ownerName, 'grade', context.ownerType)
    for i=1,finalGrade do
        local label, score = Utils.RollCigarGrade(lvl)
        AddItem(ply, Config.Items.CigarFinal, 1, { grade = score, label = label })
    end

    -- Award XP for grading
    AwardTalentActionXP(src, 'processing', Config.XPPer.WrapCigar * grade)
    AddHallowedActionSkillXP(src, 'processing', Config.XPPer.WrapCigar * grade)
    DebugLog('sv_grade success src=%s removed=%d output=%d choice=%s', tostring(src), grade, finalGrade, tostring(finalChoice))

    Utils.Notify(src, ('Graded %d cigars.'):format(finalGrade), 'success')
end)



RegisterNetEvent('hd_drug:sv_bagdrug', function(drug, decision)
    local src = source
    local ply = Player(src); if not ply then return end
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then return end
    local brickName, bagName, halfBrickName
    if drug == 'meth' then
        brickName = Config.Items.MethBrick; bagName = Config.Items.MethBag
        halfBrickName = Config.Items.HalfMethBrick
    elseif drug == 'coke' then
        brickName = Config.Items.CokeBrick; bagName = Config.Items.CokeBag
        halfBrickName = Config.Items.HalfCokeBrick
    elseif drug == 'crack' then
        brickName = Config.Items.CrackBrick or Config.Items.CokeBrick
        bagName = Config.Items.CrackBag
        halfBrickName = Config.Items.HalfCrackBrick or Config.Items.HalfCokeBrick
    elseif drug == 'xtc' then
        brickName = Config.Items.XTCBrick or 'xtc_brick'
        bagName = Config.Items.XTCBag
        halfBrickName = Config.Items.HalfXTCBrick or 'xtc_brick_half'
    elseif drug == 'heroine' then
        brickName = Config.Items.HeroineBrick; bagName = Config.Items.HeroineBaggy
        halfBrickName = Config.Items.HalfHeroineBrick
    elseif drug == 'fentanyl' then
        brickName = Config.Items.FentanylBrick; bagName = Config.Items.FentanylDose
        halfBrickName = Config.Items.HalfFentanylBrick
    else
        Utils.Notify(src, 'Unknown drug type.', 'error'); return
    end

    local hasFull = HasItem(ply, brickName, 1)
    local hasHalf = HasItem(ply, halfBrickName, 1)
    if not (hasFull or hasHalf) then
        Utils.Notify(src, ('You need %s or %s.'):format(brickName, halfBrickName), 'error')
        return
    end

    local cid = ply.PlayerData.citizenid
    local level = GetHallowedSkillLevel(src) or Utils.LevelFromXP(GetXP(cid))
    local yield = Utils.ComputeYield(level)

    local okBag = HasItem(ply, Config.Items.PointBaggie, yield)
    if not okBag then
        Utils.Notify(src, ('You need %d empty baggies.'):format(yield), 'error'); return
    end

    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end

    -- Use full brick first if present; otherwise consume a half brick.
    local usedItem = hasFull and brickName or halfBrickName
    local usedFull = (usedItem == brickName)

    if not RemoveItem(ply, usedItem, 1) then
        Utils.Notify(src, ('Failed to remove %s.'):format(usedItem), 'error')
        return
    end
    if not RemoveItem(ply, Config.Items.PointBaggie, yield) then
        -- Roll back consumed brick if baggie removal fails unexpectedly.
        AddItem(ply, usedItem, 1)
        Utils.Notify(src, ('Failed to remove %s baggies.'):format(yield), 'error')
        return
    end

    -- Full brick processing returns a half-brick leftover.
    if usedFull then
        AddItem(ply, halfBrickName, 1)
    end
    local finalYield = ApplyCartelProductTax(src, bagName, yield, finalChoice, context.ownerId, context.ownerName, 'bag', context.ownerType)
    if finalYield > 0 then
        AddItem(ply, bagName, finalYield)
    end
    AddXP(src, Config.XPPer.BagDrugEach * yield)
    Utils.Notify(src, ('Made %d %s baggies (yield: %d).'):format(finalYield, drug, finalYield), 'success')
end)

RegisterNetEvent('hd_drug:sv_lace', function(drug, count, decision)
    local src = source
    local ply = Player(src); if not ply then return end
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then return end
    count = tonumber(count) or 1
    local bagCandidates, outName
    if drug == 'meth' then
        bagCandidates = { Config.Items.MethBag, 'methbaggy', 'meth_baggie' }
        outName = Config.Items.LacedMethCig
    elseif drug == 'coke' then
        bagCandidates = { Config.Items.CokeBag, 'coke_baggy', 'cocaine_baggy' }
        outName = Config.Items.LacedCokeCig
    elseif drug == 'crack' then
        bagCandidates = { Config.Items.CrackBag, 'crackbaggy' }
        outName = Config.Items.LacedCrackCig
    elseif drug == 'xtc' then
        bagCandidates = { Config.Items.XTCBag, 'xtc_baggy' }
        outName = Config.Items.LacedXTCCig
    elseif drug == 'heroine' then
        bagCandidates = { Config.Items.HeroineBaggy, 'heroin_baggy' }
        outName = Config.Items.LacedHeroineCig
    elseif drug == 'fentanyl' then
        bagCandidates = { Config.Items.FentanylDose, 'fentanyl_baggy', 'fent_baggy' }
        outName = Config.Items.LacedFentCig
    else
        Utils.Notify(src, 'Unknown drug type.', 'error'); return
    end

    print("[hd_drug_lacing] Checking lacing requirements for "..drug.." - Cigar: '"..Config.Items.CigarFinal.."', Baggie options: '"..table.concat(bagCandidates, " or ").."'")

    local okCig, cigAmt = HasItem(ply, Config.Items.CigarFinal, 1)
    local bagName, bagAmt = FirstOwnedItem(ply, bagCandidates, 1)
    local okBag = bagName ~= nil

    print("[hd_drug_lacing DEBUG] Has cigar: "..tostring(okCig)..", amount: "..cigAmt)
    print("[hd_drug_lacing DEBUG] Has baggie: "..tostring(okBag)..", item: "..tostring(bagName)..", amount: "..bagAmt)

    if not (okCig and okBag) then
        Utils.Notify(src, 'Need graded cigars + drug doses/baggies.', 'error');
        print("[hd_drug_lacing DEBUG] LACING FAILED - missing items");
        return
    end

    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end

    print("[hd_drug_lacing DEBUG] LACING ALLOWED - proceeding with "..count.." batches")

    local doN = math.min(count, cigAmt, bagAmt, 20)
    RemoveItem(ply, Config.Items.CigarFinal, doN)
    RemoveItem(ply, bagName, doN)
    local finalCount = ApplyCartelProductTax(src, outName, doN, finalChoice, context.ownerId, context.ownerName, 'lace_cigar', context.ownerType)
    for i=1,finalCount do
        AddItem(ply, outName, 1, BuildConsumableInfo(outName))
    end
    AddXP(src, Config.XPPer.LaceEach * doN)
    Utils.Notify(src, ('Laced %d cigars with %s.'):format(finalCount, drug), 'success')
end)

RegisterNetEvent('hd_drug:sv_lace_joint', function(drug, count, decision)
    local src = source
    local ply = Player(src); if not ply then return end
    local okay, context, finalChoice = PrepareCartelProtectedAction(src, ply, decision)
    if not okay then return end
    count = tonumber(count) or 1
    local bagCandidates, outName
    if drug == 'meth' then
        bagCandidates = { Config.Items.MethBag, 'methbaggy', 'meth_baggie' }
        outName = Config.Items.LacedMethJoint or Config.Items.LacedJoint
    elseif drug == 'coke' then
        bagCandidates = { Config.Items.CokeBag, 'coke_baggy', 'cocaine_baggy' }
        outName = Config.Items.LacedCokeJoint or Config.Items.LacedJoint
    elseif drug == 'crack' then
        bagCandidates = { Config.Items.CrackBag, 'crackbaggy' }
        outName = Config.Items.LacedCrackJoint or Config.Items.LacedJoint
    elseif drug == 'xtc' then
        bagCandidates = { Config.Items.XTCBag, 'xtc_baggy' }
        outName = Config.Items.LacedXTCJoint or Config.Items.LacedJoint
    elseif drug == 'heroine' then
        bagCandidates = { Config.Items.HeroineBaggy, 'heroin_baggy' }
        outName = Config.Items.LacedHeroineJoint or Config.Items.LacedJoint
    elseif drug == 'fentanyl' then
        bagCandidates = { Config.Items.FentanylDose, 'fentanyl_baggy', 'fent_baggy' }
        outName = Config.Items.LacedFentJoint or Config.Items.LacedJoint
    else
        Utils.Notify(src, 'Unknown drug type.', 'error')
        return
    end

    local jointCandidates = BuildJointCandidates(ply)
    local jointName, jointAmt = FirstOwnedItem(ply, jointCandidates, 1)
    local bagName, bagAmt = FirstOwnedItem(ply, bagCandidates, 1)
    if not (jointName and bagName) then
        local jointHint = ((#jointCandidates > 0) and "a joint item (joint_*)" or "joint or joints")
        Utils.Notify(src, ('Need %s + %s.'):format(jointHint, table.concat(bagCandidates, ' or ')), 'error')
        return
    end

    local paid = false
    paid, context = TryChargeCartelBaseFee(src, ply, context)
    if not paid then return end
    if context.promptRequired and finalChoice == 'refuse' then
        StartCartelTracker(src, context.ownerId, context.ownerName)
    end

    local doN = math.min(count, jointAmt, bagAmt, 20)
    RemoveItem(ply, jointName, doN)
    RemoveItem(ply, bagName, doN)
    local finalCount = ApplyCartelProductTax(src, outName, doN, finalChoice, context.ownerId, context.ownerName, 'lace_joint', context.ownerType)
    for i=1,finalCount do
        AddItem(ply, outName, 1, BuildConsumableInfo(outName))
    end
    AddXP(src, Config.XPPer.LaceEach * doN)
    Utils.Notify(src, ('Laced %d joints with %s.'):format(finalCount, drug), 'success')
end)
