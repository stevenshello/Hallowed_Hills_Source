local QBCore = exports['qb-core']:GetCoreObject()

local radioMembers = {}
local playerRadio = {}

local function getPlayerName(player, src)
    local charinfo = player and player.PlayerData and player.PlayerData.charinfo or {}
    local firstname = tostring(charinfo.firstname or ''):gsub('^%s*(.-)%s*$', '%1')
    local lastname = tostring(charinfo.lastname or ''):gsub('^%s*(.-)%s*$', '%1')
    local fullName = (firstname .. ' ' .. lastname):gsub('^%s*(.-)%s*$', '%1')
    if fullName ~= '' then
        return fullName
    end
    return GetPlayerName(src) or ('ID ' .. tostring(src))
end

local function buildRoster(frequency)
    local channel = tostring(frequency or '')
    local roster = {}
    for memberSrc, member in pairs(radioMembers[channel] or {}) do
        roster[#roster + 1] = {
            id = tonumber(memberSrc) or memberSrc,
            name = member.name or ('ID ' .. tostring(memberSrc))
        }
    end
    table.sort(roster, function(a, b)
        return tostring(a.name):lower() < tostring(b.name):lower()
    end)
    return roster
end

local function broadcastRoster(frequency)
    local channel = tostring(frequency or '')
    local roster = buildRoster(channel)
    for memberSrc in pairs(radioMembers[channel] or {}) do
        TriggerClientEvent('qb-gangradio:client:updateRoster', tonumber(memberSrc), {
            active = true,
            channel = channel,
            members = roster
        })
    end
end

local function clearPlayerRadio(src, notifyClient)
    local oldChannel = playerRadio[src]
    if not oldChannel then
        if notifyClient then
            TriggerClientEvent('qb-gangradio:client:updateRoster', src, { active = false, channel = nil, members = {} })
        end
        return
    end

    playerRadio[src] = nil
    if radioMembers[oldChannel] then
        radioMembers[oldChannel][src] = nil
        if not next(radioMembers[oldChannel]) then
            radioMembers[oldChannel] = nil
        end
    end

    if notifyClient then
        TriggerClientEvent('qb-gangradio:client:updateRoster', src, { active = false, channel = nil, members = {} })
    end
    broadcastRoster(oldChannel)
end

local function setPlayerRadio(src, frequency)
    local channel = tostring(math.floor(tonumber(frequency) or 0))
    if channel == '0' then
        clearPlayerRadio(src, true)
        return
    end

    clearPlayerRadio(src, false)

    local player = QBCore.Functions.GetPlayer(src)
    radioMembers[channel] = radioMembers[channel] or {}
    radioMembers[channel][src] = {
        name = getPlayerName(player, src)
    }
    playerRadio[src] = channel

    broadcastRoster(channel)
end

local function notifyItemBox(src, itemName, action, amount)
    local item = QBCore.Shared.Items[itemName]
    if item then
        TriggerClientEvent('inventory:client:ItemBox', src, item, action, amount or 1)
    end
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function addItemIfMissing(player, itemName)
    if not player or not itemName or itemName == '' then
        return false
    end

    if player.Functions.GetItemByName(itemName) then
        return false
    end

    if player.Functions.AddItem(itemName, 1) then
        notifyItemBox(player.PlayerData.source, itemName, 'add', 1)
        return true
    end

    return false
end

RegisterNetEvent('qb-gangradio:consumeRadio', function()
    local src = source
    local player = getPlayer(src)
    if not player then
        return
    end

    local radioItem = Config.RadioItemName or 'gang_radio'
    if player.Functions.GetItemByName(radioItem) then
        player.Functions.RemoveItem(radioItem, 1)
        notifyItemBox(src, radioItem, 'remove', 1)
    end
end)

QBCore.Functions.CreateUseableItem(Config.RadioItemName or 'gang_radio', function(source)
    TriggerClientEvent('qb-gangradio:use', source)
end)

QBCore.Functions.CreateUseableItem((Config.PoliceRadio and Config.PoliceRadio.ItemName) or 'police_radio', function(source)
    TriggerClientEvent('qb-gangradio:usePoliceRadio', source)
end)

QBCore.Functions.CreateUseableItem((Config.PoliceRadio and Config.PoliceRadio.ScannerItemName) or 'radioscanner', function(source)
    TriggerClientEvent('qb-gangradio:useRadioScanner', source)
end)

RegisterNetEvent('gc:setFreq', function(frequency)
    TriggerClientEvent('qb-gangradio:frequencyChanged', -1, frequency, frequency)
end)

RegisterNetEvent('gc:leaveGang', function()
    TriggerClientEvent('qb-gangradio:leftGang', source)
end)

RegisterNetEvent('gc:acceptInvite', function()
    local src = source
    local player = getPlayer(src)
    if not player then
        return
    end

    SetTimeout(2000, function()
        local refreshedPlayer = getPlayer(src)
        if not refreshedPlayer then
            return
        end

        QBCore.Functions.TriggerCallback('gangs:server:getGangData', function(gangData)
            if gangData and gangData.id and addItemIfMissing(refreshedPlayer, Config.RadioItemName or 'gang_radio') then
                TriggerClientEvent('QBCore:Notify', src, Config.Notifications.RadioGiven or 'You received a Gang Radio!', 'success')
            end
        end)
    end)
end)

RegisterNetEvent('qb-gangradio:server:setRosterChannel', function(frequency)
    setPlayerRadio(source, frequency)
end)

RegisterNetEvent('qb-gangradio:server:clearRosterChannel', function()
    clearPlayerRadio(source, true)
end)

AddEventHandler('playerDropped', function()
    clearPlayerRadio(source, false)
end)
