local QBCore = exports['qb-core']:GetCoreObject()

HHHunting = HHHunting or {}
HHHunting.QBCore = QBCore
HHHunting.Animals = {}
HHHunting.Campfires = HHHunting.Campfires or {}
HHHunting.CurrentZoneId = nil
HHHunting.CurrentZone = nil
HHHunting.PlayerLevel = 1
HHHunting.TrackerUntil = 0
HHHunting.LastBait = 0

local huntMasterPed = nil
local shopPed = nil
local zoneBlips = {}
local radiusBlips = {}
local spawnedCount = 0
local spawning = false
local fallbackSleep = 1000

local function debugPrint(...)
    if Config.Debug then
        print('[HH_hunting][CLIENT DEBUG]', ...)
    end
end

function HHHunting.Notify(message, msgType, duration)
    QBCore.Functions.Notify(message, msgType or 'primary', duration or 4500)
end

RegisterNetEvent('HH_hunting:client:Notify', function(message, msgType, duration)
    HHHunting.Notify(message, msgType, duration)
end)

local function loadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(hash) then
        print(('[HH_hunting] Invalid model: %s'):format(tostring(model)))
        return nil
    end
    RequestModel(hash)
    local timeout = GetGameTimer() + 6000
    while not HasModelLoaded(hash) do
        Wait(10)
        if GetGameTimer() > timeout then
            print(('[HH_hunting] Timed out loading model: %s'):format(tostring(model)))
            return nil
        end
    end
    return hash
end

local function drawText3D(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    SetTextScale(0.32, 0.32)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(230, 220, 255, 230)
    SetTextEntry('STRING')
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(0.0, 0.0)
    local factor = string.len(text) / 370
    DrawRect(0.0, 0.013, 0.018 + factor, 0.032, 7, 7, 16, 160)
    ClearDrawOrigin()
end

local function getLegendBlipValue(key, fallback)
    if Config.MapBlips and Config.MapBlips.GroupLegend then
        local legendKey = ({
            label = 'LegendLabel',
            sprite = 'LegendSprite',
            color = 'LegendColor',
            scale = 'LegendScale',
        })[key]
        if legendKey and Config.MapBlips[legendKey] ~= nil then
            return Config.MapBlips[legendKey]
        end
    end
    return fallback
end

local function createBlip(coords, data)
    if not data or not data.enabled then return nil end
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, getLegendBlipValue('sprite', data.sprite or 141))
    SetBlipColour(blip, getLegendBlipValue('color', data.color or 27))
    SetBlipScale(blip, getLegendBlipValue('scale', data.scale or 0.8))
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(getLegendBlipValue('label', data.label or 'HH Hunting'))
    EndTextCommandSetBlipName(blip)
    return blip
end

local function createRadiusBlip(coords, radius, data)
    if not data or not data.enabled then return nil end
    local blip = AddBlipForRadius(coords.x, coords.y, coords.z, radius + 0.0)
    SetBlipColour(blip, data.color or 27)
    SetBlipAlpha(blip, data.alpha or 70)
    return blip
end

local function setupBlips()
    if Config.HuntMaster.blip and Config.HuntMaster.blip.enabled then
        createBlip(Config.HuntMaster.coords, Config.HuntMaster.blip)
    end
    if Config.Shop.blip and Config.Shop.blip.enabled then
        createBlip(Config.Shop.coords, Config.Shop.blip)
    end
    for id, zone in pairs(Config.Zones) do
        zoneBlips[id] = createBlip(zone.coords, zone.blip)
        radiusBlips[id] = createRadiusBlip(zone.coords, zone.radius, zone.radiusBlip)
    end
end

local function createNpc(data)
    local hash = loadModel(data.model)
    if not hash then return nil end

    local ped = CreatePed(0, hash, data.coords.x, data.coords.y, data.coords.z - 1.0, data.coords.w, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    if data.scenario then
        TaskStartScenarioInPlace(ped, data.scenario, 0, true)
    end
    SetModelAsNoLongerNeeded(hash)
    return ped
end

local function setupTargeting()
    if Config.Target ~= 'qb-target' or GetResourceState('qb-target') ~= 'started' then return end

    if huntMasterPed then
        exports['qb-target']:AddTargetEntity(huntMasterPed, {
            options = {
                {
                    icon = 'fas fa-paw',
                    label = 'HH Huntmaster',
                    action = function()
                        TriggerEvent('HH_hunting:client:OpenHuntMaster')
                    end,
                },
                {
                    icon = 'fas fa-dollar-sign',
                    label = 'Sell Hunting Goods',
                    action = function()
                        TriggerEvent('HH_hunting:client:OpenSellMenu')
                    end,
                },
            },
            distance = Config.InteractionDistance
        })
    end

    if shopPed then
        exports['qb-target']:AddTargetEntity(shopPed, {
            options = {
                {
                    icon = 'fas fa-store',
                    label = 'HH Hunting Supply',
                    action = function()
                        TriggerEvent('HH_hunting:client:OpenShopMenu')
                    end,
                },
            },
            distance = Config.InteractionDistance
        })
    end
end

local function updateProfile()
    QBCore.Functions.TriggerCallback('HH_hunting:server:GetProfile', function(profile)
        if profile then
            HHHunting.PlayerLevel = profile.level or 1
        end
    end)
end

local function weightedAnimal(zone)
    local choices = {}
    local total = 0
    for animalId, weight in pairs(zone.animals or {}) do
        local animal = Config.Animals[animalId]
        if animal and (animal.minLevel or 1) <= (HHHunting.PlayerLevel or 1) then
            total = total + weight
            choices[#choices + 1] = { id = animalId, weight = weight }
        end
    end

    if total <= 0 or #choices == 0 then return nil end

    local roll = math.random(1, total)
    local running = 0
    for _, choice in ipairs(choices) do
        running = running + choice.weight
        if roll <= running then return choice.id end
    end
    return choices[#choices].id
end

local function getGroundSpawnPoint(center, radius)
    for _ = 1, 25 do
        local angle = math.random() * math.pi * 2.0
        local distance = math.random(math.floor(radius * 0.25), math.floor(radius * 0.95)) + 0.0
        local x = center.x + math.cos(angle) * distance
        local y = center.y + math.sin(angle) * distance
        local found, z = GetGroundZFor_3dCoord(x, y, center.z + 100.0, false)
        if found then
            return vector3(x, y, z + 0.3)
        end
        Wait(0)
    end
    return center
end

local function getBaitSpawnPoint()
    local ped = PlayerPedId()
    local base = GetEntityCoords(ped)
    for _ = 1, 12 do
        local angle = math.random() * math.pi * 2.0
        local distance = math.random(28, math.floor(Config.Bait.AttractionDistance)) + 0.0
        local x = base.x + math.cos(angle) * distance
        local y = base.y + math.sin(angle) * distance
        local found, z = GetGroundZFor_3dCoord(x, y, base.z + 70.0, false)
        if found then
            return vector3(x, y, z + 0.3)
        end
        Wait(0)
    end
    return GetOffsetFromEntityInWorldCoords(ped, 0.0, 35.0, 0.0)
end

local function removeAnimal(netId, skipServer)
    local data = HHHunting.Animals[netId]
    if not data then return end

    if Config.Target == 'qb-target' and GetResourceState('qb-target') == 'started' and DoesEntityExist(data.entity) then
        exports['qb-target']:RemoveTargetEntity(data.entity)
    end

    if data.blip and DoesBlipExist(data.blip) then
        RemoveBlip(data.blip)
    end

    if DoesEntityExist(data.entity) then
        DeleteEntity(data.entity)
    end

    HHHunting.Animals[netId] = nil
    spawnedCount = math.max(0, spawnedCount - 1)
end

RegisterNetEvent('HH_hunting:client:DeleteAnimal', function(netId)
    removeAnimal(tonumber(netId), true)
end)

local function tryHarvest(entity, animalId)
    if not DoesEntityExist(entity) then return end
    if not IsEntityDead(entity) then
        HHHunting.Notify('Animal must be down before harvesting.', 'error')
        return
    end

    local weapon = GetSelectedPedWeapon(PlayerPedId())
    if Config.Harvest.AllowedTools and not Config.Harvest.AllowedTools[weapon] then
        HHHunting.Notify('Use a knife, dagger, hatchet, machete, switchblade, or battle axe to harvest.', 'error')
        return
    end

    local animal = Config.Animals[animalId]
    local duration = animal and animal.harvestTime or Config.Harvest.Duration
    local netId = NetworkGetNetworkIdFromEntity(entity)
    if not netId or netId == 0 then
        HHHunting.Notify('Could not read animal network ID.', 'error')
        return
    end

    QBCore.Functions.Progressbar('hh_hunting_harvest', 'Harvesting ' .. (animal and animal.label or 'animal') .. '...', duration, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {
        animDict = 'amb@medic@standing@kneel@base',
        anim = 'base',
        flags = 1,
    }, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_hunting:server:HarvestAnimal', netId)
    end, function()
        ClearPedTasks(PlayerPedId())
        HHHunting.Notify('Harvest cancelled.', 'error')
    end)
end

local function addAnimalTarget(entity, animalId)
    if Config.Target ~= 'qb-target' or GetResourceState('qb-target') ~= 'started' then return end

    exports['qb-target']:AddTargetEntity(entity, {
        options = {
            {
                icon = 'fas fa-knife',
                label = 'Harvest Animal',
                canInteract = function(ent)
                    return IsEntityDead(ent)
                end,
                action = function(ent)
                    tryHarvest(ent or entity, animalId)
                end,
            },
        },
        distance = Config.Harvest.Distance
    })
end

local function createAnimalBlip(entity, animal)
    if not animal.blip or not animal.blip.enabled then return nil end
    local blip = AddBlipForEntity(entity)
    SetBlipSprite(blip, getLegendBlipValue('sprite', animal.blip.sprite or 119))
    SetBlipColour(blip, getLegendBlipValue('color', animal.blip.color or 27))
    SetBlipScale(blip, getLegendBlipValue('scale', animal.blip.scale or 0.65))
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentString(getLegendBlipValue('label', animal.blip.label or animal.label or 'Animal'))
    EndTextCommandSetBlipName(blip)
    return blip
end

local function spawnAnimal(zoneId, baited)
    local zone = Config.Zones[zoneId]
    if not zone then return false end

    local animalId = weightedAnimal(zone)
    if not animalId then
        HHHunting.Notify('No animals unlocked for your hunting level in this zone yet.', 'error')
        return false
    end

    local animal = Config.Animals[animalId]
    local hash = loadModel(animal.model)
    if not hash then return false end

    local coords = baited and getBaitSpawnPoint() or getGroundSpawnPoint(zone.coords, zone.radius)
    local ped = CreatePed(28, hash, coords.x, coords.y, coords.z, math.random(0, 359) + 0.0, true, true)
    if not DoesEntityExist(ped) then return false end

    NetworkRegisterEntityAsNetworked(ped)
    local timeout = GetGameTimer() + 2500
    while NetworkGetNetworkIdFromEntity(ped) == 0 and GetGameTimer() < timeout do
        Wait(25)
    end

    local netId = NetworkGetNetworkIdFromEntity(ped)
    SetNetworkIdCanMigrate(netId, true)
    SetEntityAsMissionEntity(ped, true, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCombatAttributes(ped, 46, true)
    SetBlockingOfNonTemporaryEvents(ped, false)
    TaskWanderStandard(ped, 10.0, 10)

    local blip = createAnimalBlip(ped, animal)
    HHHunting.Animals[netId] = {
        entity = ped,
        animalId = animalId,
        zoneId = zoneId,
        blip = blip,
        created = GetGameTimer(),
    }
    spawnedCount = spawnedCount + 1
    addAnimalTarget(ped, animalId)

    TriggerServerEvent('HH_hunting:server:RegisterAnimal', netId, animalId, zoneId, { x = coords.x, y = coords.y, z = coords.z })
    SetModelAsNoLongerNeeded(hash)

    CreateThread(function()
        while HHHunting.Animals[netId] and DoesEntityExist(ped) do
            local sleep = 900
            local playerCoords = GetEntityCoords(PlayerPedId())
            local animalCoords = GetEntityCoords(ped)
            local dist = #(playerCoords - animalCoords)
            local trackerActive = GetGameTimer() < HHHunting.TrackerUntil

            if dist < (trackerActive and Config.Tracker.MarkerDistance or 35.0) then
                sleep = 0
                local marker = animal.marker or { r = 139, g = 92, b = 246, a = 155 }
                DrawMarker(trackerActive and 1 or 23, animalCoords.x, animalCoords.y, animalCoords.z - 0.85, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, trackerActive and 1.4 or 1.0, trackerActive and 1.4 or 1.0, trackerActive and 90.0 or 1.0, marker.r, marker.g, marker.b, trackerActive and 130 or marker.a, false, true, 2, false, nil, nil, false)
            end

            if dist > (Config.Zones[zoneId].radius + 450.0) or (GetGameTimer() - HHHunting.Animals[netId].created) > 900000 then
                removeAnimal(netId)
                break
            end

            Wait(sleep)
        end
    end)

    return true
end

local function startSpawning(zoneId)
    if spawning then return end
    spawning = true

    CreateThread(function()
        while HHHunting.CurrentZoneId == zoneId do
            local zone = Config.Zones[zoneId]
            if zone and spawnedCount < zone.maxSpawns then
                spawnAnimal(zoneId, false)
            end
            Wait((zone and zone.spawnDelay or 10000))
        end
        spawning = false
    end)
end

local function cleanupAnimals()
    for netId in pairs(HHHunting.Animals) do
        removeAnimal(netId)
    end
end

local function zoneWatcher()
    CreateThread(function()
        while true do
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            local foundZoneId = nil
            local foundZone = nil

            for id, zone in pairs(Config.Zones) do
                if #(coords - zone.coords) <= zone.radius then
                    foundZoneId = id
                    foundZone = zone
                    break
                end
            end

            if foundZoneId ~= HHHunting.CurrentZoneId then
                if foundZoneId then
                    HHHunting.CurrentZoneId = foundZoneId
                    HHHunting.CurrentZone = foundZone
                    updateProfile()
                    HHHunting.Notify('Entered ' .. foundZone.label .. '.', 'primary', 3500)
                    startSpawning(foundZoneId)
                else
                    HHHunting.CurrentZoneId = nil
                    HHHunting.CurrentZone = nil
                    cleanupAnimals()
                    spawnedCount = 0
                end
            end

            Wait(2000)
        end
    end)
end

local function fallbackInteractionLoop()
    CreateThread(function()
        while true do
            local sleep = 1000
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)

            if huntMasterPed and DoesEntityExist(huntMasterPed) then
                local npcCoords = GetEntityCoords(huntMasterPed)
                if #(coords - npcCoords) <= Config.InteractionDistance then
                    sleep = 0
                    drawText3D(npcCoords + vector3(0.0, 0.0, 1.05), '[E] HH Huntmaster  |  [G] Sell Goods')
                    if IsControlJustPressed(0, 38) then
                        TriggerEvent('HH_hunting:client:OpenHuntMaster')
                    elseif IsControlJustPressed(0, 47) then
                        TriggerEvent('HH_hunting:client:OpenSellMenu')
                    end
                end
            end

            if shopPed and DoesEntityExist(shopPed) then
                local npcCoords = GetEntityCoords(shopPed)
                if #(coords - npcCoords) <= Config.InteractionDistance then
                    sleep = 0
                    drawText3D(npcCoords + vector3(0.0, 0.0, 1.05), '[E] HH Hunting Supply')
                    if IsControlJustPressed(0, 38) then
                        TriggerEvent('HH_hunting:client:OpenShopMenu')
                    end
                end
            end

            if Config.Target ~= 'qb-target' or GetResourceState('qb-target') ~= 'started' then
                for _, data in pairs(HHHunting.Animals) do
                    if DoesEntityExist(data.entity) and IsEntityDead(data.entity) then
                        local animalCoords = GetEntityCoords(data.entity)
                        if #(coords - animalCoords) <= Config.Harvest.Distance then
                            sleep = 0
                            drawText3D(animalCoords + vector3(0.0, 0.0, 0.5), '[E] Harvest Animal')
                            if IsControlJustPressed(0, 38) then
                                tryHarvest(data.entity, data.animalId)
                            end
                        end
                    end
                end
            end

            Wait(sleep)
        end
    end)
end

RegisterNetEvent('HH_hunting:client:UseTrackerItem', function()
    TriggerServerEvent('HH_hunting:server:UseTrackerItem')
end)

RegisterNetEvent('HH_hunting:client:UseTracker', function()
    HHHunting.TrackerUntil = GetGameTimer() + (Config.Tracker.Duration * 1000)
    HHHunting.Notify('Animal tracker active. Nearby tracks are marked in purple.', 'success', 5500)
end)

RegisterNetEvent('HH_hunting:client:UseBaitItem', function()
    TriggerServerEvent('HH_hunting:server:UseBaitItem')
end)

RegisterNetEvent('HH_hunting:client:UseBait', function()
    if not HHHunting.CurrentZoneId then
        HHHunting.Notify('Use bait inside a hunting zone.', 'error')
        return
    end

    HHHunting.Notify('Bait placed. Something is moving this way...', 'primary', 5000)
    Wait(Config.Bait.SpawnDelay)
    spawnAnimal(HHHunting.CurrentZoneId, true)
end)

RegisterNetEvent('HH_hunting:client:UseCampfireItem', function()
    TriggerServerEvent('HH_hunting:server:UseCampfireItem')
end)

CreateThread(function()
    setupBlips()
    huntMasterPed = createNpc(Config.HuntMaster)
    shopPed = createNpc(Config.Shop)
    setupTargeting()
    updateProfile()
    zoneWatcher()
    fallbackInteractionLoop()
end)

CreateThread(function()
    while true do
        if Config.AimBlock.Enabled then
            local ped = PlayerPedId()
            local weapon = GetSelectedPedWeapon(ped)
            if weapon and weapon ~= `WEAPON_UNARMED` and Config.AimBlock.BlockedWeapons[weapon] then
                if Config.AimBlock.Global or HHHunting.CurrentZoneId then
                    DisableControlAction(0, 24, true)
                    DisableControlAction(0, 257, true)
                    DisableControlAction(0, 25, true)
                    Wait(0)
                else
                    Wait(500)
                end
            else
                Wait(650)
            end
        else
            Wait(1000)
        end
    end
end)

RegisterCommand('hhhunt', function()
    TriggerEvent('HH_hunting:client:OpenHuntMaster')
end, false)

RegisterCommand('hhhuntxp', function()
    QBCore.Functions.TriggerCallback('HH_hunting:server:GetProfile', function(profile)
        if not profile then return end
        local nextText = profile.nextLevelXP and (profile.xp .. '/' .. profile.nextLevelXP) or tostring(profile.xp)
        HHHunting.Notify(('Hunting Level %s/%s | XP %s'):format(profile.level, profile.maxLevel, nextText), 'primary', 8000)
    end)
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanupAnimals()
    if huntMasterPed and DoesEntityExist(huntMasterPed) then DeleteEntity(huntMasterPed) end
    if shopPed and DoesEntityExist(shopPed) then DeleteEntity(shopPed) end
    for _, blip in pairs(zoneBlips) do if blip and DoesBlipExist(blip) then RemoveBlip(blip) end end
    for _, blip in pairs(radiusBlips) do if blip and DoesBlipExist(blip) then RemoveBlip(blip) end end
end)
