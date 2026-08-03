local QBCore = exports['qb-core']:GetCoreObject()

local function HasTalent(src, fullPath, requiredLevel)
    if GetResourceState('HH_talenttree') ~= 'started' then
        return false
    end

    local ok, has = pcall(function()
        return exports['HH_talenttree']:HasTalent(src, fullPath, requiredLevel or 1)
    end)

    return ok and has == true
end

QBCore.Functions.CreateCallback('qb-spawn:server:getOwnedHouses', function(_, cb, cid)
    if cid ~= nil then
        local houses = MySQL.query.await('SELECT * FROM player_houses WHERE citizenid = ?', { cid })
        if houses[1] ~= nil then
            cb(houses)
        else
            cb({})
        end
    else
        cb({})
    end
end)

QBCore.Functions.CreateCallback('qb-spawn:server:canUseRebelSpawn', function(source, cb)
    cb(HasTalent(source, 'illegal.north', 1))
end)
