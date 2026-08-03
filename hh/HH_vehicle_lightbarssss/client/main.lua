local QBCore = exports['qb-core']:GetCoreObject()

local CurrentVehicle = 0
local YieldedVehicles = {}
local NextTrafficReactAt = 0
local ActiveSirenSoundIds = {}
local SpawnedLightbarProps = {}
local SelectedLightbarModel = nil
local HasWarnedMissingPropModel = false

local function trim(value)
    return (tostring(value or ''):gsub('^%s+', ''):gsub('%s+$', ''))
end

local function getDriverVehicle()
    local ped = PlayerPedId()
    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 then return 0 end
    if GetPedInVehicleSeat(vehicle, -1) ~= ped then return 0 end
    return vehicle
end

local function getPlate(vehicle)
    return trim(GetVehicleNumberPlateText(vehicle))
end

local function removeLightbarProp(vehicle)
    local prop = SpawnedLightbarProps[vehicle]
    if prop and DoesEntityExist(prop) then
        if IsEntityAVehicle(prop) then
            DeleteVehicle(prop)
        else
            DeleteEntity(prop)
        end
    end
    SpawnedLightbarProps[vehicle] = nil
end

local function getLightbarModel()
    if SelectedLightbarModel then
        return SelectedLightbarModel
    end

    local list = (Config.Prop and Config.Prop.ModelCandidates) or {}
    for _, modelName in ipairs(list) do
        local hash = joaat(modelName)
        if IsModelInCdimage(hash) and IsModelValid(hash) then
            SelectedLightbarModel = hash
            return SelectedLightbarModel
        end
    end

    if not HasWarnedMissingPropModel then
        HasWarnedMissingPropModel = true
        print(('[%s] No valid lightbar prop model found in Config.Prop.ModelCandidates.'):format(GetCurrentResourceName()))
    end

    return nil
end

local function ensureLightbarProp(vehicle)
    local existing = SpawnedLightbarProps[vehicle]
    if existing and DoesEntityExist(existing) then
        return existing
    end

    local model = getLightbarModel()
    if not model then return nil end

    if not HasModelLoaded(model) then
        RequestModel(model)
        local timeoutAt = GetGameTimer() + 3000
        while not HasModelLoaded(model) and GetGameTimer() < timeoutAt do
            Wait(0)
        end
    end

    if not HasModelLoaded(model) then
        return nil
    end

    local coords = GetEntityCoords(vehicle)
    local prop
    if Config.Prop and Config.Prop.SpawnAsVehicle then
        prop = CreateVehicle(model, coords.x, coords.y, coords.z + 1.0, GetEntityHeading(vehicle), false, false)
        if prop ~= 0 and DoesEntityExist(prop) then
            SetVehicleEngineOn(prop, false, true, true)
            SetVehicleUndriveable(prop, true)
            SetVehicleDoorsLocked(prop, 2)
        end
    else
        prop = CreateObjectNoOffset(model, coords.x, coords.y, coords.z + 1.0, false, false, false)
    end
    if prop == 0 or not DoesEntityExist(prop) then
        return nil
    end

    SetEntityAsMissionEntity(prop, true, true)
    SetEntityInvincible(prop, true)
    FreezeEntityPosition(prop, true)
    SetEntityCollision(prop, false, false)
    SetEntityCompletelyDisableCollision(prop, false, false)

    local a = (Config.Prop and Config.Prop.Attach) or {}
    local attachBone = 0
    if Config.Prop and Config.Prop.AttachBone and Config.Prop.AttachBone ~= '' then
        local boneIndex = GetEntityBoneIndexByName(vehicle, Config.Prop.AttachBone)
        if boneIndex and boneIndex ~= -1 then
            attachBone = boneIndex
        end
    end
    AttachEntityToEntity(
        prop, vehicle, attachBone,
        tonumber(a.x) or 0.0,
        tonumber(a.y) or 0.0,
        tonumber(a.z) or 0.92,
        tonumber(a.pitch) or 0.0,
        tonumber(a.roll) or 0.0,
        tonumber(a.yaw) or 0.0,
        false, false, false, false, 2, true
    )

    SpawnedLightbarProps[vehicle] = prop
    SetModelAsNoLongerNeeded(model)
    return prop
end

local function getRightVectorFromForward(fwd)
    -- Perpendicular in XY plane (right-hand side relative to forward).
    return vec3(fwd.y, -fwd.x, 0.0)
end

local function stopSirenForEntity(vehicle)
    SetVehicleHasMutedSirens(vehicle, false)
    SetVehicleSiren(vehicle, false)
    SetSirenWithNoDriver(vehicle, false)
    local soundId = ActiveSirenSoundIds[vehicle]
    if soundId then
        StopSound(soundId)
        ReleaseSoundId(soundId)
        ActiveSirenSoundIds[vehicle] = nil
    end
end

local function ensureGtaSirenForEntity(vehicle)
    local soundId = ActiveSirenSoundIds[vehicle]
    if soundId then
        if HasSoundFinished(soundId) then
            ReleaseSoundId(soundId)
            ActiveSirenSoundIds[vehicle] = nil
        else
            return
        end
    end

    soundId = GetSoundId()
    ActiveSirenSoundIds[vehicle] = soundId
    -- One-shot GTA siren pulse; avoids stuck looping handles on mute.
    PlaySoundFromEntity(soundId, 'VEHICLES_HORNS_SIREN_1', vehicle, 0, false, 0)
end

local function drawLightbarEffects(vehicle)
    local prop = SpawnedLightbarProps[vehicle]
    local left
    local right

    if prop and DoesEntityExist(prop) then
        left = GetOffsetFromEntityInWorldCoords(
            prop,
            -(tonumber(Config.Light.PropLateralOffset) or 0.34),
            0.0,
            tonumber(Config.Light.PropVerticalOffset) or 0.04
        )
        right = GetOffsetFromEntityInWorldCoords(
            prop,
            tonumber(Config.Light.PropLateralOffset) or 0.34,
            0.0,
            tonumber(Config.Light.PropVerticalOffset) or 0.04
        )
    else
        local model = GetEntityModel(vehicle)
        local minDim, maxDim = GetModelDimensions(model)

        left = GetOffsetFromEntityInWorldCoords(
            vehicle,
            minDim.x * Config.Light.LateralOffsetFactor,
            maxDim.y * Config.Light.ForwardOffsetFactor,
            maxDim.z + Config.Light.HeightOffset
        )

        right = GetOffsetFromEntityInWorldCoords(
            vehicle,
            maxDim.x * Config.Light.LateralOffsetFactor,
            maxDim.y * Config.Light.ForwardOffsetFactor,
            maxDim.z + Config.Light.HeightOffset
        )
    end

    local phase = math.floor(GetGameTimer() / Config.Light.SwapMs) % 2
    local lensCfg = Config.Light and Config.Light.LensGlow or {}
    local lensEnabled = lensCfg.Enabled ~= false
    local lensSize = tonumber(lensCfg.Size) or 0.065
    local lensAlpha = tonumber(lensCfg.Alpha) or 220
    local bright = tonumber(lensCfg.Brightness) or 180
    local dim = math.floor(bright * 0.35)
    if phase == 0 then
        DrawLightWithRange(left.x, left.y, left.z, 255, 30, 30, Config.Light.Range, Config.Light.Intensity)
        DrawLightWithRange(right.x, right.y, right.z, 40, 80, 255, Config.Light.Range, Config.Light.Intensity)
        if lensEnabled then
            DrawMarker(28, left.x, left.y, left.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, lensSize, lensSize, lensSize, bright, 20, 20, lensAlpha, false, false, 2, false, nil, nil, false)
            DrawMarker(28, right.x, right.y, right.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, lensSize, lensSize, lensSize, 30, 70, dim, math.floor(lensAlpha * 0.8), false, false, 2, false, nil, nil, false)
        end
    else
        DrawLightWithRange(left.x, left.y, left.z, 40, 80, 255, Config.Light.Range, Config.Light.Intensity)
        DrawLightWithRange(right.x, right.y, right.z, 255, 30, 30, Config.Light.Range, Config.Light.Intensity)
        if lensEnabled then
            DrawMarker(28, left.x, left.y, left.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, lensSize, lensSize, lensSize, 30, 70, dim, math.floor(lensAlpha * 0.8), false, false, 2, false, nil, nil, false)
            DrawMarker(28, right.x, right.y, right.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, lensSize, lensSize, lensSize, bright, 20, 20, lensAlpha, false, false, 2, false, nil, nil, false)
        end
    end
end

local function shouldAffectTrafficVehicle(vehicle, driverPed)
    if vehicle == 0 or driverPed == 0 then return false end
    if IsPedAPlayer(driverPed) then return false end
    if IsEntityDead(driverPed) or IsEntityDead(vehicle) then return false end
    local class = GetVehicleClass(vehicle)
    if class == 13 or class == 14 or class == 15 or class == 16 or class == 21 then return false end
    if class == 18 then return false end -- ignore emergency vehicles
    return true
end

local function setYieldState(vehicle, enabled)
    if not DoesEntityExist(vehicle) then return end
    SetVehicleBrakeLights(vehicle, enabled)
    SetVehicleIndicatorLights(vehicle, 0, enabled) -- right indicator
    if not enabled then
        SetVehicleIndicatorLights(vehicle, 1, false)
    end
end

local function shouldKeepYieldForActiveSirens(targetVehicle, sirenVehicles, _, resumeDistance)
    if not DoesEntityExist(targetVehicle) then return false end

    local targetCoords = GetEntityCoords(targetVehicle)

    for _, sirenVehicle in ipairs(sirenVehicles) do
        if DoesEntityExist(sirenVehicle) and targetVehicle ~= sirenVehicle then
            local sourceCoords = GetEntityCoords(sirenVehicle)
            local dx = sourceCoords.x - targetCoords.x
            local dy = sourceCoords.y - targetCoords.y
            local dz = sourceCoords.z - targetCoords.z
            local dist = math.sqrt((dx * dx) + (dy * dy) + (dz * dz))

            -- Strict distance lock: do not release until the siren vehicle is far enough away.
            if dist <= resumeDistance then
                return true
            end
        end
    end

    return false
end

local function applyTrafficReactionForSirenVehicles(sirenVehicles)
    if not Config.Traffic or not Config.Traffic.Enabled then return end
    local now = GetGameTimer()
    local radius = tonumber(Config.Traffic.Radius) or 65.0
    local slowFactor = tonumber(Config.Traffic.SlowFactor) or 0.55
    local pullRight = tonumber(Config.Traffic.PullRightOffset) or 3.5
    local pullAhead = tonumber(Config.Traffic.PullAheadOffset) or 11.0
    local resumeDistance = tonumber(Config.Traffic.ResumeDistance) or 45.0

    local vehicles = GetGamePool('CVehicle')
    for _, targetVehicle in ipairs(vehicles) do
        if DoesEntityExist(targetVehicle) then
            local driver = GetPedInVehicleSeat(targetVehicle, -1)
            if shouldAffectTrafficVehicle(targetVehicle, driver) then
                local targetCoords = GetEntityCoords(targetVehicle)
                local shouldYield = false

                for _, sirenVehicle in ipairs(sirenVehicles) do
                    if DoesEntityExist(sirenVehicle) and targetVehicle ~= sirenVehicle then
                        local sourceCoords = GetEntityCoords(sirenVehicle)
                        local sourceFwd = GetEntityForwardVector(sirenVehicle)
                        local sourceRight = getRightVectorFromForward(sourceFwd)
                        local targetFwd = GetEntityForwardVector(targetVehicle)

                        local dx = targetCoords.x - sourceCoords.x
                        local dy = targetCoords.y - sourceCoords.y
                        local dz = targetCoords.z - sourceCoords.z
                        local dist = math.sqrt((dx * dx) + (dy * dy) + (dz * dz))

                        if dist <= radius then
                            local forwardDist = (sourceFwd.x * dx) + (sourceFwd.y * dy) + (sourceFwd.z * dz)
                            local lateralDist = (sourceRight.x * dx) + (sourceRight.y * dy) + (sourceRight.z * dz)
                            local headingDot = (sourceFwd.x * targetFwd.x) + (sourceFwd.y * targetFwd.y) + (sourceFwd.z * targetFwd.z)

                            -- Only affect traffic ahead, in approximately the same lane and same direction.
                            if forwardDist > 0.0 and math.abs(lateralDist) <= 3.6 and headingDot > 0.45 then
                                shouldYield = true
                                break
                            end
                        end
                    end
                end

                if shouldYield then
                    local speed = GetEntitySpeed(targetVehicle)
                    if speed > 8.0 then
                        SetVehicleForwardSpeed(targetVehicle, speed * slowFactor)
                    end

                    local existing = YieldedVehicles[targetVehicle]
                    if existing and type(existing) == 'table' then
                        -- Already yielding; just keep it active instead of resetting its task.
                        setYieldState(targetVehicle, true)
                    else
                        -- Push AI traffic to the right shoulder-ish lane ahead of its current heading.
                        local fwd = GetEntityForwardVector(targetVehicle)
                        local right = getRightVectorFromForward(fwd)
                        local dest = vec3(
                            targetCoords.x + (right.x * pullRight) + (fwd.x * pullAhead),
                            targetCoords.y + (right.y * pullRight) + (fwd.y * pullAhead),
                            targetCoords.z
                        )

                        -- Step 1: move to the right shoulder-ish destination once.
                        TaskVehicleDriveToCoord(driver, targetVehicle, dest.x, dest.y, dest.z, 12.0, 0, GetEntityModel(targetVehicle), 786603, 3.0, true)
                        SetPedKeepTask(driver, true)

                        setYieldState(targetVehicle, true)
                        YieldedVehicles[targetVehicle] = {
                            dest = dest,
                            stage = 'pulling'
                        }
                    end
                end
            end
        end
    end

    for vehicle, data in pairs(YieldedVehicles) do
        if not DoesEntityExist(vehicle) or type(data) ~= 'table' then
            setYieldState(vehicle, false)
            YieldedVehicles[vehicle] = nil
        else
            local d = data.dest
            if d then
                local vPos = GetEntityCoords(vehicle)
                local distToDest = #(vPos - d)
                -- Step 2: once they've pulled right enough, make them stop there.
                if distToDest <= 5.5 and data.stage ~= 'stopped' then
                    local driver = GetPedInVehicleSeat(vehicle, -1)
                    if driver ~= 0 and not IsPedAPlayer(driver) then
                        ClearPedTasks(driver)
                        TaskVehicleTempAction(driver, vehicle, 27, 1300)
                        SetVehicleForwardSpeed(vehicle, 0.0)
                        data.stage = 'stopped'
                    end
                end
            end

            local keepYielding = shouldKeepYieldForActiveSirens(vehicle, sirenVehicles, radius, resumeDistance)
            if keepYielding then
                setYieldState(vehicle, true)
                if data.stage == 'stopped' then
                    local driver = GetPedInVehicleSeat(vehicle, -1)
                    if driver ~= 0 and not IsPedAPlayer(driver) then
                        TaskVehicleTempAction(driver, vehicle, 27, 900)
                        SetVehicleForwardSpeed(vehicle, 0.0)
                    end
                end
            else
                setYieldState(vehicle, false)
                YieldedVehicles[vehicle] = nil
            end
        end
    end
end

RegisterNetEvent('hh-lightbar:client:useInstallItem', function()
    local vehicle = getDriverVehicle()
    if vehicle == 0 then
        QBCore.Functions.Notify('You must be in the driver seat of a vehicle.', 'error')
        return
    end

    local plate = getPlate(vehicle)
    QBCore.Functions.TriggerCallback('hh-lightbar:server:isInstalled', function(installed)
        if installed then
            QBCore.Functions.Notify(('Lightbar already installed on %s.'):format(plate), 'error')
            return
        end

        local netId = NetworkGetNetworkIdFromEntity(vehicle)
        QBCore.Functions.Progressbar('install_portable_lightbar', 'Installing portable lightbar...', Config.InstallDurationMs, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, {}, {}, {}, function()
            TriggerServerEvent('hh-lightbar:server:finishInstall', netId)
        end, function()
            QBCore.Functions.Notify('Installation cancelled.', 'error')
        end)
    end, plate)
end)

RegisterCommand(Config.Commands.ToggleLightbar, function()
    local vehicle = getDriverVehicle()
    if vehicle == 0 then
        QBCore.Functions.Notify('You must be driving a vehicle.', 'error')
        return
    end

    TriggerServerEvent('hh-lightbar:server:toggleLightbar', NetworkGetNetworkIdFromEntity(vehicle))
end, false)

RegisterCommand(Config.Commands.ToggleSiren, function()
    local vehicle = getDriverVehicle()
    if vehicle == 0 then
        QBCore.Functions.Notify('You must be driving a vehicle.', 'error')
        return
    end

    TriggerServerEvent('hh-lightbar:server:toggleSiren', NetworkGetNetworkIdFromEntity(vehicle))
end, false)

RegisterKeyMapping(Config.Commands.ToggleLightbar, 'Toggle portable lightbar', 'keyboard', Config.Keys and Config.Keys.ToggleLightbar or 'F6')
RegisterKeyMapping(Config.Commands.ToggleSiren, 'Toggle portable lightbar siren', 'keyboard', Config.Keys and Config.Keys.ToggleSiren or 'F7')

CreateThread(function()
    while true do
        local vehicle = getDriverVehicle()
        if vehicle ~= 0 and vehicle ~= CurrentVehicle then
            CurrentVehicle = vehicle
            TriggerServerEvent('hh-lightbar:server:syncCurrentVehicle', NetworkGetNetworkIdFromEntity(vehicle))
        elseif vehicle == 0 then
            CurrentVehicle = 0
        end
        Wait(800)
    end
end)

CreateThread(function()
    while true do
        local playerCoords = GetEntityCoords(PlayerPedId())
        local vehicles = GetGamePool('CVehicle')
        local activeSirenVehicles = {}

        for _, vehicle in ipairs(vehicles) do
            if DoesEntityExist(vehicle) then
                local coords = GetEntityCoords(vehicle)
                if #(coords - playerCoords) < 180.0 then
                    local state = Entity(vehicle).state.hh_lightbar
                    if type(state) == 'table' then
                        if state.installed then
                            ensureLightbarProp(vehicle)
                        else
                            removeLightbarProp(vehicle)
                        end

                        if state.enabled then
                            drawLightbarEffects(vehicle)

                            if state.siren then
                                -- Keep native siren disabled to avoid double-layering; use one GTA siren source.
                                SetVehicleHasMutedSirens(vehicle, false)
                                SetSirenWithNoDriver(vehicle, false)
                                SetVehicleSiren(vehicle, false)
                                ensureGtaSirenForEntity(vehicle)
                                activeSirenVehicles[#activeSirenVehicles + 1] = vehicle
                            else
                                stopSirenForEntity(vehicle)
                            end
                        else
                            stopSirenForEntity(vehicle)
                        end
                    else
                        removeLightbarProp(vehicle)
                        stopSirenForEntity(vehicle)
                    end
                else
                    removeLightbarProp(vehicle)
                    stopSirenForEntity(vehicle)
                end
            end
        end

        if Config.Traffic and Config.Traffic.Enabled then
            local now = GetGameTimer()
            if #activeSirenVehicles > 0 and now >= NextTrafficReactAt then
                applyTrafficReactionForSirenVehicles(activeSirenVehicles)
                NextTrafficReactAt = now + (tonumber(Config.Traffic.ReactTickMs) or 900)
            elseif #activeSirenVehicles == 0 then
                for vehicle, _ in pairs(YieldedVehicles) do
                    setYieldState(vehicle, false)
                    YieldedVehicles[vehicle] = nil
                end
            end
        end

        Wait(0)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    local vehicles = GetGamePool('CVehicle')
    for _, vehicle in ipairs(vehicles) do
        if DoesEntityExist(vehicle) then
            SetVehicleHasMutedSirens(vehicle, false)
            SetVehicleSiren(vehicle, false)
        end
    end
    for vehicle, soundId in pairs(ActiveSirenSoundIds) do
        StopSound(soundId)
        ReleaseSoundId(soundId)
        ActiveSirenSoundIds[vehicle] = nil
    end
    for vehicle, _ in pairs(SpawnedLightbarProps) do
        removeLightbarProp(vehicle)
    end
    for vehicle, _ in pairs(YieldedVehicles) do
        setYieldState(vehicle, false)
        YieldedVehicles[vehicle] = nil
    end
end)
