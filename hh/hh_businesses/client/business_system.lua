local QBCore = exports['qb-core']:GetCoreObject()

local TillZones = {}
local ManagementZones = {}
local BaggingZones = {}
local ZonesReady = false
local BagSizes = {
    { key = "eighth", label = "1/8 oz", ounces = 0.125 },
    { key = "quarter", label = "1/4 oz", ounces = 0.25 },
    { key = "half", label = "1/2 oz", ounces = 0.50 },
    { key = "oz", label = "1 oz", ounces = 1.00 }
}

local function getConfig()
    return Config and Config.PlayerOwnedBusinesses or nil
end

local function getBaggingConfig()
    return Config and Config.WeedBaggingStation or nil
end

local function isEnabled()
    local cfg = getConfig()
    return cfg and cfg.Enabled == true
end

local function isResourceStarted(resourceName)
    return GetResourceState(resourceName) == "started"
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
    AddTextEntry('HH_BUSINESS_KB', tostring(title or "Input"))
    DisplayOnscreenKeyboard(1, 'HH_BUSINESS_KB', '', tostring(defaultText or ''), '', '', '', tonumber(maxLength) or 16)
    while UpdateOnscreenKeyboard() == 0 do
        Wait(0)
    end
    if UpdateOnscreenKeyboard() == 1 then
        return GetOnscreenKeyboardResult()
    end
    return nil
end

local function promptNumberInput(header, text, defaultValue)
    if isResourceStarted('qb-input') and exports['qb-input'] and exports['qb-input'].ShowInput then
        local result = exports['qb-input']:ShowInput({
            header = tostring(header or "Enter Amount"),
            submitText = "Confirm",
            inputs = {
                {
                    type = "number",
                    isRequired = true,
                    name = "amount",
                    text = tostring(text or "Amount"),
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

    local out = promptKeyboard(tostring(header or "Amount"), tostring(defaultValue or 1), 8)
    local value = tonumber(out or "")
    if not value then
        return nil
    end
    return math.floor(value)
end

local function promptTextInput(header, text, defaultValue, maxLength)
    if isResourceStarted('qb-input') and exports['qb-input'] and exports['qb-input'].ShowInput then
        local result = exports['qb-input']:ShowInput({
            header = tostring(header or "Enter Value"),
            submitText = "Confirm",
            inputs = {
                {
                    type = "text",
                    isRequired = true,
                    name = "value",
                    text = tostring(text or "Value"),
                    default = tostring(defaultValue or "")
                }
            }
        })
        local value = result and tostring(result.value or "") or ""
        value = value:gsub("^%s+", ""):gsub("%s+$", "")
        if value == "" then
            return nil
        end
        return value
    end

    local out = promptKeyboard(tostring(header or "Input"), tostring(defaultValue or ""), tonumber(maxLength) or 64)
    out = tostring(out or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if out == "" then
        return nil
    end
    return out
end

local function getBusinessList()
    local cfg = getConfig()
    return (cfg and cfg.Businesses) or {}
end

local function getBusinessById(businessId)
    local key = tostring(businessId or "")
    if key == "" then
        return nil
    end
    for _, business in ipairs(getBusinessList()) do
        if tostring(business.id or "") == key then
            return business
        end
    end
    return nil
end

local function toLower(value)
    return tostring(value or ""):lower()
end

local function normalizeMenuMode(value)
    local mode = toLower(value)
    if mode == "manager" or mode == "brick_stock" or mode == "product_stock" or mode == "till" then
        return mode
    end
    return "till"
end

local function isWeedBrickItem(itemName)
    local key = toLower(itemName)
    return key == "weed_brick" or key:sub(1, 11) == "weed_brick_"
end

local function hasWeedBrickStock(stock)
    for itemName, amount in pairs(type(stock) == "table" and stock or {}) do
        if isWeedBrickItem(itemName) and math.max(0, math.floor(tonumber(amount) or 0)) > 0 then
            return true
        end
    end
    return false
end

local function isCurrentWeedProductItem(itemName)
    local item = toLower(itemName)
    if item == "" then return false end
    return item == "marijuana"
        or item == "weed_bag"
        or item == "weed_wax"
        or item == "hh_wax"
        or item == "wax"
        or item == "joint"
        or item == "weed_seeds"
        or item == "empty_weed_bag"
        or item == "weed_brick"
        or item:sub(1, 5) == "weed_"
        or item:sub(1, 6) == "joint_"
end

local function canOrderCatalogItem(businessId, itemName)
    local biz = toLower(businessId)
    if biz == "weed_shop" then
        -- Weed shop can order configured weed supplies and current sellable products.
        -- The server still validates catalog, price, and stock capacity.
        return isCurrentWeedProductItem(itemName)
    end
    return true
end

-- HH v3: the public kiosk sells finished retail product, not wholesale bricks/seeds/supplies.
local function isWeedShopKioskProduct(itemName)
    local item = toLower(itemName)
    if item == "" or isWeedBrickItem(item) then
        return false
    end
    if item == "weed_seeds" or item == "empty_weed_bag" or item:sub(-5) == "_seed" then
        return false
    end
    return item == "weed_wax"
        or item == "hh_wax"
        or item == "wax"
        or item == "joint"
        or item:sub(1, 6) == "joint_"
        or item:sub(1, 5) == "weed_"
        or item == "marijuana"
        or item == "weed_bag"
end

local function resolveStockLabel(itemName, tillData)
    local target = tostring(itemName or "")
    for _, item in ipairs((type(tillData) == "table" and type(tillData.catalog) == "table") and tillData.catalog or {}) do
        if tostring(item.item or "") == target then
            return tostring(item.label or target)
        end
    end
    local shared = QBCore and QBCore.Shared and QBCore.Shared.Items and QBCore.Shared.Items[target]
    if type(shared) == "table" and tostring(shared.label or "") ~= "" then
        return tostring(shared.label)
    end
    return target
end

local function callback(name, ...)
    local p = promise.new()
    QBCore.Functions.TriggerCallback(name, function(result)
        p:resolve(result)
    end, ...)
    return Citizen.Await(p)
end

local function formatMoney(value)
    return math.max(0, math.floor(tonumber(value) or 0))
end

local function formatOunces(value)
    return string.format("%.2f", tonumber(value) or 0.0)
end

local function openWeedBaggingMenu()
    local payload = callback('hh_business:server:getBaggableBricks')
    if type(payload) ~= "table" then
        QBCore.Functions.Notify("Bagging station unavailable.", "error")
        return
    end

    local entries = {
        { header = "Brick Breakdown Station", txt = "Convert bricks into dispensary bag sizes", isMenuHeader = true }
    }

    local bricks = type(payload.bricks) == "table" and payload.bricks or {}
    if #bricks == 0 then
        entries[#entries + 1] = {
            header = "No Weed Bricks Found",
            txt = "Current marijuana/wax/joint products can be billed or sold directly. Brick breakdown is only for legacy bricks.",
            params = { event = "hh_business:client:openWeedBaggingMenu" }
        }
    else
        for _, brick in ipairs(bricks) do
            local slot = tonumber(brick.slot) or 0
            local strain = tostring(brick.strainName or "Unknown Strain")
            local ounces = tonumber(brick.availableOz) or 0.0
            local sellPrice = formatMoney(brick.sellPrice)
            local quality = math.max(0, math.min(100, math.floor(tonumber(brick.quality) or 0)))

            entries[#entries + 1] = {
                header = ("%s (Slot %d)"):format(strain, slot),
                txt = ("Available: %soz | Brick value: $%d | Quality: %d%%"):format(formatOunces(ounces), sellPrice, quality),
                params = {
                    event = "hh_business:client:openWeedBaggingSizeMenu",
                    args = {
                        slot = slot,
                        availableOz = ounces,
                        strainName = strain
                    }
                }
            }
        end
    end

    openMenu(entries)
end

local function openWeedBaggingSizeMenu(data)
    local slot = type(data) == "table" and tonumber(data.slot) or nil
    local availableOz = type(data) == "table" and tonumber(data.availableOz) or 0.0
    local strainName = type(data) == "table" and tostring(data.strainName or "Unknown Strain") or "Unknown Strain"
    if not slot or slot <= 0 then
        QBCore.Functions.Notify("Invalid brick slot.", "error")
        return
    end

    local entries = {
        { header = ("Package Brick: %s"):format(strainName), txt = ("Available: %soz"):format(formatOunces(availableOz)), isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openWeedBaggingMenu" } }
    }

    local hasOption = false
    for _, size in ipairs(BagSizes) do
        local maxCount = math.floor((availableOz / size.ounces) + 1e-6)
        if maxCount > 0 then
            hasOption = true
            entries[#entries + 1] = {
                header = ("Package %s"):format(size.label),
                txt = ("Max craft now: %d"):format(maxCount),
                params = {
                    event = "hh_business:client:promptWeedBaggingQuantity",
                    args = {
                        slot = slot,
                        packageKey = size.key,
                        label = size.label,
                        maxCount = maxCount
                    }
                }
            }
        end
    end

    if not hasOption then
        entries[#entries + 1] = {
            header = "Not Enough Ounces",
            txt = "This brick does not have enough ounces left for any bag size.",
            params = { event = "hh_business:client:openWeedBaggingMenu" }
        }
    end

    openMenu(entries)
end

local function getNearbyPlayers(maxDistance)
    local out = {}
    local ped = PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return out
    end
    local myPos = GetEntityCoords(ped)
    local limit = tonumber(maxDistance) or 8.0
    local myServerId = GetPlayerServerId(PlayerId())

    for _, playerIdx in ipairs(GetActivePlayers()) do
        local serverId = GetPlayerServerId(playerIdx)
        if serverId and serverId > 0 and serverId ~= myServerId then
            local playerPed = GetPlayerPed(playerIdx)
            if playerPed and playerPed ~= 0 and DoesEntityExist(playerPed) then
                local pos = GetEntityCoords(playerPed)
                local dist = #(myPos - pos)
                if dist <= limit then
                    out[#out + 1] = {
                        id = serverId,
                        name = GetPlayerName(playerIdx) or ("ID %d"):format(serverId),
                        distance = dist
                    }
                end
            end
        end
    end

    table.sort(out, function(a, b)
        return a.distance < b.distance
    end)
    return out
end

local function openCustomerBuyMenu(tillData, selfServe)
    local kioskMode = selfServe == true and toLower(tillData.businessId) == "weed_shop"
    local menuTitle = kioskMode and "Self-Serve Weed Kiosk" or "Order Products"
    local entries = {
        { header = ("%s - %s"):format(tostring(tillData.label or tillData.businessId or "Business"), menuTitle), txt = kioskMode and "Purchase finished product currently stocked by the shop." or "", isMenuHeader = true },
        kioskMode
            and { header = "< Close Kiosk", txt = "", params = { event = "" } }
            or { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId } } }
    }

    local count = 0
    local variantRows = type(tillData.stockVariants) == "table" and tillData.stockVariants or {}
    local variantUsedByItem = {}
    for _, row in ipairs(variantRows) do
        local itemName = tostring(row.item or "")
        local inStock = math.max(0, math.floor(tonumber(row.count) or 0))
        local unitPrice = math.max(0, math.floor(tonumber(row.unitPrice) or 0))
        if itemName ~= "" and inStock > 0 and unitPrice > 0 and (not kioskMode or isWeedShopKioskProduct(itemName)) then
            count = count + 1
            variantUsedByItem[itemName] = (variantUsedByItem[itemName] or 0) + inStock
            local label = tostring(row.label or itemName)
            local detail = {}
            if tostring(row.strain or "") ~= "" then
                detail[#detail + 1] = ("Strain: %s"):format(tostring(row.strain))
            end
            if tonumber(row.quality) then
                detail[#detail + 1] = ("Quality: %d%%"):format(math.floor(tonumber(row.quality) + 0.5))
            end
            local detailText = #detail > 0 and (" | " .. table.concat(detail, " | ")) or ""
            entries[#entries + 1] = {
                header = ("%s ($%d)"):format(label, unitPrice),
                txt = ("In stock: %d%s"):format(inStock, detailText),
                params = {
                    event = "hh_business:client:promptBuyProduct",
                    args = {
                        businessId = tillData.businessId,
                        item = itemName,
                        label = label,
                        max = inStock,
                        batchIndex = tonumber(row.batchIndex) or 0,
                        selfServe = kioskMode
                    }
                }
            }
        end
    end

    for _, item in ipairs(tillData.catalog or {}) do
        local inStock = math.max(0, math.floor(tonumber((tillData.stock or {})[item.item]) or 0))
        local covered = math.max(0, math.floor(tonumber(variantUsedByItem[item.item]) or 0))
        local remaining = math.max(0, inStock - covered)
        if remaining > 0 and tonumber(item.sellPrice or 0) > 0 and (not kioskMode or isWeedShopKioskProduct(item.item)) then
            count = count + 1
            entries[#entries + 1] = {
                header = ("%s ($%d)"):format(tostring(item.label or item.item), tonumber(item.sellPrice or 0)),
                txt = ("In stock: %d"):format(remaining),
                params = {
                    event = "hh_business:client:promptBuyProduct",
                    args = {
                        businessId = tillData.businessId,
                        item = item.item,
                        label = item.label,
                        max = remaining,
                        selfServe = kioskMode
                    }
                }
            }
        end
    end

    if count == 0 then
        entries[#entries + 1] = kioskMode
            and { header = "Kiosk Sold Out", txt = "No finished weed products are currently available.", params = { event = "" } }
            or { header = "No Products In Stock", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId } } }
    end

    openMenu(entries)
end

local function formatSellRowText(row)
    local parts = {}
    local unit = math.max(0, math.floor(tonumber(row and row.unitPrice) or 0))
    local total = math.max(0, math.floor(tonumber(row and row.totalPrice) or 0))
    local retailUnit = math.max(0, math.floor(tonumber(row and row.retailUnitPrice) or 0))
    local retailTotal = math.max(0, math.floor(tonumber(row and row.retailTotalPrice) or 0))
    local slot = math.max(0, math.floor(tonumber(row and row.slot) or 0))
    local strain = tostring(row and row.strain or "")
    local quality = tonumber(row and row.quality)

    parts[#parts + 1] = ("Slot %d | Shop Pays $%d each | Stack $%d"):format(slot, unit, total)
    if retailUnit > 0 then
        parts[#parts + 1] = ("Player Price $%d each | Stack $%d"):format(retailUnit, retailTotal)
    end
    if strain ~= "" then
        parts[#parts + 1] = ("Strain: %s"):format(strain)
    end
    if quality then
        parts[#parts + 1] = ("Quality: %d%%"):format(math.floor(quality + 0.5))
    end

    return table.concat(parts, " | ")
end

local function openCustomerSellMenu(sellData)
    local entries = {
        { header = ("%s - Sell Products"):format(tostring(sellData.label or sellData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = ("Shop Balance: $%d | Stock: %d/%d"):format(
            math.max(0, math.floor(tonumber(sellData.balance) or 0)),
            math.max(0, math.floor(tonumber(sellData.stockUsed) or 0)),
            math.max(1, math.floor(tonumber(sellData.stockCapacity) or 1))
        ), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = sellData.businessId } } }
    }

    local businessKey = toLower(sellData.businessId)
    local count = 0
    for _, row in ipairs(sellData.items or {}) do
        local rowItem = toLower(row and row.item or "")
        local amount = math.max(1, math.floor(tonumber(row.amount) or 1))
        count = count + 1
        entries[#entries + 1] = {
            header = ("%s x%d"):format(tostring(row.label or row.item), amount),
            txt = formatSellRowText(row),
            params = {
                event = "hh_business:client:promptSellProduct",
                args = {
                    businessId = sellData.businessId,
                    item = row.item,
                    label = row.label or row.item,
                    slot = row.slot,
                    max = amount
                }
            }
        }
    end

    if count == 0 then
        entries[#entries + 1] = {
            header = "You Have Nothing This Shop Buys",
            txt = businessKey == "weed_shop"
                and "Bring marijuana, weed bags, wax, joints, or qb-weed flower/hybrids with metadata."
                or "Bring products this business has in its catalog.",
            params = { event = "hh_business:client:openTillMenu", args = { businessId = sellData.businessId } }
        }
    end

    openMenu(entries)
end

local function openTillStockMenu(tillData, stockFilter, returnMode)
    local filterMode = toLower(stockFilter)
    local menuMode = normalizeMenuMode(returnMode)
    local entries = {
        { header = ("%s - Store Stock"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId, menuMode = menuMode } } }
    }

    local found = false
    local variantRows = type(tillData.stockVariants) == "table" and tillData.stockVariants or {}
    local variantUsedByItem = {}
    for _, row in ipairs(variantRows) do
        local itemName = tostring(row.item or "")
        local count = math.max(0, math.floor(tonumber(row.count) or 0))
        local isBrick = isWeedBrickItem(itemName)
        local isVisible = count > 0
        if filterMode == "brick" then
            isVisible = isVisible and isBrick
        elseif filterMode == "product" then
            isVisible = isVisible and (not isBrick)
        end
        if isVisible then
            found = true
            variantUsedByItem[itemName] = (variantUsedByItem[itemName] or 0) + count
            local canTake = tillData.isOwner or tillData.isStaff
            local unitPrice = math.max(0, math.floor(tonumber(row.unitPrice) or 0))
            local detail = {}
            if tostring(row.strain or "") ~= "" then
                detail[#detail + 1] = ("Strain: %s"):format(tostring(row.strain))
            end
            if tonumber(row.quality) then
                detail[#detail + 1] = ("Quality: %d%%"):format(math.floor(tonumber(row.quality) + 0.5))
            end
            local detailText = #detail > 0 and (" | " .. table.concat(detail, " | ")) or ""
            local rowLabel = tostring(row.label or itemName)
            entries[#entries + 1] = {
                header = ("%s x%d"):format(rowLabel, count),
                txt = canTake
                    and ("Price: $%d | Click to withdraw to your inventory%s"):format(unitPrice, detailText)
                    or ("Price: $%d%s"):format(unitPrice, detailText),
                params = canTake and {
                    event = "hh_business:client:promptTakeStock",
                    args = {
                        businessId = tillData.businessId,
                        item = itemName,
                        label = rowLabel,
                        max = count,
                        menuMode = menuMode,
                        stockFilter = filterMode,
                        batchIndex = tonumber(row.batchIndex) or 0
                    }
                } or { event = "hh_business:client:openTillStockMenu", args = { businessId = tillData.businessId, stockFilter = filterMode, menuMode = menuMode } }
            }
        end
    end

    for _, item in ipairs(tillData.catalog or {}) do
        local inStock = math.max(0, math.floor(tonumber((tillData.stock or {})[item.item]) or 0))
        local covered = math.max(0, math.floor(tonumber(variantUsedByItem[item.item]) or 0))
        local remainingStock = math.max(0, inStock - covered)
        local isBrick = isWeedBrickItem(item.item)
        local isVisible = remainingStock > 0
        if filterMode == "brick" then
            isVisible = isVisible and isBrick
        elseif filterMode == "product" then
            isVisible = isVisible and (not isBrick)
        end
        if isVisible then
            found = true
            local canTake = tillData.isOwner or tillData.isStaff
            entries[#entries + 1] = {
                header = ("%s x%d"):format(tostring(item.label or item.item), remainingStock),
                txt = canTake
                    and ("Price: $%d | Click to withdraw to your inventory"):format(math.max(0, math.floor(tonumber(item.sellPrice) or 0)))
                    or ("Price: $%d"):format(math.max(0, math.floor(tonumber(item.sellPrice) or 0))),
                params = canTake and {
                    event = "hh_business:client:promptTakeStock",
                    args = {
                        businessId = tillData.businessId,
                        item = item.item,
                        label = item.label or item.item,
                        max = remainingStock,
                        menuMode = menuMode,
                        stockFilter = filterMode
                    }
                } or { event = "hh_business:client:openTillStockMenu", args = { businessId = tillData.businessId, stockFilter = filterMode, menuMode = menuMode } }
            }
        end
    end

    if not found then
        entries[#entries + 1] = {
            header = "No Stock Available",
            txt = "This store is currently out of stock.",
            params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId, menuMode = menuMode } }
        }
    end

    openMenu(entries)
end

local function openBrickWithdrawMenu(tillData, returnMode)
    if not (tillData.isOwner or tillData.isStaff) then
        QBCore.Functions.Notify("You are not allowed to withdraw brick stock.", "error")
        return
    end
    local menuMode = normalizeMenuMode(returnMode)

    local entries = {
        { header = ("%s - Withdraw Brick Stock"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId, menuMode = menuMode } } }
    }

    local rows = {}
    local variantRows = type(tillData.stockVariants) == "table" and tillData.stockVariants or {}
    local variantUsedByItem = {}
    for _, variant in ipairs(variantRows) do
        local itemName = tostring(variant.item or "")
        local count = math.max(0, math.floor(tonumber(variant.count) or 0))
        if count > 0 and isWeedBrickItem(itemName) then
            variantUsedByItem[itemName] = (variantUsedByItem[itemName] or 0) + count
            local detail = {}
            if tostring(variant.strain or "") ~= "" then
                detail[#detail + 1] = tostring(variant.strain)
            end
            if tonumber(variant.quality) then
                detail[#detail + 1] = ("%d%%"):format(math.floor(tonumber(variant.quality) + 0.5))
            end
            rows[#rows + 1] = {
                item = itemName,
                label = tostring(variant.label or resolveStockLabel(itemName, tillData)),
                count = count,
                batchIndex = tonumber(variant.batchIndex) or 0,
                detail = #detail > 0 and table.concat(detail, " | ") or ""
            }
        end
    end
    for itemName, countRaw in pairs(type(tillData.stock) == "table" and tillData.stock or {}) do
        local count = math.max(0, math.floor(tonumber(countRaw) or 0))
        local covered = math.max(0, math.floor(tonumber(variantUsedByItem[itemName]) or 0))
        local remaining = math.max(0, count - covered)
        if remaining > 0 and isWeedBrickItem(itemName) then
            rows[#rows + 1] = {
                item = tostring(itemName),
                label = resolveStockLabel(itemName, tillData),
                count = remaining,
                batchIndex = 0,
                detail = ""
            }
        end
    end

    table.sort(rows, function(a, b)
        return tostring(a.label or a.item) < tostring(b.label or b.item)
    end)

    if #rows == 0 then
        entries[#entries + 1] = {
            header = "No Brick Stock Available",
            txt = "Sell bricks to this shop first, then withdraw them here for bagging.",
            params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId, menuMode = menuMode } }
        }
        openMenu(entries)
        return
    end

    for _, row in ipairs(rows) do
        entries[#entries + 1] = {
            header = ("%s x%d"):format(tostring(row.label or row.item), row.count),
            txt = row.detail ~= "" and ("Withdraw to your inventory for breakdown at the bagging station. | %s"):format(row.detail) or "Withdraw to your inventory for breakdown at the bagging station.",
            params = {
                event = "hh_business:client:promptTakeStock",
                args = {
                    businessId = tillData.businessId,
                    item = row.item,
                    label = row.label or row.item,
                    max = row.count,
                    menuMode = menuMode,
                    batchIndex = row.batchIndex
                }
            }
        }
    end

    openMenu(entries)
end

local function openBillTargetMenu(tillData)
    local cfg = getConfig()
    local nearby = getNearbyPlayers(cfg and cfg.BillingDistance or 8.0)
    local entries = {
        { header = ("Bill Customer - %s"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId } } }
    }

    if #nearby == 0 then
        entries[#entries + 1] = { header = "No Nearby Customers", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = tillData.businessId } } }
        openMenu(entries)
        return
    end

    for _, customer in ipairs(nearby) do
        entries[#entries + 1] = {
            header = ("%s (ID %d)"):format(customer.name, customer.id),
            txt = ("Distance: %.1fm"):format(customer.distance),
            params = {
                event = "hh_business:client:openBillItemMenu",
                args = {
                    businessId = tillData.businessId,
                    targetId = customer.id
                }
            }
        }
    end

    openMenu(entries)
end

local function openTillMenu(businessId, menuMode)
    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end
    local mode = normalizeMenuMode(menuMode)

    local entries = {}
    if mode == "manager" then
        entries = {
            { header = ("%s Manager Menu"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
            { header = "Employee / Rank Management", txt = "Hire, fire, and set employee ranks", params = { event = "hh_business:client:openManagementMenu", args = { businessId = tillData.businessId } } },
            { header = "Add Shop Funds", txt = "Deposit money into this shop so it can buy from players", params = { event = "hh_business:client:promptDepositBalance", args = { businessId = tillData.businessId, returnMode = "manager" } } },
            { header = "Withdraw Business Funds", txt = "Move money from business account to your account", params = { event = "hh_business:client:promptWithdrawBalance", args = { businessId = tillData.businessId, returnMode = "manager" } } },
            { header = "Order Stock", txt = "Restock products for this business", params = { event = "hh_business:client:openOrderStockMenu", args = { businessId = tillData.businessId } } }
        }
    elseif mode == "brick_stock" then
        entries = {
            { header = ("%s Brick Stock"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
            { header = "View Brick Stock", txt = "View only brick inventory at this station", params = { event = "hh_business:client:openTillStockMenu", args = { businessId = tillData.businessId, stockFilter = "brick", menuMode = "brick_stock" } } },
            { header = "Withdraw Brick Stock", txt = "Pull brick stock out to take to the bagging station", params = { event = "hh_business:client:openBrickWithdrawMenu", args = { businessId = tillData.businessId, menuMode = "brick_stock" } } }
        }
    elseif mode == "product_stock" then
        entries = {
            { header = ("%s Product Stock"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
            { header = "View Product Stock", txt = "View and withdraw non-brick stock (bongs, packaged items, etc.)", params = { event = "hh_business:client:openTillStockMenu", args = { businessId = tillData.businessId, stockFilter = "product", menuMode = "product_stock" } } }
        }
    else
        entries = {
            { header = ("%s Till"):format(tostring(tillData.label or tillData.businessId or "Business")), txt = "", isMenuHeader = true },
            { header = "Sell Products", txt = "Sell matching products from your inventory", params = { event = "hh_business:client:openCustomerSellMenu", args = { businessId = tillData.businessId } } }
        }
        if toLower(tillData.businessId) == "weed_shop" then
            entries[#entries + 1] = {
                header = "Self-Serve Weed Kiosk",
                txt = "Buy finished flower, joints, or wax currently in shop stock",
                params = { event = "hh_business:client:openCustomerBuyMenu", args = { businessId = tillData.businessId, selfServe = true } }
            }
        end
        if tillData.isOwner or tillData.isStaff then
            entries[#entries + 1] = {
                header = "Bill Nearby Customer",
                txt = "Create a till bill for a nearby player",
                params = { event = "hh_business:client:openBillTargetMenu", args = { businessId = tillData.businessId } }
            }
        elseif tillData.purchaseEnabled and (tostring(tillData.ownerCitizenId or "") == "") then
            entries[#entries + 1] = {
                header = ("Purchase Business ($%d)"):format(tonumber(tillData.purchasePrice or 0)),
                txt = "Become the owner of this business",
                params = { event = "hh_business:client:purchaseBusiness", args = { businessId = tillData.businessId } }
            }
        end
    end

    entries[#entries + 1] = { header = "Close", txt = "", params = { event = "" } }

    openMenu(entries)
end

local function openManagementMenu(businessId)
    local manageData = callback('hh_business:server:getManageData', businessId)
    if type(manageData) ~= "table" then
        QBCore.Functions.Notify("Business management unavailable.", "error")
        return
    end

    if not (manageData.isOwner or manageData.isStaff) then
        QBCore.Functions.Notify("You are not allowed to manage this business.", "error")
        return
    end

    local entries = {
        { header = ("%s Management"):format(tostring(manageData.label or manageData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = ("Balance: $%d"):format(math.max(0, math.floor(tonumber(manageData.balance) or 0))), txt = "Business account balance", isMenuHeader = true },
        { header = ("Stock: %d / %d"):format(math.max(0, math.floor(tonumber(manageData.stockUsed) or 0)), math.max(1, math.floor(tonumber(manageData.stockCapacity) or 1))), txt = "", isMenuHeader = true },
        { header = "Sign On To Job", txt = "Apply your configured business rank/job now", params = { event = "hh_business:client:signOnBusinessJob", args = { businessId = manageData.businessId, menuMode = "manager" } } },
        { header = "Add Shop Funds", txt = "Deposit money into this shop so it can buy from players", params = { event = "hh_business:client:promptDepositBalance", args = { businessId = manageData.businessId, returnMode = "manager" } } },
        { header = "Order Stock", txt = "Restock products for this business", params = { event = "hh_business:client:openOrderStockMenu", args = { businessId = manageData.businessId } } },
        { header = "View Current Stock", txt = "See inventory currently available to sell", params = { event = "hh_business:client:viewStockMenu", args = { businessId = manageData.businessId } } },
        { header = "Withdraw Business Funds", txt = "Move money from business account to your account", params = { event = "hh_business:client:promptWithdrawBalance", args = { businessId = manageData.businessId, returnMode = "manager" } } }
    }
    if manageData.canManageEmployees == true and tostring(manageData.jobName or "") ~= "" then
        entries[#entries + 1] = {
            header = ("Hire Employee (%s)"):format(tostring(manageData.jobName)),
            txt = ("Hire by Server ID, online name, or citizenid (default grade %d)"):format(math.max(0, math.floor(tonumber(manageData.staffGrade) or 0))),
            params = { event = "hh_business:client:promptHireEmployee", args = { businessId = manageData.businessId, staffGrade = manageData.staffGrade } }
        }
        entries[#entries + 1] = {
            header = ("Fire Employee (%s)"):format(tostring(manageData.jobName)),
            txt = "Fire by Server ID, online name, or citizenid",
            params = { event = "hh_business:client:promptFireEmployee", args = { businessId = manageData.businessId } }
        }
        entries[#entries + 1] = {
            header = ("Set Employee Rank (%s)"):format(tostring(manageData.jobName)),
            txt = "Set grade by Server ID, online name, or citizenid",
            params = { event = "hh_business:client:promptSetEmployeeGrade", args = { businessId = manageData.businessId, staffGrade = manageData.staffGrade } }
        }
    end
    entries[#entries + 1] = { header = "Sign On To Job", txt = "Apply your configured business rank/job now", params = { event = "hh_business:client:signOnBusinessJob", args = { businessId = manageData.businessId, menuMode = "manager" } } }
    entries[#entries + 1] = { header = "< Back", txt = "", params = { event = "hh_business:client:openTillMenu", args = { businessId = manageData.businessId, menuMode = "manager" } } }
    openMenu(entries)
end

local function openOrderStockMenu(businessId)
    local manageData = callback('hh_business:server:getManageData', businessId)
    if type(manageData) ~= "table" then
        QBCore.Functions.Notify("Business management unavailable.", "error")
        return
    end
    if not (manageData.isOwner or manageData.isStaff) then
        QBCore.Functions.Notify("You are not allowed to order stock here.", "error")
        return
    end

    local entries = {
        { header = ("Order Stock - %s"):format(tostring(manageData.label or manageData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openManagementMenu", args = { businessId = manageData.businessId } } }
    }

    local count = 0
    for _, item in ipairs(manageData.catalog or {}) do
        if tonumber(item.buyPrice or 0) > 0 and canOrderCatalogItem(manageData.businessId, item.item) then
            count = count + 1
            entries[#entries + 1] = {
                header = ("%s ($%d wholesale)"):format(tostring(item.label or item.item), tonumber(item.buyPrice or 0)),
                txt = ("Sell price: $%d"):format(math.max(0, math.floor(tonumber(item.sellPrice) or 0))),
                params = {
                    event = "hh_business:client:promptOrderStock",
                    args = {
                        businessId = manageData.businessId,
                        item = item.item,
                        label = item.label,
                        maxOrder = item.maxOrder or 100
                    }
                }
            }
        end
    end

    if count == 0 then
        entries[#entries + 1] = {
            header = "No Orderable Items",
            txt = "This business can only order configured wholesale items.",
            params = { event = "hh_business:client:openManagementMenu", args = { businessId = manageData.businessId } }
        }
    end

    openMenu(entries)
end

local function openStockViewMenu(businessId)
    local manageData = callback('hh_business:server:getManageData', businessId)
    if type(manageData) ~= "table" then
        QBCore.Functions.Notify("Business management unavailable.", "error")
        return
    end

    local entries = {
        { header = ("Current Stock - %s"):format(tostring(manageData.label or manageData.businessId or "Business")), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openManagementMenu", args = { businessId = manageData.businessId } } }
    }

    local found = false
    for _, item in ipairs(manageData.catalog or {}) do
        local count = math.max(0, math.floor(tonumber((manageData.stock or {})[item.item]) or 0))
        if count > 0 then
            found = true
            entries[#entries + 1] = {
                header = ("%s x%d"):format(tostring(item.label or item.item), count),
                txt = ("Retail $%d"):format(math.max(0, math.floor(tonumber(item.sellPrice) or 0))),
                params = { event = "hh_business:client:viewStockMenu", args = { businessId = businessId } }
            }
        end
    end

    if not found then
        entries[#entries + 1] = { header = "No Stock Available", txt = "", params = { event = "hh_business:client:openManagementMenu", args = { businessId = manageData.businessId } } }
    end

    openMenu(entries)
end

local function clearZones()
    if not isResourceStarted('qb-target') then
        TillZones = {}
        ManagementZones = {}
        BaggingZones = {}
        ZonesReady = false
        return
    end

    for _, zoneName in ipairs(TillZones) do
        pcall(function()
            exports['qb-target']:RemoveZone(zoneName)
        end)
    end
    TillZones = {}

    for _, zoneName in ipairs(ManagementZones) do
        pcall(function()
            exports['qb-target']:RemoveZone(zoneName)
        end)
    end
    ManagementZones = {}

    for _, zoneName in ipairs(BaggingZones) do
        pcall(function()
            exports['qb-target']:RemoveZone(zoneName)
        end)
    end
    BaggingZones = {}
    ZonesReady = false
end

local function setupZones()
    clearZones()
    if not isEnabled() then
        return
    end
    if not isResourceStarted('qb-target') then
        return
    end

    for _, business in ipairs(getBusinessList()) do
        local businessId = tostring(business.id or "")
        if businessId ~= "" then
            local tillPoint = toVector3(business.tillCoords)
            if tillPoint then
                local zoneName = ("hh_business_till_%s"):format(businessId)
                local hasSeparateKiosk = tostring(businessId) == "weed_shop"
                    and (business.selfServeKioskCoords ~= nil or business.kioskCoords ~= nil)
                local tillOptions = {
                    {
                        type = "client",
                        event = "hh_business:client:openTillMenu",
                        icon = "fas fa-cash-register",
                        label = ("Open %s Till"):format(tostring(business.label or businessId)),
                        businessId = businessId,
                        menuMode = "till"
                    }
                }

                -- HH v4: keep the original till interaction and add the public kiosk
                -- as a second choice when both currently use the counter coordinates.
                if tostring(businessId) == "weed_shop" and not hasSeparateKiosk then
                    tillOptions[#tillOptions + 1] = {
                        type = "client",
                        event = "hh_business:client:openCustomerBuyMenu",
                        icon = "fas fa-store",
                        label = "Use Self-Serve Weed Kiosk",
                        businessId = businessId,
                        selfServe = true
                    }
                end

                local success = pcall(function()
                    exports['qb-target']:AddBoxZone(zoneName, tillPoint, 1.3, 1.3, {
                        name = zoneName,
                        heading = getHeading(business.tillCoords),
                        debugPoly = Config.DebugZones == true,
                        minZ = tillPoint.z - 1.2,
                        maxZ = tillPoint.z + 1.8
                    }, {
                        options = tillOptions,
                        distance = 2.0
                    })
                end)
                if success then
                    TillZones[#TillZones + 1] = zoneName
                end
            end

            local managementPoint = toVector3(business.managementCoords)
            if managementPoint then
                local zoneName = ("hh_business_manage_%s"):format(businessId)
                local success = pcall(function()
                    exports['qb-target']:AddBoxZone(zoneName, managementPoint, 1.5, 1.5, {
                        name = zoneName,
                        heading = getHeading(business.managementCoords),
                        debugPoly = Config.DebugZones == true,
                        minZ = managementPoint.z - 1.2,
                        maxZ = managementPoint.z + 1.8
                    }, {
                        options = {
                            {
                                type = "client",
                                event = "hh_business:client:openTillMenu",
                                icon = "fas fa-briefcase",
                                label = ("%s Manager Menu"):format(tostring(business.label or businessId)),
                                businessId = businessId,
                                menuMode = "manager"
                            }
                        },
                        distance = 2.0
                    })
                end)
                if success then
                    ManagementZones[#ManagementZones + 1] = zoneName
                end
            end

            if tostring(businessId) == "weed_shop" then
                -- HH v4: create a separate kiosk zone only when its own coordinates
                -- are configured. Otherwise the kiosk is included in the original till
                -- target options above, preventing overlapping qb-target zones.
                local kioskCoords = business.selfServeKioskCoords or business.kioskCoords
                local kioskPoint = toVector3(kioskCoords)
                if kioskPoint then
                    local kioskZoneName = ("hh_business_selfserve_kiosk_%s"):format(businessId)
                    local kioskSuccess = pcall(function()
                        exports['qb-target']:AddBoxZone(kioskZoneName, kioskPoint, 1.25, 1.25, {
                            name = kioskZoneName,
                            heading = getHeading(kioskCoords),
                            debugPoly = Config.DebugZones == true,
                            minZ = kioskPoint.z - 1.2,
                            maxZ = kioskPoint.z + 1.8
                        }, {
                            options = {
                                {
                                    type = "client",
                                    event = "hh_business:client:openCustomerBuyMenu",
                                    icon = "fas fa-store",
                                    label = "Use Self-Serve Weed Kiosk",
                                    businessId = businessId,
                                    selfServe = true
                                }
                            },
                            distance = tonumber(business.selfServeKioskDistance or business.kioskDistance) or 2.0
                        })
                    end)
                    if kioskSuccess then
                        TillZones[#TillZones + 1] = kioskZoneName
                    end
                end

                local brickPoint = toVector3(business.brickStockCoords)
                if brickPoint then
                    local zoneName = ("hh_business_brick_stock_%s"):format(businessId)
                    local success = pcall(function()
                        exports['qb-target']:AddBoxZone(zoneName, brickPoint, 1.5, 1.5, {
                            name = zoneName,
                            heading = getHeading(business.brickStockCoords),
                            debugPoly = Config.DebugZones == true,
                            minZ = brickPoint.z - 1.2,
                            maxZ = brickPoint.z + 1.8
                        }, {
                            options = {
                                {
                                    type = "client",
                                    event = "hh_business:client:openTillMenu",
                                    icon = "fas fa-boxes-stacked",
                                    label = "Brick Stock Menu",
                                    businessId = businessId,
                                    menuMode = "brick_stock"
                                }
                            },
                            distance = 2.0
                        })
                    end)
                    if success then
                        ManagementZones[#ManagementZones + 1] = zoneName
                    end
                end

                for idx, coords in ipairs(type(business.productStockCoords) == "table" and business.productStockCoords or {}) do
                    local stockPoint = toVector3(coords)
                    if stockPoint then
                        local zoneName = ("hh_business_product_stock_%s_%d"):format(businessId, idx)
                        local success = pcall(function()
                            exports['qb-target']:AddBoxZone(zoneName, stockPoint, 1.5, 1.5, {
                                name = zoneName,
                                heading = getHeading(coords),
                                debugPoly = Config.DebugZones == true,
                                minZ = stockPoint.z - 1.2,
                                maxZ = stockPoint.z + 1.8
                            }, {
                                options = {
                                    {
                                        type = "client",
                                        event = "hh_business:client:openTillMenu",
                                        icon = "fas fa-box-open",
                                        label = "Product Stock Menu",
                                        businessId = businessId,
                                        menuMode = "product_stock"
                                    }
                                },
                                distance = 2.0
                            })
                        end)
                        if success then
                            ManagementZones[#ManagementZones + 1] = zoneName
                        end
                    end
                end
            end
        end
    end

    local bagCfg = getBaggingConfig()
    if bagCfg and bagCfg.Enabled ~= false then
        local point = toVector3(bagCfg.coords)
        if point then
            local zoneName = "hh_weed_bagging_station"
            local success = pcall(function()
                exports['qb-target']:AddBoxZone(zoneName, point, 1.6, 1.6, {
                    name = zoneName,
                    heading = getHeading(bagCfg.coords),
                    debugPoly = Config.DebugZones == true,
                    minZ = point.z - 1.2,
                    maxZ = point.z + 1.8
                }, {
                    options = {
                        {
                            type = "client",
                            event = "hh_business:client:openWeedBaggingMenu",
                            icon = "fas fa-cannabis",
                            label = "Break Down Weed Bricks"
                        }
                    },
                    distance = tonumber(bagCfg.distance) or 2.0
                })
            end)
            if success then
                BaggingZones[#BaggingZones + 1] = zoneName
            end
        end
    end

    ZonesReady = true
end

RegisterNetEvent('hh_business:client:openWeedBaggingMenu', function()
    openWeedBaggingMenu()
end)

RegisterNetEvent('hh_business:client:openWeedBaggingSizeMenu', function(data)
    openWeedBaggingSizeMenu(data)
end)

RegisterNetEvent('hh_business:client:promptWeedBaggingQuantity', function(data)
    local slot = type(data) == "table" and tonumber(data.slot) or nil
    local packageKey = type(data) == "table" and tostring(data.packageKey or "") or ""
    local label = type(data) == "table" and tostring(data.label or packageKey) or packageKey
    local maxCount = math.max(1, math.floor(type(data) == "table" and tonumber(data.maxCount) or 1))
    if not slot or slot <= 0 or packageKey == "" then
        QBCore.Functions.Notify("Invalid bagging selection.", "error")
        return
    end

    local qty = promptNumberInput("Package Quantity", ("%s (max %d)"):format(label, maxCount), 1)
    if not qty then
        return
    end
    qty = math.max(1, math.min(maxCount, qty))
    TriggerServerEvent('hh_business:server:bagBrickAtStation', slot, packageKey, qty)
    SetTimeout(300, function()
        TriggerEvent('hh_business:client:openWeedBaggingMenu')
    end)
end)

RegisterNetEvent('hh_business:client:openTillMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local menuMode = type(data) == "table" and data.menuMode or nil
    if businessId == "" then
        QBCore.Functions.Notify("Missing business id.", "error")
        return
    end
    openTillMenu(businessId, menuMode)
end)

RegisterNetEvent('hh_business:client:openCustomerBuyMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local selfServe = type(data) == "table" and data.selfServe == true
    if businessId == "" then
        return
    end
    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end
    openCustomerBuyMenu(tillData, selfServe)
end)

RegisterNetEvent('hh_business:client:openCustomerSellMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end

    local sellData = callback('hh_business:server:getSellableProducts', businessId)
    if type(sellData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end

    openCustomerSellMenu(sellData)
end)

RegisterNetEvent('hh_business:client:openTillStockMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local stockFilter = type(data) == "table" and tostring(data.stockFilter or "") or ""
    local menuMode = type(data) == "table" and data.menuMode or nil
    if businessId == "" then
        return
    end

    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end

    openTillStockMenu(tillData, stockFilter, menuMode)
end)

RegisterNetEvent('hh_business:client:openBrickWithdrawMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local menuMode = type(data) == "table" and data.menuMode or nil
    if businessId == "" then
        return
    end

    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end

    openBrickWithdrawMenu(tillData, menuMode)
end)

RegisterNetEvent('hh_business:client:promptBuyProduct', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local max = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    local batchIndex = type(data) == "table" and math.max(0, math.floor(tonumber(data.batchIndex) or 0)) or 0
    local selfServe = type(data) == "table" and data.selfServe == true
    if businessId == "" or item == "" then
        return
    end
    local qty = promptNumberInput("Buy Quantity", ("%s (max %d)"):format(label, max), 1)
    if not qty then
        return
    end
    qty = math.max(1, math.min(max, qty))
    TriggerServerEvent('hh_business:server:buyAtTill', businessId, item, qty, batchIndex)
    SetTimeout(250, function()
        if selfServe then
            TriggerEvent('hh_business:client:openCustomerBuyMenu', { businessId = businessId, selfServe = true })
        else
            TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
        end
    end)
end)

RegisterNetEvent('hh_business:client:promptTakeStock', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local max = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    local stockFilter = type(data) == "table" and tostring(data.stockFilter or "") or ""
    local menuMode = type(data) == "table" and tostring(data.menuMode or "") or ""
    local batchIndex = type(data) == "table" and math.max(0, math.floor(tonumber(data.batchIndex) or 0)) or 0
    if businessId == "" or item == "" then
        return
    end

    local qty = promptNumberInput("Withdraw Stock", ("%s (max %d)"):format(label, max), 1)
    if not qty then
        return
    end
    qty = math.max(1, math.min(max, qty))
    TriggerServerEvent('hh_business:server:takeFromTillStock', businessId, item, qty, batchIndex)
    SetTimeout(250, function()
        TriggerEvent('hh_business:client:openTillStockMenu', {
            businessId = businessId,
            stockFilter = stockFilter,
            menuMode = menuMode
        })
    end)
end)

RegisterNetEvent('hh_business:client:promptSellProduct', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local slot = type(data) == "table" and math.floor(tonumber(data.slot) or 0) or 0
    local max = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    if businessId == "" or item == "" or slot < 1 then
        return
    end

    local qty = promptNumberInput("Sell Quantity", ("%s (max %d)"):format(label, max), 1)
    if not qty then
        return
    end

    qty = math.max(1, math.min(max, qty))
    TriggerServerEvent('hh_business:server:sellToTill', businessId, item, slot, qty)
    SetTimeout(250, function()
        TriggerEvent('hh_business:client:openCustomerSellMenu', { businessId = businessId })
    end)
end)

RegisterNetEvent('hh_business:client:openBillTargetMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end
    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        QBCore.Functions.Notify("Business till unavailable.", "error")
        return
    end
    openBillTargetMenu(tillData)
end)

RegisterNetEvent('hh_business:client:openBillItemMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local targetId = type(data) == "table" and math.floor(tonumber(data.targetId) or 0) or 0
    if businessId == "" or targetId < 1 then
        return
    end

    local tillData = callback('hh_business:server:getTillData', businessId)
    if type(tillData) ~= "table" then
        return
    end
    if not (tillData.isOwner or tillData.isStaff) then
        QBCore.Functions.Notify("You cannot bill for this business.", "error")
        return
    end

    local entries = {
        { header = ("Bill Customer ID %d"):format(targetId), txt = "", isMenuHeader = true },
        { header = "< Back", txt = "", params = { event = "hh_business:client:openBillTargetMenu", args = { businessId = businessId } } }
    }

    local found = false
    if toLower(businessId) == "weed_shop" then
        local sellData = callback('hh_business:server:getSellableProducts', businessId)
        if type(sellData) ~= "table" then
            QBCore.Functions.Notify("Business till unavailable.", "error")
            return
        end
        for _, row in ipairs(sellData.items or {}) do
            local rowItem = tostring(row.item or "")
            local amount = math.max(1, math.floor(tonumber(row.amount) or 1))
            local slot = math.max(0, math.floor(tonumber(row.slot) or 0))
            local playerPrice = math.max(0, math.floor(tonumber(row.retailUnitPrice or row.unitPrice) or 0))
            if slot > 0 and playerPrice > 0 then
                local detailParts = { ("You have: %d | Slot: %d"):format(amount, slot) }
                local bagSize = tostring(row.bagSize or "")
                local strain = tostring(row.strain or "")
                local quality = tonumber(row.quality)
                if bagSize ~= "" then
                    detailParts[#detailParts + 1] = ("Size: %s"):format(bagSize)
                end
                if strain ~= "" then
                    detailParts[#detailParts + 1] = ("Strain: %s"):format(strain)
                end
                if quality then
                    detailParts[#detailParts + 1] = ("Quality: %d%%"):format(math.floor(quality + 0.5))
                end
                found = true
                entries[#entries + 1] = {
                    header = ("%s ($%d)"):format(tostring(row.label or rowItem), playerPrice),
                    txt = table.concat(detailParts, " | "),
                    params = {
                        event = "hh_business:client:promptBillQuantity",
                        args = {
                            businessId = businessId,
                            targetId = targetId,
                            item = rowItem,
                            label = row.label or rowItem,
                            max = amount,
                            slot = slot
                        }
                    }
                }
            end
        end
    else
        for _, item in ipairs(tillData.catalog or {}) do
            local inStock = math.max(0, math.floor(tonumber((tillData.stock or {})[item.item]) or 0))
            if inStock > 0 and tonumber(item.sellPrice or 0) > 0 then
                found = true
                entries[#entries + 1] = {
                    header = ("%s ($%d)"):format(tostring(item.label or item.item), tonumber(item.sellPrice or 0)),
                    txt = ("Stock: %d"):format(inStock),
                    params = {
                        event = "hh_business:client:promptBillQuantity",
                        args = {
                            businessId = businessId,
                            targetId = targetId,
                            item = item.item,
                            label = item.label,
                            max = inStock
                        }
                    }
                }
            end
        end
    end

    if not found then
        entries[#entries + 1] = {
            header = toLower(businessId) == "weed_shop" and "No Weed Products To Bill" or "No Stock To Bill",
            txt = toLower(businessId) == "weed_shop" and "Carry marijuana, weed bags, wax, joints, or qb-weed flower/hybrids to bill directly." or "",
            params = { event = "hh_business:client:openTillMenu", args = { businessId = businessId } }
        }
    end

    openMenu(entries)
end)

RegisterNetEvent('hh_business:client:promptBillQuantity', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local targetId = type(data) == "table" and math.floor(tonumber(data.targetId) or 0) or 0
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local slot = type(data) == "table" and math.floor(tonumber(data.slot) or 0) or 0
    local max = type(data) == "table" and math.max(1, math.floor(tonumber(data.max) or 1)) or 1
    if businessId == "" or targetId < 1 or item == "" then
        return
    end

    local qty = promptNumberInput("Bill Quantity", ("%s (max %d)"):format(label, max), 1)
    if not qty then
        return
    end
    qty = math.max(1, math.min(max, qty))
    TriggerServerEvent('hh_business:server:billCustomer', businessId, targetId, item, qty, (slot > 0 and slot or nil))
    SetTimeout(250, function()
        TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
    end)
end)

RegisterNetEvent('hh_business:client:openManagementMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end
    openManagementMenu(businessId)
end)

RegisterNetEvent('hh_business:client:openOrderStockMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end
    openOrderStockMenu(businessId)
end)

RegisterNetEvent('hh_business:client:promptOrderStock', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local item = type(data) == "table" and tostring(data.item or "") or ""
    local label = type(data) == "table" and tostring(data.label or item) or item
    local maxOrder = type(data) == "table" and math.max(1, math.floor(tonumber(data.maxOrder) or 100)) or 100
    if businessId == "" or item == "" then
        return
    end

    local qty = promptNumberInput("Order Quantity", ("%s (max %d)"):format(label, maxOrder), 1)
    if not qty then
        return
    end
    qty = math.max(1, math.min(maxOrder, qty))
    TriggerServerEvent('hh_business:server:orderStock', businessId, item, qty)
    SetTimeout(250, function()
        TriggerEvent('hh_business:client:openOrderStockMenu', { businessId = businessId })
    end)
end)

RegisterNetEvent('hh_business:client:promptWithdrawBalance', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local returnMode = type(data) == "table" and tostring(data.returnMode or "") or ""
    if businessId == "" then
        return
    end

    local amount = promptNumberInput("Withdraw Funds", "Amount to withdraw", 1)
    if not amount then
        return
    end
    amount = math.max(1, amount)
    TriggerServerEvent('hh_business:server:withdrawBalance', businessId, amount)
    SetTimeout(250, function()
        if normalizeMenuMode(returnMode) == "manager" then
            TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId, menuMode = "manager" })
        else
            TriggerEvent('hh_business:client:openManagementMenu', { businessId = businessId })
        end
    end)
end)

RegisterNetEvent('hh_business:client:promptDepositBalance', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local returnMode = type(data) == "table" and tostring(data.returnMode or "") or ""
    if businessId == "" then
        return
    end

    local amount = promptNumberInput("Deposit Shop Funds", "Amount to deposit", 1000)
    if not amount then
        return
    end
    amount = math.max(1, amount)
    TriggerServerEvent('hh_business:server:depositBalance', businessId, amount)
    SetTimeout(250, function()
        if normalizeMenuMode(returnMode) == "manager" then
            TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId, menuMode = "manager" })
        else
            TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
        end
    end)
end)

RegisterNetEvent('hh_business:client:promptHireEmployee', function(data)
    local businessId = tostring((data and data.businessId) or "")
    if businessId == "" then
        return
    end
    local identifier = promptTextInput("Hire Employee", "Server ID, online name, or citizenid", "", 64)
    if not identifier then
        return
    end
    local defaultGrade = math.max(0, math.floor(tonumber((data and data.staffGrade) or 0) or 0))
    local grade = promptNumberInput("Set Grade", "Job grade level to assign", defaultGrade)
    if grade == nil then
        return
    end
    TriggerServerEvent('hh_business:server:hireEmployee', businessId, identifier, grade)
    Wait(250)
    TriggerEvent('hh_business:client:openManagementMenu', { businessId = businessId })
end)

RegisterNetEvent('hh_business:client:promptFireEmployee', function(data)
    local businessId = tostring((data and data.businessId) or "")
    if businessId == "" then
        return
    end
    local identifier = promptTextInput("Fire Employee", "Server ID, online name, or citizenid", "", 64)
    if not identifier then
        return
    end
    TriggerServerEvent('hh_business:server:fireEmployee', businessId, identifier)
    Wait(250)
    TriggerEvent('hh_business:client:openManagementMenu', { businessId = businessId })
end)

RegisterNetEvent('hh_business:client:promptSetEmployeeGrade', function(data)
    local businessId = tostring((data and data.businessId) or "")
    if businessId == "" then
        return
    end
    local identifier = promptTextInput("Set Employee Rank", "Server ID, online name, or citizenid", "", 64)
    if not identifier then
        return
    end
    local defaultGrade = math.max(0, math.floor(tonumber((data and data.staffGrade) or 0) or 0))
    local grade = promptNumberInput("Set Grade", "Job grade level to assign", defaultGrade)
    if grade == nil then
        return
    end
    TriggerServerEvent('hh_business:server:setEmployeeGrade', businessId, identifier, grade)
    Wait(250)
    TriggerEvent('hh_business:client:openManagementMenu', { businessId = businessId })
end)

RegisterNetEvent('hh_business:client:signOnBusinessJob', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    local menuMode = type(data) == "table" and tostring(data.menuMode or "") or ""
    if businessId == "" then
        return
    end

    TriggerServerEvent('hh_business:server:signOnBusinessJob', businessId)
    Wait(300)
    if normalizeMenuMode(menuMode) == "manager" then
        TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId, menuMode = "manager" })
    else
        TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
    end
end)

RegisterNetEvent('hh_business:client:viewStockMenu', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end
    openStockViewMenu(businessId)
end)

RegisterNetEvent('hh_business:client:purchaseBusiness', function(data)
    local businessId = type(data) == "table" and tostring(data.businessId or "") or ""
    if businessId == "" then
        return
    end
    TriggerServerEvent('hh_business:server:purchaseBusiness', businessId)
    SetTimeout(250, function()
        TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
    end)
end)

RegisterCommand('biztill', function(_, args)
    local businessId = tostring(args[1] or "")
    if businessId == "" then
        QBCore.Functions.Notify("Usage: /biztill <businessId>", "error")
        return
    end
    TriggerEvent('hh_business:client:openTillMenu', { businessId = businessId })
end, false)

RegisterCommand('bizmanage', function(_, args)
    local businessId = tostring(args[1] or "")
    if businessId == "" then
        QBCore.Functions.Notify("Usage: /bizmanage <businessId>", "error")
        return
    end
    TriggerEvent('hh_business:client:openManagementMenu', { businessId = businessId })
end, false)

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    Wait(1500)
    setupZones()
end)

CreateThread(function()
    while not LocalPlayer.state.isLoggedIn do
        Wait(100)
    end
    Wait(1000)
    setupZones()
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName == GetCurrentResourceName() then
        clearZones()
    end
end)
