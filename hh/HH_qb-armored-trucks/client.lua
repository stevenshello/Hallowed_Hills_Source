QBCore = exports['qb-core']:GetCoreObject()

local activeTrucks = {}
local activeBlips = {}
local activeBreachRouteBlips = {}
local localC4Countdowns = {}

local function SetBreachRouteBlip(truckId, breachLocation)
    if activeBreachRouteBlips[truckId] then
        RemoveBlip(activeBreachRouteBlips[truckId])
        activeBreachRouteBlips[truckId] = nil
    end

    if not Config.ShowBreachBlip or not breachLocation then return end

    local blip = AddBlipForCoord(breachLocation.x, breachLocation.y, breachLocation.z)
    SetBlipSprite(blip, Config.BreachBlipSprite or 161)
    SetBlipColour(blip, Config.BreachBlipColor or 5)
    SetBlipScale(blip, Config.BreachBlipScale or 0.9)
    SetBlipAsShortRange(blip, false)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Truck Detonation Point")
    EndTextCommandSetBlipName(blip)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, Config.BreachBlipColor or 5)

    activeBreachRouteBlips[truckId] = blip
end

-- Function to spawn armored truck visually
function SpawnArmoredTruck(truckData)
    -- Load truck model
    RequestModel(Config.TruckModel)
    while not HasModelLoaded(Config.TruckModel) do
        Wait(10)
    end

    -- Create truck
    local truck = CreateVehicle(Config.TruckModel, truckData.position.x, truckData.position.y, truckData.position.z, truckData.position.w, true, true)
    SetEntityAsMissionEntity(truck, true, true)
    -- Some artifacts don't expose SetVehicleArmour; use safe health/proof fallback.
    if type(SetVehicleArmour) == 'function' then
        SetVehicleArmour(truck, Config.TruckArmor)
    else
        local armorValue = tonumber(Config.TruckArmor) or 1000
        SetVehicleBodyHealth(truck, math.min(1000.0, 800.0 + (armorValue * 0.2)))
        SetVehicleEngineHealth(truck, 1000.0)
        SetVehiclePetrolTankHealth(truck, 1000.0)
        SetVehicleTyresCanBurst(truck, false)
    end
    SetVehicleMaxSpeed(truck, Config.TruckSpeed / 2.2369) -- Convert mph to m/s
    SetVehicleEngineOn(truck, true, true, false)

    -- Lock all doors
    for i = 0, 5 do
        SetVehicleDoorsLocked(truck, 2) -- Locked for everyone but driver
    end

    -- Spawn guards
    local guards = {}
    if Config.GuardsEnabled then
        for _, guardData in ipairs(truckData.guards) do
            local guardPed = SpawnGuardPed(truckData.position, guardData.model, guardData.weapon)
            if guardPed then
                table.insert(guards, guardPed)
                -- Make guards aggressive
                TaskCombatHatedTargetsAroundPed(guardPed, 50.0, 0)
            end
        end
    end

    -- Store truck data
    activeTrucks[truckData.id] = {
        truck = truck,
        guards = guards,
        position = truckData.position,
        breachLocation = truckData.breachLocation,
        id = truckData.id,
        exploded = false,
        c4Planted = truckData.c4Planted or false,
        lockpicked = false,
        moneyBags = truckData.moneyBags or {}
    }

    -- Create blip if enabled
    if Config.ShowBlip then
        local blip = AddBlipForEntity(truck)
        if not blip or blip == 0 then
            blip = AddBlipForCoord(truckData.position.x, truckData.position.y, truckData.position.z)
        end
        SetBlipSprite(blip, Config.BlipSprite)
        SetBlipColour(blip, Config.BlipColor)
        SetBlipScale(blip, Config.BlipScale)
        SetBlipAsShortRange(blip, false)
        SetBlipDisplay(blip, 4)
        SetBlipHighDetail(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Armored Truck")
        EndTextCommandSetBlipName(blip)

        activeBlips[truckData.id] = blip
    end

    -- Setup QB-Target interaction for lockpicking
    exports['qb-target']:AddTargetEntity(truck, {
        options = {
            {
                type = "client",
                event = "qb-armored-trucks:client:LockpickTruck",
                icon = "fas fa-lock",
                label = "Lockpick Truck",
                truckId = truckData.id
            }
        },
        distance = Config.InteractDistance
    })

    print('^2[ARMOREDRUCKS]^7 Armored truck spawned at ' .. tostring(truckData.position))
end

-- Function to spawn guard ped
function SpawnGuardPed(spawnPos, model, weapon)
    -- Load ped model
    RequestModel(model)
    while not HasModelLoaded(model) do
        Wait(10)
    end

    -- Get random position near truck
    local offsetX = math.random(-5, 5)
    local offsetY = math.random(-5, 5)
    local pedPos = vector3(spawnPos.x + offsetX, spawnPos.y + offsetY, spawnPos.z)

    -- Create ped
    local ped = CreatePed(4, model, pedPos.x, pedPos.y, pedPos.z, spawnPos.w, true, true)
    SetEntityAsMissionEntity(ped, true, true)

    -- Give weapon and armor
    GiveWeaponToPed(ped, weapon, 1000, false, true)
    SetPedArmour(ped, Config.GuardArmour)
    SetPedAccuracy(ped, Config.GuardAccuracy)
    SetPedFleeAttributes(ped, 0, 0)
    SetPedCombatAttributes(ped, 46, true) -- Always fight
    SetPedCombatAttributes(ped, 5, true) -- Can fight armed peds when not armed
    SetPedCombatRange(ped, 2) -- Medium combat range

    return ped
end

-- Function to remove truck
function RemoveTruck(truckId)
    if activeTrucks[truckId] then
        -- Remove truck
        if DoesEntityExist(activeTrucks[truckId].truck) then
            DeleteEntity(activeTrucks[truckId].truck)
        end

        -- Remove guards
        for _, guard in ipairs(activeTrucks[truckId].guards) do
            if DoesEntityExist(guard) then
                DeleteEntity(guard)
            end
        end

        -- Remove QB-Target
        exports['qb-target']:RemoveTargetEntity(activeTrucks[truckId].truck)

        -- Remove blip
        if activeBlips[truckId] then
            RemoveBlip(activeBlips[truckId])
            activeBlips[truckId] = nil
        end

        if activeBreachRouteBlips[truckId] then
            RemoveBlip(activeBreachRouteBlips[truckId])
            activeBreachRouteBlips[truckId] = nil
        end

        localC4Countdowns[truckId] = nil

        -- Cleanup table
        activeTrucks[truckId] = nil

        print('^2[ARMOREDRUCKS]^7 Truck ' .. truckId .. ' removed')
    end
end

-- Event handlers
RegisterNetEvent('qb-armored-trucks:client:SpawnTruck', function(truckData)
    SpawnArmoredTruck(truckData)
end)

RegisterNetEvent('qb-armored-trucks:client:RemoveTruck', function(truckId)
    RemoveTruck(truckId)
end)

RegisterNetEvent('qb-armored-trucks:client:C4Planted', function(truckId, detonateMs, planterSrc)
    if activeTrucks[truckId] then
        activeTrucks[truckId].c4Planted = true
    end

    if localC4Countdowns[truckId] then
        return
    end

    local mySrc = GetPlayerServerId(PlayerId())
    if planterSrc ~= mySrc then
        return
    end

    local seconds = math.max(1, math.floor((tonumber(detonateMs) or tonumber(Config.C4DetonateTime) or 120000) / 1000))
    localC4Countdowns[truckId] = true
    QBCore.Functions.Notify(("C4 planted. Detonation in %d seconds."):format(seconds), "success")

    CreateThread(function()
        local t = seconds
        while t > 0 and localC4Countdowns[truckId] do
            Wait(1000)
            t = t - 1

            if t == 60 or t == 30 or t == 10 or t == 5 or t == 4 or t == 3 or t == 2 or t == 1 then
                QBCore.Functions.Notify(("C4 detonation in %d seconds"):format(t), "warning")
            end
        end
        localC4Countdowns[truckId] = nil
    end)
end)

-- Event to plant C4
RegisterNetEvent('qb-armored-trucks:client:PlantC4', function(data)
    local truckId = data.truckId
    local PlayerPed = PlayerPedId()
    local truckState = activeTrucks[truckId]

    -- Check if truck exists and isn't exploded
    if not truckState or truckState.exploded then
        QBCore.Functions.Notify("This truck is not available for C4 placement!", "error")
        return
    end

    if truckState.c4Planted then
        QBCore.Functions.Notify("C4 is already planted on this truck!", "error")
        return
    end

    if not DoesEntityExist(truckState.truck) then
        QBCore.Functions.Notify("Truck entity not found.", "error")
        return
    end

    local truckPos = GetEntityCoords(truckState.truck)
    local breachLocation = truckState.breachLocation
    local maxDist = tonumber(Config.BreachDistance) or 20.0

    if breachLocation then
        local breachPos = vector3(breachLocation.x, breachLocation.y, breachLocation.z)
        local dist = #(truckPos - breachPos)
        if dist > maxDist then
            QBCore.Functions.Notify(("Drive the truck to the detonation point first (%dm away)."):format(math.floor(dist)), "error")
            SetBreachRouteBlip(truckId, breachLocation)
            SetNewWaypoint(breachLocation.x, breachLocation.y)
            return
        end
    end

    -- Start planting animation
    TaskStartScenarioInPlace(PlayerPed, "PROP_HUMAN_BUM_BIN", 0, true)
    QBCore.Functions.Progressbar("plant_c4", "Planting C4...", Config.C4PlantTime, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success callback
        ClearPedTasks(PlayerPed)
        local latestPos = GetEntityCoords(truckState.truck)
        QBCore.Functions.TriggerCallback('qb-armored-trucks:server:DetonateC4', function(success, detonateMs)
            if success then
                truckState.c4Planted = true
                TriggerEvent('qb-armored-trucks:client:C4Planted', truckId, detonateMs or Config.C4DetonateTime, GetPlayerServerId(PlayerId()))
            end
        end, truckId, { x = latestPos.x, y = latestPos.y, z = latestPos.z })
    end, function()
        -- Cancel callback
        ClearPedTasks(PlayerPed)
        QBCore.Functions.Notify("You canceled planting the C4!", "error")
    end)
end)

-- Event to handle truck explosion
RegisterNetEvent('qb-armored-trucks:client:ExplodeTruck', function(truckData)
    if not activeTrucks[truckData.id] then return end

    local truck = activeTrucks[truckData.id].truck
    local truckPos = GetEntityCoords(truck)

    -- Create explosion
    AddExplosion(truckPos.x, truckPos.y, truckPos.z, 'EXPLOSION_TANKER', 1.0, true, false, 1.0)
    AddExplosion(truckPos.x + 2.0, truckPos.y + 2.0, truckPos.z, 'EXPLOSION_TANKER', 1.0, true, false, 0.5)
    AddExplosion(truckPos.x - 2.0, truckPos.y - 2.0, truckPos.z, 'EXPLOSION_TANKER', 1.0, true, false, 0.5)

    -- Make truck unusable
    SetVehicleEngineHealth(truck, 0)
    SetVehicleUndriveable(truck, true)
    SetVehicleDoorOpen(truck, 2, false, false) -- Open rear doors
    SetVehicleDoorOpen(truck, 3, false, false)

    -- Mark as exploded
    activeTrucks[truckData.id].exploded = true
    activeTrucks[truckData.id].c4Planted = false
    localC4Countdowns[truckData.id] = nil

    if activeBreachRouteBlips[truckData.id] then
        RemoveBlip(activeBreachRouteBlips[truckData.id])
        activeBreachRouteBlips[truckData.id] = nil
    end

    -- Disable C4 planting target
    exports['qb-target']:RemoveTargetEntity(truck)
end)

-- Event to spawn money bags
RegisterNetEvent('qb-armored-trucks:client:SpawnLootBags', function(truckData)
    if not activeTrucks[truckData.id] then return end

    for _, bagData in ipairs(truckData.moneyBags) do
        local truckPos = activeTrucks[truckData.id].position
        if DoesEntityExist(activeTrucks[truckData.id].truck) then
            truckPos = GetEntityCoords(activeTrucks[truckData.id].truck)
        end
        local bagPos = vector3(
            truckPos.x + bagData.position.x,
            truckPos.y + bagData.position.y,
            truckPos.z + bagData.position.z
        )

        -- Create money bag prop
        local bagModel = 'prop_money_bag_01'
        RequestModel(bagModel)
        while not HasModelLoaded(bagModel) do
            Wait(10)
        end

        local bagProp = CreateObject(bagModel, bagPos.x, bagPos.y, bagPos.z, true, true, false)
        PlaceObjectOnGroundProperly(bagProp)
        FreezeEntityPosition(bagProp, true)

        -- Store bag data
        bagData.prop = bagProp

        -- Setup QB-Target for bag collection
        exports['qb-target']:AddTargetEntity(bagProp, {
            options = {
                {
                    type = "client",
                    event = "qb-armored-trucks:client:CollectMoneyBag",
                    icon = "fas fa-hand-holding-usd",
                    label = "Collect Money Bag",
                    truckId = truckData.id,
                    bagId = bagData.id
                }
            },
            distance = 2.0
        })

        print('^2[ARMOREDRUCKS]^7 Money bag spawned for truck ' .. truckData.id)
    end
end)

-- Event to collect money bag
RegisterNetEvent('qb-armored-trucks:client:CollectMoneyBag', function(data)
    local truckId = data.truckId
    local bagId = data.bagId
    local PlayerPed = PlayerPedId()

    -- Find the truck and bag
    if not activeTrucks[truckId] then return end

    -- Start collection animation
    TaskStartScenarioInPlace(PlayerPed, "PROP_HUMAN_BUM_BIN", 0, true)
    QBCore.Functions.Progressbar("collect_bag", "Collecting money bag...", Config.LootPickupTime, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        -- Success callback
        ClearPedTasks(PlayerPed)
        QBCore.Functions.TriggerCallback('qb-armored-trucks:server:CollectMoneyBag', function(success)
            if success then
                -- Remove bag from truck data and world
                for i, bag in ipairs(activeTrucks[truckId].moneyBags or {}) do
                    if bag.id == bagId then
                        if DoesEntityExist(bag.prop) then
                            DeleteEntity(bag.prop)
                            exports['qb-target']:RemoveTargetEntity(bag.prop)
                        end
                        table.remove(activeTrucks[truckId].moneyBags, i)
                        break
                    end
                end
            end
        end, truckId, bagId)
    end, function()
        -- Cancel callback
        ClearPedTasks(PlayerPed)
        QBCore.Functions.Notify("You canceled collecting the money bag!", "error")
    end)
end)

local function FinishTruckLockpickSuccess(truckId)
    if not activeTrucks[truckId] then return end
    activeTrucks[truckId].lockpicked = true
    local truck = activeTrucks[truckId].truck

    -- Unlock doors
    SetVehicleDoorsLocked(truck, 1) -- Unlocked
    SetVehicleDoorsLockedForAllPlayers(truck, false)

    -- Update QB-Target to C4 planting
    exports['qb-target']:RemoveTargetEntity(truck)
    exports['qb-target']:AddTargetEntity(truck, {
        options = {
            {
                type = "client",
                event = "qb-armored-trucks:client:PlantC4",
                icon = "fas fa-bomb",
                label = "Plant C4",
                truckId = truckId
            }
        },
        distance = Config.InteractDistance
    })

    local breachLocation = activeTrucks[truckId].breachLocation
    if breachLocation then
        SetBreachRouteBlip(truckId, breachLocation)
        SetNewWaypoint(breachLocation.x, breachLocation.y)
        QBCore.Functions.Notify("Truck unlocked. Purple GPS route set to detonation point.", "success")
    else
        QBCore.Functions.Notify("Truck unlocked. Now plant C4 to breach it.", "success")
    end
end

local function RunTruckLockpickMinigame(callback)
    local cbDone = false
    local function done(success)
        if cbDone then return end
        cbDone = true
        callback(success == true)
    end

    -- If qb-lockpick isn't running, fallback to a successful unlock to avoid dead-end flow.
    if GetResourceState('qb-lockpick') ~= 'started' then
        done(true)
        return
    end

    -- Some lockpick resources never respond on certain artifacts; timeout fallback prevents hanging.
    SetTimeout(7000, function()
        done(true)
    end)

    QBCore.Functions.TriggerCallback('qb-lockpick:server:StartGame', function(success)
        done(success == true)
    end, Config.LockpickDifficulty)
end

-- Event to lockpick truck
RegisterNetEvent('qb-armored-trucks:client:LockpickTruck', function(data)
    local truckId = data.truckId
    local PlayerPed = PlayerPedId()

    -- Check if truck exists and isn't already lockpicked
    if not activeTrucks[truckId] or activeTrucks[truckId].lockpicked then
        QBCore.Functions.Notify("This truck is already unlocked!", "error")
        return
    end

    QBCore.Functions.TriggerCallback('qb-armored-trucks:server:HasLockpick', function(hasLockpick)
        if not hasLockpick then
            QBCore.Functions.Notify(("You need a %s to lockpick this truck."):format(Config.LockpickItem), "error")
            return
        end

        -- Start lockpicking animation
        TaskStartScenarioInPlace(PlayerPed, "PROP_HUMAN_BUM_BIN", 0, true)
        QBCore.Functions.Progressbar("lockpick_truck", "Lockpicking truck...", Config.LockpickTime, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, {}, {}, {}, function()
            -- Success callback - start lockpick minigame
            ClearPedTasks(PlayerPed)
            RunTruckLockpickMinigame(function(success)
                if success then
                    FinishTruckLockpickSuccess(truckId)
                else
                    -- Lockpicking failed - optional penalty
                    QBCore.Functions.Notify("You broke the lockpick!", "error")
                    TriggerServerEvent('qb-smallresources:server:RemoveItem', Config.LockpickItem, 1)
                end
            end)
        end, function()
            -- Cancel callback
            ClearPedTasks(PlayerPed)
            QBCore.Functions.Notify("You canceled lockpicking the truck!", "error")
        end)
    end, Config.LockpickItem)
end)

-- Cleanup on resource stop
AddEventHandler('onResourceStop', function(resourceName)
    if (GetCurrentResourceName() ~= resourceName) then return end

    -- Cleanup all active trucks
    for id, truck in pairs(activeTrucks) do
        RemoveTruck(id)
    end
end)

print('^2[ARMOREDRUCKS]^7 QB-Armored-Trucks client loaded successfully!')
