local QBCore = exports['qb-core']:GetCoreObject()
local CurrentLocation = nil
local Blips = {}
local IsWorking = false
local WorkAttemptSeq = 0
local CurrentAttemptId = nil
local CurrentAttemptStartAt = 0
local WorkHardTimeoutMs = 20000

local function DebugLog(message)
    if not (Config and Config.Debug) then return end
    print(('[HH_builder][client][%d] %s'):format(GetGameTimer(), tostring(message)))
end

local function SetWorkingState(state, reason, attemptId)
    IsWorking = state
    if state then
        CurrentAttemptId = attemptId or CurrentAttemptId
        CurrentAttemptStartAt = GetGameTimer()
    else
        CurrentAttemptId = nil
        CurrentAttemptStartAt = 0
    end
    DebugLog(('SetWorkingState=%s reason=%s attempt=%s'):format(
        tostring(state),
        tostring(reason),
        tostring(attemptId or 'n/a')
    ))
end

local function BuildSafeAnim(task, attemptId)
    if not task then return {} end
    local dict = task.animDict
    local anim = task.anim

    if dict and dict ~= '' and type(DoesAnimDictExist) == 'function' and not DoesAnimDictExist(dict) then
        DebugLog(('Attempt %s -> invalid anim dict "%s", using fallback anim'):format(tostring(attemptId), tostring(dict)))
        return {
            animDict = 'mini@repair',
            anim = 'fixing_a_ped',
            flags = 49,
        }
    end

    if not dict or dict == '' or not anim or anim == '' then
        return {}
    end

    return {
        animDict = dict,
        anim = anim,
        flags = 49,
    }
end

CreateThread(function()
    while true do
        Wait(500)
        if IsWorking and CurrentAttemptStartAt > 0 then
            local elapsed = GetGameTimer() - CurrentAttemptStartAt
            if elapsed > WorkHardTimeoutMs then
                local stuckAttempt = CurrentAttemptId
                SetWorkingState(false, 'global_watchdog_timeout', stuckAttempt)
                QBCore.Functions.Notify('Builder action was stuck and got reset. Try again.', 'error')
                DebugLog(('Global watchdog fired after %dms for attempt=%s'):format(elapsed, tostring(stuckAttempt)))
            end
        end
    end
end)

local TaskDefs = {
    pipes = {
        progressId = 'layPipes',
        label = 'Installing Pipe...',
        animDict = 'mini@repair',
        anim = 'fixing_a_ped'
    },
    concrete = {
        progressId = 'pourConcrete',
        label = 'Pouring Concrete...',
        animDict = 'amb@world_human_janitor@male@idle_a',
        anim = 'idle_a'
    },
    wall_parts = {
        progressId = 'buildWalls',
        label = 'Building Wall...',
        animDict = 'anim@heists@box_carry@',
        anim = 'walk'
    },
    welding_kit = {
        progressId = 'weldMetals',
        label = 'Welding Metal...',
        animDict = 'amb@world_human_welding@male@base',
        anim = 'base'
    }
}

-- Load blips for job locations and job center
Citizen.CreateThread(function()
    local showedBuildingLegend = false

    for _, location in pairs(Config.Locations) do
        local blip = AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
        SetBlipSprite(blip, Config.BlipSprite)
        SetBlipColour(blip, Config.BlipColor)
        SetBlipScale(blip, Config.BlipScale)
        SetBlipAsShortRange(blip, true)
        if showedBuildingLegend then
            SetBlipHiddenOnLegend(blip, true)
        else
            showedBuildingLegend = true
        end
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Building Job")
        EndTextCommandSetBlipName(blip)
        table.insert(Blips, blip)
    end

    -- Job center blip at City Hall
    local centerBlip = AddBlipForCoord(Config.JobCenter.coords.x, Config.JobCenter.coords.y, Config.JobCenter.coords.z)
    SetBlipSprite(centerBlip, Config.JobCenter.blipSprite)
    SetBlipColour(centerBlip, Config.JobCenter.blipColor)
    SetBlipScale(centerBlip, 0.8)
    SetBlipAsShortRange(centerBlip, true)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(Config.JobCenter.blipName)
    EndTextCommandSetBlipName(centerBlip)
end)

-- Job sign up at City Hall
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local coords = GetEntityCoords(PlayerPedId())
        local dist = Vdist(coords.x, coords.y, coords.z, Config.JobCenter.coords.x, Config.JobCenter.coords.y, Config.JobCenter.coords.z)
        if dist < 10.0 then
            DrawMarker(2, Config.JobCenter.coords.x, Config.JobCenter.coords.y, Config.JobCenter.coords.z + 1.0, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.5, 0.5, 0.5, 255, 255, 255, 255, true, true, 2, nil, nil, false)
            if dist < 2.0 then
                QBCore.Functions.DrawText3D(Config.JobCenter.coords.x, Config.JobCenter.coords.y, Config.JobCenter.coords.z + 1.0, "[E] Apply for Builder Job")
                if IsControlJustPressed(0, 38) then
                    TriggerServerEvent('qb-builder:applyJob')
                    GiveBuilderUniform()
                end
            end
        end
    end
end)

-- Check player job and setup markers
Citizen.CreateThread(function()
    while true do
        Citizen.Wait(0)
        local player = QBCore.Functions.GetPlayerData()
        if player.job and player.job.name == Config.JobName then
            for _, location in pairs(Config.Locations) do
                local pos = GetEntityCoords(PlayerPedId())
                local dist = Vdist(pos.x, pos.y, pos.z, location.coords.x, location.coords.y, location.coords.z)
                if dist < 10.0 then
                    DrawMarker(2, location.coords.x, location.coords.y, location.coords.z + 1.0, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0, 0.5, 0.5, 0.5, 255, 0, 0, 255, true, true, 2, nil, nil, false)
                    if dist < 2.0 then
                        QBCore.Functions.DrawText3D(location.coords.x, location.coords.y, location.coords.z + 1.0, "[E] Work at Site")
                        if IsControlJustPressed(0, 38) and not IsWorking then
                            CurrentLocation = location
                            DebugLog(('Pressed E at site %s, starting task flow'):format(location.name or 'unknown'))
                            StartWorkAtSite()
                        elseif IsControlJustPressed(0, 38) and IsWorking then
                            DebugLog('Pressed E while IsWorking=true, ignored.')
                        end
                    end
                end
            end
        end
    end
end)

function StartWorkAtSite()
    if IsWorking then
        local elapsed = (CurrentAttemptStartAt > 0) and (GetGameTimer() - CurrentAttemptStartAt) or -1
        DebugLog(('StartWorkAtSite blocked because IsWorking=true elapsed=%sms attempt=%s'):format(tostring(elapsed), tostring(CurrentAttemptId)))
        if elapsed > WorkHardTimeoutMs then
            local stuckAttempt = CurrentAttemptId
            SetWorkingState(false, 'blocked_path_recovery', stuckAttempt)
            QBCore.Functions.Notify('Recovered from stuck builder action. Press E again.', 'error')
            DebugLog(('Blocked-path recovery unlocked stuck attempt=%s elapsed=%sms'):format(tostring(stuckAttempt), tostring(elapsed)))
        end
        return
    end
    WorkAttemptSeq = WorkAttemptSeq + 1
    local attemptId = WorkAttemptSeq
    SetWorkingState(true, 'start_work', attemptId)
    DebugLog(('Attempt %d -> StartWorkAtSite begin'):format(attemptId))
    local callbackReturned = false

    CreateThread(function()
        local timeoutAt = GetGameTimer() + 8000
        while not callbackReturned do
            Wait(200)
            if GetGameTimer() > timeoutAt then
                if IsWorking then
                    SetWorkingState(false, 'callback_timeout', attemptId)
                    DebugLog(('Attempt %d -> callback timeout after 8s, unlocking IsWorking'):format(attemptId))
                    QBCore.Functions.Notify('Builder task timed out. Try again.', 'error')
                end
                break
            end
        end
    end)

    QBCore.Functions.TriggerCallback('qb-builder:getAvailableItems', function(availableItems)
        callbackReturned = true
        DebugLog(('Attempt %d -> callback returned, available=%d'):format(attemptId, #availableItems))
        if #availableItems == 0 then
            QBCore.Functions.Notify('You need supplies! Buy them from the truck.', 'error')
            SetWorkingState(false, 'no_supplies', attemptId)
            DebugLog(('Attempt %d -> no supplies, IsWorking=false'):format(attemptId))
            return
        end

        local selectedTask = availableItems[math.random(1, #availableItems)]
        local task = TaskDefs[selectedTask.item]
        if not task then
            QBCore.Functions.Notify('Invalid task setup.', 'error')
            SetWorkingState(false, 'invalid_task', attemptId)
            DebugLog(('Attempt %d -> invalid task for item=%s, IsWorking=false'):format(attemptId, tostring(selectedTask.item)))
            return
        end

        local progressId = ('%s_%d'):format(task.progressId, GetGameTimer())
        local progressFinished = false
        local animData = BuildSafeAnim(task, attemptId)
        DebugLog(('Attempt %d -> selected item=%s progressId=%s'):format(attemptId, tostring(selectedTask.item), progressId))
        QBCore.Functions.Progressbar(progressId, task.label, 5000, false, true, {
            disableMovement = true,
            disableCarMovement = true,
            disableMouse = false,
            disableCombat = true,
        }, animData, {}, {}, function()
            progressFinished = true
            DebugLog(('Attempt %d -> progress finished, sending completeTask item=%s'):format(attemptId, tostring(selectedTask.item)))
            TriggerServerEvent('qb-builder:completeTask', selectedTask.item, attemptId)
            SetWorkingState(false, 'progress_success', attemptId)
            DebugLog(('Attempt %d -> IsWorking=false after progress success'):format(attemptId))
        end, function()
            progressFinished = true
            QBCore.Functions.Notify('Task cancelled', 'error')
            SetWorkingState(false, 'progress_cancel', attemptId)
            DebugLog(('Attempt %d -> progress cancelled, IsWorking=false'):format(attemptId))
        end)

        -- Hard fail-safe in case progressbar never triggers finish/cancel callback.
        CreateThread(function()
            local timeoutAtProgress = GetGameTimer() + 12000
            while not progressFinished do
                Wait(250)
                if GetGameTimer() > timeoutAtProgress then
                    if IsWorking and CurrentAttemptId == attemptId then
                        SetWorkingState(false, 'progress_stuck_timeout', attemptId)
                        QBCore.Functions.Notify('Work action unstuck by fail-safe. Try again.', 'error')
                        DebugLog(('Attempt %d -> progress stuck timeout fired; unlocked IsWorking'):format(attemptId))
                    end
                    break
                end
            end
        end)
    end)
end

RegisterNetEvent('qb-builder:setGPS')

AddEventHandler('qb-builder:setGPS', function(x, y, z)
    SetNewWaypoint(x, y)
    QBCore.Functions.Notify('GPS set to construction site!', 'info')
end)

RegisterNetEvent('qb-builder:spawnSupplyVehicle')
AddEventHandler('qb-builder:spawnSupplyVehicle', function(x, y, z, h)
    QBCore.Functions.SpawnVehicle(Config.SupplyVehicle, function(veh)
        SetEntityCoords(veh, x, y, z)
        SetEntityHeading(veh, h)
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
        exports['qb-target']:AddTargetEntity(veh, {
            options = {
                {
                    type = 'client',
                    event = 'qb-builder:openSupplyMenu',
                    icon = "fas fa-truck",
                    label = "Take Supplies"
                }
            },
            distance = 3.0
        })
    end)
end)

RegisterNetEvent('qb-builder:openSupplyMenu', function()
    DebugLog('openSupplyMenu triggered from qb-target')

    if GetResourceState('qb-menu') ~= 'started' then
        DebugLog('openSupplyMenu failed: qb-menu is not started')
        QBCore.Functions.Notify('Supply menu unavailable right now.', 'error')
        return
    end

    local menu = {
        {
            header = "Truck Supplies",
            isMenuHeader = true
        },
        {
            header = "Take Pipes",
            txt = ("Pipes: $%s"):format(tostring(Config.ItemPrices.pipes)),
            params = {
                event = "qb-builder:takeItem",
                args = { item = Config.Items.pipes, label = "Pipes" }
            }
        },
        {
            header = "Take Concrete",
            txt = ("Concrete: $%s"):format(tostring(Config.ItemPrices.concrete)),
            params = {
                event = "qb-builder:takeItem",
                args = { item = Config.Items.concrete, label = "Concrete" }
            }
        },
        {
            header = "Take Wall Parts",
            txt = ("Wall Parts: $%s"):format(tostring(Config.ItemPrices.wall_parts)),
            params = {
                event = "qb-builder:takeItem",
                args = { item = Config.Items.walls, label = "Wall Parts" }
            }
        },
        {
            header = "Take Welding Kit",
            txt = ("Welding Kit: $%s"):format(tostring(Config.ItemPrices.welding_kit)),
            params = {
                event = "qb-builder:takeItem",
                args = { item = Config.Items.weld, label = "Welding Kit" }
            }
        }
    }

    exports['qb-menu']:openMenu(menu)
end)

local function PurchaseSupply(item, label, amount)
    DebugLog(('PurchaseSupply item=%s label=%s amount=%s'):format(tostring(item), tostring(label), tostring(amount)))
    QBCore.Functions.TriggerCallback('qb-builder:canAfford', function(hasmoney)
        DebugLog(('PurchaseSupply result item=%s amount=%s hasmoney=%s'):format(tostring(item), tostring(amount), tostring(hasmoney)))
        if hasmoney then
            QBCore.Functions.Notify(('Buying %dx %s...'):format(amount, label), 'info')
            TriggerServerEvent('qb-builder:buyItem', item, amount)
        else
            QBCore.Functions.Notify('Not enough money!', 'error')
        end
    end, item, amount)
end

RegisterNetEvent('qb-builder:takeItem', function(data)
    local item = data and data.item or data
    local label = data and data.label or item
    if not item then return end
    DebugLog(('takeItem opened item=%s label=%s'):format(tostring(item), tostring(label)))

    local amount = 1
    if GetResourceState('qb-input') == 'started' then
        local dialog = exports['qb-input']:ShowInput({
            header = ('Take %s'):format(label or 'Supplies'),
            submitText = 'Buy',
            inputs = {
                {
                    text = 'Quantity',
                    name = 'amount',
                    type = 'number',
                    isRequired = true,
                    default = 1
                }
            }
        })
        if not dialog then return end
        amount = math.floor(tonumber(dialog.amount) or 0)
    else
        exports['qb-menu']:openMenu({
            { header = ('Take %s'):format(label), isMenuHeader = true },
            { header = 'Take x1', params = { event = 'qb-builder:takeItemQuick', args = { item = item, label = label, amount = 1 } } },
            { header = 'Take x5', params = { event = 'qb-builder:takeItemQuick', args = { item = item, label = label, amount = 5 } } },
            { header = 'Take x10', params = { event = 'qb-builder:takeItemQuick', args = { item = item, label = label, amount = 10 } } },
            { header = 'Take x25', params = { event = 'qb-builder:takeItemQuick', args = { item = item, label = label, amount = 25 } } }
        })
        return
    end

    if amount < 1 then
        QBCore.Functions.Notify('Invalid quantity.', 'error')
        return
    end
    if amount > 100 then
        amount = 100
    end

    PurchaseSupply(item, label, amount)
end)

RegisterNetEvent('qb-builder:takeItemQuick', function(data)
    if not data or not data.item then return end
    local amount = math.max(1, math.min(100, math.floor(tonumber(data.amount) or 1)))
    DebugLog(('takeItemQuick item=%s amount=%s'):format(tostring(data.item), tostring(amount)))
    PurchaseSupply(data.item, data.label or data.item, amount)
end)

RegisterNetEvent('qb-builder:debugTaskResult', function(data)
    if not data then return end
    DebugLog(('Server task result attempt=%s item=%s status=%s detail=%s'):format(
        tostring(data.attemptId),
        tostring(data.item),
        tostring(data.status),
        tostring(data.detail)
    ))
end)

-- Add uniform or clothes
function GiveBuilderUniform()
    if QBCore.Functions.GetPlayerData().job.name == Config.JobName then
        TriggerEvent('qb-clothing:client:loadOutfit', {
            outfitData = {
                ["shirt"] = {item = 15, texture = 0},
                ["pants"] = {item = 9, texture = 0},
                ["shoes"] = {item = 1, texture = 0},
                ["bag"] = {item = 0, texture = 0}
            }
        })
    end
end

-- Tutorials
local tutorialsShown = false
Citizen.CreateThread(function()
    if not tutorialsShown then
        QBCore.Functions.Notify('Welcome to Builder Job. Press E at sites after getting supplies.', 'info', 10000)
        tutorialsShown = true
    end
end)
