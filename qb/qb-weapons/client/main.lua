-- Variables
local QBCore = exports['qb-core']:GetCoreObject()
local PlayerData = QBCore.Functions.GetPlayerData()
local CurrentWeaponData, CanShoot, MultiplierAmount, currentWeapon = {}, true, 0, nil

-- Handlers

AddEventHandler('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    QBCore.Functions.TriggerCallback('qb-weapons:server:GetConfig', function(RepairPoints)
        for k, data in pairs(RepairPoints) do
            Config.WeaponRepairPoints[k].IsRepairing = data.IsRepairing
            Config.WeaponRepairPoints[k].RepairingData = data.RepairingData
        end
    end)
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    for k in pairs(Config.WeaponRepairPoints) do
        Config.WeaponRepairPoints[k].IsRepairing = false
        Config.WeaponRepairPoints[k].RepairingData = {}
    end
end)

-- Functions

local function DrawText3Ds(x, y, z, text)
    SetTextScale(0.35, 0.35)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(255, 255, 255, 215)
    BeginTextCommandDisplayText('STRING')
    SetTextCentre(true)
    AddTextComponentSubstringPlayerName(text)
    SetDrawOrigin(x, y, z, 0)
    EndTextCommandDisplayText(0.0, 0.0)
    local factor = (string.len(text)) / 370
    DrawRect(0.0, 0.0 + 0.0125, 0.017 + factor, 0.03, 0, 0, 0, 75)
    ClearDrawOrigin()
end

local CustomWeaponMagComponents = {
    weapon_ar_orange = {
        rifle_mag_10 = { add = 'COMPONENT_AR_ORANGE_MAG1', remove = { 'COMPONENT_AR_ORANGE_MAG2' } },
        rifle_mag_30 = { add = 'COMPONENT_AR_ORANGE_MAG1', remove = { 'COMPONENT_AR_ORANGE_MAG2' } },
        rifle_mag_50 = { add = 'COMPONENT_AR_ORANGE_MAG1', remove = { 'COMPONENT_AR_ORANGE_MAG2' } },
        rifle_mag_60 = { add = 'COMPONENT_AR_ORANGE_MAG2', remove = { 'COMPONENT_AR_ORANGE_MAG1' } },
        rifle_mag_100 = { add = 'COMPONENT_AR_ORANGE_MAG2', remove = { 'COMPONENT_AR_ORANGE_MAG1' } },
    },
    weapon_draco2 = {
        rifle_mag_10 = { add = 'COMPONENT_draco2_CLIP_01', remove = { 'COMPONENT_draco2_CLIP_02' } },
        rifle_mag_30 = { add = 'COMPONENT_draco2_CLIP_01', remove = { 'COMPONENT_draco2_CLIP_02' } },
        rifle_mag_50 = { add = 'COMPONENT_draco2_CLIP_01', remove = { 'COMPONENT_draco2_CLIP_02' } },
        rifle_mag_60 = { add = 'COMPONENT_draco2_CLIP_02', remove = { 'COMPONENT_draco2_CLIP_01' } },
        rifle_mag_100 = { add = 'COMPONENT_draco2_CLIP_02', remove = { 'COMPONENT_draco2_CLIP_01' } },
    },
    weapon_ar_draco = {
        rifle_mag_10 = { add = 'COMPONENT_ASSAULTRIFLE_CLIP_01', remove = { 'COMPONENT_draco_CLIP_02' } },
        rifle_mag_30 = { add = 'COMPONENT_ASSAULTRIFLE_CLIP_01', remove = { 'COMPONENT_draco_CLIP_02' } },
        rifle_mag_50 = { add = 'COMPONENT_ASSAULTRIFLE_CLIP_01', remove = { 'COMPONENT_draco_CLIP_02' } },
        rifle_mag_60 = { add = 'COMPONENT_draco_CLIP_02', remove = { 'COMPONENT_ASSAULTRIFLE_CLIP_01' } },
        rifle_mag_100 = { add = 'COMPONENT_draco_CLIP_02', remove = { 'COMPONENT_ASSAULTRIFLE_CLIP_01' } },
    },
    weapon_pdw = {
        smg_mag_10 = { add = 'COMPONENT_ASSAULTSMG_CLIP_01', remove = { 'COMPONENT_ASSAULTSMG_CLIP_02' } },
        smg_mag_30 = { add = 'COMPONENT_ASSAULTSMG_CLIP_02', remove = { 'COMPONENT_ASSAULTSMG_CLIP_01' } },
    }
}

local function ApplyCustomMagComponent(ped, weaponHash, weaponName, magItemName)
    local weaponComponents = CustomWeaponMagComponents[weaponName]
    if not weaponComponents then return end

    local componentData = weaponComponents[magItemName]
    if not componentData then return end

    for _, componentName in ipairs(componentData.remove or {}) do
        RemoveWeaponComponentFromPed(ped, weaponHash, joaat(componentName))
    end

    if componentData.add then
        GiveWeaponComponentToPed(ped, weaponHash, joaat(componentData.add))
    end

    TriggerServerEvent('qb-weapons:server:SetWeaponMagComponent', {
        weaponName = weaponName,
        add = componentData.add,
        remove = componentData.remove or {}
    })
end

-- Events

RegisterNetEvent('qb-weapons:client:SyncRepairShops', function(NewData, key)
    Config.WeaponRepairPoints[key].IsRepairing = NewData.IsRepairing
    Config.WeaponRepairPoints[key].RepairingData = NewData.RepairingData
end)

RegisterNetEvent('qb-weapons:client:EquipTint', function(weapon, tint)
    local player = PlayerPedId()
    SetPedWeaponTintIndex(player, weapon, tint)
end)

RegisterNetEvent('qb-weapons:client:SetCurrentWeapon', function(data, bool)
    if data ~= false then
        CurrentWeaponData = data
    else
        CurrentWeaponData = {}
    end
    CanShoot = bool
end)

RegisterNetEvent('qb-weapons:client:SetWeaponQuality', function(amount)
    if CurrentWeaponData and next(CurrentWeaponData) then
        TriggerServerEvent('qb-weapons:server:SetWeaponQuality', CurrentWeaponData, amount)
    end
end)

RegisterNetEvent('qb-weapons:client:AddAmmo', function(ammoType, amount, itemData)
    local ped = PlayerPedId()
    local weapon = GetSelectedPedWeapon(ped)

    if not CurrentWeaponData then
        QBCore.Functions.Notify(Lang:t('error.no_weapon'), 'error')
        return
    end

    if QBCore.Shared.Weapons[weapon]['name'] == 'weapon_unarmed' then
        QBCore.Functions.Notify(Lang:t('error.no_weapon_in_hand'), 'error')
        return
    end

    if QBCore.Shared.Weapons[weapon]['ammotype'] ~= ammoType:upper() then
        QBCore.Functions.Notify(Lang:t('error.wrong_ammo'), 'error')
        return
    end

    -- Trust explicit magazine size from item name (e.g. rifle_mag_10/30/50/60/100)
    -- so external scripts/callback payloads cannot collapse all mags to one amount.
    if itemData and type(itemData.name) == 'string' then
        local parsedMagAmount = tonumber(string.match(string.lower(itemData.name), '_mag_(%d+)$'))
        if parsedMagAmount and parsedMagAmount > 0 then
            amount = parsedMagAmount
        end
    end

    local total = GetAmmoInPedWeapon(ped, weapon)
    local _, maxAmmo = GetMaxAmmo(ped, weapon)

    if total >= maxAmmo then
        QBCore.Functions.Notify(Lang:t('error.max_ammo'), 'error')
        return
    end

    local function CompleteReload()
        weapon = GetSelectedPedWeapon(ped) -- Get weapon at completion time

        if QBCore.Shared.Weapons[weapon]?.ammotype ~= ammoType then
            return QBCore.Functions.Notify(Lang:t('error.wrong_ammo'), 'error')
        end

        local weaponNameForMagSwap = CurrentWeaponData and CurrentWeaponData.name and tostring(CurrentWeaponData.name):lower() or nil
        if weaponNameForMagSwap and itemData and itemData.name then
            ApplyCustomMagComponent(ped, weapon, weaponNameForMagSwap, itemData.name)
        end

        AddAmmoToPed(ped, weapon, amount)
        TaskReloadWeapon(ped, false)

        local updatedTotal = GetAmmoInPedWeapon(ped, weapon)
        TriggerServerEvent('qb-weapons:server:UpdateWeaponAmmo', CurrentWeaponData, updatedTotal)
        TriggerServerEvent('qb-weapons:server:removeWeaponAmmoItem', itemData)
        TriggerEvent('qb-inventory:client:ItemBox', QBCore.Shared.Items[itemData.name], 'remove')
        TriggerEvent('QBCore:Notify', Lang:t('success.reloaded'), 'success')
    end

    if itemData and itemData.instant == true then
        CompleteReload()
        return
    end

    QBCore.Functions.Progressbar('taking_bullets', Lang:t('info.loading_bullets'), Config.ReloadTime, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function() -- Done
        CompleteReload()
    end, function()
        QBCore.Functions.Notify(Lang:t('error.canceled'), 'error')
    end)
end)

local function GetMagFillConfigByAmmo(ammoItem)
    for _, cfg in pairs(Config.MagazineFill or {}) do
        if cfg.ammoItem == ammoItem then
            return cfg
        end
    end
    return nil
end

local function CountItem(name)
    local total = 0
    local items = QBCore.Functions.GetPlayerData().items or {}
    for _, item in pairs(items) do
        if item and item.name == name then
            total = total + (item.amount or 0)
        end
    end
    return total
end

RegisterNetEvent('qb-weapons:client:OpenMagFillMenu', function(ammoItem)
    local cfg = GetMagFillConfigByAmmo(ammoItem)
    if not cfg then return end

    local ammoLabel = QBCore.Shared.Items[ammoItem] and QBCore.Shared.Items[ammoItem].label or ammoItem
    local ammoCount = CountItem(ammoItem)

    local menu = {
        { header = 'Fill Magazines', isMenuHeader = true },
    }

    for _, mag in ipairs(cfg.mags or {}) do
        local emptyCount = CountItem(mag.empty)
        local ammoNeeded = math.ceil((mag.size or 0) / (cfg.ammoPerItem or 10))
        local magLabel = QBCore.Shared.Items[mag.loaded] and QBCore.Shared.Items[mag.loaded].label or ('Mag ' .. tostring(mag.size))
        local text = ('Need %d x %s | Empty mags: %d'):format(ammoNeeded, ammoLabel, emptyCount)
        if emptyCount >= 1 and ammoCount >= ammoNeeded then
            table.insert(menu, {
                header = magLabel,
                txt = text,
                params = {
                    event = 'qb-weapons:client:FillMag',
                    args = {
                        ammoItem = ammoItem,
                        emptyMag = mag.empty,
                        loadedMag = mag.loaded,
                        size = mag.size,
                    }
                }
            })
        else
            table.insert(menu, {
                header = magLabel,
                txt = text,
                params = { event = 'qb-weapons:client:Noop' }
            })
        end
    end

    table.insert(menu, { header = 'Close', params = { event = 'qb-menu:closeMenu' } })
    exports['qb-menu']:openMenu(menu)
end)

RegisterNetEvent('qb-weapons:client:FillMag', function(data)
    TriggerServerEvent('qb-weapons:server:FillMag', data)
end)

RegisterNetEvent('qb-weapons:client:Noop', function()
    -- no-op
end)

-- Handle magazine loading with progress bar
RegisterNetEvent('qb-weapons:client:LoadMagazine', function(data)
    if not data or type(data) ~= 'table' then return end
    
    local emptyMag = data.emptyMag
    local loadedMag = data.loadedMag
    local ammoItem = data.ammoItem
    local ammoNeeded = data.ammoNeeded
    local magSize = data.magSize
    
    -- Calculate loading time based on magazine size (2 seconds per 10 rounds)
    local loadTime = magSize * 200 -- 200ms per round
    
    QBCore.Functions.Progressbar('loading_magazine', 'Loading Magazine...', loadTime, false, true, {
        disableMovement = false,
        disableCarMovement = false,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function() -- Done
        -- Trigger server event to complete the loading
        TriggerServerEvent('qb-weapons:server:CompleteMagLoad', data)
    end, function()
        QBCore.Functions.Notify('Loading cancelled.', 'error')
    end)
end)

RegisterNetEvent('qb-weapons:client:UseWeapon', function(weaponData, shootbool)
    local ped = PlayerPedId()
    if type(weaponData) ~= 'table' or not weaponData.name then
        print(('[qb-weapons][debug] invalid UseWeapon payload: %s'):format(json.encode(weaponData or {})))
        return
    end

    weaponData.info = type(weaponData.info) == 'table' and weaponData.info or {}

    local weaponName = tostring(weaponData.name):lower()
    local weaponHash = joaat(weaponName)
    local sharedWeapon = QBCore.Shared.Weapons[weaponHash]
    local hasSharedWeapon = sharedWeapon ~= nil
    local runtimeWeaponName = weaponName
    local runtimeWeaponHash = weaponHash
    local runtimeWeaponValid = IsWeaponValid(runtimeWeaponHash)
    local baseWeaponName = ''
    local baseWeaponHash = 0
    local baseWeaponValid = false

    if hasSharedWeapon and type(sharedWeapon.baseweapon) == 'string' and sharedWeapon.baseweapon ~= '' then
        baseWeaponName = tostring(sharedWeapon.baseweapon):lower()
        baseWeaponHash = joaat(baseWeaponName)
        baseWeaponValid = IsWeaponValid(baseWeaponHash)
    end

    -- Prefer the real custom weapon class so addon models/skins are used.
    -- Fall back to baseweapon only when the custom class is not loaded.
    if (not runtimeWeaponValid) and baseWeaponValid then
        runtimeWeaponName = baseWeaponName
        runtimeWeaponHash = baseWeaponHash
        runtimeWeaponValid = true
    end

    print(('[qb-weapons][debug] UseWeapon name=%s hash=%s runtimeName=%s runtimeHash=%s runtimeValid=%s shootbool=%s ammo=%s quality=%s hasShared=%s'):format(
        tostring(weaponName),
        tostring(weaponHash),
        tostring(runtimeWeaponName),
        tostring(runtimeWeaponHash),
        tostring(runtimeWeaponValid),
        tostring(shootbool),
        tostring(weaponData.info.ammo),
        tostring(weaponData.info.quality),
        tostring(hasSharedWeapon)
    ))

    if not hasSharedWeapon then
        QBCore.Functions.Notify('Weapon is not registered in qb-core shared weapons', 'error')
        return
    end

    if not runtimeWeaponValid then
        QBCore.Functions.Notify(('Weapon class is not loaded: %s'):format(weaponName), 'error')
        return
    end

    if currentWeapon == weaponName then
        TriggerEvent('qb-weapons:client:DrawWeapon', nil)
        SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
        RemoveAllPedWeapons(ped, true)
        TriggerEvent('qb-weapons:client:SetCurrentWeapon', nil, shootbool)
        currentWeapon = nil
    elseif weaponName == 'weapon_stickybomb' or weaponName == 'weapon_pipebomb' or weaponName == 'weapon_smokegrenade' or weaponName == 'weapon_flare' or weaponName == 'weapon_proxmine' or weaponName == 'weapon_ball' or weaponName == 'weapon_molotov' or weaponName == 'weapon_grenade' or weaponName == 'weapon_bzgas' then
        TriggerEvent('qb-weapons:client:DrawWeapon', weaponName)
        GiveWeaponToPed(ped, runtimeWeaponHash, 1, false, false)
        SetPedAmmo(ped, runtimeWeaponHash, 1)
        SetCurrentPedWeapon(ped, runtimeWeaponHash, true)
        TriggerEvent('qb-weapons:client:SetCurrentWeapon', weaponData, shootbool)
        currentWeapon = weaponName
    elseif weaponName == 'weapon_snowball' then
        TriggerEvent('qb-weapons:client:DrawWeapon', weaponName)
        GiveWeaponToPed(ped, runtimeWeaponHash, 10, false, false)
        SetPedAmmo(ped, runtimeWeaponHash, 10)
        SetCurrentPedWeapon(ped, runtimeWeaponHash, true)
        TriggerServerEvent('qb-inventory:server:snowball', 'remove')
        TriggerEvent('qb-weapons:client:SetCurrentWeapon', weaponData, shootbool)
        currentWeapon = weaponName
    else
        TriggerEvent('qb-weapons:client:DrawWeapon', weaponName)
        TriggerEvent('qb-weapons:client:SetCurrentWeapon', weaponData, shootbool)
        local ammo = tonumber(weaponData.info.ammo) or 0

        if weaponName == 'weapon_petrolcan' or weaponName == 'weapon_fireextinguisher' then
            ammo = 4000
        end

        GiveWeaponToPed(ped, runtimeWeaponHash, ammo, false, false)
        SetPedAmmo(ped, runtimeWeaponHash, ammo)
        SetCurrentPedWeapon(ped, runtimeWeaponHash, true)

        if weaponData.info.attachments then
            for _, attachment in pairs(weaponData.info.attachments) do
                GiveWeaponComponentToPed(ped, runtimeWeaponHash, joaat(attachment.component))
            end
        end

        if weaponData.info.tint then
            SetPedWeaponTintIndex(ped, runtimeWeaponHash, weaponData.info.tint)
        end

        currentWeapon = weaponName
    end
end)

RegisterNetEvent('qb-weapons:client:CheckWeapon', function(weaponName)
    local requestedWeaponName = tostring(weaponName or ''):lower()
    local currentDataWeaponName = CurrentWeaponData and CurrentWeaponData.name and tostring(CurrentWeaponData.name):lower() or ''
    local currentDataShared = currentDataWeaponName ~= '' and QBCore.Shared.Weapons[joaat(currentDataWeaponName)] or nil
    local currentDataBaseWeaponName = currentDataShared and type(currentDataShared.baseweapon) == 'string'
        and tostring(currentDataShared.baseweapon):lower()
        or ''

    if currentWeapon ~= requestedWeaponName
        and currentDataWeaponName ~= requestedWeaponName
        and currentDataBaseWeaponName ~= requestedWeaponName
    then
        return
    end

    local ped = PlayerPedId()
    TriggerEvent('qb-weapons:ResetHolster')
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, true)
    RemoveAllPedWeapons(ped, true)
    currentWeapon = nil
end)

-- Threads

CreateThread(function()
    SetWeaponsNoAutoswap(true)
end)

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if IsPedArmed(ped, 7) == 1 and (IsControlJustReleased(0, 24) or IsDisabledControlJustReleased(0, 24)) then
            local weapon = GetSelectedPedWeapon(ped)
            local ammo = GetAmmoInPedWeapon(ped, weapon)
            TriggerServerEvent('qb-weapons:server:UpdateWeaponAmmo', CurrentWeaponData, tonumber(ammo))
            if MultiplierAmount > 0 then
                TriggerServerEvent('qb-weapons:server:UpdateWeaponQuality', CurrentWeaponData, MultiplierAmount)
                MultiplierAmount = 0
            end
        end
        Wait(0)
    end
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            local ped = PlayerPedId()
            if CurrentWeaponData and next(CurrentWeaponData) then
                if IsPedShooting(ped) or IsControlJustPressed(0, 24) then
                    local weapon = GetSelectedPedWeapon(ped)
                    if CanShoot then
                        if weapon and weapon ~= 0 and QBCore.Shared.Weapons[weapon] then
                            QBCore.Functions.TriggerCallback('prison:server:checkThrowable', function(result)
                                if result or GetAmmoInPedWeapon(ped, weapon) <= 0 then return end
                                MultiplierAmount += 1
                            end, weapon)
                            Wait(200)
                        end
                    else
                        if weapon ~= `WEAPON_UNARMED` then
                            TriggerEvent('qb-weapons:client:CheckWeapon', QBCore.Shared.Weapons[weapon]['name'])
                            QBCore.Functions.Notify(Lang:t('error.weapon_broken'), 'error')
                            MultiplierAmount = 0
                        end
                    end
                end
            end
        end
        Wait(0)
    end
end)

exports('GetCurrentWeaponData', function()
    return CurrentWeaponData
end)

exports('GetCurrentWeaponName', function()
    return currentWeapon
end)

CreateThread(function()
    while true do
        if LocalPlayer.state.isLoggedIn then
            local inRange = false
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)
            for k, data in pairs(Config.WeaponRepairPoints) do
                local distance = #(pos - data.coords)
                if distance < 10 then
                    inRange = true
                    if distance < 1 then
                        if data.IsRepairing then
                            if data.RepairingData.CitizenId ~= PlayerData.citizenid then
                                DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.repairshop_not_usable'))
                            else
                                if not data.RepairingData.Ready then
                                    DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.weapon_will_repair'))
                                else
                                    DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.take_weapon_back'))
                                end
                            end
                        else
                            if CurrentWeaponData and next(CurrentWeaponData) then
                                if not data.RepairingData.Ready then
                                    local WeaponData = QBCore.Shared.Weapons[GetHashKey(CurrentWeaponData.name)]
                                    local WeaponClass = (QBCore.Shared.SplitStr(WeaponData.ammotype, '_')[2]):lower()
                                    DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.repair_weapon_price', { value = Config.WeaponRepairCosts[WeaponClass] }))
                                    if IsControlJustPressed(0, 38) then
                                        QBCore.Functions.TriggerCallback('qb-weapons:server:RepairWeapon', function(HasMoney)
                                            if HasMoney then
                                                CurrentWeaponData = {}
                                            end
                                        end, k, CurrentWeaponData)
                                    end
                                else
                                    if data.RepairingData.CitizenId ~= PlayerData.citizenid then
                                        DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.repairshop_not_usable'))
                                    else
                                        DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.take_weapon_back'))
                                        if IsControlJustPressed(0, 38) then
                                            TriggerServerEvent('qb-weapons:server:TakeBackWeapon', k, data)
                                        end
                                    end
                                end
                            else
                                if data.RepairingData.CitizenId == nil then
                                    DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('error.no_weapon_in_hand'))
                                elseif data.RepairingData.CitizenId == PlayerData.citizenid then
                                    DrawText3Ds(data.coords.x, data.coords.y, data.coords.z, Lang:t('info.take_weapon_back'))
                                    if IsControlJustPressed(0, 38) then
                                        TriggerServerEvent('qb-weapons:server:TakeBackWeapon', k, data)
                                    end
                                end
                            end
                        end
                    end
                end
            end
            if not inRange then
                Wait(1000)
            end
        end
        Wait(0)
    end
end)
