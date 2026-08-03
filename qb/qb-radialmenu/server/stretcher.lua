RegisterNetEvent('qb-radialmenu:server:RemoveStretcher', function(pos, stretcherNetId)
    if type(stretcherNetId) ~= 'number' then return end
    TriggerClientEvent('qb-radialmenu:client:RemoveStretcherFromArea', -1, pos, stretcherNetId)
end)

RegisterNetEvent('qb-radialmenu:Stretcher:BusyCheck', function(target, type)
    local src = source
    if not IsCloseToTarget(src, target) then return end
    TriggerClientEvent('qb-radialmenu:Stretcher:client:BusyCheck', target, source, type)
end)

RegisterNetEvent('qb-radialmenu:server:BusyResult', function(isBusy, target, type)
    local src = source
    if not IsCloseToTarget(src, target) then return end
    TriggerClientEvent('qb-radialmenu:client:Result', target, isBusy, type)
end)
