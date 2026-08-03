local QBCore = exports['qb-core']:GetCoreObject()
local EvidenceInteractions = {}
local isPoliceEvidenceViewer = false
local isUVEnabled = false

print("[HH Evidence] client loaded")

local function refreshPoliceEvidenceViewer()
    local playerData = QBCore.Functions.GetPlayerData()
    local jobName = playerData and playerData.job and playerData.job.name or nil
    isPoliceEvidenceViewer = jobName and Config.PoliceJobs[jobName] == true or false

    if not isPoliceEvidenceViewer then
        isUVEnabled = false
    end
end

CreateThread(function()
    Wait(1000)
    refreshPoliceEvidenceViewer()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    refreshPoliceEvidenceViewer()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    isPoliceEvidenceViewer = job and job.name and Config.PoliceJobs[job.name] == true or false
    if not isPoliceEvidenceViewer then
        isUVEnabled = false
    end
end)

RegisterNetEvent('HH-evidence-bags:client:setUVState', function(state)
    isUVEnabled = state == true and isPoliceEvidenceViewer
end)

-- Shots Fired Detection (DISABLED to prevent spam)
-- local lastShot = 0
-- local cooldown = 2000

-- CreateThread(function()
--     while true do
--         Wait(0)

--         if IsPedShooting(PlayerPedId()) then
--             local now = GetGameTimer()
--             if now - lastShot > cooldown then
--                 lastShot = now

--                 -- Get player coordinates and weapon information
--                 local playerCoords = GetEntityCoords(PlayerPedId())
--                 local currentWeapon = GetSelectedPedWeapon(PlayerPedId())
--                 local weaponName = "Unknown Weapon"
                
--                 -- Convert weapon hash to readable name
--                 if currentWeapon ~= `WEAPON_UNARMED` then
--                     if currentWeapon == `WEAPON_PISTOL` then weaponName = "Pistol"
--                     elseif currentWeapon == `WEAPON_COMBATPISTOL` then weaponName = "Combat Pistol"
--                     elseif currentWeapon == `WEAPON_APPISTOL` then weaponName = "AP Pistol"
--                     elseif currentWeapon == `WEAPON_PISTOL50` then weaponName = "Pistol .50"
--                     elseif currentWeapon == `WEAPON_MICROSMG` then weaponName = "Micro SMG"
--                     elseif currentWeapon == `WEAPON_SMG` then weaponName = "SMG"
--                     elseif currentWeapon == `WEAPON_ASSAULTSMG` then weaponName = "Assault SMG"
--                     elseif currentWeapon == `WEAPON_ASSAULTRIFLE` then weaponName = "Assault Rifle"
--                     elseif currentWeapon == `WEAPON_CARBINERIFLE` then weaponName = "Carbine Rifle"
--                     elseif currentWeapon == `WEAPON_ADVANCEDRIFLE` then weaponName = "Advanced Rifle"
--                     elseif currentWeapon == `WEAPON_MG` then weaponName = "MG"
--                     elseif currentWeapon == `WEAPON_COMBATMG` then weaponName = "Combat MG"
--                     elseif currentWeapon == `WEAPON_PUMPSHOTGUN` then weaponName = "Pump Shotgun"
--                     elseif currentWeapon == `WEAPON_SAWNOFFSHOTGUN` then weaponName = "Sawed Off Shotgun"
--                     elseif currentWeapon == `WEAPON_ASSAULTSHOTGUN` then weaponName = "Assault Shotgun"
--                     elseif currentWeapon == `WEAPON_BULLPUPSHOTGUN` then weaponName = "Bullpup Shotgun"
--                     elseif currentWeapon == `WEAPON_STUNGUN` then weaponName = "Stun Gun"
--                     elseif currentWeapon == `WEAPON_SNIPERRIFLE` then weaponName = "Sniper Rifle"
--                     elseif currentWeapon == `WEAPON_HEAVYSNIPER` then weaponName = "Heavy Sniper"
--                     elseif currentWeapon == `WEAPON_REMOTESNIPER` then weaponName = "Remote Sniper"
--                     elseif currentWeapon == `WEAPON_GRENADELAUNCHER` then weaponName = "Grenade Launcher"
--                     elseif currentWeapon == `WEAPON_RPG` then weaponName = "RPG"
--                     elseif currentWeapon == `WEAPON_MINIGUN` then weaponName = "Minigun"
--                     else
--                         weaponName = "Weapon (Hash: " .. currentWeapon .. ")"
--                     end
--                 end

--                 -- Register the crime with evidence system (only evidence bags, no police dispatch)
--                 TriggerServerEvent("hh-crime:server:processCrime", "shots_fired", playerCoords, weaponName, "Unknown Shooter")
--             end
--         end
--     end
-- end)

RegisterNetEvent('hh-crime:client:removeEvidence', function(bagId)
    if EvidenceInteractions[bagId] then
        EvidenceInteractions[bagId].active = false
        EvidenceInteractions[bagId] = nil
        print("[HH Evidence] Evidence interaction removed:", bagId)
    end
end)

RegisterNetEvent('hh-crime:client:dispatchBlip', function(crime, coords)
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, Config.Dispatch.blipSprite)
    SetBlipColour(blip, Config.Dispatch.blipColor)
    SetBlipScale(blip, Config.Dispatch.blipScale)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Crime Reported: "..crime)
    EndTextCommandSetBlipName(blip)
    Wait(Config.Dispatch.blipTime)
    RemoveBlip(blip)
end)

RegisterNetEvent('hh-crime:client:analyzeEvidence', function(data)
    print("Evidence:", json.encode(data))
end)

-- Enhanced evidence bag interaction with debug logging
RegisterNetEvent('HH-evidence-bags:client:spawnEvidenceBag', function(bagId, coords)
    print("[HH Evidence] spawn event received", bagId)
    print("[HH Evidence] Bag ID:", bagId, "Coords:", json.encode(coords))

    print("[HH Evidence] Skipping model creation, using interaction-only system")

    -- Store evidence interaction data instead of object
    EvidenceInteractions[bagId] = {
        coords = coords,
        active = true
    }

    print("[HH Evidence] Evidence interaction registered at:", json.encode(coords))

    -- Start interaction loop for this evidence bag
    CreateThread(function()
        print("[HH Evidence] Starting interaction loop for bag:", bagId)
        
        while EvidenceInteractions[bagId] and EvidenceInteractions[bagId].active do
            local ped = PlayerPedId()
            local pedCoords = GetEntityCoords(ped)
            local dist = #(pedCoords - EvidenceInteractions[bagId].coords)
            local waitMs = 500

            if dist < 2.0 and isPoliceEvidenceViewer and isUVEnabled then
                waitMs = 0
                -- Draw 3D text for interaction prompt
                local bagCoords = EvidenceInteractions[bagId].coords
                DrawText3D(bagCoords.x, bagCoords.y, bagCoords.z + 0.5, '[E] Collect Evidence')

                if IsControlJustPressed(0, 38) then
                    print("[HH Evidence] Player pressed E, collecting evidence...")
                    TriggerServerEvent('hh-crime:server:collectEvidence', bagId)
                    print("[HH Evidence] Evidence collection triggered for bag:", bagId)
                    break
                end
            end

            Wait(waitMs)
        end
        print("[HH Evidence] Interaction loop ended for bag:", bagId)
    end)
end)

-- 3D Text function for interaction prompts
function DrawText3D(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextEntry("STRING")
    SetTextCentre(true)
    AddTextComponentString(text)
    SetDrawOrigin(x, y, z, 0)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

-- NEW: Client-side death event handler for accurate killer detection
AddEventHandler('baseevents:onPlayerDied', function()
    local ped = PlayerPedId()
    local killer = GetPedSourceOfDeath(ped)
    local weapon = GetPedCauseOfDeath(ped)

    local killerServerId = nil

    -- Check if the killer is a player
    if IsEntityAPed(killer) and IsPedAPlayer(killer) then
        killerServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(killer))
    end

    -- Send death report to server with accurate killer information
    TriggerServerEvent("hh-crime:server:deathReport", {
        killer = killerServerId,
        weapon = weapon
    })
end)

-- NEW: Enhanced death detection for homicide resolution (required for proper killer detection)
-- Only creates evidence bags for player-caused deaths, not environmental deaths
AddEventHandler('baseevents:onPlayerDied', function()
    local ped = PlayerPedId()
    local killerPed = GetPedSourceOfDeath(ped)
    local killerServerId = nil

    if killerPed ~= 0 and IsPedAPlayer(killerPed) then
        local killerPlayer = NetworkGetPlayerIndexFromPed(killerPed)
        killerServerId = GetPlayerServerId(killerPlayer)
    end

    local weapon = GetPedCauseOfDeath(ped)
    local coords = GetEntityCoords(ped)

    -- Convert weapon hash to readable name
    local weaponName = "Unknown Weapon"
    if weapon ~= -1569615261 then -- Not fists
        if weapon == -434090503 then weaponName = "Pistol"
        elseif weapon == 1548507267 then weaponName = "Combat Pistol"
        elseif weapon == 1357818789 then weaponName = "AP Pistol"
        elseif weapon == 736523883 then weaponName = "SMG"
        elseif weapon == 3220176749 then weaponName = "Assault SMG"
        elseif weapon == 2210333304 then weaponName = "Assault Rifle"
        elseif weapon == 2937806989 then weaponName = "Carbine Rifle"
        elseif weapon == 3218215474 then weaponName = "Advanced Rifle"
        elseif weapon == 487013001 then weaponName = "Pump Shotgun"
        elseif weapon == 3800352039 then weaponName = "Assault Shotgun"
        elseif weapon == 3342088282 then weaponName = "Sniper Rifle"
        elseif weapon == 205991906 then weaponName = "Heavy Sniper"
        elseif weapon == 2726580491 then weaponName = "RPG"
        elseif weapon == 1305664598 then weaponName = "Grenade Launcher"
        elseif weapon == 1119849093 then weaponName = "Minigun"
        elseif weapon == 911657153 then weaponName = "Stun Gun"
        elseif weapon == 171789620 then weaponName = "Knife"
        elseif weapon == -1716189206 then weaponName = "Melee"
        else weaponName = "Unknown Weapon" end
    end

    print("[HH Evidence] Player died - killer:", killerServerId, "weapon:", weaponName, "coords:", json.encode(coords))

    -- Only create evidence bags for player-caused deaths (homicide), not environmental deaths
    if killerServerId then
        print("[HH Evidence] Player-caused death detected - creating homicide evidence")
        -- Send resolved homicide data to server for evidence creation
        TriggerServerEvent("hh-crime:server:resolvedHomicide", {
            crime = "Murder",
            killer = killerServerId,
            weapon = weaponName,
            coords = coords
        })
    else
        print("[HH Evidence] Environmental/natural death detected - no evidence created")
    end
end)

-- NEW: Client handler for homicide resolution (triggered by server)
RegisterNetEvent('hh-evidence:client:ResolveHomicide', function()
    local victimPed = PlayerPedId()
    local killer = GetPedSourceOfDeath(victimPed)
    local weapon = GetPedCauseOfDeath(victimPed)

    local killerServerId = nil

    if killer ~= 0 and IsPedAPlayer(killer) then
        killerServerId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(killer))
    end

    print("[HH Evidence] Server requested homicide resolution - killer:", killerServerId, "weapon:", weapon)

    TriggerServerEvent('hh-evidence:server:ResolvedHomicide',
        killerServerId,
        weapon,
        GetEntityCoords(victimPed)
    )
end)
