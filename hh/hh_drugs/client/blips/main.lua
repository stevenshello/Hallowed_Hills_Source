-- Hallowed Hills Blips System
-- Organized blip management for all locations

local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = {}
local GatherBlips = {}
local HideoutBlips = {}
local SeedShopBlips = {}
local PrivateWarehouseBlips = {}
local WarehouseBlipRequestId = 0

local DynamicBlipLabelRecords = {}
local DynamicBlipLabelThreadStarted = false

local function setDynamicBlipName(blip, label)
    if not blip or not label or not DoesBlipExist(blip) then
        return
    end
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(tostring(label))
    EndTextCommandSetBlipName(blip)
end

local function removeDynamicBlipLabelRecords(kind)
    if not kind then
        DynamicBlipLabelRecords = {}
        return
    end

    for i = #DynamicBlipLabelRecords, 1, -1 do
        if DynamicBlipLabelRecords[i] and DynamicBlipLabelRecords[i].kind == kind then
            table.remove(DynamicBlipLabelRecords, i)
        end
    end
end

local function startDynamicBlipLabelThread()
    if DynamicBlipLabelThreadStarted then
        return
    end

    DynamicBlipLabelThreadStarted = true
    Citizen.CreateThread(function()
        while true do
            local waitMs = 2500

            if #DynamicBlipLabelRecords > 0 then
                waitMs = 1500
                local playerCoords = GetEntityCoords(PlayerPedId())
                local detailDistance = 175.0
                if Config then
                    detailDistance = tonumber(Config.DynamicBlipDetailDistance) or tonumber(Config.BlipDetailSwapDistance) or detailDistance
                end

                for i = #DynamicBlipLabelRecords, 1, -1 do
                    local record = DynamicBlipLabelRecords[i]
                    if not record or not record.blip or not DoesBlipExist(record.blip) then
                        table.remove(DynamicBlipLabelRecords, i)
                    else
                        local shouldShowDetail = false
                        if record.coords then
                            shouldShowDetail = (#(playerCoords - record.coords) <= detailDistance)
                        end

                        local nextLabel = shouldShowDetail and record.detailLabel or record.groupedLabel
                        if nextLabel and record.currentLabel ~= nextLabel then
                            setDynamicBlipName(record.blip, nextLabel)
                            record.currentLabel = nextLabel
                        end
                    end
                end
            end

            Wait(waitMs)
        end
    end)
end

local function registerDynamicBlipLabel(kind, blip, coords, groupedLabel, detailLabel)
    if not blip or not coords or not groupedLabel or not detailLabel or groupedLabel == detailLabel then
        return
    end

    table.insert(DynamicBlipLabelRecords, {
        kind = kind,
        blip = blip,
        coords = coords,
        groupedLabel = tostring(groupedLabel),
        detailLabel = tostring(detailLabel),
        currentLabel = tostring(groupedLabel)
    })

    startDynamicBlipLabelThread()
end

local function normalizeCoords(coords)
    if type(coords) == "vector3" then
        return coords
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

local function resolveZoneBlipCoords(zone)
    if type(zone) ~= "table" then
        return nil
    end

    local blipCoords = normalizeCoords(zone.blipCoords)
    if blipCoords then
        return blipCoords
    end

    local primary = normalizeCoords(zone.coords)
    if primary then
        return primary
    end

    if type(zone.interactCoords) == "table" and #zone.interactCoords > 0 then
        return normalizeCoords(zone.interactCoords[1])
    end

    return nil
end

local function resolveProcessingBlipCoords(zone)
    if type(zone) ~= "table" then
        return nil
    end

    local blipCoords = normalizeCoords(zone.blipCoords)
    if blipCoords then
        return blipCoords
    end

    local processType = tostring(zone.processType or ""):lower()
    if processType ~= "" and Config and Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == "table" then
        local interiorCfg = Config.ProcessInteriorTesting.Types[processType]
        local entryCoords = normalizeCoords(interiorCfg and interiorCfg.entry)
        if entryCoords then
            return entryCoords
        end
    end

    return resolveZoneBlipCoords(zone)
end

local function shouldHideIllegalLocationBlip(zone)
    if Config and Config.HideIllegalLocationBlips == false then
        return false
    end

    if type(zone) ~= "table" then
        return false
    end

    if zone.hideBlip == true or zone.hidden == true or zone.blipHidden == true or zone.showBlip == false then
        return true
    end

    local values = {
        tostring(zone.name or ""):lower(),
        tostring(zone.label or ""):lower(),
        tostring(zone.resource or ""):lower(),
        tostring(zone.processType or ""):lower(),
        tostring(zone.displayName or ""):lower(),
        tostring(zone.resultItem or ""):lower(),
        tostring(zone.item or ""):lower()
    }

    local illegalTokens = {
        "weed", "marijuana", "cannabis", "cocaine", "coke", "heroin", "heroine",
        "meth", "crack", "fentanyl", "lsd", "xtc", "ecstasy", "mushroom", "shroom",
        "moonshine", "mash", "blooddiamond", "blood diamond", "uranium", "poppy",
        "opium", "cutting_agent", "pill_binding_agent", "drug"
    }

    for _, value in ipairs(values) do
        if value ~= "" then
            for _, token in ipairs(illegalTokens) do
                if string.find(value, token, 1, true) then
                    return true
                end
            end
        end
    end

    return false
end

-- Ensure Config is available in this script (shared scripts can load after client scripts)
local function ensureConfig()
    if Config and Config.GatherZones and Config.ProcessingZones then
        return true
    end
    if not LoadResourceFile then
        print("^1[Hallowed Hills Blips]^7 LoadResourceFile not available, cannot load Config")
        return false
    end

    local configFile = LoadResourceFile('hh_core', 'Config/config.lua')
    if not configFile then
        print("^1[Hallowed Hills Blips]^7 Could not load Config/config.lua")
        return false
    end

    local env = {}
    setmetatable(env, {__index = _ENV})
    local chunk, err = load(configFile, nil, 't', env)
    if not chunk then
        print("^1[Hallowed Hills Blips]^7 Error loading config: " .. tostring(err))
        return false
    end

    local ok, execErr = pcall(chunk)
    if not ok then
        print("^1[Hallowed Hills Blips]^7 Error executing config: " .. tostring(execErr))
        return false
    end

    if env.Config then
        Config = env.Config
        print("^2[Hallowed Hills Blips]^7 Config loaded successfully")
        return true
    end

    print("^1[Hallowed Hills Blips]^7 No Config table found in config file")
    return false
end

-- Event Handlers
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    CreateAllBlips()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    PlayerData = {}
    RemoveAllBlips()
end)

-- Resource restart handler to ensure blips are recreated
AddEventHandler('onClientResourceStart', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        -- Wait a moment for the resource to fully load, then create blips
        Citizen.Wait(1500)
        CreateAllBlips()
    end
end)

-- Resource stop handler to clean up blips
AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        RemoveAllBlips()
    end
end)

-- Create All Blips
function CreateAllBlips()
    if not ensureConfig() then
        print("^1[Hallowed Hills Blips]^7 Config not ready; skipping blip creation")
        return
    end
    RemoveAllBlips()
    CreateGatherBlips()
    CreateProcessingBlips()
    CreatePrivateWarehouseBlips()
    -- CreateHideoutBlips() -- Hideouts not ready yet
    CreateSeedShopBlips()
end

-- Remove All Blips
function RemoveAllBlips()
    RemoveGatherBlips()
    RemoveProcessingBlips()
    RemovePrivateWarehouseBlips()
    -- RemoveHideoutBlips() -- Hideouts not ready yet
    RemoveSeedShopBlips()
end

-- Gather Blips
function CreateGatherBlips()
    ensureConfig()
    if not (Config and Config.GatherZones and #Config.GatherZones > 0) then
        print("^1[Hallowed Hills Blips]^7 GatherZones missing or empty; skipping gather blips")
        return
    end
    local function hasToken(haystack, tokens)
        if not haystack or haystack == "" then return false end
        local text = tostring(haystack):lower()
        for _, token in ipairs(tokens) do
            if text:find(token, 1, true) then
                return true
            end
        end
        return false
    end

    local gatherStyles = {
        weed = { label = "Gathering: Weed", sprite = 140, color = 2, scale = 0.72 },
        cocaine = { label = "Gathering: Cocaine", sprite = 468, color = 0, scale = 0.72 },
        heroin = { label = "Gathering: Heroin", sprite = 468, color = 27, scale = 0.72 },
        meth = { label = "Gathering: Meth", sprite = 468, color = 1, scale = 0.72 },
        crack = { label = "Gathering: Crack", sprite = 468, color = 40, scale = 0.72 },
        fentanyl = { label = "Gathering: Fentanyl", sprite = 468, color = 47, scale = 0.72 },
        lsd = { label = "Gathering: Mushrooms", sprite = 469, color = 83, scale = 0.72 },
        moonshine = { label = "Gathering: Mash", sprite = 469, color = 47, scale = 0.72 },
        diamonds = { label = "Gathering: Diamonds", sprite = 796, color = 3, scale = 0.72 },
        blooddiamond = { label = "Gathering: Blood Diamonds", sprite = 796, color = 1, scale = 0.72 },
        ruby = { label = "Gathering: Rubies", sprite = 617, color = 1, scale = 0.72 },
        uranium = { label = "Gathering: Uranium", sprite = 96, color = 46, scale = 0.72 },
        iron = { label = "Gathering: Iron", sprite = 319, color = 4, scale = 0.72 },
        steel = { label = "Gathering: Steel", sprite = 319, color = 5, scale = 0.72 },
        sulfur = { label = "Gathering: Sulfur", sprite = 653, color = 46, scale = 0.72 },
        earth = { label = "Gathering: Earth", sprite = 653, color = 31, scale = 0.72 },
        coal = { label = "Gathering: Coal", sprite = 653, color = 0, scale = 0.72 },
        metals = { label = "Gathering: Metals", sprite = 319, color = 5, scale = 0.72 },
        ores = { label = "Gathering: Ores", sprite = 653, color = 5, scale = 0.72 },
        oil = { label = "Gathering: Oil", sprite = 851, color = 38, scale = 0.72 },
        gas = { label = "Gathering: Gas", sprite = 349, color = 39, scale = 0.72 },
        rubber = { label = "Gathering: Rubber", sprite = 366, color = 47, scale = 0.72 },
        cotton = { label = "Gathering: Cotton", sprite = 73, color = 0, scale = 0.72 },
        timber = { label = "Gathering: Timber", sprite = 285, color = 2, scale = 0.72 }
    }

    local combinedGatherLegendStyle = {
        -- Optional: one shared map legend entry for all visible gathering points.
        -- Default is detailed labels so players can see exactly what each map blip is.
        -- Set Config.CombineGatheringBlipLegend = true in hh_core/Config/config.lua to collapse the legend again.
        label = "Gathering",
        sprite = 653,
        color = 5,
        scale = 0.72
    }

    local hiddenGatherNames = {
        uranium_1 = true,
        mash = true,
        mash_farm = true,
        lsd_1 = true,
        marijuana_1 = true,
        heroin_1 = true,
        cocaine_1 = true,
        blood_mine = true,
        crack_1 = true,
        fentanyl_1 = true
    }

    local function shouldHideGather(zone)
        local name = tostring(zone and zone.name or ""):lower()
        local resource = tostring(zone and zone.resource or ""):lower()
        if shouldHideIllegalLocationBlip(zone) then
            return true
        end
        if hiddenGatherNames[name] == true then
            return true
        end
        if hasToken(name, { "crack", "fentanyl" }) or hasToken(resource, { "crack", "fentanyl" }) then
            return true
        end
        return false
    end

    local function classifyGather(zone)
        local res = tostring(zone.resource or ""):lower()
        local name = tostring(zone.name or ""):lower()

        if hasToken(res, { "marijuana", "cannabis", "weed" }) or hasToken(name, { "marijuana", "cannabis", "weed" }) then
            return "weed"
        end
        if hasToken(res, { "cocaine", "coke" }) or hasToken(name, { "cocaine", "coke" }) then
            return "cocaine"
        end
        if hasToken(res, { "heroin", "heroine" }) or hasToken(name, { "heroin", "heroine" }) then
            return "heroin"
        end
        if hasToken(res, { "meth" }) or hasToken(name, { "meth" }) then
            return "meth"
        end
        if hasToken(res, { "crack" }) or hasToken(name, { "crack" }) then
            return "crack"
        end
        if hasToken(res, { "fentanyl" }) or hasToken(name, { "fentanyl" }) then
            return "fentanyl"
        end
        if hasToken(res, { "mushroom", "lsd" }) or hasToken(name, { "mushroom", "lsd" }) then
            return "lsd"
        end
        if hasToken(res, { "mash", "moonshine" }) or hasToken(name, { "mash", "moonshine" }) then
            return "moonshine"
        end

        if hasToken(name, { "blood_mine", "blooddiamond" }) or hasToken(res, { "blooddiamond" }) then
            return "blooddiamond"
        end
        if hasToken(res, { "diamond" }) or hasToken(name, { "diamond" }) then
            return "diamonds"
        end
        if hasToken(res, { "ruby" }) or hasToken(name, { "ruby" }) then
            return "ruby"
        end
        if hasToken(res, { "uranium" }) or hasToken(name, { "uranium" }) then
            return "uranium"
        end

        if hasToken(res, { "oil" }) or hasToken(name, { "oil" }) then
            return "oil"
        end
        if hasToken(res, { "naturalgas", "gas" }) or hasToken(name, { "naturalgas", "gas" }) then
            return "gas"
        end
        if hasToken(res, { "steel" }) or hasToken(name, { "steel" }) then
            return "steel"
        end
        if hasToken(res, { "iron" }) or hasToken(name, { "iron" }) then
            return "iron"
        end
        if hasToken(res, { "coal" }) or hasToken(name, { "coal" }) then
            return "coal"
        end
        if hasToken(res, { "earth" }) or hasToken(name, { "earth" }) then
            return "earth"
        end
        if hasToken(res, { "sulfur" }) or hasToken(name, { "sulfur" }) then
            return "sulfur"
        end
        if hasToken(res, { "ore", "coal", "earth", "sulfur", "iron" }) or hasToken(name, { "ore", "coal", "earth", "sulfur", "iron" }) then
            return "ores"
        end
        if hasToken(res, { "metal", "steel", "nplate" }) or hasToken(name, { "metal", "steel", "nplate" }) then
            return "metals"
        end
        if hasToken(res, { "timber", "wood", "lumber" }) or hasToken(name, { "timber", "wood", "lumber" }) then
            return "timber"
        end
        if hasToken(res, { "rubber" }) or hasToken(name, { "rubber" }) then
            return "rubber"
        end
        if hasToken(res, { "cloth", "cotton" }) or hasToken(name, { "cloth", "cotton" }) then
            return "cotton"
        end

        return nil
    end

    for _, zone in ipairs(Config.GatherZones) do
        local blipCoords = resolveZoneBlipCoords(zone)
        if zone and blipCoords then
            if shouldHideGather(zone) then
                goto continue_gather_zone
            end
            local category = classifyGather(zone)
            local style = category and gatherStyles[category] or nil
            if style then
                local combineLegend = (Config and Config.CombineGatheringBlipLegend == true)
                local displayStyle = combineLegend and combinedGatherLegendStyle or style

                local blip = AddBlipForCoord(blipCoords)
                SetBlipSprite(blip, displayStyle.sprite)
                SetBlipDisplay(blip, 4)
                SetBlipScale(blip, displayStyle.scale or 0.7)
                SetBlipAsShortRange(blip, true)
                if displayStyle.color ~= nil then
                    SetBlipColour(blip, displayStyle.color)
                end
                BeginTextCommandSetBlipName("STRING")
                AddTextComponentString(displayStyle.label)
                EndTextCommandSetBlipName(blip)
                table.insert(GatherBlips, blip)

                -- Optional collapsed legend mode: swap nearby/current blips
                -- to their real name so players know which resource they are looking at.
                if combineLegend then
                    registerDynamicBlipLabel("gathering", blip, blipCoords, displayStyle.label, style.label)
                end
            elseif Config and Config.DebugZones then
                print("^3[Hallowed Hills Blips]^7 Skipping gather zone (no category match): " .. json.encode(zone))
            end
            ::continue_gather_zone::
        elseif Config and Config.DebugZones then
            print("^1[Hallowed Hills Blips]^7 Invalid gather zone entry: " .. json.encode(zone))
        end
    end
end

function RemoveGatherBlips()
    removeDynamicBlipLabelRecords("gathering")
    for _, blip in ipairs(GatherBlips) do
        RemoveBlip(blip)
    end
    GatherBlips = {}
end

-- Hideout Blips
function CreateHideoutBlips()
    -- Hideout locations would be added here when hideouts are purchased
    -- This is placeholder for when hideouts are actually spawned
end

function RemoveHideoutBlips()
    for _, blip in ipairs(HideoutBlips) do
        RemoveBlip(blip)
    end
    HideoutBlips = {}
end

-- Seed Shop Blips
-- Removed - seeds now available in lusty94_shops-main
function CreateSeedShopBlips()
    -- Seeds are now available in lusty94_shops-main
end

function RemoveSeedShopBlips()
    -- No seed shop blips to remove
end

-- Private Warehouse Entry Blips
function CreatePrivateWarehouseBlips()
    ensureConfig()
    local shellCfg = Config and Config.PrivateOwnedShells or nil
    local entries = shellCfg and shellCfg.EntryPoints or nil
    if not (type(entries) == "table" and #entries > 0) then
        return
    end

    WarehouseBlipRequestId = WarehouseBlipRequestId + 1
    local requestId = WarehouseBlipRequestId

    QBCore.Functions.TriggerCallback('hh_shells:server:canSeeWarehouseBlip', function(canSee)
        if requestId ~= WarehouseBlipRequestId then
            return
        end

        RemovePrivateWarehouseBlips()
        if canSee ~= true then
            return
        end

        for _, entry in ipairs(entries) do
            local point = normalizeCoords(entry and entry.coords or nil)
            if point then
                local blip = AddBlipForCoord(point.x, point.y, point.z)
                SetBlipSprite(blip, 473)
                SetBlipDisplay(blip, 4)
                SetBlipScale(blip, 0.75)
                SetBlipAsShortRange(blip, false)
                SetBlipColour(blip, 46)
                BeginTextCommandSetBlipName("STRING")
                AddTextComponentString(tostring(entry.label or "Private Warehouse"))
                EndTextCommandSetBlipName(blip)
                table.insert(PrivateWarehouseBlips, blip)
            end
        end
    end)
end

function RemovePrivateWarehouseBlips()
    WarehouseBlipRequestId = WarehouseBlipRequestId + 1
    for _, blip in ipairs(PrivateWarehouseBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    PrivateWarehouseBlips = {}
end

-- Dynamic Hideout Blip Management
function AddHideoutBlip(coords, hideoutName)
    local hideoutBlip = AddBlipForCoord(coords)
    SetBlipSprite(hideoutBlip, 476) -- House icon
    SetBlipDisplay(hideoutBlip, 4)
    SetBlipScale(hideoutBlip, 0.8)
    SetBlipAsShortRange(hideoutBlip, true)
    SetBlipColour(hideoutBlip, 3) -- Green
    BeginTextCommandSetBlipName("STRING")
    AddTextComponentString(hideoutName)
    EndTextCommandSetBlipName(hideoutBlip)
    table.insert(HideoutBlips, hideoutBlip)
end

function RemoveHideoutBlip(coords)
    for i, blip in ipairs(HideoutBlips) do
        if DoesBlipExist(blip) then
            local blipCoords = GetBlipCoords(blip)
            if #(blipCoords - coords) < 1.0 then
                RemoveBlip(blip)
                table.remove(HideoutBlips, i)
                break
            end
        end
    end
end

-- Utility Functions
function GetBlipCoords(blip)
    return GetBlipInfoIdCoord(blip)
end

-- Processing Blips
local ProcessingBlips = {}

function CreateProcessingBlips()
    ensureConfig()
    if not (Config and Config.ProcessingZones and #Config.ProcessingZones > 0) then
        print("^1[Hallowed Hills Blips]^7 ProcessingZones missing or empty; skipping processing blips")
        return
    end
    local function hasToken(haystack, tokens)
        if not haystack or haystack == "" then return false end
        local text = tostring(haystack):lower()
        for _, token in ipairs(tokens) do
            if text:find(token, 1, true) then
                return true
            end
        end
        return false
    end

    local function zoneMatchesTokens(zone, tokens)
        if not zone then return false end
        if hasToken(zone.processType or "", tokens) then return true end
        if hasToken(zone.resultItem or "", tokens) then return true end
        if hasToken(zone.displayName or "", tokens) then return true end
        if hasToken(zone.name or "", tokens) then return true end
        if type(zone.requiredIngredients) == "table" then
            for _, entry in ipairs(zone.requiredIngredients) do
                local item = entry and entry[1] or nil
                if hasToken(item or "", tokens) then
                    return true
                end
            end
        end
        return false
    end

    local function classifyProcessing(zone)
        local processType = tostring(zone and zone.processType or ""):lower()
        if processType == "blooddiamond" then return "blooddiamond" end
        if processType == "diamond" then return "diamonds" end
        if processType == "ruby" then return "ruby" end
        if processType == "uranium" then return "uranium" end
        if processType == "oil" then return "oil" end
        if processType == "gas" then return "gas" end
        if processType == "steel" then return "steel" end
        if processType == "iron" then return "iron" end
        if processType == "earth" then return "earth" end
        if processType == "coal" then return "coal" end
        if processType == "sulfur" then return "sulfur" end
        if processType == "metal" or processType == "nplate" then return "metals" end
        if processType == "rubber" then return "rubber" end
        if processType == "cotton" then return "cotton" end
        if processType == "lumber" then return "timber" end
        if processType == "marijuana" or processType == "weed_mix" or processType == "weed_brick" then return "weed" end
        if processType == "moonshine" then return "moonshine" end
        if processType == "lsd" then return "lsd" end
        if processType == "heroin" or processType == "heroine_brick" then return "heroin" end
        if processType == "cocaine" or processType == "coke_brick" then return "cocaine" end
        if processType == "meth" or processType == "meth_brick" then return "meth" end
        if processType == "crack" or processType == "crack_brick" then return "crack" end
        if processType == "fentanyl" or processType == "fentanyl_brick" then return "fentanyl" end

        if zoneMatchesTokens(zone, { "marijuana", "cannabis", "weed" }) then return "weed" end
        if zoneMatchesTokens(zone, { "cocaine", "coke" }) then return "cocaine" end
        if zoneMatchesTokens(zone, { "heroin", "heroine" }) then return "heroin" end
        if zoneMatchesTokens(zone, { "meth" }) then return "meth" end
        if zoneMatchesTokens(zone, { "crack" }) then return "crack" end
        if zoneMatchesTokens(zone, { "fentanyl" }) then return "fentanyl" end
        if zoneMatchesTokens(zone, { "mushroom", "lsd" }) then return "lsd" end
        if zoneMatchesTokens(zone, { "mash", "moonshine" }) then return "moonshine" end
        if zoneMatchesTokens(zone, { "blooddiamond" }) then return "blooddiamond" end
        if zoneMatchesTokens(zone, { "diamond" }) then return "diamonds" end
        if zoneMatchesTokens(zone, { "ruby" }) then return "ruby" end
        if zoneMatchesTokens(zone, { "uranium" }) then return "uranium" end
        if zoneMatchesTokens(zone, { "oil" }) then return "oil" end
        if zoneMatchesTokens(zone, { "naturalgas", "gas" }) then return "gas" end
        if zoneMatchesTokens(zone, { "steel" }) then return "steel" end
        if zoneMatchesTokens(zone, { "iron" }) then return "iron" end
        if zoneMatchesTokens(zone, { "earth" }) then return "earth" end
        if zoneMatchesTokens(zone, { "coal" }) then return "coal" end
        if zoneMatchesTokens(zone, { "sulfur" }) then return "sulfur" end
        if zoneMatchesTokens(zone, { "ore" }) then return "ores" end
        if zoneMatchesTokens(zone, { "metal", "nplate" }) then return "metals" end
        if zoneMatchesTokens(zone, { "rubber" }) then return "rubber" end
        if zoneMatchesTokens(zone, { "cloth", "cotton" }) then return "cotton" end
        if zoneMatchesTokens(zone, { "timber", "wood", "lumber" }) then return "timber" end
        return nil
    end

    local processingStyles = {
        weed = { label = "Processing: Weed", sprite = 140, color = 2, scale = 0.72 },
        cocaine = { label = "Processing: Cocaine", sprite = 468, color = 0, scale = 0.72 },
        heroin = { label = "Processing: Heroin", sprite = 468, color = 27, scale = 0.72 },
        meth = { label = "Processing: Meth", sprite = 468, color = 1, scale = 0.72 },
        crack = { label = "Processing: Crack", sprite = 468, color = 40, scale = 0.72 },
        fentanyl = { label = "Processing: Fentanyl", sprite = 468, color = 47, scale = 0.72 },
        lsd = { label = "Processing: LSD", sprite = 469, color = 83, scale = 0.72 },
        moonshine = { label = "Processing: Moonshine", sprite = 469, color = 47, scale = 0.72 },
        diamonds = { label = "Processing: Diamonds", sprite = 796, color = 3, scale = 0.72 },
        blooddiamond = { label = "Processing: Blood Diamonds", sprite = 796, color = 1, scale = 0.72 },
        ruby = { label = "Processing: Rubies", sprite = 617, color = 1, scale = 0.72 },
        uranium = { label = "Processing: Uranium", sprite = 96, color = 46, scale = 0.72 },
        iron = { label = "Processing: Iron", sprite = 319, color = 4, scale = 0.72 },
        steel = { label = "Processing: Steel", sprite = 319, color = 5, scale = 0.72 },
        sulfur = { label = "Processing: Sulfur", sprite = 653, color = 46, scale = 0.72 },
        earth = { label = "Processing: Earth", sprite = 653, color = 31, scale = 0.72 },
        coal = { label = "Processing: Coal", sprite = 653, color = 0, scale = 0.72 },
        metals = { label = "Processing: Metals", sprite = 319, color = 5, scale = 0.72 },
        ores = { label = "Processing: Ores", sprite = 653, color = 5, scale = 0.72 },
        oil = { label = "Processing: Oil", sprite = 851, color = 38, scale = 0.72 },
        gas = { label = "Processing: Gas", sprite = 349, color = 39, scale = 0.72 },
        rubber = { label = "Processing: Rubber", sprite = 366, color = 47, scale = 0.72 },
        cotton = { label = "Processing: Cotton", sprite = 73, color = 0, scale = 0.72 },
        timber = { label = "Processing: Timber", sprite = 285, color = 2, scale = 0.72 }
    }

    local combinedProcessingLegendStyle = {
        -- Optional: one shared map legend entry for all visible processing points.
        -- Default is detailed labels so players can see exactly what each map blip is.
        -- Set Config.CombineProcessingBlipLegend = true in hh_core/Config/config.lua to collapse the legend again.
        label = "Processing",
        sprite = 653,
        color = 5,
        scale = 0.72
    }

    local hiddenProcessorTypes = {
        uranium = true,
        moonshine = true,
        lsd = true,
        marijuana = true,
        weed_mix = true,
        weed_brick = true,
        meth = true,
        meth_brick = true,
        heroin = true,
        heroine_brick = true,
        cocaine = true,
        coke_brick = true,
        blooddiamond = true,
        crack = true,
        crack_brick = true,
        fentanyl = true,
        fentanyl_brick = true,
        xtc = true,
        weed_wax = true,
        weed_roll = true,
        weed_joint = true,
        wax = true
    }

    local function shouldHideProcessing(zone)
        local processType = tostring(zone and zone.processType or ""):lower()
        local zoneName = tostring(zone and zone.name or ""):lower()
        if shouldHideIllegalLocationBlip(zone) then
            return true
        end
        if hiddenProcessorTypes[processType] then
            return true
        end
        if hasToken(zoneName, { "uranium", "mash", "moonshine", "lsd", "xtc", "marijuana", "weed", "heroin", "cocaine", "blood diamond", "blooddiamond", "crack", "fentanyl" }) then
            return true
        end
        return false
    end

    for _, zone in ipairs(Config.ProcessingZones) do
        local blipCoords = resolveProcessingBlipCoords(zone)
        if zone and blipCoords then
            if shouldHideProcessing(zone) then
                goto continue_processing_zone
            end
            local category = classifyProcessing(zone)
            local style = category and processingStyles[category] or nil
            if style then
                local combineLegend = (Config and Config.CombineProcessingBlipLegend == true)
                local displayStyle = combineLegend and combinedProcessingLegendStyle or style

                local blip = AddBlipForCoord(blipCoords)
                SetBlipSprite(blip, displayStyle.sprite)
                SetBlipDisplay(blip, 4)
                SetBlipScale(blip, displayStyle.scale or 0.7)
                SetBlipAsShortRange(blip, true)
                if displayStyle.color ~= nil then
                    SetBlipColour(blip, displayStyle.color)
                end
                BeginTextCommandSetBlipName("STRING")
                AddTextComponentString(displayStyle.label)
                EndTextCommandSetBlipName(blip)
                table.insert(ProcessingBlips, blip)

                -- Optional collapsed legend mode: swap nearby/current blips
                -- to their real name so players know which processor they are looking at.
                if combineLegend then
                    registerDynamicBlipLabel("processing", blip, blipCoords, displayStyle.label, style.label)
                end
            elseif Config and Config.DebugZones then
                print("^3[Hallowed Hills Blips]^7 Skipping processing zone (no category match): " .. json.encode(zone))
            end
            ::continue_processing_zone::
        elseif Config and Config.DebugZones then
            print("^1[Hallowed Hills Blips]^7 Invalid processing zone entry: " .. json.encode(zone))
        end
    end
end

function RemoveProcessingBlips()
    removeDynamicBlipLabelRecords("processing")
    for _, blip in ipairs(ProcessingBlips) do
        RemoveBlip(blip)
    end
    ProcessingBlips = {}
end


-- Export functions for other scripts
exports('createAllBlips', CreateAllBlips)
exports('removeAllBlips', RemoveAllBlips)
exports('addHideoutBlip', AddHideoutBlip)
exports('removeHideoutBlip', RemoveHideoutBlip)
