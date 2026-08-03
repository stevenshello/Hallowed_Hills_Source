local settings = Config.VehiclePropGhost or {}
local enabled = settings.enabled ~= false
local debugMode = settings.debug == true
local scanRadius = tonumber(settings.scanRadius) or 18.0
local scanIntervalMs = tonumber(settings.scanIntervalMs) or 120
local maxObjectsPerScan = tonumber(settings.maxObjectsPerScan) or 220
local streetLightScanRadius = tonumber(settings.streetLightScanRadius) or math.max(scanRadius, 26.0)
local lastDebug = 0
local streetLightModels = settings.streetLightModels or {
    'prop_streetlight_01',
    'prop_streetlight_01b',
    'prop_streetlight_02',
    'prop_streetlight_03',
    'prop_streetlight_03b',
    'prop_streetlight_03c',
    'prop_streetlight_03d',
    'prop_streetlight_03e',
    'prop_streetlight_04',
    'prop_streetlight_05',
    'prop_streetlight_06',
    'prop_streetlight_07a',
    'prop_streetlight_07b',
    'prop_streetlight_08',
    'prop_streetlight_09',
    'prop_streetlight_10',
    'prop_streetlight_11a',
    'prop_streetlight_11b',
    'prop_streetlight_12a',
    'prop_streetlight_12b',
}
local streetLightHashes = {}

local function debugLog(...)
    if not debugMode then return end
    print(('[qb-smallresources][vehiclepropghost] %s'):format(table.concat({ ... }, ' ')))
end

local function isTreeOrBuilding(obj)
    if type(GetEntityArchetypeName) ~= 'function' then return false end

    local ok, archetype = pcall(GetEntityArchetypeName, obj)
    if not ok then return false end
    if not archetype or archetype == '' then return false end

    archetype = archetype:lower()
    if archetype:find('tree', 1, true) then return true end
    if archetype:find('bush', 1, true) then return true end
    if archetype:find('palm', 1, true) then return true end
    if archetype:find('veg', 1, true) then return true end
    if archetype:find('building', 1, true) then return true end
    if archetype:find('bld', 1, true) then return true end

    return false
end

local function isLargeStaticStructure(model)
    local ok, minDim, maxDim = pcall(GetModelDimensions, model)
    if not ok or not minDim or not maxDim then return false end

    local sizeX = maxDim.x - minDim.x
    local sizeY = maxDim.y - minDim.y
    local sizeZ = maxDim.z - minDim.z
    if sizeZ >= 18.0 then return true end
    if (sizeX * sizeY) >= 180.0 and sizeZ >= 6.0 then return true end
    return false
end

local function applyNoCollision(vehicle, obj)
    if not obj or obj == 0 or not DoesEntityExist(obj) or IsEntityAttached(obj) then return false end
    SetEntityNoCollisionEntity(vehicle, obj, true)
    SetEntityNoCollisionEntity(obj, vehicle, true)
    return true
end

CreateThread(function()
    for i = 1, #streetLightModels do
        streetLightHashes[i] = joaat(streetLightModels[i])
    end
end)

CreateThread(function()
    while true do
        if not enabled then
            Wait(1500)
        else
            local ped = PlayerPedId()
            if not IsPedInAnyVehicle(ped, false) then
                Wait(900)
            else
                local vehicle = GetVehiclePedIsIn(ped, false)
                if vehicle == 0 or GetPedInVehicleSeat(vehicle, -1) ~= ped then
                    Wait(500)
                else
                    local vehCoords = GetEntityCoords(vehicle)
                    local objectPool = GetGamePool('CObject')
                    local processed = 0
                    local forcedStreetlights = 0

                    for i = 1, #objectPool do
                        local obj = objectPool[i]
                        if obj ~= vehicle and DoesEntityExist(obj) and not IsEntityAttached(obj) then
                            local objCoords = GetEntityCoords(obj)
                            if #(vehCoords - objCoords) <= scanRadius then
                                local model = GetEntityModel(obj)
                                if model ~= 0 and not isTreeOrBuilding(obj) and not isLargeStaticStructure(model) then
                                    if applyNoCollision(vehicle, obj) then
                                        processed = processed + 1
                                    end
                                    if processed >= maxObjectsPerScan then
                                        break
                                    end
                                end
                            end
                        end
                    end

                    for i = 1, #streetLightHashes do
                        local obj = GetClosestObjectOfType(vehCoords.x, vehCoords.y, vehCoords.z, streetLightScanRadius, streetLightHashes[i], false, false, false)
                        if obj ~= 0 and applyNoCollision(vehicle, obj) then
                            forcedStreetlights = forcedStreetlights + 1
                        end
                    end

                    if debugMode and GetGameTimer() - lastDebug > 2500 then
                        lastDebug = GetGameTimer()
                        debugLog('processed', tostring(processed), 'near objects, forced streetlights', tostring(forcedStreetlights))
                    end

                    Wait(scanIntervalMs)
                end
            end
        end
    end
end)
