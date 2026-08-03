local QBCore = exports['qb-core']:GetCoreObject()

local function canSearchTrash(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return false
    end

    local ped = PlayerPedId()
    if IsPedInAnyVehicle(ped, false) then
        return false
    end

    local distance = #(GetEntityCoords(ped) - GetEntityCoords(entity))
    return distance <= (tonumber(Config.General.SearchDistance) or 1.5)
end

CreateThread(function()
    exports['qb-target']:AddTargetModel(Config.General.TrashBinModels, {
        options = {
            {
                event = 'qb-trashsearch:server:searchTrash',
                type = 'server',
                icon = "fa-solid fa-trash-can",
                label = Lang:t('info.search'),
                canInteract = function(entity)
                    return canSearchTrash(entity)
                end,
            },
        },
        distance = Config.General.SearchDistance,
    })
end)

RegisterNetEvent('qb-trashsearch:client:searchTrash', function(binId, durationOverride)
    local searchDuration = tonumber(durationOverride) or tonumber(Config.General.DurationOfSearch) or 10000
    if searchDuration < 1000 then
        searchDuration = 1000
    end

    QBCore.Functions.Progressbar('qb-trashsearch:searchingTrash', Lang:t("progressbar.searching"), searchDuration, false, true, { -- Name | Label | Time | useWhileDead | canCancel
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = Config.Animations.AnimationDictionary,
        anim = Config.Animations.Animation,
        flags = 16,
    }, {}, {}, function() -- Play When Done
        -- Clear ped task
        ClearPedTasks(PlayerPedId())

        TriggerServerEvent('qb-trashsearch:server:searchedTrash', binId)

        -- Add stress
        if Config.Stress.AddStress then
            TriggerServerEvent('hud:server:GainStress', math.random(Config.Stress.MinStress, Config.Stress.MaxStress))
        end
    end, function() -- Play When Cancel
        -- Clear ped task
        ClearPedTasks(PlayerPedId())
    end)
end)
