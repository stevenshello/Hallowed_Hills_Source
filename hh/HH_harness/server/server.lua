local QBCore = exports[Config.Core]:GetCoreObject()

local function notify(src, message, msgType, length)
    TriggerClientEvent('QBCore:Notify', src, message, msgType or 'primary', length or 5000)
end

local function dbg(msg, src)
    if not Config.Debug then return end
    print(('[HH_harness][server] %s'):format(tostring(msg)))
    if src then
        TriggerClientEvent('hh_harness:client:debug', src, tostring(msg))
    end
end

local function trim(value)
    return tostring(value or ''):gsub('^%s*(.-)%s*$', '%1')
end

local function plateKey(value)
    return trim(value):upper():gsub('%s+', '')
end

local function harnessEnabled(raw)
    local text = tostring(raw or ''):lower():gsub('^%s*(.-)%s*$', '%1')
    return text ~= '' and text ~= '0' and text ~= 'false' and text ~= 'no' and text ~= 'off' and text ~= 'null'
end

local function usingOxInventory()
    if Config.Inventory == 'qb' then return false end
    if Config.Inventory == 'ox' then return GetResourceState('ox_inventory') == 'started' end
    return GetResourceState('ox_inventory') == 'started'
end

local function resolvePlate(plate)
    plate = trim(plate)
    if not Config.PlateResolver or not Config.PlateResolver.Enabled then return plate end
    if not Config.PlateResolver.Resource or Config.PlateResolver.Resource == '' then return plate end
    if not Config.PlateResolver.Export or Config.PlateResolver.Export == '' then return plate end
    if GetResourceState(Config.PlateResolver.Resource) ~= 'started' then return plate end

    local ok, resolved = pcall(function()
        return exports[Config.PlateResolver.Resource][Config.PlateResolver.Export](plate)
    end)

    if ok and resolved and resolved ~= '' then
        return trim(resolved)
    end

    return plate
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function findVehicleRow(plate)
    plate = resolvePlate(plate)
    local key = plateKey(plate)
    if key == '' then return nil, plate end

    local row = MySQL.single.await([[
        SELECT plate, citizenid, harness
        FROM player_vehicles
        WHERE REPLACE(UPPER(TRIM(plate)), ' ', '') = ?
        LIMIT 1
    ]], { key })

    return row, plate
end

local function updateHarnessState(plate, enabled)
    plate = resolvePlate(plate)
    local key = plateKey(plate)
    if key == '' then return 0 end

    local value = enabled and 1 or 0
    return MySQL.update.await([[
        UPDATE player_vehicles
        SET harness = ?
        WHERE REPLACE(UPPER(TRIM(plate)), ' ', '') = ?
    ]], { value, key })
end

local function isMechanic(Player)
    if not Player or not Config.MechanicInstall or not Config.MechanicInstall.Enabled then return false end
    local job = Player.PlayerData and Player.PlayerData.job
    local jobName = job and job.name
    if not jobName then return false end
    return Config.MechanicInstall.Jobs and Config.MechanicInstall.Jobs[jobName] == true
end

local function ownsVehicle(Player, row, allowMechanic)
    if allowMechanic then return true end
    if not Config.RequireCitizenIdMatch then return true end
    if not Player or not Player.PlayerData then return false end
    if not row or not row.citizenid then return false end
    return tostring(row.citizenid) == tostring(Player.PlayerData.citizenid)
end

local function vehiclePlateMatchesPlayer(src, plate)
    if not Config.RequirePlayerInVehicleForInstall then return true end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end

    local okVeh, vehicle = pcall(GetVehiclePedIsIn, ped, false)
    if not okVeh or not vehicle or vehicle == 0 then return false end

    local okPlate, serverPlate = pcall(GetVehicleNumberPlateText, vehicle)
    if not okPlate then return false end

    return plateKey(serverPlate) == plateKey(plate)
end

local function itemUsesFromData(itemData)
    if type(itemData) ~= 'table' then return Config.HarnessReturnedUses end
    local info = itemData.info or itemData.metadata or {}
    return tonumber(info.uses or info.durability or Config.HarnessReturnedUses) or Config.HarnessReturnedUses
end

local function showItemBox(Player, itemName, action)
    if usingOxInventory() then return end
    if not Player or not Player.PlayerData then return end
    if not QBCore.Shared.Items[itemName] then return end
    TriggerClientEvent('inventory:client:ItemBox', Player.PlayerData.source, QBCore.Shared.Items[itemName], action)
end

local function removeHarnessItem(src, Player, itemData)
    if usingOxInventory() then
        local slot = type(itemData) == 'table' and itemData.slot or nil
        local ok = exports.ox_inventory:RemoveItem(src, Config.HarnessItem, 1, nil, slot)
        return ok == true
    end

    local slot = type(itemData) == 'table' and itemData.slot or nil
    local item = Player.Functions.GetItemByName(Config.HarnessItem)
    if not item then return false end

    local ok = false
    if slot then
        ok = Player.Functions.RemoveItem(Config.HarnessItem, 1, slot)
    else
        ok = Player.Functions.RemoveItem(Config.HarnessItem, 1)
    end
    if ok then showItemBox(Player, Config.HarnessItem, 'remove') end
    return ok == true
end

local function addHarnessItem(src, Player, uses)
    uses = tonumber(uses) or Config.HarnessReturnedUses
    if usingOxInventory() then
        local ok = exports.ox_inventory:AddItem(src, Config.HarnessItem, 1, { uses = uses })
        return ok == true
    end

    local ok = Player.Functions.AddItem(Config.HarnessItem, 1, false, { uses = uses })
    if ok then showItemBox(Player, Config.HarnessItem, 'add') end
    return ok == true
end

local function buildHarnessItemData(item, inventory, slot)
    local metadata = {}
    if type(item) == 'table' then
        metadata = item.metadata or item.info or {}
        slot = slot or item.slot
    end

    return {
        name = Config.HarnessItem,
        slot = slot,
        info = {
            uses = tonumber(metadata.uses or metadata.durability or Config.HarnessReturnedUses) or Config.HarnessReturnedUses,
        },
        metadata = metadata,
    }
end

local function routeTemporaryHarness(src, itemData)
    TriggerClientEvent('seatbelt:client:UseHarness', src, itemData, true)
end

QBCore.Functions.CreateUseableItem(Config.HarnessItem, function(source, item)
    TriggerClientEvent('hh_harness:client:attachHarness', source, item)
end)

-- ox_inventory server export support. In ox item config, set:
-- server = { export = 'HH_harness.harness' }
exports(Config.HarnessItem, function(event, item, inventory, slot, data)
    if event ~= 'usingItem' then return end

    local src = nil
    if type(inventory) == 'table' then
        src = inventory.id or inventory.source
    else
        src = inventory
    end
    src = tonumber(src)
    if not src then return false end

    TriggerClientEvent('hh_harness:client:attachHarness', src, buildHarnessItemData(item, inventory, slot))
    return true
end)

RegisterNetEvent('hh_harness:server:attachHarness', function(plate, itemData)
    local src = source
    if not src then return end

    local Player = getPlayer(src)
    if not Player then return end

    plate = resolvePlate(plate)
    local row = nil
    row, plate = findVehicleRow(plate)

    dbg(('attachHarness src=%s plate=%s matched=%s'):format(src, tostring(plate), row and tostring(row.plate) or 'nil'), src)

    if Config.RequireOwnedVehicle and not row then
        -- Unowned vehicles can still use the harness item as a normal temporary harness.
        return routeTemporaryHarness(src, itemData)
    end

    local mechanic = isMechanic(Player)
    if row and not ownsVehicle(Player, row, mechanic) then
        -- Not your car? Do not let the persistent install happen. Fall back to normal harness use.
        return routeTemporaryHarness(src, itemData)
    end

    if row and Config.UninstallHarnessWithItem and harnessEnabled(row.harness) then
        return TriggerClientEvent('hh_harness:client:installHarness', src, row.plate, 'uninstall', { itemData = itemData })
    end

    if row and harnessEnabled(row.harness) then
        return notify(src, Lang:t('error.already_installed'), 'error')
    end

    TriggerClientEvent('hh_harness:client:installHarness', src, row and row.plate or plate, 'install', { itemData = itemData })
end)

RegisterNetEvent('hh_harness:server:installHarness', function(plate, action, context)
    local src = source
    if not src then return end

    local Player = getPlayer(src)
    if not Player then return end

    context = type(context) == 'table' and context or {}
    action = tostring(action or ''):lower()
    if action ~= 'install' and action ~= 'uninstall' then return end

    plate = resolvePlate(plate)
    if not vehiclePlateMatchesPlayer(src, plate) then
        return notify(src, Lang:t('error.vehicle_mismatch'), 'error')
    end

    local row = nil
    row, plate = findVehicleRow(plate)
    if Config.RequireOwnedVehicle and not row then
        return notify(src, Lang:t('error.not_owned'), 'error')
    end

    local mechanicContext = context.installSource == 'mechanic'
    local mechanicAllowed = mechanicContext and isMechanic(Player)
    if mechanicContext and not mechanicAllowed then
        return notify(src, Lang:t('error.no_permission'), 'error')
    end

    if row and not ownsVehicle(Player, row, mechanicAllowed) then
        return notify(src, Lang:t('error.not_owner'), 'error')
    end

    local matchedPlate = row and row.plate or plate
    local installed = row and harnessEnabled(row.harness) or false

    if action == 'install' then
        if installed then
            return notify(src, Lang:t('error.already_installed'), 'error')
        end

        if not mechanicAllowed then
            local removed = removeHarnessItem(src, Player, context.itemData)
            if not removed then
                return notify(src, Lang:t('error.no_item'), 'error')
            end
        end

        updateHarnessState(matchedPlate, true)
        dbg(('installed src=%s plate=%s mechanic=%s'):format(src, tostring(matchedPlate), tostring(mechanicAllowed)), src)
        return notify(src, Lang:t('success.installed'), 'success')
    end

    if not installed then
        return notify(src, Lang:t('error.no_harness'), 'error')
    end

    if Config.ReturnItemOnUninstall then
        local added = addHarnessItem(src, Player, itemUsesFromData(context.itemData))
        if not added then
            return notify(src, Lang:t('error.inventory_failed'), 'error')
        end
    end

    updateHarnessState(matchedPlate, false)
    dbg(('uninstalled src=%s plate=%s mechanic=%s'):format(src, tostring(matchedPlate), tostring(mechanicAllowed)), src)
    return notify(src, Lang:t('success.uninstalled'), 'success')
end)

RegisterNetEvent('hh_harness:server:uninstallHarness', function(plate)
    local src = source
    local Player = getPlayer(src)
    if not Player then return end

    plate = resolvePlate(plate)
    if not vehiclePlateMatchesPlayer(src, plate) then
        return notify(src, Lang:t('error.vehicle_mismatch'), 'error')
    end

    local row = nil
    row, plate = findVehicleRow(plate)
    if not row then return notify(src, Lang:t('error.not_owned'), 'error') end

    local mechanicAllowed = isMechanic(Player)
    if not ownsVehicle(Player, row, mechanicAllowed) then
        return notify(src, Lang:t('error.not_owner'), 'error')
    end

    if not harnessEnabled(row.harness) then
        return notify(src, Lang:t('error.no_harness'), 'error')
    end

    if Config.ReturnItemOnUninstall then
        local added = addHarnessItem(src, Player, Config.HarnessReturnedUses)
        if not added then return notify(src, Lang:t('error.inventory_failed'), 'error') end
    end

    updateHarnessState(row.plate, false)
    return notify(src, Lang:t('success.uninstalled'), 'success')
end)

RegisterNetEvent('hh_harness:server:toggleBelt', function(plate, itemData)
    local src = source
    if not src then return end

    plate = resolvePlate(plate)
    local row = nil
    row, plate = findVehicleRow(plate)
    local installed = row and harnessEnabled(row.harness) or false

    dbg(('toggleBelt src=%s plate=%s installed=%s'):format(src, tostring(plate), tostring(installed)), src)

    if not installed then
        return TriggerClientEvent('seatbelt:client:UseSeatbelt', src)
    end

    TriggerClientEvent('seatbelt:client:UseHarness', src, itemData, false)
end)

exports('HasInstalledHarness', function(plate)
    local row = findVehicleRow(plate)
    return row and harnessEnabled(row.harness) or false
end)
