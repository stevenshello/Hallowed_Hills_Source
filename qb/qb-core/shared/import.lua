-- QBCore Import Module
-- This file provides compatibility for resources that expect an import.lua file

-- Get the QBCore object for exports
local QBCore = nil

-- Initialize QBCore
Citizen.CreateThread(function()
    while QBCore == nil do
        Wait(100)
        QBCore = exports['qb-core']:GetCoreObject()
    end
end)

-- Export the GetCoreObject function for compatibility
exports('GetCoreObject', function()
    return QBCore
end)

-- Export other common functions that might be expected
exports('GetPlayerData', function()
    if QBCore then
        return QBCore.Functions.GetPlayerData()
    end
    return nil
end)

exports('GetPlayers', function()
    if QBCore then
        return QBCore.Functions.GetPlayers()
    end
    return {}
end)

exports('GetPlayer', function(playerId)
    if QBCore then
        return QBCore.Functions.GetPlayer(playerId)
    end
    return nil
end)

exports('GetIdentifier', function(identifierType)
    if QBCore then
        return QBCore.Functions.GetIdentifier(identifierType)
    end
    return nil
end)

exports('GetIdentifierByPlayer', function(playerId, identifierType)
    if QBCore then
        return QBCore.Functions.GetIdentifierByPlayer(playerId, identifierType)
    end
    return nil
end)

exports('GetPlayerByCitizenId', function(citizenId)
    if QBCore then
        return QBCore.Functions.GetPlayerByCitizenId(citizenId)
    end
    return nil
end)

exports('GetPlayerByPhone', function(phoneNumber)
    if QBCore then
        return QBCore.Functions.GetPlayerByPhone(phoneNumber)
    end
    return nil
end)

exports('GetPlayersByCitizenId', function(citizenId)
    if QBCore then
        return QBCore.Functions.GetPlayersByCitizenId(citizenId)
    end
    return {}
end)

exports('GetPlayersByPhone', function(phoneNumber)
    if QBCore then
        return QBCore.Functions.GetPlayersByPhone(phoneNumber)
    end
    return {}
end)

exports('GetPlayersByIpAddress', function(ipAddress)
    if QBCore then
        return QBCore.Functions.GetPlayersByIpAddress(ipAddress)
    end
    return {}
end)

exports('GetPlayersByDiscord', function(discordId)
    if QBCore then
        return QBCore.Functions.GetPlayersByDiscord(discordId)
    end
    return {}
end)

exports('GetPlayersByLicense', function(license)
    if QBCore then
        return QBCore.Functions.GetPlayersByLicense(license)
    end
    return {}
end)

exports('GetPlayersByLicense', function(license)
    if QBCore then
        return QBCore.Functions.GetPlayersByLicense(license)
    end
    return {}
end)

-- Job exports
exports('GetJobs', function()
    if QBCore then
        return QBCore.Shared.Jobs
    end
    return {}
end)

exports('GetJob', function(jobName)
    if QBCore then
        return QBCore.Shared.Jobs[jobName]
    end
    return nil
end)

-- Gang exports
exports('GetGangs', function()
    if QBCore then
        return QBCore.Shared.Gangs
    end
    return {}
end)

exports('GetGang', function(gangName)
    if QBCore then
        return QBCore.Shared.Gangs[gangName]
    end
    return nil
end)

-- Item exports
exports('GetItems', function()
    if QBCore then
        return QBCore.Shared.Items
    end
    return {}
end)

exports('GetItem', function(itemName)
    if QBCore then
        return QBCore.Shared.Items[itemName]
    end
    return nil
end)

-- Vehicle exports
exports('GetVehicles', function()
    if QBCore then
        return QBCore.Shared.Vehicles
    end
    return {}
end)

exports('GetVehicle', function(vehicleName)
    if QBCore then
        return QBCore.Shared.Vehicles[vehicleName]
    end
    return nil
end)

-- Weapon exports
exports('GetWeapons', function()
    if QBCore then
        return QBCore.Shared.Weapons
    end
    return {}
end)

exports('GetWeapon', function(weaponName)
    if QBCore then
        return QBCore.Shared.Weapons[weaponName]
    end
    return nil
end)

-- Utility exports
exports('GetConfig', function()
    if QBCore then
        return QBCore.Config
    end
    return {}
end)

exports('GetCoreVersion', function()
    if QBCore then
        return QBCore.Version
    end
    return 'unknown'
end)

-- Locale exports
exports('GetLocale', function()
    if QBCore then
        return QBCore.Languages
    end
    return {}
end)

exports('GetTranslation', function(key, ...)
    if QBCore then
        return QBCore.Languages[QBCore.Config.Locale][key]
    end
    return key
end)

-- Notification exports
exports('Notify', function(text, type, length)
    if QBCore then
        QBCore.Functions.Notify(text, type, length)
    end
end)

-- Debug exports
exports('Debug', function(...)
    if QBCore then
        QBCore.Debug(...)
    end
end)

-- Math exports
exports('Round', function(value, numDecimalPlaces)
    if QBCore then
        return QBCore.Math.Round(value, numDecimalPlaces)
    end
    return value
end)

exports('Trim', function(value)
    if QBCore then
        return QBCore.Math.Trim(value)
    end
    return value
end)

-- Table exports
exports('DeepCopy', function(tbl)
    if QBCore then
        return QBCore.Table.DeepCopy(tbl)
    end
    return tbl
end)

exports('InTable', function(tbl, key)
    if QBCore then
        return QBCore.Table.InTable(tbl, key)
    end
    return false
end)

-- String exports
exports('Capitalize', function(str)
    if QBCore then
        return QBCore.String.Capitalize(str)
    end
    return str
end)

exports('SplitStr', function(str, delimiter)
    if QBCore then
        return QBCore.String.Split(str, delimiter)
    end
    return {str}
end)

-- Vector exports
exports('Vec', function(x, y, z)
    if QBCore then
        return QBCore.Vector(x, y, z)
    end
    return vector3(x or 0, y or 0, z or 0)
end)

exports('Vec2', function(x, y)
    if QBCore then
        return QBCore.Vector2(x, y)
    end
    return vector2(x or 0, y or 0)
end)

exports('Vec3', function(x, y, z)
    if QBCore then
        return QBCore.Vector3(x, y, z)
    end
    return vector3(x or 0, y or 0, z or 0)
end)

-- Array exports
exports('Array', function(...)
    if QBCore then
        return QBCore.Array(...)
    end
    return {...}
end)

-- Money exports
exports('GetMoney', function(playerId, moneyType)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.PlayerData.money[moneyType] or 0
        end
    end
    return 0
end)

exports('AddMoney', function(playerId, moneyType, amount, reason)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.AddMoney(moneyType, amount, reason)
        end
    end
    return false
end)

exports('RemoveMoney', function(playerId, moneyType, amount, reason)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.RemoveMoney(moneyType, amount, reason)
        end
    end
    return false
end)

-- Inventory exports
exports('GetInventory', function(playerId)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.PlayerData.items
        end
    end
    return {}
end)

exports('AddItem', function(playerId, itemName, amount, slot, info)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.AddItem(itemName, amount, slot, info)
        end
    end
    return false
end)

exports('RemoveItem', function(playerId, itemName, amount, slot)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.RemoveItem(itemName, amount, slot)
        end
    end
    return false
end)

exports('GetItemByName', function(playerId, itemName)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.GetItemByName(itemName)
        end
    end
    return nil
end)

-- Job exports
exports('GetJob', function(playerId)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.PlayerData.job
        end
    end
    return nil
end)

exports('SetJob', function(playerId, jobName, grade)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.SetJob(jobName, grade)
        end
    end
    return false
end)

exports('GetGang', function(playerId)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.PlayerData.gang
        end
    end
    return nil
end)

exports('SetGang', function(playerId, gangName, grade)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.SetGang(gangName, grade)
        end
    end
    return false
end)

-- Vehicle exports
exports('GetVehicleKeys', function(playerId)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.PlayerData.vehicles
        end
    end
    return {}
end)

exports('AddVehicleKey', function(playerId, plate, vehicleData)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.AddVehicleKey(plate, vehicleData)
        end
    end
    return false
end)

exports('RemoveVehicleKey', function(playerId, plate)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.RemoveVehicleKey(plate)
        end
    end
    return false
end)

-- Group exports
exports('HasGroup', function(playerId, groupName, minGrade)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.HasGroup(groupName, minGrade)
        end
    end
    return false
end)

exports('AddGroup', function(playerId, groupName, grade)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.AddGroup(groupName, grade)
        end
    end
    return false
end)

exports('RemoveGroup', function(playerId, groupName)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.RemoveGroup(groupName)
        end
    end
    return false
end)

-- Permission exports
exports('HasPermission', function(playerId, permission)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.HasPermission(permission)
        end
    end
    return false
end)

exports('AddPermission', function(playerId, permission)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.AddPermission(permission)
        end
    end
    return false
end)

exports('RemovePermission', function(playerId, permission)
    if QBCore then
        local player = QBCore.Functions.GetPlayer(playerId)
        if player then
            return player.Functions.RemovePermission(permission)
        end
    end
    return false
end)

-- Callback exports
exports('CreateCallback', function(name, cb)
    if QBCore then
        QBCore.Functions.CreateCallback(name, cb)
    end
end)

exports('TriggerCallback', function(name, source, cb, ...)
    if QBCore then
        QBCore.Functions.TriggerCallback(name, source, cb, ...)
    end
end)

-- Command exports
exports('AddCommand', function(name, help, group, cb)
    if QBCore then
        QBCore.Commands.Add(name, help, group, cb)
    end
end)

-- Event exports
exports('AddEventHandler', function(eventName, cb)
    if QBCore then
        QBCore.Functions.CreateUseableItem(eventName, cb)
    end
end)

-- Taskbar exports
exports('TaskBar', function(...)
    if QBCore then
        return exports['qb-taskbar']:TaskBar(...)
    end
    return false
end)

-- Target exports
exports('AddTargetModel', function(models, options)
    if QBCore then
        exports['qb-target']:AddTargetModel(models, options)
    end
end)

exports('AddTargetVehicle', function(models, options)
    if QBCore then
        exports['qb-target']:AddTargetVehicle(models, options)
    end
end)

exports('AddTargetBone', function(bones, options)
    if QBCore then
        exports['qb-target']:AddTargetBone(bones, options)
    end
end)

exports('AddTargetEntity', function(entity, options)
    if QBCore then
        exports['qb-target']:AddTargetEntity(entity, options)
    end
end)

-- Text UI exports
exports('ShowTextUI', function(text, ...)
    if QBCore then
        exports['qb-textui']:ShowUI('show', text, ...)
    end
end)

exports('HideTextUI', function()
    if QBCore then
        exports['qb-textui']:HideUI()
    end
end)

-- Progressbar exports
exports('Progressbar', function(...)
    if QBCore then
        return exports['qb-progressbar']:Progressbar(...)
    end
    return false
end)

-- ScreenFade exports
exports('ScreenFadeIn', function(time)
    if QBCore then
        exports['qb-screeneffects']:ScreenFadeIn(time)
    end
end)

exports('ScreenFadeOut', function(time)
    if QBCore then
        exports['qb-screeneffects']:ScreenFadeOut(time)
    end
end)

-- Animation exports
exports('LoadAnimDict', function(dict)
    if QBCore then
        exports['qb-animation']:LoadAnimDict(dict)
    end
end)

exports('PlayAnim', function(dict, anim, flags)
    if QBCore then
        exports['qb-animation']:PlayAnim(dict, anim, flags)
    end
end)

-- Vehicle exports
exports('GetClosestVehicle', function(coords)
    if QBCore then
        return exports['qb-vehicle']:GetClosestVehicle(coords)
    end
    return nil
end)

exports('GetVehicleProperties', function(vehicle)
    if QBCore then
        return exports['qb-vehicle']:GetVehicleProperties(vehicle)
    end
    return {}
end)

exports('SetVehicleProperties', function(vehicle, properties)
    if QBCore then
        exports['qb-vehicle']:SetVehicleProperties(vehicle, properties)
    end
end)

-- Ped exports
exports('GetClosestPed', function(coords, ignoreList)
    if QBCore then
        return exports['qb-ped']:GetClosestPed(coords, ignoreList)
    end
    return nil
end)

exports('IsPedDead', function(ped)
    if QBCore then
        return exports['qb-ped']:IsPedDead(ped)
    end
    return false
end)

-- Utils exports
exports('GetClosestPlayer', function(coords)
    if QBCore then
        return exports['qb-utils']:GetClosestPlayer(coords)
    end
    return nil
end)

exports('GetPlayersInArea', function(coords, radius)
    if QBCore then
        return exports['qb-utils']:GetPlayersInArea(coords, radius)
    end
    return {}
end)

exports('GetClosestObject', function(model, coords)
    if QBCore then
        return exports['qb-utils']:GetClosestObject(model, coords)
    end
    return nil
end)

exports('GetClosestObjectOfType', function(model, coords, radius)
    if QBCore then
        return exports['qb-utils']:GetClosestObjectOfType(model, coords, radius)
    end
    return nil
end)

-- Location exports
exports('GetLocation', function(locationName)
    if QBCore then
        return QBCore.Shared.Locations[locationName]
    end
    return nil
end)

exports('GetLocations', function()
    if QBCore then
        return QBCore.Shared.Locations
    end
    return {}
end)

-- Version check
exports('CheckVersion', function()
    if QBCore then
        return QBCore.Version
    end
    return 'unknown'
end)

-- Debug function
local function debugExport(name)
    print(('QBCore Import: Export "%s" called'):format(name))
end

-- Debug all exports if debug mode is enabled
if GetConvar('qbcore_debug', 'false') == 'true' then
    for exportName, _ in pairs(GetResourceExports('qb-core')) do
        local originalExport = exports['qb-core'][exportName]
        exports[exportName] = function(...)
            debugExport(exportName)
            return originalExport(...)
        end
    end
end