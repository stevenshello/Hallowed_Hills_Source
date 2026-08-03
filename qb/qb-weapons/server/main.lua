local QBCore = exports['qb-core']:GetCoreObject()

-- Functions

local function IsWeaponBlocked(WeaponName)
    local retval = false
    for _, name in pairs(Config.DurabilityBlockedWeapons) do
        if name == WeaponName then
            retval = true
            break
        end
    end
    return retval
end

-- Callback

QBCore.Functions.CreateCallback('qb-weapons:server:GetConfig', function(_, cb)
    cb(Config.WeaponRepairPoints)
end)

QBCore.Functions.CreateCallback('weapon:server:GetWeaponAmmo', function(source, cb, WeaponData)
    local Player = QBCore.Functions.GetPlayer(source)
    local retval = 0
    if WeaponData then
        if Player then
            local ItemData = Player.Functions.GetItemBySlot(WeaponData.slot)
            if ItemData then
                retval = ItemData.info.ammo and ItemData.info.ammo or 0
            end
        end
    end
    cb(retval, WeaponData.name)
end)

QBCore.Functions.CreateCallback('qb-weapons:server:RepairWeapon', function(source, cb, RepairPoint, data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local minute = 60 * 1000
    local Timeout = math.random(5 * minute, 10 * minute)
    local WeaponData = QBCore.Shared.Weapons[GetHashKey(data.name)]
    local WeaponClass = (QBCore.Shared.SplitStr(WeaponData.ammotype, '_')[2]):lower()

    if not Player then
        cb(false)
        return
    end

    if not Player.PlayerData.items[data.slot] then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.no_weapon_in_hand'), 'error')
        TriggerClientEvent('qb-weapons:client:SetCurrentWeapon', src, {}, false)
        cb(false)
        return
    end

    if not Player.PlayerData.items[data.slot].info.quality or Player.PlayerData.items[data.slot].info.quality == 100 then
        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.no_damage_on_weapon'), 'error')
        cb(false)
        return
    end

    if not Player.Functions.RemoveMoney('cash', Config.WeaponRepairCosts[WeaponClass]) then
        cb(false)
        return
    end

    Config.WeaponRepairPoints[RepairPoint].IsRepairing = true
    Config.WeaponRepairPoints[RepairPoint].RepairingData = {
        CitizenId = Player.PlayerData.citizenid,
        WeaponData = Player.PlayerData.items[data.slot],
        Ready = false,
    }

    if not exports['qb-inventory']:RemoveItem(src, data.name, 1, data.slot, 'qb-weapons:server:RepairWeapon') then
        Player.Functions.AddMoney('cash', Config.WeaponRepairCosts[WeaponClass], 'qb-weapons:server:RepairWeapon')
        return
    end

    TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[data.name], 'remove')
    TriggerClientEvent('qb-inventory:client:CheckWeapon', src, data.name)
    TriggerClientEvent('qb-weapons:client:SyncRepairShops', -1, Config.WeaponRepairPoints[RepairPoint], RepairPoint)

    SetTimeout(Timeout, function()
        Config.WeaponRepairPoints[RepairPoint].IsRepairing = false
        Config.WeaponRepairPoints[RepairPoint].RepairingData.Ready = true
        TriggerClientEvent('qb-weapons:client:SyncRepairShops', -1, Config.WeaponRepairPoints[RepairPoint], RepairPoint)
        exports['qb-phone']:sendNewMailToOffline(Player.PlayerData.citizenid, {
            sender = Lang:t('mail.sender'),
            subject = Lang:t('mail.subject'),
            message = Lang:t('mail.message', { value = WeaponData.label })
        })

        SetTimeout(7 * 60000, function()
            if Config.WeaponRepairPoints[RepairPoint].RepairingData.Ready then
                Config.WeaponRepairPoints[RepairPoint].IsRepairing = false
                Config.WeaponRepairPoints[RepairPoint].RepairingData = {}
                TriggerClientEvent('qb-weapons:client:SyncRepairShops', -1, Config.WeaponRepairPoints[RepairPoint], RepairPoint)
            end
        end)
    end)

    cb(true)
end)

QBCore.Functions.CreateCallback('prison:server:checkThrowable', function(source, cb, weapon)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return cb(false) end
    local throwable = false
    for _, v in pairs(Config.Throwables) do
        if QBCore.Shared.Weapons[weapon].name == 'weapon_' .. v then
            if not exports['qb-inventory']:RemoveItem(source, 'weapon_' .. v, 1, false, 'prison:server:checkThrowable') then return cb(false) end
            throwable = true
            break
        end
    end
    cb(throwable)
end)

-- Events

RegisterNetEvent('qb-weapons:server:UpdateWeaponAmmo', function(CurrentWeaponData, amount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    amount = tonumber(amount)
    if CurrentWeaponData then
        if Player.PlayerData.items[CurrentWeaponData.slot] then
            Player.PlayerData.items[CurrentWeaponData.slot].info.ammo = amount
        end
        Player.Functions.SetInventory(Player.PlayerData.items, true)
    end
end)

RegisterNetEvent('qb-weapons:server:TakeBackWeapon', function(k)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local itemdata = Config.WeaponRepairPoints[k].RepairingData.WeaponData
    itemdata.info.quality = 100
    exports['qb-inventory']:AddItem(src, itemdata.name, 1, false, itemdata.info, 'qb-weapons:server:TakeBackWeapon')
    TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[itemdata.name], 'add')
    Config.WeaponRepairPoints[k].IsRepairing = false
    Config.WeaponRepairPoints[k].RepairingData = {}
    TriggerClientEvent('qb-weapons:client:SyncRepairShops', -1, Config.WeaponRepairPoints[k], k)
end)

RegisterNetEvent('qb-weapons:server:SetWeaponQuality', function(data, hp)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local WeaponSlot = Player.PlayerData.items[data.slot]
    WeaponSlot.info.quality = hp
    Player.Functions.SetInventory(Player.PlayerData.items, true)
end)

RegisterNetEvent('qb-weapons:server:UpdateWeaponQuality', function(data, RepeatAmount)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local WeaponData = QBCore.Shared.Weapons[GetHashKey(data.name)]
    local WeaponSlot = Player.PlayerData.items[data.slot]
    local DecreaseAmount = Config.DurabilityMultiplier[data.name]
    if not DecreaseAmount then
        DecreaseAmount = 0.15
    end
    if WeaponSlot then
        if not IsWeaponBlocked(WeaponData.name) then
            if WeaponSlot.info.quality then
                for _ = 1, RepeatAmount, 1 do
                    if WeaponSlot.info.quality - DecreaseAmount > 0 then
                        WeaponSlot.info.quality = QBCore.Shared.Round(WeaponSlot.info.quality - DecreaseAmount, 2)
                    else
                        WeaponSlot.info.quality = 0
                        TriggerClientEvent('qb-weapons:client:UseWeapon', src, data, false)
                        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.weapon_broken_need_repair'), 'error')
                        break
                    end
                end
            else
                WeaponSlot.info.quality = 100
                for _ = 1, RepeatAmount, 1 do
                    if WeaponSlot.info.quality - DecreaseAmount > 0 then
                        WeaponSlot.info.quality = QBCore.Shared.Round(WeaponSlot.info.quality - DecreaseAmount, 2)
                    else
                        WeaponSlot.info.quality = 0
                        TriggerClientEvent('qb-weapons:client:UseWeapon', src, data, false)
                        TriggerClientEvent('QBCore:Notify', src, Lang:t('error.weapon_broken_need_repair'), 'error')
                        break
                    end
                end
            end
        end
    end
    Player.Functions.SetInventory(Player.PlayerData.items, true)
end)

RegisterNetEvent('qb-weapons:server:removeWeaponAmmoItem', function(item)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player or type(item) ~= 'table' or not item.name or not item.slot then return end
    exports['qb-inventory']:RemoveItem(source, item.name, 1, item.slot, 'qb-weapons:server:removeWeaponAmmoItem')
end)

-- Commands

QBCore.Commands.Add('repairweapon', 'Repair Weapon (God Only)', { { name = 'hp', help = Lang:t('info.hp_of_weapon') } }, true, function(source, args)
    TriggerClientEvent('qb-weapons:client:SetWeaponQuality', source, tonumber(args[1]))
end, 'god')

-- Items

-- AMMO
for ammoItem, properties in pairs(Config.AmmoTypes) do
    QBCore.Functions.CreateUseableItem(ammoItem, function(source, item)
        TriggerClientEvent('qb-weapons:client:AddAmmo', source, properties.ammoType, properties.amount, item)
    end)
end

-- Empty Magazines - Automatic Reload Functionality with Progress Bar
local function GetMagConfig(emptyMag, loadedMag, ammoType)
    local magConfigs = {
        -- Pistol Mags
        ['pistol_mag_empty_10'] = { loaded = 'pistol_mag_10', ammo = 'pistol_ammo', size = 10 },
        ['pistol_mag_empty_30'] = { loaded = 'pistol_mag_30', ammo = 'pistol_ammo', size = 30 },
        ['pistol_mag_empty_50'] = { loaded = 'pistol_mag_50', ammo = 'pistol_ammo', size = 50 },
        ['pistol_mag_empty_60'] = { loaded = 'pistol_mag_60', ammo = 'pistol_ammo', size = 60 },
        
        -- Rifle Mags
        ['rifle_mag_empty_10'] = { loaded = 'rifle_mag_10', ammo = 'rifle_ammo', size = 10 },
        ['rifle_mag_empty_30'] = { loaded = 'rifle_mag_30', ammo = 'rifle_ammo', size = 30 },
        ['rifle_mag_empty_50'] = { loaded = 'rifle_mag_50', ammo = 'rifle_ammo', size = 50 },
        ['rifle_mag_empty_60'] = { loaded = 'rifle_mag_60', ammo = 'rifle_ammo', size = 60 },
        
        -- SMG Mags
        ['smg_mag_empty_10'] = { loaded = 'smg_mag_10', ammo = 'smg_ammo', size = 10 },
        ['smg_mag_empty_30'] = { loaded = 'smg_mag_30', ammo = 'smg_ammo', size = 30 },
        ['smg_mag_empty_50'] = { loaded = 'smg_mag_50', ammo = 'smg_ammo', size = 50 },
        ['smg_mag_empty_60'] = { loaded = 'smg_mag_60', ammo = 'smg_ammo', size = 60 },
        
        -- Shotgun Mags
        ['shotgun_mag_empty_10'] = { loaded = 'shotgun_mag_10', ammo = 'shotgun_ammo', size = 10 },
        
        -- MG Mags
        ['mg_mag_empty_10'] = { loaded = 'mg_mag_10', ammo = 'mg_ammo', size = 10 },
        ['mg_mag_empty_100'] = { loaded = 'mg_mag_100', ammo = 'mg_ammo', size = 100 },
        ['mg_mag_empty_200'] = { loaded = 'mg_mag_200', ammo = 'mg_ammo', size = 200 },
        
        -- Sniper Mags
        ['snp_mag_empty_10'] = { loaded = 'snp_mag_10', ammo = 'snp_ammo', size = 10 },
    }
    
    return magConfigs[emptyMag]
end

-- Create useable items for empty magazines
local emptyMagItems = {
    'pistol_mag_empty_10', 'pistol_mag_empty_30', 'pistol_mag_empty_50', 'pistol_mag_empty_60',
    'rifle_mag_empty_10', 'rifle_mag_empty_30', 'rifle_mag_empty_50', 'rifle_mag_empty_60',
    'smg_mag_empty_10', 'smg_mag_empty_30', 'smg_mag_empty_50', 'smg_mag_empty_60',
    'shotgun_mag_empty_10',
    'mg_mag_empty_10', 'mg_mag_empty_100', 'mg_mag_empty_200',
    'snp_mag_empty_10'
}

for _, emptyMagItem in ipairs(emptyMagItems) do
    QBCore.Functions.CreateUseableItem(emptyMagItem, function(source, item)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player then return end
        
        local magConfig = GetMagConfig(item.name, nil, nil)
        if not magConfig then
            TriggerClientEvent('QBCore:Notify', source, 'Unknown magazine type.', 'error')
            return
        end
        
        -- Check if player has the required ammo
        local ammoItemData = Player.Functions.GetItemByName(magConfig.ammo)
        if not ammoItemData then
            TriggerClientEvent('QBCore:Notify', source, 'You need ' .. QBCore.Shared.Items[magConfig.ammo].label .. ' to load this magazine.', 'error')
            return
        end
        
        -- Calculate how much ammo is needed (10 rounds per ammo item)
        local ammoNeeded = magConfig.size
        
        if ammoItemData.amount < ammoNeeded then
            TriggerClientEvent('QBCore:Notify', source, 'You need ' .. ammoNeeded .. 'x ' .. QBCore.Shared.Items[magConfig.ammo].label .. ' to load this magazine.', 'error')
            return
        end
        
        -- Start the loading process with progress bar
        TriggerClientEvent('qb-weapons:client:LoadMagazine', source, {
            emptyMag = item.name,
            loadedMag = magConfig.loaded,
            ammoItem = magConfig.ammo,
            ammoNeeded = ammoNeeded,
            magSize = magConfig.size
        })
    end)
end

-- Handle magazine loading completion
RegisterNetEvent('qb-weapons:server:CompleteMagLoad', function(data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or type(data) ~= 'table' then return end
    
    local emptyMag = data.emptyMag
    local loadedMag = data.loadedMag
    local ammoItem = data.ammoItem
    local ammoNeeded = data.ammoNeeded
    local magSize = data.magSize
    
    -- Double-check inventory before completing
    local ammoItemData = Player.Functions.GetItemByName(ammoItem)
    local emptyMagData = Player.Functions.GetItemByName(emptyMag)
    
    if not ammoItemData or ammoItemData.amount < ammoNeeded then
        TriggerClientEvent('QBCore:Notify', src, 'You no longer have enough ammo to load this magazine.', 'error')
        return
    end
    
    if not emptyMagData or emptyMagData.amount < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'You no longer have this empty magazine.', 'error')
        return
    end
    
    -- Remove items and add loaded magazine
    Player.Functions.RemoveItem(ammoItem, ammoNeeded)
    Player.Functions.RemoveItem(emptyMag, 1)
    Player.Functions.AddItem(loadedMag, 1)
    
    -- Notify player
    TriggerClientEvent('QBCore:Notify', src, 'Magazine loaded with ' .. magSize .. ' rounds.', 'success')
    
    -- Update inventory UI
    if QBCore.Shared.Items[ammoItem] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[ammoItem], 'remove')
    end
    if QBCore.Shared.Items[emptyMag] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[emptyMag], 'remove')
    end
    if QBCore.Shared.Items[loadedMag] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[loadedMag], 'add')
    end
end)

local function GetMagFillConfig(ammoItem, emptyMag, loadedMag, size)
    for _, cfg in pairs(Config.MagazineFill or {}) do
        if cfg.ammoItem == ammoItem then
            for _, mag in ipairs(cfg.mags or {}) do
                if mag.empty == emptyMag and mag.loaded == loadedMag and mag.size == size then
                    return cfg, mag
                end
            end
        end
    end
    return nil, nil
end

for _, cfg in pairs(Config.MagazineFill or {}) do
    if cfg.ammoItem then
        QBCore.Functions.CreateUseableItem(cfg.ammoItem, function(source)
            TriggerClientEvent('qb-weapons:client:OpenMagFillMenu', source, cfg.ammoItem)
        end)
    end
end

RegisterNetEvent('qb-weapons:server:FillMag', function(data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or type(data) ~= 'table' then return end

    local ammoItem = data.ammoItem
    local emptyMag = data.emptyMag
    local loadedMag = data.loadedMag
    local size = tonumber(data.size)
    if not ammoItem or not emptyMag or not loadedMag or not size then return end

    local cfg = GetMagFillConfig(ammoItem, emptyMag, loadedMag, size)
    if not cfg then return end

    local ammoNeeded = math.ceil(size / (cfg.ammoPerItem or 10))
    local ammoItemData = Player.Functions.GetItemByName(ammoItem)
    local emptyMagData = Player.Functions.GetItemByName(emptyMag)

    if not emptyMagData or emptyMagData.amount < 1 then
        TriggerClientEvent('QBCore:Notify', src, 'You need an empty mag for that.', 'error')
        return
    end

    if not ammoItemData or ammoItemData.amount < ammoNeeded then
        TriggerClientEvent('QBCore:Notify', src, 'Not enough ammo to fill that mag.', 'error')
        return
    end

    Player.Functions.RemoveItem(ammoItem, ammoNeeded)
    Player.Functions.RemoveItem(emptyMag, 1)
    Player.Functions.AddItem(loadedMag, 1)

    if QBCore.Shared.Items[ammoItem] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[ammoItem], 'remove')
    end
    if QBCore.Shared.Items[emptyMag] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[emptyMag], 'remove')
    end
    if QBCore.Shared.Items[loadedMag] then
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[loadedMag], 'add')
    end

    TriggerClientEvent('QBCore:Notify', src, 'Magazine filled.', 'success')
end)

-- TINTS

local function GetWeaponSlotByName(items, weaponName)
    for index, item in pairs(items) do
        if item.name == weaponName then
            return item, index
        end
    end
    return nil, nil
end

local function ComponentMatches(storedComponent, componentName)
    if type(storedComponent) == 'string' then
        return storedComponent:lower() == componentName:lower()
    end

    if type(storedComponent) == 'number' then
        return storedComponent == joaat(componentName)
    end

    return false
end

local function RemoveAttachmentComponent(attachments, componentName)
    for i = #attachments, 1, -1 do
        local entry = attachments[i]
        if entry and ComponentMatches(entry.component, componentName) then
            table.remove(attachments, i)
        end
    end
end

RegisterNetEvent('qb-weapons:server:SetWeaponMagComponent', function(data)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player or type(data) ~= 'table' then return end

    local weaponName = tostring(data.weaponName or ''):lower()
    local supportedMagSwapWeapons = {
        weapon_ar_draco = true,
        weapon_draco2 = true,
        weapon_ar_orange = true,
        weapon_pdw = true,
    }
    if not supportedMagSwapWeapons[weaponName] then return end

    local addComponent = type(data.add) == 'string' and data.add or nil
    local removeComponents = type(data.remove) == 'table' and data.remove or {}

    local weaponSlot, weaponSlotIndex = GetWeaponSlotByName(Player.PlayerData.items, weaponName)
    if not weaponSlot then return end

    weaponSlot.info = type(weaponSlot.info) == 'table' and weaponSlot.info or {}
    weaponSlot.info.attachments = type(weaponSlot.info.attachments) == 'table' and weaponSlot.info.attachments or {}

    for _, componentName in ipairs(removeComponents) do
        if type(componentName) == 'string' and componentName ~= '' then
            RemoveAttachmentComponent(weaponSlot.info.attachments, componentName)
        end
    end

    if addComponent and addComponent ~= '' then
        RemoveAttachmentComponent(weaponSlot.info.attachments, addComponent)
        weaponSlot.info.attachments[#weaponSlot.info.attachments + 1] = { component = addComponent }
    end

    Player.PlayerData.items[weaponSlotIndex] = weaponSlot
    Player.Functions.SetInventory(Player.PlayerData.items, true)
end)

local function IsMK2Weapon(weaponHash)
    local weaponName = QBCore.Shared.Weapons[weaponHash]['name']
    return string.find(weaponName, 'mk2') ~= nil
end

local function EquipWeaponTint(source, tintIndex, item, isMK2)
    local Player = QBCore.Functions.GetPlayer(source)
    if not Player then return end

    local ped = GetPlayerPed(source)
    local selectedWeaponHash = GetSelectedPedWeapon(ped)

    if selectedWeaponHash == `WEAPON_UNARMED` then
        TriggerClientEvent('QBCore:Notify', source, 'You have no weapon selected.', 'error')
        return
    end

    local weaponName = QBCore.Shared.Weapons[selectedWeaponHash].name
    if not weaponName then return end

    if isMK2 and not IsMK2Weapon(selectedWeaponHash) then
        TriggerClientEvent('QBCore:Notify', source, 'This tint is only for MK2 weapons', 'error')
        return
    end

    local weaponSlot, weaponSlotIndex = GetWeaponSlotByName(Player.PlayerData.items, weaponName)
    if not weaponSlot then return end

    if weaponSlot.info.tint == tintIndex then
        TriggerClientEvent('QBCore:Notify', source, 'This tint is already applied to your weapon.', 'error')
        return
    end

    weaponSlot.info.tint = tintIndex
    Player.PlayerData.items[weaponSlotIndex] = weaponSlot
    Player.Functions.SetInventory(Player.PlayerData.items, true)
    exports['qb-inventory']:RemoveItem(source, item, 1, false, 'qb-weapon:EquipWeaponTint')
    TriggerClientEvent('qb-inventory:client:ItemBox', source, QBCore.Shared.Items[item], 'remove')
    TriggerClientEvent('qb-weapons:client:EquipTint', source, selectedWeaponHash, tintIndex)
end

for i = 0, 7 do
    QBCore.Functions.CreateUseableItem('weapontint_' .. i, function(source, item)
        EquipWeaponTint(source, i, item.name, false)
    end)
end

for i = 0, 32 do
    QBCore.Functions.CreateUseableItem('weapontint_mk2_' .. i, function(source, item)
        EquipWeaponTint(source, i, item.name, true)
    end)
end

-- Attachments

local function HasAttachment(component, attachments)
    for k, v in pairs(attachments) do
        if v.component == component then
            return true, k
        end
    end
    return false, nil
end

local function DoesWeaponTakeWeaponComponent(item, weaponName)
    if WeaponAttachments[item] and WeaponAttachments[item][weaponName] then
        return WeaponAttachments[item][weaponName]
    end
    return false
end

local function EquipWeaponAttachment(src, item)
    local shouldRemove = false
    local ped = GetPlayerPed(src)
    local selectedWeaponHash = GetSelectedPedWeapon(ped)
    if selectedWeaponHash == `WEAPON_UNARMED` then return end
    local weaponName = QBCore.Shared.Weapons[selectedWeaponHash].name
    if not weaponName then return end
    local attachmentComponent = DoesWeaponTakeWeaponComponent(item, weaponName)
    if not attachmentComponent then
        TriggerClientEvent('QBCore:Notify', src, 'This attachment is not valid for the selected weapon.', 'error')
        return
    end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local weaponSlot, weaponSlotIndex = GetWeaponSlotByName(Player.PlayerData.items, weaponName)
    if not weaponSlot then return end
    weaponSlot.info.attachments = weaponSlot.info.attachments or {}
    local hasAttach, attachIndex = HasAttachment(attachmentComponent, weaponSlot.info.attachments)
    if hasAttach then
        RemoveWeaponComponentFromPed(ped, selectedWeaponHash, attachmentComponent)
        table.remove(weaponSlot.info.attachments, attachIndex)
    else
        weaponSlot.info.attachments[#weaponSlot.info.attachments + 1] = {
            component = attachmentComponent,
        }
        GiveWeaponComponentToPed(ped, selectedWeaponHash, attachmentComponent)
        shouldRemove = true
    end
    Player.PlayerData.items[weaponSlotIndex] = weaponSlot
    Player.Functions.SetInventory(Player.PlayerData.items, true)
    if shouldRemove then
        exports['qb-inventory']:RemoveItem(src, item, 1, false, 'qb-weapons:EquipWeaponAttachment')
        TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[item], 'remove')
    end
end

for attachmentItem in pairs(WeaponAttachments) do
    QBCore.Functions.CreateUseableItem(attachmentItem, function(source, item)
        EquipWeaponAttachment(source, item.name)
    end)
end

QBCore.Functions.CreateCallback('qb-weapons:server:RemoveAttachment', function(source, cb, AttachmentData, WeaponData)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local Inventory = Player.PlayerData.items
    local allAttachments = WeaponAttachments
    local AttachmentComponent = allAttachments[AttachmentData.attachment][WeaponData.name]
    if Inventory[WeaponData.slot] then
        if Inventory[WeaponData.slot].info.attachments and next(Inventory[WeaponData.slot].info.attachments) then
            local HasAttach, key = HasAttachment(AttachmentComponent, Inventory[WeaponData.slot].info.attachments)
            if HasAttach then
                table.remove(Inventory[WeaponData.slot].info.attachments, key)
                Player.Functions.SetInventory(Player.PlayerData.items, true)
                exports['qb-inventory']:AddItem(src, AttachmentData.attachment, 1, false, false, 'qb-weapons:server:RemoveAttachment')
                TriggerClientEvent('qb-inventory:client:ItemBox', src, QBCore.Shared.Items[AttachmentData.attachment], 'add')
                TriggerClientEvent('QBCore:Notify', src, Lang:t('info.removed_attachment', { value = QBCore.Shared.Items[AttachmentData.attachment].label }), 'error')
                cb(Inventory[WeaponData.slot].info.attachments)
            else
                cb(false)
            end
        else
            cb(false)
        end
    else
        cb(false)
    end
end)
