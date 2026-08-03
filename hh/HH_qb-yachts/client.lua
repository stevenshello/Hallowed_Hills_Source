QBCore = exports['qb-core']:GetCoreObject()

local activeYacht = nil
local isLootingCrate = false

local function DebugPrint(message)
    if Config.Debug then
        print(('[YACHTS][client] %s'):format(message))
    end
end

local function LoadModel(model)
    local modelHash = type(model) == 'number' and model or joaat(model)
    if not IsModelInCdimage(modelHash) then
        return nil
    end

    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Wait(10)
    end

    return modelHash
end

local function RemoveCrateTarget(crateState)
    if not crateState or not crateState.entity then
        return
    end

    if exports['qb-target'] and crateState.targetLabel then
        exports['qb-target']:RemoveTargetEntity(crateState.entity, crateState.targetLabel)
    end
end

local function RemoveLocationIpls(location)
    if not location or location.kind ~= 'ipl' or not location.ipls then
        return
    end

    for _, iplName in ipairs(location.ipls) do
        if IsIplActive(iplName) then
            RemoveIpl(iplName)
        end
    end
end

local function RequestLocationIpls(location)
    if not location or location.kind ~= 'ipl' or not location.ipls then
        return
    end

    EnableMpDlcMaps(true)
    LoadMpDlcMaps()

    for _, iplName in ipairs(location.ipls) do
        RequestIpl(iplName)
    end
end

local function AreLocationIplsActive(location)
    if not location or location.kind ~= 'ipl' or not location.ipls then
        return false
    end

    for _, iplName in ipairs(location.ipls) do
        if not IsIplActive(iplName) then
            DebugPrint(('ipl not active yet: %s'):format(iplName))
            return false
        end
    end

    return true
end

local function RemoveActiveYacht()
    if not activeYacht then
        return
    end

    if activeYacht.crates then
        for _, crateState in pairs(activeYacht.crates) do
            RemoveCrateTarget(crateState)
            if crateState.entity and DoesEntityExist(crateState.entity) then
                DeleteEntity(crateState.entity)
            end
        end
    end

    if activeYacht.blip and DoesBlipExist(activeYacht.blip) then
        RemoveBlip(activeYacht.blip)
    end

    RemoveLocationIpls(activeYacht.location)
    activeYacht = nil
end

local function AddCrateTarget(crateEntity, yachtId, crateId)
    local label = ('Loot Crate %s-%s'):format(yachtId, crateId)
    exports['qb-target']:AddTargetEntity(crateEntity, {
        options = {
            {
                type = 'client',
                event = 'qb-yachts:client:LootCrate',
                icon = 'fas fa-box-open',
                label = 'Loot Crate',
                yachtId = yachtId,
                crateId = crateId
            }
        },
        distance = Config.InteractDistance
    })
    return label
end

local function GetCrateWorldPosition(location, crateData)
    if crateData.coords then
        return vector3(crateData.coords.x, crateData.coords.y, crateData.coords.z), crateData.coords.w or 0.0
    end

    local anchor = location.anchor
    return vector3(anchor.x, anchor.y, anchor.z), anchor.w or 0.0
end

local function SnapCrateToDeck(crateEntity, crateCoords, crateHeading)
    SetEntityCoordsNoOffset(crateEntity, crateCoords.x, crateCoords.y, crateCoords.z + 1.0, false, false, false)
    SetEntityHeading(crateEntity, crateHeading)

    local settled = false
    for _ = 1, 8 do
        Wait(0)
        PlaceObjectOnGroundProperly(crateEntity)
        local currentCoords = GetEntityCoords(crateEntity)
        if math.abs(currentCoords.z - (crateCoords.z + 1.0)) > 0.05 then
            settled = true
            break
        end

        SetEntityCoordsNoOffset(crateEntity, crateCoords.x, crateCoords.y, currentCoords.z - 0.20, false, false, false)
    end

    if not settled then
        SetEntityCoordsNoOffset(crateEntity, crateCoords.x, crateCoords.y, crateCoords.z, false, false, false)
    end

    SetEntityHeading(crateEntity, crateHeading)
end

local function SpawnCrate(location, crateData, yachtId)
    local modelHash = LoadModel(crateData.model or Config.CrateModel)
    if not modelHash then
        return nil
    end

    local crateCoords, crateHeading = GetCrateWorldPosition(location, crateData)
    local crateEntity = CreateObjectNoOffset(modelHash, crateCoords.x, crateCoords.y, crateCoords.z, false, false, false)
    if crateEntity == 0 or not DoesEntityExist(crateEntity) then
        return nil
    end

    SetEntityAsMissionEntity(crateEntity, true, true)
    SetEntityInvincible(crateEntity, true)
    FreezeEntityPosition(crateEntity, false)
    if crateData.coords then
        SetEntityCoordsNoOffset(crateEntity, crateCoords.x, crateCoords.y, crateCoords.z, false, false, false)
        SetEntityHeading(crateEntity, crateHeading)
    else
        SnapCrateToDeck(crateEntity, crateCoords, crateHeading)
    end
    FreezeEntityPosition(crateEntity, true)

    local targetLabel = AddCrateTarget(crateEntity, yachtId, crateData.id)

    local finalCoords = GetEntityCoords(crateEntity)
    DebugPrint(('crate %s snapped to %.2f %.2f %.2f'):format(crateData.id, finalCoords.x, finalCoords.y, finalCoords.z))

    return {
        entity = crateEntity,
        targetLabel = targetLabel
    }
end

local function SpawnYachtVisual(yachtData)
    RemoveActiveYacht()

    if not yachtData or not yachtData.location or not yachtData.location.anchor then
        return
    end

    local location = yachtData.location
    RequestLocationIpls(location)

    local anchor = location.anchor
    DebugPrint(('loading yacht location %s at %.2f %.2f %.2f'):format(location.name or 'unknown', anchor.x, anchor.y, anchor.z))
    NewLoadSceneStartSphere(anchor.x, anchor.y, anchor.z, 4500.0, 0)
    RequestCollisionAtCoord(anchor.x, anchor.y, anchor.z)
    Wait(Config.IplLoadWait or 3000)
    NewLoadSceneStop()

    if not AreLocationIplsActive(location) then
        DebugPrint(('aborting crate/blip spawn because yacht IPLs did not fully activate for %s'):format(location.name or 'unknown'))
        QBCore.Functions.Notify('The yacht location failed to load. Try /spawnyacht again.', 'error')
        return
    end

    DebugPrint(('yacht IPLs active for %s'):format(location.name or 'unknown'))

    activeYacht = {
        id = yachtData.id,
        location = location,
        crates = {}
    }

    if Config.ShowBlip then
        local blip = AddBlipForCoord(anchor.x, anchor.y, anchor.z)
        SetBlipSprite(blip, Config.BlipSprite)
        SetBlipColour(blip, Config.BlipColor)
        SetBlipScale(blip, Config.BlipScale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(Config.BlipName or 'Salvage Yacht')
        EndTextCommandSetBlipName(blip)
        activeYacht.blip = blip
    end

    for _, crateData in ipairs(yachtData.crates or {}) do
        local crateState = SpawnCrate(location, crateData, yachtData.id)
        if crateState then
            activeYacht.crates[crateData.id] = crateState
        end
    end

    print(('^2[YACHTS]^7 Salvage yacht loaded at %s with %s crates'):format(location.name or 'unknown', #(yachtData.crates or {})))
end

RegisterNetEvent('qb-yachts:client:SpawnYacht', function(yachtData)
    SpawnYachtVisual(yachtData)
end)

RegisterNetEvent('qb-yachts:client:RemoveYacht', function(yachtId)
    if not activeYacht or (yachtId and activeYacht.id ~= yachtId) then
        return
    end

    RemoveActiveYacht()
end)

RegisterNetEvent('qb-yachts:client:CrateLooted', function(yachtId, crateId)
    if not activeYacht or activeYacht.id ~= yachtId then
        return
    end

    local crateState = activeYacht.crates[crateId]
    if not crateState then
        return
    end

    RemoveCrateTarget(crateState)
    if DoesEntityExist(crateState.entity) then
        DeleteEntity(crateState.entity)
    end
    activeYacht.crates[crateId] = nil
end)

RegisterNetEvent('qb-yachts:client:LootCrate', function(data)
    if isLootingCrate or not activeYacht then
        return
    end

    local yachtId = data.yachtId
    local crateId = data.crateId
    if activeYacht.id ~= yachtId then
        QBCore.Functions.Notify(Config.YachtMissing, 'error')
        return
    end

    local crateState = activeYacht.crates[crateId]
    if not crateState or not crateState.entity or not DoesEntityExist(crateState.entity) then
        QBCore.Functions.Notify(Config.CrateBusy, 'error')
        return
    end

    isLootingCrate = true
    QBCore.Functions.Progressbar('loot_yacht_crate', 'Searching crate...', Config.SearchTime, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true
    }, {}, {}, {}, function()
        QBCore.Functions.TriggerCallback('qb-yachts:server:LootCrate', function(success)
            isLootingCrate = false
            if not success then
                QBCore.Functions.Notify(Config.CrateBusy, 'error')
            end
        end, yachtId, crateId)
    end, function()
        isLootingCrate = false
        QBCore.Functions.Notify('You stopped searching the crate.', 'error')
    end)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    Wait(2000)
    QBCore.Functions.TriggerCallback('qb-yachts:server:GetActiveYacht', function(yachtData)
        if yachtData then
            SpawnYachtVisual(yachtData)
        end
    end)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then
        return
    end

    RemoveActiveYacht()
end)

print('^2[YACHTS]^7 HH_qb-yachts client loaded successfully!')
