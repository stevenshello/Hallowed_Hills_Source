-- HH_harness qb-smallresources seatbelt bridge snippets
-- Paste/merge these into qb-smallresources/client/seatbelt.lua.
-- This resource intentionally does not register a new keybind, so it will not fight your current seatbelt key.

-- Replace your seatbelt:client:UseHarness event with this:
RegisterNetEvent('seatbelt:client:UseHarness', function(ItemData, updateInfo)
    local ped = PlayerPedId()
    local inveh = IsPedInAnyVehicle(ped, false)
    local class = GetVehicleClass(GetVehiclePedIsUsing(ped))
    if inveh and class ~= 8 and class ~= 13 and class ~= 14 then
        if not harnessOn then
            LocalPlayer.state:set('inv_busy', true, true)
            QBCore.Functions.Progressbar('harness_equip', 'Attaching Race Harness', 5000, false, true, {
                disableMovement = false,
                disableCarMovement = false,
                disableMouse = false,
                disableCombat = true,
            }, {}, {}, {}, function()
                LocalPlayer.state:set('inv_busy', false, true)
                ToggleHarness()
                if updateInfo then TriggerServerEvent('equip:harness', ItemData) end
            end, function()
                LocalPlayer.state:set('inv_busy', false, true)
            end)
            if updateInfo and ItemData then
                local info = ItemData.info or ItemData.metadata or {}
                harnessHp = tonumber(info.uses or info.durability or harnessHp) or harnessHp
                harnessData = ItemData
                TriggerEvent('hud:client:UpdateHarness', harnessHp)
            end
        else
            harnessOn = false
            ToggleSeatbelt()
        end
    else
        QBCore.Functions.Notify('You are not in a car.', 'error')
    end
end)

-- Replace your toggleseatbelt command with this.
-- Keep your existing RegisterKeyMapping line unchanged if you want the same key.
RegisterCommand('toggleseatbelt', function()
    if not IsPedInAnyVehicle(PlayerPedId(), false) or IsPauseMenuActive() then return end
    local class = GetVehicleClass(GetVehiclePedIsUsing(PlayerPedId()))
    if class == 8 or class == 13 or class == 14 then return end
    local vehicle = GetVehiclePedIsIn(PlayerPedId(), false)
    local plate = QBCore.Functions.GetPlate(vehicle)

    TriggerServerEvent('hh_harness:server:toggleBelt', plate)
end, false)

-- Replace your harness usable item registration in qb-smallresources/server/main.lua with this
-- only if you are NOT using the item registration inside HH_harness.
-- HH_harness already registers the QBCore usable item by default.
-- QBCore.Functions.CreateUseableItem('harness', function(source, item)
--     TriggerClientEvent('hh_harness:client:attachHarness', source, item)
-- end)
