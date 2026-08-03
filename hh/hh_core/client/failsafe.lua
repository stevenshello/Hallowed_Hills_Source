local CHECK_INTERVAL = 700
local MIN_BLUR_DURATION_MS = 1400
local COOLDOWN_MS = 3500

local blurStartAt = nil
local cooldownUntil = 0

local function nowMs()
    return GetGameTimer()
end

local function isBlurActive()
    local ok, active = pcall(function()
        return IsScreenblurFadeRunning()
    end)

    if ok and active then
        return true
    end

    local ok2, idx = pcall(function()
        return GetTimecycleModifierIndex()
    end)

    if ok2 and idx and idx >= 0 then
        return true
    end

    return false
end

local function clearVisualStuckState()
    TriggerScreenblurFadeOut(0)
    StopAllScreenEffects()
    ClearTimecycleModifier()
    ClearExtraTimecycleModifier()
    SetNightvision(false)
    SetSeethrough(false)
    SetTimeScale(1.0)
    StopGameplayCamShaking()
end

CreateThread(function()
    while true do
        Wait(CHECK_INTERVAL)

        local t = nowMs()
        if t < cooldownUntil then
            goto continue
        end

        if IsPauseMenuActive() then
            blurStartAt = nil
            goto continue
        end

        if isBlurActive() then
            if not blurStartAt then
                blurStartAt = t
            elseif (t - blurStartAt) >= MIN_BLUR_DURATION_MS then
                clearVisualStuckState()
                blurStartAt = nil
                cooldownUntil = t + COOLDOWN_MS
            end
        else
            blurStartAt = nil
        end

        ::continue::
    end
end)

RegisterCommand('unblur', function()
    clearVisualStuckState()
end, false)

AddEventHandler('playerSpawned', function()
    Wait(250)
    clearVisualStuckState()
end)

AddEventHandler('onClientResourceStart', function(res)
    if res == GetCurrentResourceName() then
        Wait(150)
        clearVisualStuckState()
    end
end)