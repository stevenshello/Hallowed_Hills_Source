local function debugEnabled()
    return GetConvarInt('hh_charflow_debug', 0) == 1
end

RegisterNetEvent('hh_charflow_preview:server:debug', function(message)
    if not debugEnabled() then return end
    local src = source
    local playerName = GetPlayerName(src) or 'unknown'
    print(('[hh_charflow_preview][src:%s][%s] %s'):format(src, playerName, tostring(message)))
end)
