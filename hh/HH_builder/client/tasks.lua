local QBCore = exports['qb-core']:GetCoreObject()

-- Additional tasks or helper functions

-- Add uniform or clothes
function GiveBuilderUniform()
    if QBCore.Functions.GetPlayerData().job.name == Config.JobName then
        -- Set outfit using qb-clothing
        TriggerEvent('qb-clothing:client:loadOutfit', {
            outfitData = {
                ["shirt"] = {item = 15, texture = 0},
                ["pants"] = {item = 9, texture = 0},
                ["shoes"] = {item = 1, texture = 0},
                ["bag"] = {item = 0, texture = 0}
            }
        })
    end
end

-- Tutorials on first use
local tutorialsShown = false
Citizen.CreateThread(function()
    if not tutorialsShown then
        QBCore.Functions.Notify('Welcome to Builder Job. Check Config.Tutorials for tips!', 'info', 10000)
        tutorialsShown = true
    end
end)
