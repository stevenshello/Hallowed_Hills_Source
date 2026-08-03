local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = {}
local PlayerGang = {}
local PlayerJob = {}
local garageZones = {}
local listenForKey = false
local personalVehicleSpawnAttempted = false
local personalVehicleBlip = nil
local personalVehicleBlipPlate = nil
local trackedVehicleBlipsEnabled = false
local autoEnableTrackedVehicleBlips = true
local trackedVehicleBlips = {}
local ActiveGarageMenuState = nil
local CheckPlate
local doCarDamage

local function PersonalVehicleDebug(message)
    if Config.PersonalVehicleDebug then
        print(('[qb-garages][personal][client] %s'):format(tostring(message)))
    end
end

local vehicleClasses = {
    compacts = 0,
    sedans = 1,
    suvs = 2,
    coupes = 3,
    muscle = 4,
    sportsclassics = 5,
    sports = 6,
    super = 7,
    motorcycles = 8,
    offroad = 9,
    industrial = 10,
    utility = 11,
    vans = 12,
    cycles = 13,
    boats = 14,
    helicopters = 15,
    planes = 16,
    service = 17,
    emergency = 18,
    military = 19,
    commercial = 20,
    trains = 21,
    openwheel = 22,
}

-- Functions

local function CheckPlayers(vehicle)
    for i = -1, 5, 1 do
        local seat = GetPedInVehicleSeat(vehicle, i)
        if seat then
            TaskLeaveVehicle(seat, vehicle, 0)
        end
    end
    Wait(1500)
    QBCore.Functions.DeleteVehicle(vehicle)
end

local function IsGarageAccessible(garage)
    if not garage then return false end
    if garage.type == 'depot' then return false end
    if garage.type == 'job' then
        return PlayerJob and (PlayerJob.name == garage.job or PlayerJob.type == garage.jobType)
    end
    if garage.type == 'gang' then
        return PlayerGang and PlayerGang.name == garage.job
    end
    if garage.type == 'house' then
        return false
    end
    return true
end

local function IsVehicleAllowedInGarageByModel(garage, model)
    if not Config.ClassSystem then return true end
    if not garage or type(garage.category) ~= 'table' then return true end
    local vehicleData = QBCore.Shared.Vehicles[model]
    local categoryKey = vehicleData and vehicleData.category or 'compacts'
    local classId = vehicleClasses[categoryKey]
    if classId == nil then return false end
    for _, allowedClass in ipairs(garage.category) do
        if allowedClass == classId then
            return true
        end
    end
    return false
end

local function BuildTransferGarageOptions(currentGarageIndex, vehicleModel)
    local options = {}
    for garageIndex, garage in pairs(Config.Garages) do
        if IsGarageAccessible(garage) and IsVehicleAllowedInGarageByModel(garage, vehicleModel) then
            options[#options + 1] = {
                value = tostring(garageIndex),
                text = ('%s (%s)'):format(garage.label or garageIndex, garageIndex)
            }
        end
    end
    table.sort(options, function(a, b) return a.text < b.text end)
    return options
end

local function ClearPersonalVehicleBlip()
    if personalVehicleBlip and DoesBlipExist(personalVehicleBlip) then
        RemoveBlip(personalVehicleBlip)
    end

    personalVehicleBlip = nil
    personalVehicleBlipPlate = nil
end

local function CreatePersonalVehicleBlip(vehicle, plate)
    ClearPersonalVehicleBlip()

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        PersonalVehicleDebug('blip creation skipped: vehicle missing')
        return
    end

    local blip = AddBlipForEntity(vehicle)
    SetBlipSprite(blip, 225)
    SetBlipColour(blip, 3)
    SetBlipScale(blip, 0.85)
    SetBlipAsShortRange(blip, false)
    SetBlipRoute(blip, true)
    SetBlipRouteColour(blip, 3)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(('Personal Vehicle %s'):format(tostring(plate or '')))
    EndTextCommandSetBlipName(blip)

    personalVehicleBlip = blip
    personalVehicleBlipPlate = plate
    PersonalVehicleDebug(('blip created: plate=%s'):format(tostring(plate)))

    CreateThread(function()
        while personalVehicleBlip == blip do
            Wait(1000)

            if not DoesBlipExist(blip) then
                if personalVehicleBlip == blip then
                    personalVehicleBlip = nil
                    personalVehicleBlipPlate = nil
                end
                return
            end

            if not DoesEntityExist(vehicle) then
                PersonalVehicleDebug(('blip cleared: entity gone for plate=%s'):format(tostring(plate)))
                ClearPersonalVehicleBlip()
                return
            end

            if GetVehiclePedIsIn(PlayerPedId(), false) == vehicle then
                PersonalVehicleDebug(('blip cleared: player entered personal vehicle plate=%s'):format(tostring(plate)))
                ClearPersonalVehicleBlip()
                return
            end
        end
    end)
end

local function ClearTrackedVehicleBlips()
    for plate, blip in pairs(trackedVehicleBlips) do
        if blip and DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
        trackedVehicleBlips[plate] = nil
    end
end

local function BuildTrackedVehicleLabel(vehicleModel, plate)
    local displayName = tostring(vehicleModel or 'Vehicle')
    local shared = QBCore.Shared.Vehicles[vehicleModel]
    if shared and shared.name then
        if shared.brand and shared.brand ~= '' then
            displayName = ('%s %s'):format(shared.brand, shared.name)
        else
            displayName = shared.name
        end
    end

    return ('%s [%s]'):format(displayName, tostring(plate or 'UNKNOWN'))
end

local function RefreshTrackedVehicleBlips()
    if not trackedVehicleBlipsEnabled then
        return
    end

    QBCore.Functions.TriggerCallback('qb-garages:server:GetTrackedVehicleLocations', function(vehicles)
        if not trackedVehicleBlipsEnabled then
            return
        end

        local keep = {}
        vehicles = vehicles or {}

        for _, vehicle in ipairs(vehicles) do
            local plate = tostring(vehicle.plate or '')
            if plate ~= '' and vehicle.coords then
                keep[plate] = true
                local coords = vector3(vehicle.coords.x or 0.0, vehicle.coords.y or 0.0, vehicle.coords.z or 0.0)
                local blip = trackedVehicleBlips[plate]

                if not blip or not DoesBlipExist(blip) then
                    blip = AddBlipForCoord(coords.x, coords.y, coords.z)
                    SetBlipSprite(blip, 225)
                    SetBlipColour(blip, 5)
                    SetBlipScale(blip, 0.75)
                    SetBlipAsShortRange(blip, false)
                    BeginTextCommandSetBlipName('STRING')
                    AddTextComponentString(BuildTrackedVehicleLabel(vehicle.vehicle, plate))
                    EndTextCommandSetBlipName(blip)
                    trackedVehicleBlips[plate] = blip
                else
                    SetBlipCoords(blip, coords.x, coords.y, coords.z)
                end
            end
        end

        for plate, blip in pairs(trackedVehicleBlips) do
            if not keep[plate] then
                if blip and DoesBlipExist(blip) then
                    RemoveBlip(blip)
                end
                trackedVehicleBlips[plate] = nil
            end
        end
    end)
end

local function SetTrackedVehicleBlipsEnabled(enabled, silent)
    trackedVehicleBlipsEnabled = enabled == true
    if not trackedVehicleBlipsEnabled then
        ClearTrackedVehicleBlips()
        if not silent then
            QBCore.Functions.Notify('Vehicle tracking blips disabled.', 'primary', 3500)
        end
        return
    end

    if not silent then
        QBCore.Functions.Notify('Vehicle tracking blips enabled.', 'success', 3500)
    end
    RefreshTrackedVehicleBlips()
end

local function IsSpawnPositionClear(x, y, z)
    return not IsPositionOccupied(x, y, z, 3.5, false, true, false, false, false, 0, false)
end

local function IsSpawnHeightCompatible(sourceZ, targetZ)
    local maxHeightDelta = tonumber(Config.PersonalVehicleSpawnMaxHeightDelta) or 4.0
    return math.abs((tonumber(targetZ) or 0.0) - (tonumber(sourceZ) or 0.0)) <= maxHeightDelta
end

local function BuildRoadSpawnPoint(x, y, z, maxDistance, referenceZ)
    local roadExists, roadCoords, heading = GetClosestRoad(x, y, z, 1, 1, false, true, false)
    if not roadExists or not roadCoords then
        return nil
    end

    local sourceZ = referenceZ or z
    local sourceCoords = vector3(x, y, sourceZ)
    local targetCoords = vector3(roadCoords.x, roadCoords.y, roadCoords.z)
    if maxDistance and #(targetCoords - sourceCoords) > maxDistance then
        return nil
    end

    if not IsSpawnHeightCompatible(sourceZ, roadCoords.z) then
        return nil
    end

    local roadZ = roadCoords.z + 0.35
    if not IsSpawnPositionClear(roadCoords.x, roadCoords.y, roadZ) then
        return nil
    end

    return vector4(roadCoords.x, roadCoords.y, roadZ, heading or 0.0)
end

local function FindPersonalVehicleSpawnPoint()
    local ped = PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        PersonalVehicleDebug('spawn point search aborted: ped missing')
        return nil
    end
    if IsPedInAnyVehicle(ped, false) then
        PersonalVehicleDebug('spawn point search aborted: player already in vehicle')
        return nil
    end
    if GetInteriorFromEntity(ped) ~= 0 then
        PersonalVehicleDebug(('spawn point search aborted: player in interior %s'):format(GetInteriorFromEntity(ped)))
        return nil
    end

    local pedCoords = GetEntityCoords(ped)
    local searchDistances = { 10.0, 16.0, 24.0, 36.0, 52.0 }
    local searchAngles = { 0, 45, 90, 135, 180, 225, 270, 315 }

    for _, distance in ipairs(searchDistances) do
        for _, angle in ipairs(searchAngles) do
            local radians = math.rad(angle)
            local testX = pedCoords.x + math.cos(radians) * distance
            local testY = pedCoords.y + math.sin(radians) * distance
            local foundGround, groundZ = GetGroundZFor_3dCoord(testX, testY, pedCoords.z + 50.0, false)
            local testZ = foundGround and groundZ or pedCoords.z
            local roadSpawn = BuildRoadSpawnPoint(testX, testY, testZ, 18.0, pedCoords.z)
            if roadSpawn then
                PersonalVehicleDebug(('road spawn selected near player: %.2f %.2f %.2f %.2f'):format(
                    roadSpawn.x,
                    roadSpawn.y,
                    roadSpawn.z,
                    roadSpawn.w
                ))
                return roadSpawn
            end
        end
    end

    local closestRoadSpawn = BuildRoadSpawnPoint(pedCoords.x, pedCoords.y, pedCoords.z, 80.0, pedCoords.z)
    if closestRoadSpawn then
        PersonalVehicleDebug(('closest road spawn selected: %.2f %.2f %.2f %.2f'):format(
            closestRoadSpawn.x,
            closestRoadSpawn.y,
            closestRoadSpawn.z,
            closestRoadSpawn.w
        ))
        return closestRoadSpawn
    end

    local pedHeading = GetEntityHeading(ped)
    local right = GetOffsetFromEntityInWorldCoords(ped, 4.0, 0.0, 0.0)
    local left = GetOffsetFromEntityInWorldCoords(ped, -4.0, 0.0, 0.0)
    local front = GetOffsetFromEntityInWorldCoords(ped, 0.0, 6.0, 0.0)
    local back = GetOffsetFromEntityInWorldCoords(ped, 0.0, -6.0, 0.0)
    local fallbackCandidates = {
        vector4(right.x, right.y, right.z, pedHeading + 90.0),
        vector4(left.x, left.y, left.z, pedHeading - 90.0),
        vector4(front.x, front.y, front.z, pedHeading),
        vector4(back.x, back.y, back.z, pedHeading + 180.0),
        vector4(pedCoords.x + 5.0, pedCoords.y + 5.0, pedCoords.z, pedHeading + 45.0),
        vector4(pedCoords.x - 5.0, pedCoords.y - 5.0, pedCoords.z, pedHeading + 225.0)
    }

    for _, candidate in ipairs(fallbackCandidates) do
        local x, y, z, w = candidate.x, candidate.y, candidate.z, candidate.w
        if IsSpawnPositionClear(x, y, z) then
            local foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z + 2.0, false)
            PersonalVehicleDebug(('fallback spawn selected: %.2f %.2f %.2f %.2f'):format(x, y, foundGround and (groundZ + 0.35) or z, w))
            return vector4(x, y, foundGround and (groundZ + 0.35) or z, w)
        end
    end

    PersonalVehicleDebug('spawn point search failed: no road or fallback location available')
    return nil
end

local function ApplyPersonalVehicleSpawn(result)
    if not result or not result.ok or not result.netId then
        PersonalVehicleDebug(('apply aborted: invalid result ok=%s netId=%s reason=%s'):format(
            tostring(result and result.ok),
            tostring(result and result.netId),
            tostring(result and result.reason)
        ))
        return
    end

    PersonalVehicleDebug(('applying spawn: plate=%s vehicle=%s netId=%s'):format(
        tostring(result.plate),
        tostring(result.vehicle),
        tostring(result.netId)
    ))

    while not NetworkDoesNetworkIdExist(result.netId) do Wait(10) end

    local vehicle = NetworkGetEntityFromNetworkId(result.netId)
    if vehicle == 0 or not DoesEntityExist(vehicle) then
        PersonalVehicleDebug(('apply failed: entity missing for netId=%s'):format(tostring(result.netId)))
        return
    end

    Citizen.Await(CheckPlate(vehicle, result.plate))
    if type(result.props) == 'table' and next(result.props) then
        QBCore.Functions.SetVehicleProperties(vehicle, result.props)
    end

    if result.stats then
        exports[Config.FuelResource]:SetFuel(vehicle, result.stats.fuel or 100)
        if Config.VisuallyDamageCars then
            doCarDamage(vehicle, result.stats, result.props or {})
        end
    end

    SetVehicleEngineOn(vehicle, false, true, true)
    SetVehicleDoorsLocked(vehicle, 1)
    TriggerEvent('vehiclekeys:client:SetOwner', result.plate)
    CreatePersonalVehicleBlip(vehicle, result.plate)
    PersonalVehicleDebug(('apply success: plate=%s entity=%s'):format(tostring(result.plate), tostring(vehicle)))
end

local function TryAutoSpawnPersonalVehicle()
    if personalVehicleSpawnAttempted or not Config.PersonalVehicleAutoSpawn then
        PersonalVehicleDebug(('auto spawn skipped: attempted=%s enabled=%s'):format(
            tostring(personalVehicleSpawnAttempted),
            tostring(Config.PersonalVehicleAutoSpawn)
        ))
        return
    end

    personalVehicleSpawnAttempted = true

    CreateThread(function()
        local delayMs = tonumber(Config.PersonalVehicleSpawnDelayMs) or 5000
        PersonalVehicleDebug(('auto spawn thread started: delay=%sms loggedIn=%s'):format(
            tostring(delayMs),
            tostring(LocalPlayer.state.isLoggedIn)
        ))
        if delayMs > 0 then
            Wait(delayMs)
        end

        local spawnCoords = nil
        for attempt = 1, 20 do
            if not LocalPlayer.state.isLoggedIn then
                PersonalVehicleDebug(('auto spawn aborted on attempt %s: LocalPlayer.state.isLoggedIn=false'):format(attempt))
                return
            end

            PersonalVehicleDebug(('auto spawn attempt %s: looking for spawn point'):format(attempt))
            spawnCoords = FindPersonalVehicleSpawnPoint()
            if spawnCoords then
                break
            end

            Wait(1000)
        end

        if not spawnCoords then
            PersonalVehicleDebug('auto spawn failed: no valid spawn point found after 20 attempts')
            return
        end

        QBCore.Functions.TriggerCallback('qb-garages:server:SpawnPersonalVehicle', function(result)
            PersonalVehicleDebug(('server callback received: ok=%s reason=%s plate=%s'):format(
                tostring(result and result.ok),
                tostring(result and result.reason),
                tostring(result and result.plate)
            ))
            if result and result.ok then
                ApplyPersonalVehicleSpawn(result)
            end
        end, spawnCoords)
    end)
end

local function OpenGarageMenu(data)
    QBCore.Functions.TriggerCallback('qb-garages:server:GetGarageVehicles', function(result)
        if result == nil then
            print("[Garages Client Debug] No vehicles found in garage")
            QBCore.Functions.Notify('No vehicles found in garage', 'error', 5000)
            return
        end
        local formattedVehicles = {}
        for _, v in pairs(result) do
            local enginePercent = QBCore.Shared.Round(v.engine, 0)
            local bodyPercent = QBCore.Shared.Round(v.body, 0)
            local vname = nil
            pcall(function()
                vname = QBCore.Shared.Vehicles[v.vehicle].name
            end)
            local depotPrice = v.depotprice or 0
            local claimFee = v.claim_fee_due or 0
            local totalFee = math.max(depotPrice, claimFee)
            
            formattedVehicles[#formattedVehicles + 1] = {
                vehicle = v.vehicle,
                vehicleLabel = vname or v.vehicle,
                plate = v.plate,
                state = v.state,
                fuel = v.fuel,
                engine = enginePercent,
                body = bodyPercent,
                distance = v.drivingdistance or 0,
                garage = Config.Garages[data.indexgarage],
                storedGarage = v.garage,
                storedGarageLabel = v.storedGarageLabel or v.garage or 'Unknown',
                isStoredHere = v.isStoredHere == true,
                type = data.type,
                index = data.indexgarage,
                depotPrice = totalFee,
                balance = v.balance or 0,
                hasFee = totalFee > 0,
                isClaimFee = claimFee > 0
            }
        end
        print(("[Garages Client Debug] Opening HH garage menu with %d vehicles"):format(#formattedVehicles))
        TriggerEvent('qb-garages:client:OpenGarageListMenu', {
            garageLabel = Config.Garages[data.indexgarage].label,
            vehicles = formattedVehicles
        })
    end, data.indexgarage, data.type, data.category)
end

local function ResolveGarageVehicleStatus(vehicleData)
    local depotPrice = tonumber(vehicleData.depotPrice or 0) or 0
    local isDepotPrice = depotPrice > 0
    local isClaimFee = vehicleData.isClaimFee == true
    local status = 'Unknown'

    if vehicleData.state == 0 then
        if isDepotPrice then
            if vehicleData.type == 'depot' then
                status = ('$%d'):format(math.floor(depotPrice))
            else
                status = isClaimFee and ('Pay Fee: $%d'):format(math.floor(depotPrice)) or 'Out'
            end
        else
            status = 'Out'
        end
    elseif vehicleData.state == 1 then
        if isDepotPrice then
            if vehicleData.type == 'depot' then
                status = ('$%d'):format(math.floor(depotPrice))
            else
                status = isClaimFee and ('Pay Fee: $%d'):format(math.floor(depotPrice)) or 'Drive'
            end
        else
            status = vehicleData.isStoredHere and 'Drive' or 'Stored Elsewhere'
        end
    elseif vehicleData.state == 2 then
        status = 'Impound'
    end

    local canTransfer = vehicleData.state == 1 and (not isDepotPrice) and vehicleData.type ~= 'depot' and (not vehicleData.isStoredHere)
    local canTrack = status == 'Out'
    local canTakeOut = status == 'Drive'
    local canPayAndTakeOut = isDepotPrice

    return {
        status = status,
        canTransfer = canTransfer,
        canTrack = canTrack,
        canTakeOut = canTakeOut,
        canPayAndTakeOut = canPayAndTakeOut,
        depotPrice = depotPrice,
        isClaimFee = isClaimFee
    }
end

local function BuildGarageVehicleActionPayload(vehicleData)
    return {
        vehicle = vehicleData.vehicle,
        garage = vehicleData.garage,
        index = vehicleData.index,
        plate = vehicleData.plate,
        type = vehicleData.type,
        depotPrice = vehicleData.depotPrice,
        stats = {
            fuel = vehicleData.fuel,
            engine = vehicleData.engine,
            body = vehicleData.body
        }
    }
end

RegisterNetEvent('qb-garages:client:OpenGarageListMenu', function(menuData)
    menuData = menuData or ActiveGarageMenuState
    local garageLabel = menuData and menuData.garageLabel or 'Garage'
    local vehicles = menuData and menuData.vehicles or {}

    ActiveGarageMenuState = {
        garageLabel = garageLabel,
        vehicles = vehicles,
        byPlate = {}
    }

    local menu = {
        {
            header = garageLabel,
            txt = ('Vehicles available: %d'):format(#vehicles),
            isMenuHeader = true
        }
    }

    if #vehicles == 0 then
        menu[#menu + 1] = {
            header = 'No Vehicles Found',
            txt = 'No vehicles are available in this garage.',
            isMenuHeader = true
        }
    else
        for _, vehicleData in ipairs(vehicles) do
            local plateKey = tostring(vehicleData.plate or '')
            if plateKey ~= '' then
                ActiveGarageMenuState.byPlate[plateKey] = vehicleData
            end
            local status = ResolveGarageVehicleStatus(vehicleData)
            menu[#menu + 1] = {
                header = ('%s [%s]'):format(vehicleData.vehicleLabel or vehicleData.vehicle or 'Vehicle', vehicleData.plate or 'UNKNOWN'),
                txt = ('%s | %smi | Stored: %s | Fuel %s%% | Engine %s%% | Body %s%%'):format(
                    status.status,
                    tostring(vehicleData.distance or 0),
                    tostring(vehicleData.storedGarageLabel or 'Unknown'),
                    tostring(QBCore.Shared.Round(tonumber(vehicleData.fuel or 0), 0)),
                    tostring(QBCore.Shared.Round(tonumber(vehicleData.engine or 0), 0)),
                    tostring(QBCore.Shared.Round(tonumber(vehicleData.body or 0), 0))
                ),
                params = {
                    event = 'qb-garages:client:OpenGarageVehicleActions',
                    args = { plate = plateKey }
                }
            }
        end
    end

    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit garage menu.',
        params = { event = 'qb-menu:closeMenu' }
    }

    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('qb-garages:client:OpenGarageVehicleActions', function(data)
    local plate = data and tostring(data.plate or '') or ''
    local state = ActiveGarageMenuState
    local vehicleData = state and state.byPlate and state.byPlate[plate] or nil
    if not vehicleData then
        QBCore.Functions.Notify('Vehicle entry not found. Reopen the garage menu.', 'error', 4000)
        return
    end

    local status = ResolveGarageVehicleStatus(vehicleData)
    local menu = {
        {
            header = ('%s [%s]'):format(vehicleData.vehicleLabel or vehicleData.vehicle or 'Vehicle', vehicleData.plate or 'UNKNOWN'),
            txt = ('Status: %s | Stored: %s'):format(status.status, tostring(vehicleData.storedGarageLabel or 'Unknown')),
            isMenuHeader = true
        }
    }

    if status.canTakeOut then
        menu[#menu + 1] = {
            header = 'Take Out Vehicle',
            txt = 'Spawn this vehicle.',
            params = {
                event = 'qb-garages:client:GarageActionTakeOut',
                args = { plate = plate }
            }
        }
    end

    if status.canPayAndTakeOut then
        menu[#menu + 1] = {
            header = status.isClaimFee and ('Pay Claim Fee ($%d) & Take Out'):format(math.floor(status.depotPrice)) or ('Pay Depot ($%d) & Take Out'):format(math.floor(status.depotPrice)),
            txt = 'Pay required fees and spawn this vehicle.',
            params = {
                event = 'qb-garages:client:GarageActionPayAndTakeOut',
                args = { plate = plate }
            }
        }
    end

    if status.canTrack then
        menu[#menu + 1] = {
            header = 'Track Vehicle',
            txt = 'Set waypoint to this vehicle.',
            params = {
                event = 'qb-garages:client:GarageActionTrack',
                args = { plate = plate }
            }
        }
    end

    if status.canTransfer then
        menu[#menu + 1] = {
            header = 'Transfer Vehicle',
            txt = 'Move this vehicle to another garage.',
            params = {
                event = 'qb-garages:client:GarageActionTransfer',
                args = { plate = plate }
            }
        }
    end

    menu[#menu + 1] = {
        header = 'Back',
        txt = 'Return to vehicle list.',
        params = { event = 'qb-garages:client:OpenGarageListMenu' }
    }

    menu[#menu + 1] = {
        header = 'Close',
        txt = 'Exit garage menu.',
        params = { event = 'qb-menu:closeMenu' }
    }

    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('qb-garages:client:GarageActionTakeOut', function(data)
    local plate = data and tostring(data.plate or '') or ''
    local vehicleData = ActiveGarageMenuState and ActiveGarageMenuState.byPlate and ActiveGarageMenuState.byPlate[plate] or nil
    if not vehicleData then
        QBCore.Functions.Notify('Vehicle entry not found. Reopen the garage menu.', 'error', 4000)
        return
    end
    exports['qb-menu']:closeMenu()
    TriggerEvent('qb-garages:client:takeOutGarage', BuildGarageVehicleActionPayload(vehicleData))
end)

RegisterNetEvent('qb-garages:client:GarageActionPayAndTakeOut', function(data)
    local plate = data and tostring(data.plate or '') or ''
    local vehicleData = ActiveGarageMenuState and ActiveGarageMenuState.byPlate and ActiveGarageMenuState.byPlate[plate] or nil
    if not vehicleData then
        QBCore.Functions.Notify('Vehicle entry not found. Reopen the garage menu.', 'error', 4000)
        return
    end
    exports['qb-menu']:closeMenu()
    TriggerServerEvent('qb-garages:server:PayDepotPrice', BuildGarageVehicleActionPayload(vehicleData))
end)

RegisterNetEvent('qb-garages:client:GarageActionTrack', function(data)
    local plate = data and tostring(data.plate or '') or ''
    local vehicleData = ActiveGarageMenuState and ActiveGarageMenuState.byPlate and ActiveGarageMenuState.byPlate[plate] or nil
    if not vehicleData then
        QBCore.Functions.Notify('Vehicle entry not found. Reopen the garage menu.', 'error', 4000)
        return
    end
    exports['qb-menu']:closeMenu()
    TriggerServerEvent('qb-garages:server:trackVehicle', vehicleData.plate)
end)

RegisterNetEvent('qb-garages:client:GarageActionTransfer', function(data)
    local plate = data and tostring(data.plate or '') or ''
    local vehicleData = ActiveGarageMenuState and ActiveGarageMenuState.byPlate and ActiveGarageMenuState.byPlate[plate] or nil
    if not vehicleData then
        QBCore.Functions.Notify('Vehicle entry not found. Reopen the garage menu.', 'error', 4000)
        return
    end

    exports['qb-menu']:closeMenu()

    if GetResourceState('qb-input') ~= 'started' then
        QBCore.Functions.Notify('qb-input is required for vehicle transfer', 'error', 5000)
        return
    end

    local targetOptions = BuildTransferGarageOptions(vehicleData.index, vehicleData.vehicle)
    if #targetOptions == 0 then
        QBCore.Functions.Notify('No valid target garages available for this vehicle', 'error', 5000)
        return
    end

    local transferInput = exports['qb-input']:ShowInput({
        header = 'Transfer Vehicle Garage',
        submitText = 'Transfer',
        inputs = {
            {
                text = 'Target Garage',
                name = 'targetGarage',
                type = 'select',
                options = targetOptions,
                isRequired = true
            }
        }
    })

    if not transferInput or not transferInput.targetGarage then
        return
    end

    QBCore.Functions.TriggerCallback('qb-garages:server:TransferVehicleGarage', function(result)
        if result and result.ok then
            QBCore.Functions.Notify(result.message or 'Vehicle transferred successfully', 'success', 4000)
        else
            QBCore.Functions.Notify((result and result.message) or 'Vehicle transfer failed', 'error', 5000)
        end
    end, vehicleData.plate, vehicleData.index, transferInput.targetGarage)
end)

local function DepositVehicle(veh, data)
    local plate = QBCore.Functions.GetPlate(veh)
    QBCore.Functions.TriggerCallback('qb-garages:server:canDeposit', function(canDeposit)
        if canDeposit then
            local bodyDamage = math.ceil(GetVehicleBodyHealth(veh))
            local engineDamage = math.ceil(GetVehicleEngineHealth(veh))
            local totalFuel = exports[Config.FuelResource]:GetFuel(veh)
            TriggerServerEvent('qb-garages:server:SaveVehicleProps', plate, QBCore.Functions.GetVehicleProperties(veh))
            TriggerServerEvent('qb-garages:server:updateVehicleStats', plate, totalFuel, engineDamage, bodyDamage)
            CheckPlayers(veh)
            if plate then TriggerServerEvent('qb-garages:server:UpdateOutsideVehicle', plate, nil) end
            QBCore.Functions.Notify('Vehicle parked successfully', 'primary', 4500)
        else
            QBCore.Functions.Notify('You do not own this vehicle', 'error', 3500)
        end
    end, plate, data.type, data.indexgarage, 1)
end

local function IsVehicleAllowed(classList, vehicle)
    if not Config.ClassSystem then return true end
    for _, class in ipairs(classList) do
        if GetVehicleClass(vehicle) == class then
            return true
        end
    end
    return false
end

local function CreateBlips(setloc)
    local Garage = AddBlipForCoord(setloc.takeVehicle.x, setloc.takeVehicle.y, setloc.takeVehicle.z)
    SetBlipSprite(Garage, setloc.blipNumber)
    SetBlipDisplay(Garage, 4)
    SetBlipScale(Garage, 0.60)
    SetBlipAsShortRange(Garage, true)
    SetBlipColour(Garage, setloc.blipColor)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(setloc.blipName)
    EndTextCommandSetBlipName(Garage)
end

local function CreateZone(index, garage, zoneType)
    local zone = CircleZone:Create(garage.takeVehicle, 10.0, {
        name = zoneType .. '_' .. index,
        debugPoly = false,
        useZ = true,
        data = {
            indexgarage = index,
            type = garage.type,
            category = garage.category
        }
    })

    return zone
end

local function CreateBlipsZones()
    PlayerData = QBCore.Functions.GetPlayerData()
    PlayerGang = PlayerData.gang
    PlayerJob = PlayerData.job

    for index, garage in pairs(Config.Garages) do
        local zone
        if garage.showBlip then
            CreateBlips(garage)
        end
        if garage.type == 'job' and (PlayerJob.name == garage.job or PlayerJob.type == garage.jobType) then
            zone = CreateZone(index, garage, 'job')
        elseif garage.type == 'gang' and PlayerGang.name == garage.job then
            zone = CreateZone(index, garage, 'gang')
        elseif garage.type == 'depot' then
            zone = CreateZone(index, garage, 'depot')
        elseif garage.type == 'public' then
            zone = CreateZone(index, garage, 'public')
        end

        if zone then
            garageZones[#garageZones + 1] = zone
        end
    end

    local comboZone = ComboZone:Create(garageZones, { name = 'garageCombo', debugPoly = false })

    comboZone:onPlayerInOut(function(isPointInside, _, zone)
        if isPointInside then
            listenForKey = true
            CreateThread(function()
                while listenForKey do
                    Wait(0)
                    if IsControlJustReleased(0, 38) then
                        if GetVehiclePedIsUsing(PlayerPedId()) ~= 0 then
                            if zone.data.type == 'depot' then return end
                            local currentVehicle = GetVehiclePedIsUsing(PlayerPedId())
                            if not IsVehicleAllowed(zone.data.category, currentVehicle) then
                                QBCore.Functions.Notify('Vehicle not allowed in this garage', 'error', 3500)
                                return
                            end
                            DepositVehicle(currentVehicle, zone.data)
                        else
                            OpenGarageMenu(zone.data)
                        end
                    end
                end
            end)

            local displayText = 'Press E to access garage'
            if zone.data.vehicle == 'sea' then
                displayText = 'Press E to access boat garage'
            elseif zone.data.vehicle == 'air' then
                displayText = 'Press E to access hangar'
            elseif zone.data.vehicle == 'rig' then
                displayText = 'Press E to access big rig garage'
            elseif zone.data.type == 'depot' then
                displayText = 'Press E to access impound'
            end
            exports['qb-core']:DrawText(displayText, 'left')
        else
            listenForKey = false
            exports['qb-core']:HideText()
        end
    end)
end

doCarDamage = function(currentVehicle, stats, props)
    local engine = stats.engine + 0.0
    local body = stats.body + 0.0
    SetVehicleEngineHealth(currentVehicle, engine)
    SetVehicleBodyHealth(currentVehicle, body)
    if not next(props) then return end
    if props.doorStatus then
        for k, v in pairs(props.doorStatus) do
            if v then SetVehicleDoorBroken(currentVehicle, tonumber(k), true) end
        end
    end
    if props.tireBurstState then
        for k, v in pairs(props.tireBurstState) do
            if v then SetVehicleTyreBurst(currentVehicle, tonumber(k), true) end
        end
    end
    if props.windowStatus then
        for k, v in pairs(props.windowStatus) do
            if not v then SmashVehicleWindow(currentVehicle, tonumber(k)) end
        end
    end
end

function GetSpawnPoint(garage)
    local location = nil
    if #garage.spawnPoint > 1 then
        local maxTries = #garage.spawnPoint
        for _ = 1, maxTries do
            local randomIndex = math.random(1, #garage.spawnPoint)
            local chosenSpawnPoint = garage.spawnPoint[randomIndex]
            local isOccupied = IsPositionOccupied(
                chosenSpawnPoint.x,
                chosenSpawnPoint.y,
                chosenSpawnPoint.z,
                5.0,   -- range
                false,
                true,  -- checkVehicles
                false, -- checkPeds
                false,
                false,
                0,
                false
            )
            if not isOccupied then
                location = chosenSpawnPoint
                break
            end
        end
    elseif #garage.spawnPoint == 1 then
        location = garage.spawnPoint[1]
    end
    if not location then
        QBCore.Functions.Notify('No available spawn points', 'error')
    end
    return location
end

-- NUI Callbacks

RegisterNUICallback('closeGarage', function(_, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('takeOutVehicle', function(data, cb)
    TriggerEvent('qb-garages:client:takeOutGarage', data)
    cb('ok')
end)

RegisterNUICallback('trackVehicle', function(plate, cb)
    TriggerServerEvent('qb-garages:server:trackVehicle', plate)
    cb('ok')
end)

RegisterNUICallback('takeOutDepo', function(data, cb)
    local depotPrice = data.depotPrice
    if depotPrice ~= 0 then
        TriggerServerEvent('qb-garages:server:PayDepotPrice', data)
    else
        TriggerEvent('qb-garages:client:takeOutGarage', data)
    end
    cb('ok')
end)

RegisterNUICallback('payFee', function(data, cb)
    local depotPrice = data.depotPrice
    if depotPrice ~= 0 then
        TriggerServerEvent('qb-garages:server:PayDepotPrice', data)
    end
    cb('ok')
end)

RegisterNUICallback('transferVehicle', function(data, cb)
    SetNuiFocus(false, false)

    if GetResourceState('qb-input') ~= 'started' then
        QBCore.Functions.Notify('qb-input is required for vehicle transfer', 'error', 5000)
        cb('ok')
        return
    end

    local targetOptions = BuildTransferGarageOptions(data.index, data.vehicle)
    if #targetOptions == 0 then
        QBCore.Functions.Notify('No valid target garages available for this vehicle', 'error', 5000)
        cb('ok')
        return
    end

    local transferInput = exports['qb-input']:ShowInput({
        header = 'Transfer Vehicle Garage',
        submitText = 'Transfer',
        inputs = {
            {
                text = 'Target Garage',
                name = 'targetGarage',
                type = 'select',
                options = targetOptions,
                isRequired = true
            }
        }
    })

    if not transferInput or not transferInput.targetGarage then
        cb('ok')
        return
    end

    QBCore.Functions.TriggerCallback('qb-garages:server:TransferVehicleGarage', function(result)
        if result and result.ok then
            QBCore.Functions.Notify(result.message or 'Vehicle transferred successfully', 'success', 4000)
        else
            QBCore.Functions.Notify((result and result.message) or 'Vehicle transfer failed', 'error', 5000)
        end
    end, data.plate, data.index, transferInput.targetGarage)

    cb('ok')
end)

-- Events

RegisterNetEvent('qb-garages:client:trackVehicle', function(coords)
    SetNewWaypoint(coords.x, coords.y)
end)

RegisterCommand('mycars', function()
    SetTrackedVehicleBlipsEnabled(not trackedVehicleBlipsEnabled)
end, false)

RegisterCommand('mycarblips', function()
    SetTrackedVehicleBlipsEnabled(not trackedVehicleBlipsEnabled)
end, false)

CreateThread(function()
    while true do
        if trackedVehicleBlipsEnabled and LocalPlayer.state.isLoggedIn then
            RefreshTrackedVehicleBlips()
            Wait(7000)
        else
            Wait(1000)
        end
    end
end)

CheckPlate = function(vehicle, plateToSet)
    local vehiclePlate = promise.new()
    CreateThread(function()
        while true do
            Wait(500)
            if GetVehicleNumberPlateText(vehicle) == plateToSet then
                vehiclePlate:resolve(true)
                return
            else
                SetVehicleNumberPlateText(vehicle, plateToSet)
            end
        end
    end)
    return vehiclePlate
end

RegisterNetEvent('qb-garages:client:SnapshotPersonalVehicleProps', function(netId, plate, requestId)
    if type(requestId) ~= 'string' then
        return
    end

    local vehicle = 0
    if netId and NetworkDoesNetworkIdExist(netId) then
        vehicle = NetworkGetEntityFromNetworkId(netId)
    end

    if vehicle == 0 or not DoesEntityExist(vehicle) then
        local pedVehicle = GetVehiclePedIsIn(PlayerPedId(), false)
        if pedVehicle ~= 0 and DoesEntityExist(pedVehicle) then
            local pedPlate = QBCore.Functions.GetPlate(pedVehicle)
            if pedPlate and plate and pedPlate == plate then
                vehicle = pedVehicle
            end
        end
    end

    if vehicle ~= 0 and DoesEntityExist(vehicle) then
        local props = QBCore.Functions.GetVehicleProperties(vehicle)
        if type(props) == 'table' and next(props) then
            TriggerServerEvent('qb-garages:server:SnapshotPersonalVehicleProps', requestId, plate, props)
        end
    end
end)

RegisterNetEvent('qb-garages:client:takeOutGarage', function(data)
    QBCore.Functions.TriggerCallback('qb-garages:server:IsSpawnOk', function(spawn)
        if spawn then
            local location = GetSpawnPoint(data.garage)
            if not location then return end
            QBCore.Functions.TriggerCallback('qb-garages:server:spawnvehicle', function(netId, properties, vehPlate)
                while not NetworkDoesNetworkIdExist(netId) do Wait(10) end
                local veh = NetworkGetEntityFromNetworkId(netId)
                Citizen.Await(CheckPlate(veh, vehPlate))
                QBCore.Functions.SetVehicleProperties(veh, properties)
                exports[Config.FuelResource]:SetFuel(veh, data.stats.fuel)
                TriggerServerEvent('qb-garages:server:updateVehicleState', 0, vehPlate)
                TriggerEvent('vehiclekeys:client:SetOwner', vehPlate)
                if Config.Warp then TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1) end
                if Config.VisuallyDamageCars then doCarDamage(veh, data.stats, properties) end
                SetVehicleEngineOn(veh, true, true, false)
                
                -- Check for undrivable vehicle after spawning
                print(("[Garages Client Debug] Vehicle spawned: Plate %s, Model %s"):format(vehPlate or "Unknown", data.vehicle or "Unknown"))
                TriggerServerEvent('qb-garages:server:checkUndrivableOnSpawn', vehPlate, data.vehicle)
            end, data.plate, data.vehicle, location, true)
        else
            QBCore.Functions.Notify('Vehicle not in depot', 'error', 5000)
        end
    end, data.plate, data.type)
end)

-- Housing calls

local houseGarageZones = {}
local listenForKeyHouse = false
local houseComboZones = nil

local function CreateHouseZone(index, garage, zoneType)
    local houseZone = CircleZone:Create(garage.takeVehicle, 5.0, {
        name = zoneType .. '_' .. index,
        debugPoly = false,
        useZ = true,
        data = {
            indexgarage = index,
            type = zoneType,
            category = garage.category
        }
    })

    if houseZone then
        houseGarageZones[#houseGarageZones + 1] = houseZone

        if not houseComboZones then
            houseComboZones = ComboZone:Create(houseGarageZones, { name = 'houseComboZones', debugPoly = false })
        else
            houseComboZones:AddZone(houseZone)
        end
    end

    houseComboZones:onPlayerInOut(function(isPointInside, _, zone)
        if isPointInside then
            listenForKeyHouse = true
            CreateThread(function()
                while listenForKeyHouse do
                    Wait(0)
                    if IsControlJustReleased(0, 38) then
                        if GetVehiclePedIsUsing(PlayerPedId()) ~= 0 then
                            local currentVehicle = GetVehiclePedIsUsing(PlayerPedId())
                            DepositVehicle(currentVehicle, zone.data)
                        else
                            OpenGarageMenu(zone.data)
                        end
                    end
                end
            end)
            exports['qb-core']:DrawText('Press E to access house garage', 'left')
        else
            listenForKeyHouse = false
            exports['qb-core']:HideText()
        end
    end)
end

local function ZoneExists(zoneName)
    for _, zone in ipairs(houseGarageZones) do
        if zone.name == zoneName then
            return true
        end
    end
    return false
end

local function RemoveHouseZone(zoneName)
    local removedZone = houseComboZones:RemoveZone(zoneName)
    if removedZone then
        removedZone:destroy()
    end
    for index, zone in ipairs(houseGarageZones) do
        if zone.name == zoneName then
            table.remove(houseGarageZones, index)
            break
        end
    end
end

RegisterNetEvent('qb-garages:client:setHouseGarage', function(house, hasKey) -- event sent periodically from housing
    if not house then return end
    local formattedHouseName = string.gsub(string.lower(house), ' ', '')
    local zoneName = 'house_' .. formattedHouseName
    if Config.Garages[formattedHouseName] then
        if hasKey and not ZoneExists(zoneName) then
            CreateHouseZone(formattedHouseName, Config.Garages[formattedHouseName], 'house')
        elseif not hasKey and ZoneExists(zoneName) then
            RemoveHouseZone(zoneName)
        end
    else
        QBCore.Functions.TriggerCallback('qb-garages:server:getHouseGarage', function(garageInfo) -- create garage if not exist
            if not garageInfo.garage then return end
            local garageCoords = json.decode(garageInfo.garage)
            Config.Garages[formattedHouseName] = {
                houseName = house,
                takeVehicle = vector3(garageCoords.x, garageCoords.y, garageCoords.z),
                spawnPoint = {
                    vector4(garageCoords.x, garageCoords.y, garageCoords.z, garageCoords.w or garageCoords.h)
                },
                label = garageInfo.label,
                type = 'house',
                category = Config.VehicleClass['all']
            }
            TriggerServerEvent('qb-garages:server:syncGarage', Config.Garages)
        end, house)
    end
end)

RegisterNetEvent('qb-garages:client:houseGarageConfig', function(houseGarages)
    for houseName, garageConfig in pairs(houseGarages) do
        local formattedHouseName = string.gsub(string.lower(garageConfig.label), ' ', '')
        if garageConfig.takeVehicle and garageConfig.takeVehicle.x and garageConfig.takeVehicle.y and garageConfig.takeVehicle.z and garageConfig.takeVehicle.w then
            Config.Garages[formattedHouseName] = {
                houseName = houseName,
                takeVehicle = vector3(garageConfig.takeVehicle.x, garageConfig.takeVehicle.y, garageConfig.takeVehicle.z),
                spawnPoint = {
                    vector4(garageConfig.takeVehicle.x, garageConfig.takeVehicle.y, garageConfig.takeVehicle.z, garageConfig.takeVehicle.w)
                },
                label = garageConfig.label,
                type = 'house',
                category = Config.VehicleClass['all']
            }
        end
    end
    TriggerServerEvent('qb-garages:server:syncGarage', Config.Garages)
end)

RegisterNetEvent('qb-garages:client:addHouseGarage', function(house, garageInfo) -- event from housing on garage creation
    local formattedHouseName = string.gsub(string.lower(house), ' ', '')
    Config.Garages[formattedHouseName] = {
        houseName = house,
        takeVehicle = vector3(garageInfo.takeVehicle.x, garageInfo.takeVehicle.y, garageInfo.takeVehicle.z),
        spawnPoint = {
            vector4(garageInfo.takeVehicle.x, garageInfo.takeVehicle.y, garageInfo.takeVehicle.z, garageInfo.takeVehicle.w)
        },
        label = garageInfo.label,
        type = 'house',
        category = Config.VehicleClass['all']
    }
    TriggerServerEvent('qb-garages:server:syncGarage', Config.Garages)
end)

-- Handlers

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    PersonalVehicleDebug(('OnPlayerLoaded fired: loggedIn=%s ped=%s'):format(
        tostring(LocalPlayer.state.isLoggedIn),
        tostring(PlayerPedId())
    ))
    personalVehicleSpawnAttempted = false
    CreateBlipsZones()
    if autoEnableTrackedVehicleBlips then
        SetTrackedVehicleBlipsEnabled(true, true)
    end
    TryAutoSpawnPersonalVehicle()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PersonalVehicleDebug('OnPlayerUnload fired: resetting personal vehicle attempt state')
    personalVehicleSpawnAttempted = false
    ClearPersonalVehicleBlip()
    trackedVehicleBlipsEnabled = false
    ClearTrackedVehicleBlips()
end)

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    PersonalVehicleDebug(('resource started: loggedIn=%s'):format(tostring(LocalPlayer.state.isLoggedIn)))
    CreateBlipsZones()
    if LocalPlayer.state.isLoggedIn then
        if autoEnableTrackedVehicleBlips then
            SetTrackedVehicleBlipsEnabled(true, true)
        end
        personalVehicleSpawnAttempted = false
        TryAutoSpawnPersonalVehicle()
    end
end)

RegisterNetEvent('QBCore:Client:OnGangUpdate', function(gang)
    PlayerGang = gang
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerJob = job
end)
