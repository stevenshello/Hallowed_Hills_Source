local QBCore = exports['qb-core']:GetCoreObject()

local function notify(message, level)
    QBCore.Functions.Notify(message, level or 'primary')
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

local function shouldDrawAimingDot(ped)
    local aimingDot = Config.AimingDot
    if not aimingDot or aimingDot.Enabled == false then
        return false
    end

    if IsPauseMenuActive() then
        return false
    end

    if not IsPlayerFreeAiming(PlayerId()) then
        return false
    end

    if aimingDot.RequireWeapon ~= false and IsPedArmed(ped, 6) ~= 1 then
        return false
    end

    return true
end

local function drawAimingDot()
    local aimingDot = Config.AimingDot or {}
    local dot = aimingDot.Dot or {}
    local outline = aimingDot.Outline or {}

    if outline.enabled ~= false then
        DrawRect(
            0.5,
            0.5,
            tonumber(outline.width) or 0.0032,
            tonumber(outline.height) or 0.0054,
            tonumber(outline.r) or 0,
            tonumber(outline.g) or 0,
            tonumber(outline.b) or 0,
            tonumber(outline.a) or 150
        )
    end

    DrawRect(
        0.5,
        0.5,
        tonumber(dot.width) or 0.0014,
        tonumber(dot.height) or 0.0024,
        tonumber(dot.r) or 255,
        tonumber(dot.g) or 255,
        tonumber(dot.b) or 255,
        tonumber(dot.a) or 220
    )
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

local function getSelectFireUninstalledMode()
    local mode = tostring(Config.SelectFire and Config.SelectFire.UninstalledMode or 'semi'):lower()
    if mode ~= 'auto' and mode ~= 'semi' then
        mode = 'semi'
    end
    return mode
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

local function isWeaponSkinEnabled()
    return Config.WeaponSkins and Config.WeaponSkins.Enabled ~= false
end

local function getWeaponSkinById(skinId)
    if not isWeaponSkinEnabled() then
        return nil
    end

    local id = tostring(skinId or '')
    if id == '' then
        return nil
    end

    local skins = Config.WeaponSkins.Skins or {}
    return skins[id]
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

local function removeAllConfiguredSkinComponents(ped, weaponHash)
    if not isWeaponSkinEnabled() then
        return
    end

    for _, skin in pairs((Config.WeaponSkins and Config.WeaponSkins.Skins) or {}) do
        for _, component in ipairs(skin.components or {}) do
            local componentHash = resolveComponentHash(component)
            if componentHash and HasPedGotWeaponComponent(ped, weaponHash, componentHash) then
                RemoveWeaponComponentFromPed(ped, weaponHash, componentHash)
            end
        end
    end
end

local function getSkinComponentHashesForWeaponData(weaponData)
    if not isWeaponSkinEnabled() or not weaponData then
        return nil, nil
    end

    local skinInfo = weaponData.info and weaponData.info.hh_weapon_skin or nil
    if not skinInfo or not skinInfo.id then
        return nil, nil
    end

    local skin = getWeaponSkinById(skinInfo.id)
    if not skin then
        return nil, nil
    end

    local requiredWeaponName = normalizeWeaponName(skin.weaponName or '')
    local weaponName = normalizeWeaponName(weaponData.name or '')
    if not weaponMatchesRequired(weaponName, requiredWeaponName) then
        return nil, nil
    end

    local hashes = {}
    for _, component in ipairs(skin.components or {}) do
        local componentHash = resolveComponentHash(component)
        if componentHash then
            hashes[#hashes + 1] = componentHash
        end
    end

    return hashes, skin
end

local function syncWeaponSkinVisual(weaponData)
    if not weaponData or not weaponData.name then
        return
    end

    local ped = PlayerPedId()
    if not ped or ped == 0 then
        return
    end

    local weaponName = normalizeWeaponName(weaponData.name)
    local runtimeWeaponName = resolveRuntimeWeaponName(weaponName)
    local weaponHash = joaat(runtimeWeaponName)
    local timeoutAt = GetGameTimer() + 1200

    while GetGameTimer() < timeoutAt do
        if HasPedGotWeapon(ped, weaponHash, false) then
            break
        end
        Wait(50)
    end

    if not HasPedGotWeapon(ped, weaponHash, false) then
        return
    end

    local componentHashes, skin = getSkinComponentHashesForWeaponData(weaponData)
    if not componentHashes or #componentHashes == 0 then
        return
    end

    removeAllConfiguredSkinComponents(ped, weaponHash)

    for i = 1, #componentHashes do
        GiveWeaponComponentToPed(ped, weaponHash, componentHashes[i])
    end

    if skin and skin.tint ~= nil then
        SetPedWeaponTintIndex(ped, weaponHash, math.max(0, math.floor(tonumber(skin.tint) or 0)))
    end
end

local function runSkinDebug()
    local ok, weaponData = pcall(function()
        return exports['qb-weapons']:GetCurrentWeaponData()
    end)

    if not ok or type(weaponData) ~= 'table' then
        return notify('Could not read current weapon data.', 'error')
    end

    if not weaponData or not weaponData.name then
        return notify('Hold the skinned weapon first.', 'error')
    end

    local weaponName = normalizeWeaponName(weaponData.name)
    local runtimeWeaponName = resolveRuntimeWeaponName(weaponName)
    local weaponHash = joaat(runtimeWeaponName)
    local ped = PlayerPedId()
    local skinInfo = weaponData.info and weaponData.info.hh_weapon_skin or nil

    local header = ('SkinDebug weapon=%s runtime=%s skinId=%s'):format(weaponName, runtimeWeaponName, skinInfo and tostring(skinInfo.id or 'nil') or 'none')
    print(('[HH_gun_switch] %s'):format(header))
    notify(header, 'primary')

    local targetSkinId = skinInfo and tostring(skinInfo.id or '') or ''
    local targetSkin = targetSkinId ~= '' and getWeaponSkinById(targetSkinId) or nil
    if not targetSkin then
        notify('SkinDebug no target skin on current weapon item info.', 'error')
        print('[HH_gun_switch] SkinDebug no target skin on current weapon item info.')
        return
    end

    for _, component in ipairs(targetSkin.components or {}) do
        local componentName = tostring(component or '')
        local componentHash = resolveComponentHash(componentName)
        local canTake = componentHash and DoesWeaponTakeWeaponComponent(weaponHash, componentHash) or false
        local before = componentHash and HasPedGotWeaponComponent(ped, weaponHash, componentHash) or false

        if componentHash and not before then
            GiveWeaponComponentToPed(ped, weaponHash, componentHash)
            Wait(0)
        end

        local after = componentHash and HasPedGotWeaponComponent(ped, weaponHash, componentHash) or false
        local line = ('SkinDebug component=%s canTake=%s before=%s after=%s'):format(componentName, tostring(canTake), tostring(before), tostring(after))
        print(('[HH_gun_switch] %s'):format(line))
        notify(line, after and 'success' or 'error')
    end
end

local function getScopeOverrideState()
    if not Config.ScopeOverride or Config.ScopeOverride.Enabled == false then
        return false, nil, nil
    end

    local weaponName = normalizeWeaponName(Config.ScopeOverride.WeaponName or 'weapon_marksmanrifle_mk2')
    local weaponHash = joaat(weaponName)
    local components = {}
    local componentSet = {}
    for _, component in ipairs(Config.ScopeOverride.BlockedComponents or {}) do
        local hash = resolveComponentHash(component)
        if hash then
            components[#components + 1] = hash
            componentSet[hash] = true
        end
    end

    return true, { weaponName = weaponName, weaponHash = weaponHash, components = components, componentSet = componentSet }, nil
end

local selectFireState = {
    installed = false,
    mode = 'auto',
    slot = nil,
    compatible = false,
    forceSemi = false,
    weaponName = nil,
}

local semiTriggerLocked = false
local scopeSyncBySlot = {}

local function getCurrentWeaponData()
    local ok, weaponData = pcall(function()
        return exports['qb-weapons']:GetCurrentWeaponData()
    end)

    if not ok or type(weaponData) ~= 'table' then
        return nil
    end

    if not weaponData.name or not weaponData.slot then
        return nil
    end

    return weaponData
end

local function refreshSelectFireState(weaponData)
    if not isSelectFireEnabled() then
        selectFireState.installed = false
        selectFireState.mode = 'auto'
        selectFireState.slot = nil
        selectFireState.compatible = false
        selectFireState.forceSemi = false
        selectFireState.weaponName = nil
        semiTriggerLocked = false
        return
    end

    local weaponName = normalizeWeaponName(weaponData and weaponData.name)
    local info = weaponData and weaponData.info and weaponData.info.select_fire or nil

    if weaponName == '' or not isSelectFireCompatibleWeaponName(weaponName) then
        selectFireState.installed = false
        selectFireState.mode = 'auto'
        selectFireState.slot = nil
        selectFireState.compatible = false
        selectFireState.forceSemi = false
        selectFireState.weaponName = nil
        semiTriggerLocked = false
        return
    end

    if info and info.installed == true then
        local mode = tostring(info.mode or getSelectFireDefaultMode()):lower()
        if mode ~= 'semi' and mode ~= 'auto' then
            mode = 'semi'
        end
        selectFireState.installed = true
        selectFireState.mode = mode
        selectFireState.slot = weaponData.slot
        selectFireState.compatible = true
        selectFireState.forceSemi = mode == 'semi'
        selectFireState.weaponName = weaponName
        return
    end

    selectFireState.installed = false
    selectFireState.mode = getSelectFireUninstalledMode()
    selectFireState.slot = nil
    selectFireState.compatible = true
    selectFireState.forceSemi = selectFireState.mode == 'semi'
    selectFireState.weaponName = weaponName
    semiTriggerLocked = false
end

local function weaponDataHasBlockedScopeAttachment(weaponData, scopeState)
    if not weaponData or not scopeState then
        return false
    end

    if normalizeWeaponName(weaponData.name) ~= scopeState.weaponName then
        return false
    end

    local attachments = weaponData.info and weaponData.info.attachments or nil
    if type(attachments) ~= 'table' then
        return false
    end

    for i = 1, #attachments do
        local componentHash = attachments[i] and resolveComponentHash(attachments[i].component) or nil
        if componentHash and scopeState.componentSet[componentHash] then
            return true
        end
    end

    return false
end

local function enforceScopeOverride(ped, scopeState)
    if not ped or ped == 0 or not scopeState then
        return
    end

    for i = 1, #scopeState.components do
        local componentHash = scopeState.components[i]
        if HasPedGotWeaponComponent(ped, scopeState.weaponHash, componentHash) then
            RemoveWeaponComponentFromPed(ped, scopeState.weaponHash, componentHash)
        end
    end
end

local function isSwitchable(weaponData)
    if not weaponData or not weaponData.name then
        return false
    end

    if weaponData.info and weaponData.info.gun_switch and weaponData.info.gun_switch.originalWeapon then
        return true
    end

    return Config.SwitchableWeapons[tostring(weaponData.name):lower()] ~= nil
end

local function hasInstalledSwitch(weaponData)
    return weaponData and weaponData.info and weaponData.info.gun_switch and weaponData.info.gun_switch.originalWeapon
end

local function playSwitchAnimation(durationMs)
    local anim = Config.Animation or {}
    local dict = tostring(anim.Dict or '')
    local clip = tostring(anim.Clip or '')

    if dict == '' or clip == '' then
        return
    end

    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(0)
    end

    TaskPlayAnim(PlayerPedId(), dict, clip, 3.0, 3.0, durationMs, tonumber(anim.Flag) or 49, 0.0, false, false, false)
end

local function runSwitchAction(action, switchItem)
    local weaponData = getCurrentWeaponData()
    if not weaponData then
        return notify('Hold the weapon you want to modify first.', 'error')
    end

    if not isSwitchable(weaponData) then
        return notify('That weapon cannot use a switch.', 'error')
    end

    local installed = hasInstalledSwitch(weaponData)
    if action == 'install' and installed then
        return notify('That gun already has a switch. Use /r_switch to remove it.', 'error')
    end

    if action == 'remove' and not installed then
        return notify('This weapon does not have a switch installed.', 'error')
    end

    local installing = action ~= 'remove'
    local label = installing and (Config.Progress.LabelInstall or 'Installing switch...') or (Config.Progress.LabelRemove or 'Removing switch...')
    local duration = math.max(500, math.floor(tonumber(Config.Progress.Duration) or 8000))

    TriggerEvent('qb-weapons:client:CheckWeapon', tostring(weaponData.name):lower())
    playSwitchAnimation(duration)

    QBCore.Functions.Progressbar('hh_gun_switch_toggle', label, duration, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_gun_switch:server:ToggleSwitch', {
            action = action,
            weaponSlot = weaponData.slot,
            switchSlot = switchItem and switchItem.slot or nil,
        })
    end, function()
        ClearPedTasks(PlayerPedId())
        notify('Cancelled.', 'error')
    end)
end

local function runSelectFireInstallAction(installItem)
    if not isSelectFireEnabled() then
        return notify('Select-fire is currently disabled.', 'error')
    end

    local weaponData = getCurrentWeaponData()
    if not weaponData then
        return notify('Hold a compatible firearm first.', 'error')
    end

    if not isSelectFireCompatibleWeaponName(weaponData.name) then
        return notify('This weapon cannot use a select-fire receiver.', 'error')
    end

    local sfInfo = weaponData.info and weaponData.info.select_fire or nil
    if sfInfo and sfInfo.installed then
        return notify('Select-fire is already installed on this weapon.', 'error')
    end

    local duration = math.max(500, math.floor(tonumber(Config.SelectFire and Config.SelectFire.Progress and Config.SelectFire.Progress.Duration) or 6000))
    local label = tostring(Config.SelectFire and Config.SelectFire.Progress and Config.SelectFire.Progress.LabelInstall or 'Installing select-fire kit...')

    TriggerEvent('qb-weapons:client:CheckWeapon', normalizeWeaponName(weaponData.name))
    playSwitchAnimation(duration)

    QBCore.Functions.Progressbar('hh_select_fire_install', label, duration, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_gun_switch:server:InstallSelectFire', {
            weaponSlot = weaponData.slot,
            installSlot = installItem and installItem.slot or nil,
            installItemName = installItem and installItem.name or nil,
        })
    end, function()
        ClearPedTasks(PlayerPedId())
        notify('Cancelled.', 'error')
    end)
end

local function toggleSelectFireMode()
    if not isSelectFireEnabled() then
        return notify('Select-fire is currently disabled.', 'error')
    end

    local weaponData = getCurrentWeaponData()
    if not weaponData or not isSelectFireCompatibleWeaponName(weaponData.name) then
        return notify('Hold a compatible firearm first.', 'error')
    end

    local sfInfo = weaponData.info and weaponData.info.select_fire or nil
    if not sfInfo or sfInfo.installed ~= true then
        return notify('Install a select-fire kit or receiver first.', 'error')
    end

    local currentMode = tostring(sfInfo.mode or 'semi'):lower()
    local nextMode = currentMode == 'semi' and 'auto' or 'semi'
    TriggerServerEvent('HH_gun_switch:server:SetSelectFireMode', {
        weaponSlot = weaponData.slot,
        mode = nextMode
    })
end

local function runSelectFireRemoveAction()
    if not isSelectFireEnabled() then
        return notify('Select-fire is currently disabled.', 'error')
    end

    local weaponData = getCurrentWeaponData()
    if not weaponData or not isSelectFireCompatibleWeaponName(weaponData.name) then
        return notify('Hold a compatible firearm first.', 'error')
    end

    local sfInfo = weaponData.info and weaponData.info.select_fire or nil
    if not sfInfo or sfInfo.installed ~= true then
        return notify('This weapon does not have a select-fire receiver installed.', 'error')
    end

    local duration = math.max(500, math.floor(tonumber(Config.SelectFire and Config.SelectFire.Progress and Config.SelectFire.Progress.Duration) or 6000))
    local label = tostring(Config.SelectFire and Config.SelectFire.Progress and Config.SelectFire.Progress.LabelRemove or 'Removing select-fire receiver...')

    TriggerEvent('qb-weapons:client:CheckWeapon', normalizeWeaponName(weaponData.name))
    playSwitchAnimation(duration)

    QBCore.Functions.Progressbar('hh_select_fire_remove', label, duration, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_gun_switch:server:RemoveSelectFire', {
            weaponSlot = weaponData.slot,
        })
    end, function()
        ClearPedTasks(PlayerPedId())
        notify('Cancelled.', 'error')
    end)
end

local function runWeaponSkinApplyAction(data)
    if not isWeaponSkinEnabled() then
        return notify('Weapon skin system is disabled.', 'error')
    end

    local skinId = data and data.skinId or nil
    local skin = getWeaponSkinById(skinId)
    if not skin then
        return notify('That skin is not configured.', 'error')
    end

    local weaponData = getCurrentWeaponData()
    if not weaponData then
        return notify('Hold the weapon you want to skin first.', 'error')
    end

    local requiredWeaponName = normalizeWeaponName(skin.weaponName or '')
    if not weaponMatchesRequired(weaponData.name, requiredWeaponName) then
        return notify('This spray can does not fit that weapon.', 'error')
    end

    local duration = math.max(500, math.floor(tonumber(Config.WeaponSkins and Config.WeaponSkins.Progress and Config.WeaponSkins.Progress.Duration) or 5000))
    local label = tostring(Config.WeaponSkins and Config.WeaponSkins.Progress and Config.WeaponSkins.Progress.LabelApply or 'Applying weapon skin...')

    TriggerEvent('qb-weapons:client:CheckWeapon', normalizeWeaponName(weaponData.name))
    playSwitchAnimation(duration)

    QBCore.Functions.Progressbar('hh_weapon_skin_apply', label, duration, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_gun_switch:server:ApplyWeaponSkin', {
            skinId = skinId,
            weaponSlot = weaponData.slot,
            itemSlot = data and data.item and data.item.slot or nil,
        })
    end, function()
        ClearPedTasks(PlayerPedId())
        notify('Cancelled.', 'error')
    end)
end

local function runWeaponSkinRemoveAction(item)
    if not isWeaponSkinEnabled() then
        return notify('Weapon skin system is disabled.', 'error')
    end

    local weaponData = getCurrentWeaponData()
    if not weaponData then
        return notify('Hold the weapon you want to clean first.', 'error')
    end

    local skinInfo = weaponData.info and weaponData.info.hh_weapon_skin or nil
    if not skinInfo then
        return notify('This weapon has no spray skin to remove.', 'error')
    end

    local duration = math.max(500, math.floor(tonumber(Config.WeaponSkins and Config.WeaponSkins.Progress and Config.WeaponSkins.Progress.Duration) or 5000))
    local label = tostring(Config.WeaponSkins and Config.WeaponSkins.Progress and Config.WeaponSkins.Progress.LabelRemove or 'Removing weapon skin...')

    TriggerEvent('qb-weapons:client:CheckWeapon', normalizeWeaponName(weaponData.name))
    playSwitchAnimation(duration)

    QBCore.Functions.Progressbar('hh_weapon_skin_remove', label, duration, false, true, {
        disableMovement = false,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function()
        ClearPedTasks(PlayerPedId())
        TriggerServerEvent('HH_gun_switch:server:RemoveWeaponSkin', {
            weaponSlot = weaponData.slot,
            itemSlot = item and item.slot or nil,
        })
    end, function()
        ClearPedTasks(PlayerPedId())
        notify('Cancelled.', 'error')
    end)
end

RegisterNetEvent('HH_gun_switch:client:UseSwitchItem', function(switchItem)
    runSwitchAction('install', switchItem)
end)

RegisterNetEvent('HH_gun_switch:client:UseSelectFireItem', function(installItem)
    runSelectFireInstallAction(installItem)
end)

RegisterNetEvent('HH_gun_switch:client:UseWeaponSkinItem', function(data)
    runWeaponSkinApplyAction(data)
end)

RegisterNetEvent('HH_gun_switch:client:UseWeaponSkinRemover', function(item)
    runWeaponSkinRemoveAction(item)
end)

RegisterNetEvent('HH_gun_switch:client:RefreshWeapon', function(previousWeaponName, newWeaponData)
    if previousWeaponName and previousWeaponName ~= '' then
        TriggerEvent('qb-weapons:client:CheckWeapon', previousWeaponName)
    end

    Wait(150)

    if newWeaponData and newWeaponData.name then
        TriggerEvent('qb-weapons:client:UseWeapon', newWeaponData, newWeaponData.info and newWeaponData.info.quality and newWeaponData.info.quality > 0)
        refreshSelectFireState(newWeaponData)
        CreateThread(function()
            Wait(250)
            syncWeaponSkinVisual(newWeaponData)
        end)
    end
end)

RegisterNetEvent('HH_gun_switch:client:SyncSelectFireState', function(weaponSlot, selectFireInfo)
    local weaponData = getCurrentWeaponData()
    if weaponData and weaponData.slot and tonumber(weaponData.slot) == tonumber(weaponSlot) then
        weaponData.info = weaponData.info or {}
        weaponData.info.select_fire = selectFireInfo
        refreshSelectFireState(weaponData)
    end
end)

RegisterNetEvent('qb-weapons:client:SetCurrentWeapon', function(data)
    local weaponData = data ~= false and data or nil
    refreshSelectFireState(weaponData)
    if weaponData and weaponData.name then
        CreateThread(function()
            Wait(250)
            syncWeaponSkinVisual(weaponData)
        end)
    end
end)

RegisterCommand('r_switch', function()
    runSwitchAction('remove', nil)
end, false)

RegisterCommand(tostring(Config.SelectFire and Config.SelectFire.ToggleCommand or 'selectfire'), function()
    toggleSelectFireMode()
end, false)

RegisterCommand(tostring(Config.SelectFire and Config.SelectFire.RemoveCommand or 'selectfireremove'), function()
    runSelectFireRemoveAction()
end, false)

RegisterCommand('hh_skin_debug', function()
    runSkinDebug()
end, false)

CreateThread(function()
    Wait(1500)
    local current = getCurrentWeaponData()
    refreshSelectFireState(current)
    syncWeaponSkinVisual(current)
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn and isSelectFireEnabled() and selectFireState.forceSemi then
            local ped = PlayerPedId()
            local currentWeaponName = normalizeWeaponName(exports['qb-weapons']:GetCurrentWeaponName())
            if isSelectFireCompatibleWeaponName(currentWeaponName) then
                local attackHeld = IsControlPressed(0, 24) or IsDisabledControlPressed(0, 24) or IsControlPressed(0, 257) or IsDisabledControlPressed(0, 257)
                if not attackHeld then
                    semiTriggerLocked = false
                elseif semiTriggerLocked then
                    DisableControlAction(0, 24, true)
                    DisableControlAction(0, 257, true)
                end

                if IsPedShooting(ped) then
                    semiTriggerLocked = true
                end
            else
                semiTriggerLocked = false
                Wait(150)
            end
        else
            semiTriggerLocked = false
            Wait(250)
        end
        Wait(0)
    end
end)

CreateThread(function()
    while true do
        if not LocalPlayer.state.isLoggedIn then
            Wait(500)
        else
            local ped = PlayerPedId()
            if shouldDrawAimingDot(ped) then
                drawAimingDot()
                Wait(0)
            else
                Wait(120)
            end
        end
    end
end)

CreateThread(function()
    while true do
        if not LocalPlayer.state.isLoggedIn then
            Wait(500)
        else
            local enabled, scopeState = getScopeOverrideState()
            local ped = PlayerPedId()
            local weaponHash = GetSelectedPedWeapon(ped)

            if enabled and scopeState and weaponHash == scopeState.weaponHash then
                enforceScopeOverride(ped, scopeState)

                if Config.ScopeOverride.HideScopeHudWhileAiming ~= false and IsPlayerFreeAiming(PlayerId()) then
                    HideHudComponentThisFrame(14)
                    DisableControlAction(0, 241, true) -- Scroll up (zoom)
                    DisableControlAction(0, 242, true) -- Scroll down (zoom)
                end

                local weaponData = getCurrentWeaponData()
                if weaponData and weaponData.slot and weaponDataHasBlockedScopeAttachment(weaponData, scopeState) then
                    local slot = tonumber(weaponData.slot)
                    local now = GetGameTimer()
                    local nextAllowed = scopeSyncBySlot[slot] or 0
                    if now >= nextAllowed then
                        scopeSyncBySlot[slot] = now + 4000
                        TriggerServerEvent('HH_gun_switch:server:StripWeaponScopeComponents', { weaponSlot = slot })
                    end
                end

                Wait(0)
            else
                Wait(200)
            end
        end
    end
end)
