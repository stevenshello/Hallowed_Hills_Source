local QBCore
local open = false
local useQBMenu = true
local talentState = nil
local currentTreeKey = nil

local function isQBMenuStarted()
    return GetResourceState('qb-menu') == 'started'
end

local function notify(msg, msgType)
    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(msg, msgType or 'primary')
    end
end

local function closeNUI()
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'hide' })
end

local function getGlobalPoints(data)
    if data and data.global and type(data.global.points) == 'number' then
        return data.global.points
    end
    return 0
end

local function getNodeLevel(data, treeKey, nodeId)
    if not data or not data.unlocks or not data.unlocks[treeKey] then
        return 0
    end
    return data.unlocks[treeKey][nodeId] or 0
end

local function prereqMet(data, treeKey, node)
    for _, req in ipairs(node.prereq or {}) do
        local cur = getNodeLevel(data, treeKey, req.id)
        if cur < (req.lvl or 1) then
            return false
        end
    end
    return true
end

local function openMainMenu()
    if not talentState then return end
    if not isQBMenuStarted() then
        notify('qb-menu is not started, falling back to NUI.', 'error')
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'open', data = talentState })
        return
    end

    local menu = {}
    local globalRank = talentState.global and talentState.global.rank or 0
    local globalXP = talentState.global and talentState.global.xp or 0
    local globalNextXP = talentState.global and talentState.global.nextXP or 0
    local globalPoints = getGlobalPoints(talentState)

    menu[#menu + 1] = {
        header = ('Talent Tree | Rank %s | Points %s'):format(globalRank, globalPoints),
        txt = ('XP: %s / %s'):format(globalXP, globalNextXP),
        isMenuHeader = true
    }

    for treeKey, tree in pairs(talentState.trees or {}) do
        menu[#menu + 1] = {
            header = tree.label or treeKey,
            txt = ('Open %s talents'):format(tree.label or treeKey),
            params = {
                event = 'hd_talenttree:client:openTreeMenu',
                args = { treeKey = treeKey }
            }
        }
    end

    if talentState.respec and talentState.respec.Enabled and talentState.respec.AllowAll then
        menu[#menu + 1] = {
            header = 'Respec All Trees',
            txt = ('Cost: $%s (%s)'):format(talentState.respec.CostAmount or 0, talentState.respec.CostMoneyType or 'bank'),
            params = {
                event = 'hd_talenttree:client:respecScope',
                args = { scope = 'all' }
            }
        }
    end

    menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

local function openTreeMenu(treeKey)
    if not talentState or not talentState.trees or not talentState.trees[treeKey] then return end
    if not isQBMenuStarted() then return end
    currentTreeKey = treeKey

    local tree = talentState.trees[treeKey]
    local menu = {}
    menu[#menu + 1] = { header = tree.label or treeKey, txt = ('Available Points: %s'):format(getGlobalPoints(talentState)), isMenuHeader = true }

    for _, node in ipairs(tree.nodes or {}) do
        local cur = getNodeLevel(talentState, treeKey, node.id)
        local max = node.max or 1
        local cost = node.cost or 1
        local header = ('%s [%d/%d]'):format(node.label or node.id, cur, max)
        local txt = ('Cost: %d | %s'):format(cost, node.desc or '')

        if cur >= max then
            txt = txt .. ' | Maxed'
            menu[#menu + 1] = { header = header, txt = txt, disabled = true }
        elseif not prereqMet(talentState, treeKey, node) then
            txt = txt .. ' | Missing prerequisites'
            menu[#menu + 1] = { header = header, txt = txt, disabled = true }
        elseif getGlobalPoints(talentState) < cost then
            txt = txt .. ' | Not enough points'
            menu[#menu + 1] = { header = header, txt = txt, disabled = true }
        else
            menu[#menu + 1] = {
                header = header,
                txt = txt,
                params = {
                    event = 'hd_talenttree:client:unlockNode',
                    args = { tree = treeKey, node = node.id }
                }
            }
        end
    end

    if talentState.respec and talentState.respec.Enabled then
        menu[#menu + 1] = {
            header = ('Respec %s'):format(tree.label or treeKey),
            txt = ('Cost: $%s (%s)'):format(talentState.respec.CostAmount or 0, talentState.respec.CostMoneyType or 'bank'),
            params = {
                event = 'hd_talenttree:client:respecScope',
                args = { scope = treeKey }
            }
        }
    end

    menu[#menu + 1] = { header = 'Back', params = { event = 'hd_talenttree:client:openMainMenu' } }
    menu[#menu + 1] = { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
    exports['qb-menu']:openMenu(menu)
end

function InitializeTalentTree()
    RegisterCommand('talents', function()
        if open then
            open = false
            closeNUI()
            if isQBMenuStarted() then
                TriggerEvent('qb-menu:client:closeMenu')
            end
            return
        end

        open = true
        closeNUI()
        TriggerServerEvent('hd_talenttree:requestData')
    end, false)

    RegisterKeyMapping('talents', 'Open Talent Trees', 'keyboard', 'F5')
end

RegisterNetEvent('hd_talenttree:client:openMainMenu', function()
    openMainMenu()
end)

RegisterNetEvent('hd_talenttree:client:openTreeMenu', function(args)
    if not args or not args.treeKey then return end
    openTreeMenu(args.treeKey)
end)

RegisterNetEvent('hd_talenttree:client:unlockNode', function(args)
    if not args then return end
    TriggerServerEvent('hd_talenttree:unlock', args.tree, args.node)
end)

RegisterNetEvent('hd_talenttree:client:respecScope', function(args)
    if not args or not args.scope then return end
    TriggerServerEvent('hd_talenttree:respec', args.scope)
end)

RegisterNUICallback('close', function(_, cb)
    open = false
    closeNUI()
    cb(1)
end)

RegisterNUICallback('unlock', function(body, cb)
    TriggerServerEvent('hd_talenttree:unlock', body.tree, body.node)
    cb(1)
end)

RegisterNUICallback('respec', function(body, cb)
    TriggerServerEvent('hd_talenttree:respec', body.scope)
    cb(1)
end)

RegisterNetEvent('hd_talenttree:updated', function(payload)
    if talentState then
        talentState.points = payload.points or talentState.points
        talentState.xp = payload.xp or talentState.xp
        talentState.unlocks = payload.unlocks or talentState.unlocks
        talentState.global = payload.global or talentState.global
    end

    if useQBMenu and isQBMenuStarted() and open then
        if currentTreeKey then
            openTreeMenu(currentTreeKey)
        else
            openMainMenu()
        end
    else
        SendNUIMessage({ action = 'refresh', data = payload })
    end
end)

RegisterNetEvent('hd_talenttree:toast', function(msg)
    notify(msg, 'primary')
    if not useQBMenu then
        SendNUIMessage({ action = 'toast', message = msg })
    end
end)

RegisterNetEvent('hd_talenttree:openUI', function(data)
    if not open then return end
    talentState = data
    currentTreeKey = nil

    if useQBMenu and isQBMenuStarted() then
        openMainMenu()
    else
        SetNuiFocus(true, true)
        SendNUIMessage({ action = 'open', data = data })
    end
end)

RegisterNetEvent('hd_talenttree:updateXP', function(payload)
    if useQBMenu then
        if talentState and payload and payload.global then
            talentState.global = payload.global
        end
        return
    end
    SendNUIMessage({ action = 'updateXP', data = payload })
end)

Citizen.CreateThread(function()
    while not QBCore do
        Citizen.Wait(100)
        QBCore = exports['qb-core']:GetCoreObject()
    end

    print("^2[HH_talenttree Client]^7 Dependencies loaded, initializing...")
    InitializeTalentTree()
end)
