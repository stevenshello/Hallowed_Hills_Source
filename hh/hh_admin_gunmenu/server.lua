local QBCore = exports['qb-core']:GetCoreObject()

local function hasAdminAccess(src)
    for _, perm in ipairs(Config.PermissionLevels or {}) do
        if QBCore.Functions.HasPermission(src, perm) then
            return true
        end
    end

    if Config.AcePermission and IsPlayerAceAllowed(src, Config.AcePermission) then
        return true
    end

    return false
end

local function buildWeaponList()
    local out = {}
    local lookup = {}
    local shared = QBCore.Shared and QBCore.Shared.Weapons or {}

    for _, data in pairs(shared) do
        if type(data) == 'table' and type(data.name) == 'string' then
            local name = string.lower(data.name)
            if string.sub(name, 1, 7) == 'weapon_' then
                local row = {
                    name = name,
                    label = data.label or name,
                    ammotype = data.ammotype or 'N/A',
                    weapontype = data.weapontype or 'Weapon'
                }
                out[#out + 1] = row
                lookup[name] = true
            end
        end
    end

    table.sort(out, function(a, b)
        return tostring(a.label) < tostring(b.label)
    end)

    return out, lookup
end

local function buildMagList()
    local out = {}
    local lookup = {}
    local sharedItems = QBCore.Shared and QBCore.Shared.Items or {}

    for itemName, itemData in pairs(sharedItems) do
        local name = type(itemName) == 'string' and string.lower(itemName) or nil
        if name and type(itemData) == 'table' then
            local isWeapon = (itemData.type == 'weapon') or (string.sub(name, 1, 7) == 'weapon_')
            local looksLikeMag = string.find(name, '_mag_', 1, true) ~= nil
                or string.find(name, '_drum_', 1, true) ~= nil
                or string.match(name, '^mag_') ~= nil
                or string.match(name, '_mag%d') ~= nil

            if (not isWeapon) and looksLikeMag then
                local row = {
                    name = name,
                    label = itemData.label or name,
                    description = itemData.description or 'Magazine item'
                }
                out[#out + 1] = row
                lookup[name] = true
            end
        end
    end

    table.sort(out, function(a, b)
        return tostring(a.label) < tostring(b.label)
    end)

    return out, lookup
end

lib.callback.register('hh_admin_gunmenu:server:getMenuData', function(source)
    if not hasAdminAccess(source) then
        return {
            ok = false,
            message = 'You do not have permission to use this menu.'
        }
    end

    local weapons = buildWeaponList()
    local mags = buildMagList()

    return {
        ok = true,
        weapons = weapons,
        mags = mags
    }
end)

RegisterNetEvent('hh_admin_gunmenu:server:spawnWeapon', function(weaponName, ammo)
    local src = source
    if not hasAdminAccess(src) then return end

    if type(weaponName) ~= 'string' then return end
    local normalized = string.lower(weaponName)
    local _, lookup = buildWeaponList()
    if not lookup[normalized] then return end

    local ammoCount = tonumber(ammo) or Config.DefaultAmmo or 250
    ammoCount = math.floor(ammoCount)
    if ammoCount < 0 then ammoCount = 0 end
    if ammoCount > (Config.MaxAmmo or 9999) then ammoCount = Config.MaxAmmo or 9999 end

    TriggerClientEvent('hh_admin_gunmenu:client:spawnWeapon', src, normalized, ammoCount)
end)

RegisterNetEvent('hh_admin_gunmenu:server:giveWeaponItem', function(weaponName)
    local src = source
    if not hasAdminAccess(src) then return end
    if type(weaponName) ~= 'string' then return end

    local normalized = string.lower(weaponName)
    local _, lookup = buildWeaponList()
    if not lookup[normalized] then return end

    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local item = QBCore.Shared.Items[normalized]
    if not item then
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'error', ('No matching item exists for %s'):format(normalized))
        return
    end

    local info = {
        quality = 100,
        serie = ('ADMIN%s'):format(math.random(100000, 999999))
    }
    local added = player.Functions.AddItem(normalized, 1, false, info)
    if added then
        TriggerClientEvent('inventory:client:ItemBox', src, item, 'add', 1)
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'success', ('Added %s to inventory'):format(item.label or normalized))
    else
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'error', 'Could not add weapon item to inventory.')
    end
end)

RegisterNetEvent('hh_admin_gunmenu:server:giveMagItem', function(itemName, amount)
    local src = source
    if not hasAdminAccess(src) then return end
    if type(itemName) ~= 'string' then return end

    local normalized = string.lower(itemName)
    local _, lookup = buildMagList()
    if not lookup[normalized] then return end

    local count = tonumber(amount) or 1
    count = math.floor(count)
    if count < 1 then count = 1 end
    if count > (Config.MaxMagAmount or 500) then count = Config.MaxMagAmount or 500 end

    local player = QBCore.Functions.GetPlayer(src)
    if not player then return end

    local item = QBCore.Shared.Items[normalized]
    if not item then
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'error', ('Unknown mag item: %s'):format(normalized))
        return
    end

    local added = player.Functions.AddItem(normalized, count)
    if added then
        TriggerClientEvent('inventory:client:ItemBox', src, item, 'add', count)
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'success', ('Added %dx %s'):format(count, item.label or normalized))
    else
        TriggerClientEvent('hh_admin_gunmenu:client:notify', src, 'error', 'Could not add magazine item to inventory.')
    end
end)

