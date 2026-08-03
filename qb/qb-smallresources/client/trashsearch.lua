local QBCore = exports['qb-core']:GetCoreObject()

local canHashes = {}
local localCooldown = {}
local currentCan = nil
local currentCanKey = nil
local currentCanCoords = nil
local searching = false
local textVisible = false
local debugMode = false

local function debugLog(...)
    if not debugMode then return end
    print(('[qb-smallresources][trashsearch] %s'):format(table.concat({ ... }, ' ')))
end

local function toCanKey(coords)
    return string.format('%.1f_%.1f_%.1f', coords.x, coords.y, coords.z)
end

local function canSearchKey(canKey)
    local expiresAt = localCooldown[canKey]
    return not expiresAt or GetGameTimer() >= expiresAt
end

local function hidePrompt()
    if textVisible then
        textVisible = false
        exports['qb-core']:HideText()
    end
end

local function clearCurrentCan()
    currentCan, currentCanKey, currentCanCoords = nil, nil, nil
end

local function getArchetypeName(entity)
    if type(GetEntityArchetypeName) ~= 'function' then return '' end
    local ok, archetype = pcall(GetEntityArchetypeName, entity)
    if not ok or not archetype then return '' end
    return archetype:lower()
end

local function isTrashArchetype(entity)
    local archetype = getArchetypeName(entity)
    if archetype == '' then return false end
    -- Keep fallback strict so we don't match unrelated props (e.g. names containing "cabinet").
    return archetype:find('trash', 1, true) ~= nil
        or archetype:find('dumpster', 1, true) ~= nil
        or archetype:find('recyclebin', 1, true) ~= nil
        or archetype:find('^prop_bin_') ~= nil
        or archetype:find('^prop_cs_bin_') ~= nil
end

local function findNearestFromModelList(pedCoords, maxDistance)
    local nearestCan, nearestCoords, nearestDist
    nearestDist = maxDistance

    for modelHash in pairs(canHashes) do
        local candidate = GetClosestObjectOfType(pedCoords.x, pedCoords.y, pedCoords.z, maxDistance, modelHash, false, false, false)
        if candidate and candidate ~= 0 and DoesEntityExist(candidate) then
            local coords = GetEntityCoords(candidate)
            local dist = #(pedCoords - coords)
            if dist < nearestDist then
                nearestCan = candidate
                nearestCoords = coords
                nearestDist = dist
            end
        end
    end

    return nearestCan, nearestCoords, nearestDist
end

local function isConfiguredTrashCan(entity)
    if not entity or entity == 0 or not DoesEntityExist(entity) then
        return false
    end
    return canHashes[GetEntityModel(entity)] == true
end

local function startSearch()
    if searching or not currentCan or not DoesEntityExist(currentCan) then return end

    searching = true
    hidePrompt()

    local ped = PlayerPedId()
    TaskStartScenarioInPlace(ped, 'PROP_HUMAN_BUM_BIN', 0, true)

    QBCore.Functions.Progressbar('trashcan_search', 'Searching trash can...', Config.TrashSearch.searchTimeMs, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(ped)
        if currentCanKey then
            localCooldown[currentCanKey] = GetGameTimer() + (Config.TrashSearch.cooldownSeconds * 1000)
        end
        TriggerServerEvent('qb-smallresources:server:searchTrashCan', currentCanCoords)
        searching = false
    end, function()
        ClearPedTasks(ped)
        searching = false
    end)
end

local function isCurrentCanInRange(pedCoords)
    if not currentCan or not DoesEntityExist(currentCan) then
        return false
    end

    if not isConfiguredTrashCan(currentCan) then
        return false
    end

    local canCoords = GetEntityCoords(currentCan)
    currentCanCoords = canCoords
    local maxDistance = (Config.TrashSearch.interactDistance or 1.5) + 0.15

    return #(pedCoords - canCoords) <= maxDistance
end

CreateThread(function()
    if not Config.TrashSearch or not Config.TrashSearch.enabled then return end

    debugMode = Config.TrashSearch.debug == true
    for _, model in pairs(Config.TrashSearch.models) do
        canHashes[joaat(model)] = true
    end

    while true do
        if searching then
            Wait(300)
        else
            local ped = PlayerPedId()
            if IsPedInAnyVehicle(ped, false) or IsEntityDead(ped) then
                clearCurrentCan()
                Wait(500)
            else
                local pedCoords = GetEntityCoords(ped)
                local nearestCan, nearestKey, nearestCoords = nil, nil, nil
                local nearestDist = Config.TrashSearch.interactDistance + 0.2

                nearestCan, nearestCoords, nearestDist = findNearestFromModelList(pedCoords, nearestDist)

                if nearestCan and nearestCoords then
                    local canKey = toCanKey(nearestCoords)
                    if canSearchKey(canKey) then
                        nearestKey = canKey
                    else
                        nearestCan, nearestCoords, nearestDist = nil, nil, nil
                    end
                end

                currentCan, currentCanKey, currentCanCoords = nearestCan, nearestKey, nearestCoords
                if debugMode and nearestCan then
                    local model = GetEntityModel(nearestCan)
                    debugLog('Found can', tostring(nearestKey), 'model', tostring(model), ('dist %.2f'):format(nearestDist))
                end
                Wait(350)
            end
        end
    end
end)

CreateThread(function()
    if not Config.TrashSearch or not Config.TrashSearch.enabled then return end

    while true do
        if searching then
            hidePrompt()
            Wait(150)
        else
            local ped = PlayerPedId()
            local pedCoords = GetEntityCoords(ped)
            local canIsValid = isCurrentCanInRange(pedCoords)

            if canIsValid and currentCanKey and canSearchKey(currentCanKey) then
                if not textVisible then
                    exports['qb-core']:DrawText(Config.TrashSearch.promptText, 'left')
                    textVisible = true
                end

                if IsControlJustPressed(0, 38) then
                    debugLog('Pressed E on', tostring(currentCanKey))
                    startSearch()
                end
                Wait(0)
            else
                hidePrompt()
                if not canIsValid then
                    clearCurrentCan()
                end
                Wait(250)
            end
        end
    end
end)

RegisterCommand('trashdebug', function()
    debugMode = not debugMode
    local state = debugMode and 'ON' or 'OFF'
    QBCore.Functions.Notify(('Trash debug: %s'):format(state), 'primary')
    debugLog('Debug enabled. Registered models:', tostring(#Config.TrashSearch.models))
end, false)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    hidePrompt()
end)
