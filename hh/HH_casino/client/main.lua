local QBCore = exports['qb-core']:GetCoreObject()

local spawnedPeds = {}
local targetedEntities = {}
local registeredModelTargets = {}
local casinoBlip = nil
local blipWatchRunning = false
local pedsReady = false
local horseUiOpen = false

local function dbg(message)
    if Config.Debug then
        print(('[HH_casino][client] %s'):format(message))
    end
end

local function removeCasinoBlip()
    if casinoBlip and DoesBlipExist(casinoBlip) then
        RemoveBlip(casinoBlip)
    end
    casinoBlip = nil
end

local function createBlip(force)
    if not Config.Blip or Config.Blip.enabled == false then
        removeCasinoBlip()
        return nil
    end

    if casinoBlip and DoesBlipExist(casinoBlip) and not force then
        return casinoBlip
    end

    removeCasinoBlip()

    local coords = Config.Blip.coords or vector3(923.2289, 47.3113, 81.1063)
    casinoBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(casinoBlip, Config.Blip.sprite or 617)
    SetBlipDisplay(casinoBlip, Config.Blip.display or 4)
    SetBlipScale(casinoBlip, Config.Blip.scale or 0.8)
    SetBlipColour(casinoBlip, Config.Blip.colour or 5)
    SetBlipAsShortRange(casinoBlip, Config.Blip.shortRange == true)

    if Config.Blip.category then
        SetBlipCategory(casinoBlip, Config.Blip.category)
    end

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(Config.Blip.label or 'Diamond Casino')
    EndTextCommandSetBlipName(casinoBlip)

    dbg(('Casino blip created at %.2f %.2f %.2f'):format(coords.x, coords.y, coords.z))
    return casinoBlip
end

local function startBlipWatchdog()
    if blipWatchRunning or not Config.Blip or Config.Blip.enabled == false then
        return
    end

    blipWatchRunning = true
    CreateThread(function()
        local interval = (Config.Blip.watchdogSeconds or 30) * 1000
        if interval < 5000 then
            interval = 5000
        end

        while blipWatchRunning do
            if Config.Blip and Config.Blip.enabled ~= false then
                if not casinoBlip or not DoesBlipExist(casinoBlip) then
                    dbg('Casino blip missing; recreating.')
                    createBlip(true)
                end
            end
            Wait(interval)
        end
    end)
end

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    RequestModel(hash)
    while not HasModelLoaded(hash) do
        Wait(0)
    end
    return hash
end

local function callbackAwait(name, ...)
    local promiseObj = promise.new()
    QBCore.Functions.TriggerCallback(name, function(result)
        promiseObj:resolve(result)
    end, ...)
    return Citizen.Await(promiseObj)
end

local function getChipCount()
    return callbackAwait('HH_casino:server:GetChipCount') or 0
end

local function askAmount(title, submitText, defaultAmount, minAmount, maxAmount)
    defaultAmount = math.floor(tonumber(defaultAmount) or 0)
    minAmount = math.floor(tonumber(minAmount) or 1)
    maxAmount = math.floor(tonumber(maxAmount) or 0)

    if defaultAmount <= 0 and minAmount > 0 then
        defaultAmount = minAmount
    end

    local amountText = 'Amount'
    if minAmount > 0 and maxAmount > 0 then
        amountText = ('Amount (%s - %s chips)'):format(minAmount, maxAmount)
    elseif minAmount > 0 then
        amountText = ('Amount (minimum %s chips)'):format(minAmount)
    end

    local result = exports['qb-input']:ShowInput({
        header = title or 'Enter Amount',
        submitText = submitText or 'Confirm',
        inputs = {
            {
                text = amountText,
                name = 'amount',
                type = 'number',
                isRequired = true,
                default = defaultAmount > 0 and tostring(defaultAmount) or nil,
                min = minAmount > 0 and minAmount or nil,
                max = maxAmount > 0 and maxAmount or nil
            }
        }
    })

    if not result or not result.amount then
        return nil
    end

    local amount = math.floor(tonumber(result.amount) or 0)
    if amount <= 0 then
        return nil
    end

    if minAmount > 0 and amount < minAmount then
        QBCore.Functions.Notify(('Minimum bet is %s chips.'):format(minAmount), 'error')
        return nil
    end

    if maxAmount > 0 and amount > maxAmount then
        QBCore.Functions.Notify(('Maximum bet is %s chips.'):format(maxAmount), 'error')
        return nil
    end

    return amount
end

local function askBetAmount(title, submitText, limits)
    limits = limits or {}
    local minBet = math.floor(tonumber(limits.minBet) or 1)
    local maxBet = math.floor(tonumber(limits.maxBet) or 0)
    return askAmount(title, submitText, minBet, minBet, maxBet)
end

local function forceCloseHorseUi()
    if horseUiOpen then
        dbg('forceCloseHorseUi called')
    end

    horseUiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'closeHorseRacing' })
end

local function openHorseUi()
    if horseUiOpen then
        dbg('openHorseUi skipped - already open')
        return
    end

    local horses = {}
    for i = 1, #Config.HorseRacing.horses do
        local horse = Config.HorseRacing.horses[i]
        horses[#horses + 1] = {
            id = horse.id,
            number = horse.number,
            name = horse.name,
            odds = horse.odds,
            accent = horse.accent
        }
    end

    horseUiOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openHorseRacing',
        data = {
            chips = getChipCount(),
            minBet = Config.HorseRacing.minBet,
            maxBet = Config.HorseRacing.maxBet,
            horses = horses
        }
    })
end

local openCashierMenu
local openSlotsMenu
local openBarMenu
local openThreeCardMenu
local openBlackjackMenu
local openRouletteMenu
local openLuckyWheelMenu
local showBlackjackState

local function cashierConfig()
    return Config.Cashier or {}
end

local function chipLabel()
    return cashierConfig().chipLabel or 'Poker Chips'
end

local function moneyText(amount)
    amount = math.floor(tonumber(amount) or 0)
    return ('$%s'):format(amount)
end

local function getCashierBundles()
    local bundles = cashierConfig().bundles or Config.DefaultChipBundles or { 100, 500, 1000, 5000 }
    return bundles
end

local function openCashierTradeMenu(action, account)
    local chips = getChipCount()
    local label = chipLabel()
    local menu = {
        { header = ('Casino Cashier | %s: %s'):format(label, chips), isMenuHeader = true }
    }

    for i = 1, #getCashierBundles() do
        local bundle = tonumber(getCashierBundles()[i]) or 0
        if bundle > 0 then
            local title = action == 'buy' and ('Buy %s %s'):format(bundle, label) or ('Sell %s %s'):format(bundle, label)
            local text

            if action == 'buy' then
                text = ('%s from %s'):format(moneyText(bundle * Config.ChipPrice), account)
            else
                text = ('%s %s back'):format(moneyText(bundle * Config.CashierSellRate), cashierConfig().sellAccount or 'cash')
            end

            menu[#menu + 1] = {
                header = title,
                txt = text,
                params = {
                    isAction = true,
                    event = function()
                        local result = callbackAwait('HH_casino:server:CashierExchange', action, bundle, account)
                        QBCore.Functions.Notify(result.message or 'Transaction completed.', result.ok and 'success' or 'error')
                        openCashierMenu()
                    end
                }
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Custom Amount',
        txt = ('Enter any %s amount'):format(label),
        params = {
            isAction = true,
            event = function()
                local inputTitle = action == 'buy' and ('Buy %s with %s'):format(label, account) or ('Sell %s'):format(label)
                local amount = askAmount(inputTitle, action == 'buy' and 'Buy' or 'Sell')
                if not amount then
                    openCashierTradeMenu(action, account)
                    return
                end

                local result = callbackAwait('HH_casino:server:CashierExchange', action, amount, account)
                QBCore.Functions.Notify(result.message or 'Transaction completed.', result.ok and 'success' or 'error')
                openCashierMenu()
            end
        }
    }

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to cashier options',
        params = {
            isAction = true,
            event = function()
                openCashierMenu()
            end
        }
    }

    exports['qb-menu']:openMenu(menu)
end

openCashierMenu = function()
    if Config.Cashier and Config.Cashier.enabled == false then
        QBCore.Functions.Notify('The cashier is closed right now.', 'error')
        return
    end

    local chips = getChipCount()
    local label = chipLabel()
    local menu = {
        { header = ('Casino Cashier | %s: %s'):format(label, chips), isMenuHeader = true }
    }

    if not Config.Cashier or not Config.Cashier.buyAccounts or Config.Cashier.buyAccounts.cash ~= false then
        menu[#menu + 1] = {
            header = ('Buy %s With Cash'):format(label),
            txt = ('Exchange cash for %s'):format(label),
            params = { isAction = true, event = function() openCashierTradeMenu('buy', 'cash') end }
        }
    end

    if not Config.Cashier or not Config.Cashier.buyAccounts or Config.Cashier.buyAccounts.bank ~= false then
        menu[#menu + 1] = {
            header = ('Buy %s With Bank'):format(label),
            txt = ('Exchange bank money for %s'):format(label),
            params = { isAction = true, event = function() openCashierTradeMenu('buy', 'bank') end }
        }
    end

    menu[#menu + 1] = {
        header = ('Sell %s'):format(label),
        txt = ('Cash out to %s'):format((Config.Cashier and Config.Cashier.sellAccount) or 'cash'),
        params = { isAction = true, event = function() openCashierTradeMenu('sell', (Config.Cashier and Config.Cashier.sellAccount) or 'cash') end }
    }

    menu[#menu + 1] = { header = 'Close', txt = 'Leave counter', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

openBarMenu = function()
    local menu = {
        { header = 'Casino Bar', txt = 'Order a drink', isMenuHeader = true }
    }

    for i = 1, #Config.Bar.items do
        local item = Config.Bar.items[i]
        menu[#menu + 1] = {
            header = item.label,
            txt = ('$%s (%s)'):format(item.price, Config.Bar.account),
            params = {
                isAction = true,
                event = function()
                    local result = callbackAwait('HH_casino:server:BuyBarItem', item.item)
                    QBCore.Functions.Notify(result.message or 'Order complete.', result.ok and 'success' or 'error')
                    openBarMenu()
                end
            }
        }
    end

    menu[#menu + 1] = { header = 'Close', txt = 'Step away', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

openSlotsMenu = function()
    local chips = getChipCount()
    exports['qb-menu']:openMenu({
        { header = ('Slot Machine | Chips: %s'):format(chips), txt = ('Min %s | Max %s'):format(Config.Slots.minBet, Config.Slots.maxBet), isMenuHeader = true },
        {
            header = 'Spin',
            txt = 'Enter your bet and spin',
            params = {
                isAction = true,
                event = function()
                    local amount = askBetAmount('Slot Machine Bet', 'Spin', Config.Slots)
                    if not amount then
                        openSlotsMenu()
                        return
                    end

                    local result = callbackAwait('HH_casino:server:PlaySlots', amount)
                    if not result or not result.ok then
                        QBCore.Functions.Notify(result and result.message or 'Unable to spin right now.', 'error')
                        openSlotsMenu()
                        return
                    end

                    exports['qb-menu']:openMenu({
                        { header = 'Slots Result', txt = table.concat(result.symbols or {}, ' | '), isMenuHeader = true },
                        { header = 'Outcome', txt = result.message or 'Spin complete.', isMenuHeader = true },
                        { header = 'Spin Again', txt = 'Try another bet', params = { isAction = true, event = function() openSlotsMenu() end } },
                        { header = 'Close', txt = 'Leave machine', params = { event = 'qb-menu:client:closeMenu' } }
                    })
                end
            }
        },
        { header = 'Close', txt = 'Leave machine', params = { event = 'qb-menu:client:closeMenu' } }
    })
end

local function joinCards(cards)
    if not cards or #cards == 0 then
        return 'No cards shown'
    end

    return table.concat(cards, '   ')
end

local function totalText(label, total)
    if total == nil then
        return label .. ': ?'
    end

    return ('%s: %s'):format(label, total)
end

openThreeCardMenu = function()
    local chips = getChipCount()
    exports['qb-menu']:openMenu({
        { header = ('Three Card Poker | Chips: %s'):format(chips), txt = ('Min %s | Max %s'):format(Config.ThreeCardPoker.minBet, Config.ThreeCardPoker.maxBet), isMenuHeader = true },
        {
            header = 'Play Hand',
            txt = 'Deal a hand versus dealer',
            params = {
                isAction = true,
                event = function()
                    local amount = askBetAmount('Three Card Poker Bet', 'Deal', Config.ThreeCardPoker)
                    if not amount then
                        openThreeCardMenu()
                        return
                    end

                    local result = callbackAwait('HH_casino:server:PlayThreeCardPoker', amount)
                    if not result or not result.ok then
                        QBCore.Functions.Notify(result and result.message or 'Unable to play hand.', 'error')
                        openThreeCardMenu()
                        return
                    end

                    exports['qb-menu']:openMenu({
                        { header = ('Three Card Poker | Paid %s chips'):format(result.payout or 0), txt = result.message or 'Hand complete.', isMenuHeader = true },
                        { header = ('Your Hand | %s'):format(result.playerRank or ''), txt = joinCards(result.playerCards or {}), isMenuHeader = true },
                        { header = ('Dealer Hand | %s'):format(result.dealerRank or ''), txt = joinCards(result.dealerCards or {}), isMenuHeader = true },
                        { header = 'Play Again', txt = 'Deal another hand', params = { isAction = true, event = function() openThreeCardMenu() end } },
                        { header = 'Close', txt = 'Leave table', params = { event = 'qb-menu:client:closeMenu' } }
                    })
                end
            }
        },
        { header = 'Close', txt = 'Leave table', params = { event = 'qb-menu:client:closeMenu' } }
    })
end

showBlackjackState = function(state)
    local dealerCards = joinCards(state.dealerCards or {})
    local playerCards = joinCards(state.playerCards or {})
    local dealerHeader = state.dealerHidden and 'Dealer Hand | 1 card hidden' or totalText('Dealer Total', state.dealerTotal)
    local menu = {
        { header = ('Blackjack | Bet %s'):format(state.bet or 0), txt = state.finished and (state.message or 'Hand complete.') or 'Read your total, then Hit or Stand.', isMenuHeader = true },
        { header = dealerHeader, txt = dealerCards, isMenuHeader = true },
        { header = totalText('Your Total', state.playerTotal), txt = playerCards, isMenuHeader = true }
    }

    if state.finished then
        menu[#menu + 1] = { header = ('Result | Paid %s chips'):format(state.payout or 0), txt = state.message or 'Hand complete.', isMenuHeader = true }
        menu[#menu + 1] = {
            header = 'Play Again',
            txt = 'Start new hand',
            params = { isAction = true, event = function() openBlackjackMenu() end }
        }
    else
        menu[#menu + 1] = {
            header = 'Hit',
            txt = ('Draw another card | Your total: %s'):format(state.playerTotal or '?'),
            params = {
                isAction = true,
                event = function()
                    local result = callbackAwait('HH_casino:server:BlackjackAction', 'hit')
                    if not result or not result.ok then
                        QBCore.Functions.Notify(result and result.message or 'Unable to hit.', 'error')
                        openBlackjackMenu()
                        return
                    end
                    showBlackjackState(result.state)
                end
            }
        }
        menu[#menu + 1] = {
            header = 'Stand',
            txt = 'Keep your cards and let dealer play',
            params = {
                isAction = true,
                event = function()
                    local result = callbackAwait('HH_casino:server:BlackjackAction', 'stand')
                    if not result or not result.ok then
                        QBCore.Functions.Notify(result and result.message or 'Unable to stand.', 'error')
                        openBlackjackMenu()
                        return
                    end
                    showBlackjackState(result.state)
                end
            }
        }
        if state.canDouble then
            menu[#menu + 1] = {
                header = 'Double Down',
                txt = ('Double to %s chips, draw once, then stand'):format((state.bet or 0) * 2),
                params = {
                    isAction = true,
                    event = function()
                        local result = callbackAwait('HH_casino:server:BlackjackAction', 'double')
                        if not result or not result.ok then
                            QBCore.Functions.Notify(result and result.message or 'Unable to double.', 'error')
                            openBlackjackMenu()
                            return
                        end
                        showBlackjackState(result.state)
                    end
                }
            }
        end
    end

    menu[#menu + 1] = { header = 'Close', txt = 'Leave table', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

openBlackjackMenu = function()
    local chips = getChipCount()
    local state = callbackAwait('HH_casino:server:GetBlackjackState')
    if state then
        showBlackjackState(state)
        return
    end

    exports['qb-menu']:openMenu({
        { header = ('Blackjack | Chips: %s'):format(chips), txt = ('Min %s | Max %s'):format(Config.Blackjack.minBet, Config.Blackjack.maxBet), isMenuHeader = true },
        {
            header = 'Start Hand',
            txt = 'Place a bet and deal',
            params = {
                isAction = true,
                event = function()
                    local amount = askBetAmount('Blackjack Bet', 'Deal', Config.Blackjack)
                    if not amount then
                        openBlackjackMenu()
                        return
                    end

                    local result = callbackAwait('HH_casino:server:StartBlackjack', amount)
                    if not result or not result.ok then
                        QBCore.Functions.Notify(result and result.message or 'Unable to deal hand.', 'error')
                        openBlackjackMenu()
                        return
                    end
                    showBlackjackState(result.state)
                end
            }
        },
        { header = 'Close', txt = 'Leave table', params = { event = 'qb-menu:client:closeMenu' } }
    })
end


local function formatSeconds(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    if seconds <= 0 then
        return 'Ready now'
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

local function finishLuckyWheelSpin()
    local result = callbackAwait('HH_casino:server:SpinLuckyWheel')
    if not result or not result.ok then
        QBCore.Functions.Notify(result and result.message or 'Unable to spin the wheel right now.', 'error')
        openLuckyWheelMenu()
        return
    end

    exports['qb-menu']:openMenu({
        { header = 'Lucky Wheel Result', txt = result.message or 'Spin complete.', isMenuHeader = true },
        { header = 'Prize', txt = result.rewardLabel or 'Mystery Prize', isMenuHeader = true },
        { header = ('Chips: %s'):format(result.chips or getChipCount()), txt = ('Next spin: %s'):format(formatSeconds(result.cooldownRemaining or 0)), isMenuHeader = true },
        { header = 'Back to Lucky Wheel', txt = 'Check cooldown or spin again later', params = { isAction = true, event = function() openLuckyWheelMenu() end } },
        { header = 'Close', txt = 'Step away from wheel', params = { event = 'qb-menu:client:closeMenu' } }
    })
end

openLuckyWheelMenu = function()
    if not Config.LuckyWheel or Config.LuckyWheel.enabled == false then
        QBCore.Functions.Notify('The Lucky Wheel is closed right now.', 'error')
        return
    end

    local chips = getChipCount()
    local status = callbackAwait('HH_casino:server:GetLuckyWheelStatus') or {}
    local cost = tonumber((Config.LuckyWheel and Config.LuckyWheel.spinCostChips) or 0) or 0
    local costText = cost > 0 and ('Cost: %s chips'):format(cost) or 'Free daily spin'

    local menu = {
        { header = ('Lucky Wheel | Chips: %s'):format(chips), txt = ('%s | %s'):format(costText, status.canSpin and 'Ready to spin' or ('Cooldown: ' .. formatSeconds(status.cooldownRemaining))), isMenuHeader = true }
    }

    if status.canSpin then
        menu[#menu + 1] = {
            header = 'Spin the Lucky Wheel',
            txt = 'Roll for chips, cash, items, or the grand prize',
            params = {
                isAction = true,
                event = function()
                    exports['qb-menu']:closeMenu()
                    local duration = math.floor(tonumber(Config.LuckyWheel.spinDurationMs) or 0)
                    if Config.LuckyWheel.useProgressbar ~= false and duration > 0 and QBCore.Functions.Progressbar then
                        QBCore.Functions.Progressbar('hh_casino_luckywheel', 'Spinning the Lucky Wheel...', duration, false, true, {
                            disableMovement = true,
                            disableCarMovement = true,
                            disableMouse = false,
                            disableCombat = true
                        }, {}, {}, {}, function()
                            finishLuckyWheelSpin()
                        end, function()
                            QBCore.Functions.Notify('Spin cancelled.', 'error')
                            openLuckyWheelMenu()
                        end)
                    else
                        finishLuckyWheelSpin()
                    end
                end
            }
        }
    else
        menu[#menu + 1] = {
            header = 'Wheel Cooling Down',
            txt = ('Next spin in %s'):format(formatSeconds(status.cooldownRemaining)),
            isMenuHeader = true
        }
    end

    menu[#menu + 1] = { header = 'Refresh', txt = 'Check wheel status again', params = { isAction = true, event = function() openLuckyWheelMenu() end } }
    menu[#menu + 1] = { header = 'Close', txt = 'Step away from wheel', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

openRouletteMenu = function()
    exports['qb-menu']:openMenu({
        { header = 'Roulette Table', txt = 'Roulette is configured separately from HH_casino blackjack.', isMenuHeader = true },
        { header = 'Close', txt = 'Step away from table', params = { event = 'qb-menu:client:closeMenu' } }
    })
end

local function runAction(action)
    if action == 'cashier' then
        openCashierMenu()
    elseif action == 'bar' then
        openBarMenu()
    elseif action == 'slots' then
        openSlotsMenu()
    elseif action == 'threecard' then
        openThreeCardMenu()
    elseif action == 'roulette' then
        openRouletteMenu()
    elseif action == 'blackjack' then
        openBlackjackMenu()
    elseif action == 'horseracing' then
        openHorseUi()
    elseif action == 'luckywheel' then
        openLuckyWheelMenu()
    end
end

local function addTargetToEntity(entity, data)
    if not Config.UseTarget then
        return
    end

    if not entity or not DoesEntityExist(entity) then
        return
    end

    exports['qb-target']:AddTargetEntity(entity, {
        options = {
            {
                icon = data.icon or 'fas fa-circle',
                label = data.label or 'Casino',
                action = function()
                    runAction(data.action)
                end
            }
        },
        distance = data.distance or 3.0
    })

    targetedEntities[#targetedEntities + 1] = entity
end

local function removeEntityTargets()
    for i = 1, #targetedEntities do
        local entity = targetedEntities[i]
        if DoesEntityExist(entity) then
            pcall(function()
                exports['qb-target']:RemoveTargetEntity(entity)
            end)
        end
    end

    targetedEntities = {}
end

local function registerCasinoModelTargets()
    if not Config.UseTarget or not Config.EntityTargets then
        return
    end

    if #registeredModelTargets > 0 then
        return
    end

    for key, data in pairs(Config.EntityTargets) do
        if data.enabled ~= false and data.models and #data.models > 0 then
            exports['qb-target']:AddTargetModel(data.models, {
                options = {
                    {
                        icon = data.icon or 'fas fa-circle',
                        label = data.label or 'Casino',
                        action = function(entity)
                            runAction(data.action)
                        end
                    }
                },
                distance = data.distance or 2.0
            })

            registeredModelTargets[#registeredModelTargets + 1] = {
                key = key,
                models = data.models,
                label = data.label or 'Casino'
            }

            dbg(('registered casino entity model target group: %s'):format(key))
        end
    end
end

local function removeCasinoModelTargets()
    for i = 1, #registeredModelTargets do
        local group = registeredModelTargets[i]
        pcall(function()
            exports['qb-target']:RemoveTargetModel(group.models, group.label)
        end)
    end

    registeredModelTargets = {}
end

local function getPedSpawnOptions(data)
    local pedSpawn = Config.PedSpawn or {}
    local zOffset = tonumber(data.zOffset)
    if zOffset == nil then
        zOffset = tonumber(pedSpawn.defaultZOffset) or 0.0
    end

    local snapToGround = data.snapToGround
    if snapToGround == nil then
        snapToGround = pedSpawn.snapToGround == true
    end

    return zOffset, snapToGround
end

local function safeSpawnPed(key, data)
    if not data.coords then
        dbg(('ped %s skipped - missing coords'):format(key))
        return nil
    end

    local model = loadModel(data.model)
    local zOffset, snapToGround = getPedSpawnOptions(data)
    local x, y, z, h = data.coords.x, data.coords.y, data.coords.z + zOffset, data.coords.w or 0.0

    RequestCollisionAtCoord(x, y, z)

    -- Do NOT subtract 1.0 from Z here. Casino interiors usually already provide floor-level coords.
    local ped = CreatePed(4, model, x, y, z, h, false, true)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        dbg(('ped %s failed to spawn'):format(key))
        return nil
    end

    SetEntityCoordsNoOffset(ped, x, y, z, false, false, false)
    SetEntityHeading(ped, h)
    SetEntityVisible(ped, true, false)
    SetEntityAlpha(ped, 255, false)

    if snapToGround then
        PlaceEntityOnGroundProperly(ped)
    end

    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    if data.scenario and data.scenario ~= '' then
        ClearPedTasksImmediately(ped)
        TaskStartScenarioInPlace(ped, data.scenario, 0, true)
    end

    dbg(('spawned ped %s at %.4f %.4f %.4f heading %.2f zOffset %.2f snap %s'):format(key, x, y, z, h, zOffset, tostring(snapToGround)))
    SetModelAsNoLongerNeeded(model)
    return ped
end

local function spawnPeds()
    if pedsReady then
        return
    end

    for key, data in pairs(Config.Peds) do
        if data.enabled ~= false then
            local ped = safeSpawnPed(key, data)
            if ped then
                spawnedPeds[key] = ped

                -- Staff peds can use entity targets. Decorative dealer peds stay visual-only,
                -- while gameplay targets remain on the real casino table/machine models.
                if data.target ~= false and data.decorative ~= true then
                    addTargetToEntity(ped, data)
                end
            end
        else
            dbg(('ped %s disabled in config'):format(key))
        end
    end

    -- Target real casino table / machine props by model. No coordinate zones or scanner radius.
    registerCasinoModelTargets()

    pedsReady = true
end

local function deletePeds()
    removeEntityTargets()
    removeCasinoModelTargets()

    for _, ped in pairs(spawnedPeds) do
        if DoesEntityExist(ped) then
            DeletePed(ped)
        end
    end
    spawnedPeds = {}

    pedsReady = false
end

RegisterCommand('hhcasinoped', function(_, args)
    if not Config.PedSpawn or Config.PedSpawn.debugCommands == false then
        return
    end

    local sub = args[1] or 'help'

    if sub == 'where' then
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local heading = GetEntityHeading(ped)
        local line = ('vector4(%.4f, %.4f, %.4f, %.4f)'):format(coords.x, coords.y, coords.z, heading)
        print(('[HH_casino] current player coords: %s'):format(line))
        QBCore.Functions.Notify(('Casino coords copied to F8: %s'):format(line), 'primary', 7500)
        return
    end

    if sub == 'list' then
        for key, ped in pairs(spawnedPeds) do
            if DoesEntityExist(ped) then
                local coords = GetEntityCoords(ped)
                local heading = GetEntityHeading(ped)
                print(('[HH_casino] ped %s entity=%s coords=vector4(%.4f, %.4f, %.4f, %.4f)'):format(key, ped, coords.x, coords.y, coords.z, heading))
            else
                print(('[HH_casino] ped %s is missing/deleted'):format(key))
            end
        end
        QBCore.Functions.Notify('Casino ped list printed to F8.', 'primary')
        return
    end

    if sub == 'reload' then
        deletePeds()
        Wait(250)
        spawnPeds()
        QBCore.Functions.Notify('Casino peds reloaded.', 'success')
        return
    end

    print('[HH_casino] /hhcasinoped where | list | reload')
    QBCore.Functions.Notify('/hhcasinoped where | list | reload', 'primary')
end, false)

RegisterNUICallback('closeHorseRacing', function(_, cb)
    dbg('NUI closeHorseRacing callback')
    forceCloseHorseUi()
    cb({ ok = true })
end)

RegisterNUICallback('refreshHorseChips', function(_, cb)
    cb({ ok = true, chips = getChipCount() })
end)

RegisterNUICallback('placeHorseBet', function(data, cb)
    local horseId = data and data.horseId or nil
    local amount = data and data.amount or 0

    local result = callbackAwait('HH_casino:server:RunHorseRace', horseId, amount)
    if result and result.ok and result.race then
        SendNUIMessage({
            action = 'raceStarted',
            data = result.race
        })
    end

    cb(result or { ok = false, message = 'Unable to run race.' })
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    dbg('OnPlayerLoaded')
    forceCloseHorseUi()
    createBlip()
    startBlipWatchdog()
    spawnPeds()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    dbg('OnPlayerUnload')
    forceCloseHorseUi()
    deletePeds()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    dbg('onResourceStart')
    forceCloseHorseUi()
    createBlip()
    startBlipWatchdog()

    Wait(1000)
    if LocalPlayer.state.isLoggedIn then
        spawnPeds()
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    dbg('onResourceStop')
    blipWatchRunning = false
    forceCloseHorseUi()
    removeCasinoBlip()
    deletePeds()
end)
