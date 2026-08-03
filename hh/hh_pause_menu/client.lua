local menuOpen = false
local openingLock = false
local latestOnlineCount = 0

-- True when HH intentionally opens GTA's native pause/map/settings screen.
local nativePauseAllowed = false
local nativeOpeningUntil = 0

local function debugPrint(msg)
    if Config.Debug then
        print(('^5[hh_pause_menu]^7 %s'):format(msg))
    end
end

local function hardCloseNativePause(frames)
    frames = frames or 8

    for _ = 1, frames do
        if IsPauseMenuActive() then
            SetFrontendActive(false)
        end

        Wait(0)
    end
end

local function requestPlayerCount()
    TriggerServerEvent('hh_pause_menu:requestPlayerCount')
end

RegisterNetEvent('hh_pause_menu:updatePlayerCount', function(count)
    latestOnlineCount = tonumber(count) or 0

    if menuOpen then
        SendNUIMessage({
            action = 'updateStats',
            data = {
                online = latestOnlineCount
            }
        })
    end
end)

local function getPlayerPayload()
    local playerId = GetPlayerServerId(PlayerId())
    local playerName = GetPlayerName(PlayerId()) or 'Citizen'

    local payload = {
        visible = true,
        serverName = Config.ServerName,
        terminalName = Config.TerminalName,
        subtitle = Config.Subtitle,
        player = {
            name = playerName,
            id = playerId,
            job = 'Civilian',
            cash = '$0',
            bank = '$0'
        },
        stats = {
            online = latestOnlineCount
        },
        links = {
            discord = Config.DiscordUrl,
            rules = Config.RulesUrl,
            report = Config.ReportUrl
        }
    }

    local qbState, QBCore = pcall(function()
        return exports['qb-core']:GetCoreObject()
    end)

    if qbState and QBCore then
        local pdata = QBCore.Functions.GetPlayerData()
        if pdata then
            local charinfo = pdata.charinfo or {}
            local money = pdata.money or {}
            local job = pdata.job or {}

            local first = charinfo.firstname or ''
            local last = charinfo.lastname or ''
            local fullName = (first .. ' ' .. last):gsub('^%s*(.-)%s*$', '%1')

            if fullName ~= '' then
                payload.player.name = fullName
            end

            if job.label then
                payload.player.job = job.label
            elseif job.name then
                payload.player.job = job.name
            end

            payload.player.cash = ('$%s'):format(money.cash or 0)
            payload.player.bank = ('$%s'):format(money.bank or 0)
        end
    end

    return payload
end

local function openMenu()
    if menuOpen or openingLock or nativePauseAllowed then return end

    openingLock = true

    requestPlayerCount()

    -- Important:
    -- ESC can open GTA's native pause menu before Lua catches it.
    -- Kill the native layer first, then show HH menu.
    hardCloseNativePause(12)

    menuOpen = true
    SetNuiFocus(true, true)
    SetNuiFocusKeepInput(false)

    SendNUIMessage({
        action = 'open',
        data = getPlayerPayload()
    })

    -- Safety pass so the map/pause screen does not remain behind the NUI.
    hardCloseNativePause(4)

    debugPrint('opened')

    Wait(250)
    openingLock = false
end

local function closeMenu()
    if not menuOpen then return end

    menuOpen = false
    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)

    SendNUIMessage({
        action = 'close'
    })

    debugPrint('closed')
end

local function sendChatLink(label, url)
    if not Config.SendLinksToChat or not url or url == '' then return end

    TriggerEvent('chat:addMessage', {
        color = { 168, 85, 247 },
        multiline = true,
        args = {
            'Hallowed Hills',
            ('%s: %s'):format(label, url)
        }
    })
end

local function openNativePause()
    -- Stop HH from hijacking GTA's pause screen while we are trying to open it.
    nativePauseAllowed = true
    nativeOpeningUntil = GetGameTimer() + 3000

    -- Fully remove NUI first. This prevents the native map from opening behind HH Menu.
    closeMenu()

    SetNuiFocus(false, false)
    SetNuiFocusKeepInput(false)
    SendNUIMessage({ action = 'close' })

    -- Clean up any existing half-open pause layer.
    hardCloseNativePause(10)

    Wait(250)

    -- Try opening the native GTA pause menu cleanly.
    -- true here tells GTA to treat it as the real pause frontend.
    ActivateFrontendMenu(GetHashKey('FE_MENU_VERSION_MP_PAUSE'), true, -1)

    Wait(350)

    -- Fallback for builds/resources where the boolean behaves differently.
    if not IsPauseMenuActive() then
        ActivateFrontendMenu(GetHashKey('FE_MENU_VERSION_MP_PAUSE'), false, -1)
    end

    debugPrint('native pause requested')
end

RegisterCommand(Config.Command, function()
    if menuOpen then
        closeMenu()
    elseif not nativePauseAllowed then
        openMenu()
    end
end, false)

RegisterNUICallback('close', function(_, cb)
    closeMenu()
    cb({ ok = true })
end)

RegisterNUICallback('action', function(data, cb)
    local action = data and data.action

    if action == 'resume' then
        closeMenu()

    elseif action == 'map' then
        CreateThread(function()
            openNativePause()
        end)

    elseif action == 'settings' then
        CreateThread(function()
            openNativePause()
        end)

    elseif action == 'rules' then
        sendChatLink('Rules', Config.RulesUrl)

    elseif action == 'discord' then
        sendChatLink('Discord', Config.DiscordUrl)

    elseif action == 'report' then
        sendChatLink('Report', Config.ReportUrl)

    elseif action == 'disconnect' then
        closeMenu()

        if Config.EnableDisconnectButton then
            TriggerServerEvent('hh_pause_menu:disconnectMe')
        else
            TriggerEvent('chat:addMessage', {
                color = { 239, 68, 68 },
                args = { 'Hallowed Hills', 'Disconnect button is disabled in config.lua.' }
            })
        end
    end

    cb({ ok = true })
end)

local function disablePauseControls()
    for _, group in ipairs({ 0, 2 }) do
        DisableControlAction(group, 199, true)
        DisableControlAction(group, 200, true)
        DisableControlAction(group, 322, true)
    end
end

local function pauseKeyPressed()
    return
        IsDisabledControlJustPressed(0, 199) or
        IsDisabledControlJustPressed(0, 200) or
        IsDisabledControlJustPressed(0, 322) or
        IsDisabledControlJustPressed(2, 199) or
        IsDisabledControlJustPressed(2, 200) or
        IsDisabledControlJustPressed(2, 322) or
        IsControlJustPressed(0, 199) or
        IsControlJustPressed(0, 200) or
        IsControlJustPressed(0, 322) or
        IsControlJustPressed(2, 199) or
        IsControlJustPressed(2, 200) or
        IsControlJustPressed(2, 322)
end

CreateThread(function()
    Wait(2500)
    requestPlayerCount()

    while true do
        Wait(30000)
        requestPlayerCount()
    end
end)

CreateThread(function()
    while true do
        Wait(0)

        if nativePauseAllowed then
            -- During the opening grace period, do not cancel native pause just because it isn't visible yet.
            if GetGameTimer() > nativeOpeningUntil and not IsPauseMenuActive() then
                nativePauseAllowed = false
                debugPrint('native pause closed; custom pause capture restored')
                Wait(350)
            end

            goto continue
        end

        if Config.ReplacePauseMenu then
            disablePauseControls()

            -- If GTA's native pause/menu sneaks open while HH menu is active or before HH opens,
            -- close it so it does not sit behind the NUI.
            if IsPauseMenuActive() and not menuOpen then
                hardCloseNativePause(8)
                openMenu()
            elseif IsPauseMenuActive() and menuOpen then
                hardCloseNativePause(4)
            end

            if pauseKeyPressed() then
                if menuOpen then
                    closeMenu()
                else
                    openMenu()
                end
            end
        end

        if menuOpen then
            disablePauseControls()

            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)

            -- Hard rule: HH menu open means native map/pause layer is not allowed underneath.
            if IsPauseMenuActive() then
                hardCloseNativePause(4)
            end

            if pauseKeyPressed() then
                closeMenu()
            end
        end

        ::continue::
    end
end)
