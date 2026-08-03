local QBCore
local ActiveSmoke = false
local ActiveProp = nil

local function getQBCore()
    if QBCore then
        return QBCore
    end

    local ok, obj = pcall(function()
        return exports["qb-core"]:GetCoreObject()
    end)
    if ok and obj then
        QBCore = obj
    end

    return QBCore
end

local function notify(text, ntype)
    local qb = getQBCore()
    if qb and qb.Functions and qb.Functions.Notify then
        qb.Functions.Notify(text, ntype or "primary")
        return
    end
    print(("[hh_smoke_expansion] %s"):format(text))
end

local function clamp(value, minVal, maxVal)
    if value < minVal then
        return minVal
    end
    if value > maxVal then
        return maxVal
    end
    return value
end

local function loadModel(model)
    local hash = type(model) == "number" and model or GetHashKey(model)
    if not IsModelInCdimage(hash) then
        return nil
    end
    RequestModel(hash)
    local timeout = GetGameTimer() + 4000
    while not HasModelLoaded(hash) and GetGameTimer() < timeout do
        Wait(0)
    end
    if not HasModelLoaded(hash) then
        return nil
    end
    return hash
end

local function loadAnimDict(dict)
    if HasAnimDictLoaded(dict) then
        return true
    end
    RequestAnimDict(dict)
    local timeout = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < timeout do
        Wait(0)
    end
    return HasAnimDictLoaded(dict)
end

local function clearAttachedProp()
    if ActiveProp and DoesEntityExist(ActiveProp) then
        DeleteEntity(ActiveProp)
    end
    ActiveProp = nil
end

local function attachStyleProp(styleCfg)
    clearAttachedProp()
    if not styleCfg or not styleCfg.propModel then
        return
    end

    local hash = loadModel(styleCfg.propModel)
    if not hash then
        return
    end

    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local obj = CreateObject(hash, coords.x, coords.y, coords.z + 0.2, true, true, false)
    if not obj or obj == 0 then
        SetModelAsNoLongerNeeded(hash)
        return
    end

    local bone = tonumber(styleCfg.bone) or 28422
    local off = styleCfg.offset or {}
    local rot = styleCfg.rotation or {}
    AttachEntityToEntity(
        obj,
        ped,
        GetPedBoneIndex(ped, bone),
        tonumber(off.x) or 0.0,
        tonumber(off.y) or 0.0,
        tonumber(off.z) or 0.0,
        tonumber(rot.x) or 0.0,
        tonumber(rot.y) or 0.0,
        tonumber(rot.z) or 0.0,
        false,
        false,
        false,
        true,
        2,
        true
    )

    ActiveProp = obj
    SetModelAsNoLongerNeeded(hash)
end

local function selectStyleAnim(styleName)
    local styleCfg = (Config.Animations or {})[styleName or ""]
    if not styleCfg then
        return nil, nil, nil
    end

    local candidates = styleCfg.candidates or {}
    for i = 1, #candidates do
        local candidate = candidates[i]
        if candidate.dict and candidate.anim and loadAnimDict(candidate.dict) then
            return styleCfg, candidate.dict, candidate
        end
    end

    return styleCfg, nil, nil
end

local function playSmokeAction(label, styleName)
    local styleCfg, animDict, animData = selectStyleAnim(styleName)
    local durationMs = math.max(1200, math.floor(tonumber(styleCfg and styleCfg.durationMs) or 3500))

    attachStyleProp(styleCfg)

    local okProgress = true
    if lib and lib.progressBar then
        local progressData = {
            duration = durationMs,
            label = ("Using %s"):format(label or "smoke item"),
            useWhileDead = false,
            canCancel = false,
            disable = { move = true, car = true, combat = true }
        }
        if animDict and animData then
            progressData.anim = {
                dict = animDict,
                clip = animData.anim,
                flag = tonumber(animData.flag) or 49
            }
        end
        okProgress = lib.progressBar(progressData)
    else
        local ped = PlayerPedId()
        if animDict and animData then
            TaskPlayAnim(
                ped,
                animDict,
                animData.anim,
                8.0,
                -8.0,
                durationMs,
                tonumber(animData.flag) or 49,
                0.0,
                false,
                false,
                false
            )
        end
        Wait(durationMs)
    end

    ClearPedTasks(PlayerPedId())
    clearAttachedProp()
    return okProgress == true
end

local function applySmokeEffects(data)
    local effectsCfg = Config.Effects or {}
    local thc = clamp(math.floor(tonumber(data.thc) or 1), 1, 100)
    local durationMs = math.max(5000, math.floor(tonumber(data.durationMs) or 30000))
    local intensity = thc / 100.0
    local playerId = PlayerId()
    local ped = PlayerPedId()

    local stressRelief = math.max(0, math.floor(tonumber(data.stressRelief) or math.floor(thc * 0.25)))
    if stressRelief > 0 then
        TriggerServerEvent("hud:server:RelieveStress", stressRelief)
    end

    local visualMin = math.floor(tonumber(effectsCfg.visualMinThc) or 30)
    local sprintMin = math.floor(tonumber(effectsCfg.sprintMinThc) or 55)
    local armorMin = math.floor(tonumber(effectsCfg.armorMinThc) or 75)

    if thc >= visualMin then
        local timecycle = tostring(effectsCfg.timecycle or "spectator5")
        SetTimecycleModifier(timecycle)
        local minStrength = tonumber(effectsCfg.minStrength) or 0.08
        local maxStrength = tonumber(effectsCfg.maxStrength) or 0.65
        local strength = minStrength + ((maxStrength - minStrength) * intensity)
        SetTimecycleModifierStrength(clamp(strength, 0.01, 1.0))

        local minShake = tonumber(effectsCfg.minShake) or 0.1
        local maxShake = tonumber(effectsCfg.maxShake) or 0.8
        ShakeGameplayCam("DRUNK_SHAKE", clamp(minShake + ((maxShake - minShake) * intensity), 0.0, 1.5))

        local postFx = tostring(effectsCfg.postFx or "")
        if postFx ~= "" then
            AnimpostfxPlay(postFx, math.floor(durationMs * 0.8), false)
        end
    end

    if thc >= sprintMin then
        local minBoost = tonumber(effectsCfg.minSprintBoost) or 1.03
        local maxBoost = tonumber(effectsCfg.maxSprintBoost) or 1.16
        local boost = minBoost + ((maxBoost - minBoost) * intensity)
        SetRunSprintMultiplierForPlayer(playerId, clamp(boost, 1.0, 1.49))
    end

    if thc >= armorMin then
        local armorBonus = math.max(0, math.floor(tonumber(effectsCfg.armorBonus) or 0))
        if armorBonus > 0 then
            local current = GetPedArmour(ped)
            SetPedArmour(ped, clamp(current + armorBonus, 0, 100))
        end
    end

    Wait(durationMs)

    AnimpostfxStopAll()
    ResetTimecycleModifier()
    StopGameplayCamShaking(true)
    SetRunSprintMultiplierForPlayer(playerId, 1.0)
end

RegisterNetEvent("hh_smoke_expansion:client:playSmoke", function(data)
    if ActiveSmoke then
        notify("Already smoking.", "error")
        return
    end
    if type(data) ~= "table" then
        return
    end

    ActiveSmoke = true

    local label = tostring(data.label or "Smoke")
    local style = tostring(data.style or "joint")
    local didUse = playSmokeAction(label, style)
    if didUse then
        notify(("%s used. THC %d%%"):format(label, clamp(math.floor(tonumber(data.thc) or 1), 1, 100)), "success")
        applySmokeEffects(data)
    else
        notify("Cancelled.", "error")
    end

    ActiveSmoke = false
end)

RegisterNetEvent("hh_smoke_expansion:client:openDeviceMenu", function(deviceName, deviceData, options)
    if type(options) ~= "table" or #options < 1 then
        notify("No valid material available for this device.", "error")
        return
    end

    if lib and lib.registerContext then
        local ctxOptions = {}
        for i = 1, #options do
            local option = options[i]
            local label = tostring(option.label or option.item or "Material")
            local amount = math.max(1, math.floor(tonumber(option.amount) or 1))
            local thc = math.max(1, math.floor(tonumber(option.thc) or 1))
            ctxOptions[#ctxOptions + 1] = {
                title = ("%s (%dx)"):format(label, amount),
                description = ("Base THC %d%%"):format(thc),
                onSelect = function()
                    TriggerServerEvent("hh_smoke_expansion:server:consumeDeviceSource", deviceName, option.item)
                end
            }
        end

        lib.registerContext({
            id = "hh_smoke_expansion_device_menu",
            title = tostring((deviceData or {}).label or deviceName or "Device"),
            options = ctxOptions
        })
        lib.showContext("hh_smoke_expansion_device_menu")
        return
    end

    -- Fallback: use first available option.
    TriggerServerEvent("hh_smoke_expansion:server:consumeDeviceSource", deviceName, options[1].item)
end)

AddEventHandler("onResourceStop", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    clearAttachedProp()
    AnimpostfxStopAll()
    ResetTimecycleModifier()
    StopGameplayCamShaking(true)
    SetRunSprintMultiplierForPlayer(PlayerId(), 1.0)
    ClearPedTasks(PlayerPedId())
end)
