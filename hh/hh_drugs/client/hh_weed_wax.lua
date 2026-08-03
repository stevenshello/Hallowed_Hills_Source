-- Hallowed Hills: cannabis wax dab animation and visible non-flashing high effect
-- Uses one steady timecycle modifier with a smooth fade. No looping/retriggered
-- animpostfx screen visuals are used because repeated flashes are unsafe.

local QBCore = exports['qb-core']:GetCoreObject()
local IsUsingWax = false
local EffectSequence = 0
local WaxVisualActive = false

local LegacyUnsafeEffects = {
    'DrugsMichaelAliensFight',
    'DrugsTrevorClownsFight',
    'DrugsDrivingIn'
}

local function cfg()
    return HHWeedWax or {}
end

local function dabAnimation()
    local settings = cfg().DabAnimation or {}
    return {
        animDict = tostring(settings.Dict or 'anim@safehouse@bong'),
        anim = tostring(settings.Name or 'bong_stage3'),
        flags = tonumber(settings.Flags) or 49,
    }
end

local function dabBongProp()
    local settings = cfg().DabBongProp or {}
    local coords = settings.Coords or {}
    local rotation = settings.Rotation or {}

    return {
        model = tostring(settings.Model or 'hei_heist_sh_bong_01'),
        bone = tonumber(settings.Bone) or 18905,
        coords = vector3(tonumber(coords.x) or 0.10, tonumber(coords.y) or -0.25, tonumber(coords.z) or 0.00),
        rotation = vector3(tonumber(rotation.x) or 95.00, tonumber(rotation.y) or 190.00, tonumber(rotation.z) or 180.00),
    }
end

local function visualEffectSettings()
    local settings = cfg().VisualEffect or {}
    return {
        enabled = settings.Enabled ~= false,
        timecycle = tostring(settings.Timecycle or 'drug_drive_blend01'),
        fadeInSeconds = math.max(0.0, tonumber(settings.FadeInSeconds) or 2.0),
        fadeOutMilliseconds = math.max(0, math.floor(tonumber(settings.FadeOutMilliseconds) or 2500)),
        -- These remain opt-in only. They are disabled in the shipped config.
        motionBlur = settings.MotionBlur == true,
        cameraShakeEnabled = settings.CameraShakeEnabled == true,
        cameraShake = tostring(settings.CameraShake or ''),
        baseCameraShake = tonumber(settings.BaseCameraShake) or 0.0,
        qualityCameraShakeBonus = tonumber(settings.QualityCameraShakeBonus) or 0.0,
    }
end

local function notify(message, messageType, length)
    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(message, messageType or 'primary', length or 4000)
    else
        TriggerEvent('QBCore:Notify', message, messageType or 'primary', length or 4000)
    end
end

local function stopLegacyUnsafeEffects()
    -- Cleanup for anyone updating while an older wax visual is still active.
    for i = 1, #LegacyUnsafeEffects do
        AnimpostfxStop(LegacyUnsafeEffects[i])
    end
end

local function clearWaxVisuals()
    stopLegacyUnsafeEffects()
    StopGameplayCamShaking(true)
    SetPedMotionBlur(PlayerPedId(), false)
    ClearTimecycleModifier()
    WaxVisualActive = false
end

local function cancelPending(message)
    IsUsingWax = false
    TriggerServerEvent('hh_weedwax:server:cancelUse')
    if message then notify(message, 'error') end
end

local function fadeOutWaxVisual(sequence, startingStrength, fadeOutMilliseconds)
    if sequence ~= EffectSequence or not WaxVisualActive then return end

    if fadeOutMilliseconds <= 0 then
        clearWaxVisuals()
        return
    end

    local steps = math.max(1, math.min(30, math.floor(fadeOutMilliseconds / 100)))
    local waitPerStep = math.max(1, math.floor(fadeOutMilliseconds / steps))

    for step = steps, 0, -1 do
        if sequence ~= EffectSequence then return end
        SetTimecycleModifierStrength(startingStrength * (step / steps))
        Wait(waitPerStep)
    end

    if sequence == EffectSequence then
        clearWaxVisuals()
    end
end

RegisterNetEvent('hh_weedwax:client:beginUse', function(itemName)
    if cfg().Enabled == false then
        return cancelPending('Cannabis wax use is disabled.')
    end

    if IsUsingWax then
        return cancelPending('You are already using wax.')
    end

    local ped = PlayerPedId()
    if not ped or ped == 0 or IsEntityDead(ped) then
        return cancelPending('You cannot use wax right now.')
    end

    if cfg().AllowUseInVehicle ~= true and IsPedInAnyVehicle(ped, false) then
        return cancelPending('Step out of the vehicle before taking a dab.')
    end

    IsUsingWax = true

    QBCore.Functions.Progressbar('hh_use_weed_wax', 'Heating the rig and taking a dab...', tonumber(cfg().UseTime) or 7500, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, dabAnimation(), dabBongProp(), {}, function()
        IsUsingWax = false
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('hh_weedwax:server:consume', tostring(itemName or 'weed_wax'):lower())
    end, function()
        ClearPedTasks(PlayerPedId())
        cancelPending('You stopped before taking the dab.')
    end)
end)

RegisterNetEvent('hh_weedwax:client:applyEffects', function(data)
    local quality = tonumber(data and data.quality) or 50
    quality = math.max(0, math.min(100, quality))

    local duration = math.max(1000, tonumber(cfg().EffectDuration) or 30000)
    local strength = (tonumber(cfg().BaseEffectStrength) or 0.65)
        + ((quality / 100.0) * (tonumber(cfg().QualityStrengthBonus) or 0.10))
    strength = math.max(0.0, math.min(0.85, strength))

    local visual = visualEffectSettings()
    local shakeStrength = visual.baseCameraShake + ((quality / 100.0) * visual.qualityCameraShakeBonus)
    shakeStrength = math.max(0.0, math.min(0.20, shakeStrength))

    EffectSequence = EffectSequence + 1
    local sequence = EffectSequence

    -- Stop legacy flashing effects only. Do not clear the current modifier before the
    -- new high starts; the transition avoids the brief apply/clear flash from v8.
    stopLegacyUnsafeEffects()
    StopGameplayCamShaking(true)
    SetPedMotionBlur(PlayerPedId(), false)

    if visual.enabled and visual.timecycle ~= '' then
        SetTransitionTimecycleModifier(visual.timecycle, visual.fadeInSeconds)
        SetTimecycleModifierStrength(strength)
        WaxVisualActive = true

        if visual.motionBlur then
            SetPedMotionBlur(PlayerPedId(), true)
        end

        if visual.cameraShakeEnabled and visual.cameraShake ~= '' and shakeStrength > 0.0 then
            ShakeGameplayCam(visual.cameraShake, shakeStrength)
        end
    else
        clearWaxVisuals()
    end

    local stressRelief = math.floor(tonumber(cfg().StressRelief) or 35)
    if stressRelief > 0 then
        TriggerServerEvent('hud:server:RelieveStress', stressRelief)
    end

    notify(('That dab settles in | Quality: %d%%'):format(math.floor(quality + 0.5)), 'success', 4500)

    CreateThread(function()
        local fadeOutMilliseconds = math.min(visual.fadeOutMilliseconds, math.max(0, duration - 1000))
        Wait(math.max(0, duration - fadeOutMilliseconds))
        fadeOutWaxVisual(sequence, strength, fadeOutMilliseconds)
    end)
end)

-- Player safety escape hatch for any stuck or uncomfortable high visual.
RegisterCommand('clearwaxhigh', function()
    EffectSequence = EffectSequence + 1
    clearWaxVisuals()
    notify('Wax high visual cleared.', 'primary', 3000)
end, false)

AddEventHandler('onClientResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    clearWaxVisuals()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    EffectSequence = EffectSequence + 1
    clearWaxVisuals()
end)
