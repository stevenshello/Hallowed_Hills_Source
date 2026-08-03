local QBCore = exports['qb-core']:GetCoreObject()
RegisterNetEvent('QBCore:Client:UpdateObject', function()
    QBCore = exports['qb-core']:GetCoreObject()
end)

local headerShown = false
local sendData = nil

local function cloneMenuData(data)
    if table.clone then
        return table.clone(data)
    end

    local clone = {}
    for k, v in pairs(data) do
        if type(v) == 'table' then
            clone[k] = cloneMenuData(v)
        else
            clone[k] = v
        end
    end
    return clone
end

local function sortData(data, skipfirst)
    local header = data[1]
    local tempData = data

    if skipfirst then table.remove(tempData, 1) end

    table.sort(tempData, function(a, b)
        return tostring(a.header or '') < tostring(b.header or '')
    end)

    if skipfirst then table.insert(tempData, 1, header) end

    return tempData
end

local function startsWith(value, prefix)
    value = tostring(value or '')
    return string.sub(value, 1, #prefix) == prefix
end

local function hasImageExtension(value)
    value = string.lower(tostring(value or ''))
    return string.find(value, '%.png$') or string.find(value, '%.jpg$') or string.find(value, '%.jpeg$') or string.find(value, '%.webp$') or string.find(value, '%.gif$') or string.find(value, '%.svg$')
end

local function isDirectImagePath(value)
    value = tostring(value or '')
    return startsWith(value, 'http://') or startsWith(value, 'https://') or startsWith(value, 'nui://') or startsWith(value, './') or startsWith(value, '../') or startsWith(value, '/') or startsWith(value, 'data:image/')
end

local function inventoryImageFile(value)
    value = tostring(value or '')
    if value == '' then return nil end
    if hasImageExtension(value) then return value end
    return value .. '.png'
end

local function inventoryImagePath(value)
    value = tostring(value or '')
    if value == '' then return nil end
    if isDirectImagePath(value) then return value end
    local imageFile = inventoryImageFile(value)
    if not imageFile then return nil end
    return 'nui://qb-inventory/html/images/' .. imageFile
end

local function tableValue(tbl, keys)
    if type(tbl) ~= 'table' then return nil end
    for _, key in ipairs(keys) do
        local value = tbl[key]
        if value ~= nil and value ~= '' then return value end
    end
    return nil
end

local function nestedArgs(menuItem)
    if type(menuItem) ~= 'table' then return nil end
    if type(menuItem.args) == 'table' then return menuItem.args end
    if type(menuItem.params) == 'table' and type(menuItem.params.args) == 'table' then return menuItem.params.args end
    return nil
end

local function getNestedItemTable(menuItem)
    local args = nestedArgs(menuItem)
    if type(args) == 'table' then
        if type(args.item) == 'table' then return args.item end
        if type(args.data) == 'table' and type(args.data.item) == 'table' then return args.data.item end
        if type(args.itemData) == 'table' then return args.itemData end
    end

    if type(menuItem.item) == 'table' then return menuItem.item end
    if type(menuItem.itemData) == 'table' then return menuItem.itemData end
    return nil
end

local function extractItemName(menuItem)
    local itemKeys = { 'item', 'itemName', 'item_name', 'name', 'id' }

    for _, key in ipairs(itemKeys) do
        local value = menuItem[key]
        if type(value) == 'string' or type(value) == 'number' then
            value = tostring(value)
            if value ~= '' then return value end
        end
    end

    local itemTable = getNestedItemTable(menuItem)
    local nestedItem = tableValue(itemTable, itemKeys)
    if nestedItem ~= nil then return tostring(nestedItem) end

    local args = nestedArgs(menuItem)
    if type(args) == 'table' then
        for _, key in ipairs(itemKeys) do
            local value = args[key]
            if type(value) == 'string' or type(value) == 'number' then
                value = tostring(value)
                if value ~= '' then return value end
            end
        end
    end

    return nil
end

local function extractImageName(menuItem)
    local imageKeys = { 'image', 'img', 'picture', 'thumbnail', 'iconImage' }
    local customImage = tableValue(menuItem, imageKeys)
    if customImage ~= nil then return tostring(customImage) end

    local itemTable = getNestedItemTable(menuItem)
    customImage = tableValue(itemTable, imageKeys)
    if customImage ~= nil then return tostring(customImage) end

    local args = nestedArgs(menuItem)
    customImage = tableValue(args, imageKeys)
    if customImage ~= nil then return tostring(customImage) end

    return nil
end

local function extractMeta(menuItem, metaName, keys)
    if menuItem[metaName] == nil then
        local itemTable = getNestedItemTable(menuItem)
        local value = tableValue(itemTable, keys)
        if value ~= nil then menuItem[metaName] = value end
    end

    if menuItem[metaName] == nil then
        local args = nestedArgs(menuItem)
        local value = tableValue(args, keys)
        if value ~= nil then menuItem[metaName] = value end
    end
end

local function applySharedItem(menuItem, itemName)
    if not itemName or itemName == '' then return end
    if not QBCore or not QBCore.Shared or not QBCore.Shared.Items then return end

    local sharedItem = QBCore.Shared.Items[tostring(itemName)]
    if not sharedItem then return end

    if sharedItem.label and (not menuItem.itemLabel or menuItem.itemLabel == '') then
        menuItem.itemLabel = sharedItem.label
    end

    if sharedItem.image and sharedItem.image ~= '' and (not menuItem.image or menuItem.image == '') then
        menuItem.image = inventoryImagePath(sharedItem.image)
    end
end

local function normalizeMenuData(data)
    if not data then return data end

    for _, v in pairs(data) do
        if type(v) == 'table' then
            local extractedImage = extractImageName(v)
            local extractedItem = extractItemName(v)

            if extractedItem and extractedItem ~= '' then
                v.item = tostring(extractedItem)
            end

            if extractedImage and extractedImage ~= '' then
                v.image = inventoryImagePath(extractedImage)
            end

            if v.item and v.item ~= '' then
                applySharedItem(v, tostring(v.item))
                if not v.image or v.image == '' then
                    v.image = inventoryImagePath(v.item)
                end
            end

            -- Backwards compatibility: if an old menu used icon = 'water_bottle', treat it as an item image
            -- only when that value exists in QBCore.Shared.Items. FontAwesome classes stay normal icons.
            if v.icon and QBCore and QBCore.Shared and QBCore.Shared.Items then
                local iconValue = tostring(v.icon)
                local sharedItem = QBCore.Shared.Items[iconValue]
                if sharedItem and not v.image then
                    v.item = iconValue
                    if sharedItem.image and sharedItem.image ~= '' then
                        v.image = inventoryImagePath(sharedItem.image)
                    else
                        v.image = inventoryImagePath(iconValue)
                    end
                elseif isDirectImagePath(iconValue) and not v.image then
                    v.image = iconValue
                end
            end

            -- Pull common shop metadata from nested args/item tables so badges appear without rewriting shop scripts.
            extractMeta(v, 'price', { 'price', 'cost', 'value' })
            extractMeta(v, 'amount', { 'amount', 'count', 'qty', 'quantity' })
            extractMeta(v, 'stock', { 'stock', 'available', 'availability' })
            extractMeta(v, 'category', { 'category', 'type' })
        end
    end

    return data
end

local function openMenu(data, sort, skipFirst)
    if not data or not next(data) then return end

    if sort then data = sortData(data, skipFirst) end
    data = normalizeMenuData(data)

    SetNuiFocus(true, true)
    headerShown = false
    sendData = data

    SendNUIMessage({
        action = 'OPEN_MENU',
        data = cloneMenuData(data)
    })
end

local function closeMenu()
    sendData = nil
    headerShown = false
    SetNuiFocus(false, false)

    SendNUIMessage({
        action = 'CLOSE_MENU'
    })
end

local function showHeader(data)
    if not data or not next(data) then return end

    data = normalizeMenuData(data)
    headerShown = true
    sendData = data

    SendNUIMessage({
        action = 'SHOW_HEADER',
        data = cloneMenuData(data)
    })
end

RegisterNetEvent('qb-menu:client:openMenu', function(data, sort, skipFirst)
    openMenu(data, sort, skipFirst)
end)

RegisterNetEvent('qb-menu:client:closeMenu', function()
    closeMenu()
end)

RegisterNUICallback('clickedButton', function(option, cb)
    if headerShown then headerShown = false end

    local index = tonumber(option)
    local data = sendData and sendData[index]

    sendData = nil
    SetNuiFocus(false, false)

    if not data then
        cb('ok')
        return
    end

    PlaySoundFrontend(-1, 'Highlight_Cancel', 'DLC_HEIST_PLANNING_BOARD_SOUNDS', true)

    if data.action ~= nil then
        data.action()
        cb('ok')
        return
    end

    local params = data.params
    if params and params.event then
        if params.isServer then
            TriggerServerEvent(params.event, params.args)
        elseif params.isCommand then
            ExecuteCommand(params.event)
        elseif params.isQBCommand then
            TriggerServerEvent('QBCore:CallCommand', params.event, params.args)
        elseif params.isAction then
            params.event(params.args)
        else
            TriggerEvent(params.event, params.args)
        end
    end

    cb('ok')
end)

RegisterNUICallback('closeMenu', function(_, cb)
    headerShown = false
    sendData = nil
    SetNuiFocus(false, false)
    cb('ok')
    TriggerEvent('qb-menu:client:menuClosed')
end)

RegisterCommand('playerfocus', function()
    if headerShown then
        SetNuiFocus(true, true)
    end
end, false)

RegisterKeyMapping('playerFocus', 'Give Menu Focus', 'keyboard', 'LMENU')

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    SetNuiFocus(false, false)
end)

exports('openMenu', openMenu)
exports('closeMenu', closeMenu)
exports('showHeader', showHeader)
