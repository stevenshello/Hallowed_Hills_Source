local QBCore = exports['qb-core']:GetCoreObject()
local PlayerJob = {}
local onDuty = false
local shownBossMenu = false
local emsVehicleBossMenuItemId = 'hh_ems_spawn_ambulance'
local emsHeliBossMenuItemId = 'hh_ems_spawn_helicopter'
local emsBossMenuItemsAdded = false

local function IsEmsJob(job)
    if not job then return false end
    local jobName = tostring(job.name or ''):lower()
    local jobLabel = tostring(job.label or ''):upper()
    return jobName == 'ambulance' or jobName == 'ems' or jobLabel == 'EMS'
end

-- Functions

local function GetClosestPlayer()
    local closestPlayers = QBCore.Functions.GetPlayersFromCoords()
    local closestDistance = -1
    local closestPlayer = -1
    local coords = GetEntityCoords(PlayerPedId())

    for i = 1, #closestPlayers, 1 do
        if closestPlayers[i] ~= PlayerId() then
            local pos = GetEntityCoords(GetPlayerPed(closestPlayers[i]))
            local distance = #(pos - coords)

            if closestDistance == -1 or closestDistance > distance then
                closestPlayer = closestPlayers[i]
                closestDistance = distance
            end
        end
    end
    return closestPlayer, closestDistance
end

local function getAuthorizedVehicles(grade)
    local accessibleVehicles = {}
    for availableGrade, vehicles in pairs(Config.AuthorizedVehicles) do
        if grade >= availableGrade then
            for vehicleName, vehicleLabel in pairs(vehicles) do
                accessibleVehicles[vehicleName] = vehicleLabel
            end
        end
    end
    return accessibleVehicles
end

local function getAuthorizedHelicopters(grade)
    local accessibleHelis = {}
    if grade >= 3 then
        accessibleHelis['dlswift'] = 'DL Swift'
        accessibleHelis['motoheli316'] = 'Moto Heli 316'
    end
    return accessibleHelis
end

function TakeOutVehicle(vehicleInfo)
    local coords = Config.Locations['vehicle'][1] -- Hospital vehicle spawn
    QBCore.Functions.TriggerCallback('QBCore:Server:SpawnVehicle', function(netId)
        local veh = NetToVeh(netId)
        SetVehicleNumberPlateText(veh, Config.VehiclePlate .. tostring(math.random(1000, 9999)))
        SetEntityHeading(veh, coords.w)
        exports['LegacyFuel']:SetFuel(veh, 100.0)
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
        TriggerEvent('vehiclekeys:client:SetOwner', QBCore.Functions.GetPlate(veh))
        SetVehicleEngineOn(veh, true, true)
        if Config.VehicleSettings[vehicleInfo] ~= nil then
            QBCore.Shared.SetDefaultVehicleExtras(veh, Config.VehicleSettings[vehicleInfo].extras)
        end
    end, vehicleInfo, coords, true)
end

function MenuGarage()
    local vehicleMenu = {
        {
            header = 'EMS Vehicle Management',
            txt = ''
        }
    }
    local playerData = QBCore.Functions.GetPlayerData()
    if not playerData or not IsEmsJob(playerData.job) or not playerData.job.onduty then
        QBCore.Functions.Notify('You must be signed on duty as EMS to spawn vehicles.', 'error')
        return
    end
    local grade = playerData.job.grade.level or 0
    print(("EMS MenuGarage: Player job %s grade %s"):format(playerData.job.name, grade))
    local authorizedVehicles = getAuthorizedVehicles(grade)
    print(("EMS MenuGarage: Authorized vehicles: %s"):format(json.encode(authorizedVehicles)))
    for veh, label in pairs(authorizedVehicles) do
        vehicleMenu[#vehicleMenu + 1] = {
            header = label,
            txt = '',
            params = {
                event = 'HH_ems:client:TakeOutVehicle',
                args = {
                    vehicle = veh
                }
            }
        }
    end
    vehicleMenu[#vehicleMenu + 1] = {
        header = 'Close',
        txt = '',
        params = {
            event = 'qb-menu:client:closeMenu'
        }
    }
    exports['qb-menu']:openMenu(vehicleMenu)
end

function MenuHeli()
    local playerData = QBCore.Functions.GetPlayerData()
    if not playerData or not IsEmsJob(playerData.job) or not playerData.job.onduty then
        QBCore.Functions.Notify('You must be signed on duty as EMS to spawn helicopters.', 'error')
        return
    end
    local grade = playerData.job.grade.level or 0
    local authorizedHelis = getAuthorizedHelicopters(grade)
    local heliMenu = {
        {
            header = 'EMS Helicopter Management',
            txt = ''
        }
    }

    for veh, label in pairs(authorizedHelis) do
        heliMenu[#heliMenu + 1] = {
            header = label,
            txt = '',
            params = {
                event = 'HH_ems:client:TakeOutHeli',
                args = {
                    vehicle = veh
                }
            }
        }
    end

    if next(authorizedHelis) == nil then
        heliMenu[#heliMenu + 1] = {
            header = 'No Authorized Helicopters',
            txt = 'Rank 3 or higher required',
            params = {
                event = 'qb-menu:client:closeMenu'
            }
        }
    end

    heliMenu[#heliMenu + 1] = {
        header = 'Close',
        txt = '',
        params = {
            event = 'qb-menu:client:closeMenu'
        }
    }

    exports['qb-menu']:openMenu(heliMenu)
end

-- Events

RegisterNetEvent('HH_ems:client:TakeOutVehicle', function(data)
    TakeOutVehicle(data.vehicle)
end)

RegisterNetEvent('HH_ems:client:TakeOutHeli', function(data)
    local coords = Config.Locations['helicopter'][1] -- Helicopter spawn
    QBCore.Functions.TriggerCallback('QBCore:Server:SpawnVehicle', function(netId)
        local veh = NetToVeh(netId)
        SetVehicleNumberPlateText(veh, Config.HelicopterPlate .. tostring(math.random(1000, 9999)))
        SetEntityHeading(veh, coords.w)
        SetVehicleLivery(veh, 1)
        exports['LegacyFuel']:SetFuel(veh, 100.0)
        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)
        TriggerEvent('vehiclekeys:client:SetOwner', QBCore.Functions.GetPlate(veh))
        SetVehicleEngineOn(veh, true, true, false)
        if Config.VehicleSettings[data.vehicle] ~= nil then
            QBCore.Shared.SetDefaultVehicleExtras(veh, Config.VehicleSettings[data.vehicle].extras)
        end
    end, data.vehicle, coords, true)
end)

RegisterNetEvent('HH_ems:client:MenuGarage', function()
    MenuGarage()
end)

RegisterNetEvent('HH_ems:client:MenuHeli', function()
    MenuHeli()
end)

local function AddEMSMenuItems()
    if emsBossMenuItemsAdded then
        return
    end

    -- Add vehicle spawn options to the ambulance boss menu
    exports['qb-management']:AddBossMenuItem({
        header = 'Spawn Ambulance',
        txt = 'Spawn a EMS vehicle',
        icon = 'fa-solid fa-ambulance',
        params = {
            event = 'HH_ems:client:MenuGarage',
        }
    }, emsVehicleBossMenuItemId)

    exports['qb-management']:AddBossMenuItem({
        header = 'Spawn Helicopter',
        txt = 'Spawn a EMS helicopter',
        icon = 'fa-solid fa-helicopter',
        params = {
            event = 'HH_ems:client:MenuHeli',
        }
    }, emsHeliBossMenuItemId)

    emsBossMenuItemsAdded = true
end

local function RemoveEMSMenuItems()
    if not emsBossMenuItemsAdded then
        return
    end

    exports['qb-management']:RemoveBossMenuItem(emsVehicleBossMenuItemId)
    exports['qb-management']:RemoveBossMenuItem(emsHeliBossMenuItemId)
    emsBossMenuItemsAdded = false
end

local function RefreshEMSMenuItems()
    -- Boss spawn options are now injected directly from qb-management menu build.
    -- Keep this path only for cleanup of any previously injected dynamic items.
    RemoveEMSMenuItems()
end

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerJob = JobInfo or {}
    if IsEmsJob(PlayerJob) then
        onDuty = PlayerJob.onduty == true
    else
        onDuty = false
    end

    RefreshEMSMenuItems()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    exports.spawnmanager:setAutoSpawn(false)
    local ped = PlayerPedId()
    local player = PlayerId()
    CreateThread(function()
        Wait(5000)
        SetEntityMaxHealth(ped, 200)
        SetEntityHealth(ped, 200)
        SetPlayerHealthRechargeMultiplier(player, 0.0)
        SetPlayerHealthRechargeLimit(player, 0.0)
    end)
    CreateThread(function()
        Wait(1000)
        QBCore.Functions.GetPlayerData(function(PlayerData)
            PlayerJob = PlayerData.job
            onDuty = PlayerData.job.onduty
            SetPedArmour(PlayerPedId(), PlayerData.metadata['armor'])
            RefreshEMSMenuItems()
        end)
    end)
end)


RegisterNetEvent('QBCore:Client:SetDuty', function(duty)
    if IsEmsJob(PlayerJob) then
        onDuty = duty == true
        PlayerJob.onduty = onDuty
    end

    RefreshEMSMenuItems()
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    CreateThread(function()
        Wait(1000)
        local playerData = QBCore.Functions.GetPlayerData()
            if playerData and playerData.job then
                PlayerJob = playerData.job
                onDuty = PlayerJob.onduty == true
            end
        RefreshEMSMenuItems()
    end)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    RemoveEMSMenuItems()
end)

RegisterNetEvent('EMSToggle:Duty', function()
    onDuty = not onDuty
    TriggerServerEvent('QBCore:ToggleDuty')
end)

-- Check if no target, use draw text and controls
local checkVehicle = false
local function EMSVehicle()
    checkVehicle = true
    CreateThread(function()
        while checkVehicle do
            if IsControlJustPressed(0, 38) then
                exports['qb-core']:KeyPressed(38)
                checkVehicle = false
                local ped = PlayerPedId()
                if IsPedInAnyVehicle(ped, false) then
                    QBCore.Functions.DeleteVehicle(GetVehiclePedIsIn(ped))
                else
                    MenuGarage()
                end
            end
            Wait(1)
        end
    end)
end

-- Use qb-target only
    exports['qb-target']:AddBoxZone('EMSduty', vector3(311.18, -599.25, 43.29), 1.5, 1, {
        name = 'EMSduty',
        debugPoly = false,
        heading = -20,
        minZ = 43.29 - 2,
        maxZ = 43.29 + 2,
    }, {
        options = {
            {
                type = 'client',
                event = 'qb-bossmenu:client:OpenMenu',
                icon = 'fa fa-tags',
                label = 'Job Management',
                job = {
                    ['ambulance'] = 0,
                    ['ems'] = 0
                }
            }
        },
        distance = 1.5
    })

    -- Main Thread for draw text at vehicle and heli spawn locations
    CreateThread(function()
        while true do
            local sleep = 2500
            if IsEmsJob(PlayerJob) and PlayerJob.isboss then
                sleep = 0
                local pos = GetEntityCoords(PlayerPedId())
                local inRangeVeh = false
                local inRangeHeli = false

                local vVeh = Config.Locations['vehicle'][1]
                if #(pos - vector3(vVeh.x, vVeh.y, vVeh.z)) < 5.0 then
                    inRangeVeh = true
                    if #(pos - vector3(vVeh.x, vVeh.y, vVeh.z)) <= 1.5 then
                        if not shownBossMenu then
                            exports['qb-core']:DrawText("~r~E~w~ - Job Management")
                            shownBossMenu = true
                        end
                        if IsControlJustReleased(0, 38) then
                            TriggerEvent('qb-bossmenu:client:OpenMenu')
                            shownBossMenu = false
                        end
                    else
                        if shownBossMenu then
                            exports['qb-core']:HideText()
                            shownBossMenu = false
                        end
                    end
                end

                local vHeli = Config.Locations['helicopter'][1]
                if #(pos - vector3(vHeli.x, vHeli.y, vHeli.z)) < 5.0 then
                    inRangeHeli = true
                    if #(pos - vector3(vHeli.x, vHeli.y, vHeli.z)) <= 1.5 then
                        if not shownBossMenu then
                            exports['qb-core']:DrawText("~r~E~w~ - Job Management")
                            shownBossMenu = true
                        end
                        if IsControlJustReleased(0, 38) then
                            TriggerEvent('qb-bossmenu:client:OpenMenu')
                            shownBossMenu = false
                        end
                    else
                        if shownBossMenu then
                            exports['qb-core']:HideText()
                            shownBossMenu = false
                        end
                    end
                end

                if not inRangeVeh and not inRangeHeli and shownBossMenu then
                    exports['qb-core']:HideText()
                    shownBossMenu = false
                end
            else
                if shownBossMenu then
                    exports['qb-core']:HideText()
                    shownBossMenu = false
                end
            end
            Wait(sleep)
        end
    end)
