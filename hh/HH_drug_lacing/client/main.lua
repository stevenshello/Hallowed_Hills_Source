QBCore = exports['qb-core']:GetCoreObject()
local hasMenu = false
local dealerPed = 0
local methTable = 0
local gradeTable = 0
local wrapperTable = 0
local workTableModel = `tr_prop_meth_table01a`
local inventoryBypassActive = false
local activeTimedAction = nil
local ACTION_CANCEL_DISTANCE = math.max(1.0, tonumber(Config.ActionCancelDistance) or 35.0)
local activeProgressName = nil

local function DebugLog(message, ...)
    if not Config.Debug then
        return
    end
    print(('[HH_drug_lacing][client][%d] %s'):format(GetGameTimer(), message:format(...)))
end

local function SetInventoryBypass(active)
    local allow = Config.AllowInventoryDuringActions == true
    inventoryBypassActive = allow and active == true
    if inventoryBypassActive then
        if LocalPlayer and LocalPlayer.state then
            LocalPlayer.state:set('inv_busy', false, true)
        end
        TriggerEvent('inventory:client:busy:status', false)
        DebugLog('Inventory bypass enabled during action')
    else
        DebugLog('Inventory bypass disabled')
    end
end

CreateThread(function()
    while true do
        if inventoryBypassActive then
            if LocalPlayer and LocalPlayer.state and LocalPlayer.state.inv_busy then
                LocalPlayer.state:set('inv_busy', false, true)
            end
            TriggerEvent('inventory:client:busy:status', false)
            Wait(100)
        else
            Wait(500)
        end
    end
end)

CreateThread(function()
    QBCore = Utils.GetCoreObject()
    hasMenu = (GetResourceState('qb-menu') == 'started')
    DebugLog('Init: UseProgressbar=%s qb-menu=%s qb-progressbar=%s qb-target=%s',
        tostring(Config.UseProgressbar),
        GetResourceState('qb-menu'),
        GetResourceState('qb-progressbar'),
        GetResourceState('qb-target')
    )

    if GetResourceState('qb-target') == 'started' then
        for i = 1, 5 do
            pcall(function()
                exports['qb-target']:RemoveZone(('hd_drug_%d'):format(i))
            end)
        end
        DebugLog('Requested removal of legacy qb-target zones hd_drug_1..5')
    end

    SpawnProps()
    if Config.SpawnDealerPed then SpawnDealerPed() end
end)

local function Draw3DText(x, y, z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextFont(0); SetTextProportional(0); SetTextScale(0.32, 0.32)
    SetTextColour(255, 255, 255, 215); SetTextEntry("STRING"); SetTextCentre(1)
    AddTextComponentString(text); DrawText(0.0, 0.0); ClearDrawOrigin()
end

local function AsVec3(point)
    return vec3(point.x, point.y, point.z)
end

local function DrawInteractionMarker(point)
    DrawMarker(
        2,
        point.x, point.y, point.z + 0.08,
        0.0, 0.0, 0.0,
        0.0, 0.0, 0.0,
        0.2, 0.2, 0.2,
        46, 204, 113, 185,
        false, true, 2, false, nil, nil, false
    )
end

local function ClonePointWithZOffset(point, zOffset)
    local offset = tonumber(zOffset) or 0.0
    return vec4(point.x, point.y, point.z + offset, point.w or 0.0)
end

local function DeleteEntitySafe(entity)
    if entity and entity ~= 0 and DoesEntityExist(entity) then
        SetEntityAsMissionEntity(entity, true, true)
        DeleteEntity(entity)
    end
end

local function RemoveDuplicateTablesNear(point, keepEntity)
    local pool = GetGamePool('CObject')
    local keep = tonumber(keepEntity) or 0
    for _, entity in ipairs(pool) do
        if entity and entity ~= 0 and entity ~= keep and DoesEntityExist(entity) then
            if GetEntityModel(entity) == workTableModel then
                local objPos = GetEntityCoords(entity)
                if #(objPos - vec3(point.x, point.y, point.z)) <= 2.5 then
                    DeleteEntitySafe(entity)
                end
            end
        end
    end
end

local function SpawnGroundedTable(modelHash, point, useExactZ)
    if not HasModelLoaded(modelHash) then
        RequestModel(modelHash)
        while not HasModelLoaded(modelHash) do
            Wait(10)
        end
    end

    RequestCollisionAtCoord(point.x, point.y, point.z)
    Wait(25)

    local configuredZ = tonumber(point.z) or 0.0
    local spawnZ = configuredZ
    local foundGround, groundZ = GetGroundZFor_3dCoord(point.x, point.y, point.z + 5.0, false)
    local useGroundSnap = false
    if not useExactZ and foundGround and math.abs((tonumber(groundZ) or configuredZ) - configuredZ) <= 3.0 then
        spawnZ = groundZ
        useGroundSnap = true
    end

    local tableEntity = CreateObject(modelHash, point.x, point.y, spawnZ, false, false, false)
    if not tableEntity or tableEntity == 0 then
        tableEntity = CreateObject(modelHash, point.x, point.y, point.z + 0.05, false, false, false)
    end
    if not tableEntity or tableEntity == 0 then
        DebugLog('Table spawn failed at %.4f %.4f %.4f', point.x, point.y, point.z)
        return 0
    end

    SetEntityHeading(tableEntity, point.w or 0.0)
    SetEntityCoordsNoOffset(tableEntity, point.x, point.y, spawnZ, false, false, false)
    if useGroundSnap then
        PlaceObjectOnGroundProperly(tableEntity)
        PlaceObjectOnGroundOrObjectProperly(tableEntity)
    elseif useExactZ then
        -- Keep exact interior placement, but still try to settle onto nearby floor/object.
        PlaceObjectOnGroundOrObjectProperly(tableEntity)
        local _, placedZ = table.unpack(GetEntityCoords(tableEntity))
        if math.abs((tonumber(placedZ) or configuredZ) - configuredZ) > 3.0 then
            SetEntityCoordsNoOffset(tableEntity, point.x, point.y, configuredZ, false, false, false)
        end
    end
    SetEntityCollision(tableEntity, true, true)
    FreezeEntityPosition(tableEntity, true)
    SetEntityInvincible(tableEntity, true)
    DebugLog(
        'Table spawned entity=%s at %.4f %.4f %.4f heading=%.2f exactZ=%s snapped=%s',
        tostring(tableEntity), point.x, point.y, spawnZ, tonumber(point.w) or 0.0, tostring(useExactZ), tostring(useGroundSnap)
    )
    return tableEntity
end

local function ForceCancelProgressUI(reason)
    local hasProgressbar = GetResourceState('progressbar') == 'started'
    local hasQBProgressbar = GetResourceState('qb-progressbar') == 'started'
    if hasProgressbar or hasQBProgressbar then
        TriggerEvent('progressbar:client:cancel')
    end
    if activeProgressName then
        DebugLog('Force canceled progress UI reason=%s name=%s', tostring(reason or 'unknown'), tostring(activeProgressName))
    else
        DebugLog('Force canceled progress UI reason=%s name=none', tostring(reason or 'unknown'))
    end
    activeProgressName = nil
    SetInventoryBypass(false)
end

local function DoSimpleProgress(label, time, onSuccess, onCancel)
    local usedProgress = false
    SetInventoryBypass(true)
    ForceCancelProgressUI('before_start_new')
    local progressId = ('hd_drug_action_%d'):format(GetGameTimer())
    activeProgressName = progressId

    if Config.UseProgressbar and QBCore and QBCore.Functions and QBCore.Functions.Progressbar then
        usedProgress = true
        DebugLog('Progress start via QBCore.Functions.Progressbar label=%s duration=%d', tostring(label), tonumber(time) or 0)
        QBCore.Functions.Progressbar(
            progressId,
            label,
            time,
            false,
            true,
            {
                disableMovement = false,
                disableCarMovement = true,
                disableMouse = false,
                disableCombat = true
            },
            {
                animDict = 'amb@world_human_gardener_plant@male@idle_a',
                anim = 'idle_a',
                flags = 49
            },
            {},
            {},
            function()
                DebugLog('Progress success via QBCore.Functions.Progressbar label=%s', tostring(label))
                ForceCancelProgressUI('success_callback_qbcore')
                if onSuccess then onSuccess() end
            end,
            function()
                DebugLog('Progress canceled via QBCore.Functions.Progressbar label=%s', tostring(label))
                ForceCancelProgressUI('cancel_callback_qbcore')
                if onCancel then onCancel() end
            end
        )
    elseif Config.UseProgressbar and GetResourceState('qb-progressbar') == 'started' then
        usedProgress = true
        DebugLog('Progress start via qb-progressbar label=%s duration=%d', tostring(label), tonumber(time) or 0)
        exports['qb-progressbar']:Progress({
            name = progressId,
            duration = time,
            label = label,
            useWhileDead = false,
            canCancel = true,
            controlDisables = {disableMovement = false, disableCarMovement = true, disableMouse = false, disableCombat = true},
            animation = {animDict = 'amb@world_human_gardener_plant@male@idle_a', anim = 'idle_a', flags = 49},
        }, function(canceled)
            DebugLog('Progress finish via qb-progressbar label=%s canceled=%s', tostring(label), tostring(canceled))
            ForceCancelProgressUI(canceled and 'cancel_callback_qbprogress' or 'success_callback_qbprogress')
            if canceled then
                if onCancel then onCancel() end
            elseif onSuccess then
                onSuccess()
            end
        end)
    end

    if not usedProgress then
        DebugLog('Progress fallback path (no progressbar resource) label=%s duration=%d', tostring(label), tonumber(time) or 0)
        Wait(time)
        DebugLog('Progress fallback complete label=%s', tostring(label))
        activeProgressName = nil
        SetInventoryBypass(false)
        if onSuccess then onSuccess() end
    end
end

local function IsTimedStationAction(kind)
    local k = tostring(kind or '')
    return k == 'process' or k == 'wrap' or k == 'grade'
end

local function GetStationPointForKind(kind)
    local k = tostring(kind or '')
    if k == 'process' then
        return Config.Points.Processor
    elseif k == 'wrap' then
        return Config.Points.Wrapper
    elseif k == 'grade' then
        return Config.Points.Grader
    end
    return nil
end

local function TriggerCartelProtectedServerAction(action, choice)
    if type(action) ~= 'table' then
        return
    end

    local kind = tostring(action.kind or '')
    if kind == 'process' then
        TriggerServerEvent('hd_drug:sv_process', choice)
    elseif kind == 'wrap' then
        TriggerServerEvent('hd_drug:sv_wrap', choice)
    elseif kind == 'grade' then
        TriggerServerEvent('hd_drug:sv_grade', choice)
    elseif kind == 'bag' then
        TriggerServerEvent('hd_drug:sv_bagdrug', action.drug, choice)
    elseif kind == 'lace' then
        TriggerServerEvent('hd_drug:sv_lace', action.drug, tonumber(action.count or 1) or 1, choice)
    elseif kind == 'lace_joint' then
        TriggerServerEvent('hd_drug:sv_lace_joint', action.drug, tonumber(action.count or 1) or 1, choice)
    end
end

local function BeginCartelProtectedAction(action, choice)
    if type(action) ~= 'table' then
        return
    end

    local finalChoice = tostring(choice or 'none')
    local finalLabel = tostring(action.label or 'Processing...')
    local finalTime = tonumber(action.time or 5000) or 5000
    DebugLog('BeginCartelProtectedAction kind=%s choice=%s label=%s time=%d', tostring(action.kind), finalChoice, finalLabel, finalTime)

    if IsTimedStationAction(action.kind) then
        QBCore.Functions.TriggerCallback('hh_drug_lacing:server:beginTimedAction', function(response)
            if type(response) ~= 'table' or response.ok ~= true or tostring(response.actionId or '') == '' then
                local msg = tostring(type(response) == 'table' and response.message or 'Action could not start.')
                DebugLog('Timed begin failed kind=%s msg=%s', tostring(action.kind), msg)
                QBCore.Functions.Notify(msg, 'error')
                return
            end

            local actionId = tostring(response.actionId)
            DebugLog('Timed begin success kind=%s id=%s', tostring(action.kind), actionId)
            local stationPoint = GetStationPointForKind(action.kind)
            local timedState = {
                id = actionId,
                kind = tostring(action.kind),
                canceled = false
            }
            activeTimedAction = timedState

            if stationPoint then
                local origin = AsVec3(stationPoint)
                CreateThread(function()
                    while activeTimedAction == timedState and timedState.canceled == false do
                        local dist = #(GetEntityCoords(PlayerPedId()) - origin)
                        if dist > ACTION_CANCEL_DISTANCE then
                            timedState.canceled = true
                            activeTimedAction = nil
                            ForceCancelProgressUI('distance_limit')
                            SetInventoryBypass(false)
                            DebugLog('Timed action auto-cancel distance kind=%s id=%s dist=%.2f limit=%.2f', tostring(action.kind), actionId, dist, ACTION_CANCEL_DISTANCE)
                            QBCore.Functions.Notify('You moved too far from the station. Inputs were returned.', 'error')
                            TriggerServerEvent('hh_drug_lacing:server:cancelTimedAction', actionId, 'distance_limit')
                            break
                        end
                        Wait(250)
                    end
                end)
            end

            DoSimpleProgress(finalLabel, finalTime, function()
                if timedState.canceled then
                    DebugLog('Timed action success callback ignored; already canceled kind=%s id=%s', tostring(action.kind), actionId)
                    return
                end
                activeTimedAction = nil
                DebugLog('Timed action complete send kind=%s id=%s', tostring(action.kind), actionId)
                TriggerServerEvent('hh_drug_lacing:server:completeTimedAction', actionId)
            end, function()
                if timedState.canceled then
                    DebugLog('Timed action cancel callback ignored; already canceled kind=%s id=%s', tostring(action.kind), actionId)
                    return
                end
                timedState.canceled = true
                activeTimedAction = nil
                DebugLog('Timed action canceled send kind=%s id=%s', tostring(action.kind), actionId)
                TriggerServerEvent('hh_drug_lacing:server:cancelTimedAction', actionId, 'manual_cancel')
            end)
        end, {
            kind = tostring(action.kind or ''),
            choice = finalChoice
        })
        return
    end

    DoSimpleProgress(finalLabel, finalTime, function()
        DebugLog('BeginCartelProtectedAction completed, triggering server kind=%s choice=%s', tostring(action.kind), finalChoice)
        TriggerCartelProtectedServerAction(action, tostring(choice or 'none'))
    end)
end

local function OpenCartelActionMenu(action, context)
    if GetResourceState('qb-menu') ~= 'started' then
        QBCore.Functions.Notify('Cartel fee menu unavailable, continuing with default option.', 'primary')
        return false
    end

    local ownerName = tostring((type(context) == 'table' and context.ownerName) or 'Unknown Gang')
    local bankFee = math.max(0, math.floor(tonumber(type(context) == 'table' and context.baseBankFee or 0) or 0))
    local taxPercent = math.max(0, math.floor((tonumber(type(context) == 'table' and context.productTaxPercent or 0) or 0) * 100 + 0.5))

    exports['qb-menu']:openMenu({
        {
            header = ('%s controls this territory'):format(ownerName),
            txt = ('Starting this action still needs $%d in your bank. Paying fees takes %d%% from the product, not your cash.'):format(bankFee, taxPercent),
            isMenuHeader = true
        },
        {
            header = 'Pay Fees',
            txt = ('Start and give %d%% of the finished product to %s.'):format(taxPercent, ownerName),
            params = {
                event = 'hd_drug:cl_finalizeCartelAction',
                args = { action = action, choice = 'pay' }
            }
        },
        {
            header = "Don't Pay Fees",
            txt = ('Start without paying %s. Their gang will get your live map tracker for 15 minutes.'):format(ownerName),
            params = {
                event = 'hd_drug:cl_finalizeCartelAction',
                args = { action = action, choice = 'refuse' }
            }
        },
        {
            header = 'Close',
            params = { event = 'qb-menu:closeMenu' }
        }
    })
    return true
end

local function StartCartelProtectedAction(action)
    if type(action) ~= 'table' then
        return
    end

    DebugLog('StartCartelProtectedAction requested kind=%s', tostring(action.kind))
    QBCore.Functions.TriggerCallback('hh_drug_lacing:server:getCartelActionContext', function(context)
        if type(context) ~= 'table' then
            DebugLog('Callback hh_drug_lacing:server:getCartelActionContext returned non-table')
            QBCore.Functions.Notify('Processing check failed.', 'error')
            return
        end
        DebugLog(
            'Cartel context allowed=%s promptRequired=%s defaultChoice=%s owner=%s',
            tostring(context.allowed),
            tostring(context.promptRequired),
            tostring(context.defaultChoice),
            tostring(context.ownerName)
        )

        if context.allowed == false then
            QBCore.Functions.Notify(tostring(context.message or 'You cannot process here right now.'), 'error')
            return
        end

        if context.promptRequired == true then
            local opened = OpenCartelActionMenu(action, context)
            if not opened then
                DebugLog('Cartel menu not opened, using fallback default choice=%s', tostring(context.defaultChoice))
                BeginCartelProtectedAction(action, context.defaultChoice or 'none')
            end
            return
        end

        BeginCartelProtectedAction(action, context.defaultChoice or 'none')
    end)
end

function SpawnProps()
    DeleteEntitySafe(methTable)
    DeleteEntitySafe(gradeTable)
    DeleteEntitySafe(wrapperTable)
    methTable = 0
    gradeTable = 0
    wrapperTable = 0

    -- Spawn meth processing table at processor location
    local methModel = workTableModel
    RequestModel(methModel)
    while not HasModelLoaded(methModel) do
        Wait(10)
    end

    local processorPos = Config.Points.Processor
    methTable = SpawnGroundedTable(methModel, processorPos, false)
    RemoveDuplicateTablesNear(processorPos, methTable)

    -- Spawn grading table at grader location
    local graderPos = ClonePointWithZOffset(Config.Points.Grader, Config.GraderTableZOffset)
    gradeTable = SpawnGroundedTable(methModel, graderPos, true)
    RemoveDuplicateTablesNear(graderPos, gradeTable)

    -- Spawn wrapper table at wrapper location
    local wrapperPos = Config.Points.Wrapper
    wrapperTable = SpawnGroundedTable(methModel, wrapperPos, false)
    RemoveDuplicateTablesNear(wrapperPos, wrapperTable)
end

local function EnsureWorkTablesNearby(playerPos)
    if #(playerPos - AsVec3(Config.Points.Processor)) < 120.0 and (not DoesEntityExist(methTable) or methTable == 0) then
        DebugLog('Respawning missing processor table')
        methTable = SpawnGroundedTable(workTableModel, Config.Points.Processor, false)
        RemoveDuplicateTablesNear(Config.Points.Processor, methTable)
    end
    if #(playerPos - AsVec3(Config.Points.Grader)) < 120.0 and (not DoesEntityExist(gradeTable) or gradeTable == 0) then
        DebugLog('Respawning missing grader table')
        local graderPos = ClonePointWithZOffset(Config.Points.Grader, Config.GraderTableZOffset)
        gradeTable = SpawnGroundedTable(workTableModel, graderPos, true)
        RemoveDuplicateTablesNear(graderPos, gradeTable)
    end
    if #(playerPos - AsVec3(Config.Points.Wrapper)) < 120.0 and (not DoesEntityExist(wrapperTable) or wrapperTable == 0) then
        DebugLog('Respawning missing wrapper table')
        wrapperTable = SpawnGroundedTable(workTableModel, Config.Points.Wrapper, false)
        RemoveDuplicateTablesNear(Config.Points.Wrapper, wrapperTable)
    end
end

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end
    ForceCancelProgressUI('resource_stop')
    activeTimedAction = nil
    DeleteEntitySafe(methTable)
    DeleteEntitySafe(gradeTable)
    DeleteEntitySafe(wrapperTable)
    methTable = 0
    gradeTable = 0
    wrapperTable = 0
end)

function SpawnDealerPed()
    local model = Config.DealerPedModel or `cs_miguelmadrazo`
    RequestModel(model); while not HasModelLoaded(model) do Wait(10) end
    local p = Config.Points.Dealer
    dealerPed = CreatePed(0, model, p.x, p.y, p.z-1.0, 180.0, false, true)
    SetEntityAsMissionEntity(dealerPed, true, true)
    FreezeEntityPosition(dealerPed, true)
    SetEntityInvincible(dealerPed, true)
    SetBlockingOfNonTemporaryEvents(dealerPed, true)
end

function OpenMainMenu()
    if hasMenu then
        local function GetItemImageUrl(itemName)
            local key = tostring(itemName or "")
            if key == "" then return nil end
            local item = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[key]
            if not item or not item.image then return nil end
            local image = tostring(item.image)
            if image:find("//") then
                return image
            end
            return ("nui://qb-inventory/html/images/%s"):format(image)
        end

        local function MakeEntry(header, eventName, eventArgs, iconItem)
            return {
                header = header,
                icon = iconItem,
                image = GetItemImageUrl(iconItem),
                params = { event = eventName, args = eventArgs }
            }
        end

        local menu = {
            { header = 'Drug Manufacturing', isMenuHeader = true },
            MakeEntry('Bag Meth (from brick)', 'hd_drug:cl_bag', 'meth', Config.Items.MethBag),
            MakeEntry('Bag Coke (from brick)', 'hd_drug:cl_bag', 'coke', Config.Items.CokeBag),
            MakeEntry('Bag Crack (from brick)', 'hd_drug:cl_bag', 'crack', Config.Items.CrackBag),
            MakeEntry('Bag XTC (from brick)', 'hd_drug:cl_bag', 'xtc', Config.Items.XTCBag),
            MakeEntry('Bag Heroine (from brick)', 'hd_drug:cl_bag', 'heroine', Config.Items.HeroineBaggy),
            MakeEntry('Bag Fentanyl (from brick)', 'hd_drug:cl_bag', 'fentanyl', Config.Items.FentanylDose),
            MakeEntry('Lace Meth Cigar (x1)', 'hd_drug:cl_lace', { drug = 'meth', count = 1 }, Config.Items.LacedMethCig),
            MakeEntry('Lace Coke Cigar (x1)', 'hd_drug:cl_lace', { drug = 'coke', count = 1 }, Config.Items.LacedCokeCig),
            MakeEntry('Lace Crack Cigar (x1)', 'hd_drug:cl_lace', { drug = 'crack', count = 1 }, Config.Items.CrackBag),
            MakeEntry('Lace XTC Cigar (x1)', 'hd_drug:cl_lace', { drug = 'xtc', count = 1 }, Config.Items.XTCBag),
            MakeEntry('Lace Heroine Cigar (x1)', 'hd_drug:cl_lace', { drug = 'heroine', count = 1 }, Config.Items.HeroineBaggy),
            MakeEntry('Lace Fentanyl Cigar (x1)', 'hd_drug:cl_lace', { drug = 'fentanyl', count = 1 }, Config.Items.LacedFentCig),
            MakeEntry('Lace Meth Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'meth', count = 1 }, Config.Items.LacedMethJoint),
            MakeEntry('Lace Coke Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'coke', count = 1 }, Config.Items.LacedCokeJoint),
            MakeEntry('Lace Crack Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'crack', count = 1 }, Config.Items.LacedCrackJoint),
            MakeEntry('Lace XTC Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'xtc', count = 1 }, Config.Items.LacedXTCJoint),
            MakeEntry('Lace Heroine Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'heroine', count = 1 }, Config.Items.LacedHeroineJoint),
            MakeEntry('Lace Fentanyl Joint (x1)', 'hd_drug:cl_lace_joint', { drug = 'fentanyl', count = 1 }, Config.Items.LacedFentJoint),

            { header = 'Close', params = { event = 'qb-menu:client:closeMenu' } }
        }
        exports['qb-menu']:openMenu(menu)
    else
        TriggerEvent('chat:addMessage', { args = { '^2Drug Menu:^7 Use /lacemeth [n], /lacecoke [n], /laceheroine [n], /lacefentanyl [n], /lacefentjoint [n]' } })
    end
end

CreateThread(function()
    while true do
        Wait(0)
        local p = GetEntityCoords(PlayerPedId())
        EnsureWorkTablesNearby(p)
        local showDist = tonumber(Config.Show3DTextDist) or 2.0
        local markerDist = math.max(showDist + 4.0, 8.0)
        local function near(pt, dist) return #(p - AsVec3(pt)) < dist end

        if near(Config.Points.TobaccoField, markerDist) then
            DrawInteractionMarker(Config.Points.TobaccoField)
            if near(Config.Points.TobaccoField, showDist) then
                Draw3DText(Config.Points.TobaccoField.x, Config.Points.TobaccoField.y, Config.Points.TobaccoField.z+0.9, "~g~[E]~s~ Harvest Tobacco")
                if IsControlJustReleased(0, 38) then
                    DebugLog('Pressed E at TobaccoField')
                    TriggerEvent('hd_drug:cl_harvest')
                end
            end
        end

        if near(Config.Points.Processor, markerDist) then
            DrawInteractionMarker(Config.Points.Processor)
            if near(Config.Points.Processor, showDist) then
                Draw3DText(Config.Points.Processor.x, Config.Points.Processor.y, Config.Points.Processor.z+0.9, "~g~[E]~s~ Process Tobacco")
                if IsControlJustReleased(0, 38) then
                    DebugLog('Pressed E at Processor')
                    TriggerEvent('hd_drug:cl_process')
                end
            end
        end

        if near(Config.Points.Wrapper, markerDist) then
            DrawInteractionMarker(Config.Points.Wrapper)
            if near(Config.Points.Wrapper, showDist) then
                Draw3DText(Config.Points.Wrapper.x, Config.Points.Wrapper.y, Config.Points.Wrapper.z+0.9, "~g~[E]~s~ Wrap Cigars")
                if IsControlJustReleased(0, 38) then
                    DebugLog('Pressed E at Wrapper')
                    TriggerEvent('hd_drug:cl_wrap')
                end
            end
        end

        if near(Config.Points.Grader, markerDist) then
            DrawInteractionMarker(Config.Points.Grader)
            if near(Config.Points.Grader, showDist) then
                Draw3DText(Config.Points.Grader.x, Config.Points.Grader.y, Config.Points.Grader.z+0.9, "~g~[E]~s~ Grade Cigars")
                if IsControlJustReleased(0, 38) then
                    DebugLog('Pressed E at Grader')
                    TriggerEvent('hd_drug:cl_grade')
                end
            end
        end

        if near(Config.Points.BaggerBench, markerDist) then
            DrawInteractionMarker(Config.Points.BaggerBench)
            if near(Config.Points.BaggerBench, showDist) then
                Draw3DText(Config.Points.BaggerBench.x, Config.Points.BaggerBench.y, Config.Points.BaggerBench.z+0.9, "~g~[E]~s~ Open Drug Menu")
                if IsControlJustReleased(0, 38) then
                    DebugLog('Pressed E at BaggerBench')
                    TriggerEvent('hd_drug:cl_openmenu')
                end
            end
        end

        if near(Config.Points.Dealer, showDist) then
            Draw3DText(Config.Points.Dealer.x, Config.Points.Dealer.y, Config.Points.Dealer.z+1.0, "~g~[/drugmenu]~s~ Open Drug Menu")
        end
    end
end)

RegisterNetEvent('hd_drug:cl_harvest', function()
    DoSimpleProgress('Harvesting tobacco...', Config.Timers.Harvest, function()
        TriggerServerEvent('hd_drug:sv_harvest')
    end)
end)

RegisterNetEvent('hd_drug:cl_process', function()
    DebugLog('Event hd_drug:cl_process triggered')
    StartCartelProtectedAction({
        kind = 'process',
        label = 'Processing tobacco...',
        time = Config.Timers.Process
    })
end)

RegisterNetEvent('hd_drug:cl_wrap', function()
    DebugLog('Event hd_drug:cl_wrap triggered')
    StartCartelProtectedAction({
        kind = 'wrap',
        label = 'Wrapping cigars...',
        time = Config.Timers.Wrap
    })
end)

RegisterNetEvent('hd_drug:cl_grade', function()
    DebugLog('Event hd_drug:cl_grade triggered')
    StartCartelProtectedAction({
        kind = 'grade',
        label = 'Grading cigars...',
        time = Config.Timers.Grade
    })
end)

RegisterNetEvent('hd_drug:cl_openmenu', function() OpenMainMenu() end)

RegisterNetEvent('hd_drug:cl_bag', function(drug)
    if drug ~= 'meth' and drug ~= 'coke' and drug ~= 'crack' and drug ~= 'heroine' and drug ~= 'fentanyl' then
        Utils.Notify(-1, 'Unknown drug type.', 'error')
        return
    end
    StartCartelProtectedAction({
        kind = 'bag',
        drug = drug,
        label = 'Bagging '..drug..'...',
        time = Config.Timers.Bagging
    })
end)

RegisterNetEvent('hd_drug:cl_lace', function(data)
    local drug = data.drug or 'meth'
    local count = tonumber(data.count or 1) or 1
    StartCartelProtectedAction({
        kind = 'lace',
        drug = drug,
        count = count,
        label = 'Lacing cigars with '..drug..'...',
        time = Config.Timers.Lacing
    })
end)

RegisterNetEvent('hd_drug:cl_lace_joint', function(data)
    local drug = data.drug or 'fentanyl'
    local count = tonumber(data.count or 1) or 1
    StartCartelProtectedAction({
        kind = 'lace_joint',
        drug = drug,
        count = count,
        label = 'Lacing joint with '..drug..'...',
        time = Config.Timers.Lacing
    })
end)

RegisterNetEvent('hd_drug:cl_finalizeCartelAction', function(data)
    if type(data) ~= 'table' or type(data.action) ~= 'table' then
        QBCore.Functions.Notify('That action is no longer available.', 'error')
        return
    end

    BeginCartelProtectedAction(data.action, data.choice or 'none')
end)



-- Bagging commands removed to enforce location-based interaction
-- RegisterCommand('bagmeth', function() TriggerEvent('hd_drug:cl_bag', 'meth') end)
-- RegisterCommand('bagcoke', function() TriggerEvent('hd_drug:cl_bag', 'coke') end)
-- RegisterCommand('bagheroine', function() TriggerEvent('hd_drug:cl_bag', 'heroine') end)
-- RegisterCommand('bagfentanyl', function() TriggerEvent('hd_drug:cl_bag', 'fentanyl') end)

RegisterCommand('wrap', function()
    TriggerEvent('hd_drug:cl_wrap')
end, false)

RegisterCommand('grade', function()
    TriggerEvent('hd_drug:cl_grade')
end, false)

RegisterCommand('gather', function()
    TriggerEvent('hd_drug:cl_harvest')
end, false)

RegisterCommand('harvest', function()
    TriggerEvent('hd_drug:cl_harvest')
end, false)
