local QBCore = nil
local isInitialized = false

-- Initialize QBCore
CreateThread(function()
    while not QBCore do
        QBCore = exports['qb-core']:GetCoreObject()
        if not QBCore then
            print('^1[Gangs] ^7Waiting for QBCore to be ready...')
            Wait(1000)
        end
    end
    isInitialized = true
    print('^2[Gangs] ^7Command script initialized with QBCore')
end)

-- Debug print function
local function debugPrint(...)
    local args = {...}
    local str = '^3[Gangs Debug]^7 '
    for i = 1, #args do
        local arg = args[i]
        if type(arg) == 'table' then
            str = str .. json.encode(arg) .. ' '
        else
            str = str .. tostring(arg) .. ' '
        end
    end
    print(str)
end

-- Commands removed to avoid conflicts with client/main.lua
-- Using client/main.lua for /gang and /gangui commands instead

-- Export for qb-phone to use
function OpenGangApp()
    print('^3[Gangs Debug]^7 OpenGangApp export called (likely from qb-phone)')
    QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
        print('^3[Gangs Debug]^7 OpenGangApp callback received. hasGang=' .. tostring(gangData ~= nil))
        if gangData then
            TriggerEvent('gc:openApp', gangData)
        else
            SendNUIMessage({
                type = 'open',
                gang = nil,
                invites = {}
            })
            SetNuiFocus(true, true)
        end
    end)
end

-- Export the function for qb-phone to use
exports('OpenGangApp', OpenGangApp)
