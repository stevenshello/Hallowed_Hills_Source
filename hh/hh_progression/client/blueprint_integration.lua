-- Hallowed Hills Blueprint Integration for Pure Crafting
-- Client-only notification hooks. Craft gating is enforced server-side.

local QBCore = exports['qb-core']:GetCoreObject()

RegisterNetEvent('hallowed_hills:blueprintDenied', function(blueprintName, reason)
    QBCore.Functions.Notify(("Cannot craft %s: %s"):format(tostring(blueprintName or 'item'), tostring(reason or 'requirements not met')), 'error')
end)

RegisterNetEvent('hallowed_hills:blueprintAllowed', function(blueprintName)
    QBCore.Functions.Notify(("Blueprint %s is available"):format(tostring(blueprintName or 'item')), 'success')
end)

RegisterNetEvent('hallowed_hills:showAvailableBlueprints', function(availableBlueprints)
    availableBlueprints = availableBlueprints or {}
    QBCore.Functions.Notify(("Available Blueprints: %d"):format(#availableBlueprints), 'primary')

    print('^2[Hallowed Hills Client]^7 Available blueprints:')
    for _, blueprint in ipairs(availableBlueprints) do
        print('  - ' .. tostring(blueprint))
    end
end)

RegisterNetEvent('hallowed_hills:blueprintsFiltered', function(filteredBlueprints)
    filteredBlueprints = filteredBlueprints or {}
    print('^2[Hallowed Hills Client]^7 Received filtered blueprints: ' .. tostring(#filteredBlueprints))

    if #filteredBlueprints > 0 then
        QBCore.Functions.Notify('Blueprint filtering complete: ' .. #filteredBlueprints .. ' available', 'success')
    else
        QBCore.Functions.Notify('No blueprints available for your skill level', 'error')
    end
end)

CreateThread(function()
    Wait(3000)
    if GetResourceState('pure-crafting') == 'started' then
        print('^2[Hallowed Hills Client]^7 Pure Crafting detected. Server-side blueprint gating is active.')
    else
        print('^3[Hallowed Hills Client]^7 Pure Crafting not started yet. Blueprint notifications loaded.')
    end
end)
