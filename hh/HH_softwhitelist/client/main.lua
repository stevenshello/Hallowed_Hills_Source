local restricted = true
local reason = 'Checking...'
local loopsStarted = false
local UNARMED = GetHashKey('WEAPON_UNARMED')

local function stripColorCodes(text)
    text = tostring(text or '')
    text = text:gsub('%^%d', '')
    text = text:gsub('%^#[%x]+', '')
    text = text:gsub('%^%*', ''):gsub('%^_', ''):gsub('%^~', ''):gsub('%^r', '')
    return text
end

local function notify(message, notifyType, title)
    message = stripColorCodes(message)
    title = title or (Config.Messages and Config.Messages.prefix) or 'HH SoftWL'
    notifyType = notifyType or 'primary'

    if Config.NotifySystem == 'ox' or Config.NotifySystem == 'auto' then
        if GetResourceState('ox_lib') == 'started' and lib and lib.notify then
            lib.notify({
                title = title,
                description = message,
                type = notifyType == 'error' and 'error' or notifyType == 'success' and 'success' or 'inform',
                duration = Config.NotifyDuration or 7000
            })
            return
        end
    end

    if Config.NotifySystem == 'qb' or Config.NotifySystem == 'auto' then
        if GetResourceState('qb-core') == 'started' then
            local ok, QBCore = pcall(function()
                return exports['qb-core']:GetCoreObject()
            end)
            if ok and QBCore and QBCore.Functions and QBCore.Functions.Notify then
                QBCore.Functions.Notify(message, notifyType, Config.NotifyDuration or 7000)
                return
            end
        end
    end

    TriggerEvent('chat:addMessage', {
        color = { 155, 89, 182 },
        args = { '[' .. title .. ']', message }
    })
end

local function drawTxt(text, x, y, scale)
    SetTextFont(4)
    SetTextProportional(0)
    SetTextScale(scale or 0.35, scale or 0.35)
    SetTextColour(255, 255, 255, 215)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextEdge(1, 0, 0, 0, 255)
    SetTextDropShadow()
    SetTextOutline()
    SetTextCentre(false)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x or 0.015, y or 0.70)
end

local function forceUnarmedLoop()
    CreateThread(function()
        while true do
            if restricted and Config.ForceUnarmedWhileRestricted then
                local ped = PlayerPedId()
                if DoesEntityExist(ped) then
                    SetCurrentPedWeapon(ped, UNARMED, true)
                    SetPedCanSwitchWeapon(ped, false)
                end
            else
                local ped = PlayerPedId()
                if DoesEntityExist(ped) then
                    SetPedCanSwitchWeapon(ped, true)
                end
            end
            Wait(math.floor((Config.WeaponBlockInterval or 0.50) * 1000))
        end
    end)
end

local function controlsLoop()
    CreateThread(function()
        while true do
            if restricted then
                local player = PlayerId()

                DisablePlayerFiring(player, true)

                if Config.RestrictDriveBy then
                    SetPlayerCanDoDriveBy(player, false)
                end

                -- Weapon / combat controls
                DisableControlAction(0, 24, true)   -- Attack
                DisableControlAction(0, 25, true)   -- Aim
                DisableControlAction(0, 37, true)   -- Select Weapon
                DisableControlAction(0, 45, true)   -- Reload
                DisableControlAction(0, 58, true)   -- Throw grenade / vehicle weapon misc
                DisableControlAction(0, 69, true)   -- Vehicle attack
                DisableControlAction(0, 70, true)   -- Vehicle attack 2
                DisableControlAction(0, 92, true)   -- Vehicle passenger attack
                DisableControlAction(0, 114, true)  -- Vehicle fly attack
                DisableControlAction(0, 140, true)  -- Melee
                DisableControlAction(0, 141, true)  -- Melee
                DisableControlAction(0, 142, true)  -- Melee
                DisableControlAction(0, 257, true)  -- Attack 2
                DisableControlAction(0, 263, true)  -- Melee attack 1
                DisableControlAction(0, 264, true)  -- Melee attack 2
                DisableControlAction(0, 331, true)  -- Melee attack alternate
            end
            Wait(0)
        end
    end)
end

local function helpTextLoop()
    if not Config.ShowHelpText then return end

    CreateThread(function()
        while true do
            if restricted then
                local msg = ('~p~Hallowed Hills Restricted Mode~s~\nJoin Discord and complete whitelist to unlock full gameplay.\n~b~%s'):format(Config.DiscordInvite or '')
                drawTxt(msg, 0.015, 0.80, 0.38)
            end
            Wait(0)
        end
    end)
end

local function applyRestrictedState(state, newReason)
    local oldState = restricted
    restricted = state and true or false
    reason = newReason or ''

    LocalPlayer.state:set('softwlRestricted', restricted, true)
    LocalPlayer.state:set('softwlReason', reason, true)

    if restricted then
        if Config.WelcomeCoords then
            local c = Config.WelcomeCoords
            SetEntityCoords(PlayerPedId(), c.x, c.y, c.z, false, false, false, false)
            SetEntityHeading(PlayerPedId(), c.w or 0.0)
        end

        local msg = (reason == 'No Discord linked' and Config.Messages.notLinked) or Config.Messages.notWhitelisted
        if Config.ShowExactReason and reason and reason ~= '' then
            msg = ('%s Reason: %s'):format(msg, reason)
        end
        notify(msg, 'error')
    else
        SetPlayerCanDoDriveBy(PlayerId(), true)
        SetPedCanSwitchWeapon(PlayerPedId(), true)

        -- Keep notifications useful without being spammy during reconnect/cache refresh.
        if oldState ~= false then
            notify(Config.Messages.whitelisted, 'success')
        end
    end
end

RegisterNetEvent('hh_softwl:setRestricted', applyRestrictedState)

-- Legacy event alias so older server/client mixes do not instantly break during updates.
RegisterNetEvent('hd_softwl:setRestricted', applyRestrictedState)

RegisterNetEvent('hh_softwl:notify', function(message, notifyType, title)
    notify(message, notifyType, title)
end)

RegisterNetEvent('hh_softwl:actionResult', function(actionName, allowed, blockReason, requestId)
    if not allowed then
        local msg = Config.Messages.actionBlocked
        if Config.ShowExactReason and blockReason and blockReason ~= '' then
            msg = ('%s Reason: %s'):format(msg, blockReason)
        end
        notify(msg, 'error')
    end

    -- Other client scripts may listen for this event.
    TriggerEvent('hh_softwl:clientActionResult', actionName, allowed, blockReason or '', requestId)
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    TriggerServerEvent('hh_softwl:requestStatus')
end)

AddEventHandler('onClientResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end

    if not loopsStarted then
        loopsStarted = true
        forceUnarmedLoop()
        controlsLoop()
        helpTextLoop()
    end

    TriggerServerEvent('hh_softwl:requestStatus')
end)

RegisterCommand('softwl', function()
    TriggerServerEvent('hh_softwl:refresh')
end, false)

exports('IsRestricted', function()
    return restricted
end)

exports('IsWhitelisted', function()
    return not restricted
end)

exports('GetReason', function()
    return reason
end)
