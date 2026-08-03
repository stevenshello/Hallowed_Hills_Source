local QBCore = HHHunting and HHHunting.QBCore or exports['qb-core']:GetCoreObject()

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    RequestModel(hash)
    local timeout = GetGameTimer() + 6000
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() > timeout then return nil end
    end
    return hash
end

local function drawText3D(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    SetTextScale(0.32, 0.32)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(230, 220, 255, 230)
    SetTextEntry('STRING')
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(0.0, 0.0)
    local factor = string.len(text) / 370
    DrawRect(0.0, 0.013, 0.018 + factor, 0.032, 7, 7, 16, 160)
    ClearDrawOrigin()
end

local function openCampfireMenu(campfireId)
    local rows = {
        { header = '💜 HH Campfire', txt = 'Cook meat or pack up your campfire.', isMenuHeader = true, icon = 'fas fa-fire' }
    }

    for id, recipe in pairs(Config.Campfire.Recipes) do
        local reqs = {}
        for _, req in ipairs(recipe.require or {}) do
            reqs[#reqs + 1] = ('%sx %s'):format(req.amount, req.label or req.item)
        end

        rows[#rows + 1] = {
            header = recipe.label,
            txt = 'Requires: ' .. table.concat(reqs, ', ') .. (' • +%s XP'):format(recipe.xp or 0),
            icon = 'fas fa-drumstick-bite',
            params = { event = 'HH_hunting:client:CookRecipe', args = { campfireId = campfireId, recipeId = id, duration = recipe.duration or 7000, label = recipe.label } }
        }
    end

    rows[#rows + 1] = {
        header = 'Pack Up Campfire',
        txt = 'Pick the kit back up.',
        icon = 'fas fa-box-open',
        params = { event = 'HH_hunting:client:PickupCampfire', args = campfireId }
    }
    rows[#rows + 1] = { header = 'Close', icon = 'fas fa-xmark', params = { event = '' } }

    if GetResourceState(Config.Menu) == 'started' then
        exports[Config.Menu]:openMenu(rows)
    else
        HHHunting.Notify('qb-menu is not started.', 'error')
    end
end

RegisterNetEvent('HH_hunting:client:PlaceCampfire', function(campfireId)
    if not Config.Campfire.Enabled then return end

    local hash = loadModel(Config.Campfire.Prop)
    if not hash then
        HHHunting.Notify('Could not load campfire prop.', 'error')
        return
    end

    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(ped, 0.0, 1.35, -0.9)
    local heading = GetEntityHeading(ped)
    local obj = CreateObject(hash, coords.x, coords.y, coords.z, true, true, false)
    SetEntityHeading(obj, heading)
    PlaceObjectOnGroundProperly(obj)
    FreezeEntityPosition(obj, true)
    SetEntityAsMissionEntity(obj, true, true)
    SetModelAsNoLongerNeeded(hash)

    HHHunting.Campfires[campfireId] = obj

    if Config.Target == 'qb-target' and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddTargetEntity(obj, {
            options = {
                {
                    icon = 'fas fa-fire',
                    label = 'Use Campfire',
                    action = function()
                        openCampfireMenu(campfireId)
                    end,
                },
                {
                    icon = 'fas fa-box-open',
                    label = 'Pack Up Campfire',
                    action = function()
                        TriggerServerEvent('HH_hunting:server:PickupCampfire', campfireId)
                    end,
                },
            },
            distance = Config.Campfire.CookDistance
        })
    end

    HHHunting.Notify('Campfire placed.', 'success')
end)

RegisterNetEvent('HH_hunting:client:DeleteCampfire', function(campfireId)
    local obj = HHHunting.Campfires[campfireId]
    if obj and DoesEntityExist(obj) then
        if Config.Target == 'qb-target' and GetResourceState('qb-target') == 'started' then
            exports['qb-target']:RemoveTargetEntity(obj)
        end
        DeleteEntity(obj)
    end
    HHHunting.Campfires[campfireId] = nil
end)

RegisterNetEvent('HH_hunting:client:CookRecipe', function(data)
    if type(data) ~= 'table' then return end

    QBCore.Functions.Progressbar('hh_hunting_cook', 'Cooking ' .. (data.label or 'meat') .. '...', data.duration or 7000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'amb@prop_human_bbq@male@base',
        anim = 'base',
        flags = 1,
    }, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_hunting:server:CookRecipe', data.campfireId, data.recipeId)
    end, function()
        ClearPedTasks(PlayerPedId())
        HHHunting.Notify('Cooking cancelled.', 'error')
    end)
end)

RegisterNetEvent('HH_hunting:client:PickupCampfire', function(campfireId)
    TriggerServerEvent('HH_hunting:server:PickupCampfire', campfireId)
end)

CreateThread(function()
    while true do
        local sleep = 1000
        if Config.Target ~= 'qb-target' or GetResourceState('qb-target') ~= 'started' then
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            for id, obj in pairs(HHHunting.Campfires) do
                if DoesEntityExist(obj) then
                    local objCoords = GetEntityCoords(obj)
                    if #(coords - objCoords) <= Config.Campfire.CookDistance then
                        sleep = 0
                        drawText3D(objCoords + vector3(0.0, 0.0, 0.75), '[E] Use Campfire  |  [G] Pack Up')
                        if IsControlJustPressed(0, 38) then
                            openCampfireMenu(id)
                        elseif IsControlJustPressed(0, 47) then
                            TriggerServerEvent('HH_hunting:server:PickupCampfire', id)
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    for id, obj in pairs(HHHunting.Campfires) do
        if obj and DoesEntityExist(obj) then
            DeleteEntity(obj)
        end
        HHHunting.Campfires[id] = nil
    end
end)
