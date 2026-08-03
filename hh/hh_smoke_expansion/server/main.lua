local QBCore

local function getQBCore()
    if QBCore then
        return QBCore
    end

    local ok, obj = pcall(function()
        return exports["qb-core"]:GetCoreObject()
    end)
    if ok and obj then
        QBCore = obj
    end

    return QBCore
end

local function normalizeName(name)
    if type(name) ~= "string" then
        return ""
    end
    return string.lower(name)
end

local function notify(src, text, ntype)
    TriggerClientEvent("QBCore:Notify", src, text, ntype or "primary")
end

local function getPlayer(src)
    local qb = getQBCore()
    if not qb then
        return nil
    end
    return qb.Functions.GetPlayer(src)
end

local function itemBox(src, itemName, action, amount)
    local qb = getQBCore()
    if not qb or not qb.Shared or not qb.Shared.Items then
        return
    end
    local shared = qb.Shared.Items[itemName]
    if shared then
        TriggerClientEvent("inventory:client:ItemBox", src, shared, action or "add", amount or 1)
    end
end

local function removeItem(Player, itemName, amount, slot)
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    if slot then
        local okSlot = Player.Functions.RemoveItem(itemName, amount, slot)
        if okSlot then
            return true
        end
    end
    return Player.Functions.RemoveItem(itemName, amount)
end

local function addItem(Player, itemName, amount)
    amount = math.max(1, math.floor(tonumber(amount) or 1))
    return Player.Functions.AddItem(itemName, amount)
end

local function listDeviceOptions(Player, deviceCfg)
    local options = {}
    for i = 1, #(deviceCfg.sourceItems or {}) do
        local source = deviceCfg.sourceItems[i]
        local itemName = tostring(source.item or "")
        if itemName ~= "" then
            local required = math.max(1, math.floor(tonumber(source.amount) or 1))
            local invItem = Player.Functions.GetItemByName(itemName)
            local have = math.floor(tonumber(invItem and invItem.amount or 0) or 0)
            if have >= required then
                options[#options + 1] = {
                    item = itemName,
                    label = tostring(source.label or itemName),
                    amount = required,
                    thc = math.max(1, math.floor(tonumber(source.thc) or 1)),
                    style = tostring(deviceCfg.style or "bong")
                }
            end
        end
    end
    return options
end

local function registerSmokeableUseables()
    local qb = getQBCore()
    if not qb then
        return
    end

    for itemName, cfg in pairs(Config.Smokeables or {}) do
        qb.Functions.CreateUseableItem(itemName, function(source, item)
            local Player = getPlayer(source)
            if not Player then
                return
            end

            local slot = item and item.slot or nil
            local removed = removeItem(Player, itemName, 1, slot)
            if not removed then
                notify(source, ("Missing %s."):format(itemName), "error")
                return
            end

            itemBox(source, itemName, "remove", 1)

            TriggerClientEvent("hh_smoke_expansion:client:playSmoke", source, {
                label = tostring(cfg.label or itemName),
                style = tostring(cfg.style or "joint"),
                thc = math.max(1, math.floor(tonumber(cfg.thc) or 1)),
                durationMs = math.max(5000, math.floor(tonumber(cfg.durationMs) or 30000)),
                stressRelief = math.max(0, math.floor(tonumber(cfg.stressRelief) or 0))
            })
        end)
    end
end

local function registerDeviceUseables()
    local qb = getQBCore()
    if not qb then
        return
    end

    for deviceName, cfg in pairs(Config.Devices or {}) do
        qb.Functions.CreateUseableItem(deviceName, function(source)
            local Player = getPlayer(source)
            if not Player then
                return
            end

            local options = listDeviceOptions(Player, cfg)
            if #options < 1 then
                notify(source, "You do not have valid material for that device.", "error")
                return
            end

            TriggerClientEvent("hh_smoke_expansion:client:openDeviceMenu", source, deviceName, {
                label = tostring(cfg.label or deviceName),
                style = tostring(cfg.style or "bong"),
                thcMultiplier = tonumber(cfg.thcMultiplier) or 1.0,
                durationMs = math.max(5000, math.floor(tonumber(cfg.durationMs) or 40000))
            }, options)
        end)
    end
end

local function matchesWaxSource(itemName, sourceDef)
    local lname = normalizeName(itemName)
    if lname == "" then
        return false
    end
    local exact = normalizeName(sourceDef.item or "")
    if exact ~= "" and exact == lname then
        return true
    end
    local prefix = normalizeName(sourceDef.prefix or "")
    if prefix ~= "" and string.sub(lname, 1, #prefix) == prefix then
        return true
    end
    return false
end

local function findConvertibleBrick(Player, preferredItem)
    local items = (Player.PlayerData and Player.PlayerData.items) or {}
    local preferred = normalizeName(preferredItem or "")
    for _, inv in pairs(items) do
        local invName = tostring(inv and inv.name or "")
        local lname = normalizeName(invName)
        if lname ~= "" and (preferred == "" or preferred == lname) then
            for i = 1, #(Config.BrickToWax.sources or {}) do
                local source = Config.BrickToWax.sources[i]
                if matchesWaxSource(lname, source) then
                    return {
                        item = invName,
                        slot = inv.slot,
                        remove = math.max(1, math.floor(tonumber(source.remove) or 1))
                    }
                end
            end
        end
    end
    return nil
end

local function processWaxConversion(src, preferredItem)
    if not (Config.BrickToWax and Config.BrickToWax.enabled) then
        notify(src, "Brick to wax is disabled.", "error")
        return
    end

    local Player = getPlayer(src)
    if not Player then
        return
    end

    local brick = findConvertibleBrick(Player, preferredItem)
    if not brick then
        notify(src, "No convertible weed brick found.", "error")
        return
    end

    local removed = removeItem(Player, brick.item, brick.remove, brick.slot)
    if not removed then
        notify(src, "Failed to remove brick.", "error")
        return
    end

    local minYield = math.max(1, math.floor(tonumber(Config.BrickToWax.yieldMin) or 1))
    local maxYield = math.max(1, math.floor(tonumber(Config.BrickToWax.yieldMax) or 1))
    if minYield > maxYield then
        minYield, maxYield = maxYield, minYield
    end
    local yield = math.random(minYield, maxYield)

    local waxItem = tostring(Config.BrickToWax.waxItem or "hh_wax")
    local added = addItem(Player, waxItem, yield)
    if not added then
        -- Refund on failure.
        addItem(Player, brick.item, brick.remove)
        notify(src, "Failed to add wax output.", "error")
        return
    end

    itemBox(src, brick.item, "remove", brick.remove)
    itemBox(src, waxItem, "add", yield)
    notify(src, ("Processed %s into %dx %s."):format(brick.item, yield, waxItem), "success")
end

RegisterNetEvent("hh_smoke_expansion:server:consumeDeviceSource", function(deviceName, sourceItem)
    local src = source
    local deviceKey = tostring(deviceName or "")
    local sourceKey = tostring(sourceItem or "")

    local device = (Config.Devices or {})[deviceKey]
    if not device or sourceKey == "" then
        notify(src, "Invalid device request.", "error")
        return
    end

    local selected
    for i = 1, #(device.sourceItems or {}) do
        local sourceCfg = device.sourceItems[i]
        if tostring(sourceCfg.item or "") == sourceKey then
            selected = sourceCfg
            break
        end
    end

    if not selected then
        notify(src, "Invalid source item.", "error")
        return
    end

    local Player = getPlayer(src)
    if not Player then
        return
    end

    local required = math.max(1, math.floor(tonumber(selected.amount) or 1))
    local invItem = Player.Functions.GetItemByName(sourceKey)
    local have = math.floor(tonumber(invItem and invItem.amount or 0) or 0)
    if have < required then
        notify(src, ("Missing %dx %s."):format(required, sourceKey), "error")
        return
    end

    local removed = removeItem(Player, sourceKey, required, invItem and invItem.slot or nil)
    if not removed then
        notify(src, "Failed to consume source.", "error")
        return
    end

    itemBox(src, sourceKey, "remove", required)

    local baseThc = math.max(1, math.floor(tonumber(selected.thc) or 1))
    local multiplier = tonumber(device.thcMultiplier) or 1.0
    local finalThc = math.max(1, math.min(100, math.floor(baseThc * multiplier)))
    local stressRelief = math.max(0, math.floor(finalThc * 0.25))

    TriggerClientEvent("hh_smoke_expansion:client:playSmoke", src, {
        label = ("%s - %s"):format(tostring(device.label or deviceKey), tostring(selected.label or sourceKey)),
        style = tostring(device.style or "bong"),
        thc = finalThc,
        durationMs = math.max(5000, math.floor(tonumber(device.durationMs) or 40000)),
        stressRelief = stressRelief
    })
end)

RegisterNetEvent("hh_smoke_expansion:server:makeWax", function(preferredItem)
    processWaxConversion(source, preferredItem)
end)

exports("ProcessBrickToWax", function(src, preferredItem)
    processWaxConversion(src, preferredItem)
end)

CreateThread(function()
    Wait(500)
    registerSmokeableUseables()
    registerDeviceUseables()
end)

AddEventHandler("onResourceStart", function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    Wait(500)
    registerSmokeableUseables()
    registerDeviceUseables()
end)

RegisterCommand((Config.BrickToWax and Config.BrickToWax.command) or "makewax", function(source, args)
    if source <= 0 then
        return
    end
    local preferred = args and args[1] or nil
    processWaxConversion(source, preferred)
end, false)
