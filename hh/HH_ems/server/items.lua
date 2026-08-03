-- server/items.lua
local QBCore
Citizen.CreateThread(function()
    while QBCore == nil do
        QBCore = exports['qb-core']:GetCoreObject()
        if QBCore == nil then
            Citizen.Wait(100)
        else
            break
        end
    end
    -- Register usable items (these events are triggered by client when item used)
    QBCore.Functions.CreateUseableItem('suturekit', function(source, item)
        TriggerClientEvent('qb-ems:client:UseSutureKit', source)
    end)

    QBCore.Functions.CreateUseableItem('tweezers', function(source, item)
        TriggerClientEvent('qb-ems:client:UseTweezers', source)
    end)

    QBCore.Functions.CreateUseableItem('burncream', function(source, item)
        TriggerClientEvent('qb-ems:client:UseBurnCream', source)
    end)

    QBCore.Functions.CreateUseableItem('sedative', function(source, item)
        TriggerClientEvent('qb-ems:client:UseSedative', source)
    end)

    QBCore.Functions.CreateUseableItem('defib', function(source, item)
        TriggerClientEvent('qb-ems:client:UseDefib', source)
    end)

    QBCore.Functions.CreateUseableItem('medbag', function(source, item)
        TriggerClientEvent('qb-ems:client:UseMedbag', source)
    end)

    QBCore.Functions.CreateUseableItem('stretcher', function(source, item)
        TriggerClientEvent('qb-ems:client:UseStretcher', source)
    end)

    QBCore.Functions.CreateUseableItem('wheelchair', function(source, item)
        TriggerClientEvent('qb-ems:client:UseWheelchair', source)
    end)

    QBCore.Functions.CreateUseableItem('bodybag', function(source, item)
        TriggerClientEvent('qb-ems:client:UseBodybag', source)
    end)
end)
