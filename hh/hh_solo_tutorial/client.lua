local QBCore = nil
local running = false
local completed = false
local stageIndex = 0
local stageStartTime = 0
local movementStartCoords = nil
local tutorialVehicle = nil
local tutorialPed = nil
local tutorialBlip = nil
local route = {}
local currentCheckpoint = 1
local altHoldStart = nil
local targetAdded = false
local autoStarted = false
local autoDriveActive = false
local autoDriveDestination = nil
local autoDriveBlip = nil
local autoDriveStartedAt = 0
local lastGpsRefresh = 0

local stages = {
    {
        key = 'welcome',
        title = 'Welcome to Hallowed Hills',
        text = 'This quick solo tutorial teaches movement, basic controls, driving, and third-eye / ALT interaction.',
        keys = {
            { key = 'E', label = 'Continue' },
            { key = 'ESC', label = 'Pause menu' },
            { key = 'M', label = 'Map' }
        }
    },
    {
        key = 'movement',
        title = 'Basic Movement',
        text = 'Walk around a little and tap SHIFT while moving. This confirms you know movement and sprint.',
        keys = {
            { key = 'W A S D', label = 'Move' },
            { key = 'SHIFT', label = 'Sprint' },
            { key = 'SPACE', label = 'Jump / climb' }
        }
    },
    {
        key = 'interact',
        title = 'Basic Interaction',
        text = 'Press E to interact. Many Hallowed Hills menus, doors, shops, and prompts use this style of interaction.',
        keys = {
            { key = 'E', label = 'Interact / confirm' },
            { key = 'BACKSPACE', label = 'Back / close menu' }
        }
    },
    {
        key = 'vehicle_intro',
        title = 'Vehicle Basics',
        text = 'You will get a tutorial car. Get in, accelerate, steer, and brake/reverse to learn the basics.',
        keys = {
            { key = 'F', label = 'Enter / exit vehicle' },
            { key = 'W', label = 'Accelerate' },
            { key = 'S', label = 'Brake / reverse' },
            { key = 'A / D', label = 'Steer' }
        }
    },
    {
        key = 'driving',
        title = 'Drive the Route',
        text = 'Follow the purple checkpoints. The GPS will update as you go. If the marker lands weird, use F9 or /hhtutorialnext.',
        keys = {
            { key = 'W', label = 'Accelerate' },
            { key = 'S', label = 'Brake / reverse' },
            { key = 'A / D', label = 'Steer' },
            { key = 'H', label = 'Horn' }
        }
    },
    {
        key = 'auto_drive',
        title = 'Auto-Drive Basics',
        text = 'Now try the Hallowed Hills auto-drive helper. Stay in the tutorial car, press B, and let the vehicle drive itself to the purple GPS marker. If GPS gets weird, F9 skips this step.',
        keys = {
            { key = 'B', label = 'Start / stop auto-drive' },
            { key = 'GPS', label = 'Follow waypoint' },
            { key = 'W / S', label = 'Take control anytime' }
        }
    },
    {
        key = 'third_eye',
        title = 'Third Eye / ALT Interaction',
        text = 'Walk to the tutorial guide and hold LEFT ALT. If qb-target or ox_target is running, use the target option too.',
        keys = {
            { key = 'LEFT ALT', label = 'Third eye / target' },
            { key = 'Mouse', label = 'Look at target' }
        }
    },
    {
        key = 'finish',
        title = 'Tutorial Complete',
        text = 'You learned the basics. You can restart this any time with /hhtutorial or reset completion with /hhtutorialreset.',
        keys = {
            { key = 'E', label = 'Finish' }
        }
    }
}

local function getCore()
    if QBCore then return QBCore end
    if Config.UseQBCoreNotify and GetResourceState('qb-core') == 'started' then
        local ok, obj = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok and obj then QBCore = obj end
    end
    return QBCore
end

local function notify(msg, msgType)
    local core = getCore()
    if core and core.Functions and core.Functions.Notify then
        core.Functions.Notify(msg, msgType or 'primary', 3500)
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function kvpCompleted()
    if not Config.SaveCompletion then return false end
    return GetResourceKvpInt(Config.KvpKey) == 1
end

local function setKvpCompleted(value)
    if not Config.SaveCompletion then return end
    SetResourceKvpInt(Config.KvpKey, value and 1 or 0)
end

local function sendUi(payload)
    payload.brand = Config.BrandName
    payload.subtitle = Config.Subtitle
    payload.primaryColor = Config.PrimaryColor
    SendNUIMessage(payload)
end

local function updateUi(extra)
    if not running then return end
    local stage = stages[stageIndex]
    if not stage then return end

    local displayKeys = {}
    for _, item in ipairs(stage.keys or {}) do
        displayKeys[#displayKeys + 1] = item
    end

    if Config.ShowFailSafeKeys then
        displayKeys[#displayKeys + 1] = { key = Config.NextKey or '/hhtutorialnext', label = 'Next step' }
        displayKeys[#displayKeys + 1] = { key = Config.SkipKey or '/hhtutorialskip', label = 'Skip tutorial' }
    end

    local hint = extra and extra.hint or nil
    if Config.ShowFailSafeHint then
        local fallback = ('Stuck? Use /%s. Skip all: /%s.'):format(Config.NextCommand or 'hhtutorialnext', Config.SkipCommand or 'hhtutorialskip')
        if hint and hint ~= '' then
            hint = hint .. '  |  ' .. fallback
        else
            hint = fallback
        end
    end

    local payload = {
        action = 'update',
        visible = true,
        stage = stageIndex,
        total = #stages,
        title = stage.title,
        text = stage.text,
        keys = displayKeys,
        hint = hint,
        progressText = extra and extra.progressText or nil
    }

    sendUi(payload)
end

local function hideUi()
    sendUi({ action = 'hide' })
end

local function draw3dText(coords, text)
    local onScreen, x, y = World3dToScreen2d(coords.x, coords.y, coords.z)
    if not onScreen then return end

    SetTextScale(0.34, 0.34)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 230)
    SetTextCentre(true)
    SetTextDropshadow(0, 0, 0, 0, 255)
    SetTextEdge(2, 0, 0, 0, 150)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

local function requestModel(modelHash)
    if not IsModelInCdimage(modelHash) then return false end
    RequestModel(modelHash)
    local timeout = GetGameTimer() + 8000
    while not HasModelLoaded(modelHash) do
        Wait(25)
        if GetGameTimer() > timeout then return false end
    end
    return true
end

local function groundCoord(coords)
    local found, groundZ = GetGroundZFor_3dCoord(coords.x, coords.y, coords.z + 50.0, false)
    if found then
        return vector3(coords.x, coords.y, groundZ + 0.25)
    end
    return coords
end

local function cleanupTarget()
    if tutorialPed and DoesEntityExist(tutorialPed) then
        if Config.EnableTargetResourceTeaching and targetAdded then
            if GetResourceState('qb-target') == 'started' then
                pcall(function()
                    exports['qb-target']:RemoveTargetEntity(tutorialPed)
                end)
            end
            if GetResourceState('ox_target') == 'started' then
                pcall(function()
                    exports.ox_target:removeLocalEntity(tutorialPed, 'hh_solo_tutorial_eye')
                end)
            end
        end
        DeleteEntity(tutorialPed)
    end

    tutorialPed = nil
    targetAdded = false
end

local function clearGpsRoute()
    if Config.ClearWaypointsOnStop then
        ClearGpsPlayerWaypoint()
    end

    if Config.UseGpsMultiRoute then
        ClearGpsMultiRoute()
        SetGpsMultiRouteRender(false)
    end
end

local function startGpsRoute(coords)
    lastGpsRefresh = GetGameTimer()

    if Config.UseGpsMultiRoute then
        ClearGpsMultiRoute()
        StartGpsMultiRoute(83, true, true)
        AddPointToGpsMultiRoute(coords.x, coords.y, coords.z)
        SetGpsMultiRouteRender(true)
    end

    SetNewWaypoint(coords.x, coords.y)
end

local function refreshGpsRoute(coords, force)
    if not coords then return end
    if force or (GetGameTimer() - lastGpsRefresh) >= (Config.GpsRefreshMs or 10000) then
        startGpsRoute(coords)
    end
end

local function cleanupBlip()
    if tutorialBlip and DoesBlipExist(tutorialBlip) then
        RemoveBlip(tutorialBlip)
    end
    tutorialBlip = nil
    clearGpsRoute()
end

local function cleanupAutoDrive()
    autoDriveActive = false
    autoDriveDestination = nil
    autoDriveStartedAt = 0

    if autoDriveBlip and DoesBlipExist(autoDriveBlip) then
        RemoveBlip(autoDriveBlip)
    end
    autoDriveBlip = nil

    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        ClearPedTasks(ped)
    end
end

local function cleanupTutorial()
    cleanupTarget()
    cleanupBlip()
    cleanupAutoDrive()

    if Config.CleanupVehicleOnFinish and tutorialVehicle and DoesEntityExist(tutorialVehicle) then
        DeleteEntity(tutorialVehicle)
    end

    tutorialVehicle = nil
    route = {}
    currentCheckpoint = 1
    altHoldStart = nil
end

local function makeBlip(coords, label, sprite)
    cleanupBlip()
    tutorialBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(tutorialBlip, sprite or 280)
    SetBlipColour(tutorialBlip, 83)
    SetBlipScale(tutorialBlip, 0.85)
    SetBlipRoute(tutorialBlip, true)
    SetBlipRouteColour(tutorialBlip, 83)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label or 'HH Tutorial')
    EndTextCommandSetBlipName(tutorialBlip)
    startGpsRoute(coords)
end

local function roadCoordNear(target)
    local ok, found, nodeCoords = pcall(function()
        return GetClosestVehicleNode(target.x, target.y, target.z, 1, 3.0, 0)
    end)

    if ok and found and nodeCoords then
        return groundCoord(nodeCoords)
    end

    return groundCoord(target)
end

local function roadVehicleSpawnCoord(target, fallbackHeading)
    if Config.VehicleSpawnOnRoad == false then
        return groundCoord(target), fallbackHeading
    end

    local maxDistance = Config.VehicleSpawnMaxNodeDistance or 45.0

    local ok, found, nodeCoords, nodeHeading = pcall(function()
        return GetClosestVehicleNodeWithHeading(target.x, target.y, target.z, 1, 3.0, 0)
    end)

    if ok and found and nodeCoords and #(nodeCoords - target) <= maxDistance then
        return groundCoord(nodeCoords), nodeHeading or fallbackHeading
    end

    -- Try the next few road nodes so the car does not spawn on grass, sidewalks, or props.
    for i = 1, 12 do
        local nthOk, nthFound, nthCoords, nthHeading = pcall(function()
            return GetNthClosestVehicleNodeWithHeading(target.x, target.y, target.z, i, 1, 3.0, 0)
        end)

        if nthOk and nthFound and nthCoords and #(nthCoords - target) <= maxDistance then
            local blocked = IsAnyVehicleNearPoint(nthCoords.x, nthCoords.y, nthCoords.z, 4.0)
            if not blocked then
                return groundCoord(nthCoords), nthHeading or fallbackHeading
            end
        end
    end

    -- Last-resort fallback. This should only happen in interiors or areas with no nearby road nodes.
    return groundCoord(target), fallbackHeading
end

local function spawnTutorialVehicle()
    if not Config.SpawnTutorialVehicle then return end
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local forward = GetEntityForwardVector(ped)
    local preferredSpawn = coords + (forward * (Config.VehicleSpawnDistance or 12.0))
    local spawnCoords
    spawnCoords, heading = roadVehicleSpawnCoord(preferredSpawn, heading)

    local model = joaat(Config.TutorialVehicle)
    if not IsModelInCdimage(model) or not IsModelAVehicle(model) then
        notify(('Tutorial vehicle "%s" was not found. Using fallback.'):format(Config.TutorialVehicle), 'error')
        model = joaat(Config.FallbackVehicle)
    end

    if not requestModel(model) then
        notify('Could not load tutorial vehicle model.', 'error')
        return
    end

    tutorialVehicle = CreateVehicle(model, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading, true, false)
    SetEntityHeading(tutorialVehicle, heading)
    SetVehicleOnGroundProperly(tutorialVehicle)
    SetEntityAsMissionEntity(tutorialVehicle, true, true)
    SetVehicleNumberPlateText(tutorialVehicle, 'HH TUT')
    SetVehicleEngineOn(tutorialVehicle, true, true, false)
    SetPedIntoVehicle(ped, tutorialVehicle, -1)
    SetModelAsNoLongerNeeded(model)
end

local function buildRoute()
    local ped = PlayerPedId()
    local base = GetEntityCoords(ped)
    local heading = math.rad(GetEntityHeading(ped))

    local forward = vector3(-math.sin(heading), math.cos(heading), 0.0)
    local right = vector3(math.cos(heading), math.sin(heading), 0.0)

    local routeCount = math.floor(tonumber(Config.FreeDriveCheckpointCount) or 1)
    routeCount = math.max(1, math.min(routeCount, 3))

    local candidates = {
        roadCoordNear(base + (forward * Config.RouteDistance1)),
        roadCoordNear(base + (forward * Config.RouteDistance2) + (right * 18.0)),
        roadCoordNear(base + (forward * Config.RouteDistance3))
    }

    route = {}
    for i = 1, routeCount do
        route[#route + 1] = candidates[i]
    end

    currentCheckpoint = 1
    makeBlip(route[currentCheckpoint], 'HH Tutorial Checkpoint', 280)
end

local function makeAutoDriveBlip(coords)
    if autoDriveBlip and DoesBlipExist(autoDriveBlip) then
        RemoveBlip(autoDriveBlip)
    end

    autoDriveBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(autoDriveBlip, 225)
    SetBlipColour(autoDriveBlip, 83)
    SetBlipScale(autoDriveBlip, 0.85)
    SetBlipRoute(autoDriveBlip, true)
    SetBlipRouteColour(autoDriveBlip, 83)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('HH Auto-Drive Destination')
    EndTextCommandSetBlipName(autoDriveBlip)
    startGpsRoute(coords)
end

local function setupAutoDriveLesson()
    cleanupBlip()
    cleanupAutoDrive()

    local ped = PlayerPedId()
    local base = GetEntityCoords(ped)
    local heading = math.rad(GetEntityHeading(ped))
    local forward = vector3(-math.sin(heading), math.cos(heading), 0.0)
    local right = vector3(math.cos(heading), math.sin(heading), 0.0)

    autoDriveDestination = roadCoordNear(base + (forward * Config.AutoDriveDistance) + (right * Config.AutoDriveSideOffset))
    makeAutoDriveBlip(autoDriveDestination)
end

local function startAutoDrive()
    if not autoDriveDestination then
        setupAutoDriveLesson()
    end

    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh == 0 then
        notify('Get in the tutorial vehicle first, then press B.', 'error')
        return false
    end

    if GetPedInVehicleSeat(veh, -1) ~= ped then
        notify('Auto-drive needs you in the driver seat.', 'error')
        return false
    end

    SetVehicleEngineOn(veh, true, true, false)
    TaskVehicleDriveToCoordLongrange(
        ped,
        veh,
        autoDriveDestination.x,
        autoDriveDestination.y,
        autoDriveDestination.z,
        Config.AutoDriveSpeed,
        Config.AutoDriveDrivingStyle,
        Config.AutoDriveStopRange
    )

    autoDriveActive = true
    autoDriveStartedAt = GetGameTimer()
    notify('Auto-drive started. The car will follow the purple GPS marker.', 'success')
    return true
end

local function stopAutoDrive(showNotice)
    if not autoDriveActive then return end
    autoDriveActive = false
    autoDriveStartedAt = 0
    ClearPedTasks(PlayerPedId())
    if showNotice then
        notify('Auto-drive stopped. Manual control returned.', 'primary')
    end
end

local function spawnTutorialGuide()
    cleanupTarget()
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local heading = GetEntityHeading(ped)
    local forward = GetEntityForwardVector(ped)
    local spawnCoords = groundCoord(coords + (forward * 4.0))

    local model = joaat('s_m_m_highsec_01')
    if not requestModel(model) then
        notify('Could not load tutorial guide.', 'error')
        return
    end

    tutorialPed = CreatePed(4, model, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading + 180.0, false, true)
    SetEntityAsMissionEntity(tutorialPed, true, true)
    SetBlockingOfNonTemporaryEvents(tutorialPed, true)
    SetPedCanRagdoll(tutorialPed, false)
    FreezeEntityPosition(tutorialPed, true)
    SetEntityInvincible(tutorialPed, true)
    TaskStartScenarioInPlace(tutorialPed, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    SetModelAsNoLongerNeeded(model)

    makeBlip(spawnCoords, 'HH Tutorial Guide', 280)

    if Config.EnableTargetResourceTeaching then
        if GetResourceState('qb-target') == 'started' then
            local ok = pcall(function()
                exports['qb-target']:AddTargetEntity(tutorialPed, {
                    options = {
                        {
                            type = 'client',
                            event = 'hh_solo_tutorial:thirdEyeUsed',
                            icon = 'fas fa-eye',
                            label = 'Use Third Eye'
                        }
                    },
                    distance = 2.5
                })
            end)
            targetAdded = ok or targetAdded
        end

        if GetResourceState('ox_target') == 'started' then
            local ok = pcall(function()
                exports.ox_target:addLocalEntity(tutorialPed, {
                    {
                        name = 'hh_solo_tutorial_eye',
                        icon = 'fa-solid fa-eye',
                        label = 'Use Third Eye',
                        distance = 2.5,
                        onSelect = function()
                            TriggerEvent('hh_solo_tutorial:thirdEyeUsed')
                        end
                    }
                })
            end)
            targetAdded = ok or targetAdded
        end
    end
end

local function advanceStage()
    stageIndex = stageIndex + 1
    stageStartTime = GetGameTimer()
    altHoldStart = nil

    local stage = stages[stageIndex]
    if not stage then
        running = false
        completed = true
        setKvpCompleted(true)
        cleanupTutorial()
        hideUi()
        notify('HH tutorial complete.', 'success')
        return
    end

    if stage.key == 'movement' then
        movementStartCoords = GetEntityCoords(PlayerPedId())
    elseif stage.key == 'vehicle_intro' then
        spawnTutorialVehicle()
    elseif stage.key == 'driving' then
        buildRoute()
    elseif stage.key == 'auto_drive' then
        setupAutoDriveLesson()
    elseif stage.key == 'third_eye' then
        cleanupBlip()
        cleanupAutoDrive()
        spawnTutorialGuide()
    elseif stage.key == 'finish' then
        cleanupBlip()
        cleanupTarget()
    end

    updateUi()
end

local function startTutorial(force)
    if running then
        notify('Tutorial is already running.', 'primary')
        return
    end

    if not force and kvpCompleted() then
        notify('Tutorial already completed. Use /' .. Config.ResetCommand .. ' to make it auto-start again.', 'primary')
        return
    end

    cleanupTutorial()
    running = true
    completed = false
    stageIndex = 0
    sendUi({ action = 'show' })
    notify('Starting HH tutorial.', 'primary')
    advanceStage()
end

local function stopTutorial(markComplete)
    if not running then return end
    running = false
    completed = markComplete or false
    if markComplete then setKvpCompleted(true) end
    cleanupTutorial()
    hideUi()
end

local function registerCommandList(names, callback)
    for _, commandName in ipairs(names or {}) do
        if commandName and commandName ~= '' then
            RegisterCommand(commandName, callback, false)
        end
    end
end

local function skipWholeTutorial()
    if not running then
        setKvpCompleted(true)
        hideUi()
        notify('HH tutorial marked complete.', 'success')
        return
    end

    stopTutorial(true)
    notify('HH tutorial skipped and marked complete.', 'success')
end

local function skipCurrentStep()
    if not running then
        notify('HH tutorial is not running. Use /' .. Config.StartCommand .. ' to start.', 'primary')
        return
    end

    local stage = stages[stageIndex]
    notify(('Skipped tutorial step: %s'):format(stage and stage.title or 'current step'), 'primary')
    advanceStage()
end

RegisterCommand(Config.StartCommand, function()
    startTutorial(true)
end, false)

RegisterCommand(Config.ResetCommand, function()
    setKvpCompleted(false)
    notify('HH tutorial completion reset. Run /' .. Config.StartCommand .. ' to start.', 'success')
end, false)

registerCommandList(Config.SkipAliases or { Config.SkipCommand }, skipWholeTutorial)
registerCommandList(Config.NextAliases or { Config.NextCommand }, skipCurrentStep)

if Config.RegisterKeybinds then
    RegisterKeyMapping(Config.NextCommand, 'HH Tutorial: skip current step', 'keyboard', Config.NextKey or 'F9')
    RegisterKeyMapping(Config.SkipCommand, 'HH Tutorial: skip whole tutorial', 'keyboard', Config.SkipKey or 'F10')
end

RegisterNetEvent('hh_solo_tutorial:thirdEyeUsed', function()
    if running and stages[stageIndex] and stages[stageIndex].key == 'third_eye' then
        notify('Third eye interaction learned.', 'success')
        advanceStage()
    end
end)

AddEventHandler('playerSpawned', function()
    if autoStarted or not Config.AutoStart then return end
    autoStarted = true

    CreateThread(function()
        Wait(Config.StartDelay)
        if not kvpCompleted() then
            startTutorial(false)
        end
    end)
end)

CreateThread(function()
    while true do
        if not running then
            Wait(500)
        else
            Wait(0)
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local stage = stages[stageIndex]

            if not stage then
                Wait(250)
            elseif stage.key == 'welcome' then
                updateUi({ hint = 'Press E to begin.' })
                if IsControlJustPressed(0, Config.InteractControl) then
                    advanceStage()
                end
            elseif stage.key == 'movement' then
                local dist = 0.0
                if movementStartCoords then
                    dist = #(coords - movementStartCoords)
                end
                local sprinting = IsControlPressed(0, Config.SprintControl) and (IsPedWalking(ped) or IsPedRunning(ped) or IsPedSprinting(ped))
                updateUi({ progressText = ('Movement: %.1f / %.1f meters'):format(dist, Config.MovementDistance) })
                if dist >= Config.MovementDistance and sprinting then
                    notify('Movement basics complete.', 'success')
                    advanceStage()
                end
            elseif stage.key == 'interact' then
                updateUi({ hint = 'Press E to interact.' })
                DrawMarker(2, coords.x, coords.y, coords.z + 1.1, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.35, 0.35, 0.35, 139, 92, 246, 190, true, true, 2, false, nil, nil, false)
                if IsControlJustPressed(0, Config.InteractControl) then
                    notify('Interaction basics complete.', 'success')
                    advanceStage()
                end
            elseif stage.key == 'vehicle_intro' then
                local veh = GetVehiclePedIsIn(ped, false)
                local inVehicle = veh ~= 0
                local speedMph = inVehicle and (GetEntitySpeed(veh) * 2.236936) or 0.0
                local steering = IsControlPressed(0, 63) or IsControlPressed(0, 64)
                local braking = IsControlPressed(0, 72)

                updateUi({ progressText = ('Speed: %.0f MPH'):format(speedMph) })

                if inVehicle and speedMph >= 8.0 and steering and braking then
                    notify('Vehicle basics complete.', 'success')
                    advanceStage()
                end
            elseif stage.key == 'driving' then
                local cp = route[currentCheckpoint]
                if cp then
                    refreshGpsRoute(cp, false)
                    DrawMarker(1, cp.x, cp.y, cp.z - 0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Config.RouteMarkerSize or 9.0, Config.RouteMarkerSize or 9.0, 2.6, 139, 92, 246, 165, false, true, 2, false, nil, nil, false)
                    DrawMarker(20, cp.x, cp.y, cp.z + 2.2, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.9, 0.9, 0.9, 139, 92, 246, 210, true, true, 2, false, nil, nil, false)
                    draw3dText(cp + vector3(0.0, 0.0, 2.8), ('~p~HH Checkpoint~s~ %d/%d'):format(currentCheckpoint, #route))
                    local dist = #(coords - cp)
                    updateUi({ progressText = ('Checkpoint %d / %d - %.1f meters away'):format(currentCheckpoint, #route, dist) })

                    if dist <= Config.CheckpointRadius then
                        currentCheckpoint = currentCheckpoint + 1
                        if route[currentCheckpoint] then
                            makeBlip(route[currentCheckpoint], 'HH Tutorial Checkpoint', 280)
                            notify('Checkpoint reached. Follow the next GPS marker.', 'success')
                        else
                            cleanupBlip()
                            notify('Driving route complete.', 'success')
                            advanceStage()
                        end
                    end
                end
            elseif stage.key == 'auto_drive' then
                local veh = GetVehiclePedIsIn(ped, false)
                local inVehicle = veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped

                if not autoDriveDestination then
                    setupAutoDriveLesson()
                end

                if autoDriveDestination then
                    refreshGpsRoute(autoDriveDestination, false)
                    DrawMarker(1, autoDriveDestination.x, autoDriveDestination.y, autoDriveDestination.z - 0.75, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Config.RouteMarkerSize or 9.0, Config.RouteMarkerSize or 9.0, 2.6, 139, 92, 246, 165, false, true, 2, false, nil, nil, false)
                    DrawMarker(20, autoDriveDestination.x, autoDriveDestination.y, autoDriveDestination.z + 2.2, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.9, 0.9, 0.9, 139, 92, 246, 210, true, true, 2, false, nil, nil, false)
                    draw3dText(autoDriveDestination + vector3(0.0, 0.0, 2.8), '~p~HH Auto-Drive~s~ Destination')
                    local dist = #(coords - autoDriveDestination)

                    if autoDriveActive then
                        updateUi({ progressText = ('Auto-driving: %.1f meters away'):format(dist), hint = 'Press B again to cancel, or touch W/S to take control.' })

                        if IsControlJustPressed(0, Config.AutoDriveControl) then
                            stopAutoDrive(true)
                        elseif Config.AutoDriveCancelOnManualInput and (IsControlJustPressed(0, 71) or IsControlJustPressed(0, 72) or IsControlJustPressed(0, 63) or IsControlJustPressed(0, 64)) and GetGameTimer() - autoDriveStartedAt > 1500 then
                            stopAutoDrive(true)
                        elseif dist <= Config.AutoDriveStopRange + 2.0 then
                            stopAutoDrive(false)
                            if autoDriveBlip and DoesBlipExist(autoDriveBlip) then
                                RemoveBlip(autoDriveBlip)
                                autoDriveBlip = nil
                            end
                            notify('Auto-drive lesson complete.', 'success')
                            advanceStage()
                        end
                    else
                        if inVehicle then
                            updateUi({ progressText = ('Destination: %.1f meters away'):format(dist), hint = 'Press B to start auto-drive.' })
                            if IsControlJustPressed(0, Config.AutoDriveControl) then
                                startAutoDrive()
                            end
                        else
                            updateUi({ hint = 'Get back in the tutorial car, then press B to auto-drive.' })
                        end
                    end
                end
            elseif stage.key == 'third_eye' then
                if tutorialPed and DoesEntityExist(tutorialPed) then
                    local guideCoords = GetEntityCoords(tutorialPed)
                    DrawMarker(2, guideCoords.x, guideCoords.y, guideCoords.z + 1.15, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.42, 0.42, 0.42, 139, 92, 246, 210, true, true, 2, false, nil, nil, false)
                    draw3dText(guideCoords + vector3(0.0, 0.0, 1.35), '~p~LEFT ALT~s~ Third Eye')

                    local dist = #(coords - guideCoords)
                    if dist <= 3.0 then
                        if IsControlPressed(0, Config.ThirdEyeControl) then
                            altHoldStart = altHoldStart or GetGameTimer()
                            local held = GetGameTimer() - altHoldStart
                            updateUi({ progressText = ('ALT hold: %.1f / %.1f sec'):format(held / 1000.0, Config.ThirdEyeHoldMs / 1000.0) })
                            if held >= Config.ThirdEyeHoldMs then
                                TriggerEvent('hh_solo_tutorial:thirdEyeUsed')
                            end
                        else
                            altHoldStart = nil
                            updateUi({ hint = 'Stand near the guide and hold LEFT ALT.' })
                        end
                    else
                        altHoldStart = nil
                        updateUi({ progressText = ('Guide: %.1f meters away'):format(dist) })
                    end
                else
                    spawnTutorialGuide()
                end
            elseif stage.key == 'finish' then
                updateUi({ hint = 'Press E to finish.' })
                if IsControlJustPressed(0, Config.InteractControl) then
                    stopTutorial(true)
                    notify('Welcome to Hallowed Hills. Tutorial complete.', 'success')
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    cleanupTutorial()
    hideUi()
end)
