local QBCore = exports['qb-core']:GetCoreObject()

RegisterCommand('spawncar', function(source, args)
    if #args < 1 then
        QBCore.Functions.Notify('Usage: /spawncar <vehicle_model>', 'error', 5000)
        return
    end

    local vehName = args[1]
    local ped = PlayerPedId()
    local coords = GetEntityCoords(ped)
    local areaClear = true
    for _, veh in ipairs(GetAllVehicles()) do
        if #(coords - GetEntityCoords(veh)) < 3.0 then
            areaClear = false
            break
        end
    end
    if not areaClear then
        QBCore.Functions.Notify('Spawn area blocked', 'error', 5000)
        return
    end

    TriggerServerEvent('QBCore:Command:SpawnVehicle', vehName)
end, false)

TriggerEvent('chat:addSuggestion', '/spawncar', 'Spawn a vehicle with validation', {
    { name = 'vehicle_model', help = 'Vehicle name, e.g., adder' }
})

print('Client-side vehicle handler loaded successfully.')
