local QBCore = exports[Config.CoreName]:GetCoreObject()
local PlayerData = {}
local BossPeds = {}
local BossBlips = {}
local Active = nil
local TextShown = false
local ScubaOn = false
local ScubaMask = nil
local ScubaTank = nil
local CompletingStep = false

local PedModels = {
    'a_m_y_business_01', 'a_f_y_business_02', 'a_m_y_bevhills_01', 'a_f_y_tourist_01',
    'a_m_m_skater_01', 'a_f_m_soucent_01', 'a_m_y_hipster_01', 'a_f_y_hipster_02'
}

local function Debug(msg)
    if Config.Debug then print(('[hh_civilian_jobs] %s'):format(msg)) end
end

local function Notify(msg, msgType, length)
    QBCore.Functions.Notify(msg, msgType or 'primary', length or 4500)
end

local function Coord3(coords)
    return vector3(coords.x, coords.y, coords.z)
end

local function RandomFrom(tbl)
    if not tbl or #tbl == 0 then return nil end
    return tbl[math.random(1, #tbl)]
end

local LastRouteVariants = {}

local function CloneTable(value)
    if type(value) ~= 'table' then return value end
    local copy = {}
    for k, v in pairs(value) do
        copy[k] = CloneTable(v)
    end
    return copy
end

local function PickVariant(jobName, routeId, stepIndex, variants)
    if type(variants) ~= 'table' or #variants < 1 then return nil end

    local key = ('%s:%s:%s'):format(jobName, routeId, tostring(stepIndex))
    local choice = math.random(1, #variants)
    if #variants > 1 and LastRouteVariants[key] == choice then
        choice = (choice % #variants) + 1
    end
    LastRouteVariants[key] = choice
    return variants[choice]
end


local function ProbeWater(x, y)
    local probeZ = (Config.Lifeguard and Config.Lifeguard.WaterProbeHeight) or 40.0
    local found, waterZ = GetWaterHeightNoWaves(x + 0.0, y + 0.0, probeZ + 0.0)
    if not found then
        found, waterZ = GetWaterHeight(x + 0.0, y + 0.0, probeZ + 0.0)
    end
    if found then
        return true, waterZ
    end
    return false, nil
end

local function SnapCoordsToWater(coords, label)
    if not Config.Lifeguard or not Config.Lifeguard.ForceWaterCoords then return coords end
    if not coords or coords.x == nil or coords.y == nil then return coords end

    local offsetZ = Config.Lifeguard.WaterZOffset or 0.10
    local found, waterZ = ProbeWater(coords.x, coords.y)
    if found then
        return vector4(coords.x, coords.y, waterZ + offsetZ, coords.w or 0.0)
    end

    -- Sometimes a hand-picked rescue spot lands a few feet onto sand/rocks/pier.
    -- Search in a ring around the point so swimmer objectives still land in water.
    local maxRadius = Config.Lifeguard.WaterSearchRadius or 90.0
    local step = Config.Lifeguard.WaterSearchStep or 15.0
    local dirs = {
        { 1.0, 0.0 }, { -1.0, 0.0 }, { 0.0, 1.0 }, { 0.0, -1.0 },
        { 0.707, 0.707 }, { -0.707, 0.707 }, { 0.707, -0.707 }, { -0.707, -0.707 }
    }

    local radius = step
    while radius <= maxRadius do
        for _, dir in ipairs(dirs) do
            local x = coords.x + (dir[1] * radius)
            local y = coords.y + (dir[2] * radius)
            found, waterZ = ProbeWater(x, y)
            if found then
                Debug(('Snapped water objective "%s" %.1fm from configured point.'):format(label or 'unknown', radius))
                return vector4(x, y, waterZ + offsetZ, coords.w or 0.0)
            end
        end
        radius = radius + step
    end

    Debug(('No water found near "%s". Using configured coords.'):format(label or 'unknown'))
    return coords
end

local function BuildRuntimeSteps(jobName, routeId)
    local job = Config.Jobs[jobName]
    local route = job and job.routes and job.routes[routeId]
    local steps = CloneTable((route and route.steps) or {})

    -- Random checkpoint variants let one menu route send players to different places.
    -- Lifeguard swimmer steps also snap to runtime water height so they do not land on sand/rocks/pier.
    for index, step in ipairs(steps) do
        local pickupVariant = PickVariant(jobName, routeId, index, step.pickupVariants or step.variants)
        if pickupVariant then
            step.coords = pickupVariant.coords or step.coords
            step.label = pickupVariant.label or step.label
            step.description = pickupVariant.description or step.description
            step.waterOnly = pickupVariant.waterOnly or step.waterOnly
            step.forceWater = pickupVariant.forceWater or step.forceWater
        end

        local dropoffVariant = PickVariant(jobName, routeId, index .. ':drop', step.dropoffVariants)
        if dropoffVariant then
            step.coords = dropoffVariant.coords or step.coords
            step.label = dropoffVariant.label or step.label
            step.description = dropoffVariant.description or step.description
            step.waterOnly = dropoffVariant.waterOnly or step.waterOnly
            step.forceWater = dropoffVariant.forceWater or step.forceWater
        end

        if Config.Lifeguard and Config.Lifeguard.ForceWaterCoords and (step.swim or step.waterOnly or step.forceWater) then
            step.coords = SnapCoordsToWater(step.coords, step.label)
        end
    end

    return steps
end

local function LoadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local timeout = GetGameTimer() + 6000
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() > timeout then return nil end
    end
    return hash
end

local function ClearHelpText()
    if TextShown and GetResourceState('qb-core') == 'started' then
        exports[Config.CoreName]:HideText()
        TextShown = false
    end
end

local function ShowHelpText(text)
    if not TextShown then
        exports[Config.CoreName]:DrawText(text, 'left')
        TextShown = true
    end
end

local function AddBossBlip(jobName, job)
    if not job.blip then return end
    local blip = AddBlipForCoord(job.boss.x, job.boss.y, job.boss.z)
    SetBlipSprite(blip, job.blip.sprite or 280)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, job.blip.scale or 0.7)
    SetBlipColour(blip, job.blip.color or 27)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(job.blip.label or job.label)
    EndTextCommandSetBlipName(blip)
    BossBlips[jobName] = blip
end

local function SetFuel(vehicle, amount)
    if not DoesEntityExist(vehicle) then return end
    amount = amount or 100.0
    if GetResourceState('qb-fuel') == 'started' then
        exports['qb-fuel']:SetFuel(vehicle, amount)
    elseif GetResourceState('LegacyFuel') == 'started' then
        exports['LegacyFuel']:SetFuel(vehicle, amount)
    elseif GetResourceState('ps-fuel') == 'started' then
        exports['ps-fuel']:SetFuel(vehicle, amount)
    elseif GetResourceState('lc_fuel') == 'started' then
        exports['lc_fuel']:SetFuel(vehicle, amount)
    elseif GetResourceState('cdn-fuel') == 'started' then
        exports['cdn-fuel']:SetFuel(vehicle, amount)
    elseif GetResourceState('qs-fuel') == 'started' then
        exports['qs-fuel']:SetFuel(vehicle, amount)
    else
        SetVehicleFuelLevel(vehicle, amount + 0.0)
    end
end

local function GiveKeys(vehicle)
    if not DoesEntityExist(vehicle) then return end
    local plate = GetVehicleNumberPlateText(vehicle)
    TriggerEvent('vehiclekeys:client:SetOwner', plate)
    TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
end

local function IsSpawnClear(spawn)
    local coords = Coord3(spawn)
    if IsAnyVehicleNearPoint(coords.x, coords.y, coords.z, Config.SpawnClearRadius) then return false end
    if IsPositionOccupied(coords.x, coords.y, coords.z, 2.7, false, true, false, false, false, 0, false) then return false end
    return true
end

local function FindClearSpawn(spawns)
    for _, spawn in ipairs(spawns or {}) do
        if IsSpawnClear(spawn) then return spawn end
    end
    for _, spawn in ipairs(spawns or {}) do
        local found, coords, heading = GetClosestVehicleNodeWithHeading(spawn.x, spawn.y, spawn.z, 1, 3.0, 0)
        if found and not IsAnyVehicleNearPoint(coords.x, coords.y, coords.z, Config.SpawnFallbackRadius) then
            return vector4(coords.x, coords.y, coords.z, heading)
        end
    end
    return nil
end

local function SpawnMissionVehicle(job, model, plate)
    local spawn = FindClearSpawn(job.spawns)
    if not spawn then return nil, Config.Language.spawnBlocked end
    local hash = LoadModel(model)
    if not hash then return nil, ('Vehicle model %s could not be loaded.'):format(model) end

    local vehicle = CreateVehicle(hash, spawn.x, spawn.y, spawn.z, spawn.w or 0.0, true, true)
    local timeout = GetGameTimer() + 5000
    while not DoesEntityExist(vehicle) do
        Wait(10)
        if GetGameTimer() > timeout then return nil, 'Vehicle spawn timed out.' end
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleNumberPlateText(vehicle, plate or ('HH%04d'):format(math.random(0, 9999)))
    SetVehicleEngineOn(vehicle, true, true, false)
    if Config.FullFuelOnSpawn then SetFuel(vehicle, 100.0) end
    if Config.GiveKeysOnSpawn then GiveKeys(vehicle) end
    if Config.WarpIntoVehicle then TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1) end
    SetModelAsNoLongerNeeded(hash)
    return vehicle
end

local function RemoveEntity(entity)
    if entity and DoesEntityExist(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteEntity(entity)
    end
end


local function CountLivePeds(list)
    local count = 0
    if type(list) ~= 'table' then return count end
    for _, ped in ipairs(list) do
        if ped and DoesEntityExist(ped) then count = count + 1 end
    end
    return count
end

local function RemovePedList(list)
    if type(list) ~= 'table' then return end
    for _, ped in ipairs(list) do
        RemoveEntity(ped)
    end
end

local function CleanupBusWaiting()
    if not Active then return end
    RemovePedList(Active.busWaiting)
    Active.busWaiting = nil
end

local function CleanupBusPassengers()
    if not Active then return end
    RemovePedList(Active.busPassengers)
    Active.busPassengers = nil
end

local function IsBusPassengerStep(step)
    return Active
        and Active.job == 'bus'
        and Config.BusPassengers
        and Config.BusPassengers.Enabled
        and step
        and (step.action == 'stop' or step.action == 'bus_stop')
        and Active.vehicle
        and DoesEntityExist(Active.vehicle)
end

local function GetGroundedCoord(x, y, z, heading)
    local found, groundZ = GetGroundZFor_3dCoord(x + 0.0, y + 0.0, (z or 0.0) + 12.0, false)
    return vector4(x, y, found and groundZ or z, heading or 0.0)
end

local function GetBusPassengerSpawnCoord(step, index)
    local coords = step.coords
    local heading = coords.w or GetEntityHeading(Active.vehicle)
    local side = (Config.BusPassengers and Config.BusPassengers.SpawnSideOffset) or 3.2
    local jitter = (Config.BusPassengers and Config.BusPassengers.SpawnForwardJitter) or 1.6
    local forward = ((index - 1) * 0.8) - jitter
    local sideJitter = (index % 2 == 0) and 0.6 or -0.3
    local spawn = GetOffsetFromCoordAndHeadingInWorldCoords(coords.x, coords.y, coords.z, heading, side + sideJitter, forward, 0.0)
    return GetGroundedCoord(spawn.x, spawn.y, spawn.z, heading)
end

local function FindFreePassengerSeat(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then return nil end
    local maxSeats = GetVehicleMaxNumberOfPassengers(vehicle) or 0
    for seat = 0, math.max(0, maxSeats - 1) do
        if IsVehicleSeatFree(vehicle, seat) then
            return seat
        end
    end
    -- -2 lets GTA choose any available passenger seat on models that report seats weirdly.
    return -2
end

local function SpawnBusWaitingPassengers(step)
    if not IsBusPassengerStep(step) then return end
    CleanupBusWaiting()

    local steps = Active.steps or {}
    local isLastStop = Active.step >= #steps
    if isLastStop and Config.BusPassengers.BoardAtLastStop == false then return end

    Active.busPassengers = Active.busPassengers or {}
    local onboard = CountLivePeds(Active.busPassengers)
    local maxOnBoard = Config.BusPassengers.MaxOnBoard or 10
    local seatsOpen = math.max(0, maxOnBoard - onboard)
    if seatsOpen <= 0 then return end

    local minWaiting = Config.BusPassengers.MinWaiting or 1
    local maxWaiting = Config.BusPassengers.MaxWaiting or minWaiting
    local count = math.min(seatsOpen, math.random(minWaiting, math.max(minWaiting, maxWaiting)))
    if count <= 0 then return end

    Active.busWaiting = {}
    local scenarios = { 'WORLD_HUMAN_STAND_MOBILE', 'WORLD_HUMAN_HANG_OUT_STREET', 'WORLD_HUMAN_SMOKING' }
    for i = 1, count do
        local model = RandomFrom(PedModels)
        local hash = LoadModel(model)
        if hash then
            local c = GetBusPassengerSpawnCoord(step, i)
            local ped = CreatePed(4, hash, c.x, c.y, c.z, c.w or 0.0, true, true)
            if ped and DoesEntityExist(ped) then
                SetEntityAsMissionEntity(ped, true, true)
                SetBlockingOfNonTemporaryEvents(ped, true)
                TaskStartScenarioInPlace(ped, RandomFrom(scenarios), 0, true)
                Active.busWaiting[#Active.busWaiting + 1] = ped
            end
            SetModelAsNoLongerNeeded(hash)
        end
    end
end

local function DropOffBusPassengers(forceAll)
    if not Active or type(Active.busPassengers) ~= 'table' then return 0 end
    local live = {}
    for _, ped in ipairs(Active.busPassengers) do
        if ped and DoesEntityExist(ped) then live[#live + 1] = ped end
    end
    Active.busPassengers = live

    local onboard = #Active.busPassengers
    if onboard <= 0 then return 0 end

    local count
    if forceAll then
        count = onboard
    else
        local minDrop = Config.BusPassengers.MinDropoff or 0
        local maxDrop = Config.BusPassengers.MaxDropoff or 2
        count = math.min(onboard, math.random(minDrop, math.max(minDrop, maxDrop)))
    end

    for _ = 1, count do
        if #Active.busPassengers <= 0 then break end
        local index = math.random(1, #Active.busPassengers)
        local ped = table.remove(Active.busPassengers, index)
        if ped and DoesEntityExist(ped) then
            ClearPedTasksImmediately(ped)
            TaskLeaveVehicle(ped, Active.vehicle, 0)
            Wait(250)
            TaskWanderStandard(ped, 10.0, 10)
            SetEntityAsNoLongerNeeded(ped)
        end
    end

    if count > 0 then Wait(Config.BusPassengers.DropoffWaitMs or 1200) end
    return count
end

local function BoardWaitingBusPassengers()
    if not Active or type(Active.busWaiting) ~= 'table' then return 0 end
    Active.busPassengers = Active.busPassengers or {}
    local boarded = 0

    for _, ped in ipairs(Active.busWaiting) do
        if ped and DoesEntityExist(ped) then
            local seat = FindFreePassengerSeat(Active.vehicle)
            if seat ~= nil then
                ClearPedTasksImmediately(ped)
                FreezeEntityPosition(ped, false)
                TaskEnterVehicle(ped, Active.vehicle, 9000, seat, 1.0, 1, 0)
                SetPedKeepTask(ped, true)
                Active.busPassengers[#Active.busPassengers + 1] = ped
                boarded = boarded + 1
                Wait(250)
            else
                RemoveEntity(ped)
            end
        end
    end

    Active.busWaiting = nil
    if boarded > 0 then Wait(Config.BusPassengers.BoardWaitMs or 1800) end
    return boarded
end

local function HandleBusStopPassengers(step)
    local steps = Active.steps or {}
    local isLastStop = Active.step >= #steps
    local forceUnload = isLastStop and Config.BusPassengers.ForceUnloadAtLastStop ~= false
    local offCount = DropOffBusPassengers(forceUnload)
    local onCount = 0

    if not (isLastStop and Config.BusPassengers.BoardAtLastStop == false) then
        onCount = BoardWaitingBusPassengers()
    else
        CleanupBusWaiting()
    end

    if offCount > 0 or onCount > 0 then
        Notify(('Bus stop serviced. %s off, %s on.'):format(offCount, onCount), 'success')
    else
        Notify(Config.Language.busPassengersServed or 'Bus stop serviced.', 'success')
    end

    return true
end

local function ClearRouteBlip()
    if Active and Active.blip and DoesBlipExist(Active.blip) then
        RemoveBlip(Active.blip)
        Active.blip = nil
    end
end

local function CleanupEntities(keepVehicle)
    ClearHelpText()
    if Active then
        ClearRouteBlip()
        CleanupBusWaiting()
        CleanupBusPassengers()
        RemoveEntity(Active.npc)
        RemoveEntity(Active.object)
        RemoveEntity(Active.attachedObject)
        Active.npc = nil
        Active.object = nil
        Active.attachedObject = nil
        if not keepVehicle then
            RemoveEntity(Active.vehicle)
            Active.vehicle = nil
        end
    end
end

local function CleanupForNextStep(nextStep)
    ClearHelpText()
    if not Active then return end
    ClearRouteBlip()
    CleanupBusWaiting()

    if not nextStep or nextStep.action ~= 'dropoff_ped' then
        RemoveEntity(Active.npc)
        Active.npc = nil
    end

    if not nextStep or nextStep.action ~= 'dropoff_object' then
        RemoveEntity(Active.object)
        RemoveEntity(Active.attachedObject)
        Active.object = nil
        Active.attachedObject = nil
    end
end

local function ClearActive(keepVehicle)
    CleanupEntities(keepVehicle)
    Active = nil
end

local function MakeRouteBlip(step)
    ClearRouteBlip()
    local coords = Coord3(step.coords)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, 1)
    SetBlipColour(blip, Config.JobRouteColor)
    SetBlipScale(blip, 0.92)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, Config.JobRouteColor)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(step.label or 'HH Job Objective')
    EndTextCommandSetBlipName(blip)
    Active.blip = blip
    if Config.UseManualWaypoint then SetNewWaypoint(coords.x, coords.y) end
end

local function ShouldGPSBackToJobLocation(jobName)
    if not Config.ReturnGPSAfterComplete then return false end
    if type(Config.ReturnGPSJobs) ~= 'table' then return false end
    return Config.ReturnGPSJobs[jobName] == true
end

local function MakeReturnToJobBlip(jobName)
    if not Active then return false end
    local job = Config.Jobs[jobName or Active.job]
    if not job or not job.boss then return false end

    ClearRouteBlip()

    local coords = Coord3(job.boss)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, job.blip and job.blip.sprite or 1)
    SetBlipColour(blip, Config.JobRouteColor)
    SetBlipScale(blip, 0.92)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, Config.JobRouteColor)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('Return to %s'):format(job.label or 'Job Location'))
    EndTextCommandSetBlipName(blip)
    Active.blip = blip

    if Config.UseManualWaypoint then SetNewWaypoint(coords.x, coords.y) end
    return true
end

local function SpawnStepPed(step)
    RemoveEntity(Active.npc)
    local model = step.swim and 'a_m_m_beach_01' or RandomFrom(PedModels)
    local hash = LoadModel(model)
    if not hash then return end
    local coords = step.coords
    local spawnZ = coords.z - 1.0
    if step.swim then
        spawnZ = coords.z + ((Config.Lifeguard and Config.Lifeguard.SwimmerPedZOffset) or 0.0)
    end
    local ped = CreatePed(4, hash, coords.x, coords.y, spawnZ, coords.w or 0.0, true, true)
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    if step.swim then
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_BUM_SLUMPED', 0, true)
    else
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_MOBILE', 0, true)
    end
    Active.npc = ped
    SetModelAsNoLongerNeeded(hash)
end

local function SpawnStepObject(step)
    RemoveEntity(Active.object)
    local prop = step.prop or 'prop_boxpile_06a'
    local hash = LoadModel(prop)
    if not hash then return end
    local coords = step.coords
    local obj = CreateObject(hash, coords.x, coords.y, coords.z, true, true, false)
    SetEntityAsMissionEntity(obj, true, true)
    FreezeEntityPosition(obj, true)
    Active.object = obj
    SetModelAsNoLongerNeeded(hash)
end

local function BeginCurrentStep()
    if not Active then return end
    local route = Config.Jobs[Active.job].routes[Active.route]
    local steps = Active.steps or route.steps
    local step = steps[Active.step]
    if not step then return end

    CleanupForNextStep(step)
    MakeRouteBlip(step)

    if IsBusPassengerStep(step) then
        SpawnBusWaitingPassengers(step)
    elseif step.action == 'pickup_ped' then
        SpawnStepPed(step)
    elseif step.action == 'pickup_object' or step.action == 'salvage_crate' then
        SpawnStepObject(step)
    end

    Notify(('Objective %s/%s: %s'):format(Active.step, #steps, step.label), 'primary')
end

local function IsUsingMissionVehicle()
    if not Active or not Active.vehicle or not DoesEntityExist(Active.vehicle) then return false end
    return GetVehiclePedIsIn(PlayerPedId(), false) == Active.vehicle
end

local function IsNearMissionVehicle()
    if not Active or not Active.vehicle or not DoesEntityExist(Active.vehicle) then return false end
    return #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(Active.vehicle)) <= Config.VehicleInteractDistance
end

local function VehicleIsStoppedEnough()
    if not Active or not Active.vehicle or not DoesEntityExist(Active.vehicle) then return false end
    return GetEntitySpeed(Active.vehicle) < (Config.VehicleCheckpointStopSpeed or 1.8)
end

local function GetObjectiveDistance(step)
    local coords = Coord3(step.coords)
    local ped = PlayerPedId()
    local entityCoords = GetEntityCoords(ped)

    if step.requireVehicle and Active and Active.vehicle and DoesEntityExist(Active.vehicle) and IsPedInAnyVehicle(ped, false) then
        local vehicle = GetVehiclePedIsIn(ped, false)
        if vehicle == Active.vehicle then
            entityCoords = GetEntityCoords(vehicle)
        end
    end

    return #(entityCoords - coords), coords
end

local function StepCanCompleteFromVehicle(step)
    if not Config.AllowInVehicleCheckpoints then return false end
    if not step or not step.requireVehicle then return false end

    -- These actions can safely be handled while the player stays in the assigned vehicle.
    -- Salvage/diving still requires being in the water, so it stays excluded.
    local action = step.action or 'stop'
    return action == 'stop'
        or action == 'bus_stop'
        or action == 'pickup_ped'
        or action == 'dropoff_ped'
        or action == 'pickup_object'
        or action == 'dropoff_object'
        or action == 'load_trash'
end

local function PerformStepAction(step)
    if not Active then return false end
    local ped = PlayerPedId()

    if step.requireVehicle then
        if not IsUsingMissionVehicle() and not IsNearMissionVehicle() then
            Notify('Use your assigned work vehicle for this objective.', 'error')
            return false
        end
        if IsUsingMissionVehicle() and not VehicleIsStoppedEnough() then
            Notify(Config.Language.stopVehicle or 'Stop the vehicle first.', 'error')
            return false
        end
    end

    if IsBusPassengerStep(step) then
        return HandleBusStopPassengers(step)
    elseif step.action == 'pickup_ped' then
        if Active.npc and DoesEntityExist(Active.npc) and Active.vehicle and DoesEntityExist(Active.vehicle) then
            ClearPedTasksImmediately(Active.npc)
            FreezeEntityPosition(Active.npc, false)
            TaskEnterVehicle(Active.npc, Active.vehicle, 7000, 0, 1.0, 1, 0)
            Wait(1800)
            SetPedKeepTask(Active.npc, true)
        end
        return true
    elseif step.action == 'dropoff_ped' then
        if Active.npc and DoesEntityExist(Active.npc) then
            TaskLeaveVehicle(Active.npc, Active.vehicle, 0)
            Wait(1200)
            TaskWanderStandard(Active.npc, 10.0, 10)
            SetEntityAsNoLongerNeeded(Active.npc)
            Active.npc = nil
        end
        return true
    elseif step.action == 'pickup_object' then
        if Active.object and DoesEntityExist(Active.object) then
            FreezeEntityPosition(Active.object, false)
            AttachEntityToEntity(Active.object, Active.vehicle, 0, 0.0, 2.1, 0.55, 0.0, 0.0, 0.0, true, true, false, true, 1, true)
            Active.attachedObject = Active.object
            Active.object = nil
        end
        Notify('Cargo secured.', 'success')
        return true
    elseif step.action == 'dropoff_object' then
        RemoveEntity(Active.attachedObject)
        RemoveEntity(Active.object)
        Active.attachedObject = nil
        Active.object = nil
        Notify('Cargo delivered.', 'success')
        return true
    elseif step.action == 'salvage_crate' then
        if not IsPedSwimmingUnderWater(ped) and not IsEntityInWater(ped) then
            Notify('You need to be in the water near the crate.', 'error')
            return false
        end
        TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_BUM_WASH', 0, true)
        Wait(3500)
        ClearPedTasks(ped)
        RemoveEntity(Active.object)
        Active.object = nil
        return true
    elseif step.action == 'load_trash' then
        if IsUsingMissionVehicle() and Config.AllowInVehicleCheckpoints then
            Notify('Trash stop serviced from the vehicle.', 'success')
            Wait(Config.InVehicleServiceDelay or 1250)
            return true
        end
        TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', 0, true)
        Wait(2500)
        ClearPedTasks(ped)
        return true
    else
        return true
    end
end

local function CompleteCurrentStep()
    if CompletingStep then return end
    if not Active then return end
    CompletingStep = true
    local job = Config.Jobs[Active.job]
    local route = job.routes[Active.route]
    local steps = Active.steps or route.steps
    local step = steps[Active.step]
    if not step then CompletingStep = false return end

    if not PerformStepAction(step) then CompletingStep = false return end

    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:completeStep', function(ok, response)
        CompletingStep = false
        if not ok then
            Notify(response or 'Server refused step completion.', 'error')
            return
        end

        if response and response.message then Notify(response.message, response.completed and 'success' or 'primary') end
        if response and response.completed then
            -- Route is done. Move the client step past the last objective so the
            -- objective thread cannot keep auto-completing the same final marker.
            Active.step = #(steps or {}) + 1
            Active.finished = true
            CleanupEntities(true)

            if ShouldGPSBackToJobLocation(Active.job) and MakeReturnToJobBlip(Active.job) then
                local returnJob = Config.Jobs[Active.job]
                Notify((Config.Language.returnToJobLocation or 'Route complete. GPS set back to %s. Return the work vehicle there.'):format(returnJob and returnJob.label or 'the job location'), 'success', 7500)
            else
                Notify(Config.Language.jobComplete, 'success', 6500)
            end
        else
            Active.step = Active.step + 1
            BeginCurrentStep()
        end
    end, Active.job, Active.route, Active.step)
end

local function StartJob(jobName, routeId, vehicleModel)
    if Active then
        if Active.finished and Config.AllowStartAfterRouteComplete then
            QBCore.Functions.TriggerCallback('hh_civilianjobs:server:clearFinishedJob', function(ok, msg)
                if not ok then
                    Notify(msg or Config.Language.returnVehicle, 'error')
                    return
                end

                ClearActive(false)
                StartJob(jobName, routeId, vehicleModel)
            end)
            return
        end

        Notify(Config.Language.alreadyActive, 'error')
        return
    end

    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:startJob', function(ok, data)
        if not ok then
            Notify(data or 'Could not start job.', 'error')
            return
        end

        local job = Config.Jobs[jobName]
        local vehicle, errorMsg = SpawnMissionVehicle(job, data.vehicleModel, data.plate)
        if not vehicle then
            TriggerServerEvent('hh_civilianjobs:server:cancelJob', 'spawn_failed')
            Notify(errorMsg or Config.Language.spawnBlocked, 'error')
            return
        end

        Active = {
            job = jobName,
            route = routeId,
            vehicleModel = data.vehicleModel,
            vehicle = vehicle,
            plate = data.plate,
            step = 1,
            steps = BuildRuntimeSteps(jobName, routeId),
            finished = false
        }

        Notify(Config.Language.vehicleReady, 'success')
        BeginCurrentStep()
    end, jobName, routeId, vehicleModel)
end

local function OpenVehicleMenu(args)
    local jobName = args.job
    local routeId = args.route
    local job = Config.Jobs[jobName]
    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:getProfile', function(profile)
        local menu = {
            { header = ('%s - Vehicle Select'):format(job.label), isMenuHeader = true },
            { header = '⬅ Back to Routes', params = { event = 'hh_civilianjobs:client:openRouteMenu', args = { job = jobName } } }
        }
        for _, vehicle in ipairs(job.vehicles or {}) do
            local locked = (profile.level or 1) < (vehicle.minLevel or 1)
            menu[#menu + 1] = {
                header = locked and ('🔒 %s'):format(vehicle.label) or vehicle.label,
                txt = locked and ('Unlocks at level %s'):format(vehicle.minLevel or 1) or ('Spawn %s and start route.'):format(vehicle.model),
                disabled = locked,
                params = {
                    event = 'hh_civilianjobs:client:startSelectedJob',
                    args = { job = jobName, route = routeId, vehicle = vehicle.model }
                }
            }
        end
        exports[Config.MenuName]:openMenu(menu)
    end)
end

local function OpenRouteMenu(jobName)
    local job = Config.Jobs[jobName]
    if not job then return end
    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:getProfile', function(profile)
        local menu = {
            { header = ('%s Routes - Level %s'):format(job.label, profile.level or 1), isMenuHeader = true },
            { header = '⬅ Back', params = { event = 'hh_civilianjobs:client:openBossMenu', args = { job = jobName } } }
        }
        for routeId, route in pairs(job.routes or {}) do
            local locked = (profile.level or 1) < (route.minLevel or 1)
            local steps = #(route.steps or {})
            menu[#menu + 1] = {
                header = locked and ('🔒 %s'):format(route.label) or route.label,
                txt = locked and ('Unlocks at level %s'):format(route.minLevel or 1) or ('%s objectives | XP %s | Pay scales by level'):format(steps, route.xp or 0),
                disabled = locked,
                params = { event = 'hh_civilianjobs:client:openVehicleMenu', args = { job = jobName, route = routeId } }
            }
        end
        exports[Config.MenuName]:openMenu(menu)
    end)
end

local function OpenDriverMenu(jobName)
    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:getProfile', function(profile)
        local menu = {
            { header = ('HH Hired Drivers - Level %s'):format(profile.level or 1), isMenuHeader = true },
            { header = '⬅ Back', params = { event = 'hh_civilianjobs:client:openBossMenu', args = { job = jobName } } }
        }
        for grade, data in pairs(Config.DriverGrades) do
            local owned = (profile.drivers and profile.drivers[grade]) or 0
            local locked = (profile.level or 1) < (data.minLevel or 1)
            menu[#menu + 1] = {
                header = locked and ('🔒 %s'):format(data.label) or ('Hire %s'):format(data.label),
                txt = locked and ('Unlocks at level %s'):format(data.minLevel) or ('$%s | Owned %s/%s | Pays $%s every %s min'):format(data.hireCost, owned, data.maxOwned, data.payout, Config.DriverPayoutIntervalMinutes),
                disabled = locked,
                params = { event = 'hh_civilianjobs:client:hireDriver', args = { grade = grade } }
            }
        end
        exports[Config.MenuName]:openMenu(menu)
    end)
end

local function OpenProgressMenu(jobName)
    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:getProfile', function(profile)
        local menu = {
            { header = 'HH Civilian Progress', isMenuHeader = true },
            { header = ('Level: %s / %s'):format(profile.level or 1, Config.Progression.MaxLevel), txt = ('XP: %s | Next Level XP: %s'):format(profile.xp or 0, profile.nextLevelXP or 'MAX'), isMenuHeader = true },
            { header = ('Completed Steps: %s'):format(profile.completedSteps or 0), isMenuHeader = true },
            { header = '⬅ Back', params = { event = 'hh_civilianjobs:client:openBossMenu', args = { job = jobName } } }
        }
        exports[Config.MenuName]:openMenu(menu)
    end)
end

local function CancelCurrentJob()
    if not Active then
        Notify(Config.Language.noActive, 'error')
        return
    end

    TriggerServerEvent('hh_civilianjobs:server:cancelJob', 'player_cancel')
    ClearActive(false)
    Notify(Config.Language.jobCancelled, 'primary')
end

local function ReturnWorkVehicle(jobName)
    if not Active then
        Notify(Config.Language.noActive, 'error')
        return
    end

    local job = Config.Jobs[Active.job]
    local boss = Coord3(job.boss)
    local vehCoords = Active.vehicle and DoesEntityExist(Active.vehicle) and GetEntityCoords(Active.vehicle) or GetEntityCoords(PlayerPedId())
    if #(vehCoords - boss) > Config.ReturnDistance then
        Notify(Config.Language.vehicleFar, 'error')
        return
    end

    local destroyed = Active.vehicle and DoesEntityExist(Active.vehicle) and GetEntityHealth(Active.vehicle) <= 250
    TriggerServerEvent('hh_civilianjobs:server:returnVehicle', destroyed == true)
    ClearActive(false)
end

local function OpenBossMenu(jobName)
    local job = Config.Jobs[jobName]
    if not job then return end
    local startText = 'Pick a route and vehicle.'
    if Active and Active.finished and Config.AllowStartAfterRouteComplete then
        startText = 'Your last route is done. Pick another route and the old work vehicle will clean up.'
    elseif Active then
        startText = 'You already have a route active. Finish, cancel, or return it first.'
    end

    local menu = {
        { header = ('%s | %s'):format(Config.Brand, job.label), isMenuHeader = true },
        { header = 'Start Work', txt = startText, params = { event = 'hh_civilianjobs:client:openRouteMenu', args = { job = jobName } } },
        { header = 'Return Work Vehicle', txt = 'Turn in the active job vehicle near this manager.', params = { event = 'hh_civilianjobs:client:returnVehicle', args = { job = jobName } } },
        { header = 'Cancel Current Job', txt = 'End the active route now and clean up spawned equipment.', params = { event = 'hh_civilianjobs:client:cancelJob' } },
        { header = 'Hired Drivers', txt = 'Buy passive drivers that pay every 20 minutes while online.', params = { event = 'hh_civilianjobs:client:openDriverMenu', args = { job = jobName } } },
        { header = 'Progress', txt = 'View your civilian job level and XP.', params = { event = 'hh_civilianjobs:client:openProgressMenu', args = { job = jobName } } },
        { header = 'How This Job Works', txt = job.howTo or 'Complete objectives and return your vehicle.', params = { event = 'hh_civilianjobs:client:howTo', args = { job = jobName } } }
    }
    exports[Config.MenuName]:openMenu(menu)
end

local function SpawnBoss(jobName, job)
    if BossPeds[jobName] or not job.enabled then return end
    local hash = LoadModel(job.bossModel or 's_m_m_dockwork_01')
    if not hash then return end
    local c = job.boss
    local ped = CreatePed(4, hash, c.x, c.y, c.z - 1.0, c.w or 0.0, false, true)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    BossPeds[jobName] = ped
    SetModelAsNoLongerNeeded(hash)

    if Config.Target.enabled and GetResourceState(Config.Target.resource) == 'started' then
        pcall(function()
            exports[Config.Target.resource]:addLocalEntity(ped, {
                {
                    name = ('hh_civ_%s'):format(jobName),
                    icon = 'fa-solid fa-briefcase',
                    label = ('Open %s'):format(job.label),
                    distance = Config.Target.distance,
                    event = 'hh_civilianjobs:client:openBossMenu',
                    args = { job = jobName }
                }
            })
        end)
    end
end

local function SpawnAllBosses()
    for jobName, job in pairs(Config.Jobs) do
        if job.enabled then
            AddBossBlip(jobName, job)
            SpawnBoss(jobName, job)
        end
    end
end

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    SpawnAllBosses()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerData = {}
    ClearActive(false)
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerData.job = job
end)

RegisterNetEvent('hh_civilianjobs:client:openBossMenu', function(args)
    local jobName = args
    if type(args) == 'table' then
        jobName = args.job or (args.args and args.args.job) or args[1]
    end
    OpenBossMenu(jobName)
end)

RegisterNetEvent('hh_civilianjobs:client:openRouteMenu', function(args)
    OpenRouteMenu(args.job)
end)

RegisterNetEvent('hh_civilianjobs:client:openVehicleMenu', function(args)
    OpenVehicleMenu(args)
end)

RegisterNetEvent('hh_civilianjobs:client:startSelectedJob', function(args)
    StartJob(args.job, args.route, args.vehicle)
end)

RegisterNetEvent('hh_civilianjobs:client:cancelJob', function()
    CancelCurrentJob()
end)

RegisterNetEvent('hh_civilianjobs:client:returnVehicle', function(args)
    ReturnWorkVehicle(args and args.job)
end)

RegisterNetEvent('hh_civilianjobs:client:openDriverMenu', function(args)
    OpenDriverMenu(args.job)
end)

RegisterNetEvent('hh_civilianjobs:client:openProgressMenu', function(args)
    OpenProgressMenu(args.job)
end)

RegisterNetEvent('hh_civilianjobs:client:hireDriver', function(args)
    TriggerServerEvent('hh_civilianjobs:server:hireDriver', args.grade)
end)

RegisterNetEvent('hh_civilianjobs:client:howTo', function(args)
    local job = Config.Jobs[args.job]
    if job then Notify(job.howTo or 'Complete objectives and return your vehicle.', 'primary', 9000) end
end)

RegisterNetEvent('hh_civilianjobs:client:notify', function(msg, msgType, length)
    Notify(msg, msgType, length)
end)

RegisterCommand('hhjobs', function()
    QBCore.Functions.TriggerCallback('hh_civilianjobs:server:getProfile', function(profile)
        Notify(('HH Civilian Jobs | Level %s | XP %s | Completed Steps %s'):format(profile.level, profile.xp, profile.completedSteps or 0), 'primary', 8000)
    end)
end, false)

RegisterCommand('hhjobcancel', function()
    CancelCurrentJob()
end, false)

local function ToggleScubaGear()
    local ped = PlayerPedId()
    ScubaOn = not ScubaOn
    if ScubaOn then
        SetEnableScuba(ped, true)
        SetPedMaxTimeUnderwater(ped, 420.0)
        Notify('Scuba gear on.', 'success')
    else
        SetEnableScuba(ped, false)
        SetPedMaxTimeUnderwater(ped, 10.0)
        RemoveEntity(ScubaMask)
        RemoveEntity(ScubaTank)
        ScubaMask = nil
        ScubaTank = nil
        Notify('Scuba gear off.', 'primary')
    end
end

RegisterNetEvent('hh_civilianjobs:client:toggleScuba', function()
    ToggleScubaGear()
end)

RegisterCommand('hhscuba', function()
    ToggleScubaGear()
end, false)

CreateThread(function()
    Wait(1000)
    PlayerData = QBCore.Functions.GetPlayerData()
    SpawnAllBosses()
end)

CreateThread(function()
    while true do
        local wait = 1000
        local ped = PlayerPedId()
        local pcoords = GetEntityCoords(ped)
        local nearBoss = false

        for jobName, job in pairs(Config.Jobs) do
            if job.enabled then
                local dist = #(pcoords - Coord3(job.boss))
                if dist <= Config.InteractDistance then
                    wait = 0
                    nearBoss = true
                    ShowHelpText(('[E] %s  |  [G] Return Vehicle'):format(job.label))
                    if IsControlJustReleased(0, Config.Keys.interact) then OpenBossMenu(jobName) end
                    if IsControlJustReleased(0, Config.Keys.returnVehicle) then ReturnWorkVehicle(jobName) end
                end
            end
        end

        if not nearBoss and TextShown and (not Active) then ClearHelpText() end
        Wait(wait)
    end
end)

CreateThread(function()
    while true do
        local wait = 1000
        if Active and Active.finished then
            wait = 750
            if TextShown then ClearHelpText() end
        elseif Active then
            local job = Config.Jobs[Active.job]
            local route = job and job.routes[Active.route]
            local steps = Active.steps or (route and route.steps)
            local step = steps and steps[Active.step]
            if step then
                wait = 0
                local dist, coords = GetObjectiveDistance(step)
                local completeDistance = StepCanCompleteFromVehicle(step) and (Config.VehicleCheckpointDistance or Config.InteractDistance) or Config.InteractDistance

                if dist <= Config.DrawDistance then
                    DrawMarker(Config.Marker.type, coords.x, coords.y, coords.z + 0.15, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, Config.Marker.scale.x, Config.Marker.scale.y, Config.Marker.scale.z, Config.Marker.color.r, Config.Marker.color.g, Config.Marker.color.b, Config.Marker.color.a, false, false, 2, false, nil, nil, false)
                end

                if IsControlJustReleased(0, Config.Keys.cancelJob or 73) then
                    CancelCurrentJob()
                elseif dist <= completeDistance then
                    local canAuto = Config.AutoCompleteVehicleCheckpoints and StepCanCompleteFromVehicle(step) and IsUsingMissionVehicle() and VehicleIsStoppedEnough()
                    if canAuto then
                        CompleteCurrentStep()
                    else
                        ShowHelpText(('[E] %s  |  [X] Cancel Job'):format(step.label or 'Complete objective'))
                        if IsControlJustReleased(0, Config.Keys.interact) then
                            CompleteCurrentStep()
                        end
                    end
                elseif TextShown then
                    ClearHelpText()
                end
            end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    ClearHelpText()
    ClearActive(false)
    for jobName, ped in pairs(BossPeds) do
        if Config.Target.enabled and GetResourceState(Config.Target.resource) == 'started' then
            pcall(function() exports[Config.Target.resource]:removeLocalEntity(ped, ('hh_civ_%s'):format(jobName)) end)
        end
        RemoveEntity(ped)
    end
    for _, blip in pairs(BossBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
end)
