local QBCore = nil

CreateThread(function()
    if GetResourceState('qb-core') == 'started' then
        local ok, core = pcall(function()
            return exports['qb-core']:GetCoreObject()
        end)
        if ok then QBCore = core end
    end
end)

local active = false
local currentVehicle = 0
local currentSpeed = Config.DefaultSpeed
local drivingTaskSet = false
local lastTarget = nil
local lastSetSpeed = nil
local lastSpeedAdjustAt = 0
local arrivalSince = nil
local arrivalTarget = nil
local lostRouteSince = nil
local noMovementSince = nil
local externalDestination = nil
local externalOptions = nil
local externalSetAt = 0
local lastDestinationSource = nil
local lastDestinationName = nil
local passingActive = false
local passingUntil = 0
local passingCooldownUntil = 0
local lastPassingCheckAt = 0
local lastObstacleVehicle = 0

local function V3(x, y, z)
    return vector3((x or 0.0) + 0.0, (y or 0.0) + 0.0, (z or 0.0) + 0.0)
end

local function Dist(a, b)
    return #(V3(a.x, a.y, a.z) - V3(b.x, b.y, b.z))
end

local function MphToMs(mph)
    return (mph or 0.0) / 2.236936
end

local function MsToMph(ms)
    return (ms or 0.0) * 2.236936
end

local function DebugLog(msg, verbose)
    if Config.Debug and (not verbose or Config.DebugVerbose) then
        print(('[HH Auto Drive] %s'):format(msg))
    end
end

local function Notify(msg, typ)
    if not Config.EnableNotifications then return end
    typ = typ or 'primary'

    if QBCore and QBCore.Functions and QBCore.Functions.Notify then
        QBCore.Functions.Notify(msg, typ, Config.NotificationDuration)
        return
    end

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(msg)
    EndTextCommandThefeedPostTicker(false, false)
end

local function ResetVehicleMaxSpeed(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return end
    local resetSpeed = 999.0

    local ok1, estimated = pcall(GetVehicleEstimatedMaxSpeed, vehicle)
    if ok1 and estimated and estimated > 0.0 then resetSpeed = math.max(resetSpeed, estimated + 8.0) end

    local ok2, handling = pcall(GetVehicleHandlingFloat, vehicle, 'CHandlingData', 'fInitialDriveMaxFlatVel')
    if ok2 and handling and handling > 0.0 then resetSpeed = math.max(resetSpeed, handling + 8.0) end

    SetEntityMaxSpeed(vehicle, resetSpeed)
end

local function IsVehicleAllowed(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return false end
    local class = GetVehicleClass(vehicle)
    if Config.SupportedVehicleClasses[class] ~= true then
        DebugLog(('blocked vehicle class %s'):format(class))
        return false
    end

    local model = GetEntityModel(vehicle)
    for _, name in ipairs(Config.BlacklistedVehicles or {}) do
        if model == GetHashKey(name) then
            DebugLog(('blocked vehicle model %s'):format(name))
            return false
        end
    end
    return true
end

local function GetManualWaypoint()
    local blip = GetFirstBlipInfoId(Config.ManualWaypointSprite or 8)
    if blip and blip ~= 0 and DoesBlipExist(blip) then
        local coords = GetBlipInfoIdCoord(blip)
        return {
            source = 'manual-waypoint',
            name = 'manual waypoint',
            coords = V3(coords.x, coords.y, coords.z),
            blip = blip,
            canComplete = not Config.ManualWaypointNeverAutoComplete
        }
    end
    return nil
end

local function BlipHasRoute(blip)
    if not blip or blip == 0 or not DoesBlipExist(blip) then return false end
    local ok, result = pcall(DoesBlipHaveGpsRoute, blip)
    return ok and result == true
end

local function AddRouteCandidate(candidates, blip, manualBlip, playerCoords, sprite)
    if not blip or blip == 0 or not DoesBlipExist(blip) then return end
    if manualBlip and manualBlip ~= 0 and blip == manualBlip then return end
    if not BlipHasRoute(blip) then return end

    local coords = GetBlipInfoIdCoord(blip)
    local pos = V3(coords.x, coords.y, coords.z)
    candidates[#candidates + 1] = {
        source = 'job-gps',
        name = ('job GPS sprite %s'):format(sprite or GetBlipSprite(blip)),
        coords = pos,
        blip = blip,
        sprite = sprite or GetBlipSprite(blip),
        distance = #(playerCoords - pos),
        canComplete = false
    }
end

local function ScanSprite(candidates, sprite, manualBlip, playerCoords)
    local blip = GetFirstBlipInfoId(sprite)
    local guard = 0
    while blip and blip ~= 0 and DoesBlipExist(blip) and guard < 300 do
        AddRouteCandidate(candidates, blip, manualBlip, playerCoords, sprite)
        blip = GetNextBlipInfoId(sprite)
        guard = guard + 1
    end
end

local function GetRoutedJobGps(manual)
    if not Config.EnableRoutedBlipScan then return nil end
    local ped = PlayerPedId()
    local pc = GetEntityCoords(ped)
    local playerCoords = V3(pc.x, pc.y, pc.z)
    local manualBlip = manual and manual.blip or 0
    local candidates = {}

    if Config.RouteScanAllSprites then
        for sprite = 0, 1000 do
            if sprite ~= (Config.ManualWaypointSprite or 8) then
                ScanSprite(candidates, sprite, manualBlip, playerCoords)
            end
        end
    else
        for _, sprite in ipairs(Config.RouteBlipSprites or {}) do
            if sprite ~= (Config.ManualWaypointSprite or 8) then
                ScanSprite(candidates, sprite, manualBlip, playerCoords)
            end
        end
    end

    if #candidates == 0 then return nil end
    table.sort(candidates, function(a, b)
        return (a.distance or 999999.0) < (b.distance or 999999.0)
    end)
    return candidates[1]
end

local function GetExternalDestination()
    if not externalDestination then return nil end
    local timeout = Config.ExternalDestinationTimeoutMs or 300000
    if timeout > 0 and (GetGameTimer() - externalSetAt) > timeout then
        externalDestination = nil
        externalOptions = nil
        return nil
    end

    local opts = externalOptions or {}
    return {
        source = 'external-job',
        name = opts.name or 'external job destination',
        coords = externalDestination,
        blip = 0,
        canComplete = opts.canComplete ~= nil and opts.canComplete or Config.ExternalDestinationCanComplete
    }
end

local function ResolveDestination()
    local external = GetExternalDestination()
    if external then return external end

    local manual = GetManualWaypoint()
    local route = GetRoutedJobGps(manual)

    if Config.DestinationPriority == 'manual_first' then
        return manual or route
    end
    return route or manual
end

local function ClampSpeed(mph)
    mph = tonumber(mph) or Config.DefaultSpeed
    if mph > Config.MaxSpeed then return Config.MaxSpeed end
    if mph < Config.MinSpeed then return Config.MinSpeed end
    return mph
end

local function GetTargetSpeed(distance)
    local target = currentSpeed
    if distance and distance < (Config.TurnDistance or 100.0) then
        target = math.min(target, Config.TurnSpeed or target)
    end
    return ClampSpeed(target)
end

local function ApplySpeed(vehicle, speedMs)
    if not lastSetSpeed or math.abs(lastSetSpeed - speedMs) > 0.1 then
        SetEntityMaxSpeed(vehicle, speedMs)
        lastSetSpeed = speedMs
    end
end

local function ClearDriveTask()
    local ped = PlayerPedId()
    if DoesEntityExist(ped) then
        ClearPedTasks(ped)
        ClearPedSecondaryTask(ped)
    end
    drivingTaskSet = false
end

local function StopAutoDrive(message, arrived)
    local ped = PlayerPedId()
    local vehicle = currentVehicle

    DebugLog('STOP HH AUTO DRIVE')
    active = false
    currentVehicle = 0
    drivingTaskSet = false
    lastTarget = nil
    lastSetSpeed = nil
    arrivalSince = nil
    arrivalTarget = nil
    lostRouteSince = nil
    noMovementSince = nil
    lastDestinationSource = nil
    lastDestinationName = nil
    passingActive = false
    passingUntil = 0
    passingCooldownUntil = 0
    lastPassingCheckAt = 0
    lastObstacleVehicle = 0
    pcall(SetDriverAggressiveness, ped, 0.0)

    if DoesEntityExist(ped) then
        ClearPedTasks(ped)
        ClearPedSecondaryTask(ped)
    end

    if vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) then
        ResetVehicleMaxSpeed(vehicle)
        SetVehicleHandbrake(vehicle, false)
        SetVehicleBrakeLights(vehicle, false)
        if arrived then
            SetVehicleForwardSpeed(vehicle, 0.0)
            TaskVehicleTempAction(ped, vehicle, 1, 350)
        end
    end

    Notify(message or Config.Locales.autodrive_disabled)
end

local function DestinationChanged(oldTarget, newTarget)
    if not oldTarget or not newTarget then return true end
    return Dist(oldTarget, newTarget) >= (Config.RetaskTargetMoveDistance or 35.0)
end


local function ShapeTestVehicleAhead(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return 0 end

    local lookAhead = Config.PassingLookAhead or 26.0
    local radius = Config.PassingCapsuleRadius or 2.2
    local start = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, 3.0, 0.75)
    local finish = GetOffsetFromEntityInWorldCoords(vehicle, 0.0, lookAhead, 0.75)

    -- Raycast flag 2 = vehicles. We only care about traffic directly in front.
    local handle = StartShapeTestCapsule(start.x, start.y, start.z, finish.x, finish.y, finish.z, radius, 2, vehicle, 7)
    local retval, hit, _, _, entityHit = GetShapeTestResult(handle)
    local guard = 0
    while retval == 1 and guard < 4 do
        Wait(0)
        retval, hit, _, _, entityHit = GetShapeTestResult(handle)
        guard = guard + 1
    end

    if retval == 2 and hit == 1 and entityHit and entityHit ~= 0 and DoesEntityExist(entityHit) then
        if entityHit ~= vehicle and GetEntityType(entityHit) == 2 then
            return entityHit
        end
    end

    return 0
end

local function UpdateTrafficPassing(destination, distance)
    if not Config.EnableTrafficPassing then return end
    if not active or not currentVehicle or currentVehicle == 0 or not DoesEntityExist(currentVehicle) then return end
    if not destination or not distance or distance < (Config.PassingMinDestinationDistance or 65.0) then
        if passingActive then
            DebugLog('Passing cancelled: close to destination')
            passingActive = false
            passingCooldownUntil = GetGameTimer() + (Config.PassingCooldownMs or 4500)
            drivingTaskSet = false
            pcall(SetDriverAggressiveness, PlayerPedId(), 0.0)
        end
        return
    end

    local now = GetGameTimer()

    if passingActive then
        if now >= passingUntil then
            DebugLog('Passing window ended; returning to normal driving style')
            passingActive = false
            passingCooldownUntil = now + (Config.PassingCooldownMs or 4500)
            lastObstacleVehicle = 0
            drivingTaskSet = false
            pcall(SetDriverAggressiveness, PlayerPedId(), 0.0)
        end
        return
    end

    if now < passingCooldownUntil then return end
    if now - lastPassingCheckAt < 500 then return end
    lastPassingCheckAt = now

    local obstacle = ShapeTestVehicleAhead(currentVehicle)
    if obstacle == 0 then return end

    local ownMph = MsToMph(GetEntitySpeed(currentVehicle))
    local obstacleMph = MsToMph(GetEntitySpeed(obstacle))

    -- Trigger passing when traffic in front is stopped/slow OR our vehicle has been choked down behind it.
    local blockedBySlowTraffic = obstacleMph <= (Config.PassingSlowTrafficMph or 10.0)
    local weAreChokedBehindIt = ownMph <= (Config.PassingOwnSlowMph or 18.0) and obstacleMph < ownMph + 4.0

    if blockedBySlowTraffic or weAreChokedBehindIt then
        passingActive = true
        passingUntil = now + (Config.PassingDurationMs or 4200)
        lastObstacleVehicle = obstacle
        drivingTaskSet = false
        pcall(SetDriverAggressiveness, PlayerPedId(), Config.PassingAggressiveness or 0.35)
        DebugLog(('Passing slow traffic: obstacle=%s own=%.1f mph obstacle=%.1f mph'):format(tostring(obstacle), ownMph, obstacleMph))
        if Config.NotifyTrafficPassing then
            Notify(Config.Locales.passing or 'HH Auto Drive passing slow traffic')
        end
    end
end

local function SetDriveTask(destination, distance, force)
    local ped = PlayerPedId()
    local vehicle = currentVehicle
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then return end

    local target = destination.coords
    local speedMph = GetTargetSpeed(distance)
    local style = Config.DrivingStyle
    local stopRange = Config.PathStopRange

    if passingActive then
        speedMph = ClampSpeed(speedMph + (Config.PassingSpeedBoostMph or 10.0))
        style = Config.PassingDrivingStyle or Config.DrivingStyle
        stopRange = Config.PassingPathStopRange or Config.PathStopRange
    end

    local speedMs = MphToMs(speedMph)
    ApplySpeed(vehicle, speedMs)

    local targetMoved = DestinationChanged(lastTarget, target)
    if force or not drivingTaskSet or targetMoved then
        TaskVehicleDriveToCoordLongrange(
            ped,
            vehicle,
            target.x,
            target.y,
            target.z,
            speedMs,
            style,
            stopRange
        )

        pcall(SetDriveTaskDrivingStyle, ped, style)

        drivingTaskSet = true
        lastTarget = V3(target.x, target.y, target.z)
        DebugLog(('Drive task set: source=%s target=%.2f %.2f %.2f dist=%.1f speed=%.1f style=%s'):format(
            destination.source or 'unknown', target.x, target.y, target.z, distance or -1.0, speedMph, tostring(style)
        ))
    end
end

local function HandleArrival(destination, distance)
    if not destination then return false end

    -- Routed job GPS is usually checkpoint owned. Do not complete it from this resource.
    if destination.source == 'job-gps' and Config.NeverAutoCompleteRoutedJobGps then
        arrivalSince = nil
        arrivalTarget = nil
        return false
    end

    if not destination.canComplete then
        arrivalSince = nil
        arrivalTarget = nil
        return false
    end

    if distance > (Config.ManualStopDistance or 8.0) then
        arrivalSince = nil
        arrivalTarget = nil
        return false
    end

    -- Grace window: if a job swaps the waypoint to the next checkpoint, do not stop.
    local now = GetGameTimer()
    if not arrivalSince or not arrivalTarget or Dist(arrivalTarget, destination.coords) > 2.0 then
        arrivalSince = now
        arrivalTarget = V3(destination.coords.x, destination.coords.y, destination.coords.z)
        DebugLog('Arrival range entered; waiting to confirm waypoint did not update')
        return false
    end

    if now - arrivalSince >= (Config.ArrivalConfirmMs or 3500) then
        StopAutoDrive(Config.Locales.arrived, true)
        return true
    end

    return false
end

local function HandleNoMovement(destination, distance)
    if not active or not currentVehicle or currentVehicle == 0 or not DoesEntityExist(currentVehicle) then return end
    if not distance or distance < (Config.NoMovementMinDistance or 60.0) then
        noMovementSince = nil
        return
    end

    local mph = MsToMph(GetEntitySpeed(currentVehicle))
    local now = GetGameTimer()
    if mph <= (Config.NoMovementSpeedMph or 1.0) then
        noMovementSince = noMovementSince or now
        if now - noMovementSince >= (Config.RetaskIfNoMovementMs or 10000) then
            DebugLog('No movement detected; re-sending drive task once')
            drivingTaskSet = false
            SetDriveTask(destination, distance, true)
            noMovementSince = now
        end
    else
        noMovementSince = nil
    end
end

local function MainTick()
    if not active then return end

    local ped = PlayerPedId()
    if not DoesEntityExist(ped) or not IsPedInAnyVehicle(ped, false) then
        StopAutoDrive(Config.Locales.autodrive_disabled, false)
        return
    end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        StopAutoDrive(Config.Locales.autodrive_disabled, false)
        return
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        StopAutoDrive(Config.Locales.not_driver, false)
        return
    end

    if vehicle ~= currentVehicle then
        currentVehicle = vehicle
        drivingTaskSet = false
        lastTarget = nil
        lastSetSpeed = nil
        passingActive = false
        passingUntil = 0
        passingCooldownUntil = 0
        lastObstacleVehicle = 0
    end

    local destination = ResolveDestination()
    local now = GetGameTimer()

    if not destination then
        -- If a job GPS is between checkpoints, wait a little before killing auto-drive.
        if lastDestinationSource == 'job-gps' or lastDestinationSource == 'external-job' then
            lostRouteSince = lostRouteSince or now
            if now - lostRouteSince >= (Config.JobGpsLostGraceMs or 6000) then
                StopAutoDrive(Config.Locales.route_lost, false)
            end
            return
        end

        StopAutoDrive(Config.Locales.no_waypoint, false)
        return
    end

    lostRouteSince = nil
    lastDestinationSource = destination.source
    lastDestinationName = destination.name

    local vc = GetEntityCoords(vehicle)
    local distance = #(V3(vc.x, vc.y, vc.z) - destination.coords)

    if distance > (Config.MaxWaypointDistance or 20000.0) then
        StopAutoDrive(Config.Locales.too_far, false)
        return
    end

    if HandleArrival(destination, distance) then return end

    UpdateTrafficPassing(destination, distance)
    SetDriveTask(destination, distance, false)
    HandleNoMovement(destination, distance)
end

local function StartAutoDrive()
    local ped = PlayerPedId()
    DebugLog('=== START REQUEST ===')

    if not IsPedInAnyVehicle(ped, false) then
        Notify(Config.Locales.no_vehicle, 'error')
        return
    end

    local vehicle = GetVehiclePedIsIn(ped, false)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        Notify(Config.Locales.no_vehicle, 'error')
        return
    end

    if GetPedInVehicleSeat(vehicle, -1) ~= ped then
        Notify(Config.Locales.not_driver, 'error')
        return
    end

    if not IsVehicleAllowed(vehicle) then
        Notify(Config.Locales.invalid_vehicle, 'error')
        return
    end

    local destination = ResolveDestination()
    if not destination then
        Notify(Config.Locales.no_waypoint, 'error')
        return
    end

    local vc = GetEntityCoords(vehicle)
    local distance = #(V3(vc.x, vc.y, vc.z) - destination.coords)
    if distance > (Config.MaxWaypointDistance or 20000.0) then
        Notify(Config.Locales.too_far, 'error')
        return
    end
    if distance < (Config.MinStartDistance or 5.0) and destination.canComplete then
        Notify(Config.Locales.too_close, 'error')
        return
    end

    active = true
    currentVehicle = vehicle
    currentSpeed = Config.DefaultSpeed
    drivingTaskSet = false
    lastTarget = nil
    lastSetSpeed = nil
    arrivalSince = nil
    arrivalTarget = nil
    lostRouteSince = nil
    noMovementSince = nil
    lastDestinationSource = destination.source
    lastDestinationName = destination.name
    passingActive = false
    passingUntil = 0
    passingCooldownUntil = 0
    lastPassingCheckAt = 0
    lastObstacleVehicle = 0

    pcall(SetDriverAbility, ped, 1.0)
    pcall(SetDriverAggressiveness, ped, 0.0)

    SetDriveTask(destination, distance, true)
    Notify(('%s - %s'):format(Config.Locales.autodrive_enabled, destination.name or destination.source or 'GPS'))
end

function ToggleAutoDrive()
    DebugLog('=== HH AUTO DRIVE TOGGLE ===')
    if active then
        StopAutoDrive(Config.Locales.autodrive_disabled, false)
    else
        StartAutoDrive()
    end
end

local function AdjustSpeed(delta)
    if not active then return end
    currentSpeed = ClampSpeed(currentSpeed + delta)
    drivingTaskSet = false
    Notify((Config.Locales.speed_changed):format(currentSpeed))
end

local function EmergencyBrake()
    if not active then return end
    local ped = PlayerPedId()
    if currentVehicle ~= 0 and DoesEntityExist(currentVehicle) then
        SetVehicleForwardSpeed(currentVehicle, 0.0)
        TaskVehicleTempAction(ped, currentVehicle, 1, 1200)
    end
    StopAutoDrive(Config.Locales.emergency_brake, false)
end

local function PrintDebug()
    local ped = PlayerPedId()
    local vehicle = IsPedInAnyVehicle(ped, false) and GetVehiclePedIsIn(ped, false) or 0
    local manual = GetManualWaypoint()
    local route = GetRoutedJobGps(manual)
    local destination = ResolveDestination()
    local c = vehicle ~= 0 and GetEntityCoords(vehicle) or GetEntityCoords(ped)

    print('[HH Auto Drive] === GPS DEBUG START ===')
    print(('[HH Auto Drive] active=%s vehicle=%s source=%s name=%s speed=%.1f passing=%s obstacle=%s'):format(tostring(active), tostring(vehicle), tostring(lastDestinationSource), tostring(lastDestinationName), currentSpeed, tostring(passingActive), tostring(lastObstacleVehicle)))
    print(('[HH Auto Drive] player/vehicle coords: %.2f, %.2f, %.2f'):format(c.x, c.y, c.z))

    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        local model = GetEntityModel(vehicle)
        print(('[HH Auto Drive] Vehicle model=%s name=%s class=%s speed=%.1f mph driver=%s'):format(model, GetDisplayNameFromVehicleModel(model), GetVehicleClass(vehicle), MsToMph(GetEntitySpeed(vehicle)), tostring(GetPedInVehicleSeat(vehicle, -1) == ped)))
    end

    if manual then
        local d = #(V3(c.x, c.y, c.z) - manual.coords)
        print(('[HH Auto Drive] Manual waypoint: %.2f, %.2f, %.2f dist=%.1f blip=%s canComplete=%s'):format(manual.coords.x, manual.coords.y, manual.coords.z, d, tostring(manual.blip), tostring(manual.canComplete)))
    else
        print('[HH Auto Drive] Manual waypoint: none')
    end

    if route then
        print(('[HH Auto Drive] Routed/job GPS: %.2f, %.2f, %.2f dist=%.1f blip=%s sprite=%s'):format(route.coords.x, route.coords.y, route.coords.z, route.distance or -1.0, tostring(route.blip), tostring(route.sprite)))
    else
        print('[HH Auto Drive] Routed/job GPS: none')
    end

    if destination then
        print(('[HH Auto Drive] Selected destination: %s %.2f, %.2f, %.2f canComplete=%s'):format(destination.source, destination.coords.x, destination.coords.y, destination.coords.z, tostring(destination.canComplete)))
    else
        print('[HH Auto Drive] Selected destination: none')
    end

    if externalDestination then
        print(('[HH Auto Drive] External destination: %.2f, %.2f, %.2f ageMs=%s'):format(externalDestination.x, externalDestination.y, externalDestination.z, tostring(GetGameTimer() - externalSetAt)))
    else
        print('[HH Auto Drive] External destination: none')
    end
    print('[HH Auto Drive] === GPS DEBUG END ===')
end

-- v16: old FiveM keybind commands can persist client-side.
-- We intentionally block old no-argument legacy commands so stale saved binds cannot toggle auto-drive.
local function LegacyKeybindBlocked(commandName)
    if Config.BlockLegacyKeybindCommands then
        -- Silently ignore stale client-side FiveM keybinds such as old B-bound /hhdrive.
        -- No notification here; M and /hhad are the active controls.
        DebugLog(('Silently blocked legacy keybind command: %s'):format(commandName))
        return true
    end
    return false
end

RegisterCommand('hhdrive', function(source, args)
    if args and (args[1] == 'toggle' or args[1] == 'start') then
        ToggleAutoDrive()
        return
    end
    LegacyKeybindBlocked('/hhdrive')
end, false)

RegisterCommand('autodrive', function(source, args)
    if args and (args[1] == 'toggle' or args[1] == 'start') then
        ToggleAutoDrive()
        return
    end
    LegacyKeybindBlocked('/autodrive')
end, false)

RegisterCommand('hhdrive_toggle_key', function()
    LegacyKeybindBlocked('hhdrive_toggle_key')
end, false)

-- Clean chat/console commands for manual toggle.
RegisterCommand('hhad', ToggleAutoDrive, false)
RegisterCommand('hhdrive_m_toggle', ToggleAutoDrive, false)

RegisterCommand('hhdrive_stop', function()
    if active then StopAutoDrive(Config.Locales.autodrive_disabled, false) end
end, false)
RegisterCommand('hhdrive_debug', PrintDebug, false)

RegisterCommand(Config.KeybindCommand or 'hhdrive_m_key_v16', ToggleAutoDrive, false)
RegisterKeyMapping(Config.KeybindCommand or 'hhdrive_m_key_v16', 'HH Auto Drive: Toggle GPS autopilot', 'keyboard', Config.DefaultKey or 'M')

CreateThread(function()
    while true do
        Wait(Config.MainTickMs or 250)
        MainTick()
    end
end)

CreateThread(function()
    while true do
        Wait(0)
        if active then
            local now = GetGameTimer()
            if IsControlPressed(0, Config.SpeedUpKey) and (now - lastSpeedAdjustAt) >= (Config.SpeedRepeatMs or 350) then
                lastSpeedAdjustAt = now
                AdjustSpeed(Config.SpeedIncrement or 5.0)
            end

            if IsControlJustPressed(0, Config.SpeedDownKey) then
                AdjustSpeed(-(Config.SpeedIncrement or 5.0))
            end

            if IsControlJustPressed(0, Config.BrakeKey) then
                EmergencyBrake()
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName and active then
        StopAutoDrive(Config.Locales.autodrive_disabled, false)
    end
end)

-- Direct destination API for job scripts that only draw fake GPS/markers.
RegisterNetEvent('hh_auto_drive:client:setDestination', function(coords, options)
    if type(coords) == 'vector3' then
        externalDestination = coords
    elseif type(coords) == 'table' then
        externalDestination = V3(coords.x or coords[1] or 0.0, coords.y or coords[2] or 0.0, coords.z or coords[3] or 0.0)
    else
        return
    end

    externalOptions = options or {}
    externalSetAt = GetGameTimer()
    drivingTaskSet = false
    DebugLog(('External destination set %.2f %.2f %.2f'):format(externalDestination.x, externalDestination.y, externalDestination.z))
end)

RegisterNetEvent('hh_auto_drive:client:clearDestination', function()
    externalDestination = nil
    externalOptions = nil
    externalSetAt = 0
    drivingTaskSet = false
end)

-- Backwards compatibility event names.
RegisterNetEvent('auto-drive:client:setDestination', function(coords, options)
    TriggerEvent('hh_auto_drive:client:setDestination', coords, options)
end)

RegisterNetEvent('auto-drive:client:clearDestination', function()
    TriggerEvent('hh_auto_drive:client:clearDestination')
end)

exports('ToggleAutoDrive', ToggleAutoDrive)
exports('IsAutoDriveActive', function() return active end)
exports('SetSpeed', function(mph)
    currentSpeed = ClampSpeed(tonumber(mph) or Config.DefaultSpeed)
    drivingTaskSet = false
end)
exports('SetDestination', function(coords, options)
    TriggerEvent('hh_auto_drive:client:setDestination', coords, options)
end)
exports('ClearDestination', function()
    TriggerEvent('hh_auto_drive:client:clearDestination')
end)
