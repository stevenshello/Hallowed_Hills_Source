-----------------------
----   Variables   ----
-----------------------
local QBCore = exports['qb-core']:GetCoreObject()
local VehicleList = {}

local function NormalizePlate(plate)
    if not plate then return nil end
    local normalized = QBCore.Shared.Trim(tostring(plate))
    if normalized == '' then return nil end
    return string.upper(normalized)
end

-----------------------
----   Threads     ----
-----------------------

-----------------------
---- Server Events ----
-----------------------

-- Event to give keys. receiver can either be a single id, or a table of ids.
-- Must already have keys to the vehicle, trigger the event from the server, or pass forcegive paramter as true.
RegisterNetEvent('qb-vehiclekeys:server:GiveVehicleKeys', function(receiver, plate)
    local giver = source
    local Player = QBCore.Functions.GetPlayer(giver)

    if HasKeys(giver, plate) then
        TriggerClientEvent('QBCore:Notify', giver, Lang:t('notify.vgkeys'), 'success')
        if type(receiver) == 'table' then
            for _, r in ipairs(receiver) do
                GiveKeys(receiver[r], plate)
            end
        else
            GiveKeys(receiver, plate)
        end
    else
        -- Crime Registration Integration
        -- Carjacking
        if Player then
            local playerName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname
            local playerCoords = GetEntityCoords(GetPlayerPed(giver))
            local weaponInfo = "Unknown Weapon"
            
            -- Get weapon information if player is holding a weapon
            local currentWeapon = GetSelectedPedWeapon(GetPlayerPed(giver))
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
            TriggerEvent("hh-crime:server:processCrime", "qb-vehiclekeys:server:GiveVehicleKeys", playerCoords, weaponInfo, playerName)
        end
        
        TriggerClientEvent('QBCore:Notify', giver, Lang:t('notify.ydhk'), 'error')
    end
end)

RegisterNetEvent('qb-vehiclekeys:server:AcquireVehicleKeys', function(plate)
    local src = source
    GiveKeys(src, NormalizePlate(plate))
end)

RegisterNetEvent('qb-vehiclekeys:server:breakLockpick', function(itemName)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end
    if not (itemName == 'lockpick' or itemName == 'advancedlockpick') then return end
    if exports['qb-inventory']:RemoveItem(source, itemName, 1, false, 'qb-vehiclekeys:server:breakLockpick') then
        TriggerClientEvent('qb-inventory:client:ItemBox', source, QBCore.Shared.Items[itemName], 'remove')
    end
end)

RegisterNetEvent('qb-vehiclekeys:server:setVehLockState', function(vehNetId, state)
    SetVehicleDoorsLocked(NetworkGetEntityFromNetworkId(vehNetId), state)
end)

QBCore.Functions.CreateCallback('qb-vehiclekeys:server:GetVehicleKeys', function(source, cb)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb({}) end
    local citizenid = Player.PlayerData.citizenid
    local keysList = {}
    for plate, citizenids in pairs(VehicleList) do
        if citizenids[citizenid] then
            local normalizedPlate = NormalizePlate(plate)
            if normalizedPlate then
                keysList[normalizedPlate] = true
            end
        end
    end
    if Player.PlayerData.metadata["vehicleKeys"] and Config.PersistentKeys then
        for plate in pairs(Player.PlayerData.metadata["vehicleKeys"]) do
            local normalizedPlate = NormalizePlate(plate)
            if normalizedPlate then
                keysList[normalizedPlate] = true
            end
        end
    end
    cb(keysList)
end)

QBCore.Functions.CreateCallback('qb-vehiclekeys:server:checkPlayerOwned', function(_, cb, plate)
    plate = NormalizePlate(plate)
    if not plate then return cb(false) end
    local playerOwned = false
    if VehicleList[plate] then
        playerOwned = true
    end
    cb(playerOwned)
end)

-----------------------
----   Functions   ----
-----------------------

function GiveKeys(id, plate)
    local Player = QBCore.Functions.GetPlayer(id)
    if not Player then return end
    local citizenid = Player.PlayerData.citizenid

    if not plate then
        if GetVehiclePedIsIn(GetPlayerPed(id), false) ~= 0 then
            plate = NormalizePlate(GetVehicleNumberPlateText(GetVehiclePedIsIn(GetPlayerPed(id), false)))
        else
            return
        end
    end

    plate = NormalizePlate(plate)
    if not plate then return end

    if not VehicleList[plate] then VehicleList[plate] = {} end
    VehicleList[plate][citizenid] = true

    local oldKeys = Player.PlayerData.metadata["vehicleKeys"] or {}
    oldKeys[plate] = true
    Player.Functions.SetMetaData("vehicleKeys", oldKeys)

    TriggerClientEvent('QBCore:Notify', id, Lang:t('notify.vgetkeys'))
    TriggerClientEvent('qb-vehiclekeys:client:AddKeys', id, plate)
end

exports('GiveKeys', GiveKeys)

function RemoveKeys(id, plate)
    local Player = QBCore.Functions.GetPlayer(id)
    if not Player then return end
    local citizenid = Player.PlayerData.citizenid
    plate = NormalizePlate(plate)
    if not plate then return end

    if VehicleList[plate] and VehicleList[plate][citizenid] then
        VehicleList[plate][citizenid] = nil
    end

    local oldKeys = Player.PlayerData.metadata["vehicleKeys"] or {}
    oldKeys[plate] = nil
    Player.Functions.SetMetaData("vehicleKeys", oldKeys)

    TriggerClientEvent('qb-vehiclekeys:client:RemoveKeys', id, plate)
end

exports('RemoveKeys', RemoveKeys)

function HasKeys(id, plate)
    local Player = QBCore.Functions.GetPlayer(id)
    if not Player then return false end
    local citizenid = Player.PlayerData.citizenid
    plate = NormalizePlate(plate)
    if not plate then return false end

    if VehicleList[plate] and VehicleList[plate][citizenid] then
        return true
    end

    if Player.PlayerData.metadata["vehicleKeys"] and Config.PersistentKeys and Player.PlayerData.metadata["vehicleKeys"][plate] then
        return true
    end

    return false
end

exports('HasKeys', HasKeys)

QBCore.Commands.Add('givekeys', Lang:t('addcom.givekeys'), { { name = Lang:t('addcom.givekeys_id'), help = Lang:t('addcom.givekeys_id_help') } }, false, function(source, args)
    local src = source
    TriggerClientEvent('qb-vehiclekeys:client:GiveKeys', src, tonumber(args[1]))
end)

QBCore.Commands.Add('addkeys', Lang:t('addcom.addkeys'), { { name = Lang:t('addcom.addkeys_id'), help = Lang:t('addcom.addkeys_id_help') }, { name = Lang:t('addcom.addkeys_plate'), help = Lang:t('addcom.addkeys_plate_help') } }, true, function(source, args)
    local src = source
    if not args[1] or not args[2] then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('notify.fpid'))
        return
    end
    GiveKeys(tonumber(args[1]), args[2])
end, 'admin')

QBCore.Commands.Add('removekeys', Lang:t('addcom.rkeys'), { { name = Lang:t('addcom.rkeys_id'), help = Lang:t('addcom.rkeys_id_help') }, { name = Lang:t('addcom.rkeys_plate'), help = Lang:t('addcom.rkeys_plate_help') } }, true, function(source, args)
    local src = source
    if not args[1] or not args[2] then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('notify.fpid'))
        return
    end
    RemoveKeys(tonumber(args[1]), args[2])
end, 'admin')
