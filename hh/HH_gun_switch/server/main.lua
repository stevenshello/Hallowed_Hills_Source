local QBCore = exports['qb-core']:GetCoreObject()

local function debugPrint(...)
    if not Config.Debug then
        return
    end

    print('[HH_gun_switch]', ...)
end

local function notify(src, message, level)
    TriggerClientEvent('QBCore:Notify', src, message, level or 'primary')
end

local function notifyItemBox(src, itemName, action)
    local item = QBCore.Shared.Items[itemName]
    if item then
        TriggerClientEvent('inventory:client:ItemBox', src, item, action, 1)
    end
end

local function getPlayer(src)
    return QBCore.Functions.GetPlayer(src)
end

local function normalizeWeaponName(name)
    return tostring(name or ''):lower()
end

local function resolveRuntimeWeaponName(weaponName)
    local normalized = normalizeWeaponName(weaponName)
    if normalized == '' then
        return normalized
    end

    local sharedWeapon = QBCore.Shared.Weapons[joaat(normalized)]
    if sharedWeapon and type(sharedWeapon.baseweapon) == 'string' and sharedWeapon.baseweapon ~= '' then
        return normalizeWeaponName(sharedWeapon.baseweapon)
    end

    return normalized
end

local function weaponMatchesRequired(weaponName, requiredWeaponName)
    local required = normalizeWeaponName(requiredWeaponName)
    if required == '' then
        return true
    end

    local actual = normalizeWeaponName(weaponName)
    if actual == required then
        return true
    end

    return resolveRuntimeWeaponName(actual) == required
end

local function getItemByNameSafe(src, itemName)
    local ok, item = pcall(function()
        return exports['qb-inventory']:GetItemByName(src, itemName)
    end)
    if ok then
        return item
    end
    return nil
end

local function cloneTable(source)
    if type(source) ~= 'table' then
        return {}
    end

    local result = {}
    for key, value in pairs(source) do
        if type(value) == 'table' then
            result[key] = cloneTable(value)
        else
            result[key] = value
        end
    end
    return result
end

local function resolveComponentHash(component)
    if type(component) == 'number' then
        return component
    end

    if type(component) == 'string' and component ~= '' then
        return joaat(component)
    end

    return nil
end

local function getScopeOverrideState()
    if not Config.ScopeOverride or Config.ScopeOverride.Enabled == false then
        return false, nil, nil
    end

    local weaponName = normalizeWeaponName(Config.ScopeOverride.WeaponName or 'weapon_marksmanrifle_mk2')
    local blockedSet = {}
    for _, component in ipairs(Config.ScopeOverride.BlockedComponents or {}) do
        local hash = resolveComponentHash(component)
        if hash then
            blockedSet[hash] = true
        end
    end

    return true, weaponName, blockedSet
end

local function getSwitchUses(item)
    if not item or type(item.info) ~= 'table' then
        return nil
    end

    local uses = tonumber(item.info.uses)
    if uses ~= nil then
        return math.max(0, math.floor(uses))
    end

    if Config.LimitedUses.Enabled then
        return math.max(0, math.floor(tonumber(Config.LimitedUses.DefaultUses) or 0))
    end

    return nil
end

local function updateSwitchUses(src, item, delta)
    if not Config.LimitedUses.Enabled then
        return true, nil
    end

    if not item or not item.slot then
        return false, nil
    end

    local remaining = (getSwitchUses(item) or 0) - math.max(1, math.floor(tonumber(delta) or 1))

    if remaining <= 0 then
        if Config.LimitedUses.RemoveWhenDepleted ~= false then
            exports['qb-inventory']:RemoveItem(src, Config.SwitchItemName, 1, item.slot, 'HH_gun_switch:depleted')
            notifyItemBox(src, Config.SwitchItemName, 'remove')
        else
            exports['qb-inventory']:SetItemData(src, Config.SwitchItemName, 'uses', 0, item.slot)
        end
        return true, 0
    end

    exports['qb-inventory']:SetItemData(src, Config.SwitchItemName, 'uses', remaining, item.slot)
    return true, remaining
end

local function getTargetWeaponName(weaponItem)
    local weaponInfo = weaponItem and weaponItem.info or {}
    if weaponInfo and weaponInfo.gun_switch and weaponInfo.gun_switch.originalWeapon then
        return normalizeWeaponName(weaponInfo.gun_switch.originalWeapon), true
    end

    local mapping = Config.SwitchableWeapons[normalizeWeaponName(weaponItem and weaponItem.name)]
    if not mapping then
        return nil, false
    end

    return normalizeWeaponName(mapping.switchedWeapon), false
end

local function isSelectFireEnabled()
    return Config.SelectFire and Config.SelectFire.Enabled ~= false
end

local function getSelectFireDefaultMode()
    local mode = tostring(Config.SelectFire and Config.SelectFire.DefaultMode or 'semi'):lower()
    if mode ~= 'auto' and mode ~= 'semi' then
        mode = 'semi'
    end
    return mode
end

local function getSelectFireInstallItemNames()
    local names = {}
    local seen = {}
    local configured = Config.SelectFire and Config.SelectFire.ItemNames or nil

    if type(configured) == 'table' then
        for _, itemName in ipairs(configured) do
            local normalized = tostring(itemName or ''):lower()
            if normalized ~= '' and not seen[normalized] then
                seen[normalized] = true
                names[#names + 1] = normalized
            end
        end
    end

    local fallback = tostring(Config.SelectFire and Config.SelectFire.ItemName or 'selectfire_kit'):lower()
    if fallback ~= '' and not seen[fallback] then
        names[#names + 1] = fallback
    end

    return names
end

local function isSelectFireInstallItemName(itemName)
    local lookup = tostring(itemName or ''):lower()
    if lookup == '' then
        return false
    end

    for _, allowedName in ipairs(getSelectFireInstallItemNames()) do
        if allowedName == lookup then
            return true
        end
    end

    return false
end

local function getSharedWeaponDataByName(weaponName)
    local normalized = normalizeWeaponName(weaponName)
    if normalized == '' then
        return nil
    end

    local shared = QBCore.Shared.Weapons[joaat(normalized)]
    if shared then
        return shared
    end

    local runtimeWeaponName = resolveRuntimeWeaponName(normalized)
    if runtimeWeaponName ~= normalized then
        return QBCore.Shared.Weapons[joaat(runtimeWeaponName)]
    end

    return nil
end

local function getSelectFireSupportedAmmoTypeSet()
    local supportedSet = {}
    local configured = Config.SelectFire and Config.SelectFire.SupportedAmmoTypes or nil
    if type(configured) ~= 'table' then
        return supportedSet
    end

    for _, ammoType in ipairs(configured) do
        local normalized = tostring(ammoType or ''):upper()
        if normalized ~= '' then
            supportedSet[normalized] = true
        end
    end

    return supportedSet
end

local function isSelectFireExemptWeaponName(weaponName)
    local normalized = normalizeWeaponName(weaponName)
    if normalized == '' then
        return false
    end

    local exempt = Config.SelectFire and Config.SelectFire.ExemptWeapons or nil
    if type(exempt) ~= 'table' then
        return false
    end

    for _, exemptWeapon in ipairs(exempt) do
        if weaponMatchesRequired(normalized, exemptWeapon) then
            return true
        end
    end

    return false
end

local function isSelectFireCompatibleWeaponName(weaponName)
    if not isSelectFireEnabled() then
        return false
    end

    local normalized = normalizeWeaponName(weaponName)
    if normalized == '' then
        return false
    end

    if isSelectFireExemptWeaponName(normalized) then
        return false
    end

    local selectFireConfig = Config.SelectFire or {}
    if selectFireConfig.AllowAllWeapons == false then
        local whitelist = selectFireConfig.Weapons
        if type(whitelist) == 'table' and #whitelist > 0 then
            for _, allowedWeapon in ipairs(whitelist) do
                if weaponMatchesRequired(normalized, allowedWeapon) then
                    return true
                end
            end
            return false
        end

        return weaponMatchesRequired(normalized, selectFireConfig.WeaponName or 'weapon_carbinerifle_mk2')
    end

    local sharedWeapon = getSharedWeaponDataByName(normalized)
    if not sharedWeapon then
        return false
    end

    local ammoType = tostring(sharedWeapon.ammotype or ''):upper()
    if ammoType == '' then
        return false
    end

    local supportedAmmoTypes = getSelectFireSupportedAmmoTypeSet()
    if next(supportedAmmoTypes) == nil then
        return true
    end

    return supportedAmmoTypes[ammoType] == true
end

local function getWeaponItemFromSlot(player, slot)
    if not player or not slot then
        return nil
    end

    local item = player.PlayerData.items and player.PlayerData.items[tonumber(slot)] or nil
    if not item or item.type ~= 'weapon' then
        return nil
    end

    return item
end

local function isSelectFireInstalled(weaponItem)
    return weaponItem
        and weaponItem.info
        and weaponItem.info.select_fire
        and weaponItem.info.select_fire.installed == true
end

local function isWeaponSkinEnabled()
    return Config.WeaponSkins and Config.WeaponSkins.Enabled ~= false
end

local function getWeaponSkinById(skinId)
    if not isWeaponSkinEnabled() then
        return nil, nil
    end

    local id = tostring(skinId or '')
    if id == '' then
        return nil, nil
    end

    local skin = Config.WeaponSkins.Skins and Config.WeaponSkins.Skins[id] or nil
    if not skin then
        return nil, nil
    end

    return id, skin
end

local function getWeaponSkinByItem(itemName)
    if not isWeaponSkinEnabled() then
        return nil, nil
    end

    local lookup = tostring(itemName or '')
    if lookup == '' then
        return nil, nil
    end

    for skinId, skin in pairs(Config.WeaponSkins.Skins or {}) do
        if tostring(skin.itemName or '') == lookup then
            return skinId, skin
        end
    end

    return nil, nil
end

local function getSkinComponentSet()
    local set = {}
    for _, skin in pairs((Config.WeaponSkins and Config.WeaponSkins.Skins) or {}) do
        for _, component in ipairs(skin.components or {}) do
            local normalized = tostring(component or '')
            if normalized ~= '' then
                set[normalized] = true
            end
        end
    end
    return set
end

local function filterAttachmentsWithoutSkinComponents(attachments, skinComponentSet)
    local filtered = {}
    if type(attachments) ~= 'table' then
        return filtered
    end

    for i = 1, #attachments do
        local componentName = attachments[i] and tostring(attachments[i].component or '') or ''
        if componentName ~= '' and not skinComponentSet[componentName] then
            filtered[#filtered + 1] = attachments[i]
        end
    end

    return filtered
end

local function applySkinInfoToWeaponItem(weaponItem, skinId, skin)
    local item = weaponItem
    item.info = item.info or {}

    local skinComponentSet = getSkinComponentSet()
    local filtered = filterAttachmentsWithoutSkinComponents(item.info.attachments, skinComponentSet)

    for _, component in ipairs(skin.components or {}) do
        local componentName = tostring(component or '')
        if componentName ~= '' then
            filtered[#filtered + 1] = {
                component = componentName,
            }
        end
    end

    item.info.attachments = filtered
    item.info.hh_weapon_skin = {
        id = skinId,
        item = tostring(skin.itemName or ''),
        installedAt = os.time(),
    }

    if skin.tint ~= nil then
        item.info.tint = math.max(0, math.floor(tonumber(skin.tint) or 0))
    end

    return item
end

local function removeSkinInfoFromWeaponItem(weaponItem)
    local item = weaponItem
    item.info = item.info or {}

    local skinComponentSet = getSkinComponentSet()
    item.info.attachments = filterAttachmentsWithoutSkinComponents(item.info.attachments, skinComponentSet)
    item.info.hh_weapon_skin = nil

    if Config.WeaponSkins.ResetTintOnRemove ~= false then
        item.info.tint = 0
    end

    return item
end

local function buildReplacementInfo(weaponItem, targetWeaponName, reverting)
    local info = cloneTable(weaponItem.info or {})

    if reverting then
        info.gun_switch = nil
        return info
    end

    info.gun_switch = {
        applied = true,
        originalWeapon = normalizeWeaponName(weaponItem.name),
        switchedWeapon = normalizeWeaponName(targetWeaponName),
        item = Config.SwitchItemName,
        installedAt = os.time(),
    }

    return info
end

local function replaceWeaponItem(src, player, weaponItem, targetWeaponName, reverting)
    if not player or not weaponItem or not weaponItem.slot or targetWeaponName == '' then
        return false, 'Missing weapon data.'
    end

    if not QBCore.Shared.Items[targetWeaponName] then
        return false, ('Target weapon item missing: %s'):format(targetWeaponName)
    end

    local slot = tonumber(weaponItem.slot)
    local info = buildReplacementInfo(weaponItem, targetWeaponName, reverting)

    if not exports['qb-inventory']:RemoveItem(src, weaponItem.name, 1, slot, 'HH_gun_switch:replaceWeapon') then
        return false, 'Could not remove the original weapon.'
    end

    if not exports['qb-inventory']:AddItem(src, targetWeaponName, 1, slot, info, 'HH_gun_switch:replaceWeapon') then
        exports['qb-inventory']:AddItem(src, weaponItem.name, 1, slot, weaponItem.info, 'HH_gun_switch:rollbackWeapon')
        return false, 'Could not add the switched weapon.'
    end

    notifyItemBox(src, weaponItem.name, 'remove')
    notifyItemBox(src, targetWeaponName, 'add')

    local updatedPlayer = getPlayer(src)
    local newItem = updatedPlayer and updatedPlayer.PlayerData and updatedPlayer.PlayerData.items and updatedPlayer.PlayerData.items[slot] or nil
    return true, newItem
end

local function revertSwitchedWeaponsIfNeeded(player, reason)
    if not Config.AutoRevert.Enabled or not player then
        return
    end

    local src = player.PlayerData.source
    local requireSwitchItem = Config.AutoRevert and Config.AutoRevert.RequireSwitchItem == true
    if not requireSwitchItem then
        return
    end

    if getItemByNameSafe(src, Config.SwitchItemName) then
        return
    end

    for slot, item in pairs(player.PlayerData.items or {}) do
        if item and item.info and item.info.gun_switch and item.info.gun_switch.originalWeapon then
            local targetWeapon = normalizeWeaponName(item.info.gun_switch.originalWeapon)
            local success, newItem = replaceWeaponItem(src, player, item, targetWeapon, true)
            if success then
                TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(item.name), newItem)
                notify(src, 'Your weapon switch was removed, so the weapon reverted.', 'primary')
                debugPrint('Auto reverted slot', slot, 'reason', reason or 'unknown')
            end
        end
    end
end

QBCore.Functions.CreateUseableItem(Config.SwitchItemName, function(source, item)
    TriggerClientEvent('HH_gun_switch:client:UseSwitchItem', source, item)
end)

if isSelectFireEnabled() then
    for _, itemName in ipairs(getSelectFireInstallItemNames()) do
        QBCore.Functions.CreateUseableItem(itemName, function(source, item)
            TriggerClientEvent('HH_gun_switch:client:UseSelectFireItem', source, item)
        end)
    end
end

if isWeaponSkinEnabled() then
    for skinId, skin in pairs(Config.WeaponSkins.Skins or {}) do
        local itemName = tostring(skin.itemName or '')
        if itemName ~= '' then
            QBCore.Functions.CreateUseableItem(itemName, function(source, item)
                TriggerClientEvent('HH_gun_switch:client:UseWeaponSkinItem', source, {
                    skinId = skinId,
                    item = item
                })
            end)
        end
    end

    local removerItemName = tostring(Config.WeaponSkins.RemoveItemName or '')
    if removerItemName ~= '' then
        QBCore.Functions.CreateUseableItem(removerItemName, function(source, item)
            TriggerClientEvent('HH_gun_switch:client:UseWeaponSkinRemover', source, item)
        end)
    end
end

RegisterNetEvent('HH_gun_switch:server:ApplyWeaponSkin', function(payload)
    local src = source
    if not isWeaponSkinEnabled() then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local skinId, skin = getWeaponSkinById(payload and payload.skinId or nil)
    if not skinId or not skin then
        return notify(src, 'That skin is not configured.', 'error')
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local itemSlot = payload and tonumber(payload.itemSlot) or nil
    local weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem then
        return notify(src, 'Hold the weapon you want to skin first.', 'error')
    end

    local requiredWeaponName = normalizeWeaponName(skin.weaponName or '')
    if not weaponMatchesRequired(weaponItem.name, requiredWeaponName) then
        return notify(src, 'This spray can does not fit that weapon.', 'error')
    end

    local itemName = tostring(skin.itemName or '')
    local sprayItem = itemSlot and player.PlayerData.items and player.PlayerData.items[itemSlot] or getItemByNameSafe(src, itemName)
    if not sprayItem or sprayItem.name ~= itemName then
        return notify(src, 'You do not have that spray can.', 'error')
    end

    if Config.WeaponSkins.ConsumeItems ~= false then
        local removed = exports['qb-inventory']:RemoveItem(src, itemName, 1, sprayItem.slot, 'HH_gun_switch:ApplyWeaponSkin')
        if not removed then
            return notify(src, 'Could not use the spray can.', 'error')
        end
        notifyItemBox(src, itemName, 'remove')
    end

    weaponItem = applySkinInfoToWeaponItem(weaponItem, skinId, skin)
    player.PlayerData.items[weaponSlot] = weaponItem
    player.Functions.SetInventory(player.PlayerData.items, true)

    TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(weaponItem.name), weaponItem)
    notify(src, ('Applied %s.'):format(tostring(skin.label or skinId)), 'success')
end)

RegisterNetEvent('HH_gun_switch:server:RemoveWeaponSkin', function(payload)
    local src = source
    if not isWeaponSkinEnabled() then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local itemSlot = payload and tonumber(payload.itemSlot) or nil
    local weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem then
        return notify(src, 'Hold the weapon you want to clean first.', 'error')
    end

    if not (weaponItem.info and weaponItem.info.hh_weapon_skin) then
        return notify(src, 'This weapon has no applied spray skin.', 'error')
    end

    local removerItemName = tostring(Config.WeaponSkins.RemoveItemName or '')
    if removerItemName ~= '' then
        local removerItem = itemSlot and player.PlayerData.items and player.PlayerData.items[itemSlot] or getItemByNameSafe(src, removerItemName)
        if not removerItem or removerItem.name ~= removerItemName then
            return notify(src, 'You need a skin remover.', 'error')
        end

        if Config.WeaponSkins.ConsumeItems ~= false then
            local removed = exports['qb-inventory']:RemoveItem(src, removerItemName, 1, removerItem.slot, 'HH_gun_switch:RemoveWeaponSkin')
            if not removed then
                return notify(src, 'Could not use skin remover.', 'error')
            end
            notifyItemBox(src, removerItemName, 'remove')
        end
    end

    weaponItem = removeSkinInfoFromWeaponItem(weaponItem)
    player.PlayerData.items[weaponSlot] = weaponItem
    player.Functions.SetInventory(player.PlayerData.items, true)

    TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(weaponItem.name), weaponItem)
    notify(src, 'Weapon skin removed.', 'success')
end)

RegisterNetEvent('HH_gun_switch:server:InstallSelectFire', function(payload)
    local src = source
    if not isSelectFireEnabled() then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local installSlot = payload and tonumber(payload.installSlot) or nil
    local weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem then
        return notify(src, 'No valid weapon selected.', 'error')
    end

    if not isSelectFireCompatibleWeaponName(weaponItem.name) then
        return notify(src, 'This weapon cannot use a select-fire receiver.', 'error')
    end

    if isSelectFireInstalled(weaponItem) then
        return notify(src, 'Select-fire is already installed on this weapon.', 'error')
    end

    local requestedInstallItemName = tostring(payload and payload.installItemName or ''):lower()
    if requestedInstallItemName ~= '' and not isSelectFireInstallItemName(requestedInstallItemName) then
        return notify(src, 'That item cannot install select-fire.', 'error')
    end

    local installItem = nil
    if installSlot then
        installItem = player.PlayerData.items and player.PlayerData.items[installSlot] or nil
        if not installItem or not isSelectFireInstallItemName(installItem.name) then
            installItem = nil
        end
    elseif requestedInstallItemName ~= '' then
        installItem = getItemByNameSafe(src, requestedInstallItemName)
        if installItem and not isSelectFireInstallItemName(installItem.name) then
            installItem = nil
        end
    else
        for _, itemName in ipairs(getSelectFireInstallItemNames()) do
            installItem = getItemByNameSafe(src, itemName)
            if installItem and isSelectFireInstallItemName(installItem.name) then
                break
            end
        end
    end

    if not installItem then
        return notify(src, 'You need a select-fire kit, auto sear, or automatic receiver.', 'error')
    end

    local removed = exports['qb-inventory']:RemoveItem(src, installItem.name, 1, installItem.slot, 'HH_gun_switch:InstallSelectFire')
    if not removed then
        return notify(src, 'Could not consume receiver item.', 'error')
    end

    -- Re-fetch after removal so we do not overwrite inventory with a stale snapshot.
    player = getPlayer(src)
    if not player then
        return
    end

    weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem then
        return notify(src, 'Weapon could not be updated after install.', 'error')
    end

    weaponItem.info = weaponItem.info or {}
    weaponItem.info.select_fire = {
        installed = true,
        mode = getSelectFireDefaultMode(),
        item = tostring(installItem.name or ''),
        installedAt = os.time(),
    }

    player.PlayerData.items[weaponSlot] = weaponItem
    player.Functions.SetInventory(player.PlayerData.items, true)
    notifyItemBox(src, installItem.name, 'remove')

    TriggerClientEvent('HH_gun_switch:client:SyncSelectFireState', src, weaponSlot, weaponItem.info.select_fire)
    TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(weaponItem.name), weaponItem)
    notify(src, ('Receiver installed. Fire mode: %s.'):format(weaponItem.info.select_fire.mode), 'success')
end)

RegisterNetEvent('HH_gun_switch:server:SetSelectFireMode', function(payload)
    local src = source
    if not isSelectFireEnabled() then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local mode = tostring(payload and payload.mode or ''):lower()
    if mode ~= 'semi' and mode ~= 'auto' then
        return notify(src, 'Invalid fire mode selected.', 'error')
    end

    local weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem or not isSelectFireCompatibleWeaponName(weaponItem.name) then
        return notify(src, 'Hold a compatible firearm first.', 'error')
    end

    if not isSelectFireInstalled(weaponItem) then
        return notify(src, 'Install a select-fire kit or receiver first.', 'error')
    end

    weaponItem.info.select_fire.mode = mode
    player.PlayerData.items[weaponSlot] = weaponItem
    player.Functions.SetInventory(player.PlayerData.items, true)

    TriggerClientEvent('HH_gun_switch:client:SyncSelectFireState', src, weaponSlot, weaponItem.info.select_fire)
    notify(src, ('Fire mode set to %s.'):format(mode == 'semi' and 'single' or 'automatic'), 'success')
end)

RegisterNetEvent('HH_gun_switch:server:RemoveSelectFire', function(payload)
    local src = source
    if not isSelectFireEnabled() then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem or not isSelectFireCompatibleWeaponName(weaponItem.name) then
        return notify(src, 'Hold a compatible firearm first.', 'error')
    end

    if not isSelectFireInstalled(weaponItem) then
        return notify(src, 'This weapon does not have a select-fire receiver installed.', 'error')
    end

    local selectFireInfo = weaponItem.info and weaponItem.info.select_fire or nil
    local refundItemName = tostring(selectFireInfo and selectFireInfo.item or ''):lower()
    if refundItemName == '' or not isSelectFireInstallItemName(refundItemName) then
        local fallbackItems = getSelectFireInstallItemNames()
        refundItemName = tostring(fallbackItems[1] or ''):lower()
    end

    if refundItemName == '' or not QBCore.Shared.Items[refundItemName] then
        return notify(src, 'Could not determine which receiver item to return.', 'error')
    end

    local refunded = exports['qb-inventory']:AddItem(src, refundItemName, 1, false, nil, 'HH_gun_switch:RemoveSelectFireRefund')
    if not refunded then
        return notify(src, 'No inventory space to remove receiver. Make room first.', 'error')
    end

    -- Re-fetch after AddItem so we do not overwrite inventory with a stale snapshot.
    player = getPlayer(src)
    if not player then
        return
    end

    weaponItem = getWeaponItemFromSlot(player, weaponSlot)
    if not weaponItem then
        return notify(src, 'Weapon could not be updated after receiver refund.', 'error')
    end

    weaponItem.info = weaponItem.info or {}
    weaponItem.info.select_fire = nil
    player.PlayerData.items[weaponSlot] = weaponItem
    player.Functions.SetInventory(player.PlayerData.items, true)
    notifyItemBox(src, refundItemName, 'add')

    TriggerClientEvent('HH_gun_switch:client:SyncSelectFireState', src, weaponSlot, nil)
    TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(weaponItem.name), weaponItem)
    notify(src, ('Select-fire receiver removed and returned: %s.'):format(refundItemName), 'success')
end)

RegisterNetEvent('HH_gun_switch:server:StripWeaponScopeComponents', function(payload)
    local src = source
    local enabled, targetWeaponName, blockedSet = getScopeOverrideState()
    if not enabled then
        return
    end

    local player = getPlayer(src)
    if not player then
        return
    end

    local slot = type(payload) == 'table' and tonumber(payload.weaponSlot) or tonumber(payload)
    if not slot then
        return
    end

    local item = player.PlayerData.items and player.PlayerData.items[slot] or nil
    if not item or item.type ~= 'weapon' then
        return
    end

    if normalizeWeaponName(item.name) ~= targetWeaponName then
        return
    end

    local attachments = item.info and item.info.attachments or nil
    if type(attachments) ~= 'table' or #attachments == 0 then
        return
    end

    local filtered = {}
    local changed = false
    for i = 1, #attachments do
        local attachment = attachments[i]
        local hash = attachment and resolveComponentHash(attachment.component) or nil
        if hash and blockedSet[hash] then
            changed = true
        else
            filtered[#filtered + 1] = attachment
        end
    end

    if not changed then
        return
    end

    item.info = item.info or {}
    item.info.attachments = filtered
    player.PlayerData.items[slot] = item
    player.Functions.SetInventory(player.PlayerData.items, true)
end)

RegisterNetEvent('HH_gun_switch:server:ToggleSwitch', function(payload)
    local src = source
    local player = getPlayer(src)
    if not player then
        return
    end

    local weaponSlot = payload and tonumber(payload.weaponSlot) or nil
    local switchSlot = payload and tonumber(payload.switchSlot) or nil
    local action = tostring(payload and payload.action or 'toggle'):lower()
    if not weaponSlot then
        return notify(src, 'No valid weapon selected.', 'error')
    end

    local weaponItem = player.PlayerData.items and player.PlayerData.items[weaponSlot] or nil
    if not weaponItem or weaponItem.type ~= 'weapon' then
        return notify(src, 'The selected weapon could not be found.', 'error')
    end

    local targetWeaponName, reverting = getTargetWeaponName(weaponItem)
    if not targetWeaponName or targetWeaponName == '' then
        return notify(src, 'That weapon is not configured for a switch.', 'error')
    end

    local switchItem = switchSlot and player.PlayerData.items and player.PlayerData.items[switchSlot] or getItemByNameSafe(src, Config.SwitchItemName)
    if action == 'remove' then
        if not reverting then
            return notify(src, 'This weapon does not have a switch installed.', 'error')
        end
    else
        if reverting then
            return notify(src, 'That gun already has a switch. Use /r_switch to remove it.', 'error')
        end

        if not switchItem or switchItem.name ~= Config.SwitchItemName then
            return notify(src, 'You do not have a gun switch available.', 'error')
        end
    end

    local switchItemName = tostring(Config.SwitchItemName or 'gun_switch'):lower()
    local switchConsumed = false
    local switchRefunded = false

    if reverting then
        local refunded = exports['qb-inventory']:AddItem(src, switchItemName, 1, false, nil, 'HH_gun_switch:refund_switch')
        if not refunded then
            return notify(src, 'No inventory space to remove switch. Make room first.', 'error')
        end
        switchRefunded = true
    else
        local removed = exports['qb-inventory']:RemoveItem(src, switchItemName, 1, switchItem and switchItem.slot or false, 'HH_gun_switch:consume_switch')
        if not removed then
            return notify(src, 'Could not consume gun switch item.', 'error')
        end
        switchConsumed = true
    end

    local success, result = replaceWeaponItem(src, player, weaponItem, targetWeaponName, reverting)
    if not success then
        if switchConsumed then
            exports['qb-inventory']:AddItem(src, switchItemName, 1, false, nil, 'HH_gun_switch:rollback_switch_consume')
        end
        if switchRefunded then
            exports['qb-inventory']:RemoveItem(src, switchItemName, 1, false, 'HH_gun_switch:rollback_switch_refund')
        end
        return notify(src, result or 'Switch failed.', 'error')
    end

    if switchConsumed then
        notifyItemBox(src, switchItemName, 'remove')
    elseif switchRefunded then
        notifyItemBox(src, switchItemName, 'add')
    end
    TriggerClientEvent('HH_gun_switch:client:RefreshWeapon', src, normalizeWeaponName(weaponItem.name), result)

    if reverting then
        notify(src, 'Weapon switch removed.', 'success')
    else
        notify(src, 'Weapon switch installed.', 'success')
    end

end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    SetTimeout(3000, function()
        revertSwitchedWeaponsIfNeeded(player, 'player-loaded')
    end)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then
        return
    end

    for _, player in pairs(QBCore.Functions.GetQBPlayers()) do
        SetTimeout(1000, function()
            revertSwitchedWeaponsIfNeeded(player, 'resource-start')
        end)
    end
end)

CreateThread(function()
    local interval = math.max(5000, math.floor(tonumber(Config.AutoRevert.CheckIntervalMs) or 15000))
    while true do
        Wait(interval)
        if Config.AutoRevert.Enabled then
            for _, player in pairs(QBCore.Functions.GetQBPlayers()) do
                revertSwitchedWeaponsIfNeeded(player, 'interval')
            end
        end
    end
end)
