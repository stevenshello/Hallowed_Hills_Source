local cornerselling = false
local hasTarget = false
local lastPed = {}
local stealingPed = nil
local stealData = {}
local availableDrugs = {}
local currentOfferDrug = nil
local CurrentCops = 0
local textDrawn = false
local zoneMade = false
local spawnedBuyer = nil
local lastBuyerSpawnAttempt = 0
local cornerDebug = false
local lastNoPedDebugAt = 0
local lastClosestDebugAt = 0
local buyerModels = {
    `a_m_m_business_01`,
    `a_m_m_hillbilly_01`,
    `a_m_m_og_boss_01`,
    `a_m_y_business_01`,
    `a_m_y_hipster_01`,
    `a_m_y_stbla_02`
}

-- Functions
local function LoadAnimDict(dict)
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(0)
    end
end

local function TooFarAway()
    QBCore.Functions.Notify(Lang:t('error.too_far_away'), 'error')
    LocalPlayer.state:set('inv_busy', false, true)
    cornerselling = false
    hasTarget = false
    availableDrugs = {}
    if spawnedBuyer and DoesEntityExist(spawnedBuyer) then
        DeleteEntity(spawnedBuyer)
        spawnedBuyer = nil
    end
end

local function CornerDebug(msg, notifyType)
    if not cornerDebug then return end
    print(("[qb-drugs][corner-debug] %s"):format(tostring(msg)))
end

local function FindNearbyBuyerPed(coords)
    local myPed = PlayerPedId()
    local closestPed, closestDistance = nil, 99999.0

    local pool = GetGamePool('CPed') or {}
    for i = 1, #pool do
        local ped = pool[i]
        if ped ~= myPed and DoesEntityExist(ped) and not IsPedDeadOrDying(ped) then
            if not IsPedAPlayer(ped) and not IsPedInAnyVehicle(ped) and GetPedType(ped) ~= 28 then
                local pedCoords = GetEntityCoords(ped)
                local dist = #(coords - pedCoords)
                if dist < closestDistance then
                    closestDistance = dist
                    closestPed = ped
                end
            end
        end
    end

    local now = GetGameTimer()
    if now - lastClosestDebugAt > 4000 then
        lastClosestDebugAt = now
        CornerDebug(("Closest ped dist=%.2f ped=%s"):format(tonumber(closestDistance) or -1, tostring(closestPed)))
    end
    if closestPed and closestDistance < 35.0 then
        return closestPed
    end

    return nil
end

local function TrySpawnFallbackBuyer(coords)
    local now = GetGameTimer()
    if (now - lastBuyerSpawnAttempt) < 8000 then
        CornerDebug("Fallback spawn on cooldown")
        return nil
    end
    lastBuyerSpawnAttempt = now

    local model = buyerModels[math.random(1, #buyerModels)]
    RequestModel(model)
    local timeout = GetGameTimer() + 3000
    while not HasModelLoaded(model) and GetGameTimer() < timeout do
        Wait(0)
    end
    if not HasModelLoaded(model) then
        CornerDebug("Failed to load fallback buyer model", 'error')
        return nil
    end

    local angle = math.random() * 6.28318530718
    local distance = math.random(10, 16)
    local testX = coords.x + math.cos(angle) * distance
    local testY = coords.y + math.sin(angle) * distance
    local testZ = coords.z

    local found, spawnCoords, heading = GetSafeCoordForPed(testX, testY, testZ, false, 16)
    if not found then
        CornerDebug("No safe coord found; using raw fallback position", 'error')
        spawnCoords = vector3(testX, testY, testZ)
        heading = GetEntityHeading(PlayerPedId()) + 180.0
    end

    local ped = CreatePed(4, model, spawnCoords.x, spawnCoords.y, spawnCoords.z, heading or 0.0, false, false)
    if not DoesEntityExist(ped) then
        CornerDebug("CreatePed failed for fallback buyer", 'error')
        SetModelAsNoLongerNeeded(model)
        return nil
    end
    SetEntityAsMissionEntity(ped, true, true)
    SetEntityVisible(ped, true, false)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 17, true)
    SetPedCanRagdoll(ped, false)
    SetEntityCollision(ped, true, true)
    SetModelAsNoLongerNeeded(model)

    spawnedBuyer = ped
    CornerDebug(("Spawned fallback buyer at %.1f %.1f %.1f"):format(spawnCoords.x, spawnCoords.y, spawnCoords.z), 'success')
    return ped
end

-- Fixed:
-- swapped the condition to `random <= Config.PoliceCallChance` so "Config.PoliceCallChance", represents the call probability.
local function PoliceCall()
    local random = math.random(1, 100)
    if random <= Config.PoliceCallChance then
        TriggerServerEvent('police:server:policeAlert', 'Drug sale in progress')
    end
end

local function RobberyPed()
    if Config.UseTarget then
        exports['qb-target']:AddEntityZone('stealingPed', stealingPed, {
            name = 'stealingPed',
            debugPoly = false,
        }, {
            options = {
                {
                    icon = 'fas fa-magnifying-glass',
                    label = Lang:t('info.search_ped'),
                    action = function()
                        local player = PlayerPedId()
                        RequestAnimDict('pickup_object')
                        while not HasAnimDictLoaded('pickup_object') do
                            Wait(0)
                        end
                        TaskPlayAnim(player, 'pickup_object', 'pickup_low', 8.0, -8.0, -1, 1, 0, false, false, false)
                        Wait(2000)
                        ClearPedTasks(player)
                        TriggerServerEvent('qb-drugs:server:giveStealItems', stealData.item, stealData.amount)
                        TriggerEvent('qb-inventory:client:ItemBox', QBCore.Shared.Items[stealData.item], 'add')
                        stealingPed = nil
                        stealData = {}
                        exports['qb-target']:RemoveZone('stealingPed')
                    end,
                    canInteract = function(entity)
                        if IsEntityDead(entity) then
                            return true
                        end
                    end
                }
            },
            distance = 1.5,
        })
        CreateThread(function()
            while stealingPed do
                local playerPed = PlayerPedId()
                local pos = GetEntityCoords(playerPed)
                local pedpos = GetEntityCoords(stealingPed)
                local dist = #(pos - pedpos)
                if dist > 100 then
                    stealingPed = nil
                    stealData = {}
                    exports['qb-target']:RemoveZone('stealingPed')
                    break
                end
                Wait(0)
            end
        end)
    else
        CreateThread(function()
            while stealingPed do
                if IsEntityDead(stealingPed) then
                    local playerPed = PlayerPedId()
                    local pos = GetEntityCoords(playerPed)
                    local pedpos = GetEntityCoords(stealingPed)
                    if not Config.UseTarget and #(pos - pedpos) < 1.5 then
                        if not textDrawn then
                            textDrawn = true
                            exports['qb-core']:DrawText(Lang:t('info.pick_up_button'))
                        end
                        if IsControlJustReleased(0, 38) then
                            exports['qb-core']:KeyPressed()
                            textDrawn = false
                            RequestAnimDict('pickup_object')
                            while not HasAnimDictLoaded('pickup_object') do
                                Wait(0)
                            end
                            TaskPlayAnim(playerPed, 'pickup_object', 'pickup_low', 8.0, -8.0, -1, 1, 0, false, false, false)
                            Wait(2000)
                            ClearPedTasks(playerPed)
                            TriggerServerEvent('qb-drugs:server:giveStealItems', stealData.item, stealData.amount)
                            TriggerEvent('qb-inventory:client:ItemBox', QBCore.Shared.Items[stealData.item], 'add')
                            stealingPed = nil
                            stealData = {}
                        end
                    end
                else
                    local playerPed = PlayerPedId()
                    local pos = GetEntityCoords(playerPed)
                    local pedpos = GetEntityCoords(stealingPed)
                    if #(pos - pedpos) > 100 then
                        stealingPed = nil
                        stealData = {}
                        break
                    end
                end
                Wait(0)
            end
        end)
    end
end

local function SellToPed(ped)
    hasTarget = true
    CornerDebug("Attempting sale with candidate ped")

    for i = 1, #lastPed, 1 do
        if lastPed[i] == ped then
            hasTarget = false
            return
        end
    end

    local successChance = math.random(1, 100)
    local scamChance = math.random(1, 100)
    local getRobbed = math.random(1, 100)
    if successChance <= Config.SuccessChance then
        CornerDebug("Ped ignored offer due to success chance roll")
        hasTarget = false
        return
    end

    local drugType = math.random(1, #availableDrugs)
    local stock = tonumber(availableDrugs[drugType].amount) or 1
    local bagAmount
    if stock <= 2 then
        bagAmount = 1
    elseif stock <= 6 then
        bagAmount = math.random(2, math.min(4, stock))
    elseif stock <= 12 then
        bagAmount = math.random(3, math.min(6, stock))
    else
        bagAmount = math.random(4, math.min(10, stock))
    end

    currentOfferDrug = availableDrugs[drugType]

    local ddata = Config.DrugsPrice[currentOfferDrug.item]
    local randomPrice = math.random(ddata.min, ddata.max) * bagAmount
    if scamChance <= Config.ScamChance then randomPrice = math.random(3, 10) * bagAmount end

    SetEntityAsNoLongerNeeded(ped)
    ClearPedTasks(ped)

    local coords = GetEntityCoords(PlayerPedId(), true)
    local pedCoords = GetEntityCoords(ped)
    local pedDist = #(coords - pedCoords)
    if getRobbed <= Config.RobberyChance then
        TaskGoStraightToCoord(ped, coords, 15.0, -1, 0.0, 0.0)
    else
        TaskGoStraightToCoord(ped, coords, 1.2, -1, 0.0, 0.0)
    end

    local approachTimeoutAt = GetGameTimer() + 12000
    while pedDist > 1.5 and DoesEntityExist(ped) and GetGameTimer() < approachTimeoutAt do
        coords = GetEntityCoords(PlayerPedId(), true)
        pedCoords = GetEntityCoords(ped)
        if getRobbed <= Config.RobberyChance then
            TaskGoStraightToCoord(ped, coords, 15.0, -1, 0.0, 0.0)
        else
            TaskGoStraightToCoord(ped, coords, 1.2, -1, 0.0, 0.0)
        end
        TaskGoStraightToCoord(ped, coords, 1.2, -1, 0.0, 0.0)
        pedDist = #(coords - pedCoords)
        Wait(100)
    end

    if not DoesEntityExist(ped) or GetGameTimer() >= approachTimeoutAt then
        CornerDebug("Buyer approach timed out; resetting target flow", 'error')
        hasTarget = false
        if DoesEntityExist(ped) then
            SetPedKeepTask(ped, false)
            SetEntityAsNoLongerNeeded(ped)
            ClearPedTasksImmediately(ped)
        end
        if spawnedBuyer and ped == spawnedBuyer then
            spawnedBuyer = nil
        end
        return
    end

    TaskLookAtEntity(ped, PlayerPedId(), 5500.0, 2048, 3)
    TaskTurnPedToFaceEntity(ped, PlayerPedId(), 5500)
    TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_STAND_IMPATIENT_UPRIGHT', 0, false)

    if hasTarget then
        while pedDist < 1.5 and not IsPedDeadOrDying(ped) do
            local coords2 = GetEntityCoords(PlayerPedId(), true)
            local pedCoords2 = GetEntityCoords(ped)
            local pedDist2 = #(coords2 - pedCoords2)
            if getRobbed <= Config.RobberyChance then
                TriggerServerEvent('qb-drugs:server:robCornerDrugs', drugType, bagAmount)
                QBCore.Functions.Notify(("%dx %s has been stolen, kill npc to get it back"):format(bagAmount, availableDrugs[drugType].label), 'error', 7000)
                stealingPed = ped
                stealData = {
                    item = availableDrugs[drugType].item,
                    drugType = drugType,
                    amount = bagAmount,
                }
                hasTarget = false
                local moveto = GetEntityCoords(PlayerPedId())
                local movetoCoords = { x = moveto.x + math.random(100, 500), y = moveto.y + math.random(100, 500), z = moveto.z, }
                ClearPedTasksImmediately(ped)
                TaskGoStraightToCoord(ped, movetoCoords.x, movetoCoords.y, movetoCoords.z, 15.0, -1, 0.0, 0.0)
                lastPed[#lastPed + 1] = ped
                RobberyPed()
                break
            else
                if pedDist2 < 1.5 and cornerselling then
                    if Config.UseTarget and not zoneMade then
                        zoneMade = true
                        exports['qb-target']:AddEntityZone('sellingPed', ped, {
                            name = 'sellingPed',
                            debugPoly = false,
                        }, {
                            options = {
                                {
                                    icon = 'fas fa-hand-holding-dollar',
                                    label = Lang:t('info.target_drug_offer', { bags = bagAmount, drugLabel = currentOfferDrug.label, randomPrice = randomPrice }),
                                    action = function(entity)
                                        if IsPedInAnyVehicle(PlayerPedId(), false) then
                                            QBCore.Functions.Notify(Lang:t('error.in_vehicle'), 'error')
                                            hasTarget = false
                                            SetPedKeepTask(entity, false)
                                            SetEntityAsNoLongerNeeded(entity)
                                            ClearPedTasksImmediately(entity)
                                            lastPed[#lastPed + 1] = entity
                                            exports['qb-target']:RemoveZone('sellingPed')
                                            return
                                        else
                                            exports['qb-target']:RemoveZone('sellingPed')
                                            QBCore.Functions.Progressbar('cornerSelling', Lang:t('info.selling_to_ped'), '5000', false, false, {
                                                disableMovement = true,
                                                disableCarMovement = true,
                                                disableMouse = false,
                                                disableCombat = false,
                                            }, {}, {}, {}, function()
                                                TriggerServerEvent('qb-drugs:server:sellCornerDrugs', drugType, bagAmount, randomPrice)
                                                hasTarget = false
                                                LoadAnimDict('gestures@f@standing@casual')
                                                TaskPlayAnim(PlayerPedId(), 'gestures@f@standing@casual', 'gesture_point', 3.0, 3.0, -1, 49, 0, 0, 0, 0)
                                                Wait(650)
                                                ClearPedTasks(PlayerPedId())
                                                SetPedKeepTask(entity, false)
                                                SetEntityAsNoLongerNeeded(entity)
                                                ClearPedTasksImmediately(entity)
                                                lastPed[#lastPed + 1] = entity
                                                --exports['qb-target']:RemoveZone('sellingPed')
                                                PoliceCall()
                                            end)
                                        end
                                    end,
                                },
                                {
                                    icon = 'fas fa-x',
                                    label = 'Decline offer',
                                    action = function(entity)
                                        QBCore.Functions.Notify(Lang:t('error.offer_declined'), 'error')
                                        hasTarget = false
                                        SetPedKeepTask(entity, false)
                                        SetEntityAsNoLongerNeeded(entity)
                                        ClearPedTasksImmediately(entity)
                                        lastPed[#lastPed + 1] = entity
                                        exports['qb-target']:RemoveZone('sellingPed')
                                    end,
                                },
                            },
                            distance = 1.5,
                        })
                    elseif not Config.UseTarget then
                        if not textDrawn then
                            textDrawn = true
                            exports['qb-core']:DrawText(Lang:t('info.drug_offer', { bags = bagAmount, drugLabel = currentOfferDrug.label, randomPrice = randomPrice }))
                        end
                        if IsControlJustPressed(0, 38) then
                            if IsPedInAnyVehicle(PlayerPedId(), false) then
                                QBCore.Functions.Notify(Lang:t('error.in_vehicle'), 'error')
                                exports['qb-core']:KeyPressed()
                                textDrawn = false
                                hasTarget = false
                                SetPedKeepTask(ped, false)
                                SetEntityAsNoLongerNeeded(ped)
                                ClearPedTasksImmediately(ped)
                                lastPed[#lastPed + 1] = ped
                                break
                            else
                                exports['qb-core']:KeyPressed()
                                textDrawn = false
                                QBCore.Functions.Progressbar('cornerSelling', Lang:t('info.selling_to_ped'), '5000', false, false, {
                                    disableMovement = true,
                                    disableCarMovement = true,
                                    disableMouse = false,
                                    disableCombat = false,
                                }, {}, {}, {}, function()
                                    TriggerServerEvent('qb-drugs:server:sellCornerDrugs', drugType, bagAmount, randomPrice)
                                    hasTarget = false
                                    LoadAnimDict('gestures@f@standing@casual')
                                    TaskPlayAnim(PlayerPedId(), 'gestures@f@standing@casual', 'gesture_point', 3.0, 3.0, -1, 49, 0, 0, 0, 0)
                                    Wait(650)
                                    ClearPedTasks(PlayerPedId())
                                    SetPedKeepTask(ped, false)
                                    SetEntityAsNoLongerNeeded(ped)
                                    ClearPedTasksImmediately(ped)
                                    lastPed[#lastPed + 1] = ped
                                    PoliceCall()
                                end)
                            end
                        end
                        if IsControlJustPressed(0, 47) then
                            exports['qb-core']:KeyPressed()
                            textDrawn = false
                            QBCore.Functions.Notify(Lang:t('error.offer_declined'), 'error')
                            hasTarget = false
                            SetPedKeepTask(ped, false)
                            SetEntityAsNoLongerNeeded(ped)
                            ClearPedTasksImmediately(ped)
                            lastPed[#lastPed + 1] = ped
                            break
                        end
                    end
                else
                    if Config.UseTarget then
                        zoneMade = false
                        exports['qb-target']:RemoveZone('sellingPed')
                    else
                        if textDrawn then
                            exports['qb-core']:HideText()
                            textDrawn = false
                        end
                    end
                    hasTarget = false
                    SetPedKeepTask(ped, false)
                    SetEntityAsNoLongerNeeded(ped)
                    ClearPedTasksImmediately(ped)
                    lastPed[#lastPed + 1] = ped
                    break
                end
            end
            Wait(0)
        end
        Wait(math.random(4000, 7000))
    end
end

local function ToggleSelling()
    if not cornerselling then
        cornerselling = true
        LocalPlayer.state:set('inv_busy', true, true)
        QBCore.Functions.Notify(Lang:t('info.started_selling_drugs'))
        local startLocation = GetEntityCoords(PlayerPedId())
        CreateThread(function()
            while cornerselling do
                local ok, err = pcall(function()
                    local player = PlayerPedId()
                    local coords = GetEntityCoords(player)
                    if not hasTarget then
                        local closestPed = FindNearbyBuyerPed(coords)
                        if closestPed then
                            CornerDebug("Using nearby ambient ped as buyer", 'success')
                            SellToPed(closestPed)
                        else
                            local fallbackPed = TrySpawnFallbackBuyer(coords)
                            if fallbackPed then
                                CornerDebug("Using spawned fallback ped as buyer", 'success')
                                SellToPed(fallbackPed)
                            else
                                local now = GetGameTimer()
                                if now - lastNoPedDebugAt > 10000 then
                                    lastNoPedDebugAt = now
                                    CornerDebug("No buyer found/spawned yet; stay in busy area and wait...", 'error')
                                end
                            end
                        end
                    end
                    local startDist = #(startLocation - coords)
                    if startDist > 10 then
                        TooFarAway()
                    end
                end)
                if not ok then
                    print(("[qb-drugs][corner-debug] loop error: %s"):format(tostring(err)))
                    QBCore.Functions.Notify("Corner selling loop crashed; check F8 logs.", "error", 5000)
                    cornerselling = false
                    LocalPlayer.state:set('inv_busy', false, true)
                    break
                end
                Wait(0)
            end
        end)
    else
        stealingPed = nil
        stealData = {}
        if spawnedBuyer and DoesEntityExist(spawnedBuyer) then
            DeleteEntity(spawnedBuyer)
            spawnedBuyer = nil
        end
        cornerselling = false
        LocalPlayer.state:set('inv_busy', false, true)
        QBCore.Functions.Notify(Lang:t('info.stopped_selling_drugs'))
    end
end

-- Events
RegisterNetEvent('qb-drugs:client:cornerselling', function()
    QBCore.Functions.TriggerCallback('qb-drugs:server:cornerselling:getAvailableDrugs', function(result)
        CornerDebug(("Callback returned drugs: %s"):format(result and json.encode(result) or "nil"))
        if CurrentCops >= Config.MinimumDrugSalePolice then
            if IsPedInAnyVehicle(PlayerPedId(), false) then
                CornerDebug("Blocked: player in vehicle", 'error')
                QBCore.Functions.Notify(Lang:t('error.in_vehicle'), 'error')
            else
                if result then
                    availableDrugs = result
                    CornerDebug(("Starting with %d available drug entries"):format(#availableDrugs), 'success')
                    ToggleSelling()
                else
                    CornerDebug("Blocked: no sellable drugs detected in inventory", 'error')
                    QBCore.Functions.Notify(Lang:t('error.has_no_drugs'), 'error')
                    LocalPlayer.state:set('inv_busy', false, true)
                end
            end
        else
            CornerDebug(("Blocked: cops %d/%d"):format(CurrentCops, Config.MinimumDrugSalePolice), 'error')
            QBCore.Functions.Notify(Lang:t('error.not_enough_police', { polices = Config.MinimumDrugSalePolice }), 'error')
        end
    end)
end)

RegisterCommand('cornerselldebug', function()
    cornerDebug = not cornerDebug
    QBCore.Functions.Notify(("Corner debug %s"):format(cornerDebug and "ON" or "OFF"), cornerDebug and 'success' or 'error')
end, false)

RegisterNetEvent('police:SetCopCount', function(amount)
    CurrentCops = amount
end)

RegisterNetEvent('qb-drugs:client:refreshAvailableDrugs', function(items)
    availableDrugs = items
    if availableDrugs == nil or #availableDrugs <= 0 then
        QBCore.Functions.Notify(Lang:t('error.no_drugs_left'), 'error')
        cornerselling = false
        LocalPlayer.state:set('inv_busy', false, true)
    end
end)
