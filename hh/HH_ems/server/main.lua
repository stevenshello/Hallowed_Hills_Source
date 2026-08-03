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

local deathData = {}       -- playerId -> cause
local treatedWounds = {}   -- playerId -> {gunshot=true, melee=true, burn=true}
local activeEMS = {}       -- track active EMS players for dispatch logic
local medicTickets = {}    -- ticketId -> ticket data
local playerTicketIndex = {} -- playerId -> ticketId
local nextTicketId = 1
local DEFIB_ITEM_CANDIDATES = { 'defib', 'narcan' }

local function GetCharacterName(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then
        return GetPlayerName(src) or ('Player ' .. tostring(src))
    end

    local charinfo = Player.PlayerData.charinfo or {}
    local firstName = charinfo.firstname or ''
    local lastName = charinfo.lastname or ''
    local fullName = (firstName .. ' ' .. lastName):gsub('^%s*(.-)%s*$', '%1')

    if fullName ~= '' then
        return fullName
    end

    return GetPlayerName(src) or ('Player ' .. tostring(src))
end

local function IsEmsOnDuty(src)
    local Player = QBCore.Functions.GetPlayer(src)
    return Player
        and Player.PlayerData
        and Player.PlayerData.job
        and Player.PlayerData.job.name == 'ambulance'
        and Player.PlayerData.job.onduty == true
end

local function GetPlayerDefibItem(Player)
    if not Player or not Player.Functions or not Player.Functions.GetItemByName then
        return nil, nil
    end

    for _, itemName in ipairs(DEFIB_ITEM_CANDIDATES) do
        local item = Player.Functions.GetItemByName(itemName)
        if item then
            return itemName, item
        end
    end

    return nil, nil
end

local function RemoveDefibItem(Player, source, itemName, itemData)
    if not Player or not itemName then
        return false
    end

    local removed = Player.Functions.RemoveItem(itemName, 1, itemData and itemData.slot)
    if not removed then
        return false
    end

    if QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[itemName] then
        TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[itemName], 'remove', 1)
    end
    return true
end

local function GetNearestDownedPlayer(src, maxDistance)
    local sourcePed = GetPlayerPed(src)
    if not sourcePed or sourcePed <= 0 then return nil end

    local sourceCoords = GetEntityCoords(sourcePed)
    local closestTarget = nil
    local closestDistance = tonumber(maxDistance) or 3.0

    for _, targetId in pairs(QBCore.Functions.GetPlayers()) do
        if targetId ~= src and deathData[targetId] then
            local targetPed = GetPlayerPed(targetId)
            if targetPed and targetPed > 0 then
                local targetCoords = GetEntityCoords(targetPed)
                local distance = #(sourceCoords - targetCoords)
                if distance <= closestDistance then
                    closestDistance = distance
                    closestTarget = targetId
                end
            end
        end
    end

    return closestTarget
end

local function GetCprTalentProfile(src)
    local profile = {
        chance = 0.45,
        reviveHealthPct = 35,
        stabilizeMinutes = 1
    }

    if GetResourceState('HH_talenttree') ~= 'started' then
        return profile
    end

    local ok, talentProfile = pcall(function()
        return exports['HH_talenttree']:GetCPRProfile(src)
    end)
    if not ok or type(talentProfile) ~= 'table' then
        return profile
    end

    local chance = tonumber(talentProfile.chance) or profile.chance
    local reviveHealthPct = tonumber(talentProfile.reviveHealthPct) or profile.reviveHealthPct
    local stabilizeMinutes = tonumber(talentProfile.stabilizeMinutes) or profile.stabilizeMinutes

    if chance < 0 then chance = 0 end
    if chance > 1 then chance = 1 end
    if reviveHealthPct < 1 then reviveHealthPct = 1 end
    if reviveHealthPct > 100 then reviveHealthPct = 100 end
    if stabilizeMinutes < 1 then stabilizeMinutes = 1 end
    if stabilizeMinutes > 10 then stabilizeMinutes = 10 end

    profile.chance = chance
    profile.reviveHealthPct = reviveHealthPct
    profile.stabilizeMinutes = stabilizeMinutes
    return profile
end

local function GetBandageMaxHealthPct(src)
    local cap = 75
    if GetResourceState('HH_talenttree') ~= 'started' then
        return cap
    end

    local talentExports = exports['HH_talenttree']
    if not talentExports or not talentExports.GetBandageMaxHealthPct then
        return cap
    end

    local ok, value = pcall(function()
        return talentExports:GetBandageMaxHealthPct(src)
    end)
    if not ok then
        return cap
    end

    cap = math.floor(tonumber(value) or cap)
    if cap < 1 then cap = 1 end
    if cap > 100 then cap = 100 end
    return cap
end

local function GetDeathTimerMultiplierForSource(src)
    if GetResourceState('HH_talenttree') ~= 'started' then
        return 1.0
    end

    local talentExports = exports['HH_talenttree']
    if not talentExports or not talentExports.GetDeathTimerMultiplier then
        return 1.0
    end

    local ok, multiplier = pcall(function()
        return talentExports:GetDeathTimerMultiplier(src)
    end)
    if not ok then
        return 1.0
    end

    multiplier = tonumber(multiplier) or 1.0
    if multiplier < 1.0 then multiplier = 1.0 end
    if multiplier > 3.0 then multiplier = 3.0 end
    return multiplier
end

local function NormalizeCoords(coords, src)
    if type(coords) == 'vector3' then
        return coords
    end

    if type(coords) == 'table' and coords.x and coords.y and coords.z then
        return vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
    end

    local ped = GetPlayerPed(src)
    if ped and ped > 0 then
        return GetEntityCoords(ped)
    end

    return vector3(0.0, 0.0, 0.0)
end

local function SerializeMedicTickets()
    local payload = {}
    for ticketId, ticket in pairs(medicTickets) do
        payload[#payload + 1] = {
            id = ticketId,
            playerId = ticket.playerId,
            playerName = ticket.playerName,
            cause = ticket.cause,
            status = ticket.status,
            claimedBy = ticket.claimedBy,
            claimedByName = ticket.claimedByName,
            createdAt = ticket.createdAt,
            coords = {
                x = ticket.coords.x,
                y = ticket.coords.y,
                z = ticket.coords.z
            }
        }
    end

    table.sort(payload, function(a, b)
        return a.id > b.id
    end)

    return payload
end

local function BroadcastMedicTickets()
    local snapshot = SerializeMedicTickets()
    local players = QBCore.Functions.GetPlayers()
    for _, playerId in ipairs(players) do
        if IsEmsOnDuty(playerId) then
            TriggerClientEvent('qb-ems:client:MedicTicketsUpdated', playerId, snapshot)
        end
    end
end

local function CreateOrUpdateMedicTicket(targetSrc, cause, coords)
    local ticketId = playerTicketIndex[targetSrc]
    local normalizedCoords = NormalizeCoords(coords, targetSrc)
    local ticketCause = cause or 'unknown'

    if ticketId and medicTickets[ticketId] then
        local ticket = medicTickets[ticketId]
        ticket.cause = ticketCause
        ticket.coords = normalizedCoords
        if ticket.status == 'resolved' then
            ticket.status = 'open'
            ticket.claimedBy = nil
            ticket.claimedByName = nil
        end
        return ticketId, false
    end

    ticketId = nextTicketId
    nextTicketId = nextTicketId + 1

    medicTickets[ticketId] = {
        playerId = targetSrc,
        playerName = GetCharacterName(targetSrc),
        cause = ticketCause,
        coords = normalizedCoords,
        status = 'open',
        claimedBy = nil,
        claimedByName = nil,
        createdAt = os.time()
    }
    playerTicketIndex[targetSrc] = ticketId

    return ticketId, true
end

local function ResolveMedicTicketByPlayer(playerId)
    local ticketId = playerTicketIndex[playerId]
    if not ticketId then return false end

    medicTickets[ticketId] = nil
    playerTicketIndex[playerId] = nil
    return true
end

----------------------------------------
-- EMS PLAYER TRACKING
----------------------------------------
RegisterNetEvent('qb-ems:server:SetActive', function(active)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    if Player.PlayerData.job.name == 'ambulance' then
        -- Only set active if player is actually on duty
        local isOnDuty = Player.PlayerData.job.onduty or false
        if isOnDuty then
            activeEMS[src] = active and GetEntityCoords(GetPlayerPed(src)) or nil
            print(('[qb-ems] EMS player %s is now %s'):format(src, active and 'active' or 'inactive'))
        else
            activeEMS[src] = nil
            print(('[qb-ems] EMS player %s is off duty, not tracking'):format(src))
        end
        
        -- Notify all clients of active EMS status change
        TriggerClientEvent('qb-ems:client:UpdateActiveEMS', -1, activeEMS)
        if isOnDuty and active then
            TriggerClientEvent('qb-ems:client:MedicTicketsUpdated', src, SerializeMedicTickets())
        end
    end
end)

-- Handle job duty status changes (when EMS toggles on/off duty)
RegisterNetEvent('QBCore:Server:UpdatePlayerData', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    -- Check if player is EMS and update tracking
    if Player.PlayerData.job and Player.PlayerData.job.name == 'ambulance' then
        local isOnDuty = Player.PlayerData.job.onduty or false
        if isOnDuty then
            activeEMS[src] = GetEntityCoords(GetPlayerPed(src))
            print(('[qb-ems] EMS player %s duty status updated to active'):format(src))
        else
            activeEMS[src] = nil
            print(('[qb-ems] EMS player %s duty status updated to inactive'):format(src))
        end
        
        -- Notify all clients of active EMS status change
        TriggerClientEvent('qb-ems:client:UpdateActiveEMS', -1, activeEMS)
        if isOnDuty then
            TriggerClientEvent('qb-ems:client:MedicTicketsUpdated', src, SerializeMedicTickets())
        end
    end
end)

-- Direct duty status update event (for when EMS toggles on/off duty)
RegisterNetEvent('qb-ems:server:UpdateDutyStatus', function(isOnDuty)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    if Player.PlayerData.job and Player.PlayerData.job.name == 'ambulance' then
        if isOnDuty then
            activeEMS[src] = GetEntityCoords(GetPlayerPed(src))
            print(('[qb-ems] EMS player %s manually set to active'):format(src))
        else
            activeEMS[src] = nil
            print(('[qb-ems] EMS player %s manually set to inactive'):format(src))
        end
        
        -- Notify all clients of active EMS status change
        TriggerClientEvent('qb-ems:client:UpdateActiveEMS', -1, activeEMS)
        if isOnDuty then
            TriggerClientEvent('qb-ems:client:MedicTicketsUpdated', src, SerializeMedicTickets())
        end
    end
end)

----------------------------------------
-- EMS MDT TICKETS
----------------------------------------
RegisterNetEvent('qb-ems:server:CreateMedicTicket', function(cause, coords)
    local src = source
    if not deathData[src] then
        return
    end

    local ticketId, created = CreateOrUpdateMedicTicket(src, cause, coords)
    BroadcastMedicTickets()

    if created then
        TriggerClientEvent('QBCore:Notify', src, ('Medic call sent. Ticket #%s created.'):format(ticketId), 'success')
    else
        TriggerClientEvent('QBCore:Notify', src, ('Medic call updated. Ticket #%s is active.'):format(ticketId), 'primary')
    end
end)

RegisterNetEvent('qb-ems:server:RequestMedicTickets', function()
    local src = source
    if not IsEmsOnDuty(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You must be on duty EMS to open MDT tickets.', 'error')
        return
    end

    TriggerClientEvent('qb-ems:client:OpenMedicMDT', src, SerializeMedicTickets())
end)

RegisterNetEvent('qb-ems:server:ClaimMedicTicket', function(ticketId)
    local src = source
    if not IsEmsOnDuty(src) then
        TriggerClientEvent('QBCore:Notify', src, 'You must be on duty EMS to claim tickets.', 'error')
        return
    end

    ticketId = tonumber(ticketId)
    if not ticketId then
        TriggerClientEvent('QBCore:Notify', src, 'Invalid ticket id.', 'error')
        return
    end

    local ticket = medicTickets[ticketId]
    if not ticket then
        TriggerClientEvent('QBCore:Notify', src, 'Ticket no longer exists.', 'error')
        BroadcastMedicTickets()
        return
    end

    if ticket.claimedBy and ticket.claimedBy ~= src then
        TriggerClientEvent('QBCore:Notify', src, ('Ticket already claimed by %s.'):format(ticket.claimedByName or ('EMS #' .. ticket.claimedBy)), 'error')
        return
    end

    ticket.claimedBy = src
    ticket.claimedByName = GetCharacterName(src)
    ticket.status = 'claimed'

    TriggerClientEvent('QBCore:Notify', src, ('You claimed ticket #%s.'):format(ticketId), 'success')
    if ticket.playerId then
        TriggerClientEvent('QBCore:Notify', ticket.playerId, ('EMS %s claimed your medic call.'):format(ticket.claimedByName), 'success')
    end
    BroadcastMedicTickets()
end)

----------------------------------------
-- STORE & CLEAR DEATH DATA
----------------------------------------
RegisterNetEvent('qb-ems:server:StoreDeathCause', function(cause)
    local src = source
    deathData[src] = cause
    print(('[qb-ems] Stored death cause for %s = %s'):format(src, tostring(cause)))
    
    -- Crime Registration Integration
    -- Player Murder
    local Player = QBCore.Functions.GetPlayer(src)
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local playerName = GetCharacterName(src)
    local weaponInfo = "Unknown Weapon"
    
    -- Get weapon information if player is holding a weapon
    local ped = GetPlayerPed(src)
    local currentWeapon = GetSelectedPedWeapon(ped)
    if currentWeapon ~= `WEAPON_UNARMED` then
        -- Convert weapon hash to readable name
        local weaponName = "Unknown Weapon"
        if currentWeapon == `WEAPON_PISTOL` then weaponName = "Pistol"
        elseif currentWeapon == `WEAPON_COMBATPISTOL` then weaponName = "Combat Pistol"
        elseif currentWeapon == `WEAPON_APPISTOL` then weaponName = "AP Pistol"
        elseif currentWeapon == `WEAPON_PISTOL50` then weaponName = "Pistol .50"
        elseif currentWeapon == `WEAPON_MICROSMG` then weaponName = "Micro SMG"
        elseif currentWeapon == `WEAPON_SMG` then weaponName = "SMG"
        elseif currentWeapon == `WEAPON_ASSAULTSMG` then weaponName = "Assault SMG"
        elseif currentWeapon == `WEAPON_ASSAULTRIFLE` then weaponName = "Assault Rifle"
        elseif currentWeapon == `WEAPON_CARBINERIFLE` then weaponName = "Carbine Rifle"
        elseif currentWeapon == `WEAPON_ADVANCEDRIFLE` then weaponName = "Advanced Rifle"
        elseif currentWeapon == `WEAPON_MG` then weaponName = "MG"
        elseif currentWeapon == `WEAPON_COMBATMG` then weaponName = "Combat MG"
        elseif currentWeapon == `WEAPON_PUMPSHOTGUN` then weaponName = "Pump Shotgun"
        elseif currentWeapon == `WEAPON_SAWNOFFSHOTGUN` then weaponName = "Sawed Off Shotgun"
        elseif currentWeapon == `WEAPON_ASSAULTSHOTGUN` then weaponName = "Assault Shotgun"
        elseif currentWeapon == `WEAPON_BULLPUPSHOTGUN` then weaponName = "Bullpup Shotgun"
        elseif currentWeapon == `WEAPON_STUNGUN` then weaponName = "Stun Gun"
        elseif currentWeapon == `WEAPON_SNIPERRIFLE` then weaponName = "Sniper Rifle"
        elseif currentWeapon == `WEAPON_HEAVYSNIPER` then weaponName = "Heavy Sniper"
        elseif currentWeapon == `WEAPON_REMOTESNIPER` then weaponName = "Remote Sniper"
        elseif currentWeapon == `WEAPON_GRENADELAUNCHER` then weaponName = "Grenade Launcher"
        elseif currentWeapon == `WEAPON_RPG` then weaponName = "RPG"
        elseif currentWeapon == `WEAPON_MINIGUN` then weaponName = "Minigun"
        else
            weaponName = "Weapon (Hash: " .. currentWeapon .. ")"
        end
        weaponInfo = weaponName
    end
    
    -- Register the crime with evidence system
    TriggerEvent("hh-crime:server:processCrime", "qb-ems:server:StoreDeathCause", playerCoords, weaponInfo, playerName)
    
    -- Notify active EMS players of new downed player
    TriggerClientEvent('qb-ems:client:NotifyDownedPlayer', -1, src, cause, playerCoords)
end)

RegisterNetEvent('qb-ems:server:ClearDeathCause', function()
    local src = source
    deathData[src] = nil
    treatedWounds[src] = nil
    local removedTicket = ResolveMedicTicketByPlayer(src)
    
    -- Notify active EMS players that player is no longer down
    TriggerClientEvent('qb-ems:client:NotifyPlayerRevived', -1, src)
    if removedTicket then
        BroadcastMedicTickets()
    end
end)

----------------------------------------
-- PULSE CHECK / CAUSE REQUEST
----------------------------------------
RegisterNetEvent('qb-ems:server:RequestDeathCause', function(targetId)
    local src = source
    local cause = deathData[targetId]
    TriggerClientEvent('qb-ems:client:ShowDeathCause', src, cause)
end)

----------------------------------------
-- WOUND TREATMENT TRACKER
----------------------------------------
RegisterNetEvent('qb-ems:server:Treated', function(wtype)
    local src = source
    treatedWounds[src] = treatedWounds[src] or {}
    treatedWounds[src][wtype] = true
    print(('[qb-ems] %s treated %s'):format(src, wtype))
end)

----------------------------------------
-- DEFIB ATTEMPT / REVIVE HANDLING
----------------------------------------
RegisterNetEvent('qb-ems:server:AttemptRevive', function(pedNetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    -- Find a downed player nearby
    local target = GetNearestDownedPlayer(src, 3.0)

    if not target then
        TriggerClientEvent('QBCore:Notify', src, 'No downed players found nearby', 'error')
        return
    end

    local job = Player.PlayerData.job and Player.PlayerData.job.name or ''
    local chance = 45
    local reviveHealthPct = 35
    local stabilizeMinutes = 1

    if job == 'ambulance' or job == 'police' then
        chance = 90
        reviveHealthPct = 100
        stabilizeMinutes = 1
    else
        local talentProfile = GetCprTalentProfile(src)
        chance = math.floor((talentProfile.chance * 100) + 0.5)
        reviveHealthPct = talentProfile.reviveHealthPct
        stabilizeMinutes = talentProfile.stabilizeMinutes
    end

    if math.random(1,100) <= chance then
        TriggerClientEvent('hospital:client:Revive', target, reviveHealthPct)
        if job == 'ambulance' then
            Player.Functions.AddMoney('bank', 200, 'ems-revive')
            TriggerClientEvent('QBCore:Notify', src, 'You revived a patient and earned $200.', 'success')
        end
        deathData[target] = nil
        treatedWounds[target] = nil
        ResolveMedicTicketByPlayer(target)
        BroadcastMedicTickets()
    else
        if stabilizeMinutes > 1 then
            TriggerClientEvent('qb-ems:client:ApplyStabilize', target, stabilizeMinutes)
            TriggerClientEvent('QBCore:Notify', src, ('CPR failed, but patient stabilized for %d minute(s).'):format(stabilizeMinutes), 'primary')
        end
        TriggerClientEvent('QBCore:Notify', src, 'Defibrillator failed to revive.', 'error')
    end
end)

local function UseDefibForPlayer(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if IsEmsOnDuty(src) then
        TriggerClientEvent('qb-ems:client:UseDefib', src)
        return
    end

    local itemName, itemData = GetPlayerDefibItem(Player)
    if not itemName then
        TriggerClientEvent('QBCore:Notify', src, 'You need a defib item to use /defib.', 'error')
        return
    end

    if not RemoveDefibItem(Player, src, itemName, itemData) then
        TriggerClientEvent('QBCore:Notify', src, 'Unable to use defib item.', 'error')
        return
    end

    TriggerClientEvent('qb-ems:client:UseDefib', src)
end

RegisterNetEvent('qb-ems:server:UseDefibCommand', function()
    UseDefibForPlayer(source)
end)

----------------------------------------
-- REVIVE PLAYER (MANUAL)
----------------------------------------
RegisterNetEvent('hospital:server:RevivePlayer', function(playerId)
    if deathData[playerId] then
        deathData[playerId] = nil
        TriggerClientEvent('hospital:client:Revive', playerId)
        ResolveMedicTicketByPlayer(playerId)
        BroadcastMedicTickets()
    end
end)

----------------------------------------
-- FOOD & WATER MANAGEMENT
----------------------------------------
RegisterNetEvent('hospital:server:SetFoodAndWater', function(food, water)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    Player.Functions.SetMetaData('hunger', food)
    Player.Functions.SetMetaData('thirst', water)
    TriggerClientEvent('hud:client:UpdateNeeds', src, food, water)
end)

-- Gain hunger (similar to stress system)
RegisterNetEvent('hospital:server:GainHunger', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['hunger'] then
        Player.PlayerData.metadata['hunger'] = 100
    end

    local newHunger = Player.PlayerData.metadata['hunger'] - amount
    if newHunger <= 0 then newHunger = 0 end

    Player.Functions.SetMetaData('hunger', newHunger)
    TriggerClientEvent('hud:client:UpdateNeeds', src, newHunger, Player.PlayerData.metadata['thirst'] or 100)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'You feel more hungry!', 'error', 1500)
    end
end)

-- Gain thirst (similar to stress system)
RegisterNetEvent('hospital:server:GainThirst', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['thirst'] then
        Player.PlayerData.metadata['thirst'] = 100
    end

    local newThirst = Player.PlayerData.metadata['thirst'] - amount
    if newThirst <= 0 then newThirst = 0 end

    Player.Functions.SetMetaData('thirst', newThirst)
    TriggerClientEvent('hud:client:UpdateNeeds', src, Player.PlayerData.metadata['hunger'] or 100, newThirst)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'You feel more thirsty!', 'error', 1500)
    end
end)

-- Relieve hunger (similar to stress relief)
RegisterNetEvent('hospital:server:RelieveHunger', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['hunger'] then
        Player.PlayerData.metadata['hunger'] = 0
    end

    local newHunger = Player.PlayerData.metadata['hunger'] + amount
    if newHunger > 100 then newHunger = 100 end

    Player.Functions.SetMetaData('hunger', newHunger)
    TriggerClientEvent('hud:client:UpdateNeeds', src, newHunger, Player.PlayerData.metadata['thirst'] or 100)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'You feel less hungry!', 'success', 1500)
    end
end)

-- Relieve thirst (similar to stress relief)
RegisterNetEvent('hospital:server:RelieveThirst', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['thirst'] then
        Player.PlayerData.metadata['thirst'] = 0
    end

    local newThirst = Player.PlayerData.metadata['thirst'] + amount
    if newThirst > 100 then newThirst = 100 end

    Player.Functions.SetMetaData('thirst', newThirst)
    TriggerClientEvent('hud:client:UpdateNeeds', src, Player.PlayerData.metadata['hunger'] or 100, newThirst)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'You feel less thirsty!', 'success', 1500)
    end
end)

-- Gain stress (similar to stress system in qb-hud)
RegisterNetEvent('hospital:server:GainStress', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['stress'] then
        Player.PlayerData.metadata['stress'] = 0
    end

    local newStress = Player.PlayerData.metadata['stress'] + amount
    if newStress > 100 then newStress = 100 end

    Player.Functions.SetMetaData('stress', newStress)
    TriggerClientEvent('hud:client:UpdateStress', src, newStress)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Feeling More Stressed!', 'error', 1500)
    end
end)

-- Relieve stress (similar to stress relief in qb-hud)
RegisterNetEvent('hospital:server:RelieveStress', function(amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    if not Player.PlayerData.metadata['stress'] then
        Player.PlayerData.metadata['stress'] = 100
    end

    local newStress = Player.PlayerData.metadata['stress'] - amount
    if newStress <= 0 then newStress = 0 end

    Player.Functions.SetMetaData('stress', newStress)
    TriggerClientEvent('hud:client:UpdateStress', src, newStress)

    if amount > 0 then
        TriggerClientEvent('QBCore:Notify', src, 'Feeling More Relaxed!', 'success', 1500)
    end
end)

----------------------------------------
-- AUTO INVENTORY WIPE ON FULL DEATH
----------------------------------------
RegisterNetEvent('hospital:server:WipeInventory', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    -- remove all items in inventory
    for k,v in pairs(Player.PlayerData.items) do
        if v.amount > 0 then
            Player.Functions.RemoveItem(v.name, v.amount, k)
        end
    end

    TriggerClientEvent('QBCore:Notify', src, 'Your inventory has been wiped upon death.', 'error')
end)

----------------------------------------
-- TXADMIN EVENT (STAFF HEAL)
----------------------------------------
AddEventHandler('txAdmin:events:healedPlayer', function(eventData)
    if GetInvokingResource() ~= 'monitor' or type(eventData) ~= 'table' or type(eventData.id) ~= 'number' then
        return
    end

    -- Cancel the default txAdmin healing behavior
    CancelEvent()

    -- Use our custom healing that preserves position and vehicle state
    TriggerClientEvent('hospital:client:Revive', eventData.id)
end)

-- Override the default QBCore healing if it exists
RegisterNetEvent('qb-ambulancejob:server:healPlayer', function(targetId)
    local src = source
    -- Custom healing logic that preserves vehicle state would go here
    -- For now, just trigger our revive event
    TriggerClientEvent('hospital:client:Revive', targetId)
end)

-- Check if there are active EMS players
function HasActiveEMS()
    for _, coords in pairs(activeEMS) do
        if coords then
            return true
        end
    end
    return false
end

-- Get count of active EMS players
function GetActiveEMSCount()
    local count = 0
    for _, coords in pairs(activeEMS) do
        if coords then
            count = count + 1
        end
    end
    return count
end

-- Handle EMS player revival request
RegisterNetEvent('qb-ems:server:RevivePlayer')
AddEventHandler('qb-ems:server:RevivePlayer', function(targetPlayerId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    print(('[EMS DEBUG] Revive attempt: Source=%s, Target=%s'):format(src, targetPlayerId))
    
    -- Debug: Show all connected players on server
    local allPlayers = QBCore.Functions.GetPlayers()
    local playerListStr = ""
    if allPlayers then
        for _, playerId in pairs(allPlayers) do
            playerListStr = playerListStr .. tostring(playerId) .. ", "
        end
    end
    print(('[EMS DEBUG] Server player list: %s'):format(playerListStr))
    
    -- Check if source is EMS and on duty
    if not (Player and Player.PlayerData.job and Player.PlayerData.job.name == 'ambulance' and Player.PlayerData.job.onduty) then
        print(('[EMS] Player %s attempted to revive without proper EMS credentials'):format(src))
        return
    end
    
    -- Check if target player exists in the server player list
    local targetExists = false
    if allPlayers then
        for _, playerId in pairs(allPlayers) do
            if playerId == targetPlayerId then
                targetExists = true
                break
            end
        end
    end
    
    if not targetExists then
        print(('[EMS] Target player %s not found in server player list'):format(targetPlayerId))
        return
    end
    
    -- Check if target is down (using server-side player ID)
    if not deathData[targetPlayerId] then
        print(('[EMS] Target player %s not in deathData'):format(targetPlayerId))
        return
    end
    
    -- Note: Cannot check ped state on server, rely on deathData validation
    
    -- Revive the target player
    TriggerClientEvent('hospital:client:Revive', targetPlayerId)
    
    -- Notify both players
    TriggerClientEvent('QBCore:Notify', src, 'You have successfully revived a patient!', 'success')
    TriggerClientEvent('QBCore:Notify', targetPlayerId, 'You have been revived by EMS!', 'success')
    
    -- Remove from downed players list
    deathData[targetPlayerId] = nil
    treatedWounds[targetPlayerId] = nil
    TriggerClientEvent('qb-ems:client:NotifyPlayerRevived', -1, targetPlayerId)
    ResolveMedicTicketByPlayer(targetPlayerId)
    BroadcastMedicTickets()
    
    print(('[EMS] Player %s successfully revived player %s'):format(src, targetPlayerId))
end)

AddEventHandler('playerDropped', function()
    local src = source
    deathData[src] = nil
    treatedWounds[src] = nil

    local removedTicket = ResolveMedicTicketByPlayer(src)
    local hadActiveEMS = activeEMS[src] ~= nil
    activeEMS[src] = nil

    if hadActiveEMS then
        TriggerClientEvent('qb-ems:client:UpdateActiveEMS', -1, activeEMS)
    end

    if removedTicket then
        BroadcastMedicTickets()
    end
end)

-- Exports for other scripts to check EMS status
exports('HasActiveEMS', HasActiveEMS)
exports('GetActiveEMSCount', GetActiveEMSCount)

CreateThread(function()
    while not (QBCore and QBCore.Functions and QBCore.Functions.CreateUseableItem) do
        Wait(250)
    end

    QBCore.Functions.CreateCallback('qb-ems:server:GetDeathTimerMultiplier', function(source, cb)
        cb(GetDeathTimerMultiplierForSource(source))
    end)

    QBCore.Functions.CreateUseableItem('bandage', function(source, item)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player then return end

        local removed = Player.Functions.RemoveItem('bandage', 1, item and item.slot)
        if not removed then
            TriggerClientEvent('QBCore:Notify', source, 'You do not have a bandage.', 'error')
            return
        end

        TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items['bandage'], 'remove', 1)
        TriggerClientEvent('hospital:client:UseBandage', source, GetBandageMaxHealthPct(source))
    end)

    QBCore.Commands.Add('defib', 'Use a defibrillator on a nearby downed player', {}, false, function(source)
        UseDefibForPlayer(source)
    end)

    for _, itemName in ipairs(DEFIB_ITEM_CANDIDATES) do
        QBCore.Functions.CreateUseableItem(itemName, function(source, item)
            local Player = QBCore.Functions.GetPlayer(source)
            if not Player then return end

            if not RemoveDefibItem(Player, source, itemName, item) then
                TriggerClientEvent('QBCore:Notify', source, 'You do not have a defib item.', 'error')
                return
            end

            TriggerClientEvent('qb-ems:client:UseDefib', source)
        end)
    end
end)
