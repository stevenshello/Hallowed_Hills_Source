-- client/stretcher.lua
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
local stretcherObjects = {}

-- Spawn a simple stretcher prop (placeholder behavior)
RegisterCommand('spawnstretcher', function()
    local model = Config.StretcherModel
    RequestModel(GetHashKey(model))
    local ticks = 0
    while not HasModelLoaded(GetHashKey(model)) and ticks < 100 do
        Wait(50); ticks = ticks + 1
    end
    local ped = PlayerPedId()
    local x,y,z = table.unpack(GetEntityCoords(ped))
    local obj = CreateObject(GetHashKey(model), x + 1.0, y, z, true, true, true)
    SetEntityAsMissionEntity(obj, true, true)
    table.insert(stretcherObjects, obj)
    QBCore.Functions.Notify("Stretcher spawned.")
end)

RegisterCommand('delstretcher', function()
    if #stretcherObjects > 0 then
        local obj = table.remove(stretcherObjects)
        DeleteEntity(obj)
        QBCore.Functions.Notify("Removed closest stretcher.")
    else
        QBCore.Functions.Notify("No stretcher found.", "error")
    end
end)

-- note: for real stretcher sync you need server networked objects and attach logic
