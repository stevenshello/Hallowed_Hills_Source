local chatMouseFocus = false
local focusSetAt = 0

local function setFocus(state)
    chatMouseFocus = state
    if state then
        focusSetAt = GetGameTimer()
        SetNuiFocus(true, true)
        SetNuiFocusKeepInput(true)
    else
        SetNuiFocus(false, false)
        SetNuiFocusKeepInput(false)
    end
end

CreateThread(function()
    while true do
        Wait(0)

        -- T key (INPUT_MP_TEXT_CHAT_ALL) - make cursor appear with chat
        if IsControlJustPressed(0, 245) and not IsPauseMenuActive() then
            Wait(0)
            setFocus(true)
        end

        if chatMouseFocus then
            -- Enter (send) or Esc (close)
            if IsControlJustPressed(0, 176) or IsControlJustPressed(0, 177) then
                setFocus(false)
            end

            -- Safety timeout to avoid stuck focus if chat closes unexpectedly
            if (GetGameTimer() - focusSetAt) > 15000 then
                setFocus(false)
            end
        end
    end
end)