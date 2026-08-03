local QBCore = exports['qb-core']:GetCoreObject()

local players = {}
-- Key = entity id
-- Value = time of the search
local searechBins = {}
local searchSessions = {}

local function GetSearchDurationMs(src)
    local baseDuration = tonumber(Config.General.DurationOfSearch) or 10000
    if GetResourceState('HH_talenttree') ~= 'started' then
        return baseDuration
    end

    local ok, bonusPct = pcall(function()
        return exports['HH_talenttree']:GetGarbageSearchSpeedBonusPct(src)
    end)
    if not ok then
        return baseDuration
    end

    bonusPct = tonumber(bonusPct) or 0
    if bonusPct < 0 then
        bonusPct = 0
    end
    if bonusPct > 95 then
        bonusPct = 95
    end

    local reduced = math.floor(baseDuration * (1 - (bonusPct / 100)))
    return math.max(1000, reduced)
end

local function HasBetterTrashLoot(src)
    if GetResourceState('HH_talenttree') ~= 'started' then
        return false
    end

    local ok, hasBonus = pcall(function()
        return exports['HH_talenttree']:HasGarbageSearchQualityBonus(src)
    end)
    return ok and hasBonus == true
end

local function hasCooldownPassed(src)
    local last = players[src]
    if last then
        local now = GetGameTimer()
        if now - last < Config.General.SearchCooldown then
            return false
        end
    end
    return true
end

local function hasBeenSearched(binId)
    local last = searechBins[binId]
    if last then
        local now = GetGameTimer()
        if now - last < Config.General.RefillTime then
            return true
        end
    end
    return false
end

local function isLegit(src)
    local session = searchSessions[src]
    if not session then
        return false
    end

    if GetGameTimer() - session.startedAt >= session.duration then
        return true
    end

    return false
end

RegisterNetEvent('qb-trashsearch:server:searchTrash', function(data)
    local src = source

    -- If cooldown didnt pass display error message to a player with the remaining
    -- time to wait
    if not hasCooldownPassed(src) then
        local timeLeft = ((players[src] + Config.General.SearchCooldown - GetGameTimer()) / 1000)

        TriggerClientEvent('QBCore:Notify', src, Lang:t("error.cooldown", { time = math.floor(timeLeft) }), "error")
        return
    end

    -- If player has already searched trash in the last 10 minutes
    -- display error message
    local binId = data.entity
    if hasBeenSearched(binId) then
        TriggerClientEvent('QBCore:Notify', src, Lang:t("error.hasBeenSearched"), "error")
        return
    end

    local searchDuration = GetSearchDurationMs(src)
    searchSessions[src] = {
        startedAt = GetGameTimer(),
        duration = searchDuration
    }

    TriggerClientEvent('qb-trashsearch:client:searchTrash', src, binId, searchDuration)
end)

local function rollPrecentage(precantage)
    local roll = math.random(1, 100)
    if roll <= precantage then
        return true
    end
    return false
end

-- Register NetEvent qb-trashsearch:server:searchedTrash
RegisterNetEvent('qb-trashsearch:server:searchedTrash', function(binId)
    local src = source

    -- Check if player is legit
    if not isLegit(src) then
        TriggerClientEvent("qb-anticheat:client:ban", src, "qb-trashsearch -> Player " .. GetPlayerName(src) .. " tried to bypass cooldown")
        error("qb-trashsearch -> Player tried to bypass cooldown")
    end

    local player = QBCore.Functions.GetPlayer(src)
    local hasQualityBonus = HasBetterTrashLoot(src)

    -- Set last search time
    players[src] = GetGameTimer()
    searchSessions[src] = nil

    -- Set last search time
    searechBins[binId] = GetGameTimer()

    local rewardChance = tonumber(Config.Reward.Chance) or 0
    if hasQualityBonus then
        rewardChance = math.min(100, rewardChance + 15)
    end

    if not rollPrecentage(rewardChance) then
        TriggerClientEvent('QBCore:Notify', src, Lang:t("error.nothingFound"), "error")
        return
    end

    if rollPrecentage(Config.Reward.Money.Chance) then
        local amount = math.random(Config.Reward.Money.Min, Config.Reward.Money.Max)
        if hasQualityBonus then
            amount = math.floor(amount * 1.25)
        end
        TriggerClientEvent('QBCore:Notify', src, Lang:t("reward.money", { amount = amount }), "success")
        player.Functions.AddMoney("cash", amount)
        return
    end

    local items = {}
    local minItems = tonumber(Config.Reward.MinNumberOfItems) or 1
    local maxItems = tonumber(Config.Reward.MaxNumberOfItems) or minItems
    if hasQualityBonus then
        minItems = minItems + 1
        maxItems = maxItems + 1
    end

    for i = 1, math.random(minItems, maxItems) do
        local item = Config.Reward.ItemList[math.random(1, #Config.Reward.ItemList)]
        items[#items + 1] = item
    end

    for k, v in pairs(items) do
        player.Functions.AddItem(v, 1)
        TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items[v], "add")
    end
end)
