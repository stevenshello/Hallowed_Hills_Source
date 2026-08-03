local RESOURCE_NAME = GetCurrentResourceName()
local QBCore = exports['qb-core']:GetCoreObject()

local PATTERNS = {
    { id = 'qb_useable', confidence = 4, pattern = "CreateUseableItem%s*%(%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'shared_items_lookup', confidence = 4, pattern = "QBCore%.Shared%.Items%s*%[%s*['\"]([%w_:%-]+)['\"]%s*%]" },
    { id = 'qb_add_item', confidence = 4, pattern = "AddItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'qb_remove_item', confidence = 4, pattern = "RemoveItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'qb_has_item', confidence = 4, pattern = "HasItem%s*%([^,\n]*['\"]([%w_:%-]+)['\"]" },
    { id = 'qb_get_item', confidence = 4, pattern = "GetItemByName%s*%(%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'qb_inventory_add', confidence = 4, pattern = "exports%s*%[%s*['\"]qb%-inventory['\"]%s*%]%s*:%s*AddItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'qb_inventory_remove', confidence = 4, pattern = "exports%s*%[%s*['\"]qb%-inventory['\"]%s*%]%s*:%s*RemoveItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'ox_inventory_add', confidence = 4, pattern = "exports%s*%[%s*['\"]ox_inventory['\"]%s*%]%s*:%s*AddItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" },
    { id = 'ox_inventory_remove', confidence = 4, pattern = "exports%s*%[%s*['\"]ox_inventory['\"]%s*%]%s*:%s*RemoveItem%s*%([^,\n]+,%s*['\"]([%w_:%-]+)['\"]" }
}

local function normalizePath(path)
    return (path or ''):gsub('\\', '/')
end

local function lowerTrim(value)
    if type(value) ~= 'string' then return '' end
    return value:lower():gsub('^%s+', ''):gsub('%s+$', '')
end

local function isValidItemToken(token)
    if type(token) ~= 'string' then return false end
    if #token < 2 or #token > 64 then return false end
    if not token:match('^[%w_:%-]+$') then return false end
    return true
end

local function safePrint(message)
    print(('[HH_itemaudit] %s'):format(message))
end

local function getQbItemSet()
    if GetResourceState('qb-core') ~= 'started' then
        return nil, 'qb-core is not started'
    end

    local items
    local okExport, exportItems = pcall(function()
        return exports['qb-core']:GetSharedItems()
    end)

    if okExport and type(exportItems) == 'table' then
        items = exportItems
    elseif QBCore and QBCore.Shared and type(QBCore.Shared.Items) == 'table' then
        items = QBCore.Shared.Items
    end

    if type(items) ~= 'table' then
        return nil, 'could not read qb-core shared items table'
    end

    local set = {}
    local count = 0
    for key, data in pairs(items) do
        local keyName = lowerTrim(tostring(key))
        if keyName ~= '' then
            if not set[keyName] then count = count + 1 end
            set[keyName] = true
        end

        if type(data) == 'table' and type(data.name) == 'string' then
            local dataName = lowerTrim(data.name)
            if dataName ~= '' then
                if not set[dataName] then count = count + 1 end
                set[dataName] = true
            end
        end
    end

    return set, nil, count
end

local function collectFiles(resourceName)
    local root = GetResourcePath(resourceName)
    if type(root) ~= 'string' or root == '' then return {} end

    local files = {}
    local seen = {}
    local isWindows = root:find('\\', 1, true) ~= nil or root:match('^%a:[/\\]') ~= nil
    local command = isWindows and ('cmd /c dir /b /s "%s"'):format(root) or ('find "%s" -type f'):format(root)
    if not io or not io.popen then
        safePrint(('Skipped %s: io.popen is unavailable on this runtime.'):format(resourceName))
        return files
    end
    local pipe = io.popen(command)
    if not pipe then return files end

    local normalizedRoot = normalizePath(root)
    local extensions = Config.FileExtensions or {}

    for fullPath in pipe:lines() do
        local normalizedFull = normalizePath(fullPath)
        local lowerFull = normalizedFull:lower()
        local matchesExtension = false

        for i = 1, #extensions do
            local ext = extensions[i]
            if lowerFull:sub(-#ext) == ext then
                matchesExtension = true
                break
            end
        end

        if matchesExtension then
            local relative = normalizedFull
            if normalizedFull:sub(1, #normalizedRoot) == normalizedRoot then
                relative = normalizedFull:sub(#normalizedRoot + 1)
                if relative:sub(1, 1) == '/' then
                    relative = relative:sub(2)
                end
            end
            if relative ~= '' and not seen[relative] then
                seen[relative] = true
                files[#files + 1] = relative
            end
        end
    end

    pipe:close()
    return files
end

local function addReference(map, itemName, resourceName, filePath, lineNo, reason, confidence)
    local normalized = lowerTrim(itemName)
    if not isValidItemToken(normalized) then return end
    if Config.IgnoreItems and Config.IgnoreItems[normalized] then return end

    local entry = map[normalized]
    if not entry then
        entry = {
            count = 0,
            maxConfidence = 0,
            locations = {},
            _seenLocations = {}
        }
        map[normalized] = entry
    end

    local location = ('%s/%s:%d'):format(resourceName, filePath, lineNo)
    local reasonTag = reason and (' [' .. reason .. ']') or ''
    local locationWithReason = location .. reasonTag

    if not entry._seenLocations[locationWithReason] then
        entry._seenLocations[locationWithReason] = true
        entry.count = entry.count + 1
        if #entry.locations < (Config.MaxLocationsPerItem or 8) then
            entry.locations[#entry.locations + 1] = locationWithReason
        end
    end

    if confidence and confidence > entry.maxConfidence then
        entry.maxConfidence = confidence
    end
end

local function scanLine(map, resourceName, filePath, lineNo, line)
    local stripped = line:gsub('%-%-.*$', '')
    if stripped == '' then return end

    for i = 1, #PATTERNS do
        local p = PATTERNS[i]
        for token in stripped:gmatch(p.pattern) do
            addReference(map, token, resourceName, filePath, lineNo, p.id, p.confidence)
        end
    end

    for key, token in stripped:gmatch("([%w_]+)%s*=%s*['\"]([%w_:%-]+)['\"]") do
        local lowerKey = key:lower()
        if lowerKey:find('item', 1, true) then
            addReference(map, token, resourceName, filePath, lineNo, ('kv:' .. lowerKey), 3)
        end
    end

    for key, token in stripped:gmatch("\"([%w_]+)\"%s*:%s*\"([%w_:%-]+)\"") do
        local lowerKey = key:lower()
        if lowerKey:find('item', 1, true) then
            addReference(map, token, resourceName, filePath, lineNo, ('json:' .. lowerKey), 3)
        end
    end

    local lowerLine = stripped:lower()
    if lowerLine:find('items', 1, true) then
        for token in stripped:gmatch("['\"]([%w_:%-]+)['\"]") do
            addReference(map, token, resourceName, filePath, lineNo, 'items_list', 1)
        end
    end
end

local function scanResourceFiles(resourceName, references, stats)
    local files = collectFiles(resourceName)
    for i = 1, #files do
        local filePath = files[i]
        local content = LoadResourceFile(resourceName, filePath)
        if content and content ~= '' then
            local sizeKb = (#content / 1024.0)
            if sizeKb <= (Config.MaxFileSizeKB or 1024) then
                stats.filesScanned = stats.filesScanned + 1
                local lineNo = 0
                for line in (content .. '\n'):gmatch('(.-)\r?\n') do
                    lineNo = lineNo + 1
                    scanLine(references, resourceName, filePath, lineNo, line)
                end
            end
        end
    end
end

local function sortMissing(missing)
    table.sort(missing, function(a, b)
        if a.info.count == b.info.count then
            return a.item < b.item
        end
        return a.info.count > b.info.count
    end)
end

local function runAudit(invoker)
    local qbItemSet, qbErr, qbItemCount = getQbItemSet()
    if not qbItemSet then
        safePrint(('Audit aborted: %s'):format(qbErr or 'unknown qb-core issue'))
        return false
    end

    local references = {}
    local stats = {
        resourcesScanned = 0,
        filesScanned = 0
    }

    for i = 0, GetNumResources() - 1 do
        local resourceName = GetResourceByFindIndex(i)
        if resourceName and resourceName ~= RESOURCE_NAME and not (Config.IgnoreResources and Config.IgnoreResources[resourceName]) then
            local state = GetResourceState(resourceName)
            if state ~= 'missing' and state ~= 'unknown' then
                stats.resourcesScanned = stats.resourcesScanned + 1
                scanResourceFiles(resourceName, references, stats)
            end
        end
    end

    local missing = {}
    local totalRefs = 0
    for item, info in pairs(references) do
        totalRefs = totalRefs + info.count
        if not qbItemSet[item] then
            missing[#missing + 1] = { item = item, info = info }
        end
    end

    sortMissing(missing)

    safePrint(('Scanned resources=%d files=%d refs=%d qbItems=%d missing=%d'):format(
        stats.resourcesScanned,
        stats.filesScanned,
        totalRefs,
        qbItemCount or 0,
        #missing
    ))

    if #missing == 0 then
        safePrint('No missing items found.')
        return true
    end

    local maxPrint = Config.MaxItemsPrinted or 300
    local printed = 0
    for i = 1, #missing do
        local row = missing[i]
        printed = printed + 1
        if printed > maxPrint then break end
        safePrint(('MISSING %-32s refs=%d sample=%s'):format(
            row.item,
            row.info.count,
            table.concat(row.info.locations, ' | ')
        ))
    end

    if #missing > maxPrint then
        safePrint(('...and %d more missing item names (increase Config.MaxItemsPrinted).'):format(#missing - maxPrint))
    end

    if invoker and invoker > 0 then
        TriggerClientEvent('QBCore:Notify', invoker, ('Item audit done. Missing items: %d'):format(#missing), 'primary')
    end

    return true
end

RegisterCommand(Config.Command or 'itemaudit', function(source)
    if source > 0 then
        local hasPerm = QBCore.Functions.HasPermission(source, 'admin') or IsPlayerAceAllowed(source, 'command.' .. (Config.Command or 'itemaudit'))
        if not hasPerm then
            TriggerClientEvent('QBCore:Notify', source, 'No permission to run item audit.', 'error')
            return
        end
    end
    runAudit(source)
end, false)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= RESOURCE_NAME then return end
    safePrint(('Loaded. Run /%s to scan for missing items.'):format(Config.Command or 'itemaudit'))
    if Config.AutoRunOnStart then
        SetTimeout(Config.AutoRunDelayMs or 15000, function()
            runAudit(0)
        end)
    end
end)
