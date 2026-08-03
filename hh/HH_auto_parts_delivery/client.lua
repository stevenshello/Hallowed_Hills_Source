local QBCore = exports[Config.CoreName]:GetCoreObject()

local depotPeds = {}
local depotBlips = {}
local npcRuntimeOffsets = {}
local currentMenuDepotId = nil
local activeJob = nil
local activeVehicle = nil
local activeVehicleNet = nil
local selectedVehicleId = nil
local currentDropBlip = nil
local returnBlip = nil
local lastEInteract = 0

local function Debug(msg)
    if Config.Debug then
        print(('[HH_auto_parts_delivery][client] %s'):format(msg))
    end
end

local function Notify(message, notifyType, length)
    QBCore.Functions.Notify(('%s: %s'):format(Config.Branding.NotifyPrefix, message), notifyType or 'primary', length or 5000)
end

local function LoadModel(model)
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash)
    local timeout = GetGameTimer() + 8000
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() > timeout then return nil end
    end
    return hash
end

local function ResourceStarted(resourceName)
    return GetResourceState(resourceName) == 'started'
end

local function CoerceVec3(coords)
    if type(coords) == 'vector3' then return coords end
    return vector3(coords.x + 0.0, coords.y + 0.0, coords.z + 0.0)
end

local function DrawText3D(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(210, 165, 255, 230)
    SetTextCentre(true)
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function ShowHelpText(text)
    BeginTextCommandDisplayHelp('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayHelp(0, false, true, 1)
end

local function EKeyPressed()
    local key = Config.ControlKey or 38
    if IsControlJustPressed(0, key) or IsControlJustReleased(0, key) then
        local now = GetGameTimer()
        if now - lastEInteract > 350 then
            lastEInteract = now
            return true
        end
    end
    return false
end

local function SetGps(coords)
    if Config.UseManualPlayerWaypoint then
        SetNewWaypoint(coords.x + 0.0, coords.y + 0.0)
    end
end

local function ClearBlip(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
end

local function MergeConfig(defaults, override)
    local result = {}
    if defaults then
        for k, v in pairs(defaults) do result[k] = v end
    end
    if override then
        for k, v in pairs(override) do result[k] = v end
    end
    return result
end

local function GetDepotById(depotId)
    for _, depot in ipairs(Config.Depots) do
        if depot.id == depotId then return depot end
    end
    return nil
end

local function GetDepotNpcConfig(depot)
    return MergeConfig(Config.DepotDefaults.NPC, depot and depot.npc or nil)
end

local function GetDepotBlipConfig(depot)
    return MergeConfig(Config.DepotDefaults.Blip, depot and depot.blip or nil)
end

local function GetDepotVehicleSpawn(depot)
    return MergeConfig(Config.DepotDefaults.VehicleSpawn, depot and depot.vehicleSpawn or nil)
end

local function NormalizeDepotArg(data)
    if type(data) == 'table' then
        if data.depotId then return data.depotId end
        if data.id then return data.id end
        if data[1] then return data[1] end
    end
    if type(data) == 'string' then return data end
    return currentMenuDepotId or (Config.Depots[1] and Config.Depots[1].id)
end

local function GetPedSpawnCoords(npc)
    local coords = npc.coords
    local x, y, z, h = coords.x + 0.0, coords.y + 0.0, coords.z + 0.0, coords.w + 0.0
    local offset = npc.zOffset or 0.0

    if npc.useGroundSnap then
        RequestCollisionAtCoord(x, y, z)
        local foundGround, groundZ = false, z
        local timeout = GetGameTimer() + 2500
        while GetGameTimer() < timeout do
            RequestCollisionAtCoord(x, y, z)
            foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z + 3.0, false)
            if foundGround then break end
            Wait(50)
        end
        if foundGround then z = groundZ end
    end

    return vector4(x, y, z + offset, h)
end

local function ApplyNpcRuntimeHeight(depotId)
    local depot = GetDepotById(depotId)
    local ped = depotPeds[depotId]
    if not depot or not ped or ped == 0 or not DoesEntityExist(ped) then return end

    local npc = GetDepotNpcConfig(depot)
    local base = npc.coords
    local offset = npcRuntimeOffsets[depotId]
    if offset == nil then offset = npc.zOffset or 0.0 end
    local z = (base.z + 0.0) + offset

    FreezeEntityPosition(ped, false)
    SetEntityCoordsNoOffset(ped, base.x + 0.0, base.y + 0.0, z, false, false, false)
    SetEntityHeading(ped, base.w + 0.0)
    FreezeEntityPosition(ped, true)
end

local function GetNearestDepotId(maxDistance)
    local ped = PlayerPedId()
    local pcoords = GetEntityCoords(ped)
    local bestId, bestDist = nil, maxDistance or 20.0

    for _, depot in ipairs(Config.Depots) do
        local npc = GetDepotNpcConfig(depot)
        local checkCoords
        local depotPed = depotPeds[depot.id]
        if depotPed and DoesEntityExist(depotPed) then
            checkCoords = GetEntityCoords(depotPed)
        elseif npc.coords then
            checkCoords = vector3(npc.coords.x, npc.coords.y, npc.coords.z)
        end

        if checkCoords then
            local dist = #(pcoords - checkCoords)
            if dist < bestDist then
                bestDist = dist
                bestId = depot.id
            end
        end
    end

    return bestId
end

local function GetNearestDepot(maxDistance)
    local depotId = GetNearestDepotId(maxDistance)
    if not depotId then return nil, nil end
    return depotId, GetDepotById(depotId)
end

local function TuneNpcHeight(delta)
    local depotId = GetNearestDepotId(25.0)
    if not depotId then
        Notify('Stand near the depot NPC you want to tune.', 'error')
        return
    end

    local depot = GetDepotById(depotId)
    local npc = GetDepotNpcConfig(depot)
    if npcRuntimeOffsets[depotId] == nil then npcRuntimeOffsets[depotId] = npc.zOffset or 0.0 end
    npcRuntimeOffsets[depotId] = npcRuntimeOffsets[depotId] + delta
    ApplyNpcRuntimeHeight(depotId)

    local text = ('%s temporary zOffset: %.2f. Put this in that depot npc.zOffset if it looks right.'):format(depot.label or depotId, npcRuntimeOffsets[depotId])
    print('[HH_auto_parts_delivery] ' .. text)
    Notify(text, 'primary', 7500)
end

RegisterCommand('apnpcup', function()
    local depotId = GetNearestDepotId(25.0)
    local depot = depotId and GetDepotById(depotId)
    local npc = depot and GetDepotNpcConfig(depot) or Config.DepotDefaults.NPC
    TuneNpcHeight(npc.heightTuneStep or 0.10)
end, false)

RegisterCommand('apnpcdown', function()
    local depotId = GetNearestDepotId(25.0)
    local depot = depotId and GetDepotById(depotId)
    local npc = depot and GetDepotNpcConfig(depot) or Config.DepotDefaults.NPC
    TuneNpcHeight(-1.0 * (npc.heightTuneStep or 0.10))
end, false)

RegisterCommand('apnpcz', function()
    local depotId = GetNearestDepotId(25.0)
    if not depotId then
        Notify('Stand near the depot NPC you want to check.', 'error')
        return
    end

    local depot = GetDepotById(depotId)
    local npc = GetDepotNpcConfig(depot)
    local offset = npcRuntimeOffsets[depotId]
    if offset == nil then offset = npc.zOffset or 0.0 end
    local text = ('%s current NPC zOffset: %.2f'):format(depot.label or depotId, offset)
    print('[HH_auto_parts_delivery] ' .. text)
    Notify(text, 'primary', 6500)
end, false)

local function CreateDepotBlip(depot)
    local blipCfg = GetDepotBlipConfig(depot)
    if not blipCfg.enabled then return end

    local npc = GetDepotNpcConfig(depot)
    local coords = npc.coords
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, blipCfg.sprite)
    SetBlipDisplay(blip, 4)
    SetBlipScale(blip, blipCfg.scale)
    SetBlipColour(blip, blipCfg.color)
    SetBlipAsShortRange(blip, true)

    -- Same sprite/color/name = one clean pause-map legend entry while all depot icons remain visible.
    local label = blipCfg.label or depot.label or 'HH Auto Parts'
    if Config.CombineDepotBlipLegend then
        label = Config.CombinedDepotBlipLabel or 'HH Auto Parts Delivery'
    end

    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(label)
    EndTextCommandSetBlipName(blip)
    depotBlips[depot.id] = blip
end

local function GetDepotColor(depotId)
    local depot = GetDepotById(depotId)
    local blipCfg = GetDepotBlipConfig(depot)
    return blipCfg.color or Config.DepotDefaults.Blip.color or 27
end

local function SetDropBlip(drop)
    local coords = CoerceVec3(drop.coords)
    drop.coords = coords
    ClearBlip(currentDropBlip)
    currentDropBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(currentDropBlip, 1)
    SetBlipColour(currentDropBlip, GetDepotColor(activeJob and activeJob.depotId))
    SetBlipScale(currentDropBlip, 0.82)
    SetBlipAsShortRange(currentDropBlip, false)
    SetBlipRoute(currentDropBlip, Config.UseYellowRouteLine)
    SetBlipRouteColour(currentDropBlip, GetDepotColor(activeJob and activeJob.depotId))
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(drop.label or 'Auto Parts Drop')
    EndTextCommandSetBlipName(currentDropBlip)
    SetGps(coords)
end

local function SetReturnBlip()
    ClearBlip(currentDropBlip)
    ClearBlip(returnBlip)

    local depot = activeJob and activeJob.depot
    if not depot then return end
    local coords = CoerceVec3(depot.coords)

    returnBlip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(returnBlip, 1)
    SetBlipColour(returnBlip, GetDepotColor(activeJob.depotId))
    SetBlipScale(returnBlip, 0.82)
    SetBlipAsShortRange(returnBlip, false)
    SetBlipRoute(returnBlip, Config.UseYellowRouteLine)
    SetBlipRouteColour(returnBlip, GetDepotColor(activeJob.depotId))
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString('Return Auto Parts Van')
    EndTextCommandSetBlipName(returnBlip)
    SetGps(coords)
end

local function CleanupJobVehicle()
    if activeVehicle and DoesEntityExist(activeVehicle) then
        NetworkRequestControlOfEntity(activeVehicle)
        SetEntityAsMissionEntity(activeVehicle, true, true)
        DeleteVehicle(activeVehicle)
    end
    activeVehicle = nil
    activeVehicleNet = nil
end

local function CleanupJob()
    ClearBlip(currentDropBlip)
    ClearBlip(returnBlip)
    currentDropBlip = nil
    returnBlip = nil
    activeJob = nil
    CleanupJobVehicle()
end

local function GetSelectedVehicle(profile)
    if selectedVehicleId then return selectedVehicleId end
    if profile and profile.selected_vehicle then return profile.selected_vehicle end
    return Config.Vehicles[1].id
end

local function GetVehicleById(vehicleId)
    for _, vehicle in ipairs(Config.Vehicles) do
        if vehicle.id == vehicleId then return vehicle end
    end
    return Config.Vehicles[1]
end

local function SetVehicleFuel(vehicle, spawnCfg)
    if spawnCfg.fullFuel == false then return end
    local fuel = 100.0
    if ResourceStarted('LegacyFuel') then
        exports['LegacyFuel']:SetFuel(vehicle, fuel)
    elseif ResourceStarted('ps-fuel') then
        exports['ps-fuel']:SetFuel(vehicle, fuel)
    elseif ResourceStarted('qb-fuel') then
        exports['qb-fuel']:SetFuel(vehicle, fuel)
    else
        SetVehicleFuelLevel(vehicle, fuel)
    end
end

local function GiveVehicleKeys(vehicle)
    local plate = QBCore.Functions.GetPlate(vehicle)
    TriggerEvent('vehiclekeys:client:SetOwner', plate)
    TriggerServerEvent('qb-vehiclekeys:server:AcquireVehicleKeys', plate)
end

local function SpawnWorkVehicle(depotId, vehicleId)
    local depot = GetDepotById(depotId)
    if not depot then
        Notify('Invalid depot vehicle spawn.', 'error')
        return false
    end

    local spawnCfg = GetDepotVehicleSpawn(depot)
    local spawn = spawnCfg.coords
    local vehicleInfo = GetVehicleById(vehicleId)

    if IsAnyVehicleNearPoint(spawn.x, spawn.y, spawn.z, spawnCfg.clearRadius or 5.0) then
        Notify('Vehicle spawn is blocked. Clear the parking spot and try again.', 'error')
        return false
    end

    local hash = LoadModel(vehicleInfo.model)
    if not hash then
        Notify(('Vehicle model missing or invalid: %s'):format(vehicleInfo.model), 'error')
        return false
    end

    local vehicle = CreateVehicle(hash, spawn.x, spawn.y, spawn.z, spawn.w, true, false)
    if not vehicle or vehicle == 0 then
        Notify('The work vehicle failed to spawn.', 'error')
        return false
    end

    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleOnGroundProperly(vehicle)
    SetVehicleEngineOn(vehicle, true, true, false)
    SetVehicleDirtLevel(vehicle, 0.0)
    SetVehicleNumberPlateText(vehicle, ((spawnCfg.platePrefix or 'HHAP') .. tostring(math.random(100, 999))))
    SetVehicleDoorsLocked(vehicle, 1)
    SetVehicleFuel(vehicle, spawnCfg)
    GiveVehicleKeys(vehicle)
    TaskWarpPedIntoVehicle(PlayerPedId(), vehicle, -1)

    activeVehicle = vehicle
    activeVehicleNet = NetworkGetNetworkIdFromEntity(vehicle)
    SetNetworkIdCanMigrate(activeVehicleNet, true)
    SetModelAsNoLongerNeeded(hash)
    return true
end

local function OpenMainMenu(depotId)
    depotId = NormalizeDepotArg(depotId)
    local depot = GetDepotById(depotId)
    if not depot then return Notify('Invalid auto parts depot.', 'error') end
    currentMenuDepotId = depotId

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:getProfile', function(data)
        if not data or not data.ok then
            Notify(data and data.message or 'Could not load profile.', 'error')
            return
        end

        selectedVehicleId = GetSelectedVehicle(data.profile)
        local profile = data.profile
        local levelLine = ('%s • Level %s / 30 • XP %s'):format(depot.label, profile.level, profile.xp)
        if profile.next_level_xp then
            levelLine = levelLine .. (' • Next: %s XP'):format(profile.next_level_xp)
        else
            levelLine = levelLine .. ' • MAX LEVEL'
        end

        local menu = {
            {
                header = depot.menuHeader or Config.Branding.Header,
                txt = levelLine,
                icon = 'fas fa-warehouse',
                isMenuHeader = true,
            },
            {
                header = 'Start Delivery Run',
                txt = 'Pick a route from this depot board.',
                icon = 'fas fa-route',
                params = { event = 'HH_auto_parts_delivery:client:openRouteMenu', args = { depotId = depotId } }
            },
            {
                header = 'Vehicle Selector',
                txt = ('Current: %s'):format(GetVehicleById(selectedVehicleId).label),
                icon = 'fas fa-truck',
                params = { event = 'HH_auto_parts_delivery:client:openVehicleMenu', args = { depotId = depotId } }
            },
        }

        if Config.Drivers.enabled then
            menu[#menu + 1] = {
                header = 'Hireable Drivers',
                txt = ('Drivers: %s/%s • Passive pay every %s min'):format(profile.drivers, profile.max_drivers, Config.Drivers.tickMinutes),
                icon = 'fas fa-users-gear',
                params = { event = 'HH_auto_parts_delivery:client:openDriverMenu', args = { depotId = depotId } }
            }
        end

        if activeJob then
            menu[#menu + 1] = {
                header = 'End Current Run',
                txt = 'Cancel the active delivery job and remove the work van.',
                icon = 'fas fa-ban',
                params = { event = 'HH_auto_parts_delivery:client:cancelJob' }
            }
        end

        menu[#menu + 1] = { header = 'Close', icon = 'fas fa-xmark', params = { event = 'qb-menu:client:closeMenu' } }
        exports[Config.MenuName]:openMenu(menu)
    end)
end

RegisterNetEvent('HH_auto_parts_delivery:client:openMainMenu', function(data)
    OpenMainMenu(NormalizeDepotArg(data))
end)

RegisterCommand('apmenu', function()
    local depotId = GetNearestDepotId(Config.CommandOpenDistance or 12.0)
    if not depotId then
        Notify('No auto parts depot nearby.', 'error')
        return
    end
    OpenMainMenu(depotId)
end, false)

RegisterCommand('autoparts', function()
    ExecuteCommand('apmenu')
end, false)

RegisterCommand('apdebug', function()
    local depotId, depot = GetNearestDepot(Config.CommandOpenDistance or 25.0)
    if not depotId or not depot then
        print('[HH_auto_parts_delivery] No depot nearby for debug.')
        Notify('No auto parts depot nearby for debug.', 'error')
        return
    end

    local npc = GetDepotNpcConfig(depot)
    local depotPed = depotPeds[depot.id]
    local pedExists = depotPed and DoesEntityExist(depotPed)
    local pcoords = GetEntityCoords(PlayerPedId())
    local dcoords = pedExists and GetEntityCoords(depotPed) or vector3(npc.coords.x, npc.coords.y, npc.coords.z)
    local dist = #(pcoords - dcoords)

    local text = ('Nearest depot: %s | ped=%s | dist=%.2f | qb-target=%s | E fallback=%s'):format(
        depot.label or depot.id,
        tostring(pedExists),
        dist,
        tostring(ResourceStarted(Config.TargetName)),
        tostring(Config.EnableEKeyFallback ~= false)
    )
    print('[HH_auto_parts_delivery] ' .. text)
    Notify(text, 'primary', 8500)
end, false)



RegisterCommand('apdropdebug', function()
    if not activeJob or not activeJob.currentDrop then
        Notify('No active auto parts drop to debug.', 'error')
        return
    end

    local c = CoerceVec3(activeJob.currentDrop.coords)
    local text = ('Current drop: %s | coords %.2f, %.2f, %.2f | stop %s/%s'):format(
        activeJob.currentDrop.label or 'unknown',
        c.x, c.y, c.z,
        activeJob.currentIndex or 0,
        activeJob.totalDrops or 0
    )
    print('[HH_auto_parts_delivery] ' .. text)
    Notify(text, 'primary', 9000)
end, false)

RegisterNetEvent('HH_auto_parts_delivery:client:openVehicleMenu', function(data)
    local depotId = NormalizeDepotArg(data)
    currentMenuDepotId = depotId

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:getProfile', function(result)
        if not result or not result.ok then return Notify('Could not load vehicles.', 'error') end
        local profile = result.profile
        local menu = {
            { header = '🟣 Parts Van Selector', txt = 'Unlocked vehicles scale with job level.', icon = 'fas fa-truck-fast', isMenuHeader = true }
        }
        for _, vehicle in ipairs(Config.Vehicles) do
            local unlocked = profile.level >= vehicle.unlockLevel
            menu[#menu + 1] = {
                header = vehicle.label .. (selectedVehicleId == vehicle.id and ' ✅' or ''),
                txt = unlocked and vehicle.description or ('Locked until level %s'):format(vehicle.unlockLevel),
                icon = unlocked and 'fas fa-truck' or 'fas fa-lock',
                disabled = not unlocked,
                params = { event = 'HH_auto_parts_delivery:client:selectVehicle', args = { vehicleId = vehicle.id, depotId = depotId } }
            }
        end
        menu[#menu + 1] = { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_auto_parts_delivery:client:openMainMenu', args = { depotId = depotId } } }
        exports[Config.MenuName]:openMenu(menu)
    end)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:selectVehicle', function(data)
    local vehicleId = type(data) == 'table' and data.vehicleId or data
    local depotId = type(data) == 'table' and data.depotId or currentMenuDepotId

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:setSelectedVehicle', function(result)
        if result and result.ok then
            selectedVehicleId = vehicleId
            Notify(('Selected %s.'):format(GetVehicleById(vehicleId).label), 'success')
            OpenMainMenu(depotId)
        else
            Notify(result and result.message or 'Could not select vehicle.', 'error')
        end
    end, vehicleId)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:openRouteMenu', function(data)
    local depotId = NormalizeDepotArg(data)
    local depot = GetDepotById(depotId)
    if not depot then return Notify('Invalid auto parts depot.', 'error') end
    currentMenuDepotId = depotId

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:getProfile', function(result)
        if not result or not result.ok then return Notify('Could not load routes.', 'error') end
        local profile = result.profile
        local menu = {
            { header = '🟣 Delivery Route Board', txt = depot.label .. ' • More stops = better money.', icon = 'fas fa-clipboard-list', isMenuHeader = true }
        }
        for _, route in ipairs(depot.routes or {}) do
            local unlocked = profile.level >= route.unlockLevel
            local payText = ('$%s-$%s/drop • Bonus $%s • %s stops'):format(route.minPay, route.maxPay, route.completionBonus, #route.drops)
            menu[#menu + 1] = {
                header = route.label,
                txt = unlocked and (route.description .. ' • ' .. payText) or ('Locked until level %s'):format(route.unlockLevel),
                icon = unlocked and 'fas fa-location-dot' or 'fas fa-lock',
                disabled = not unlocked,
                params = { event = 'HH_auto_parts_delivery:client:startRoute', args = { depotId = depotId, routeId = route.id } }
            }
        end
        menu[#menu + 1] = { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_auto_parts_delivery:client:openMainMenu', args = { depotId = depotId } } }
        exports[Config.MenuName]:openMenu(menu)
    end)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:startRoute', function(data)
    if activeJob then
        Notify('You already have a parts run active.', 'error')
        return
    end

    local depotId = type(data) == 'table' and data.depotId or currentMenuDepotId
    local routeId = type(data) == 'table' and data.routeId or data
    local vehicleId = selectedVehicleId or Config.Vehicles[1].id

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:startRoute', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Could not start route.', 'error')
            return
        end

        if not SpawnWorkVehicle(depotId, vehicleId) then
            TriggerServerEvent('HH_auto_parts_delivery:server:cancelRoute')
            return
        end

        activeJob = result.job
        SetDropBlip(activeJob.currentDrop)
        Notify(('Loaded %s from %s. Deliver stop 1 of %s.'):format(activeJob.routeLabel, activeJob.depotLabel, activeJob.totalDrops), 'success', 6500)
    end, depotId, routeId, vehicleId)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:openDriverMenu', function(data)
    local depotId = NormalizeDepotArg(data)
    currentMenuDepotId = depotId

    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:getProfile', function(result)
        if not result or not result.ok then return Notify('Could not load driver info.', 'error') end
        local p = result.profile
        local menu = {
            {
                header = '🟣 Hireable Parts Drivers',
                txt = ('Drivers: %s/%s • Est. pay: $%s every %s min'):format(p.drivers, p.max_drivers, p.driver_tick_pay, Config.Drivers.tickMinutes),
                icon = 'fas fa-users-gear',
                isMenuHeader = true,
            },
            {
                header = 'Hire Driver',
                txt = p.drivers >= p.max_drivers and 'No more drivers unlocked yet.' or ('Cost: $%s bank/cash'):format(p.next_driver_cost),
                icon = p.drivers >= p.max_drivers and 'fas fa-lock' or 'fas fa-user-plus',
                disabled = p.drivers >= p.max_drivers,
                params = { event = 'HH_auto_parts_delivery:client:hireDriver', args = { depotId = depotId } }
            },
            { header = 'Back', icon = 'fas fa-arrow-left', params = { event = 'HH_auto_parts_delivery:client:openMainMenu', args = { depotId = depotId } } }
        }
        exports[Config.MenuName]:openMenu(menu)
    end)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:hireDriver', function(data)
    local depotId = NormalizeDepotArg(data)
    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:hireDriver', function(result)
        if result and result.ok then
            Notify(('Driver hired. You now have %s driver(s).'):format(result.drivers), 'success')
            TriggerEvent('HH_auto_parts_delivery:client:openDriverMenu', { depotId = depotId })
        else
            Notify(result and result.message or 'Could not hire driver.', 'error')
        end
    end)
end)

RegisterNetEvent('HH_auto_parts_delivery:client:cancelJob', function()
    TriggerServerEvent('HH_auto_parts_delivery:server:cancelRoute')
    CleanupJob()
    Notify('Delivery run cancelled.', 'primary')
end)

RegisterNetEvent('HH_auto_parts_delivery:client:driverPayout', function(amount, xp)
    Notify(('Your hired drivers completed parts runs: +$%s bank, +%s XP.'):format(amount, xp), 'success', 6500)
end)

local function CompleteDrop()
    if not activeJob then return end
    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:completeDrop', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Drop failed validation.', 'error')
            return
        end

        Notify(('+$%s bank • +%s XP'):format(result.pay, result.xp), 'success')
        if result.level_up then
            Notify(('Level up! You are now Auto Parts level %s.'):format(result.level), 'success', 8500)
        end

        if result.finishedDrops then
            activeJob.currentIndex = activeJob.totalDrops + 1
            SetReturnBlip()
            Notify(('All parts delivered. Return the work vehicle to %s for your route bonus.'):format(activeJob.depotLabel or 'the depot'), 'primary', 6500)
        else
            activeJob.currentIndex = result.currentIndex
            activeJob.currentDrop = result.currentDrop
            SetDropBlip(activeJob.currentDrop)
            Notify(('Next stop: %s (%s/%s)'):format(activeJob.currentDrop.label, activeJob.currentIndex, activeJob.totalDrops), 'primary', 6500)
        end
    end)
end

local function FinishRoute()
    QBCore.Functions.TriggerCallback('HH_auto_parts_delivery:server:finishRoute', function(result)
        if not result or not result.ok then
            Notify(result and result.message or 'Could not finish route.', 'error')
            return
        end
        Notify(('Route complete: +$%s bank bonus • +%s XP'):format(result.pay, result.xp), 'success', 7500)
        if result.level_up then
            Notify(('Level up! You are now Auto Parts level %s.'):format(result.level), 'success', 8500)
        end
        CleanupJob()
    end)
end

local function SpawnDepotPed(depot)
    local depotId = depot.id
    local npc = GetDepotNpcConfig(depot)
    if not npc.enabled then return end
    if not npc.coords then
        print('[HH_auto_parts_delivery] Missing NPC coords for depot: ' .. tostring(depotId))
        return
    end

    local hash = LoadModel(npc.model)
    if not hash then
        print('[HH_auto_parts_delivery] NPC model failed to load for ' .. tostring(depotId) .. ': ' .. tostring(npc.model))
        return
    end

    local coords = GetPedSpawnCoords(npc)
    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    local ped = CreatePed(0, hash, coords.x, coords.y, coords.z, coords.w, false, false)

    if ped and ped ~= 0 then
        SetEntityCoordsNoOffset(ped, coords.x, coords.y, coords.z, false, false, false)
        SetEntityHeading(ped, coords.w)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        TaskStartScenarioInPlace(ped, npc.scenario, 0, true)
        depotPeds[depotId] = ped

        if Config.EnableTarget ~= false and ResourceStarted(Config.TargetName) then
            exports[Config.TargetName]:AddTargetEntity(ped, {
                options = {
                    {
                        icon = npc.targetIcon,
                        label = npc.targetLabel or 'Auto Parts Delivery',
                        action = function()
                            OpenMainMenu(depotId)
                        end,
                    }
                },
                distance = 2.5
            })
        end
    end

    SetModelAsNoLongerNeeded(hash)
end

CreateThread(function()
    for _, depot in ipairs(Config.Depots) do
        SpawnDepotPed(depot)
        CreateDepotBlip(depot)
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local pcoords = GetEntityCoords(ped)

        for _, depot in ipairs(Config.Depots) do
            local depotPed = depotPeds[depot.id]
            local npc = GetDepotNpcConfig(depot)
            if depotPed and DoesEntityExist(depotPed) then
                local npcCoords = GetEntityCoords(depotPed)
                local dist = #(pcoords - npcCoords)
                if dist < 10.0 then
                    sleep = 0
                    if Config.EnableEKeyFallback ~= false and dist < (npc.fallbackDistance or 2.2) then
                        local label = npc.fallbackLabel or ('[E] ' .. (depot.label or 'Auto Parts Delivery'))
                        DrawText3D(vector3(npcCoords.x, npcCoords.y, npcCoords.z + 1.0), label)
                        ShowHelpText(label)
                        if EKeyPressed() then
                            OpenMainMenu(depot.id)
                        end
                    end
                end
            end
        end

        if activeJob then
            if activeJob.currentIndex <= activeJob.totalDrops and activeJob.currentDrop then
                local dropCoords = CoerceVec3(activeJob.currentDrop.coords)
                activeJob.currentDrop.coords = dropCoords
                local dist = #(pcoords - dropCoords)
                if dist < 35.0 then
                    sleep = 0
                    if Config.DeliveryMarker then
                        DrawMarker(2, dropCoords.x, dropCoords.y, dropCoords.z + 0.25, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.35, 0.35, 0.35, 145, 70, 255, 160, false, true, 2, false, nil, nil, false)
                    end
                    if dist < Config.DeliveryInteractDistance then
                        DrawText3D(vector3(dropCoords.x, dropCoords.y, dropCoords.z + 0.65), '[E] Drop off auto parts')
                        if EKeyPressed() then
                            if Config.RequireOutOfVehicleToDeliver and IsPedInAnyVehicle(ped, false) then
                                Notify('Hop out and unload the parts crate.', 'error')
                            elseif Config.RequireWorkVehicleForDelivery and (not activeVehicle or not DoesEntityExist(activeVehicle) or #(GetEntityCoords(activeVehicle) - dropCoords) > Config.VehicleDeliveryDistance) then
                                Notify('Bring the work vehicle closer to the drop.', 'error')
                            else
                                CompleteDrop()
                            end
                        end
                    end
                end
            elseif activeJob.currentIndex > activeJob.totalDrops and activeJob.depot then
                local depotCoords = CoerceVec3(activeJob.depot.coords)
                local dist = #(pcoords - depotCoords)
                if dist < 35.0 then
                    sleep = 0
                    if Config.DeliveryMarker then
                        DrawMarker(1, depotCoords.x, depotCoords.y, depotCoords.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 3.0, 3.0, 0.4, 145, 70, 255, 110, false, true, 2, false, nil, nil, false)
                    end
                    if dist < Config.ReturnDistance then
                        DrawText3D(vector3(depotCoords.x, depotCoords.y, depotCoords.z + 0.8), '[E] Return work vehicle')
                        if EKeyPressed() then
                            if Config.RequireWorkVehicleForDelivery and (not activeVehicle or not DoesEntityExist(activeVehicle) or #(GetEntityCoords(activeVehicle) - depotCoords) > 18.0) then
                                Notify('Return the work vehicle with you.', 'error')
                            else
                                FinishRoute()
                            end
                        end
                    end
                end
            end
        end

        Wait(sleep)
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    for _, blip in pairs(depotBlips) do ClearBlip(blip) end
    CleanupJob()
    for _, ped in pairs(depotPeds) do
        if ped and DoesEntityExist(ped) then DeletePed(ped) end
    end
end)
