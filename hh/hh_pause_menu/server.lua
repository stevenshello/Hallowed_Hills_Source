local function getOnlineCount()
    return #GetPlayers()
end

local function sendPlayerCount(target)
    TriggerClientEvent('hh_pause_menu:updatePlayerCount', target, getOnlineCount())
end

RegisterNetEvent('hh_pause_menu:requestPlayerCount', function()
    sendPlayerCount(source)
end)

AddEventHandler('playerJoining', function()
    Wait(1000)
    TriggerClientEvent('hh_pause_menu:updatePlayerCount', -1, getOnlineCount())
end)

AddEventHandler('playerDropped', function()
    Wait(1000)
    TriggerClientEvent('hh_pause_menu:updatePlayerCount', -1, getOnlineCount())
end)

RegisterNetEvent('hh_pause_menu:disconnectMe', function()
    local src = source
    DropPlayer(src, 'Disconnected from Hallowed Hills.')
end)
