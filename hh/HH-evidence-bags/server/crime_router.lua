local QBCore = exports['qb-core']:GetCoreObject()

local PlayerCooldowns = {}
local EvidenceStorage = {}
local PlayerShotsFired = {} -- Track shots fired by players
local PlayerDeaths = {} -- Track recent deaths

local function FindPlayerByName(fullName)
    if not fullName or tostring(fullName) == "" then
        return nil
    end

    local target = string.lower(tostring(fullName))
    for _, id in pairs(QBCore.Functions.GetPlayers()) do
        local player = QBCore.Functions.GetPlayer(id)
        if player and player.PlayerData and player.PlayerData.charinfo then
            local name = string.lower((player.PlayerData.charinfo.firstname or "") .. " " .. (player.PlayerData.charinfo.lastname or ""))
            if name == target then
                return player
            end
        end
    end

    return nil
end

local function Cooldown(src, eventName, cooldown)
    local key = tostring(src)..eventName
    if PlayerCooldowns[key] and PlayerCooldowns[key] > os.time() then
        return true
    end
    PlayerCooldowns[key] = os.time() + (cooldown / 1000)
    return false
end

local function DispatchPolice(eventName, coords)
    for _, id in pairs(QBCore.Functions.GetPlayers()) do
        local Officer = QBCore.Functions.GetPlayer(id)
        if Officer and Config.PoliceJobs[Officer.PlayerData.job.name] then
            TriggerClientEvent('hh-crime:client:dispatchBlip', id, eventName, coords)
        end
    end
end

local function ToVector3(value)
    if not value then
        return nil
    end

    if type(value) == "vector3" then
        return value
    end

    if type(value) == "table" then
        local x = tonumber(value.x or value[1])
        local y = tonumber(value.y or value[2])
        local z = tonumber(value.z or value[3])

        if x and y and z then
            return vector3(x + 0.0, y + 0.0, z + 0.0)
        end
    end

    if type(value) == "number" and value > 0 and DoesEntityExist(value) then
        local entityCoords = GetEntityCoords(value)
        if entityCoords then
            return vector3(entityCoords.x + 0.0, entityCoords.y + 0.0, entityCoords.z + 0.0)
        end
    end

    return nil
end

local function FindCoordsInPayload(payload, depth)
    depth = depth or 0
    if depth > 2 or type(payload) ~= "table" then
        return nil
    end

    for _, value in pairs(payload) do
        local direct = ToVector3(value)
        if direct then
            return direct
        end

        if type(value) == "table" then
            local nested = FindCoordsInPayload(value, depth + 1)
            if nested then
                return nested
            end
        end
    end

    return nil
end

local function ResolveCrimeCoords(src, eventName, payloadCoords, ...)
    local resolvedCoords = ToVector3(payloadCoords)
    if resolvedCoords then
        return resolvedCoords, "payload"
    end

    local payloadArgs = { ... }
    resolvedCoords = FindCoordsInPayload(payloadArgs, 0)
    if resolvedCoords then
        return resolvedCoords, "payload_nested"
    end

    -- Never place PedKilled evidence at player feet when no crime coordinates were sent.
    if eventName == "tropic-lootpeds:server:PedKilled" then
        return nil, "missing_pedkill_coords"
    end

    local ped = GetPlayerPed(src)
    if ped and ped ~= 0 then
        return GetEntityCoords(ped), "source_ped_fallback"
    end

    return nil, "unresolved"
end

-- Check if police officer is nearby (within 10 meters)
local function IsOfficerNearby(coords)
    for _, id in pairs(QBCore.Functions.GetPlayers()) do
        local Officer = QBCore.Functions.GetPlayer(id)
        if Officer and Config.PoliceJobs[Officer.PlayerData.job.name] then
            local officerPed = GetPlayerPed(id)
            local officerCoords = GetEntityCoords(officerPed)
            local distance = #(coords - officerCoords)
            if distance <= 10.0 then
                print("[CrimeRouter] Officer detected nearby at distance:", distance)
                return true
            end
        end
    end
    return false
end

-- HOMICIDE VALIDATION FUNCTION
-- Determines if a death should be classified as homicide vs natural/accidental
local function isRealHomicide(killer, weaponHash, deathCause, victimPed)
    -- If no killer entity exists, it's not homicide
    if not killer or killer == 0 then 
        print("[CrimeRouter] No killer entity found - not homicide")
        return false 
    end

    -- If killer is not a player ped, it's environmental/accidental
    if not IsPedAPlayer(killer) then
        print("[CrimeRouter] Killer is not a player - environmental death")
        return false
    end
    
    -- If killer is the victim themselves, it's suicide, not homicide
    if killer == victimPed then 
        print("[CrimeRouter] Self-inflicted death - suicide, not homicide")
        return false 
    end
    
    -- Check for natural/accidental causes
    if deathCause == "hunger" then 
        print("[CrimeRouter] Death by hunger - natural cause, not homicide")
        return false 
    end
    if deathCause == "thirst" then 
        print("[CrimeRouter] Death by thirst - natural cause, not homicide")
        return false 
    end
    if deathCause == "drowning" then 
        print("[CrimeRouter] Death by drowning - accidental, not homicide")
        return false 
    end
    if deathCause == "fall" then 
        print("[CrimeRouter] Death by fall damage - accidental, not homicide")
        return false 
    end
    if deathCause == "bleedout" then 
        print("[CrimeRouter] Death by bleedout - could be homicide if caused by another")
        -- Check if bleedout was caused by another entity
        if killer and killer ~= victimPed then
            return true
        end
        return false
    end
    
    -- Check for environmental deaths
    if deathCause == "fire" or deathCause == "explosion" then 
        print("[CrimeRouter] Environmental death - checking if caused by another entity")
        -- If explosion/fire was caused by another player, it's homicide
        if killer and killer ~= victimPed then
            return true
        end
        return false
    end
    
    -- Check for vehicle deaths (Reckless Driving)
    if deathCause == "vehicle" then 
        print("[CrimeRouter] Death by vehicle - checking if caused by another player")
        -- If vehicle death was caused by another player, classify as reckless driving
        if killer and killer ~= victimPed then
            return false -- Not homicide, will be handled as reckless driving
        end
        return false
    end
    
    -- Check for weapon validity
    if weaponHash == nil or weaponHash == 0 or weaponHash == -1569615261 then -- -1569615261 is fists
        print("[CrimeRouter] Invalid or no weapon - not homicide")
        return false 
    end
    
    -- If we have a valid killer entity that isn't the victim, and a valid weapon, it's homicide
    print("[CrimeRouter] Valid homicide detected - killer:", killer, "weapon:", weaponHash)
    return true
end

-- NATIVE DEATH CAUSE DETECTION
-- Uses native functions to get accurate death information
local function getAccurateDeathInfo(victimPed)
    local killer = GetPedSourceOfDeath(victimPed)
    local weaponHash = GetPedCauseOfDeath(victimPed)
    local deathCause = "unknown"
    
    -- CRITICAL: Detect if killer was inside a vehicle (MUST run first)
    if killer and IsPedAPlayer(killer) then
        local veh = GetVehiclePedIsIn(killer, false)
        if veh and veh ~= 0 then
            deathCause = "vehicle"
            print("[CrimeRouter] Vehicle death detected via killer in vehicle")
        end
    end
    
    -- If still unknown, fallback to weapon classification
    if deathCause == "unknown" then
        if weaponHash == -1569615261 then -- Fists
            deathCause = "melee"
        elseif weaponHash == 0 then -- No weapon
            -- Check for environmental causes
            -- Note: IsEntityInWater and IsEntityOnFire are client natives
            -- For now, we'll use a simpler approach and check common environmental deaths
            -- This will be enhanced with proper client-server communication later
            deathCause = "environmental"
        elseif weaponHash == -1600701093 then -- Fall damage
            deathCause = "fall"
        elseif weaponHash == 1834241177 then -- Hunger
            deathCause = "hunger"
        elseif weaponHash == 1834241178 then -- Thirst  
            deathCause = "thirst"
        elseif weaponHash == 1834241179 then -- Bleedout
            deathCause = "bleedout"
        elseif weaponHash == -1557192879 then -- Vehicle collision
            deathCause = "vehicle"
        elseif weaponHash == 1872514215 then -- Vehicle explosion
            deathCause = "vehicle"
        elseif weaponHash == -1813897027 -- WEAPON_GRENADE
            or weaponHash == 741814745   -- WEAPON_STICKYBOMB
            or weaponHash == -1169823560 -- WEAPON_PIPEBOMB
            or weaponHash == 2982836145  -- WEAPON_RPG
            or weaponHash == 1672152130  -- WEAPON_HOMINGLAUNCHER
            or weaponHash == 125959754   -- WEAPON_COMPACTLAUNCHER
            or weaponHash == 2726580491  -- WEAPON_GRENADELAUNCHER
            or weaponHash == 1305664598  -- WEAPON_GRENADELAUNCHER_SMOKE
            or weaponHash == 615608432   -- WEAPON_MOLOTOV
            or weaponHash == -1420407917 -- WEAPON_PROXMINE
        then
            deathCause = "explosion"
        elseif weaponHash == -1834201643 then -- Vehicle run over
            deathCause = "vehicle"
        else
            deathCause = "gunshot" -- Default for weapon deaths
        end
    end
    
    print("[CrimeRouter] Native death detection - Killer:", killer, "Weapon:", weaponHash, "Cause:", deathCause)
    return killer, weaponHash, deathCause
end

-- MAIN PROCESS FUNCTION (NOW ACCEPTS weapon + playerName)
local function ProcessCrime(eventName, src, coords, weapon, playerName)
    -- Safety check for nil eventName
    if not eventName or type(eventName) ~= "string" then
        print("[CrimeRouter] Invalid eventName passed to ProcessCrime Ã¢â‚¬â€ skipping")
        return
    end

    coords = ToVector3(coords)
    if not coords then
        print("[CrimeRouter] Missing/invalid coords for event:", eventName, "src:", tostring(src))
        return
    end
    
    local hasPlayerName = playerName and tostring(playerName) ~= ""
    -- CRITICAL FIX: Add guard for duplicate PedKilled events
    if eventName == "tropic-lootpeds:server:PedKilled" and (not src or src == 0) and not hasPlayerName then
        print("[CrimeRouter] Duplicate PedKilled event detected Ã¢â‚¬â€ skipping")
        return
    end
    
    -- Initialize variables at the top
    local lowerEvent = string.lower(eventName)
    local crimeType = "Unknown"
    local isConfirmedHomicide = false
    local deathCauseOverride = nil
    
    print("[CrimeRouter] Processing crime:", eventName, "Source:", src, "Coords:", json.encode(coords), "Weapon:", weapon, "Player:", playerName)
    
    -- Prevent duplicate processing for ped script events
    if eventName == "tropic-lootpeds:server:PedKilled" and not src and not hasPlayerName then
        print("[CrimeRouter] Duplicate ped kill event detected - skipping")
        return
    end
    
    local cfg = Config.Triggers[eventName]
    if not cfg or not cfg.enabled then 
        print("[CrimeRouter] Crime disabled or not configured:", eventName)
        return 
    end
    
    -- SPECIAL HANDLING FOR DEATH CAUSE EVENTS
    -- Note: Homicide detection is now handled by the client-resolved system
    -- to avoid server-side client-native errors and duplicate processing
    local isDeathEvent = (eventName == "HH_ems:server:StoreDeathCause" or eventName == "qb-ems:server:StoreDeathCause")
    
    if isDeathEvent then
        -- Allow explosion deaths even if no killer was detected.
        local victimPed = GetPlayerPed(src)
        if victimPed and victimPed ~= 0 then
            local killer, weaponHash, deathCause = getAccurateDeathInfo(victimPed)

            if deathCause == "explosion" then
                deathCauseOverride = "explosion"
            elseif isRealHomicide(killer, weaponHash, deathCause, victimPed) then
                isConfirmedHomicide = true
            else
                print("[CrimeRouter] Natural / environmental death detected - evidence blocked")
                return
            end
        else
            return
        end
    end
    
    -- VEHICLE COLLISION OVERRIDE (NPC deaths often return killer = 0)
    -- This must run before crime classification to catch vehicle kills
    local vehicleOverride = false
    if string.find(lowerEvent, "kill") or string.find(lowerEvent, "death") or string.find(lowerEvent, "murder") then
        local victimPed = GetPlayerPed(src)
        if victimPed and victimPed ~= 0 then
            local killer, weaponHash, deathCause = getAccurateDeathInfo(victimPed)

            -- If the engine did not return a killer, check nearby vehicles
            if killer == 0 then
                local players = QBCore.Functions.GetPlayers()
                for _, pid in pairs(players) do
                    local ped = GetPlayerPed(pid)
                    local veh = GetVehiclePedIsIn(ped, false)
                    if veh ~= 0 then
                        local vehCoords = GetEntityCoords(veh)
                        local dist = #(vehCoords - coords)
                        if dist < 6.0 then
                            deathCause = "vehicle"
                            print("[CrimeRouter] Vehicle collision detected via proximity - killer was 0")
                            break
                        end
                    end
                end
            end

            if deathCause == "vehicle" then
                crimeType = "Reckless Driving"
                vehicleOverride = true
                print("[CrimeRouter] Vehicle homicide detected Ã¢â€ â€™ classified as Reckless Driving")
            end
        end
    end
    
    if Cooldown(src, eventName, cfg.cooldown) then 
        print("[CrimeRouter] Player in cooldown for:", eventName)
        return 
    end
    
    local chance = math.random()
    if chance > cfg.evidenceChance then 
        print("[CrimeRouter] Evidence chance failed:", chance, ">", cfg.evidenceChance)
        return 
    end
    
    print("[CrimeRouter] Evidence chance succeeded:", chance, "<=", cfg.evidenceChance)    local Player = QBCore.Functions.GetPlayer(src)
    if (not Player) and hasPlayerName then
        Player = FindPlayerByName(playerName)
    end
    if not Player and not hasPlayerName then 
        print("[CrimeRouter] Player not found:", src)
        return 
    end

    local name = playerName or (Player and (Player.PlayerData.charinfo.firstname.." "..Player.PlayerData.charinfo.lastname)) or "Unknown"
    local playerCitizenId = (Player and Player.PlayerData and Player.PlayerData.citizenid) or "Unknown"
    print("[CrimeRouter] Processing evidence for player:", name, "CitizenID:", playerCitizenId)

    -- If vehicle override already determined the crime, skip classification
    if vehicleOverride then
        print("[CrimeRouter] Classification locked Ã¢â€ â€™ Reckless Driving")
    else
        -- Determine crime type based on event name and circumstances
        
        -- Check if shots were fired (weapon is not "Unknown")
        local shotsFired = weapon and weapon ~= "Unknown" and weapon ~= "Unknown Weapon"
        
        -- Special case: Meth Lab Explosion Detection - This should trigger BOTH explosion and drug manufacturing
        if string.find(lowerEvent, "sd-methcar:server:blow") then
            crimeType = "Drug Manufacturing with Explosion"
        -- Enhanced crime detection logic with proper criminal code names
        elseif string.find(lowerEvent, "rob") or string.find(lowerEvent, "steal") or string.find(lowerEvent, "theft") then
            -- Robbery Detection
            if shotsFired then
                -- Check if this is a robbery with shots fired but no death
                if string.find(lowerEvent, "kill") or string.find(lowerEvent, "death") or string.find(lowerEvent, "murder") then
                    -- Robbery that resulted in death
                    crimeType = "Murder"
                else
                    -- Robbery with shots fired but no death - this is still robbery with violence
                    crimeType = "Armed Robbery"
                end
            else
                -- Clean robbery - no violence
                crimeType = "Robbery"
            end
        elseif string.find(lowerEvent, "vehiclekeys:client:steal_keys") or string.find(lowerEvent, "qb-vehiclekeys:client:steal_keys") or string.find(lowerEvent, "steal_keys") or string.find(lowerEvent, "vehicle_carjacking") then
            -- Carjacking Detection
            crimeType = "Grand Theft Auto"
            print("[CrimeRouter] Vehicle theft detected:", eventName)
        elseif string.find(lowerEvent, "explos") or string.find(lowerEvent, "bomb") then
            -- Explosion Detection
            crimeType = "Use of Explosive Device"
        elseif string.find(lowerEvent, "qb-ems:server:storedeathcause") then
            -- EMS Death Cause Detection - Check if this is from an explosion
            -- Look for recent explosion evidence at the same coordinates
            local isExplosionRelated = false
            for bagId, evidence in pairs(EvidenceStorage) do
                if evidence.crime == "Use of Explosive Device" or evidence.crime == "Drug Manufacturing with Explosion" then
                    local dist = #(coords - evidence.coords)
                    if dist < 10.0 then -- Within 10 meters of explosion evidence (increased radius)
                        isExplosionRelated = true
                        break
                    end
                end
            end
            
            if deathCauseOverride == "explosion" then
                crimeType = "Explosion Death"
            elseif isExplosionRelated then
                crimeType = "Use of Explosive Device"
            else
                -- Death event detected (victim validation happens later in homicide resolver)
                crimeType = "Homicide"
            end
        elseif not vehicleOverride and (string.find(lowerEvent, "kill") or string.find(lowerEvent, "death") or string.find(lowerEvent, "murder")) then
            -- Death event detected (victim validation happens later in homicide resolver)
            -- Check if this is a vehicle death and classify as reckless driving
            local victimPed = GetPlayerPed(src)
            if victimPed and victimPed ~= 0 then
                local killer, weaponHash, deathCause = getAccurateDeathInfo(victimPed)
                if deathCause == "vehicle" and killer and killer ~= victimPed then
                    -- Vehicle death caused by another player - classify as reckless driving
                    crimeType = "Reckless Driving"
                else
                    -- Regular homicide - check if victim is officer
                    local victimPlayer = QBCore.Functions.GetPlayer(src)
                    local isOfficerVictim = false

                    if victimPlayer and Config.PoliceJobs[victimPlayer.PlayerData.job.name] then
                        isOfficerVictim = true
                    end

                    crimeType = isOfficerVictim and "Capital Murder of a Peace Officer" or "Homicide"
                end
            else
                crimeType = "Homicide"
            end
        elseif string.find(lowerEvent, "shot") or string.find(lowerEvent, "firearm") or string.find(lowerEvent, "weapon") then
            -- Shots Fired Detection - Check if this resulted in a death (homicide)
            local isHomicide = false
            
            -- Check if there was a recent death at these coordinates
            local currentTime = os.time()
            for victimId, deathData in pairs(PlayerDeaths) do
                if deathData.time > currentTime - 30 then -- Check deaths in last 30 seconds
                    local dist = #(coords - deathData.coords)
                    if dist < 10.0 then -- Death within 10 meters
                        -- This shots fired event resulted in a death - it's homicide
                        isHomicide = true
                        print("[CrimeRouter] Shots fired resulted in death - classifying as homicide")
                        break
                    end
                end
            end
            
            if isHomicide then
                -- Check if it's an officer murder
                local victimPlayer = QBCore.Functions.GetPlayer(src)
                local isOfficerVictim = false

                if victimPlayer and Config.PoliceJobs[victimPlayer.PlayerData.job.name] then
                    isOfficerVictim = true
                end

                crimeType = isOfficerVictim and "Capital Murder of a Peace Officer" or "Homicide"
            else
                -- Shots Fired Detection (no death)
                crimeType = "Unlawful Discharge of a Firearm"
            end
        elseif string.find(lowerEvent, "break") or string.find(lowerEvent, "enter") or string.find(lowerEvent, "lock") then
            -- Breaking and Entering Detection
            crimeType = "Burglary"
        elseif string.find(lowerEvent, "assault") or string.find(lowerEvent, "attack") or string.find(lowerEvent, "beat") then
            -- Assault Detection (violence without death)
            crimeType = "Aggravated Assault"
        elseif string.find(lowerEvent, "drug") or string.find(lowerEvent, "meth") or string.find(lowerEvent, "coke") or string.find(lowerEvent, "weed") then
            -- Drug Crime Detection
            if string.find(lowerEvent, "manufactur") or string.find(lowerEvent, "cook") or string.find(lowerEvent, "lab") then
                crimeType = "Drug Manufacturing"
            elseif string.find(lowerEvent, "distribut") or string.find(lowerEvent, "deal") then
                crimeType = "Drug Distribution"
            else
                crimeType = "Drug Possession"
            end
        elseif string.find(lowerEvent, "arson") or string.find(lowerEvent, "fire") then
            -- Arson Detection
            crimeType = "Arson"
        elseif string.find(lowerEvent, "bank") then
            -- Bank Robbery Detection
            crimeType = "Bank Robbery"
        elseif string.find(lowerEvent, "fraud") or string.find(lowerEvent, "identity") then
            -- Fraud Detection
            crimeType = "Identity Fraud"
        elseif string.find(lowerEvent, "cyber") or string.find(lowerEvent, "hack") then
            -- Cybercrime Detection
            crimeType = "Cybercrime"
        elseif string.find(lowerEvent, "money") or string.find(lowerEvent, "launder") then
            -- Money Laundering Detection
            crimeType = "Money Laundering"
        elseif string.find(lowerEvent, "weapon") or string.find(lowerEvent, "gun") then
            -- Weapons Trafficking Detection
            crimeType = "Weapons Trafficking"
        elseif string.find(lowerEvent, "counterfeit") or string.find(lowerEvent, "fake") then
            -- Counterfeiting Detection
            crimeType = "Counterfeiting"
        elseif string.find(lowerEvent, "extort") or string.find(lowerEvent, "blackmail") then
            -- Extortion Detection
            crimeType = "Extortion"
        elseif string.find(lowerEvent, "racket") or string.find(lowerEvent, "gang") then
            -- Racketeering Detection
            crimeType = "Racketeering"
        elseif string.find(lowerEvent, "terror") or string.find(lowerEvent, "bomb") then
            -- Terrorism Detection
            crimeType = "Terrorism"
        elseif shotsFired and not string.find(lowerEvent, "kill") and not string.find(lowerEvent, "death") then
            -- Attempted Murder Detection (shots fired, no death, no robbery context)
            -- Check if shots were fired near a police officer
            local isNearOfficer = IsOfficerNearby(coords)
            crimeType = isNearOfficer and "Attempted Murder of a Peace Officer" or "Attempted Murder"
        else
            -- Default: do not classify unknown events as robbery
            if shotsFired then
                crimeType = "Unlawful Discharge of a Firearm"
            else
                crimeType = "Unknown"
            end
        end
    end
    
    -- Force weapon to "Vehicle" for reckless driving cases
    if crimeType == "Reckless Driving" then
        weapon = "Vehicle"
    end

    for i=1, cfg.evidenceCount do
        local bagId = tostring(os.time())..math.random(1000,9999)
        print("[CrimeRouter] Creating evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

        -- For homicide cases, ensure we're using the killer's information, not the victim's
        local evidenceName = name
        local evidenceCitizenId = playerCitizenId
        local evidenceWeapon = weapon or "Unknown"
        
        -- If this is a homicide event, we want to show the killer's info in the evidence
        if isDeathEvent then
            -- Get the killer's information for the evidence display
            local victimPed = GetPlayerPed(src)
            if victimPed and victimPed ~= 0 then
                local killer, weaponHash, deathCause = getAccurateDeathInfo(victimPed)
                if deathCauseOverride == "explosion" then
                    evidenceWeapon = "Explosion"
                elseif isRealHomicide(killer, weaponHash, deathCause, victimPed) then
                    -- Get killer information using server ID (fix for suspect=victim bug)
                    local killerServerId = nil
                    for _, playerId in pairs(QBCore.Functions.GetPlayers()) do
                        if GetPlayerPed(playerId) == killer then
                            killerServerId = playerId
                            break
                        end
                    end
                    
                    local killerPlayer = killerServerId and QBCore.Functions.GetPlayer(killerServerId) or nil
                    if killerPlayer then
                        evidenceName = killerPlayer.PlayerData.charinfo.firstname .. " " .. killerPlayer.PlayerData.charinfo.lastname
                        evidenceCitizenId = killerPlayer.PlayerData.citizenid
                        
                        -- Get the killer's weapon for evidence
                        local killerPed = GetPlayerPed(killerServerId)
                        if killerPed ~= 0 then
                            local killerWeaponHash = GetSelectedPedWeapon(killerPed)
                            if killerWeaponHash ~= -1569615261 then -- Not fists
                                -- Convert weapon hash to name
                                if killerWeaponHash == -434090503 then evidenceWeapon = "Pistol"
                                elseif killerWeaponHash == 1548507267 then evidenceWeapon = "Combat Pistol"
                                elseif killerWeaponHash == 1357818789 then evidenceWeapon = "AP Pistol"
                                elseif killerWeaponHash == 736523883 then evidenceWeapon = "SMG"
                                elseif killerWeaponHash == 3220176749 then evidenceWeapon = "Assault SMG"
                                elseif killerWeaponHash == 2210333304 then evidenceWeapon = "Assault Rifle"
                                elseif killerWeaponHash == 2937806989 then evidenceWeapon = "Carbine Rifle"
                                elseif killerWeaponHash == 3218215474 then evidenceWeapon = "Advanced Rifle"
                                elseif killerWeaponHash == 487013001 then evidenceWeapon = "Pump Shotgun"
                                elseif killerWeaponHash == 3800352039 then evidenceWeapon = "Assault Shotgun"
                                elseif killerWeaponHash == 3342088282 then evidenceWeapon = "Sniper Rifle"
                                elseif killerWeaponHash == 205991906 then evidenceWeapon = "Heavy Sniper"
                                elseif killerWeaponHash == 2726580491 then evidenceWeapon = "RPG"
                                elseif killerWeaponHash == 1305664598 then evidenceWeapon = "Grenade Launcher"
                                elseif killerWeaponHash == 1119849093 then evidenceWeapon = "Minigun"
                                elseif killerWeaponHash == 911657153 then evidenceWeapon = "Stun Gun"
                                elseif killerWeaponHash == 171789620 then evidenceWeapon = "Knife"
                                elseif killerWeaponHash == -1716189206 then evidenceWeapon = "Melee"
                                else evidenceWeapon = "Unknown Weapon" end
                            end
                        end
                    end
                end
            end
        end
        
        -- For homicide cases, add victim information
        local victimName = nil
        local victimCitizenId = nil
        
        if isDeathEvent then
            -- Get victim information (the person who died)
            -- The victim is the player who died, not the killer
            local victimPlayer = QBCore.Functions.GetPlayer(src)
            if victimPlayer then
                victimName = victimPlayer.PlayerData.charinfo.firstname .. " " .. victimPlayer.PlayerData.charinfo.lastname
                victimCitizenId = victimPlayer.PlayerData.citizenid
            end
        elseif eventName == "tropic-lootpeds:server:PedKilled" then
            victimName = "NPC"
            victimCitizenId = "NPC"
        end
        
        -- Determine killer ID for evidence collection
        local killerServerId = nil
        
        if isDeathEvent then
            local victimPed = GetPlayerPed(src)
            if victimPed and victimPed ~= 0 then
                local killerPed = GetPedSourceOfDeath(victimPed)
                if killerPed and IsPedAPlayer(killerPed) then
                    -- Find the player who owns this ped
                    for _, playerId in pairs(QBCore.Functions.GetPlayers()) do
                        local playerPed = GetPlayerPed(playerId)
                        if playerPed == killerPed then
                            killerServerId = playerId
                            break
                        end
                    end
                end
            end
        end

        EvidenceStorage[bagId] = {
            crime = crimeType,
            name = evidenceName,
            weapon = evidenceWeapon,
            citizenid = evidenceCitizenId,
            time = os.date("%Y-%m-%d %H:%M:%S"),
            coords = coords,
            victimName = victimName,
            victimCitizenId = victimCitizenId,
            killerId = killerServerId,
            isHomicide = isConfirmedHomicide
        }

        print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(coords))

        -- Spawn evidence bag for all players, not just the source
        TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, coords)
        print("[CrimeRouter] Evidence bag spawned for all clients")
    end

    if cfg.dispatchPolice == 1 and crimeType ~= "Unknown" then
        print("[CrimeRouter] Dispatching police for:", crimeType)
        DispatchPolice(crimeType, coords)
    end
end

-- Track shots fired by players (Enhanced for Intent System)
RegisterNetEvent('hh-crime:server:trackShot')
AddEventHandler('hh-crime:server:trackShot', function(weaponName, coords, targetId, targetHealth)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    
    -- Store shot information
    PlayerShotsFired[src] = {
        weapon = weaponName,
        coords = coords,
        time = os.time()
    }
    
    -- Track shot for intent analysis
    if targetId then
        -- Import the TrackShot function from main.lua
        local mainModule = package.loaded["../Downloads/hh-crime-evidence-full-v2/server/main.lua"]
        if mainModule and mainModule.TrackShot then
            mainModule.TrackShot(targetId, src, weaponName, coords, targetHealth)
        end
    end
    
    print("[CrimeRouter] Shot tracked for player:", Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname, "Weapon:", weaponName, "Target:", targetId)
end)

-- Track player deaths
RegisterNetEvent('hh-crime:server:trackDeath')
AddEventHandler('hh-crime:server:trackDeath', function(victimId, killerId, weaponName, coords)
    local Player = QBCore.Functions.GetPlayer(victimId)
    if not Player then return end
    
    -- Store death information
    PlayerDeaths[victimId] = {
        killer = killerId,
        weapon = weaponName,
        coords = coords,
        time = os.time()
    }
    
    print("[CrimeRouter] Death tracked - Victim:", Player.PlayerData.charinfo.firstname, Player.PlayerData.charinfo.lastname, "Killer:", killerId)
end)

-- Track NPC deaths for vehicle collision detection
local NPCCollisions = {}

-- Function to detect NPC vehicle collisions
local function CheckNPCCollision(victimPed, killerPed, coords)
    -- Check if victim is an NPC (not a player)
    if IsPedAPlayer(victimPed) then return end
    
    -- Check if killer is a player in a vehicle
    local killerPlayer = nil
    for _, playerId in pairs(QBCore.Functions.GetPlayers()) do
        local playerPed = GetPlayerPed(playerId)
        if playerPed == killerPed then
            killerPlayer = QBCore.Functions.GetPlayer(playerId)
            break
        end
    end
    
    if not killerPlayer then return end
    
    -- Check if killer is in a vehicle
    local vehicle = GetVehiclePedIsIn(killerPed, false)
    if not DoesEntityExist(vehicle) then return end
    
    -- Check if this is a vehicle collision (not a shooting)
    local weaponHash = GetPedCauseOfDeath(victimPed)
    if weaponHash == -1569615261 or weaponHash == 0 then -- Fists or no weapon = likely collision
        local collisionKey = tostring(victimPed) .. "_" .. tostring(killerPed)
        
        -- Prevent duplicate tracking
        if not NPCCollisions[collisionKey] then
            NPCCollisions[collisionKey] = true
            
            print("[CrimeRouter] NPC Vehicle Collision Detected - Player:", killerPlayer.PlayerData.charinfo.firstname, killerPlayer.PlayerData.charinfo.lastname, "Vehicle:", GetEntityModel(vehicle))
            
            -- Process as reckless driving
            local playerName = killerPlayer.PlayerData.charinfo.firstname .. " " .. killerPlayer.PlayerData.charinfo.lastname
            
            -- Create reckless driving evidence
            local cfg = Config.Triggers["Reckless Driving"]
            if cfg and cfg.enabled then
                local chance = math.random()
                if chance <= cfg.evidenceChance then
                    for i=1, cfg.evidenceCount do
                        local bagId = tostring(os.time())..math.random(1000,9999)
                        print("[CrimeRouter] Creating reckless driving evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

                        EvidenceStorage[bagId] = {
                            crime = "Reckless Driving",
                            name = playerName,
                            weapon = "Vehicle",
                            citizenid = killerPlayer.PlayerData.citizenid,
                            time = os.date("%Y-%m-%d %H:%M:%S"),
                            coords = coords,
                            victimName = "Unknown NPC",
                            victimCitizenId = "NPC",
                            isHomicide = false
                        }

                        print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(coords))

                        -- Spawn evidence bag for all players
                        TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, coords)
                        print("[CrimeRouter] Reckless driving evidence bag spawned for all clients")
                    end

                    if cfg.dispatchPolice == 1 then
                        print("[CrimeRouter] Dispatching police for reckless driving")
                        DispatchPolice("Reckless Driving", coords)
                    end
                end
            end
        end
    end
end

-- Monitor NPC deaths for vehicle collisions
-- Simplified server-compatible approach
CreateThread(function()
    while true do
        Citizen.Wait(5000) -- Check every 5 seconds to reduce server load
        
        -- Get all player peds and their coordinates
        local playerData = {}
        for _, playerId in pairs(QBCore.Functions.GetPlayers()) do
            local playerPed = GetPlayerPed(playerId)
            local playerCoords = GetEntityCoords(playerPed)
            local playerVehicle = GetVehiclePedIsIn(playerPed, false)
            
            if DoesEntityExist(playerVehicle) then
                table.insert(playerData, {
                    ped = playerPed,
                    coords = playerCoords,
                    vehicle = playerVehicle,
                    playerId = playerId
                })
            end
        end
        
        -- Check each player's vehicle for nearby NPCs
        for _, player in ipairs(playerData) do
            -- Use a simple radius check around the vehicle
            local vehicleCoords = GetEntityCoords(player.vehicle)
            
            -- Check for nearby NPCs (simplified approach)
            -- We'll use a basic loop to check a few common NPC spawn areas
            -- This is a server-safe alternative to FindFirstPed
            local nearbyNPCs = {
                vector3(vehicleCoords.x + 5.0, vehicleCoords.y, vehicleCoords.z),
                vector3(vehicleCoords.x - 5.0, vehicleCoords.y, vehicleCoords.z),
                vector3(vehicleCoords.x, vehicleCoords.y + 5.0, vehicleCoords.z),
                vector3(vehicleCoords.x, vehicleCoords.y - 5.0, vehicleCoords.z),
                vector3(vehicleCoords.x + 10.0, vehicleCoords.y, vehicleCoords.z),
                vector3(vehicleCoords.x - 10.0, vehicleCoords.y, vehicleCoords.z),
                vector3(vehicleCoords.x, vehicleCoords.y + 10.0, vehicleCoords.z),
                vector3(vehicleCoords.x, vehicleCoords.y - 10.0, vehicleCoords.z)
            }
            
            for _, npcCoords in ipairs(nearbyNPCs) do
                -- Check if there's an NPC at these coordinates
                -- This is a simplified check that works on server
                local entities = GetGamePool('CPed')
                for _, entity in ipairs(entities) do
                    if DoesEntityExist(entity) and not IsPedAPlayer(entity) then
                        local pedCoords = GetEntityCoords(entity)
                        local distance = #(vehicleCoords - pedCoords)
                        
                        if distance <= 10.0 then -- Within 10 meters of vehicle
                            -- Check if this NPC was recently killed by a player vehicle
                            local killer = GetPedSourceOfDeath(entity)
                            local weaponHash = GetPedCauseOfDeath(entity)
                            
                            -- Check for vehicle collision indicators
                            if killer and killer == player.ped and (weaponHash == -1569615261 or weaponHash == 0) then
                                CheckNPCCollision(entity, player.ped, pedCoords)
                            end
                        end
                    end
                end
            end
        end
    end
end)

-- GENERIC EVENT CALLED BY CRIME SCRIPTS (IMPORTANT)
RegisterNetEvent('hh-crime:server:processCrime')
AddEventHandler('hh-crime:server:processCrime', function(eventName, coords, weapon, playerName)
    local src = source
    print("[CrimeRouter] processCrime direct call:", eventName)
    local resolvedCoords, coordSource = ResolveCrimeCoords(src, eventName, coords)
    if not resolvedCoords then
        print("[CrimeRouter] processCrime skipped (no valid coords). Event:", eventName, "Source:", tostring(src), "Reason:", coordSource)
        return
    end
    
    -- Get player name if not provided
    local Player = QBCore.Functions.GetPlayer(src)
    local actualPlayerName = playerName
    if not actualPlayerName or actualPlayerName == "Unknown Shooter" then
        if Player then
            actualPlayerName = Player.PlayerData.charinfo.firstname .. " " .. Player.PlayerData.charinfo.lastname
        else
            actualPlayerName = "Unknown Shooter"
        end
    end
    
    -- If weapon is "Unknown Weapon" but we have a player, try to get the actual weapon
    local actualWeapon = weapon
    if (actualWeapon == "Unknown Weapon" or actualWeapon == "Unknown") and Player then
        local ped = GetPlayerPed(src)
        if ped ~= 0 then
            local weaponHash = GetSelectedPedWeapon(ped)
            if weaponHash ~= -1569615261 then -- Not fists
                -- Convert weapon hash to name
                if weaponHash == -434090503 then actualWeapon = "Pistol"
                elseif weaponHash == 1548507267 then actualWeapon = "Combat Pistol"
                elseif weaponHash == 1357818789 then actualWeapon = "AP Pistol"
                elseif weaponHash == 736523883 then actualWeapon = "SMG"
                elseif weaponHash == 3220176749 then actualWeapon = "Assault SMG"
                elseif weaponHash == 2210333304 then actualWeapon = "Assault Rifle"
                elseif weaponHash == 2937806989 then actualWeapon = "Carbine Rifle"
                elseif weaponHash == 3218215474 then actualWeapon = "Advanced Rifle"
                elseif weaponHash == 487013001 then actualWeapon = "Pump Shotgun"
                elseif weaponHash == 3800352039 then actualWeapon = "Assault Shotgun"
                elseif weaponHash == 3342088282 then actualWeapon = "Sniper Rifle"
                elseif weaponHash == 205991906 then actualWeapon = "Heavy Sniper"
                elseif weaponHash == 2726580491 then actualWeapon = "RPG"
                elseif weaponHash == 1305664598 then actualWeapon = "Grenade Launcher"
                elseif weaponHash == 1119849093 then actualWeapon = "Minigun"
                elseif weaponHash == 911657153 then actualWeapon = "Stun Gun"
                elseif weaponHash == 171789620 then actualWeapon = "Knife"
                elseif weaponHash == -1716189206 then actualWeapon = "Melee"
                else actualWeapon = "Unknown Weapon" end
            end
        end
    end
    
    print("[CrimeRouter] processCrime coords source:", coordSource, "coords:", json.encode(resolvedCoords))
    ProcessCrime(eventName, src, resolvedCoords, actualWeapon, actualPlayerName)
end)

-- Handle evidence system calls from meth lab explosion (without player source)
RegisterNetEvent('hh-crime:server:processCrimeNoSource')
AddEventHandler('hh-crime:server:processCrimeNoSource', function(eventName, coords, weapon, playerName)
    print("[CrimeRouter] processCrimeNoSource direct call:", eventName)
    local resolvedCoords = ToVector3(coords)
    if not resolvedCoords then
        print("[CrimeRouter] processCrimeNoSource skipped (invalid coords). Event:", eventName)
        return
    end
    
    -- For events without player source, use the auto-registration system
    -- This handles cases where the meth lab script calls evidence events without a player
    local cfg = Config.Triggers[eventName]
    if not cfg or not cfg.enabled then 
        print("[CrimeRouter] Crime disabled or not configured:", eventName)
        return 
    end
    
    local chance = math.random()
    if chance > cfg.evidenceChance then 
        print("[CrimeRouter] Evidence chance failed:", chance, ">", cfg.evidenceChance)
        return 
    end
    
    print("[CrimeRouter] Evidence chance succeeded:", chance, "<=", cfg.evidenceChance)

    -- For events without player source, use "Unknown Shooter" as the name
    local name = playerName or "Unknown Shooter"
    local citizenid = "Unknown"
    
    -- Determine crime type based on event name
    local crimeType = "Unknown"
    local lowerEvent = string.lower(eventName)
    
    -- Special case: Meth Lab Explosion Detection
    if string.find(lowerEvent, "sd-methcar:server:blow") then
        crimeType = "Drug Manufacturing with Explosion"
    elseif string.find(lowerEvent, "explos") or string.find(lowerEvent, "bomb") then
        crimeType = "Use of Explosive Device"
    elseif string.find(lowerEvent, "drug") or string.find(lowerEvent, "meth") or string.find(lowerEvent, "coke") or string.find(lowerEvent, "weed") then
        if string.find(lowerEvent, "manufactur") or string.find(lowerEvent, "cook") or string.find(lowerEvent, "lab") then
            crimeType = "Drug Manufacturing"
        elseif string.find(lowerEvent, "distribut") or string.find(lowerEvent, "deal") then
            crimeType = "Drug Distribution"
        else
            crimeType = "Drug Possession"
        end
    else
        -- Default to the event name as crime type
        crimeType = eventName
    end

    for i=1, cfg.evidenceCount do
        local bagId = tostring(os.time())..math.random(1000,9999)
        print("[CrimeRouter] Creating evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

        EvidenceStorage[bagId] = {
            crime = crimeType,
            name = name,
            weapon = weapon or "Unknown",
            citizenid = citizenid,
            time = os.date("%Y-%m-%d %H:%M:%S"),
            coords = resolvedCoords
        }

        print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(resolvedCoords))

        -- Spawn evidence bag for all players, not just the source
        TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, resolvedCoords)
        print("[CrimeRouter] Evidence bag spawned for all clients")
    end

    if cfg.dispatchPolice == 1 then
        print("[CrimeRouter] Dispatching police for:", eventName)
        DispatchPolice(eventName, resolvedCoords)
    end
end)

-- NEW: Client-resolved death handler for accurate homicide detection
RegisterNetEvent("hh-crime:server:deathResolved", function(data)
    local victim = source
    local killer = data.killer
    local weapon = data.weapon

    if killer and killer ~= victim then
        print("[CrimeRouter] Homicide confirmed via client resolution: killer", killer)

        -- Get victim coordinates
        local victimPed = GetPlayerPed(victim)
        local coords = GetEntityCoords(victimPed)
        
        -- Convert weapon hash to name for evidence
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

        -- Fix: Set suspect to "Unknown" unless a real player killer exists
        local suspectName = "Unknown"
        local suspectCitizenId = "Unknown"
        
        -- Only set suspect if killer is valid and points to a real player
        if killer and killer ~= 0 then
            local killerPlayer = QBCore.Functions.GetPlayer(killer)
            if killerPlayer then
                suspectName = killerPlayer.PlayerData.charinfo.firstname .. " " .. killerPlayer.PlayerData.charinfo.lastname
                suspectCitizenId = killerPlayer.PlayerData.citizenid
            end
        end

        -- Get victim player information
        local victimPlayer = QBCore.Functions.GetPlayer(victim)
        local victimName = "Unknown"
        local victimCitizenId = "Unknown"
        
        if victimPlayer then
            victimName = victimPlayer.PlayerData.charinfo.firstname .. " " .. victimPlayer.PlayerData.charinfo.lastname
            victimCitizenId = victimPlayer.PlayerData.citizenid
        end

        -- Check if it's an officer murder
        local victimPlayer = QBCore.Functions.GetPlayer(victim)
        local isOfficerVictim = false

        if victimPlayer and Config.PoliceJobs[victimPlayer.PlayerData.job.name] then
            isOfficerVictim = true
        end

        local crimeType = isOfficerVictim and "Capital Murder of a Peace Officer" or "Homicide"

        -- Create homicide evidence
        local cfg = Config.Triggers["Homicide"]
        if cfg and cfg.enabled then
            local chance = math.random()
            if chance <= cfg.evidenceChance then
                for i=1, cfg.evidenceCount do
                    local bagId = tostring(os.time())..math.random(1000,9999)
                    print("[CrimeRouter] Creating homicide evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

                    EvidenceStorage[bagId] = {
                        crime = crimeType,
                        name = suspectName,  -- Use suspectName instead of killerName
                        weapon = weaponName,
                        citizenid = suspectCitizenId,  -- Use suspectCitizenId
                        time = os.date("%Y-%m-%d %H:%M:%S"),
                        coords = coords,
                        victimName = victimName,
                        victimCitizenId = victimCitizenId,
                        isHomicide = true,  -- Mark as confirmed homicide
                        killerId = killer  -- Store killer ID for evidence collection
                    }

                    print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(coords))

                    -- Spawn evidence bag for all players
                    TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, coords)
                    print("[CrimeRouter] Homicide evidence bag spawned for all clients")
                end

                if cfg.dispatchPolice == 1 then
                    print("[CrimeRouter] Dispatching police for homicide")
                    DispatchPolice("Homicide", coords)
                end
            end
        end
    else
        print("[CrimeRouter] Environmental / natural death or suicide - no homicide evidence created")
    end
end)

-- NEW: Homicide resolver to trigger evidence creation
RegisterNetEvent("hh-crime:server:resolvedHomicide", function(data)
    local victim = source
    local killer = data.killer
    local weapon = data.weapon
    local coords = ToVector3(data.coords)
    if not coords then
        local victimPed = GetPlayerPed(victim)
        if victimPed and victimPed ~= 0 then
            coords = GetEntityCoords(victimPed)
            print("[CrimeRouter] resolvedHomicide using victim ped fallback coords:", json.encode(coords))
        end
    end
    if not coords then
        print("[CrimeRouter] resolvedHomicide skipped: invalid coords")
        return
    end

    print("[CrimeRouter] Client homicide resolved Ã¢â€ â€™ creating homicide evidence")

    -- Fix: Set suspect to "Unknown" unless a real player killer exists
    local suspectName = "Unknown"
    local suspectCitizenId = "Unknown"
    
    -- Only set suspect if killer is valid and points to a real player
    if killer and killer ~= 0 then
        local killerPlayer = QBCore.Functions.GetPlayer(killer)
        if killerPlayer then
            suspectName = killerPlayer.PlayerData.charinfo.firstname .. " " .. killerPlayer.PlayerData.charinfo.lastname
            suspectCitizenId = killerPlayer.PlayerData.citizenid
        end
    end

    -- Get victim player information
    local victimPlayer = QBCore.Functions.GetPlayer(victim)
    local victimName = "Unknown"
    local victimCitizenId = "Unknown"
    
    if victimPlayer then
        victimName = victimPlayer.PlayerData.charinfo.firstname .. " " .. victimPlayer.PlayerData.charinfo.lastname
        victimCitizenId = victimPlayer.PlayerData.citizenid
    end

    -- Check if it's an officer murder
    local victimPlayer = QBCore.Functions.GetPlayer(victim)
    local isOfficerVictim = false

    if victimPlayer and Config.PoliceJobs[victimPlayer.PlayerData.job.name] then
        isOfficerVictim = true
    end

    local crimeType = isOfficerVictim and "Capital Murder of a Peace Officer" or "Homicide"

    -- Create homicide evidence using the homicide trigger configuration
    local cfg = Config.Triggers["Homicide"]
    if cfg and cfg.enabled then
        local chance = math.random()
        if chance <= cfg.evidenceChance then
            for i=1, cfg.evidenceCount do
                local bagId = tostring(os.time())..math.random(1000,9999)
                print("[CrimeRouter] Creating homicide evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

                EvidenceStorage[bagId] = {
                    crime = crimeType,
                    name = suspectName,  -- Use suspectName instead of killerName
                    weapon = weapon,
                    citizenid = suspectCitizenId,  -- Use suspectCitizenId
                    time = os.date("%Y-%m-%d %H:%M:%S"),
                    coords = coords,
                    victimName = victimName,
                    victimCitizenId = victimCitizenId,
                    isHomicide = true,  -- Mark as confirmed homicide
                    killerId = killer  -- Store killer ID for evidence collection
                }

                print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(coords))

                -- Spawn evidence bag for all players
                TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, coords)
                print("[CrimeRouter] Homicide evidence bag spawned for all clients")
            end

            if cfg.dispatchPolice == 1 then
                print("[CrimeRouter] Dispatching police for homicide")
                DispatchPolice("Homicide", coords)
            end
        end
    end
end)

-- NEW: Server handler for resolved homicide (from client homicide resolution)
RegisterNetEvent('hh-evidence:server:ResolvedHomicide', function(killerId, weapon, coords)
    local victim = source
    coords = ToVector3(coords)
    if not coords then
        local victimPed = GetPlayerPed(victim)
        if victimPed and victimPed ~= 0 then
            coords = GetEntityCoords(victimPed)
            print("[CrimeRouter] ResolvedHomicide using victim ped fallback coords:", json.encode(coords))
        end
    end
    if not coords then
        print("[CrimeRouter] ResolvedHomicide skipped: invalid coords")
        return
    end

    print("[CrimeRouter] CLIENT RESOLVED HOMICIDE:", victim, killerId, weapon)

    -- Fix: Set suspect to "Unknown" unless a real player killer exists
    local suspectName = "Unknown"
    local suspectCitizenId = "Unknown"
    
    -- Only set suspect if killerId is valid and points to a real player
    if killerId and killerId ~= 0 then
        local killerPlayer = QBCore.Functions.GetPlayer(killerId)
        if killerPlayer then
            suspectName = killerPlayer.PlayerData.charinfo.firstname .. " " .. killerPlayer.PlayerData.charinfo.lastname
            suspectCitizenId = killerPlayer.PlayerData.citizenid
        end
    end

    -- Get victim player information
    local victimPlayer = QBCore.Functions.GetPlayer(victim)
    local victimName = "Unknown"
    local victimCitizenId = "Unknown"
    
    if victimPlayer then
        victimName = victimPlayer.PlayerData.charinfo.firstname .. " " .. victimPlayer.PlayerData.charinfo.lastname
        victimCitizenId = victimPlayer.PlayerData.citizenid
    end

    -- Check if it's an officer murder
    local victimPlayer = QBCore.Functions.GetPlayer(victim)
    local isOfficerVictim = false

    if victimPlayer and Config.PoliceJobs[victimPlayer.PlayerData.job.name] then
        isOfficerVictim = true
    end

    local crimeType = isOfficerVictim and "Capital Murder of a Peace Officer" or "Homicide"

    -- Create homicide evidence using the homicide trigger configuration
    local cfg = Config.Triggers["Homicide"]
    if cfg and cfg.enabled then
        local chance = math.random()
        if chance <= cfg.evidenceChance then
            for i=1, cfg.evidenceCount do
                local bagId = tostring(os.time())..math.random(1000,9999)
                print("[CrimeRouter] Creating homicide evidence bag:", bagId, "Count:", i, "/", cfg.evidenceCount)

                EvidenceStorage[bagId] = {
                    crime = crimeType,
                    name = suspectName,  -- Use suspectName instead of killerName
                    weapon = weapon,
                    citizenid = suspectCitizenId,  -- Use suspectCitizenId
                    time = os.date("%Y-%m-%d %H:%M:%S"),
                    coords = coords,
                    victimName = victimName,
                    victimCitizenId = victimCitizenId,
                    isHomicide = true,  -- Mark as confirmed homicide
                    killerId = killerId  -- Store killer ID for evidence collection
                }

                print("[CrimeRouter] SPAWN CALL:", bagId, "Coords:", json.encode(coords))

                -- Spawn evidence bag for all players
                TriggerClientEvent('HH-evidence-bags:client:spawnEvidenceBag', -1, bagId, coords)
                print("[CrimeRouter] Homicide evidence bag spawned for all clients")
            end

            if cfg.dispatchPolice == 1 then
                print("[CrimeRouter] Dispatching police for homicide")
                DispatchPolice("Homicide", coords)
            end
        end
    end
end)


-- AUTO REGISTER CONFIG TRIGGERS
CreateThread(function()
    for eventName,_ in pairs(Config.Triggers) do
        print("^3[CrimeRouter]^7 Registering trigger: "..eventName)

        RegisterNetEvent(eventName)
        AddEventHandler(eventName, function(...)
            local src = source
            print("^2[CrimeRouter]^7 EVENT FIRED: "..eventName.." src="..tostring(src))

            local coords, coordSource = ResolveCrimeCoords(src, eventName, nil, ...)
            if not coords then
                print("^1[CrimeRouter]^7 Skipping "..eventName.." due to missing valid coords (reason: "..tostring(coordSource)..")")
                return
            end
            print("^2[CrimeRouter]^7 "..eventName.." coords source: "..tostring(coordSource).." coords="..json.encode(coords))

            local ped = GetPlayerPed(src)
            if ped == 0 then return end

            -- Get the weapon the player is holding
            local weaponHash = GetSelectedPedWeapon(ped)
            local weaponName = "Unarmed"
            
            -- Use QB-Core weapon labels for accurate weapon names
            for item, data in pairs(QBCore.Shared.Items) do
                if data.type == "weapon" and GetHashKey(item) == weaponHash then
                    weaponName = data.label
                    break
                end
            end
            
            -- Debug output for vehicle theft events
            if string.find(string.lower(eventName), "vehiclekeys") or string.find(string.lower(eventName), "steal_keys") or string.find(string.lower(eventName), "vehicle_carjacking") then
                print("^2[CrimeRouter]^7 VEHICLE THEFT EVENT DETECTED: "..eventName)
            end
            
            ProcessCrime(eventName, src, coords, weaponName)
        end)
    end
end)

RegisterNetEvent('hh-crime:server:collectEvidence', function(bagId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local jobName = Player.PlayerData and Player.PlayerData.job and Player.PlayerData.job.name or nil
    if not (jobName and Config.PoliceJobs[jobName]) then
        TriggerClientEvent('QBCore:Notify', src, 'Only law enforcement can collect evidence', 'error')
        return
    end

    if not (HHUVActivePlayers and HHUVActivePlayers[src]) then
        TriggerClientEvent('QBCore:Notify', src, 'Enable your UV flashlight before collecting evidence', 'error')
        return
    end

    local data = EvidenceStorage[bagId]
    if not data then return end

    -- Only require killer validation for homicide crimes
    if data.isHomicide and (not data.killerId or data.killerId == 0) then
        print("[CrimeRouter] No valid killer for homicide Ã¢â‚¬â€ skipping evidence creation")
        return
    end

    local evidenceData = {
        id = bagId,
        crime = data.crime,
        name = data.name,
        weapon = data.weapon,
        citizenid = data.citizenid,
        time = data.time,
        coords = data.coords,
        victimName = data.victimName,
        victimCitizenId = data.victimCitizenId
    }

    -- Bridge to DOJ/DOC suite evidence registry + chain-of-custody.
    local dojEvidenceUid = nil
    if GetResourceState('hh_dojdoc_suite') == 'started' then
        local playerName = (Player.PlayerData.charinfo.firstname or 'Unknown') .. ' ' .. (Player.PlayerData.charinfo.lastname or '')
        local playerCid = Player.PlayerData.citizenid or 'Unknown'
        local ok, uidOrErr = pcall(function()
            return exports['hh_dojdoc_suite']:CreateEvidenceRecord({
                item_name = 'evidence_bag',
                details = json.encode(evidenceData),
                source_event = tostring(data.crime or 'Unknown Crime'),
                source_resource = 'HH-evidence-bags',
                holder = playerCid,
                notes = ('Auto-registered from HH evidence bag %s'):format(tostring(bagId))
            }, playerCid, playerName)
        end)
        if ok and uidOrErr and tostring(uidOrErr) ~= '' then
            dojEvidenceUid = tostring(uidOrErr)
            evidenceData.doj_evidence_uid = dojEvidenceUid
            print(('[CrimeRouter] DOJ evidence linked bag=%s uid=%s'):format(tostring(bagId), dojEvidenceUid))
        else
            print(('[CrimeRouter] DOJ evidence link failed for bag=%s err=%s'):format(tostring(bagId), tostring(uidOrErr)))
        end
    end

    Player.Functions.AddItem('evidence_bag', 1, false, { evidence = evidenceData })
    TriggerClientEvent('inventory:client:ItemBox', src, QBCore.Shared.Items["evidence_bag"], "add")

    EvidenceStorage[bagId] = nil
    TriggerClientEvent('hh-crime:client:removeEvidence', -1, bagId)
end)





