-- Hallowed Hills resource domain filter
-- Keeps the split resources from spawning/handling each other's gather/processing systems.
-- hh_drugs     = illegal drugs, weed lab, moonshine/mash
-- hh_mining    = ore/minerals/oil/gas/metals/coal
-- hh_materials = lumber/rubber/cotton/cloth

HHDomainFilter = HHDomainFilter or {}

HHDomainFilter.MiningGatherNames = {
    ruby_1 = true,
    uranium_1 = true,
    oil_field_1 = true,
    steel_1 = true,
    ironmarker = true,
    blood_mine = true,
    coal_1 = true,
    earth_1 = true,
    sulfur_1 = true
}

HHDomainFilter.MiningGatherItems = {
    ruby_unprocessed = true,
    uranium_unprocessed = true,
    oil_unprocessed = true,
    steel_unprocessed = true,
    iron_ore = true,
    unprocessed_diamond = true,
    coal_ore = true,
    earth_unprocessed = true,
    sulfur = true
}

HHDomainFilter.MaterialGatherNames = {
    lumber_1 = true,
    rubber_1 = true,
    cotton_1 = true
}

HHDomainFilter.MaterialGatherItems = {
    timber = true,
    lumber = true,
    rubber_unprocessed = true,
    rubber = true,
    cotton = true,
    cloth = true
}

HHDomainFilter.SimpleWeedLabProcessTypes = {
    marijuana = true,
    weed_mix = true,
    weed_brick = true,
    weed_wax = true,
    weed_roll = true,
    weed_joint = true
}

HHDomainFilter.SimpleWeedLabProcessingNames = {
    ['marijuana processing'] = true,
    ['weed strain mixing'] = true,
    ['weed brick press'] = true,
    ['weed wax press'] = true,
    ['weed rolling table'] = true
}

HHDomainFilter.MiningProcessTypes = {
    oil = true,
    gas = true,
    coal = true,
    diamond = true,
    blooddiamond = true,
    ruby = true,
    metal = true,
    nplate = true,
    iron = true,
    earth = true,
    steel = true,
    uranium = true
}

HHDomainFilter.MaterialProcessTypes = {
    lumber = true,
    rubber = true,
    cloth = true,
    cotton = true
}

HHDomainFilter.MaterialProcessingNames = {
    ['lumber processing plant'] = true,
    ['rubber processing plant'] = true,
    ['cotton processing plant'] = true
}

local function normalizeKey(value)
    return tostring(value or ''):lower()
end

local function currentDomain()
    local resourceName = GetCurrentResourceName and GetCurrentResourceName() or ''
    if resourceName == 'hh_mining' then
        return 'mining'
    elseif resourceName == 'hh_materials' then
        return 'materials'
    end
    return 'drugs'
end

function HHDomainFilter.IsMiningGatherZone(zoneOrName)
    if type(zoneOrName) == 'table' then
        local name = normalizeKey(zoneOrName.name)
        local resource = normalizeKey(zoneOrName.resource)
        if HHDomainFilter.MiningGatherNames[name] or HHDomainFilter.MiningGatherItems[resource] then
            return true
        end
        -- Safety net: pickaxe-only sources are treated as mining unless explicitly excluded above.
        if normalizeKey(zoneOrName.requiredTool) == 'weapon_pickaxe' then
            return true
        end
        return false
    end
    return HHDomainFilter.MiningGatherNames[normalizeKey(zoneOrName)] == true
end

function HHDomainFilter.IsMaterialGatherZone(zoneOrName)
    if type(zoneOrName) == 'table' then
        local name = normalizeKey(zoneOrName.name)
        local resource = normalizeKey(zoneOrName.resource)
        if HHDomainFilter.MaterialGatherNames[name] or HHDomainFilter.MaterialGatherItems[resource] then
            return true
        end
        return false
    end
    return HHDomainFilter.MaterialGatherNames[normalizeKey(zoneOrName)] == true
end

function HHDomainFilter.IsSimpleWeedLabProcessingZone(zoneOrType)
    if type(zoneOrType) == 'table' then
        local processType = normalizeKey(zoneOrType.processType)
        local name = normalizeKey(zoneOrType.name)
        local display = normalizeKey(zoneOrType.displayName or zoneOrType.label)
        return HHDomainFilter.SimpleWeedLabProcessTypes[processType] == true
            or HHDomainFilter.SimpleWeedLabProcessingNames[name] == true
            or HHDomainFilter.SimpleWeedLabProcessingNames[display] == true
    end
    return HHDomainFilter.SimpleWeedLabProcessTypes[normalizeKey(zoneOrType)] == true
end

function HHDomainFilter.IsMiningProcessZone(zoneOrType)
    if type(zoneOrType) == 'table' then
        return HHDomainFilter.MiningProcessTypes[normalizeKey(zoneOrType.processType)] == true
    end
    return HHDomainFilter.MiningProcessTypes[normalizeKey(zoneOrType)] == true
end

function HHDomainFilter.IsMaterialProcessZone(zoneOrType)
    if type(zoneOrType) == 'table' then
        local processType = normalizeKey(zoneOrType.processType)
        local name = normalizeKey(zoneOrType.name)
        local display = normalizeKey(zoneOrType.displayName or zoneOrType.label)
        return HHDomainFilter.MaterialProcessTypes[processType] == true
            or HHDomainFilter.MaterialProcessingNames[name] == true
            or HHDomainFilter.MaterialProcessingNames[display] == true
    end
    return HHDomainFilter.MaterialProcessTypes[normalizeKey(zoneOrType)] == true
end

function HHIsAllowedGatherZone(zoneOrName)
    local isMining = HHDomainFilter.IsMiningGatherZone(zoneOrName)
    local isMaterial = HHDomainFilter.IsMaterialGatherZone(zoneOrName)
    if HHDomainFilter.Domain == 'mining' then
        return isMining
    elseif HHDomainFilter.Domain == 'materials' then
        return isMaterial
    end
    return not isMining and not isMaterial
end

function HHIsAllowedProcessingZone(zoneOrType)
    local isMining = HHDomainFilter.IsMiningProcessZone(zoneOrType)
    local isMaterial = HHDomainFilter.IsMaterialProcessZone(zoneOrType)
    if HHDomainFilter.Domain == 'mining' then
        return isMining
    elseif HHDomainFilter.Domain == 'materials' then
        return isMaterial
    end
    return not isMining and not isMaterial
end

HHIsAllowedProcessingType = HHIsAllowedProcessingZone

local function filterArray(list, predicate)
    if type(list) ~= 'table' then
        return list
    end
    local filtered = {}
    for _, value in ipairs(list) do
        if predicate(value) then
            filtered[#filtered + 1] = value
        end
    end
    return filtered
end

HHDomainFilter.Domain = currentDomain()

if Config then
    Config.HHResourceDomain = HHDomainFilter.Domain
    Config.GatherZones = filterArray(Config.GatherZones, HHIsAllowedGatherZone)
    Config.ProcessingZones = filterArray(Config.ProcessingZones, function(zone)
        -- The weed lab stations are handled by hh_simple_weed_lab.
        -- Keep marijuana's interior entry/exit config, but remove the old monolith
        -- processing markers for Marijuana Processing, Weed Strain Mixing, and Weed Brick Press.
        if HHDomainFilter.IsSimpleWeedLabProcessingZone(zone) then
            return false
        end
        return HHIsAllowedProcessingZone(zone)
    end)

    if Config.ProcessInteriorTesting and type(Config.ProcessInteriorTesting.Types) == 'table' then
        for processType, _ in pairs(Config.ProcessInteriorTesting.Types) do
            local key = normalizeKey(processType)
            -- Keep marijuana interior entry/exit for bucket 9308, but do not keep the old
            -- interact-only weed mixing/brick interior definitions.
            if HHDomainFilter.SimpleWeedLabProcessTypes[key] and key ~= 'marijuana' then
                Config.ProcessInteriorTesting.Types[processType] = nil
            elseif not HHIsAllowedProcessingZone(processType) then
                Config.ProcessInteriorTesting.Types[processType] = nil
            end
        end
    end
end

print(('[Hallowed Hills] %s domain active: %s'):format(GetCurrentResourceName and GetCurrentResourceName() or 'unknown', tostring(HHDomainFilter.Domain)))
