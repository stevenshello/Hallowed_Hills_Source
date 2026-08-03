local holdCursor = false

local function debugMsg(text)
    print(('^3[hh_chat_focus]^7 %s'):format(text))
    TriggerEvent('chat:addMessage', {
        color = {168, 85, 247},
        args = {'hh_chat_focus', text}
    })
end

local function setCursor(state)
    holdCursor = state
    if state then
        SetNuiFocus(true, true)
        SetNuiFocusKeepInput(false)
        SetCursorLocation(0.50, 0.35)
    else
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end

    debugMsg(('cursor %s'):format(state and 'ON' or 'OFF'))
end

CreateThread(function()
    Wait(1000)
    debugMsg('loaded. /chatmouse_on /chatmouse_off /chatmouse. F10 toggles.')
end)

CreateThread(function()
    while true do
        if holdCursor then
            -- Keep cursor visible and UI-clickable every frame.
            SetNuiFocus(true, true)
            SetNuiFocusKeepInput(false)
            SetMouseCursorActiveThisFrame()

            DisableControlAction(0, 1, true)
            DisableControlAction(0, 2, true)
            DisableControlAction(0, 24, true)
            DisableControlAction(0, 25, true)
            DisableControlAction(0, 30, true)
            DisableControlAction(0, 31, true)
            DisablePlayerFiring(PlayerId(), true)

            Wait(0)
        else
            Wait(200)
        end
    end
end)

-- Pressing T opens cursor mode automatically for chat/theme interaction.
CreateThread(function()
    while true do
        Wait(0)
        if IsPauseMenuActive() then goto continue end

        if IsControlJustPressed(0, 245) then
            setCursor(true)
        end

        -- Enter or Esc turns it off so controls return naturally.
        if holdCursor and (IsControlJustPressed(0, 176) or IsControlJustPressed(0, 177)) then
            setCursor(false)
        end

        ::continue::
    end
end)

RegisterCommand('chatmouse', function()
    setCursor(not holdCursor)
end, false)

RegisterCommand('chatmouse_on', function()
    setCursor(true)
end, false)

RegisterCommand('chatmouse_off', function()
    setCursor(false)
end, false)

-- Keep /chatpos behavior for slider menu flow
RegisterCommand('chatpos', function(_, args)
    local mode = (args and args[1] and tostring(args[1]):lower()) or 'toggle'

    if mode == 'hide' or mode == 'close' or mode == 'off' then
        setCursor(false)
        return
    end

    if mode == 'show' or mode == 'open' or mode == 'on' then
        setCursor(true)
        return
    end

    setCursor(not holdCursor)
end, false)

RegisterCommand('+hhChatCursorToggle', function()
    setCursor(not holdCursor)
end, false)
RegisterCommand('-hhChatCursorToggle', function() end, false)
RegisterKeyMapping('+hhChatCursorToggle', 'Toggle chat cursor focus (hh_chat_focus)', 'keyboard', 'F10')

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        holdCursor = false
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end)
