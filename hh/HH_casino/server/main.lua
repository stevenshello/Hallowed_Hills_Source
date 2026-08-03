local QBCore = exports['qb-core']:GetCoreObject()

local blackjackSessions = {}

local cardRanks = {
    { label = 'A', sort = 14, value = 11 },
    { label = '2', sort = 2, value = 2 },
    { label = '3', sort = 3, value = 3 },
    { label = '4', sort = 4, value = 4 },
    { label = '5', sort = 5, value = 5 },
    { label = '6', sort = 6, value = 6 },
    { label = '7', sort = 7, value = 7 },
    { label = '8', sort = 8, value = 8 },
    { label = '9', sort = 9, value = 9 },
    { label = '10', sort = 10, value = 10 },
    { label = 'J', sort = 11, value = 10 },
    { label = 'Q', sort = 12, value = 10 },
    { label = 'K', sort = 13, value = 10 }
}

local suits = {
    { id = 'S', symbol = '♠', name = 'Spades' },
    { id = 'H', symbol = '♥', name = 'Hearts' },
    { id = 'D', symbol = '♦', name = 'Diamonds' },
    { id = 'C', symbol = '♣', name = 'Clubs' }
}

local function dbg(message)
    if Config.Debug then
        print(('[HH_casino][server] %s'):format(message))
    end
end

local function getPlayer(source)
    return QBCore.Functions.GetPlayer(source)
end

local function virtualChipConfig()
    return Config.VirtualChips or {}
end

local function virtualChipsEnabled()
    return virtualChipConfig().enabled == true
end

local function virtualChipKey()
    return virtualChipConfig().metadataKey or 'hh_casino_chips'
end

local function normalizeChipAmount(amount)
    return math.max(0, math.floor(tonumber(amount) or 0))
end

local function getInventoryChipAmount(player)
    local item = player and player.Functions.GetItemByName(Config.ChipItem)
    return item and tonumber(item.amount) or 0
end

local function getVirtualChipAmount(player)
    local metadata = player and player.PlayerData and player.PlayerData.metadata or {}
    return normalizeChipAmount(metadata[virtualChipKey()])
end

local function persistVirtualChips(player, amount)
    amount = normalizeChipAmount(amount)
    player.Functions.SetMetaData(virtualChipKey(), amount)

    if player.Functions.Save then
        player.Functions.Save()
    end

    return amount
end

local function migrateInventoryChips(player)
    if not virtualChipsEnabled() or virtualChipConfig().convertInventoryItems == false then
        return 0
    end

    local carried = normalizeChipAmount(getInventoryChipAmount(player))
    if carried <= 0 then
        return 0
    end

    if not player.Functions.RemoveItem(Config.ChipItem, carried, false, 'HH_casino:migrateVirtualChips') then
        return 0
    end

    local total = persistVirtualChips(player, getVirtualChipAmount(player) + carried)
    dbg(('migrated %s carried chips to virtual balance for %s; new balance=%s'):format(carried, player.PlayerData.citizenid or 'unknown', total))
    return carried
end

local function getChipAmount(player)
    if not player then
        return 0
    end

    if virtualChipsEnabled() then
        migrateInventoryChips(player)
        return getVirtualChipAmount(player)
    end

    return getInventoryChipAmount(player)
end

local function canCarryChips(source, amount)
    local ok, result = pcall(function()
        return exports['qb-inventory']:CanAddItem(source, Config.ChipItem, amount)
    end)

    if ok then
        return result == true
    end

    -- Some older qb-inventory builds do not expose CanAddItem. In that case, let
    -- AddItem be the final authority instead of hard-failing the whole cashier.
    return true
end

local function cashierConfig()
    return Config.Cashier or {}
end

local function chipLabel()
    return cashierConfig().chipLabel or 'Poker Chips'
end

local function getBuyRate()
    return math.max(0, tonumber(Config.ChipPrice) or 1)
end

local function getSellRate()
    return math.max(0, tonumber(Config.CashierSellRate) or 1)
end

local function getMaxCashierTransaction()
    return math.max(1, math.floor(tonumber(cashierConfig().maxTransactionChips) or 100000))
end

local function addChips(player, amount, reason)
    if amount <= 0 then
        return true
    end

    if virtualChipsEnabled() then
        persistVirtualChips(player, getChipAmount(player) + amount)
        return true
    end

    if not canCarryChips(player.PlayerData.source, amount) then
        return false, 'Not enough inventory space for chips.'
    end

    if not player.Functions.AddItem(Config.ChipItem, amount, false, false, reason or 'HH_casino:addChips') then
        return false, 'Unable to add chips right now.'
    end

    return true
end

local function removeChips(player, amount, reason)
    if amount <= 0 then
        return true
    end

    local currentChips = getChipAmount(player)
    if currentChips < amount then
        return false, 'You do not have enough casino chips.'
    end

    if virtualChipsEnabled() then
        persistVirtualChips(player, currentChips - amount)
        return true
    end

    if not player.Functions.RemoveItem(Config.ChipItem, amount, false, reason or 'HH_casino:removeChips') then
        return false, 'Unable to remove chips right now.'
    end

    return true
end

local function sanitizeBet(amount, minBet, maxBet)
    local bet = math.floor(tonumber(amount) or 0)
    if bet < (minBet or 1) then
        return false, ('Minimum bet is %s chips.'):format(minBet or 1)
    end
    if bet > (maxBet or bet) then
        return false, ('Maximum bet is %s chips.'):format(maxBet or bet)
    end
    return bet
end

local function drawCard()
    local rank = cardRanks[math.random(1, #cardRanks)]
    local suit = suits[math.random(1, #suits)]
    return {
        label = rank.label .. suit.symbol,
        display = rank.label .. suit.symbol,
        rank = rank.label,
        sort = rank.sort,
        value = rank.value,
        suit = suit.id,
        suitSymbol = suit.symbol,
        suitName = suit.name
    }
end

local function cardDisplay(card)
    if not card then
        return 'Unknown'
    end

    return card.display or card.label or ((card.rank or '?') .. (card.suitSymbol or card.suit or ''))
end

local function handTotal(hand)
    local total = 0
    local aces = 0

    for i = 1, #hand do
        total = total + (hand[i].value or 0)
        if hand[i].rank == 'A' then
            aces = aces + 1
        end
    end

    while total > 21 and aces > 0 do
        total = total - 10
        aces = aces - 1
    end

    return total
end

local function formatCards(hand, hideFirst)
    local list = {}
    for i = 1, #hand do
        if hideFirst and i == 1 then
            list[#list + 1] = 'Hidden Card'
        else
            list[#list + 1] = cardDisplay(hand[i])
        end
    end
    return list
end

local function buildBlackjackState(session, revealDealer)
    local reveal = revealDealer == true or revealDealer == 'finished'
    return {
        bet = session.bet,
        finished = session.finished == true,
        canDouble = session.canDouble == true and revealDealer ~= 'finished',
        outcome = session.outcome,
        payout = session.payout or 0,
        message = session.message,
        playerCards = formatCards(session.playerHand, false),
        playerTotal = handTotal(session.playerHand),
        dealerCards = formatCards(session.dealerHand, not reveal),
        dealerTotal = reveal and handTotal(session.dealerHand) or nil,
        dealerHidden = not reveal
    }
end

local function settleBlackjack(player, session, outcome)
    local payout = 0

    if outcome == 'blackjack' then
        payout = math.floor(session.bet * (Config.Blackjack.blackjackPayout or 3.0))
    elseif outcome == 'win' then
        payout = math.floor(session.bet * (Config.Blackjack.winPayout or 2.25))
    elseif outcome == 'push' then
        payout = math.floor(session.bet * (Config.Blackjack.pushPayout or 1.0))
    end

    if payout > 0 then
        local ok, err = addChips(player, payout, 'HH_casino:blackjackPayout')
        if not ok then
            session.finished = true
            session.payout = 0
            session.outcome = 'error'
            session.message = err
            return session
        end
    end

    session.finished = true
    session.outcome = outcome
    session.payout = payout

    if outcome == 'blackjack' then
        session.message = ('Blackjack! Paid %s chips.'):format(payout)
    elseif outcome == 'win' then
        session.message = ('You won. Paid %s chips.'):format(payout)
    elseif outcome == 'push' then
        session.message = ('Push. Paid %s chips.'):format(payout)
    elseif outcome == 'lose' then
        session.message = 'Dealer wins this hand.'
    end

    return session
end

local function finishDealerRound(player, source)
    local session = blackjackSessions[source]
    if not session then
        return nil
    end

    while handTotal(session.dealerHand) < 17 do
        session.dealerHand[#session.dealerHand + 1] = drawCard()
    end

    local playerTotal = handTotal(session.playerHand)
    local dealerTotal = handTotal(session.dealerHand)

    if dealerTotal > 21 or playerTotal > dealerTotal then
        settleBlackjack(player, session, 'win')
    elseif playerTotal < dealerTotal then
        settleBlackjack(player, session, 'lose')
    else
        settleBlackjack(player, session, 'push')
    end

    blackjackSessions[source] = nil
    return buildBlackjackState(session, 'finished')
end

local function evaluateThreeCard(hand)
    local values = {}
    local suitCount = {}
    local rankCount = {}

    for i = 1, #hand do
        values[#values + 1] = hand[i].sort
        suitCount[hand[i].suit] = (suitCount[hand[i].suit] or 0) + 1
        rankCount[hand[i].sort] = (rankCount[hand[i].sort] or 0) + 1
    end

    table.sort(values, function(a, b) return a > b end)

    local isFlush = false
    for _, count in pairs(suitCount) do
        if count == 3 then
            isFlush = true
            break
        end
    end

    local isStraight = false
    local topStraight = values[1]
    if values[1] == 14 and values[2] == 3 and values[3] == 2 then
        isStraight = true
        topStraight = 3
    elseif values[1] == values[2] + 1 and values[2] == values[3] + 1 then
        isStraight = true
    end

    local pairValue = nil
    local tripsValue = nil
    for rank, count in pairs(rankCount) do
        if count == 3 then
            tripsValue = rank
        elseif count == 2 then
            pairValue = rank
        end
    end

    if isStraight and isFlush then
        return { class = 6, values = { topStraight }, label = 'Straight Flush' }
    end
    if tripsValue then
        return { class = 5, values = { tripsValue }, label = 'Three of a Kind' }
    end
    if isStraight then
        return { class = 4, values = { topStraight }, label = 'Straight' }
    end
    if isFlush then
        return { class = 3, values = values, label = 'Flush' }
    end
    if pairValue then
        local kicker = 0
        for i = 1, #values do
            if values[i] ~= pairValue then
                kicker = values[i]
                break
            end
        end
        return { class = 2, values = { pairValue, kicker }, label = 'Pair' }
    end

    return { class = 1, values = values, label = 'High Card' }
end

local function compareThreeCardHands(playerHand, dealerHand)
    local a = evaluateThreeCard(playerHand)
    local b = evaluateThreeCard(dealerHand)

    if a.class > b.class then
        return 1, a, b
    elseif a.class < b.class then
        return -1, a, b
    end

    local size = math.max(#a.values, #b.values)
    for i = 1, size do
        local av = a.values[i] or 0
        local bv = b.values[i] or 0
        if av > bv then
            return 1, a, b
        elseif av < bv then
            return -1, a, b
        end
    end

    return 0, a, b
end


local function secondsToText(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    if seconds <= 0 then
        return 'ready now'
    end

    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)

    if hours > 0 then
        return ('%sh %sm'):format(hours, minutes)
    end

    if minutes > 0 then
        return ('%sm'):format(minutes)
    end

    return ('%ss'):format(seconds)
end

local function luckyWheelConfig()
    return Config.LuckyWheel or {}
end

local function luckyWheelMetadataKey()
    return luckyWheelConfig().metadataKey or 'hh_casino_luckywheel_last_spin'
end

local function getLuckyWheelCooldownSeconds()
    return math.max(0, math.floor((tonumber(luckyWheelConfig().cooldownMinutes) or 1440) * 60))
end

local function getLastWheelSpin(player)
    local metadata = player and player.PlayerData and player.PlayerData.metadata or {}
    return tonumber(metadata[luckyWheelMetadataKey()]) or 0
end

local function setLastWheelSpin(player, timestamp)
    if player and player.Functions and player.Functions.SetMetaData then
        player.Functions.SetMetaData(luckyWheelMetadataKey(), timestamp)
    end
end

local function getWheelCooldownRemaining(player)
    local cooldown = getLuckyWheelCooldownSeconds()
    if cooldown <= 0 then
        return 0
    end

    local lastSpin = getLastWheelSpin(player)
    if lastSpin <= 0 then
        return 0
    end

    return math.max(0, (lastSpin + cooldown) - os.time())
end

local function canCarryItem(source, item, amount)
    local ok, result = pcall(function()
        return exports['qb-inventory']:CanAddItem(source, item, amount)
    end)

    if ok then
        return result == true
    end

    return true
end

local function getWheelRewards()
    local cfg = luckyWheelConfig()
    return cfg.rewards or {}
end

local function wheelRewardLabel(reward)
    if not reward then
        return 'Mystery Prize'
    end

    if reward.label and reward.label ~= '' then
        return reward.label
    end

    local amount = math.floor(tonumber(reward.amount) or 0)
    if reward.type == 'chips' then
        return ('%s Chips'):format(amount)
    elseif reward.type == 'cash' then
        return ('$%s Cash'):format(amount)
    elseif reward.type == 'bank' then
        return ('$%s Bank'):format(amount)
    elseif reward.type == 'item' then
        return ('%sx %s'):format(math.max(1, amount), reward.item or 'Item')
    elseif reward.type == 'customEvent' then
        return 'Special Prize'
    end

    return 'No Prize'
end

local function rollWheelReward()
    local rewards = getWheelRewards()
    local totalWeight = 0
    for i = 1, #rewards do
        totalWeight = totalWeight + math.max(0, tonumber(rewards[i].weight) or 0)
    end

    if totalWeight <= 0 then
        return { label = 'No Prize', type = 'none', weight = 1 }
    end

    local roll = math.random() * totalWeight
    local current = 0.0
    for i = 1, #rewards do
        current = current + math.max(0, tonumber(rewards[i].weight) or 0)
        if roll <= current then
            return rewards[i]
        end
    end

    return rewards[#rewards]
end

local function giveWheelReward(player, reward)
    local source = player.PlayerData.source
    local rewardType = reward and reward.type or 'none'
    local amount = math.floor(tonumber(reward and reward.amount) or 0)

    if rewardType == 'chips' then
        if amount <= 0 then
            return true, 'Wheel landed on chips, but the amount was invalid.'
        end

        local ok, err = addChips(player, amount, 'HH_casino:luckyWheelChips')
        if not ok then
            return false, err
        end
        return true, ('Lucky Wheel paid %s chips.'):format(amount)
    end

    if rewardType == 'cash' or rewardType == 'bank' then
        if amount <= 0 then
            return true, 'Wheel landed on money, but the amount was invalid.'
        end

        player.Functions.AddMoney(rewardType, amount, 'HH_casino:luckyWheelMoney')
        return true, ('Lucky Wheel paid $%s %s.'):format(amount, rewardType)
    end

    if rewardType == 'item' then
        local item = reward.item
        amount = math.max(1, amount)
        if not item or item == '' then
            return false, 'Lucky Wheel item reward is missing an item name.'
        end

        if not canCarryItem(source, item, amount) then
            return false, 'Not enough inventory space for the Lucky Wheel prize.'
        end

        if not player.Functions.AddItem(item, amount, false, false, 'HH_casino:luckyWheelItem') then
            return false, 'Unable to give Lucky Wheel item prize.'
        end

        return true, ('Lucky Wheel gave %sx %s.'):format(amount, item)
    end

    if rewardType == 'customEvent' then
        if reward.event and reward.event ~= '' then
            TriggerEvent(reward.event, source, reward)
            return true, ('Lucky Wheel prize triggered: %s.'):format(wheelRewardLabel(reward))
        end
        return false, 'Lucky Wheel custom event reward is missing an event name.'
    end

    return true, 'The wheel landed on nothing this time.'
end

local function rollSlotSymbol()
    local totalWeight = 0
    for i = 1, #Config.Slots.symbols do
        totalWeight = totalWeight + (Config.Slots.symbols[i].weight or 1)
    end

    local roll = math.random(1, totalWeight)
    local current = 0

    for i = 1, #Config.Slots.symbols do
        current = current + (Config.Slots.symbols[i].weight or 1)
        if roll <= current then
            return Config.Slots.symbols[i]
        end
    end

    return Config.Slots.symbols[#Config.Slots.symbols]
end

local function getHorseById(id)
    for i = 1, #Config.HorseRacing.horses do
        if Config.HorseRacing.horses[i].id == id then
            return Config.HorseRacing.horses[i]
        end
    end
    return nil
end

local function drawWeightedHorse(pool)
    local total = 0.0
    for i = 1, #pool do
        local chance = (1 / math.max(1, tonumber(pool[i].odds) or 1))
        if pool[i].selected then
            chance = chance * math.max(1.0, tonumber(Config.HorseRacing.selectedHorseLuck) or 1.0)
        end
        total = total + chance
    end

    local roll = math.random() * total
    local current = 0.0

    for i = 1, #pool do
        local chance = (1 / math.max(1, tonumber(pool[i].odds) or 1))
        if pool[i].selected then
            chance = chance * math.max(1.0, tonumber(Config.HorseRacing.selectedHorseLuck) or 1.0)
        end
        current = current + chance
        if roll <= current then
            local picked = pool[i]
            table.remove(pool, i)
            return picked
        end
    end

    return table.remove(pool, #pool)
end

local function runHorseRace(selectedHorseId, bet)
    local pool = {}
    for i = 1, #Config.HorseRacing.horses do
        pool[#pool + 1] = {
            id = Config.HorseRacing.horses[i].id,
            number = Config.HorseRacing.horses[i].number,
            name = Config.HorseRacing.horses[i].name,
            odds = Config.HorseRacing.horses[i].odds,
            accent = Config.HorseRacing.horses[i].accent,
            selected = Config.HorseRacing.horses[i].id == selectedHorseId
        }
    end

    local finishOrder = {}
    while #pool > 0 do
        finishOrder[#finishOrder + 1] = drawWeightedHorse(pool)
    end

    local selectedPlacement = nil
    local payout = 0
    local lanes = {}

    local baseDuration = math.max(9000, tonumber(Config.HorseRacing.raceDurationMs) or 15000)
    local spread = math.max(1200, tonumber(Config.HorseRacing.finishSpreadMs) or 2500)
    local step = math.floor(spread / math.max(1, #finishOrder - 1))

    for placement = 1, #finishOrder do
        local horse = finishOrder[placement]

        lanes[#lanes + 1] = {
            id = horse.id,
            number = horse.number,
            name = horse.name,
            odds = horse.odds,
            accent = horse.accent,
            placement = placement,
            finishTimeMs = baseDuration + ((placement - 1) * step) + math.random(0, 450)
        }

        if horse.id == selectedHorseId then
            selectedPlacement = placement
            if placement == 1 then
                payout = math.floor(bet * math.max(1, tonumber(horse.odds) or 1) * math.max(1.0, tonumber(Config.HorseRacing.payoutMultiplier) or 1.0))
            end
        end
    end

    table.sort(lanes, function(a, b)
        return (a.number or 0) < (b.number or 0)
    end)

    local winner = finishOrder[1]
    local selectedHorse = getHorseById(selectedHorseId)
    local selectedName = selectedHorse and selectedHorse.name or 'Your horse'
    local message

    if payout > 0 then
        message = ('%s won. You cashed %s chips.'):format(winner.name, payout)
    else
        message = ('%s won. %s finished #%s.'):format(winner.name, selectedName, selectedPlacement or '?')
    end

    return {
        message = message,
        payout = payout,
        bet = bet,
        winner = winner.id,
        winnerName = winner.name,
        selectedHorse = selectedHorseId,
        selectedHorseName = selectedName,
        selectedPlacement = selectedPlacement,
        horses = lanes
    }
end

QBCore.Functions.CreateCallback('HH_casino:server:GetChipCount', function(source, cb)
    local player = getPlayer(source)
    cb(player and getChipAmount(player) or 0)
end)

QBCore.Functions.CreateCallback('HH_casino:server:CashierExchange', function(source, cb, action, amount, payType)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    if Config.Cashier and Config.Cashier.enabled == false then
        cb({ ok = false, message = 'The cashier is closed right now.' })
        return
    end

    local chips = math.floor(tonumber(amount) or 0)
    if chips <= 0 then
        cb({ ok = false, message = 'Enter a valid chip amount.' })
        return
    end

    local maxTransaction = getMaxCashierTransaction()
    if chips > maxTransaction then
        cb({ ok = false, message = ('Max cashier transaction is %s chips.'):format(maxTransaction) })
        return
    end

    local label = chipLabel()

    if action == 'buy' then
        local account = payType == 'bank' and 'bank' or 'cash'
        local buyAccounts = cashierConfig().buyAccounts or { cash = true, bank = true }
        if buyAccounts[account] == false then
            cb({ ok = false, message = ('Buying with %s is disabled.'):format(account) })
            return
        end

        local totalPrice = math.floor(chips * getBuyRate())
        if totalPrice <= 0 then
            cb({ ok = false, message = 'Chip buy rate is not configured correctly.' })
            return
        end

        if not virtualChipsEnabled() and not canCarryChips(source, chips) then
            cb({ ok = false, message = 'Not enough inventory space for chips.' })
            return
        end

        if not player.Functions.RemoveMoney(account, totalPrice, 'HH_casino:buyChips') then
            cb({ ok = false, message = ('Not enough %s.'):format(account) })
            return
        end

        local added, err = addChips(player, chips, 'HH_casino:buyChips')
        if not added then
            player.Functions.AddMoney(account, totalPrice, 'HH_casino:buyRefund')
            cb({ ok = false, message = err or 'Unable to give chips.' })
            return
        end

        cb({
            ok = true,
            chips = getChipAmount(player),
            message = ('Purchased %s %s for $%s.'):format(chips, label, totalPrice)
        })
        return
    end

    if action == 'sell' then
        local removed, err = removeChips(player, chips, 'HH_casino:sellChips')
        if not removed then
            cb({ ok = false, message = err or ('You do not have enough %s.'):format(label) })
            return
        end

        local sellAccount = cashierConfig().sellAccount or 'cash'
        if sellAccount ~= 'bank' then
            sellAccount = 'cash'
        end

        local payout = math.floor(chips * getSellRate())
        if payout > 0 then
            player.Functions.AddMoney(sellAccount, payout, 'HH_casino:sellChips')
        end

        cb({
            ok = true,
            chips = getChipAmount(player),
            message = ('Sold %s %s for $%s %s.'):format(chips, label, payout, sellAccount)
        })
        return
    end

    cb({ ok = false, message = 'Invalid cashier action.' })
end)


QBCore.Functions.CreateCallback('HH_casino:server:GetLuckyWheelStatus', function(source, cb)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, enabled = false, canSpin = false, message = 'Player not found.' })
        return
    end

    if not Config.LuckyWheel or Config.LuckyWheel.enabled == false then
        cb({ ok = false, enabled = false, canSpin = false, message = 'The Lucky Wheel is closed right now.' })
        return
    end

    local remaining = getWheelCooldownRemaining(player)
    cb({
        ok = true,
        enabled = true,
        canSpin = remaining <= 0,
        cooldownRemaining = remaining,
        cooldownText = secondsToText(remaining),
        spinCostChips = math.max(0, math.floor(tonumber(Config.LuckyWheel.spinCostChips) or 0)),
        chips = getChipAmount(player)
    })
end)

QBCore.Functions.CreateCallback('HH_casino:server:SpinLuckyWheel', function(source, cb)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    if not Config.LuckyWheel or Config.LuckyWheel.enabled == false then
        cb({ ok = false, message = 'The Lucky Wheel is closed right now.' })
        return
    end

    local remaining = getWheelCooldownRemaining(player)
    if remaining > 0 then
        cb({ ok = false, cooldownRemaining = remaining, message = ('Lucky Wheel is cooling down. Try again in %s.'):format(secondsToText(remaining)) })
        return
    end

    local cost = math.max(0, math.floor(tonumber(Config.LuckyWheel.spinCostChips) or 0))
    if cost > 0 then
        local removed, removeErr = removeChips(player, cost, 'HH_casino:luckyWheelCost')
        if not removed then
            cb({ ok = false, message = removeErr or ('You need %s chips to spin.'):format(cost) })
            return
        end
    end

    local reward = rollWheelReward()
    local rewardLabel = wheelRewardLabel(reward)
    local ok, rewardMessage = giveWheelReward(player, reward)
    if not ok then
        if cost > 0 then
            addChips(player, cost, 'HH_casino:luckyWheelCostRefund')
        end
        cb({ ok = false, message = rewardMessage or 'Unable to give Lucky Wheel prize.' })
        return
    end

    setLastWheelSpin(player, os.time())
    local nextRemaining = getWheelCooldownRemaining(player)

    cb({
        ok = true,
        reward = reward,
        rewardLabel = rewardLabel,
        rewardType = reward and reward.type or 'none',
        chips = getChipAmount(player),
        cooldownRemaining = nextRemaining,
        cooldownText = secondsToText(nextRemaining),
        message = ('Lucky Wheel landed on %s. %s'):format(rewardLabel, rewardMessage or '')
    })
end)

QBCore.Functions.CreateCallback('HH_casino:server:PlaySlots', function(source, cb, amount)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    local bet, err = sanitizeBet(amount, Config.Slots.minBet, Config.Slots.maxBet)
    if not bet then
        cb({ ok = false, message = err })
        return
    end

    local removed, removeErr = removeChips(player, bet, 'HH_casino:slotsBet')
    if not removed then
        cb({ ok = false, message = removeErr })
        return
    end

    local a = rollSlotSymbol()
    local b = rollSlotSymbol()
    local c = rollSlotSymbol()

    local payout = 0
    if a.id == b.id and b.id == c.id then
        payout = bet * (a.triple or 2)
    elseif a.id == b.id or b.id == c.id or a.id == c.id then
        payout = math.floor(bet * (Config.Slots.twoMatchMultiplier or 3))
    elseif Config.Slots.luckySevenMissRefund == true and (a.id == 'seven' or b.id == 'seven' or c.id == 'seven') then
        payout = bet
    end

    if payout > 0 then
        local added, addErr = addChips(player, payout, 'HH_casino:slotsPayout')
        if not added then
            cb({ ok = false, message = addErr })
            return
        end
    end

    cb({
        ok = true,
        payout = payout,
        symbols = { a.label, b.label, c.label },
        message = payout > 0 and ('Machine paid %s chips.'):format(payout) or 'No payout this spin.'
    })
end)

QBCore.Functions.CreateCallback('HH_casino:server:PlayThreeCardPoker', function(source, cb, amount)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    local bet, err = sanitizeBet(amount, Config.ThreeCardPoker.minBet, Config.ThreeCardPoker.maxBet)
    if not bet then
        cb({ ok = false, message = err })
        return
    end

    local removed, removeErr = removeChips(player, bet, 'HH_casino:threeCardBet')
    if not removed then
        cb({ ok = false, message = removeErr })
        return
    end

    local playerHand = { drawCard(), drawCard(), drawCard() }
    local dealerHand = { drawCard(), drawCard(), drawCard() }

    local compare, playerEval, dealerEval = compareThreeCardHands(playerHand, dealerHand)
    local payout = 0
    local outcome = 'lose'
    local message

    if compare > 0 then
        local basePayout = bet * (Config.ThreeCardPoker.winPayout or 2.25)
        local rankBonus = 0
        if Config.ThreeCardPoker.rankWinBonus and Config.ThreeCardPoker.rankWinBonus[playerEval.label] then
            rankBonus = bet * tonumber(Config.ThreeCardPoker.rankWinBonus[playerEval.label])
        end

        payout = math.floor(basePayout + rankBonus)
        outcome = 'win'
        if rankBonus > 0 then
            message = ('You won with %s. Bonus hand paid %s chips.'):format(playerEval.label, payout)
        else
            message = ('You won with %s. Paid %s chips.'):format(playerEval.label, payout)
        end
    elseif compare == 0 then
        payout = math.floor(bet * (Config.ThreeCardPoker.pushPayout or 1.0))
        outcome = 'push'
        message = ('Push. Paid %s chips.'):format(payout)
    else
        local consolation = 0
        if playerEval.class >= 2 and (Config.ThreeCardPoker.consolationPairOrBetter or 0) > 0 then
            consolation = math.floor(bet * tonumber(Config.ThreeCardPoker.consolationPairOrBetter))
        end

        if consolation > 0 then
            payout = consolation
            outcome = 'consolation'
            message = ('Dealer won with %s, but your %s returned %s chips.'):format(dealerEval.label, playerEval.label, payout)
        else
            message = ('Dealer won with %s.'):format(dealerEval.label)
        end
    end

    if payout > 0 then
        local added, addErr = addChips(player, payout, 'HH_casino:threeCardPayout')
        if not added then
            cb({ ok = false, message = addErr })
            return
        end
    end

    local function listCards(hand)
        local list = {}
        for i = 1, #hand do
            list[#list + 1] = cardDisplay(hand[i])
        end
        return list
    end

    cb({
        ok = true,
        outcome = outcome,
        payout = payout,
        message = message,
        playerRank = playerEval.label,
        dealerRank = dealerEval.label,
        playerCards = listCards(playerHand),
        dealerCards = listCards(dealerHand)
    })
end)

QBCore.Functions.CreateCallback('HH_casino:server:GetBlackjackState', function(source, cb)
    local session = blackjackSessions[source]
    cb(session and buildBlackjackState(session, false) or nil)
end)

QBCore.Functions.CreateCallback('HH_casino:server:StartBlackjack', function(source, cb, amount)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    if blackjackSessions[source] then
        cb({ ok = false, message = 'Finish the current hand first.' })
        return
    end

    local bet, err = sanitizeBet(amount, Config.Blackjack.minBet, Config.Blackjack.maxBet)
    if not bet then
        cb({ ok = false, message = err })
        return
    end

    local removed, removeErr = removeChips(player, bet, 'HH_casino:blackjackBet')
    if not removed then
        cb({ ok = false, message = removeErr })
        return
    end

    local session = {
        bet = bet,
        playerHand = { drawCard(), drawCard() },
        dealerHand = { drawCard(), drawCard() },
        canDouble = true,
        finished = false
    }

    local playerTotal = handTotal(session.playerHand)
    local dealerTotal = handTotal(session.dealerHand)

    if playerTotal == 21 and dealerTotal == 21 then
        settleBlackjack(player, session, 'push')
        cb({ ok = true, state = buildBlackjackState(session, 'finished') })
        return
    end

    if playerTotal == 21 then
        settleBlackjack(player, session, 'blackjack')
        cb({ ok = true, state = buildBlackjackState(session, 'finished') })
        return
    end

    if dealerTotal == 21 then
        settleBlackjack(player, session, 'lose')
        cb({ ok = true, state = buildBlackjackState(session, 'finished') })
        return
    end

    blackjackSessions[source] = session
    cb({ ok = true, state = buildBlackjackState(session, false) })
end)

QBCore.Functions.CreateCallback('HH_casino:server:BlackjackAction', function(source, cb, action)
    local player = getPlayer(source)
    local session = blackjackSessions[source]
    if not player or not session then
        cb({ ok = false, message = 'No active blackjack hand.' })
        return
    end

    if action == 'hit' then
        session.playerHand[#session.playerHand + 1] = drawCard()
        session.canDouble = false

        if handTotal(session.playerHand) > 21 then
            settleBlackjack(player, session, 'lose')
            blackjackSessions[source] = nil
            cb({ ok = true, state = buildBlackjackState(session, 'finished') })
            return
        end

        cb({ ok = true, state = buildBlackjackState(session, false) })
        return
    end

    if action == 'double' then
        if not session.canDouble then
            cb({ ok = false, message = 'You can only double right after deal.' })
            return
        end

        local removed, removeErr = removeChips(player, session.bet, 'HH_casino:blackjackDouble')
        if not removed then
            cb({ ok = false, message = removeErr })
            return
        end

        session.bet = session.bet * 2
        session.canDouble = false
        session.playerHand[#session.playerHand + 1] = drawCard()

        if handTotal(session.playerHand) > 21 then
            settleBlackjack(player, session, 'lose')
            blackjackSessions[source] = nil
            cb({ ok = true, state = buildBlackjackState(session, 'finished') })
            return
        end

        cb({ ok = true, state = finishDealerRound(player, source) })
        return
    end

    if action == 'stand' then
        cb({ ok = true, state = finishDealerRound(player, source) })
        return
    end

    cb({ ok = false, message = 'Unknown blackjack action.' })
end)

QBCore.Functions.CreateCallback('HH_casino:server:RunHorseRace', function(source, cb, horseId, amount)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    local horse = getHorseById(horseId)
    if not horse then
        cb({ ok = false, message = 'Invalid horse selected.' })
        return
    end

    local bet, err = sanitizeBet(amount, Config.HorseRacing.minBet, Config.HorseRacing.maxBet)
    if not bet then
        cb({ ok = false, message = err })
        return
    end

    local removed, removeErr = removeChips(player, bet, 'HH_casino:horseBet')
    if not removed then
        cb({ ok = false, message = removeErr })
        return
    end

    local race = runHorseRace(horseId, bet)

    if race.payout > 0 then
        local added, addErr = addChips(player, race.payout, 'HH_casino:horsePayout')
        if not added then
            addChips(player, bet, 'HH_casino:horseRefund')
            cb({ ok = false, message = addErr })
            return
        end
    end

    race.chips = getChipAmount(player)

    cb({
        ok = true,
        chips = race.chips,
        message = race.message,
        race = race
    })
end)

QBCore.Functions.CreateCallback('HH_casino:server:BuyBarItem', function(source, cb, itemName)
    local player = getPlayer(source)
    if not player then
        cb({ ok = false, message = 'Player not found.' })
        return
    end

    local selected = nil
    for i = 1, #Config.Bar.items do
        if Config.Bar.items[i].item == itemName then
            selected = Config.Bar.items[i]
            break
        end
    end

    if not selected then
        cb({ ok = false, message = 'That drink is unavailable.' })
        return
    end

    if not exports['qb-inventory']:CanAddItem(source, selected.item, 1) then
        cb({ ok = false, message = 'Not enough inventory space.' })
        return
    end

    local account = Config.Bar.account or 'cash'
    if not player.Functions.RemoveMoney(account, selected.price, 'HH_casino:barPurchase') then
        cb({ ok = false, message = ('Not enough %s for that order.'):format(account) })
        return
    end

    if not player.Functions.AddItem(selected.item, 1, false, false, 'HH_casino:barPurchase') then
        player.Functions.AddMoney(account, selected.price, 'HH_casino:barRefund')
        cb({ ok = false, message = 'Unable to hand over the drink.' })
        return
    end

    cb({ ok = true, message = ('Purchased %s for $%s.'):format(selected.label, selected.price) })
end)

AddEventHandler('playerDropped', function()
    dbg(('playerDropped cleanup for source %s'):format(source))
    blackjackSessions[source] = nil
end)
