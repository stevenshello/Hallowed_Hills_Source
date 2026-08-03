QBCore = exports['qb-core']:GetCoreObject()

local activeAirdrops = {}
local playerLootCooldowns = {}

-- Function to get random location from config
function GetRandomLocation()
    local locations = Config.SpawnLocations
    return locations[math.random(#locations)]
end

-- Function to get random weapon from loot table
function GetRandomWeapon()
    local weapons = Config.WeaponLoot
    return weapons[math.random(#weapons)]
end

-- Function to spawn airdrop
function SpawnAirdrop()
    local location = GetRandomLocation()
    local weapon = GetRandomWeapon()

    local airdropData = {
        location = location,
        weapon = weapon.weapon,
        ammo = weapon.ammo,
        spawned = os.time(),
        id = math.random(999999)
    }

    activeAirdrops[airdropData.id] = airdropData

    -- Notify all players
    TriggerClientEvent('qb-airdrops:client:SpawnAirdrop', -1, airdropData)

    print('^2[AIRDROPS]^7 Airdrop spawned at ' .. tostring(location) .. ' with weapon: ' .. weapon.weapon)

    -- Auto-cleanup after 30 minutes
    SetTimeout(1800000, function()
        if activeAirdrops[airdropData.id] then
            activeAirdrops[airdropData.id] = nil
            TriggerClientEvent('qb-airdrops:client:RemoveAirdrop', -1, airdropData.id)
            print('^2[AIRDROPS]^7 Airdrop ' .. airdropData.id .. ' auto-removed after timeout')
        end
    end)
end

-- Function to give weapon to player
function GivePlayerWeapon(source, weapon, ammo)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end

    -- Give weapon
    Player.Functions.AddItem(weapon, 1)
    TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items[weapon], 'add')

    -- Give ammo if applicable
    if ammo > 0 then
        local ammoItem = QBCore.Shared.Weapons[weapon]
        if ammoItem and ammoItem.ammo then
            Player.Functions.AddItem('ammo-' .. ammoItem.ammotype, ammo)
            TriggerClientEvent('inventory:client:ItemBox', source, QBCore.Shared.Items['ammo-' .. ammoItem.ammotype], 'add')
        end
    end
end

-- Event when player loots airdrop
QBCore.Functions.CreateCallback('qb-airdrops:server:LootAirdrop', function(source, cb, airdropId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)

    if not Player then
        cb(false)
        return
    end

    -- Check if airdrop exists
    if not activeAirdrops[airdropId] then
        TriggerClientEvent('QBCore:Notify', src, 'Airdrop not found!', 'error')
        cb(false)
        return
    end

    -- Check loot cooldown
    local playerId = tostring(Player.PlayerData.citizenid)
    if playerLootCooldowns[playerId] and (os.time() - playerLootCooldowns[playerId]) < (Config.LootCooldown / 1000) then
        local remaining = math.ceil((Config.LootCooldown / 1000) - (os.time() - playerLootCooldowns[playerId]))
        TriggerClientEvent('QBCore:Notify', src, 'You must wait ' .. remaining .. ' seconds before looting another airdrop!', 'error')
        cb(false)
        return
    end

    -- Set cooldown and give loot
    playerLootCooldowns[playerId] = os.time()
    local airdrop = activeAirdrops[airdropId]

    GivePlayerWeapon(src, airdrop.weapon, airdrop.ammo)
    TriggerClientEvent('QBCore:Notify', src, 'You found ' .. QBCore.Shared.Items[airdrop.weapon].label .. '!', 'success')

    -- Remove airdrop
    activeAirdrops[airdropId] = nil
    TriggerClientEvent('qb-airdrops:client:RemoveAirdrop', -1, airdropId)

    cb(true)
end)

-- Event to manually spawn airdrop
RegisterServerEvent('qb-airdrops:server:SpawnAirdrop')
AddEventHandler('qb-airdrops:server:SpawnAirdrop', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    -- Crime Registration Integration
    -- Theft (Airdrop)
    if Player then
        local playerName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname
        local playerCoords = GetEntityCoords(GetPlayerPed(src))
        
        -- Register the crime with evidence system
        TriggerEvent("crime:server:registerCrime", "theft", playerCoords, "Unknown", playerName)
    end
    
    SpawnAirdrop()
    TriggerClientEvent('QBCore:Notify', -1, Config.AnnouncementMessage, 'success')
end)

-- Start timer-based spawning
CreateThread(function()
    while true do
        -- Warning notification
        local warningTime = Config.WarningTime
        SetTimeout(Config.AirdropInterval - warningTime, function()
            TriggerClientEvent('QBCore:Notify', -1, Config.WarningMessage, 'warning')
        end)

        -- Spawn airdrop
        SetTimeout(Config.AirdropInterval, function()
            SpawnAirdrop()
            TriggerClientEvent('QBCore:Notify', -1, Config.AnnouncementMessage, 'success')
        end)

        Wait(Config.AirdropInterval)
    end
end)

-- Debug command (optional)
QBCore.Commands.Add('spawnairdrop', 'Spawn an airdrop for testing (Admin Only)', {}, false, function(source, args)
    local Player = QBCore.Functions.GetPlayer(source)
    if Player.PlayerData.job.name == 'admin' or Player.PlayerData.job.name == 'god' then
        SpawnAirdrop()
        TriggerClientEvent('QBCore:Notify', source, 'Airdrop spawned!', 'success')
    else
        TriggerClientEvent('QBCore:Notify', source, 'You do not have permission to use this command!', 'error')
    end
end, 'admin')

print('^2[AIRDROPS]^7 QB-Airdrops server loaded successfully!')
