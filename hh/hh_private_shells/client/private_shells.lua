local QBCore = exports['qb-core']:GetCoreObject()

local OutsideEntryZones = {}
local WarehouseEntryBlips = {}
local ExitZoneName = nil
local ManagementZoneName = nil
local IllegalPortalZoneName = nil
local StorageZoneName = nil
local LegalProcessorZones = {}
local SpawnedLegalMachines = {}
local StoragePropEntity = nil
local StoragePropLoadedHash = nil
local StoragePropTargetBound = false

local CurrentEntryId = nil
local IsInsideShell = false
local IsGuestInsideShell = false
local OwnedLegal = {}
local OwnedIllegal = {}
local WarehouseStorage = {
    level = 0,
    maxLevel = 6,
    capacity = 1000,
    used = 0,
    free = 1000,
    canUpgrade = true,
    nextLevel = 1,
    nextIncrease = 500,
    nextPrice = 0,
    inventory = {}
}

local MissionState = {
    active = false,
    ownerKey = nil,
    plane = nil,
    planeNetId = 0,
    loaded = false,
    loadLimit = 600,
    unloadDurationMs = 300000,
    destination = nil,
    destinationRadius = 250.0,
    takeoffSent = false,
    unloading = false,
    unloadStarted = false,
    unloadProgressId = nil
}
local GlobalMissionZones = {}
local DRUG_MENU_LABELS = {
    marijuana = "Weed",
    meth = "Meth",
    cocaine = "Cocaine",
    crack = "Crack",
    fentanyl = "Fentanyl",
    heroin = "Heroin",
    moonshine = "Moonshine"
}

local function getConfig()
    return Config and Config.PrivateOwnedShells or nil
end

local function isEnabled()
    local c = getConfig()
    return c and c.Enabled == true
end

local function debugEnabled()
    local c = getConfig()
    return c and c.Debug == true
end

local function dprint(message)
    if debugEnabled() then
        print(("[Hallowed Hills Client Shell Debug] %s"):format(tostring(message)))
    end
end

local function toVector3(coords)
    if not coords then
        return nil
    end
    if type(coords) == "vector3" then
        return coords
    end
    if type(coords) == "vector4" then
        return vector3(coords.x, coords.y, coords.z)
    end
    if type(coords) == "table" then
        local x = coords.x or coords[1]
        local y = coords.y or coords[2]
        local z = coords.z or coords[3]
        if x and y and z then
            return vector3(tonumber(x), tonumber(y), tonumber(z))
        end
    end
    return nil
end

local function getHeading(coords)
    if not coords then
        return 0.0
    end
    if type(coords) == "vector4" then
        return tonumber(coords.w) or 0.0
    end
    if type(coords) == "table" then
        return tonumber(coords.w or coords[4]) or 0.0
    end
    return 0.0
end

local function getGangWarehouseBlipSettings()
    local c = getConfig() or {}
    return {
        enabled = c.WarehouseGangBlipsEnabled ~= false,
        sprite = math.floor(tonumber(c.WarehouseGangBlipSprite) or 473),
        colour = math.floor(tonumber(c.WarehouseGangBlipColor) or 2),
        scale = tonumber(c.WarehouseGangBlipScale) or 0.85,
        shortRange = c.WarehouseGangBlipShortRange ~= false
    }
end

local function cleanupGangWarehouseBlips()
    for _, blip in pairs(WarehouseEntryBlips) do
        if blip and DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    WarehouseEntryBlips = {}
end

local function createGangWarehouseBlip(entry)
    local coords = toVector3(type(entry) == "table" and entry.coords or nil)
    if not coords then
        return nil
    end

    local settings = getGangWarehouseBlipSettings()
    local blip = AddBlipForCoord(coords.x, coords.y, coords.z)
    SetBlipSprite(blip, settings.sprite)
    SetBlipScale(blip, settings.scale)
    SetBlipColour(blip, settings.colour)
    SetBlipAsShortRange(blip, settings.shortRange)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(tostring(type(entry) == "table" and entry.label or "Gang Warehouse"))
    EndTextCommandSetBlipName(blip)
    return blip
end

local function applyGangWarehouseBlips(payload)
    cleanupGangWarehouseBlips()

    local settings = getGangWarehouseBlipSettings()
    if not settings.enabled then
        dprint("gangBlips: disabled in config")
        return
    end

    if type(payload) ~= "table" or payload.ownsShell ~= true then
        dprint(("gangBlips: no shell ownership; reason=%s"):format(tostring(payload and payload.reason or "none")))
        return
    end

    local count = 0
    for _, entry in ipairs(type(payload.entries) == "table" and payload.entries or {}) do
        local blip = createGangWarehouseBlip(entry)
        if blip then
            local key = tostring(type(entry) == "table" and (entry.id or count + 1) or count + 1)
            WarehouseEntryBlips[key] = blip
            count = count + 1
        end
    end

    dprint(("gangBlips: applied ownerKey=%s entries=%d reason=%s"):format(
        tostring(payload.ownerKey or ""),
        count,
        tostring(payload.reason or "sync")
    ))
end

local function requestGangWarehouseBlips(reason)
    if not isEnabled() then
        cleanupGangWarehouseBlips()
        return
    end
    TriggerServerEvent('hh_shells:server:requestGangWarehouseBlips', tostring(reason or "client_request"))
    dprint(("gangBlips: requested reason=%s"):format(tostring(reason or "client_request")))
end

local function getStorageModelHash()
    local c = getConfig()
    local model = c and c.StorageModel or `prop_box_wood01a`
    if type(model) == "number" then
        return model
    end
    local asText = tostring(model or "prop_box_wood01a"):gsub("`", "")
    if asText == "" then
        asText = "prop_box_wood01a"
    end
    return joaat(asText)
end

local function getStorageCoords()
    local c = getConfig()
    return (c and c.StorageCoords) or vector4(995.5499, -3096.6870, -39.9958, 268.8336)
end

local function updateWarehouseStorageState(payload)
    if type(payload) ~= "table" then
        return
    end
    WarehouseStorage.level = math.max(0, math.floor(tonumber(payload.level) or 0))
    WarehouseStorage.maxLevel = math.max(WarehouseStorage.level, math.floor(tonumber(payload.maxLevel) or 6))
    WarehouseStorage.capacity = math.max(1, math.floor(tonumber(payload.capacity) or 1000))
    WarehouseStorage.used = math.max(0, math.floor(tonumber(payload.used) or 0))
    WarehouseStorage.free = math.max(0, math.floor(tonumber(payload.free) or (WarehouseStorage.capacity - WarehouseStorage.used)))
    WarehouseStorage.canUpgrade = payload.canUpgrade == true
    WarehouseStorage.nextLevel = tonumber(payload.nextLevel) and math.floor(tonumber(payload.nextLevel)) or nil
    WarehouseStorage.nextIncrease = math.max(0, math.floor(tonumber(payload.nextIncrease) or 0))
    WarehouseStorage.nextPrice = math.max(0, math.floor(tonumber(payload.nextPrice) or 0))
    WarehouseStorage.inventory = type(payload.inventory) == "table" and payload.inventory or {}
end

local function refreshWarehouseStateFromServer()
    QBCore.Functions.TriggerCallback('hh_shells:server:getWarehouseState', function(state)
        if type(state) == "table" then
            updateWarehouseStorageState(state)
        end
    end)
end

local function isResourceStarted(resourceName)
    return GetResourceState(resourceName) == "started"
end

local function openMenu(entries)
    if not isResourceStarted('qb-menu') then
        return false
    end
    if not (exports['qb-menu'] and exports['qb-menu'].openMenu) then
        return false
    end
    exports['qb-menu']:openMenu(entries)
    return true
end

local function promptKeyboard(title, defaultText, maxLength)
    AddTextEntry('HH_SHELLS_KB', tostring(title or "Input"))
    DisplayOnscreenKeyboard(1, 'HH_SHELLS_KB', '', tostring(defaultText or ''), '', '', '', tonumber(maxLength) or 32)
    while UpdateOnscreenKeyboard() == 0 do
        Wait(0)
    end
    if UpdateOnscreenKeyboard() == 1 then
        return GetOnscreenKeyboardResult()
    end
    return nil
end

local function promptNumberInput(header, label, defaultValue)
    if isResourceStarted('qb-input') and exports['qb-input'] and exports['qb-input'].ShowInput then
        local result = exports['qb-input']:ShowInput({
            header = tostring(header or "Enter amount"),
            submitText = "Confirm",
            inputs = {
                {
                    type = "number",
                    isRequired = true,
                    name = "amount",
                    text = tostring(label or "Amount"),
                    default = tostring(defaultValue or 1)
                }
            }
        })
        local value = result and tonumber(result.amount) or nil
        if not value then
            return nil
        end
        return math.floor(value)
    end

    local text = promptKeyboard(("%s (%s)"):format(tostring(header or "Amount"), tostring(label or "number")), tostring(defaultValue or 1), 6)
    local value = tonumber(text or "")
    if not value then
        return nil
    end
    return math.floor(value)
end

local function getItemLabel(itemName)
    local key = tostring(itemName or "")
    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items or nil
    if shared and shared[key] and shared[key].label then
        return tostring(shared[key].label)
    end
    return key
end

local function getPlayerInventoryItems()
    local out = {}
    local playerData = QBCore.Functions.GetPlayerData() or {}
    local items = playerData.items or {}
    for _, item in pairs(items) do
        local name = tostring(item and item.name or "")
        local amount = math.floor(tonumber(item and (item.amount or item.count) or 0) or 0)
        if name ~= "" and amount > 0 then
            out[#out + 1] = {
                name = name,
                label = tostring(item.label or getItemLabel(name)),
                amount = amount
            }
        end
    end
    table.sort(out, function(a, b)
        if a.label == b.label then
            return a.name < b.name
        end
        return a.label < b.label
    end)
    return out
end

local function getWarehouseItems()
    local out = {}
    for itemName, amount in pairs(type(WarehouseStorage.inventory) == "table" and WarehouseStorage.inventory or {}) do
        local name = tostring(itemName or "")
        local count = math.floor(tonumber(amount) or 0)
        if name ~= "" and count > 0 then
            out[#out + 1] = {
                name = name,
                label = getItemLabel(name),
                amount = count
            }
        end
    end
    table.sort(out, function(a, b)
        if a.label == b.label then
            return a.name < b.name
        end
        return a.label < b.label
    end)
    return out
end

local WorkerSelectionByProcess = {}

local function getDrugMenuLabel(processType)
    local key = tostring(processType or ""):lower()
    if DRUG_MENU_LABELS[key] then
        return DRUG_MENU_LABELS[key]
    end
    if key == "" then
        return "Drug"
    end
    return (key:gsub("^%l", string.upper))
end

local function fetchWarehouseStateAndThen(callback)
    QBCore.Functions.TriggerCallback('hh_shells:server:getWarehouseState', function(state)
        if type(state) == "table" then
            updateWarehouseStorageState(state)
        end
        if callback then
            callback()
        end
    end)
end

local function getOwnedIllegalBusinesses()
    local out = {}
    local seenByProcess = {}
    local cfg = getConfig()
    for _, business in ipairs((cfg and cfg.IllegalBusinesses) or {}) do
        local businessId = tostring(business and business.id or "")
        local processType = tostring(business and business.processType or ""):lower()
        if businessId ~= "" and processType ~= "" and OwnedIllegal[businessId] and not seenByProcess[processType] then
            seenByProcess[processType] = true
            out[#out + 1] = {
                id = businessId,
                label = getDrugMenuLabel(processType),
                processType = processType
            }
        end
    end
    table.sort(out, function(a, b)
        return a.label < b.label
    end)
    return out
end

local function hasUnownedBusinesses()
    local cfg = getConfig()
    for _, business in ipairs((cfg and cfg.LegalBusinesses) or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and not OwnedLegal[businessId] then
            return true
        end
    end
    for _, business in ipairs((cfg and cfg.IllegalBusinesses) or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and not OwnedIllegal[businessId] then
            return true
        end
    end
    return false
end

local function openWarehouseRootMenu()
    local entries = {
        { header = "Warehouse Storage", txt = ("Used %d / %d"):format(WarehouseStorage.used or 0, WarehouseStorage.capacity or 0), isMenuHeader = true },
        { header = "Deposit Items", txt = "Move items from your inventory to warehouse", params = { event = "hh_shells:client:warehouseDepositMenu" } },
        { header = "Withdraw Items", txt = "Take items out of warehouse", params = { event = "hh_shells:client:warehouseWithdrawMenu" } },
        { header = "Refresh", txt = "Refresh storage data", params = { event = "hh_shells:client:openWarehouseMenu" } },
        { header = "Close", txt = "", params = { event = "" } }
    }
    if not openMenu(entries) then
        QBCore.Functions.Notify("qb-menu is required to open warehouse storage.", "error")
    end
end

local function openBusinessPurchaseMenu()
    local cfg = getConfig()
    local legalPrice = tonumber(cfg and cfg.LegalUpgradePrice) or 0
    local illegalPrice = tonumber(cfg and cfg.IllegalUpgradePrice) or 0
    local pointGateEnabled = cfg and cfg.GangXpUpgradeGatingEnabled ~= false
    local legalPointCost = math.max(0, math.floor(tonumber(cfg and cfg.GangXpLegalProcessorPoints) or 1))
    local illegalPointCost = math.max(0, math.floor(tonumber(cfg and cfg.GangXpIllegalProcessorPoints) or 2))
    local entries = {
        { header = "Business Purchases", txt = "Buy legal and illegal businesses", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_shells:client:openManagementMenu" } }
    }

    for _, business in ipairs((cfg and cfg.LegalBusinesses) or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and not OwnedLegal[businessId] then
            entries[#entries + 1] = {
                header = ("Buy Legal: %s"):format(tostring(business.label or businessId)),
                txt = pointGateEnabled
                    and ("$%d + %d gang point%s"):format(legalPrice, legalPointCost, legalPointCost == 1 and "" or "s")
                    or ("$%d"):format(legalPrice),
                params = {
                    event = "hh_shells:client:purchaseBusiness",
                    args = { businessKind = "legal", businessId = businessId }
                }
            }
        end
    end

    for _, business in ipairs((cfg and cfg.IllegalBusinesses) or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and not OwnedIllegal[businessId] then
            entries[#entries + 1] = {
                header = ("Buy Illegal: %s"):format(tostring(business.label or businessId)),
                txt = pointGateEnabled
                    and ("$%d + %d gang point%s"):format(illegalPrice, illegalPointCost, illegalPointCost == 1 and "" or "s")
                    or ("$%d"):format(illegalPrice),
                params = {
                    event = "hh_shells:client:purchaseBusiness",
                    args = { businessKind = "illegal", businessId = businessId }
                }
            }
        end
    end

    if #entries == 2 then
        entries[#entries + 1] = { header = "All Businesses Owned", txt = "", params = { event = "hh_shells:client:openManagementMenu" } }
    end

    openMenu(entries)
end

local function openDrugManagementMenu(processType, processLabel)
    local key = tostring(processType or ""):lower()
    if key == "" then
        return
    end
    local label = tostring(processLabel or key)
    local selectedWorkers = math.floor(tonumber(WorkerSelectionByProcess[key]) or 1)
    if selectedWorkers < 1 then selectedWorkers = 1 end
    if selectedWorkers > 5 then selectedWorkers = 5 end
    WorkerSelectionByProcess[key] = selectedWorkers

    local entries = {
        { header = ("%s Management"):format(label), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_shells:client:openManagementMenu" } }
    }

    local startTxt = ("Uses %dx workers. New worker tiers are a one-time permanent unlock."):format(selectedWorkers)
    if key == "marijuana" then
        startTxt = ("Uses %dx workers. Runs full private weed cycle (seed -> harvest -> process -> mix -> brick) in 20 min base time."):format(selectedWorkers)
    end

    entries[#entries + 1] = {
        header = ("Start %s Production"):format(label),
        txt = startTxt,
        params = { event = "hh_shells:client:startWorkerProcess", args = { processType = key, workers = selectedWorkers } }
    }
    entries[#entries + 1] = {
        header = ("Hire Workers for %s"):format(label),
        txt = ("Select worker tier (%dx selected). One-time permanent cost per worker."):format(selectedWorkers),
        params = { event = "hh_shells:client:openDrugWorkerMenu", args = { processType = key, processLabel = label } }
    }
    entries[#entries + 1] = {
        header = "Stop Production",
        txt = ("Stop %s worker production"):format(label),
        params = { event = "hh_shells:client:stopWorkerProcess", args = { processType = key } }
    }

    openMenu(entries)
end

local function openDrugWorkerMenu(processType, processLabel)
    local key = tostring(processType or ""):lower()
    if key == "" then
        return
    end
    local label = tostring(processLabel or getDrugMenuLabel(key))
    local selectedWorkers = math.floor(tonumber(WorkerSelectionByProcess[key]) or 1)
    if selectedWorkers < 1 then selectedWorkers = 1 end
    if selectedWorkers > 5 then selectedWorkers = 5 end
    WorkerSelectionByProcess[key] = selectedWorkers

    local entries = {
        { header = ("Hire Workers: %s"):format(label), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_shells:client:openDrugManagementMenu", args = { processType = key, processLabel = label } } },
        { header = "Current Tier", txt = ("%dx workers selected (unlock tiers in order: 1 -> 2 -> 3 -> 4 -> 5)"):format(selectedWorkers), isMenuHeader = true }
    }

    local cfg = getConfig()
    local pointGateEnabled = cfg and cfg.GangXpUpgradeGatingEnabled ~= false
    local workerPointCost = math.max(0, math.floor(tonumber(cfg and cfg.GangXpWorkerPointsPerTier) or 1))

    for workers = 1, 5 do
        entries[#entries + 1] = {
            header = ("%dx Workers - $%d"):format(workers, workers * 50000),
            txt = workers == selectedWorkers
                and "Selected"
                or (pointGateEnabled
                    and ("Click to select this tier (%d gang point%s per newly unlocked worker)"):format(workerPointCost, workerPointCost == 1 and "" or "s")
                    or "Click to select this tier"),
            params = { event = "hh_shells:client:setDrugWorkers", args = { processType = key, processLabel = label, workers = workers } }
        }
    end

    openMenu(entries)
end

local function openManagementMainMenu()
    fetchWarehouseStateAndThen(function()
        local businessTxt = hasUnownedBusinesses() and "Buy legal/illegal processors" or "All processors owned (view)"
        local entries = {
            { header = "Shell Management", txt = "", isMenuHeader = true },
            { header = "Business Upgrades", txt = businessTxt, params = { event = "hh_shells:client:openBusinessPurchaseMenu" } },
            { header = "Upgrade Storage", txt = WarehouseStorage.canUpgrade == true and ("L%d -> L%d (+%d, $%d)"):format(WarehouseStorage.level or 0, WarehouseStorage.nextLevel or 0, WarehouseStorage.nextIncrease or 0, WarehouseStorage.nextPrice or 0) or "Storage maxed", params = { event = WarehouseStorage.canUpgrade == true and "hh_shells:client:upgradeWarehouseStorage" or "" } },
            { header = "Start Drug Mission", txt = "", params = { event = "hh_shells:client:requestStartDrugMission" } }
        }

        for _, business in ipairs(getOwnedIllegalBusinesses()) do
            entries[#entries + 1] = {
                header = ("%s Management"):format(business.label),
                txt = "",
                params = {
                    event = "hh_shells:client:openDrugManagementMenu",
                    args = { processType = business.processType, processLabel = business.label }
                }
            }
        end

        entries[#entries + 1] = { header = "Close", txt = "", params = { event = "" } }

        if not openMenu(entries) then
            QBCore.Functions.Notify("qb-menu not running. Start qb-menu for nested management menus.", "error")
        end
    end)
end

local function clearGlobalMissionZone(ownerKey)
    local key = tostring(ownerKey or "")
    local zone = GlobalMissionZones[key]
    if not zone then
        return
    end
    if zone.radiusBlip and DoesBlipExist(zone.radiusBlip) then
        RemoveBlip(zone.radiusBlip)
    end
    if zone.pointBlip and DoesBlipExist(zone.pointBlip) then
        RemoveBlip(zone.pointBlip)
    end
    GlobalMissionZones[key] = nil
end

local function cleanupAllGlobalMissionZones()
    for ownerKey in pairs(GlobalMissionZones) do
        clearGlobalMissionZone(ownerKey)
    end
end

local function normalizeOwnedMap(map)
    local out = {}
    if type(map) ~= "table" then
        return out
    end
    for k, v in pairs(map) do
        if v then
            out[tostring(k)] = true
        end
    end
    return out
end

local function hasOwnedBusinesses(map)
    if type(map) ~= "table" then
        return false
    end
    for _, v in pairs(map) do
        if v then
            return true
        end
    end
    return false
end

local function getEntryById(entryId)
    local c = getConfig()
    if not c or type(c.EntryPoints) ~= "table" or #c.EntryPoints == 0 then
        return nil
    end

    local wanted = tostring(entryId or "")
    if wanted ~= "" then
        for _, entry in ipairs(c.EntryPoints) do
            if tostring(entry and entry.id or "") == wanted then
                return entry
            end
        end
    end

    return c.EntryPoints[1]
end

local function removeZone(zoneName)
    if not zoneName or zoneName == "" then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end
    pcall(function()
        exports['qb-target']:RemoveZone(zoneName)
    end)
end

local function deleteSpawnedMachines()
    for _, entity in ipairs(SpawnedLegalMachines) do
        if entity and DoesEntityExist(entity) then
            DeleteObject(entity)
        end
    end
    SpawnedLegalMachines = {}
end

local function cleanupStorageProp()
    if StorageZoneName then
        removeZone(StorageZoneName)
        StorageZoneName = nil
    end
    if StoragePropEntity and DoesEntityExist(StoragePropEntity) then
        DeleteObject(StoragePropEntity)
    end
    StoragePropEntity = nil
    StoragePropTargetBound = false
    if StoragePropLoadedHash then
        SetModelAsNoLongerNeeded(StoragePropLoadedHash)
        StoragePropLoadedHash = nil
    end
end

local function cleanupLegalProcessorZones()
    for _, zoneName in ipairs(LegalProcessorZones) do
        removeZone(zoneName)
    end
    LegalProcessorZones = {}
    deleteSpawnedMachines()
    cleanupStorageProp()
end

local function cleanupInsideZones()
    if ExitZoneName then
        removeZone(ExitZoneName)
        ExitZoneName = nil
    end
    if ManagementZoneName then
        removeZone(ManagementZoneName)
        ManagementZoneName = nil
    end
    if IllegalPortalZoneName then
        removeZone(IllegalPortalZoneName)
        IllegalPortalZoneName = nil
    end
    cleanupLegalProcessorZones()
end

local function cleanupOutsideEntryZones()
    for _, zoneName in ipairs(OutsideEntryZones) do
        removeZone(zoneName)
    end
    OutsideEntryZones = {}
end

local function requestShellIpl(iplName)
    local ipl = tostring(iplName or "")
    if ipl ~= "" then
        RequestIpl(ipl)
    end
end

local function findProcessingZoneByType(processType)
    if not Config or type(Config.ProcessingZones) ~= "table" then
        return nil
    end

    local key = tostring(processType or ""):lower()
    if key == "" then
        return nil
    end

    for _, zone in ipairs(Config.ProcessingZones) do
        if tostring(zone and zone.processType or ""):lower() == key then
            return zone
        end
    end

    return nil
end

local function getInteriorProcessConfig(processType)
    if not (Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table") then
        return nil
    end
    return Config.ProcessInteriorTesting.Types[tostring(processType or ""):lower()]
end

local function getProcessBucket(processType)
    local processCfg = getInteriorProcessConfig(processType)
    local bucket = processCfg and tonumber(processCfg.bucket) or nil
    if bucket and bucket > 0 then
        return math.floor(bucket)
    end
    return nil
end

local function getSharedBucketProcessTypes(processType)
    local out = {}
    local seen = {}

    local function addType(value)
        local key = tostring(value or ""):lower()
        if key ~= "" and not seen[key] then
            seen[key] = true
            out[#out + 1] = key
        end
    end

    local key = tostring(processType or ""):lower()
    if key == "" then
        return out
    end

    local bucket = getProcessBucket(key)
    if bucket then
        for _, zone in ipairs((Config and Config.ProcessingZones) or {}) do
            local zoneType = tostring(zone and zone.processType or ""):lower()
            if zoneType ~= "" then
                local zoneBucket = tonumber(zone and (zone.bucket or zone.instanceBucket)) or getProcessBucket(zoneType)
                if zoneBucket and zoneBucket == bucket then
                    addType(zoneType)
                end
            end
        end

        if #out == 0 and Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table" then
            for typeName, typeCfg in pairs(Config.ProcessInteriorTesting.Types) do
                if tonumber(typeCfg and typeCfg.bucket) == bucket then
                    addType(typeName)
                end
            end
        end
    end

    if #out == 0 then
        addType(key)
    end

    return out
end

local function getBusinessProcessTypes(business)
    local out = {}
    local seen = {}

    local function addType(value)
        local key = tostring(value or ""):lower()
        if key ~= "" and not seen[key] then
            seen[key] = true
            out[#out + 1] = key
        end
    end

    local primary = tostring(business and business.processType or ""):lower()
    addType(primary)

    if type(business and business.processTypes) == "table" then
        for _, processType in ipairs(business.processTypes) do
            addType(processType)
        end
    elseif primary ~= "" then
        for _, processType in ipairs(getSharedBucketProcessTypes(primary)) do
            addType(processType)
        end
    end

    return out
end

local function getProcessDisplayLabel(processType)
    local key = tostring(processType or ""):lower()
    local zone = findProcessingZoneByType(key)
    if zone and tostring(zone.displayName or "") ~= "" then
        return tostring(zone.displayName)
    end
    if zone and tostring(zone.name or "") ~= "" then
        return tostring(zone.name)
    end
    local cfg = getInteriorProcessConfig(key)
    if cfg and tostring(cfg.label or "") ~= "" then
        return tostring(cfg.label)
    end
    return key
end

local function getProcessPoint(processType)
    local processCfg = getInteriorProcessConfig(processType)
    if not processCfg then
        return nil
    end
    return processCfg.machineCoords or processCfg.inside
end

local function getDefaultShellLegalPoint(index)
    local c = getConfig()
    local shellSpawn = c and c.ShellSpawn or nil
    local base = toVector3(shellSpawn)
    if not base then
        return nil
    end

    local heading = getHeading(shellSpawn)
    local offsets = {
        { x = 1.8, y = -1.8 },
        { x = 1.8, y = 1.8 },
        { x = 3.8, y = -1.8 },
        { x = 3.8, y = 1.8 },
        { x = 5.8, y = -1.8 },
        { x = 5.8, y = 1.8 }
    }

    local slot = offsets[index] or { x = 1.8 + ((index - 1) * 1.5), y = ((index % 2 == 0) and 1.8 or -1.8) }
    return vector4(base.x + slot.x, base.y + slot.y, base.z, heading)
end

local function resolveLegalBusinessPoint(business, index)
    local processType = tostring(business and business.processType or "")
    local explicitPoint = business and (business.shellCoords or business.coords or business.spawnCoords) or nil
    if explicitPoint then
        return explicitPoint
    end

    local configuredPoint = getProcessPoint(processType)
    local shellSpawn = getConfig() and getConfig().ShellSpawn or nil
    local configuredVec = toVector3(configuredPoint)
    local shellVec = toVector3(shellSpawn)
    if configuredVec and shellVec then
        local dist = #(configuredVec - shellVec)
        if dist <= 45.0 then
            return configuredPoint
        end
    end

    return getDefaultShellLegalPoint(index) or configuredPoint
end

local function normalizeModelHash(modelValue)
    if type(modelValue) == "number" then
        return modelValue
    end
    if type(modelValue) == "string" then
        local cleaned = modelValue:gsub("`", "")
        if cleaned ~= "" then
            return joaat(cleaned)
        end
    end
    return nil
end

local ARC_FURNACE_MODEL_HASH = joaat("v_29_arcfurnace")
local ARC_FURNACE_FALLBACK_HASH = joaat("prop_ind_mech_04a")

local function spawnLegalMachine(processType, spawnCoords)
    local processCfg = getInteriorProcessConfig(processType)
    if not processCfg then
        return
    end

    local modelHash = normalizeModelHash(processCfg.machineModel)
    if not modelHash then
        return
    end

    local coords = spawnCoords or processCfg.machineCoords or processCfg.inside
    local point = toVector3(coords)
    if not point then
        return
    end
    local heading = getHeading(coords)

    RequestModel(modelHash)
    local timeout = GetGameTimer() + 5000
    while not HasModelLoaded(modelHash) and GetGameTimer() < timeout do
        Wait(50)
    end

    local obj = nil
    if HasModelLoaded(modelHash) then
        obj = CreateObjectNoOffset(modelHash, point.x, point.y, point.z, false, false, false)
    end

    if (not obj or obj == 0 or not DoesEntityExist(obj)) and modelHash == ARC_FURNACE_MODEL_HASH then
        RequestModel(ARC_FURNACE_FALLBACK_HASH)
        local fallbackTimeout = GetGameTimer() + 5000
        while not HasModelLoaded(ARC_FURNACE_FALLBACK_HASH) and GetGameTimer() < fallbackTimeout do
            Wait(50)
        end
        if HasModelLoaded(ARC_FURNACE_FALLBACK_HASH) then
            obj = CreateObjectNoOffset(ARC_FURNACE_FALLBACK_HASH, point.x, point.y, point.z, false, false, false)
        end
        SetModelAsNoLongerNeeded(ARC_FURNACE_FALLBACK_HASH)
    end

    if obj and obj ~= 0 then
        SetEntityAsMissionEntity(obj, true, true)
        SetEntityCoordsNoOffset(obj, point.x, point.y, point.z, false, false, false)
        SetEntityHeading(obj, heading)
        FreezeEntityPosition(obj, true)
        SpawnedLegalMachines[#SpawnedLegalMachines + 1] = obj
    end

    SetModelAsNoLongerNeeded(modelHash)
end

local function teleportPlayer(coords)
    local point = toVector3(coords)
    if not point then
        return false
    end
    local heading = getHeading(coords)

    DoScreenFadeOut(300)
    Wait(350)

    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, point.x, point.y, point.z, false, false, false)
    SetEntityHeading(ped, heading)

    Wait(250)
    DoScreenFadeIn(300)
    return true
end

-- HH v2: restart-safe evacuation for private shell interiors.
local function getEmergencyExteriorCoords()
    local entry = getEntryById(CurrentEntryId)
    return entry and entry.coords or nil
end

local function isPlayerNearPrivateShellInterior(radius)
    local c = getConfig()
    local ped = PlayerPedId()
    if not c or not ped or ped == 0 or not DoesEntityExist(ped) then
        return false
    end

    local playerCoords = GetEntityCoords(ped)
    local maxDistance = tonumber(radius) or 45.0
    local points = {
        c.ShellSpawn,
        c.ShellExit,
        c.ManagementPoint,
        c.IllegalPortal,
        c.StorageCoords
    }

    for _, raw in ipairs(points) do
        local point = toVector3(raw)
        if point and #(playerCoords - point) <= maxDistance then
            return true
        end
    end

    return false
end

local function resetLocalShellPresence()
    IsInsideShell = false
    IsGuestInsideShell = false
    cleanupInsideZones()
end

local function evacuateImmediatelyDuringStop()
    if not IsInsideShell and not isPlayerNearPrivateShellInterior(50.0) then
        return false
    end

    local target = getEmergencyExteriorCoords()
    local point = toVector3(target)
    if not point then
        return false
    end

    resetLocalShellPresence()
    local ped = PlayerPedId()
    SetEntityCoordsNoOffset(ped, point.x, point.y, point.z, false, false, false)
    SetEntityHeading(ped, getHeading(target))
    return true
end

RegisterNetEvent('hh_shells:client:forceEvacuate', function(coords, message)
    local target = coords or getEmergencyExteriorCoords()
    if not target then
        return
    end

    resetLocalShellPresence()
    teleportPlayer(target)

    if message and tostring(message) ~= "" then
        QBCore.Functions.Notify(tostring(message), "primary")
    end
end)

local function createOutsideEntryZones()
    cleanupOutsideEntryZones()

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    for _, entry in ipairs(c.EntryPoints or {}) do
        local point = toVector3(entry.coords)
        if point then
            local heading = getHeading(entry.coords)
            local zoneName = "hh_private_shell_entry_" .. tostring(entry.id or #OutsideEntryZones + 1)

            local ok = pcall(function()
                exports['qb-target']:AddBoxZone(
                    zoneName,
                    point,
                    2.0, 2.0,
                    {
                        name = zoneName,
                        heading = heading,
                        debugPoly = Config.DebugZones == true,
                        minZ = point.z - 1.2,
                        maxZ = point.z + 1.8
                    },
                    {
                        options = {
                            {
                                type = "client",
                                event = "hh_shells:client:useEntry",
                                icon = "fas fa-warehouse",
                                label = tostring(entry.label or "Private Warehouse"),
                                entryId = tostring(entry.id or "")
                            },
                            {
                                type = "client",
                                event = "hh_shells:client:buzzEntry",
                                icon = "fas fa-bell",
                                label = ("Buzz %s"):format(tostring(entry.label or "Warehouse")),
                                entryId = tostring(entry.id or "")
                            }
                        },
                        distance = 2.5
                    }
                )
            end)

            if ok then
                OutsideEntryZones[#OutsideEntryZones + 1] = zoneName
            end
        end
    end
end

local function refreshIllegalPortalZone()
    if IllegalPortalZoneName then
        removeZone(IllegalPortalZoneName)
        IllegalPortalZoneName = nil
    end

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    if not hasOwnedBusinesses(OwnedIllegal) then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    local point = toVector3(c.IllegalPortal)
    if not point then
        return
    end
    local heading = getHeading(c.IllegalPortal)

    local options = {}
    for _, business in ipairs(c.IllegalBusinesses or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and OwnedIllegal[businessId] then
            options[#options + 1] = {
                type = "client",
                event = "hh_shells:client:enterIllegalBusiness",
                icon = "fas fa-flask",
                label = ("Enter %s"):format(tostring(business.label or businessId)),
                businessId = businessId,
                processType = tostring(business.processType or "")
            }
        end
    end

    if #options == 0 then
        return
    end

    local zoneName = "hh_private_shell_illegal_portal"
    local ok = pcall(function()
        exports['qb-target']:AddBoxZone(
            zoneName,
            point,
            1.8, 1.8,
            {
                name = zoneName,
                heading = heading,
                debugPoly = Config.DebugZones == true,
                minZ = point.z - 1.2,
                maxZ = point.z + 1.8
            },
            {
                options = options,
                distance = 2.5
            }
        )
    end)

    if ok then
        IllegalPortalZoneName = zoneName
    end
end

local function refreshManagementZone()
    if ManagementZoneName then
        removeZone(ManagementZoneName)
        ManagementZoneName = nil
    end

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    local point = toVector3(c.ManagementPoint)
    if not point then
        return
    end
    local heading = getHeading(c.ManagementPoint)

    local options = {
        {
            type = "client",
            event = "hh_shells:client:openManagementMenu",
            icon = "fas fa-sliders",
            label = "Open Management"
        }
    }

    local zoneName = "hh_private_shell_management"
    local ok = pcall(function()
        exports['qb-target']:AddBoxZone(
            zoneName,
            point,
            2.0, 2.0,
            {
                name = zoneName,
                heading = heading,
                debugPoly = Config.DebugZones == true,
                minZ = point.z - 1.2,
                maxZ = point.z + 1.8
            },
            {
                options = options,
                distance = 2.5
            }
        )
    end)

    if ok then
        ManagementZoneName = zoneName
    end
end

local function refreshLegalProcessorZones()
    cleanupLegalProcessorZones()

    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    for index, business in ipairs(c.LegalBusinesses or {}) do
        local businessId = tostring(business and business.id or "")
        if businessId ~= "" and OwnedLegal[businessId] then
            local processTypes = getBusinessProcessTypes(business)
            local stations = {}
            local stationBySignature = {}

            for _, processType in ipairs(processTypes) do
                local processCfg = getInteriorProcessConfig(processType)
                local processPointRaw = getProcessPoint(processType) or resolveLegalBusinessPoint(business, index)
                local point = toVector3(processPointRaw)
                if point then
                    local pKey = tostring(processType or ""):lower()
                    local modelHash = normalizeModelHash(processCfg and processCfg.machineModel or nil)
                    local signature = modelHash and ("model:%s"):format(tostring(modelHash)) or ("model:none:%s"):format(pKey)
                    local station = stationBySignature[signature]
                    if not station then
                        station = {
                            modelHash = modelHash,
                            coordsRaw = processPointRaw,
                            point = point,
                            heading = getHeading(processPointRaw),
                            processTypes = {},
                            seen = {}
                        }
                        stationBySignature[signature] = station
                        stations[#stations + 1] = station
                    end

                    if pKey ~= "" and not station.seen[pKey] then
                        station.seen[pKey] = true
                        station.processTypes[#station.processTypes + 1] = pKey
                    end
                end
            end

            for stationIndex, station in ipairs(stations) do
                local options = {}
                for _, processType in ipairs(station.processTypes) do
                    local zoneTemplate = findProcessingZoneByType(processType)
                    options[#options + 1] = {
                        type = "client",
                        event = "hh_shells:client:startLegalProcessing",
                        icon = "fas fa-cogs",
                        label = ("Use %s"):format(getProcessDisplayLabel(processType)),
                        businessId = businessId,
                        processType = processType,
                        zoneName = zoneTemplate and tostring(zoneTemplate.name or "") or "",
                        shellCoords = station.point,
                        radius = tonumber(zoneTemplate and zoneTemplate.radius) or 2.0
                    }
                end

                if #options > 0 then
                    local zoneName = ("hh_private_shell_legal_%s_%d"):format(businessId, stationIndex)
                    local ok = pcall(function()
                        exports['qb-target']:AddBoxZone(
                            zoneName,
                            station.point,
                            2.0, 2.0,
                            {
                                name = zoneName,
                                heading = station.heading,
                                debugPoly = Config.DebugZones == true,
                                minZ = station.point.z - 1.2,
                                maxZ = station.point.z + 1.8
                            },
                            {
                                options = options,
                                distance = 2.5
                            }
                        )
                    end)

                    if ok then
                        LegalProcessorZones[#LegalProcessorZones + 1] = zoneName
                        spawnLegalMachine(station.processTypes[1], station.coordsRaw)
                    end
                end
            end
        end
    end
end

local function spawnStorageProp()
    cleanupStorageProp()
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    local coords = getStorageCoords()
    local point = toVector3(coords)
    if not point then
        return
    end

    local heading = getHeading(coords)
    local fallbackModelHash = joaat("prop_box_wood01a")
    local modelHash = getStorageModelHash()

    local function addStorageFallbackZone()
        local zoneName = "hh_private_shell_storage"
        local ok = pcall(function()
            exports['qb-target']:AddBoxZone(
                zoneName,
                point,
                1.8, 1.8,
                {
                    name = zoneName,
                    heading = heading,
                    debugPoly = Config.DebugZones == true,
                    minZ = point.z - 1.2,
                    maxZ = point.z + 1.8
                },
                {
                    options = {
                        {
                            type = "client",
                            event = "hh_shells:client:openWarehouseMenu",
                            icon = "fas fa-box-open",
                            label = "Open Warehouse Storage"
                        }
                    },
                    distance = 2.5
                }
            )
        end)
        if ok then
            StorageZoneName = zoneName
            dprint("spawnStorageProp: using fallback storage box zone")
        end
    end

    local function loadModel(hash)
        if not hash then
            return false
        end
        if not IsModelInCdimage(hash) then
            return false
        end
        RequestModel(hash)
        local waitCount = 0
        while not HasModelLoaded(hash) and waitCount < 100 do
            Wait(50)
            waitCount = waitCount + 1
        end
        return HasModelLoaded(hash)
    end

    if not loadModel(modelHash) then
        dprint(("spawnStorageProp: failed to load model hash=%s, trying fallback"):format(tostring(modelHash)))
        modelHash = fallbackModelHash
        if not loadModel(modelHash) then
            dprint(("spawnStorageProp: failed to load fallback model hash=%s"):format(tostring(modelHash)))
            addStorageFallbackZone()
            return
        end
    end

    local obj = CreateObjectNoOffset(modelHash, point.x, point.y, point.z, false, false, false)
    if not obj or obj == 0 or not DoesEntityExist(obj) then
        dprint("spawnStorageProp: object creation failed, using fallback storage zone")
        SetModelAsNoLongerNeeded(modelHash)
        addStorageFallbackZone()
        return
    end

    SetEntityAsMissionEntity(obj, true, true)
    SetEntityCoordsNoOffset(obj, point.x, point.y, point.z, false, false, false)
    SetEntityHeading(obj, heading)
    FreezeEntityPosition(obj, true)
    SetEntityInvincible(obj, true)

    StoragePropEntity = obj
    StoragePropLoadedHash = modelHash

    local targetOk = pcall(function()
        exports['qb-target']:AddTargetEntity(obj, {
            options = {
                {
                    type = "client",
                    event = "hh_shells:client:openWarehouseMenu",
                    icon = "fas fa-box-open",
                    label = "Open Warehouse Storage"
                }
            },
            distance = 2.5
        })
    end)
    if targetOk then
        StoragePropTargetBound = true
    else
        dprint("spawnStorageProp: AddTargetEntity failed, using fallback storage zone")
        addStorageFallbackZone()
    end
end

local function setupInsideInteractions()
    local c = getConfig()
    if not c or c.Enabled ~= true then
        return
    end
    if GetResourceState('qb-target') ~= "started" then
        return
    end

    cleanupInsideZones()

    local shellExitPoint = toVector3(c.ShellExit)
    if shellExitPoint then
        local shellExitHeading = getHeading(c.ShellExit)
        local zoneName = "hh_private_shell_exit"
        local ok = pcall(function()
            exports['qb-target']:AddBoxZone(
                zoneName,
                shellExitPoint,
                2.0, 2.0,
                {
                    name = zoneName,
                    heading = shellExitHeading,
                    debugPoly = Config.DebugZones == true,
                    minZ = shellExitPoint.z - 1.2,
                    maxZ = shellExitPoint.z + 1.8
                },
                {
                    options = {
                        {
                            type = "client",
                            event = "hh_shells:client:leaveShell",
                            icon = "fas fa-sign-out-alt",
                            label = "Exit Private Warehouse"
                        }
                    },
                    distance = 2.5
                }
            )
        end)
        if ok then
            ExitZoneName = zoneName
        end
    end

    if IsGuestInsideShell then
        return
    end

    refreshManagementZone()
    refreshIllegalPortalZone()
    refreshLegalProcessorZones()
    spawnStorageProp()
end

RegisterNetEvent('hh_shells:client:buzzEntry', function(data)
    if not isEnabled() then
        return
    end

    local entryId = type(data) == "table" and tostring(data.entryId or data.id or "") or ""
    if entryId == "" then
        return
    end

    QBCore.Functions.TriggerCallback('hh_shells:server:getBuzzTargets', function(targets)
        local entries = {
            { header = "Buzzer", txt = "", isMenuHeader = true },
            {
                header = "Buzz By Gang Name",
                txt = "Type the gang name to buzz",
                params = { event = "hh_shells:client:buzzByGangName", args = { entryId = entryId } }
            }
        }

        if type(targets) == "table" and #targets > 0 then
            entries[#entries + 1] = { header = "Active Warehouses", txt = "", isMenuHeader = true }
            for _, t in ipairs(targets) do
                local ownerKey = tostring(t and t.ownerKey or "")
                local label = tostring(t and t.gangLabel or ownerKey)
                local insideCount = math.floor(tonumber(t and t.insideCount) or 0)
                if ownerKey ~= "" then
                    entries[#entries + 1] = {
                        header = ("Buzz %s"):format(label),
                        txt = insideCount > 0 and ("Inside: %d"):format(insideCount) or "",
                        params = { event = "hh_shells:client:buzzOwnerKey", args = { entryId = entryId, ownerKey = ownerKey } }
                    }
                end
            end
        else
            entries[#entries + 1] = { header = "No active gang warehouses right now.", txt = "", isMenuHeader = true }
        end

        entries[#entries + 1] = { header = "Close", txt = "", params = { event = "" } }

        if not openMenu(entries) then
            QBCore.Functions.Notify("qb-menu is not running.", "error")
        end
    end, entryId)
end)

RegisterNetEvent('hh_shells:client:buzzOwnerKey', function(data)
    if not isEnabled() then
        return
    end
    local entryId = type(data) == "table" and tostring(data.entryId or "") or ""
    local ownerKey = type(data) == "table" and tostring(data.ownerKey or "") or ""
    if entryId == "" or ownerKey == "" then
        return
    end
    TriggerServerEvent('hh_shells:server:buzzEntry', entryId, ownerKey)
end)

RegisterNetEvent('hh_shells:client:buzzByGangName', function(data)
    if not isEnabled() then
        return
    end

    local entryId = type(data) == "table" and tostring(data.entryId or "") or ""
    if entryId == "" then
        return
    end

    local gangName = nil
    if isResourceStarted('qb-input') and exports['qb-input'] and exports['qb-input'].ShowInput then
        local result = exports['qb-input']:ShowInput({
            header = "Buzz Gang",
            submitText = "Buzz",
            inputs = {
                { type = "text", isRequired = true, name = "gang", text = "Gang Name", default = "" }
            }
        })
        gangName = result and result.gang or nil
    else
        gangName = promptKeyboard("Gang Name", "", 32)
    end

    gangName = tostring(gangName or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if gangName == "" then
        return
    end

    TriggerServerEvent('hh_shells:server:buzzGangByName', entryId, gangName)
end)

RegisterNetEvent('hh_shells:client:useEntry', function(data)
    if not isEnabled() then
        return
    end
    local entryId = type(data) == "table" and tostring(data.entryId or data.id or "") or ""
    if entryId == "" then
        return
    end
    TriggerServerEvent('hh_shells:server:useEntry', entryId)
end)

RegisterNetEvent('hh_shells:client:leaveShell', function()
    if not isEnabled() then
        return
    end
    TriggerServerEvent('hh_shells:server:leaveShell')
end)

RegisterNetEvent('hh_shells:client:purchaseBusiness', function(data)
    if not isEnabled() then
        return
    end
    local kind = type(data) == "table" and tostring(data.businessKind or "") or ""
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if kind == "" or businessId == "" then
        return
    end
    TriggerServerEvent('hh_shells:server:purchaseBusiness', kind, businessId)
end)

RegisterNetEvent('hh_shells:client:allBusinessesOwned', function()
    QBCore.Functions.Notify("You already own every legal and illegal business.", "primary")
end)

RegisterNetEvent('hh_shells:client:enterIllegalBusiness', function(data)
    if not isEnabled() then
        return
    end
    local processType = type(data) == "table" and tostring(data.processType or "") or ""
    if processType == "" then
        return
    end

    QBCore.Functions.TriggerCallback('hh_shells:server:canUseIllegalProcess', function(allowed)
        if not allowed then
            QBCore.Functions.Notify("You do not own this illegal business.", "error")
            return
        end
        TriggerServerEvent('hh_shells:server:markIllegalReturn', processType)
        TriggerServerEvent('hh_processing:server:enterInterior', processType)
    end, processType)
end)

RegisterNetEvent('hh_shells:client:startLegalProcessing', function(data)
    if not isEnabled() then
        return
    end

    local processType = type(data) == "table" and tostring(data.processType or "") or ""
    local zoneName = type(data) == "table" and tostring(data.zoneName or "") or ""
    if processType == "" then
        return
    end

    local templateZone = findProcessingZoneByType(processType)
    if zoneName == "" and templateZone and templateZone.name then
        zoneName = tostring(templateZone.name)
    end
    if zoneName == "" then
        QBCore.Functions.Notify("No processing zone configured for this business.", "error")
        return
    end

    local shellPoint = type(data) == "table" and toVector3(data.shellCoords or data.coords) or nil
    if not shellPoint then
        shellPoint = toVector3(getProcessPoint(processType))
    end
    if not shellPoint then
        QBCore.Functions.Notify("Invalid shell processor location.", "error")
        return
    end

    local shellRadius = 2.0
    if type(data) == "table" and data.radius then
        shellRadius = tonumber(data.radius) or shellRadius
    elseif templateZone and templateZone.radius then
        shellRadius = tonumber(templateZone.radius) or shellRadius
    end

    TriggerServerEvent('gc_gangs:processItem', processType, {
        name = zoneName,
        processType = processType,
        coords = { x = shellPoint.x, y = shellPoint.y, z = shellPoint.z },
        radius = shellRadius,
        hhShellStation = true
    })
end)

RegisterNetEvent('hh_shells:client:teleportToShell', function(data)
    if not isEnabled() then
        return
    end

    local c = getConfig()
    local shellSpawn = type(data) == "table" and data.shellSpawn or (c and c.ShellSpawn)
    if not shellSpawn then
        return
    end

    local shellIpl = type(data) == "table" and data.shellIpl or (c and c.ShellIpl)
    requestShellIpl(shellIpl)

    CurrentEntryId = type(data) == "table" and tostring(data.entryId or "") or CurrentEntryId
    IsGuestInsideShell = type(data) == "table" and data.isGuest == true
    OwnedLegal = normalizeOwnedMap((not IsGuestInsideShell) and (type(data) == "table" and data.legalOwned or {}) or {})
    OwnedIllegal = normalizeOwnedMap((not IsGuestInsideShell) and (type(data) == "table" and data.illegalOwned or {}) or {})
    if IsGuestInsideShell then
        WarehouseStorage.inventory = {}
        WarehouseStorage.level = 0
        WarehouseStorage.used = 0
        WarehouseStorage.free = 0
        WarehouseStorage.canUpgrade = false
    else
        updateWarehouseStorageState(type(data) == "table" and data.storage or nil)
    end

    local ok = teleportPlayer(shellSpawn)
    if not ok then
        return
    end

    IsInsideShell = true
    setupInsideInteractions()
    if not IsGuestInsideShell then
        refreshWarehouseStateFromServer()
    end

    local bucket = type(data) == "table" and tonumber(data.bucket) or 0
    local entryLabel = type(data) == "table" and tostring(data.entryLabel or "") or ""
    if entryLabel == "" then
        entryLabel = "Private Warehouse"
    end
    QBCore.Functions.Notify(("You have entered private bucket %d - %s"):format(bucket, entryLabel), "primary")
    TriggerServerEvent('hh:requestZoneSync')
end)

RegisterNetEvent('hh_shells:client:teleportToEntry', function(coords)
    if not isEnabled() then
        return
    end

    IsInsideShell = false
    IsGuestInsideShell = false
    cleanupInsideZones()

    local target = coords
    if not target then
        local entry = getEntryById(CurrentEntryId)
        target = entry and entry.coords or nil
    end

    if target then
        teleportPlayer(target)
    end
    TriggerServerEvent('hh:requestZoneSync')
end)

RegisterNetEvent('hh_shells:client:incomingBuzz', function(payload)
    if not isEnabled() then
        return
    end
    if type(payload) ~= "table" then
        return
    end

    local requestId = tonumber(payload.requestId) or 0
    if requestId <= 0 then
        return
    end

    local visitorName = tostring(payload.visitorName or "Unknown")
    local visitorGang = tostring(payload.visitorGang or "No Gang")
    local entryLabel = tostring(payload.entryLabel or "Private Warehouse")

    local entries = {
        { header = ("Buzz: %s"):format(entryLabel), txt = "", isMenuHeader = true },
        { header = ("%s (%s) is buzzing"):format(visitorName, visitorGang), txt = "", isMenuHeader = true },
        {
            header = "Allow Entry",
            txt = "Let them into your warehouse instance",
            params = { event = "hh_shells:client:acceptBuzz", args = { requestId = requestId } }
        },
        { header = "Ignore", txt = "", params = { event = "" } }
    }

    QBCore.Functions.Notify(("%s (%s) is buzzing"):format(visitorName, visitorGang), "primary")
    if not openMenu(entries) then
        -- fallback notify already shown
    end
end)

RegisterNetEvent('hh_shells:client:acceptBuzz', function(data)
    if not isEnabled() then
        return
    end
    local requestId = type(data) == "table" and tonumber(data.requestId) or nil
    if not requestId then
        return
    end
    TriggerServerEvent('hh_shells:server:acceptBuzz', requestId)
end)

RegisterNetEvent('hh_shells:client:refreshOwnedBusinesses', function(legalOwned, illegalOwned, storage)
    OwnedLegal = normalizeOwnedMap(legalOwned)
    OwnedIllegal = normalizeOwnedMap(illegalOwned)
    updateWarehouseStorageState(storage)
    if IsInsideShell then
        refreshManagementZone()
        refreshIllegalPortalZone()
        refreshLegalProcessorZones()
        spawnStorageProp()
    end
end)

RegisterNetEvent('hh_shells:client:syncGangWarehouseBlips', function(payload)
    applyGangWarehouseBlips(payload)
end)

RegisterNetEvent('hh_shells:client:openManagementMenu', function()
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    openManagementMainMenu()
end)

RegisterNetEvent('hh_shells:client:openBusinessPurchaseMenu', function()
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    openBusinessPurchaseMenu()
end)

RegisterNetEvent('hh_shells:client:openDrugManagementMenu', function(data)
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    local processType = type(data) == "table" and tostring(data.processType or "") or ""
    local processLabel = type(data) == "table" and tostring(data.processLabel or processType) or processType
    if processType == "" then
        return
    end
    openDrugManagementMenu(processType, processLabel)
end)

RegisterNetEvent('hh_shells:client:openDrugWorkerMenu', function(data)
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    local processType = type(data) == "table" and tostring(data.processType or ""):lower() or ""
    local processLabel = type(data) == "table" and tostring(data.processLabel or getDrugMenuLabel(processType)) or getDrugMenuLabel(processType)
    if processType == "" then
        return
    end
    openDrugWorkerMenu(processType, processLabel)
end)

RegisterNetEvent('hh_shells:client:setDrugWorkers', function(data)
    local processType = type(data) == "table" and tostring(data.processType or ""):lower() or ""
    local processLabel = type(data) == "table" and tostring(data.processLabel or processType) or processType
    local workers = type(data) == "table" and math.floor(tonumber(data.workers) or 1) or 1
    if processType == "" then
        return
    end
    if workers < 1 then workers = 1 end
    if workers > 5 then workers = 5 end
    WorkerSelectionByProcess[processType] = workers
    openDrugWorkerMenu(processType, processLabel)
end)

RegisterNetEvent('hh_shells:client:openWarehouseMenu', function()
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    fetchWarehouseStateAndThen(function()
        openWarehouseRootMenu()
    end)
end)

RegisterNetEvent('hh_shells:client:warehouseDepositMenu', function()
    local items = getPlayerInventoryItems()
    local entries = {
        { header = "Deposit To Warehouse", txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_shells:client:openWarehouseMenu" } }
    }
    for _, item in ipairs(items) do
        entries[#entries + 1] = {
            header = ("%s x%d"):format(item.label, item.amount),
            txt = "Select amount to deposit",
            params = { event = "hh_shells:client:warehouseDepositPrompt", args = { item = item.name, label = item.label, max = item.amount } }
        }
    end
    if #items == 0 then
        entries[#entries + 1] = { header = "No Items To Deposit", txt = "", params = { event = "hh_shells:client:openWarehouseMenu" } }
    end
    openMenu(entries)
end)

RegisterNetEvent('hh_shells:client:warehouseWithdrawMenu', function()
    local items = getWarehouseItems()
    local entries = {
        { header = "Withdraw From Warehouse", txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_shells:client:openWarehouseMenu" } }
    }
    for _, item in ipairs(items) do
        entries[#entries + 1] = {
            header = ("%s x%d"):format(item.label, item.amount),
            txt = "Select amount to withdraw",
            params = { event = "hh_shells:client:warehouseWithdrawPrompt", args = { item = item.name, label = item.label, max = item.amount } }
        }
    end
    if #items == 0 then
        entries[#entries + 1] = { header = "Warehouse Empty", txt = "", params = { event = "hh_shells:client:openWarehouseMenu" } }
    end
    openMenu(entries)
end)

RegisterNetEvent('hh_shells:client:warehouseDepositPrompt', function(data)
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local maxAmount = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    if item == "" then
        return
    end
    local amount = promptNumberInput("Deposit Amount", ("%s (max %d)"):format(label, maxAmount), 1)
    if not amount then
        return
    end
    amount = math.max(1, math.min(maxAmount, amount))
    TriggerServerEvent('hh_shells:server:storeToWarehouse', item, amount)
    SetTimeout(250, function()
        TriggerEvent('hh_shells:client:openWarehouseMenu')
    end)
end)

RegisterNetEvent('hh_shells:client:warehouseWithdrawPrompt', function(data)
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local maxAmount = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    if item == "" then
        return
    end
    local amount = promptNumberInput("Withdraw Amount", ("%s (max %d)"):format(label, maxAmount), 1)
    if not amount then
        return
    end
    amount = math.max(1, math.min(maxAmount, amount))
    TriggerServerEvent('hh_shells:server:takeFromWarehouse', item, amount)
    SetTimeout(250, function()
        TriggerEvent('hh_shells:client:openWarehouseMenu')
    end)
end)

local function cleanupMissionPlane(deleteEntity)
    if MissionState.plane and DoesEntityExist(MissionState.plane) then
        pcall(function()
            exports['qb-target']:RemoveTargetEntity(MissionState.plane)
        end)
        if deleteEntity then
            DeleteVehicle(MissionState.plane)
        end
    end
    MissionState.plane = nil
    MissionState.planeNetId = 0
end

local function resetMissionState(deleteEntity)
    cleanupMissionPlane(deleteEntity == true)
    MissionState.active = false
    MissionState.ownerKey = nil
    MissionState.loaded = false
    MissionState.takeoffSent = false
    MissionState.unloading = false
    MissionState.unloadStarted = false
    MissionState.destination = nil
    MissionState.destinationRadius = 250.0
    if MissionState.routeBlip and DoesBlipExist(MissionState.routeBlip) then
        RemoveBlip(MissionState.routeBlip)
    end
    MissionState.routeBlip = nil
end

local function isPlayerNearMissionDestination()
    if not MissionState.destination then
        return false
    end
    if not MissionState.plane or not DoesEntityExist(MissionState.plane) then
        return false
    end
    local point = toVector3(MissionState.destination)
    if not point then
        return false
    end
    local planePos = GetEntityCoords(MissionState.plane)
    local dist = #(planePos - point)
    return dist <= (tonumber(MissionState.destinationRadius) or 250.0)
end

local function isMissionPlaneEntity(entity)
    if not entity or entity == 0 then
        return false
    end

    if MissionState.plane and DoesEntityExist(MissionState.plane) and entity == MissionState.plane then
        return true
    end

    local planeNetId = tonumber(MissionState.planeNetId) or 0
    if planeNetId > 0 and NetworkDoesNetworkIdExist(planeNetId) then
        local missionPlane = NetToVeh(planeNetId)
        if missionPlane and missionPlane ~= 0 and DoesEntityExist(missionPlane) then
            MissionState.plane = missionPlane
            return entity == missionPlane
        end
    end

    local entityNetId = NetworkGetNetworkIdFromEntity(entity)
    return planeNetId > 0 and entityNetId > 0 and entityNetId == planeNetId
end

RegisterNetEvent('hh_shells:client:viewWarehouseStorage', function()
    TriggerEvent('hh_shells:client:openWarehouseMenu')
end)

RegisterNetEvent('hh_shells:client:upgradeWarehouseStorage', function()
    if not IsInsideShell then
        return
    end
    TriggerServerEvent('hh_shells:server:upgradeWarehouseStorage')
end)

RegisterNetEvent('hh_shells:client:startDrugMission', function(data)
    if type(data) ~= "table" then
        return
    end

    resetMissionState(true)
    MissionState.active = true
    MissionState.ownerKey = tostring(data.ownerKey or "")
    MissionState.loadLimit = math.max(1, math.floor(tonumber(data.loadLimit) or 600))
    MissionState.unloadDurationMs = math.max(1000, math.floor(tonumber(data.unloadDurationMs) or 300000))
    MissionState.destination = data.destination
    MissionState.destinationRadius = math.max(50.0, tonumber(data.destinationRadius) or 250.0)

    local spawnCoords = data.planeSpawn or vector4(-966.0246, -2996.8157, 13.9451, 65.4686)

    local point = toVector3(spawnCoords)
    if not point then
        QBCore.Functions.Notify("Invalid mission plane spawn coordinates.", "error")
        resetMissionState(true)
        return
    end
    local heading = getHeading(spawnCoords)
    local modelHash = type(data.planeModel) == "number" and data.planeModel or joaat(tostring(data.planeModel or "cuban800"):gsub("`", ""))

    RequestModel(modelHash)
    local waits = 0
    while not HasModelLoaded(modelHash) and waits < 120 do
        Wait(50)
        waits = waits + 1
    end
    if not HasModelLoaded(modelHash) then
        QBCore.Functions.Notify("Failed to load mission plane model.", "error")
        resetMissionState(true)
        return
    end

    local vehicle = CreateVehicle(modelHash, point.x, point.y, point.z, heading, true, true)
    SetModelAsNoLongerNeeded(modelHash)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        QBCore.Functions.Notify("Failed to spawn mission plane.", "error")
        resetMissionState(true)
        return
    end

    SetVehicleOnGroundProperly(vehicle)
    SetEntityAsMissionEntity(vehicle, true, true)
    SetVehicleEngineOn(vehicle, true, true, false)
    MissionState.plane = vehicle
    MissionState.planeNetId = VehToNet(vehicle)

    if MissionState.destination then
        local destPoint = toVector3(MissionState.destination)
        if destPoint then
            local blip = AddBlipForCoord(destPoint.x, destPoint.y, destPoint.z)
            SetBlipSprite(blip, 90)
            SetBlipScale(blip, 0.95)
            SetBlipColour(blip, 1)
            SetBlipRoute(blip, true)
            SetBlipRouteColour(blip, 1)
            BeginTextCommandSetBlipName("STRING")
            AddTextComponentString("Drug Sell-Off")
            EndTextCommandSetBlipName(blip)
            MissionState.routeBlip = blip
        end
    end

    exports['qb-target']:AddTargetEntity(vehicle, {
        options = {
            {
                type = "client",
                event = "hh_shells:client:loadDrugPlane",
                icon = "fas fa-boxes-stacked",
                label = "Load Plane with Drugs",
                canInteract = function(_entity)
                    return MissionState.active
                        and not MissionState.unloading
                end
            },
            {
                type = "client",
                event = "hh_shells:client:beginUnloadDrugPlane",
                icon = "fas fa-people-carry-box",
                label = "Unload Plane Cargo (5 min)",
                canInteract = function(_entity)
                    return MissionState.active
                        and MissionState.loaded
                        and not MissionState.unloading
                        and isPlayerNearMissionDestination()
                end
            }
        },
        distance = 3.0
    })

    QBCore.Functions.Notify("Drug mission active. Use third-eye on the plane to load cargo from your inventory.", "success")
end)

RegisterNetEvent('hh_shells:client:requestStartDrugMission', function()
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    TriggerServerEvent('hh_shells:server:startDrugMission')
end)

RegisterNetEvent('hh_shells:client:startWeedGrow', function()
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    TriggerServerEvent('hh_shells:server:startWeedGrow')
end)

RegisterNetEvent('hh_shells:client:startWorkerProcess', function(data)
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    local processType = type(data) == "table" and tostring(data.processType or "") or ""
    local workers = type(data) == "table" and math.floor(tonumber(data.workers) or 1) or 1
    if workers < 1 then workers = 1 end
    if workers > 5 then workers = 5 end
    if processType == "" then
        QBCore.Functions.Notify("Invalid worker process type.", "error")
        return
    end
    TriggerServerEvent('hh_shells:server:startWorkerProcess', processType, workers)
end)

RegisterNetEvent('hh_shells:client:stopWorkerProcess', function(data)
    if not IsInsideShell then
        QBCore.Functions.Notify("You must be inside your private shell.", "error")
        return
    end
    local processType = type(data) == "table" and tostring(data.processType or ""):lower() or ""
    if processType == "" then
        QBCore.Functions.Notify("Invalid worker process type.", "error")
        return
    end
    TriggerServerEvent('hh_shells:server:stopWorkerProcess', processType)
end)

RegisterNetEvent('hh_shells:client:loadDrugPlane', function()
    if not MissionState.active or not MissionState.plane or not DoesEntityExist(MissionState.plane) then
        return
    end
    TriggerServerEvent('hh_shells:server:loadDrugPlane', MissionState.planeNetId or VehToNet(MissionState.plane))
end)

RegisterNetEvent('hh_shells:client:onDrugPlaneLoaded', function(data)
    MissionState.loaded = true
    local units = type(data) == "table" and math.floor(tonumber(data.units) or 0) or 0
    local weight = type(data) == "table" and math.floor(tonumber(data.weight) or 0) or 0
    local weightLimit = type(data) == "table" and math.floor(tonumber(data.weightLimit) or 0) or 0
    local addedUnits = type(data) == "table" and math.floor(tonumber(data.addedUnits) or 0) or 0
    local addedWeight = type(data) == "table" and math.floor(tonumber(data.addedWeight) or 0) or 0
    local projectedPayout = type(data) == "table" and math.floor(tonumber(data.projectedPayout) or 0) or 0
    if weightLimit > 0 then
        QBCore.Functions.Notify(("Plane loaded: +%d bricks (+%d wt). Total %d/%d wt (%d bricks, est payout $%d)"):format(addedUnits, addedWeight, weight, weightLimit, units, projectedPayout), "success")
    else
        QBCore.Functions.Notify(("Plane loaded: +%d bricks (+%d wt). Total %d wt (%d bricks, est payout $%d)"):format(addedUnits, addedWeight, weight, units, projectedPayout), "success")
    end
end)

RegisterNetEvent('hh_shells:client:beginUnloadDrugPlane', function()
    if not MissionState.active or not MissionState.loaded or MissionState.unloading then
        return
    end
    if not isPlayerNearMissionDestination() then
        QBCore.Functions.Notify("You must be at the sell-off destination.", "error")
        return
    end

    MissionState.unloading = true
    TriggerServerEvent('hh_shells:server:drugMissionStartUnload')
    QBCore.Functions.Progressbar("hh_shell_unload_plane", "Unloading plane cargo...", MissionState.unloadDurationMs, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = false
    }, {}, {}, {}, function()
        MissionState.unloading = false
        TriggerServerEvent('hh_shells:server:completeDrugMission')
    end, function()
        MissionState.unloading = false
        TriggerServerEvent('hh_shells:server:failDrugMission', "Unload interrupted. Cargo lost.")
    end)
end)

RegisterNetEvent('hh_shells:client:drugMissionComplete', function()
    resetMissionState(true)
end)

RegisterNetEvent('hh_shells:client:drugMissionFailed', function(message)
    resetMissionState(true)
    if message and tostring(message) ~= "" then
        QBCore.Functions.Notify(tostring(message), "error")
    end
end)

RegisterNetEvent('hh_shells:client:refreshWarehouseState', function(state)
    updateWarehouseStorageState(state)
    if IsInsideShell then
        refreshManagementZone()
    end
end)

RegisterNetEvent('hh_shells:client:showGlobalMissionZone', function(ownerKey, destination, radius)
    local key = tostring(ownerKey or "")
    if key == "" then
        return
    end
    clearGlobalMissionZone(key)
    local point = toVector3(destination)
    if not point then
        return
    end

    local r = tonumber(radius) or 250.0
    local radiusBlip = AddBlipForRadius(point.x, point.y, point.z, r)
    SetBlipColour(radiusBlip, 1)
    SetBlipAlpha(radiusBlip, 110)

    local pointBlip = AddBlipForCoord(point.x, point.y, point.z)
    SetBlipSprite(pointBlip, 161)
    SetBlipColour(pointBlip, 1)
    SetBlipScale(pointBlip, 1.0)
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString("Suspicious Drop-Off")
    EndTextCommandSetBlipName(pointBlip)

    GlobalMissionZones[key] = {
        radiusBlip = radiusBlip,
        pointBlip = pointBlip
    }
end)

RegisterNetEvent('hh_shells:client:clearGlobalMissionZone', function(ownerKey)
    clearGlobalMissionZone(ownerKey)
end)

RegisterNetEvent('hh_shells:client:policeDrugMissionAlert', function(message)
    local playerData = QBCore.Functions.GetPlayerData()
    local job = playerData and playerData.job or nil
    local isLeo = job and ((tostring(job.type or ""):lower() == "leo") or tostring(job.name or ""):lower() == "police")
    if isLeo then
        QBCore.Functions.Notify(tostring(message or "Drug mission alert"), "error")
    end
end)

RegisterNetEvent('hh_shells:client:policeDrugMissionLocation', function(destination, radius)
    local playerData = QBCore.Functions.GetPlayerData()
    local job = playerData and playerData.job or nil
    local isLeo = job and ((tostring(job.type or ""):lower() == "leo") or tostring(job.name or ""):lower() == "police")
    if not isLeo then
        return
    end
    local point = toVector3(destination)
    if not point then
        return
    end
    local blip = AddBlipForRadius(point.x, point.y, point.z, tonumber(radius) or 250.0)
    SetBlipColour(blip, 1)
    SetBlipAlpha(blip, 140)
    CreateThread(function()
        Wait(120000)
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end)
end)

CreateThread(function()
    while true do
        if not MissionState.active then
            Wait(1000)
        else
            Wait(250)
            local planeNetId = tonumber(MissionState.planeNetId) or 0
            if not MissionState.plane or not DoesEntityExist(MissionState.plane) then
                if planeNetId > 0 and NetworkDoesNetworkIdExist(planeNetId) then
                    local planeFromNet = NetToVeh(planeNetId)
                    if planeFromNet and planeFromNet ~= 0 and DoesEntityExist(planeFromNet) then
                        MissionState.plane = planeFromNet
                    end
                end
            else
                if IsEntityDead(MissionState.plane) then
                    TriggerServerEvent('hh_shells:server:failDrugMission', "Mission failed: plane destroyed.")
                elseif MissionState.loaded and not MissionState.takeoffSent then
                    local ped = PlayerPedId()
                    if GetPedInVehicleSeat(MissionState.plane, -1) == ped then
                        local air = IsEntityInAir(MissionState.plane) or (GetEntityHeightAboveGround(MissionState.plane) > 5.0)
                        if air then
                            MissionState.takeoffSent = true
                            TriggerServerEvent('hh_shells:server:drugMissionTakeoff')
                        end
                    end
                end
            end
        end
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    Wait(1000)
    createOutsideEntryZones()
    requestGangWarehouseBlips("player_loaded")
    -- Full server restarts may happen before a live teleport can finish.
    TriggerServerEvent('hh_shells:server:recoverIfInsideInterior')
end)

RegisterNetEvent('QBCore:Client:OnGangUpdate', function()
    requestGangWarehouseBlips("gang_update")
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    cleanupGangWarehouseBlips()
end)

AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    -- Run locally first; the server may already be shutting down.
    evacuateImmediatelyDuringStop()
    cleanupInsideZones()
    cleanupOutsideEntryZones()
    cleanupGangWarehouseBlips()
    resetMissionState(true)
    cleanupAllGlobalMissionZones()
end)

CreateThread(function()
    while not Config do
        Wait(200)
    end
    while GetResourceState('qb-target') ~= "started" do
        Wait(250)
    end
    Wait(1000)
    createOutsideEntryZones()
    requestGangWarehouseBlips("resource_start")
    Wait(500)
    -- Recovery for players stranded by a prior resource stop.
    TriggerServerEvent('hh_shells:server:recoverIfInsideInterior')
end)
