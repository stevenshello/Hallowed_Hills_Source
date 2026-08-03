-- client/items.lua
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
end)

-- Useable items registration (client listens and triggers server events)
RegisterNetEvent('qb-ems:client:UseSutureKit', function()
    -- local animation or progress
    QBCore.Functions.Progressbar("suture_use", "Using suture kit...", 5000, false, true, {}, {}, {}, {}, function()
        TriggerServerEvent('qb-ems:server:Treated', 'melee')
        QBCore.Functions.Notify("You treated melee/stab wounds.", "success")
    end, function() QBCore.Functions.Notify("Cancelled", "error") end)
end)

RegisterNetEvent('qb-ems:client:UseTweezers', function()
    QBCore.Functions.Progressbar("tweezers_use", "Extracting bullet...", 4000, false, true, {}, {}, {}, {}, function()
        TriggerServerEvent('qb-ems:server:Treated', 'gunshot')
        QBCore.Functions.Notify("Bullet extracted.", "success")
    end, function() QBCore.Functions.Notify("Cancelled", "error") end)
end)

RegisterNetEvent('qb-ems:client:UseBurnCream', function()
    QBCore.Functions.Progressbar("burn_use", "Applying burn cream...", 3000, false, true, {}, {}, {}, {}, function()
        TriggerServerEvent('qb-ems:server:Treated', 'burn')
        QBCore.Functions.Notify("Burns treated.", "success")
    end, function() QBCore.Functions.Notify("Cancelled", "error") end)
end)

RegisterNetEvent('qb-ems:client:UseSedative', function()
    QBCore.Functions.Progressbar("sedative_use", "Administering sedative...", 2000, false, true, {}, {}, {}, {}, function()
        -- sedate local target (simple)
        QBCore.Functions.Notify("Sedative administered.", "success")
    end, function() QBCore.Functions.Notify("Cancelled", "error") end)
end)

RegisterNetEvent('qb-ems:client:UseMedbag', function()
    -- Deploy medbag (open menu or dummy)
    QBCore.Functions.Notify("Medical bag deployed.", "success")
end)

RegisterNetEvent('qb-ems:client:UseStretcher', function()
    -- Spawn stretcher
    QBCore.Functions.Notify("Stretcher deployed.", "success")
    -- Trigger client/stretcher.lua command
    ExecuteCommand("spawnstretcher")
end)

RegisterNetEvent('qb-ems:client:UseWheelchair', function()
    -- Equip wheelchair or spawn vehicle
    QBCore.Functions.Notify("Wheelchair equipped.", "success")
end)

RegisterNetEvent('qb-ems:client:UseBodybag', function()
    -- Use bodybag on dead player nearby
    QBCore.Functions.Notify("Bodybag used.", "success")
end)
